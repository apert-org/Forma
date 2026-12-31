import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../core/time/clock.dart';
import '../../../design_system/design_system.dart';
import '../../assistant/presentation/assistant_sheet.dart';
import '../application/nutrition_diary_provider.dart';
import '../domain/food_product.dart';
import '../domain/food_search.dart';
import '../domain/nutrition_diary.dart';
import 'food_controls.dart';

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

  // Cache FoodSearch index so typing doesn't re-normalize every product.
  String? _indexedAccountId;
  List<SavedFood>? _indexedProducts;
  FoodSearch? _searchIndex;

  bool get _picking => widget.targetMeal != null && widget.targetDate != null;

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  FoodSearch _indexFor(String accountId, List<SavedFood> products) {
    if (_searchIndex == null ||
        _indexedAccountId != accountId ||
        !identical(_indexedProducts, products)) {
      _indexedAccountId = accountId;
      _indexedProducts = products;
      _searchIndex = FoodSearch(
        accountId: accountId,
        products: products.map((f) => f.product),
      );
    }
    return _searchIndex!;
  }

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
    if (!mounted || !_picking || createdId == null) return;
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
                      'For ${widget.targetMeal!.label.toLowerCase()} · ${formaDateLabel(diaryDate(widget.targetDate!), now)}',
                      style: text.bodyMedium?.copyWith(
                        color: palette.secondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: query,
                    builder: (context, value, _) => FormaField(
                      label: 'Search by name or brand',
                      controller: query,
                      prefixIcon: const Padding(
                        padding: EdgeInsets.all(14),
                        child: FormaIcon(FormaSymbol.search, size: 18),
                      ),
                      suffixIcon: value.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const FormaIcon(
                                FormaSymbol.clear,
                                size: 18,
                              ),
                              onPressed: query.clear,
                            ),
                    ),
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
              final index = _indexFor(accountId, data.products);
              return [
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: query,
                  builder: (context, value, _) {
                    final rawQuery = value.text;
                    final trimmedQuery = rawQuery.trim();
                    final foods = index.search(
                      rawQuery,
                      favoriteIds: data.favorites,
                      recentIds: data.recent,
                      favoritesOnly: filter == 'favorites',
                    );
                    final agentPrompt = _picking
                        ? 'Find "$trimmedQuery" and add it to ${widget.targetMeal!.label.toLowerCase()}'
                        : 'Find "$trimmedQuery" and save it to my foods';

                    if (foods.isEmpty) {
                      return SliverPadding(
                        padding: const EdgeInsets.all(
                          FormaTokens.screenPadding,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: FormaStatus(
                            kind: FormaStatusKind.empty,
                            message: data.products.isEmpty
                                ? 'Save your first food.'
                                : filter == 'favorites' && rawQuery.isEmpty
                                ? 'No favorite foods yet.'
                                : 'Nothing found.',
                            action: trimmedQuery.isNotEmpty
                                ? FormaButton(
                                    label: 'Search "$trimmedQuery" with AI',
                                    leading: const FormaIcon(
                                      FormaSymbol.search,
                                      color: FormaTokens.onAccent,
                                    ),
                                    onPressed: () => showAssistant(
                                      context,
                                      prompt: agentPrompt,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      );
                    }

                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        FormaTokens.screenPadding,
                        0,
                        FormaTokens.screenPadding,
                        24,
                      ),
                      sliver: SliverList.builder(
                        itemCount:
                            foods.length + (trimmedQuery.isNotEmpty ? 1 : 0),
                        itemBuilder: (context, idx) {
                          if (idx == foods.length) {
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
                          final food = foods[idx];
                          final selected = data.favorites.contains(food.id);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: FoodLibraryTile(
                              product: food,
                              recent:
                                  rawQuery.isEmpty &&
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
                    );
                  },
                ),
              ];
            },
          ),
        ],
      ),
    );
  }
}
