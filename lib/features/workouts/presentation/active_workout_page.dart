import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../core/time/clock.dart';
import '../../../design_system/design_system.dart';
import '../application/workout_device.dart';
import '../application/workout_provider.dart';
import '../domain/workout_plan.dart';
import 'active_workout_timer.dart';
import 'actual_set_row.dart';
import 'add_to_program_sheet.dart';
import 'workout_draft.dart';
import 'workout_finish_page.dart';
import 'workout_frame.dart';

export 'active_workout_timer.dart';
export 'actual_set_row.dart';
export 'workout_finish_page.dart';
export 'workout_summary_page.dart';

class ActiveWorkoutPage extends ConsumerStatefulWidget {
  const ActiveWorkoutPage({super.key});
  @override
  ConsumerState<ActiveWorkoutPage> createState() => _ActiveWorkoutPageState();
}

class _ActiveWorkoutPageState extends ConsumerState<ActiveWorkoutPage> {
  final ValueNotifier<DeviceTime?> _time = ValueNotifier<DeviceTime?>(null);
  String? _initializedSessionId;
  bool _initializing = false;
  String? error;
  bool editing = false;
  WorkoutStart? editSource;
  SessionTemplate? draft;
  List<CompletedWorkoutSet> editFacts = [];
  bool busy = false;
  WorkoutStart? cachedSession;
  List<CompletedWorkoutSet> cachedCompletedSets = const [];
  final _slotKeys = <String, GlobalKey>{};

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  void _maybeInitializeDevice(String sessionId, DeviceTime sample) {
    if (_initializedSessionId == sessionId || _initializing) return;
    _initializing = true;
    unawaited(_initializeDevice(sessionId, sample));
  }

