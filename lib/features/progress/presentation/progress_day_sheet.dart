import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/time/clock.dart';
import '../../../design_system/design_system.dart';
import '../../nutrition/application/nutrition_diary_provider.dart';
import '../../nutrition/domain/nutrition_diary.dart';
import '../../nutrition/presentation/nutrition_widgets.dart';
import '../../workouts/application/workout_provider.dart';
import '../../workouts/domain/workout_plan.dart';
import '../application/progress_provider.dart';
import '../domain/progress_entry.dart';
import 'add_weight_page.dart';
import 'progress_page.dart' show ProgressEntryEditor;
import 'progress_widgets.dart';

String formatDateFull(DateTime date) {
  final month = formaMonths[date.month];
  final weekday = formaWeekdays[date.weekday - 1];
  return '$weekday, $month ${date.day}';
}

void showProgressDaySheet({
  required BuildContext context,
  required DateTime date,
}) {
  showFormaSheet<void>(
    context: context,
    title: formatDateFull(date),
    child: ProgressDaySheet(date: date),
  );
}

final progressDayNutritionProvider = FutureProvider.autoDispose
    .family<DayNutritionSummary, String>((ref, day) async {
      final store = await ref.watch(nutritionDiaryStoreProvider.future);
      return store.loadDay(day);
    });

class ProgressDaySheet extends ConsumerWidget {
  const ProgressDaySheet({required this.date, super.key});
  final DateTime date;

  void _openAddWeight(
    BuildContext context,
    String day, {
    ProgressEntry? entry,
  }) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      sheetAnimationStyle: FormaMotion.overlayStyle(context),
      builder: (_) => AddWeightSheet(entry: entry, initialDay: day),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = FormaPalette.of(context);
    final state = progressReadState(ref, entries: true, workouts: true);
    if (state != null) return state;
    final dateStr = diaryDate(date);
    final library = ref.watch(workoutLibraryProvider).value;
    final entriesList = ref.watch(progressEntriesProvider).value;
    if (library == null || entriesList == null) return const SizedBox.shrink();
    final sessions = [
      ...library.history.where((s) => s.day == dateStr),
      if (library.active?.day == dateStr) library.active!,
    ];
    final entries = entriesList.where((e) => e.day == dateStr).toList();
    final weightEntries =
        entries
            .where((e) => e.kind == ProgressKind.weight && e.value != null)
            .toList()
          ..sort((a, b) {
            final time = (b.createdAt ?? '').compareTo(a.createdAt ?? '');
            return time != 0 ? time : b.id.compareTo(a.id);
          });

