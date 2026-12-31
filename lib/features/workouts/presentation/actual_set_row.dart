import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design_system/design_system.dart';
import '../domain/workout_plan.dart';

class ActualSetRow extends StatefulWidget {
  const ActualSetRow({
    required this.prescription,
    required this.position,
    required this.fact,
    required this.previous,
    required this.enabled,
    required this.onSave,
    required this.onUndo,
    this.next = false,
    super.key,
  });
  final Prescription prescription;
  final int position;
  final CompletedWorkoutSet? fact, previous;
  final bool enabled, next;
  final Future<void> Function(PlannedSet, int) onSave;
  final Future<void> Function(CompletedWorkoutSet) onUndo;
  @override
  State<ActualSetRow> createState() => _ActualSetRowState();
}

class _ActualSetRowState extends State<ActualSetRow> {
  bool busy = false;
  bool _editing = false;
  String? error;
  late PlannedSet _draft;
  late TextEditingController _loadC, _repsC, _durationC, _distanceC;

  @override
  void initState() {
    super.initState();
    _draft = widget.fact?.actual ?? widget.prescription.sets[widget.position];
    _loadC = TextEditingController();
    _repsC = TextEditingController();
    _durationC = TextEditingController();
    _distanceC = TextEditingController();
    _syncControllers();
  }

  void _syncControllers() {
    _loadC.text = quantityText(_draft.loadMg ?? _draft.assistanceMg, 1000000);
    _repsC.text = quantityText(_draft.reps, 1);
    _durationC.text = quantityText(_draft.durationMs, 1000);
    _distanceC.text = quantityText(_draft.distanceMm, 1000);
  }

  @override
  void didUpdateWidget(ActualSetRow old) {
    super.didUpdateWidget(old);
    final incoming =
        widget.fact?.actual ?? widget.prescription.sets[widget.position];
    final prevIncoming =
        old.fact?.actual ?? old.prescription.sets[old.position];
    if (!_editing && incoming != prevIncoming) {
      _draft = incoming;
      _syncControllers();
    }
  }

  @override
  void dispose() {
    _loadC.dispose();
    _repsC.dispose();
    _durationC.dispose();
    _distanceC.dispose();
    super.dispose();
  }

  PlannedSet _parseDraftFromControllers() => parsePlannedSet(
    kind: widget.prescription.exercise.kind,
    repsText: _repsC.text,
    loadText: _loadC.text,
    durationText: _durationC.text,
    distanceText: _distanceC.text,
    requireActual: true,
  );

  void _beginEditing() {
    FocusScope.of(context).unfocus();
    setState(() {
      _syncControllers();
      _editing = true;
      error = null;
    });
  }

