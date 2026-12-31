import 'package:flutter/material.dart';

import 'buttons.dart';
import 'icons.dart';
import 'tokens.dart';

class FormaMenuItem<T> {
  const FormaMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.destructive = false,
  });

  final T value;
  final String label;
  final FormaSymbol? icon;
  final bool destructive;
}

class FormaPopupMenuButton<T> extends StatefulWidget {
  const FormaPopupMenuButton({
    required this.items,
    required this.onSelected,
    this.icon = FormaSymbol.more,
    this.tooltip = 'Actions',
    this.child,
    this.label,
    this.enabled = true,
    super.key,
  });

  final List<FormaMenuItem<T>> items;
  final ValueChanged<T> onSelected;
  final FormaSymbol icon;
  final String tooltip;
  final Widget? child;
  final String? label;
  final bool enabled;

  @override
  State<FormaPopupMenuButton<T>> createState() =>
      _FormaPopupMenuButtonState<T>();
}

class _FormaPopupMenuButtonState<T> extends State<FormaPopupMenuButton<T>> {
  final menuKey = GlobalKey<PopupMenuButtonState<T>>();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      key: menuKey,
      enabled: widget.enabled,
      tooltip: widget.tooltip,
      icon: widget.child == null && widget.label == null
          ? FormaIcon(widget.icon)
          : null,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
        side: BorderSide(
          color: FormaPalette.of(context).overlayHairline,
          width: 0.75,
        ),
      ),
      onSelected: widget.onSelected,
      itemBuilder: (context) {
        final palette = FormaPalette.of(context);
        return [
          for (final item in widget.items)
            PopupMenuItem<T>(
              value: item.value,
              height: 44,
              child: Row(
                children: [
                  if (item.icon != null) ...[
                    FormaIcon(
                      item.icon!,
                      color: item.destructive
                          ? palette.errorText
                          : palette.secondary,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      item.label,
                      textHeightBehavior: FormaText.height,
                      style: TextStyle(
                        color: item.destructive
                            ? palette.errorText
                            : palette.text,
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ];
      },
      child: widget.label == null
          ? widget.child
          : FormaButton(
              label: widget.label!,
              leading: FormaIcon(widget.icon),
              secondary: true,
              onPressed: widget.enabled
                  ? () => menuKey.currentState?.showButtonMenu()
                  : null,
            ),
    );
  }
}
