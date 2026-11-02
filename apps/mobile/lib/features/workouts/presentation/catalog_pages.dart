import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/motion.dart';
import '../../../design_system/tokens.dart';
import '../application/catalog_provider.dart';
import '../application/workout_provider.dart';
import '../data/exercise_catalog.dart';
import '../domain/exercise.dart';
import '../domain/workout_plan.dart';
import 'workout_pages.dart' show weekdayNames;

class CatalogPage extends ConsumerStatefulWidget {
  const CatalogPage({this.picking = false, super.key});
  final bool picking;
  @override
  ConsumerState<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends ConsumerState<CatalogPage> {
  final search = TextEditingController();
  final scroll = ScrollController();
  Set<String> muscles = {}, equipment = {};
  final selected = <String, ExerciseSnapshot>{};
  bool selecting = true;
  bool favoritesOnly = false, adding = false;

  @override
  void dispose() {
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  void changed() {
    setState(() {});
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  bool _matchesCustom(
    ExerciseSnapshot own,
    String query,
    Set<String> m,
    Set<String> eq,
  ) {
    final normalized = normalizeExerciseText(query).trim();
    final haystack = normalizeExerciseText(
      '${own.name} ${own.equipment} ${own.muscles.join(' ')}',
    );
    final wordsOk =
        normalized.isEmpty ||
        normalized
            .split(RegExp(r'\s+'))
            .every((word) => haystack.contains(word));
    return wordsOk &&
        (m.isEmpty || own.muscles.any(m.contains)) &&
        (eq.isEmpty || eq.contains(own.equipment));
  }

  int _countResults(
    ExerciseCatalog catalog,
    WorkoutLibrary? data,
    Set<String> m,
    Set<String> eq,
  ) {
    final favorites = data?.favorites ?? <String>{};
    final shared = catalog
        .search(search.text)
        .where(
          (e) =>
              (m.isEmpty || e.muscles.any(m.contains)) &&
              (eq.isEmpty || eq.contains(e.equipment)),
        );
    var count = 0;
    for (final own in data?.customExercises ?? <ExerciseSnapshot>[]) {
      if (_matchesCustom(own, search.text, m, eq) &&
          (!favoritesOnly || favorites.contains(own.key))) {
        count++;
      }
    }
    for (final e in shared) {
      if (!favoritesOnly || favorites.contains(e.key)) count++;
    }
    return count;
  }

  Future<void> filters(ExerciseCatalog catalog, WorkoutLibrary? data) async {
    FocusScope.of(context).unfocus();
    var selectedMuscles = {...muscles}, selectedEquipment = {...equipment};
    final result =
        await showModalBottomSheet<
          ({Set<String> muscles, Set<String> equipment})
        >(
          context: context,
          isScrollControlled: true,
          useRootNavigator: true,
          useSafeArea: true,
          sheetAnimationStyle: FormaMotion.overlayStyle(context),
          builder: (sheetCtx) => StatefulBuilder(
            builder: (sheetCtx, update) {
              final count = _countResults(
                catalog,
                data,
                selectedMuscles,
                selectedEquipment,
              );
              return FormaSheetBody(
                title: 'Filters',
                action: FormaButton(
                  label: 'Show · $count',
                  onPressed: () =>
                      Navigator.of(sheetCtx, rootNavigator: true).pop((
                        muscles: selectedMuscles,
                        equipment: selectedEquipment,
                      )),
                ),
                child: _CatalogFilters(
                  catalog: catalog,
                  muscles: selectedMuscles,
                  equipment: selectedEquipment,
                  onChanged: (m, e) => update(() {
                    selectedMuscles = {...m};
                    selectedEquipment = {...e};
                  }),
                ),
              );
            },
          ),
        );
    if (!mounted || result == null) return;
    muscles = result.muscles;
    equipment = result.equipment;
    changed();
  }

  void toggle(ExerciseSnapshot e) {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    setState(() {
      selected.containsKey(e.key)
          ? selected.remove(e.key)
          : selected[e.key] = e;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(exerciseCatalogProvider);
    final catalog = state.asData?.value;
    final library = ref.watch(workoutLibraryProvider);
    final data = library.value;
    final palette = FormaPalette.of(context);
    final favorites = data?.favorites ?? <String>{};
    final customExercises = data?.customExercises ?? <ExerciseSnapshot>[];
    final shared =
        catalog
            ?.search(search.text)
            .where(
              (e) =>
                  (muscles.isEmpty || e.muscles.any(muscles.contains)) &&
                  (equipment.isEmpty || equipment.contains(e.equipment)),
            )
            .toList() ??
        <Exercise>[];
    final results =
        <({ExerciseSnapshot snapshot, Exercise? source})>[
              for (final own in customExercises)
                if (_matchesCustom(own, search.text, muscles, equipment))
                  (snapshot: own, source: null),
              for (final exercise in shared)
                (
                  snapshot: ExerciseSnapshot.catalog(exercise),
                  source: exercise,
                ),
            ]
            .where((e) => !favoritesOnly || favorites.contains(e.snapshot.key))
            .toList();
    final filterCount = muscles.length + equipment.length;
    final totalDenominator =
        (catalog?.exercises.length ?? 0) + customExercises.length;

    return Scaffold(
      backgroundColor: palette.background,
      resizeToAvoidBottomInset: true,
      bottomNavigationBar: selected.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  FormaTokens.screenPadding,
                  FormaTokens.screenPadding,
                  FormaTokens.screenPadding,
                  FormaTokens.screenPadding +
                      MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: FormaButton(
                  label: 'Add · ${selected.length}',
                  loading: adding,
                  onPressed: selected.isEmpty || adding
                      ? null
                      : () async {
                          if (adding) return;
                          setState(() => adding = true);
                          try {
                            if (widget.picking) {
                              context.pop(selected.values.toList());
                              return;
                            }
                            final added = await addExercisesToProgram(
                              context,
                              ref,
                              selected.values.toList(),
                            );
                            if (added && mounted) {
                              setState(() => selected.clear());
                            }
                          } finally {
                            if (mounted) setState(() => adding = false);
                          }
                        },
                ),
              ),
            ),
      body: SafeArea(
        child: Column(
          children: [
            _BackBar(
              title: widget.picking ? 'Select exercises' : 'Exercises',
              titleKey: const ValueKey('catalog-title'),
              action: FormaIconButton(
                symbol: FormaSymbol.plus,
                tooltip: 'Custom exercise',
                onPressed: () async {
                  final e = await context.push<ExerciseSnapshot>(
                    '/workouts/custom',
                  );
                  if (e != null && mounted) toggle(e);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: FormaTokens.screenPadding,
              ),
              child: FormaReveal(
                order: 1,
                child: TextField(
                  key: const ValueKey('catalog-search'),
                  controller: search,
                  onChanged: (_) => changed(),
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                  textInputAction: TextInputAction.search,
                  autocorrect: false,
                  style: Theme.of(context).textTheme.bodyLarge,
                  decoration: InputDecoration(
                    labelText: 'Find an exercise',
                    hintText: 'Name, muscles, equipment',
                    prefixIcon: const Padding(
                      padding: EdgeInsets.all(14),
                      child: FormaIcon(FormaSymbol.search),
                    ),
                    suffixIcon: search.text.isEmpty
                        ? null
                        : FormaPress(
                            child: IconButton(
                              tooltip: 'Clear search',
                              icon: const FormaIcon(FormaSymbol.clear),
                              onPressed: () {
                                search.clear();
                                changed();
                              },
                            ),
                          ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                FormaTokens.screenPadding,
                12,
                FormaTokens.screenPadding,
                12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  () {
                    final filterLabel = filterCount == 0
                        ? 'Filters'
                        : 'Filters · $filterCount';
                    final filterChip = FormaFilterChip(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FormaIcon(
                            FormaSymbol.filter,
                            size: 16,
                            color: filterCount > 0
                                ? palette.accentText
                                : palette.secondary,
                          ),
                          const SizedBox(width: 6),
                          Text(filterLabel),
                        ],
                      ),
                      selected: filterCount > 0,
                      onSelected: (_) {
                        if (catalog != null) filters(catalog, data);
                      },
                    );
                    final favChip = Tooltip(
                      message: favoritesOnly ? 'All exercises' : 'Favorites',
                      child: FormaFilterChip(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FormaIcon(
                              FormaSymbol.favorite,
                              size: 16,
                              filled: favoritesOnly,
                              color: favoritesOnly
                                  ? palette.accentText
                                  : palette.secondary,
                            ),
                            const SizedBox(width: 6),
                            const Text('Favorites'),
                          ],
                        ),
                        selected: favoritesOnly,
                        onSelected: (_) {
                          favoritesOnly = !favoritesOnly;
                          changed();
                        },
                      ),
                    );
                    final counter = Semantics(
                      liveRegion: true,
                      child: Text(
                        catalog == null
                            ? 'Catalog'
                            : '${results.length} of $totalDenominator',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(fontFeatures: FormaText.figures),
                      ),
                    );
                    final isLargeText =
                        MediaQuery.textScalerOf(context).scale(1) >= 1.35;
                    if (isLargeText) {
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [filterChip, favChip, counter],
                      );
                    }
                    return Row(
                      children: [
                        filterChip,
                        const SizedBox(width: 8),
                        favChip,
                        const Spacer(),
                        const SizedBox(width: 8),
                        counter,
                      ],
                    );
                  }(),
                  if (muscles.isNotEmpty || equipment.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final m in muscles)
                          FormaFilterChip(
                            label: Text('$m ×'),
                            selected: true,
                            onSelected: (_) {
                              muscles.remove(m);
                              changed();
                            },
                          ),
                        for (final eq in equipment)
                          FormaFilterChip(
                            label: Text('$eq ×'),
                            selected: true,
                            onSelected: (_) {
                              equipment.remove(eq);
                              changed();
                            },
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (library.hasError)
              _StatusPadding(
                child: FormaStatus(
                  kind: FormaStatusKind.error,
                  message: 'Could not load your exercises.',
                  action: FormaButton(
                    label: 'Retry',
                    secondary: true,
                    onPressed: () => ref.invalidate(workoutLibraryProvider),
                  ),
                ),
              ),
            Expanded(
              child: CustomScrollView(
                key: const PageStorageKey('catalog-results'),
                controller: scroll,
                scrollCacheExtent: const ScrollCacheExtent.pixels(160),
                semanticChildCount: results.length,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  if (state.isLoading)
                    const SliverToBoxAdapter(
                      child: _StatusPadding(
                        child: FormaStatus(
                          kind: FormaStatusKind.loading,
                          message: 'Loading catalog…',
                        ),
                      ),
                    )
                  else if (state.hasError)
                    SliverToBoxAdapter(
                      child: _StatusPadding(
                        child: FormaStatus(
                          kind: FormaStatusKind.error,
                          message: 'Could not open catalog.',
                          action: FormaButton(
                            label: 'Retry',
                            onPressed: () =>
                                ref.invalidate(exerciseCatalogProvider),
                          ),
                        ),
                      ),
                    )
                  else if (results.isEmpty)
                    SliverToBoxAdapter(
                      child: _StatusPadding(
                        child: FormaStatus(
                          kind: FormaStatusKind.empty,
                          message: favoritesOnly
                              ? 'No matching exercises in Favorites yet.'
                              : 'No matches found. Try another search or create a custom exercise.',
                          action: FormaButton(
                            label: 'Reset search & filters',
                            secondary: true,
                            onPressed: () {
                              search.clear();
                              muscles.clear();
                              equipment.clear();
                              favoritesOnly = false;
                              changed();
                            },
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        FormaTokens.screenPadding,
                        0,
                        FormaTokens.screenPadding,
                        FormaTokens.screenPadding,
                      ),
                      sliver: SliverList.builder(
                        itemCount: results.length,
                        findChildIndexCallback: (key) {
                          final index = results.indexWhere(
                            (e) => key == ValueKey(e.snapshot.key),
                          );
                          return index < 0 ? null : index;
                        },
                        itemBuilder: (context, index) {
                          final exercise = results[index];
                          final row = CatalogExerciseRow(
                            exercise: exercise.source,
                            snapshot: exercise.snapshot,
                            picking: widget.picking,
                            selected: selecting
                                ? selected.containsKey(exercise.snapshot.key)
                                : null,
                            onSelect: selecting
                                ? () => toggle(exercise.snapshot)
                                : null,
                          );
                          return Padding(
                            key: ValueKey(exercise.snapshot.key),
                            padding: const EdgeInsets.only(
                              bottom: FormaTokens.rowGap,
                            ),
                            child: row,
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CatalogExerciseRow extends StatelessWidget {
  const CatalogExerciseRow({
    this.exercise,
    required this.snapshot,
    this.picking = false,
    this.selected,
    this.onSelect,
    super.key,
  });
  final bool? selected;
  final VoidCallback? onSelect;
  final Exercise? exercise;
  final ExerciseSnapshot snapshot;
  final bool picking;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    Future<void> open() async {
      FocusScope.of(context).unfocus();
      if (exercise != null) {
        final result = await context.push<ExerciseSnapshot>(
          '/workouts/catalog/${Uri.encodeComponent(snapshot.key)}',
          extra: picking,
        );
        if (result != null && context.mounted) {
          if (onSelect != null) {
            onSelect!();
          } else if (picking) {
            context.pop(result);
          }
        }
      } else {
        await showWorkoutExercise(context, snapshot);
      }
    }

    final thumb = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
        border: Border.all(color: palette.hairline, width: 0.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
        child: ColoredBox(
          color: FormaTokens.mediaSurface,
          child: exercise != null
              ? Image.asset(
                  exercise!.image,
                  width: 64,
                  height: 64,
                  cacheWidth: 192,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const SizedBox(
                    width: 64,
                    height: 64,
                    child: Center(child: FormaIcon(FormaSymbol.workouts)),
                  ),
                )
              : const SizedBox(
                  width: 64,
                  height: 64,
                  child: Center(child: FormaIcon(FormaSymbol.workouts)),
                ),
        ),
      ),
    );

    final subtitleParts = [
      if (exercise == null) 'Custom',
      snapshot.equipment,
      ...snapshot.muscles.take(1),
    ].where((s) => s.isNotEmpty).join(' · ');

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(snapshot.name, style: text.titleSmall),
        if (subtitleParts.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitleParts,
            style: text.bodySmall?.copyWith(color: palette.secondary),
          ),
        ],
      ],
    );

    final actions = <Widget>[
      if (!picking) FavoriteExerciseButton(exerciseKey: snapshot.key),
      if (onSelect != null)
        FormaIconButton(
          symbol: selected! ? FormaSymbol.clear : FormaSymbol.plus,
          selected: selected!,
          tooltip: selected!
              ? 'Remove ${snapshot.name} from selection'
              : 'Select ${snapshot.name}',
          onPressed: onSelect,
        )
      else if (picking)
        FormaIconButton(
          symbol: FormaSymbol.plus,
          tooltip: 'Add ${snapshot.name}',
          onPressed: () => context.pop(snapshot),
        )
      else
        AddExerciseButton(exercise: snapshot, compact: true),
    ];

    return FormaCard(
      padding: const EdgeInsets.all(14),
      onTap: open,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final singleLineActions =
              textScale < 1.5 && constraints.maxWidth >= 290;
          if (singleLineActions) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                thumb,
                const SizedBox(width: 12),
                Expanded(child: info),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      actions[i],
                    ],
                  ],
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  thumb,
                  const SizedBox(width: 12),
                  Expanded(child: info),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 8,
                children: actions,
              ),
            ],
          );
        },
      ),
    );
  }
}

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
            label: 'Add to ${weekdayNames[chosenDay - 1]}',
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
                    ? '${weekdayNames[chosenDay - 1]}: open day'
                    : '${weekdayNames[chosenDay - 1]}: ${exerciseCount(existingSession.exercises.length)} already',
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
        title: weekdayNames[day - 1],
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
      standalone: false,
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
                id: ref.read(idGeneratorProvider).next(),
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
            'Added to "${program.current.title}" (${weekdayNames[day - 1]})',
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

class _CatalogFilters extends StatefulWidget {
  const _CatalogFilters({
    required this.catalog,
    required this.muscles,
    required this.equipment,
    required this.onChanged,
  });
  final ExerciseCatalog catalog;
  final Set<String> muscles, equipment;
  final void Function(Set<String>, Set<String>) onChanged;
  @override
  State<_CatalogFilters> createState() => _CatalogFiltersState();
}

class _CatalogFiltersState extends State<_CatalogFilters> {
  static const _muscleGroups = <(String title, List<String> items)>[
    (
      'Upper body',
      [
        'Chest',
        'Shoulders',
        'Rear Delts',
        'Biceps',
        'Triceps',
        'Forearms',
        'Grip',
      ],
    ),
    (
      'Back & core',
      ['Back', 'Upper Back', 'Lats', 'Lower Back', 'Posterior Chain', 'Core'],
    ),
    (
      'Legs & hips',
      [
        'Legs',
        'Quads',
        'Hamstrings',
        'Glutes',
        'Adductors',
        'Calves',
        'Hips',
        'Groin',
      ],
    ),
  ];

  late final muscles = {...widget.muscles}, equipment = {...widget.equipment};

  List<(String title, List<String> items)> _groupedMuscles(List<String> all) {
    final available = all.toSet();
    final used = <String>{};
    final groups = <(String, List<String>)>[];
    for (final g in _muscleGroups) {
      final matched = [
        for (final item in g.$2)
          if (available.contains(item)) item,
      ];
      if (matched.isNotEmpty) {
        groups.add((g.$1, matched));
        used.addAll(matched);
      }
    }
    final rest = [
      for (final item in all)
        if (!used.contains(item)) item,
    ];
    if (rest.isNotEmpty) {
      groups.add(('Other', rest));
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    final groups = _groupedMuscles(widget.catalog.muscleOptions);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Muscles · ${muscles.length}',
          style: t.titleSmall?.copyWith(fontFeatures: FormaText.figures),
        ),
        const SizedBox(height: 10),
        for (var g = 0; g < groups.length; g++) ...[
          if (g > 0) const SizedBox(height: 12),
          Text(
            groups[g].$1,
            style: t.labelMedium?.copyWith(color: p.secondary),
          ),
          const SizedBox(height: 8),
          _FilterChipWrap(
            options: groups[g].$2,
            selected: muscles,
            onToggle: (option, v) {
              setState(() {
                v ? muscles.add(option) : muscles.remove(option);
              });
              widget.onChanged(muscles, equipment);
            },
          ),
        ],
        const SizedBox(height: 16),
        Divider(height: 1, thickness: 0.5, color: p.hairline),
        const SizedBox(height: 16),
        Text(
          'Equipment · ${equipment.length}',
          style: t.titleSmall?.copyWith(fontFeatures: FormaText.figures),
        ),
        const SizedBox(height: 10),
        _FilterChipWrap(
          options: widget.catalog.equipmentOptions,
          selected: equipment,
          onToggle: (option, v) {
            setState(() {
              v ? equipment.add(option) : equipment.remove(option);
            });
            widget.onChanged(muscles, equipment);
          },
        ),
        if (muscles.isNotEmpty || equipment.isNotEmpty) ...[
          const SizedBox(height: 16),
          FormaButton(
            label: 'Reset filters',
            secondary: true,
            onPressed: () => setState(() {
              muscles.clear();
              equipment.clear();
              widget.onChanged(muscles, equipment);
            }),
          ),
        ],
      ],
    );
  }
}

class _FilterChipWrap extends StatelessWidget {
  const _FilterChipWrap({
    required this.options,
    required this.selected,
    required this.onToggle,
  });
  final List<String> options;
  final Set<String> selected;
  final void Function(String option, bool selected) onToggle;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          FormaFilterChip(
            label: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (size.maxWidth - 72).clamp(80, double.infinity),
              ),
              child: Text(option),
            ),
            selected: selected.contains(option),
            onSelected: (v) => onToggle(option, v),
          ),
      ],
    ),
  );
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

class _StatusPadding extends StatelessWidget {
  const _StatusPadding({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(FormaTokens.screenPadding),
    child: child,
  );
}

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
                          value: _resultLabel(exercise.resultKind),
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

String _resultLabel(ResultKind kind) => switch (kind) {
  ResultKind.loadReps => 'Weight & reps',
  ResultKind.reps => 'Reps',
  ResultKind.duration => 'Time',
  ResultKind.durationDistance => 'Time & distance',
  ResultKind.assistedReps => 'Assisted reps',
};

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

class _BackBar extends StatelessWidget {
  const _BackBar({required this.title, this.titleKey, this.action});
  final String title;
  final Key? titleKey;
  final Widget? action;
  @override
  Widget build(BuildContext context) => FormaReveal(
    child: FormaPageHead(title: title, titleKey: titleKey, action: action),
  );
}
