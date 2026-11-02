import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design_system/components.dart';
export '../../../design_system/quantity_control.dart';

/// Seven equal, full-size controls; a narrow viewport scrolls instead of wrapping.
class WorkoutWeekdays extends StatelessWidget {
  const WorkoutWeekdays({
    required this.selected,
    required this.onChanged,
    this.marked = const {},
    super.key,
  });
  final Set<int> selected;
  final Set<int> marked;
  final void Function(int, bool) onChanged;
  @override
  Widget build(BuildContext context) => FormaWeekdayPicker(
    selected: selected,
    marked: marked,
    onSelected: (day) => onChanged(day, !selected.contains(day)),
  );
}

class WorkoutRestField extends StatelessWidget {
  const WorkoutRestField({required this.controller, super.key});
  final TextEditingController controller;

  static const _presets = [
    (label: 'No rest', sec: '0'),
    (label: '60 s', sec: '60'),
    (label: '90 s', sec: '90'),
    (label: '2 min', sec: '120'),
    (label: '3 min', sec: '180'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuantityControl(
          label: 'Rest between sets, s',
          controller: controller,
          step: 15000,
          scale: 1000,
          maximum: 86400000,
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final current = value.text.trim();
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in _presets)
                  FormaChoiceChip(
                    label: preset.label,
                    selected: current == preset.sec,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      controller.text = preset.sec;
                    },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Protect every editor, including Android's system Back, without losing input.
class DraftGuard extends StatefulWidget {
  const DraftGuard({
    required this.dirty,
    required this.child,
    this.busy = false,
    this.onBack,
    super.key,
  });
  final bool dirty;
  final bool busy;
  final VoidCallback? onBack;
  final Widget child;
  @override
  State<DraftGuard> createState() => _DraftGuardState();
}

class _DraftGuardState extends State<DraftGuard> {
  bool discard = false, asking = false;
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: widget.onBack == null && !widget.busy && (discard || !widget.dirty),
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop || widget.busy || asking) return;
      if (widget.onBack != null) {
        widget.onBack!();
        return;
      }
      asking = true;
      final yes = await showFormaSheet<bool>(
        context: context,
        title: 'Discard changes?',
        child: const Text(
          'Unsaved changes will be lost. You can close this dialog to keep editing.',
        ),
        action: FormaButton(
          label: 'Discard changes',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      );
      asking = false;
      if (yes == true && mounted) {
        setState(() => discard = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).pop();
        });
      }
    },
    child: widget.child,
  );
}
