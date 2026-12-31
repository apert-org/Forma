import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../domain/food_product.dart';
import '../domain/nutrition_diary.dart';

class FoodPortionDraft {
  FoodPortionDraft(this.id, [String name = '', String mass = ''])
    : name = TextEditingController(text: name),
      mass = TextEditingController(text: mass);
  final String id;
  final TextEditingController name, mass;
  void dispose() {
    name.dispose();
    mass.dispose();
  }
}

class FoodNutrientsSection extends StatelessWidget {
  const FoodNutrientsSection({
    required this.nutrients,
    required this.nutrientsListenable,
    required this.onChanged,
    super.key,
  });

  final List<TextEditingController> nutrients;
  final Listenable nutrientsListenable;
  final VoidCallback onChanged;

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

    Widget nutrientField(
      String label,
      String hint,
      TextEditingController ctrl,
      Color? dotColor,
    ) => TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: text.titleSmall?.copyWith(fontFeatures: FormaText.figures),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: dotColor == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: 14, right: 8),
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
            : const BoxConstraints(minWidth: 26, minHeight: 16),
      ),
      onChanged: (_) => onChanged(),
    );

    final fields = [
      nutrientField('Calories, kcal', '350', nutrients[0], null),
      nutrientField('Protein, g', '12', nutrients[1], FormaTokens.protein),
      nutrientField('Fat, g', '6', nutrients[2], FormaTokens.fat),
      nutrientField('Carbs, g', '62', nutrients[3], FormaTokens.carbs),
    ];

    return FormaIsland(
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
              final twoCol = constraints.maxWidth >= 280 && textScale <= 1.35;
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
          ListenableBuilder(
            listenable: nutrientsListenable,
            builder: (context, _) {
              final kcalVal = _parseG(nutrients[0]);
              final protVal = _parseG(nutrients[1]);
              final fatVal = _parseG(nutrients[2]);
              final carbsVal = _parseG(nutrients[3]);
              final macroKcal =
                  protVal != null && fatVal != null && carbsVal != null
                  ? macroCalories(protVal, fatVal, carbsVal)
                  : null;
              if (macroKcal == null) return const SizedBox.shrink();
              final macroMismatch =
                  macroKcal > 0 &&
                  kcalVal != null &&
                  (macroKcal - kcalVal).abs() > 30 &&
                  (macroKcal - kcalVal).abs() / macroKcal > 0.15;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
              );
            },
          ),
        ],
      ),
    );
  }
}

class FoodPortionsSection extends StatelessWidget {
  const FoodPortionsSection({
    required this.portions,
    required this.busy,
    required this.onAdd,
    required this.onRemove,
    required this.onChanged,
    super.key,
  });

  final List<FoodPortionDraft> portions;
  final bool busy;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;

    return FormaIsland(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Portions', style: text.titleLarge)),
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
                borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
                border: Border.all(color: palette.hairline, width: 0.5),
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
                        onPressed: busy ? null : () => onRemove(i),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FormaField(
                    label: 'Portion name',
                    hint: 'e.g., 1 piece, cup, bowl',
                    controller: portions[i].name,
                    onChanged: (_) => onChanged(),
                  ),
                  const SizedBox(height: 10),
                  QuantityControl(
                    label: 'Portion weight, g',
                    hint: 'in grams, e.g., 180',
                    controller: portions[i].mass,
                    step: 1000,
                    scale: 1000,
                  ),
                ],
              ),
            ),
          ],
          FormaButton(
            label: 'Add portion',
            secondary: true,
            onPressed: busy || portions.length >= 100 ? null : onAdd,
          ),
        ],
      ),
    );
  }
}
