import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'tokens.dart';
import 'scroll_behavior.dart';
import 'async_feedback.dart';
import 'icons.dart';
import 'formatters.dart';
import 'interaction.dart';
import 'action_group.dart';
export 'action_group.dart';
export 'navigation.dart';
export 'formatters.dart';
export 'interaction.dart';
export 'select.dart';
export 'selection.dart';
export 'quantity_control.dart';
export 'day_strip.dart';
export 'async_feedback.dart';
export 'macro_panel.dart';
export 'segment_bar.dart';

class FormaIsland extends StatelessWidget {
  const FormaIsland({
    required this.child,
    this.tile = false,
    this.row = false,
    this.wash = false,
    this.padding,
    this.borderColor,
    super.key,
  });
  final Widget child;
  final bool tile, row;
  final bool wash;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;
  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return Container(
      padding:
          padding ??
          EdgeInsets.all(
            tile ? FormaTokens.tilePadding : FormaTokens.islandPadding,
          ),
      decoration: BoxDecoration(
        color: wash ? p.wash : p.surface,
        borderRadius: BorderRadius.circular(
          row
              ? FormaTokens.rowRadius
              : tile
              ? FormaTokens.tileRadius
              : FormaTokens.islandRadius,
        ),
        border: Border.all(
          color: borderColor ?? p.hairline,
          width: borderColor != null ? 1.0 : 0.5,
        ),
        boxShadow: p.islandShadow,
      ),
      child: child,
    );
  }
}

class FormaSwitch extends StatelessWidget {
  const FormaSwitch({
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final duration = FormaMotion.duration(
      context,
      const Duration(milliseconds: 300),
    );

    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      label: semanticLabel,
      child: FormaPress(
        enabled: onChanged != null,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onChanged == null ? null : () => onChanged!(!value),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: AnimatedContainer(
              duration: duration,
              curve: FormaMotion.curve,
              width: 52,
              height: 32,
              decoration: BoxDecoration(
                color: value ? FormaTokens.accent : palette.inset,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  AnimatedPositioned(
                    duration: duration,
                    curve: FormaMotion.curve,
                    left: value ? 24 : 4,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: value ? FormaTokens.onAccent : palette.secondary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
              Flexible(
                child: Stack(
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
                          style: TextStyle(color: labelColor),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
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

class FormaField extends StatelessWidget {
  const FormaField({
    required this.label,
    this.hint,
    this.controller,
    this.error,
    this.enabled = true,
    this.keyboardType,
    this.onChanged,
    this.minLines,
    this.maxLines = 1,
    this.prefixIcon,
    this.suffixIcon,
    super.key,
  });
  final int? minLines;
  final int maxLines;
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final String? error;
  final bool enabled;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    minLines: minLines,
    maxLines: maxLines,
    enabled: enabled,
    keyboardType: keyboardType,
    onChanged: onChanged,
    style: Theme.of(context).textTheme.titleSmall,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: error,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
    ),
  );
}

enum FormaStatusKind { empty, loading, error }

class FormaStatus extends StatelessWidget {
  const FormaStatus({
    required this.kind,
    required this.message,
    this.action,
    this.symbol,
    super.key,
  });
  final FormaStatusKind kind;
  final String message;
  final Widget? action;
  final FormaSymbol? symbol;
  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final isError = kind == FormaStatusKind.error;
    final isLoading = kind == FormaStatusKind.loading;
    final Widget leading = isLoading
        ? Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: p.tint, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++)
                  Container(
                    width: 4,
                    height: 4,
                    margin: EdgeInsets.only(left: i == 0 ? 0 : 3),
                    decoration: BoxDecoration(
                      color: p.accentText.withValues(alpha: 0.35 + i * 0.3),
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          )
        : Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isError
                  ? FormaTokens.error.withValues(alpha: .14)
                  : p.inset,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: FormaIcon(
              symbol ?? FormaSymbol.info,
              size: 18,
              color: isError ? p.errorText : p.secondary,
            ),
          );
    final inner = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isLoading)
          Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: p.secondary),
                ),
              ),
            ],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: isError ? p.text : p.text),
                  ),
                ),
              ),
            ],
          ),
        if (action != null) ...[
          const SizedBox(height: FormaTokens.islandGap),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  (MediaQuery.sizeOf(context).height -
                          MediaQuery.viewInsetsOf(context).bottom -
                          MediaQuery.paddingOf(context).vertical)
                      .clamp(0, double.infinity) *
                  .45,
            ),
            child: ScrollConfiguration(
              behavior: const FormaScrollBehavior(fadeEdges: false),
              child: SingleChildScrollView(
                child: SizedBox(width: double.infinity, child: action!),
              ),
            ),
          ),
        ],
      ],
    );
    final content = Semantics(
      liveRegion: kind != FormaStatusKind.empty,
      child: isError
          ? Container(
              padding: const EdgeInsets.all(FormaTokens.islandPadding),
              decoration: BoxDecoration(
                color: Color.alphaBlend(
                  FormaTokens.error.withValues(alpha: .08),
                  p.surface,
                ),
                borderRadius: BorderRadius.circular(FormaTokens.islandRadius),
                border: Border.all(
                  color: FormaTokens.error.withValues(alpha: .22),
                  width: 0.75,
                ),
                boxShadow: p.islandShadow,
              ),
              child: inner,
            )
          : FormaIsland(child: inner),
    );
    return isLoading ? FormaDelayedReveal(child: content) : content;
  }
}

