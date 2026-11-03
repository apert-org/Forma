import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/tokens.dart';
import '../../assistant/application/assistant_provider.dart';
import '../../assistant/presentation/assistant_sheet.dart';
import '../application/food_provider.dart';
import '../application/nutrition_diary_provider.dart';
import '../domain/food_input.dart';
import '../domain/food_library.dart';
import '../domain/food_product.dart';
import '../domain/food_search.dart';
import '../domain/nutrition_diary.dart';
import 'food_controls.dart';
import 'food_photo.dart';

class FoodLibraryPage extends ConsumerStatefulWidget {
  const FoodLibraryPage({this.targetMeal, this.targetDate, super.key});

  final MealType? targetMeal;
  final DateTime? targetDate;

  @override
  ConsumerState<FoodLibraryPage> createState() => _FoodLibraryPageState();
}

class _FoodLibraryPageState extends ConsumerState<FoodLibraryPage> {
  final query = TextEditingController();
  String filter = 'all';
  String? error;
  bool busy = false;
  final pending = <String>{};

  bool get _picking => widget.targetMeal != null && widget.targetDate != null;

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _openPortion(FoodProduct product) => context.push(
    '/nutrition/portion-add',
    extra: {
      'product': product,
      'targetMeal': widget.targetMeal!,
      'targetDate': widget.targetDate!,
    },
  );

