import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../application/nutrition_diary_provider.dart';
import '../domain/food_product.dart';

const foodGramPresets = [50, 100, 150, 200];

String foodNumber(int? value) {
  if (value == null) return '—';
  final fraction = (value % 1000)
      .toString()
      .padLeft(3, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return '${value ~/ 1000}${fraction.isEmpty ? '' : '.$fraction'}';
}

// Display rounding never feeds the stored or editable values.
String foodDisplay(int? value, {int decimals = 1}) {
  if (value == null) return '—';
  final quantum = decimals == 0 ? 1000 : 100;
  final rounded =
      roundFoodRatio(BigInt.from(value), BigInt.from(quantum)) * quantum;
  final parts = foodNumber(rounded).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]},',
  );
  return '$whole${parts.length == 1 ? '' : '.${parts[1]}'}';
}

class FoodPhoto extends ConsumerWidget {
  const FoodPhoto({required this.productId, this.thumbnail = false, super.key});
  final String productId;
  final bool thumbnail;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(foodPhotoProvider(productId)).value;
    if (bytes == null) return const SizedBox.shrink();
    final palette = FormaPalette.of(context);
    final radius = thumbnail ? FormaTokens.fieldRadius : FormaTokens.rowRadius;
    return Padding(
      padding: thumbnail
          ? const EdgeInsets.only(right: 12)
          : const EdgeInsets.only(bottom: 16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: palette.hairline, width: 0.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: ColoredBox(
            color: FormaTokens.mediaSurface,
            child: Image.memory(
              bytes,
              width: thumbnail ? 56 : double.infinity,
              height: thumbnail ? 56 : 190,
              fit: thumbnail ? BoxFit.cover : BoxFit.contain,
              semanticLabel: 'Food photo',
              errorBuilder: (_, _, _) => SizedBox(
                width: thumbnail ? 56 : double.infinity,
                height: thumbnail ? 56 : 190,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MacroDot extends StatelessWidget {
  const MacroDot({
    required this.label,
    required this.value,
    required this.color,
    super.key,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          '$label $value',
          style: text.bodySmall?.copyWith(
            color: palette.secondary,
            fontFeatures: FormaText.figures,
          ),
        ),
      ],
    );
  }
}

class FoodBadgePill extends StatelessWidget {
  const FoodBadgePill({required this.label, this.compact = false, super.key});

  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: palette.inset,
        borderRadius: BorderRadius.circular(FormaTokens.chipRadius),
        border: Border.all(color: palette.hairline, width: 0.5),
      ),
      child: Text(
        label,
        style: (compact ? text.labelSmall : text.bodySmall)?.copyWith(
          color: palette.secondary,
        ),
      ),
    );
  }
}

class FoodPortionField extends StatefulWidget {
  const FoodPortionField({
    required this.grams,
    required this.onChanged,
    this.onValidityChanged,
    super.key,
  });
  final double grams;
  final ValueChanged<double> onChanged;
  final ValueChanged<bool>? onValidityChanged;
  @override
  State<FoodPortionField> createState() => _FoodPortionFieldState();
}

class _FoodPortionFieldState extends State<FoodPortionField> {
  late final controller = TextEditingController(
    text: foodNumber((widget.grams * 1000).round()),
  );
  String? error;
  @override
  void initState() {
    super.initState();
    controller.addListener(change);
  }

  void change() {
    int? value;
    try {
      value = parseFoodValue(controller.text);
    } catch (_) {
      value = null;
    }
    final valid = value != null && value >= 1000 && value <= 5000000;
    if (mounted) {
      final nextError = valid ? null : 'Enter a weight from 1 to 5,000 g';
      if (nextError != error) setState(() => error = nextError);
    }
    widget.onValidityChanged?.call(valid);
    if (valid) widget.onChanged(value / 1000);
  }

  void _selectPreset(int preset) {
    HapticFeedback.selectionClick();
    controller.text = '$preset';
  }

  @override
  void didUpdateWidget(FoodPortionField old) {
    super.didUpdateWidget(old);
    if (old.grams != widget.grams) {
      int? current;
      try {
        current = parseFoodValue(controller.text);
      } catch (_) {
        current = null;
      }
      if (current != (widget.grams * 1000).round()) {
        controller.removeListener(change);
        controller.text = foodNumber((widget.grams * 1000).round());
        controller.addListener(change);
      }
    }
  }

  @override
  void dispose() {
    controller.removeListener(change);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuantityControl(
          label: 'Portion weight, g',
          controller: controller,
          step: 10000,
          scale: 1000,
          minimum: 1000,
          maximum: 5000000,
        ),
        FormaChipRow(
          children: [
            for (final preset in foodGramPresets)
              FormaChoiceChip(
                label: '$preset g',
                selected: (widget.grams - preset).abs() < 0.01,
                onTap: () => _selectPreset(preset),
              ),
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(error!, style: TextStyle(color: palette.errorText)),
          ),
        ],
      ],
    );
  }
}

