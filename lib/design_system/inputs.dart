import 'package:flutter/material.dart';

import 'interaction.dart';
import 'tokens.dart';

class FormaSwitch extends StatelessWidget {
  const FormaSwitch({
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final duration = FormaMotion.duration(
      context,
      const Duration(milliseconds: 300),
    );

    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      label: semanticLabel,
      child: FormaPress(
        enabled: onChanged != null,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onChanged == null ? null : () => onChanged!(!value),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: AnimatedContainer(
              duration: duration,
              curve: FormaMotion.curve,
              width: 52,
              height: 32,
              decoration: BoxDecoration(
                color: value ? FormaTokens.accent : palette.inset,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  AnimatedPositioned(
                    duration: duration,
                    curve: FormaMotion.curve,
                    left: value ? 24 : 4,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: value ? FormaTokens.onAccent : palette.secondary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FormaField extends StatelessWidget {
  const FormaField({
    required this.label,
    this.hint,
    this.controller,
    this.error,
    this.enabled = true,
    this.keyboardType,
    this.onChanged,
    this.minLines,
    this.maxLines = 1,
    this.prefixIcon,
    this.suffixIcon,
    super.key,
  });

  final int? minLines;
  final int maxLines;
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final String? error;
  final bool enabled;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final Widget? prefixIcon;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    minLines: minLines,
    maxLines: maxLines,
    enabled: enabled,
    keyboardType: keyboardType,
    onChanged: onChanged,
    style: Theme.of(context).textTheme.titleSmall,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: error,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
    ),
  );
}
