import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/tokens.dart';
import '../domain/exercise.dart';
import '../domain/workout_plan.dart';
import 'catalog_pages.dart';
import 'workout_controls.dart';

/// One draft for the whole composition. Nothing is written before Save.
class WorkoutDraftEditor extends ConsumerStatefulWidget {
  const WorkoutDraftEditor({
    required this.template,
    required this.onSave,
    required this.onCancel,
    this.schedule = false,
    this.saveLabel = 'Save changes',
    this.minimumSets = const {},
    this.showCancel = true,
    this.showSaveButton = true,
    this.showWeekdays = true,
    this.showDraftGuard = true,
    this.titleLabel,
    this.header,
    this.onExercisesChanged,
    super.key,
  });
  final SessionTemplate template;
  final Future<void> Function(SessionTemplate) onSave;
  final VoidCallback onCancel;
  final bool schedule, showCancel, showSaveButton, showWeekdays, showDraftGuard;
  final String saveLabel;
  final Map<String, int> minimumSets;
  final String? titleLabel;
  final Widget? header;
  final void Function(List<Prescription>)? onExercisesChanged;
  @override
  ConsumerState<WorkoutDraftEditor> createState() => WorkoutDraftEditorState();
}

class WorkoutDraftEditorState extends ConsumerState<WorkoutDraftEditor> {
  late final title = TextEditingController(text: widget.template.title);
  late final rest = TextEditingController(
    text: quantityText(
      widget.template.exercises.firstOrNull?.restMs ?? 90000,
      1000,
    ),
  );
  late final exercises = [...widget.template.exercises];
  late final days = {...widget.template.weekdays};
  final keys = <String, GlobalKey<_PrescriptionDraftState>>{};
  final _removingIds = <String>{};
  bool busy = false, dirty = false, accepted = false;
  String? error;

  @override
  void initState() {
    super.initState();
    title.addListener(changed);
    rest.addListener(changed);
  }

  void changed() {
    if (mounted) setState(() => dirty = true);
  }

  @override
  void dispose() {
    title.dispose();
    rest.dispose();
    super.dispose();
  }

  Future<void> add() async {
    final selected = await context.push<List<ExerciseSnapshot>>(
      '/workouts/pick',
    );
    if (selected == null || !mounted) return;
    setState(() {
      dirty = true;
      for (final e in selected) {
        exercises.add(
          Prescription(
            id: ref.read(idGeneratorProvider).next(),
            exercise: e,
            sets: [PlannedSet.defaultFor(e.kind)],
          ),
        );
      }
    });
    widget.onExercisesChanged?.call(exercises);
  }

