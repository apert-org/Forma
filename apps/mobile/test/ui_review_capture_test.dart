import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/app/router/app_router.dart';
import 'package:forma/core/database/app_database.dart'
    hide LocalProfile, ProgressEntry, WorkoutProgram;
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/design_system/components.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/assistant/application/assistant_provider.dart';
import 'package:forma/features/assistant/application/voice_capture.dart';
import 'package:forma/features/assistant/data/assistant_history_store.dart';
import 'package:forma/features/assistant/domain/assistant.dart';
import 'package:forma/features/assistant/presentation/assistant_consent.dart';
import 'package:forma/features/assistant/presentation/assistant_photo_review.dart';
import 'package:forma/features/assistant/presentation/assistant_sheet.dart';
import 'package:forma/features/nutrition/application/food_provider.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/data/food_store.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/domain/food_library.dart';
import 'package:forma/features/nutrition/domain/food_product.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';
import 'package:forma/features/nutrition/presentation/food_edit_sheet.dart';
import 'package:forma/features/nutrition/presentation/food_photo_page.dart';
import 'package:forma/features/nutrition/presentation/nutrition_page.dart';
import 'package:forma/features/nutrition/presentation/water_sheet.dart';
import 'package:forma/features/onboarding/application/onboarding_provider.dart';
import 'package:forma/features/progress/application/progress_provider.dart';
import 'package:forma/features/progress/data/progress_store.dart';
import 'package:forma/features/progress/domain/progress_entry.dart';
import 'package:forma/features/progress/presentation/measurements_page.dart';
import 'package:forma/features/progress/presentation/monthly_metric_sheet.dart';
import 'package:forma/features/progress/presentation/progress_day_sheet.dart';
import 'package:forma/features/progress/presentation/progress_page.dart';
import 'package:forma/features/settings/application/data_transfer_service.dart';
import 'package:forma/features/settings/application/settings_provider.dart';
import 'package:forma/features/settings/data/data_transfer_store.dart';
import 'package:forma/features/settings/data/settings_store.dart';
import 'package:forma/features/settings/domain/settings_preferences.dart';
import 'package:forma/features/settings/presentation/data_transfer_dialogs.dart';
import 'package:forma/features/settings/presentation/settings_page.dart';
import 'package:forma/features/workouts/application/catalog_provider.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:forma/features/workouts/data/exercise_catalog.dart';
import 'package:forma/features/workouts/data/workout_store.dart';
import 'package:forma/features/workouts/domain/exercise.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';
import 'package:forma/features/workouts/presentation/catalog_pages.dart';
import 'package:forma/features/workouts/presentation/workout_pages.dart';

import 'core/database/app_database_test.dart' show FixedClock, SequenceIds;
import 'features/assistant/voice_capture_test.dart' show FakeVoiceInput;

const _captureEnabled = bool.fromEnvironment('CAPTURE_REVIEW');
const _reviewDir = String.fromEnvironment('REVIEW_DIR');
const _reviewTheme = String.fromEnvironment(
  'REVIEW_THEME',
  defaultValue: 'both',
);

class _ReviewProfile extends LocalProfileController {
  _ReviewProfile(this.profile);
  final LocalProfile profile;

  @override
  Future<LocalProfile> build() async => profile;
}

class _ReviewAgentController extends AgentController {
  _ReviewAgentController(this.initial);
  final AgentState initial;

  @override
  AgentState build() => initial;
}

Future<void> _drain(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _pumpFrames(WidgetTester tester, [int count = 8]) async {
  for (var i = 0; i < count; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 40));
  }
}

Future<void> _captureBoundary(
  WidgetTester tester,
  Key boundaryKey,
  String filename,
) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(boundaryKey),
  );
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  final outDir = Directory(_reviewDir);
  if (!outDir.existsSync()) outDir.createSync(recursive: true);
  File('${outDir.path}/$filename').writeAsBytesSync(bytes!);
}

class _SeededFixture {
  _SeededFixture({
    required this.db,
    required this.clock,
    required this.ids,
    required this.nowLocal,
    required this.todayKey,
    required this.owner,
    required this.workoutStore,
    required this.foodStore,
    required this.diaryStore,
    required this.progressStore,
    required this.settingsStore,
    required this.bench,
    required this.squat,
    required this.pullup,
    required this.program,
    required this.sess2,
    required this.chicken,
    required this.lunchEntry,
  });

