import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../core/time/clock.dart';
import '../../../design_system/design_system.dart';
import '../../workouts/application/workout_provider.dart'
    show deviceZoneProvider;
import '../application/nutrition_diary_provider.dart';
import '../domain/food_product.dart';
import '../domain/nutrition_diary.dart';
import 'food_controls.dart';

class FoodPortionAddPage extends ConsumerStatefulWidget {
  const FoodPortionAddPage({
    required this.product,
    required this.initialMeal,
    required this.targetDate,
    this.initialGrams,
    super.key,
  });

  final FoodProduct product;
  final MealType initialMeal;
  final DateTime targetDate;
  final double? initialGrams;

  @override
  ConsumerState<FoodPortionAddPage> createState() => _FoodPortionAddPageState();
}

class _FoodPortionAddPageState extends ConsumerState<FoodPortionAddPage> {
  late double grams;
  late MealType selectedMeal;
  bool adding = false, portionValid = true;
  String? error;

  @override
  void initState() {
    super.initState();
    if (widget.initialGrams != null && widget.initialGrams! > 0) {
      grams = widget.initialGrams!;
    } else if (widget.product.portions.isNotEmpty) {
      grams = widget.product.portions.first.massMg / 1000.0;
    } else {
      grams = 100.0;
    }
    selectedMeal = widget.initialMeal;
  }

  FoodNutrients get _scaledNutrients {
    final massMg = (grams * 1000).round();
    if (massMg <= 0) return FoodNutrients();
    return widget.product.nutrientsPer100g.forMass(massMg);
  }

  Future<void> _submit() async {
    if (adding || !portionValid) return;
    setState(() {
      adding = true;
      error = null;
    });
    try {
      final p = widget.product;
      final scaled = _scaledNutrients;
      final store = await ref.read(nutritionDiaryStoreProvider.future);
      final foods = await ref.read(foodStoreProvider.future);
      if (p.accountId != foods.accountId) {
        throw StateError('Profile changed');
      }
      final zone = await ref.read(deviceZoneProvider)();
      final offset = ref
          .read(clockProvider)
          .nowUtc()
          .toLocal()
          .timeZoneOffset
          .inMinutes;

      await store.addEntry(
        diaryDate: diaryDate(widget.targetDate),
        zoneId: zone,
        offsetMinutes: offset,
        meal: selectedMeal,
        name: p.name,
        grams: grams,
        productId: p.id,
        energyKcal: scaled.energyMkcal == null
            ? null
            : scaled.energyMkcal! / 1000,
        proteinG: scaled.proteinMg == null ? null : scaled.proteinMg! / 1000,
        fatG: scaled.fatMg == null ? null : scaled.fatMg! / 1000,
        carbsG: scaled.carbsMg == null ? null : scaled.carbsMg! / 1000,
        isComplete: p.nutrientsPer100g.isComplete,
      );

      if (mounted) {
        context.go('/nutrition');
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not save the entry. Please try again.');
      }
    } finally {
      if (mounted) setState(() => adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final p = widget.product;
    final scaled = _scaledNutrients;
    final portionKcal = scaled.energyMkcal == null
        ? null
        : scaled.energyMkcal! / 1000;
    final pkcal = formaNumber(portionKcal, decimals: 0);

    return PopScope(
      canPop: !adding,
      child: FormaScaffold(
        title: 'Food & portion',
        bottomAction: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(error!, style: TextStyle(color: palette.errorText)),
              ),
              const SizedBox(height: 12),
            ],
            FormaButton(
              label: selectedMeal.addLabel,
              loading: adding,
              onPressed: !portionValid || adding ? null : _submit,
            ),
          ],
        ),
        body: AbsorbPointer(
          absorbing: adding,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              FormaTokens.screenPadding,
              8,
              FormaTokens.screenPadding,
              32,
            ),
            children: [
              FoodPhoto(productId: p.id),
              Text(
                p.name,
                style: text.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (p.brand != null) ...[
                const SizedBox(height: 4),
                Text(
                  p.brand!,
                  style: text.bodyMedium?.copyWith(color: palette.secondary),
                ),
              ],
              if (p.nutrientsEstimated) ...[
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: FoodBadgePill(label: 'Macros estimated from photo'),
                ),
              ],
              const SizedBox(height: 18),
              FormaIsland(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Text(
                        'PER PORTION',
                        style: text.labelSmall?.copyWith(
                          letterSpacing: 1.0,
                          color: palette.accentText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      children: [
                        Text(
                          pkcal,
                          style: text.displaySmall?.copyWith(
                            fontSize: 38,
                            fontWeight: FontWeight.w700,
                            color: palette.text,
                            fontFeatures: FormaText.figures,
                          ),
                        ),
                        Text(
                          'kcal',
                          style: text.titleMedium?.copyWith(
                            color: palette.secondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FormaMacroPanel(
                      kcal: portionKcal,
                      proteinG: scaled.proteinMg == null
                          ? null
                          : scaled.proteinMg! / 1000,
                      fatG: scaled.fatMg == null ? null : scaled.fatMg! / 1000,
                      carbsG: scaled.carbsMg == null
                          ? null
                          : scaled.carbsMg! / 1000,
                      showHero: false,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Portion weight',
                style: text.titleSmall?.copyWith(color: palette.secondary),
              ),
              const SizedBox(height: 10),
              FoodPortionPicker(
                product: p,
                grams: grams,
                onChanged: (v) => setState(() => grams = v),
                onValidityChanged: (v) => setState(() => portionValid = v),
              ),
              const SizedBox(height: 22),
              Text(
                'Meal',
                style: text.titleSmall?.copyWith(color: palette.secondary),
              ),
              const SizedBox(height: 10),
              FormaSegmentBar<MealType>(
                items: {for (final meal in MealType.values) meal: meal.label},
                selected: selectedMeal,
                onSelected: (meal) => setState(() => selectedMeal = meal),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