  Future<void> _selectLocal(FoodProduct product) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final store = await ref.read(foodStoreProvider.future);
      if (!mounted || !identical(ref.read(foodStoreProvider).value, store)) {
        return;
      }
      await store.remember(product.id);
      if (mounted && identical(ref.read(foodStoreProvider).value, store)) {
        _openPortion(product);
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not open the food. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _createProduct({bool startWithPhoto = false}) async {
    final initial = query.text.trim();
    final extra = <String, dynamic>{
      if (initial.isNotEmpty) 'initialName': initial,
      if (startWithPhoto) 'startWithPhoto': true,
    };
    final createdId = await context.push<String>(
      '/nutrition/product-editor',
      extra: extra.isEmpty ? null : extra,
    );
    if (!mounted) return;
    ref.invalidate(foodLibraryProvider);
    if (!_picking || createdId == null) return;
    try {
      final store = await ref.read(foodStoreProvider.future);
      final library = await store.watch().first;
      if (!mounted || !identical(ref.read(foodStoreProvider).value, store)) {
        return;
      }
      final product = library.find(createdId)?.product;
      if (product != null) _openPortion(product);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Food saved, but could not open the portion screen.',
        );
      }
    }
  }

  Future<void> favorite(String id, bool value) async {
    if (!pending.add(id)) return;
    setState(() => error = null);
    try {
      await (await ref.read(foodStoreProvider.future)).setFavorite(id, value);
      ref.invalidate(foodLibraryProvider);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not update favorites. Please try again.');
      }
    } finally {
      if (mounted) setState(() => pending.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(foodLibraryProvider);
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.read(clockProvider).nowUtc().toLocal();
    final agentAvailable = isAgentEntryVisible(ref);
    final trimmedQuery = query.text.trim();

    return FormaScaffold(
      title: 'Foods',
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              FormaTokens.screenPadding,
              4,
              FormaTokens.screenPadding,
              12,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_picking) ...[
                    Text(
                      'For ${widget.targetMeal!.label.toLowerCase()} · ${formaDateLabel(_dateKey(widget.targetDate!), now)}',
                      style: text.bodyMedium?.copyWith(
                        color: palette.secondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  FormaField(
                    label: 'Search by name or brand',
                    controller: query,
                    prefixIcon: const Padding(
                      padding: EdgeInsets.all(14),
                      child: FormaIcon(FormaSymbol.search, size: 18),
                    ),
                    suffixIcon: query.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const FormaIcon(FormaSymbol.clear, size: 18),
                            onPressed: () {
                              query.clear();
                              setState(() {});
                            },
                          ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  FormaSegmentBar<String>(
                    items: const {'all': 'All', 'favorites': 'Favorites'},
                    selected: filter,
                    onSelected: (value) => setState(() => filter = value),
                  ),
                  const SizedBox(height: FormaTokens.tileGap),
                  Row(
                    children: [
                      Expanded(
                        child: FormaButton(
                          label: 'New food',
                          leading: const FormaIcon(FormaSymbol.plus),
                          secondary: true,
                          onPressed: () => _createProduct(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FormaIconButton(
                        symbol: FormaSymbol.camera,
                        tooltip: 'Add food from label photo',
                        onPressed: () => _createProduct(startWithPhoto: true),
                      ),
                    ],
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 10),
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
            ),
          ),
          ...library.when(
            loading: () => const [
              SliverPadding(
                padding: EdgeInsets.all(FormaTokens.screenPadding),
                sliver: SliverToBoxAdapter(
                  child: FormaStatus(
                    kind: FormaStatusKind.loading,
                    message: 'Loading foods…',
                  ),
                ),
              ),
            ],
            error: (_, _) => [
              SliverPadding(
                padding: const EdgeInsets.all(FormaTokens.screenPadding),
                sliver: SliverToBoxAdapter(
                  child: FormaStatus(
                    kind: FormaStatusKind.error,
                    message: 'Could not load foods.',
                    action: FormaButton(
                      label: 'Retry',
                      secondary: true,
                      onPressed: () {
                        ref.invalidate(foodStoreProvider);
                        ref.invalidate(foodLibraryProvider);
                      },
                    ),
                  ),
                ),
              ),
            ],
            data: (data) {
              final accountId = ref.watch(foodStoreProvider).value?.accountId;
              if (accountId == null) {
                return const [
                  SliverPadding(
                    padding: EdgeInsets.all(FormaTokens.screenPadding),
                    sliver: SliverToBoxAdapter(
                      child: FormaStatus(
                        kind: FormaStatusKind.loading,
                        message: 'Loading foods…',
                      ),
                    ),
                  ),
                ];
              }
              final foods =
                  FoodSearch(
                    accountId: accountId,
                    products: data.products.map((f) => f.product),
                  ).search(
                    query.text,
                    favoriteIds: data.favorites,
                    recentIds: data.recent,
                    favoritesOnly: filter == 'favorites',
                  );

              final agentPrompt = _picking
                  ? 'Find "$trimmedQuery" and add it to ${widget.targetMeal!.label.toLowerCase()}'
                  : 'Find "$trimmedQuery" and save it to my foods';

              if (foods.isEmpty) {
                return [
                  SliverPadding(
                    padding: const EdgeInsets.all(FormaTokens.screenPadding),
                    sliver: SliverToBoxAdapter(
                      child: FormaStatus(
                        kind: FormaStatusKind.empty,
                        message: data.products.isEmpty
                            ? 'Save your first food.'
                            : filter == 'favorites' && query.text.isEmpty
                            ? 'No favorite foods yet.'
                            : 'Nothing found.',
                        action: agentAvailable && trimmedQuery.isNotEmpty
                            ? FormaButton(
                                label: 'Search "$trimmedQuery" with AI',
                                leading: const FormaIcon(
                                  FormaSymbol.search,
                                  color: FormaTokens.onAccent,
                                ),
                                onPressed: () =>
                                    showAssistant(context, prompt: agentPrompt),
                              )
                            : null,
                      ),
                    ),
                  ),
                ];
              }

              return [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    FormaTokens.screenPadding,
                    0,
                    FormaTokens.screenPadding,
                    24,
                  ),
                  sliver: SliverList.builder(
                    itemCount:
                        foods.length +
                        (agentAvailable && trimmedQuery.isNotEmpty ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == foods.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: FormaButton(
                            label: 'Search "$trimmedQuery" with AI',
                            secondary: true,
                            leading: const FormaIcon(FormaSymbol.search),
                            onPressed: () =>
                                showAssistant(context, prompt: agentPrompt),
                          ),
                        );
                      }
                      final food = foods[index],
                          selected = data.favorites.contains(food.id);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: FoodLibraryTile(
                          product: food,
                          recent:
                              query.text.isEmpty &&
                              data.recent.contains(food.id),
                          onTap: _picking
                              ? (busy ? null : () => _selectLocal(food))
                              : () => context.push(
                                  '/nutrition/products/${food.id}',
                                ),
                          action: Semantics(
                            toggled: selected,
                            child: FormaIconButton(
                              symbol: FormaSymbol.favorite,
                              tooltip:
                                  '${selected ? 'Remove from favorites' : 'Add to favorites'}: ${food.name}',
                              onPressed: pending.contains(food.id)
                                  ? null
                                  : () => favorite(food.id, !selected),
                              selected: selected,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ];
            },
          ),
        ],
      ),
    );
  }
}

class FoodProductPage extends ConsumerStatefulWidget {
  const FoodProductPage({required this.id, super.key});
  final String id;
  @override
  ConsumerState<FoodProductPage> createState() => _FoodProductPageState();
}

class _FoodProductPageState extends ConsumerState<FoodProductPage> {
  static const _gramPresets = [50, 100, 150, 200];
  final mass = TextEditingController(text: '100'),
      count = TextEditingController(text: '1');
  String? portionId, error;
  bool busy = false, remembered = false;
  @override
  void dispose() {
    mass.dispose();
    count.dispose();
    super.dispose();
  }

  void remember() {
    if (remembered) return;
    remembered = true;
    // Browse history never blocks reading a product or produces a diary fact.
    Future(() async {
      if (!mounted) return;
      try {
        await (await ref.read(foodStoreProvider.future)).remember(widget.id);
      } catch (_) {
        if (mounted) {
          setState(() {
            error = 'Could not save recent view.';
          });
        }
      }
    });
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
      ref.invalidate(foodLibraryProvider);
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

    int? massMg;
    String? inputError;
    FoodPortion? portion;
    FoodNutrients result = FoodNutrients();
    if (food != null) {
      portion = food.portions.where((p) => p.id == portionId).firstOrNull;
      try {
        massMg = portion == null
            ? parseFoodValue(mass.text)
            : (parseFoodValue(count.text) == null
                  ? null
                  : portion.massFor(parseFoodValue(count.text)!));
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
    }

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
          remember();
          final n100 = food.nutrientsPer100g;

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
                              _ProductBadge(
                                label: 'Macros estimated from photo',
                                palette: palette,
                                text: text,
                              ),
                            if (!n100.isComplete)
                              _ProductBadge(
                                label: 'Incomplete macros · — unknown',
                                palette: palette,
                                text: text,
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
                      FoodQuantityField(
                        label: portion == null ? 'Weight, g' : 'Servings',
                        controller: portion == null ? mass : count,
                        step: portion == null ? 10000 : 500,
                        onChanged: () => setState(() {}),
                      ),
                      if (portion == null) ...[
                        FormaChipRow(
                          children: [
                            for (final preset in _gramPresets)
                              FormaChoiceChip(
                                label: '$preset g',
                                selected: massMg == preset * 1000,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  mass.text = '$preset';
                                  setState(() {});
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
                              crossAxisAlignment: CrossAxisAlignment.stretch,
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

class _ProductBadge extends StatelessWidget {
  const _ProductBadge({
    required this.label,
    required this.palette,
    required this.text,
  });

  final String label;
  final FormaPalette palette;
  final TextTheme text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: palette.inset,
      borderRadius: BorderRadius.circular(FormaTokens.chipRadius),
      border: Border.all(color: palette.hairline, width: 0.5),
    ),
    child: Text(
      label,
      style: text.bodySmall?.copyWith(color: palette.secondary),
    ),
  );
}
