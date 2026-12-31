import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../application/workout_provider.dart';
import '../domain/workout_plan.dart';
import 'workout_day_plan.dart';
import 'workout_frame.dart';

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
    (activeDays.toList()..sort()).map((d) => formaWeekdays[d - 1]).join(' · '),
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
                                              .map((d) => formaWeekdays[d - 1])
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