  final AppDatabase db;
  final FixedClock clock;
  final SequenceIds ids;
  final DateTime nowLocal;
  final String todayKey;
  final LocalProfile owner;
  final WorkoutStore workoutStore;
  final FoodStore foodStore;
  final NutritionDiaryStore diaryStore;
  final ProgressStore progressStore;
  final SettingsStore settingsStore;
  final Exercise bench;
  final Exercise squat;
  final Exercise pullup;
  final WorkoutProgram program;
  final WorkoutStart sess2;
  final FoodProduct chicken;
  final DiaryFoodEntry lunchEntry;
}

Future<_SeededFixture> _createSeededFixture(ExerciseCatalog catalog) async {
  final db = AppDatabase(NativeDatabase.memory());
  final clock = FixedClock();
  final ids = SequenceIds();
  final nowLocal = clock.nowUtc().toLocal();
  final todayKey = diaryDate(nowLocal);

  final owner = LocalProfile(id: localProfileId, displayName: 'Alex Carter');
  await db
      .into(db.localProfiles)
      .insert(
        LocalProfilesCompanion.insert(
          id: owner.id,
          displayName: Value(owner.displayName),
          createdAt: clock.nowUtc().toIso8601String(),
          updatedAt: clock.nowUtc().toIso8601String(),
        ),
      );

  final workoutStore = WorkoutStore(db, clock, ids, catalog);
  final foodStore = FoodStore(db, clock, ids, owner.id);
  final diaryStore = NutritionDiaryStore(db, clock, ids);
  final progressStore = ProgressStore(db, clock, ids);
  final settingsStore = SettingsStore(db);

  final bench = catalog.byId('workout-guide:exercise-bench-press')!;
  final squat = catalog.byId('workout-guide:exercise-squat')!;
  final pullup = catalog.byId('workout-guide:exercise-pull-up')!;

  final program = await workoutStore.saveProgram(
    expectedRevision: 0,
    standalone: false,
    title: 'Core strength program',
    effectiveFrom: todayKey,
    sessions: [
      SessionTemplate(
        id: ids.next(),
        title: 'Upper body · Strength',
        weekdays: [nowLocal.weekday, 3, 5],
        exercises: [
          Prescription(
            id: ids.next(),
            exercise: ExerciseSnapshot.catalog(bench),
            sets: const [
              PlannedSet(reps: 8, loadMg: 60000000),
              PlannedSet(reps: 8, loadMg: 60000000),
              PlannedSet(reps: 8, loadMg: 60000000),
            ],
            restMs: 90000,
          ),
          Prescription(
            id: ids.next(),
            exercise: ExerciseSnapshot.catalog(pullup),
            sets: const [PlannedSet(reps: 10), PlannedSet(reps: 10)],
            restMs: 90000,
          ),
          Prescription(
            id: ids.next(),
            exercise: ExerciseSnapshot.catalog(squat),
            sets: const [PlannedSet(reps: 8, loadMg: 80000000)],
            restMs: 120000,
          ),
        ],
      ),
    ],
  );

  final sessionTemplate = program.current.sessions.first;
  final deviceTime = DeviceTime(
    clock.nowUtc().millisecondsSinceEpoch,
    0,
    'review',
  );

  final day5Ago = diaryDate(nowLocal.subtract(const Duration(days: 5)));
  final sess1 = await workoutStore.start(
    programId: program.id,
    templateId: sessionTemplate.id,
    day: day5Ago,
    zoneId: 'Europe/Moscow',
    offsetMinutes: 180,
    time: deviceTime,
  );
  await workoutStore.completeSet(
    sessionId: sess1.id,
    exerciseId: sess1.template.exercises[0].id,
    position: 0,
    actual: const PlannedSet(reps: 8, loadMg: 55000000),
    expectedRevision: 0,
    time: deviceTime,
  );
  await workoutStore.completeSet(
    sessionId: sess1.id,
    exerciseId: sess1.template.exercises[1].id,
    position: 0,
    actual: const PlannedSet(reps: 10),
    expectedRevision: 0,
    time: deviceTime,
  );
  await workoutStore.completeSet(
    sessionId: sess1.id,
    exerciseId: sess1.template.exercises[2].id,
    position: 0,
    actual: const PlannedSet(reps: 8, loadMg: 75000000),
    expectedRevision: 0,
    time: deviceTime,
  );
  await workoutStore.finish(sess1, deviceTime);

  final day2Ago = diaryDate(nowLocal.subtract(const Duration(days: 2)));
  final sess2 = await workoutStore.start(
    programId: program.id,
    templateId: sessionTemplate.id,
    day: day2Ago,
    zoneId: 'Europe/Moscow',
    offsetMinutes: 180,
    time: deviceTime,
  );
  await workoutStore.completeSet(
    sessionId: sess2.id,
    exerciseId: sess2.template.exercises[0].id,
    position: 0,
    actual: const PlannedSet(reps: 8, loadMg: 62500000),
    expectedRevision: 0,
    time: deviceTime,
  );
  await workoutStore.completeSet(
    sessionId: sess2.id,
    exerciseId: sess2.template.exercises[1].id,
    position: 0,
    actual: const PlannedSet(reps: 12),
    expectedRevision: 0,
    time: deviceTime,
  );
  await workoutStore.completeSet(
    sessionId: sess2.id,
    exerciseId: sess2.template.exercises[2].id,
    position: 0,
    actual: const PlannedSet(reps: 8, loadMg: 85000000),
    expectedRevision: 0,
    time: deviceTime,
  );
  final finishedSess2 = await workoutStore.finish(sess2, deviceTime);

  final chicken = FoodProduct(
    id: 'food-chicken',
    accountId: owner.id,
    brand: 'Local Farm',
    name: 'Chicken breast fillet',
    nutrientsPer100g: FoodNutrients(
      energyMkcal: 113000,
      proteinMg: 23600,
      fatMg: 1900,
      carbsMg: 400,
    ),
    portions: [
      FoodPortion(id: 'portion-fillet', name: '1 fillet', massMg: 180000),
    ],
  );
  final oats = FoodProduct(
    id: 'food-oats',
    accountId: owner.id,
    name: 'Oatmeal with milk',
    nutrientsPer100g: FoodNutrients(
      energyMkcal: 102000,
      proteinMg: 3400,
      fatMg: 2600,
      carbsMg: 16200,
    ),
    portions: [FoodPortion(id: 'portion-bowl', name: 'Bowl', massMg: 250000)],
  );
  final cottage = FoodProduct(
    id: 'food-cottage',
    accountId: owner.id,
    brand: 'Dairy Co',
    name: 'Cottage cheese 5%',
    nutrientsPer100g: FoodNutrients(
      energyMkcal: 121000,
      proteinMg: 16000,
      fatMg: 5000,
      carbsMg: 3000,
    ),
    portions: [FoodPortion(id: 'portion-pack', name: 'Pack', massMg: 200000)],
  );
  await foodStore.save(chicken, expectedRevision: 0);
  await foodStore.save(oats, expectedRevision: 0);
  await foodStore.save(cottage, expectedRevision: 0);
  await foodStore.setFavorite(chicken.id, true);

  await diaryStore.saveTarget(
    const DiaryNutritionTarget(
      id: 'target-review',
      energyKcal: 2300,
      proteinG: 165,
      fatG: 70,
      carbsG: 250,
      waterMl: 2400,
    ),
    effectiveFrom: todayKey,
  );
  await diaryStore.addEntry(
    diaryDate: todayKey,
    zoneId: 'Europe/Moscow',
    offsetMinutes: 180,
    meal: MealType.breakfast,
    productId: oats.id,
    name: oats.name,
    grams: 250,
    portionName: 'Bowl',
    energyKcal: 255,
    proteinG: 8.5,
    fatG: 6.5,
    carbsG: 40.5,
  );
  final lunchEntryId = await diaryStore.addEntry(
    diaryDate: todayKey,
    zoneId: 'Europe/Moscow',
    offsetMinutes: 180,
    meal: MealType.lunch,
    productId: chicken.id,
    name: chicken.name,
    grams: 180,
    portionName: '1 fillet',
    energyKcal: 203.4,
    proteinG: 42.5,
    fatG: 3.4,
    carbsG: 0.7,
  );
  final todaySummary = await diaryStore.loadDay(todayKey);
  final lunchEntry = todaySummary.entries.firstWhere(
    (e) => e.id == lunchEntryId,
  );
  await diaryStore.addWater(
    diaryDate: todayKey,
    zoneId: 'Europe/Moscow',
    offsetMinutes: 180,
    volumeMl: 1250,
  );

  await progressStore.save(
    ProgressEntry(
      id: ids.next(),
      day: diaryDate(nowLocal.subtract(const Duration(days: 6))),
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
      kind: ProgressKind.weight,
      value: 79100000,
    ),
  );
  await progressStore.save(
    ProgressEntry(
      id: ids.next(),
      day: todayKey,
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
      kind: ProgressKind.weight,
      value: 78400000,
    ),
  );
  await progressStore.save(
    ProgressEntry(
      id: ids.next(),
      day: todayKey,
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
      kind: ProgressKind.waist,
      value: 815,
    ),
  );
  await progressStore.save(
    ProgressEntry(
      id: ids.next(),
      day: todayKey,
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
      kind: ProgressKind.wellbeing,
      note: 'Feeling great, slept 8 hours',
    ),
  );

  return _SeededFixture(
    db: db,
    clock: clock,
    ids: ids,
    nowLocal: nowLocal,
    todayKey: todayKey,
    owner: owner,
    workoutStore: workoutStore,
    foodStore: foodStore,
    diaryStore: diaryStore,
    progressStore: progressStore,
    settingsStore: settingsStore,
    bench: bench,
    squat: squat,
    pullup: pullup,
    program: program,
    sess2: finishedSess2,
    chicken: chicken,
    lunchEntry: lunchEntry,
  );
}

