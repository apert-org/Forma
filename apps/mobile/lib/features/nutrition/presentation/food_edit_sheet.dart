import 'package:flutter/material.dart';

import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/tokens.dart';
import '../domain/nutrition_diary.dart';
import 'food_controls.dart';

class FoodEditSheet extends StatefulWidget {
  const FoodEditSheet({
    required this.entry,
    required this.onSave,
    required this.onDelete,
    super.key,
  });
  final DiaryFoodEntry entry;
  final Future<void> Function(double grams, MealType meal) onSave;
  final Future<void> Function() onDelete;
  static Future<void> show(
    BuildContext context, {
    required DiaryFoodEntry entry,
    required Future<void> Function(double grams, MealType meal) onSave,
    required Future<void> Function() onDelete,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    sheetAnimationStyle: FormaMotion.overlayStyle(context),
    builder: (_) =>
        FoodEditSheet(entry: entry, onSave: onSave, onDelete: onDelete),
  );
  @override
  State<FoodEditSheet> createState() => _FoodEditSheetState();
}

class _FoodEditSheetState extends State<FoodEditSheet> {
  late double grams = widget.entry.grams;
  late MealType meal = widget.entry.meal;
  bool busy = false, valid = true;
  String? error;

  Future<void> act(bool remove) async {
    if (busy || (!valid && !remove)) return;
    if (remove) {
      final yes = await showFormaConfirmDialog(
        context: context,
        title: 'Delete entry?',
        message: 'This entry will be removed from the meal.',
      );
      if (yes != true || !mounted) return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (remove) {
        await widget.onDelete();
      } else {
        await widget.onSave(grams, meal);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              error = 'Could not save changes. Your input is kept — try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final palette = FormaPalette.of(context);
    final ratio = widget.entry.grams > 0 ? grams / widget.entry.grams : 1.0;

    return PopScope(
      canPop: !busy,
      child: FormaSheetBody(
        title: e.name,
        action: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FormaButton(
              label: 'Save changes',
              loading: busy,
              onPressed: valid ? () => act(false) : null,
            ),
            const SizedBox(height: 10),
            FormaButton(
              label: 'Delete entry',
              secondary: true,
              destructive: true,
              leading: FormaIcon(FormaSymbol.trash, color: palette.errorText),
              onPressed: busy ? null : () => act(true),
            ),
          ],
        ),
        child: AbsorbPointer(
          absorbing: busy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FormaSegmentBar<MealType>(
                items: {for (final m in MealType.values) m: m.label},
                selected: meal,
                onSelected: (value) => setState(() => meal = value),
              ),
              const SizedBox(height: 16),
              FoodPortionField(
                grams: grams,
                onChanged: (v) => setState(() => grams = v),
                onValidityChanged: (v) => setState(() => valid = v),
              ),
              const SizedBox(height: 16),
              Divider(height: 1, thickness: 0.5, color: palette.hairline),
              const SizedBox(height: 16),
              FormaMacroPanel(
                kcal: e.energyKcal == null ? null : e.energyKcal! * ratio,
                proteinG: e.proteinG == null ? null : e.proteinG! * ratio,
                fatG: e.fatG == null ? null : e.fatG! * ratio,
                carbsG: e.carbsG == null ? null : e.carbsG! * ratio,
                caption: '${formaNumber(grams)} g',
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error!,
                    style: TextStyle(color: palette.errorText),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
