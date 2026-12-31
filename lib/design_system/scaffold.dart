import 'package:flutter/material.dart';

import 'icons.dart';
import 'interaction.dart';
import 'scroll_behavior.dart';
import 'tokens.dart';

/// Shared header row used by [FormaScaffold] and [FormaPageHead].
class FormaHeader extends StatelessWidget {
  const FormaHeader({
    this.title,
    this.titleKey,
    this.onBack,
    this.action,
    this.compact = false,
    this.padding = const EdgeInsets.fromLTRB(12, 8, 20, 4),
    super.key,
  });

  final String? title;
  final Key? titleKey;
  final VoidCallback? onBack;
  final Widget? action;
  final bool compact;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            FormaPress(
              child: IconButton(
                tooltip: 'Back',
                icon: const FormaIcon(FormaSymbol.back),
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              ),
            ),
            const SizedBox(width: 8),
            if (title != null)
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title!,
                    key: titleKey,
                    style: compact
                        ? Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontFeatures: FormaText.figures)
                        : Theme.of(context).textTheme.titleLarge,
                    maxLines: compact ? 2 : null,
                    overflow: compact ? TextOverflow.ellipsis : null,
                  ),
                ),
              ),
            if (action != null) const SizedBox(width: 8),
            ?action,
          ],
        ),
      ),
    );
  }
}

class FormaScaffold extends StatelessWidget {
  const FormaScaffold({
    required this.body,
    this.title,
    this.titleKey,
    this.onBack,
    this.headerAction,
    this.bottomAction,
    this.compact = false,
    super.key,
  });

  final String? title;
  final Key? titleKey;
  final VoidCallback? onBack;
  final Widget? headerAction;
  final Widget body;
  final Widget? bottomAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final hasHeader = title != null || onBack != null || headerAction != null;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        bottom: bottomAction == null,
        child: LayoutBuilder(
          builder: (context, viewport) => Column(
            children: [
              if (hasHeader)
                ColoredBox(
                  color: palette.background,
                  child: FormaHeader(
                    title: title,
                    titleKey: titleKey,
                    onBack: onBack,
                    action: headerAction,
                    compact: compact,
                    padding: const EdgeInsets.fromLTRB(
                      FormaTokens.screenPadding - 8,
                      8,
                      FormaTokens.screenPadding,
                      4,
                    ),
                  ),
                ),
              Expanded(child: body),
              if (bottomAction != null)
                SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(
                    FormaTokens.screenPadding,
                    0,
                    FormaTokens.screenPadding,
                    FormaTokens.screenPadding,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: viewport.maxHeight * .6,
                    ),
                    child: ScrollConfiguration(
                      behavior: const FormaScrollBehavior(fadeEdges: false),
                      child: SingleChildScrollView(
                        child: SizedBox(
                          width: double.infinity,
                          child: bottomAction!,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
