import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/page_motion.dart';
import '../../../design_system/tokens.dart';
import '../application/workout_device.dart';
import '../application/workout_provider.dart';
import '../domain/exercise.dart';
import '../domain/workout_plan.dart';
import 'catalog_pages.dart';
import 'workout_draft.dart';
import 'workout_pages.dart' show WorkoutFrame;

String workoutTime(int ms) => formaTime(ms);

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

class ActiveWorkoutPage extends ConsumerStatefulWidget {
  const ActiveWorkoutPage({super.key});
  @override
  ConsumerState<ActiveWorkoutPage> createState() => _ActiveWorkoutPageState();
}

class _ActiveWorkoutPageState extends ConsumerState<ActiveWorkoutPage>
    with WidgetsBindingObserver {
  Timer? ticker;
  DeviceTime? now;
  String? initialized, error;
  bool editing = false;
  WorkoutStart? editSource;
  SessionTemplate? draft;
  List<CompletedWorkoutSet> editFacts = [];
  bool busy = false, sampling = false;
  WorkoutStart? cachedSession;
  List<CompletedWorkoutSet> cachedCompletedSets = const [];
  final _slotKeys = <String, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ticker = Timer.periodic(const Duration(seconds: 1), (_) => sample());
    sample();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker?.cancel();
    super.dispose();
  }

  Future<void> sample() async {
    if (sampling) return;
    sampling = true;
    try {
      final device = ref.read(workoutLibraryProvider).asData?.value.deviceState;
      final before = now;
      final value = await ref.read(workoutDeviceProvider).sample();
      if (mounted &&
          Platform.isIOS &&
          device != null &&
          before != null &&
          device.timerState == 'running' &&
          device.remaining(before) > 0 &&
          device.remaining(value) == 0 &&
          !device.notifications &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        await WorkoutDevice.channel.invokeMethod<void>('foregroundSignal', {
          'sound': device.sound,
          'vibration': device.vibration,
        });
      }
      if (mounted) setState(() => now = value);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not read device clock. Please try again.',
        );
      }
    } finally {
      sampling = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final s = ref.read(workoutLibraryProvider).asData?.value.active;
    if (s == null) return;
    unawaited(checkpoint(s.id, state == AppLifecycleState.resumed));
  }

  Future<void> checkpoint(String sessionId, bool resumed) async {
    final device = ref.read(workoutDeviceProvider);
    final storeFuture = ref.read(workoutStoreProvider.future);
    try {
      final sample = await device.sample();
      await (await storeFuture).updateDevice(sessionId, sample);
      if (mounted && resumed) await reconcileWorkoutDevice(ref, sessionId);
    } catch (_) {
      if (mounted) {
        ref
            .read(workoutDeviceWarningProvider.notifier)
            .set('Could not update rest timer state. Please try again.');
      }
    }
  }

  Future<void> act(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } on StaleWorkoutEdit {
      if (mounted) {
        setState(
          () => error = 'This workout or program changed. Reopen the latest data and try again.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not save changes. Your input is still here; please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> timer(
    WorkoutStart s, {
    String? state,
    int? remaining,
    bool? sound,
    bool? vibration,
    bool? notifications,
  }) => act(() async {
    final device = ref.read(workoutDeviceProvider);
    final store = await ref.read(workoutStoreProvider.future);
    await store.updateDevice(
      s.id,
      await device.sample(),
      state: state,
      remaining: remaining,
      sound: sound,
      vibration: vibration,
      notifications: notifications,
    );
    if (mounted) await reconcileWorkoutDevice(ref, s.id);
  });

  Widget _animateFooter(Widget child) => MediaQuery.disableAnimationsOf(context)
      ? child
      : FormaAnimatedSize(
          duration: FormaMotion.press,
          curve: FormaMotion.curve,
          alignment: Alignment.bottomCenter,
          child: child,
        );

  void beginEdit(WorkoutLibrary data) {
    final session = data.active!;
    setState(() {
      editing = true;
      editSource = session;
      editFacts = [...data.completedSets];
      draft = SessionTemplate(
        id: session.template.id,
        title: session.template.title,
        weekdays: session.template.weekdays,
        exercises: [
          for (final p in session.template.exercises.where(
            (p) => !session.skippedExerciseIds.contains(p.id),
          ))
            Prescription(
              id: p.id,
              exercise: p.exercise,
              restMs: p.restMs,
              stepKind: p.stepKind,
              sets: [
                for (var i = 0; i < p.sets.length; i++)
                  data.completedSets
                          .where((f) => f.exerciseId == p.id && f.position == i)
                          .firstOrNull
                          ?.actual ??
                      p.sets[i],
              ],
            ),
        ],
      );
    });
  }

  Future<void> _exerciseAction(
    WorkoutStart s,
    Prescription p,
    String action,
  ) async {
    if (action == 'technique') {
      await showWorkoutExercise(context, p.exercise, allowAdd: false);
      return;
    }
    ExerciseSnapshot? replacement;
    if (action == 'replace') {
      final picked = await context.push<List<ExerciseSnapshot>>(
        '/workouts/pick',
      );
      if (picked == null || picked.isEmpty || !mounted) return;
      replacement = picked.first;
    }
    await act(() async {
      final store = await ref.read(workoutStoreProvider.future);
      await store.changeSession(
        s,
        action: action,
        exerciseId: p.id,
        replacement: replacement,
      );
    });
  }

  void _scrollToNextSlot(String? slot) {
    if (slot == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final slotContext = _slotKeys[slot]?.currentContext;
      if (slotContext == null) return;
      final position = Scrollable.maybeOf(slotContext)?.position;
      if (position == null || position.isScrollingNotifier.value) return;
      Scrollable.ensureVisible(
        slotContext,
        alignment: 0.25,
        duration: FormaMotion.duration(context, FormaMotion.press),
        curve: FormaMotion.curve,
      );
    });
  }

  Future<void> finish(WorkoutLibrary data) async {
    final s = data.active!;
    final result = await context.push<bool>(
      '/workouts/finish',
      extra: FinishWorkoutArgs(
        session: s,
        count: data.completedSets.length,
        durationMs: data.deviceState == null || now == null
            ? s.activeDurationMs
            : data.deviceState!.duration(now!),
        tonnageMg: workoutTonnage(data.completedSets),
        incompleteTonnage: data.completedSets.any((f) => f.incompleteLoad),
        onSave: (note, difficulty, future) async {
          final store = await ref.read(workoutStoreProvider.future);
          final today = diaryDate(ref.read(clockProvider).nowUtc().toLocal());
          final sourceProgram = s.programId == null
              ? null
              : data.programs.where((p) => p.id == s.programId).firstOrNull;
          final effectiveFrom =
              sourceProgram != null &&
                  today.compareTo(sourceProgram.current.effectiveFrom) < 0
              ? sourceProgram.current.effectiveFrom
              : today;
          final done = await store.finish(
            s,
            await ref.read(workoutDeviceProvider).sample(),
            note: note,
            difficulty: difficulty,
            saveToProgram: future,
            effectiveFrom: effectiveFrom,
          );
          try {
            await ref.read(workoutDeviceProvider).cancel();
          } catch (_) {
            /* Facts already committed. */
          }
          return done;
        },
      ),
    );
    if (!mounted) return;
    if (result == true ||
        (await (await ref.read(workoutStoreProvider.future)).load()).active ==
            null) {
      if (mounted) context.go('/workouts');
    }
  }

  Widget _buildRestBanner(
    BuildContext context,
    WorkoutStart s,
    WorkoutDeviceState device,
    int left,
  ) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final statusLabel = device.timerState == 'paused'
        ? 'Paused'
        : left == 0
        ? 'Rest complete'
        : 'Rest';

    void shift(int deltaMs) {
      HapticFeedback.selectionClick();
      timer(
        s,
        remaining: (left + deltaMs).clamp(0, 86400000),
        state: device.timerState == 'paused' ? 'paused' : 'running',
      );
    }

    Widget timeChip(String label, int deltaMs) => FormaPress(
      child: Material(
        color: palette.surface,
        shape: StadiumBorder(
          side: BorderSide(color: palette.hairline, width: 0.5),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: busy ? null : () => shift(deltaMs),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Center(
                child: Text(
                  label,
                  style: text.labelMedium?.copyWith(
                    color: palette.text,
                    fontWeight: FontWeight.w600,
                    fontFeatures: FormaText.figures,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final pauseBtn = FormaIconButton(
      symbol: device.timerState == 'paused'
          ? FormaSymbol.play
          : FormaSymbol.pause,
      tooltip: device.timerState == 'paused' ? 'Resume rest' : 'Pause',
      onPressed: busy || left == 0
          ? null
          : () => timer(
              s,
              state: device.timerState == 'paused' ? 'running' : 'paused',
            ),
    );
    final skipBtn = FormaIconButton(
      symbol: FormaSymbol.next,
      tooltip: 'Skip rest',
      onPressed: busy ? null : () => timer(s, state: 'idle', remaining: 0),
    );

    return FormaIsland(
      wash: true,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final singleLine = textScale <= 1.35 && constraints.maxWidth >= 290;
          if (singleLine) {
            return Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        statusLabel,
                        style: text.labelSmall?.copyWith(
                          color: left == 0
                              ? palette.accentText
                              : palette.secondary,
                        ),
                      ),
                      Text(
                        workoutTime(left),
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: FormaText.figures,
                        ),
                      ),
                    ],
                  ),
                ),
                timeChip('−15 s', -15000),
                const SizedBox(width: 6),
                timeChip('+30 s', 30000),
                const SizedBox(width: 6),
                pauseBtn,
                const SizedBox(width: 4),
                skipBtn,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      statusLabel,
                      style: text.bodySmall?.copyWith(color: palette.secondary),
                    ),
                  ),
                  Text(
                    workoutTime(left),
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: FormaText.figures,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      timeChip('−15 s', -15000),
                      const SizedBox(width: 8),
                      timeChip('+30 s', 30000),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [pauseBtn, const SizedBox(width: 6), skipBtn],
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    return ref
        .watch(workoutLibraryProvider)
        .when(
          loading: () => const WorkoutFrame(
            title: 'Workout',
            children: [
              FormaStatus(
                kind: FormaStatusKind.loading,
                message: 'Opening workout…',
              ),
            ],
          ),
          error: (_, _) => WorkoutFrame(
            title: 'Workout',
            children: [
              FormaStatus(
                kind: FormaStatusKind.error,
                message: 'Could not open workout.',
                action: FormaButton(
                  label: 'Retry',
                  secondary: true,
                  onPressed: () => ref.invalidate(workoutLibraryProvider),
                ),
              ),
            ],
          ),
          data: (data) {
            final liveSession = data.active;
            if (liveSession != null) {
              cachedSession = liveSession;
              cachedCompletedSets = data.completedSets;
            }
            final s = liveSession ?? cachedSession;
            final completedSets = liveSession != null
                ? data.completedSets
                : cachedCompletedSets;
            if (s == null) {
              return WorkoutFrame(
                title: 'Workout',
                children: [
                  FormaStatus(
                    kind: FormaStatusKind.empty,
                    symbol: FormaSymbol.workouts,
                    message:
                        'No active workout. Pick a session from your plans.',
                    action: FormaButton(
                      label: 'Go to workouts',
                      onPressed: () => context.go('/workouts'),
                    ),
                  ),
                ],
              );
            }
            if (initialized != s.id && now != null) {
              initialized = s.id;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  act(() async {
                    await (await ref.read(workoutStoreProvider.future))
                        .updateDevice(s.id, now!);
                    if (mounted) await reconcileWorkoutDevice(ref, s.id);
                  });
                }
              });
            }
            final device = data.deviceState;
            final time = now;
            final left = device == null || time == null
                ? 0
                : device.remaining(time);
            final visibleExercises = s.template.exercises
                .where((e) => !s.skippedExerciseIds.contains(e.id))
                .toList();
            final skippedExercises = s.template.exercises
                .where((e) => s.skippedExerciseIds.contains(e.id))
                .toList();
            final totalSets =
                visibleExercises.fold<int>(0, (n, p) => n + p.sets.length) +
                completedSets
                    .where((f) => s.skippedExerciseIds.contains(f.exerciseId))
                    .length;
            final orderedSlots = [
              for (final exercise in visibleExercises)
                for (
                  var position = 0;
                  position < exercise.sets.length;
                  position++
                )
                  if (!completedSets.any(
                    (f) =>
                        f.exerciseId == exercise.id && f.position == position,
                  ))
                    setSlot(exercise.id, position),
            ];
            final nextSlot = orderedSlots.firstOrNull;
            final afterNextSlot = orderedSlots.length > 1
                ? orderedSlots[1]
                : null;
            final warning = ref.watch(workoutDeviceWarningProvider);
            final restActive =
                device != null && time != null && device.timerState != 'idle';

            return WorkoutFrame(
              compact: true,
              headerAction: editing
                  ? null
                  : FormaIconButton(
                      symbol: FormaSymbol.edit,
                      tooltip: 'Edit workout',
                      onPressed: busy ? null : () => beginEdit(data),
                    ),
              title:
                  'Time · ${workoutTime(device == null || time == null ? s.activeDurationMs : device.duration(time))}',
              action: !restActive && editing
                  ? null
                  : _animateFooter(
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (restActive)
                            _buildRestBanner(context, s, device, left),
                          if (!editing) ...[
                            if (restActive)
                              const SizedBox(height: FormaTokens.tileGap),
                            FormaButton(
                              label: 'Finish workout',
                              secondary: nextSlot != null,
                              onPressed: busy ? null : () => finish(data),
                            ),
                          ],
                        ],
                      ),
                    ),
              children: [
                if (!editing)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.template.title,
                        style: text.headlineLarge?.copyWith(
                          fontSize: 25,
                          fontFeatures: FormaText.figures,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Sets: ${completedSets.length} of $totalSets',
                        style: text.bodySmall?.copyWith(
                          color: palette.secondary,
                          fontFeatures: FormaText.figures,
                        ),
                      ),
                    ],
                  ),
                if (editing)
                  WorkoutDraftEditor(
                    key: ValueKey('active-draft-${editSource!.localRevision}'),
                    template: draft!,
                    minimumSets: {
                      for (final p in draft!.exercises)
                        p.id: editFacts
                            .where((f) => f.exerciseId == p.id)
                            .fold<int>(
                              1,
                              (n, f) => n > f.position + 1 ? n : f.position + 1,
                            ),
                    },
                    onCancel: () => setState(() => editing = false),
                    onSave: (value) async {
                      await (await ref.read(workoutStoreProvider.future))
                          .saveSessionDraft(editSource!, value, editFacts);
                      if (mounted) setState(() => editing = false);
                    },
                  )
                else ...[
                  for (var idx = 0; idx < visibleExercises.length; idx++)
                    _exercise(
                      data,
                      completedSets,
                      s,
                      visibleExercises[idx],
                      idx,
                      visibleExercises.length,
                      nextSlot,
                      afterNextSlot,
                    ),
                  if (skippedExercises.isNotEmpty)
                    FormaIsland(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Skipped',
                            style: text.titleSmall?.copyWith(
                              color: palette.secondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final ex in skippedExercises)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      ex.exercise.name,
                                      style: text.bodyMedium,
                                    ),
                                  ),
                                  FormaButton(
                                    label: 'Restore',
                                    compact: true,
                                    secondary: true,
                                    onPressed: busy
                                        ? null
                                        : () =>
                                              _exerciseAction(s, ex, 'restore'),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
                if (error != null)
                  FormaStatus(kind: FormaStatusKind.error, message: error!),
                if (warning != null)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(
                        FormaTokens.fieldRadius,
                      ),
                      border: Border.all(
                        color: FormaTokens.warning.withValues(alpha: 0.45),
                        width: 0.75,
                      ),
                    ),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        warning,
                        style: text.bodySmall?.copyWith(
                          color: FormaTokens.warning,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
  }

  Widget _exercise(
    WorkoutLibrary data,
    List<CompletedWorkoutSet> completedSets,
    WorkoutStart s,
    Prescription p,
    int index,
    int visibleCount,
    String? nextSlot,
    String? afterNextSlot,
  ) => FormaIsland(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FormaPress(
                child: InkWell(
                  onTap: () =>
                      showWorkoutExercise(context, p.exercise, allowAdd: false),
                  borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: FormaPalette.of(context).inset,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${index + 1}',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(fontFeatures: FormaText.figures),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            p.exercise.name,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            FormaPopupMenuButton<String>(
              tooltip: 'Exercise ${index + 1} actions',
              enabled: !busy,
              items: [
                const FormaMenuItem(
                  value: 'add_set',
                  label: 'Add set',
                  icon: FormaSymbol.plus,
                ),
                const FormaMenuItem(
                  value: 'replace',
                  label: 'Replace',
                  icon: FormaSymbol.search,
                ),
                if (index > 0)
                  const FormaMenuItem(
                    value: 'up',
                    label: 'Move up',
                    icon: FormaSymbol.arrowUp,
                  ),
                if (index < visibleCount - 1)
                  const FormaMenuItem(
                    value: 'down',
                    label: 'Move down',
                    icon: FormaSymbol.arrowDown,
                  ),
                const FormaMenuItem(
                  value: 'technique',
                  label: 'Technique',
                  icon: FormaSymbol.info,
                ),
                const FormaMenuItem(
                  value: 'skip',
                  label: 'Skip',
                  icon: FormaSymbol.trash,
                  destructive: true,
                ),
              ],
              onSelected: (action) => _exerciseAction(s, p, action),
            ),
          ],
        ),
        Text(
          'Completed ${completedSets.where((f) => f.exerciseId == p.id).length} of ${p.sets.length}${p.restMs == null || p.restMs == 0 ? '' : ' · rest ${workoutTime(p.restMs!)}'}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: FormaTokens.tileGap),
        for (var i = 0; i < p.sets.length; i++)
          ActualSetRow(
            key: _slotKeys.putIfAbsent(setSlot(p.id, i), GlobalKey.new),
            prescription: p,
            position: i,
            fact: completedSets
                .where((f) => f.exerciseId == p.id && f.position == i)
                .firstOrNull,
            previous: data.previousSets[setSlot(p.id, i)],
            enabled: !busy,
            next: setSlot(p.id, i) == nextSlot,
            onUndo: (fact) async {
              HapticFeedback.lightImpact();
              await (await ref.read(
                workoutStoreProvider.future,
              )).undoSet(fact, await ref.read(workoutDeviceProvider).sample());
              if (mounted) await reconcileWorkoutDevice(ref, s.id);
            },
            onSave: (actual, revision) async {
              HapticFeedback.mediumImpact();
              final wasNext = setSlot(p.id, i) == nextSlot;
              await (await ref.read(workoutStoreProvider.future)).completeSet(
                sessionId: s.id,
                exerciseId: p.id,
                position: i,
                actual: actual,
                expectedRevision: revision,
                time: await ref.read(workoutDeviceProvider).sample(),
              );
              if (!mounted) return;
              await reconcileWorkoutDevice(ref, s.id);
              if (wasNext && afterNextSlot != null) {
                _scrollToNextSlot(afterNextSlot);
              }
            },
          ),
      ],
    ),
  );
}