List<dynamic> _baseOverrides(
  _SeededFixture f,
  ExerciseCatalog catalog,
  bool dark,
) => [
  databaseProvider.overrideWithValue(f.db),
  clockProvider.overrideWithValue(f.clock),
  idGeneratorProvider.overrideWithValue(f.ids),
  deviceZoneProvider.overrideWithValue(() async => 'UTC'),
  localStorageProvider.overrideWith((ref) async => f.owner),
  activeProfileProvider.overrideWith(() => _ReviewProfile(f.owner)),
  workoutStoreProvider.overrideWith((ref) async => f.workoutStore),
  foodStoreProvider.overrideWith((ref) async => f.foodStore),
  nutritionDiaryStoreProvider.overrideWith((ref) async => f.diaryStore),
  progressStoreProvider.overrideWith((ref) async => f.progressStore),
  settingsStoreProvider.overrideWith((ref) async => f.settingsStore),
  settingsPreferencesProvider.overrideWith(
    (ref) => Stream.value(
      SettingsPreferences(
        theme: dark ? AppThemePreference.dark : AppThemePreference.light,
      ),
    ),
  ),
  exerciseCatalogProvider.overrideWith((ref) async => catalog),
  workoutSetupProvider.overrideWith(
    (ref) async => {
      'completed': true,
      'name': 'Alex Carter',
      'goal': 'muscle',
      'days': [1, 3, 5, 7],
    },
  ),
  dataTransferServiceProvider.overrideWith(
    (ref) => DataTransferService(DataTransferStore(f.db, f.clock)),
  ),
];

