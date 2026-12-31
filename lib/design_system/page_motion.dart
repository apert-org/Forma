import 'dart:async';

import 'package:flutter/material.dart';

import 'motion.dart';
import 'tokens.dart';

/// Shared Z-axis depth transition: entering pages emerge
/// smoothly from slight depth while fading in, and leaving/popping pages
/// dissolve cleanly with immediate reverse responsiveness.
class FormaPageMotion extends StatefulWidget {
  const FormaPageMotion({
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
    this.surface = false,
    super.key,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;
  final bool surface;

  @override
  State<FormaPageMotion> createState() => _FormaPageMotionState();
}

class _FormaPageMotionState extends State<FormaPageMotion> {
  static const _enterScale = 0.972;
  static const _exitScale = 1.018;

  late AnimationStatus primaryStatus, secondaryStatus;

  double _forwardStartT = 0.0;
  double _forwardStartOpacity = 0.0;
  double _forwardStartScale = _enterScale;

  double _reverseStartT = 1.0;
  double _reverseStartOpacity = 1.0;
  double _reverseStartScale = 1.0;

  double _coverStartS = 0.0;
  double _coverStartOpacity = 1.0;
  double _coverStartScale = 1.0;

  double _returnStartS = 1.0;
  double _returnStartOpacity = 0.0;
  double _returnStartScale = _exitScale;

  double _easeScale(double x) =>
      FormaMotion.depthCurve.transform(x.clamp(0.0, 1.0));
  double _easeInFade(double x) =>
      Curves.easeOutCubic.transform(x.clamp(0.0, 1.0));
  double _easeOutFade(double x) =>
      Curves.easeInOutSine.transform(x.clamp(0.0, 1.0));

  ({double opacity, double scale}) _primary(AnimationStatus status) {
    final t = widget.animation.value.clamp(0.0, 1.0);
    if (status == AnimationStatus.completed || t >= 1.0) {
      return (opacity: 1.0, scale: 1.0);
    }
    if (status == AnimationStatus.dismissed || t <= 0.0) {
      return (opacity: 0.0, scale: _enterScale);
    }
    if (status == AnimationStatus.reverse) {
      final r = ((_reverseStartT - t) / _reverseStartT).clamp(0.0, 1.0);
      return (
        opacity:
            _reverseStartOpacity *
            (1.0 - _easeInFade((r / 0.65).clamp(0.0, 1.0))),
        scale:
            _reverseStartScale +
            (_enterScale - _reverseStartScale) * _easeScale(r),
      );
    }
    final denom = (1.0 - _forwardStartT).clamp(0.001, 1.0);
    final f = ((t - _forwardStartT) / denom).clamp(0.0, 1.0);
    return (
      opacity:
          _forwardStartOpacity +
          (1.0 - _forwardStartOpacity) *
              _easeInFade((f / 0.75).clamp(0.0, 1.0)),
      scale: _forwardStartScale + (1.0 - _forwardStartScale) * _easeScale(f),
    );
  }

  ({double opacity, double scale}) _secondary(AnimationStatus status) {
    final s = widget.secondaryAnimation.value.clamp(0.0, 1.0);
    if (status == AnimationStatus.dismissed || s <= 0.0) {
      return (opacity: 1.0, scale: 1.0);
    }
    if (status == AnimationStatus.completed || s >= 1.0) {
      return (opacity: 0.0, scale: _exitScale);
    }
    if (status == AnimationStatus.reverse) {
      final r = ((_returnStartS - s) / _returnStartS).clamp(0.0, 1.0);
      return (
        opacity:
            _returnStartOpacity +
            (1.0 - _returnStartOpacity) *
                _easeInFade((r / 0.65).clamp(0.0, 1.0)),
        scale: _returnStartScale + (1.0 - _returnStartScale) * _easeScale(r),
      );
    }
    final denom = (1.0 - _coverStartS).clamp(0.001, 1.0);
    final f = ((s - _coverStartS) / denom).clamp(0.0, 1.0);
    return (
      opacity:
          _coverStartOpacity * (1.0 - _easeOutFade((f / 0.55).clamp(0.0, 1.0))),
      scale: _coverStartScale + (_exitScale - _coverStartScale) * _easeScale(f),
    );
  }

  void _resetPrimarySnapshots() {
    _forwardStartT = 0.0;
    _forwardStartOpacity = 0.0;
    _forwardStartScale = _enterScale;
    _reverseStartT = 1.0;
    _reverseStartOpacity = 1.0;
    _reverseStartScale = 1.0;
  }

  void _resetSecondarySnapshots() {
    _coverStartS = 0.0;
    _coverStartOpacity = 1.0;
    _coverStartScale = 1.0;
    _returnStartS = 1.0;
    _returnStartOpacity = 0.0;
    _returnStartScale = _exitScale;
  }

  void _primaryChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _reverseStartT = 1.0;
      _reverseStartOpacity = 1.0;
      _reverseStartScale = 1.0;
    } else if (status == AnimationStatus.dismissed) {
      _forwardStartT = 0.0;
      _forwardStartOpacity = 0.0;
      _forwardStartScale = _enterScale;
    } else if (status == AnimationStatus.reverse && primaryStatus != status) {
      final prior = _primary(primaryStatus);
      _reverseStartT = widget.animation.value.clamp(0.001, 1.0);
      _reverseStartOpacity = prior.opacity;
      _reverseStartScale = prior.scale;
    } else if (status == AnimationStatus.forward &&
        primaryStatus == AnimationStatus.reverse) {
      final prior = _primary(primaryStatus);
      _forwardStartT = widget.animation.value.clamp(0.0, 0.999);
      _forwardStartOpacity = prior.opacity;
      _forwardStartScale = prior.scale;
    }
    primaryStatus = status;
  }

