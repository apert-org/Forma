import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:forma/app/router/app_router.dart';
import 'package:forma/design_system/motion.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/design_system/tokens.dart';
import 'package:forma/features/workouts/data/exercise_catalog.dart';
import 'package:forma/features/workouts/application/catalog_provider.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';
import 'package:forma/features/workouts/domain/exercise.dart';
import 'package:forma/features/workouts/presentation/catalog_pages.dart';

final text = File('assets/exercises/catalog.json').readAsStringSync();
final catalog = ExerciseCatalog.decode(text);
final bench = catalog.byId('workout-guide:exercise-bench-press')!;

Widget host(
  GoRouter router, {
  bool dark = true,
  double scale = 1,
  bool reduced = true,
}) => ProviderScope(
  overrides: [
    exerciseCatalogProvider.overrideWith((ref) async => catalog),
    workoutLibraryProvider.overrideWith(
      (ref) => Stream.value(const WorkoutLibrary()),
    ),
  ],
  child: MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: FormaTheme.light,
    darkTheme: FormaTheme.dark,
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    routerConfig: router,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
        disableAnimations: reduced,
      ),
      child: RepaintBoundary(
        key: const ValueKey('catalog-canvas'),
        child: ColoredBox(
          color: FormaPalette.of(context).background,
          child: child!,
        ),
      ),
    ),
  ),
);

Finder scrollIn(Type page) => find
    .descendant(of: find.byType(page), matching: find.byType(Scrollable))
    .first;
