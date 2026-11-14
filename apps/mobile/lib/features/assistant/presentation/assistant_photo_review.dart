import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/page_motion.dart';
import '../../../design_system/tokens.dart';
import '../../nutrition/application/food_provider.dart';
import '../../nutrition/domain/food_photo_estimate.dart';
import '../../nutrition/domain/food_product.dart';
import '../../nutrition/domain/food_search.dart';
import '../../nutrition/domain/nutrition_diary.dart';
import '../../nutrition/presentation/food_editor.dart';
import '../application/assistant_provider.dart';
import '../domain/assistant.dart';

String _mealLabel(MealType meal) => switch (meal) {
  MealType.breakfast => 'Breakfast',
  MealType.lunch => 'Lunch',
  MealType.dinner => 'Dinner',
  MealType.snack => 'Snack',
};

double? _parseFlexibleNum(String raw) {
  var cleaned = raw.trim().replaceAll(' ', '').replaceAll('\u00a0', '');
  if (cleaned.isEmpty) return null;
  if (cleaned.contains(',') && cleaned.contains('.')) {
    cleaned = cleaned.replaceAll(',', '');
  } else if (cleaned.contains(',')) {
    final parts = cleaned.split(',');
    if (parts.length == 2 && parts.last.length <= 2) {
      cleaned = '${parts.first}.${parts.last}';
    } else {
      cleaned = cleaned.replaceAll(',', '');
    }
  }
  return double.tryParse(cleaned);
}

class AssistantPhotoReview extends ConsumerStatefulWidget {
  const AssistantPhotoReview({super.key, required this.item});
  final AgentItem item;

  @override
  ConsumerState<AssistantPhotoReview> createState() =>
      _AssistantPhotoReviewState();
}

class _PhotoRow {
  _PhotoRow(AgentJson item, {bool fromWeb = false})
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

class _AssistantPhotoReviewState extends ConsumerState<AssistantPhotoReview> {
  late final List<_PhotoRow> rows;
  late String date;
  late MealType meal;
  late final bool isWeb;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final draft = widget.item.result!['photo_food'] as AgentJson;
    date = draft['date'] as String;
    meal = MealType.fromValue(draft['meal'] as String);
    isWeb = draft['source'] == 'web';
    rows = (draft['items'] as List)
        .map((i) => _PhotoRow(i as AgentJson, fromWeb: isWeb))
        .toList();
  }

  @override
  void dispose() {
    for (final row in rows) {
      row.dispose();
    }
    super.dispose();
  }

  double? _grams(_PhotoRow row) => _parseFlexibleNum(row.grams.text);

  bool _hasAnyNutrient(FoodNutrients n) =>
      n.energyMkcal != null ||
      n.proteinMg != null ||
      n.fatMg != null ||
      n.carbsMg != null;

  void _syncInlineEdits(_PhotoRow row) {
    final nextName = row.nameCtrl?.text.trim() ?? row.name;
    final nextBrand = row.brandCtrl?.text.trim();
    row.name = nextName.isEmpty ? row.name : nextName;
    row.brand = nextBrand == null || nextBrand.isEmpty ? null : nextBrand;

    int? parseNutrient(TextEditingController? ctrl, double max, String label) {
      final raw = ctrl?.text.trim() ?? '';
      if (raw.isEmpty) return null;
      final parsed = _parseFlexibleNum(raw);
      if (parsed == null || !parsed.isFinite || parsed < 0 || parsed > max) {
        throw FormatException(
          '$label: enter 0 to ${formaNumber(max, decimals: 0)}',
        );
      }
      return (parsed * 1000).round();
    }

    try {
      row.effectiveNutrients = FoodNutrients(
        energyMkcal: parseNutrient(row.kcalCtrl, 1000, 'Calories'),
        proteinMg: parseNutrient(row.proteinCtrl, 100, 'Protein'),
        fatMg: parseNutrient(row.fatCtrl, 100, 'Fat'),
        carbsMg: parseNutrient(row.carbsCtrl, 100, 'Carbs'),
      );
      row.inlineError = null;
      row.nutrientsEdited = true;
    } on FormatException catch (e) {
      row.inlineError = e.message;
    }
  }

