import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_version.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../design_system/design_system.dart';
import '../../nutrition/application/nutrition_diary_provider.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../progress/application/progress_provider.dart';
import '../../workouts/application/workout_provider.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = FormaPalette.of(context);
    final profile = ref.watch(activeProfileProvider);
    final library = ref.watch(workoutLibraryProvider);
    final setup = ref.watch(workoutSetupProvider);
    final nutrition = ref.watch(todayNutritionSummaryProvider);
    final entries = ref.watch(progressEntriesProvider);

    final headerFailed = profile.hasError && setup.hasError;
    final headerLoading =
        !profile.hasValue && !setup.hasValue && !profile.hasError;

    final data = setup.value;
    final setupName = (data?['name'] as String?)?.trim() ?? '';
    final profileName = profile.value?.displayName?.trim() ?? '';
    final effectiveName = setupName.isNotEmpty ? setupName : profileName;
    final hasName = effectiveName.isNotEmpty;
    final displayName = hasName ? effectiveName : 'Complete profile';
    final goal = switch (data?['goal']) {
      'cut' || 'weight_loss' => 'Weight loss',
      'muscle' => 'Muscle gain',
      'strength' => 'Strength & tone',
      'maintain' => 'Maintenance',
      'active' || 'endurance' => 'Active routine',
      _ => 'No goal set',
    };

    final weight = ref.watch(weightSummaryProvider);
    final month = ref.watch(monthlyStreakProvider);

    Widget stat(String value, String label, {required VoidCallback onTap}) =>
        FormaCard(
          key: ValueKey('profile-stat-$label'),
          tile: true,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontFeatures: FormaText.figures),
              ),
              const SizedBox(height: 4),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        );

    final workoutsCountText = library.hasError || !library.hasValue
        ? '—'
        : formaNumber(
            library.value!.history.where((s) => s.status != 'abandoned').length,
            decimals: 0,
          );
    final monthDaysText = library.hasError || !library.hasValue
        ? '—'
        : formaNumber(month.trainedDays.length, decimals: 0);
    final weightText = entries.hasError || !entries.hasValue
        ? '—'
        : formaNumber(weight.latestKg, decimals: 1);
    final kcalGoalStat = nutrition.hasError || !nutrition.hasValue
        ? '—'
        : nutrition.value!.target == null
        ? '—'
        : formaNumber(nutrition.value!.target!.energyKcal, decimals: 0);
    final kcalGoalText = nutrition.hasError || !nutrition.hasValue
        ? null
        : nutrition.value!.target == null
        ? 'Not set'
        : '${formaNumber(nutrition.value!.target!.energyKcal, decimals: 0)} kcal';

    return FormaScaffold(
      titleKey: const ValueKey('standalone-title-Profile'),
      title: 'Profile',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          if (headerFailed)
            FormaStatus(
              kind: FormaStatusKind.error,
              message: 'Could not open profile.',
              action: FormaButton(
                label: 'Retry',
                secondary: true,
                onPressed: () {
                  ref.invalidate(activeProfileProvider);
                  ref.invalidate(workoutLibraryProvider);
                  ref.invalidate(workoutSetupProvider);
                  ref.invalidate(todayNutritionSummaryProvider);
                  ref.invalidate(progressEntriesProvider);
                },
              ),
            )
          else if (headerLoading)
            const FormaStatus(
              kind: FormaStatusKind.loading,
              message: 'Opening profile…',
            )
          else ...[
            FormaCard(
              onTap: () => context.push('/setup'),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final avatar = Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: FormaTokens.accent,
                      shape: BoxShape.circle,
                    ),
                    child: hasName
                        ? Text(
                            effectiveName.characters.first.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: FormaTokens.onAccent,
                            ),
                          )
                        : const FormaIcon(
                            FormaSymbol.profile,
                            size: 28,
                            color: FormaTokens.onAccent,
                          ),
                  );
                  final details = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(goal, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  );
                  if (constraints.maxWidth < 260 ||
                      MediaQuery.textScalerOf(context).scale(1) > 1.3) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            avatar,
                            const Spacer(),
                            const FormaIcon(FormaSymbol.next),
                          ],
                        ),
                        const SizedBox(height: 12),
                        details,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      avatar,
                      const SizedBox(width: 16),
                      Expanded(child: details),
                      const SizedBox(width: 12),
                      const FormaIcon(FormaSymbol.next),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final workoutsTile = stat(
                  workoutsCountText,
                  'Workouts',
                  onTap: () => context.go('/progress'),
                );
                final activeDaysTile = stat(
                  monthDaysText,
                  'Active days',
                  onTap: () => context.go('/progress'),
                );
                final weightTile = stat(
                  weightText,
                  'Weight (kg)',
                  onTap: () => context.push('/progress/measurements'),
                );
                final calorieGoalTile = stat(
                  kcalGoalStat,
                  'Calorie goal',
                  onTap: () => context.push('/nutrition/goals'),
                );
                final useGrid =
                    constraints.maxWidth >= 260 &&
                    MediaQuery.textScalerOf(context).scale(1) <= 1.5;
                if (!useGrid) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      workoutsTile,
                      const SizedBox(height: FormaTokens.tileGap),
                      activeDaysTile,
                      const SizedBox(height: FormaTokens.tileGap),
                      weightTile,
                      const SizedBox(height: FormaTokens.tileGap),
                      calorieGoalTile,
                    ],
                  );
                }
                return Column(
                  children: [
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: workoutsTile),
                          const SizedBox(width: FormaTokens.tileGap),
                          Expanded(child: activeDaysTile),
                        ],
                      ),
                    ),
                    const SizedBox(height: FormaTokens.tileGap),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: weightTile),
                          const SizedBox(width: FormaTokens.tileGap),
                          Expanded(child: calorieGoalTile),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            FormaIsland(
              child: Column(
                children: [
                  FormaNavigationRow(
                    icon: const FormaIcon(FormaSymbol.target),
                    title: 'Nutrition goals',
                    value: kcalGoalText,
                    onTap: () => context.push('/nutrition/goals'),
                  ),
                  Divider(height: 1, thickness: 1, color: p.track),
                  FormaNavigationRow(
                    icon: const FormaIcon(FormaSymbol.progress),
                    title: 'Weight & measurements',
                    onTap: () => context.push('/progress/measurements'),
                  ),
                  Divider(height: 1, thickness: 1, color: p.track),
                  FormaNavigationRow(
                    icon: const FormaIcon(FormaSymbol.workouts),
                    title: 'Workout history',
                    onTap: () => context.go('/progress'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          FormaIsland(
            child: FormaNavigationRow(
              icon: const FormaIcon(FormaSymbol.settings),
              title: 'Settings',
              onTap: () => context.push('/settings'),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const FormaBrandMark(size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Forma · v$appVersion',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Semantics(
                  label: 'Made with love by Apert',
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Made with ',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      FormaIcon(
                        FormaSymbol.favorite,
                        filled: true,
                        size: 13,
                        color: p.accentText,
                      ),
                      Text(
                        ' by Apert',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
