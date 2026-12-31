import '../domain/assistant.dart';

/// Prepares the conversation transcript before sending it to the provider:
/// - Strips stale photos and prior-turn reasoning.
/// - Compacts bulky tool results from older turns when the thread grows.
/// - Slides the window strictly on complete user-turn boundaries if the thread
///   exceeds safe wire limits, so long dialogs never fail with `context_limit`.
List<AgentMessage> buildWireMessages(
  List<AgentMessage> messages, {
  int maxMessages = 180,
  int maxTextBytes = 160 * 1024,
}) {
  if (messages.isEmpty) return const [];
  final lastUserIdx = messages.lastIndexWhere((m) => m.role == 'user');
  if (lastUserIdx < 0) return List.of(messages);

  final stripped = <AgentMessage>[
    for (var i = 0; i < messages.length; i++)
      if (i < lastUserIdx)
        AgentMessage(
          role: messages[i].role,
          content: messages[i].content,
          toolCallId: messages[i].toolCallId,
          calls: messages[i].calls,
        )
      else
        messages[i],
  ];

  int estimateBytes(List<AgentMessage> list) {
    var total = 0;
    for (final m in list) {
      total += m.content.length;
      for (final c in m.calls) {
        total += c.arguments.length + c.name.length;
      }
    }
    return total;
  }

  final priorUserIndices = <int>[
    for (var i = 0; i < lastUserIdx; i++)
      if (stripped[i].role == 'user') i,
  ];

  const compactStub =
      '{"status":"compacted","note":"Earlier tool result compacted to save context; call the tool again if needed."}';

  if (stripped.length > 40 || estimateBytes(stripped) > 100 * 1024) {
    final keepVerbatimFrom = priorUserIndices.length > 2
        ? priorUserIndices[priorUserIndices.length - 2]
        : (priorUserIndices.isNotEmpty ? priorUserIndices.first : lastUserIdx);
    for (var i = 0; i < keepVerbatimFrom; i++) {
      if (stripped[i].role == 'tool' && stripped[i].content.length > 600) {
        stripped[i] = AgentMessage(
          role: 'tool',
          toolCallId: stripped[i].toolCallId,
          content: compactStub,
        );
      }
    }
  }

  if (stripped.length > maxMessages || estimateBytes(stripped) > maxTextBytes) {
    for (var i = 0; i < lastUserIdx; i++) {
      if (stripped[i].role == 'tool' && stripped[i].content.length > 600) {
        stripped[i] = AgentMessage(
          role: 'tool',
          toolCallId: stripped[i].toolCallId,
          content: compactStub,
        );
      }
    }
  }

  if (stripped.length <= maxMessages &&
      estimateBytes(stripped) <= maxTextBytes) {
    return stripped;
  }

  final turnStarts = [...priorUserIndices, lastUserIdx];
  for (final start in turnStarts) {
    if (start == 0) continue;
    final candidate = stripped.sublist(start);
    if ((candidate.length <= maxMessages &&
            estimateBytes(candidate) <= maxTextBytes) ||
        start == lastUserIdx) {
      return candidate;
    }
  }
  return stripped.sublist(lastUserIdx);
}
