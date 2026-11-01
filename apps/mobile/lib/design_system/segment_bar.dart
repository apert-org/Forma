import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';
import 'formatters.dart';
import 'interaction.dart';

/// Equal choices; large text uses balanced rows instead of breaking words.
class FormaSegmentBar<T> extends StatelessWidget {
  const FormaSegmentBar({
    required this.items,
    required this.selected,
    required this.onSelected,
    this.height = 52,
    super.key,
  });

  final Map<T, String> items;
  final T selected;
  final ValueChanged<T> onSelected;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final style = Theme.of(context).textTheme.bodySmall!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = math.max(0.0, constraints.maxWidth - 8);
        final entries = items.entries.toList();
        var minimumWidth = FormaTokens.minTouch;
        for (final entry in entries) {
          final painter = TextPainter(
            text: TextSpan(
              text: entry.value,
              style: style.copyWith(fontWeight: FontWeight.w600),
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          minimumWidth = math.max(minimumWidth, painter.width + 16);
          painter.dispose();
        }
        var columns = math.max(1, entries.length);
        while (columns > 1 &&
            (availableWidth / columns < minimumWidth ||
                entries.length % columns != 0)) {
          columns--;
        }
        final multiline = columns < entries.length;
        return Container(
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: palette.inset,
            borderRadius: BorderRadius.circular(
              multiline ? FormaTokens.fieldRadius + 4 : 999,
            ),
            border: Border.all(color: palette.hairline, width: 0.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var start = 0; start < entries.length; start += columns) ...[
                if (start > 0) const SizedBox(height: 4),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final entry in entries.skip(start).take(columns))
                        Expanded(
                          child: MergeSemantics(
                            child: Semantics(
                              selected: entry.key == selected,
                              inMutuallyExclusiveGroup: true,
                              child: FormaPress(
                                child: TextButton(
                                  onPressed: () {
                                    if (entry.key != selected) {
                                      HapticFeedback.selectionClick();
                                    }
                                    onSelected(entry.key);
                                  },
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(44, 44),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 10,
                                    ),
                                    backgroundColor: entry.key == selected
                                        ? palette.segmentActive
                                        : Colors.transparent,
                                    foregroundColor: entry.key == selected
                                        ? palette.text
                                        : palette.secondary,
                                    side: entry.key == selected
                                        ? BorderSide(
                                            color: palette.overlayHairline,
                                            width: 0.75,
                                          )
                                        : BorderSide.none,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        multiline
                                            ? FormaTokens.fieldRadius
                                            : 999,
                                      ),
                                    ),
                                    textStyle: style.copyWith(
                                      fontWeight: entry.key == selected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
                                    animationDuration: FormaMotion.duration(
                                      context,
                                      FormaMotion.press,
                                    ),
                                  ),
                                  child: Text(
                                    entry.value,
                                    textAlign: TextAlign.center,
                                    textHeightBehavior: FormaText.height,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
