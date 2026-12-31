import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../design_system/design_system.dart';
import '../domain/workout_plan.dart';
import 'workout_frame.dart';

class FinishWorkoutArgs {
  const FinishWorkoutArgs({
    required this.session,
    required this.count,
    required this.durationMs,
    required this.tonnageMg,
    required this.incompleteTonnage,
    required this.onSave,
  });

  final WorkoutStart session;
  final int count;
  final int durationMs;
  final int? tonnageMg;
  final bool incompleteTonnage;
  final Future<WorkoutStart> Function(String?, String?, bool) onSave;
}

class FinishWorkoutPage extends StatefulWidget {
  const FinishWorkoutPage({required this.args, super.key});
  final FinishWorkoutArgs args;

  @override
  State<FinishWorkoutPage> createState() => _FinishWorkoutPageState();
}

class _FinishWorkoutPageState extends State<FinishWorkoutPage> {
  bool savedDone = false;

  @override
  Widget build(BuildContext context) {
    void exitOnSaved() {
      if (savedDone) {
        context.go('/workouts');
      } else {
        Navigator.of(context).maybePop(false);
      }
    }

    return PopScope(
      canPop: !savedDone,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && savedDone && mounted) context.go('/workouts');
      },
      child: WorkoutFrame(
        title: 'Summary',
        onBack: exitOnSaved,
        children: [
          FinishWorkoutForm(
            session: widget.args.session,
            count: widget.args.count,
            durationMs: widget.args.durationMs,
            tonnageMg: widget.args.tonnageMg,
            incompleteTonnage: widget.args.incompleteTonnage,
            onSave: (note, difficulty, future) async {
              final result = await widget.args.onSave(note, difficulty, future);
              if (mounted) setState(() => savedDone = true);
              return result;
            },
          ),
        ],
      ),
    );
  }
}

class WorkoutResultHeader extends ConsumerWidget {
  const WorkoutResultHeader({
    required this.session,
    required this.count,
    required this.durationMs,
    required this.tonnageMg,
    this.incompleteTonnage = false,
    this.saved = true,
    super.key,
  });
  final bool saved;
  final WorkoutStart session;
  final int count, durationMs;
  final int? tonnageMg;
  final bool incompleteTonnage;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nowLocal = ref.watch(clockProvider).nowUtc().toLocal();
    final total = workoutSetProgress(session, const []).total;
    return Column(
      children: [
        if (saved)
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: FormaPalette.of(context).tint,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: CustomPaint(
                size: const Size(38, 38),
                painter: _SetCheckPainter(
                  color: FormaPalette.of(context).accentText,
                ),
              ),
            ),
          ),
        const SizedBox(height: 20),
        Text(
          saved ? 'Workout complete' : 'Workout summary',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineLarge
              ?.copyWith(fontSize: 24),
        ),
        const SizedBox(height: 6),
        Text(
          '${session.template.title} · ${formaDateLabel(session.day, nowLocal, withRelative: false)}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 26),
        FormaActionGroup(
          minimumWidth: 96,
          children: [
            _stat(context, formaTime(durationMs), 'duration'),
            _stat(context, '$count of $total', 'sets'),
            if (tonnageMg != null)
              _stat(
                context,
                formaNumber(tonnageMg! / 1000000),
                incompleteTonnage ? 'kg logged' : 'kg volume',
              ),
          ],
        ),
      ],
    );
  }

  Widget _stat(BuildContext context, String value, String label) => Column(
    children: [
      Text(
        value,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontFeatures: FormaText.figures),
      ),
      const SizedBox(height: 4),
      Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );
}

class FinishWorkoutForm extends StatefulWidget {
  const FinishWorkoutForm({
    required this.session,
    required this.count,
    required this.onSave,
    this.durationMs = 0,
    this.tonnageMg,
    this.incompleteTonnage = false,
    super.key,
  });
  final int durationMs;
  final int? tonnageMg;
  final bool incompleteTonnage;
  final WorkoutStart session;
  final int count;
  final Future<WorkoutStart> Function(String?, String?, bool) onSave;
  @override
  State<FinishWorkoutForm> createState() => _FinishWorkoutFormState();
}

class _FinishWorkoutFormState extends State<FinishWorkoutForm> {
  static const _feelingCaptions = {
    '1': '1 — Very hard',
    '2': '2 — Hard',
    '3': '3 — Moderate',
    '4': '4 — Good',
    '5': '5 — Great',
  };