class ActualSetRow extends StatefulWidget {
  const ActualSetRow({
    required this.prescription,
    required this.position,
    required this.fact,
    required this.previous,
    required this.enabled,
    required this.onSave,
    required this.onUndo,
    this.next = false,
    super.key,
  });
  final Prescription prescription;
  final int position;
  final CompletedWorkoutSet? fact, previous;
  final bool enabled, next;
  final Future<void> Function(PlannedSet, int) onSave;
  final Future<void> Function(CompletedWorkoutSet) onUndo;
  @override
  State<ActualSetRow> createState() => _ActualSetRowState();
}

class _ActualSetRowState extends State<ActualSetRow> {
  bool busy = false;
  bool _editing = false;
  String? error;
  late PlannedSet _draft;
  late TextEditingController _loadC, _repsC, _durationC, _distanceC;

  @override
  void initState() {
    super.initState();
    _draft = widget.fact?.actual ?? widget.prescription.sets[widget.position];
    _loadC = TextEditingController();
    _repsC = TextEditingController();
    _durationC = TextEditingController();
    _distanceC = TextEditingController();
    _syncControllers();
  }

  void _syncControllers() {
    _loadC.text = quantityText(_draft.loadMg ?? _draft.assistanceMg, 1000000);
    _repsC.text = quantityText(_draft.reps, 1);
    _durationC.text = quantityText(_draft.durationMs, 1000);
    _distanceC.text = quantityText(_draft.distanceMm, 1000);
  }

