import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../application/workout_provider.dart';
import '../data/exercise_catalog.dart';
import '../domain/workout_plan.dart';
import 'add_to_program_sheet.dart';

typedef _CatalogEntry = ({ExerciseSnapshot snapshot, Exercise? source});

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
  bool favoritesOnly = false, adding = false;

  // Cached filter output and O(1) key->index lookup across selection rebuilds.
  ExerciseCatalog? _cachedCatalog;
  List<ExerciseSnapshot>? _cachedCustom;
  Set<String>? _cachedFavorites;
  String? _cachedQuery;
  String? _cachedFiltersKey;
  bool? _cachedFavOnly;
  List<_CatalogEntry> _cachedResults = const [];
  Map<String, int> _cachedIndexByKey = const {};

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

  ({List<_CatalogEntry> results, Map<String, int> indexByKey}) _filteredResults(
    ExerciseCatalog? catalog,
    List<ExerciseSnapshot> customExercises,
    Set<String> favorites,
  ) {
    final query = search.text;
    final filterKey =
        '${(muscles.toList()..sort()).join('\u0000')}|${(equipment.toList()..sort()).join('\u0000')}';
    final favoritesMatch =
        !favoritesOnly || identical(_cachedFavorites, favorites);
    if (identical(_cachedCatalog, catalog) &&
        identical(_cachedCustom, customExercises) &&
        _cachedQuery == query &&
        _cachedFiltersKey == filterKey &&
        _cachedFavOnly == favoritesOnly &&
        favoritesMatch) {
      return (results: _cachedResults, indexByKey: _cachedIndexByKey);
    }

    final shared =
        catalog
            ?.search(query)
            .where(
              (e) =>
                  (muscles.isEmpty || e.muscles.any(muscles.contains)) &&
                  (equipment.isEmpty || equipment.contains(e.equipment)),
            ) ??
        const <Exercise>[];

    final results = <_CatalogEntry>[
      for (final own in customExercises)
        if (_matchesCustom(own, query, muscles, equipment) &&
            (!favoritesOnly || favorites.contains(own.key)))
          (snapshot: own, source: null),
      for (final exercise in shared)
        if (!favoritesOnly || favorites.contains(exercise.key))
          (snapshot: ExerciseSnapshot.catalog(exercise), source: exercise),
    ];
    final indexByKey = <String, int>{
      for (var i = 0; i < results.length; i++) results[i].snapshot.key: i,
    };

    _cachedCatalog = catalog;
    _cachedCustom = customExercises;
    _cachedFavorites = favorites;
    _cachedQuery = query;
    _cachedFiltersKey = filterKey;
    _cachedFavOnly = favoritesOnly;
    _cachedResults = results;
    _cachedIndexByKey = indexByKey;
    return (results: results, indexByKey: indexByKey);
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
    final favorites = data?.favorites ?? const <String>{};
    final customExercises = data?.customExercises ?? const <ExerciseSnapshot>[];
    final computed = _filteredResults(catalog, customExercises, favorites);
    final results = computed.results;
    final indexByKey = computed.indexByKey;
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
                        findChildIndexCallback: (key) => key is ValueKey<String>
                            ? indexByKey[key.value]
                            : null,
                        itemBuilder: (context, index) {
                          final exercise = results[index];
                          final row = CatalogExerciseRow(
                            exercise: exercise.source,
                            snapshot: exercise.snapshot,
                            picking: widget.picking,
                            selected: selected.containsKey(
                              exercise.snapshot.key,
                            ),
                            onSelect: () => toggle(exercise.snapshot),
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

class _StatusPadding extends StatelessWidget {
  const _StatusPadding({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(FormaTokens.screenPadding),
    child: child,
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
