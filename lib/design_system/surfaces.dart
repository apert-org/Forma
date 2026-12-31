import 'package:flutter/material.dart';

import 'tokens.dart';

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
