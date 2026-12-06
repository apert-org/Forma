import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart'
    hide LocalProfile, ProgressEntry;
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';
import 'package:forma/features/onboarding/application/onboarding_provider.dart';
import 'package:forma/features/progress/application/progress_provider.dart';
import 'package:forma/features/progress/domain/progress_analytics.dart';
import 'package:forma/features/progress/domain/progress_entry.dart';
import 'package:forma/features/settings/application/settings_provider.dart';
import 'package:forma/features/settings/data/settings_store.dart';
import 'package:forma/features/settings/domain/settings_preferences.dart';
import 'package:forma/features/settings/presentation/profile_page.dart';
import 'package:forma/features/settings/presentation/settings_page.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';
import 'package:go_router/go_router.dart';

class _MockProfileController extends LocalProfileController {
  _MockProfileController(this._profile);
  final LocalProfile _profile;
  @override
  Future<LocalProfile> build() async => _profile;
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });

  group('SettingsPreferences Domain', () {
    test('defaults are sane and use product defaults', () {
      const prefs = SettingsPreferences();
      expect(prefs.theme, AppThemePreference.system);
      expect(prefs.restSound, isTrue);
      expect(prefs.restVibration, isTrue);
    });

    test('toJson and fromJson are lossless and robust to unknown values', () {
      const original = SettingsPreferences(
        theme: AppThemePreference.light,
        restSound: false,
        restVibration: false,
      );
      final json = original.toJson();
      final decoded = SettingsPreferences.fromJson(json);

      expect(decoded.theme, AppThemePreference.light);
      expect(decoded.restSound, isFalse);
      expect(decoded.restVibration, isFalse);

      final darkDecoded = SettingsPreferences.fromJson(const {'theme': 'dark'});
      expect(darkDecoded.theme, AppThemePreference.dark);

      final fallback = SettingsPreferences.fromJson(const {
        'theme': 'neon',
        'weight_unit': 'stones',
      });
      expect(fallback.theme, AppThemePreference.system);
    });

    test('copyWith produces expected modified instance', () {
      const base = SettingsPreferences();
      final modified = base.copyWith(theme: AppThemePreference.light);
      expect(modified.theme, AppThemePreference.light);
    });
  });

  group('SettingsStore Database Integration', () {
    late Directory tempDir;
    late AppDatabase db;
    late SettingsStore store;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('forma_settings_test_');
      db = AppDatabase(NativeDatabase(File('${tempDir.path}/test.sqlite')));
      store = SettingsStore(db, 'local-1');
    });

    tearDown(() async {
      await db.close();
      await tempDir.delete(recursive: true);
    });

    test('loading empty store returns defaults', () async {
      final loaded = await store.load();
      expect(loaded.theme, AppThemePreference.system);
    });

    test('saving settings updates table and watch stream emits new value', () async {
      final initial = await store.load();
      expect(initial.theme, AppThemePreference.system);

      await store.save(
        const SettingsPreferences(theme: AppThemePreference.light),
      );
      final loaded = await store.load();
      expect(loaded.theme, AppThemePreference.light);

      final emitted = await store.watch().first;
      expect(emitted.theme, AppThemePreference.light);

      final row = await db
          .customSelect(
            "SELECT payload FROM workout_rest_preferences WHERE id = 'local-1'",
          )
          .getSingle();
      final payload =
          jsonDecode(row.read<String>('payload')) as Map<String, dynamic>;
      expect(payload['theme'], 'light');
      expect(payload.containsKey('notifications'), isFalse);
    });
  });

  group('SettingsPage UI', () {
    late AppDatabase uiDb;
    setUp(() {
      uiDb = AppDatabase(NativeDatabase.memory());
    });
    tearDown(() async {
      await uiDb.close();
    });

    Widget buildSettingsHarness({
      SettingsPreferences initial = const SettingsPreferences(),
      bool dark = true,
      double scale = 1,
    }) {
      return ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(uiDb),
          settingsPreferencesProvider.overrideWith(
            (ref) => Stream.value(initial),
          ),
          activeProfileProvider.overrideWith(
            () => _MockProfileController(
              const LocalProfile(id: localProfileId, displayName: 'Alex'),
            ),
          ),
        ],
        child: MaterialApp.router(
          theme: dark ? FormaTheme.dark : FormaTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: true,
            ),
            child: child!,
          ),
          routerConfig: GoRouter(
            initialLocation: '/settings',
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, _) => const SizedBox(
                  width: 390,
                  height: 1200,
                  child: SettingsPage(),
                ),
              ),
              GoRoute(
                path: '/settings/ai',
                builder: (_, _) => const Scaffold(body: Text('AI Settings')),
              ),
              GoRoute(
                path: '/onboarding',
                builder: (_, _) => const Scaffold(body: Text('Onboarding')),
              ),
            ],
          ),
        ),
      );
    }

    for (final dark in [true, false]) {
      testWidgets(
        'settings and data actions remain readable at 200% on narrow screen dark=$dark',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(320, 800));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(buildSettingsHarness(dark: dark, scale: 2));
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('export-backup-btn')),
            180,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey('export-backup-btn')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('import-backup-btn')),
            findsOneWidget,
          );
          await expectLater(
            find.byType(Scaffold).first,
            matchesGoldenFile(
              'goldens/settings_${dark ? 'dark' : 'light'}_narrow_large.png',
            ),
          );
        },
      );
    }

    testWidgets(
      'renders English settings sections and navigates to /settings/ai',
      (tester) async {
        await tester.pumpWidget(buildSettingsHarness());
        await tester.pumpAndSettle();

        expect(find.text('Settings'), findsOneWidget);
        expect(find.text('APPEARANCE'), findsOneWidget);
        expect(find.text('AI ASSISTANT'), findsOneWidget);
        expect(find.text('WORKOUTS'), findsOneWidget);
        expect(find.text('PROFILE & BODY METRICS'), findsOneWidget);
        expect(find.text('Dark'), findsOneWidget);
        expect(find.text('Light'), findsOneWidget);
        expect(find.text('System'), findsOneWidget);
        expect(find.text('Rest timer'), findsOneWidget);
        expect(find.text('Open source · GPL-3.0'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('settings-ai-btn')));
        await tester.pumpAndSettle();
        expect(find.text('AI Settings'), findsOneWidget);
      },
    );

    testWidgets('reset all data dialog can be opened and cancelled', (
      tester,
    ) async {
      await tester.pumpWidget(buildSettingsHarness());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('reset-all-data-btn')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reset-all-data-btn')));
      await tester.pumpAndSettle();

      expect(find.text('Reset all data?'), findsOneWidget);
      expect(find.byKey(const ValueKey('confirm-reset-btn')), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Reset all data?'), findsNothing);
    });

    testWidgets('renders About section with GPL-3.0 license', (tester) async {
      await tester.pumpWidget(buildSettingsHarness());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('ABOUT'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Open source · GPL-3.0'), findsOneWidget);
    });
  });

  group('ProfilePage UI', () {
    late AppDatabase uiDb;
    setUp(() {
      uiDb = AppDatabase(NativeDatabase.memory());
    });
    tearDown(() async {
      await uiDb.close();
    });

    Widget buildProfileHarness({
      String? name = 'Alex Carter',
      bool dark = true,
      double scale = 1,
      bool empty = false,
    }) {
      final router = GoRouter(
        initialLocation: '/profile',
        routes: [
          GoRoute(
            path: '/profile',
            builder: (context, state) =>
                const SizedBox(width: 390, height: 1200, child: ProfilePage()),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsPage(),
          ),
          GoRoute(
            path: '/nutrition/goals',
            builder: (context, state) =>
                const Scaffold(body: Text('Goals Page')),
          ),
          GoRoute(
            path: '/progress/measurements',
            builder: (context, state) =>
                const Scaffold(body: Text('Measurements Page')),
          ),
          GoRoute(
            path: '/progress',
            builder: (context, state) =>
                const Scaffold(body: Text('Progress Page')),
          ),
        ],
      );

      return ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(uiDb),
          settingsPreferencesProvider.overrideWith(
            (ref) => Stream.value(const SettingsPreferences()),
          ),
          localStorageProvider.overrideWith(
            (ref) async => LocalProfile(id: localProfileId, displayName: name),
          ),
          activeProfileProvider.overrideWith(
            () => _MockProfileController(
              LocalProfile(id: localProfileId, displayName: name),
            ),
          ),
          workoutLibraryProvider.overrideWith(
            (ref) => Stream.value(const WorkoutLibrary()),
          ),
          progressEntriesProvider.overrideWith(
            (ref) => Stream.value([
              if (!empty)
                const ProgressEntry(
                  id: 'weight',
                  day: '2026-11-03',
                  zoneId: 'UTC',
                  offsetMinutes: 0,
                  kind: ProgressKind.weight,
                  value: 76200000,
                ),
            ]),
          ),
          weightSummaryProvider.overrideWithValue(
            empty ? const WeightSummary() : const WeightSummary(latestKg: 76.2),
          ),
          weeklyVolumeProvider.overrideWithValue(const [
            WeeklyVolume(
              weekNumber: 1,
              tonnageKg: 14500,
              isCurrentWeek: true,
              heightPercent: 1.0,
            ),
          ]),
          todayNutritionSummaryProvider.overrideWith(
            (ref) => Stream.value(
              DayNutritionSummary(
                date: '2026-11-03',
                target: DiaryNutritionTarget.defaultTarget,
              ),
            ),
          ),
          workoutSetupProvider.overrideWith(
            (ref) async => {
              'goal': 'muscle',
              'days': [1, 2, 4, 5],
            },
          ),
        ],
        child: MaterialApp.router(
          theme: dark ? FormaTheme.dark : FormaTheme.light,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
        ),
      );
    }

    for (final dark in [true, false]) {
      testWidgets(
        'profile keeps stat heights equal on narrow screens dark=$dark',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(320, 900));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(buildProfileHarness(dark: dark, scale: 2));
          await tester.pumpAndSettle();
          final sizes = [
            for (final label in [
              'Workouts',
              'Active days',
              'Weight (kg)',
              'Calorie goal',
            ])
              tester
                  .getSize(find.byKey(ValueKey('profile-stat-$label')))
                  .height,
          ];
          expect(sizes[0], sizes[1]);
          expect(sizes[2], sizes[3]);
          await expectLater(
            find.byType(Scaffold).first,
            matchesGoldenFile(
              'goldens/profile_${dark ? 'dark' : 'light'}_narrow_large.png',
            ),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'renders avatar monogram, stat grid and menu rows with shared navigation',
      (tester) async {
        await tester.pumpWidget(buildProfileHarness());
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('standalone-title-Profile')),
          findsOneWidget,
        );
        expect(find.text('Profile'), findsOneWidget);
        expect(find.text('A'), findsOneWidget);
        expect(find.text('Alex Carter'), findsOneWidget);
        expect(find.text('Muscle gain'), findsOneWidget);

        expect(find.text('Workouts'), findsOneWidget);
        expect(find.text('Active days'), findsOneWidget);
        expect(find.text('Weight (kg)'), findsOneWidget);
        expect(find.text('Calorie goal'), findsOneWidget);
        expect(find.text('76.2'), findsOneWidget);

        expect(find.text('Nutrition goals'), findsOneWidget);
        expect(find.text('2,350 kcal'), findsOneWidget);
        expect(find.text('Weight & measurements'), findsOneWidget);
        expect(find.text('Workout history'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Forma · v1.0.0'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Settings'), findsOneWidget);
        expect(find.text('Forma · v1.0.0'), findsOneWidget);
      },
    );

    testWidgets(
      'empty profile shows missing values instead of invented facts',
      (tester) async {
        await tester.pumpWidget(buildProfileHarness(name: null, empty: true));
        await tester.pumpAndSettle();
        expect(find.text('Profile'), findsOneWidget);
        expect(find.text('Complete profile'), findsOneWidget);
        expect(find.text('Alex Carter'), findsNothing);
        expect(find.text('76.2'), findsNothing);
        expect(find.text('—'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets('tapping Settings in profile navigates to /settings', (
      tester,
    ) async {
      await tester.pumpWidget(buildProfileHarness());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Settings'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('APPEARANCE'), findsOneWidget);
    });

    testWidgets('tapping Workout history opens the progress calendar', (
      tester,
    ) async {
      await tester.pumpWidget(buildProfileHarness());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Workout history'));
      await tester.pumpAndSettle();

      expect(find.text('Progress Page'), findsOneWidget);
    });
  });
}
