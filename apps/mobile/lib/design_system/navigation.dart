import 'package:flutter/material.dart';

import 'formatters.dart';
import 'icons.dart';
import 'interaction.dart';
import 'tokens.dart';

class FormaPageHead extends StatelessWidget {
  const FormaPageHead({
    required this.title,
    this.onBack,
    this.action,
    this.titleKey,
    super.key,
  });
  final String title;
  final Key? titleKey;
  final VoidCallback? onBack;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 20, 12),
    child: Row(
      children: [
        FormaPress(
          child: IconButton(
            tooltip: 'Back',
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            icon: const FormaIcon(FormaSymbol.back),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              key: titleKey,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        ?action,
      ],
    ),
  );
}

class FormaFactRow extends StatelessWidget {
  const FormaFactRow({required this.label, required this.value, super.key});
  final String label, value;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final p = FormaPalette.of(context);
      final name = Text(label, style: Theme.of(context).textTheme.bodySmall);
      final number = Text(
        value,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontFeatures: FormaText.figures, color: p.text),
      );
      return size.maxWidth < 280 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.3
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [name, const SizedBox(height: 4), number],
            )
          : Row(
              children: [
                Expanded(child: name),
                const SizedBox(width: 12),
                Flexible(child: number),
              ],
            );
    },
  );
}

class FormaNavigationRow extends StatelessWidget {
  const FormaNavigationRow({
    required this.title,
    required this.onTap,
    this.icon,
    this.subtitle,
    this.value,
    super.key,
  });
  final String title;
  final String? subtitle, value;
  final Widget? icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return FormaPress(
      enabled: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  if (icon != null) ...[
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.inset,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: IconTheme(
                        data: IconThemeData(color: p.secondary, size: 20),
                        child: icon!,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w500),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        if (value != null)
                          Text(
                            value!,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(fontFeatures: FormaText.figures),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FormaIcon(FormaSymbol.next, color: p.secondary, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FormaSectionHead extends StatelessWidget {
  const FormaSectionHead({
    required this.title,
    required this.action,
    this.titleKey,
    this.actionWidth = 48,
    super.key,
  });
  final String title;
  final Widget action;
  final Key? titleKey;
  final double actionWidth;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final style = Theme.of(context).textTheme.headlineLarge;
      final painter = TextPainter(
        text: TextSpan(text: title, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final fits = painter.width + 12 + actionWidth <= constraints.maxWidth;
      painter.dispose();
      final heading = Semantics(
        header: true,
        child: Text(title, key: titleKey, style: style),
      );
      return fits
          ? Row(
              children: [
                Expanded(child: heading),
                const SizedBox(width: 12),
                action,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heading,
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: action),
              ],
            );
    },
  );
}
