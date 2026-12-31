import 'dart:convert';
import 'dart:typed_data';

typedef AgentJson = Map<String, dynamic>;

class AgentFailure implements Exception {
  const AgentFailure(this.code, [this.detail]);
  final String code;
  final String? detail;

  /// Technical reason safe for model self-correction and diagnostic logs.
  String get toolReason =>
      detail != null && detail!.trim().isNotEmpty ? detail!.trim() : message;

  String get message => switch (code) {
    'photo_size' => 'This photo is too large. Please choose a smaller image.',
    'consent_required' => 'Confirm data sharing before sending your first message to your AI provider.',
    'not_configured' => 'AI Assistant is not configured yet. Add your provider settings to get started.',
    'invalid_api_key' => 'Invalid API key or insufficient permissions. Check your key in AI settings.',
    'provider_limited' => 'Your AI provider temporarily rate-limited requests. Please try again shortly.',
    'context_limit' =>
      'This conversation has become too long. Please start a new chat.',
    'conflict' =>
      'The data changed in the meantime. Ask the assistant to read it again.',
    'invalid_arguments' =>
      'The assistant proposed an invalid action. Your data was not changed.',
    'invalid_provider_response' || 'invalid_response' =>
      'The AI provider returned an unexpected response. Please try again.',
    'invalid_request' => 'The request could not be sent. Please check your model settings or rephrase your message.',
    'assistant_unavailable' =>
      'The AI provider is currently unavailable. Please try again later.',
    'network' =>
      'Connection failed. Check your internet connection or server URL.',
    _ => 'Could not get a response. Please try again.',
  };

  /// User-facing error string that includes sanitized provider context when
  /// safe and actionable (e.g., invalid model name or non-vision model).
  String get userMessage {
    final trimmed = detail?.trim() ?? '';
    if (trimmed.isNotEmpty &&
        (code == 'invalid_request' ||
            code == 'assistant_unavailable' ||
            code == 'provider_limited')) {
      return '$message\n$trimmed';
    }
    return message;
  }

  @override
  String toString() =>
      detail == null ? 'AgentFailure($code)' : 'AgentFailure($code: $detail)';
}

class AgentCall {
  const AgentCall({
    required this.id,
    required this.name,
    required this.arguments,
  });
  final String id, name, arguments;
  AgentJson toJson() => {
    'id': id,
    'type': 'function',
    'function': {'name': name, 'arguments': arguments},
  };
  factory AgentCall.fromJson(AgentJson j, {String? fallbackId}) {
    final fn = j['function'] as Map;
    final rawArgs = fn['arguments'];
    final args = rawArgs is String
        ? rawArgs
        : rawArgs is Map
        ? jsonEncode(rawArgs)
        : throw const FormatException('Invalid tool call arguments');
    final rawId = j['id'];
    final id = rawId is String && rawId.trim().isNotEmpty
        ? rawId.trim()
        : fallbackId;
    if (id == null || id.isEmpty) {
      throw const FormatException('Missing tool call id');
    }
    final name = fn['name'];
    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Invalid tool call name');
    }
    return AgentCall(id: id, name: name.trim(), arguments: args);
  }
}

class AgentPhoto {
  AgentPhoto(this.bytes, this.mime, {this.id});
  final Uint8List bytes;
  final String mime;
  final String? id;
  late final String dataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
  AgentPhoto withId(String nextId) =>
      id == nextId ? this : AgentPhoto(bytes, mime, id: nextId);
}

class AgentMessage {
  AgentMessage({
    required this.role,
    this.content = '',
    this.image,
    this.photoId,
    this.toolCallId,
    this.reasoning = '',
    List<AgentCall> calls = const [],
  }) : calls = List.unmodifiable(calls);

  final String role, content, reasoning;
  final String? image;
  final String? photoId;
  final String? toolCallId;
  final List<AgentCall> calls;

  AgentJson toJson() => {
    'role': role,
    'content': content,
    if (image != null) 'image': image,
    if (toolCallId != null) 'tool_call_id': toolCallId,
    if (calls.isNotEmpty) 'tool_calls': calls.map((c) => c.toJson()).toList(),
    if (reasoning.isNotEmpty) 'reasoning_content': reasoning,
  };

  AgentJson toStorageJson() => {
    'role': role,
    'content': content,
    if (photoId != null) 'photo_id': photoId,
    if (toolCallId != null) 'tool_call_id': toolCallId,
    if (calls.isNotEmpty) 'tool_calls': calls.map((c) => c.toJson()).toList(),
    if (reasoning.isNotEmpty) 'reasoning_content': reasoning,
  };

  factory AgentMessage.fromJson(AgentJson j) => AgentMessage(
    role: j['role'] as String,
    content: j['content'] as String? ?? '',
    reasoning: j['reasoning_content'] as String? ?? '',
    calls: (j['tool_calls'] as List? ?? [])
        .map((c) => AgentCall.fromJson(Map<String, dynamic>.from(c as Map)))
        .toList(),
  );

  static AgentMessage fromStorageJson(
    AgentJson json, {
    Map<String, AgentPhoto> photos = const {},
    bool attachImage = false,
  }) {
    final pid = json['photo_id'] as String?;
    final photo = pid == null ? null : photos[pid];
    return AgentMessage(
      role: json['role'] as String,
      content: json['content'] as String? ?? '',
      photoId: pid,
      image: attachImage ? photo?.dataUrl : null,
      toolCallId: json['tool_call_id'] as String?,
      reasoning: json['reasoning_content'] as String? ?? '',
      calls: (json['tool_calls'] as List<dynamic>? ?? const [])
          .whereType<Map<Object?, Object?>>()
          .map((c) => AgentCall.fromJson(Map<String, dynamic>.from(c)))
          .toList(),
    );
  }
}

enum AgentActivity {
  thinking('Thinking...'),
  analyzingPhoto('Analyzing photo...'),
  webSearch('Searching online...'),
  searchingFood('Checking foods...'),
  readingDiary('Reading diary...'),
  checkingWorkouts('Checking workouts...'),
  preparingAction('Preparing card...'),
  writing('Writing reply...');

  const AgentActivity(this.label);
  final String label;
}

abstract interface class AgentApi {
  Future<AgentMessage> turn(
    String today,
    List<AgentMessage> messages, {
    void Function(AgentActivity activity)? onActivity,
  });
}

class AgentItem {
  AgentItem({
    required this.role,
    this.text = '',
    this.result,
    this.operationId,
    this.photo,
    String? photoId,
  }) : photoId = photoId ?? photo?.id;

  final String role, text;
  final AgentPhoto? photo;
  final String? photoId;
  final AgentJson? result;
  final String? operationId;

  AgentJson toStorageJson() => {
    'role': role,
    'text': text,
    if (photoId != null) 'photo_id': photoId,
    if (operationId != null) 'operation_id': operationId,
    if (result != null) 'result': result,
  };

  static AgentItem fromStorageJson(
    AgentJson json, {
    Map<String, AgentPhoto> photos = const {},
  }) {
    final pid = json['photo_id'] as String?;
    final rawResult = json['result'];
    return AgentItem(
      role: json['role'] as String,
      text: json['text'] as String? ?? '',
      photoId: pid,
      photo: pid == null ? null : photos[pid],
      operationId: json['operation_id'] as String?,
      result: rawResult is Map ? Map<String, dynamic>.from(rawResult) : null,
    );
  }
}