  void _secondaryChanged(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) {
      _coverStartS = 0.0;
      _coverStartOpacity = 1.0;
      _coverStartScale = 1.0;
    } else if (status == AnimationStatus.completed) {
      _returnStartS = 1.0;
      _returnStartOpacity = 0.0;
      _returnStartScale = _exitScale;
    } else if (status == AnimationStatus.forward && secondaryStatus != status) {
      final prior = _secondary(secondaryStatus);
      _coverStartS = widget.secondaryAnimation.value.clamp(0.0, 0.999);
      _coverStartOpacity = prior.opacity;
      _coverStartScale = prior.scale;
    } else if (status == AnimationStatus.reverse && secondaryStatus != status) {
      final prior = _secondary(secondaryStatus);
      _returnStartS = widget.secondaryAnimation.value.clamp(0.001, 1.0);
      _returnStartOpacity = prior.opacity;
      _returnStartScale = prior.scale;
    }
    secondaryStatus = status;
  }

  void _subscribe() {
    _resetPrimarySnapshots();
    _resetSecondarySnapshots();
    primaryStatus = widget.animation.status;
    secondaryStatus = widget.secondaryAnimation.status;
    widget.animation.addStatusListener(_primaryChanged);
    widget.secondaryAnimation.addStatusListener(_secondaryChanged);
  }

  void _unsubscribe(FormaPageMotion target) {
    target.animation.removeStatusListener(_primaryChanged);
    target.secondaryAnimation.removeStatusListener(_secondaryChanged);
  }

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(FormaPageMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation ||
        oldWidget.secondaryAnimation != widget.secondaryAnimation) {
      _unsubscribe(oldWidget);
      _subscribe();
    }
  }

  @override
  void dispose() {
    _unsubscribe(widget);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final palette = FormaPalette.of(context);
    return AnimatedBuilder(
      animation: Listenable.merge([
        widget.animation,
        widget.secondaryAnimation,
      ]),
      child: widget.child,
      builder: (context, child) {
        final inactive =
            primaryStatus == AnimationStatus.reverse ||
            widget.secondaryAnimation.value > 0;
        final paintBaseCanvas = widget.surface && widget.animation.value >= 1.0;

        if (reduced) {
          final primaryVisible =
              primaryStatus != AnimationStatus.reverse &&
              widget.animation.value > 0;
          final secondaryVisible =
              secondaryStatus == AnimationStatus.reverse ||
              widget.secondaryAnimation.value == 0;
          Widget layer = IgnorePointer(
            ignoring: inactive,
            child: ExcludeSemantics(
              excluding: inactive,
              child: Opacity(
                opacity: primaryVisible && secondaryVisible ? 1.0 : 0.0,
                child: child,
              ),
            ),
          );
          if (paintBaseCanvas) {
            layer = ColoredBox(color: palette.background, child: layer);
          }
          return layer;
        }

        final p = _primary(primaryStatus);
        final s = _secondary(secondaryStatus);
        final opacity = (p.opacity * s.opacity).clamp(0.0, 1.0);
        final scale = p.scale * s.scale;

        Widget layer = IgnorePointer(
          ignoring: inactive,
          child: ExcludeSemantics(
            excluding: inactive,
            child: Opacity(
              opacity: opacity,
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.center,
                child: child,
              ),
            ),
          ),
        );
        if (paintBaseCanvas) {
          layer = ColoredBox(color: palette.background, child: layer);
        }
        return layer;
      },
    );
  }
}

