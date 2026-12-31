import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../design_system/tokens.dart';

/// Paints outside and over the surface: an opaque composer cannot hide the rim.
class AgentGlow extends StatefulWidget {
  const AgentGlow({required this.active, required this.child, super.key});
  final bool active;
  final Widget child;
  @override
  State<AgentGlow> createState() => _AgentGlowState();
}

class _AgentGlowState extends State<AgentGlow> with TickerProviderStateMixin {
  late final AnimationController _phaseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );
  late final AnimationController _intensityController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    reverseDuration: const Duration(milliseconds: 620),
  );
  late final CurvedAnimation _intensity = CurvedAnimation(
    parent: _intensityController,
    curve: FormaMotion.depthCurve,
    reverseCurve: FormaMotion.curve.flipped,
  );

  @override
  void initState() {
    super.initState();
    _intensityController.addStatusListener(_onIntensityStatus);
  }

  void _onIntensityStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && !widget.active) {
      _phaseController.stop();
      _phaseController.value = 0;
    }
  }

  void _sync() {
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced) {
      _phaseController.stop();
      _phaseController.value = 0;
      _intensityController.stop();
      _intensityController.value = widget.active ? 1.0 : 0.0;
      return;
    }
    if (widget.active) {
      if (!_phaseController.isAnimating) {
        _phaseController.repeat();
      }
      _intensityController.forward();
    } else {
      if (_intensityController.value > 0) {
        _intensityController.reverse();
      } else {
        _phaseController.stop();
        _phaseController.value = 0;
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant AgentGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _sync();
    }
  }

  @override
  void dispose() {
    _intensityController.removeStatusListener(_onIntensityStatus);
    _intensity.dispose();
    _intensityController.dispose();
    _phaseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_phaseController, _intensity]),
        child: widget.child,
        builder: (context, child) {
          final intensity = _intensity.value.clamp(0.0, 1.0);
          return CustomPaint(
            foregroundPainter: intensity > 0.001
                ? _GlowPainter(_phaseController.value, intensity, dark)
                : null,
            child: child,
          );
        },
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.phase, this.intensity, this.dark);
  final double phase;
  final double intensity;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 3 || size.height <= 3 || intensity <= 0.001) return;
    final rect = Offset.zero & size;
    final rim = RRect.fromRectAndRadius(
      rect.deflate(1.5),
      const Radius.circular(27),
    );
    final shader = SweepGradient(
      colors: [
        FormaTokens.accent.withValues(alpha: .3 * intensity),
        FormaTokens.accent.withValues(alpha: intensity),
        Color.lerp(
          FormaTokens.accent,
          Colors.white,
          .4,
        )!.withValues(alpha: intensity),
        FormaTokens.accent.withValues(alpha: intensity),
        FormaTokens.accent.withValues(alpha: .3 * intensity),
      ],
      stops: const [0, .26, .5, .74, 1],
      transform: GradientRotation(phase * math.pi * 2),
    ).createShader(rect);
    final pulse = .5 + .5 * math.sin(phase * math.pi * 2);
    final blurSigma = (dark ? 12.0 : 8.0) * (0.65 + 0.35 * intensity);
    canvas.drawRRect(
      rim,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = (dark ? 9 + pulse * 3 : 7 + pulse * 2) * intensity
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma)
        ..color = Colors.white.withValues(
          alpha: (dark ? .65 : .45) * intensity,
        ),
    );
    canvas.drawRRect(
      rim,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    // A narrower bright arc travels around the frame with the colour flow.
    final path = Path()..addRRect(rim);
    final metric = path.computeMetrics().firstOrNull;
    if (metric == null || metric.length <= 0) return;
    final start = phase * metric.length;
    final length = metric.length * .16;
    final highlight = Paint()
      ..color = Color.lerp(
        FormaTokens.accent,
        Colors.white,
        dark ? .6 : .25,
      )!.withValues(alpha: intensity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      metric.extractPath(start, math.min(start + length, metric.length)),
      highlight,
    );
    if (start + length > metric.length) {
      canvas.drawPath(
        metric.extractPath(0, start + length - metric.length),
        highlight,
      );
    }
  }

  @override
  bool shouldRepaint(_GlowPainter old) =>
      phase != old.phase || intensity != old.intensity || dark != old.dark;
}