class FoodPortionPicker extends StatefulWidget {
  const FoodPortionPicker({
    required this.product,
    required this.grams,
    required this.onChanged,
    this.onValidityChanged,
    super.key,
  });
  final FoodProduct product;
  final double grams;
  final ValueChanged<double> onChanged;
  final ValueChanged<bool>? onValidityChanged;
  @override
  State<FoodPortionPicker> createState() => _FoodPortionPickerState();
}

class _FoodPortionPickerState extends State<FoodPortionPicker> {
  String method = '';
  final count = TextEditingController(text: '1');
  @override
  void initState() {
    super.initState();
    final known = widget.product.portions
        .where((p) => (p.massMg / 1000 - widget.grams).abs() < .0005)
        .firstOrNull;
    method = known?.id ?? '';
    count.addListener(change);
  }

  void _selectMethod(String value) {
    HapticFeedback.selectionClick();
    setState(() => method = value);
    if (value.isEmpty) {
      widget.onValidityChanged?.call(true);
    } else {
      count.text = '1';
      change();
    }
  }

  void change() {
    final portion = widget.product.portions
        .where((p) => p.id == method)
        .firstOrNull;
    if (portion == null) return;
    int? parsed;
    try {
      parsed = parseFoodValue(count.text);
    } catch (_) {
      parsed = null;
    }
    int? mass;
    try {
      if (parsed != null && parsed > 0) mass = portion.massFor(parsed);
    } catch (_) {
      mass = null;
    }
    final valid = mass != null && mass >= 1000 && mass <= 5000000;
    widget.onValidityChanged?.call(valid);
    if (valid) widget.onChanged(mass / 1000);
  }

  @override
  void dispose() {
    count.removeListener(change);
    count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final portions = widget.product.portions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (portions.isNotEmpty) ...[
          if (portions.length <= 4)
            FormaChipRow(
              children: [
                FormaChoiceChip(
                  label: 'In grams',
                  selected: method.isEmpty,
                  onTap: () => _selectMethod(''),
                ),
                for (final p in portions)
                  FormaChoiceChip(
                    label: '${p.name} (${foodDisplay(p.massMg)} g)',
                    selected: method == p.id,
                    onTap: () => _selectMethod(p.id),
                  ),
              ],
            )
          else
            FormaSelect<String>(
              label: 'Unit',
              value: method,
              items: {
                '': 'In grams',
                for (final p in portions)
                  p.id: '${p.name} (${foodDisplay(p.massMg)} g)',
              },
              onChanged: _selectMethod,
            ),
          const SizedBox(height: 12),
        ],
        if (method.isEmpty)
          FoodPortionField(
            grams: widget.grams,
            onChanged: widget.onChanged,
            onValidityChanged: widget.onValidityChanged,
          )
        else ...[
          QuantityControl(
            label: 'Servings',
            controller: count,
            step: 500,
            scale: 1000,
            minimum: 1,
          ),
          Text(
            '${foodDisplay((widget.grams * 1000).round())} g',
            style: text.bodySmall?.copyWith(fontFeatures: FormaText.figures),
          ),
        ],
      ],
    );
  }
}

class FoodLibraryTile extends StatelessWidget {
  const FoodLibraryTile({
    required this.product,
    required this.onTap,
    this.action,
    this.recent = false,
    super.key,
  });
  final FoodProduct product;
  final VoidCallback? onTap;
  final Widget? action;
  final bool recent;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final n = product.nutrientsPer100g;

    final kcalText = Text(
      '${foodDisplay(n.energyMkcal, decimals: 0)} kcal',
      style: text.bodySmall?.copyWith(
        color: palette.text,
        fontWeight: FontWeight.w600,
        fontFeatures: FormaText.figures,
      ),
    );
    final pDot = MacroDot(
      label: 'P',
      value: foodDisplay(n.proteinMg),
      color: FormaTokens.protein,
    );
    final fDot = MacroDot(
      label: 'F',
      value: foodDisplay(n.fatMg),
      color: FormaTokens.fat,
    );
    final cDot = MacroDot(
      label: 'C',
      value: foodDisplay(n.carbsMg),
      color: FormaTokens.carbs,
    );

    return FormaCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          FoodPhoto(productId: product.id, thumbnail: true),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall,
                ),
                if (product.brand != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    product.brand!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: palette.secondary),
                  ),
                ],
                const SizedBox(height: 6),
                if (MediaQuery.textScalerOf(context).scale(1) > 1.35)
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [kcalText, pDot, fDot, cDot],
                  )
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        kcalText,
                        const SizedBox(width: 8),
                        pDot,
                        const SizedBox(width: 8),
                        fDot,
                        const SizedBox(width: 8),
                        cDot,
                      ],
                    ),
                  ),
                if (!n.isComplete || product.nutrientsEstimated || recent) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (recent)
                        const FoodBadgePill(label: 'Recent', compact: true),
                      if (product.nutrientsEstimated)
                        const FoodBadgePill(label: 'From photo', compact: true),
                      if (!n.isComplete)
                        const FoodBadgePill(
                          label: 'Incomplete macros',
                          compact: true,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 8), action!],
        ],
      ),
    );
  }
}
