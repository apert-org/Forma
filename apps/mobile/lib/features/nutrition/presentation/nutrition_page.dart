import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../app/router/app_shell.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/page_motion.dart';
import '../../../design_system/progress.dart';
import '../../../design_system/tokens.dart';
import '../application/food_provider.dart';
import '../application/nutrition_diary_provider.dart';
import '../domain/nutrition_diary.dart';
import 'food_edit_sheet.dart';
import 'food_editor.dart';
import 'nutrition_widgets.dart';
import 'water_sheet.dart';

class NutritionPage extends ConsumerStatefulWidget {
  const NutritionPage({super.key});

  @override
  ConsumerState<NutritionPage> createState() => _NutritionPageState();
}

class _NutritionPageState extends ConsumerState<NutritionPage> {
  bool openingPhoto = false;

  Future<void> _addPhoto() async {
    if (openingPhoto) return;
    setState(() => openingPhoto = true);
    try {
      final date = ref.read(selectedNutritionDateProvider);
      final localHour = ref.read(clockProvider).nowUtc().toLocal().hour;
      final defaultMeal = MealType.forHour(localHour);
      final store = await ref.read(foodStoreProvider.future);
      if (!mounted) return;
      final id = await Navigator.of(context, rootNavigator: true).push<String>(
        FormaPageRoute(
          builder: (_) => const FoodEditorPage(startWithPhoto: true),
        ),
      );
      if (!mounted ||
          id == null ||
          !identical(ref.read(foodStoreProvider).value, store)) {
        return;
      }
      final library = await store.watch().first;
      if (!mounted || !identical(ref.read(foodStoreProvider).value, store)) {
        return;
      }
      final product = library.find(id)?.product;
      if (product != null) {
        context.push(
          '/nutrition/portion-add',
          extra: {
            'product': product,
            'targetMeal': defaultMeal,
            'targetDate': date,
          },
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the food. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => openingPhoto = false);
    }
  }

  DateTime _weekStart(DateTime d) {
    final offset = (d.weekday - DateTime.monday) % 7;
    final monday = d.subtract(Duration(days: offset));
    return DateTime(monday.year, monday.month, monday.day);
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _openSearch(MealType meal) => context.push(
    '/nutrition/products',
    extra: {
      'targetMeal': meal,
      'targetDate': ref.read(selectedNutritionDateProvider),
    },
  );

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedNutritionDateProvider);
    final summaryAsync = ref.watch(currentNutritionSummaryProvider);
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.read(clockProvider).nowUtc().toLocal();
    final today = DateTime(now.year, now.month, now.day);

    final monday = _weekStart(selectedDate);
    final mondayStr = _dateKey(monday);

    final activityAsync = ref.watch(weekActivityProvider(mondayStr));
    final activity = activityAsync.value ?? {};

    return LayoutBuilder(
      builder: (context, constraints) => SafeArea(
        bottom: false,
        child: ListView(
          key: const PageStorageKey('Nutrition'),
          padding: EdgeInsets.fromLTRB(
            FormaTokens.screenPadding,
            16,
            FormaTokens.screenPadding,
            FormaDock.clearanceFor(context, constraints.maxWidth),
          ),
          children: [
            FormaSectionHead(
              title: 'Nutrition',
              titleKey: const ValueKey('section-title-Nutrition'),
              actionWidth: 108,
              action: SizedBox(
                width: 108,
                child: Row(
                  children: [
                    FormaIconButton(
                      symbol: FormaSymbol.camera,
                      tooltip: 'Add food from photo',
                      onPressed: openingPhoto ? null : _addPhoto,
                    ),
                    const SizedBox(width: 12),
                    FormaIconButton(
                      symbol: FormaSymbol.profile,
                      tooltip: 'Profile',
                      onPressed: () => context.push('/profile'),
                    ),
                  ],
                ),
              ),
            ),
            Text(
              formaDateLabel(_dateKey(selectedDate), now),
              key: const ValueKey('date-Nutrition'),
              style: text.bodySmall,
            ),
            const SizedBox(height: 20),

            _buildWeekStrip(
              selectedDate: selectedDate,
              today: today,
              activity: activity,
            ),
            const SizedBox(height: 16),

            summaryAsync.when(
              loading: () => const FormaDelayedReveal(
                child: FormaStatus(
                  kind: FormaStatusKind.loading,
                  message: 'Loading nutrition…',
                ),
              ),
              error: (_, _) => FormaStatus(
                kind: FormaStatusKind.error,
                message: 'Could not load nutrition.',
                action: FormaButton(
                  label: 'Retry',
                  onPressed: () =>
                      ref.invalidate(currentNutritionSummaryProvider),
                ),
              ),
              data: (summary) => _buildDayTotals(summary),
            ),
            const SizedBox(height: 14),

            summaryAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (summary) {
                final isFuture = DateUtils.dateOnly(selectedDate)
                    .isAfter(today);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isFuture) ...[
                      FormaIsland(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        wash: true,
                        child: Text(
                          'Planning for a future day',
                          style: text.bodySmall?.copyWith(
                            color: palette.accentText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    for (final meal in MealType.values) ...[
                      _buildMealSection(meal, summary, palette, text),
                      const SizedBox(height: 12),
                    ],
                    _buildWaterIsland(summary, palette, text),
                    const SizedBox(height: 14),
                    FormaButton(
                      label: 'My foods',
                      secondary: true,
                      leading: const FormaIcon(FormaSymbol.library),
                      onPressed: () => context.push('/nutrition/products'),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeekStrip({
    required DateTime selectedDate,
    required DateTime today,
    required Map<String, bool> activity,
  }) {
    final nextDate = selectedDate.add(const Duration(days: 1));
    return FormaDayStrip(
      stripKey: const ValueKey('nutrition-day-strip'),
      selected: selectedDate,
      today: today,
      onToday: () =>
          ref.read(selectedNutritionDateProvider.notifier).set(today),
      enabled: true,
      dayBuilder: (date) {
        final isSelected =
            date.year == selectedDate.year &&
            date.month == selectedDate.month &&
            date.day == selectedDate.day;
        final isToday =
            date.year == today.year &&
            date.month == today.month &&
            date.day == today.day;
        final dateStr = _dateKey(date);
        final hasData = activity[dateStr] ?? false;
        final isNext =
            date.year == nextDate.year &&
            date.month == nextDate.month &&
            date.day == nextDate.day;

        return FormaDayCell(
          date: date,
          isSelected: isSelected,
          isToday: isToday,
          hasIndicator: hasData,
          tooltip: isNext ? 'Next day' : null,
          onTap: () {
            HapticFeedback.selectionClick();
            ref.read(selectedNutritionDateProvider.notifier).set(date);
          },
        );
      },
    );
  }

  Widget _buildDayTotals(DayNutritionSummary summary) => NutritionSummary(
    summary: summary,
    compact: true,
    onTap: () => context.push('/nutrition/goals'),
  );

  Widget _buildMealSection(
    MealType meal,
    DayNutritionSummary summary,
    FormaPalette palette,
    TextTheme text,
  ) {
    final items = summary.byMeal(meal);
    if (items.isEmpty) {
      return FormaCard(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        onTap: () => _openSearch(meal),
        child: Row(
          children: [
            Expanded(child: Text(meal.label, style: text.titleSmall)),
            Tooltip(
              message: 'Add to ${meal.label.toLowerCase()}',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FormaIcon(
                    FormaSymbol.plus,
                    size: 18,
                    color: palette.accentText,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Add',
                    style: text.bodySmall?.copyWith(
                      color: palette.accentText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final mealKcal = items.every((e) => e.energyKcal == null)
        ? '—'
        : formaNumber(summary.mealKcal(meal), decimals: 0);
    final incomplete = items.any((e) => e.energyKcal == null);

    return FormaIsland(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(meal.label, style: text.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      '$mealKcal kcal${incomplete ? ' logged' : ''}',
                      style: text.bodySmall?.copyWith(
                        color: palette.secondary,
                        fontFeatures: FormaText.figures,
                      ),
                    ),
                  ],
                ),
              ),
              FormaIconButton(
                symbol: FormaSymbol.plus,
                tooltip: 'Add to ${meal.label.toLowerCase()}',
                onPressed: () => _openSearch(meal),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(height: 1, thickness: 0.75, color: palette.track),
            _buildFoodRow(items[i], palette, text),
          ],
        ],
      ),
    );
  }

  Widget _buildFoodRow(
    DiaryFoodEntry entry,
    FormaPalette palette,
    TextTheme text,
  ) {
    final kcal = formaNumber(entry.energyKcal, decimals: 0);
    final p = formaNumber(entry.proteinG);
    final f = formaNumber(entry.fatG);
    final c = formaNumber(entry.carbsG);

    Widget dot(String label, String val, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          '$label $val',
          style: text.bodySmall?.copyWith(
            color: palette.secondary,
            fontFeatures: FormaText.figures,
          ),
        ),
      ],
    );

    return FormaPress(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          onTap: () {
            FoodEditSheet.show(
              context,
              entry: entry,
              onSave: (newGrams, newMeal) async {
                final store = await ref.read(
                  nutritionDiaryStoreProvider.future,
                );
                await store.updateEntry(
                  entry.id,
                  newGrams: newGrams,
                  newMeal: newMeal,
                );
                if (!mounted) return;
                ref.invalidate(currentNutritionSummaryProvider);
                ref.invalidate(todayNutritionSummaryProvider);
                ref.invalidate(weekActivityProvider);
              },
              onDelete: () async {
                final store = await ref.read(
                  nutritionDiaryStoreProvider.future,
                );
                await store.deleteEntry(entry.id);
                if (!mounted) return;
                ref.invalidate(currentNutritionSummaryProvider);
                ref.invalidate(todayNutritionSummaryProvider);
                ref.invalidate(weekActivityProvider);
              },
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.name,
                        style: text.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${formaNumber(entry.grams)} g',
                            style: text.bodySmall?.copyWith(
                              color: palette.secondary,
                              fontFeatures: FormaText.figures,
                            ),
                          ),
                          dot('P', p, FormaTokens.protein),
                          dot('F', f, FormaTokens.fat),
                          dot('C', c, FormaTokens.carbs),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '$kcal kcal',
                  style: text.titleSmall?.copyWith(
                    fontFeatures: FormaText.figures,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWaterIsland(
    DayNutritionSummary summary,
    FormaPalette palette,
    TextTheme text,
  ) {
    final selected = ref.watch(selectedNutritionDateProvider);
    final date = _dateKey(selected);
    final target = summary.target;
    final empty = summary.waterEntries.isEmpty;
    final caption = empty
        ? (target == null
              ? '—'
              : '— · target ${formaNumber(target.waterMl / 1000)} L')
        : '${formaNumber(summary.waterMl, decimals: 0)} ml${target == null ? '' : ' of ${formaNumber(target.waterMl / 1000)} L'}';
    final progress = target != null && target.waterMl > 0
        ? (empty ? null : (summary.waterMl / target.waterMl).clamp(0.0, 1.0))
        : null;

    return FormaCard(
      onTap: () => showWaterSheet(context, date),
      child: Row(
        children: [
          const FormaIcon(FormaSymbol.water, color: FormaTokens.water),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Water', style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  caption,
                  style: text.bodySmall?.copyWith(
                    color: palette.secondary,
                    fontFeatures: FormaText.figures,
                  ),
                ),
                if (target != null && target.waterMl > 0) ...[
                  const SizedBox(height: 8),
                  FormaProgressBar(
                    value: progress,
                    label: 'Water',
                    color: FormaTokens.water,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          QuickWaterButton(date: date),
        ],
      ),
    );
  }
}
