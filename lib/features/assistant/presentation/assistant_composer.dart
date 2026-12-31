import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../application/voice_capture.dart';
import '../domain/assistant.dart';
import 'assistant_activity.dart';
import 'assistant_glow.dart';
import 'assistant_sheet.dart';

/// Entry pill shown on main screens so users can chat or open AI setup.
class AgentComposer extends StatelessWidget {
  const AgentComposer({super.key});

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: FormaTokens.islandGap),
      child: FormaPress(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: p.islandShadow,
          ),
          child: Material(
            color: p.surface,
            shape: StadiumBorder(
              side: BorderSide(color: p.hairline, width: 0.5),
            ),
            child: Semantics(
              button: true,
              explicitChildNodes: true,
              label: 'Open AI Assistant',
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => showAssistant(context),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 58),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 7, 7, 7),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Ask or log something...',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: p.secondary,
                                ),
                            textHeightBehavior: FormaText.height,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Voice input',
                          onPressed: () => showAssistant(context, voice: true),
                          style: IconButton.styleFrom(
                            backgroundColor: p.tint,
                            minimumSize: const Size(44, 44),
                            fixedSize: const Size(44, 44),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: FormaIcon(
                            FormaSymbol.microphone,
                            color: p.accentText,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sheet message composer driven locally by [input] via [ValueListenableBuilder]
/// so typing never rebuilds the entire message list or Markdown bubbles.
class AssistantInputBar extends StatelessWidget {
  const AssistantInputBar({
    super.key,
    required this.input,
    required this.focusNode,
    required this.busy,
    required this.retryable,
    required this.pickingPhoto,
    required this.notConfigured,
    required this.hasPhoto,
    required this.activity,
    required this.voiceState,
    required this.onPickPhoto,
    required this.onToggleVoice,
    required this.onSend,
  });

  final TextEditingController input;
  final FocusNode focusNode;
  final bool busy;
  final bool retryable;
  final bool pickingPhoto;
  final bool notConfigured;
  final bool hasPhoto;
  final AgentActivity? activity;
  final VoiceCaptureState voiceState;
  final VoidCallback onPickPhoto;
  final VoidCallback onToggleVoice;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final enabled = !busy && !retryable && !voiceState.active && !pickingPhoto;
    final canCompose = enabled && !notConfigured;

    return AgentGlow(
      active: busy,
      child: Container(
        decoration: BoxDecoration(
          color: p.inset,
          borderRadius: BorderRadius.circular(FormaTokens.tileRadius),
        ),
        padding: const EdgeInsets.all(5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSwitcher(
              duration: FormaMotion.duration(
                context,
                const Duration(milliseconds: 280),
              ),
              switchInCurve: const Interval(
                0.45,
                1.0,
                curve: Curves.easeOutCubic,
              ),
              switchOutCurve: const Interval(
                0.55,
                1.0,
                curve: Curves.easeOutCubic,
              ),
              layoutBuilder: (currentChild, previousChildren) => Stack(
                alignment: Alignment.centerLeft,
                children: [...previousChildren, ?currentChild],
              ),
              child: busy
                  ? AgentActivityInputBar(
                      key: const ValueKey('agent-activity-bar'),
                      activity: activity ?? AgentActivity.thinking,
                    )
                  : !voiceState.active
                  ? TextField(
                      key: const ValueKey('agent-input-field'),
                      controller: input,
                      focusNode: focusNode,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: 8000,
                      buildCounter: (
                        context, {
                        required currentLength,
                        required isFocused,
                        required maxLength,
                      }) => null,
                      textInputAction: TextInputAction.newline,
                      style: Theme.of(context).textTheme.bodyMedium,
                      decoration: const InputDecoration(
                        hintText: 'Message assistant...',
                        contentPadding: EdgeInsets.fromLTRB(14, 12, 14, 8),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                      ),
                    )
                  : const SizedBox.shrink(key: ValueKey('agent-input-voice')),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: 'Attach food photo',
                  onPressed: canCompose ? onPickPhoto : null,
                  icon: FormaIcon(
                    pickingPhoto ? FormaSymbol.hourglass : FormaSymbol.photo,
                    size: 22,
                  ),
                ),
                IconButton(
                  tooltip: voiceState.active ? 'Stop recording' : 'Voice input',
                  onPressed:
                      busy ||
                          retryable ||
                          pickingPhoto ||
                          notConfigured ||
                          voiceState.phase == VoicePhase.finishing
                      ? null
                      : onToggleVoice,
                  style: IconButton.styleFrom(
                    backgroundColor: voiceState.active ? p.tint : null,
                  ),
                  icon: FormaIcon(
                    voiceState.active
                        ? FormaSymbol.stop
                        : FormaSymbol.microphone,
                    color: p.accentText,
                    size: 22,
                  ),
                ),
                const Spacer(),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: input,
                  builder: (context, value, _) {
                    final ready =
                        canCompose &&
                        (value.text.trim().isNotEmpty || hasPhoto);
                    return IconButton.filled(
                      tooltip: 'Send message',
                      onPressed: ready
                          ? () {
                              focusNode.unfocus();
                              onSend();
                            }
                          : null,
                      style: IconButton.styleFrom(
                        backgroundColor: FormaTokens.accent,
                        foregroundColor: FormaTokens.onAccent,
                        disabledBackgroundColor: p.track,
                        disabledForegroundColor: p.secondary,
                        minimumSize: const Size(44, 44),
                      ),
                      icon: FormaIcon(
                        FormaSymbol.arrowUp,
                        color: ready ? FormaTokens.onAccent : p.secondary,
                        size: 22,
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
