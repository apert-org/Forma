import 'package:forma/features/assistant/application/ai_settings_provider.dart';
import 'package:forma/features/assistant/application/assistant_provider.dart';
import 'package:forma/features/assistant/presentation/assistant_sheet.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/workouts/presentation/catalog_pages.dart'
    show ExercisePage, CatalogExerciseRow;
import 'package:forma/design_system/icons.dart';
import 'package:forma/design_system/tokens.dart';
import 'package:forma/features/workouts/presentation/workout_day_plan.dart';
import 'package:forma/features/workouts/presentation/workout_pages.dart'
    show WorkoutProgramsPage;

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/app/router/app_router.dart';
import 'package:forma/core/database/app_database.dart' hide WorkoutProgram;
import 'package:forma/design_system/theme.dart';
import 'package:forma/design_system/scroll_behavior.dart';
import 'package:forma/features/workouts/application/catalog_provider.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:forma/features/workouts/data/exercise_catalog.dart';
import 'package:forma/features/workouts/data/workout_store.dart';
import 'package:forma/features/workouts/domain/exercise.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';

import '../../core/database/app_database_test.dart'
    show FixedClock, SequenceIds;

class _ConfiguredAiSettings extends AiSettingsController {
  @override
  Future<AiSettings> build() async => const AiSettings(
    providerPreset: AiProviderPreset.openai,
    baseUrl: 'https://api.openai.com/v1',
    model: 'gpt-4o-mini',
    apiKey: 'test-key',
  );
}

class _ProgramAgent extends AgentController {
  @override
  AgentState build() => AgentState();
}

final catalog = ExerciseCatalog.decode(
  File('assets/exercises/catalog.json').readAsStringSync(),
);
Future<void> drain(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> tap(WidgetTester tester, String label) async {
  final text = find.text(label);
  final tooltip = find.byTooltip(label);
  final found = tooltip.evaluate().isNotEmpty ? tooltip : text;
  if (found.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      found,
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
      maxScrolls: 30,
    );
  }
  final target = found.last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
  await drain(tester);
}

Future<void> enter(WidgetTester tester, String label, String value) async {
  final target = find
      .byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.labelText == label ||
                w.decoration?.semanticCounterText == label),
      )
      .last;
  await tester.ensureVisible(target);
  await tester.enterText(target, value);
  tester.testTextInput.hide();
  await tester.pumpAndSettle();
}

Widget host(
  GoRouter router,
  WorkoutStore store, {
  bool dark = true,
  double scale = 1,
  bool reduced = true,
}) => ProviderScope(
  overrides: [
    databaseProvider.overrideWithValue(store.db),
    aiSettingsProvider.overrideWith(_ConfiguredAiSettings.new),
    agentSuggestionsProvider.overrideWith((ref) async => <String>[]),
    agentControllerProvider.overrideWith(_ProgramAgent.new),
    workoutStoreProvider.overrideWith((ref) async => store),
    exerciseCatalogProvider.overrideWith((ref) async => catalog),
    idGeneratorProvider.overrideWithValue(store.ids),
    clockProvider.overrideWithValue(store.clock),
    deviceZoneProvider.overrideWithValue(() async => 'Europe/Moscow'),
  ],
  child: MaterialApp.router(
    locale: const Locale('en'),
    supportedLocales: const [Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    debugShowCheckedModeBanner: false,
    routerConfig: router,
    scrollBehavior: const FormaScrollBehavior(),
    theme: dark ? FormaTheme.dark : FormaTheme.light,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
        disableAnimations: reduced,
      ),
      child: RepaintBoundary(
        key: const ValueKey('workout-canvas'),
        child: ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: child!,
        ),
      ),
    ),
  ),
);

