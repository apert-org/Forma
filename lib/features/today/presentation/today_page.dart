import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../app/router/app_shell.dart';
import '../../../core/time/clock.dart';
import '../../../design_system/design_system.dart';
import '../../assistant/presentation/assistant_sheet.dart';
import '../../nutrition/application/nutrition_diary_provider.dart';
import '../../nutrition/presentation/nutrition_widgets.dart';
import '../../nutrition/presentation/water_sheet.dart';
import '../../progress/application/progress_provider.dart';
import '../../progress/presentation/progress_widgets.dart';
import '../../workouts/application/workout_device.dart';
import '../../workouts/application/workout_provider.dart';
import '../../workouts/domain/workout_plan.dart';
import '../../workouts/presentation/workout_frame.dart' show displayDay, gap;
import '../../workouts/presentation/workout_session_card.dart';

class TodayPage extends ConsumerStatefulWidget {
  const TodayPage({super.key});
  @override
  ConsumerState<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends ConsumerState<TodayPage>
    with WidgetsBindingObserver {
  Timer? _midnightTimer;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightRefresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnightTimer?.cancel();
    super.dispose();
  }

  void _scheduleMidnightRefresh() {
    _midnightTimer?.cancel();
    final now = ref.read(clockProvider).nowUtc().toLocal();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    final delay = nextMidnight.difference(now) + const Duration(seconds: 1);
    _midnightTimer = Timer(delay, () {
      if (!mounted) return;
      setState(() {});
      _scheduleMidnightRefresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
      _scheduleMidnightRefresh();
    } else if (state != AppLifecycleState.resumed) {
      _midnightTimer?.cancel();
      _midnightTimer = null;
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
                final planned = pendingPlannedOccurrences(data, day);
                final palette = FormaPalette.of(context);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (active != null) ...[
                      _buildActiveWorkoutCard(context, active),
                      gap(),
                    ],
                    for (final e in planned) ...[
                      _buildPlannedWorkoutCard(context, e),
                      gap(),
                    ],
                    for (final completed in todayHistory) ...[
                      WorkoutSessionCard(
                        template: completed.template,
                        status: workoutStatusLabel(completed.status),
                        onAction: null,
                        onDetails: () =>
                            context.push('/workouts/history/${completed.id}'),
                      ),
                      gap(),
                    ],
                    if (active == null &&
                        planned.isEmpty &&
                        todayHistory.isEmpty)
                      data.programs.isEmpty
                          ? _buildTodayMessageCard(
                              context,
                              palette,
                              eyebrow: 'FIRST WORKOUT',
                              title: 'Your first workout',
                              subtitle: 'Add exercises and pick your days.',
                              actionLabel: 'Create program',
                              onAction: () => context.push('/workouts/editor'),
                            )
                          : _buildTodayMessageCard(
                              context,
                              palette,
                              eyebrow: 'TODAY',
                              title: 'Rest day',
                              subtitle: 'Take time to recover or review your programs.',
                              actionLabel: 'Open workouts',
                              onAction: () => context.go('/workouts'),
                            ),
                  ],
                );
              },
            ),
            gap(),
            _buildTodayNutrition(context, ref),
            gap(),
            _buildTodayTiles(context, ref, day),
            const AgentComposer(),
          ],
        ),
      ),
    );
  }

  Widget _buildPlannedWorkoutCard(BuildContext context, PlannedOccurrence e) {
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
            unawaited(context.push('/workouts/active'));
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

  Widget _buildActiveWorkoutCard(BuildContext context, WorkoutStart active) =>
      WorkoutSessionCard(
        template: active.template,
        status: workoutStatusLabel('active'),
        active: true,
        onDetails: () => context.push('/workouts/active'),
        onAction: () => context.push('/workouts/active'),
      );

  Widget _buildTodayMessageCard(
    BuildContext context,
    FormaPalette palette, {
    required String eyebrow,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
  }) => FormaIsland(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          eyebrow,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.9,
            color: palette.secondary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(fontSize: 14, color: palette.secondary),
        ),
        const SizedBox(height: 16),
        FormaButton(label: actionLabel, secondary: true, onPressed: onAction),
      ],
    ),
  );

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

  Widget _buildTodayTiles(BuildContext context, WidgetRef ref, String date) {
    final nutrition = ref.watch(todayNutritionSummaryProvider);
    final weight = ref.watch(weightSummaryProvider);
    final targetWaterMl = nutrition.value?.target?.waterMl ?? 0;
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
          if (targetWaterMl > 0)
            Text(
              'of ${formaNumber(targetWaterMl / 1000)} L',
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
