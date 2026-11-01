import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import '../core/quantity.dart';
import 'formatters.dart';
import 'interaction.dart';
import 'icons.dart';
import 'tokens.dart';

/// Horizontal scrubbing shares the same fixed-point units as buttons and typing.
/// The recognizer only claims horizontal motion; vertical scrolling stays native.
class NumericScrub extends StatefulWidget {
  const NumericScrub({
    required this.controller,
    required this.step,
    required this.scale,
    required this.builder,
    this.minimum = 0,
    this.maximum = 9007199254740991,
    super.key,
  });
  final TextEditingController controller;
  final int step, scale, minimum, maximum;
  final Widget Function(FocusNode) builder;
  @override
  State<NumericScrub> createState() => _NumericScrubState();
}

class _NumericScrubState extends State<NumericScrub> {
  final focus = FocusNode();
  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  double remainder = 0;
  bool valid = true;
  void start() {
    remainder = 0;
    valid = true;
    try {
      parseQuantity(widget.controller.text, widget.scale);
      if (widget.scale == 1 &&
          widget.controller.text.trim().isNotEmpty &&
          !RegExp(r'^\d+$').hasMatch(widget.controller.text.trim())) {
        valid = false;
      }
    } catch (_) {
      valid = false;
    }
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void move(double delta) {
    if (!valid) return;
    remainder += delta;
    final ticks = (remainder / 16).truncate();
    if (ticks == 0) return;
    remainder -= ticks * 16;
    final before = parseQuantity(widget.controller.text, widget.scale) ?? 0;
    final next = (before + ticks * widget.step).clamp(
      widget.minimum,
      widget.maximum,
    );
    if (next != before) {
      HapticFeedback.selectionClick();
    }
    final text = quantityText(next, widget.scale);
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerSignal: (event) {
      if (event is PointerScrollEvent && event.scrollDelta.dx != 0) {
        GestureBinding.instance.pointerSignalResolver.register(event, (_) {
          start();
          move(event.scrollDelta.dx);
        });
      }
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => start(),
      onHorizontalDragUpdate: (details) => move(details.delta.dx),
      onTap: () {
        focus.requestFocus();
        widget.controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: widget.controller.text.length,
        );
      },
      child: Semantics(
        textField: true,
        value: widget.controller.text,
        onTap: () => focus.requestFocus(),
        onSetText: (text) => widget.controller.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ),
        child: AbsorbPointer(child: widget.builder(focus)),
      ),
    ),
  );
}

/// Uses fixed point arithmetic: a button press must not round away typed precision.
class QuantityControl extends StatelessWidget {
  const QuantityControl({
    required this.label,
    required this.controller,
    required this.step,
    this.scale = 1000000,
    this.minimum = 0,
    this.maximum = 9007199254740991,
    this.compact = false,
    this.showLabel = true,
    this.hint,
    super.key,
  });
  final String label;
  final TextEditingController controller;
  final int step, scale, minimum, maximum;
  final bool compact, showLabel;
  final String? hint;
  @override
  Widget build(
    BuildContext context,
  ) => ValueListenableBuilder<TextEditingValue>(
    valueListenable: controller,
    builder: (context, _, _) {
      int? value;
      bool valid = true;
      try {
        value = parseQuantity(controller.text, scale);
        if (scale == 1 &&
            controller.text.trim().isNotEmpty &&
            !RegExp(r'^\d+$').hasMatch(controller.text.trim())) {
          valid = false;
        }
      } catch (_) {
        valid = false;
      }
      void change(int amount) {
        FocusScope.of(context).unfocus();
        final current = parseQuantity(controller.text, scale);
        final next = ((current ?? 0) + amount).clamp(minimum, maximum);
        if (next != current) {
          HapticFeedback.selectionClick();
        }
        controller.value = TextEditingValue(text: quantityText(next, scale));
      }

      final p = FormaPalette.of(context);
      Widget stepButton(bool plus) => FormaPress(
        child: IconButton(
          tooltip: '${plus ? "Increase" : "Decrease"} $label',
          onPressed:
              valid &&
                  (plus
                      ? (value ?? 0) < maximum
                      : value != null && value > minimum)
              ? () => change(plus ? step : -step)
              : null,
          icon: FormaIcon(plus ? FormaSymbol.plus : FormaSymbol.minus),
        ),
      );
      Widget input() => Semantics(
        label: label,
        child: NumericScrub(
          controller: controller,
          step: step,
          scale: scale,
          minimum: minimum,
          maximum: maximum,
          builder: (focus) => TextField(
            focusNode: focus,
            controller: controller,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontFeatures: FormaText.figures),
            keyboardType: TextInputType.numberWithOptions(decimal: scale != 1),
            decoration: InputDecoration(
              hintText: hint ?? '—',
              semanticCounterText: label,
              isDense: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 14,
              ),
            ),
          ),
        ),
      );
      if (compact) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: p.inset,
            borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
            border: Border.all(color: p.hairline, width: 0.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showLabel)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              input(),
              Row(
                children: [
                  Expanded(child: stepButton(false)),
                  Expanded(child: stepButton(true)),
                ],
              ),
            ],
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: p.inset,
                borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
                border: Border.all(color: p.hairline, width: 0.5),
              ),
              child: Row(
                children: [
                  FormaPress(
                    child: IconButton(
                      tooltip: 'Decrease $label',
                      onPressed: valid && value != null && value > minimum
                          ? () => change(-step)
                          : null,
                      icon: const FormaIcon(FormaSymbol.minus),
                    ),
                  ),
                  Expanded(
                    child: Semantics(
                      label: label,
                      child: NumericScrub(
                        controller: controller,
                        step: step,
                        scale: scale,
                        minimum: minimum,
                        maximum: maximum,
                        builder: (focus) => TextField(
                          focusNode: focus,
                          controller: controller,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontFeatures: FormaText.figures),
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: scale != 1,
                          ),
                          decoration: InputDecoration(
                            hintText: hint ?? '—',
                            semanticCounterText: label,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  FormaPress(
                    child: IconButton(
                      tooltip: 'Increase $label',
                      onPressed: valid && (value ?? 0) < maximum
                          ? () => change(step)
                          : null,
                      icon: const FormaIcon(FormaSymbol.plus),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
