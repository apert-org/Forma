import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../core/time/clock.dart';
import '../../../design_system/design_system.dart';
import '../application/workout_provider.dart';
import '../domain/workout_plan.dart';

class FavoriteExerciseButton extends ConsumerStatefulWidget {
  const FavoriteExerciseButton({required this.exerciseKey, super.key});
  final String exerciseKey;
  @override
  ConsumerState<FavoriteExerciseButton> createState() =>
      _FavoriteExerciseButtonState();
}

class _FavoriteExerciseButtonState
    extends ConsumerState<FavoriteExerciseButton> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final library = ref.watch(workoutLibraryProvider);
    final selected =
        library.value?.favorites.contains(widget.exerciseKey) ?? false;
    return Semantics(
      toggled: selected,
      child: FormaIconButton(
        symbol: FormaSymbol.favorite,
        selected: selected,
        tooltip: selected ? 'Remove from favorites' : 'Add to favorites',
        onPressed: busy || !library.hasValue
            ? null
            : () async {
                setState(() => busy = true);
                try {
                  await (await ref.read(workoutStoreProvider.future))
                      .setFavorite(widget.exerciseKey, !selected);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      const SnackBar(
                        content: Text('Could not update favorites.'),
                      ),
                    );
                  }
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
      ),
    );
  }
}

class AddExerciseButton extends ConsumerStatefulWidget {
  const AddExerciseButton({
    required this.exercise,
    this.compact = false,
    super.key,
  });
  final ExerciseSnapshot exercise;
  final bool compact;
  @override
  ConsumerState<AddExerciseButton> createState() => _AddExerciseButtonState();
}

class _AddExerciseButtonState extends ConsumerState<AddExerciseButton> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    Future<void> add() async {
      if (busy) return;
      setState(() => busy = true);
      await addExercisesToProgram(context, ref, [widget.exercise]);
      if (mounted) setState(() => busy = false);
    }

    return widget.compact
        ? FormaIconButton(
            symbol: FormaSymbol.plus,
            tooltip: 'Add ${widget.exercise.name}',
            onPressed: busy ? null : add,
          )
        : FormaButton(
            label: 'Add to program',
            loading: busy,
            secondary: true,
            onPressed: add,
          );
  }
}

