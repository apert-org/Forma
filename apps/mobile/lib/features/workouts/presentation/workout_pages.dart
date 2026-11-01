export 'active_workout_page.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../app/router/app_shell.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/page_motion.dart';
import '../../../design_system/tokens.dart';
import '../../assistant/application/assistant_provider.dart';
import '../../assistant/presentation/assistant_sheet.dart';
import '../application/workout_device.dart';
import '../application/workout_provider.dart';
import '../domain/workout_plan.dart';
import 'workout_controls.dart';
import 'workout_day_plan.dart';
import 'workout_draft.dart';
import 'workout_session_card.dart';

String displayDay(String day) {
  final parsed = DateTime.tryParse(day);
  if (parsed == null) return day;
  return '${formaShortMonths[parsed.month]} ${parsed.day}, ${parsed.year}';
}

const weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
Widget gap() => const SizedBox(height: FormaTokens.islandGap);

class WorkoutFrame extends StatelessWidget {
  const WorkoutFrame({
    required this.title,
    required this.children,
    this.action,
    this.compact = false,
    this.headerAction,
    this.onBack,
    this.scrollController,
    super.key,
  });
  final String title;
  final List<Widget> children;
  final Widget? action, headerAction;
  final bool compact;
  final VoidCallback? onBack;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      title: title,
      compact: compact,
      headerAction: headerAction,
      bottomAction: action,
      onBack:
          onBack ??
          () => context.canPop()
              ? Navigator.of(context).maybePop()
              : context.go('/workouts'),
      body: SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(
          FormaTokens.screenPadding,
          8,
          FormaTokens.screenPadding,
          FormaTokens.screenPadding + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[children[i], gap()],
          ],
        ),
      ),
    );
  }
}

class WorkoutsPage extends ConsumerStatefulWidget {
  const WorkoutsPage({super.key});
  @override
  ConsumerState<WorkoutsPage> createState() => _WorkoutsPageState();
}