  void _removeWithUndo(String prescriptionId) {
    final idx = exercises.indexWhere((e) => e.id == prescriptionId);
    if (idx < 0) return;
    final removed =
        keys[prescriptionId]?.currentState?.value(null, applyRest: false) ??
        exercises[idx];
    setState(() {
      exercises.removeAt(idx);
      keys.remove(prescriptionId);
      _removingIds.remove(prescriptionId);
    });
    widget.onExercisesChanged?.call(exercises);

    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.clearSnackBars();
    messenger?.showSnackBar(
      SnackBar(
        content: Text('Removed "${removed.exercise.name}"'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            if (!mounted) return;
            setState(() {
              final insertAt = idx.clamp(0, exercises.length);
              exercises.insert(insertAt, removed);
              dirty = true;
            });
            widget.onExercisesChanged?.call(exercises);
          },
        ),
      ),
    );
  }

  SessionTemplate buildTemplate() {
    final duration = parseQuantity(rest.text, 1000);
    final initialRest = quantityText(
      widget.template.exercises.firstOrNull?.restMs ?? 90000,
      1000,
    );
    return SessionTemplate(
      id: widget.template.id,
      title: title.text.trim(),
      weekdays: days.toList()..sort(),
      exercises: [
        for (final p in exercises)
          keys[p.id]?.currentState?.value(
                widget.schedule ? duration : null,
                applyRest: widget.schedule && rest.text != initialRest,
              ) ??
              p,
      ],
    );
  }

  Future<void> save() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = buildTemplate();
      result.validate();
      await widget.onSave(result);
      if (mounted) {
        setState(() {
          accepted = true;
          dirty = false;
        });
      }
    } on FormatException {
      if (mounted) {
        setState(
          () => error = 'Check your numbers. Reps must be whole numbers; time and distance must be greater than zero.',
        );
      }
    } on ArgumentError {
      if (mounted) {
        setState(
          () => error = 'Enter a name, add exercises, and check set targets.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not save. Your changes are still here; if the data changed elsewhere, reopen the editor.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = AbsorbPointer(
      absorbing: busy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.header != null) widget.header!,
          const SizedBox(height: 8),
          FormaField(
            label:
                widget.titleLabel ??
                (widget.schedule ? 'Program name' : 'Workout name'),
            controller: title,
          ),
          if (widget.schedule && widget.showWeekdays) ...[
            const SizedBox(height: 20),
            Text('Weekdays', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            WorkoutWeekdays(
              selected: days,
              onChanged: (day, value) {
                FocusManager.instance.primaryFocus?.unfocus();
                setState(() {
                  dirty = true;
                  value ? days.add(day) : days.remove(day);
                });
              },
            ),
            if (days.isEmpty)
              Text('Unscheduled', style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Exercises · ${exercises.length}',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              if (exercises.isNotEmpty)
                Text(
                  'Swipe a number to adjust',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (exercises.isNotEmpty)
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              proxyDecorator: (child, _, _) =>
                  Material(color: Colors.transparent, child: child),
              itemCount: exercises.length,
              onReorderStart: (_) {
                FocusManager.instance.primaryFocus?.unfocus();
              },
              onReorderItem: (from, to) => setState(() {
                dirty = true;
                exercises.insert(to, exercises.removeAt(from));
              }),
              itemBuilder: (context, i) {
                final p = exercises[i];
                return FormaAnimatedItem(
                  key: ValueKey(p.id),
                  removing: _removingIds.contains(p.id),
                  onDismissed: () => _removeWithUndo(p.id),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _PrescriptionDraft(
                      key: keys.putIfAbsent(
                        p.id,
                        () => GlobalKey<_PrescriptionDraftState>(),
                      ),
                      prescription: p,
                      index: i,
                      minimumSets: widget.minimumSets[p.id] ?? 1,
                      onMove: (direction) {
                        final to = i + direction;
                        if (to < 0 || to >= exercises.length) return;
                        setState(() {
                          exercises.insert(to, exercises.removeAt(i));
                          dirty = true;
                        });
                        widget.onExercisesChanged?.call(exercises);
                      },
                      onChanged: changed,
                      onRemove: () {
                        setState(() {
                          dirty = true;
                          _removingIds.add(p.id);
                        });
                      },
                    ),
                  ),
                );
              },
            ),
          FormaButton(
            label: 'Add exercises',
            secondary: true,
            leading: const FormaIcon(FormaSymbol.plus),
            onPressed: add,
          ),
          if (widget.schedule) ...[
            const SizedBox(height: 18),
            WorkoutRestField(controller: rest),
          ],
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error!,
                  style: TextStyle(color: FormaPalette.of(context).errorText),
                ),
              ),
            ),
          if (widget.showSaveButton) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: FormaButton(
                    label: widget.saveLabel,
                    loading: busy,
                    onPressed: save,
                  ),
                ),
                if (widget.showCancel) ...[
                  const SizedBox(width: 12),
                  FormaIconButton(
                    symbol: FormaSymbol.clear,
                    tooltip: 'Cancel',
                    onPressed: widget.onCancel,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
    if (!widget.showDraftGuard) return content;
    return DraftGuard(dirty: dirty && !accepted, busy: busy, child: content);
  }
}

class _PrescriptionDraft extends StatefulWidget {
  const _PrescriptionDraft({
    required this.prescription,
    required this.index,
    required this.minimumSets,
    required this.onChanged,
    required this.onRemove,
    required this.onMove,
    super.key,
  });
  final Prescription prescription;
  final int index, minimumSets;
  final VoidCallback onChanged, onRemove;
  final ValueChanged<int> onMove;
  @override
  State<_PrescriptionDraft> createState() => _PrescriptionDraftState();
}