void main() {
  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.forma/workout'),
          (call) async => switch (call.method) {
            'sample' => {
              'utc_ms': 1793534400000,
              'elapsed_ms': 1000,
              'boot_id': 'test-boot',
            },
            'requestNotifications' => false,
            _ => null,
          },
        );
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });
  late AppDatabase db;
  late WorkoutStore store;
  late SequenceIds ids;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    ids = SequenceIds();

    store = WorkoutStore(db, FixedClock(), ids, catalog);
  });
  tearDown(() async {
    await db.close();
  });
  Future<WorkoutProgram> fixture() => store.saveProgram(
    expectedRevision: 0,
    standalone: false,
    title: 'Strength',
    effectiveFrom: '2026-11-01',
    sessions: [
      SessionTemplate(
        id: ids.next(),
        title: 'Strength',
        weekdays: [7],
        exercises: [
          for (final key in [
            'workout-guide:exercise-bench-press',
            'workout-guide:exercise-squat',
          ])
            Prescription(
              id: ids.next(),
              exercise: ExerciseSnapshot.catalog(catalog.byId(key)!),
              sets: [const PlannedSet(reps: 8, loadMg: 20125000)],
              restMs: 90000,
            ),
        ],
      ),
    ],
  );
  Future<void> boot(
    WidgetTester tester,
    GoRouter router, {
    bool dark = true,
  }) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(host(router, store, dark: dark));
    await drain(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await drain(tester);
  }

  Future<void> tool(WidgetTester tester, String tooltip) async {
    final target =
        (find.byTooltip(tooltip).evaluate().isNotEmpty
                ? find.byTooltip(tooltip)
                : find.text(tooltip))
            .first;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await drain(tester);
  }

  for (final dark in [true, false]) {
    testWidgets(
      'favorite heart changes appearance and stays selected after reopening dark=$dark',
      (tester) async {
        final exercise = catalog.exercises.first;
        final path = '/workouts/catalog/${Uri.encodeComponent(exercise.key)}';
        final router = createAppRouter(initialLocation: path);
        addTearDown(router.dispose);
        await tester.runAsync(() => store.load());
        // Today subscribes to nutrition before workouts in the actual app.
        // Keep it alive: identical Drift SQL used to steal workout updates.
        final nutrition = NutritionDiaryStore(store.db, store.clock, store.ids);
        final subscription = (await tester.runAsync(() async {
          final subscription = nutrition.watchDay('2026-11-01').listen((_) {});
          await nutrition.loadDay('2026-11-01');
          return subscription;
        }))!;
        addTearDown(() => tester.runAsync(subscription.cancel));
        await boot(tester, router, dark: dark);
        Finder heartControl(String label) => find.descendant(
          of: find.byType(ExercisePage),
          matching: find.byTooltip(label),
        );
        await tester.tap(heartControl('Add to favorites'));
        await drain(tester);
        final selected = heartControl('Remove from favorites');
        expect(selected, findsOneWidget);
        final heart = tester.widget<FormaIcon>(
          find.descendant(of: selected, matching: find.byType(FormaIcon)).first,
        );
        expect(heart.filled, true);
        expect(heart.color, FormaPalette(dark: dark).accentText);
        expect(
          (await tester.runAsync(() => store.load()))!.favorites,
          contains(exercise.key),
        );
        router.go('/workouts/catalog');
        await drain(tester);
        final row = find.byWidgetPredicate(
          (w) => w is CatalogExerciseRow && w.snapshot.key == exercise.key,
        );
        final rowHeart = find.descendant(
          of: row,
          matching: find.byTooltip('Remove from favorites'),
        );
        expect(rowHeart, findsOneWidget);
        await tester.tap(rowHeart);
        await drain(tester);
        final unselected = find.descendant(
          of: row,
          matching: find.byTooltip('Add to favorites'),
        );
        expect(unselected, findsOneWidget);
        await tester.tap(unselected);
        await drain(tester);
        expect(rowHeart, findsOneWidget);
        router.push(path);
        await drain(tester);
        expect(heartControl('Remove from favorites'), findsOneWidget);
        await tester.tap(heartControl('Remove from favorites'));
        await drain(tester);
        expect(heartControl('Add to favorites'), findsOneWidget);
        expect((await tester.runAsync(() => store.load()))!.favorites, isEmpty);
        expect(find.textContaining('expert review'), findsNothing);
        expect(find.textContaining('Illustrations: Bryl Lim'), findsNothing);
        await close(tester);
      },
    );
  }

  testWidgets(
    'system Back keeps exact day edits; invalid input stays in the editor; Save writes once',
    (tester) async {
      final p = (await tester.runAsync(fixture))!;
      final router = createAppRouter(initialLocation: '/workouts');
      addTearDown(router.dispose);
      await boot(tester, router);
      router.push('/workouts/editor', extra: p);
      await drain(tester);
      await tap(tester, 'Sunday');
      await enter(tester, 'Weight, kg', '23.125');
      await enter(tester, 'Rest between sets, s', '45');
      await tester.binding.handlePopRoute();
      await drain(tester);
      expect(find.text('Your week'), findsOneWidget);
      expect(
        (await tester.runAsync(() => store.load()))!
            .programs
            .single
            .localRevision,
        p.localRevision,
      );
      await tap(tester, 'Sunday');
      expect(find.widgetWithText(TextField, '23.125'), findsOneWidget);
      await enter(tester, 'Reps', 'not a number');
      await tap(tester, 'Done · back to week');
      expect(
        find.text('Check the set values before continuing.'),
        findsOneWidget,
      );
      expect(find.text('Your week'), findsNothing);
      await enter(tester, 'Reps', '9');
      await tap(tester, 'Done · back to week');
      await tap(tester, 'Save program');
      final saved = (await tester.runAsync(() => store.load()))!
          .programs
          .single;
      expect(
        saved.current.sessions.single.exercises.last.sets.single.loadMg,
        23125000,
      );
      expect(saved.current.sessions.single.exercises.last.sets.single.reps, 9);
      expect(
        saved.current.sessions.single.exercises.every((e) => e.restMs == 45000),
        isTrue,
      );
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets(
    'AI entry preserves manual draft on cancel and opens the saved program on return',
    (tester) async {
      final router = createAppRouter(initialLocation: '/workouts');
      addTearDown(router.dispose);
      await boot(tester, router);
      router.push('/workouts/editor');
      await drain(tester);
      await tap(tester, 'Build manually');
      await enter(tester, 'Program name', 'Manual draft');
      await tester.binding.handlePopRoute();
      await drain(tester);
      await tap(tester, 'Build with AI');
      expect(find.byType(AssistantSheet), findsOneWidget);
      expect(find.textContaining('First ask about my goal'), findsOneWidget);
      await tool(tester, 'Close assistant');
      expect(find.text('Build manually'), findsOneWidget);
      await tap(tester, 'Build manually');
      expect(find.widgetWithText(TextField, 'Manual draft'), findsOneWidget);
      await tap(tester, 'Back');
      expect((await tester.runAsync(() => store.load()))!.programs, isEmpty);
      await tap(tester, 'Build with AI');
      // The real store represents an explicitly confirmed agent preview.
      // Model/tool correctness is covered separately; no external call here.
      final created = (await tester.runAsync(fixture))!;
      await tool(tester, 'Close assistant');
      await drain(tester);
      expect(router.state.uri.path, '/workouts/program/${created.id}');
      expect(
        (await tester.runAsync(() => store.load()))!.programs,
        hasLength(1),
      );
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  for (final dark in [true, false]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('program steps at 320px scale=$scale dark=$dark', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(320, 700));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final router = createAppRouter(initialLocation: '/workouts');
        addTearDown(router.dispose);
        await tester.pumpWidget(host(router, store, dark: dark, scale: scale));
        await drain(tester);
        router.push('/workouts/editor');
        await drain(tester);
        Future<void> shot(String name) => expectLater(
          find.byKey(const ValueKey('workout-canvas')),
          matchesGoldenFile(
            'goldens/${name}_${dark ? 'dark' : 'light'}_$scale.png',
          ),
        );
        await shot('program_method');
        await tap(tester, 'Build manually');
        await enter(tester, 'Program name', 'Weekly Plan');
        await shot('program_week');
        await tap(tester, 'Monday');
        await shot('program_day');
        await enter(tester, 'Workout name', 'Upper body');
        await tap(tester, 'Done · back to week');
        await tap(tester, 'Monday');
        expect(find.widgetWithText(TextField, 'Upper body'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await close(tester);
      });
    }
  }

  testWidgets(
    'explicit repeat keeps the source day and only writes on Save; catalog adds to a chosen day',
    (tester) async {
      final p = (await tester.runAsync(fixture))!;
      final router = createAppRouter(initialLocation: '/workouts');
      addTearDown(router.dispose);
      await boot(tester, router);
      router.push('/workouts/editor', extra: p);
      await drain(tester);
      await tap(tester, 'Sunday');
      await tap(tester, 'Repeat on other days');
      await tap(tester, 'Mon');
      await tap(tester, 'Copy workout');
      expect(
        (await tester.runAsync(() => store.load()))!
            .programs
            .single
            .current
            .sessions,
        hasLength(1),
      );
      await tap(tester, 'Done · back to week');
      await tap(tester, 'Save program');
      var current = (await tester.runAsync(() => store.load()))!
          .programs
          .single;
      expect(current.current.sessions.map((s) => s.weekdays.single).toSet(), {
        1,
        7,
      });
      expect(current.current.sessions.map((s) => s.id).toSet(), hasLength(2));
      expect(
        current.current.sessions.every((s) => s.exercises.length == 2),
        isTrue,
      );
      router.push('/workouts/catalog');
      await drain(tester);
      await enter(tester, 'Find an exercise', 'barbell bench press');
      await tool(tester, 'Select Bench Press');
      await tap(tester, 'Add · 1');
      await tap(tester, 'Wed');
      await tap(tester, 'Add to Wednesday');
      current = (await tester.runAsync(() => store.load()))!.programs.single;
      expect(current.current.sessions.map((s) => s.weekdays.single).toSet(), {
        1,
        3,
        7,
      });
      expect(
        current.current.sessions
            .firstWhere((s) => s.weekdays.single == 7)
            .exercises,
        hasLength(2),
      );
      expect(
        current.current.sessions
            .firstWhere((s) => s.weekdays.single == 1)
            .exercises,
        hasLength(2),
      );
      expect(
        current.current.sessions
            .firstWhere((s) => s.weekdays.single == 3)
            .exercises,
        hasLength(1),
      );
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets(
    'program steps keep multi-selection, exact sets and day drafts until explicit Save',
    (tester) async {
      final router = createAppRouter(initialLocation: '/workouts');
      addTearDown(router.dispose);
      await boot(tester, router);
      expect(find.byKey(const ValueKey('date-Workouts')), findsOneWidget);
      await tap(tester, 'Create');
      await tap(tester, 'Build manually');
      await enter(tester, 'Program name', 'My Plan');
      await tap(tester, 'Wednesday');
      expect(find.text('Sessions'), findsNothing);
      await tap(tester, 'Add exercises');
      await enter(tester, 'Find an exercise', 'barbell bench press');
      await tool(tester, 'Select Bench Press');
      await enter(tester, 'Find an exercise', 'barbell squat');
      await tool(tester, 'Select Squat');
      await tap(tester, 'Add · 2');
      expect(router.state.uri.path, '/workouts/editor');
      expect(find.text('Day · Wed'), findsOneWidget);
      await enter(tester, 'Weight, kg', '20.125');
      await enter(tester, 'Reps', '8');
      await enter(tester, 'Rest between sets, s', '60');
      await tap(tester, 'Done · back to week');
      await tap(tester, 'Create program');
      expect(router.state.uri.path, startsWith('/workouts/program/'));
      final data = await tester.runAsync(() => store.load());
      final p = data!.programs.single;
      expect(p.current.title, 'My Plan');
      expect(p.current.sessions, hasLength(1));
      expect(p.current.sessions.single.weekdays, [3]);
      expect(p.current.sessions.single.exercises, hasLength(2));
      expect(
        p.current.sessions.single.exercises.last.sets.single.loadMg,
        20125000,
      );
      expect(
        p.current.sessions.single.exercises.every((e) => e.restMs == 60000),
        isTrue,
      );
      await tool(tester, 'Program actions');
      await tap(tester, 'Edit program');
      await tap(tester, 'Wednesday');
      expect(find.widgetWithText(TextField, '20.125'), findsOneWidget);
      await tap(tester, 'Done · back to week');
      await enter(tester, 'Program name', 'Do not save');
      await tap(tester, 'Back');
      await tap(tester, 'Discard changes');
      expect(
        (await tester.runAsync(() => store.load()))!
            .programs
            .single
            .current
            .title,
        'My Plan',
      );
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets(
    'custom exercise joins the same multi-selection draft and saves in one composer',
    (tester) async {
      final router = createAppRouter(initialLocation: '/workouts/editor');
      addTearDown(router.dispose);
      await boot(tester, router);
      await tap(tester, 'Build manually');
      await enter(tester, 'Program name', 'Home');
      await tap(tester, 'Monday');
      await tap(tester, 'Add exercises');
      await tap(tester, 'Custom exercise');
      await enter(tester, 'Exercise name', 'My Squats');
      await tap(tester, 'Save exercise');
      expect(router.state.uri.path, '/workouts/pick');
      await tap(tester, 'Add · 1');
      await enter(tester, 'Reps', '12');
      await tool(tester, 'Add set');
      await tap(tester, 'Done · back to week');
      await tap(tester, 'Create program');
      final p = (await tester.runAsync(() => store.load()))!.programs.single;
      expect(
        p.current.sessions.single.exercises.single.sets.map((s) => s.reps),
        [12, 12],
      );
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets(
    'multi-day program allows different exercises for different days of week',
    (tester) async {
      final router = createAppRouter(initialLocation: '/workouts/editor');
      addTearDown(router.dispose);
      await boot(tester, router);
      await tap(tester, 'Build manually');
      await enter(tester, 'Program name', 'Split');
      await tap(tester, 'Monday');
      // Day 1: Add first exercise
      await tap(tester, 'Add exercises');
      await tap(tester, 'Custom exercise');
      await enter(tester, 'Exercise name', 'Custom Bench');
      await tap(tester, 'Save exercise');
      await tap(tester, 'Add · 1');

      // Add Day 2 (Tuesday)
      await tap(tester, 'Done · back to week');
      await tap(tester, 'Tuesday');
      await enter(tester, 'Workout name', 'Back');
      // Day 2: Add second exercise
      await tap(tester, 'Add exercises');
      await tap(tester, 'Custom exercise');
      await enter(tester, 'Exercise name', 'Cable Row');
      await tap(tester, 'Save exercise');
      await tap(tester, 'Add · 1');

      await tap(tester, 'Done · back to week');
      await tap(tester, 'Create program');
      final programs = (await tester.runAsync(() => store.load()))!.programs;
      expect(programs, hasLength(1));
      final program = programs.single;
      expect(program.current.title, 'Split');
      expect(program.current.sessions, hasLength(2));
      expect(
        program.current.sessions[0].exercises
            .map((e) => e.exercise.name)
            .toList(),
        ['Custom Bench'],
      );
      expect(
        program.current.sessions[1].exercises
            .map((e) => e.exercise.name)
            .toList(),
        contains('Cable Row'),
      );
      expect(program.current.sessions[1].title, 'Back');
      await tester.runAsync(() => store.selectProgram(program.id));
      final onMonday = (await tester.runAsync(() => store.load()))!
          .onDay('2026-11-02');
      final onTuesday = (await tester.runAsync(() => store.load()))!
          .onDay('2026-11-03');
      expect(
        onMonday.single.template.exercises.map((e) => e.exercise.name).toList(),
        ['Custom Bench'],
      );
      expect(
        onTuesday.single.template.exercises
            .map((e) => e.exercise.name)
            .toList(),
        contains('Cable Row'),
      );
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets(
    'filters select multiple values, keep them after apply and discard cancelled changes',
    (tester) async {
      final router = createAppRouter(initialLocation: '/workouts/catalog');
      addTearDown(router.dispose);
      await boot(tester, router);
      await tap(tester, 'Filters');
      await tap(tester, 'Chest');
      await tap(tester, 'Triceps');
      await tap(tester, 'Barbell');
      await tester.tap(find.textContaining('Show ·').first);
      await drain(tester);
      expect(find.text('Filters · 3'), findsOneWidget);
      await enter(tester, 'Find an exercise', 'barbell bench press');
      expect(find.text('Bench Press'), findsOneWidget);
      await tap(tester, 'Filters · 3');
      await tap(tester, 'Reset filters');
      await tester.binding.handlePopRoute();
      await drain(tester);
      expect(find.text('Filters · 3'), findsOneWidget);
      await tap(tester, 'Bench Press');
      expect(find.byKey(const ValueKey('exercise-title')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await drain(tester);
      expect(find.text('Filters · 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets(
    'active overview locks values; explicit edit saves atomically, cancel preserves facts, finish stores feeling',
    (tester) async {
      final p = (await tester.runAsync(fixture))!;
      await tester.runAsync(
        () => store.start(
          programId: p.id,
          templateId: p.current.sessions.single.id,
          day: '2026-11-01',
          zoneId: 'Europe/Moscow',
          offsetMinutes: 180,
        ),
      );
      final router = createAppRouter(initialLocation: '/workouts/active');
      addTearDown(router.dispose);
      await boot(tester, router);
      expect(find.text('Bench Press'), findsOneWidget);
      expect(find.text('Squat'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Rest settings'), findsNothing);
      await tool(tester, 'Confirm set 1');
      final firstFact = (await tester.runAsync(() => store.load()))!
          .completedSets
          .single;
      await tool(tester, 'Undo set 1');
      expect(
        (await tester.runAsync(() => store.load()))!.completedSets,
        isEmpty,
      );
      await tool(tester, 'Confirm set 1');
      expect(
        (await tester.runAsync(() => store.load()))!.completedSets.single.id,
        isNot(firstFact.id),
      );

      expect(
        (await tester.runAsync(() => store.load()))!.completedSets,
        hasLength(1),
      );
      await tool(tester, 'Edit workout');
      await enter(tester, 'Weight, kg', '30.5');
      await tap(tester, 'Cancel');
      expect(
        (await tester.runAsync(() => store.load()))!
            .active!
            .template
            .exercises
            .last
            .sets
            .single
            .loadMg,
        20125000,
      );
      await tool(tester, 'Edit workout');
      await enter(tester, 'Weight, kg', '30.5');
      // Drag the second exercise before the first; its typed values travel with it.
      final handles = find.byType(ReorderableDragStartListener).last;
      await tester.ensureVisible(handles);
      await tester.pumpAndSettle();
      final destination =
          tester.getCenter(find.byType(ReorderableDragStartListener).first) +
          const Offset(0, 35);
      final gesture = await tester.startGesture(tester.getCenter(handles));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveBy(const Offset(0, -30));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(destination);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 500));
      await gesture.up();
      await drain(tester);
      await tap(tester, 'Save changes');
      final edited = (await tester.runAsync(() => store.load()))!;
      expect(edited.active!.template.exercises.first.exercise.name, 'Squat');
      expect(
        edited.active!.template.exercises.first.sets.single.loadMg,
        30500000,
      );
      expect(
        edited
            .programs
            .single
            .current
            .sessions
            .single
            .exercises
            .last
            .sets
            .single
            .loadMg,
        20125000,
      );
      await tap(tester, 'Finish workout');
      expect(find.text('Workout summary'), findsOneWidget);
      expect(find.text('Workout complete'), findsNothing);
      // Leaving the result form does not finish the session.
      await tester.binding.handlePopRoute();
      await drain(tester);
      expect((await tester.runAsync(() => store.load()))!.active, isNotNull);
      await tap(tester, 'Finish workout');
      await tool(tester, 'Effort 5 of 5');
      await tap(tester, 'Note');
      await enter(tester, 'Note (optional)', 'Great');
      expect((await tester.runAsync(() => store.load()))!.active, isNotNull);
      await tap(tester, 'Done');
      expect(find.text('Feeling · 5'), findsOneWidget);
      expect(find.text('How did it feel?'), findsNothing);
      expect(find.text('Workout complete'), findsOneWidget);
      expect(find.text('Workout summary'), findsNothing);
      final finished = (await tester.runAsync(() => store.load()))!;
      expect(finished.active, isNull);
      expect(finished.history.single.difficulty, '5');
      expect(finished.history.single.note, 'Great');
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets(
    'plan exercise opens catalog details; program cards have buttons and no history',
    (tester) async {
      final p = (await tester.runAsync(fixture))!;
      final router = createAppRouter(
        initialLocation: '/workouts/program/${p.id}',
      );
      addTearDown(router.dispose);
      await boot(tester, router);
      await tap(tester, 'Bench Press');
      expect(find.byKey(const ValueKey('exercise-title')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await drain(tester);
      router.go('/workouts/programs');
      await drain(tester);
      expect(find.text('Workout history'), findsNothing);
      expect(find.widgetWithText(TextButton, 'Edit'), findsNothing);
      await tool(tester, 'Program actions');
      await tap(tester, 'Delete program');
      await tester.binding.handlePopRoute();
      await drain(tester);
      expect(
        (await tester.runAsync(() => store.load()))!.programs,
        hasLength(1),
      );
      await tool(tester, 'Program actions');
      await tap(tester, 'Delete program');
      await tap(tester, 'Delete');
      expect((await tester.runAsync(() => store.load()))!.programs, isEmpty);
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets(
    'signal preferences work before a session and denial does not enable notifications',
    (tester) async {
      final router = createAppRouter(initialLocation: '/settings/rest');
      addTearDown(router.dispose);
      await boot(tester, router);
      Future<void> setting(String label) async {
        await tap(tester, label);
        for (var i = 0; i < 30; i++) {
          await drain(tester);
          if (tester
              .widgetList<SwitchListTile>(find.byType(SwitchListTile))
              .every((w) => w.onChanged != null)) {
            return;
          }
        }
        fail('Setting did not finish saving');
      }

      await setting('Sound');
      await setting('Vibration');
      await setting('Completion notification');
      final prefs = (await tester.runAsync(() => store.restPreferences()))!;
      expect(prefs.sound, isFalse);
      expect(prefs.vibration, isFalse);
      expect(prefs.notifications, isFalse);
      final p = (await tester.runAsync(fixture))!;
      final started = (await tester.runAsync(
        () => store.start(
          programId: p.id,
          templateId: p.current.sessions.single.id,
          day: '2026-11-01',
          zoneId: 'Europe/Moscow',
          offsetMinutes: 180,
          time: const DeviceTime(1, 1, 'boot'),
        ),
      ))!;
      expect(
        (await tester.runAsync(() => store.deviceState(started.id)))!.sound,
        isFalse,
      );
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets(
    'inline program edit saves one composition and multi-add leaves the active snapshot unchanged',
    (tester) async {
      final p = (await tester.runAsync(fixture))!;
      await tester.runAsync(() => store.selectProgram(p.id));
      final router = createAppRouter(initialLocation: '/workouts');
      addTearDown(router.dispose);
      await boot(tester, router);
      router.push('/workouts/programs');
      await drain(tester);
      await tool(tester, 'Program actions');
      await tap(tester, 'Edit program');
      await enter(tester, 'Program name', 'New name');
      await tap(tester, 'Save program');
      var library = (await tester.runAsync(() => store.load()))!;
      expect(library.programs.single.current.title, 'New name');
      final current = library.programs.single;
      await tester.runAsync(
        () => store.start(
          programId: current.id,
          templateId: current.current.sessions.single.id,
          day: '2026-11-01',
          zoneId: 'Europe/Moscow',
          offsetMinutes: 180,
        ),
      );
      router.push('/workouts/catalog');
      await drain(tester);
      await enter(tester, 'Find an exercise', 'barbell bench press');
      await tool(tester, 'Add to favorites');
      await tool(tester, 'Select Bench Press');
      await tap(tester, 'Add · 1');
      await tap(tester, 'Sun');
      await tap(tester, 'Add to Sunday');
      library = (await tester.runAsync(() => store.load()))!;
      expect(
        library.programs.single.current.sessions.single.exercises,
        hasLength(3),
      );
      expect(library.active!.template.exercises, hasLength(2));
      expect(library.favorites, contains('workout-guide:exercise-bench-press'));
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  for (final kind in ResultKind.values) {
    testWidgets(
      'day editor preserves precise ${kind.name} and explicit zero rest',
      (tester) async {
        final own = (await tester.runAsync(
          () => store.saveCustom(
            expectedRevision: 0,
            name: 'My variant',
            kind: kind,
            equipment: '',
            muscles: [],
            technique: 'Technique',
          ),
        ))!;
        final router = createAppRouter(initialLocation: '/workouts');
        addTearDown(router.dispose);
        await boot(tester, router);
        router.push('/workouts/editor', extra: own);
        await drain(tester);
        // The catalog opens the day directly; naming belongs to the overview.
        await tap(tester, 'Done · back to week');
        await enter(tester, 'Program name', 'Precision');
        await tap(tester, 'Monday');
        if (kind == ResultKind.loadReps) {
          await enter(tester, 'Weight, kg', '20.125');
        }
        if (kind == ResultKind.assistedReps) {
          await enter(tester, 'Assist, kg', '15.5');
        }
        if (kind == ResultKind.duration ||
            kind == ResultKind.durationDistance) {
          await enter(tester, 'Time, s', '60.25');
        } else {
          await enter(tester, 'Reps', '8');
        }
        if (kind == ResultKind.durationDistance) {
          await enter(tester, 'Distance, m', '1250.5');
        }
        await enter(tester, 'Rest between sets, s', '0');
        await tap(tester, 'Done · back to week');
        await tap(tester, 'Create program');
        final result = (await tester.runAsync(() => store.load()))!
            .programs
            .single
            .current
            .sessions
            .single
            .exercises
            .single;
        expect(result.restMs, 0);
        if (kind == ResultKind.loadReps) {
          expect(result.sets.single.loadMg, 20125000);
        }
        if (kind == ResultKind.assistedReps) {
          expect(result.sets.single.assistanceMg, 15500000);
        }
        if (kind == ResultKind.duration ||
            kind == ResultKind.durationDistance) {
          expect(result.sets.single.durationMs, 60250);
        }
        if (kind == ResultKind.durationDistance) {
          expect(result.sets.single.distanceMm, 1250500);
        }
        expect(tester.takeException(), isNull);
        await close(tester);
      },
    );
  }

  for (final dark in [true, false]) {
    testWidgets(
      'active set and rest controls fit a narrow screen with large text dark=$dark',
      (tester) async {
        final p = (await tester.runAsync(fixture))!;
        await tester.runAsync(
          () => store.start(
            programId: p.id,
            templateId: p.current.sessions.single.id,
            day: '2026-11-01',
            zoneId: 'Europe/Moscow',
            offsetMinutes: 180,
            time: const DeviceTime(1793534400000, 1000, 'test-boot'),
          ),
        );
        final router = createAppRouter(initialLocation: '/workouts/active');
        addTearDown(router.dispose);
        await tester.binding.setSurfaceSize(const Size(320, 850));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          host(router, store, dark: dark, scale: 2, reduced: false),
        );
        await drain(tester);
        await tool(tester, 'Confirm set 1');
        expect(find.byTooltip('Skip rest').hitTestable(), findsOneWidget);
        expect(find.byTooltip('Edit workout').hitTestable(), findsOneWidget);
        await expectLater(
          find.byKey(const ValueKey('workout-canvas')),
          matchesGoldenFile(
            'goldens/active_rest_${dark ? 'dark' : 'light'}_large.png',
          ),
        );
        await tool(tester, 'Skip rest');
        await tool(tester, 'Undo set 1');
        expect(
          (await tester.runAsync(() => store.load()))!.completedSets,
          isEmpty,
        );
        expect(tester.takeException(), isNull);
        await close(tester);
      },
    );
  }

  testWidgets(
    'empty programs explain creation; program cards never start a session',
    (tester) async {
      final router = createAppRouter(initialLocation: '/workouts/programs');
      addTearDown(router.dispose);
      await boot(tester, router);
      expect(find.text('No programs yet'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(WorkoutProgramsPage),
          matching: find.text('Create program'),
        ),
        findsOneWidget,
      );
      await expectLater(
        find.byKey(const ValueKey('workout-canvas')),
        matchesGoldenFile('goldens/programs_empty_dark.png'),
      );
      final p = (await tester.runAsync(fixture))!;
      await drain(tester);
      router.go('/workouts/program/${p.id}');
      await drain(tester);
      expect(find.text('No programs yet'), findsNothing);
      expect(find.text('Start workout'), findsNothing);
      expect((await tester.runAsync(() => store.load()))!.active, isNull);
      await close(tester);
    },
  );

  testWidgets('scheduled workout menu opens a smooth contextual popup menu', (
    tester,
  ) async {
    final p = (await tester.runAsync(fixture))!;
    await tester.runAsync(() => store.selectProgram(p.id));
    final router = createAppRouter(initialLocation: '/workouts');
    addTearDown(router.dispose);
    await boot(tester, router);
    await tool(tester, 'Workout actions');
    expect(find.text('Move'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    await tester.tap(find.text('Move'));
    await tester.pumpAndSettle();
    await close(tester);
  });

  for (final dark in [true, false]) {
    testWidgets('workout surfaces match reference composition dark=$dark', (
      tester,
    ) async {
      final p = (await tester.runAsync(fixture))!;
      await tester.runAsync(() => store.selectProgram(p.id));
      final router = createAppRouter(initialLocation: '/workouts');
      addTearDown(router.dispose);
      await boot(tester, router, dark: dark);
      Future<void> shot(String name) => expectLater(
        find.byKey(const ValueKey('workout-canvas')),
        matchesGoldenFile(
          'goldens/${name}_${dark ? 'dark' : 'light'}_normal.png',
        ),
      );
      final actions = find.byType(WorkoutAction);
      expect(actions, findsNWidgets(3));
      final tiles = [for (var i = 0; i < 3; i++) tester.getRect(actions.at(i))];
      expect(tiles[0].top, closeTo(tiles[1].top, .01));
      expect(tiles[1].top, closeTo(tiles[2].top, .01));
      expect(tiles[0].width, closeTo(tiles[2].width, .01));
      expect(tiles[1].left - tiles[0].right, closeTo(12, .01));
      await shot('schedule');
      router.push('/workouts/programs');
      await drain(tester);
      await shot('programs');
      router.push('/workouts/editor', extra: p);
      await drain(tester);
      await shot('program_editor');
      await tester.binding.handlePopRoute();
      await drain(tester);
      await tester.runAsync(
        () => store.start(
          programId: p.id,
          templateId: p.current.sessions.single.id,
          day: '2026-11-01',
          zoneId: 'Europe/Moscow',
          offsetMinutes: 180,
          time: const DeviceTime(1793534400000, 1000, 'test-boot'),
        ),
      );
      router.push('/workouts/active');
      await drain(tester);
      await shot('started');
      await tool(tester, 'Confirm set 1');
      await tap(tester, 'Finish workout');
      await shot('completed');
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  }
}
