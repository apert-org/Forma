import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../application/voice_capture.dart';

class AssistantVoicePanel extends StatelessWidget {
  const AssistantVoicePanel({
    super.key,
    required this.value,
    required this.onCancel,
  });

  final VoiceCaptureState value;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          color: p.tint,
          borderRadius: BorderRadius.circular(FormaTokens.tileRadius),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (value.phase == VoicePhase.listening)
                  const _ListeningWave()
                else
                  const _Wave(),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    switch (value.phase) {
                      VoicePhase.starting => 'Starting microphone...',
                      VoicePhase.finishing => 'Finishing recording...',
                      _ => 'Listening',
                    },
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: p.accentText),
                  ),
                ),
                IconButton(
                  tooltip: 'Cancel recording',
                  onPressed: onCancel,
                  icon: const FormaIcon(FormaSymbol.clear),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value.text.isNotEmpty
                  ? value.text
                  : 'Speak now. You can review the transcript before sending.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _Wave extends StatelessWidget {
  const _Wave();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (final height in [7.0, 13.0, 9.0, 14.0, 8.0])
          Container(
            width: 2.5,
            height: height,
            margin: const EdgeInsets.symmetric(horizontal: 1.25),
            decoration: BoxDecoration(
              color: FormaPalette.of(context).accentText,
              borderRadius: BorderRadius.circular(FormaTokens.chipRadius),
            ),
          ),
      ],
    ),
  );
}

class _ListeningWave extends StatefulWidget {
  const _ListeningWave();

  @override
  State<_ListeningWave> createState() => _ListeningWaveState();
}

class _ListeningWaveState extends State<_ListeningWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      animation.stop();
    } else {
      animation.repeat();
    }
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedBuilder(
      animation: animation,
      builder: (context, _) => SizedBox(
        height: 20,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 5; i++)
              Container(
                width: 3,
                height:
                    6 +
                    (math.sin(animation.value * math.pi * 2 + i) * .5 + .5) *
                        14,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  color: FormaPalette.of(context).accentText,
                  borderRadius: BorderRadius.circular(FormaTokens.chipRadius),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
