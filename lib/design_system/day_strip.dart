import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/time/clock.dart';
import 'icons.dart';
import 'interaction.dart';
import 'tokens.dart';

/// Single day cell in the Forma calendar strip, using the shared day-field geometry.
class FormaDayCell extends StatelessWidget {
  const FormaDayCell({
    required this.date,
    required this.isSelected,
    required this.onTap,
    this.isToday = false,
    this.hasIndicator = false,
    this.tooltip,
    super.key,
  });

  final DateTime date;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isToday;
  final bool hasIndicator;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final weekdayName = formaShortWeekdays[date.weekday - 1];

    Widget content = Semantics(
      excludeSemantics: true,
      onTap: onTap,
      selected: isSelected,
      button: true,
      label:
          '${MaterialLocalizations.of(context).formatFullDate(date)}${isToday ? ', today' : ''}${hasIndicator ? ', has entries' : ''}',
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? FormaTokens.accent : palette.surface,
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          border: isSelected
              ? null
              : Border.all(color: palette.hairline, width: 0.5),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    weekdayName,
                    textHeightBehavior: FormaText.height,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? FormaTokens.onAccent
                          : palette.secondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${date.day}',
                    textHeightBehavior: FormaText.height,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? FormaTokens.onAccent
                          : isToday
                          ? palette.accentText
                          : palette.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: hasIndicator
                          ? (isSelected
                                ? FormaTokens.onAccent
                                : FormaTokens.accent)
                          : Colors.transparent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      content = Tooltip(message: tooltip!, child: content);
    }

    return FormaPress(child: content);
  }
}

/// A continuous horizontal calendar strip displaying 7 days at a time.
/// Selecting a day centers it smoothly.
class FormaDayStrip extends StatefulWidget {
  const FormaDayStrip({
    required this.selected,
    required this.dayBuilder,
    this.enabled = true,
    this.onToday,
    this.today,
    this.stripKey,
    super.key,
  });

  final DateTime selected;
  final DateTime? today;
  final VoidCallback? onToday;
  final bool enabled;
  final Key? stripKey;
  final Widget Function(DateTime) dayBuilder;

  @override
  State<FormaDayStrip> createState() => _FormaDayStripState();
}

class _FormaDayStripState extends State<FormaDayStrip> {
  static const middle = 50000;
  late final DateTime anchor = DateTime.utc(
    widget.selected.year,
    widget.selected.month,
    widget.selected.day,
  );
  late final ScrollController _controller;
  double _extent = 50;
  bool _hasPositioned = false;
  bool _todayOutside = false;
  double? _pendingExtentRecenter;

  DateTime get _today => widget.today ?? DateTime.now();

  int _index(DateTime date) =>
      middle +
      DateTime.utc(date.year, date.month, date.day).difference(anchor).inDays;

  @override
  void initState() {
    super.initState();
    // Nested inside saved vertical scrollables; never restore its horizontal
    // offset from a parent PageStorage bucket.
    _controller = ScrollController(keepScrollOffset: false)
      ..addListener(_updateTodayVisibility);
  }

  void _updateTodayVisibility() {
    if (!mounted || !_controller.hasClients) return;
    final start = _index(_today) * _extent;
    final outside =
        start < _controller.offset ||
        start + _extent >
            _controller.offset + _controller.position.viewportDimension;
    if (outside != _todayOutside) setState(() => _todayOutside = outside);
  }

