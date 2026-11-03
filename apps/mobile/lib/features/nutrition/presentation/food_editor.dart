import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/page_motion.dart';
import '../../../design_system/tokens.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../assistant/domain/assistant.dart';
import '../application/food_provider.dart';
import '../domain/food_input.dart';
import '../domain/food_library.dart';
import '../domain/food_photo_estimate.dart';
import '../domain/food_product.dart';
import 'food_controls.dart';
import 'food_photo_page.dart';

class FoodEditorPage extends ConsumerStatefulWidget {
  const FoodEditorPage({
    this.food,
    this.initialName,
    this.initialEstimate,
    this.initialPhoto,
    this.startWithPhoto = false,
    super.key,
  });
  final FoodPhotoEstimate? initialEstimate;
  final AgentPhoto? initialPhoto;
  final bool startWithPhoto;
  final SavedFood? food;
  final String? initialName;
  @override
  ConsumerState<FoodEditorPage> createState() => _FoodEditorPageState();
}

class _PortionDraft {
  _PortionDraft(this.id, [String name = '', String mass = ''])
    : name = TextEditingController(text: name),
      mass = TextEditingController(text: mass);
  final String id;
  final TextEditingController name, mass;
  void dispose() {
    name.dispose();
    mass.dispose();
  }
}

class _FoodEditorPageState extends ConsumerState<FoodEditorPage> {
  late final String id =
      widget.food?.product.id ?? ref.read(idGeneratorProvider).next();
  late final name = TextEditingController(
    text:
        widget.food?.product.name ??
        widget.initialEstimate?.name ??
        widget.initialName ??
        '',
  );
  late final brand = TextEditingController(
    text: widget.food?.product.brand ?? widget.initialEstimate?.brand ?? '',
  );
  late final nutrients =
      [
            widget.food?.product.nutrientsPer100g.energyMkcal ??
                widget.initialEstimate?.nutrients.energyMkcal,
            widget.food?.product.nutrientsPer100g.proteinMg ??
                widget.initialEstimate?.nutrients.proteinMg,
            widget.food?.product.nutrientsPer100g.fatMg ??
                widget.initialEstimate?.nutrients.fatMg,
            widget.food?.product.nutrientsPer100g.carbsMg ??
                widget.initialEstimate?.nutrients.carbsMg,
          ]
          .map(
            (n) => TextEditingController(text: n == null ? '' : foodNumber(n)),
          )
          .toList();
  late final portions =
      widget.food?.product.portions
          .map((p) => _PortionDraft(p.id, p.name, foodNumber(p.massMg)))
          .toList() ??
      <_PortionDraft>[];
  late String original;
  AgentPhoto? photo;
  bool photoLoading = false, photoChanged = false;
  bool estimated = false;
  bool busy = false, leaving = false, asking = false;
  String? error;

  String get snapshot => jsonEncode([
    photo == null ? null : identityHashCode(photo!.bytes),
    name.text,
    brand.text,
    ...nutrients.map((c) => c.text),
    ...portions.expand((p) => [p.id, p.name.text, p.mass.text]),
  ]);

