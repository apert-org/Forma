import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/clock.dart';
import '../../../design_system/design_system.dart';
import '../../workouts/application/workout_provider.dart';
import '../application/progress_provider.dart';
import '../domain/progress_analytics.dart';
import '../domain/progress_entry.dart';

/// A failed source must never be presented as an empty history.
Widget? progressReadState(
  WidgetRef ref, {
  bool entries = false,
  bool workouts = false,
}) {
  final sources = <AsyncValue<Object?>>[
    if (entries) ref.watch(progressEntriesProvider),
    if (workouts) ref.watch(workoutLibraryProvider),
  ];
  if (sources.any((s) => s.hasError)) {
    return FormaStatus(
      kind: FormaStatusKind.error,
      message: 'Could not load history.',
      action: FormaButton(
        label: 'Retry',
        secondary: true,
        onPressed: () {
          if (entries) ref.invalidate(progressEntriesProvider);
          if (workouts) ref.invalidate(workoutLibraryProvider);
        },
      ),
    );
  }
  if (sources.any((s) => !s.hasValue)) {
    return const FormaStatus(
      kind: FormaStatusKind.loading,
      message: 'Loading history…',
    );
  }
  return null;
}

class ProgressDateChips extends StatelessWidget {
  const ProgressDateChips({
    required this.day,
    required this.now,
    required this.onChanged,
    super.key,
  });

  final String day;
  final DateTime now;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final todayStr = diaryDate(now);
    final yesterdayStr = diaryDate(now.subtract(const Duration(days: 1)));
    final isCustom = day != todayStr && day != yesterdayStr;

    return FormaChipRow(
      children: [
        FormaChoiceChip(
          label: 'Today',
          selected: day == todayStr,
          onTap: () => onChanged(todayStr),
        ),
        FormaChoiceChip(
          label: 'Yesterday',
          selected: day == yesterdayStr,
          onTap: () => onChanged(yesterdayStr),
        ),
        FormaChoiceChip(
          label: isCustom
              ? formaDateLabel(day, now, withRelative: false)
              : 'Pick date',
          selected: isCustom,
          onTap: () async {
            final first = DateTime(2015);
            final last = DateUtils.dateOnly(now);
            final parsed = parseDay(day);
            final initial = parsed.isBefore(first)
                ? first
                : parsed.isAfter(last)
                ? last
                : parsed;
            final date = await showDatePicker(
              context: context,
              initialDate: initial,
              firstDate: first,
              lastDate: last,
            );
            if (date != null) {
              onChanged(diaryDate(date));
            }
          },
        ),
      ],
    );
  }
}

Future<bool> confirmAndDeleteProgressEntry({
  required BuildContext context,
  required WidgetRef ref,
  required ProgressEntry entry,
  required String title,
  required String message,
}) async {
  final yes = await showFormaConfirmDialog(
    context: context,
    title: title,
    message: message,
  );
  if (yes != true) return false;
  await (await ref.read(progressStoreProvider.future)).delete(entry);
  return true;
}

class FormaWeightChart extends StatefulWidget {
  const FormaWeightChart({
    required this.points,
    this.height = 74,
    this.detailed = false,
    super.key,
  });
  final List<WeightPoint> points;
  final double height;
  final bool detailed;

  @override
  State<FormaWeightChart> createState() => _FormaWeightChartState();
}

class _FormaWeightChartState extends State<FormaWeightChart> {
  int? _selectedIndex;
  late List<WeightPoint> _sorted;

  List<WeightPoint> _sortPoints(List<WeightPoint> points) {
    final indexed = points.indexed.toList()
      ..sort((a, b) {
        final dayCmp = a.$2.day.compareTo(b.$2.day);
        return dayCmp != 0 ? dayCmp : a.$1.compareTo(b.$1);
      });
    return List.unmodifiable([for (final item in indexed) item.$2]);
  }

  @override
  void initState() {
    super.initState();
    _sorted = _sortPoints(widget.points);
  }

