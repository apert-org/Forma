import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../core/time/clock.dart';
import '../../../design_system/design_system.dart';
import '../../assistant/presentation/assistant_sheet.dart';
import '../application/workout_provider.dart';
import '../domain/workout_plan.dart';
import 'workout_controls.dart';
import 'workout_draft.dart';
import 'workout_frame.dart';

class NewProgramOnDay {
  const NewProgramOnDay(this.day);
  final String day;
}

class EditProgramOnDay {
  const EditProgramOnDay(this.program, this.day);
  final WorkoutProgram program;
  final String day;
}

class ProgramEditorPage extends ConsumerStatefulWidget {
  const ProgramEditorPage({
    this.program,
    this.initialExercise,
    this.initialExercises = const [],
    this.initialDay,
    super.key,
  });
  final ExerciseSnapshot? initialExercise;
  final List<ExerciseSnapshot> initialExercises;
  final String? initialDay;
  final WorkoutProgram? program;
  @override
  ConsumerState<ProgramEditorPage> createState() => _ProgramEditorPageState();
}

class _ProgramEditorPageState extends ConsumerState<ProgramEditorPage> {
  late final programTitle = TextEditingController(
    text: widget.program?.current.title ?? '',
  );
  late int activeWeekday;
  late final Map<int, SessionTemplate> daySessions;
  final Map<String, SessionTemplate> _sourceTemplates = {};
  final Map<int, String> _daySourceIds = {};
  final List<SessionTemplate> unscheduledSessions = [];
  final draftKeys = <int, GlobalKey<WorkoutDraftEditorState>>{};
  final ScrollController _scroll = ScrollController();
  // 0: choose a method, 1: week overview, 2: edit one day.
  late int step;
  bool _stepForward = true;
  bool isSaving = false;
  bool agentBusy = false;
  bool isDirty = false;
  bool accepted = false;
  String? saveError;

  @override
  void initState() {
    super.initState();
    programTitle.addListener(() {
      if (programTitle.text != (widget.program?.current.title ?? '')) {
        if (!isDirty && mounted) setState(() => isDirty = true);
      }
    });
    if (widget.program != null && widget.initialDay != null) {
      step = 2;
    } else {
      step = widget.program != null ? 1 : 0;
    }
    if (widget.initialExercise != null || widget.initialExercises.isNotEmpty) {
      step = 2;
    }
    daySessions = {
      for (var d = 1; d <= 7; d++)
        d: SessionTemplate(
          id: ref.read(idGeneratorProvider).next(),
          title: '',
          weekdays: [d],
          exercises: [],
        ),
    };

    if (widget.program != null && widget.program!.current.sessions.isNotEmpty) {
      for (final s in widget.program!.current.sessions) {
        if (s.weekdays.isEmpty) {
          if (s.exercises.isNotEmpty) unscheduledSessions.add(s);
          continue;
        }
        _sourceTemplates[s.id] = s;
        for (final w in s.weekdays) {
          if (w >= 1 && w <= 7) {
            _daySourceIds[w] = s.id;
            daySessions[w] = SessionTemplate(
              id: s.id,
              title: s.title,
              weekdays: [w],
              exercises: s.exercises,
            );
          }
        }
      }
      final hasScheduled = widget.program!.current.sessions.any(
        (s) => s.weekdays.any((w) => w >= 1 && w <= 7),
      );
      if (widget.initialDay != null) {
        activeWeekday = parseDay(widget.initialDay!).weekday;
      } else if (!hasScheduled && unscheduledSessions.isNotEmpty) {
        final first = unscheduledSessions.removeAt(0);
        _sourceTemplates[first.id] = first;
        _daySourceIds[1] = first.id;
        daySessions[1] = SessionTemplate(
          id: first.id,
          title: first.title,
          weekdays: const [1],
          exercises: first.exercises,
        );
        activeWeekday = 1;
      } else {
        activeWeekday =
            widget.program!.current.sessions
                .expand((s) => s.weekdays)
                .where((w) => w >= 1 && w <= 7)
                .firstOrNull ??
            1;
      }
    } else {
      activeWeekday = widget.initialDay != null
          ? parseDay(widget.initialDay!).weekday
          : 1;
      final initialExercises = [
        ...widget.initialExercises,
        if (widget.initialExercise != null) widget.initialExercise!,
      ];
      if (initialExercises.isNotEmpty) {
        daySessions[activeWeekday] = SessionTemplate(
          id: ref.read(idGeneratorProvider).next(),
          title: '',
          weekdays: [activeWeekday],
          exercises: [
            for (final e in initialExercises)
              Prescription(
                id: ref.read(idGeneratorProvider).next(),
                exercise: e,
                sets: [PlannedSet.defaultFor(e.kind)],
              ),
          ],
        );
      }
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    programTitle.dispose();
    super.dispose();
  }

  void _resetScroll() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _syncCurrentDay() {
    final key = draftKeys[activeWeekday];
    final current = key?.currentState?.buildTemplate();
    if (current != null) {
      daySessions[activeWeekday] = current.copyWith(weekdays: [activeWeekday]);
    }
  }

  bool _captureDay() {
    try {
      final draft = draftKeys[activeWeekday]?.currentState;
      if (draft?.dirty == true) isDirty = true;
      _syncCurrentDay();
      return true;
    } on FormatException {
      setState(() => saveError = 'Check the set values before continuing.');
      return false;
    } on ArgumentError {
      setState(() => saveError = 'Check the set values before continuing.');
      return false;
    }
  }

  void _selectWeekday(int day) {
    FocusScope.of(context).unfocus();
    if (!_captureDay()) return;
    setState(() {
      _stepForward = true;
      activeWeekday = day;
      step = 2;
      saveError = null;
    });
  }

  Future<void> _clearDay(int day) async {
    if (isSaving) return;
    final confirmed = await showFormaConfirmDialog(
      context: context,
      title: 'Clear day?',
      message:
          'Remove exercises from ${formaWeekdays[day - 1]}? Other days will be kept.',
      confirmLabel: 'Clear day',
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _daySourceIds.remove(day);
      daySessions[day] = SessionTemplate(
        id: ref.read(idGeneratorProvider).next(),
        title: '',
        weekdays: [day],
        exercises: [],
      );
      draftKeys.remove(day);
      isDirty = true;
    });
  }

