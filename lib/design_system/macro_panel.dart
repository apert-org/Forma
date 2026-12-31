import 'package:flutter/material.dart';

import '../core/formatters.dart';
import 'tokens.dart';

/// Proportional bar showing macro energy shares (4 kcal/g protein & carbs, 9 kcal/g fat).
class FormaMacroBar extends StatelessWidget {
  const FormaMacroBar({
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    this.height = 6,
    super.key,
  });

  final double? proteinG;
  final double? fatG;
  final double? carbsG;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final segments = <(double energy, Color color)>[
      if (proteinG != null && proteinG! > 0)
        (proteinG! * 4, FormaTokens.protein),
      if (fatG != null && fatG! > 0) (fatG! * 9, FormaTokens.fat),
      if (carbsG != null && carbsG! > 0) (carbsG! * 4, FormaTokens.carbs),
    ];
    final total = segments.fold<double>(0, (sum, item) => sum + item.$1);

    if (total <= 0) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: p.track,
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            for (var i = 0; i < segments.length; i++) ...[
              if (i > 0)
                SizedBox(width: 2, child: ColoredBox(color: p.surface)),
              Expanded(
                flex: (segments[i].$1 / total * 1000).round().clamp(1, 1000),
                child: ColoredBox(color: segments[i].$2),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Nutrition breakdown for calories and protein, fat, and carbohydrates.
class FormaMacroPanel extends StatelessWidget {
  const FormaMacroPanel({
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    this.caption,
    this.compact = false,
    this.showHero = true,
    super.key,
  });

  final double? kcal;
  final double? proteinG;
  final double? fatG;
  final double? carbsG;
  final String? caption;
  final bool compact;
  final bool showHero;

  String _kcalText() =>
      kcal == null ? '—' : '${formaNumber(kcal, decimals: 1)} kcal';

  String _gramsText(double? value) =>
      value == null ? '—' : '${formaNumber(value, decimals: 1)} g';

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showHero) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    _kcalText(),
                    style: t.titleSmall?.copyWith(
                      fontFeatures: FormaText.figures,
                      color: p.text,
                    ),
                  ),
                ),
                if (caption != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    caption!,
                    textAlign: TextAlign.end,
                    style: t.bodySmall?.copyWith(color: p.secondary),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
          ],
          FormaMacroBar(
            proteinG: proteinG,
            fatG: fatG,
            carbsG: carbsG,
            height: 4,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _MacroDotLabel(
                shortLabel: 'P',
                value: _gramsText(proteinG),
                color: FormaTokens.protein,
              ),
              _MacroDotLabel(
                shortLabel: 'F',
                value: _gramsText(fatG),
                color: FormaTokens.fat,
              ),
              _MacroDotLabel(
                shortLabel: 'C',
                value: _gramsText(carbsG),
                color: FormaTokens.carbs,
              ),
            ],
          ),
        ],
      );
    }

    final tiles = [
      _MacroTile(
        label: 'Protein',
        value: _gramsText(proteinG),
        color: FormaTokens.protein,
      ),
      _MacroTile(label: 'Fat', value: _gramsText(fatG), color: FormaTokens.fat),
      _MacroTile(
        label: 'Carbs',
        value: _gramsText(carbsG),
        color: FormaTokens.carbs,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showHero) ...[
          if (MediaQuery.textScalerOf(context).scale(1) > 1.35)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  _kcalText(),
                  style: t.titleLarge?.copyWith(
                    fontFeatures: FormaText.figures,
                    color: p.text,
                  ),
                ),
                if (caption != null)
                  Text(
                    caption!,
                    style: t.bodySmall?.copyWith(color: p.secondary),
                  ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    _kcalText(),
                    style: t.titleLarge?.copyWith(
                      fontFeatures: FormaText.figures,
                      color: p.text,
                    ),
                  ),
                ),
                if (caption != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    caption!,
                    textAlign: TextAlign.end,
                    style: t.bodySmall?.copyWith(color: p.secondary),
                  ),
                ],
              ],
            ),
          const SizedBox(height: 10),
        ],
        FormaMacroBar(
          proteinG: proteinG,
          fatG: fatG,
          carbsG: carbsG,
          height: 6,
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final useWrap =
                constraints.maxWidth < 260 ||
                MediaQuery.textScalerOf(context).scale(1) > 1.35;
            if (useWrap) {
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tile in tiles)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: ((constraints.maxWidth - 8) / 2).clamp(
                          110.0,
                          constraints.maxWidth,
                        ),
                      ),
                      child: tile,
                    ),
                ],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < tiles.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: tiles[i]),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _MacroDotLabel extends StatelessWidget {
  const _MacroDotLabel({
    required this.shortLabel,
    required this.value,
    required this.color,
  });

  final String shortLabel;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text('$shortLabel ', style: t.bodySmall?.copyWith(color: p.secondary)),
        Text(
          value,
          style: t.bodySmall?.copyWith(
            color: p.text,
            fontWeight: FontWeight.w600,
            fontFeatures: FormaText.figures,
          ),
        ),
      ],
    );
  }
}

class _MacroTile extends StatelessWidget {
  const _MacroTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: p.inset,
        borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
        border: Border.all(color: p.hairline, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: t.labelMedium?.copyWith(color: p.secondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: t.titleSmall?.copyWith(
              color: p.text,
              fontFeatures: FormaText.figures,
            ),
          ),
        ],
      ),
    );
  }
}
