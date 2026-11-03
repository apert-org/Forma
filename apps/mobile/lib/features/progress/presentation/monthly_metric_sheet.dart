import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/tokens.dart';
import '../../workouts/application/workout_provider.dart';
import '../application/progress_provider.dart';
import '../domain/progress_analytics.dart';

String _number(double? value) =>
    value == null ? '—' : formaNumber(value.round(), decimals: 0);

class MonthlyMetricTile extends StatelessWidget {
  const MonthlyMetricTile({
    required this.title,
    required this.month,
    required this.value,
    required this.unit,
    required this.onTap,
    super.key,
  });
  final String title;
  final String month;
  final double? value;
  final String unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    Widget line(String value, TextStyle style) =>
        Text(value, style: style.copyWith(fontFeatures: FormaText.figures));
    return FormaCard(
      padding: const EdgeInsets.all(FormaTokens.tilePadding),
      tile: true,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: line(title, text.titleSmall!)),
              FormaIcon(FormaSymbol.next, size: 16, color: p.tertiary),
            ],
          ),
          const SizedBox(height: 4),
          line(month, text.bodySmall!),
          const SizedBox(height: 16),
          line(_number(value), text.titleMedium!),
          const SizedBox(height: 4),
          Text(
            value == null ? 'No data' : unit,
            style: TextStyle(color: p.secondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

Future<void> showMonthlyMetricSheet(
  BuildContext context, {
  required bool tonnage,
}) => showFormaSheet<void>(
  context: context,
  title: tonnage ? 'Monthly volume' : 'Monthly calories',
  child: _MonthlyMetricSheet(tonnage: tonnage),
);

class _MonthlyMetricSheet extends ConsumerStatefulWidget {
  const _MonthlyMetricSheet({required this.tonnage});
  final bool tonnage;

  @override
  ConsumerState<_MonthlyMetricSheet> createState() =>
      _MonthlyMetricSheetState();
}

class _MonthlyMetricSheetState extends ConsumerState<_MonthlyMetricSheet> {
  int selected = 11;

  @override
  Widget build(BuildContext context) {
    if (widget.tonnage) {
      final library = ref.watch(workoutLibraryProvider);
      if (library.hasError) {
        return _retry(() => ref.invalidate(workoutLibraryProvider));
      }
      if (!library.hasValue) {
        return const FormaStatus(
          kind: FormaStatusKind.loading,
          message: 'Loading history…',
        );
      }
      return chart(ref.watch(monthlyVolumeHistoryProvider));
    }
    return ref
        .watch(monthlyNutritionHistoryProvider)
        .when(
          data: chart,
          loading: () => const FormaStatus(
            kind: FormaStatusKind.loading,
            message: 'Loading history…',
          ),
          error: (_, _) =>
              _retry(() => ref.invalidate(monthlyNutritionHistoryProvider)),
        );
  }

  Widget _retry(VoidCallback retry) => FormaStatus(
    kind: FormaStatusKind.error,
    message: 'Could not load history.',
    action: FormaButton(label: 'Retry', secondary: true, onPressed: retry),
  );

  Widget chart(List<MonthlyMetricPoint> points) {
    final p = FormaPalette.of(context);
    final unit = widget.tonnage ? 'kg' : 'kcal';
    final index = selected.clamp(0, points.length - 1);
    final point = points[index];
    final maxValue = points.fold<double>(
      0,
      (max, p) => math.max(max, p.value ?? 0),
    );
    final nonNullValues = [
      for (final item in points)
        if (item.value != null) item.value!,
    ];
    final average = nonNullValues.isEmpty
        ? null
        : nonNullValues.reduce((a, b) => a + b) / nonNullValues.length;
    final duration = FormaMotion.duration(context, FormaMotion.press);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Last 12 months',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            if (average != null)
              Text(
                'Avg: ${_number(average)} $unit',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontFeatures: FormaText.figures),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(point.label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              Text(
                '${_number(point.value)} $unit',
                style: Theme.of(context).textTheme.headlineLarge
                    ?.copyWith(fontFeatures: FormaText.figures),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Horizontal scrolling keeps month targets >= 48px even at 200% text.
        SingleChildScrollView(
          reverse: true,
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < points.length; i++)
                Semantics(
                  button: true,
                  selected: i == index,
                  label:
                      '${points[i].label}, ${_number(points[i].value)} $unit',
                  excludeSemantics: true,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => selected = i);
                  },
                  child: FormaPress(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => selected = i);
                        },
                        borderRadius: BorderRadius.circular(
                          FormaTokens.fieldRadius,
                        ),
                        child: AnimatedContainer(
                          duration: duration,
                          curve: FormaMotion.curve,
                          width: math.max(
                            52,
                            42 * MediaQuery.textScalerOf(context).scale(1),
                          ),
                          decoration: BoxDecoration(
                            color: i == index ? p.tint : Colors.transparent,
                            borderRadius: BorderRadius.circular(
                              FormaTokens.fieldRadius,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  height: 136,
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: Container(
                                      width: 22,
                                      height:
                                          points[i].value == null ||
                                              points[i].value == 0 ||
                                              maxValue == 0
                                          ? 2
                                          : math.max(
                                              4,
                                              136 * points[i].value! / maxValue,
                                            ),
                                      decoration: BoxDecoration(
                                        color: points[i].value == null
                                            ? (i == index
                                                  ? p.accentText.withValues(
                                                      alpha: 0.45,
                                                    )
                                                  : p.track)
                                            : i == index
                                            ? FormaTokens.accent
                                            : p.accentText.withValues(
                                                alpha: 0.35,
                                              ),
                                        borderRadius: BorderRadius.circular(
                                          FormaTokens.chipRadius,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  formaShortMonths[points[i].month.month],
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: i == index
                                            ? p.accentText
                                            : p.secondary,
                                        fontWeight: i == index
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                      ),
                                ),
                                Text(
                                  '${points[i].month.year}',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: i == index
                                            ? p.accentText
                                            : p.secondary,
                                        letterSpacing: 0,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