  Future<void> _repeatDay() async {
    if (isSaving) return;
    if (!_captureDay()) return;
    final source = daySessions[activeWeekday]!;
    if (source.exercises.isEmpty) return;
    final occupied = <int>{
      for (var d = 1; d <= 7; d++)
        if (daySessions[d]!.exercises.isNotEmpty) d,
    };
    final selected = <int>{};
    final targets = await showModalBottomSheet<Set<int>>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      sheetAnimationStyle: FormaMotion.overlayStyle(context),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, update) => FormaSheetBody(
          title: 'Repeat on other days',
          action: FormaButton(
            label: 'Copy workout',
            onPressed: selected.isEmpty
                ? null
                : () => Navigator.of(
                    sheetCtx,
                    rootNavigator: true,
                  ).pop({...selected}),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${formaWeekdays[activeWeekday - 1]}\'s workout will replace exercises on the selected days. Changes apply when you save the program.',
              ),
              const SizedBox(height: 14),
              FormaWeekdayPicker(
                selected: selected,
                marked: occupied,
                onSelected: (day) {
                  if (day != activeWeekday) {
                    HapticFeedback.selectionClick();
                    update(
                      () => selected.contains(day)
                          ? selected.remove(day)
                          : selected.add(day),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || targets == null || targets.isEmpty) return;

    final overwriteDays =
        targets
            .where(
              (d) => d != activeWeekday && daySessions[d]!.exercises.isNotEmpty,
            )
            .toList()
          ..sort();
    if (overwriteDays.isNotEmpty) {
      final confirm = await showFormaConfirmDialog(
        context: context,
        title: 'Replace workout?',
        message:
            'These days already have exercises: ${overwriteDays.map((d) => formaWeekdays[d - 1]).join(', ')}. Replace them?',
        confirmLabel: 'Replace',
      );
      if (confirm != true || !mounted) return;
    }

    setState(() {
      final ids = ref.read(idGeneratorProvider);
      for (final day in targets.where((d) => d != activeWeekday)) {
        _daySourceIds.remove(day);
        daySessions[day] = SessionTemplate(
          id: ids.next(),
          title: source.title,
          weekdays: [day],
          exercises: [
            for (final e in source.exercises)
              Prescription(
                id: ids.next(),
                exercise: e.exercise,
                sets: e.sets,
                restMs: e.restMs,
                stepKind: e.stepKind,
              ),
          ],
        );
        draftKeys.remove(day);
      }
      isDirty = true;
    });
  }

  /// Preserves shared multi-day template IDs for unchanged weekdays.
  List<SessionTemplate> _buildValidatedSessions(
    String programTitleText,
    List<SessionTemplate> activeSessions,
  ) {
    final ids = ref.read(idGeneratorProvider);
    final result = <SessionTemplate>[];
    final groupedBySource = <String, List<SessionTemplate>>{};
    final standaloneDays = <SessionTemplate>[];

    for (final s in activeSessions) {
      final day = s.weekdays.first;
      final dTitle = s.title.trim().isNotEmpty
          ? s.title.trim()
          : (activeSessions.length == 1
                ? programTitleText
                : formaWeekdays[day - 1]);
      final normalized = SessionTemplate(
        id: s.id,
        title: dTitle,
        weekdays: [day],
        exercises: s.exercises,
      );
      final sourceId = _daySourceIds[day];
      if (sourceId != null && sourceId == s.id) {
        groupedBySource.putIfAbsent(sourceId, () => []).add(normalized);
      } else {
        standaloneDays.add(normalized);
      }
    }

    for (final entry in groupedBySource.entries) {
      final sourceId = entry.key;
      final original = _sourceTemplates[sourceId];
      final buckets = <SessionTemplate>[];
      final bucketDays = <List<int>>[];

      for (final session in entry.value) {
        final matchIndex = buckets.indexWhere(
          (b) =>
              b.title == session.title &&
              b.copyWith(weekdays: const []) ==
                  session.copyWith(weekdays: const []),
        );
        if (matchIndex >= 0) {
          bucketDays[matchIndex].add(session.weekdays.first);
        } else {
          buckets.add(session);
          bucketDays.add([session.weekdays.first]);
        }
      }

      var ownerIndex = 0;
      if (original != null) {
        final exactOriginalIndex = buckets.indexWhere(
          (b) =>
              b.title == original.title &&
              b.copyWith(id: original.id, weekdays: original.weekdays) ==
                  original,
        );
        if (exactOriginalIndex >= 0) ownerIndex = exactOriginalIndex;
      }

      for (var i = 0; i < buckets.length; i++) {
        final weekdays = bucketDays[i]..sort();
        final validated = buckets[i].copyWith(
          id: i == ownerIndex ? sourceId : ids.next(),
          weekdays: weekdays,
        );
        validated.validate();
        result.add(validated);
      }
    }

    for (final s in standaloneDays) {
      s.validate();
      result.add(s);
    }

    for (final s in unscheduledSessions) {
      s.validate();
      result.add(s);
    }
    return result;
  }

  Future<void> _saveProgram() async {
    if (isSaving) return;
    FocusScope.of(context).unfocus();
    if (!_captureDay()) return;

    final activeSessions = <SessionTemplate>[
      for (var d = 1; d <= 7; d++)
        if (daySessions[d]!.exercises.isNotEmpty) daySessions[d]!,
    ];

    if (activeSessions.isEmpty && unscheduledSessions.isEmpty) {
      setState(() {
        saveError = 'Select at least one weekday and add exercises.';
      });
      return;
    }

    setState(() {
      isSaving = true;
      saveError = null;
    });

    try {
      final pTitle = programTitle.text.trim().isNotEmpty
          ? programTitle.text.trim()
          : (activeSessions.length == 1 &&
                    activeSessions.first.title.trim().isNotEmpty
                ? activeSessions.first.title.trim()
                : 'Program');

      final validatedSessions = _buildValidatedSessions(pTitle, activeSessions);

      final today = diaryDate(ref.read(clockProvider).nowUtc().toLocal());
      final currentEffective = widget.program?.current.effectiveFrom;
      final effectiveFrom =
          currentEffective != null && today.compareTo(currentEffective) < 0
          ? currentEffective
          : today;
      final store = await ref.read(workoutStoreProvider.future);
      final p = await store.saveProgram(
        id: widget.program?.id,
        expectedRevision: widget.program?.localRevision ?? 0,
        standalone: false,
        title: pTitle,
        sessions: validatedSessions,
        effectiveFrom: effectiveFrom,
      );
      if (widget.program == null) {
        final current = await store.load();
        if (current.selectedProgramId == null) {
          await store.selectProgram(p.id);
        }
      }
      if (!mounted) return;
      setState(() => accepted = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.program == null) {
          context.pushReplacement('/workouts/program/${p.id}');
        } else {
          context.pop();
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          saveError = 'Could not save program. Check your entries or reopen the latest version if there is a conflict. Your edits are still here.';
          isSaving = false;
        });
      }
    }
  }

  void _toWeek() {
    if (isSaving) return;
    FocusScope.of(context).unfocus();
    if (!_captureDay()) return;
    setState(() {
      _stepForward = false;
      step = 1;
      saveError = null;
    });
  }

  void _toMethod() {
    if (isSaving) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _stepForward = false;
      step = 0;
      saveError = null;
    });
  }

  Future<void> _withAgent() async {
    if (agentBusy) return;
    setState(() {
      agentBusy = true;
      saveError = null;
    });
    try {
      final store = await ref.read(workoutStoreProvider.future);
      final before = {
        for (final p in (await store.load()).programs) p.id: p.localRevision,
      };
      if (!mounted) return;
      await showAssistant(
        context,
        prompt: widget.program == null
            ? 'Help me build a workout program. First ask about my goal, experience, equipment, and preferred days.'
            : 'Help me update my saved program "${widget.program!.current.title}".',
      );
      if (!mounted) return;
      final changed = (await store.load()).programs
          .where(
            (p) => widget.program == null
                ? !before.containsKey(p.id)
                : p.id == widget.program!.id && p.localRevision != before[p.id],
          )
          .firstOrNull;
      if (!mounted || changed == null) return;
      setState(() => accepted = true);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      context.pushReplacement('/workouts/program/${changed.id}');
    } catch (_) {
      if (mounted) {
        setState(() => saveError = 'Could not open program. Please try again.');
      }
    } finally {
      if (mounted) setState(() => agentBusy = false);
    }
  }

  Widget _methodChoice(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = FormaPalette.of(context);
    return Column(
      key: const ValueKey('step-0'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Text('How should we start?', style: t.headlineMedium),
        const SizedBox(height: 12),
        Text(
          'Choose the option that works best for you.',
          style: t.bodyMedium?.copyWith(color: p.secondary),
        ),
        const SizedBox(height: 28),
        FormaIsland(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FormaIcon(FormaSymbol.workouts, size: 32, color: p.accentText),
              const SizedBox(height: 20),
              Text('Tailored to your goal', style: t.titleLarge),
              const SizedBox(height: 8),
              Text(
                'The assistant will ask about your setup and draft a plan for you to review and save.',
                style: t.bodyMedium?.copyWith(color: p.secondary),
              ),
              const SizedBox(height: 24),
              FormaButton(
                label: 'Build with AI',
                loading: agentBusy,
                onPressed: _withAgent,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (saveError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Semantics(
              liveRegion: true,
              child: Text(saveError!, style: TextStyle(color: p.errorText)),
            ),
          ),
        FormaButton(
          label: 'Build manually',
          secondary: true,
          leading: const FormaIcon(FormaSymbol.compose),
          onPressed: () => setState(() {
            _stepForward = true;
            step = 1;
          }),
        ),
      ],
    );
  }

  Widget _week(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = FormaPalette.of(context);
    return Column(
      key: const ValueKey('step-1'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormaField(label: 'Program name', controller: programTitle),
        const SizedBox(height: 18),
        Text('Your week', style: t.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Select a day to add or edit a workout.',
          style: t.bodyMedium?.copyWith(color: p.secondary),
        ),
        const SizedBox(height: 14),
        for (var day = 1; day <= 7; day++) ...[
          () {
            final session = daySessions[day]!;
            final hasExercises = session.exercises.isNotEmpty;
            final setsCount = session.exercises.fold<int>(
              0,
              (sum, e) => sum + e.sets.length,
            );
            final muscles = session.exercises
                .expand((e) => e.exercise.muscles)
                .toSet()
                .take(2)
                .join(', ');
            final summary = hasExercises
                ? [
                    if (session.title.trim().isNotEmpty) session.title.trim(),
                    '${exerciseCount(session.exercises.length)} · ${setCount(setsCount)}',
                    if (muscles.isNotEmpty) muscles,
                  ].join(' · ')
                : 'Rest · add workout';

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FormaCard(
                padding: const EdgeInsets.all(16),
                onTap: isSaving ? null : () => _selectWeekday(day),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(formaWeekdays[day - 1], style: t.titleSmall),
                          const SizedBox(height: 4),
                          Text(
                            summary,
                            style: t.bodySmall?.copyWith(
                              color: p.secondary,
                              fontFeatures: FormaText.figures,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    FormaIcon(
                      hasExercises ? FormaSymbol.next : FormaSymbol.plus,
                      color: p.accentText,
                    ),
                  ],
                ),
              ),
            );
          }(),
        ],
        if (unscheduledSessions.isNotEmpty) ...[
          const SizedBox(height: 8),
          FormaIsland(
            wash: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Unscheduled', style: t.titleSmall),
                const SizedBox(height: 4),
                for (final s in unscheduledSessions)
                  Text(
                    '${s.title.isEmpty ? 'Workout' : s.title} · ${exerciseCount(s.exercises.length)}',
                    style: t.bodySmall?.copyWith(color: p.secondary),
                  ),
              ],
            ),
          ),
        ],
        if (widget.program != null) ...[
          const SizedBox(height: 8),
          FormaButton(
            label: 'Edit with AI',
            secondary: true,
            loading: agentBusy,
            onPressed: _withAgent,
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeSession = daySessions[activeWeekday]!;
    final anyDraftDirty = draftKeys.values.any(
      (k) => k.currentState?.dirty ?? false,
    );
    final VoidCallback? onBack = step == 2
        ? (widget.program != null && widget.initialDay != null ? null : _toWeek)
        : step == 1 && widget.program == null
        ? _toMethod
        : null;
    return DraftGuard(
      dirty: (isDirty || anyDraftDirty) && !accepted,
      busy: isSaving,
      onBack: onBack,
      child: WorkoutFrame(
        scrollController: _scroll,
        title: step == 2
            ? 'Day · ${formaShortWeekdays[activeWeekday - 1]}'
            : widget.program == null
            ? 'New program'
            : 'Edit program',
        onBack: onBack,
        action: step == 0
            ? null
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (saveError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          saveError!,
                          style: TextStyle(
                            color: FormaPalette.of(context).errorText,
                          ),
                        ),
                      ),
                    ),
                  FormaButton(
                    label: step == 2
                        ? (widget.program != null && widget.initialDay != null
                              ? 'Save program'
                              : 'Done · back to week')
                        : widget.program == null
                        ? 'Create program'
                        : 'Save program',
                    loading: isSaving,
                    onPressed: step == 2
                        ? (widget.program != null && widget.initialDay != null
                              ? _saveProgram
                              : _toWeek)
                        : _saveProgram,
                  ),
                ],
              ),
        children: [
          FormaDepthSwitcher(
            forward: _stepForward,
            onSwapped: _resetScroll,
            child: step == 0
                ? _methodChoice(context)
                : step == 1
                ? _week(context)
                : Column(
                    key: ValueKey('step-2-$activeWeekday'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      WorkoutDraftEditor(
                        key: draftKeys.putIfAbsent(
                          activeWeekday,
                          () => GlobalKey<WorkoutDraftEditorState>(),
                        ),
                        template: activeSession,
                        schedule: true,
                        showWeekdays: false,
                        showSaveButton: false,
                        showCancel: false,
                        showDraftGuard: false,
                        titleLabel: 'Workout name',
                        onExercisesChanged: (exs) => setState(() {
                          isDirty = true;
                          daySessions[activeWeekday] =
                              daySessions[activeWeekday]!.copyWith(
                                exercises: exs,
                              );
                        }),
                        onCancel: _toWeek,
                        onSave: (_) async => _toWeek(),
                      ),
                      if (activeSession.exercises.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        FormaButton(
                          label: 'Repeat on other days',
                          secondary: true,
                          onPressed: _repeatDay,
                        ),
                        const SizedBox(height: 10),
                        FormaButton(
                          label: 'Clear day',
                          secondary: true,
                          destructive: true,
                          onPressed: () => _clearDay(activeWeekday),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