  @override
  void didUpdateWidget(ActualSetRow old) {
    super.didUpdateWidget(old);
    final incoming =
        widget.fact?.actual ?? widget.prescription.sets[widget.position];
    final prevIncoming =
        old.fact?.actual ?? old.prescription.sets[old.position];
    if (!_editing &&
        jsonEncode(incoming.toJson()) != jsonEncode(prevIncoming.toJson())) {
      _draft = incoming;
      _syncControllers();
    }
  }

  @override
  void dispose() {
    _loadC.dispose();
    _repsC.dispose();
    _durationC.dispose();
    _distanceC.dispose();
    super.dispose();
  }

  PlannedSet _parseDraftFromControllers() {
    final kind = widget.prescription.exercise.kind;
    final timed =
        kind == ResultKind.duration || kind == ResultKind.durationDistance;
    if (!timed &&
        _repsC.text.trim().isNotEmpty &&
        !RegExp(r'^\d+$').hasMatch(_repsC.text.trim())) {
      throw const FormatException();
    }
    final parsed = PlannedSet(
      reps: timed ? null : parseQuantity(_repsC.text, 1),
      loadMg: kind == ResultKind.loadReps
          ? parseQuantity(_loadC.text, 1000000)
          : null,
      assistanceMg: kind == ResultKind.assistedReps
          ? parseQuantity(_loadC.text, 1000000)
          : null,
      durationMs: timed ? parseQuantity(_durationC.text, 1000) : null,
      distanceMm: kind == ResultKind.durationDistance
          ? parseQuantity(_distanceC.text, 1000)
          : null,
    );
    validateActual(parsed, kind);
    return parsed;
  }