Future<void> warmImages(WidgetTester tester, Type page) async {
  final images = tester
      .widgetList<Image>(
        find.descendant(of: find.byType(page), matching: find.byType(Image)),
      )
      .map((image) => image.image)
      .toList();
  final context = tester.element(find.byType(page));
  await tester.runAsync(
    () => Future.wait([
      for (final image in images) precacheImage(image, context),
    ]),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('Onest')
      ..addFont(rootBundle.load('assets/fonts/Onest.ttf'));
    await loader.load();
  });

  test('real assets and background loader preserve source identity', () async {
    expect(catalog.exercises, hasLength(302));
    expect(catalog.exercises.map((x) => x.key).toSet(), hasLength(302));
    expect(
      catalog.exercises.map((x) => x.resultKind).toSet(),
      ResultKind.values.toSet(),
    );
    expect(bench.name, 'Bench Press');
    expect(bench.muscles, ['Chest', 'Triceps', 'Shoulders']);
    expect(bench.resultKind, ResultKind.loadReps);
    expect(bench.technique, isNotEmpty);
    expect(bench.commonErrors, isNotEmpty);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final loaded = await container.read(exerciseCatalogProvider.future);
    expect(
      loaded.exercises.map((x) => x.key),
      catalog.exercises.map((x) => x.key),
    );
    for (final exercise in loaded.exercises) {
      expect(
        (await rootBundle.load(exercise.image)).lengthInBytes,
        greaterThan(0),
      );
      expect(
        (await rootBundle.load(exercise.animation)).lengthInBytes,
        greaterThan(0),
      );
    }
  });

  test('English forms, muscle aliases, punctuation and combined filters', () {
    for (final query in [
      'bench',
      'BENCH–PRESS!',
      'bb bench press',
      'chest',
      '  BENCH barbell chest ',
      'bp',
    ]) {
      expect(
        catalog.search(query).map((x) => x.key),
        contains(bench.key),
        reason: query,
      );
    }
    const samples = {
      'pushup': 'push-up',
      'pullup': 'pull-up',
      'db bench': 'dumbbell-bench-press',
      'glutes': 'glute-bridge',
      'abs': 'plank',
      'quads': 'leg-extension',
      'delts': 'overhead-press',
      'ohp': 'overhead-press',
    };
    for (final entry in samples.entries) {
      expect(
        catalog.search(entry.key).map((x) => x.key),
        contains('workout-guide:exercise-${entry.value}'),
        reason: entry.key,
      );
    }
    final filtered = catalog.search(
      'press',
      muscle: 'Chest',
      equipment: 'Barbell',
    );
    expect(filtered, contains(bench));
    expect(
      filtered.every(
        (e) => e.equipment == 'Barbell' && e.muscles.contains('Chest'),
      ),
      isTrue,
    );
    expect(catalog.search(''), hasLength(302));
    expect(catalog.search('nonexistent exercise'), isEmpty);
    expect(catalog.search('press', equipment: 'Towel'), isEmpty);
  });

  test('catalog search ranks relevance cleanly and does not poison biceps with hamstrings', () {
    final biceps = catalog.search('biceps');
    expect(biceps, isNotEmpty);
    expect(
      biceps
          .take(10)
          .every(
            (e) =>
                e.muscles.contains('Biceps') ||
                e.name.toLowerCase().contains('bicep'),
          ),
      isTrue,
    );
    expect(
      biceps.any(
        (e) =>
            e.muscles.contains('Hamstrings') && !e.muscles.contains('Biceps'),
      ),
      isFalse,
    );

    final pullupBar = catalog.search('bar');
    expect(
      pullupBar.map((e) => e.key),
      contains('workout-guide:exercise-pull-up'),
    );

    final calfRaises = catalog.search('calf raises');
    expect(calfRaises, isNotEmpty);

    final absBodyweight = catalog.search('abs bw');
    expect(absBodyweight, isNotEmpty);
    expect(
      absBodyweight.take(5).every((e) => e.equipment == 'Bodyweight'),
      isTrue,
    );
  });

  test('invalid bundle never exposes partial records', () {
    for (final field in [
      'name',
      'result_kind',
      'image',
      'source_namespace',
      'technique',
      'common_errors',
    ]) {
      final root = jsonDecode(text) as Map<String, dynamic>;
      root['exercises'][1][field] =
          ['name', 'technique', 'common_errors'].contains(field)
          ? ''
          : '../invalid';
      expect(
        () => ExerciseCatalog.decode(jsonEncode(root)),
        throwsFormatException,
      );
    }
    final root = jsonDecode(text) as Map<String, dynamic>;
    root['exercises'].add(root['exercises'][0]);
    expect(
      () => ExerciseCatalog.decode(jsonEncode(root)),
      throwsFormatException,
    );
  });

  testWidgets(
    'large catalog builds a bounded viewport and composing input survives navigation',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = createAppRouter(initialLocation: '/workouts/catalog');
      addTearDown(router.dispose);
      await tester.pumpWidget(host(router));
      await tester.pumpAndSettle();
      expect(
        find.byType(CatalogExerciseRow).evaluate().length,
        inInclusiveRange(1, 12),
      );
      final first = tester
          .widget<CatalogExerciseRow>(find.byType(CatalogExerciseRow).first)
          .snapshot
          .key;
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1600));
      await tester.pumpAndSettle();
      expect(
        find.byType(CatalogExerciseRow).evaluate().length,
        inInclusiveRange(1, 16),
      );
      expect(
        tester
            .widget<CatalogExerciseRow>(find.byType(CatalogExerciseRow).first)
            .snapshot
            .key,
        isNot(first),
      );
      await tester.showKeyboard(find.byType(TextField));
      const query = 'barbell bench press';
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: query,
          selection: TextSelection.collapsed(offset: query.length),
          composing: TextRange(start: 0, end: query.length),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        query,
      );
      expect(find.text(bench.name), findsOneWidget);
      await tester.tap(find.text(bench.name));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        query,
      );
      expect(find.text(bench.name), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('302 of 302'), findsOneWidget);
      expect(find.byType(CatalogExerciseRow).evaluate().length, lessThan(16));
      expect(tester.takeException(), isNull);
    },
  );

  for (final brightness in Brightness.values) {
    for (final width in [320.0, 390.0]) {
      testWidgets('catalog/card readable at 200%, $brightness, $width', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(Size(width, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final router = createAppRouter(initialLocation: '/workouts/catalog');
        addTearDown(router.dispose);
        await tester.pumpWidget(
          host(router, dark: brightness == Brightness.dark, scale: 2),
        );
        await tester.pumpAndSettle();
        await warmImages(tester, CatalogPage);
        if (width == 390) {
          await expectLater(
            find.byKey(const ValueKey('catalog-canvas')),
            matchesGoldenFile('goldens/catalog_${brightness.name}_large.png'),
          );
        }
        final semantics = tester.ensureSemantics();
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await tester.tap(find.text('Filters'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Show ·').first, findsOneWidget);
        expect(find.text('Muscles · 0'), findsOneWidget);
        expect(find.text('Equipment · 0'), findsOneWidget);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        if (width == 390) {
          await expectLater(
            find.byKey(const ValueKey('catalog-canvas')),
            matchesGoldenFile('goldens/filters_${brightness.name}_large.png'),
          );
        }
        expect(tester.takeException(), isNull);
        await tester.tap(find.textContaining('Show ·').first);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'barbell bench press');
        await tester.pumpAndSettle();
        await tester.tap(find.text(bench.name));
        await tester.pumpAndSettle();
        await warmImages(tester, ExercisePage);
        expect(find.text('Download / update technique'), findsNothing);
        expect(find.text('Clear downloaded technique'), findsNothing);
        expect(find.text('Sources & licenses'), findsNothing);
        expect(find.text('Play animation'), findsNothing);
        final illustration = find.descendant(
          of: find.byType(ExerciseIllustration),
          matching: find.byType(Image),
        );
        expect(tester.widget<Image>(illustration).fit, BoxFit.contain);
        final size = tester.getSize(illustration);
        expect(size.width, lessThanOrEqualTo(260));
        expect(size.width, closeTo(size.height, .01));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        if (width == 390) {
          await expectLater(
            find.byKey(const ValueKey('catalog-canvas')),
            matchesGoldenFile('goldens/card_${brightness.name}_large.png'),
          );
        }
        await tester.scrollUntilVisible(
          find.text('How to perform'),
          250,
          scrollable: scrollIn(ExercisePage),
        );
        expect(
          find.descendant(
            of: find.byType(ExercisePage),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Lie flat on the bench'), findsOneWidget);
        await tester.tap(find.text('Mistakes'));
        await tester.pumpAndSettle();
        expect(find.text('Common mistakes'), findsOneWidget);
        expect(
          find.textContaining('Lifting hips off the bench'),
          findsOneWidget,
        );
        expect(find.text('How to perform'), findsNothing);
        if (width == 390) {
          await expectLater(
            find.byKey(const ValueKey('catalog-canvas')),
            matchesGoldenFile('goldens/errors_${brightness.name}_large.png'),
          );
        }
        semantics.dispose();
        expect(tester.takeException(), isNull);
        router.pop();
        await tester.pumpAndSettle();
        expect(find.text('barbell bench press'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'no-such-exercise');
        await tester.pumpAndSettle();
        expect(find.textContaining('No matches found'), findsOneWidget);
        await tester.ensureVisible(find.text('Reset search & filters'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reset search & filters'));
        await tester.pumpAndSettle();
        expect(find.text('302 of 302'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final dark in [true, false]) {
    testWidgets('catalog/card overview and steps at normal text, dark=$dark', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = createAppRouter(initialLocation: '/workouts/catalog');
      addTearDown(router.dispose);
      await tester.pumpWidget(host(router, dark: dark));
      await tester.pumpAndSettle();
      await warmImages(tester, CatalogPage);
      final mode = dark ? 'dark' : 'light';
      await expectLater(
        find.byKey(const ValueKey('catalog-canvas')),
        matchesGoldenFile('goldens/catalog_${mode}_normal.png'),
      );
      await tester.enterText(find.byType(TextField), 'barbell bench press');
      await tester.pumpAndSettle();
      await tester.tap(find.text(bench.name));
      await tester.pumpAndSettle();
      await warmImages(tester, ExercisePage);
      expect(find.text('Download / update technique'), findsNothing);
      expect(find.text('Clear downloaded technique'), findsNothing);
      await expectLater(
        find.byKey(const ValueKey('catalog-canvas')),
        matchesGoldenFile('goldens/card_${mode}_normal.png'),
      );
      await tester.scrollUntilVisible(
        find.text('How to perform'),
        200,
        scrollable: scrollIn(ExercisePage),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const ValueKey('catalog-canvas')),
        matchesGoldenFile('goldens/technique_${mode}_normal.png'),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('filters apply together and retain values after card return', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = createAppRouter(initialLocation: '/workouts/catalog');
    addTearDown(router.dispose);
    await tester.pumpWidget(host(router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    final sheetScrollable = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.widgetWithText(FilterChip, 'Chest'),
      200,
      scrollable: sheetScrollable,
    );
    await tester.tap(find.widgetWithText(FilterChip, 'Chest'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.widgetWithText(FilterChip, 'Barbell'),
      200,
      scrollable: sheetScrollable,
    );
    await tester.tap(find.widgetWithText(FilterChip, 'Barbell'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Show ·').first);
    await tester.pumpAndSettle();
    expect(find.text('Filters · 2'), findsOneWidget);
    expect(
      tester
          .widgetList<CatalogExerciseRow>(find.byType(CatalogExerciseRow))
          .every(
            (row) =>
                row.snapshot.equipment == 'Barbell' &&
                row.snapshot.muscles.contains('Chest'),
          ),
      isTrue,
    );
    await tester.tap(find.text(bench.name));
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Filters · 2'), findsOneWidget);
    await tester.tap(find.text('Filters · 2'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Reset filters'),
      400,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Reset filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Show ·').first);
    await tester.pumpAndSettle();
    expect(find.text('302 of 302'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'catalog/card use one route animation with opposite forward/back offsets',
    (tester) async {
      final router = createAppRouter(initialLocation: '/workouts/catalog');
      addTearDown(router.dispose);
      await tester.pumpWidget(host(router, reduced: false));
      await tester.pumpAndSettle();
      final title = find.byKey(const ValueKey('catalog-title'));
      final origin = tester.getTopLeft(title);
      expect(
        find.descendant(
          of: find.byType(CatalogPage),
          matching: find.byType(FormaReveal),
        ),
        findsWidgets,
      );
      router.push('/workouts/catalog/${Uri.encodeComponent(bench.key)}');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final detailTitle = find.byKey(const ValueKey('exercise-title'));
      expect(tester.getTopLeft(detailTitle).dx, greaterThan(origin.dx));
      final reveals = tester.widgetList<FormaReveal>(
        find.descendant(
          of: find.byType(ExercisePage),
          matching: find.byType(FormaReveal),
        ),
      );
      // The fixed add action reduces the viewport; offscreen lazy blocks are not built yet.
      expect(reveals.map((w) => w.order).toSet(), containsAll([0, 1]));
      final heroOpacity = tester
          .widget<Opacity>(
            find
                .descendant(
                  of: find
                      .ancestor(
                        of: find.byType(ExerciseIllustration),
                        matching: find.byType(FormaReveal),
                      )
                      .first,
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      // Route already fades the whole screen; nested blocks stay fully painted.
      expect(heroOpacity, 1);
      await tester.pumpAndSettle();
      router.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getTopLeft(title).dx, lessThan(origin.dx));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(title).dx, origin.dx);
      expect(tester.getTopLeft(title).dx, origin.dx);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('missing media has safe fallback', (tester) async {
    final original = catalog.exercises.first;
    final missing = Exercise(
      sourceNamespace: original.sourceNamespace,
      sourceId: original.sourceId,
      name: original.name,
      resultKind: original.resultKind,
      muscles: original.muscles,
      equipment: original.equipment,
      image: 'absent.png',
      animation: 'absent.webp',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: FormaTheme.dark,
        home: ProviderScope(
          child: Scaffold(body: ExerciseIllustration(exercise: missing)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Illustration unavailable'), findsOneWidget);
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.text('Illustration unavailable'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