class _PrescriptionDraftState extends State<_PrescriptionDraft> {
  static const _repPresets = [
    (label: '3×10', count: 3, reps: 10),
    (label: '4×8', count: 4, reps: 8),
    (label: '4×12', count: 4, reps: 12),
  ];
  static const _restChoices = [
    (label: 'No rest', ms: 0),
    (label: '60 s', ms: 60000),
    (label: '90 s', ms: 90000),
    (label: '2 min', ms: 120000),
    (label: '3 min', ms: 180000),
  ];

  late final List<_DraftSet> sets = widget.prescription.sets
      .map(_DraftSet.new)
      .toList();
  late int? _customRestMs = widget.prescription.restMs;
  bool _customRestEdited = false;
  bool _showRestPicker = false;
  String? error;

  @override
  void initState() {
    super.initState();
    for (final s in sets) {
      s.listen(widget.onChanged);
    }
  }

  @override
  void dispose() {
    for (final s in sets) {
      s.dispose();
    }
    super.dispose();
  }

  Prescription value(int? rest, {required bool applyRest}) => Prescription(
    id: widget.prescription.id,
    exercise: widget.prescription.exercise,
    sets: sets.map((s) => s.value(widget.prescription.exercise.kind)).toList(),
    restMs: _customRestEdited
        ? _customRestMs
        : (applyRest ? rest : widget.prescription.restMs ?? rest),
    stepKind: widget.prescription.stepKind,
  );

  void _applySetPreset(int count, int reps) {
    final targetCount = count < widget.minimumSets ? widget.minimumSets : count;
    HapticFeedback.selectionClick();
    final kind = widget.prescription.exercise.kind;
    PlannedSet base;
    try {
      base = sets.first.value(kind);
    } catch (_) {
      base = PlannedSet.defaultFor(kind);
    }
    final oldSets = [...sets];
    setState(() {
      error = null;
      sets.clear();
      for (var i = 0; i < targetCount; i++) {
        final next = _DraftSet(
          PlannedSet(
            reps: reps,
            loadMg: base.loadMg,
            assistanceMg: base.assistanceMg,
          ),
        );
        next.listen(widget.onChanged);
        sets.add(next);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final s in oldSets) {
        s.dispose();
      }
    });
    widget.onChanged();
  }

