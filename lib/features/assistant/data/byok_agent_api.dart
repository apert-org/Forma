import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../core/diagnostics/app_diagnostics.dart';
import '../domain/ai_settings.dart';
import '../domain/assistant.dart';
import 'agent_protocol.dart';
import 'assistant_http.dart';

/// Direct client-side OpenAI-compatible agent engine for BYOK providers
/// (DeepSeek, OpenRouter, and custom OpenAI-compatible or local endpoints).
///
/// Executes a single chat-completion turn; all tool calls (including
/// `web_search_food`) are executed by `AgentController` so history and
/// per-turn tool limits stay consistent across batched calls.
class ByokAgentApi implements AgentApi {
  ByokAgentApi({required this._readSettings, HttpClient? client})
    : _ownsClient = client == null,
      _client = client ?? HttpClient() {
    _client.connectionTimeout = const Duration(seconds: 10);
  }

  static const int _maxPayloadBytes = 8 * 1024 * 1024;
  static const int _maxResponseBytes = 512 * 1024;

  final AiSettings Function() _readSettings;
  final HttpClient _client;
  final bool _ownsClient;

  void close() {
    if (_ownsClient) {
      _client.close(force: true);
    }
  }

  @override
  Future<AgentMessage> turn(
    String today,
    List<AgentMessage> messages, {
    void Function(AgentActivity activity)? onActivity,
  }) async {
    final settings = _readSettings();
    if (!settings.isConfigured) {
      throw const AgentFailure('not_configured');
    }
    final endpoint = settings.endpointUri('/chat/completions');
    if (endpoint == null) {
      throw const AgentFailure('not_configured');
    }

    final includeWebSearch = settings.webSearchEnabled;
    final includeReasoning = settings.isDeepSeekEndpoint;
    final tools = buildToolDefinitions(includeWebSearch: includeWebSearch);
    final wireMessages = formatOpenAiMessages(
      today,
      messages,
      includeWebSearch: includeWebSearch,
      includeReasoningContent: includeReasoning,
    );
    final payload = <String, dynamic>{
      'model': settings.model.trim(),
      'messages': wireMessages,
      'tools': tools,
      'tool_choice': 'auto',
    };
    final bodyBytes = utf8.encode(jsonEncode(payload));
    if (bodyBytes.length > _maxPayloadBytes) {
      throw const AgentFailure('context_limit');
    }

    final decoded = await _postJson(
      endpoint: endpoint,
      apiKey: settings.apiKey,
      bodyBytes: bodyBytes,
    );
    return _parseOpenAiResponse(decoded);
  }

  Future<AgentJson> _postJson({
    required Uri endpoint,
    required String apiKey,
    required List<int> bodyBytes,
  }) async {
    final trimmedKey = apiKey.trim();
    final headers = <String, String>{
      HttpHeaders.contentTypeHeader: 'application/json',
      HttpHeaders.acceptHeader: 'application/json',
      if (trimmedKey.isNotEmpty)
        HttpHeaders.authorizationHeader: 'Bearer $trimmedKey',
    };

    try {
      final response = await performAssistantHttpRequest(
        method: 'POST',
        uri: endpoint,
        headers: headers,
        body: bodyBytes,
        client: _client,
        connectTimeout: const Duration(seconds: 10),
        totalTimeout: const Duration(seconds: 90),
        maxResponseBytes: _maxResponseBytes,
        followRedirects: false,
      );

      final status = response.statusCode;
      if (status == 401 || status == 403) {
        throw const AgentFailure('invalid_api_key');
      }
      if (status == 429) {
        throw AgentFailure(
          'provider_limited',
          _extractErrorDetail(response.bytes, apiKey),
        );
      }
      if (status == 404) {
        final detail = _extractErrorDetail(response.bytes, apiKey);
        throw AgentFailure(
          'assistant_unavailable',
          detail ?? 'Endpoint or model not found (HTTP 404).',
        );
      }
      if (status == 503 || status == 504) {
        throw const AgentFailure('assistant_unavailable');
      }
      if (status == 502) {
        throw const AgentFailure('invalid_provider_response');
      }

      AgentJson? decoded;
      try {
        final raw = jsonDecode(response.decodeBody());
        if (raw is Map) {
          decoded = Map<String, dynamic>.from(raw);
        }
      } on FormatException {
        if (status >= 500) {
          throw const AgentFailure('assistant_unavailable');
        }
        throw const AgentFailure('invalid_response');
      }

      if (decoded == null) {
        throw const AgentFailure('invalid_response');
      }
      if (status < 200 || status >= 300) {
        if (status >= 500) {
          throw const AgentFailure('assistant_unavailable');
        }
        final err = decoded['error'];
        final detail = err is Map
            ? _sanitizeErrorDetail(err['message'], apiKey)
            : null;
        throw AgentFailure(
          'invalid_request',
          detail ?? 'Provider rejected the request (HTTP $status).',
        );
      }
      return decoded;
    } on AgentFailure {
      rethrow;
    } on TimeoutException {
      AppDiagnostics.instance.warn(
        'assistant',
        'byok_timeout',
        code: 'network',
      );
      throw const AgentFailure('network');
    } on SocketException {
      AppDiagnostics.instance.warn(
        'assistant',
        'byok_socket_error',
        code: 'network',
      );
      throw const AgentFailure('network');
    } on HandshakeException {
      AppDiagnostics.instance.warn(
        'assistant',
        'byok_tls_error',
        code: 'network',
      );
      throw const AgentFailure('network');
    } on FormatException {
      AppDiagnostics.instance.warn(
        'assistant',
        'byok_parse_error',
        code: 'invalid_response',
      );
      throw const AgentFailure('invalid_response');
    } on TypeError {
      AppDiagnostics.instance.warn(
        'assistant',
        'byok_type_error',
        code: 'invalid_response',
      );
      throw const AgentFailure('invalid_response');
    } catch (e) {
      AppDiagnostics.instance.warn(
        'assistant',
        'byok_network_error',
        code: 'network',
        detail: e.runtimeType.toString(),
      );
      throw const AgentFailure('network');
    }
  }

