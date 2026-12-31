import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../design_system/design_system.dart';
import '../application/nutrition_diary_provider.dart';
import '../domain/food_product.dart';
import '../domain/nutrition_diary.dart';
import 'food_controls.dart';

class FoodProductPage extends ConsumerStatefulWidget {
  const FoodProductPage({required this.id, super.key});
  final String id;
  @override
  ConsumerState<FoodProductPage> createState() => _FoodProductPageState();
}

class _FoodProductPageState extends ConsumerState<FoodProductPage> {
  final mass = TextEditingController(text: '100'),
      count = TextEditingController(text: '1');
  late final Listenable _portionInputs = Listenable.merge([mass, count]);
  String? portionId, error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_remember());
  }

  @override
  void dispose() {
    mass.dispose();
    count.dispose();
    super.dispose();
  }

  Future<void> _remember() async {
    // Browse history never blocks reading a product or produces a diary fact.
    try {
      final store = await ref.read(foodStoreProvider.future);
      if (!mounted) return;
      await store.remember(widget.id);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not save recent view.');
      }
    }
  }

  int? _currentMassMg(FoodProduct food) {
    final portion = food.portions.where((p) => p.id == portionId).firstOrNull;
    if (portion == null) return parseFoodValue(mass.text);
    final servings = parseFoodValue(count.text);
    return servings == null ? null : portion.massFor(servings);
  }

  Future<void> remove(SavedFood food) async {
    final yes = await showFormaConfirmDialog(
      context: context,
      title: 'Delete food?',
      message: 'This food will be removed from search and favorites. Past diary entries will be kept.',
      confirmLabel: 'Delete food',
      destructive: true,
    );
    if (yes != true || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await (await ref.read(foodStoreProvider.future)).delete(food);
      if (mounted) context.pop();
    } on StaleFoodEdit {
      if (mounted) {
        setState(
          () => error =
              'This food has changed. Review the latest data and try again.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not delete the food. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(foodLibraryProvider);
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final saved = library.value?.find(widget.id);
    final food = saved?.product;

    double? mgToG(int? mg) => mg == null ? null : mg / 1000.0;

    return FormaScaffold(
      title: 'Food',
      headerAction: saved == null
          ? null
          : FormaIconButton(
              symbol: FormaSymbol.trash,
              tooltip: 'Delete food',
              destructive: true,
              onPressed: busy ? null : () => remove(saved),
            ),
      bottomAction: food == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (saved != null) ...[
                  FormaButton(
                    label: 'Edit food',
                    secondary: true,
                    leading: const FormaIcon(FormaSymbol.edit),
                    onPressed: busy
                        ? null
                        : () => context.push(
                            '/nutrition/product-editor',
                            extra: saved,
                          ),
                  ),
                  const SizedBox(height: 10),
                ],
                FormaButton(
                  label: 'Add to meal',
                  onPressed: busy
                      ? null
                      : () {
                          int? massMg;
                          try {
                            massMg = _currentMassMg(food);
                          } catch (_) {
                            massMg = null;
                          }
                          final localHour = ref
                              .read(clockProvider)
                              .nowUtc()
                              .toLocal()
                              .hour;
                          context.push(
                            '/nutrition/portion-add',
                            extra: {
                              'product': food,
                              'targetMeal': MealType.forHour(localHour),
                              'targetDate': ref.read(
                                selectedNutritionDateProvider,
                              ),
                              if (massMg != null && massMg > 0)
                                'initialGrams': massMg / 1000.0,
                            },
                          );
                        },
                ),
              ],
            ),
      body: library.when(
        loading: () => const Center(
          child: FormaDelayedReveal(child: Text('Loading food…')),
        ),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(FormaTokens.screenPadding),
          child: FormaStatus(
            kind: FormaStatusKind.error,
            message: 'Could not load food.',
            action: FormaButton(
              label: 'Retry',
              secondary: true,
              onPressed: () => ref.invalidate(foodLibraryProvider),
            ),
          ),
        ),
        data: (_) {
          if (saved == null || food == null) {
            return const Padding(
              padding: EdgeInsets.all(FormaTokens.screenPadding),
              child: FormaStatus(
                kind: FormaStatusKind.empty,
                message: 'This food was deleted or is unavailable.',
              ),
            );
          }
          final n100 = food.nutrientsPer100g;
          final portion = food.portions
              .where((p) => p.id == portionId)
              .firstOrNull;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              FormaTokens.screenPadding,
              4,
              FormaTokens.screenPadding,
              24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FormaIsland(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FoodPhoto(productId: food.id),
                      Text(food.name, style: text.headlineLarge),
                      if (food.brand != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          food.brand!,
                          style: text.bodyMedium?.copyWith(
                            color: palette.secondary,
                          ),
                        ),
                      ],
                      if (food.nutrientsEstimated || !n100.isComplete) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (food.nutrientsEstimated)
                              const FoodBadgePill(
                                label: 'Macros estimated from photo',
                              ),
                            if (!n100.isComplete)
                              const FoodBadgePill(
                                label: 'Incomplete macros · — unknown',
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),
                      FormaMacroPanel(
                        kcal: mgToG(n100.energyMkcal),
                        proteinG: mgToG(n100.proteinMg),
                        fatG: mgToG(n100.fatMg),
                        carbsG: mgToG(n100.carbsMg),
                        caption: 'Per 100 g',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                FormaIsland(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Calculate portion', style: text.titleLarge),
                      const SizedBox(height: 14),
                      if (food.portions.isNotEmpty) ...[
                        FormaSelect<String>(
                          label: 'Unit',
                          value: portion?.id ?? '',
                          items: {
                            '': 'In grams',
                            for (final p in food.portions) p.id: p.name,
                          },
                          onChanged: (id) => setState(() => portionId = id),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (portion != null) ...[
                        Text(
                          'Portion weight: ${foodNumber(portion.massMg)} g',
                          style: text.bodySmall?.copyWith(
                            color: palette.secondary,
                            fontFeatures: FormaText.figures,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      QuantityControl(
                        label: portion == null ? 'Weight, g' : 'Servings',
                        controller: portion == null ? mass : count,
                        step: portion == null ? 10000 : 500,
                        scale: 1000,
                      ),
                      ListenableBuilder(
                        listenable: _portionInputs,
                        builder: (context, _) {
                          int? massMg;
                          String? inputError;
                          FoodNutrients result = FoodNutrients();
                          try {
                            massMg = _currentMassMg(food);
                            if (massMg == 0) throw const FormatException();
                          } catch (_) {
                            inputError = 'Enter an amount greater than zero';
                          }
                          try {
                            if (inputError == null) {
                              result = food.nutrientsPer100g.forMass(massMg);
                            }
                          } on ArgumentError {
                            inputError = 'Amount is too large to calculate';
                          }

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (portion == null) ...[
                                FormaChipRow(
                                  children: [
                                    for (final preset in foodGramPresets)
                                      FormaChoiceChip(
                                        label: '$preset g',
                                        selected: massMg == preset * 1000,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          mass.text = '$preset';
                                        },
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                              ],
                              if (inputError != null)
                                Text(
                                  inputError,
                                  style: TextStyle(color: palette.errorText),
                                )
                              else if (massMg == null)
                                Text(
                                  'Enter a weight to calculate. If it is unknown, portion macros are not estimated.',
                                  style: text.bodySmall?.copyWith(
                                    color: palette.secondary,
                                  ),
                                )
                              else
                                Semantics(
                                  liveRegion: true,
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: palette.inset,
                                      borderRadius: BorderRadius.circular(
                                        FormaTokens.fieldRadius,
                                      ),
                                      border: Border.all(
                                        color: palette.hairline,
                                        width: 0.5,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        FormaMacroPanel(
                                          caption: '${foodNumber(massMg)} g',
                                          kcal: mgToG(result.energyMkcal),
                                          proteinG: mgToG(result.proteinMg),
                                          fatG: mgToG(result.fatMg),
                                          carbsG: mgToG(result.carbsMg),
                                          compact: true,
                                        ),
                                        if (!result.isComplete) ...[
                                          const SizedBox(height: 8),
                                          Text(
                                            'Portion macros are incomplete',
                                            style: text.bodySmall?.copyWith(
                                              color: palette.secondary,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 14),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error!,
                      style: TextStyle(color: palette.errorText),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
