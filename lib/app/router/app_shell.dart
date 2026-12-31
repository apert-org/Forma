import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/icons.dart';
import '../../design_system/interaction.dart';
import '../../design_system/page_motion.dart';
import '../../design_system/tokens.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});
  final StatefulNavigationShell navigationShell;
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: navigationShell.currentIndex == 0,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && navigationShell.currentIndex != 0) {
        navigationShell.goBranch(0);
      }
    },
    child: Scaffold(
      resizeToAvoidBottomInset: true,
      body: FormaPageMotion(
        animation: const AlwaysStoppedAnimation(1),
        secondaryAnimation:
            ModalRoute.of(context)?.secondaryAnimation ??
            const AlwaysStoppedAnimation(0),
        child: Stack(
          children: [
            Positioned.fill(child: navigationShell),
            if (MediaQuery.viewInsetsOf(context).bottom == 0)
              Positioned(
                left: 16,
                right: 16,
                bottom: 16 + MediaQuery.paddingOf(context).bottom,
                child: FormaDock(
                  selectedIndex: navigationShell.currentIndex,
                  onSelected: (index) {
                    FocusManager.instance.primaryFocus?.unfocus();
                    if (index != navigationShell.currentIndex) {
                      HapticFeedback.selectionClick();
                      navigationShell.goBranch(index);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class FormaDock extends StatelessWidget {
  const FormaDock({
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  static const labels = ['Today', 'Workouts', 'Nutrition', 'Progress'];
  static const symbols = [
    FormaSymbol.home,
    FormaSymbol.workouts,
    FormaSymbol.nutrition,
    FormaSymbol.progress,
  ];

  static final Map<
    (double, TextScaler, TextStyle?, TextDirection),
    ({int columns, double height})
  >
  _layoutCache = {};

  static ({int columns, double height}) _metricsFor(
    BuildContext context,
    double width,
  ) {
    final style = Theme.of(context).textTheme.labelSmall
        ?.copyWith(letterSpacing: 0);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final key = (width, scaler, style, direction);
    final cached = _layoutCache[key];
    if (cached != null) return cached;

    var widest = 0.0;
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textScaler: scaler,
        textDirection: direction,
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }
    final columns = widest <= (width - 16) / 4 - 8
        ? 4
        : widest <= (width - 16) / 2 - 8
        ? 2
        : 1;
    var cellHeight = 52.0;
    for (final label in labels) {
      final painter =
          TextPainter(
            text: TextSpan(text: label, style: style),
            textScaler: scaler,
            textDirection: direction,
          )..layout(
            maxWidth: math.max(
              1,
              (width - 16) / columns - (columns == 1 ? 42 : 8),
            ),
          );
      cellHeight = math.max(
        cellHeight,
        columns == 1
            ? math.max(22, painter.height) + 8
            : painter.height + 22 + 4 + 8,
      );
      painter.dispose();
    }
    final metrics = (columns: columns, height: cellHeight * (4 / columns) + 16);
    if (_layoutCache.length >= 64) _layoutCache.clear();
    _layoutCache[key] = metrics;
    return metrics;
  }

  static int columnsFor(BuildContext context, double width) =>
      _metricsFor(context, width).columns;

  static double heightFor(BuildContext context, double width) =>
      _metricsFor(context, width).height;

  static double clearanceFor(BuildContext context, double screenWidth) =>
      MediaQuery.viewInsetsOf(context).bottom > 0
      ? 24
      : math.max(
          96,
          heightFor(context, screenWidth - 32) +
              48 +
              MediaQuery.paddingOf(context).bottom,
        );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final p = FormaPalette.of(context);
      final metrics = _metricsFor(context, constraints.maxWidth);
      final height = metrics.height;
      final columns = metrics.columns;
      final radius = columns == 4 ? 999.0 : FormaTokens.islandRadius;
      return SizedBox(
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: p.floatingShadow,
          ),
          child: RepaintBoundary(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: BackdropFilter(
                filter: ui.ImageFilter.compose(
                  outer: const ColorFilter.matrix([
                    1.1574,
                    -.143,
                    -.0144,
                    0,
                    0,
                    -.0426,
                    1.057,
                    -.0144,
                    0,
                    0,
                    -.0426,
                    -.143,
                    1.1856,
                    0,
                    0,
                    0,
                    0,
                    0,
                    1,
                    0,
                  ]),
                  inner: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: p.glass,
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(color: p.overlayHairline, width: 0.75),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: _DockGrid(
                      selectedIndex: selectedIndex,
                      columns: columns,
                      onSelected: onSelected,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _DockGrid extends StatefulWidget {
  const _DockGrid({
    required this.selectedIndex,
    required this.columns,
    required this.onSelected,
  });

  final int selectedIndex, columns;
  int get rows => FormaDock.labels.length ~/ columns;
  final ValueChanged<int> onSelected;

  @override
  State<_DockGrid> createState() => _DockGridState();
}

class _DockGridState extends State<_DockGrid> {
  final _capsule = GlobalKey();
  int? _pointer;
  Offset? _grabOffset;
  Offset? _dragPosition;

  RenderBox? get _grid {
    if (!mounted) return null;
    final object = context.findRenderObject();
    return object is RenderBox && object.attached && object.hasSize
        ? object
        : null;
  }

  @override
  void didUpdateWidget(_DockGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex ||
        widget.columns != oldWidget.columns) {
      _pointer = null;
      _clearDrag();
    }
  }

  @override
  void dispose() {
    _pointer = null;
    _clearDrag();
    super.dispose();
  }

  void _startDrag(LongPressStartDetails details) {
    final grid = _grid;
    final capsuleObj = _capsule.currentContext?.findRenderObject();
    if (_pointer == null ||
        grid == null ||
        capsuleObj is! RenderBox ||
        !capsuleObj.attached ||
        !capsuleObj.hasSize) {
      return;
    }
    final origin = grid.globalToLocal(capsuleObj.localToGlobal(Offset.zero));
    final touch = grid.globalToLocal(details.globalPosition);
    if (!(origin & capsuleObj.size).contains(touch)) return;
    setState(() {
      _grabOffset = touch - origin;
      _dragPosition = origin;
    });
  }

  void _moveDrag(LongPressMoveUpdateDetails details) {
    final grabOffset = _grabOffset;
    final grid = _grid;
    if (grabOffset == null || grid == null) return;
    final touch = grid.globalToLocal(details.globalPosition);
    final size = grid.size;
    final cell = _cellSize(size);
    final origin = touch - grabOffset;
    final maxDx = math.max(0.0, size.width - cell.width);
    final maxDy = math.max(0.0, size.height - cell.height);
    setState(() {
      _dragPosition = Offset(
        origin.dx.clamp(0.0, maxDx),
        origin.dy.clamp(0.0, maxDy),
      );
    });
  }

  void _endDrag(LongPressEndDetails details) {
    if (_grabOffset == null) return;
    final grid = _grid;
    final destination = grid == null
        ? null
        : _indexAt(grid.globalToLocal(details.globalPosition), grid.size);
    if (mounted) setState(_clearDrag);
    if (destination != null && destination != widget.selectedIndex) {
      widget.onSelected(destination);
    }
  }

  void _cancelDrag() {
    _pointer = null;
    if (!mounted) {
      _clearDrag();
      return;
    }
    if (_dragPosition != null || _grabOffset != null) {
      setState(_clearDrag);
    }
  }

  void _clearDrag() {
    _grabOffset = null;
    _dragPosition = null;
  }

  Size _cellSize(Size size) =>
      Size(size.width / widget.columns, size.height / widget.rows);

  int? _indexAt(Offset touch, Size size) {
    if (!(Offset.zero & size).contains(touch)) return null;
    final cell = _cellSize(size);
    if (cell.width <= 0 || cell.height <= 0) return null;
    final col = (touch.dx / cell.width).floor().clamp(0, widget.columns - 1);
    final row = (touch.dy / cell.height).floor().clamp(0, widget.rows - 1);
    final index = row * widget.columns + col;
    if (index < 0 || index >= FormaDock.labels.length) return null;
    return index;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final cell = _cellSize(constraints.biggest);
      final dragging = _dragPosition != null;
      final duration = dragging
          ? Duration.zero
          : FormaMotion.duration(context, FormaMotion.tab);
      final selection =
          _dragPosition ??
          Offset(
            cell.width * (widget.selectedIndex % widget.columns),
            cell.height * (widget.selectedIndex ~/ widget.columns),
          );
      final highlighted = dragging
          ? _indexAt(cell.center(selection), constraints.biggest)
          : widget.selectedIndex;
      return Stack(
        fit: StackFit.expand,
        children: [
          AnimatedPositioned(
            key: const ValueKey('dock-selection'),
            duration: duration,
            curve: FormaMotion.curve,
            left: selection.dx,
            top: selection.dy,
            width: cell.width,
            height: cell.height,
            child: DecoratedBox(
              key: _capsule,
              decoration: BoxDecoration(
                color: FormaTokens.accent,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          Column(
            children: List.generate(
              widget.rows,
              (row) => Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: List.generate(widget.columns, (column) {
                    final index = row * widget.columns + column;
                    final selected = index == widget.selectedIndex;
                    return Expanded(
                      child: Listener(
                        onPointerDown: selected
                            ? (event) => _pointer ??= event.pointer
                            : null,
                        onPointerUp: (event) {
                          if (_pointer == event.pointer) _pointer = null;
                        },
                        onPointerCancel: (event) {
                          if (_pointer != event.pointer) return;
                          _cancelDrag();
                        },
                        child: GestureDetector(
                          excludeFromSemantics: true,
                          onLongPressStart: selected ? _startDrag : null,
                          onLongPressMoveUpdate: selected ? _moveDrag : null,
                          onLongPressEnd: selected ? _endDrag : null,
                          onLongPressCancel: selected ? _cancelDrag : null,
                          child: _DockTab(
                            index: index,
                            selected: selected,
                            highlighted: index == highlighted,
                            horizontal: widget.columns == 1,
                            duration: duration,
                            onTap: () {
                              if (_dragPosition == null) {
                                widget.onSelected(index);
                              }
                            },
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _DockTab extends StatelessWidget {
  const _DockTab({
    required this.index,
    required this.selected,
    required this.highlighted,
    required this.horizontal,
    required this.duration,
    required this.onTap,
  });

  final int index;
  final bool selected, highlighted, horizontal;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = FormaDock.labels[index];
    final symbol = FormaDock.symbols[index];
    final secondary = FormaPalette.of(context).secondary;
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        triggerMode: selected ? TooltipTriggerMode.manual : null,
        child: FormaPress(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Flex(
                  direction: horizontal ? Axis.horizontal : Axis.vertical,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                        begin: highlighted ? 1 : 0,
                        end: highlighted ? 1 : 0,
                      ),
                      duration: duration,
                      curve: FormaMotion.curve,
                      builder: (context, value, _) {
                        final color = Color.lerp(
                          secondary,
                          FormaTokens.onAccent,
                          value,
                        )!;
                        return SizedBox.square(
                          dimension: 22,
                          child: Stack(
                            children: [
                              Opacity(
                                opacity: 1 - value,
                                child: FormaIcon(symbol, color: color),
                              ),
                              Opacity(
                                opacity: value,
                                child: FormaIcon(
                                  symbol,
                                  filled: true,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    horizontal
                        ? const SizedBox(width: 12)
                        : const SizedBox(height: 4),
                    Flexible(
                      child: AnimatedDefaultTextStyle(
                        duration: duration,
                        curve: FormaMotion.curve,
                        style: Theme.of(context).textTheme.labelSmall!.copyWith(
                          letterSpacing: 0,
                          color: highlighted ? FormaTokens.onAccent : secondary,
                        ),
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          textHeightBehavior: FormaText.height,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
