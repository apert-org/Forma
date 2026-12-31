import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion.dart';
import 'tokens.dart';

class FormaProgressBar extends StatelessWidget {
  const FormaProgressBar({
    required this.value,
    required this.label,
    this.color = FormaTokens.accent,
    this.height = 7,
    super.key,
  }) : assert(value == null || (value >= 0 && value <= 1));
  final double? value;
  final String label;
  final Color color;
  final double height;
  @override
  Widget build(BuildContext context) => _ProgressEntry(
    value: value,
    label: label,
    duration: FormaMotion.bar,
    builder: (value) => SizedBox(
      height: height,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: CustomPaint(
          painter: _BarPainter(value, FormaPalette.of(context).track, color),
        ),
      ),
    ),
  );
}

class FormaProgressRing extends StatelessWidget {
  const FormaProgressRing({
    required this.value,
    required this.label,
    this.color = FormaTokens.accent,
    this.size = 104,
    this.strokeWidth = 7,
    this.child,
    super.key,
  }) : assert(value == null || (value >= 0 && value <= 1));
  final double? value;
  final String label;
  final Color color;
  final double size, strokeWidth;
  final Widget? child;
  @override
  Widget build(BuildContext context) => _ProgressEntry(
    value: value,
    label: label,
    duration: FormaMotion.ring,
    builder: (value) => SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(
          value,
          FormaPalette.of(context).track,
          color,
          strokeWidth,
        ),
        child: Center(child: child),
      ),
    ),
  );
}

class _ProgressEntry extends StatefulWidget {
  const _ProgressEntry({
    required this.value,
    required this.label,
    required this.duration,
    required this.builder,
  });
  final double? value;
  final String label;
  final Duration duration;
  final Widget Function(double? value) builder;
  @override
  State<_ProgressEntry> createState() => _ProgressEntryState();
}

class _ProgressEntryState extends State<_ProgressEntry>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  Animation<double> animation = const AlwaysStoppedAnimation(0);
  int? epoch;
  void animate({bool entering = false}) {
    final target = widget.value ?? 0;
    if (MediaQuery.disableAnimationsOf(context) || widget.value == null) {
      controller.stop();
      animation = AlwaysStoppedAnimation(target);
    } else {
      animation = Tween<double>(
        begin: entering ? 0 : animation.value,
        end: target,
      ).animate(controller.drive(CurveTween(curve: FormaMotion.curve)));
      controller.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = FormaEntryScope.of(context);
    if (next != epoch || MediaQuery.disableAnimationsOf(context)) {
      animate(entering: next != epoch);
    }
    epoch = next;
  }

  @override
  void didUpdateWidget(_ProgressEntry oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) animate();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    value: widget.value == null
        ? 'No data'
        : '${(widget.value! * 100).round()}%',
    child: AnimatedBuilder(
      animation: controller,
      builder: (context, _) =>
          widget.builder(widget.value == null ? null : animation.value),
    ),
  );
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.value, this.track, this.color);
  final double? value;
  final Color track, color;
  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      Paint()..color = track,
    );
    if (value != null && value! > 0) {
      final fillWidth = (size.width * value!).clamp(0.0, size.width);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, fillWidth, size.height),
          radius,
        ),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter oldDelegate) =>
      value != oldDelegate.value ||
      track != oldDelegate.track ||
      color != oldDelegate.color;
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.track, this.color, this.strokeWidth);
  final double strokeWidth;
  final double? value;
  final Color track, color;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawOval(rect, paint);
    if (value != null && value! > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * value!,
        false,
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      strokeWidth != oldDelegate.strokeWidth ||
      value != oldDelegate.value ||
      track != oldDelegate.track ||
      color != oldDelegate.color;
}