  AgentMessage _parseOpenAiResponse(AgentJson json) {
    final choices = json['choices'];
    if (choices is! List || choices.isEmpty || choices.first is! Map) {
      throw const AgentFailure('invalid_response');
    }
    final first = choices.first as Map;
    final rawMessage = first['message'];
    if (rawMessage is! Map) {
      throw const AgentFailure('invalid_response');
    }
    final messageMap = Map<String, dynamic>.from(rawMessage);
    final role = messageMap['role'] is String
        ? messageMap['role'] as String
        : 'assistant';
    if (role != 'assistant') {
      throw const AgentFailure('invalid_response');
    }
    final content = _extractContent(messageMap['content']);
    final reasoning = messageMap['reasoning_content'] is String
        ? messageMap['reasoning_content'] as String
        : '';

    final rawCalls = messageMap['tool_calls'];
    final calls = <AgentCall>[];
    final seenIds = <String>{};
    if (rawCalls is List) {
      for (var i = 0; i < rawCalls.length; i++) {
        final raw = rawCalls[i];
        if (raw is! Map) throw const AgentFailure('invalid_response');
        try {
          var fallbackId = 'call_$i';
          var suffix = 1;
          while (seenIds.contains(fallbackId)) {
            fallbackId = 'call_${i}_${suffix++}';
          }
          final call = AgentCall.fromJson(
            Map<String, dynamic>.from(raw),
            fallbackId: fallbackId,
          );
          if (!seenIds.add(call.id)) {
            throw const AgentFailure('invalid_response');
          }
          calls.add(call);
        } on AgentFailure {
          rethrow;
        } catch (_) {
          throw const AgentFailure('invalid_response');
        }
      }
    }

    if (calls.length > 12 || (content.trim().isEmpty && calls.isEmpty)) {
      throw const AgentFailure('invalid_response');
    }

    return AgentMessage(
      role: 'assistant',
      content: content,
      reasoning: reasoning,
      calls: calls,
    );
  }
}

String _extractContent(Object? raw) {
  if (raw == null) return '';
  if (raw is String) return raw;
  if (raw is List) {
    final parts = <String>[];
    for (final part in raw) {
      if (part is Map && part['type'] == 'text' && part['text'] is String) {
        parts.add(part['text'] as String);
      }
    }
    return parts.join('\n');
  }
  throw const AgentFailure('invalid_response');
}

String? _extractErrorDetail(List<int> bytes, String apiKey) {
  if (bytes.isEmpty) return null;
  try {
    final raw = jsonDecode(utf8.decode(bytes, allowMalformed: true));
    if (raw is Map) {
      final err = raw['error'];
      if (err is Map) {
        return _sanitizeErrorDetail(err['message'], apiKey);
      }
      if (err is String) {
        return _sanitizeErrorDetail(err, apiKey);
      }
      if (raw['message'] is String) {
        return _sanitizeErrorDetail(raw['message'], apiKey);
      }
    }
  } catch (_) {}
  return null;
}

String? _sanitizeErrorDetail(Object? raw, String apiKey) {
  if (raw is! String) return null;
  var cleaned = raw.trim();
  if (cleaned.isEmpty) return null;
  final key = apiKey.trim();
  if (key.isNotEmpty) {
    cleaned = cleaned.replaceAll(key, '[redacted]');
  }
  cleaned = sanitizeDiagnosticText(cleaned);
  return truncateRunes(cleaned, 240, ellipsis: '...');
}