class FormaCard extends StatefulWidget {
  const FormaCard({
    required this.child,
    this.onTap,
    this.tile = false,
    this.wash = false,
    this.padding,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool tile;
  final bool wash;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;

  @override
  State<FormaCard> createState() => _FormaCardState();
}

class _FormaCardState extends State<FormaCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final island = FormaIsland(
      tile: widget.tile,
      wash: widget.wash,
      padding: widget.padding,
      borderColor: widget.borderColor,
      child: widget.child,
    );
    if (widget.onTap == null) return island;

    final duration = FormaMotion.duration(context, FormaMotion.press);
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(
            widget.tile ? FormaTokens.tileRadius : FormaTokens.islandRadius,
          ),
          onTapDown: (_) {
            if (mounted) setState(() => _pressed = true);
          },
          onTapUp: (_) {
            if (mounted) setState(() => _pressed = false);
          },
          onTapCancel: () {
            if (mounted) setState(() => _pressed = false);
          },
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _pressed && duration != Duration.zero ? 0.975 : 1.0,
            duration: duration,
            curve: FormaMotion.curve,
            child: island,
          ),
        ),
      ),
    );
  }
}

class FormaAnimatedItem extends StatefulWidget {
  const FormaAnimatedItem({
    required this.child,
    this.removing = false,
    this.onDismissed,
    super.key,
  });

  final Widget child;
  final bool removing;
  final VoidCallback? onDismissed;

  @override
  State<FormaAnimatedItem> createState() => _FormaAnimatedItemState();
}

class _FormaAnimatedItemState extends State<FormaAnimatedItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;
  late final Animation<double> _sizeAnimation;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: FormaMotion.outgoing,
    );
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _sizeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(_progress);
    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
      ),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.94).animate(_progress);

    if (widget.removing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.removing) widget.onDismissed?.call();
      });
    }
  }

  @override
  void didUpdateWidget(FormaAnimatedItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.removing && !oldWidget.removing) {
      if (MediaQuery.disableAnimationsOf(context)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && widget.removing) widget.onDismissed?.call();
        });
      } else {
        _controller.forward(from: 0.0).then((_) {
          if (mounted &&
              widget.removing &&
              _controller.status == AnimationStatus.completed) {
            widget.onDismissed?.call();
          }
        });
      }
    } else if (!widget.removing && oldWidget.removing) {
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizeTransition(
      sizeFactor: _sizeAnimation,
      alignment: Alignment.topCenter,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: ScaleTransition(scale: _scaleAnimation, child: widget.child),
      ),
    );
  }
}

class FormaScaffold extends StatelessWidget {
  const FormaScaffold({
    required this.body,
    this.title,
    this.titleKey,
    this.onBack,
    this.headerAction,
    this.bottomAction,
    this.compact = false,
    super.key,
  });

