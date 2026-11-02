import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/tokens.dart';
import '../application/catalog_provider.dart';
import '../application/workout_provider.dart';
import '../domain/exercise.dart';
import '../domain/workout_plan.dart';
import 'catalog_pages.dart';
import 'workout_controls.dart';
import 'workout_pages.dart';

class ExercisePickerPage extends StatelessWidget {
  const ExercisePickerPage({super.key});
  @override
  Widget build(BuildContext context) => const CatalogPage(picking: true);
}

class CustomExercisePage extends ConsumerStatefulWidget {
  const CustomExercisePage({this.exercise, super.key});
  final ExerciseSnapshot? exercise;
  @override
  ConsumerState<CustomExercisePage> createState() => _CustomExercisePageState();
}

class _CustomExercisePageState extends ConsumerState<CustomExercisePage> {
  late final name = TextEditingController(text: widget.exercise?.name ?? '');
  late final equipment = TextEditingController(
    text: widget.exercise?.equipment ?? '',
  );
  late final muscles = TextEditingController(
    text: widget.exercise?.muscles.join(', ') ?? '',
  );
  late final technique = TextEditingController(
    text: widget.exercise?.technique ?? '',
  );
  late ResultKind kind = widget.exercise?.kind ?? ResultKind.reps;
  bool saving = false, dirty = false, accepted = false;
  String? error;
  int? revision;

  @override
  void initState() {
    super.initState();
    if (widget.exercise != null) {
      ref
          .read(workoutStoreProvider.future)
          .then((s) => s.loadCustom(widget.exercise!.key))
          .then(
            (r) {
              if (mounted) {
                setState(() {
                  revision = r.revision;
                  name.text = r.exercise.name;
                  equipment.text = r.exercise.equipment;
                  muscles.text = r.exercise.muscles.join(', ');
                  technique.text = r.exercise.technique;
                  kind = r.exercise.kind;
                });
              }
            },
            onError: (_) {
              if (mounted) {
                setState(() => error = 'Could not open exercise.');
              }
            },
          );
    }
  }

