import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../application/progress_provider.dart';
import '../domain/progress_analytics.dart';
import 'progress_widgets.dart';

String _signedPercent(double value) {
  final rounded = (value * 10).round() / 10;
  final sign = rounded > 0 ? '+' : (rounded < 0 ? '−' : '');
  return '$sign${formaNumber(rounded.abs(), decimals: 1)}%';
}

class RecordRadarPage extends ConsumerWidget {
  const RecordRadarPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = progressReadState(ref, workouts: true);
    return FormaScaffold(
      title: 'Record progress',
      headerAction: FormaIconButton(
        symbol: FormaSymbol.info,
        tooltip: 'How progress is calculated',
        onPressed: () => showFormaSheet<void>(
          context: context,
          title: 'How to read the radar chart',
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HelpPoint(
                title: 'What is compared',
                body: 'Each exercise is compared against your first logged day using weight and reps, reps, or duration.',
              ),
              SizedBox(height: 14),
              _HelpPoint(
                title: 'How growth is calculated',
                body: 'The further a point sits from the center, the greater the average improvement for that muscle group. Requires entries on at least two different days.',
              ),
              SizedBox(height: 14),
              _HelpPoint(
                title: 'What "—" means',
                body: 'There is not enough data across two separate days yet. This chart tracks growth, not absolute muscle strength.',
              ),
            ],
          ),
        ),
      ),
      body:
          state ??
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [RecordRadar(values: ref.watch(recordGrowthProvider))],
          ),
    );
  }
}

class _HelpPoint extends StatelessWidget {
  const _HelpPoint({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    return FormaIsland(
      tile: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.titleSmall?.copyWith(color: p.accentText)),
          const SizedBox(height: 6),
          Text(body, style: t.bodyMedium?.copyWith(color: p.secondary)),
        ],
      ),
    );
  }
}

class RecordRadar extends StatefulWidget {
  const RecordRadar({required this.values, super.key});
  final List<RecordGrowth> values;

  @override
  State<RecordRadar> createState() => _RecordRadarState();
}

class _RecordRadarState extends State<RecordRadar> {
  int? _selectedAxis;

  void _selectAxis(int index) {
    HapticFeedback.selectionClick();
    setState(() => _selectedAxis = _selectedAxis == index ? null : index);
  }

