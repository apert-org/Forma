import 'package:flutter/material.dart';

import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/progress.dart';
import '../../../design_system/tokens.dart';
import '../domain/nutrition_diary.dart';

class NutritionSummary extends StatelessWidget {
  const NutritionSummary({
    required this.summary,
    this.compact = false,
    this.tile = false,
    this.onTap,
    super.key,
  });
  final DayNutritionSummary summary;
  final bool compact, tile;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.4;
    final hasKcal = summary.entries.any((e) => e.energyKcal != null);
    final target = summary.target;
    final energy = hasKcal ? formaNumber(summary.totalKcal, decimals: 0) : '—';

    final completeWithTarget =
        target != null && summary.isKcalComplete && summary.hasFoodRecords;
    final overTarget =
        completeWithTarget && summary.totalKcal > target.energyKcal;
    final incompleteWithTarget =
        target != null && !summary.isKcalComplete && hasKcal;

    final ringValue = incompleteWithTarget
        ? (target.energyKcal > 0
              ? (summary.totalKcal / target.energyKcal).clamp(0.0, 1.0)
              : null)
        : summary.kcalProgress;
    final ringColor = overTarget
        ? FormaTokens.warning
        : incompleteWithTarget
        ? FormaTokens.accent.withValues(alpha: 0.35)
        : FormaTokens.accent;

    final ringSubtitle = completeWithTarget
        ? overTarget
              ? '+${formaNumber(summary.totalKcal - target.energyKcal, decimals: 0)}'
              : 'of ${formaNumber(target.energyKcal, decimals: 0)}'
        : summary.isKcalComplete
        ? 'eaten'
        : 'logged';
    final ringSubtitleColor = overTarget ? FormaTokens.warning : p.secondary;

    Widget macro(
      String label,
      double value,
      double? goal,
      double? progress,
      bool complete,
      bool known,
      Color color,
    ) {
      final mutedProgress = !complete && known && goal != null && goal > 0
          ? (value / goal).clamp(0.0, 1.0)
          : progress;
      final barColor = !complete && known && goal != null && goal > 0
          ? color.withValues(alpha: 0.35)
          : color;
      final amount = !known
          ? '—'
          : '${formaNumber(value)}${complete ? '' : ' logged'}${goal == null ? ' g' : ' / ${formaNumber(goal)} g'}';
      final valueStyle = text.bodyMedium!.copyWith(
        fontWeight: FontWeight.w600,
        fontFeatures: FormaText.figures,
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                double width(String value, TextStyle style) {
                  final painter = TextPainter(
                    text: TextSpan(text: value, style: style),
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context),
                  )..layout();
                  final result = painter.width;
                  painter.dispose();
                  return result;
                }

                final name = Text(label, style: text.bodySmall);
                final number = Text(
                  amount,
                  style: valueStyle,
                  textHeightBehavior: FormaText.height,
                );
                return width(label, text.bodySmall!) +
                            width(amount, valueStyle) +
                            8 <=
                        constraints.maxWidth
                    ? Row(
                        children: [
                          Expanded(child: name),
                          const SizedBox(width: 8),
                          number,
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [name, const SizedBox(height: 2), number],
                      );
              },
            ),
            const SizedBox(height: 4),
            FormaProgressBar(
              value: mutedProgress,
              label: label,
              color: barColor,
            ),
          ],
        ),
      );
    }

    final macros = Column(
      children: [
        macro(
          'Protein',
          summary.totalProtein,
          target?.proteinG,
          summary.proteinProgress,
          summary.isProteinComplete,
          summary.entries.any((e) => e.proteinG != null),
          FormaTokens.protein,
        ),
        macro(
          'Fat',
          summary.totalFat,
          target?.fatG,
          summary.fatProgress,
          summary.isFatComplete,
          summary.entries.any((e) => e.fatG != null),
          FormaTokens.fat,
        ),
        macro(
          'Carbs',
          summary.totalCarbs,
          target?.carbsG,
          summary.carbsProgress,
          summary.isCarbsComplete,
          summary.entries.any((e) => e.carbsG != null),
          FormaTokens.carbs,
        ),
      ],
    );
    Widget ring({required bool showValues}) => FormaProgressRing(
      value: ringValue,
      color: ringColor,
      size: compact ? 84 : 104,
      strokeWidth: compact ? 6 : 7,
      label: 'Calories',
      child: showValues
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  energy,
                  style: text.titleSmall?.copyWith(
                    fontFeatures: FormaText.figures,
                  ),
                ),
                Text(
                  ringSubtitle,
                  style: text.bodySmall?.copyWith(color: ringSubtitleColor),
                ),
              ],
            )
          : null,
    );

    final statusNote = completeWithTarget && overTarget
        ? 'Over by +${formaNumber(summary.totalKcal - target.energyKcal, decimals: 0)} kcal'
        : null;

    final incompleteData =
        summary.hasFoodRecords &&
        (!summary.isKcalComplete ||
            !summary.isProteinComplete ||
            !summary.isFatComplete ||
            !summary.isCarbsComplete);

    final content = LayoutBuilder(
      builder: (context, size) {
        final stacked = large || size.maxWidth < 220;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (stacked) ...[
              Row(
                children: [
                  ring(showValues: false),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          energy,
                          style: text.titleLarge?.copyWith(
                            fontFeatures: FormaText.figures,
                          ),
                        ),
                        Text(
                          'kcal · $ringSubtitle',
                          style: text.bodySmall?.copyWith(
                            color: ringSubtitleColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              macros,
            ] else
              Row(
                children: [
                  ring(showValues: true),
                  const SizedBox(width: 12),
                  Expanded(child: macros),
                ],
              ),
            if (statusNote != null) ...[
              const SizedBox(height: 6),
              Text(
                statusNote,
                style: text.bodySmall?.copyWith(
                  color: overTarget ? FormaTokens.warning : p.secondary,
                  fontFeatures: FormaText.figures,
                ),
              ),
            ],
            if (target == null) ...[
              const SizedBox(height: 8),
              if (onTap == null)
                Text('No target set', style: text.bodySmall)
              else
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Set macro target',
                        style: text.bodySmall?.copyWith(
                          color: p.accentText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    FormaIcon(FormaSymbol.next, size: 15, color: p.accentText),
                  ],
                ),
            ],
            if (incompleteData) ...[
              const SizedBox(height: 4),
              Text(
                'Macros are incomplete',
                style: text.bodySmall?.copyWith(color: p.secondary),
              ),
            ],
          ],
        );
      },
    );
    return onTap == null
        ? FormaIsland(tile: tile, child: content)
        : FormaCard(tile: tile, onTap: onTap, child: content);
  }
}
