import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Every vertical viewport dissolves into its surrounding surface. The leading
/// edge stays clear at rest, so the first field is never dimmed before scrolling.
class FormaScrollBehavior extends MaterialScrollBehavior {
  const FormaScrollBehavior({this.fadeEdges = true});
  final bool fadeEdges;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => fadeEdges && axisDirectionToAxis(details.direction) == Axis.vertical
      ? _FormaScrollEdges(child: child)
      : child;
}

class _FormaScrollEdges extends StatefulWidget {
  const _FormaScrollEdges({required this.child});
  final Widget child;

  @override
  State<_FormaScrollEdges> createState() => _FormaScrollEdgesState();
}

class _FormaScrollEdgesState extends State<_FormaScrollEdges> {
  final edges = ValueNotifier<(double, double)>((0, 0));

  @override
  void dispose() {
    edges.dispose();
    super.dispose();
  }

  void update(ScrollMetrics metrics) {
    if (metrics.axis != Axis.vertical) return;
    final reversed = metrics.axisDirection == AxisDirection.up;
    final leading = metrics.extentBefore.clamp(0.0, 24.0);
    final trailing = metrics.extentAfter.clamp(0.0, 44.0);
    edges.value = reversed ? (trailing, leading) : (leading, trailing);
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (notification) {
          if (notification.depth == 0) update(notification.metrics);
          return false;
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.depth == 0) update(notification.metrics);
            return false;
          },
          child: _EdgeMask(edges: edges, child: widget.child),
        ),
      );
}

// Scroll notifications can arrive during viewport layout. Only invalidate paint;
// rebuilding here would schedule a frame during layout and can reset editors.
class _EdgeMask extends SingleChildRenderObjectWidget {
  const _EdgeMask({required this.edges, required super.child});
  final ValueNotifier<(double, double)> edges;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEdgeMask(edges);

  @override
  void updateRenderObject(BuildContext context, _RenderEdgeMask renderObject) {
    renderObject.edges = edges;
  }
}

class _RenderEdgeMask extends RenderShaderMask {
  _RenderEdgeMask(ValueNotifier<(double, double)> edges)
    : _edges = edges,
      super(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => _shader(bounds, edges.value),
      );
  ValueNotifier<(double, double)> _edges;

  set edges(ValueNotifier<(double, double)> value) {
    if (identical(value, _edges)) return;
    if (attached) _edges.removeListener(markNeedsPaint);
    _edges = value;
    if (attached) _edges.addListener(markNeedsPaint);
    shaderCallback = (bounds) => _shader(bounds, _edges.value);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _edges.addListener(markNeedsPaint);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final (top, bottom) = _edges.value;
    if (top <= 0 && bottom <= 0) {
      if (child != null) {
        context.paintChild(child!, offset);
      }
      return;
    }
    super.paint(context, offset);
  }

  @override
  void detach() {
    _edges.removeListener(markNeedsPaint);
    super.detach();
  }
}

Shader _shader(Rect bounds, (double, double) edges) {
  final (top, bottom) = edges;
  final topStop = bounds.height == 0 ? 0.0 : math.min(top / bounds.height, 0.5);
  final bottomStop = bounds.height == 0
      ? 1.0
      : 1.0 - math.min(bottom / bounds.height, 0.5);
  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      top > 0 ? Colors.transparent : Colors.white,
      Colors.white,
      Colors.white,
      bottom > 0 ? Colors.transparent : Colors.white,
    ],
    stops: [0, topStop, bottomStop, 1],
  ).createShader(bounds);
}
