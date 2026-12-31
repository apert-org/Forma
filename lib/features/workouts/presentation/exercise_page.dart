import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../application/workout_provider.dart';
import '../domain/workout_plan.dart';
import 'add_to_program_sheet.dart';

class ExercisePage extends ConsumerWidget {
  const ExercisePage({
    required this.id,
    this.picking = false,
    this.allowAdd = true,
    super.key,
  });
  final String id;
  final bool picking;
  final bool allowAdd;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(exerciseCatalogProvider)
      .when(
        loading: () => const _ExerciseLayout(
          title: 'Exercise',
          children: [
            FormaStatus(
              kind: FormaStatusKind.loading,
              message: 'Loading exercise…',
            ),
          ],
        ),
        error: (_, _) => _ExerciseLayout(
          title: 'Exercise',
          children: [
            FormaStatus(
              kind: FormaStatusKind.error,
              message: 'Could not open catalog.',
              action: FormaButton(
                label: 'Retry',
                onPressed: () => ref.invalidate(exerciseCatalogProvider),
              ),
            ),
          ],
        ),
        data: (catalog) {
          final exercise = catalog.byId(id);
          if (exercise == null) {
            return const _ExerciseLayout(
              title: 'Exercise not found',
              children: [
                FormaStatus(
                  kind: FormaStatusKind.empty,
                  message: 'Return to the catalog and choose an exercise.',
                ),
              ],
            );
          }
          return _ExerciseLayout(
            title: exercise.name,
            headerAction: FavoriteExerciseButton(exerciseKey: exercise.key),
            action: picking
                ? FormaButton(
                    label: 'Add exercise',
                    onPressed: () =>
                        context.pop(ExerciseSnapshot.catalog(exercise)),
                  )
                : allowAdd
                ? AddExerciseButton(
                    exercise: ExerciseSnapshot.catalog(exercise),
                  )
                : null,
            children: [
              Text(
                exercise.muscles.first,
                style: Theme.of(context).textTheme.titleSmall!
                    .copyWith(color: FormaPalette.of(context).accentText),
              ),
              if (exercise.muscles.length > 1) ...[
                const SizedBox(height: 4),
                Text(
                  'Also works: ${exercise.muscles.skip(1).join(', ').toLowerCase()}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: FormaTokens.islandPadding),
              FormaReveal(
                order: 0,
                child: ExerciseIllustration(exercise: exercise),
              ),
              const SizedBox(height: FormaTokens.islandGap),
              FormaReveal(
                order: 1,
                child: FormaIsland(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final facts = [
                        _ExerciseFact(
                          label: 'Equipment',
                          value: exercise.equipment,
                        ),
                        _ExerciseFact(
                          label: 'Tracks',
                          value: resultLabels[exercise.resultKind]!,
                        ),
                      ];
                      if (MediaQuery.textScalerOf(context).scale(14) > 21 ||
                          constraints.maxWidth < 280) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            facts[0],
                            const SizedBox(height: FormaTokens.tileGap),
                            facts[1],
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: facts[0]),
                          const SizedBox(width: FormaTokens.tileGap),
                          Expanded(child: facts[1]),
                        ],
                      );
                    },
                  ),
                ),
              ),
              if (exercise.resultKind == ResultKind.assistedReps) ...[
                const SizedBox(height: FormaTokens.rowGap),
                Text(
                  'Assistance weight is recorded as a positive number. More counterweight makes the movement easier.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: FormaTokens.islandGap),
              FormaReveal(
                order: 2,
                child: _ExerciseInstructions(
                  key: ValueKey(exercise.key),
                  exercise: exercise,
                ),
              ),
            ],
          );
        },
      );
}

class _ExerciseFact extends StatelessWidget {
  const _ExerciseFact({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 4),
      Text(value, style: Theme.of(context).textTheme.titleSmall),
    ],
  );
}

class _ExerciseInstructions extends StatefulWidget {
  const _ExerciseInstructions({required this.exercise, super.key});
  final Exercise exercise;
  @override
  State<_ExerciseInstructions> createState() => _ExerciseInstructionsState();
}