  @override
  void didUpdateWidget(FormaWeightChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.points, widget.points)) {
      _sorted = _sortPoints(widget.points);
      if (_selectedIndex != null && _selectedIndex! >= _sorted.length) {
        _selectedIndex = null;
      }
    }
  }

  void _scrub(Offset localPosition, double width) {
    if (!widget.detailed || _sorted.length < 2 || width <= 16) return;
    final parsedDays = [
      for (final p in _sorted) DateTime.tryParse(p.day)?.millisecondsSinceEpoch,
    ];
    if (parsedDays.any((d) => d == null)) return;
    final first = parsedDays.first!;
    final span = parsedDays.last! - first;
    final plotWidth = math.max(1.0, width - 16);

    var closest = 0;
    var bestDist = double.infinity;
    for (var i = 0; i < _sorted.length; i++) {
      final ratio = span == 0 ? 0.5 : (parsedDays[i]! - first) / span;
      final px = 8 + ratio * plotWidth;
      final dist = (localPosition.dx - px).abs();
      if (dist < bestDist) {
        bestDist = dist;
        closest = i;
      }
    }
    if (_selectedIndex != closest) {
      HapticFeedback.selectionClick();
      setState(() => _selectedIndex = closest);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final sorted = _sorted;
    final chartHeight =
        widget.height *
        (widget.detailed
            ? MediaQuery.textScalerOf(context).scale(1).clamp(1, 2)
            : 1);

    final activeIdx = _selectedIndex != null && _selectedIndex! < sorted.length
        ? _selectedIndex!
        : (sorted.isNotEmpty ? sorted.length - 1 : null);

    return Semantics(
      label: 'Weight history',
      value: sorted.isEmpty
          ? 'No entries'
          : sorted
                .map(
                  (e) =>
                      '${formatDayMonth(e.day)}: ${formaNumber(e.kg, decimals: 1)} kg',
                )
                .join('; '),
      child: Builder(
        builder: (gestureContext) {
          final child = SizedBox(
            height: chartHeight,
            width: double.infinity,
            child: CustomPaint(
              painter: _WeightPainter(
                points: sorted,
                accent: FormaTokens.accent,
                surface: p.surface,
                track: p.inset,
                secondary: p.secondary,
                textStyle: Theme.of(gestureContext).textTheme.bodySmall!,
                scaler: MediaQuery.textScalerOf(gestureContext),
                detailed: widget.detailed,
                selectedIndex: widget.detailed ? activeIdx : null,
                isScrubbing: _selectedIndex != null,
              ),
            ),
          );
          if (!widget.detailed || sorted.length < 2) return child;
          double currentWidth() =>
              (gestureContext.findRenderObject() as RenderBox?)?.size.width ??
              300.0;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _scrub(d.localPosition, currentWidth()),
            onTapUp: (_) => setState(() => _selectedIndex = null),
            onTapCancel: () => setState(() => _selectedIndex = null),
            onHorizontalDragStart: (d) =>
                _scrub(d.localPosition, currentWidth()),
            onHorizontalDragUpdate: (d) =>
                _scrub(d.localPosition, currentWidth()),
            onHorizontalDragEnd: (_) => setState(() => _selectedIndex = null),
            onHorizontalDragCancel: () => setState(() => _selectedIndex = null),
            child: child,
          );
        },
      ),
    );
  }
}