  @override
  void initState() {
    super.initState();
    photo = widget.initialPhoto;
    estimated =
        widget.food?.product.nutrientsEstimated ??
        widget.initialEstimate?.estimated ??
        false;
    original = snapshot;
    if (widget.food != null) {
      photoLoading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadPhoto();
      });
    } else if (widget.startWithPhoto) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openPhoto(recognize: true, startCamera: true);
      });
    }
    photoChanged = widget.initialPhoto != null;
  }

  Future<void> _loadPhoto() async {
    if (!mounted) return;
    try {
      final bytes = await (await ref.read(foodStoreProvider.future))
          .loadPhoto(id);
      if (!mounted) return;
      setState(() {
        photo = bytes == null ? null : AgentPhoto(bytes, 'image/png');
        original = snapshot;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              error = 'Could not open the photo. Go back and reopen the food.',
        );
      }
      return;
    } finally {
      if (mounted) setState(() => photoLoading = false);
    }
  }

  Future<void> _openPhoto({
    bool recognize = false,
    bool startCamera = false,
  }) async {
    if (!mounted || busy || photoLoading) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref.read(activeProfileProvider.future);
      if (!mounted) return;
      final draft = await Navigator.of(context).push<FoodPhotoDraft>(
        FormaPageRoute(
          builder: (_) => FoodPhotoPage(
            photo: photo,
            recognize: recognize,
            startCamera: startCamera,
          ),
        ),
      );
      if (!mounted || draft == null) return;
      setState(() {
        photo = draft.photo;
        photoChanged = true;
        final result = draft.estimate;
        if (result != null) {
          name.text = result.name;
          if (result.brand != null && result.brand!.trim().isNotEmpty) {
            brand.text = result.brand!.trim();
          }
          final n = result.nutrients;
          final values = [n.energyMkcal, n.proteinMg, n.fatMg, n.carbsMg];
          for (var i = 0; i < values.length; i++) {
            nutrients[i].text = values[i] == null ? '' : foodNumber(values[i]!);
          }
          estimated = result.estimated;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is AgentFailure
              ? e.message
              : 'Could not open the photo. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void changed() => setState(() => error = null);

  @override
  void dispose() {
    name.dispose();
    brand.dispose();
    for (final c in nutrients) {
      c.dispose();
    }
    for (final p in portions) {
      p.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (busy || photoLoading) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (name.text.trim().isEmpty) {
        throw const FormatException('Food name is required');
      }
      final values = nutrients.map((c) => parseFoodValue(c.text)).toList();
      final savedPortions = <FoodPortion>[];
      for (final p in portions) {
        final mass = parseFoodValue(p.mass.text);
        if (p.name.text.trim().isEmpty || mass == null || mass <= 0) {
          throw const FormatException(
            'Enter a name and a weight greater than zero for each portion',
          );
        }
        savedPortions.add(
          FoodPortion(id: p.id, name: p.name.text.trim(), massMg: mass),
        );
      }
      final store = await ref.read(foodStoreProvider.future);
      await store.save(
        FoodProduct(
          id: id,
          accountId: store.accountId,
          name: name.text.trim(),
          brand: brand.text.trim().isEmpty ? null : brand.text.trim(),
          nutrientsPer100g: FoodNutrients(
            energyMkcal: values[0],
            proteinMg: values[1],
            fatMg: values[2],
            carbsMg: values[3],
          ),
          portions: savedPortions,
          nutrientsEstimated: estimated,
        ),
        expectedRevision: widget.food?.revision ?? 0,
        photoBytes: photo?.bytes,
        replacePhoto: photoChanged,
      );
      ref.invalidate(foodLibraryProvider);
      if (!mounted) return;
      setState(() {
        leaving = true;
        busy = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop(id);
      });
    } on StaleFoodEdit {
      if (mounted) {
        setState(
          () => error = 'This food was changed elsewhere. Reopen it. Your input here is kept.',
        );
      }
    } on FormatException catch (e) {
      if (mounted) setState(() => error = e.message.toString());
    } on ArgumentError {
      if (mounted) {
        setState(() => error = 'Check the values and field lengths.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not save the food. Please try again.');
      }
    } finally {
      if (mounted && busy) setState(() => busy = false);
    }
  }

  Future<void> confirmExit() async {
    if (asking || busy || photoLoading) return;
    if (snapshot == original) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    asking = true;
    final discard = await showFormaConfirmDialog(
      context: context,
      title: 'Discard changes?',
      message: 'Your edits to this food will be lost.',
      confirmLabel: 'Discard changes',
      cancelLabel: 'Keep editing',
      destructive: true,
    );
    asking = false;
    if (discard == true && mounted) {
      setState(() => leaving = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  double? _parseG(TextEditingController c) {
    try {
      final mg = parseFoodValue(c.text);
      return mg == null ? null : mg / 1000.0;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    final kcalVal = _parseG(nutrients[0]);
    final protVal = _parseG(nutrients[1]);
    final fatVal = _parseG(nutrients[2]);
    final carbsVal = _parseG(nutrients[3]);
    final macroKcal = protVal != null && fatVal != null && carbsVal != null
        ? protVal * 4 + fatVal * 9 + carbsVal * 4
        : null;
    final macroMismatch =
        macroKcal != null &&
        macroKcal > 0 &&
        kcalVal != null &&
        (macroKcal - kcalVal).abs() > 30 &&
        (macroKcal - kcalVal).abs() / macroKcal > 0.15;

    return PopScope(
      canPop: leaving || (!busy && snapshot == original),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) confirmExit();
      },
      child: FormaScaffold(
        title: widget.food == null ? 'New food' : 'Edit food',
        onBack: confirmExit,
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
              label: 'Save food',
              loading: busy,
              onPressed: busy || photoLoading ? null : save,
            ),
          ],
        ),
        body: AbsorbPointer(
          absorbing: busy || photoLoading,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              FormaTokens.screenPadding,
              8,
              FormaTokens.screenPadding,
              FormaTokens.screenPadding + 24,
            ),
            children: [
              FormaButton(
                label: 'Fill from photo with AI',
                leading: const FormaIcon(
                  FormaSymbol.camera,
                  color: FormaTokens.onAccent,
                ),
                onPressed: () => _openPhoto(recognize: true),
              ),
              const SizedBox(height: 10),
              Text(
                widget.initialEstimate?.fromWeb == true
                    ? 'From web search · review before saving'
                    : estimated
                    ? 'From photo · review before saving'
                    : 'Start with a photo or fill in the fields manually.',
                style: text.bodySmall?.copyWith(color: palette.secondary),
              ),
              const SizedBox(height: 18),
              FormaIsland(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FormaField(
                      label: 'Name',
                      hint: 'e.g., Rolled oats',
                      controller: name,
                      onChanged: (_) => changed(),
                    ),
                    const SizedBox(height: 12),
                    FormaField(
                      label: 'Brand · optional',
                      hint: 'e.g., Quaker',
                      controller: brand,
                      onChanged: (_) => changed(),
                    ),
                    const SizedBox(height: 16),
                    if (photoLoading)
                      Text(
                        'Opening photo…',
                        style: text.bodySmall?.copyWith(
                          color: palette.secondary,
                        ),
                      )
                    else if (photo == null)
                      FormaButton(
                        label: 'Attach photo',
                        secondary: true,
                        compact: true,
                        leading: const FormaIcon(FormaSymbol.photo),
                        onPressed: _openPhoto,
                      )
                    else
                      Row(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                FormaTokens.fieldRadius,
                              ),
                              border: Border.all(
                                color: palette.hairline,
                                width: 0.5,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                FormaTokens.fieldRadius,
                              ),
                              child: ColoredBox(
                                color: FormaTokens.mediaSurface,
                                child: Image.memory(
                                  photo!.bytes,
                                  width: 56,
                                  height: 56,
                                  fit: BoxFit.cover,
                                  semanticLabel: 'Food photo',
                                  errorBuilder: (_, _, _) => const SizedBox(
                                    width: 56,
                                    height: 56,
                                    child: Center(
                                      child: FormaIcon(FormaSymbol.photo),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FormaButton(
                              label: 'Change photo',
                              secondary: true,
                              compact: true,
                              onPressed: _openPhoto,
                            ),
                          ),
                          const SizedBox(width: 8),
                          FormaIconButton(
                            symbol: FormaSymbol.trash,
                            tooltip: 'Remove photo',
                            destructive: true,
                            onPressed: () => setState(() {
                              photo = null;
                              photoChanged = true;
                            }),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FormaIsland(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Per 100 g', style: text.titleLarge),
                    const SizedBox(height: 6),
                    Text(
                      'Leave a field empty if the value is unknown.',
                      style: text.bodySmall?.copyWith(color: palette.secondary),
                    ),
                    const SizedBox(height: 14),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final twoCol =
                            constraints.maxWidth >= 280 && textScale <= 1.35;
                        Widget nutrientField(
                          String label,
                          String hint,
                          TextEditingController ctrl,
                          Color? dotColor,
                        ) => TextField(
                          controller: ctrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: text.titleSmall?.copyWith(
                            fontFeatures: FormaText.figures,
                          ),
                          decoration: InputDecoration(
                            labelText: label,
                            hintText: hint,
                            prefixIcon: dotColor == null
                                ? null
                                : Padding(
                                    padding: const EdgeInsets.only(
                                      left: 14,
                                      right: 8,
                                    ),
                                    child: Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: dotColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                            prefixIconConstraints: dotColor == null
                                ? null
                                : const BoxConstraints(
                                    minWidth: 26,
                                    minHeight: 16,
                                  ),
                          ),
                          onChanged: (_) => setState(() {
                            error = null;
                            if (estimated) estimated = false;
                          }),
                        );

                        final fields = [
                          nutrientField(
                            'Calories, kcal',
                            '350',
                            nutrients[0],
                            null,
                          ),
                          nutrientField(
                            'Protein, g',
                            '12',
                            nutrients[1],
                            FormaTokens.protein,
                          ),
                          nutrientField(
                            'Fat, g',
                            '6',
                            nutrients[2],
                            FormaTokens.fat,
                          ),
                          nutrientField(
                            'Carbs, g',
                            '62',
                            nutrients[3],
                            FormaTokens.carbs,
                          ),
                        ];
                        if (!twoCol) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < fields.length; i++) ...[
                                if (i > 0) const SizedBox(height: 10),
                                fields[i],
                              ],
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: fields[0]),
                                const SizedBox(width: 10),
                                Expanded(child: fields[1]),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: fields[2]),
                                const SizedBox(width: 10),
                                Expanded(child: fields[3]),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                    if (macroKcal != null) ...[
                      const SizedBox(height: 14),
                      FormaMacroBar(
                        proteinG: protVal,
                        fatG: fatVal,
                        carbsG: carbsVal,
                        height: 4,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        macroMismatch
                            ? 'From macros ≈ ${formaNumber(macroKcal, decimals: 0)} kcal — check numbers'
                            : 'From macros ≈ ${formaNumber(macroKcal, decimals: 0)} kcal',
                        style: text.bodySmall?.copyWith(
                          color: macroMismatch
                              ? FormaTokens.warning
                              : palette.secondary,
                          fontFeatures: FormaText.figures,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FormaIsland(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('Portions', style: text.titleLarge),
                        ),
                        if (portions.isNotEmpty)
                          Text(
                            '${portions.length}',
                            style: text.bodySmall?.copyWith(
                              color: palette.secondary,
                              fontWeight: FontWeight.w600,
                              fontFeatures: FormaText.figures,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      portions.isEmpty
                          ? 'Add a common serving if you know its weight.'
                          : 'Portions let you log food quickly without weighing again.',
                      style: text.bodySmall?.copyWith(color: palette.secondary),
                    ),
                    const SizedBox(height: 14),
                    for (var i = 0; i < portions.length; i++) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(FormaTokens.tilePadding),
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
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Portion ${i + 1}',
                                    style: text.labelMedium?.copyWith(
                                      color: palette.secondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                FormaIconButton(
                                  symbol: FormaSymbol.trash,
                                  tooltip: 'Remove portion',
                                  destructive: true,
                                  tonal: false,
                                  onPressed: busy
                                      ? null
                                      : () {
                                          final portion = portions[i];
                                          setState(() => portions.removeAt(i));
                                          WidgetsBinding.instance
                                              .addPostFrameCallback(
                                                (_) => portion.dispose(),
                                              );
                                        },
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            FormaField(
                              label: 'Portion name',
                              hint: 'e.g., 1 piece, cup, bowl',
                              controller: portions[i].name,
                              onChanged: (_) => changed(),
                            ),
                            const SizedBox(height: 10),
                            FoodQuantityField(
                              label: 'Portion weight, g',
                              hint: 'in grams, e.g., 180',
                              controller: portions[i].mass,
                              onChanged: changed,
                            ),
                          ],
                        ),
                      ),
                    ],
                    FormaButton(
                      label: 'Add portion',
                      secondary: true,
                      onPressed: busy || portions.length >= 100
                          ? null
                          : () {
                              setState(
                                () => portions.add(
                                  _PortionDraft(
                                    ref.read(idGeneratorProvider).next(),
                                  ),
                                ),
                              );
                            },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
            ],
          ),
        ),
      ),
    );
  }
}
