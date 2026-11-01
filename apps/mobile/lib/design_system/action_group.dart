import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tokens.dart';

/// Full-width peers; measure labels at the actual scaler before choosing a row.
class FormaActionGroup extends StatelessWidget {
  const FormaActionGroup({
    required this.children,
    this.labels = const [],
    this.minimumWidth = 128,
    this.scaleMinimum = true,
    super.key,
  });
  final List<Widget> children;
  final List<String> labels;
  final double minimumWidth;
  final bool scaleMinimum;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final style = Theme.of(context).textTheme.labelLarge!;
      var minWidth =
          minimumWidth *
          (scaleMinimum ? MediaQuery.textScalerOf(context).scale(1) : 1);
      for (final label in labels) {
        final painter = TextPainter(
          text: TextSpan(text: label, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        minWidth = math.max(minWidth, painter.width + 64);
        painter.dispose();
      }
      final fits =
          size.hasBoundedWidth &&
          children.isNotEmpty &&
          (size.maxWidth - FormaTokens.tileGap * (children.length - 1)) /
                  children.length >=
              minWidth;
      return fits
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) const SizedBox(width: FormaTokens.tileGap),
                    Expanded(child: children[i]),
                  ],
                ],
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const SizedBox(height: FormaTokens.tileGap),
                  children[i],
                ],
              ],
            );
    },
  );
}
