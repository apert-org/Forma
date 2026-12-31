import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../design_system/design_system.dart';
import '../../nutrition/application/nutrition_diary_provider.dart';
import '../../nutrition/domain/food_photo_estimate.dart';
import '../../nutrition/domain/food_product.dart';
import '../../nutrition/domain/nutrition_diary.dart';
import '../../nutrition/presentation/food_editor_page.dart';
import '../application/assistant_provider.dart';
import '../data/assistant_tools.dart' show assistantMealLabel;
import '../domain/assistant.dart';
import 'assistant_photo_review_widgets.dart';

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

class _AssistantPhotoReviewState extends ConsumerState<AssistantPhotoReview> {
  late final List<PhotoReviewRow> rows;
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
        .map((i) => PhotoReviewRow(i as AgentJson, fromWeb: isWeb))
        .toList();
  }

  @override
  void dispose() {
    for (final row in rows) {
      row.dispose();
    }
    super.dispose();
  }

  double? _grams(PhotoReviewRow row) => _parseFlexibleNum(row.grams.text);

  bool _hasAnyNutrient(FoodNutrients n) =>
      n.energyMkcal != null ||
      n.proteinMg != null ||
      n.fatMg != null ||
      n.carbsMg != null;

  void _syncInlineEdits(PhotoReviewRow row) {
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

  Future<void> _choose(PhotoReviewRow? row) async {
    final product = await Navigator.of(context).push<FoodProduct>(
      FormaPageRoute(builder: (_) => const PhotoProductSearch()),
    );
    if (!mounted || product == null) return;
    setState(() {
      if (row == null) {
        rows.add(
          PhotoReviewRow({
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

  Future<void> _create(PhotoReviewRow row) async {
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
      unawaited(HapticFeedback.selectionClick());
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
      final controller = ref.read(agentControllerProvider.notifier);
      final draft = <String, dynamic>{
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
      };

      final hasNew = rows.any((r) => r.productId == null);
      if (hasNew) {
        final profile = await ref.read(activeProfileProvider.future);
        if (!mounted) return;
        final ids = ref.read(idGeneratorProvider);
        final photo = _precedingUserPhoto();
        final newProducts = <FoodProduct>[];
        final itemProductIds = <int, String>{};
        for (var i = 0; i < rows.length; i++) {
          final row = rows[i];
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
          newProducts.add(product);
          itemProductIds[i] = product.id;
        }
        await controller.confirmPhotoWithNewProducts(
          operationId: widget.item.operationId!,
          draft: draft,
          newProducts: newProducts,
          itemProductIds: itemProductIds,
          photoBytes: photo?.bytes,
        );
      } else {
        await controller.updatePhoto(widget.item.operationId!, draft);
        if (!mounted) return;
        await controller.confirm(widget.item.operationId!, true);
      }
      if (!mounted) return;
      final state = ref.read(agentControllerProvider);
      final current = state.items
          .where((i) => i.operationId == widget.item.operationId)
          .firstOrNull;
      if (current?.result?['status'] == 'confirmed') {
        unawaited(HapticFeedback.lightImpact());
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

    final productsById = <String, FoodProduct>{
      for (final entry in library.value?.products ?? const <SavedFood>[])
        if (entry.product.accountId == profileId)
          entry.product.id: entry.product,
    };

    final scaled = <FoodNutrients>[];
    for (final row in rows) {
      final product = row.productId == null
          ? null
          : productsById[row.productId!];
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
                  items: {
                    for (final m in MealType.values) m: assistantMealLabel(m),
                  },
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
            Builder(
              builder: (context) {
                final product = row.productId == null
                    ? null
                    : productsById[row.productId!];
                return PhotoDraftCard(
                  key: ObjectKey(row),
                  row: row,
                  product: product,
                  isWeb: isWeb,
                  saving: saving,
                  canRemove: rows.length > 1,
                  hasNutrients: _hasAnyNutrient(
                    product?.nutrientsPer100g ?? row.effectiveNutrients,
                  ),
                  onChanged: () => setState(() => error = null),
                  onInlineChanged: () => setState(() {
                    _syncInlineEdits(row);
                    error = null;
                  }),
                  onToggleInline: () => setState(() {
                    if (row.editingNutrients) {
                      // Keep the editor open while a validation error is active
                      // so the user can always see and fix it.
                      if (row.inlineError == null) {
                        row.editingNutrients = false;
                      }
                    } else {
                      row.openInlineEditor();
                    }
                  }),
                  onSelectPortion: (gramsValue) {
                    unawaited(HapticFeedback.selectionClick());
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