  void _removeSetAt(int index) {
    if (sets.length <= widget.minimumSets) return;
    HapticFeedback.selectionClick();
    late final _DraftSet removed;
    setState(() => removed = sets.removeAt(index));
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final kind = widget.prescription.exercise.kind;
    final timed =
        kind == ResultKind.duration || kind == ResultKind.durationDistance;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final restMs = _customRestMs ?? 90000;
    final restLabel = restMs == 0 ? 'No rest' : 'Rest ${formaTime(restMs)}';

    return FormaIsland(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ReorderableDragStartListener(
                index: widget.index,
                child: Semantics(
                  label: 'Drag exercise ${widget.index + 1}',
                  customSemanticsActions: {
                    const CustomSemanticsAction(label: 'Move up'): () =>
                        widget.onMove(-1),
                    const CustomSemanticsAction(label: 'Move down'): () =>
                        widget.onMove(1),
                  },
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(child: FormaIcon(FormaSymbol.reorder)),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
                  onTap: () => showWorkoutExercise(
                    context,
                    widget.prescription.exercise,
                    allowAdd: false,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 6,
                      horizontal: 4,
                    ),
                    child: Text(
                      widget.prescription.exercise.name,
                      style: text.titleSmall,
                    ),
                  ),
                ),
              ),
              FormaIconButton(
                symbol: FormaSymbol.trash,
                tooltip: 'Remove exercise ${widget.index + 1}',
                destructive: true,
                tonal: false,
                onPressed: widget.onRemove,
              ),
            ],
          ),
          const SizedBox(height: 6),
          FormaChoiceChip(
            label: restLabel,
            selected: _showRestPicker,
            onTap: () => setState(() => _showRestPicker = !_showRestPicker),
          ),
          if (_showRestPicker) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final choice in _restChoices)
                  FormaChoiceChip(
                    label: choice.label,
                    selected: restMs == choice.ms,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _customRestMs = choice.ms;
                        _customRestEdited = true;
                        _showRestPicker = false;
                      });
                      widget.onChanged();
                    },
                  ),
              ],
            ),
          ],
          if (!timed) ...[
            const SizedBox(height: 10),
            FormaChipRow(
              children: [
                for (final preset in _repPresets)
                  FormaChoiceChip(
                    label: preset.label,
                    selected: false,
                    onTap: () => _applySetPreset(preset.count, preset.reps),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(error!, style: TextStyle(color: palette.errorText)),
              ),
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              final inline = constraints.maxWidth >= 260 && textScale <= 1.35;
              final headers = _columnHeaders(kind, timed);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (inline && sets.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const SizedBox(width: 34),
                          for (var h = 0; h < headers.length; h++) ...[
                            if (h > 0) const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                headers[h],
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.labelSmall?.copyWith(
                                  color: palette.tertiary,
                                ),
                              ),
                            ),
                          ],
                          if (sets.length > widget.minimumSets)
                            const SizedBox(width: 36),
                        ],
                      ),
                    ),
                  for (var i = 0; i < sets.length; i++)
                    Padding(
                      padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
                      child: _buildSetRow(
                        i,
                        kind: kind,
                        timed: timed,
                        inline: inline,
                        palette: palette,
                        text: text,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Tooltip(
            message: 'Add set',
            child: FormaButton(
              label: 'Add set',
              secondary: true,
              compact: true,
              leading: const FormaIcon(FormaSymbol.plus, size: 16),
              onPressed: sets.length >= 100
                  ? null
                  : () {
                      try {
                        final next = _DraftSet(sets.last.value(kind));
                        next.listen(widget.onChanged);
                        HapticFeedback.selectionClick();
                        setState(() {
                          sets.add(next);
                          error = null;
                        });
                        widget.onChanged();
                      } catch (_) {
                        setState(
                          () => error =
                              'Fix the values before adding another set.',
                        );
                      }
                    },
            ),
          ),
        ],
      ),
    );
  }

  List<String> _columnHeaders(ResultKind kind, bool timed) => [
    if (kind == ResultKind.loadReps || kind == ResultKind.assistedReps)
      kind == ResultKind.loadReps ? 'Weight, kg' : 'Assist, kg',
    timed ? 'Time, s' : 'Reps',
    if (kind == ResultKind.durationDistance) 'Distance, m',
  ];

  Widget _buildSetRow(
    int i, {
    required ResultKind kind,
    required bool timed,
    required bool inline,
    required FormaPalette palette,
    required TextTheme text,
  }) {
    final fields = <Widget>[
      if (kind == ResultKind.loadReps || kind == ResultKind.assistedReps)
        _number(
          sets[i].load,
          kind == ResultKind.loadReps ? 'Weight, kg' : 'Assist, kg',
          2500000,
          showLabel: !inline,
        ),
      if (timed)
        _number(
          sets[i].duration,
          'Time, s',
          5000,
          scale: 1000,
          minimum: 1,
          showLabel: !inline,
        )
      else
        _number(
          sets[i].reps,
          'Reps',
          1,
          scale: 1,
          minimum: 1,
          showLabel: !inline,
        ),
      if (kind == ResultKind.durationDistance)
        _number(
          sets[i].distance,
          'Distance, m',
          100000,
          scale: 1000,
          minimum: 1,
          showLabel: !inline,
        ),
    ];

    final badge = Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(color: palette.inset, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        '${i + 1}',
        style: text.labelSmall?.copyWith(
          color: palette.secondary,
          fontWeight: FontWeight.w600,
          fontFeatures: FormaText.figures,
        ),
      ),
    );

    if (!inline) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.inset.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          border: Border.all(color: palette.hairline, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                badge,
                const SizedBox(width: 8),
                Text('Set ${i + 1}', style: text.bodySmall),
                const Spacer(),
                if (sets.length > widget.minimumSets)
                  FormaIconButton(
                    symbol: FormaSymbol.clear,
                    tooltip: 'Remove set ${i + 1}',
                    tonal: false,
                    onPressed: () => _removeSetAt(i),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            FormaActionGroup(children: fields),
          ],
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        badge,
        const SizedBox(width: 8),
        for (var j = 0; j < fields.length; j++) ...[
          if (j > 0) const SizedBox(width: 8),
          Expanded(child: fields[j]),
        ],
        if (sets.length > widget.minimumSets) ...[
          const SizedBox(width: 4),
          SizedBox(
            width: 32,
            height: 44,
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: 'Remove set ${i + 1}',
              onPressed: () => _removeSetAt(i),
              icon: FormaIcon(
                FormaSymbol.clear,
                size: 16,
                color: palette.secondary,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _number(
    TextEditingController c,
    String label,
    int step, {
    int scale = 1000000,
    int minimum = 0,
    bool showLabel = false,
  }) => _CompactScrubField(
    label: label,
    controller: c,
    step: step,
    scale: scale,
    minimum: minimum,
    showLabel: showLabel,
  );
}

class _CompactScrubField extends StatelessWidget {
  const _CompactScrubField({
    required this.label,
    required this.controller,
    required this.step,
    required this.scale,
    required this.minimum,
    this.showLabel = false,
  });

  final String label;
  final TextEditingController controller;
  final int step, scale, minimum;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLabel) ...[
          Text(label, style: t.labelSmall?.copyWith(color: p.secondary)),
          const SizedBox(height: 4),
        ],
        Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.inset,
            borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
            border: Border.all(color: p.hairline, width: 0.5),
          ),
          child: Semantics(
            label: label,
            child: NumericScrub(
              controller: controller,
              step: step,
              scale: scale,
              minimum: minimum,
              builder: (focus) => TextField(
                focusNode: focus,
                controller: controller,
                textAlign: TextAlign.center,
                style: t.titleSmall?.copyWith(fontFeatures: FormaText.figures),
                keyboardType: TextInputType.numberWithOptions(
                  decimal: scale != 1,
                ),
                decoration: InputDecoration(
                  hintText: '—',
                  semanticCounterText: label,
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DraftSet {
  _DraftSet(PlannedSet s)
    : reps = TextEditingController(text: quantityText(s.reps, 1)),
      load = TextEditingController(
        text: quantityText(s.loadMg ?? s.assistanceMg, 1000000),
      ),
      duration = TextEditingController(text: quantityText(s.durationMs, 1000)),
      distance = TextEditingController(text: quantityText(s.distanceMm, 1000));
  final TextEditingController reps, load, duration, distance;
  void listen(VoidCallback changed) {
    for (final c in [reps, load, duration, distance]) {
      c.addListener(changed);
    }
  }

  void dispose() {
    for (final c in [reps, load, duration, distance]) {
      c.dispose();
    }
  }

  PlannedSet value(ResultKind kind) {
    final timed =
        kind == ResultKind.duration || kind == ResultKind.durationDistance;
    if (!timed &&
        reps.text.trim().isNotEmpty &&
        !RegExp(r'^\d+$').hasMatch(reps.text.trim())) {
      throw const FormatException();
    }
    final result = PlannedSet(
      reps: timed ? null : parseQuantity(reps.text, 1),
      loadMg: kind == ResultKind.loadReps
          ? parseQuantity(load.text, 1000000)
          : null,
      assistanceMg: kind == ResultKind.assistedReps
          ? parseQuantity(load.text, 1000000)
          : null,
      durationMs: timed ? parseQuantity(duration.text, 1000) : null,
      distanceMm: kind == ResultKind.durationDistance
          ? parseQuantity(distance.text, 1000)
          : null,
    );
    result.validate(kind);
    return result;
  }
}
