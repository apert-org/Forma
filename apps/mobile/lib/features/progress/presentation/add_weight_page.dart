import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/tokens.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../workouts/application/workout_provider.dart'
    show deviceZoneProvider;
import '../../workouts/domain/workout_plan.dart'
    show diaryDate, parseDay, parseQuantity, quantityText;
import '../application/progress_provider.dart';
import '../domain/progress_entry.dart';

class AddWeightPage extends StatelessWidget {
  const AddWeightPage({this.entry, super.key});
  final ProgressEntry? entry;
  @override
  Widget build(BuildContext context) =>
      _AddWeightHost(entry: entry, sheet: false);
}

class AddWeightSheet extends StatelessWidget {
  const AddWeightSheet({this.entry, super.key});
  final ProgressEntry? entry;
  @override
  Widget build(BuildContext context) =>
      _AddWeightHost(entry: entry, sheet: true);
}

class _AddWeightHost extends ConsumerStatefulWidget {
  const _AddWeightHost({required this.sheet, this.entry});
  final ProgressEntry? entry;
  final bool sheet;
  @override
  ConsumerState<_AddWeightHost> createState() => _AddWeightHostState();
}

class _AddWeightHostState extends ConsumerState<_AddWeightHost> {
  static const _tags = {
    '': 'Normal',
    'Fasted': 'Fasted',
    'After meal': 'After meal',
    'Evening': 'Evening',
  };

  late String day =
      widget.entry?.day ??
      diaryDate(ref.read(clockProvider).nowUtc().toLocal());
  late final TextEditingController amount;
  late final note = TextEditingController();
  String tag = '';
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    String initialAmount;
    if (widget.entry != null) {
      initialAmount = quantityText(
        widget.entry!.value,
        ProgressKind.weight.scale,
      );
    } else {
      final latestKg = ref.read(weightSummaryProvider).latestKg;
      final setup = ref.read(workoutSetupProvider).value;
      final setupWeight = setup?['weight'] ?? setup?['weight_kg'];
      final seedKg =
          latestKg ?? (setupWeight is num ? setupWeight.toDouble() : null);
      initialAmount = seedKg != null && seedKg > 0
          ? formaNumber(seedKg, decimals: 1)
          : '';
    }
    amount = TextEditingController(text: initialAmount)
      ..addListener(_clearError);

    var text = widget.entry?.note ?? '';
    for (final savedTag in ['Fasted', 'After meal', 'Evening']) {
      if (text == savedTag || text.startsWith('$savedTag · ')) {
        tag = savedTag;
        text = text
            .substring(savedTag.length)
            .replaceFirst(RegExp(r'^ · '), '');
        break;
      }
    }
    note.text = text;
  }

  void _clearError() {
    if (error != null && mounted) setState(() => error = null);
  }

  @override
  void dispose() {
    amount.removeListener(_clearError);
    amount.dispose();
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
      final value = parseQuantity(amount.text, ProgressKind.weight.scale);
      if (value == null || value <= 0) throw const FormatException();
      final store = await ref.read(progressStoreProvider.future);
      final local = parseDay(day).add(const Duration(hours: 12));
      final text = [
        if (tag.isNotEmpty) tag,
        if (note.text.trim().isNotEmpty) note.text.trim(),
      ].join(' · ');
      await store.save(
        ProgressEntry(
          id: widget.entry?.id ?? ref.read(idGeneratorProvider).next(),
          day: day,
          zoneId: widget.entry?.zoneId ?? await ref.read(deviceZoneProvider)(),
          offsetMinutes:
              widget.entry?.offsetMinutes ?? local.timeZoneOffset.inMinutes,
          kind: ProgressKind.weight,
          value: value,
          note: text.isEmpty ? null : text,
          revision: widget.entry?.revision ?? 0,
        ),
        expected: widget.entry,
      );
      if (mounted) Navigator.of(context).pop();
    } on FormatException {
      if (mounted) setState(() => error = 'Enter a weight greater than zero.');
    } on ArgumentError {
      if (mounted) setState(() => error = 'Check the weight value.');
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not save weight. Your input is preserved; retry or reopen the latest entry.',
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
      title: 'Delete weight entry?',
      message: 'This entry will be removed from your history and chart.',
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
        setState(
          () => error = 'Could not delete entry. Please reopen it and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final now = ref.read(clockProvider).nowUtc().toLocal();
    final todayStr = diaryDate(now);
    final yesterdayStr = diaryDate(now.subtract(const Duration(days: 1)));

    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuantityControl(
          label: 'Weight, kg',
          controller: amount,
          step: 100000,
          scale: ProgressKind.weight.scale,
          minimum: 1,
        ),
        const SizedBox(height: 6),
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
        const SizedBox(height: 14),
        Text(
          'Weigh-in condition',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        FormaSegmentBar<String>(
          items: _tags,
          selected: tag,
          onSelected: (v) => setState(() {
            tag = v;
            error = null;
          }),
        ),
        const SizedBox(height: 14),
        FormaField(
          label: 'Note (optional)',
          hint: 'e.g., after a morning run',
          controller: note,
          minLines: 1,
          maxLines: 3,
          onChanged: (_) => _clearError(),
        ),
        if (error != null) ...[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text(error!, style: TextStyle(color: p.errorText)),
          ),
        ],
      ],
    );

    final title = widget.entry == null ? 'Log weight' : 'Edit weight';
    if (widget.sheet) {
      return PopScope(
        canPop: !busy,
        child: FormaSheetBody(
          title: title,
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
                  leading: FormaIcon(FormaSymbol.trash, color: p.errorText),
                  onPressed: busy ? null : remove,
                ),
              ],
            ],
          ),
          child: AbsorbPointer(absorbing: busy, child: fields),
        ),
      );
    }

    return PopScope(
      canPop: !busy,
      child: FormaScaffold(
        title: title,
        headerAction: widget.entry == null
            ? null
            : FormaIconButton(
                symbol: FormaSymbol.trash,
                tooltip: 'Delete entry',
                destructive: true,
                onPressed: busy ? null : remove,
              ),
        bottomAction: FormaButton(
          label: 'Save',
          loading: busy,
          onPressed: save,
        ),
        body: AbsorbPointer(
          absorbing: busy,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [FormaIsland(child: fields)],
          ),
        ),
      ),
    );
  }
}
