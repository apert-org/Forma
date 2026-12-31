import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dialogs.dart';
import 'icons.dart';
import 'interaction.dart';
import 'tokens.dart';

class _PickerFieldShell extends StatelessWidget {
  const _PickerFieldShell({
    required this.label,
    required this.value,
    required this.trailing,
    this.leading,
    this.expanded,
    this.mutedValue = false,
    this.focused = false,
    this.tabularFigures = false,
    this.onTap,
  });

  final String label;
  final String value;
  final Widget trailing;
  final Widget? leading;
  final bool? expanded;
  final bool mutedValue;
  final bool focused;
  final bool tabularFigures;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      expanded: expanded,
      enabled: onTap != null,
      label: label,
      value: value,
      excludeSemantics: true,
      onTap: onTap,
      child: FormaPress(
        enabled: onTap != null,
        child: Material(
          color: p.inset,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
            side: BorderSide(
              color: focused
                  ? FormaTokens.accent.withValues(alpha: 0.55)
                  : p.hairline,
              width: focused ? 1.5 : 0.5,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 12)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: t.bodySmall),
                        const SizedBox(height: 4),
                        Text(
                          value,
                          style: t.titleSmall?.copyWith(
                            color: mutedValue || onTap == null
                                ? p.secondary
                                : p.text,
                            fontFeatures: tabularFigures
                                ? FormaText.figures
                                : null,
                          ),
                          textHeightBehavior: FormaText.height,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A value picker anchored to the complete field that opens in a modal sheet
/// without shifting underlying layout.
class FormaSelect<T> extends StatefulWidget {
  const FormaSelect({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    super.key,
  });

  final String label;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T>? onChanged;

  @override
  State<FormaSelect<T>> createState() => _FormaSelectState<T>();
}

class _FormaSelectState<T> extends State<FormaSelect<T>> {
  bool open = false;

  Future<void> show() async {
    if (open || widget.onChanged == null) return;
    setState(() => open = true);
    try {
      FocusManager.instance.primaryFocus?.unfocus();
      final selected = await showFormaSheet<T>(
        context: context,
        bodyKey: const ValueKey('forma-select-menu'),
        title: widget.label,
        child: Builder(
          builder: (sheetCtx) {
            final p = FormaPalette.of(sheetCtx);
            final text = Theme.of(sheetCtx).textTheme;
            final entries = widget.items.entries.toList();
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < entries.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  () {
                    final isSelected = entries[i].key == widget.value;
                    return FormaPress(
                      child: Semantics(
                        selected: isSelected,
                        inMutuallyExclusiveGroup: true,
                        child: Material(
                          color: isSelected ? p.tint : p.inset,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              FormaTokens.fieldRadius,
                            ),
                            side: BorderSide(
                              color: isSelected
                                  ? p.accentText.withValues(alpha: 0.65)
                                  : p.hairline,
                              width: isSelected ? 0.75 : 0.5,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              FormaTokens.fieldRadius,
                            ),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.of(sheetCtx).pop(entries[i].key);
                            },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 52),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 14,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        entries[i].value,
                                        textHeightBehavior: FormaText.height,
                                        style: text.titleSmall?.copyWith(
                                          color: isSelected
                                              ? p.accentText
                                              : p.text,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    if (isSelected) ...[
                                      const SizedBox(width: 12),
                                      FormaIcon(
                                        FormaSymbol.check,
                                        size: 18,
                                        color: p.accentText,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }(),
                ],
              ],
            );
          },
        ),
      );
      if (!mounted) return;
      if (selected != null && widget.onChanged != null) {
        widget.onChanged!(selected);
      }
    } finally {
      if (mounted) {
        setState(() => open = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return _PickerFieldShell(
      label: widget.label,
      value: widget.items[widget.value] ?? '—',
      expanded: open,
      focused: open,
      onTap: widget.onChanged == null ? null : show,
      trailing: RotatedBox(
        quarterTurns: open ? 3 : 1,
        child: FormaIcon(
          FormaSymbol.next,
          color: open ? p.accentText : p.secondary,
        ),
      ),
    );
  }
}

/// Interactive picker field sharing exact geometry and tokens with [FormaSelect].
class FormaPickerField extends StatelessWidget {
  const FormaPickerField({
    required this.label,
    required this.value,
    this.isPlaceholder = false,
    this.leading,
    this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final bool isPlaceholder;
  final Widget? leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return _PickerFieldShell(
      label: label,
      value: value,
      leading: leading,
      mutedValue: isPlaceholder,
      tabularFigures: true,
      onTap: onTap,
      trailing: FormaIcon(FormaSymbol.next, size: 18, color: p.secondary),
    );
  }
}
