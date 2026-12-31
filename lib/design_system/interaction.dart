import 'package:flutter/material.dart';

import 'tokens.dart';

/// Adds the same physical press to native controls without replacing their
/// focus, keyboard activation, semantics, or gesture recognizers.
class FormaPress extends StatefulWidget {
  const FormaPress({required this.child, this.enabled = true, super.key});
  final Widget child;
  final bool enabled;
  @override
  State<FormaPress> createState() => _FormaPressState();
}

class _FormaPressState extends State<FormaPress> {
  final Set<int> _pointers = {};
  bool pressed = false;

  void _update(bool value) {
    if (!mounted) return;
    if (pressed != value) setState(() => pressed = value);
  }

  void _addPointer(int pointer) {
    _pointers.add(pointer);
    _update(true);
  }

  void _removePointer(int pointer) {
    _pointers.remove(pointer);
    if (_pointers.isEmpty) _update(false);
  }

  @override
  void didUpdateWidget(FormaPress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pointers.isNotEmpty) {
      _pointers.clear();
      pressed = false;
    }
  }

  @override
  void dispose() {
    _pointers.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.enabled
        ? (event) => _addPointer(event.pointer)
        : null,
    onPointerUp: (event) => _removePointer(event.pointer),
    onPointerCancel: (event) => _removePointer(event.pointer),
    child: AnimatedScale(
      scale:
          pressed && widget.enabled && !MediaQuery.disableAnimationsOf(context)
          ? .975
          : 1,
      duration: FormaMotion.duration(context, FormaMotion.press),
      curve: FormaMotion.curve,
      child: widget.child,
    ),
  );
}