  final note = TextEditingController();
  String? difficulty, error;
  WorkoutStart? saved;
  bool future = false, busy = false, showNote = false;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  bool get _hasTemplateDiff {
    if (widget.session.sourceTemplateId == null) return false;
    if (widget.session.skippedExerciseIds.isNotEmpty) return true;
    final orig = widget.session.originalTemplate;
    if (orig == null) return true;
    return orig != widget.session.template;
  }

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    return PopScope(
      canPop: !busy,
      child: AbsorbPointer(
        absorbing: busy,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WorkoutResultHeader(
              session: saved ?? widget.session,
              saved: saved != null,
              count: widget.count,
              durationMs: widget.durationMs,
              tonnageMg: widget.tonnageMg,
              incompleteTonnage: widget.incompleteTonnage,
            ),
            FormaAnimatedSize(
              alignment: Alignment.topCenter,
              duration: FormaMotion.duration(context, FormaMotion.screen),
              curve: FormaMotion.curve,
              child: FormaDepthSwitcher(
                child: saved != null
                    ? Column(
                        key: const ValueKey('saved-workout'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 26),
                          if (saved!.difficulty != null ||
                              saved!.note?.isNotEmpty == true)
                            FormaIsland(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  if (saved!.difficulty != null)
                                    Text(
                                      'Feeling · ${saved!.difficulty}',
                                      style: text.titleSmall,
                                      textAlign: TextAlign.center,
                                    ),
                                  if (saved!.note?.isNotEmpty == true) ...[
                                    if (saved!.difficulty != null)
                                      const SizedBox(height: 6),
                                    Text(
                                      saved!.note!,
                                      style: text.bodyMedium,
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          const SizedBox(height: 24),
                          FormaButton(
                            label: 'Done',
                            onPressed: () => context.go('/workouts'),
                          ),
                        ],
                      )
                    : Column(
                        key: const ValueKey('workout-feedback'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 26),
                          Text(
                            'How did it feel?',
                            textAlign: TextAlign.center,
                            style: text.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 10,
                            runSpacing: 12,
                            children: [
                              for (var n = 1; n <= 5; n++)
                                Semantics(
                                  selected: difficulty == '$n',
                                  child: Tooltip(
                                    message: 'Effort $n of 5',
                                    child: SizedBox(
                                      width: 48,
                                      height: 48,
                                      child: FormaPress(
                                        child: TextButton(
                                          style: TextButton.styleFrom(
                                            padding: EdgeInsets.zero,
                                            shape: CircleBorder(
                                              side: BorderSide(
                                                color: difficulty == '$n'
                                                    ? Colors.transparent
                                                    : palette.hairline,
                                                width: 0.5,
                                              ),
                                            ),
                                            backgroundColor: difficulty == '$n'
                                                ? FormaTokens.accent
                                                : palette.inset,
                                            foregroundColor: difficulty == '$n'
                                                ? FormaTokens.onAccent
                                                : palette.text,
                                          ),
                                          onPressed: () {
                                            HapticFeedback.selectionClick();
                                            setState(
                                              () => difficulty =
                                                  difficulty == '$n'
                                                  ? null
                                                  : '$n',
                                            );
                                          },
                                          child: Text(
                                            '$n',
                                            style: text.titleSmall?.copyWith(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: difficulty == '$n'
                                                  ? FormaTokens.onAccent
                                                  : palette.text,
                                              fontFeatures: FormaText.figures,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _feelingCaptions[difficulty] ??
                                '1 — very hard · 5 — easy',
                            textAlign: TextAlign.center,
                            style: text.bodySmall?.copyWith(
                              color: difficulty != null
                                  ? palette.accentText
                                  : palette.secondary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Center(
                            child: FormaFilterChip(
                              label: const Text('Note'),
                              selected: showNote,
                              onSelected: (v) => setState(() => showNote = v),
                            ),
                          ),
                          if (showNote)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: FormaField(
                                label: 'Note (optional)',
                                maxLines: 3,
                                controller: note,
                              ),
                            ),
                          if (_hasTemplateDiff) ...[
                            const SizedBox(height: 14),
                            FormaIsland(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Update program template',
                                          style: text.titleSmall,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'This workout differs from your original plan.',
                                          style: text.bodySmall?.copyWith(
                                            color: palette.secondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  FormaSwitch(
                                    value: future,
                                    semanticLabel: 'Update program template',
                                    onChanged: (v) =>
                                        setState(() => future = v),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          if (error != null) ...[
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                error!,
                                style: TextStyle(color: palette.errorText),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          FormaButton(
                            label: 'Done',
                            loading: busy,
                            onPressed: () async {
                              if (busy) return;
                              setState(() {
                                busy = true;
                                error = null;
                              });
                              try {
                                final result = await widget.onSave(
                                  note.text,
                                  difficulty,
                                  future,
                                );
                                if (context.mounted) {
                                  FocusScope.of(context).unfocus();
                                  setState(() => saved = result);
                                }
                              } on StaleWorkoutEdit {
                                if (mounted) {
                                  setState(
                                    () => error = 'The program changed. Turn off template updates and try again.',
                                  );
                                }
                              } catch (_) {
                                if (mounted) {
                                  setState(
                                    () => error = 'Could not save. Your note and choices are still here; try again.',
                                  );
                                }
                              } finally {
                                if (mounted) setState(() => busy = false);
                              }
                            },
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SetCheckPainter extends CustomPainter {
  const _SetCheckPainter({required this.color});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .2, size.height * .5)
      ..lineTo(size.width * .43, size.height * .73)
      ..lineTo(size.width * .82, size.height * .27);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SetCheckPainter oldDelegate) =>
      oldDelegate.color != color;
}