class _WorkoutsPageState extends ConsumerState<WorkoutsPage> {
  late DateTime selected = DateUtils.dateOnly(
    ref.read(clockProvider).nowUtc().toLocal(),
  );
  String? error;
  bool busy = false;
  Future<void> act(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not save changes. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> start(PlannedOccurrence e) => act(() async {
    final store = await ref.read(workoutStoreProvider.future);
    final zone = await ref.read(deviceZoneProvider)();
    await store.start(
      time: await ref.read(workoutDeviceProvider).sample(),
      programId: e.programId,
      templateId: e.template.id,
      day: e.day,
      zoneId: zone,
      offsetMinutes: ref
          .read(clockProvider)
          .nowUtc()
          .toLocal()
          .timeZoneOffset
          .inMinutes,
      occurrence: e,
    );
    if (mounted) context.push('/workouts/active');
  });

  Future<void> change(
    WorkoutLibrary data,
    PlannedOccurrence e,
    bool move,
  ) async {
    String? target;
    if (move) {
      final now = ref.read(clockProvider).nowUtc().toLocal();
      final today = DateUtils.dateOnly(now);
      final sourceDate = DateUtils.dateOnly(parseDay(e.day));
      var chosenDate = sourceDate.add(const Duration(days: 1));

      final selectedTarget = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        useRootNavigator: true,
        useSafeArea: true,
        sheetAnimationStyle: FormaMotion.overlayStyle(context),
        builder: (sheetCtx) => StatefulBuilder(
          builder: (sheetCtx, update) {
            final palette = FormaPalette.of(sheetCtx);
            final text = Theme.of(sheetCtx).textTheme;
            final chosenDay = diaryDate(chosenDate);
            final sameDay = chosenDay == e.day;
            final presets = [
              (label: 'Tomorrow', date: today.add(const Duration(days: 1))),
              (label: 'In 2 days', date: today.add(const Duration(days: 2))),
              (
                label: 'Next week',
                date: sourceDate.add(const Duration(days: 7)),
              ),
            ];
            return FormaSheetBody(
              title: 'Move workout',
              action: FormaButton(
                label: sameDay
                    ? 'Pick another date'
                    : 'Move to ${formaDateLabel(chosenDay, now, withRelative: false)}',
                onPressed: sameDay
                    ? null
                    : () => Navigator.of(
                        sheetCtx,
                        rootNavigator: true,
                      ).pop(chosenDay),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${e.template.title} · ${displayDay(e.day)}',
                    style: text.bodyMedium?.copyWith(color: palette.secondary),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final preset in presets)
                        FormaFilterChip(
                          label: Text(preset.label),
                          selected:
                              diaryDate(chosenDate) == diaryDate(preset.date),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            update(() => chosenDate = preset.date);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 4,
                      mainAxisExtent:
                          64 * MediaQuery.textScalerOf(sheetCtx).scale(1),
                    ),
                    itemCount: 14,
                    itemBuilder: (_, idx) {
                      final day = today.add(Duration(days: idx));
                      final dStr = diaryDate(day);
                      final hasBusy = data
                          .onDay(dStr)
                          .any((item) => item.status != 'skipped');
                      return FormaDayCell(
                        date: day,
                        isSelected: dStr == chosenDay,
                        isToday: dStr == diaryDate(today),
                        hasIndicator: hasBusy,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          update(() => chosenDate = day);
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  FormaButton(
                    label: 'Pick another date',
                    secondary: true,
                    compact: true,
                    leading: const FormaIcon(FormaSymbol.calendar, size: 18),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: sheetCtx,
                        initialDate: chosenDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null && sheetCtx.mounted) {
                        update(() => chosenDate = DateUtils.dateOnly(picked));
                      }
                    },
                  ),
                ],
              ),
            );
          },
        ),
      );
      if (selectedTarget == null || selectedTarget == e.day || !mounted) return;
      target = selectedTarget;
    } else {
      final confirmed = await showFormaSheet<bool>(
        context: context,
        title: 'Skip workout?',
        child: Text(
          '${e.template.title}\n${displayDay(e.day)} · skipped\nOther days of the week stay unchanged.',
        ),
        action: FormaButton(
          label: 'Skip',
          destructive: true,
          secondary: true,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    await act(() async {
      final store = await ref.read(workoutStoreProvider.future);
      final zone = await ref.read(deviceZoneProvider)();
      await store.changeDay(e, moveTo: target, zoneId: zone);
    });
  }

  Future<void> create([WorkoutLibrary? data]) async {
    final activeProgram = data?.selectedProgramId == null
        ? null
        : data?.programs
              .where((p) => p.id == data.selectedProgramId)
              .firstOrNull;
    if (activeProgram != null) {
      await context.push(
        '/workouts/editor',
        extra: EditProgramOnDay(activeProgram, diaryDate(selected)),
      );
      return;
    }
    await context.push(
      '/workouts/editor',
      extra: NewProgramOnDay(diaryDate(selected)),
    );
  }

  void chooseDate(DateTime date) {
    HapticFeedback.selectionClick();
    setState(() => selected = date);
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(workoutLibraryProvider);
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider).nowUtc().toLocal();
    final dayKey = diaryDate(selected);

    return LayoutBuilder(
      builder: (context, constraints) => SafeArea(
        bottom: false,
        child: ListView(
          key: const PageStorageKey('Workouts'),
          padding: EdgeInsets.fromLTRB(
            FormaTokens.screenPadding,
            16,
            FormaTokens.screenPadding,
            FormaDock.clearanceFor(context, constraints.maxWidth),
          ),
          children: [
            FormaSectionHead(
              title: 'Workouts',
              titleKey: const ValueKey('section-title-Workouts'),
              action: FormaIconButton(
                symbol: FormaSymbol.profile,
                tooltip: 'Profile',
                onPressed: () => context.push('/profile'),
              ),
            ),
            Text(
              formaDateLabel(dayKey, now),
              key: const ValueKey('date-Workouts'),
              style: text.bodySmall,
            ),
            const SizedBox(height: 20),
            if (error != null) ...[
              FormaStatus(kind: FormaStatusKind.error, message: error!),
              gap(),
            ],
            library.when(
              loading: () => const FormaStatus(
                kind: FormaStatusKind.loading,
                message: 'Loading your workouts…',
              ),
              error: (_, _) => FormaStatus(
                kind: FormaStatusKind.error,
                message: 'Could not open workouts.',
                action: FormaButton(
                  label: 'Retry',
                  onPressed: () => ref.invalidate(workoutLibraryProvider),
                ),
              ),
              data: (data) {
                final occurrences = data.onDay(dayKey);
                final history = data.history
                    .where((s) => s.day == dayKey)
                    .toList();
                final planned = occurrences
                    .where(
                      (e) =>
                          e.status == 'planned' &&
                          !history.any(
                            (s) =>
                                (e.id != null && s.occurrenceId == e.id) ||
                                (s.programId == e.programId &&
                                    s.sourceTemplateId == e.template.id),
                          ) &&
                          !(e.id != null &&
                              data.active?.occurrenceId == e.id) &&
                          !(data.active?.day == e.day &&
                              data.active?.programId == e.programId &&
                              data.active?.sourceTemplateId == e.template.id),
                    )
                    .toList();
                final skipped = occurrences
                    .where((e) => e.status == 'skipped')
                    .toList();
                final hasActiveOnSelectedDay = data.active?.day == dayKey;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WorkoutDayStrip(
                      selected: selected,
                      today: now,
                      onToday: () =>
                          setState(() => selected = DateUtils.dateOnly(now)),
                      enabled: true,
                      dayBuilder: (day) => _weekDay(data, day),
                    ),
                    const SizedBox(height: 16),
                    _WorkoutActions(
                      children: [
                        WorkoutAction(
                          label: 'Create',
                          symbol: FormaSymbol.plus,
                          onPressed: () => context.push(
                            '/workouts/editor',
                            extra: NewProgramOnDay(dayKey),
                          ),
                        ),
                        WorkoutAction(
                          label: 'Library',
                          symbol: FormaSymbol.library,
                          onPressed: () => context.push('/workouts/catalog'),
                        ),
                        WorkoutAction(
                          label: 'Programs',
                          symbol: FormaSymbol.list,
                          onPressed: () => context.push('/workouts/programs'),
                        ),
                      ],
                    ),
                    gap(),
                    if (data.active != null) ...[
                      WorkoutSessionCard(
                        template: data.active!.template,
                        status: data.active!.day == dayKey
                            ? 'Workout in progress'
                            : 'Active · ${displayDay(data.active!.day)}',
                        active: true,
                        onAction: () => context.push('/workouts/active'),
                      ),
                      gap(),
                    ],
                    for (final completed in history) ...[
                      WorkoutDayPlan(
                        template: completed.template,
                        status: completed.status == 'abandoned'
                            ? 'Stopped'
                            : completed.status == 'partial'
                            ? 'Partial'
                            : 'Completed',
                        onStart: null,
                        onDetails: () =>
                            context.push('/workouts/history/${completed.id}'),
                      ),
                      gap(),
                    ],
                    for (final e in planned) ...[
                      () {
                        final owningProgram = data.programs
                            .where((p) => p.id == e.programId)
                            .firstOrNull;
                        final isLockedByActive = data.active != null;
                        return WorkoutDayPlan(
                          template: e.template,
                          status:
                              e.originalDay != null && e.originalDay != e.day
                              ? 'Moved from ${displayDay(e.originalDay!)}'
                              : 'Planned',
                          onStart: busy || isLockedByActive
                              ? null
                              : () => start(e),
                          blockedReason: isLockedByActive
                              ? 'Finish the active workout before starting a new one.'
                              : null,
                          menuItems:
                              (e.id != null &&
                                  data.active?.occurrenceId == e.id)
                              ? null
                              : [
                                  if (owningProgram != null)
                                    const FormaMenuItem(
                                      value: 'edit',
                                      label: 'Edit program day',
                                      icon: FormaSymbol.edit,
                                    ),
                                  const FormaMenuItem(
                                    value: 'move',
                                    label: 'Move',
                                    icon: FormaSymbol.reorder,
                                  ),
                                  const FormaMenuItem(
                                    value: 'skip',
                                    label: 'Skip',
                                    icon: FormaSymbol.trash,
                                    destructive: true,
                                  ),
                                ],
                          onMenuItemSelected: (action) async {
                            if (!mounted) return;
                            if (action == 'edit' && owningProgram != null) {
                              await context.push(
                                '/workouts/editor',
                                extra: EditProgramOnDay(owningProgram, e.day),
                              );
                            } else {
                              await change(data, e, action == 'move');
                            }
                          },
                        );
                      }(),
                      gap(),
                    ],
                    for (final e in skipped) ...[
                      WorkoutDayPlan(
                        template: e.template,
                        status: 'Skipped',
                        onStart: null,
                        headerAction: FormaButton(
                          label: 'Restore',
                          compact: true,
                          secondary: true,
                          onPressed: busy
                              ? null
                              : () async {
                                  final restore = await showFormaConfirmDialog(
                                    context: context,
                                    title: 'Restore workout?',
                                    message:
                                        'Add "${e.template.title}" back to ${displayDay(e.day)}?',
                                    confirmLabel: 'Restore',
                                    destructive: false,
                                  );
                                  if (restore == true && mounted) {
                                    await act(() async {
                                      final store = await ref.read(
                                        workoutStoreProvider.future,
                                      );
                                      final zone = await ref.read(
                                        deviceZoneProvider,
                                      )();
                                      await store.restoreOccurrence(
                                        e,
                                        zoneId: zone,
                                      );
                                    });
                                  }
                                },
                        ),
                      ),
                      gap(),
                    ],
                    if (skipped.isEmpty &&
                        history.isEmpty &&
                        planned.isEmpty &&
                        !hasActiveOnSelectedDay) ...[
                      FormaIsland(
                        child: Column(
                          children: [
                            FormaIcon(
                              data.programs.isEmpty
                                  ? FormaSymbol.workouts
                                  : FormaSymbol.moon,
                              size: 40,
                              color: palette.accentText,
                            ),
                            const SizedBox(height: 18),
                            Text(
                              data.programs.isEmpty
                                  ? 'Your first workout'
                                  : 'Rest day',
                              style: text.titleLarge,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              data.programs.isEmpty
                                  ? 'Build a workout from the exercise library.'
                                  : 'No workout scheduled for this date.',
                              textAlign: TextAlign.center,
                              style: text.bodySmall,
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: FormaButton(
                                label: data.programs.isEmpty
                                    ? 'Create program'
                                    : 'Add workout',
                                secondary: data.programs.isNotEmpty,
                                onPressed: () => create(data),
                              ),
                            ),
                          ],
                        ),
                      ),
                      gap(),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _weekDay(WorkoutLibrary data, DateTime date) {
    final chosen = diaryDate(date) == diaryDate(selected);
    final has =
        data.onDay(diaryDate(date)).any((e) => e.status != 'skipped') ||
        data.history.any((s) => s.day == diaryDate(date));
    final now = ref.watch(clockProvider).nowUtc().toLocal();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;

    return FormaDayCell(
      date: date,
      isSelected: chosen,
      isToday: isToday,
      hasIndicator: has,
      onTap: () => chooseDate(date),
    );
  }
}

class WorkoutProgramsPage extends ConsumerStatefulWidget {
  const WorkoutProgramsPage({this.expandedId, super.key});
  final String? expandedId;
  @override
  ConsumerState<WorkoutProgramsPage> createState() =>
      _WorkoutProgramsPageState();
}

class _WorkoutProgramsPageState extends ConsumerState<WorkoutProgramsPage> {
  late String? expandedProgramId = widget.expandedId;
  String? busyProgramId;
  String? error;

  Future<void> select(WorkoutProgram p) async {
    if (busyProgramId != null) return;
    setState(() {
      busyProgramId = p.id;
      error = null;
    });
    try {
      await (await ref.read(workoutStoreProvider.future)).selectProgram(p.id);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not switch program. Try again.');
      }
    } finally {
      if (mounted) setState(() => busyProgramId = null);
    }
  }

  Future<void> remove(WorkoutProgram p) async {
    final yes = await showFormaConfirmDialog(
      context: context,
      title: 'Delete program?',
      message:
          '"${p.current.title}" will be deleted. Completed workouts will be kept.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (yes != true || !mounted) return;
    setState(() {
      busyProgramId = p.id;
      error = null;
    });
    try {
      await (await ref.read(workoutStoreProvider.future)).deleteProgram(p);
      if (!mounted) return;
      if (expandedProgramId == p.id) {
        setState(() => expandedProgramId = null);
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not delete program. Try again.');
      }
    } finally {
      if (mounted) setState(() => busyProgramId = null);
    }
  }

  Widget _buildWeekdaysRow(BuildContext context, Set<int> activeDays) => Text(
    (activeDays.toList()..sort()).map((d) => weekdayNames[d - 1]).join(' · '),
    style: Theme.of(context).textTheme.bodySmall,
  );

  String _programSummary(WorkoutProgram p) {
    final count = p.current.sessions.fold<int>(
      0,
      (n, s) => n + s.exercises.length,
    );
    final totalSets = p.current.sessions
        .expand((s) => s.exercises)
        .fold<int>(0, (n, e) => n + e.sets.length);
    final muscles = p.current.sessions
        .expand((s) => s.exercises)
        .expand((e) => e.exercise.muscles)
        .toSet();
    final muscleStr = muscles.isEmpty
        ? ''
        : '${muscles.take(2).join(' · ')} · ';
    return '$muscleStr${exerciseCount(count)} · ${setCount(totalSets)}';
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(workoutLibraryProvider);
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    return library.when(
      loading: () => const WorkoutFrame(
        title: 'Programs',
        children: [
          FormaStatus(
            kind: FormaStatusKind.loading,
            message: 'Loading programs…',
          ),
        ],
      ),
      error: (_, _) => WorkoutFrame(
        title: 'Programs',
        children: [
          FormaStatus(
            kind: FormaStatusKind.error,
            message: 'Could not open programs.',
            action: FormaButton(
              label: 'Retry',
              onPressed: () => ref.invalidate(workoutLibraryProvider),
            ),
          ),
        ],
      ),
      data: (data) {
        final activeId = data.selectedProgramId;
        return WorkoutFrame(
          title: 'Programs',
          action: FormaButton(
            label: 'Create program',
            onPressed: () => context.push('/workouts/editor'),
          ),
          children: [
            if (error != null)
              FormaStatus(kind: FormaStatusKind.error, message: error!),
            if (data.programs.isEmpty)
              FormaStatus(
                kind: FormaStatusKind.empty,
                symbol: FormaSymbol.list,
                message: 'No programs yet',
                action: Text(
                  'Pick exercises and choose your training days.',
                  style: text.bodySmall?.copyWith(color: palette.secondary),
                ),
              ),
            for (final p in data.programs) ...[
              () {
                final isActive = p.id == activeId;
                final isExpanded = p.id == expandedProgramId;
                final isBusy = busyProgramId == p.id;
                final anyBusy = busyProgramId != null;
                final activeDays = p.current.sessions
                    .expand((s) => s.weekdays)
                    .toSet();
                final sortedSessions = [...p.current.sessions]
                  ..sort(
                    (a, b) => (a.weekdays.firstOrNull ?? 8).compareTo(
                      b.weekdays.firstOrNull ?? 8,
                    ),
                  );

                return FormaIsland(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FormaPress(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            FormaTokens.fieldRadius,
                          ),
                          onTap: () => setState(
                            () => expandedProgramId = isExpanded ? null : p.id,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.current.title,
                                        style: text.titleMedium,
                                      ),
                                      if (isActive) ...[
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: palette.tint,
                                            borderRadius: BorderRadius.circular(
                                              FormaTokens.chipRadius,
                                            ),
                                          ),
                                          child: Text(
                                            'Active program',
                                            style: text.labelSmall?.copyWith(
                                              color: palette.accentText,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                AnimatedRotation(
                                  turns: isExpanded ? 0.5 : 0.0,
                                  duration: FormaMotion.duration(
                                    context,
                                    FormaMotion.press,
                                  ),
                                  child: FormaIcon(
                                    FormaSymbol.down,
                                    size: 18,
                                    color: palette.secondary,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                FormaPopupMenuButton<String>(
                                  tooltip: 'Program actions',
                                  enabled: !anyBusy,
                                  items: [
                                    if (!isActive)
                                      const FormaMenuItem(
                                        value: 'select',
                                        label: 'Set as active',
                                        icon: FormaSymbol.play,
                                      ),
                                    const FormaMenuItem(
                                      value: 'edit',
                                      label: 'Edit program',
                                      icon: FormaSymbol.edit,
                                    ),
                                    const FormaMenuItem(
                                      value: 'delete',
                                      label: 'Delete program',
                                      icon: FormaSymbol.trash,
                                      destructive: true,
                                    ),
                                  ],
                                  onSelected: (action) {
                                    switch (action) {
                                      case 'select':
                                        select(p);
                                      case 'edit':
                                        context.push(
                                          '/workouts/editor',
                                          extra: p,
                                        );
                                      case 'delete':
                                        remove(p);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (activeDays.isNotEmpty) ...[
                        _buildWeekdaysRow(context, activeDays),
                        const SizedBox(height: 4),
                      ],
                      Text(
                        _programSummary(p),
                        style: text.bodySmall?.copyWith(
                          color: palette.secondary,
                        ),
                      ),
                      FormaAnimatedSize(
                        alignment: Alignment.topCenter,
                        duration: FormaMotion.duration(
                          context,
                          FormaMotion.press,
                        ),
                        curve: FormaMotion.curve,
                        child: isExpanded
                            ? Padding(
                                padding: const EdgeInsets.only(top: 18),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (final session in sortedSessions) ...[
                                      Text(
                                        session.title,
                                        style: text.titleSmall,
                                      ),
                                      if (session.weekdays.isNotEmpty)
                                        Text(
                                          session.weekdays
                                              .map((d) => weekdayNames[d - 1])
                                              .join(' · '),
                                          style: text.bodySmall,
                                        ),
                                      for (
                                        var i = 0;
                                        i < session.exercises.length;
                                        i++
                                      )
                                        PlanExerciseRow(
                                          prescription: session.exercises[i],
                                          index: i,
                                        ),
                                      const SizedBox(height: 12),
                                    ],
                                  ],
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      if (!isActive) ...[
                        const SizedBox(height: 12),
                        FormaButton(
                          label: isExpanded ? 'Set as active' : 'Select',
                          secondary: true,
                          compact: true,
                          loading: isBusy,
                          onPressed: anyBusy ? null : () => select(p),
                        ),
                      ],
                    ],
                  ),
                );
              }(),
            ],
          ],
        );
      },
    );
  }
}

class ProgramPage extends StatelessWidget {
  const ProgramPage({required this.id, super.key});
  final String id;
  @override
  Widget build(BuildContext context) => WorkoutProgramsPage(expandedId: id);
}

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

  static const _weekdayShort = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  static const _weekdayNames = weekdayNames;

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
        for (final w in s.weekdays) {
          if (w >= 1 && w <= 7) {
            daySessions[w] = SessionTemplate(
              id: w == s.weekdays.first
                  ? s.id
                  : ref.read(idGeneratorProvider).next(),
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
          'Remove exercises from ${_weekdayNames[day - 1]}? Other days will be kept.',
      confirmLabel: 'Clear day',
    );
    if (confirmed != true || !mounted) return;
    setState(() {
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
                '${_weekdayNames[activeWeekday - 1]}\'s workout will replace exercises on the selected days. Changes apply when you save the program.',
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
            'These days already have exercises: ${overwriteDays.map((d) => _weekdayNames[d - 1]).join(', ')}. Replace them?',
        confirmLabel: 'Replace',
      );
      if (confirm != true || !mounted) return;
    }

    setState(() {
      final ids = ref.read(idGeneratorProvider);
      for (final day in targets.where((d) => d != activeWeekday)) {
        daySessions[day] = SessionTemplate(
          id: daySessions[day]!.id,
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

  Future<void> _saveProgram() async {
    if (isSaving) return;
    FocusScope.of(context).unfocus();
    if (!_captureDay()) return;

    final activeSessions = <SessionTemplate>[];
    for (var d = 1; d <= 7; d++) {
      final s = daySessions[d]!;
      if (s.exercises.isNotEmpty) {
        activeSessions.add(s);
      }
    }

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

      final validatedSessions = <SessionTemplate>[];
      for (final s in activeSessions) {
        final dayIndex = s.weekdays.first - 1;
        final dTitle = s.title.trim().isNotEmpty
            ? s.title.trim()
            : (activeSessions.length == 1 ? pTitle : _weekdayNames[dayIndex]);
        final validated = SessionTemplate(
          id: s.id,
          title: dTitle,
          weekdays: s.weekdays,
          exercises: s.exercises,
        );
        validated.validate();
        validatedSessions.add(validated);
      }
      for (final s in unscheduledSessions) {
        s.validate();
        validatedSessions.add(s);
      }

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
    final available = isAgentEntryVisible(ref);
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
        if (available) ...[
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
        ],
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
          secondary: available,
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
                          Text(_weekdayNames[day - 1], style: t.titleSmall),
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
        if (widget.program != null && isAgentEntryVisible(ref)) ...[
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
            ? 'Day · ${_weekdayShort[activeWeekday - 1]}'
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

class _WorkoutActions extends StatelessWidget {
  const _WorkoutActions({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) =>
      FormaActionGroup(minimumWidth: 96, children: children);
}