void main() {
  late ExerciseCatalog catalog;

  setUpAll(() async {
    if (!_captureEnabled) return;
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    final json = await rootBundle.loadString('assets/exercises/catalog.json');
    catalog = ExerciseCatalog.decode(json);
  });

  test(
    'ui review capture skipped unless CAPTURE_REVIEW=true',
    () {},
    skip: _captureEnabled,
  );

  final themes = switch (_reviewTheme) {
    'dark' => [true],
    'light' => [false],
    _ => [true, false],
  };

  group('UI Review live capture', () {
    for (final dark in themes) {
      final themeSuffix = dark ? 'dark' : 'light';

      testWidgets(
        'Test A: main navigation, workouts, nutrition, progress, settings ($themeSuffix)',
        (tester) async {
          const frameKey = ValueKey('ui-review-frame-a');
          tester.view.physicalSize = const Size(780, 1688);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final f = await _createSeededFixture(catalog);
          final router = createAppRouter(initialLocation: '/today');
          addTearDown(() async {
            router.dispose();
            await f.db.close();
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: _baseOverrides(f, catalog, dark).cast(),
              child: RepaintBoundary(
                key: frameKey,
                child: MaterialApp.router(
                  debugShowCheckedModeBanner: false,
                  routerConfig: router,
                  locale: const Locale('en'),
                  supportedLocales: const [Locale('en')],
                  localizationsDelegates: GlobalMaterialLocalizations.delegates,
                  theme: FormaTheme.light,
                  darkTheme: FormaTheme.dark,
                  themeMode: dark ? ThemeMode.dark : ThemeMode.light,
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      disableAnimations: true,
                      textScaler: TextScaler.noScaling,
                    ),
                    child: child!,
                  ),
                ),
              ),
            ),
          );
          await _drain(tester);

          // Today (1)
          await _captureBoundary(tester, frameKey, 'today_$themeSuffix.png');

          // Workouts (2..11)
          router.go('/workouts');
          await _drain(tester);
          await _captureBoundary(tester, frameKey, 'workouts_$themeSuffix.png');

          router.push('/workouts/programs');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'workout_programs_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          router.push('/workouts/program/${f.program.id}');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'workout_program_detail_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          router.push('/workouts/editor', extra: f.program);
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'workout_program_editor_week_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          router.push(
            '/workouts/editor',
            extra: EditProgramOnDay(f.program, f.todayKey),
          );
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'workout_program_editor_day_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          router.push('/workouts/catalog');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'workout_catalog_$themeSuffix.png',
          );

          await tester.tap(find.text('Filters'));
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'workout_catalog_filters_$themeSuffix.png',
          );
          final catalogCtx = tester.element(find.byType(CatalogPage));
          Navigator.of(catalogCtx, rootNavigator: true).pop();
          await _drain(tester);
          router.pop();
          await _drain(tester);

          router.push('/workouts/catalog/${Uri.encodeComponent(f.bench.key)}');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'workout_exercise_detail_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          router.push('/workouts/custom');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'workout_custom_exercise_$themeSuffix.png',
          );
          await tester.tap(find.text('Reps'));
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'select_menu_$themeSuffix.png',
          );
          final selectCtx = tester.element(
            find.byKey(const ValueKey('forma-select-menu')),
          );
          Navigator.of(selectCtx, rootNavigator: true).pop();
          await _drain(tester);
          router.pop();
          await _drain(tester);

          router.push('/workouts/history/${f.sess2.id}');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'workout_summary_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          // Nutrition (12..20)
          router.go('/nutrition');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'nutrition_$themeSuffix.png',
          );

          final nutritionCtx = tester.element(find.byType(NutritionPage));
          FoodEditSheet.show(
            nutritionCtx,
            entry: f.lunchEntry,
            onSave: (_, _) async {},
            onDelete: () async {},
          );
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'food_edit_sheet_$themeSuffix.png',
          );
          Navigator.of(nutritionCtx, rootNavigator: true).pop();
          await _drain(tester);

          showWaterSheet(nutritionCtx, f.todayKey);
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'water_sheet_$themeSuffix.png',
          );
          Navigator.of(nutritionCtx, rootNavigator: true).pop();
          await _drain(tester);

          router.push(
            '/nutrition/portion-add',
            extra: {
              'product': f.chicken,
              'targetMeal': MealType.lunch,
              'targetDate': f.nowLocal,
            },
          );
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'food_portion_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          router.push('/nutrition/products');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'food_library_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          router.push('/nutrition/products/${f.chicken.id}');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'food_product_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          router.push(
            '/nutrition/product-editor',
            extra: SavedFood(f.chicken, 1),
          );
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'food_editor_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          router.push('/nutrition/goals');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'nutrition_goals_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          // Progress (21..29)
          router.go('/progress');
          await _drain(tester);
          await _captureBoundary(tester, frameKey, 'progress_$themeSuffix.png');

          final progressCtx = tester.element(find.byType(ProgressPage));
          showProgressDaySheet(context: progressCtx, date: f.nowLocal);
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'progress_day_sheet_$themeSuffix.png',
          );
          Navigator.of(progressCtx, rootNavigator: true).pop();
          await _drain(tester);

          showMonthlyMetricSheet(progressCtx, tonnage: true);
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'progress_monthly_sheet_$themeSuffix.png',
          );
          Navigator.of(progressCtx, rootNavigator: true).pop();
          await _drain(tester);

          router.push('/progress/measurements');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'measurements_$themeSuffix.png',
          );

          await tester.tap(find.text('Add measurement'));
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'progress_entry_editor_$themeSuffix.png',
          );
          final measCtx = tester.element(find.byType(MeasurementsPage));
          Navigator.of(measCtx, rootNavigator: true).pop();
          await _drain(tester);
          router.pop();
          await _drain(tester);

          router.push('/progress/add-weight');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'add_weight_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          router.push('/progress/records');
          await _drain(tester);
          await _captureBoundary(tester, frameKey, 'records_$themeSuffix.png');
          router.pop();
          await _drain(tester);

          router.push('/progress/radar');
          await _drain(tester);
          await _captureBoundary(tester, frameKey, 'radar_$themeSuffix.png');
          router.pop();
          await _drain(tester);

          router.push('/progress/muscle');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'muscle_map_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          // Profile, Settings & Dialogs
          router.push('/profile');
          await _drain(tester);
          await _captureBoundary(tester, frameKey, 'profile_$themeSuffix.png');
          router.pop();
          await _drain(tester);

          router.push('/settings/rest');
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'settings_rest_$themeSuffix.png',
          );
          router.pop();
          await _drain(tester);

          router.push('/settings');
          await _drain(tester);
          await _captureBoundary(tester, frameKey, 'settings_$themeSuffix.png');

          final settingsCtx = tester.element(find.byType(SettingsPage));
          showDialog<void>(
            context: settingsCtx,
            builder: (_) => const ExportBackupDialog(),
          );
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'export_backup_dialog_$themeSuffix.png',
          );
          Navigator.of(settingsCtx, rootNavigator: true).pop();
          await _drain(tester);

          showDialog<void>(
            context: settingsCtx,
            builder: (_) => const ImportBackupDialog(),
          );
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'import_backup_dialog_$themeSuffix.png',
          );
          Navigator.of(settingsCtx, rootNavigator: true).pop();
          await _drain(tester);

          showDialog<void>(
            context: settingsCtx,
            builder: (_) => const ResetAllDataDialog(),
          );
          await _drain(tester);
          await _captureBoundary(
            tester,
            frameKey,
            'reset_all_data_dialog_$themeSuffix.png',
          );
          Navigator.of(settingsCtx, rootNavigator: true).pop();
          await _drain(tester);

          await tester.pumpWidget(const SizedBox());
          await _drain(tester);
        },
      );

      testWidgets('Test B: active workout & finish workout ($themeSuffix)', (
        tester,
      ) async {
        const frameKey = ValueKey('ui-review-frame-b');
        tester.view.physicalSize = const Size(780, 1688);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final f = await _createSeededFixture(catalog);
        final template = f.program.current.sessions.first;
        final deviceTime = DeviceTime(
          f.clock.nowUtc().millisecondsSinceEpoch,
          0,
          'review',
        );
        final activeSession = await f.workoutStore.start(
          programId: f.program.id,
          templateId: template.id,
          day: f.todayKey,
          zoneId: 'Europe/Moscow',
          offsetMinutes: 180,
          time: deviceTime,
        );
        await f.workoutStore.completeSet(
          sessionId: activeSession.id,
          exerciseId: activeSession.template.exercises[0].id,
          position: 0,
          actual: const PlannedSet(reps: 8, loadMg: 60000000),
          expectedRevision: 0,
          time: deviceTime,
        );

        final router = createAppRouter(initialLocation: '/workouts/active');
        addTearDown(() async {
          router.dispose();
          await f.db.close();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: _baseOverrides(f, catalog, dark).cast(),
            child: RepaintBoundary(
              key: frameKey,
              child: MaterialApp.router(
                debugShowCheckedModeBanner: false,
                routerConfig: router,
                locale: const Locale('en'),
                supportedLocales: const [Locale('en')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                theme: FormaTheme.light,
                darkTheme: FormaTheme.dark,
                themeMode: dark ? ThemeMode.dark : ThemeMode.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    disableAnimations: true,
                    textScaler: TextScaler.noScaling,
                  ),
                  child: child!,
                ),
              ),
            ),
          ),
        );
        await _pumpFrames(tester, 10);
        await _captureBoundary(
          tester,
          frameKey,
          'workout_active_$themeSuffix.png',
        );

        router.push(
          '/workouts/finish',
          extra: FinishWorkoutArgs(
            session: activeSession,
            count: 4,
            durationMs: 2820000,
            tonnageMg: 3450000000,
            incompleteTonnage: false,
            onSave: (_, _, _) async => activeSession,
          ),
        );
        await _pumpFrames(tester, 10);
        await _captureBoundary(
          tester,
          frameKey,
          'workout_finish_$themeSuffix.png',
        );

        await tester.pumpWidget(const SizedBox());
        await _pumpFrames(tester, 4);
      });

      testWidgets('Test C: AI assistant surfaces ($themeSuffix)', (
        tester,
      ) async {
        const frameKey = ValueKey('ui-review-frame-c');
        tester.view.physicalSize = const Size(780, 1688);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final f = await _createSeededFixture(catalog);
        addTearDown(() => f.db.close());

        final emptyController = _ReviewAgentController(AgentState());
        final chatController = _ReviewAgentController(
          AgentState(
            items: [
              AgentItem(
                role: 'user',
                text: 'Create a 3-day workout program and summarize this week',
              ),
              AgentItem(
                role: 'assistant',
                text: 'I prepared a foundational **3-day plan** (Mon, Wed, Fri) focused on compound lifts:\n\n- Barbell bench press — 3×8\n- Pull-ups — 2×10\n- Barbell squat — 3×8',
              ),
              AgentItem(
                role: 'tool',
                operationId: 'preview-program',
                result: {
                  'status': 'awaiting_confirmation',
                  'action_label': 'Create program',
                  'card': {
                    'title': 'New program · Full body',
                    'rows': [
                      {'label': 'Days', 'value': 'Mon, Wed, Fri'},
                      {'label': 'Barbell bench press', 'value': '3×8 · 60 kg'},
                      {'label': 'Pull-ups', 'value': '2×10'},
                      {'label': 'Barbell squat', 'value': '3×8 · 80 kg'},
                    ],
                  },
                },
              ),
            ],
          ),
        );

        final fakeThreads = [
          AssistantThreadSummary(
            id: 'thread-1',
            title: '3-day program',
            preview: 'Prepared a foundational 3-day plan (Mon, Wed, Fri)...',
            messageCount: 4,
            createdAt: f.clock.nowUtc().toIso8601String(),
            updatedAt: f.clock.nowUtc().toIso8601String(),
          ),
          AssistantThreadSummary(
            id: 'thread-2',
            title: 'Cottage cheese 5%',
            preview: 'Looked up nutrition per 100 g and prepared a card',
            messageCount: 3,
            createdAt: f.clock
                .nowUtc()
                .subtract(const Duration(days: 1))
                .toIso8601String(),
            updatedAt: f.clock
                .nowUtc()
                .subtract(const Duration(days: 1))
                .toIso8601String(),
          ),
          AssistantThreadSummary(
            id: 'thread-3',
            title: 'Weekly review',
            preview: '2 workouts completed, average protein 118 g',
            messageCount: 2,
            createdAt: f.clock
                .nowUtc()
                .subtract(const Duration(days: 3))
                .toIso8601String(),
            updatedAt: f.clock
                .nowUtc()
                .subtract(const Duration(days: 3))
                .toIso8601String(),
          ),
        ];

        Widget wrapShell(Widget child, List<dynamic> extraOverrides) {
          return ProviderScope(
            key: UniqueKey(),
            overrides: [
              ..._baseOverrides(f, catalog, dark),
              voiceInputProvider.overrideWithValue(FakeVoiceInput()),
              agentSuggestionsProvider.overrideWith(
                (ref) async => const [
                  'Review my nutrition today',
                  'Suggest a dinner with 45 g protein',
                  'How did my records change this month?',
                ],
              ),
              assistantThreadsProvider.overrideWith(
                (ref) => Stream.value(fakeThreads),
              ),
              ...extraOverrides,
            ].cast(),
            child: RepaintBoundary(
              key: frameKey,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: const Locale('en'),
                supportedLocales: const [Locale('en')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                theme: FormaTheme.light,
                darkTheme: FormaTheme.dark,
                themeMode: dark ? ThemeMode.dark : ThemeMode.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    disableAnimations: true,
                    textScaler: TextScaler.noScaling,
                  ),
                  child: child!,
                ),
                home: child,
              ),
            ),
          );
        }

        // 1. Assistant empty
        await tester.pumpWidget(
          wrapShell(
            Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FormaButton(
                    label: 'Open assistant',
                    onPressed: () => showAssistant(context),
                  ),
                ),
              ),
            ),
            [agentControllerProvider.overrideWith(() => emptyController)],
          ),
        );
        await _drain(tester);
        await tester.tap(find.text('Open assistant'));
        await _drain(tester);
        await _captureBoundary(
          tester,
          frameKey,
          'assistant_empty_$themeSuffix.png',
        );

        // 2. Assistant chat + interactive card
        await tester.pumpWidget(
          wrapShell(
            Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FormaButton(
                    label: 'Open assistant',
                    onPressed: () => showAssistant(context),
                  ),
                ),
              ),
            ),
            [agentControllerProvider.overrideWith(() => chatController)],
          ),
        );
        await _drain(tester);
        await tester.tap(find.text('Open assistant'));
        await _drain(tester);
        await _captureBoundary(
          tester,
          frameKey,
          'assistant_chat_$themeSuffix.png',
        );

        // 3. Assistant history
        await tester.tap(find.byTooltip('Chat history'));
        await _drain(tester);
        await _captureBoundary(
          tester,
          frameKey,
          'assistant_history_$themeSuffix.png',
        );

        // 4. Assistant photo/web product review
        final webFoodItem = AgentItem(
          role: 'tool',
          operationId: 'web-food-review',
          result: {
            'status': 'awaiting_confirmation',
            'photo_food': {
              'source': 'web',
              'date': f.todayKey,
              'meal': 'snack',
              'items': [
                {
                  'name': 'Cottage cheese 5%',
                  'brand': 'Dairy Co',
                  'product_id': null,
                  'grams': 200,
                  'per_100g': {
                    'energy_kcal': 121.0,
                    'protein_g': 16.0,
                    'fat_g': 5.0,
                    'carbs_g': 3.0,
                  },
                },
              ],
            },
          },
        );
        await tester.pumpWidget(
          wrapShell(AssistantPhotoReview(item: webFoodItem), [
            agentControllerProvider.overrideWith(
              () => _ReviewAgentController(AgentState(items: [webFoodItem])),
            ),
          ]),
        );
        await _drain(tester);
        await _captureBoundary(
          tester,
          frameKey,
          'assistant_photo_review_$themeSuffix.png',
        );

        // 5. Assistant consent dialog
        await tester.pumpWidget(
          wrapShell(
            Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FormaButton(
                    label: 'Consent',
                    onPressed: () => showAgentConsent(context),
                  ),
                ),
              ),
            ),
            [agentControllerProvider.overrideWith(() => emptyController)],
          ),
        );
        await _drain(tester);
        await tester.tap(find.text('Consent'));
        await _drain(tester);
        await _captureBoundary(
          tester,
          frameKey,
          'assistant_consent_$themeSuffix.png',
        );

        await tester.pumpWidget(const SizedBox());
        await _drain(tester);
      });

      testWidgets('Test D: food photo ($themeSuffix)', (tester) async {
        const frameKey = ValueKey('ui-review-frame-d');
        tester.view.physicalSize = const Size(780, 1688);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final f = await _createSeededFixture(catalog);
        addTearDown(() => f.db.close());

        // FoodPhotoPage
        await tester.pumpWidget(
          ProviderScope(
            overrides: _baseOverrides(f, catalog, dark).cast(),
            child: RepaintBoundary(
              key: frameKey,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: const Locale('en'),
                supportedLocales: const [Locale('en')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                theme: FormaTheme.light,
                darkTheme: FormaTheme.dark,
                themeMode: dark ? ThemeMode.dark : ThemeMode.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    disableAnimations: true,
                    textScaler: TextScaler.noScaling,
                  ),
                  child: child!,
                ),
                home: const FoodPhotoPage(recognize: true),
              ),
            ),
          ),
        );
        await _drain(tester);
        await _captureBoundary(tester, frameKey, 'food_photo_$themeSuffix.png');

        await tester.pumpWidget(const SizedBox());
        await _drain(tester);
      });
    }
  }, skip: !_captureEnabled);
}