  Future<void> _initializeDevice(String sessionId, DeviceTime sample) async {
    try {
      final store = await ref.read(workoutStoreProvider.future);
      await store.updateDevice(sessionId, sample);
      if (!mounted) return;
      _initializedSessionId = sessionId;
      await reconcileWorkoutDevice(ref, sessionId);
    } on StaleWorkoutEdit {
      if (mounted) {
        setState(
          () => error = 'This workout or program changed. Reopen the latest data and try again.',
        );
      }
    } catch (_) {
      // Leave _initializedSessionId unset so subsequent clock samples can retry.
      if (mounted) {
        ref
            .read(workoutDeviceWarningProvider.notifier)
            .set('Could not update rest timer state. Please try again.');
      }
    } finally {
      _initializing = false;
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
      unawaited(
        Scrollable.ensureVisible(
          slotContext,
          alignment: 0.25,
          duration: FormaMotion.duration(context, FormaMotion.press),
          curve: FormaMotion.curve,
        ),
      );
    });
  }

  Future<void> finish(WorkoutLibrary data) async {
    final s = data.active!;
    final device = ref.read(workoutDeviceStateProvider(s.id)).value;
    final sample = _time.value;
    final progress = workoutSetProgress(s, data.completedSets);
    final result = await context.push<bool>(
      '/workouts/finish',
      extra: FinishWorkoutArgs(
        session: s,
        count: progress.completed,
        durationMs: device == null || sample == null
            ? s.activeDurationMs
            : device.duration(sample),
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
            final skippedSet = s.skippedExerciseIds.toSet();
            final visibleExercises = s.template.exercises
                .where((e) => !skippedSet.contains(e.id))
                .toList();
            final skippedExercises = s.template.exercises
                .where((e) => skippedSet.contains(e.id))
                .toList();
            final progress = workoutSetProgress(s, completedSets);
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

            void onBack() => context.canPop()
                ? Navigator.of(context).maybePop()
                : context.go('/workouts');

            return ActiveWorkoutTicker(
              key: ValueKey('ticker-${s.id}'),
              sessionId: s.id,
              time: _time,
              onSample: (sample) => _maybeInitializeDevice(s.id, sample),
              onError: (message) {
                if (mounted && error != message) {
                  setState(() => error = message);
                }
              },
              child: Scaffold(
                backgroundColor: palette.background,
                body: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          FormaTokens.screenPadding,
                          8,
                          FormaTokens.screenPadding,
                          4,
                        ),
                        child: Row(
                          children: [
                            FormaIconButton(
                              symbol: FormaSymbol.back,
                              tooltip: 'Back',
                              onPressed: onBack,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ActiveWorkoutElapsedLabel(
                                sessionId: s.id,
                                fallbackDurationMs: s.activeDurationMs,
                                time: _time,
                              ),
                            ),
                            if (!editing)
                              FormaIconButton(
                                symbol: FormaSymbol.edit,
                                tooltip: 'Edit workout',
                                onPressed: busy ? null : () => beginEdit(data),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(
                            FormaTokens.screenPadding,
                            8,
                            FormaTokens.screenPadding,
                            FormaTokens.screenPadding + 24,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!editing) ...[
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
                                      'Sets: ${progress.completed} of ${progress.total}',
                                      style: text.bodySmall?.copyWith(
                                        color: palette.secondary,
                                        fontFeatures: FormaText.figures,
                                      ),
                                    ),
                                  ],
                                ),
                                gap(),
                              ],
                              if (editing) ...[
                                WorkoutDraftEditor(
                                  key: ValueKey(
                                    'active-draft-${editSource!.localRevision}',
                                  ),
                                  template: draft!,
                                  minimumSets: {
                                    for (final p in draft!.exercises)
                                      p.id: editFacts
                                          .where((f) => f.exerciseId == p.id)
                                          .fold<int>(
                                            1,
                                            (n, f) => n > f.position + 1
                                                ? n
                                                : f.position + 1,
                                          ),
                                  },
                                  onCancel: () =>
                                      setState(() => editing = false),
                                  onSave: (value) async {
                                    await (await ref.read(
                                      workoutStoreProvider.future,
                                    )).saveSessionDraft(
                                      editSource!,
                                      value,
                                      editFacts,
                                    );
                                    if (mounted) {
                                      setState(() => editing = false);
                                    }
                                  },
                                ),
                                gap(),
                              ] else ...[
                                for (
                                  var idx = 0;
                                  idx < visibleExercises.length;
                                  idx++
                                ) ...[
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
                                  gap(),
                                ],
                                if (skippedExercises.isNotEmpty) ...[
                                  FormaIsland(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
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
                                            padding: const EdgeInsets.only(
                                              bottom: 6,
                                            ),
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
                                                      : () => _exerciseAction(
                                                          s,
                                                          ex,
                                                          'restore',
                                                        ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  gap(),
                                ],
                              ],
                              if (error != null) ...[
                                FormaStatus(
                                  kind: FormaStatusKind.error,
                                  message: error!,
                                ),
                                gap(),
                              ],
                              if (warning != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: palette.surface,
                                    borderRadius: BorderRadius.circular(
                                      FormaTokens.fieldRadius,
                                    ),
                                    border: Border.all(
                                      color: FormaTokens.warning.withValues(
                                        alpha: 0.45,
                                      ),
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
                                gap(),
                              ],
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          FormaTokens.screenPadding,
                          8,
                          FormaTokens.screenPadding,
                          FormaTokens.screenPadding,
                        ),
                        child: ActiveWorkoutRestFooter(
                          session: s,
                          time: _time,
                          editing: editing,
                          busy: busy,
                          hasNextSlot: nextSlot != null,
                          onTimer: ({state, remaining}) =>
                              timer(s, state: state, remaining: remaining),
                          onFinish: () => unawaited(finish(data)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
          'Completed ${completedSets.where((f) => f.exerciseId == p.id).length} of ${p.sets.length}${p.restMs == null || p.restMs == 0 ? '' : ' · rest ${formaTime(p.restMs!)}'}',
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
              unawaited(HapticFeedback.lightImpact());
              await (await ref.read(
                workoutStoreProvider.future,
              )).undoSet(fact, await ref.read(workoutDeviceProvider).sample());
              if (mounted) await reconcileWorkoutDevice(ref, s.id);
            },
            onSave: (actual, revision) async {
              unawaited(HapticFeedback.mediumImpact());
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
