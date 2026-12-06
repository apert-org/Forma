import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/app.dart';
import 'package:forma/app/app_config.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/identity/id_generator.dart';
import 'package:forma/core/profile/local_profile.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/features/onboarding/data/onboarding_store.dart';
import 'package:forma/features/settings/data/settings_store.dart';
import 'package:forma/features/settings/domain/settings_preferences.dart';

class _TestClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 11, 3, 12);
}

class _TestIds implements IdGenerator {
  int _counter = 0;
  @override
  String next() =>
      '00000000-0000-4000-8000-${(++_counter).toString().padLeft(12, '0')}';
}

Future<void> _runStartupScenario(
  WidgetTester tester, {
  required Brightness systemBrightness,
  bool onboardingCompleted = false,
  AppThemePreference? savedTheme,
  required String expectedText,
  required Brightness expectedBrightness,
}) async {
  tester.platformDispatcher.platformBrightnessTestValue = systemBrightness;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

  final dir = (await tester.runAsync(
    () => Directory.systemTemp.createTemp('forma-theme-'),
  ))!;
  final file = File('${dir.path}/data.sqlite');
  final clock = _TestClock(), ids = _TestIds();
  var db = AppDatabase(NativeDatabase(file));
  await tester.runAsync(() async {
    await db
        .into(db.localProfiles)
        .insert(
          LocalProfilesCompanion.insert(
            id: localProfileId,
            createdAt: clock.timestampUtc(),
            updatedAt: clock.timestampUtc(),
          ),
        );
    if (onboardingCompleted) {
      await OnboardingStore(
        db,
        clock,
      ).save({'completed': true, 'name': 'Test'});
    }
    if (savedTheme != null) {
      await SettingsStore(db).save(SettingsPreferences(theme: savedTheme));
    }
    await db.close();
    db = AppDatabase(NativeDatabase(file));
  });

  final failures = ValueNotifier<AppFailure?>(null);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(AppConfig.fromValues()),
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock),
        idGeneratorProvider.overrideWithValue(ids),
      ],
      child: FormaApp(failures: failures),
    ),
  );

  var matched = false;
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump(const Duration(milliseconds: 30));
    final target = find.text(expectedText);
    final visibility = find.byKey(const ValueKey('app_theme_visibility'));
    final painted =
        visibility.evaluate().isNotEmpty &&
        tester.widget<Opacity>(visibility).opacity == 1;
    if (target.evaluate().isNotEmpty && painted) {
      expect(
        Theme.of(tester.element(target.first)).brightness,
        expectedBrightness,
      );
      final regions = tester
          .widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .where((r) => r.value.statusBarColor == Colors.transparent);
      expect(regions, isNotEmpty);
      expect(
        regions.first.value.statusBarIconBrightness,
        expectedBrightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark,
      );
      matched = true;
      break;
    }
  }

  expect(matched, isTrue, reason: 'Expected "$expectedText" to become visible');
  expect(failures.value, isNull);
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
  await tester.runAsync(db.close);
  failures.dispose();
  await tester.runAsync(() => dir.delete(recursive: true));
}

void main() {
  testWidgets(
    'first diary frame uses saved light theme after process restart without visiting settings',
    (tester) async {
      await _runStartupScenario(
        tester,
        systemBrightness: Brightness.dark,
        onboardingCompleted: true,
        savedTheme: AppThemePreference.light,
        expectedText: 'Today',
        expectedBrightness: Brightness.light,
      );
      expect(find.text('Settings'), findsNothing);
    },
  );

  testWidgets(
    'explicit saved dark theme overrides system light theme on startup',
    (tester) async {
      await _runStartupScenario(
        tester,
        systemBrightness: Brightness.light,
        onboardingCompleted: true,
        savedTheme: AppThemePreference.dark,
        expectedText: 'Today',
        expectedBrightness: Brightness.dark,
      );
    },
  );

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets(
      'fresh onboarding page follows system brightness=$brightness by default',
      (tester) async {
        await _runStartupScenario(
          tester,
          systemBrightness: brightness,
          onboardingCompleted: false,
          expectedText: 'Set up Forma',
          expectedBrightness: brightness,
        );
      },
    );
  }

  testWidgets(
    'syncs saved light and dark themes to dev.forma/theme channel without premature system overwrite',
    (tester) async {
      const channel = MethodChannel('dev.forma/theme');
      final recordedModes = <String?>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'setTheme') {
              recordedModes.add((call.arguments as Map?)?['mode'] as String?);
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      await _runStartupScenario(
        tester,
        systemBrightness: Brightness.dark,
        onboardingCompleted: true,
        savedTheme: AppThemePreference.light,
        expectedText: 'Today',
        expectedBrightness: Brightness.light,
      );
      expect(recordedModes, ['light']);

      recordedModes.clear();
      await _runStartupScenario(
        tester,
        systemBrightness: Brightness.light,
        onboardingCompleted: true,
        savedTheme: AppThemePreference.dark,
        expectedText: 'Today',
        expectedBrightness: Brightness.dark,
      );
      expect(recordedModes, ['dark']);
    },
  );
}
