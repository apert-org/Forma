import 'package:flutter/material.dart';

import '../../../design_system/components.dart';
import '../../../design_system/tokens.dart';

class FormaSectionHeader extends StatelessWidget {
  const FormaSectionHeader({
    required this.title,
    this.color,
    this.padding = const EdgeInsets.only(left: 4, bottom: 8, top: 12),
    super.key,
  });

  final String title;
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    return Padding(
      padding: padding,
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: color ?? palette.secondary),
      ),
    );
  }
}

class FormaSettingRow extends StatelessWidget {
  const FormaSettingRow({
    required this.title,
    this.subtitle,
    this.leading,
    required this.control,
    this.padding = const EdgeInsets.symmetric(vertical: 9),
    this.onTap,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget control;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final description = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: text.bodyLarge?.copyWith(
            fontWeight: FontWeight.w500,
            color: palette.text,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: text.bodySmall?.copyWith(color: palette.secondary),
          ),
        ],
      ],
    );
    final content = Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final titleBlock = leading == null
              ? description
              : Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: palette.inset,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: IconTheme(
                        data: IconThemeData(color: palette.secondary, size: 20),
                        child: leading!,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: description),
                  ],
                );
          if (constraints.maxWidth < 280 ||
              MediaQuery.textScalerOf(context).scale(1) >= 1.5) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                titleBlock,
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerLeft, child: control),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: titleBlock),
              const SizedBox(width: 12),
              control,
            ],
          );
        },
      ),
    );
    return onTap == null
        ? content
        : FormaPress(
            child: Material(
              color: Colors.transparent,
              child: MergeSemantics(
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
                  child: content,
                ),
              ),
            ),
          );
  }
}

class FormaSmallButton extends StatelessWidget {
  const FormaSmallButton({
    required this.label,
    required this.onTap,
    this.isDestructive = false,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) => FormaButton(
    label: label,
    compact: true,
    secondary: true,
    destructive: isDestructive,
    onPressed: onTap,
  );
}