  Future<void> _submitSave(PlannedSet candidate, int revision) async {
    if (busy || !widget.enabled) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      validateActual(candidate, widget.prescription.exercise.kind);
      await widget.onSave(candidate, revision);
      if (mounted) {
        setState(() {
          _draft = candidate;
          _syncControllers();
          _editing = false;
        });
      }
    } on FormatException {
      if (mounted) {
        setState(() {
          _editing = true;
          error = 'Check your numbers: reps must be whole numbers and values greater than zero.';
        });
      }
    } on ArgumentError {
      if (mounted) {
        setState(() {
          _editing = true;
          error = 'Enter required values for this set.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not save changes. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _submitUndo() async {
    if (busy || !widget.enabled || widget.fact == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.onUndo(widget.fact!);
      if (mounted) setState(() => _editing = false);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not undo set. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  List<Widget> _valuePills() {
    final kind = widget.prescription.exercise.kind;
    final timed =
        kind == ResultKind.duration || kind == ResultKind.durationDistance;
    final active = widget.enabled && !busy;
    final pills = <Widget>[];

    if (kind == ResultKind.loadReps || kind == ResultKind.assistedReps) {
      final isAssist = kind == ResultKind.assistedReps;
      final currentMg = isAssist ? _draft.assistanceMg : _draft.loadMg;
      pills.add(
        _ScrubPill(
          label: currentMg == null
              ? (isAssist ? 'Assist —' : 'Weight —')
              : '${formaNumber(currentMg / 1000000)} kg${isAssist ? ' assist' : ''}',
          enabled: active,
          onTap: _beginEditing,
          onStep: (ticks) {
            final base = isAssist ? _draft.assistanceMg : _draft.loadMg;
            final next = ((base ?? 0) + ticks * 2500000).clamp(0, 999000000);
            setState(() {
              _draft = PlannedSet(
                reps: _draft.reps,
                loadMg: isAssist ? _draft.loadMg : next,
                assistanceMg: isAssist ? next : _draft.assistanceMg,
                durationMs: _draft.durationMs,
                distanceMm: _draft.distanceMm,
              );
              _syncControllers();
            });
          },
        ),
      );
    }

    if (timed) {
      final currentMs = _draft.durationMs;
      pills.add(
        _ScrubPill(
          label: currentMs == null
              ? 'Time —'
              : '${formaNumber(currentMs / 1000)} s',
          enabled: active,
          onTap: _beginEditing,
          onStep: (ticks) {
            final next = ((_draft.durationMs ?? 0) + ticks * 5000).clamp(
              1000,
              86400000,
            );
            setState(() {
              _draft = PlannedSet(
                reps: _draft.reps,
                loadMg: _draft.loadMg,
                assistanceMg: _draft.assistanceMg,
                durationMs: next,
                distanceMm: _draft.distanceMm,
              );
              _syncControllers();
            });
          },
        ),
      );
    } else {
      final currentReps = _draft.reps;
      pills.add(
        _ScrubPill(
          label: currentReps == null ? 'Reps —' : '$currentReps reps',
          enabled: active,
          onTap: _beginEditing,
          onStep: (ticks) {
            final next = ((_draft.reps ?? 0) + ticks).clamp(1, 500);
            setState(() {
              _draft = PlannedSet(
                reps: next,
                loadMg: _draft.loadMg,
                assistanceMg: _draft.assistanceMg,
                durationMs: _draft.durationMs,
                distanceMm: _draft.distanceMm,
              );
              _syncControllers();
            });
          },
        ),
      );
    }

    if (kind == ResultKind.durationDistance) {
      final currentMm = _draft.distanceMm;
      pills.add(
        _ScrubPill(
          label: currentMm == null
              ? 'Distance —'
              : '${formaNumber(currentMm / 1000)} m',
          enabled: active,
          onTap: _beginEditing,
          onStep: (ticks) {
            final next = ((_draft.distanceMm ?? 0) + ticks * 100000).clamp(
              1000,
              500000000,
            );
            setState(() {
              _draft = PlannedSet(
                reps: _draft.reps,
                loadMg: _draft.loadMg,
                assistanceMg: _draft.assistanceMg,
                durationMs: _draft.durationMs,
                distanceMm: next,
              );
              _syncControllers();
            });
          },
        ),
      );
    }

    return pills;
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.prescription.exercise.kind;
    final timed =
        kind == ResultKind.duration || kind == ResultKind.durationDistance;
    final done = widget.fact != null;
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: FormaTokens.rowGap),
      child: AnimatedContainer(
        duration: FormaMotion.duration(context, FormaMotion.press),
        curve: FormaMotion.curve,
        padding: const EdgeInsets.all(FormaTokens.tilePadding),
        decoration: BoxDecoration(
          color: palette.inset,
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          border: Border.all(
            color: widget.next && !done
                ? palette.accentText.withValues(alpha: 0.65)
                : palette.hairline,
            width: widget.next && !done ? 0.75 : 0.5,
          ),
        ),
        child: done && !_editing
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: palette.tint,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: FormaIcon(
                          FormaSymbol.check,
                          size: 15,
                          color: palette.accentText,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            FormaTokens.fieldRadius,
                          ),
                          onTap: widget.enabled && !busy ? _beginEditing : null,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Set ${widget.position + 1}',
                                  style: text.bodySmall?.copyWith(
                                    color: palette.secondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.fact!.actual.summary(kind),
                                  style: text.titleSmall?.copyWith(
                                    fontFeatures: FormaText.figures,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Undo set ${widget.position + 1}',
                        onPressed: widget.enabled && !busy ? _submitUndo : null,
                        icon: FormaIcon(
                          FormaSymbol.clear,
                          size: 18,
                          color: palette.secondary,
                        ),
                      ),
                    ],
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error!,
                        style: TextStyle(color: palette.errorText),
                      ),
                    ),
                  ],
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Set ${widget.position + 1}${done
                              ? ' · done'
                              : widget.next
                              ? ' · next'
                              : ''}',
                          style: text.bodySmall!.copyWith(
                            color: done
                                ? palette.accentText
                                : palette.secondary,
                            fontWeight: widget.next || done
                                ? FontWeight.w600
                                : null,
                          ),
                        ),
                      ),
                      if (widget.previous != null && !done)
                        Text(
                          'prev: ${widget.previous!.actual.summary(kind)}',
                          style: text.labelSmall?.copyWith(
                            color: palette.secondary,
                            fontFeatures: FormaText.figures,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FormaAnimatedSize(
                    alignment: Alignment.topCenter,
                    duration: FormaMotion.duration(context, FormaMotion.press),
                    curve: FormaMotion.curve,
                    child: _editing
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (kind == ResultKind.loadReps ||
                                  kind == ResultKind.assistedReps)
                                QuantityControl(
                                  label: kind == ResultKind.loadReps
                                      ? 'Weight, kg'
                                      : 'Assist, kg',
                                  controller: _loadC,
                                  step: 2500000,
                                  scale: 1000000,
                                  compact: true,
                                ),
                              if (timed) ...[
                                if (kind == ResultKind.loadReps ||
                                    kind == ResultKind.assistedReps)
                                  const SizedBox(height: 8),
                                QuantityControl(
                                  label: 'Time, s',
                                  controller: _durationC,
                                  step: 5000,
                                  scale: 1000,
                                  minimum: 1,
                                  compact: true,
                                ),
                              ] else ...[
                                if (kind == ResultKind.loadReps ||
                                    kind == ResultKind.assistedReps)
                                  const SizedBox(height: 8),
                                QuantityControl(
                                  label: 'Reps',
                                  controller: _repsC,
                                  step: 1,
                                  scale: 1,
                                  minimum: 1,
                                  compact: true,
                                ),
                              ],
                              if (kind == ResultKind.durationDistance) ...[
                                const SizedBox(height: 8),
                                QuantityControl(
                                  label: 'Distance, m',
                                  controller: _distanceC,
                                  step: 100000,
                                  scale: 1000,
                                  minimum: 1,
                                  compact: true,
                                ),
                              ],
                            ],
                          )
                        : FormaChipRow(children: _valuePills()),
                  ),
                  const SizedBox(height: FormaTokens.tileGap),
                  if (_editing)
                    FormaActionGroup(
                      labels: [done ? 'Save' : 'Log set', 'Cancel'],
                      children: [
                        FormaButton(
                          label: done ? 'Save' : 'Log set',
                          compact: true,
                          loading: busy,
                          onPressed: widget.enabled && !busy
                              ? () {
                                  try {
                                    final parsed = _parseDraftFromControllers();
                                    _submitSave(
                                      parsed,
                                      widget.fact?.localRevision ?? 0,
                                    );
                                  } on FormatException {
                                    setState(
                                      () => error = 'Check your numbers: reps must be whole numbers and values greater than zero.',
                                    );
                                  } on ArgumentError {
                                    setState(
                                      () => error =
                                          'Enter required values for this set.',
                                    );
                                  }
                                }
                              : null,
                        ),
                        FormaButton(
                          label: 'Cancel',
                          compact: true,
                          secondary: true,
                          onPressed: busy
                              ? null
                              : () => setState(() {
                                  _draft =
                                      widget.fact?.actual ??
                                      widget.prescription.sets[widget.position];
                                  _syncControllers();
                                  _editing = false;
                                  error = null;
                                }),
                        ),
                      ],
                    )
                  else
                    Tooltip(
                      message: 'Confirm set ${widget.position + 1}',
                      child: Semantics(
                        label: 'Confirm set ${widget.position + 1}',
                        child: FormaButton(
                          label: 'Log set',
                          secondary: !widget.next,
                          loading: busy,
                          onPressed: widget.enabled && !busy
                              ? () => _submitSave(_draft, 0)
                              : null,
                        ),
                      ),
                    ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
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
    );
  }
}

/// Keeps horizontal scrub accumulator state across parent rebuilds.
class _ScrubPill extends StatefulWidget {
  const _ScrubPill({
    required this.label,
    required this.enabled,
    required this.onTap,
    required this.onStep,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final ValueChanged<int> onStep;

  @override
  State<_ScrubPill> createState() => _ScrubPillState();
}

class _ScrubPillState extends State<_ScrubPill> {
  double _accum = 0;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: widget.enabled ? widget.onTap : null,
      onHorizontalDragStart: (_) => _accum = 0,
      onHorizontalDragUpdate: widget.enabled
          ? (details) {
              _accum += details.delta.dx;
              final ticks = (_accum / 18).truncate();
              if (ticks != 0) {
                _accum -= ticks * 18;
                HapticFeedback.selectionClick();
                widget.onStep(ticks);
              }
            }
          : null,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          border: Border.all(color: palette.hairline, width: 0.5),
        ),
        alignment: Alignment.center,
        child: Text(
          widget.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.titleSmall?.copyWith(fontFeatures: FormaText.figures),
        ),
      ),
    );
  }
}
