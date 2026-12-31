import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/profile/local_profile_provider.dart';
import '../../../design_system/design_system.dart';
import '../../nutrition/application/nutrition_diary_provider.dart';
import '../../nutrition/domain/food_photo_estimate.dart';
import '../../nutrition/domain/food_product.dart';
import '../../nutrition/domain/food_search.dart';
import '../../nutrition/presentation/food_editor_page.dart';
import '../domain/assistant.dart';

class PhotoReviewRow {
  PhotoReviewRow(AgentJson item, {bool fromWeb = false})
    : name = item['name'] as String,
      brand =
          item['brand'] is String && (item['brand'] as String).trim().isNotEmpty
          ? (item['brand'] as String).trim()
          : null,
      productId = item['product_id'] as String?,
      estimate = FoodPhotoEstimate.fromJson(item, fromWeb: fromWeb),
      grams = TextEditingController(
        text: item['grams'] == null
            ? ''
            : formaNumber(item['grams'] as num, decimals: 3),
      ) {
    effectiveNutrients = estimate.nutrients;
  }

  final FoodPhotoEstimate estimate;
  String name;
  String? brand;
  String? productId;
  late FoodNutrients effectiveNutrients;
  final TextEditingController grams;

  bool editingNutrients = false;
  bool nutrientsEdited = false;
  String? inlineError;

  TextEditingController? nameCtrl;
  TextEditingController? brandCtrl;
  TextEditingController? kcalCtrl;
  TextEditingController? proteinCtrl;
  TextEditingController? fatCtrl;
  TextEditingController? carbsCtrl;

  void openInlineEditor() {
    nameCtrl ??= TextEditingController(text: name);
    brandCtrl ??= TextEditingController(text: brand ?? '');
    kcalCtrl ??= TextEditingController(
      text: effectiveNutrients.energyMkcal == null
          ? ''
          : formaNumber(effectiveNutrients.energyMkcal! / 1000, decimals: 1),
    );
    proteinCtrl ??= TextEditingController(
      text: effectiveNutrients.proteinMg == null
          ? ''
          : formaNumber(effectiveNutrients.proteinMg! / 1000, decimals: 1),
    );
    fatCtrl ??= TextEditingController(
      text: effectiveNutrients.fatMg == null
          ? ''
          : formaNumber(effectiveNutrients.fatMg! / 1000, decimals: 1),
    );
    carbsCtrl ??= TextEditingController(
      text: effectiveNutrients.carbsMg == null
          ? ''
          : formaNumber(effectiveNutrients.carbsMg! / 1000, decimals: 1),
    );
    editingNutrients = true;
  }

  void dispose() {
    grams.dispose();
    nameCtrl?.dispose();
    brandCtrl?.dispose();
    kcalCtrl?.dispose();
    proteinCtrl?.dispose();
    fatCtrl?.dispose();
    carbsCtrl?.dispose();
  }
}

class PhotoDraftCard extends StatelessWidget {
  const PhotoDraftCard({
    super.key,
    required this.row,
    required this.product,
    required this.isWeb,
    required this.saving,
    required this.canRemove,
    required this.hasNutrients,
    required this.onChanged,
    required this.onInlineChanged,
    required this.onToggleInline,
    required this.onSelectPortion,
    required this.onChoose,
    required this.onOpenFullEditor,
    required this.onRemove,
  });

  final PhotoReviewRow row;
  final FoodProduct? product;
  final bool isWeb;
  final bool saving;
  final bool canRemove;
  final bool hasNutrients;
  final VoidCallback onChanged;
  final VoidCallback onInlineChanged;
  final VoidCallback onToggleInline;
  final ValueChanged<double> onSelectPortion;
  final VoidCallback onChoose;
  final VoidCallback onOpenFullEditor;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    final per100 = product?.nutrientsPer100g ?? row.effectiveNutrients;
    final brand = product?.brand ?? row.brand;
    final quickGrams = <(String label, double grams)>[
      if (product != null && product!.portions.isNotEmpty)
        for (final portion in product!.portions.take(3))
          (
            '${portion.name} (${formaNumber(portion.massMg / 1000, decimals: 0)} g)',
            portion.massMg / 1000,
          ),
      for (final g in [50.0, 100.0, 150.0, 200.0])
        ('${formaNumber(g, decimals: 0)} g', g),
    ];