  Future<void> _submitSave(PlannedSet candidate, int revision) async {
    if (busy || !widget.enabled) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      validateActual(candidate, widget.prescription.exercise.kind);
      await widget.onSave(candidate, revision);
      if (mounted) {
        setState(() {
          _draft = candidate;
          _syncControllers();
          _editing = false;
        });
      }
    } on FormatException {
      if (mounted) {
        setState(() {
          _editing = true;
          error = 'Check your numbers: reps must be whole numbers and values greater than zero.';
        });
      }
    } on ArgumentError {
      if (mounted) {
        setState(() {
          _editing = true;
          error = 'Enter required values for this set.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not save changes. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _submitUndo() async {
    if (busy || !widget.enabled || widget.fact == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.onUndo(widget.fact!);
      if (mounted) setState(() => _editing = false);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not undo set. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _scrubPill({
    required String label,
    required void Function(int ticks) onStep,
    required FormaPalette palette,
    required TextTheme text,
  }) {
    var accum = 0.0;
    return GestureDetector(
      onTap: widget.enabled && !busy
          ? () {
              FocusScope.of(context).unfocus();
              setState(() {
                _syncControllers();
                _editing = true;
                error = null;
              });
            }
          : null,
      onHorizontalDragStart: (_) => accum = 0,
      onHorizontalDragUpdate: widget.enabled && !busy
          ? (details) {
              accum += details.delta.dx;
              final ticks = (accum / 18).truncate();
              if (ticks != 0) {
                accum -= ticks * 18;
                HapticFeedback.selectionClick();
                onStep(ticks);
              }
            }
          : null,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          border: Border.all(color: palette.hairline, width: 0.5),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.titleSmall?.copyWith(fontFeatures: FormaText.figures),
        ),
      ),
    );
  }

  List<Widget> _valuePills(
    BuildContext context,
    FormaPalette palette,
    TextTheme text,
  ) {
    final kind = widget.prescription.exercise.kind;
    final timed =
        kind == ResultKind.duration || kind == ResultKind.durationDistance;
    final pills = <Widget>[];

    if (kind == ResultKind.loadReps || kind == ResultKind.assistedReps) {
      final isAssist = kind == ResultKind.assistedReps;
      final currentMg = isAssist ? _draft.assistanceMg : _draft.loadMg;
      pills.add(
        _scrubPill(
          label: currentMg == null
              ? (isAssist ? 'Assist —' : 'Weight —')
              : '${formaNumber(currentMg / 1000000)} kg${isAssist ? ' assist' : ''}',
          palette: palette,
          text: text,
          onStep: (ticks) {
            final next = ((currentMg ?? 0) + ticks * 2500000).clamp(
              0,
              999000000,
            );
            setState(() {
              _draft = PlannedSet(
                reps: _draft.reps,
                loadMg: isAssist ? _draft.loadMg : next,
                assistanceMg: isAssist ? next : _draft.assistanceMg,
                durationMs: _draft.durationMs,
                distanceMm: _draft.distanceMm,
              );
              _syncControllers();
            });
          },
        ),
      );
    }

    if (timed) {
      final currentMs = _draft.durationMs;
      pills.add(
        _scrubPill(
          label: currentMs == null
              ? 'Time —'
              : '${formaNumber(currentMs / 1000)} s',
          palette: palette,
          text: text,
          onStep: (ticks) {
            final next = ((currentMs ?? 0) + ticks * 5000).clamp(
              1000,
              86400000,
            );
            setState(() {
              _draft = PlannedSet(
                reps: _draft.reps,
                loadMg: _draft.loadMg,
                assistanceMg: _draft.assistanceMg,
                durationMs: next,
                distanceMm: _draft.distanceMm,
              );
              _syncControllers();
            });
          },
        ),
      );
    } else {
      final currentReps = _draft.reps;
      pills.add(
        _scrubPill(
          label: currentReps == null ? 'Reps —' : '$currentReps reps',
          palette: palette,
          text: text,
          onStep: (ticks) {
            final next = ((currentReps ?? 0) + ticks).clamp(1, 500);
            setState(() {
              _draft = PlannedSet(
                reps: next,
                loadMg: _draft.loadMg,
                assistanceMg: _draft.assistanceMg,
                durationMs: _draft.durationMs,
                distanceMm: _draft.distanceMm,
              );
              _syncControllers();
            });
          },
        ),
      );
    }

    if (kind == ResultKind.durationDistance) {
      final currentMm = _draft.distanceMm;
      pills.add(
        _scrubPill(
          label: currentMm == null
              ? 'Distance —'
              : '${formaNumber(currentMm / 1000)} m',
          palette: palette,
          text: text,
          onStep: (ticks) {
            final next = ((currentMm ?? 0) + ticks * 100000).clamp(
              1000,
              500000000,
            );
            setState(() {
              _draft = PlannedSet(
                reps: _draft.reps,
                loadMg: _draft.loadMg,
                assistanceMg: _draft.assistanceMg,
                durationMs: _draft.durationMs,
                distanceMm: next,
              );
              _syncControllers();
            });
          },
        ),
      );
    }

    return pills;
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.prescription.exercise.kind;
    final timed =
        kind == ResultKind.duration || kind == ResultKind.durationDistance;
    final done = widget.fact != null;
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: FormaTokens.rowGap),
      child: AnimatedContainer(
        duration: FormaMotion.duration(context, FormaMotion.press),
        curve: FormaMotion.curve,
        padding: const EdgeInsets.all(FormaTokens.tilePadding),
        decoration: BoxDecoration(
          color: palette.inset,
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          border: Border.all(
            color: widget.next && !done
                ? palette.accentText.withValues(alpha: 0.65)
                : palette.hairline,
            width: widget.next && !done ? 0.75 : 0.5,
          ),
        ),
        child: done && !_editing
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: palette.tint,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: FormaIcon(
                          FormaSymbol.check,
                          size: 15,
                          color: palette.accentText,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            FormaTokens.fieldRadius,
                          ),
                          onTap: widget.enabled && !busy
                              ? () {
                                  FocusScope.of(context).unfocus();
                                  setState(() {
                                    _syncControllers();
                                    _editing = true;
                                    error = null;
                                  });
                                }
                              : null,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Set ${widget.position + 1}',
                                  style: text.bodySmall?.copyWith(
                                    color: palette.secondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.fact!.actual.summary(kind),
                                  style: text.titleSmall?.copyWith(
                                    fontFeatures: FormaText.figures,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Undo set ${widget.position + 1}',
                        onPressed: widget.enabled && !busy ? _submitUndo : null,
                        icon: FormaIcon(
                          FormaSymbol.clear,
                          size: 18,
                          color: palette.secondary,
                        ),
                      ),
                    ],
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error!,
                        style: TextStyle(color: palette.errorText),
                      ),
                    ),
                  ],
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Set ${widget.position + 1}${done
                              ? ' · done'
                              : widget.next
                              ? ' · next'
                              : ''}',
                          style: text.bodySmall!.copyWith(
                            color: done
                                ? palette.accentText
                                : palette.secondary,
                            fontWeight: widget.next || done
                                ? FontWeight.w600
                                : null,
                          ),
                        ),
                      ),
                      if (widget.previous != null && !done)
                        Text(
                          'prev: ${widget.previous!.actual.summary(kind)}',
                          style: text.labelSmall?.copyWith(
                            color: palette.secondary,
                            fontFeatures: FormaText.figures,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FormaAnimatedSize(
                    alignment: Alignment.topCenter,
                    duration: FormaMotion.duration(context, FormaMotion.press),
                    curve: FormaMotion.curve,
                    child: _editing
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (kind == ResultKind.loadReps ||
                                  kind == ResultKind.assistedReps)
                                QuantityControl(
                                  label: kind == ResultKind.loadReps
                                      ? 'Weight, kg'
                                      : 'Assist, kg',
                                  controller: _loadC,
                                  step: 2500000,
                                  scale: 1000000,
                                  compact: true,
                                ),
                              if (timed) ...[
                                if (kind == ResultKind.loadReps ||
                                    kind == ResultKind.assistedReps)
                                  const SizedBox(height: 8),
                                QuantityControl(
                                  label: 'Time, s',
                                  controller: _durationC,
                                  step: 5000,
                                  scale: 1000,
                                  minimum: 1,
                                  compact: true,
                                ),
                              ] else ...[
                                if (kind == ResultKind.loadReps ||
                                    kind == ResultKind.assistedReps)
                                  const SizedBox(height: 8),
                                QuantityControl(
                                  label: 'Reps',
                                  controller: _repsC,
                                  step: 1,
                                  scale: 1,
                                  minimum: 1,
                                  compact: true,
                                ),
                              ],
                              if (kind == ResultKind.durationDistance) ...[
                                const SizedBox(height: 8),
                                QuantityControl(
                                  label: 'Distance, m',
                                  controller: _distanceC,
                                  step: 100000,
                                  scale: 1000,
                                  minimum: 1,
                                  compact: true,
                                ),
                              ],
                            ],
                          )
                        : FormaChipRow(
                            children: _valuePills(context, palette, text),
                          ),
                  ),
                  const SizedBox(height: FormaTokens.tileGap),
                  if (_editing)
                    FormaActionGroup(
                      labels: [done ? 'Save' : 'Log set', 'Cancel'],
                      children: [
                        FormaButton(
                          label: done ? 'Save' : 'Log set',
                          compact: true,
                          loading: busy,
                          onPressed: widget.enabled && !busy
                              ? () {
                                  try {
                                    final parsed = _parseDraftFromControllers();
                                    _submitSave(
                                      parsed,
                                      widget.fact?.localRevision ?? 0,
                                    );
                                  } on FormatException {
                                    setState(
                                      () => error = 'Check your numbers: reps must be whole numbers and values greater than zero.',
                                    );
                                  } on ArgumentError {
                                    setState(
                                      () => error =
                                          'Enter required values for this set.',
                                    );
                                  }
                                }
                              : null,
                        ),
                        FormaButton(
                          label: 'Cancel',
                          compact: true,
                          secondary: true,
                          onPressed: busy
                              ? null
                              : () => setState(() {
                                  _draft =
                                      widget.fact?.actual ??
                                      widget.prescription.sets[widget.position];
                                  _syncControllers();
                                  _editing = false;
                                  error = null;
                                }),
                        ),
                      ],
                    )
                  else
                    Tooltip(
                      message: 'Confirm set ${widget.position + 1}',
                      child: Semantics(
                        label: 'Confirm set ${widget.position + 1}',
                        child: FormaButton(
                          label: 'Log set',
                          secondary: !widget.next,
                          loading: busy,
                          onPressed: widget.enabled && !busy
                              ? () => _submitSave(_draft, 0)
                              : null,
                        ),
                      ),
                    ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error!,
                        style: TextStyle(color: palette.errorText),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class WorkoutResultHeader extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final skippedSet = session.skippedExerciseIds.toSet();
    final total = session.template.exercises
        .where((p) => !skippedSet.contains(p.id))
        .fold<int>(0, (n, p) => n + p.sets.length);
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
          '${session.template.title} · ${formaDateLabel(session.day, DateTime.now(), withRelative: false)}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 26),
        FormaActionGroup(
          minimumWidth: 96,
          children: [
            _stat(context, workoutTime(durationMs), 'duration'),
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
    return jsonEncode(orig.toJson()) !=
        jsonEncode(widget.session.template.toJson());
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

final workoutFactsProvider = FutureProvider.autoDispose
    .family<List<CompletedWorkoutSet>, String>((ref, id) async {
      final store = await ref.watch(workoutStoreProvider.future);
      return store.sessionFacts(id);
    });

class WorkoutSummaryPage extends ConsumerWidget {
  const WorkoutSummaryPage({required this.id, super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final library = ref.watch(workoutLibraryProvider);
    final facts = ref.watch(workoutFactsProvider(id));

    return library.when(
      loading: () => const WorkoutFrame(
        title: 'Summary',
        children: [
          FormaStatus(
            kind: FormaStatusKind.loading,
            message: 'Opening summary…',
          ),
        ],
      ),
      error: (_, _) => WorkoutFrame(
        title: 'Summary',
        children: [
          FormaStatus(
            kind: FormaStatusKind.error,
            message: 'Could not open workout.',
            action: FormaButton(
              label: 'Retry',
              secondary: true,
              onPressed: () => ref.invalidate(workoutLibraryProvider),
            ),
          ),
        ],
      ),
      data: (data) {
        final s = data.history.where((s) => s.id == id).firstOrNull;
        if (s == null) {
          return const WorkoutFrame(
            title: 'Summary',
            children: [
              FormaStatus(
                kind: FormaStatusKind.empty,
                message: 'Workout unavailable.',
              ),
            ],
          );
        }
        final statusLabel = switch (s.status) {
          'abandoned' => 'Stopped',
          'partial' => 'Partially completed',
          _ => 'Completed',
        };

        return WorkoutFrame(
          title: 'Summary',
          action: FormaButton(
            label: 'Done',
            onPressed: () => context.go('/workouts'),
          ),
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: palette.tint,
                  borderRadius: BorderRadius.circular(FormaTokens.chipRadius),
                ),
                child: Text(
                  statusLabel,
                  style: text.labelMedium?.copyWith(
                    color: palette.accentText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            facts.when(
              loading: () => const FormaStatus(
                kind: FormaStatusKind.loading,
                message: 'Loading sets…',
              ),
              error: (_, _) => FormaStatus(
                kind: FormaStatusKind.error,
                message: 'Could not load completed sets.',
                action: FormaButton(
                  label: 'Retry',
                  secondary: true,
                  onPressed: () => ref.invalidate(workoutFactsProvider(id)),
                ),
              ),
              data: (all) {
                final byExercise = <String, List<CompletedWorkoutSet>>{};
                for (final f in all) {
                  byExercise.putIfAbsent(f.exerciseId, () => []).add(f);
                }
                for (final list in byExercise.values) {
                  list.sort((a, b) => a.position.compareTo(b.position));
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WorkoutResultHeader(
                      session: s,
                      count: all.length,
                      durationMs: s.activeDurationMs,
                      tonnageMg: workoutTonnage(all),
                      incompleteTonnage: all.any((f) => f.incompleteLoad),
                    ),
                    if (s.difficulty != null || s.note?.isNotEmpty == true) ...[
                      const SizedBox(height: 16),
                      FormaIsland(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (s.difficulty != null)
                              Text(
                                'Feeling · ${s.difficulty}',
                                style: text.titleSmall,
                              ),
                            if (s.note?.isNotEmpty == true) ...[
                              if (s.difficulty != null)
                                const SizedBox(height: 6),
                              Text(s.note!, style: text.bodyMedium),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (all.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      for (final p in s.template.exercises)
                        if (byExercise.containsKey(p.id)) ...[
                          FormaIsland(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(p.exercise.name, style: text.titleSmall),
                                const SizedBox(height: 8),
                                for (final setFact in byExercise[p.id]!)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      children: [
                                        Text(
                                          'Set ${setFact.position + 1}',
                                          style: text.bodySmall?.copyWith(
                                            color: palette.secondary,
                                            fontFeatures: FormaText.figures,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            setFact.actual.summary(
                                              p.exercise.kind,
                                            ),
                                            textAlign: TextAlign.end,
                                            style: text.bodyMedium?.copyWith(
                                              fontWeight: FontWeight.w500,
                                              fontFeatures: FormaText.figures,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                    ],
                  ],
                );
              },
            ),
          ],
        );
      },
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
