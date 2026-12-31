import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../design_system/tokens.dart';
import '../domain/assistant.dart';

/// Minimalist live activity indicator rendered directly inside the input field.
class AgentActivityInputBar extends StatefulWidget {
  const AgentActivityInputBar({required this.activity, super.key});

  final AgentActivity activity;

  @override
  State<AgentActivityInputBar> createState() => _AgentActivityInputBarState();
}

class _AgentActivityInputBarState extends State<AgentActivityInputBar>
    with TickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final AnimationController _switch = AnimationController(
    vsync: this,
    value: 1.0,
    duration: const Duration(milliseconds: 200),
    reverseDuration: const Duration(milliseconds: 110),
  );
  late AgentActivity _shown = widget.activity;
  bool _switching = false;
  bool _exiting = false;

  void _syncAnimation() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0.25;
      _switch.value = 1.0;
      _switching = false;
      _exiting = false;
      _shown = widget.activity;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant AgentActivityInputBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
    if (widget.activity != _shown && !_switching) {
      unawaited(_transitionToLatest());
    }
  }

  Future<void> _transitionToLatest() async {
    if (MediaQuery.disableAnimationsOf(context)) {
      if (mounted) {
        setState(() => _shown = widget.activity);
        _switch.value = 1.0;
      }
      return;
    }
    _switching = true;
    _exiting = true;
    try {
      await _switch.reverse().orCancel;
      if (!mounted) return;
      setState(() {
        _shown = widget.activity;
        _exiting = false;
      });
      await _switch.forward().orCancel;
    } on TickerCanceled {
      // Widget disposed during status transition.
    } finally {
      if (mounted) {
        _switching = false;
        _exiting = false;
        if (_shown != widget.activity) {
          unawaited(_transitionToLatest());
        }
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _switch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    final reduced = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      liveRegion: true,
      label: widget.activity.label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: AnimatedBuilder(
            animation: _switch,
            builder: (context, child) {
              final raw = reduced ? 1.0 : _switch.value.clamp(0.0, 1.0);
              final t = _exiting
                  ? Curves.easeInCubic.transform(raw)
                  : FormaMotion.depthCurve.transform(raw);
              final dy = _exiting ? -5.0 * (1.0 - t) : 6.0 * (1.0 - t);
              return Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.translate(offset: Offset(0, dy), child: child),
              );
            },
            child: Row(
              key: ValueKey(_shown),
              children: [
                ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 24,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) => CustomPaint(
                        painter: _ActivityGlyphPainter(
                          activity: _shown,
                          phase: _controller.value,
                          color: p.accentText,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: reduced
                      ? Text(
                          _shown.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: p.text,
                          ),
                        )
                      : AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) {
                            final shift = _controller.value * 2.4 - 0.7;
                            return ShaderMask(
                              blendMode: BlendMode.srcIn,
                              shaderCallback: (bounds) => LinearGradient(
                                begin: Alignment(shift - 0.65, 0),
                                end: Alignment(shift + 0.65, 0),
                                colors: [
                                  p.secondary,
                                  p.text,
                                  p.accentText,
                                  p.text,
                                  p.secondary,
                                ],
                                stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
                              ).createShader(bounds),
                              child: child,
                            );
                          },
                          child: Text(
                            _shown.label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityGlyphPainter extends CustomPainter {
  _ActivityGlyphPainter({
    required this.activity,
    required this.phase,
    required this.color,
  });

  final AgentActivity activity;
  final double phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final rad = phase * math.pi * 2;

    switch (activity) {
      case AgentActivity.thinking:
        final pulse = 0.86 + 0.14 * math.sin(rad);
        final r = 6.2 * pulse;
        final inner = r * 0.34;
        final star = Path()
          ..moveTo(cx, cy - r)
          ..quadraticBezierTo(cx + inner * 0.4, cy - inner * 0.4, cx + r, cy)
          ..quadraticBezierTo(cx + inner * 0.4, cy + inner * 0.4, cx, cy + r)
          ..quadraticBezierTo(cx - inner * 0.4, cy + inner * 0.4, cx - r, cy)
          ..quadraticBezierTo(cx - inner * 0.4, cy - inner * 0.4, cx, cy - r)
          ..close();
        canvas.drawPath(star, stroke..strokeWidth = 1.5);
        for (var i = 0; i < 2; i++) {
          final a = rad + i * math.pi;
          canvas.drawCircle(
            Offset(cx + math.cos(a) * 8.5, cy + math.sin(a) * 8.5),
            1.3,
            fill..color = color.withValues(alpha: 0.7),
          );
        }

      case AgentActivity.webSearch:
        final faint = Paint()
          ..color = color.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy), radius: 8.5),
          -math.pi * 0.8,
          math.pi * 0.65,
          false,
          faint,
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy), radius: 8.5),
          math.pi * 0.2,
          math.pi * 0.65,
          false,
          faint,
        );
        final lx = cx - 1.2 + math.cos(rad) * 2.4;
        final ly = cy - 1.2 + math.sin(rad) * 2.4;
        const lr = 4.3;
        canvas.drawCircle(Offset(lx, ly), lr, stroke);
        canvas.drawLine(
          Offset(lx + lr * 0.72, ly + lr * 0.72),
          Offset(lx + lr * 1.45, ly + lr * 1.45),
          stroke,
        );

      case AgentActivity.analyzingPhoto:
        const m = 4.0;
        const arm = 4.2;
        final w = size.width;
        final h = size.height;
        final brackets = Path()
          ..moveTo(m, m + arm)
          ..lineTo(m, m)
          ..lineTo(m + arm, m)
          ..moveTo(w - m - arm, m)
          ..lineTo(w - m, m)
          ..lineTo(w - m, m + arm)
          ..moveTo(m, h - m - arm)
          ..lineTo(m, h - m)
          ..lineTo(m + arm, h - m)
          ..moveTo(w - m - arm, h - m)
          ..lineTo(w - m, h - m)
          ..lineTo(w - m, h - m - arm);
        canvas.drawPath(brackets, stroke);
        final scanT = 0.5 - 0.5 * math.cos(rad);
        final scanY = m + 2.5 + scanT * (h - 2 * m - 5.0);
        canvas.drawLine(
          Offset(m + 2.0, scanY),
          Offset(w - m - 2.0, scanY),
          stroke..color = color.withValues(alpha: 0.9),
        );

      case AgentActivity.searchingFood:
        final track = Paint()
          ..color = color.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(4.5, cy - 3.5), Offset(18.5, cy - 3.5), track);
        canvas.drawLine(Offset(4.5, cy + 3.5), Offset(15.5, cy + 3.5), track);
        final sweep = math.sin(rad) * 3.0;
        final lx = cx + sweep - 1.0;
        final ly = cy - 1.0;
        const lr = 4.0;
        canvas.drawCircle(Offset(lx, ly), lr, stroke);
        canvas.drawLine(
          Offset(lx + lr * 0.72, ly + lr * 0.72),
          Offset(lx + lr * 1.4, ly + lr * 1.4),
          stroke,
        );

      case AgentActivity.readingDiary:
        final page = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: 14, height: 16),
          const Radius.circular(3.5),
        );
        canvas.drawRRect(page, stroke..color = color.withValues(alpha: 0.55));
        for (var i = 0; i < 3; i++) {
          final lineY = cy - 3.5 + i * 3.5;
          final active = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(rad - i * 1.3));
          canvas.drawLine(
            Offset(cx - 3.5, lineY),
            Offset(cx + (i == 2 ? 1.5 : 3.5), lineY),
            stroke..color = color.withValues(alpha: active),
          );
        }

      case AgentActivity.checkingWorkouts:
        for (var i = 0; i < 3; i++) {
          final x = cx + (i - 1) * 5.0;
          final amp = 0.5 + 0.5 * math.sin(rad - i * 1.1);
          final halfH = 3.0 + amp * 4.5;
          canvas.drawLine(
            Offset(x, cy - halfH),
            Offset(x, cy + halfH),
            stroke..strokeWidth = 2.0,
          );
        }

      case AgentActivity.preparingAction:
        final card = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: 16, height: 14),
          const Radius.circular(4),
        );
        canvas.drawRRect(card, stroke..color = color.withValues(alpha: 0.55));
        final checkT = (0.5 - 0.5 * math.cos(rad)).clamp(0.15, 1.0);
        final path = Path()
          ..moveTo(cx - 3.8, cy + 0.3)
          ..lineTo(cx - 0.8, cy + 3.2)
          ..lineTo(cx + 4.2, cy - 2.6);
        final metric = path.computeMetrics().firstOrNull;
        if (metric != null) {
          canvas.drawPath(
            metric.extractPath(0, metric.length * checkT),
            stroke..color = color,
          );
        }

      case AgentActivity.writing:
        final lengths = [12.0, 14.0, 9.5];
        for (var i = 0; i < 3; i++) {
          final y = cy - 4.0 + i * 4.0;
          final startX = cx - 6.5;
          final progress = ((phase * 1.5 - i * 0.25) % 1.0).clamp(0.15, 1.0);
          canvas.drawLine(
            Offset(startX, y),
            Offset(startX + lengths[i] * progress, y),
            stroke..color = color.withValues(alpha: 0.45 + 0.55 * progress),
          );
        }
    }
  }

  @override
  bool shouldRepaint(_ActivityGlyphPainter old) =>
      activity != old.activity || phase != old.phase || color != old.color;
}