  final String? title;
  final Key? titleKey;
  final VoidCallback? onBack;
  final Widget? headerAction;
  final Widget body;
  final Widget? bottomAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final hasHeader = title != null || onBack != null || headerAction != null;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        bottom: bottomAction == null,
        child: LayoutBuilder(
          builder: (context, viewport) => Column(
            children: [
              if (hasHeader)
                Container(
                  color: palette.background,
                  padding: const EdgeInsets.fromLTRB(
                    FormaTokens.screenPadding - 8,
                    8,
                    FormaTokens.screenPadding,
                    4,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Row(
                      children: [
                        FormaPress(
                          child: IconButton(
                            tooltip: 'Back',
                            icon: const FormaIcon(FormaSymbol.back),
                            onPressed:
                                onBack ??
                                () => Navigator.of(context).maybePop(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (title != null)
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                title!,
                                key: titleKey,

                                style: compact
                                    ? Theme.of(context).textTheme.titleSmall
                                          ?.copyWith(
                                            fontFeatures: FormaText.figures,
                                          )
                                    : Theme.of(context).textTheme.titleLarge,
                                maxLines: compact ? 2 : null,
                                overflow: compact
                                    ? TextOverflow.ellipsis
                                    : null,
                              ),
                            ),
                          ),
                        if (headerAction != null) const SizedBox(width: 8),
                        ?headerAction,
                      ],
                    ),
                  ),
                ),
              Expanded(child: body),
              if (bottomAction != null)
                SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(
                    FormaTokens.screenPadding,
                    0,
                    FormaTokens.screenPadding,
                    FormaTokens.screenPadding,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: viewport.maxHeight * .6,
                    ),
                    child: ScrollConfiguration(
                      behavior: const FormaScrollBehavior(fadeEdges: false),
                      child: SingleChildScrollView(
                        child: SizedBox(
                          width: double.infinity,
                          child: bottomAction!,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class FormaMenuItem<T> {
  const FormaMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.destructive = false,
  });

  final T value;
  final String label;
  final FormaSymbol? icon;
  final bool destructive;
}

class FormaPopupMenuButton<T> extends StatefulWidget {
  const FormaPopupMenuButton({
    required this.items,
    required this.onSelected,
    this.icon = FormaSymbol.more,
    this.tooltip = 'Actions',
    this.child,
    this.label,
    this.enabled = true,
    super.key,
  });

  final List<FormaMenuItem<T>> items;
  final ValueChanged<T> onSelected;
  final FormaSymbol icon;
  final String tooltip;
  final Widget? child;
  final String? label;
  final bool enabled;

  @override
  State<FormaPopupMenuButton<T>> createState() =>
      _FormaPopupMenuButtonState<T>();
}

class _FormaPopupMenuButtonState<T> extends State<FormaPopupMenuButton<T>> {
  final menuKey = GlobalKey<PopupMenuButtonState<T>>();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      key: menuKey,
      enabled: widget.enabled,
      tooltip: widget.tooltip,
      icon: widget.child == null && widget.label == null
          ? FormaIcon(widget.icon)
          : null,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
        side: BorderSide(
          color: FormaPalette.of(context).overlayHairline,
          width: 0.75,
        ),
      ),
      onSelected: widget.onSelected,
      itemBuilder: (context) {
        final palette = FormaPalette.of(context);
        return [
          for (final item in widget.items)
            PopupMenuItem<T>(
              value: item.value,
              height: 44,
              child: Row(
                children: [
                  if (item.icon != null) ...[
                    FormaIcon(
                      item.icon!,
                      color: item.destructive
                          ? palette.errorText
                          : palette.secondary,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      item.label,
                      textHeightBehavior: FormaText.height,
                      style: TextStyle(
                        color: item.destructive
                            ? palette.errorText
                            : palette.text,
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ];
      },
      child: widget.label == null
          ? widget.child
          : FormaButton(
              label: widget.label!,
              leading: FormaIcon(widget.icon),
              secondary: true,
              onPressed: widget.enabled
                  ? () => menuKey.currentState?.showButtonMenu()
                  : null,
            ),
    );
  }
}

Future<bool?> showFormaConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Delete',
  String cancelLabel = 'Cancel',
  bool destructive = true,
}) => showDialog<bool>(
  context: context,
  animationStyle: FormaMotion.overlayStyle(
    context,
    duration: FormaMotion.message,
  ),
  builder: (context) {
    final palette = FormaPalette.of(context);
    return Dialog(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(FormaTokens.islandRadius),
        side: BorderSide(color: palette.overlayHairline, width: 0.75),
      ),
      child: SizedBox(
        width: math.max(
          0.0,
          MediaQuery.sizeOf(context).width.clamp(0.0, 600.0) - 80.0,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 14),
              Text(message, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 22),
              FormaActionGroup(
                labels: [cancelLabel, confirmLabel],
                children: [
                  FormaButton(
                    label: cancelLabel,
                    secondary: true,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  FormaButton(
                    label: confirmLabel,
                    destructive: destructive,
                    secondary: destructive,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  },
);

Future<T?> showFormaSheet<T>({
  required BuildContext context,
  required String title,
  required Widget child,
  Widget? action,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  useSafeArea: true,
  sheetAnimationStyle: FormaMotion.overlayStyle(context),
  builder: (context) =>
      FormaSheetBody(title: title, action: action, child: child),
);

class FormaSheetBody extends StatelessWidget {
  const FormaSheetBody({
    required this.title,
    required this.child,
    this.action,
    super.key,
  });
  final String title;
  final Widget child;
  final Widget? action;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: LayoutBuilder(
      builder: (context, outer) => Padding(
        padding: EdgeInsets.only(
          bottom: math.min(
            MediaQuery.viewInsetsOf(context).bottom,
            outer.maxHeight,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, space) {
            final bottom = math.min(24.0, space.maxHeight * .1);
            final gap = math.min(
              FormaTokens.islandPadding,
              space.maxHeight * .1,
            );
            return Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          const SizedBox(height: FormaTokens.islandPadding),
                          child,
                        ],
                      ),
                    ),
                  ),
                  if (action != null) ...[
                    SizedBox(height: gap),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight:
                            math.max(0, space.maxHeight - bottom - gap) * .45,
                      ),
                      child: ScrollConfiguration(
                        behavior: const FormaScrollBehavior(fadeEdges: false),
                        child: SingleChildScrollView(
                          child: SizedBox(
                            width: double.infinity,
                            child: action!,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

/// Lays out equal-width action/preset chips across the full row width when room
/// allows, and gracefully wraps on narrow screens or large accessibility text.
class FormaChipRow extends StatelessWidget {
  const FormaChipRow({required this.children, this.spacing = 8, super.key});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final useRow = scale <= 1.35 && constraints.maxWidth >= 260;
        if (!useRow) {
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: children,
          );
        }
        return Row(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(width: spacing),
              Expanded(child: children[i]),
            ],
          ],
        );
      },
    );
  }
}