  void _handleRadarTap(Offset local, Size size) {
    if (widget.values.isEmpty || size.width <= 0 || size.height <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final dx = local.dx - center.dx;
    final dy = local.dy - center.dy;
    if (dx * dx + dy * dy < 16 * 16) {
      setState(() => _selectedAxis = null);
      return;
    }
    var angle = math.atan2(dy, dx) + math.pi / 2;
    if (angle < 0) angle += math.pi * 2;
    final step = math.pi * 2 / widget.values.length;
    final idx = ((angle + step / 2) / step).floor() % widget.values.length;
    _selectAxis(idx);
  }

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final known = widget.values.where((v) => v.percent != null).toList();
    final maxGain = known.fold<double>(0, (a, v) => math.max(a, v.percent!));
    // A stable minimum scale makes small changes readable without suggesting
    // that a 1% improvement is an absolute maximum of physical development.
    final ceiling = math.max(25.0, (maxGain / 25).ceil() * 25.0);
    final selected =
        _selectedAxis != null && _selectedAxis! < widget.values.length
        ? widget.values[_selectedAxis!]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'Record progress radar chart',
          value: widget.values
              .map(
                (v) =>
                    '${v.axis.label}: ${v.percent == null ? "no data" : _signedPercent(v.percent!)}',
              )
              .join('; '),
          child: ExcludeSemantics(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth.isFinite
                    ? constraints.maxWidth
                    : 300.0;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) =>
                      _handleRadarTap(d.localPosition, Size(width, 340)),
                  child: SizedBox(
                    key: const ValueKey('record-radar-web'),
                    height: 340,
                    child: CustomPaint(
                      painter: _RadarPainter(
                        widget.values,
                        ceiling,
                        palette,
                        Theme.of(context).textTheme.bodySmall!,
                        MediaQuery.textScalerOf(context),
                        selectedIndex: _selectedAxis,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          known.isEmpty
              ? 'No data yet'
              : 'Scale: 0 → +${formaNumber(ceiling, decimals: 0)}%',
          textAlign: TextAlign.center,
          style: known.isEmpty
              ? Theme.of(context).textTheme.titleSmall
              : Theme.of(context).textTheme.bodySmall,
        ),
        if (selected != null) ...[
          const SizedBox(height: 16),
          FormaIsland(
            tile: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FormaFactRow(
                  label: selected.axis.label,
                  value: selected.percent == null
                      ? '—'
                      : _signedPercent(selected.percent!),
                ),
                const SizedBox(height: 6),
                Text(
                  'Exercises included: ${selected.exerciseCount}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
        if (known.isNotEmpty) ...[
          const SizedBox(height: 20),
          for (var row = 0; row < widget.values.length; row += 2) ...[
            if (row > 0) const SizedBox(height: 10),
            Row(
              children: [
                for (var col = 0; col < 2; col++) ...[
                  if (col > 0) const SizedBox(width: 10),
                  if (row + col < widget.values.length)
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final idx = row + col;
                          final item = widget.values[idx];
                          final isSel = _selectedAxis == idx;
                          return FormaCard(
                            tile: true,
                            wash: isSel,
                            padding: const EdgeInsets.all(14),
                            onTap: () => _selectAxis(idx),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.axis.label,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      item.percent == null
                                          ? '—'
                                          : _signedPercent(item.percent!),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            color: item.percent == null
                                                ? palette.secondary
                                                : palette.accentText,
                                            fontFeatures: FormaText.figures,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formaCount(item.exerciseCount, 'exercise'),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    )
                  else
                    const Expanded(child: SizedBox.shrink()),
                ],
              ],
            ),
          ],
        ],
        if (known.isEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Log the same exercise on two different days.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(
    this.values,
    this.ceiling,
    this.palette,
    this.style,
    this.scaler, {
    this.selectedIndex,
  });
  final List<RecordGrowth> values;
  final double ceiling;
  final FormaPalette palette;
  final TextStyle style;
  final TextScaler scaler;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.width <= 0 || size.height <= 0) return;

    final painters = <TextPainter>[];
    var maxLabelH = 0.0;
    for (var i = 0; i < values.length; i++) {
      final isSel = selectedIndex == i;
      final tp = TextPainter(
        text: TextSpan(
          text: values[i].axis.label,
          style: style.copyWith(
            color: isSel ? palette.accentText : palette.secondary,
            fontWeight: isSel ? FontWeight.w600 : FontWeight.w400,
          ),
          children: values[i].percent == null || scaler.scale(1) > 1.3
              ? const []
              : [
                  TextSpan(
                    text: '\n${_signedPercent(values[i].percent!)}',
                    style: style.copyWith(
                      color: palette.accentText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: 96);
      painters.add(tp);
      if (tp.height > maxLabelH) maxLabelH = tp.height;
    }

    final center = Offset(size.width / 2, size.height / 2);
    final verticalPad = math.max(54.0, maxLabelH + 18.0);
    final radius = math.max(
      0.0,
      math.min(size.width / 2 - 54, size.height / 2 - verticalPad),
    );

    Offset point(int i, double ratio) {
      final angle = -math.pi / 2 + i * math.pi * 2 / values.length;
      return center + Offset(math.cos(angle), math.sin(angle)) * radius * ratio;
    }

    Path polygon(double ratio) {
      final path = Path()..moveTo(point(0, ratio).dx, point(0, ratio).dy);
      for (var i = 1; i < values.length; i++) {
        path.lineTo(point(i, ratio).dx, point(i, ratio).dy);
      }
      return path..close();
    }

    final grid = Paint()
      ..color = palette.secondary.withValues(alpha: .24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var ring = 1; ring <= 4; ring++) {
      canvas.drawPath(polygon(ring / 4), grid);
    }
    for (var ring in [2, 4]) {
      final ringLabel = TextPainter(
        text: TextSpan(
          text: '+${formaNumber(ceiling * ring / 4, decimals: 0)}%',
          style: style.copyWith(
            color: palette.tertiary,
            fontSize: 10,
            fontFeatures: FormaText.figures,
          ),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      try {
        ringLabel.paint(
          canvas,
          Offset(center.dx + 4, center.dy - radius * (ring / 4) + 2),
        );
      } finally {
        ringLabel.dispose();
      }
    }

    for (var i = 0; i < values.length; i++) {
      canvas.drawLine(center, point(i, 1), grid);
      final label = painters[i];
      final horizontal = (size.width - label.width) / 2;
      final above = center.dy - radius / 2 - label.height - 12;
      final below = center.dy + radius / 2 + 12;
      final at = switch (i) {
        0 => Offset(horizontal, center.dy - radius - label.height - 12),
        1 => Offset(size.width - label.width, above),
        2 => Offset(size.width - label.width, below),
        3 => Offset(horizontal, center.dy + radius + 12),
        4 => Offset(0, below),
        _ => Offset(0, above),
      };
      final clampedAt = Offset(
        at.dx.clamp(0.0, math.max(0.0, size.width - label.width)),
        at.dy.clamp(0.0, math.max(0.0, size.height - label.height)),
      );
      label.paint(canvas, clampedAt);
      label.dispose();
    }
    // Connect only measured vertices; missing axes never become invented zero.
    if (values.where((v) => v.percent != null).length >= 3) {
      final path = Path();
      var first = true;
      for (var i = 0; i < values.length; i++) {
        if (values[i].percent == null) continue;
        final at = point(i, values[i].percent!.clamp(0.0, ceiling) / ceiling);
        if (first) {
          first = false;
          path.moveTo(at.dx, at.dy);
        } else {
          path.lineTo(at.dx, at.dy);
        }
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = RadialGradient(
            colors: [
              FormaTokens.accent.withValues(alpha: .06),
              FormaTokens.accent.withValues(alpha: .35),
            ],
          ).createShader(Offset.zero & size),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = FormaTokens.accent
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke,
      );
    }
    for (var i = 0; i < values.length; i++) {
      final value = values[i].percent;
      if (value == null) continue;
      final at = point(i, value.clamp(0.0, ceiling) / ceiling);
      final isSel = selectedIndex == i;
      canvas.drawLine(
        center,
        at,
        Paint()
          ..color = FormaTokens.accent
          ..strokeWidth = isSel ? 3 : 2,
      );
      canvas.drawCircle(at, isSel ? 6 : 4, Paint()..color = FormaTokens.accent);
      canvas.drawCircle(
        at,
        isSel ? 2.5 : 1.5,
        Paint()..color = palette.surface,
      );
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) =>
      old.values != values ||
      old.ceiling != ceiling ||
      old.palette != palette ||
      old.style != style ||
      old.scaler != scaler ||
      old.selectedIndex != selectedIndex;
}
