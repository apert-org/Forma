import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../app/router/app_shell.dart';
import '../../../core/time/clock.dart';
import '../../../design_system/design_system.dart';
import '../application/workout_device.dart';
import '../application/workout_provider.dart';
import '../domain/workout_plan.dart';
import 'program_editor_page.dart';
import 'workout_day_plan.dart';
import 'workout_frame.dart';
import 'workout_session_card.dart';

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
    if (mounted) unawaited(context.push('/workouts/active'));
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
                final planned = pendingPlannedOccurrences(data, dayKey);
                final skipped = occurrences
                    .where((e) => e.status == 'skipped')
                    .toList();
                final hasActiveOnSelectedDay = data.active?.day == dayKey;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FormaDayStrip(
                      stripKey: const ValueKey('workout-day-strip'),
                      selected: selected,
                      today: now,
                      onToday: () =>
                          setState(() => selected = DateUtils.dateOnly(now)),
                      enabled: true,
                      dayBuilder: (day) => _weekDay(data, day),
                    ),
                    const SizedBox(height: 16),
                    FormaActionGroup(
                      minimumWidth: 96,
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
                            ? workoutStatusLabel('active')
                            : 'Active · ${displayDay(data.active!.day)}',
                        active: true,
                        onAction: () => context.push('/workouts/active'),
                      ),
                      gap(),
                    ],
                    for (final completed in history) ...[
                      WorkoutDayPlan(
                        template: completed.template,
                        status: workoutStatusLabel(completed.status),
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
                        status: workoutStatusLabel('skipped'),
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
    final dayKey = diaryDate(date);
    final chosen = dayKey == diaryDate(selected);
    final has =
        data.onDay(dayKey).any((e) => e.status != 'skipped') ||
        data.history.any((s) => s.day == dayKey);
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
