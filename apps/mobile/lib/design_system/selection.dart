import 'package:flutter/material.dart';

import 'components.dart' show FormaButton, FormaCard;
import 'formatters.dart';
import 'icons.dart';
import 'interaction.dart';
import 'tokens.dart';

class FormaDisclosure extends StatefulWidget {
  const FormaDisclosure({
    required this.title,
    required this.children,
    super.key,
  });
  final String title;
  final List<Widget> children;
  @override
  State<FormaDisclosure> createState() => _FormaDisclosureState();
}

class _FormaDisclosureState extends State<FormaDisclosure> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        expanded: expanded,
        child: FormaButton(
          label: widget.title,
          leading: RotatedBox(
            quarterTurns: expanded ? 1 : 0,
            child: const FormaIcon(FormaSymbol.next),
          ),
          secondary: true,
          onPressed: () => setState(() => expanded = !expanded),
        ),
      ),
      if (expanded) ...[
        const SizedBox(height: 12),
        ...widget.children,
        const SizedBox(height: 16),
      ],
    ],
  );
}

class FormaFilterChip extends StatelessWidget {
  const FormaFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
  });
  final Widget label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return FormaPress(
      child: FilterChip(
        label: label,
        selected: selected,
        onSelected: onSelected,
        showCheckmark: false,
        materialTapTargetSize: MaterialTapTargetSize.padded,
        backgroundColor: p.inset,
        selectedColor: p.tint,
        surfaceTintColor: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
        labelStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: selected ? p.accentText : p.text,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
        side: BorderSide(
          color: selected ? p.accentText : p.overlayHairline,
          width: 0.75,
        ),
        shape: const StadiumBorder(),
      ),
    );
  }
}

/// Unified choice/preset pill matching [FormaFilterChip] across forms and sheets.
class FormaChoiceChip extends StatelessWidget {
  const FormaChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.multiline = false,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool multiline;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    final radius = multiline ? FormaTokens.fieldRadius : FormaTokens.chipRadius;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: FormaPress(
        enabled: onTap != null,
        child: Material(
          color: selected ? p.tint : p.inset,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: BorderSide(
              color: selected ? p.accentText : p.overlayHairline,
              width: 0.75,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(radius),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: multiline ? 7 : 8,
                ),
                child: Center(
                  widthFactor: 1.0,
                  heightFactor: 1.0,
                  child: Text(
                    label,
                    maxLines: multiline ? 2 : 1,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(
                      color: selected ? p.accentText : p.text,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      fontFeatures: FormaText.figures,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FormaOptionCard extends StatelessWidget {
  const FormaOptionCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.leading,
    super.key,
  });
  final String title, subtitle;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;
  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: true,
      child: FormaCard(
        wash: selected,
        borderColor: selected
            ? FormaTokens.accent.withValues(alpha: 0.45)
            : null,
        onTap: onTap,
        child: Row(
          children: [
            if (leading != null) ...[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: selected ? p.tint : p.inset,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? FormaTokens.accent.withValues(alpha: 0.35)
                        : p.hairline,
                    width: 0.75,
                  ),
                ),
                alignment: Alignment.center,
                child: IconTheme(
                  data: IconThemeData(
                    color: selected ? p.accentText : p.secondary,
                    size: 18,
                  ),
                  child: leading!,
                ),
              ),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 6),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 16),
            ExcludeSemantics(
              child: Container(
                width: 20,
                height: 20,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? p.accentText : p.secondary,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.accentText,
                        ),
                      )
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