/// Applies [FormaPageMotion] to all standard [MaterialPageRoute]s via theme.
class FormaPageTransitionsBuilder extends PageTransitionsBuilder {
  const FormaPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FormaPageMotion(
    animation: animation,
    secondaryAnimation: secondaryAnimation,
    surface: true,
    child: child,
  );
}

/// Imperative route using Forma's depth transition timings and reduced motion.
class FormaPageRoute<T> extends PageRoute<T> {
  FormaPageRoute({
    required this.builder,
    super.settings,
    super.fullscreenDialog,
    this.maintainState = true,
  });

  final WidgetBuilder builder;

  @override
  final bool maintainState;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => FormaMotion.screen;

  @override
  Duration get reverseTransitionDuration => FormaMotion.screenBack;

  @override
  AnimationController createAnimationController() {
    final reduced =
        navigator != null &&
        (MediaQuery.maybeDisableAnimationsOf(navigator!.context) ?? false);
    return AnimationController(
      duration: reduced ? Duration.zero : transitionDuration,
      reverseDuration: reduced ? Duration.zero : reverseTransitionDuration,
      debugLabel: debugLabel,
      vsync: navigator!,
    );
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => FormaEntryScope(epoch: 0, reveal: false, child: builder(context));

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FormaPageMotion(
    animation: animation,
    secondaryAnimation: secondaryAnimation,
    surface: true,
    child: child,
  );
}

/// Non-overlapping switcher for in-page multi-step flows.
/// Dissolves the outgoing child completely before revealing the incoming child,
/// so two steps never overlap during transitions.
class FormaDepthSwitcher extends StatefulWidget {
  const FormaDepthSwitcher({
    required this.child,
    this.forward = true,
    this.onSwapped,
    this.duration = const Duration(milliseconds: 145),
    this.reverseDuration = const Duration(milliseconds: 85),
    this.slide = false,
    super.key,
  });

  final Widget child;
  final bool forward;
  final VoidCallback? onSwapped;
  final Duration duration;
  final Duration reverseDuration;
  final bool slide;

  @override
  State<FormaDepthSwitcher> createState() => _FormaDepthSwitcherState();
}

class _FormaDepthSwitcherState extends State<FormaDepthSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: 1.0,
    duration: widget.duration,
    reverseDuration: widget.reverseDuration,
  );

  late Widget _shown = widget.child;
  bool _changing = false;
  bool _exiting = false;
  late bool _dirForward = widget.forward;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _shown = widget.child;
      _changing = false;
      _exiting = false;
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(FormaDepthSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.reverseDuration != widget.reverseDuration) {
      _controller.reverseDuration = widget.reverseDuration;
    }
    if (_shown.key == widget.child.key) {
      _shown = widget.child;
    } else if (!_changing) {
      _swap();
    }
  }

  Future<void> _swap() async {
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _shown = widget.child);
      widget.onSwapped?.call();
      return;
    }
    _dirForward = widget.forward;
    _changing = true;
    _exiting = true;
    try {
      await _controller.reverse().orCancel;
      if (!mounted) return;
      // Swap while invisible so the incoming step never jumps visibly.
      setState(() {
        _shown = widget.child;
        _exiting = false;
        _dirForward = widget.forward;
      });
      widget.onSwapped?.call();
      await _controller.forward().orCancel;
    } on TickerCanceled {
      // Widget disposed during transition.
    } finally {
      if (mounted) {
        setState(() {
          _changing = false;
          _exiting = false;
        });
        if (_shown.key != widget.child.key) {
          unawaited(_swap());
        }
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      ignoring: _changing,
      child: ExcludeFocus(
        excluding: _changing,
        child: ExcludeSemantics(
          excluding: _changing,
          child: AnimatedBuilder(
            animation: _controller,
            child: _shown,
            builder: (context, child) {
              if (reduced) return child!;
              final raw = _controller.value.clamp(0.0, 1.0);
              final t = _exiting && !widget.slide
                  ? Curves.easeInCubic.transform(raw)
                  : FormaMotion.depthCurve.transform(raw);
              if (widget.slide) {
                return Opacity(
                  opacity: t.clamp(0.0, 1.0),
                  child: FractionalTranslation(
                    translation: Offset(0, 0.018 * (1.0 - t)),
                    child: child,
                  ),
                );
              }
              final scale = _exiting
                  ? (_dirForward ? 1.016 : 0.980) +
                        (1.0 - (_dirForward ? 1.016 : 0.980)) * t
                  : (_dirForward ? 0.976 : 1.016) +
                        (1.0 - (_dirForward ? 0.976 : 1.016)) * t;
              return Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: scale,
                  alignment: Alignment.center,
                  child: child,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
