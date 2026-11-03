import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/tokens.dart';
import '../application/progress_provider.dart';
import '../domain/progress_analytics.dart';
import '../domain/progress_entry.dart';
import 'progress_page.dart' show ProgressEntryEditor;
import 'progress_read_state.dart';
import 'progress_widgets.dart';

class MeasurementsPage extends ConsumerWidget {
  const MeasurementsPage({super.key});
  void editor(BuildContext context, [ProgressEntry? entry]) =>
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        sheetAnimationStyle: FormaMotion.overlayStyle(context),
        builder: (_) => ProgressEntryEditor(entry: entry),
      );
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = FormaPalette.of(context);
    final now = ref.watch(clockProvider).nowUtc().toLocal();
    final state = progressReadState(ref, entries: true);
    final weight = ref.watch(weightSummaryProvider);
    final measurements = ref.watch(bodyMeasurementsProvider);
    final wellbeing = ref.watch(wellbeingEntriesProvider);
    return FormaScaffold(
      title: 'Weight & measurements',
      headerAction: FormaIconButton(
        symbol: FormaSymbol.plus,
        tooltip: 'Log weight',
        onPressed: () => context.push('/progress/add-weight'),
      ),
      body:
          state ??
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              FormaIsland(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Current weight',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              if (weight.deltaText != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  weight.previousDay != null
                                      ? '${weight.deltaText!} · since ${formatDayMonth(weight.previousDay!, now: now)}'
                                      : weight.deltaText!,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          weight.latestKg == null
                              ? 'No entries'
                              : '${formaNumber(weight.latestKg, decimals: 1)} kg',
                          textAlign: TextAlign.right,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontFeatures: FormaText.figures),
                        ),
                      ],
                    ),
                    if (weight.points.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      FormaWeightChart(
                        points: weight.points,
                        height: 112,
                        detailed: true,
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      FormaButton(
                        label: 'Log weight',
                        secondary: true,
                        borderWidth: 1.0,
                        leading: const FormaIcon(FormaSymbol.plus),
                        onPressed: () => context.push('/progress/add-weight'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FormaIsland(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Body measurements',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 12),
                    FormaButton(
                      label: 'Add measurement',
                      leading: const FormaIcon(FormaSymbol.plus),
                      secondary: true,
                      borderWidth: 1.0,
                      onPressed: () => editor(context),
                    ),
                    const SizedBox(height: 12),
                    if (measurements.isEmpty)
                      Text(
                        'No measurements yet',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    for (var i = 0; i < measurements.length; i++) ...[
                      if (i > 0)
                        Divider(height: 1, thickness: 1, color: p.track),
                      Builder(
                        builder: (context) {
                          final m = measurements[i];
                          return FormaNavigationRow(
                            title: m.title,
                            subtitle:
                                m.deltaText ?? formatDayMonth(m.day, now: now),
                            value:
                                '${formaNumber(m.currentCm, decimals: 1)} cm',
                            onTap: () {
                              final entry = ref
                                  .read(progressEntriesProvider)
                                  .value
                                  ?.where((e) => e.id == m.id)
                                  .firstOrNull;
                              if (entry != null) editor(context, entry);
                            },
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              if (wellbeing.isNotEmpty) ...[
                const SizedBox(height: 14),
                FormaIsland(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Wellbeing notes',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 12),
                      for (var i = 0; i < wellbeing.length; i++) ...[
                        if (i > 0)
                          Divider(height: 1, thickness: 1, color: p.track),
                        FormaNavigationRow(
                          title: formatDayMonth(wellbeing[i].day, now: now),
                          subtitle: wellbeing[i].note ?? 'Wellbeing note',
                          onTap: () => editor(context, wellbeing[i]),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FormaIsland(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Weight history',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 12),
                    if (weight.historyDesc.isEmpty)
                      Text(
                        'No weight entries yet',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    for (var i = 0; i < weight.historyDesc.length; i++) ...[
                      if (i > 0)
                        Divider(height: 1, thickness: 1, color: p.track),
                      Builder(
                        builder: (context) {
                          final point = weight.historyDesc[i];
                          return FormaNavigationRow(
                            title: formatDayMonth(point.day, now: now),
                            subtitle: point.note,
                            value: '${formaNumber(point.kg, decimals: 1)} kg',
                            onTap: () {
                              final entry = ref
                                  .read(progressEntriesProvider)
                                  .value
                                  ?.where((e) => e.id == point.id)
                                  .firstOrNull;
                              if (entry != null) {
                                context.push(
                                  '/progress/add-weight',
                                  extra: entry,
                                );
                              }
                            },
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
    );
  }
}
