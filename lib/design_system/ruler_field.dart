import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/quantity.dart';
import 'buttons.dart';
import 'icons.dart';
import 'surfaces.dart';
import 'tokens.dart';

/// Interactive horizontal ruler + tap-to-type numeric field.
/// Preserves empty (`null`) state until the user explicitly drags, taps, or types.
class FormaRulerField extends StatefulWidget {
  const FormaRulerField({
    required this.label,
    required this.unit,
    required this.controller,
    required this.min,
    required this.max,
    required this.step,
    required this.anchor,
    this.decimals = 0,
    this.majorEvery = 5,
    this.labelEvery = 10,
    this.pixelsPerStep = 14,
    this.error,
    this.fieldKey,
    this.rulerKey,
    this.onChanged,
    super.key,
  });

  final String label;
  final String unit;
  final TextEditingController controller;
  final double min;
  final double max;
  final double step;
  final double anchor;
  final int decimals;
  final double majorEvery;
  final double labelEvery;
  final double pixelsPerStep;
  final String? error;
  final Key? fieldKey;
  final Key? rulerKey;
  final VoidCallback? onChanged;

  @override
  State<FormaRulerField> createState() => _FormaRulerFieldState();
}

class _FormaRulerFieldState extends State<FormaRulerField> {
  final _focusNode = FocusNode();
  bool _editingText = false;
  double _dragAccum = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_controllerChanged);
    _focusNode.addListener(_focusChanged);
  }

  @override
  void didUpdateWidget(FormaRulerField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_controllerChanged);
      widget.controller.addListener(_controllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_controllerChanged);
    _focusNode.removeListener(_focusChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _controllerChanged() {
    if (mounted) setState(() {});
  }

  void _focusChanged() {
    if (!_focusNode.hasFocus && _editingText && mounted) {
      setState(() => _editingText = false);
    }
  }

  double? get _parsedValue {
    final text = widget.controller.text.trim();
    if (text.isEmpty) return null;
    if (widget.decimals == 0) {
      return RegExp(r'^\d+$').hasMatch(text) ? double.tryParse(text) : null;
    }
    try {
      final scaled = parseQuantity(text, 1000000);
      return scaled == null ? null : scaled / 1000000;
    } catch (_) {
      return null;
    }
  }

  String _formatValue(double value) {
    if (widget.decimals == 0) return value.round().toString();
    return quantityText((value * 1000000).round(), 1000000);
  }

  void _applyStepDelta(int stepDelta) {
    final base = _parsedValue ?? widget.anchor;
    _setValue(base + stepDelta * widget.step);
  }

  void _setValue(double rawTarget) {
    final clamped = rawTarget.clamp(widget.min, widget.max);
    final index = ((clamped - widget.min) / widget.step).round();
    final quantized = (widget.min + index * widget.step).clamp(
      widget.min,
      widget.max,
    );
    final nextText = _formatValue(quantized);
    if (nextText != widget.controller.text) {
      widget.controller.value = TextEditingValue(
        text: nextText,
        selection: TextSelection.collapsed(offset: nextText.length),
      );
      HapticFeedback.selectionClick();
      widget.onChanged?.call();
    }
  }

  void _clear() {
    if (_editingText) {
      _editingText = false;
      _focusNode.unfocus();
    }
    if (widget.controller.text.isNotEmpty) {
      widget.controller.clear();
      HapticFeedback.selectionClick();
      widget.onChanged?.call();
    } else {
      setState(() {});
    }
  }

  void _startText() {
    setState(() => _editingText = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  void _finishText() {
    if (_editingText) {
      setState(() => _editingText = false);
    }
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final theme = Theme.of(context);
    final raw = widget.controller.text.trim();
    final hasText = raw.isNotEmpty;
    final parsed = _parsedValue;
    final displayValue = (parsed ?? widget.anchor).clamp(
      widget.min,
      widget.max,
    );
    final active = hasText && parsed != null;

    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.4;
    final valueControl = _editingText
        ? SizedBox(
            width: largeText ? double.infinity : 112,
            child: TextField(
              key: widget.fieldKey,
              controller: widget.controller,
              focusNode: _focusNode,
              autofocus: true,
              keyboardType: TextInputType.numberWithOptions(
                decimal: widget.decimals > 0,
              ),
              textInputAction: TextInputAction.done,
              textAlign: TextAlign.end,
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  widget.decimals > 0 ? RegExp(r'[\d.,]') : RegExp(r'\d'),
                ),
              ],
              style: theme.textTheme.titleMedium?.copyWith(
                fontFeatures: FormaText.figures,
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                suffixText: ' ${widget.unit}',
              ),
              onChanged: (_) => widget.onChanged?.call(),
              onSubmitted: (_) => _finishText(),
              onTapOutside: (_) => _finishText(),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Semantics(
                  button: true,
                  label: hasText
                      ? '${widget.label}: $raw ${widget.unit}. Tap to enter manually'
                      : '${widget.label}: not set. Tap to enter manually',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(FormaTokens.chipRadius),
                    onTap: _startText,
                    child: Container(
                      constraints: BoxConstraints(
                        minHeight: 38,
                        maxWidth: largeText ? 200 : 140,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: p.inset,
                        borderRadius: BorderRadius.circular(
                          FormaTokens.chipRadius,
                        ),
                        border: Border.all(
                          color: widget.error != null
                              ? p.errorText.withValues(alpha: 0.45)
                              : p.overlayHairline,
                          width: 0.75,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: hasText
                          ? Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: raw,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: widget.error != null
                                              ? p.errorText
                                              : p.text,
                                          fontFeatures: FormaText.figures,
                                        ),
                                  ),
                                  TextSpan(
                                    text: ' ${widget.unit}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: p.secondary,
                                    ),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )
                          : Text(
                              'Not set',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: p.secondary,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              if (hasText) ...[
                const SizedBox(width: 4),
                FormaIconButton(
                  symbol: FormaSymbol.clear,
                  tooltip: 'Clear ${widget.label}',
                  onPressed: _clear,
                ),
              ],
            ],
          );

    return FormaIsland(
      tile: true,
      borderColor: widget.error != null
          ? p.errorText.withValues(alpha: 0.6)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (largeText) ...[
            Text(widget.label, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: valueControl),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(widget.label, style: theme.textTheme.titleSmall),
                ),
                const SizedBox(width: 8),
                valueControl,
              ],
            ),
          const SizedBox(height: 12),
          Semantics(
            label: widget.label,
            value: hasText ? '$raw ${widget.unit}' : 'Not set',
            increasedValue: _formatValue(
              ((parsed ?? widget.anchor) + widget.step).clamp(
                widget.min,
                widget.max,
              ),
            ),
            decreasedValue: _formatValue(
              ((parsed ?? widget.anchor) - widget.step).clamp(
                widget.min,
                widget.max,
              ),
            ),
            onIncrease: () => _applyStepDelta(1),
            onDecrease: () => _applyStepDelta(-1),
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: p.inset,
                borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
                border: Border.all(color: p.hairline, width: 0.5),
              ),
              clipBehavior: Clip.antiAlias,
              child: Builder(
                builder: (gestureContext) => GestureDetector(
                  key: widget.rulerKey,
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (_) => _dragAccum = 0,
                  onHorizontalDragUpdate: (details) {
                    _dragAccum -= details.delta.dx;
                    final steps = (_dragAccum / widget.pixelsPerStep)
                        .truncate();
                    if (steps != 0) {
                      _dragAccum -= steps * widget.pixelsPerStep;
                      _applyStepDelta(steps);
                    }
                  },
                  onTapUp: (details) {
                    final box = gestureContext.findRenderObject();
                    final width = box is RenderBox && box.hasSize
                        ? box.size.width
                        : 280.0;
                    final center = width / 2;
                    final offsetSteps =
                        ((details.localPosition.dx - center) /
                                widget.pixelsPerStep)
                            .round();
                    if (_parsedValue == null) {
                      _setValue(widget.anchor + offsetSteps * widget.step);
                    } else if (offsetSteps != 0) {
                      _applyStepDelta(offsetSteps);
                    }
                  },
                  child: CustomPaint(
                    size: const Size(double.infinity, 52),
                    painter: _RulerPainter(
                      value: displayValue,
                      min: widget.min,
                      max: widget.max,
                      step: widget.step,
                      majorEvery: widget.majorEvery,
                      labelEvery: widget.labelEvery,
                      pixelsPerStep: widget.pixelsPerStep,
                      active: active,
                      tickColor: active
                          ? p.secondary.withValues(alpha: 0.55)
                          : p.tertiary.withValues(alpha: 0.45),
                      majorTickColor: active
                          ? p.text.withValues(alpha: 0.55)
                          : p.secondary.withValues(alpha: 0.45),
                      labelColor: active ? p.secondary : p.tertiary,
                      accentColor: active
                          ? FormaTokens.accent
                          : p.secondary.withValues(alpha: 0.55),
                      fadeColor: p.inset,
                      labelStyle: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontFeatures: FormaText.figures,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.error != null) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                widget.error!,
                style: theme.textTheme.bodySmall?.copyWith(color: p.errorText),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RulerPainter extends CustomPainter {
  _RulerPainter({
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.majorEvery,
    required this.labelEvery,
    required this.pixelsPerStep,
    required this.active,
    required this.tickColor,
    required this.majorTickColor,
    required this.labelColor,
    required this.accentColor,
    required this.fadeColor,
    required this.labelStyle,
  });

  final double value;
  final double min;
  final double max;
  final double step;
  final double majorEvery;
  final double labelEvery;
  final double pixelsPerStep;
  final bool active;
  final Color tickColor;
  final Color majorTickColor;
  final Color labelColor;
  final Color accentColor;
  final Color fadeColor;
  final TextStyle? labelStyle;

  bool _isMultiple(double v, double interval) {
    final ratio = v / interval;
    return (ratio - ratio.round()).abs() < 1e-4;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final minorPaint = Paint()
      ..color = tickColor
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;
    final majorPaint = Paint()
      ..color = majorTickColor
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final visibleSteps = (size.width / 2 / pixelsPerStep).ceil() + 2;
    final currentStep = ((value - min) / step).round();
    final maxStep = ((max - min) / step).round();
    final firstStep = math.max(0, currentStep - visibleSteps);
    final lastStep = math.min(maxStep, currentStep + visibleSteps);

    for (var idx = firstStep; idx <= lastStep; idx++) {
      final tickVal = min + idx * step;
      final dx = centerX + ((tickVal - value) / step) * pixelsPerStep;
      if (dx < -16 || dx > size.width + 16) continue;

      final isMajor = _isMultiple(tickVal, majorEvery);
      final isLabel = _isMultiple(tickVal, labelEvery);
      final bottomY = size.height - 5.0;
      final topY = isLabel
          ? bottomY - 16.0
          : isMajor
          ? bottomY - 11.0
          : bottomY - 6.5;
      canvas.drawLine(
        Offset(dx, bottomY),
        Offset(dx, topY),
        isMajor ? majorPaint : minorPaint,
      );

      if (isLabel && dx > 12 && dx < size.width - 12) {
        final tp = TextPainter(
          text: TextSpan(
            text: tickVal.round().toString(),
            style: (labelStyle ?? const TextStyle(fontSize: 10)).copyWith(
              color: labelColor,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(dx - tp.width / 2, 5));
        tp.dispose();
      }
    }

    // Edge fade masks so ticks enter and exit softly.
    final leftFade = Paint()
      ..shader = LinearGradient(
        colors: [fadeColor, fadeColor.withValues(alpha: 0)],
      ).createShader(Rect.fromLTWH(0, 0, 24, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, 24, size.height), leftFade);

    final rightFade = Paint()
      ..shader = LinearGradient(
        colors: [fadeColor.withValues(alpha: 0), fadeColor],
      ).createShader(Rect.fromLTWH(size.width - 24, 0, 24, size.height));
    canvas.drawRect(
      Rect.fromLTWH(size.width - 24, 0, 24, size.height),
      rightFade,
    );

    // Center needle stays cleanly below the number band (y >= 24).
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(centerX - 1.25, 24.0, centerX + 1.25, size.height - 4.0),
        const Radius.circular(1.5),
      ),
      Paint()..color = accentColor,
    );
  }

  @override
  bool shouldRepaint(_RulerPainter oldDelegate) =>
      value != oldDelegate.value ||
      min != oldDelegate.min ||
      max != oldDelegate.max ||
      step != oldDelegate.step ||
      majorEvery != oldDelegate.majorEvery ||
      labelEvery != oldDelegate.labelEvery ||
      pixelsPerStep != oldDelegate.pixelsPerStep ||
      active != oldDelegate.active ||
      tickColor != oldDelegate.tickColor ||
      majorTickColor != oldDelegate.majorTickColor ||
      labelColor != oldDelegate.labelColor ||
      accentColor != oldDelegate.accentColor ||
      fadeColor != oldDelegate.fadeColor ||
      labelStyle != oldDelegate.labelStyle;
}
