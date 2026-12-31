import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../application/workout_provider.dart';
import '../domain/workout_plan.dart';
import 'workout_finish_page.dart';
import 'workout_frame.dart';

final workoutFactsProvider = FutureProvider.autoDispose
    .family<List<CompletedWorkoutSet>, String>((ref, id) async {
      final store = await ref.watch(workoutStoreProvider.future);
      return store.sessionFacts(id);
    });

class WorkoutSummaryPage extends ConsumerWidget {
  const WorkoutSummaryPage({required this.id, super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final library = ref.watch(workoutLibraryProvider);
    final facts = ref.watch(workoutFactsProvider(id));

    return library.when(
      loading: () => const WorkoutFrame(
        title: 'Summary',
        children: [
          FormaStatus(
            kind: FormaStatusKind.loading,
            message: 'Opening summary…',
          ),
        ],
      ),
      error: (_, _) => WorkoutFrame(
        title: 'Summary',
        children: [
          FormaStatus(
            kind: FormaStatusKind.error,
            message: 'Could not open workout.',
            action: FormaButton(
              label: 'Retry',
              secondary: true,
              onPressed: () => ref.invalidate(workoutLibraryProvider),
            ),
          ),
        ],
      ),
      data: (data) {
        final s = data.history.where((s) => s.id == id).firstOrNull;
        if (s == null) {
          return const WorkoutFrame(
            title: 'Summary',
            children: [
              FormaStatus(
                kind: FormaStatusKind.empty,
                message: 'Workout unavailable.',
              ),
            ],
          );
        }
        final statusLabel = workoutStatusLabel(s.status);

        return WorkoutFrame(
          title: 'Summary',
          action: FormaButton(
            label: 'Done',
            onPressed: () => context.go('/workouts'),
          ),
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: palette.tint,
                  borderRadius: BorderRadius.circular(FormaTokens.chipRadius),
                ),
                child: Text(
                  statusLabel,
                  style: text.labelMedium?.copyWith(
                    color: palette.accentText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            facts.when(
              loading: () => const FormaStatus(
                kind: FormaStatusKind.loading,
                message: 'Loading sets…',
              ),
              error: (_, _) => FormaStatus(
                kind: FormaStatusKind.error,
                message: 'Could not load completed sets.',
                action: FormaButton(
                  label: 'Retry',
                  secondary: true,
                  onPressed: () => ref.invalidate(workoutFactsProvider(id)),
                ),
              ),
              data: (all) {
                final progress = workoutSetProgress(s, all);
                final byExercise = <String, List<CompletedWorkoutSet>>{};
                for (final f in all) {
                  byExercise.putIfAbsent(f.exerciseId, () => []).add(f);
                }
                for (final list in byExercise.values) {
                  list.sort((a, b) => a.position.compareTo(b.position));
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WorkoutResultHeader(
                      session: s,
                      count: progress.completed,
                      durationMs: s.activeDurationMs,
                      tonnageMg: workoutTonnage(all),
                      incompleteTonnage: all.any((f) => f.incompleteLoad),
                    ),
                    if (s.difficulty != null || s.note?.isNotEmpty == true) ...[
                      const SizedBox(height: 16),
                      FormaIsland(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (s.difficulty != null)
                              Text(
                                'Feeling · ${s.difficulty}',
                                style: text.titleSmall,
                              ),
                            if (s.note?.isNotEmpty == true) ...[
                              if (s.difficulty != null)
                                const SizedBox(height: 6),
                              Text(s.note!, style: text.bodyMedium),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (all.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      for (final p in s.template.exercises)
                        if (byExercise.containsKey(p.id)) ...[
                          FormaIsland(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(p.exercise.name, style: text.titleSmall),
                                const SizedBox(height: 8),
                                for (final setFact in byExercise[p.id]!)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      children: [
                                        Text(
                                          'Set ${setFact.position + 1}',
                                          style: text.bodySmall?.copyWith(
                                            color: palette.secondary,
                                            fontFeatures: FormaText.figures,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            setFact.actual.summary(
                                              p.exercise.kind,
                                            ),
                                            textAlign: TextAlign.end,
                                            style: text.bodyMedium?.copyWith(
                                              fontWeight: FontWeight.w500,
                                              fontFeatures: FormaText.figures,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                    ],
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}
