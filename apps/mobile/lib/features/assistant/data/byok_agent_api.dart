import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../core/diagnostics/app_diagnostics.dart';
import '../domain/ai_settings.dart';
import '../domain/assistant.dart';
import 'agent_protocol.dart';
import 'food_web_search.dart';

/// Direct client-side OpenAI-compatible agent engine for BYOK providers
/// (DeepSeek, OpenAI, OpenRouter, Ollama, and custom OpenAI-compatible APIs).
class ByokAgentApi implements AgentApi {
  ByokAgentApi({
    required this._readSettings,
    FoodWebSearchClient? webSearchClient,
    HttpClient? client,
  }) : _webSearchClient = webSearchClient ?? FoodWebSearchClient(),
       _client = client ?? HttpClient() {
    _client.connectionTimeout = const Duration(seconds: 10);
    if (client == null) {
      _client.findProxy = (_) => 'DIRECT';
    }
  }

  static const int _maxInternalSearchRounds = 3;
  static const int _maxPayloadBytes = 8 * 1024 * 1024;
  static const int _maxResponseBytes = 512 * 1024;

  final AiSettings Function() _readSettings;
  final FoodWebSearchClient _webSearchClient;
  final HttpClient _client;

  void close() => _client.close(force: true);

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
    final workingMessages = List<AgentMessage>.of(messages);
    var webSearchCount = 0;

    for (var round = 0; round <= _maxInternalSearchRounds; round++) {
      final wireMessages = formatOpenAiMessages(
        today,
        workingMessages,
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
      final reply = _parseOpenAiResponse(decoded);

      final calls = reply.calls;
      final hasWebSearch = calls.any((c) => c.name == webSearchToolName);
      final allWebSearch =
          hasWebSearch && calls.every((c) => c.name == webSearchToolName);

      if (!allWebSearch || round >= _maxInternalSearchRounds) {
        return reply;
      }

      workingMessages.add(reply);
      onActivity?.call(AgentActivity.webSearch);
      for (final call in calls) {
        String content;
        if (!includeWebSearch) {
          content = '{"status":"unavailable","code":"web_search_disabled","reason":"Web food search is disabled in AI settings."}';
        } else if (webSearchCount >= FoodWebSearchClient.maxSearchesPerTurn) {
          content =
              '{"status":"unavailable","code":"search_limit_reached","reason":"At most ${FoodWebSearchClient.maxSearchesPerTurn} web searches are allowed per turn."}';
        } else {
          webSearchCount++;
          content = await _webSearchClient.search(settings, call.arguments);
        }
        workingMessages.add(
          AgentMessage(role: 'tool', toolCallId: call.id, content: content),
        );
      }
      onActivity?.call(AgentActivity.writing);
    }

    throw const AgentFailure('invalid_response');
  }

  Future<AgentJson> _postJson({
    required Uri endpoint,
    required String apiKey,
    required List<int> bodyBytes,
  }) async {
    HttpClientRequest? request;
    var completed = false;
    try {
      request = await _client
          .openUrl('POST', endpoint)
          .timeout(const Duration(seconds: 10));
      request.followRedirects = false;
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final trimmedKey = apiKey.trim();
      if (trimmedKey.isNotEmpty) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer $trimmedKey',
        );
      }
      request.add(bodyBytes);

      final response = await request.close().timeout(
        const Duration(seconds: 90),
      );
      final responseBytes = <int>[];
      await for (final chunk in response.timeout(const Duration(seconds: 30))) {
        responseBytes.addAll(chunk);
        if (responseBytes.length > _maxResponseBytes) {
          throw const AgentFailure('invalid_response');
        }
      }
      completed = true;

      final status = response.statusCode;
      if (status == 401 || status == 403) {
        throw const AgentFailure('invalid_api_key');
      }
      if (status == 429) {
        throw const AgentFailure('provider_limited');
      }
      if (status == 404 || status == 503 || status == 504) {
        throw const AgentFailure('assistant_unavailable');
      }
      if (status == 502) {
        throw const AgentFailure('invalid_provider_response');
      }

      AgentJson? decoded;
      try {
        final raw = jsonDecode(utf8.decode(responseBytes));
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
            ? _sanitizeErrorDetail(err['message'] as String?, apiKey)
            : null;
        throw AgentFailure('invalid_request', detail);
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
    } on FormatException catch (e) {
      AppDiagnostics.instance.warn(
        'assistant',
        'byok_parse_error',
        code: 'invalid_response',
        detail: e.message,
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
    } finally {
      if (!completed) request?.abort();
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
    final role = messageMap['role'] as String? ?? 'assistant';
    if (role != 'assistant') {
      throw const AgentFailure('invalid_response');
    }
    final content = _extractContent(messageMap['content']);
    final reasoning = messageMap['reasoning_content'] is String
        ? messageMap['reasoning_content'] as String
        : '';

    final rawCalls = messageMap['tool_calls'];
    final calls = <AgentCall>[];
    if (rawCalls is List) {
      for (final raw in rawCalls) {
        if (raw is! Map) throw const AgentFailure('invalid_response');
        try {
          calls.add(AgentCall.fromJson(Map<String, dynamic>.from(raw)));
        } catch (_) {
          throw const AgentFailure('invalid_response');
        }
      }
    }

    if (calls.length > 12 ||
        calls.map((c) => c.id).toSet().length != calls.length ||
        (content.trim().isEmpty && calls.isEmpty)) {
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

String? _sanitizeErrorDetail(String? raw, String apiKey) {
  if (raw == null) return null;
  var cleaned = raw.trim();
  if (cleaned.isEmpty) return null;
  final key = apiKey.trim();
  if (key.isNotEmpty) {
    cleaned = cleaned.replaceAll(key, '[redacted]');
  }
  if (cleaned.length > 240) {
    cleaned = cleaned.substring(0, 240);
  }
  return cleaned;
}
