import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'icons.dart';
import 'interaction.dart';
import 'tokens.dart';

class FormaButton extends StatefulWidget {
  const FormaButton({
    required this.label,
    required this.onPressed,
    this.secondary = false,
    this.destructive = false,
    this.onInset = false,
    this.loading = false,
    this.compact = false,
    this.borderWidth,
    this.leading,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool secondary, destructive;

  /// Keep tonal actions visible when the surrounding surface is already inset.
  final bool onInset;
  final bool loading, compact;
  final double? borderWidth;
  final Widget? leading;

  @override
  State<FormaButton> createState() => _FormaButtonState();
}

class _FormaButtonState extends State<FormaButton> {
  final states = WidgetStatesController();
  Timer? _busyTimer;
  bool _showBusy = false;

  void _updateBusy() {
    _busyTimer?.cancel();
    if (!widget.loading) {
      _showBusy = false;
    } else {
      _busyTimer = Timer(const Duration(milliseconds: 450), () {
        if (mounted) setState(() => _showBusy = true);
      });
    }
  }

  @override
  void didUpdateWidget(FormaButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loading != widget.loading) _updateBusy();
  }

  @override
  void initState() {
    super.initState();
    states.addListener(_changed);
    _updateBusy();
  }

  void _changed() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase != SchedulerPhase.idle) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _busyTimer?.cancel();
    states.removeListener(_changed);
    states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final secondary = widget.secondary;
    final duration = FormaMotion.duration(context, FormaMotion.press);
    final foreground = widget.destructive
        ? p.errorText
        : secondary
        ? p.text
        : FormaTokens.onAccent;
    final labelColor = widget.onPressed == null && !widget.loading
        ? p.text.withValues(alpha: .55)
        : !widget.destructive &&
              secondary &&
              (states.value.contains(WidgetState.focused) ||
                  states.value.contains(WidgetState.hovered))
        ? p.accentText
        : foreground;
    final labelStyle = TextStyle(color: labelColor);
    final labelWidget = widget.loading
        ? Stack(
            alignment: Alignment.center,
            children: [
              for (final busy in [false, true])
                Visibility(
                  visible: busy == _showBusy,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: Text(
                    busy ? '${widget.label}…' : widget.label,
                    textHeightBehavior: FormaText.height,
                    style: labelStyle,
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          )
        : Text(
            widget.label,
            textHeightBehavior: FormaText.height,
            style: labelStyle,
            textAlign: TextAlign.center,
          );
    return AnimatedScale(
      scale:
          states.value.contains(WidgetState.pressed) &&
              duration != Duration.zero
          ? (secondary ? .97 : .975)
          : 1,
      duration: duration,
      curve: FormaMotion.curve,
      child: FilledButton(
        statesController: states,
        onPressed: widget.loading ? null : widget.onPressed,
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(
            Size(
              44,
              widget.compact
                  ? 44
                  : secondary
                  ? 48
                  : 52,
            ),
          ),
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(
              horizontal: widget.compact ? 16 : 22,
              vertical: widget.compact ? 10 : 14,
            ),
          ),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          side: widget.destructive
              ? WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.disabled) && !widget.loading
                      ? BorderSide.none
                      : BorderSide(
                          color: FormaTokens.error.withValues(alpha: 0.28),
                          width: widget.borderWidth ?? 0.75,
                        ),
                )
              : secondary
              ? WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.disabled) && !widget.loading
                      ? BorderSide.none
                      : BorderSide(
                          color: p.overlayHairline,
                          width: widget.borderWidth ?? 0.75,
                        ),
                )
              : null,
          elevation: const WidgetStatePropertyAll(0),
          animationDuration: duration,
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          textStyle: WidgetStatePropertyAll(
            Theme.of(context).textTheme.labelLarge!
                .copyWith(fontSize: secondary ? 14 : 15),
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) && !widget.loading
                ? p.text.withValues(alpha: .55)
                : !widget.destructive &&
                      secondary &&
                      (s.contains(WidgetState.focused) ||
                          s.contains(WidgetState.hovered))
                ? p.accentText
                : foreground,
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) && !widget.loading
                ? p.inset
                : widget.destructive
                ? FormaTokens.error.withValues(
                    alpha: s.contains(WidgetState.pressed) ? .22 : .12,
                  )
                : s.contains(WidgetState.pressed)
                ? (secondary ? p.tint : FormaTokens.accentPressed)
                : secondary
                ? (s.contains(WidgetState.focused) ||
                          s.contains(WidgetState.hovered)
                      ? p.tint
                      : widget.onInset
                      ? p.segmentActive
                      : p.inset)
                : FormaTokens.accent,
          ),
        ),
        child: Semantics(
          liveRegion: _showBusy,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (widget.leading != null) ...[
                widget.leading!,
                const SizedBox(width: 8),
              ],
              Flexible(child: labelWidget),
            ],
          ),
        ),
      ),
    );
  }
}

class FormaIconButton extends StatelessWidget {
  const FormaIconButton({
    required this.symbol,
    required this.tooltip,
    required this.onPressed,
    this.selected = false,
    this.destructive = false,
    this.tonal = true,
    super.key,
  });

  final FormaSymbol symbol;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool selected, destructive, tonal;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final foreground = destructive
        ? p.errorText
        : selected
        ? p.accentText
        : p.secondary;
    return FormaPress(
      enabled: onPressed != null,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.all(12),
          backgroundColor: selected
              ? p.tint
              : destructive && tonal
              ? FormaTokens.error.withValues(alpha: 0.12)
              : tonal
              ? p.inset
              : Colors.transparent,
          side: selected
              ? BorderSide(
                  color: p.accentText.withValues(alpha: 0.45),
                  width: 0.75,
                )
              : destructive && tonal
              ? BorderSide(
                  color: FormaTokens.error.withValues(alpha: 0.28),
                  width: 0.75,
                )
              : tonal
              ? BorderSide(color: p.overlayHairline, width: 0.75)
              : BorderSide.none,
        ),
        icon: FormaIcon(
          symbol,
          color: onPressed == null
              ? foreground.withValues(alpha: .4)
              : foreground,
          filled: selected && symbol == FormaSymbol.favorite,
        ),
      ),
    );
  }
}
