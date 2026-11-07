import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../app/router/app_shell.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/motion.dart';
import '../../nutrition/presentation/nutrition_widgets.dart';
import '../../nutrition/presentation/water_sheet.dart';
import '../../../design_system/tokens.dart';
import '../../nutrition/application/nutrition_diary_provider.dart';
import '../../assistant/presentation/assistant_sheet.dart';
import '../../progress/application/progress_provider.dart';
import '../../progress/presentation/progress_widgets.dart';
import '../../progress/presentation/progress_read_state.dart';
import '../../workouts/application/workout_device.dart';
import '../../workouts/application/workout_provider.dart';
import '../../workouts/domain/workout_plan.dart';
import '../../workouts/presentation/workout_pages.dart' show displayDay, gap;
import '../../workouts/presentation/workout_session_card.dart';

class TodayPage extends ConsumerStatefulWidget {
  const TodayPage({super.key});
  @override
  ConsumerState<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends ConsumerState<TodayPage>
    with WidgetsBindingObserver {
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = diaryDate(ref.watch(clockProvider).nowUtc().toLocal());
    final library = ref.watch(workoutLibraryProvider);
    return LayoutBuilder(
      builder: (context, constraints) => SafeArea(
        bottom: false,
        child: ListView(
          key: const PageStorageKey('Today'),
          padding: EdgeInsets.fromLTRB(
            FormaTokens.screenPadding,
            16,
            FormaTokens.screenPadding,
            FormaDock.clearanceFor(context, constraints.maxWidth),
          ),
          children: [
            FormaReveal(
              child: FormaSectionHead(
                title: 'Today',
                titleKey: const ValueKey('section-title-Today'),
                action: FormaIconButton(
                  symbol: FormaSymbol.profile,
                  tooltip: 'Profile',
                  onPressed: () => context.push('/profile'),
                ),
              ),
            ),
            Text(displayDay(day), style: Theme.of(context).textTheme.bodySmall),
            gap(),
            if (error != null) Text(error!),
            library.when(
              loading: () =>
                  const FormaDelayedReveal(child: Text('Opening your day…')),
              error: (_, _) => FormaStatus(
                kind: FormaStatusKind.error,
                message: 'Could not open your day.',
                action: FormaButton(
                  label: 'Retry',
                  onPressed: () => ref.invalidate(workoutLibraryProvider),
                ),
              ),
              data: (data) {
                final active = data.active;
                final todayHistory = data.history.where((s) => s.day == day);
                final planned = data
                    .onDay(day)
                    .where(
                      (e) =>
                          e.status == 'planned' &&
                          !data.history.any(
                            (s) =>
                                s.day == day &&
                                ((e.id != null && s.occurrenceId == e.id) ||
                                    (s.programId == e.programId &&
                                        s.sourceTemplateId == e.template.id)),
                          ) &&
                          !(e.id != null && active?.occurrenceId == e.id) &&
                          !(active?.day == day &&
                              active?.programId == e.programId &&
                              active?.sourceTemplateId == e.template.id),
                    );
                final palette = FormaPalette.of(context);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (active != null) ...[
                      _buildActiveWorkoutCard(context, active, palette),
                      gap(),
                    ],
                    for (final e in planned) ...[
                      _buildPlannedWorkoutCard(context, e, palette),
                      gap(),
                    ],
                    for (final completed in todayHistory) ...[
                      WorkoutSessionCard(
                        template: completed.template,
                        status: completed.status == 'abandoned'
                            ? 'Stopped'
                            : completed.status == 'partial'
                            ? 'Partially completed'
                            : 'Completed',
                        onAction: null,
                        onDetails: () =>
                            context.push('/workouts/history/${completed.id}'),
                      ),
                      gap(),
                    ],
                    if (active == null &&
                        planned.isEmpty &&
                        todayHistory.isEmpty)
                      if (data.programs.isEmpty)
                        _buildEmptyProgramsCard(context, palette)
                      else
                        _buildRestDayCard(context, palette),
                  ],
                );
              },
            ),
            gap(),
            _buildTodayNutrition(context, ref),
            gap(),
            _buildTodayTiles(context, ref),
            const AgentComposer(),
          ],
        ),
      ),
    );
  }

  Widget _buildPlannedWorkoutCard(
    BuildContext context,
    PlannedOccurrence e,
    FormaPalette palette,
  ) {
    return WorkoutSessionCard(
      template: e.template,
      status: 'Workout today',
      busy: busy,
      onDetails: () => context.go('/workouts'),
      onAction: () async {
        if (busy) return;
        setState(() {
          busy = true;
          error = null;
        });
        try {
          final store = await ref.read(workoutStoreProvider.future);
          final zone = await ref.read(deviceZoneProvider)();
          await store.start(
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
            time: await ref.read(workoutDeviceProvider).sample(),
          );
          if (context.mounted) {
            context.push('/workouts/active');
          }
        } catch (_) {
          if (mounted) {
            setState(() => error = 'Could not start workout. Try again.');
          }
        } finally {
          if (mounted) setState(() => busy = false);
        }
      },
    );
  }

  Widget _buildActiveWorkoutCard(
    BuildContext context,
    WorkoutStart active,
    FormaPalette palette,
  ) => WorkoutSessionCard(
    template: active.template,
    status: 'Workout in progress',
    active: true,
    onDetails: () => context.push('/workouts/active'),
    onAction: () => context.push('/workouts/active'),
  );

  Widget _buildEmptyProgramsCard(BuildContext context, FormaPalette palette) {
    return FormaIsland(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'FIRST WORKOUT',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.9,
              color: palette.secondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your first workout',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
          ),
          const SizedBox(height: 4),
          Text(
            'Add exercises and pick your days.',
            style: TextStyle(fontSize: 14, color: palette.secondary),
          ),
          const SizedBox(height: 16),
          FormaButton(
            label: 'Create program',
            secondary: true,
            onPressed: () => context.push('/workouts/editor'),
          ),
        ],
      ),
    );
  }

  Widget _buildRestDayCard(BuildContext context, FormaPalette palette) {
    return FormaIsland(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'TODAY',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.9,
              color: palette.secondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Rest day',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
          ),
          const SizedBox(height: 4),
          Text(
            'Take time to recover or review your programs.',
            style: TextStyle(fontSize: 14, color: palette.secondary),
          ),
          const SizedBox(height: 16),
          FormaButton(
            label: 'Open workouts',
            secondary: true,
            onPressed: () => context.go('/workouts'),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayNutrition(BuildContext context, WidgetRef ref) => ref
      .watch(todayNutritionSummaryProvider)
      .when(
        loading: () => const FormaStatus(
          kind: FormaStatusKind.loading,
          message: 'Opening nutrition…',
        ),
        error: (_, _) => FormaStatus(
          kind: FormaStatusKind.error,
          message: 'Could not open nutrition.',
          action: FormaButton(
            label: 'Retry',
            onPressed: () => ref.invalidate(todayNutritionSummaryProvider),
          ),
        ),
        data: (summary) => NutritionSummary(
          summary: summary,
          compact: true,
          onTap: () => context.go('/nutrition'),
        ),
      );

  Widget _buildTodayTiles(BuildContext context, WidgetRef ref) {
    final nutrition = ref.watch(todayNutritionSummaryProvider);
    final weight = ref.watch(weightSummaryProvider);
    final date = diaryDate(ref.watch(clockProvider).nowUtc().toLocal());
    final water = FormaCard(
      tile: true,
      onTap: () => showWaterSheet(context, date),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Row(
              children: [
                const FormaIcon(FormaSymbol.water, color: FormaTokens.water),
                const Spacer(),
                QuickWaterButton(date: date),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text('Water', style: Theme.of(context).textTheme.bodySmall),
          Text(
            nutrition.hasValue && nutrition.value!.waterEntries.isNotEmpty
                ? '${formaNumber(nutrition.value!.waterMl, decimals: 0)} ml'
                : '—',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontFeatures: FormaText.figures),
          ),
          if (nutrition.value?.target != null)
            Text(
              'of ${formaNumber(nutrition.value!.target!.waterMl / 1000)} L',
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
    final weightState = progressReadState(ref, entries: true);
    final mass = FormaCard(
      tile: true,
      onTap: () => context.push('/progress/measurements'),
      child:
          weightState ??
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Row(
                  children: [
                    const FormaIcon(FormaSymbol.progress),
                    const Spacer(),
                    FormaMiniWeightChart(points: weight.points),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text('Weight', style: Theme.of(context).textTheme.bodySmall),
              Text(
                weight.latestKg == null
                    ? '—'
                    : '${formaNumber(weight.latestKg)} kg',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontFeatures: FormaText.figures),
              ),
              if (weight.deltaText != null)
                Text(
                  weight.deltaText!,
                  style: Theme.of(context).textTheme.bodySmall,
                )
              else if (weight.latestKg == null)
                Text(
                  'Log weight',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
    );
    return FormaActionGroup(children: [water, mass]);
  }
}