  @override
  void dispose() {
    for (final c in [name, equipment, muscles, technique]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _parsedMuscles() => muscles.text
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  void _toggleMuscle(String option) {
    final list = _parsedMuscles();
    if (list.contains(option)) {
      list.remove(option);
    } else {
      list.add(option);
    }
    setState(() {
      muscles.text = list.join(', ');
      dirty = true;
    });
  }

  void _toggleEquipment(String option) {
    setState(() {
      equipment.text = equipment.text.trim() == option ? '' : option;
      dirty = true;
    });
  }

  Future<void> _deleteCustom() async {
    if (saving || widget.exercise == null || revision == null) return;
    final yes = await showFormaConfirmDialog(
      context: context,
      title: 'Delete exercise?',
      message: 'The exercise will be removed from the catalog. Existing programs and workout history will be kept.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (yes != true || !mounted) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final store = await ref.read(workoutStoreProvider.future);
      await store.deleteCustom(widget.exercise!.key, revision!);
      if (!mounted) return;
      setState(() => accepted = true);
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) context.pop();
    } on StaleWorkoutEdit {
      if (mounted) {
        setState(
          () => error = 'This exercise was modified. Reopen it and try again.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not delete exercise.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void _pickEquipmentSheet(List<String> options) {
    FocusScope.of(context).unfocus();
    showFormaSheet<void>(
      context: context,
      title: 'Equipment',
      action: FormaButton(
        label: 'Done',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      child: StatefulBuilder(
        builder: (sheetCtx, refresh) {
          final current = equipment.text.trim();
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final eq in options)
                FormaFilterChip(
                  label: Text(eq),
                  selected: current == eq,
                  onSelected: (_) {
                    _toggleEquipment(eq);
                    refresh(() {});
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  void _pickMusclesSheet(List<String> options) {
    FocusScope.of(context).unfocus();
    showFormaSheet<void>(
      context: context,
      title: 'Muscles',
      action: FormaButton(
        label: 'Done',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      child: StatefulBuilder(
        builder: (sheetCtx, refresh) {
          final current = _parsedMuscles().toSet();
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in options)
                FormaFilterChip(
                  label: Text(m),
                  selected: current.contains(m),
                  onSelected: (_) {
                    _toggleMuscle(m);
                    refresh(() {});
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final catalog = ref.watch(exerciseCatalogProvider).value;
    final fieldsEnabled =
        !saving && (widget.exercise == null || revision != null);
    final selectedMuscles = _parsedMuscles();
    final selectedEquipment = equipment.text.trim();

    return DraftGuard(
      dirty: dirty && !accepted,
      busy: saving,
      child: WorkoutFrame(
        title: widget.exercise == null ? 'Custom exercise' : 'Edit exercise',
        headerAction: widget.exercise == null
            ? null
            : FormaIconButton(
                symbol: FormaSymbol.trash,
                tooltip: 'Delete exercise',
                destructive: true,
                onPressed: fieldsEnabled ? _deleteCustom : null,
              ),
        action: FormaButton(
          label: 'Save exercise',
          loading: saving,
          onPressed: widget.exercise != null && revision == null
              ? null
              : () async {
                  if (saving) return;
                  setState(() {
                    saving = true;
                    error = null;
                  });
                  try {
                    final store = await ref.read(workoutStoreProvider.future);
                    final result = await store.saveCustom(
                      id: widget.exercise?.key.substring(7),
                      expectedRevision: revision ?? 0,
                      name: name.text,
                      kind: kind,
                      equipment: equipment.text,
                      muscles: _parsedMuscles(),
                      technique: technique.text,
                    );
                    if (!mounted) return;
                    setState(() => accepted = true);
                    await WidgetsBinding.instance.endOfFrame;
                    if (context.mounted) context.pop(result);
                  } catch (_) {
                    if (mounted) {
                      setState(
                        () => error = 'Enter a name. If this exercise was modified, reopen it and try again.',
                      );
                    }
                  } finally {
                    if (mounted) setState(() => saving = false);
                  }
                },
        ),
        children: [
          if (widget.exercise != null && revision == null && error == null)
            const FormaStatus(
              kind: FormaStatusKind.loading,
              message: 'Loading exercise…',
            ),
          FormaIsland(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FormaField(
                  label: 'Exercise name',
                  controller: name,
                  onChanged: (_) => setState(() => dirty = true),
                  enabled: fieldsEnabled,
                ),
                const SizedBox(height: 12),
                FormaSelect<ResultKind>(
                  label: 'Tracking type',
                  value: kind,
                  items: resultLabels,
                  onChanged: !fieldsEnabled
                      ? null
                      : (v) => setState(() {
                          dirty = true;
                          kind = v;
                        }),
                ),
                const SizedBox(height: 12),
                if (catalog != null && catalog.equipmentOptions.isNotEmpty)
                  FormaPickerField(
                    label: 'Equipment',
                    value: selectedEquipment.isEmpty
                        ? 'None selected'
                        : selectedEquipment,
                    isPlaceholder: selectedEquipment.isEmpty,
                    onTap: fieldsEnabled
                        ? () => _pickEquipmentSheet(catalog.equipmentOptions)
                        : null,
                  )
                else
                  FormaField(
                    label: 'Equipment',
                    controller: equipment,
                    onChanged: (_) => setState(() => dirty = true),
                    enabled: fieldsEnabled,
                  ),
                const SizedBox(height: 12),
                if (catalog != null && catalog.muscleOptions.isNotEmpty)
                  FormaPickerField(
                    label: 'Muscles',
                    value: selectedMuscles.isEmpty
                        ? 'None selected'
                        : selectedMuscles.join(', '),
                    isPlaceholder: selectedMuscles.isEmpty,
                    onTap: fieldsEnabled
                        ? () => _pickMusclesSheet(catalog.muscleOptions)
                        : null,
                  )
                else
                  FormaField(
                    label: 'Muscles (comma-separated)',
                    controller: muscles,
                    onChanged: (_) => setState(() => dirty = true),
                    enabled: fieldsEnabled,
                  ),
                const SizedBox(height: 12),
                FormaField(
                  label: 'Technique',
                  maxLines: 6,
                  controller: technique,
                  enabled: fieldsEnabled,
                  onChanged: (_) => setState(() => dirty = true),
                ),
              ],
            ),
          ),
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text(error!, style: TextStyle(color: palette.errorText)),
            ),
        ],
      ),
    );
  }
}