class _WeightPainter extends CustomPainter {
  _WeightPainter({
    required this.points,
    required this.accent,
    required this.surface,
    required this.track,
    required this.secondary,
    required this.textStyle,
    required this.scaler,
    required this.detailed,
    this.selectedIndex,
    this.isScrubbing = false,
  });
  final List<WeightPoint> points;
  final Color accent, surface, track, secondary;
  final TextStyle textStyle;
  final TextScaler scaler;
  final bool detailed;
  final int? selectedIndex;
  final bool isScrubbing;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    if (points.length == 1) {
      canvas.drawCircle(
        Offset(size.width / 2, size.height / 2),
        4,
        Paint()..color = accent,
      );
      return;
    }
    final rawMinKg = points.map((e) => e.kg).reduce(math.min);
    final rawMaxKg = points.map((e) => e.kg).reduce(math.max);
    var minKg = rawMinKg;
    var maxKg = rawMaxKg;
    if (minKg == maxKg) {
      minKg -= 1;
      maxKg += 1;
    }
    final parsedDays = [
      for (final p in points) DateTime.tryParse(p.day)?.millisecondsSinceEpoch,
    ];
    if (parsedDays.any((d) => d == null)) return;
    final first = parsedDays.first!;
    final span = parsedDays.last! - first;
    final top = detailed ? scaler.scale(16) + 12 : 8.0;
    const bottomPad = 8.0;
    final offsets = [
      for (var i = 0; i < points.length; i++)
        Offset(
          8 +
              (span == 0 ? .5 : (parsedDays[i]! - first) / span) *
                  math.max(0, size.width - 16),
          top +
              (1 - (points[i].kg - minKg) / (maxKg - minKg)) *
                  math.max(0, size.height - top - bottomPad),
        ),
    ];
    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 1; i < offsets.length; i++) {
      final previous = offsets[i - 1], point = offsets[i];
      final middle = (previous.dx + point.dx) / 2;
      // A bounded cubic passes through each measurement without overshoot.
      path.cubicTo(middle, previous.dy, middle, point.dy, point.dx, point.dy);
    }
    final fill = Path.from(path)
      ..lineTo(offsets.last.dx, size.height)
      ..lineTo(offsets.first.dx, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = accent.withValues(alpha: .07));
    canvas.drawPath(
      path,
      Paint()
        ..color = accent
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    for (var i = 0; i < offsets.length; i++) {
      final point = offsets[i];
      final isActive = detailed && selectedIndex == i;
      canvas.drawCircle(point, isActive ? 5.0 : 3.5, Paint()..color = accent);
      canvas.drawCircle(point, isActive ? 2.2 : 1.5, Paint()..color = surface);
    }

    if (detailed && selectedIndex != null && selectedIndex! < offsets.length) {
      final i = selectedIndex!;
      final pt = offsets[i];
      if (isScrubbing) {
        canvas.drawLine(
          Offset(pt.dx, top - 4),
          Offset(pt.dx, size.height - bottomPad + 2),
          Paint()
            ..color = accent.withValues(alpha: 0.4)
            ..strokeWidth = 1,
        );
      }
      final latestDay = DateTime.tryParse(points.last.day);
      final labelText = isScrubbing
          ? '${formatDayMonth(points[i].day, now: latestDay)} · ${formaNumber(points[i].kg, decimals: 1)} kg'
          : '${formaNumber(points[i].kg, decimals: 1)} kg';
      final painter = TextPainter(
        text: TextSpan(
          text: labelText,
          style: textStyle.copyWith(
            fontFeatures: FormaText.figures,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: size.width);
      try {
        painter.paint(
          canvas,
          Offset(
            (pt.dx - painter.width / 2).clamp(
              0,
              math.max(0, size.width - painter.width),
            ),
            math.max(0, pt.dy - painter.height - 8),
          ),
        );
      } finally {
        painter.dispose();
      }
    }
  }

  @override
  bool shouldRepaint(_WeightPainter old) =>
      old.points != points ||
      old.accent != accent ||
      old.surface != surface ||
      old.track != track ||
      old.secondary != secondary ||
      old.textStyle != textStyle ||
      old.scaler != scaler ||
      old.detailed != detailed ||
      old.selectedIndex != selectedIndex ||
      old.isScrubbing != isScrubbing;
}

class FormaMiniWeightChart extends StatelessWidget {
  const FormaMiniWeightChart({required this.points, super.key});
  final List<WeightPoint> points;
  @override
  Widget build(BuildContext context) =>
      SizedBox(width: 50, child: FormaWeightChart(points: points, height: 32));
}

class FormaStreakGrid extends StatelessWidget {
  const FormaStreakGrid({
    required this.streak,
    this.today,
    this.onDateTap,
    super.key,
  });
  final ValueChanged<DateTime>? onDateTap;
  final MonthlyStreak streak;
  final DateTime? today;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final extent = math.max(
        48.0,
        30 * MediaQuery.textScalerOf(context).scale(1),
      );
      final diameter = math.max(
        0.0,
        math.min(extent - 4, constraints.maxWidth / 7 - 4),
      );
      final offset = DateTime(streak.year, streak.month).weekday - 1;
      final weeks = (offset + streak.totalDays + 6) ~/ 7;
      final days = formaShortWeekdays;
      final p = FormaPalette.of(context);
      final todayOnly = today == null
          ? null
          : DateTime(today!.year, today!.month, today!.day);
      return Column(
        children: [
          Row(
            children: [
              for (final day in days)
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        day,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (var week = 0; week < weeks; week++)
            Row(
              children: [
                for (var weekday = 0; weekday < 7; weekday++)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final day = week * 7 + weekday - offset + 1;
                        final date = DateTime(streak.year, streak.month, day);
                        final inMonth = date.month == streak.month;
                        final trained =
                            inMonth && streak.trainedDays.contains(day);
                        final isToday =
                            todayOnly != null &&
                            date.year == todayOnly.year &&
                            date.month == todayOnly.month &&
                            date.day == todayOnly.day;
                        final isFuture =
                            todayOnly != null && date.isAfter(todayOnly);
                        final VoidCallback? tap = isFuture || onDateTap == null
                            ? null
                            : () => onDateTap!(date);
                        return Semantics(
                          label: inMonth
                              ? '${streak.monthName} $day, ${trained
                                    ? "workout logged"
                                    : isFuture
                                    ? "upcoming day"
                                    : "no workout logged"}'
                              : '${formaShortMonths[date.month]} ${date.day}, adjacent month',
                          button: tap != null,
                          onTap: tap,
                          excludeSemantics: true,
                          child: FormaPress(
                            enabled: tap != null,
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                key: ValueKey(
                                  inMonth
                                      ? 'progress-calendar-day-$day'
                                      : 'progress-calendar-adjacent-${date.month}-${date.day}',
                                ),
                                borderRadius: BorderRadius.circular(
                                  FormaTokens.chipRadius,
                                ),
                                onTap: tap,
                                child: SizedBox(
                                  height: extent,
                                  child: Center(
                                    child: Container(
                                      width: diameter,
                                      height: diameter,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: trained
                                            ? FormaTokens.accent
                                            : inMonth
                                            ? (isFuture
                                                  ? p.inset.withValues(
                                                      alpha: 0.55,
                                                    )
                                                  : p.inset)
                                            : p.inset.withValues(alpha: .45),
                                        border: isToday && !trained
                                            ? Border.all(
                                                color: FormaTokens.accent,
                                                width: 1.5,
                                              )
                                            : null,
                                      ),
                                      padding: const EdgeInsets.all(4),
                                      child: Center(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            '${date.day}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelLarge
                                                ?.copyWith(
                                                  color: trained
                                                      ? FormaTokens.onAccent
                                                      : isToday
                                                      ? p.accentText
                                                      : isFuture
                                                      ? p.secondary.withValues(
                                                          alpha: 0.45,
                                                        )
                                                      : inMonth
                                                      ? p.text
                                                      : p.secondary.withValues(
                                                          alpha: 0.65,
                                                        ),
                                                ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
        ],
      );
    },
  );
}
