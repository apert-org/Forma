import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/ai_settings_store.dart';
import '../domain/ai_settings.dart';

export '../domain/ai_settings.dart';

class AiConnectionResult {
  const AiConnectionResult({
    required this.ok,
    required this.message,
    this.latencyMs,
  });

  final bool ok;
  final String message;
  final int? latencyMs;
}

typedef AiConnectionTester = Future<AiConnectionResult> Function(
  AiSettings settings,
);

final aiSettingsStoreProvider = Provider<AiSettingsStore>(
  (ref) => AiSettingsStore(),
);

final aiConnectionTesterProvider = Provider<AiConnectionTester>(
  (ref) => testAiProviderConnection,
);

final aiSettingsProvider =
    AsyncNotifierProvider<AiSettingsController, AiSettings>(
      AiSettingsController.new,
      retry: (_, _) => null,
    );

class AiSettingsController extends AsyncNotifier<AiSettings> {
  @override
  Future<AiSettings> build() => ref.watch(aiSettingsStoreProvider).load();

  Future<void> save(AiSettings settings) async {
    final normalized = settings.copyWith(
      baseUrl: settings.normalizedBaseUrl,
      model: settings.model.trim(),
      apiKey: settings.apiKey.trim(),
    );
    await ref.read(aiSettingsStoreProvider).save(normalized);
    if (!ref.mounted) return;
    state = AsyncData(normalized);
  }

  Future<void> clear() async {
    await ref.read(aiSettingsStoreProvider).clear();
    if (!ref.mounted) return;
    state = const AsyncData(AiSettings());
  }

  Future<AiConnectionResult> testConnection(AiSettings settings) =>
      ref.read(aiConnectionTesterProvider)(settings);
}

final aiConsentProvider = AsyncNotifierProvider<AiConsentController, bool>(
  AiConsentController.new,
  retry: (_, _) => null,
);

class AiConsentController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.watch(aiSettingsStoreProvider).readConsent();

  Future<void> grant() async {
    await ref.read(aiSettingsStoreProvider).writeConsent(true);
    if (!ref.mounted) return;
    state = const AsyncData(true);
  }

  Future<void> revoke() async {
    await ref.read(aiSettingsStoreProvider).writeConsent(false);
    if (!ref.mounted) return;
    state = const AsyncData(false);
  }
}

Future<AiConnectionResult> testAiProviderConnection(
  AiSettings settings, {
  HttpClient? client,
}) async {
  final validation = settings.validationError;
  if (validation != null) {
    return AiConnectionResult(ok: false, message: validation);
  }
  final modelsUri = settings.endpointUri('/models');
  final chatUri = settings.endpointUri('/chat/completions');
  if (modelsUri == null || chatUri == null) {
    return const AiConnectionResult(
      ok: false,
      message: 'Enter a valid base URL for your provider.',
    );
  }

  final ownsClient = client == null;
  final http = client ?? HttpClient()
    ..connectionTimeout = const Duration(seconds: 10);
  if (ownsClient) {
    http.findProxy = (_) => 'DIRECT';
  }
  final sw = Stopwatch()..start();
  try {
    final modelsStatus = await _sendProbe(
      http,
      method: 'GET',
      uri: modelsUri,
      apiKey: settings.apiKey,
    );
    if (modelsStatus == 200) {
      return AiConnectionResult(
        ok: true,
        message: 'Connected to ${settings.providerPreset.label}.',
        latencyMs: sw.elapsedMilliseconds,
      );
    }
    if (modelsStatus == 401 || modelsStatus == 403) {
      return const AiConnectionResult(
        ok: false,
        message: 'Invalid API key or insufficient permissions.',
      );
    }
    if (modelsStatus == 429) {
      return const AiConnectionResult(
        ok: false,
        message: 'Provider rate limit reached. Try again shortly.',
      );
    }

    // Some OpenAI-compatible servers omit /models; fall back to a 1-token chat check.
    if (modelsStatus == 404 || modelsStatus == 405 || modelsStatus == 501) {
      final chatStatus = await _sendProbe(
        http,
        method: 'POST',
        uri: chatUri,
        apiKey: settings.apiKey,
        body: utf8.encode(
          jsonEncode({
            'model': settings.model.trim(),
            'messages': [
              {'role': 'user', 'content': 'ping'},
            ],
            'max_tokens': 1,
          }),
        ),
      );
      if (chatStatus >= 200 && chatStatus < 300) {
        return AiConnectionResult(
          ok: true,
          message: 'Connected to ${settings.model.trim()}.',
          latencyMs: sw.elapsedMilliseconds,
        );
      }
      return AiConnectionResult(ok: false, message: _statusMessage(chatStatus));
    }
    return AiConnectionResult(ok: false, message: _statusMessage(modelsStatus));
  } on TimeoutException {
    return const AiConnectionResult(
      ok: false,
      message: 'Connection timed out. Check the URL and your network.',
    );
  } on SocketException {
    return AiConnectionResult(
      ok: false,
      message: settings.isLocalEndpoint
          ? 'Could not reach the local server. Make sure it is running and reachable from this device.'
          : 'Could not reach the provider. Check your internet connection and URL.',
    );
  } on HandshakeException {
    return const AiConnectionResult(
      ok: false,
      message: 'TLS handshake failed. Check the server certificate and URL.',
    );
  } catch (_) {
    return const AiConnectionResult(
      ok: false,
      message: 'Connection failed. Check your settings and try again.',
    );
  } finally {
    if (ownsClient) {
      http.close(force: true);
    }
  }
}

Future<int> _sendProbe(
  HttpClient http, {
  required String method,
  required Uri uri,
  required String apiKey,
  List<int>? body,
}) async {
  HttpClientRequest? request;
  try {
    request = await http
        .openUrl(method, uri)
        .timeout(const Duration(seconds: 8));
    request.followRedirects = false;
    final key = apiKey.trim();
    if (key.isNotEmpty) {
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $key');
    }
    if (body != null) {
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.add(body);
    }
    final response = await request.close().timeout(const Duration(seconds: 12));
    // Drain a bounded amount without keeping any response body or secrets.
    await response.take(4).drain<void>().timeout(const Duration(seconds: 4));
    return response.statusCode;
  } finally {
    request?.abort();
  }
}

String _statusMessage(int statusCode) => switch (statusCode) {
  401 || 403 => 'Invalid API key or insufficient permissions.',
  404 => 'Endpoint not found. Check the base URL and model name.',
  429 => 'Provider rate limit reached. Try again shortly.',
  >= 500 => 'Provider returned a server error ($statusCode). Try again later.',
  _ => 'Provider returned HTTP $statusCode. Check your settings.',
};
