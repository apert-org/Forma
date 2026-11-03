import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/tokens.dart';
import '../../workouts/application/catalog_provider.dart';
import '../../workouts/domain/exercise.dart';
import '../application/progress_provider.dart';
import '../domain/progress_analytics.dart';
import 'progress_read_state.dart';

class PersonalRecordsPage extends ConsumerStatefulWidget {
  const PersonalRecordsPage({super.key});

  @override
  ConsumerState<PersonalRecordsPage> createState() =>
      _PersonalRecordsPageState();
}

class _PersonalRecordsPageState extends ConsumerState<PersonalRecordsPage> {
  ResultKind? _filter;

  String _kindLabel(ResultKind kind) => switch (kind) {
    ResultKind.loadReps => 'Load',
    ResultKind.reps => 'Reps',
    ResultKind.duration => 'Duration',
    ResultKind.durationDistance => 'Distance',
    ResultKind.assistedReps => 'Assisted',
  };

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final now = ref.watch(clockProvider).nowUtc().toLocal();
    final state = progressReadState(ref, workouts: true);
    final records = ref.watch(personalRecordsProvider);
    final catalog = ref.watch(exerciseCatalogProvider).value;

    final availableKinds = <ResultKind>{
      for (final r in records) r.exercise.kind,
    }.toList();
    final activeFilter = _filter != null && availableKinds.contains(_filter)
        ? _filter
        : null;
    final filtered = activeFilter == null
        ? records
        : records.where((r) => r.exercise.kind == activeFilter).toList();

    void openExercise(PersonalRecord record) {
      if (catalog?.byId(record.exercise.key) == null) return;
      context.push(
        '/workouts/catalog/${Uri.encodeComponent(record.exercise.key)}',
      );
    }

    return FormaScaffold(
      title: 'Personal records',
      body:
          state ??
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              if (records.isEmpty)
                const FormaStatus(
                  kind: FormaStatusKind.empty,
                  message:
                      'No personal records yet. Log a set during a workout.',
                )
              else ...[
                if (availableKinds.length > 1) ...[
                  FormaSegmentBar<ResultKind?>(
                    items: {
                      null: 'All',
                      for (final kind in availableKinds) kind: _kindLabel(kind),
                    },
                    selected: activeFilter,
                    onSelected: (v) => setState(() => _filter = v),
                  ),
                  const SizedBox(height: 14),
                ],
                FormaCard(
                  onTap: catalog?.byId(filtered.first.exercise.key) == null
                      ? null
                      : () => openExercise(filtered.first),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Best result · ${_kindLabel(filtered.first.exercise.kind)}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: p.accentText),
                            ),
                          ),
                          if (catalog?.byId(filtered.first.exercise.key) !=
                              null)
                            FormaIcon(
                              FormaSymbol.next,
                              size: 18,
                              color: p.secondary,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        filtered.first.exerciseName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        filtered.first.metric,
                        style: Theme.of(context).textTheme.headlineLarge
                            ?.copyWith(fontFeatures: FormaText.figures),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${formatDayMonth(filtered.first.day, now: now)}${filtered.first.deltaText == null ? '' : ' · ${filtered.first.deltaText}'}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (filtered.length > 1) ...[
                  const SizedBox(height: 14),
                  FormaIsland(
                    child: Column(
                      children: [
                        for (var i = 1; i < filtered.length; i++) ...[
                          if (i > 1)
                            Divider(height: 1, thickness: 1, color: p.track),
                          Builder(
                            builder: (context) {
                              final record = filtered[i];
                              final dateLabel = formatDayMonth(
                                record.day,
                                now: now,
                              );
                              final sub = record.deltaText == null
                                  ? dateLabel
                                  : '$dateLabel · ${record.deltaText}';
                              final canOpen =
                                  catalog?.byId(record.exercise.key) != null;
                              if (canOpen) {
                                return FormaNavigationRow(
                                  title: record.exerciseName,
                                  subtitle: sub,
                                  value: record.metric,
                                  onTap: () => openExercise(record),
                                );
                              }
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: FormaFactRow(
                                  label: '${record.exerciseName}\n$sub',
                                  value: record.metric,
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 32),
              Text(
                'A personal record is saved automatically when a set exceeds your previous best for an exercise.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
    );
  }
}