  AgentPhoto? _precedingUserPhoto() {
    if (isWeb) return null;
    final items = ref.read(agentControllerProvider).items;
    final index = items.indexWhere(
      (i) => i.operationId == widget.item.operationId,
    );
    return (index < 0 ? <AgentItem>[] : items.take(index).toList()).reversed
        .where((i) => i.role == 'user')
        .firstOrNull
        ?.photo;
  }

  Future<void> _choose(_PhotoRow? row) async {
    final product = await Navigator.of(context).push<FoodProduct>(
      FormaPageRoute(builder: (_) => const _PhotoProductSearch()),
    );
    if (!mounted || product == null) return;
    setState(() {
      if (row == null) {
        rows.add(
          _PhotoRow({
            'name': product.name,
            if (product.brand != null) 'brand': product.brand,
            'product_id': product.id,
            'grams': null,
          }),
        );
      } else {
        row.name = product.name;
        row.brand = product.brand;
        row.productId = product.id;
        row.effectiveNutrients = product.nutrientsPer100g;
        row.editingNutrients = false;
        row.inlineError = null;
      }
      error = null;
    });
  }

  Future<void> _create(_PhotoRow row) async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final store = await ref.read(foodStoreProvider.future);
      if (!mounted) return;
      final photo = _precedingUserPhoto();
      final estimate = FoodPhotoEstimate(
        name: row.name,
        brand: row.brand,
        sourceNote: row.estimate.sourceNote,
        estimated: row.nutrientsEdited ? false : row.estimate.estimated,
        fromWeb: row.estimate.fromWeb,
        nutrients: row.effectiveNutrients,
      );
      final id = await Navigator.of(context).push<String>(
        FormaPageRoute(
          builder: (_) =>
              FoodEditorPage(initialEstimate: estimate, initialPhoto: photo),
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
      if (product == null) return;
      setState(() {
        row.name = product.name;
        row.brand = product.brand;
        row.productId = product.id;
        row.effectiveNutrients = product.nutrientsPer100g;
        row.editingNutrients = false;
        row.inlineError = null;
        error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not open the product. Please try again.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _pickDate() async {
    final first = DateTime(2000);
    final last = DateTime(2200, 12, 31);
    final parsed = DateTime.tryParse(date) ?? DateTime.now();
    final initial = parsed.isBefore(first)
        ? first
        : parsed.isAfter(last)
        ? last
        : parsed;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (mounted && picked != null) {
      HapticFeedback.selectionClick();
      setState(
        () => date =
            '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}',
      );
    }
  }

  Future<void> _save() async {
    if (saving) return;
    if (rows.isEmpty ||
        rows.any((r) {
          final g = _grams(r);
          return r.name.trim().isEmpty ||
              r.inlineError != null ||
              g == null ||
              !g.isFinite ||
              g <= 0 ||
              g > 5000;
        })) {
      setState(
        () => error = 'Check the food name, nutrition values, and enter a weight between 1 and 5,000 g.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final hasNew = rows.any((r) => r.productId == null);
      if (hasNew) {
        final store = await ref.read(foodStoreProvider.future);
        if (!mounted) return;
        final profile = await ref.read(activeProfileProvider.future);
        if (!mounted) return;
        final ids = ref.read(idGeneratorProvider);
        final photo = _precedingUserPhoto();
        for (final row in rows) {
          if (row.productId != null) continue;
          final product = FoodProduct(
            id: ids.next(),
            accountId: profile.id,
            name: row.name.trim(),
            brand: row.brand,
            nutrientsEstimated: row.nutrientsEdited
                ? false
                : row.estimate.estimated,
            nutrientsPer100g: row.effectiveNutrients,
          );
          await store.save(
            product,
            expectedRevision: 0,
            photoBytes: photo?.bytes,
            replacePhoto: photo != null,
          );
          row.productId = product.id;
        }
      }
      if (!mounted) return;
      final controller = ref.read(agentControllerProvider.notifier);
      await controller.updatePhoto(widget.item.operationId!, {
        'date': date,
        'meal': meal.value,
        if (isWeb) 'source': 'web',
        'items': [
          for (final row in rows)
            {
              'name': row.name.trim(),
              'product_id': row.productId,
              'grams': _grams(row),
            },
        ],
      });
      if (!mounted) return;
      await controller.confirm(widget.item.operationId!, true);
      if (!mounted) return;
      final state = ref.read(agentControllerProvider);
      final current = state.items
          .where((i) => i.operationId == widget.item.operationId)
          .firstOrNull;
      if (current?.result?['status'] == 'confirmed') {
        HapticFeedback.lightImpact();
        Navigator.of(context).pop();
      } else {
        setState(
          () => error = state.error ?? 'Could not save. Please try again.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is AgentFailure
              ? e.message
              : 'Could not save. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _discard() async {
    if (saving) return;
    setState(() => saving = true);
    await ref
        .read(agentControllerProvider.notifier)
        .confirm(widget.item.operationId!, false);
    if (!mounted) return;
    final current = ref
        .read(agentControllerProvider)
        .items
        .where((i) => i.operationId == widget.item.operationId)
        .firstOrNull;
    if (current?.result?['status'] == 'cancelled') {
      Navigator.pop(context);
    } else {
      setState(() {
        saving = false;
        error = ref.read(agentControllerProvider).error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    final library = ref.watch(foodLibraryProvider);
    final profileId =
        ref.watch(activeProfileProvider).value?.id ?? localProfileId;
    final nowLocal = ref.watch(clockProvider).nowUtc().toLocal();
    final products =
        library.value?.products
            .map((e) => e.product)
            .where((prod) => prod.accountId == profileId)
            .toList() ??
        <FoodProduct>[];

    final scaled = <FoodNutrients>[];
    for (final row in rows) {
      final product = products
          .where((prod) => prod.id == row.productId)
          .firstOrNull;
      final base = product?.nutrientsPer100g ?? row.effectiveNutrients;
      final grams = _grams(row);
      scaled.add(
        grams != null && grams.isFinite && grams > 0 && grams <= 5000
            ? base.forMass((grams * 1000).round())
            : FoodNutrients(),
      );
    }

    double? sumNutrient(int? Function(FoodNutrients) get) {
      if (scaled.isEmpty || scaled.any((n) => get(n) == null)) return null;
      return scaled.fold<int>(0, (sum, n) => sum + get(n)!) / 1000;
    }

    return FormaScaffold(
      title: 'Review food',
      onBack: saving ? null : () => Navigator.pop(context),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          FormaTokens.screenPadding,
          8,
          FormaTokens.screenPadding,
          FormaTokens.screenPadding,
        ),
        children: [
          Text(
            isWeb ? 'Check found nutrition' : 'What is on the plate?',
            style: t.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            isWeb
                ? 'Adjust the portion size or nutrition facts — everything saves in one tap.'
                : 'Adjust weights or swap products before adding them to your diary.',
            style: t.bodySmall?.copyWith(color: p.secondary),
          ),
          const SizedBox(height: 16),
          FormaIsland(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FormaSelect<MealType>(
                  label: 'Meal',
                  value: meal,
                  items: {for (final m in MealType.values) m: _mealLabel(m)},
                  onChanged: saving ? null : (m) => setState(() => meal = m),
                ),
                const SizedBox(height: 10),
                FormaPickerField(
                  label: 'Date',
                  value: formaDateLabel(date, nowLocal),
                  leading: FormaIcon(
                    FormaSymbol.calendar,
                    size: 20,
                    color: p.secondary,
                  ),
                  onTap: saving ? null : _pickDate,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final row in rows) ...[
            _FoodDraftCard(
              key: ObjectKey(row),
              row: row,
              product: products
                  .where((prod) => prod.id == row.productId)
                  .firstOrNull,
              isWeb: isWeb,
              saving: saving,
              canRemove: rows.length > 1,
              hasNutrients: _hasAnyNutrient(
                products
                        .where((prod) => prod.id == row.productId)
                        .firstOrNull
                        ?.nutrientsPer100g ??
                    row.effectiveNutrients,
              ),
              onChanged: () => setState(() {
                error = null;
              }),
              onInlineChanged: () => setState(() {
                _syncInlineEdits(row);
                error = null;
              }),
              onToggleInline: () => setState(() {
                if (row.editingNutrients) {
                  row.editingNutrients = false;
                } else {
                  row.openInlineEditor();
                }
              }),
              onSelectPortion: (gramsValue) {
                HapticFeedback.selectionClick();
                setState(() {
                  row.grams.text = formaNumber(gramsValue, decimals: 1);
                  error = null;
                });
              },
              onChoose: () => _choose(row),
              onOpenFullEditor: () => _create(row),
              onRemove: () {
                setState(() => rows.remove(row));
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => row.dispose(),
                );
              },
            ),
            const SizedBox(height: 12),
          ],
          if (!isWeb && rows.length < 12) ...[
            FormaButton(
              label: 'Add another food',
              secondary: true,
              leading: const FormaIcon(FormaSymbol.plus, size: 18),
              onPressed: saving ? null : () => _choose(null),
            ),
            const SizedBox(height: 14),
          ],
          FormaIsland(
            child: FormaMacroPanel(
              caption: 'Meal total',
              kcal: sumNutrient((n) => n.energyMkcal),
              proteinG: sumNutrient((n) => n.proteinMg),
              fatG: sumNutrient((n) => n.fatMg),
              carbsG: sumNutrient((n) => n.carbsMg),
            ),
          ),
          if (library.hasError) ...[
            const SizedBox(height: 12),
            const FormaStatus(
              kind: FormaStatusKind.error,
              message: 'Could not load your food catalog. New products can still be saved directly.',
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                error!,
                style: t.bodyMedium?.copyWith(color: p.errorText),
              ),
            ),
          ],
        ],
      ),
      bottomAction: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormaButton(
            label: saving ? 'Saving...' : 'Save to diary',
            loading: saving,
            onPressed: saving || library.isLoading ? null : _save,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: saving ? null : _discard,
            style: TextButton.styleFrom(foregroundColor: p.secondary),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
  }
}

class _FoodDraftCard extends StatelessWidget {
  const _FoodDraftCard({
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

  final _PhotoRow row;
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
                  ? Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.inset,
                          borderRadius: BorderRadius.circular(
                            FormaTokens.fieldRadius,
                          ),
                          border: Border.all(color: p.hairline, width: 0.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Name and nutrition per 100 g',
                              style: t.labelMedium?.copyWith(
                                color: p.secondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: row.nameCtrl,
                              enabled: !saving,
                              decoration: const InputDecoration(
                                labelText: 'Name',
                              ),
                              onChanged: (_) => onInlineChanged(),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: row.kcalCtrl,
                                    enabled: !saving,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: const InputDecoration(
                                      labelText: 'kcal',
                                    ),
                                    onChanged: (_) => onInlineChanged(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: row.proteinCtrl,
                                    enabled: !saving,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: const InputDecoration(
                                      labelText: 'Protein, g',
                                    ),
                                    onChanged: (_) => onInlineChanged(),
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
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: const InputDecoration(
                                      labelText: 'Fat, g',
                                    ),
                                    onChanged: (_) => onInlineChanged(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: row.carbsCtrl,
                                    enabled: !saving,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: const InputDecoration(
                                      labelText: 'Carbs, g',
                                    ),
                                    onChanged: (_) => onInlineChanged(),
                                  ),
                                ),
                              ],
                            ),
                            if (row.inlineError != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                row.inlineError!,
                                style: t.bodySmall?.copyWith(
                                  color: p.errorText,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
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

class _PhotoProductSearch extends ConsumerStatefulWidget {
  const _PhotoProductSearch();

  @override
  ConsumerState<_PhotoProductSearch> createState() =>
      _PhotoProductSearchState();
}

class _PhotoProductSearchState extends ConsumerState<_PhotoProductSearch> {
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