    return ref
        .watch(progressDayNutritionProvider(dateStr))
        .when(
          loading: () => const FormaStatus(
            kind: FormaStatusKind.loading,
            message: 'Loading day summary…',
          ),
          error: (_, _) => FormaStatus(
            kind: FormaStatusKind.error,
            message: 'Could not load nutrition for this day.',
            action: FormaButton(
              label: 'Retry',
              secondary: true,
              onPressed: () =>
                  ref.invalidate(progressDayNutritionProvider(dateStr)),
            ),
          ),
          data: (nutrition) {
            final isEmptyDay =
                sessions.isEmpty &&
                nutrition.entries.isEmpty &&
                nutrition.waterEntries.isEmpty &&
                entries.isEmpty;
            if (isEmptyDay) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const FormaStatus(
                    kind: FormaStatusKind.empty,
                    message: 'No entries logged for this day.',
                  ),
                  const SizedBox(height: 16),
                  FormaButton(
                    label: 'Log weight',
                    leading: const FormaIcon(FormaSymbol.scale, size: 18),
                    onPressed: () {
                      final navigator = Navigator.of(context);
                      navigator.pop();
                      _openAddWeight(navigator.context, dateStr);
                    },
                  ),
                  const SizedBox(height: 10),
                  FormaActionGroup(
                    labels: const ['Nutrition', 'Workouts'],
                    children: [
                      FormaButton(
                        label: 'Nutrition',
                        secondary: true,
                        onPressed: () {
                          Navigator.of(context).pop();
                          context.go('/nutrition');
                        },
                      ),
                      FormaButton(
                        label: 'Workouts',
                        secondary: true,
                        onPressed: () {
                          Navigator.of(context).pop();
                          context.go('/workouts');
                        },
                      ),
                    ],
                  ),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FormaActionGroup(
                  minimumWidth: 96,
                  children: [
                    _summary(
                      context,
                      const FormaIcon(FormaSymbol.workouts),
                      sessions.isEmpty ? '—' : '${sessions.length}',
                      formaPlural(sessions.length, 'workout'),
                    ),
                    _summary(
                      context,
                      const FormaIcon(FormaSymbol.nutrition),
                      nutrition.entries.any((e) => e.energyKcal != null)
                          ? formaNumber(nutrition.totalKcal, decimals: 0)
                          : '—',
                      nutrition.isKcalComplete ? 'kcal' : 'kcal logged',
                    ),
                    _summary(
                      context,
                      const FormaIcon(FormaSymbol.scale),
                      weightEntries.isEmpty
                          ? '—'
                          : formaNumber(
                              weightEntries.first.value! /
                                  ProgressKind.weight.scale,
                              decimals: 1,
                            ),
                      'kg',
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text('Workouts', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                if (sessions.isEmpty)
                  Text(
                    'No workouts logged',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                for (final session in sessions) ...[
                  Builder(
                    builder: (context) {
                      final sets = library.recordedSets
                          .where((f) => f.sessionId == session.id)
                          .toList();
                      final statusText = switch (session.status) {
                        'active' => 'In progress',
                        'partial' => 'Partially completed',
                        'abandoned' => 'Abandoned',
                        _ => 'Completed',
                      };
                      final tonnage = _tonnage(sets);
                      return FormaCard(
                        tile: true,
                        onTap: () {
                          Navigator.of(context).pop();
                          if (session.status == 'active') {
                            context.push('/workouts/active');
                          } else {
                            context.push('/workouts/history/${session.id}');
                          }
                        },
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    session.template.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    [
                                      statusText,
                                      if (sets.isNotEmpty)
                                        formaCount(sets.length, 'set'),
                                      if (tonnage != '—') '$tonnage kg',
                                    ].join(' · '),
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          fontFeatures: FormaText.figures,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            FormaIcon(
                              FormaSymbol.next,
                              size: 18,
                              color: p.secondary,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 18),
                Text(
                  'Nutrition & macros',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                NutritionSummary(summary: nutrition, compact: true, tile: true),
                const SizedBox(height: 12),
                FormaFactRow(
                  label: 'Water, ml',
                  value: nutrition.waterEntries.isEmpty
                      ? '—'
                      : formaNumber(nutrition.waterMl, decimals: 0),
                ),
                for (final meal in MealType.values)
                  if (nutrition.byMeal(meal).isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      meal.label,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    for (final food in nutrition.byMeal(meal))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: FormaFactRow(
                          label: food.name,
                          value: food.energyKcal == null
                              ? '${formaNumber(food.grams, decimals: 1)} g'
                              : '${formaNumber(food.grams, decimals: 1)} g · ${formaNumber(food.energyKcal, decimals: 0)} kcal',
                        ),
                      ),
                  ],
                const SizedBox(height: 18),
                Text(
                  'Weight & measurements',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (entries.isEmpty)
                  Text(
                    'No entries',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                for (final entry in entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FormaCard(
                      tile: true,
                      onTap: () {
                        if (entry.kind == ProgressKind.weight) {
                          final navigator = Navigator.of(context);
                          navigator.pop();
                          _openAddWeight(
                            navigator.context,
                            entry.day,
                            entry: entry,
                          );
                        } else {
                          showModalBottomSheet<void>(
                            context: context,
                            useRootNavigator: true,
                            useSafeArea: true,
                            isScrollControlled: true,
                            sheetAnimationStyle: FormaMotion.overlayStyle(
                              context,
                            ),
                            builder: (_) => ProgressEntryEditor(entry: entry),
                          );
                        }
                      },
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (entry.value != null)
                                  FormaFactRow(
                                    label: entry.title,
                                    value:
                                        '${formaNumber(entry.value! / entry.kind.scale, decimals: 1)} ${entry.kind.unit}',
                                  )
                                else
                                  Text(
                                    entry.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                if (entry.note != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    entry.note!,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FormaIcon(
                            FormaSymbol.next,
                            size: 18,
                            color: p.secondary,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        );
  }

  String _tonnage(Iterable<CompletedWorkoutSet> facts) {
    final total = workoutTonnage(facts.toList());
    return formaNumber(total == null ? null : total / 1000000, decimals: 0);
  }

  Widget _summary(
    BuildContext context,
    Widget icon,
    String value,
    String label,
  ) => FormaIsland(
    tile: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(alignment: Alignment.centerLeft, child: icon),
        const SizedBox(height: 12),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontFeatures: FormaText.figures),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            maxLines: 1,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ),
  );
}
