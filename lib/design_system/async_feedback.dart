import 'dart:async';

import 'package:flutter/material.dart';

import 'tokens.dart';

/// Keep short local/network reads quiet, while retaining feedback for slow ones.
class FormaDelayedReveal extends StatefulWidget {
  const FormaDelayedReveal({required this.child, super.key});
  final Widget child;
  @override
  State<FormaDelayedReveal> createState() => _FormaDelayedRevealState();
}

class _FormaDelayedRevealState extends State<FormaDelayedReveal> {
  Timer? _timer;
  bool _visible = false;
  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 450), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !_visible,
    child: ExcludeSemantics(
      excluding: !_visible,
      child: AnimatedOpacity(
        opacity: _visible ? 1 : 0,
        duration: FormaMotion.duration(context, FormaMotion.press),
        curve: FormaMotion.curve,
        child: widget.child,
      ),
    ),
  );
}

/// Zero-duration AnimatedSize can re-enter layout on some Flutter versions.
/// Reduced motion uses the final layout directly, without a controller.
class FormaAnimatedSize extends StatelessWidget {
  const FormaAnimatedSize({
    required this.child,
    required this.duration,
    this.curve = Curves.linear,
    this.alignment = Alignment.center,
    super.key,
  });
  final Widget child;
  final Duration duration;
  final Curve curve;
  final AlignmentGeometry alignment;
  @override
  Widget build(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) || duration == Duration.zero
      ? child
      : AnimatedSize(
          duration: duration,
          curve: curve,
          alignment: alignment,
          child: child,
        );
}
