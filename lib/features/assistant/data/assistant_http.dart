import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/ai_settings.dart';

class AssistantHttpResponse {
  const AssistantHttpResponse({required this.statusCode, required this.bytes});

  final int statusCode;
  final List<int> bytes;

  String decodeBody({bool allowMalformed = false}) =>
      utf8.decode(bytes, allowMalformed: allowMalformed);
}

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

/// Truncates [text] to at most [maxRunes] Unicode scalar values, appending
/// [ellipsis] when truncation occurs.
String truncateRunes(String text, int maxRunes, {String ellipsis = ''}) {
  if (maxRunes <= 0) return '';
  final runes = text.runes.toList(growable: false);
  if (runes.length <= maxRunes) return text;
  final keep = (maxRunes - ellipsis.runes.length).clamp(0, maxRunes);
  return '${String.fromCharCodes(runes.take(keep)).trimRight()}$ellipsis';
}

/// Performs a bounded HTTP request respecting system proxy/VPN settings.
/// Enforces a single wall-clock [totalTimeout] across connect, send, and body
/// reading (preventing chunked trickle responses from resetting the deadline),
/// and aborts the request only if the transfer does not complete cleanly.
Future<AssistantHttpResponse> performAssistantHttpRequest({
  required String method,
  required Uri uri,
  Map<String, String> headers = const {},
  List<int>? body,
  HttpClient? client,
  Duration connectTimeout = const Duration(seconds: 10),
  Duration totalTimeout = const Duration(seconds: 90),
  int maxResponseBytes = 512 * 1024,
  bool followRedirects = false,
  int maxRedirects = 3,
  bool drainOnly = false,
  void Function()? onResponseTooLarge,
}) async {
  final ownsClient = client == null;
  final http = client ?? HttpClient()
    ..connectionTimeout = connectTimeout;

  final sw = Stopwatch()..start();
  Duration remaining() {
    final left = totalTimeout - sw.elapsed;
    if (left <= Duration.zero) {
      throw TimeoutException('HTTP request exceeded $totalTimeout');
    }
    return left;
  }

  HttpClientRequest? request;
  var completed = false;
  try {
    request = await http.openUrl(method, uri).timeout(remaining());
    request.followRedirects = followRedirects;
    if (followRedirects) {
      request.maxRedirects = maxRedirects;
    }
    for (final entry in headers.entries) {
      request.headers.set(entry.key, entry.value);
    }
    if (body != null) {
      request.add(body);
    }

    final response = await request.close().timeout(remaining());
    if (drainOnly) {
      await response.take(4).drain<void>().timeout(remaining());
      completed = true;
      return AssistantHttpResponse(
        statusCode: response.statusCode,
        bytes: const [],
      );
    }

    final bytes = <int>[];
    await (() async {
      await for (final chunk in response) {
        bytes.addAll(chunk);
        if (bytes.length > maxResponseBytes) {
          onResponseTooLarge?.call();
          throw const FormatException('response_too_large');
        }
      }
    }()).timeout(remaining());
    completed = true;
    return AssistantHttpResponse(statusCode: response.statusCode, bytes: bytes);
  } finally {
    if (!completed) {
      request?.abort();
    }
    if (ownsClient) {
      http.close(force: true);
    }
  }
}

/// Probes an OpenAI-compatible provider endpoint using `/models`, falling back
/// to a 1-token `/chat/completions` probe when `/models` is unsupported.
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
  final sw = Stopwatch()..start();
  final authKey = settings.apiKey.trim();
  final headers = <String, String>{
    if (authKey.isNotEmpty) HttpHeaders.authorizationHeader: 'Bearer $authKey',
  };

  try {
    final modelsResponse = await performAssistantHttpRequest(
      method: 'GET',
      uri: modelsUri,
      headers: headers,
      client: http,
      connectTimeout: const Duration(seconds: 8),
      totalTimeout: const Duration(seconds: 16),
      drainOnly: true,
    );
    final modelsStatus = modelsResponse.statusCode;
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
      final chatResponse = await performAssistantHttpRequest(
        method: 'POST',
        uri: chatUri,
        headers: {
          ...headers,
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        body: utf8.encode(
          jsonEncode({
            'model': settings.model.trim(),
            'messages': [
              {'role': 'user', 'content': 'ping'},
            ],
            'max_tokens': 1,
          }),
        ),
        client: http,
        connectTimeout: const Duration(seconds: 8),
        totalTimeout: const Duration(seconds: 16),
        drainOnly: true,
      );
      if (chatResponse.statusCode >= 200 && chatResponse.statusCode < 300) {
        return AiConnectionResult(
          ok: true,
          message: 'Connected to ${settings.model.trim()}.',
          latencyMs: sw.elapsedMilliseconds,
        );
      }
      return AiConnectionResult(
        ok: false,
        message: _statusMessage(chatResponse.statusCode),
      );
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

String _statusMessage(int statusCode) => switch (statusCode) {
  401 || 403 => 'Invalid API key or insufficient permissions.',
  404 => 'Endpoint not found. Check the base URL and model name.',
  429 => 'Provider rate limit reached. Try again shortly.',
  >= 500 => 'Provider returned a server error ($statusCode). Try again later.',
  _ => 'Provider returned HTTP $statusCode. Check your settings.',
};