    return FormaIsland(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(row.name, style: t.titleMedium),
                    if (brand != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        brand,
                        style: t.bodySmall?.copyWith(color: p.secondary),
                      ),
                    ],
                  ],
                ),
              ),
              if (canRemove)
                IconButton(
                  tooltip: 'Remove ${row.name}',
                  onPressed: saving ? null : onRemove,
                  icon: const FormaIcon(FormaSymbol.clear),
                ),
            ],
          ),
          if (row.estimate.sourceNote != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: p.inset,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.hairline, width: 0.5),
                ),
                child: Text(
                  'Source: ${row.estimate.sourceNote}',
                  style: t.labelMedium?.copyWith(color: p.secondary),
                ),
              ),
            ),
          ],
          if (hasNutrients) ...[
            const SizedBox(height: 12),
            FormaMacroPanel(
              caption: 'Per 100 g',
              kcal: per100.energyMkcal == null
                  ? null
                  : per100.energyMkcal! / 1000,
              proteinG: per100.proteinMg == null
                  ? null
                  : per100.proteinMg! / 1000,
              fatG: per100.fatMg == null ? null : per100.fatMg! / 1000,
              carbsG: per100.carbsMg == null ? null : per100.carbsMg! / 1000,
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: row.grams,
            enabled: !saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: t.titleSmall?.copyWith(fontFeatures: FormaText.figures),
            decoration: const InputDecoration(
              labelText: 'Weight',
              suffixText: 'g',
            ),
            onChanged: (_) => onChanged(),
          ),
          const SizedBox(height: 10),
          FormaChipRow(
            children: [
              for (final chip in quickGrams)
                FormaChoiceChip(
                  label: chip.$1,
                  selected: false,
                  onTap: saving ? null : () => onSelectPortion(chip.$2),
                ),
            ],
          ),
          if (row.productId == null) ...[
            FormaAnimatedSize(
              duration: FormaMotion.duration(context, FormaMotion.message),
              curve: FormaMotion.curve,
              alignment: Alignment.topCenter,
              child: row.editingNutrients
                  ? _InlineNutrientEditor(
                      row: row,
                      saving: saving,
                      onChanged: onInlineChanged,
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 12),
            FormaButton(
              label: row.editingNutrients ? 'Done' : 'Edit nutrition',
              secondary: true,
              compact: true,
              onPressed: saving ? null : onToggleInline,
            ),
            const SizedBox(height: 8),
            FormaButton(
              label: isWeb
                  ? 'Review and create product'
                  : 'Create from AI estimate',
              secondary: true,
              compact: true,
              onPressed: saving ? null : onOpenFullEditor,
            ),
            const SizedBox(height: 8),
            FormaButton(
              label: 'Choose from catalog',
              secondary: true,
              compact: true,
              onPressed: saving ? null : onChoose,
            ),
          ] else ...[
            const SizedBox(height: 12),
            FormaButton(
              label: 'Replace product',
              secondary: true,
              compact: true,
              onPressed: saving ? null : onChoose,
            ),
          ],
        ],
      ),
    );
  }
}

class _InlineNutrientEditor extends StatelessWidget {
  const _InlineNutrientEditor({
    required this.row,
    required this.saving,
    required this.onChanged,
  });

  final PhotoReviewRow row;
  final bool saving;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.inset,
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          border: Border.all(color: p.hairline, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Name and nutrition per 100 g',
              style: t.labelMedium?.copyWith(color: p.secondary),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: row.nameCtrl,
              enabled: !saving,
              decoration: const InputDecoration(labelText: 'Name'),
              onChanged: (_) => onChanged(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: row.kcalCtrl,
                    enabled: !saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'kcal'),
                    onChanged: (_) => onChanged(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: row.proteinCtrl,
                    enabled: !saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Protein, g'),
                    onChanged: (_) => onChanged(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: row.fatCtrl,
                    enabled: !saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Fat, g'),
                    onChanged: (_) => onChanged(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: row.carbsCtrl,
                    enabled: !saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Carbs, g'),
                    onChanged: (_) => onChanged(),
                  ),
                ),
              ],
            ),
            if (row.inlineError != null) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  row.inlineError!,
                  style: t.bodySmall?.copyWith(color: p.errorText),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class PhotoProductSearch extends ConsumerStatefulWidget {
  const PhotoProductSearch({super.key});

  @override
  ConsumerState<PhotoProductSearch> createState() => _PhotoProductSearchState();
}

class _PhotoProductSearchState extends ConsumerState<PhotoProductSearch> {
  String query = '';
  bool creating = false;
  String? error;

