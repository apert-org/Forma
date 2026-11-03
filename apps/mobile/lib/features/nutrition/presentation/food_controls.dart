import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design_system/components.dart';
import '../../../design_system/tokens.dart';
import '../domain/food_input.dart';
import '../domain/food_product.dart';
import 'food_photo.dart';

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

String foodNutrientsText(FoodNutrients n) =>
    'P ${foodDisplay(n.proteinMg)} · F ${foodDisplay(n.fatMg)} · C ${foodDisplay(n.carbsMg)} g';

class FoodQuantityField extends StatelessWidget {
  const FoodQuantityField({
    required this.label,
    required this.controller,
    this.step = 1000,
    this.hint,
    this.compact = false,
    this.onChanged,
    super.key,
  });
  final String label;
  final TextEditingController controller;
  final int step;
  final String? hint;
  final bool compact;
  final VoidCallback? onChanged;
  @override
  Widget build(BuildContext context) => _FoodInputListener(
    controller: controller,
    onChanged: onChanged,
    child: QuantityControl(
      label: label,
      controller: controller,
      step: step,
      scale: 1000,
      compact: compact,
      hint: hint,
    ),
  );
}

class _FoodInputListener extends StatefulWidget {
  const _FoodInputListener({
    required this.controller,
    required this.child,
    this.onChanged,
  });
  final TextEditingController controller;
  final Widget child;
  final VoidCallback? onChanged;
  @override
  State<_FoodInputListener> createState() => _FoodInputListenerState();
}

class _FoodInputListenerState extends State<_FoodInputListener> {
  void changed() => widget.onChanged?.call();
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(changed);
  }

  @override
  void didUpdateWidget(_FoodInputListener old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(changed);
      widget.controller.addListener(changed);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class FoodPageHeader extends StatelessWidget {
  const FoodPageHeader(this.title, {this.trailing, super.key});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) =>
      FormaPageHead(title: title, action: trailing);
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
  static const _gramPresets = [50.0, 100.0, 150.0, 200.0];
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
      setState(() => error = valid ? null : 'Enter a weight from 1 to 5,000 g');
    }
    widget.onValidityChanged?.call(valid);
    if (valid) widget.onChanged(value / 1000);
  }

  void _selectPreset(double preset) {
    HapticFeedback.selectionClick();
    controller.text = foodNumber((preset * 1000).round());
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
            for (final preset in _gramPresets)
              FormaChoiceChip(
                label: '${preset.toInt()} g',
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

    Widget dot(String label, int? value, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          '$label ${foodDisplay(value)}',
          style: text.bodySmall?.copyWith(
            color: palette.secondary,
            fontFeatures: FormaText.figures,
          ),
        ),
      ],
    );

    Widget pill(String label) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: palette.inset,
        borderRadius: BorderRadius.circular(FormaTokens.chipRadius),
        border: Border.all(color: palette.hairline, width: 0.5),
      ),
      child: Text(
        label,
        style: text.labelSmall?.copyWith(color: palette.secondary),
      ),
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
                    children: [
                      Text(
                        '${foodDisplay(n.energyMkcal, decimals: 0)} kcal',
                        style: text.bodySmall?.copyWith(
                          color: palette.text,
                          fontWeight: FontWeight.w600,
                          fontFeatures: FormaText.figures,
                        ),
                      ),
                      dot('P', n.proteinMg, FormaTokens.protein),
                      dot('F', n.fatMg, FormaTokens.fat),
                      dot('C', n.carbsMg, FormaTokens.carbs),
                    ],
                  )
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${foodDisplay(n.energyMkcal, decimals: 0)} kcal',
                          style: text.bodySmall?.copyWith(
                            color: palette.text,
                            fontWeight: FontWeight.w600,
                            fontFeatures: FormaText.figures,
                          ),
                        ),
                        const SizedBox(width: 8),
                        dot('P', n.proteinMg, FormaTokens.protein),
                        const SizedBox(width: 8),
                        dot('F', n.fatMg, FormaTokens.fat),
                        const SizedBox(width: 8),
                        dot('C', n.carbsMg, FormaTokens.carbs),
                      ],
                    ),
                  ),
                if (!n.isComplete || product.nutrientsEstimated || recent) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (recent) pill('Recent'),
                      if (product.nutrientsEstimated) pill('From photo'),
                      if (!n.isComplete) pill('Incomplete macros'),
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