  @override
  void didUpdateWidget(covariant FormaDayStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _recenter());
    } else if (oldWidget.today != widget.today) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _updateTodayVisibility(),
      );
    }
  }

  void _recenter({bool immediate = false}) {
    if (!mounted || !_controller.hasClients) return;
    final offset = ((_index(widget.selected) - 3) * _extent).clamp(
      0.0,
      _controller.position.maxScrollExtent,
    );
    if (immediate || MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpTo(offset);
      _updateTodayVisibility();
    } else {
      _controller.animateTo(
        offset,
        duration: FormaMotion.tab,
        curve: FormaMotion.curve,
      );
    }
  }

  double _computeExtent(BuildContext context, double maxWidth) {
    var textWidth = 0.0;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    for (final sample in [
      (text: '31', size: 15.0),
      (text: 'Wed', size: 11.0),
    ]) {
      final painter = TextPainter(
        text: TextSpan(
          text: sample.text,
          style: TextStyle(
            fontFamily: 'Onest',
            fontSize: sample.size,
            fontWeight: FontWeight.w700,
          ),
        ),
        textScaler: scaler,
        textDirection: direction,
      )..layout();
      textWidth = math.max(textWidth, painter.width);
      painter.dispose();
    }
    return math.max(
      textWidth + 8 + 6,
      ((maxWidth - 36) / 7).clamp(44.0, 1000.0).floorToDouble() + 6,
    );
  }

  void _syncLayoutExtent(double nextExtent) {
    if (!_hasPositioned) {
      _hasPositioned = true;
      _extent = nextExtent;
      _pendingExtentRecenter = nextExtent;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _pendingExtentRecenter = null;
        _recenter(immediate: true);
      });
    } else if (_extent != nextExtent) {
      _extent = nextExtent;
      if (_pendingExtentRecenter != nextExtent) {
        _pendingExtentRecenter = nextExtent;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _pendingExtentRecenter = null;
          _recenter(immediate: true);
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_updateTodayVisibility);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final nextExtent = _computeExtent(context, size.maxWidth);
      _syncLayoutExtent(nextExtent);
      final scaler = MediaQuery.textScalerOf(context);
      return Stack(
        alignment: Alignment.centerRight,
        children: [
          SizedBox(
            height: (scaler.scale(11) * 1.3 + scaler.scale(15) * 1.3 + 36)
                .clamp(68.0, double.infinity),
            child: ListView.builder(
              key: widget.stripKey ?? const ValueKey('day-strip'),
              controller: _controller,
              scrollDirection: Axis.horizontal,
              physics: widget.enabled
                  ? null
                  : const NeverScrollableScrollPhysics(),
              itemExtent: nextExtent,
              itemCount: middle * 2 + 1,
              itemBuilder: (context, i) {
                final utc = anchor.add(Duration(days: i - middle));
                final date = DateTime(utc.year, utc.month, utc.day);
                final dateStr = diaryDate(date);
                return Padding(
                  key: ValueKey('day-cell-$dateStr'),
                  padding: const EdgeInsets.only(right: 6),
                  child: widget.dayBuilder(date),
                );
              },
            ),
          ),
          if (widget.onToday != null)
            Positioned(
              right: 0,
              child: AnimatedSwitcher(
                duration: FormaMotion.duration(context, FormaMotion.press),
                switchInCurve: FormaMotion.curve,
                switchOutCurve: FormaMotion.curve,
                child: !_todayOutside
                    ? const SizedBox.shrink()
                    : Material(
                        key: const ValueKey('calendar-return'),
                        color: FormaPalette.of(context).surface,
                        shape: const StadiumBorder(),
                        elevation: 0,
                        child: IconButton(
                          tooltip: 'Back to today',
                          onPressed: widget.enabled
                              ? () {
                                  widget.onToday!();
                                  WidgetsBinding.instance.addPostFrameCallback(
                                    (_) => _recenter(),
                                  );
                                }
                              : null,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          icon: FormaIcon(
                            _index(_today) * nextExtent <
                                    (_controller.hasClients
                                        ? _controller.offset
                                        : 0)
                                ? FormaSymbol.previous
                                : FormaSymbol.next,
                            color: FormaPalette.of(context).secondary,
                            size: 20,
                          ),
                        ),
                      ),
              ),
            ),
        ],
      );
    },
  );
}

/// Shared geometry for single and multiple weekday selection.
class FormaWeekdayPicker extends StatelessWidget {
  const FormaWeekdayPicker({
    required this.selected,
    required this.onSelected,
    this.marked = const {},
    super.key,
  });
  final Set<int> selected;
  final Set<int> marked;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final palette = FormaPalette.of(context);
      const labels = formaShortWeekdays;
      const names = formaWeekdays;
      const gap = 6.0;
      final style = Theme.of(context).textTheme.labelLarge!
          .copyWith(fontSize: 14);
      final painter = TextPainter(
        text: TextSpan(text: 'Wed', style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final minimumWidth = (painter.width + 16).clamp(44.0, double.infinity);
      painter.dispose();
      final width = constraints.maxWidth.isFinite
          ? ((constraints.maxWidth - gap * 6) / 7).clamp(
              minimumWidth,
              double.infinity,
            )
          : minimumWidth;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var day = 1; day <= 7; day++) ...[
              if (day > 1) const SizedBox(width: gap),
              Semantics(
                button: true,
                selected: selected.contains(day),
                label:
                    '${names[day - 1]}${marked.contains(day) ? ', workout' : ''}',
                excludeSemantics: true,
                onTap: () => onSelected(day),
                child: SizedBox(
                  width: width,
                  height:
                      MediaQuery.textScalerOf(context).scale(14) * 1.35 + 32,
                  child: Material(
                    color: selected.contains(day)
                        ? FormaTokens.accent
                        : palette.inset,
                    borderRadius: BorderRadius.circular(
                      FormaTokens.fieldRadius,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onSelected(day),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            labels[day - 1],
                            style: Theme.of(context).textTheme.labelLarge!
                                .copyWith(
                                  fontSize: 14,
                                  color: selected.contains(day)
                                      ? FormaTokens.onAccent
                                      : palette.text,
                                ),
                          ),
                          if (marked.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: marked.contains(day)
                                    ? (selected.contains(day)
                                          ? FormaTokens.onAccent
                                          : FormaTokens.accent)
                                    : Colors.transparent,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}
