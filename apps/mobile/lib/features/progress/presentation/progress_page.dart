import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../app/router/app_shell.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/tokens.dart';
import '../../workouts/application/workout_provider.dart'
    show deviceZoneProvider;
import '../../workouts/domain/workout_plan.dart'
    show diaryDate, parseDay, parseQuantity, quantityText;
import '../application/progress_provider.dart';
import '../domain/progress_analytics.dart';
import '../domain/progress_entry.dart';
import 'monthly_metric_sheet.dart';
import 'progress_day_sheet.dart';
import 'progress_read_state.dart';
import 'progress_widgets.dart';

String progressDate(String day) => day.split('-').reversed.join('.');

class ProgressPage extends ConsumerStatefulWidget {
  const ProgressPage({super.key});

  @override
  ConsumerState<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends ConsumerState<ProgressPage> {
  int _monthOffset = 0;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final now = ref.watch(clockProvider).nowUtc().toLocal();
    final state = progressReadState(ref, entries: true, workouts: true);
    final weight = ref.watch(weightSummaryProvider);
    final volume = ref.watch(monthlyVolumeProvider);
    final displayMonth = DateTime(now.year, now.month + _monthOffset);
    final streak = ref.watch(
      monthlyStreakForMonthProvider((
        year: displayMonth.year,
        month: displayMonth.month,
      )),
    );
    final nutrition = ref.watch(monthlyNutritionCaloriesProvider);
    final records = ref.watch(personalRecordsProvider);
    final muscleLoad = ref.watch(muscleLoadProvider);
    MuscleLoadInfo? topMuscle;
    for (final info in muscleLoad.values) {
      if (info.setHits > 0 &&
          (topMuscle == null || info.setHits > topMuscle.setHits)) {
        topMuscle = info;
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) => SafeArea(
        bottom: false,
        child: ListView(
          key: const PageStorageKey('progress'),
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            FormaDock.clearanceFor(context, constraints.maxWidth) + 12,
          ),
          children: [
            FormaSectionHead(
              title: 'Progress',
              titleKey: const ValueKey('section-title-Progress'),
              action: FormaIconButton(
                symbol: FormaSymbol.profile,
                tooltip: 'Profile',
                onPressed: () => context.push('/profile'),
              ),
            ),
            const SizedBox(height: 20),
            if (state != null)
              state
            else ...[
              FormaCard(
                onTap: () => context.push('/progress/measurements'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Body weight',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                weight.latestKg == null
                                    ? 'No entries'
                                    : '${formaNumber(weight.latestKg, decimals: 1)} kg',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontFeatures: FormaText.figures),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FormaButton(
                          key: const ValueKey('quick-add-weight-btn'),
                          label: 'Weight',
                          compact: true,
                          secondary: true,
                          borderWidth: 1.0,
                          leading: const FormaIcon(FormaSymbol.plus, size: 18),
                          onPressed: () => context.push('/progress/add-weight'),
                        ),
                      ],
                    ),
                    if (weight.points.isEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Log your first weigh-in to track trends over time.',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: p.secondary),
                      ),
                    ] else ...[
                      const SizedBox(height: 14),
                      FormaWeightChart(points: weight.points),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FormaActionGroup(
                children: [
                  MonthlyMetricTile(
                    title: 'Volume',
                    month: volume.monthName,
                    value: volume.workoutCount > 0 ? volume.tonnageKg : null,
                    unit: 'kg',
                    onTap: () => showMonthlyMetricSheet(context, tonnage: true),
                  ),
                  nutrition.when(
                    data: (n) => MonthlyMetricTile(
                      title: 'Calories',
                      month: n.monthName,
                      value: n.daysCount > 0 ? n.totalEnergyKcal : null,
                      unit: 'kcal logged',
                      onTap: () =>
                          showMonthlyMetricSheet(context, tonnage: false),
                    ),
                    loading: () => FormaIsland(
                      tile: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Calories',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Loading…',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '—',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Nutrition',
                            style: TextStyle(color: p.secondary, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    error: (_, _) => FormaCard(
                      padding: const EdgeInsets.all(FormaTokens.tilePadding),
                      tile: true,
                      onTap: () =>
                          ref.invalidate(monthlyNutritionCaloriesProvider),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Calories',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Error',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: p.errorText),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '—',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Retry',
                            style: TextStyle(color: p.accentText, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FormaIsland(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 22,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayMonth.year == now.year
                                      ? 'Consistency · ${streak.monthName}'
                                      : 'Consistency · ${streak.monthName} ${displayMonth.year}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formaCount(streak.totalWorkouts, 'workout'),
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(
                                        fontFeatures: FormaText.figures,
                                        color: p.text,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          FormaIconButton(
                            symbol: FormaSymbol.previous,
                            tooltip: 'Previous month',
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _monthOffset--);
                            },
                          ),
                          const SizedBox(width: 6),
                          FormaIconButton(
                            symbol: FormaSymbol.next,
                            tooltip: 'Next month',
                            onPressed: _monthOffset >= 0
                                ? null
                                : () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _monthOffset++);
                                  },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    FormaStreakGrid(
                      streak: streak,
                      today: now,
                      onDateTap: (date) =>
                          showProgressDaySheet(context: context, date: date),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FormaIsland(
                child: Column(
                  children: [
                    FormaMenuRow(
                      title: 'Personal records',
                      value: records.isEmpty
                          ? null
                          : formaCount(records.length, 'exercise'),
                      icon: const FormaIcon(FormaSymbol.trophy),
                      onTap: () => context.push('/progress/records'),
                    ),
                    Divider(height: 1, thickness: 1, color: p.track),
                    FormaMenuRow(
                      title: 'Record progress',
                      icon: const FormaIcon(FormaSymbol.radar),
                      onTap: () => context.push('/progress/radar'),
                    ),
                    Divider(height: 1, thickness: 1, color: p.track),
                    FormaMenuRow(
                      title: 'Muscle map',
                      value: topMuscle == null
                          ? null
                          : '${topMuscle.zone.label} · ${topMuscle.setHits}',
                      icon: const FormaIcon(FormaSymbol.body),
                      onTap: () => context.push('/progress/muscle'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ProgressEntryEditor extends ConsumerStatefulWidget {
  const ProgressEntryEditor({this.entry, super.key});
  final ProgressEntry? entry;
  @override
  ConsumerState<ProgressEntryEditor> createState() =>
      _ProgressEntryEditorState();
}

class _ProgressEntryEditorState extends ConsumerState<ProgressEntryEditor> {
  late ProgressKind kind = widget.entry?.kind ?? ProgressKind.waist;
  late String day =
      widget.entry?.day ??
      diaryDate(ref.read(clockProvider).nowUtc().toLocal());
  late final id = widget.entry?.id ?? ref.read(idGeneratorProvider).next();
  late final value = TextEditingController(
    text: widget.entry == null
        ? ''
        : quantityText(widget.entry!.value, kind.scale),
  );
  late final name = TextEditingController(text: widget.entry?.customName);
  late final note = TextEditingController(text: widget.entry?.note);
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    value.addListener(_clearError);
  }

  void _clearError() {
    if (error != null && mounted) setState(() => error = null);
  }

  @override
  void dispose() {
    value.removeListener(_clearError);
    value.dispose();
    name.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final old = widget.entry;
      final local = parseDay(day).add(const Duration(hours: 12));
      final entry = ProgressEntry(
        id: id,
        day: day,
        zoneId: old?.zoneId ?? await ref.read(deviceZoneProvider)(),
        offsetMinutes: old?.offsetMinutes ?? local.timeZoneOffset.inMinutes,
        kind: widget.entry?.kind == ProgressKind.weight
            ? ProgressKind.weight
            : kind,
        value: kind == ProgressKind.wellbeing
            ? null
            : parseQuantity(value.text, kind.scale),
        customName: kind == ProgressKind.other ? name.text.trim() : null,
        note: note.text.trim().isEmpty ? null : note.text.trim(),
        revision: old?.revision ?? 0,
      );
      await (await ref.read(progressStoreProvider.future))
          .save(entry, expected: old);
      if (mounted) Navigator.of(context).pop();
    } on StaleProgressEdit {
      if (mounted) {
        setState(() => error = 'This entry changed. Please reopen it.');
      }
    } on FormatException {
      if (mounted) setState(() => error = 'Enter a positive number.');
    } on ArgumentError {
      if (mounted) {
        setState(
          () => error = 'Check the value and fill in all required fields.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not save. Your input is preserved; retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove() async {
    if (busy || widget.entry == null) return;
    final yes = await showFormaConfirmDialog(
      context: context,
      title: 'Delete entry?',
      message: 'This entry will be removed from your history.',
    );
    if (yes != true || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await (await ref.read(progressStoreProvider.future))
          .delete(widget.entry!);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not delete. Please reopen the entry.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.read(clockProvider).nowUtc().toLocal();
    final todayStr = diaryDate(now);
    final yesterdayStr = diaryDate(now.subtract(const Duration(days: 1)));
    final selectableKinds = [
      for (final k in ProgressKind.values)
        if (k != ProgressKind.weight || widget.entry?.kind == k) k,
    ];
    return PopScope(
      canPop: !busy,
      child: FormaSheetBody(
        title: widget.entry == null ? 'New entry' : 'Edit entry',
        action: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FormaButton(label: 'Save', loading: busy, onPressed: save),
            if (widget.entry != null) ...[
              const SizedBox(height: 10),
              FormaButton(
                label: 'Delete entry',
                secondary: true,
                destructive: true,
                leading: FormaIcon(
                  FormaSymbol.trash,
                  color: FormaPalette.of(context).errorText,
                ),
                onPressed: busy ? null : remove,
              ),
            ],
          ],
        ),
        child: AbsorbPointer(
          absorbing: busy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FormaSelect<ProgressKind>(
                label: 'Metric',
                value: kind,
                items: {for (final k in selectableKinds) k: k.label},
                onChanged: widget.entry != null
                    ? null
                    : (k) => setState(() {
                        kind = k;
                        error = null;
                        value.clear();
                      }),
              ),
              const SizedBox(height: 12),
              FormaChipRow(
                children: [
                  FormaChoiceChip(
                    label: 'Today',
                    selected: day == todayStr,
                    onTap: () => setState(() {
                      day = todayStr;
                      error = null;
                    }),
                  ),
                  FormaChoiceChip(
                    label: 'Yesterday',
                    selected: day == yesterdayStr,
                    onTap: () => setState(() {
                      day = yesterdayStr;
                      error = null;
                    }),
                  ),
                  FormaChoiceChip(
                    label: day != todayStr && day != yesterdayStr
                        ? formaDateLabel(day, now, withRelative: false)
                        : 'Pick date',
                    selected: day != todayStr && day != yesterdayStr,
                    onTap: () async {
                      final first = DateTime(2015);
                      final last = DateUtils.dateOnly(now);
                      final parsed = parseDay(day);
                      final initial = parsed.isBefore(first)
                          ? first
                          : parsed.isAfter(last)
                          ? last
                          : parsed;
                      final date = await showDatePicker(
                        context: context,
                        initialDate: initial,
                        firstDate: first,
                        lastDate: last,
                      );
                      if (date != null && mounted) {
                        setState(() {
                          day = diaryDate(date);
                          error = null;
                        });
                      }
                    },
                  ),
                ],
              ),
              if (kind == ProgressKind.other) ...[
                const SizedBox(height: 14),
                FormaField(
                  label: 'Measurement name',
                  controller: name,
                  onChanged: (_) {
                    if (error != null) setState(() => error = null);
                  },
                ),
              ],
              if (kind != ProgressKind.wellbeing) ...[
                const SizedBox(height: 14),
                QuantityControl(
                  label: 'Value, ${kind.unit}',
                  controller: value,
                  step: kind.scale ~/ 10,
                  scale: kind.scale,
                  minimum: 1,
                ),
              ],
              const SizedBox(height: 12),
              FormaField(
                label: kind == ProgressKind.wellbeing
                    ? 'Wellbeing'
                    : 'Note (optional)',
                hint: kind == ProgressKind.wellbeing
                    ? 'How are you feeling?'
                    : 'e.g., morning before breakfast',
                controller: note,
                minLines: 1,
                maxLines: 3,
                onChanged: (_) {
                  if (error != null) setState(() => error = null);
                },
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error!,
                    style: TextStyle(color: FormaPalette.of(context).errorText),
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
