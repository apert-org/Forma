import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/progress.dart';
import '../../../design_system/tokens.dart';
import '../../workouts/application/workout_provider.dart'
    show deviceZoneProvider;
import '../../workouts/domain/workout_plan.dart'
    show parseQuantity, quantityText;
import '../application/nutrition_diary_provider.dart';
import '../domain/nutrition_diary.dart';

final waterDayProvider = StreamProvider.autoDispose
    .family<DayNutritionSummary, String>(
      (ref, date) => ref
          .watch(nutritionDiaryStoreProvider.future)
          .asStream()
          .asyncExpand((store) => store.watchDay(date)),
      retry: (_, _) => null,
    );

Future<void> showWaterSheet(BuildContext context, String date) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      sheetAnimationStyle: FormaMotion.overlayStyle(context),
      builder: (_) => _WaterSheet(date: date),
    );

class QuickWaterButton extends ConsumerStatefulWidget {
  const QuickWaterButton({required this.date, super.key});
  final String date;
  @override
  ConsumerState<QuickWaterButton> createState() => _QuickWaterButtonState();
}

class _QuickWaterButtonState extends ConsumerState<QuickWaterButton> {
  bool busy = false;

  Future<void> _addQuick() async {
    if (busy) return;
    HapticFeedback.lightImpact();
    setState(() => busy = true);
    try {
      final store = await ref.read(nutritionDiaryStoreProvider.future);
      final zone = await ref.read(deviceZoneProvider)();
      if (!mounted) return;
      await store.addWater(
        diaryDate: widget.date,
        zoneId: zone,
        offsetMinutes: ref
            .read(clockProvider)
            .nowUtc()
            .toLocal()
            .timeZoneOffset
            .inMinutes,
        volumeMl: 250,
      );
      if (!mounted) return;
      ref.invalidate(todayNutritionSummaryProvider);
      ref.invalidate(currentNutritionSummaryProvider);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(const SnackBar(content: Text('Could not log water.')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: 'Add 250 ml water',
      child: Tooltip(
        message: 'Add 250 ml water',
        child: FormaPress(
          enabled: !busy,
          child: Material(
            color: palette.inset,
            shape: StadiumBorder(
              side: BorderSide(color: palette.overlayHairline, width: 0.75),
            ),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: busy ? null : _addQuick,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40, minWidth: 68),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const FormaIcon(
                        FormaSymbol.plus,
                        size: 16,
                        color: FormaTokens.water,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '250',
                        style: text.labelLarge?.copyWith(
                          color: palette.text,
                          fontFeatures: FormaText.figures,
                        ),
                      ),
                    ],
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

class _WaterSheet extends ConsumerStatefulWidget {
  const _WaterSheet({required this.date});
  final String date;
  @override
  ConsumerState<_WaterSheet> createState() => _WaterSheetState();
}

class _WaterSheetState extends ConsumerState<_WaterSheet> {
  static const _presets = [150, 250, 350, 500];
  final amount = TextEditingController(text: '250');
  bool busy = false;
  String? error;
  DiaryWaterEntry? editing;

  @override
  void initState() {
    super.initState();
    amount.addListener(_onAmountChanged);
  }

  void _onAmountChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    amount.removeListener(_onAmountChanged);
    amount.dispose();
    super.dispose();
  }

  String _formatEntryTime(DiaryWaterEntry entry) {
    final utc = DateTime.tryParse(entry.recordedAt)?.toUtc();
    if (utc == null) return '';
    final local = utc.add(Duration(minutes: entry.offsetMinutes));
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> act({DiaryWaterEntry? remove}) async {
    if (busy) return;
    if (remove != null) {
      final yes = await showFormaConfirmDialog(
        context: context,
        title: 'Delete water?',
        message: 'This entry will be removed from the day.',
      );
      if (yes != true || !mounted) return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      int? volume;
      if (remove == null) {
        final raw = amount.text.trim();
        if (!RegExp(r'^\d+$').hasMatch(raw)) {
          throw const FormatException();
        }
        volume = parseQuantity(raw, 1);
        if (volume == null || volume <= 0 || volume > 100000) {
          throw const FormatException();
        }
      }
      final store = await ref.read(nutritionDiaryStoreProvider.future);
      if (remove != null) {
        await store.changeWater(remove, remove: true);
      } else if (editing != null) {
        await store.changeWater(editing!, volumeMl: volume);
      } else {
        final zone = await ref.read(deviceZoneProvider)();
        if (!mounted) return;
        await store.addWater(
          diaryDate: widget.date,
          zoneId: zone,
          offsetMinutes: ref
              .read(clockProvider)
              .nowUtc()
              .toLocal()
              .timeZoneOffset
              .inMinutes,
          volumeMl: volume!,
        );
      }
      if (!mounted) return;
      ref.invalidate(todayNutritionSummaryProvider);
      ref.invalidate(currentNutritionSummaryProvider);
      if (mounted) {
        setState(() {
          editing = null;
          amount.text = '250';
        });
      }
    } on FormatException {
      if (mounted) {
        setState(() => error = 'Enter a whole volume from 1 to 100,000 ml.');
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Could not update water. Reopen the latest entry and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.read(clockProvider).nowUtc().toLocal();
    final dayAsync = ref.watch(waterDayProvider(widget.date));

    return PopScope(
      canPop: !busy,
      child: FormaSheetBody(
        title: 'Water · ${formaDateLabel(widget.date, now)}',
        action: FormaActionGroup(
          labels: [
            editing == null ? 'Add water' : 'Save volume',
            if (editing != null) 'Cancel',
          ],
          children: [
            FormaButton(
              label: editing == null ? 'Add water' : 'Save volume',
              loading: busy,
              onPressed: () => act(),
            ),
            if (editing != null)
              FormaButton(
                label: 'Cancel',
                secondary: true,
                onPressed: busy
                    ? null
                    : () => setState(() {
                        editing = null;
                        amount.text = '250';
                      }),
              ),
          ],
        ),
        child: AbsorbPointer(
          absorbing: busy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              dayAsync.when(
                loading: () =>
                    const FormaDelayedReveal(child: Text('Loading water…')),
                error: (_, _) => FormaButton(
                  label: 'Retry',
                  onPressed: () =>
                      ref.invalidate(waterDayProvider(widget.date)),
                ),
                data: (day) {
                  final target = day.target;
                  final progress = target != null && target.waterMl > 0
                      ? (day.waterMl / target.waterMl).clamp(0.0, 1.0)
                      : null;
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.inset,
                      borderRadius: BorderRadius.circular(
                        FormaTokens.fieldRadius,
                      ),
                      border: Border.all(color: palette.hairline, width: 0.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [
                            Text(
                              day.waterEntries.isEmpty
                                  ? 'Today: —'
                                  : 'Logged ${formaNumber(day.waterMl, decimals: 0)} ml',
                              style: text.titleSmall?.copyWith(
                                fontFeatures: FormaText.figures,
                              ),
                            ),
                            if (target != null && target.waterMl > 0)
                              Text(
                                'target ${formaNumber(target.waterMl / 1000)} L',
                                style: text.bodySmall?.copyWith(
                                  color: palette.secondary,
                                  fontFeatures: FormaText.figures,
                                ),
                              ),
                          ],
                        ),
                        if (target != null && target.waterMl > 0) ...[
                          const SizedBox(height: 8),
                          FormaProgressBar(
                            value: day.waterEntries.isEmpty ? null : progress,
                            label: 'Water',
                            color: FormaTokens.water,
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              QuantityControl(
                label: 'Volume, ml',
                controller: amount,
                step: 50,
                scale: 1,
                minimum: 1,
                maximum: 100000,
              ),
              FormaChipRow(
                children: [
                  for (final preset in _presets)
                    FormaChoiceChip(
                      label: '$preset',
                      selected: amount.text.trim() == '$preset',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        amount.text = '$preset';
                      },
                    ),
                ],
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error!,
                    style: TextStyle(color: palette.errorText),
                  ),
                ),
              ],
              if (dayAsync.hasValue &&
                  dayAsync.value!.waterEntries.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Entries for the day',
                  style: text.bodySmall?.copyWith(color: palette.secondary),
                ),
                const SizedBox(height: 8),
                for (final entry in dayAsync.value!.waterEntries) ...[
                  FormaPress(
                    child: Material(
                      color: palette.inset,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          FormaTokens.fieldRadius,
                        ),
                        side: BorderSide(color: palette.hairline, width: 0.5),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          FormaTokens.fieldRadius,
                        ),
                        onTap: () => setState(() {
                          editing = entry;
                          amount.text = quantityText(entry.volumeMl, 1);
                          error = null;
                        }),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: editing?.id == entry.id
                                  ? Border(
                                      left: BorderSide(
                                        color: palette.accentText,
                                        width: 2.5,
                                      ),
                                    )
                                  : null,
                            ),
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: editing?.id == entry.id ? 10 : 0,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${formaNumber(entry.volumeMl, decimals: 0)} ml',
                                          style: text.titleSmall?.copyWith(
                                            color: editing?.id == entry.id
                                                ? palette.accentText
                                                : palette.text,
                                            fontFeatures: FormaText.figures,
                                          ),
                                        ),
                                        if (_formatEntryTime(entry)
                                            .isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            _formatEntryTime(entry),
                                            style: text.bodySmall?.copyWith(
                                              color: palette.secondary,
                                              fontFeatures: FormaText.figures,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  FormaIconButton(
                                    symbol: FormaSymbol.trash,
                                    tooltip: 'Delete ${entry.volumeMl} ml',
                                    destructive: true,
                                    tonal: false,
                                    onPressed: () => act(remove: entry),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
