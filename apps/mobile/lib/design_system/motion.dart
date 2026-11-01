import 'package:flutter/material.dart';

import 'tokens.dart';

/// Changes only on entering a branch, without replacing its Navigator subtree.
class FormaEntryScope extends InheritedWidget {
  const FormaEntryScope({
    required this.epoch,
    required super.child,
    this.reveal = true,
    super.key,
  });
  final int epoch;
  final bool reveal;
  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FormaEntryScope>()?.epoch ?? 0;
  @override
  bool updateShouldNotify(FormaEntryScope oldWidget) =>
      epoch != oldWidget.epoch || reveal != oldWidget.reveal;
}

class FormaReveal extends StatefulWidget {
  const FormaReveal({required this.child, this.order = 0, super.key});
  final Widget child;
  final int order;
  @override
  State<FormaReveal> createState() => _FormaRevealState();
}

class _FormaRevealState extends State<FormaReveal>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(vsync: this);
  int? epoch;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = FormaEntryScope.of(context);
    if (MediaQuery.disableAnimationsOf(context) ||
        context.dependOnInheritedWidgetOfExactType<FormaEntryScope>()?.reveal ==
            false) {
      controller.value = 1;
    } else if (next != epoch) {
      controller.duration =
          FormaMotion.block + FormaMotion.stagger * widget.order;
      controller.forward(from: 0);
    }
    epoch = next;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final delay = FormaMotion.stagger.inMilliseconds * widget.order;
    final total = FormaMotion.block.inMilliseconds + delay;
    final animation = controller.drive(
      CurveTween(curve: Interval(delay / total, 1, curve: FormaMotion.curve)),
    );
    return AnimatedBuilder(
      animation: animation,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: animation.value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - animation.value)),
          child: child,
        ),
      ),
    );
  }
}

class FormaBranchContainer extends StatefulWidget {
  const FormaBranchContainer({
    required this.index,
    required this.children,
    super.key,
  });
  final int index;
  final List<Widget> children;
  @override
  State<FormaBranchContainer> createState() => _FormaBranchContainerState();
}

class _FormaBranchContainerState extends State<FormaBranchContainer>
    with SingleTickerProviderStateMixin {
  static const _enterOffsetX = 28.0;
  static const _exitOffsetX = 22.0;

  late final controller = AnimationController(
    vsync: this,
    duration: FormaMotion.tabScreen,
    value: 1,
  );
  late final epochs = List<int>.filled(widget.children.length, 0);
  late List<double> fromOpacity = List.generate(
    widget.children.length,
    (i) => i == widget.index ? 1 : 0,
  );
  late List<double> fromX = List<double>.filled(widget.children.length, 0);
  late List<double> toX = List<double>.filled(widget.children.length, 0);

  double opacityFor(int index) {
    final entering = index == widget.index;
    final fraction =
        (controller.value *
                FormaMotion.tabScreen.inMilliseconds /
                (entering
                    ? FormaMotion.tabScreen.inMilliseconds
                    : FormaMotion.outgoing.inMilliseconds))
            .clamp(0.0, 1.0);
    return fromOpacity[index] +
        ((entering ? 1 : 0) - fromOpacity[index]) *
            Curves.easeOutCubic.transform(fraction);
  }

  double xFor(int index) {
    final eased = FormaMotion.depthCurve.transform(
      controller.value.clamp(0.0, 1.0),
    );
    return fromX[index] + (toX[index] - fromX[index]) * eased;
  }

  @override
  void didUpdateWidget(FormaBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      // Evaluate the interrupted transition using its previous destination.
      final t = controller.value.clamp(0.0, 1.0);
      final scaleEased = FormaMotion.depthCurve.transform(t);
      final currentOpacity = List.generate(widget.children.length, (i) {
        final entering = i == oldWidget.index;
        final fraction =
            (t *
                    FormaMotion.tabScreen.inMilliseconds /
                    (entering
                        ? FormaMotion.tabScreen.inMilliseconds
                        : FormaMotion.outgoing.inMilliseconds))
                .clamp(0.0, 1.0);
        return fromOpacity[i] +
            ((entering ? 1 : 0) - fromOpacity[i]) *
                Curves.easeOutCubic.transform(fraction);
      });
      final currentX = List.generate(
        widget.children.length,
        (i) => fromX[i] + (toX[i] - fromX[i]) * scaleEased,
      );
      final dir = widget.index > oldWidget.index ? 1.0 : -1.0;
      fromOpacity = currentOpacity;
      fromX = List.generate(widget.children.length, (i) {
        if (i == widget.index) {
          return currentOpacity[i] > 0.05 ? currentX[i] : _enterOffsetX * dir;
        }
        return currentX[i];
      });
      toX = List.generate(widget.children.length, (i) {
        if (i == widget.index) return 0.0;
        return currentOpacity[i] > 0.01 ? -_exitOffsetX * dir : 0.0;
      });
      if (MediaQuery.disableAnimationsOf(context)) {
        fromX = List<double>.filled(widget.children.length, 0);
        toX = List<double>.filled(widget.children.length, 0);
        controller.value = 1;
      } else {
        controller.forward(from: 0);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      fromX = List<double>.filled(widget.children.length, 0);
      toX = List<double>.filled(widget.children.length, 0);
      controller.value = 1;
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final order = [
        for (var i = 0; i < widget.children.length; i++)
          if (i != widget.index) i,
        widget.index,
      ];
      return ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: order.map((index) {
            final opacity = opacityFor(index).clamp(0.0, 1.0);
            final current = index == widget.index;
            return KeyedSubtree(
              key: ValueKey(index),
              child: Offstage(
                offstage: !current && opacity <= .001,
                child: IgnorePointer(
                  ignoring: !current,
                  child: ExcludeSemantics(
                    excluding: !current,
                    child: TickerMode(
                      enabled: current || opacity > .001,
                      child: FormaEntryScope(
                        epoch: epochs[index],
                        child: Opacity(
                          opacity: opacity,
                          child: Transform.translate(
                            offset: Offset(xFor(index), 0),
                            child: widget.children[index],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
    },
  );
}