Future<bool> addExercisesToProgram(
  BuildContext context,
  WidgetRef ref,
  List<ExerciseSnapshot> exercises,
) async {
  final library = ref.read(workoutLibraryProvider).asData?.value;
  if (library == null || exercises.isEmpty) return false;

  if (library.programs.isEmpty) {
    await context.push('/workouts/editor', extra: exercises);
    return true;
  }

  final initialProgram = library.selectedProgramId != null
      ? (library.programs
                .where((p) => p.id == library.selectedProgramId)
                .firstOrNull ??
            library.programs.first)
      : library.programs.first;

  var chosenProgramId = initialProgram.id;
  var chosenDay =
      initialProgram.current.sessions
          .expand((s) => s.weekdays)
          .where((d) => d >= 1 && d <= 7)
          .firstOrNull ??
      ref.read(clockProvider).nowUtc().toLocal().weekday;

  final result = await showModalBottomSheet<({String programId, int day})>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    sheetAnimationStyle: FormaMotion.overlayStyle(context),
    builder: (sheetCtx) => StatefulBuilder(
      builder: (sheetCtx, update) {
        final palette = FormaPalette.of(sheetCtx);
        final text = Theme.of(sheetCtx).textTheme;
        final activeProgram = library.programs
            .where((p) => p.id == chosenProgramId)
            .firstOrNull;
        final occupiedDays = activeProgram == null
            ? <int>{}
            : activeProgram.current.sessions
                  .expand((s) => s.weekdays)
                  .where((d) => d >= 1 && d <= 7)
                  .toSet();
        final existingSession = activeProgram?.current.sessions
            .where((s) => s.weekdays.contains(chosenDay))
            .firstOrNull;

        return FormaSheetBody(
          title: 'Add to program',
          action: FormaButton(
            label: 'Add to ${formaWeekdays[chosenDay - 1]}',
            onPressed: activeProgram == null
                ? null
                : () => Navigator.of(
                    sheetCtx,
                    rootNavigator: true,
                  ).pop((programId: activeProgram.id, day: chosenDay)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                exerciseCount(exercises.length),
                style: text.bodySmall?.copyWith(color: palette.secondary),
              ),
              const SizedBox(height: 12),
              for (final p in library.programs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FormaButton(
                    label: p.current.title,
                    secondary: chosenProgramId != p.id,
                    compact: true,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      update(() => chosenProgramId = p.id);
                    },
                  ),
                ),
              FormaButton(
                label: 'New program',
                secondary: true,
                compact: true,
                leading: const FormaIcon(FormaSymbol.plus, size: 18),
                onPressed: () => Navigator.of(
                  sheetCtx,
                  rootNavigator: true,
                ).pop((programId: 'new', day: chosenDay)),
              ),
              const SizedBox(height: 18),
              Text('Program day', style: text.titleSmall),
              const SizedBox(height: 8),
              FormaWeekdayPicker(
                selected: {chosenDay},
                marked: occupiedDays,
                onSelected: (day) {
                  HapticFeedback.selectionClick();
                  update(() => chosenDay = day);
                },
              ),
              const SizedBox(height: 10),
              Text(
                existingSession == null
                    ? '${formaWeekdays[chosenDay - 1]}: open day'
                    : '${formaWeekdays[chosenDay - 1]}: ${exerciseCount(existingSession.exercises.length)} already',
                style: text.bodySmall?.copyWith(color: palette.secondary),
              ),
            ],
          ),
        );
      },
    ),
  );

  if (result == null || !context.mounted) return false;
  if (result.programId == 'new') {
    await context.push('/workouts/editor', extra: exercises);
    return true;
  }

  final program = library.programs
      .where((p) => p.id == result.programId)
      .firstOrNull;
  if (program == null) return false;

  final day = result.day;
  final ids = ref.read(idGeneratorProvider);
  final original =
      program.current.sessions
          .where((s) => s.weekdays.contains(day))
          .firstOrNull ??
      SessionTemplate(
        id: ids.next(),
        title: formaWeekdays[day - 1],
        weekdays: [day],
        exercises: [],
      );
  try {
    final today = diaryDate(ref.read(clockProvider).nowUtc().toLocal());
    final effectiveFrom = today.compareTo(program.current.effectiveFrom) < 0
        ? program.current.effectiveFrom
        : today;
    final store = await ref.read(workoutStoreProvider.future);
    await store.saveProgram(
      id: program.id,
      expectedRevision: program.localRevision,
      standalone: program.standalone,
      title: program.current.title,
      effectiveFrom: effectiveFrom,
      sessions: replaceTrainingDay(
        program.current.sessions,
        day,
        SessionTemplate(
          id: original.weekdays.length > 1 ? ids.next() : original.id,
          title: original.title,
          weekdays: [day],
          exercises: [
            ...original.exercises,
            for (final e in exercises)
              Prescription(
                id: ids.next(),
                exercise: e,
                sets: [PlannedSet.defaultFor(e.kind)],
                restMs: original.exercises.firstOrNull?.restMs ?? 90000,
              ),
          ],
        ),
      ),
    );
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            'Added to "${program.current.title}" (${formaWeekdays[day - 1]})',
          ),
        ),
      );
    }
    return true;
  } catch (_) {
    if (context.mounted) {
      await showFormaSheet<void>(
        context: context,
        title: 'Could not add',
        child: const Text(
          'Reopen the latest version of the program and try again. Other days were kept.',
        ),
        action: FormaButton(
          label: 'Close',
          secondary: true,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      );
    }
    return false;
  }
}

/// Use the catalog's complete description from every workout surface.
Future<void> showWorkoutExercise(
  BuildContext context,
  ExerciseSnapshot snapshot, {
  bool allowAdd = true,
}) async {
  if (snapshot.key.startsWith('workout-guide:')) {
    await context.push(
      '/workouts/catalog/${Uri.encodeComponent(snapshot.key)}',
      extra: {'allowAdd': allowAdd},
    );
  } else {
    await showFormaSheet<void>(
      context: context,
      title: snapshot.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            [
              snapshot.equipment,
              ...snapshot.muscles,
            ].where((s) => s.isNotEmpty).join(' · '),
          ),
          const SizedBox(height: 16),
          Text(
            snapshot.technique.isEmpty
                ? 'No description added'
                : snapshot.technique,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FavoriteExerciseButton(exerciseKey: snapshot.key),
              if (allowAdd)
                AddExerciseButton(exercise: snapshot, compact: true),
            ],
          ),
          const SizedBox(height: 12),
          FormaButton(
            label: 'Edit exercise',
            secondary: true,
            leading: const FormaIcon(FormaSymbol.edit),
            onPressed: () {
              Navigator.of(context, rootNavigator: true).pop();
              context.push('/workouts/custom', extra: snapshot);
            },
          ),
        ],
      ),
    );
  }
}