  Future<void> _create() async {
    if (creating) return;
    FocusScope.of(context).unfocus();
    setState(() {
      creating = true;
      error = null;
    });
    final profileId =
        ref.read(activeProfileProvider).value?.id ?? localProfileId;
    try {
      final id = await Navigator.of(context).push<String>(
        FormaPageRoute(builder: (_) => FoodEditorPage(initialName: query)),
      );
      if (!mounted || id == null) return;
      final library = await ref.read(foodLibraryProvider.future);
      if (!mounted) return;
      final product = library.find(id)?.product;
      if (product == null || product.accountId != profileId) {
        throw const AgentFailure('conflict');
      }
      Navigator.of(context).pop(product);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not select the created product. Try searching.',
        );
      }
    } finally {
      if (mounted) setState(() => creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    final library = ref.watch(foodLibraryProvider);
    final profileId =
        ref.watch(activeProfileProvider).value?.id ?? localProfileId;
    final products =
        library.value?.products
            .map((entry) => entry.product)
            .where((prod) => prod.accountId == profileId)
            .toList() ??
        <FoodProduct>[];
    final favoriteIds = library.value?.favorites ?? const <String>{};
    final recentIds = library.value?.recent ?? const <String>[];
    final results = FoodSearch(accountId: profileId, products: products)
        .search(query, favoriteIds: favoriteIds, recentIds: recentIds)
        .take(100)
        .toList();

    return FormaScaffold(
      title: 'Choose product',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              FormaTokens.screenPadding,
              8,
              FormaTokens.screenPadding,
              12,
            ),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Product name',
                prefixIcon: Padding(
                  padding: EdgeInsets.all(12),
                  child: FormaIcon(FormaSymbol.search),
                ),
              ),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          Expanded(
            child: library.isLoading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(FormaTokens.screenPadding),
                      child: FormaStatus(
                        kind: FormaStatusKind.loading,
                        message: 'Loading catalog...',
                      ),
                    ),
                  )
                : library.hasError
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(FormaTokens.screenPadding),
                      child: FormaStatus(
                        kind: FormaStatusKind.error,
                        message: 'Could not load your food catalog.',
                        action: FormaButton(
                          label: 'Retry loading catalog',
                          secondary: true,
                          onPressed: () => ref.invalidate(foodLibraryProvider),
                        ),
                      ),
                    ),
                  )
                : results.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(FormaTokens.screenPadding),
                      child: FormaStatus(
                        kind: FormaStatusKind.empty,
                        symbol: FormaSymbol.search,
                        message: 'Nothing found. Try another search.',
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      FormaTokens.screenPadding,
                      0,
                      FormaTokens.screenPadding,
                      FormaTokens.screenPadding,
                    ),
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final product = results[i];
                      final isFav = favoriteIds.contains(product.id);
                      final n = product.nutrientsPer100g;
                      return FormaCard(
                        onTap: () => Navigator.pop(context, product),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(product.name, style: t.titleSmall),
                                      if (product.brand != null) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          product.brand!,
                                          style: t.bodySmall?.copyWith(
                                            color: p.secondary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (isFav) ...[
                                  const SizedBox(width: 8),
                                  FormaIcon(
                                    FormaSymbol.favorite,
                                    size: 18,
                                    color: p.accentText,
                                    filled: true,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 10),
                            FormaMacroPanel(
                              compact: true,
                              caption: 'per 100 g',
                              kcal: n.energyMkcal == null
                                  ? null
                                  : n.energyMkcal! / 1000,
                              proteinG: n.proteinMg == null
                                  ? null
                                  : n.proteinMg! / 1000,
                              fatG: n.fatMg == null ? null : n.fatMg! / 1000,
                              carbsG: n.carbsMg == null
                                  ? null
                                  : n.carbsMg! / 1000,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                FormaTokens.screenPadding,
                4,
                FormaTokens.screenPadding,
                0,
              ),
              child: Text(error!, style: TextStyle(color: p.errorText)),
            ),
        ],
      ),
      bottomAction: FormaButton(
        label: 'Create custom product',
        secondary: true,
        onPressed: creating ? null : _create,
      ),
    );
  }
}