class _ExerciseInstructionsState extends State<_ExerciseInstructions> {
  bool errors = false;
  @override
  Widget build(BuildContext context) {
    final exercise = widget.exercise;
    final steps =
        (errors ? exercise.commonErrors : exercise.technique)
            ?.split(errors ? RegExp(r';\s*') : RegExp(r'(?<=[.!?])\s+'))
            .where((text) => text.trim().isNotEmpty)
            .toList() ??
        [];
    final p = FormaPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormaSegmentBar<bool>(
          items: const {false: 'Technique', true: 'Mistakes'},
          selected: errors,
          onSelected: (value) => setState(() => errors = value),
        ),
        const SizedBox(height: FormaTokens.islandGap),
        FormaIsland(
          child: FormaAnimatedSize(
            alignment: Alignment.topCenter,
            duration: FormaMotion.duration(context, FormaMotion.press),
            curve: FormaMotion.curve,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    errors ? 'Common mistakes' : 'How to perform',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: FormaTokens.islandPadding),
                for (var i = 0; i < steps.length; i++) ...[
                  if (i > 0) const SizedBox(height: FormaTokens.islandGap),
                  Semantics(
                    label: errors ? steps[i] : 'Step ${i + 1}. ${steps[i]}',
                    excludeSemantics: true,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 32,
                          child: Text(
                            errors ? '—' : '${i + 1}',
                            style: Theme.of(context).textTheme.labelLarge!
                                .copyWith(
                                  color: errors ? p.secondary : p.accentText,
                                  fontFeatures: FormaText.figures,
                                ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            steps[i],
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (steps.isEmpty) const Text('No description available.'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class ExerciseIllustration extends StatefulWidget {
  const ExerciseIllustration({required this.exercise, super.key});
  final Exercise exercise;
  @override
  State<ExerciseIllustration> createState() => _ExerciseIllustrationState();
}

class _ExerciseIllustrationState extends State<ExerciseIllustration> {
  bool playing = false;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final animate = playing && !reduced;

    final image = Image(
      image: AssetImage(
        animate ? widget.exercise.animation : widget.exercise.image,
      ),
      gaplessPlayback: true,
      fit: BoxFit.contain,
      semanticLabel: '${widget.exercise.name} illustration',
      errorBuilder: (_, _, _) => const Center(
        child: Text(
          'Illustration unavailable',
          style: TextStyle(color: FormaTokens.onMedia),
          textAlign: TextAlign.center,
        ),
      ),
    );

    return FormaIsland(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: FormaTokens.mediaSurface,
                    child: reduced
                        ? image
                        : InkWell(
                            onTap: () => setState(() => playing = !playing),
                            child: image,
                          ),
                  ),
                  if (!reduced)
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Semantics(
                        button: true,
                        label: animate ? 'Pause animation' : 'Play animation',
                        child: FormaPress(
                          child: Material(
                            color: palette.surface.withValues(alpha: 0.9),
                            shape: StadiumBorder(
                              side: BorderSide(
                                color: palette.overlayHairline,
                                width: 0.75,
                              ),
                            ),
                            child: InkWell(
                              customBorder: const StadiumBorder(),
                              onTap: () => setState(() => playing = !playing),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minWidth: 44,
                                  minHeight: 44,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      FormaIcon(
                                        animate
                                            ? FormaSymbol.pause
                                            : FormaSymbol.play,
                                        size: 16,
                                        color: palette.accentText,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        animate ? 'Pause' : 'Play',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(
                                              color: palette.text,
                                              fontWeight: FontWeight.w600,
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
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExerciseLayout extends StatelessWidget {
  const _ExerciseLayout({
    required this.title,
    required this.children,
    this.action,
    this.headerAction,
  });
  final Widget? action, headerAction;
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => FormaScaffold(
    title: title,
    titleKey: const ValueKey('exercise-title'),
    headerAction: headerAction,
    bottomAction: action,
    body: ListView(
      key: const PageStorageKey('exercise-details'),
      padding: const EdgeInsets.fromLTRB(
        FormaTokens.screenPadding,
        8,
        FormaTokens.screenPadding,
        FormaTokens.islandPadding,
      ),
      children: [...children],
    ),
  );
}
