import 'dart:io';

import 'dart:ui';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/app.dart';
import 'package:forma/app/app_config.dart';
import 'package:forma/app/bootstrap.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory support;
  setUpAll(() async {
    support = await Directory.systemTemp.createTemp('forma-bootstrap-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => support.path,
        );
  });
  tearDownAll(() async => support.delete(recursive: true));

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('startup opens the configured application', (tester) async {
    final previousFramework = FlutterError.onError;
    final previousPlatform = PlatformDispatcher.instance.onError;
    final previousBuilder = ErrorWidget.builder;
    try {
      startApplication(
        openDatabase: () => AppDatabase(NativeDatabase.memory()),
      );
    } finally {
      FlutterError.onError = previousFramework;
      PlatformDispatcher.instance.onError = previousPlatform;
      ErrorWidget.builder = previousBuilder;
    }
    await finishStorage(tester);
    await tester.pump();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FormaApp)),
    );
    expect(
      container.read(appConfigProvider)?.environment,
      loadAppConfig().environment,
    );
    expect(find.byType(AppFailureView), findsNothing);
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  test('loadAppConfig initializes without throwing', () {
    final config = loadAppConfig();
    expect(config.environment, AppEnvironment.dev);
  });

  test('configuration selects environments strictly', () {
    expect(AppConfig.fromValues().environment, AppEnvironment.dev);
    for (final environment in AppEnvironment.values) {
      final config = AppConfig.fromValues(
        environment: environment.name,
        releaseMode: true,
      );
      expect(config.environment, environment);
    }
    expect(
      () => AppConfig.fromValues(releaseMode: true),
      throwsFormatException,
    );
    expect(
      () => AppConfig.fromValues(environment: 'unknown'),
      throwsFormatException,
    );
  });

  testWidgets('bootstrap installs an isolated, replaceable configuration', (
    tester,
  ) async {
    final failures = ValueNotifier<AppFailure?>(null);
    addTearDown(failures.dispose);
    final config = AppConfig.fromValues(environment: 'staging');
    await tester.pumpWidget(
      buildApplication(
        openDatabase: () => AppDatabase(NativeDatabase.memory()),
        loadConfig: () => config,
        failures: failures,
      ),
    );
    await finishStorage(tester);
    await tester.pump();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FormaApp)),
    );
    expect(container.read(appConfigProvider), same(config));
    expect(find.byType(AppFailureView), findsNothing);
    final alternate = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig.fromValues(environment: 'production'),
        ),
      ],
    );
    addTearDown(alternate.dispose);
    expect(
      alternate.read(appConfigProvider)?.environment,
      AppEnvironment.production,
    );
    expect(container.read(appConfigProvider), same(config));
    await disposeApp(tester);
  });

  testWidgets('startup failure remains readable and does not expose details', (
    tester,
  ) async {
    final failures = ValueNotifier<AppFailure?>(null);
    addTearDown(failures.dispose);
    await tester.pumpWidget(
      buildApplication(
        openDatabase: () => AppDatabase(NativeDatabase.memory()),
        loadConfig: () => throw StateError('private-token-and-email'),
        failures: failures,
      ),
    );
    expect(failures.value, AppFailure.configuration);
    expect(find.byType(AppFailureView), findsOneWidget);
    expect(find.textContaining('private-token'), findsNothing);
    final view = tester.view;
    view.physicalSize = const Size(320, 640);
    view.devicePixelRatio = 1;
    addTearDown(view.resetPhysicalSize);
    addTearDown(view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Could not start'), findsOneWidget);
  });

  testWidgets('database open failure is safe and never exposes details', (
    tester,
  ) async {
    final failures = ValueNotifier<AppFailure?>(null);
    addTearDown(failures.dispose);
    final database = AppDatabase(
      NativeDatabase.memory(
        setup: (_) {
          throw StateError('private-database-path');
        },
      ),
    );
    await tester.pumpWidget(
      buildApplication(
        loadConfig: AppConfig.fromValues,
        failures: failures,
        openDatabase: () => database,
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FormaApp)),
    );
    await tester.runAsync(() async {
      await expectLater(
        container.read(localStorageProvider.future),
        throwsStateError,
      );
    });
    await tester.pumpAndSettle();
    expect(find.byType(AppFailureView), findsOneWidget);
    expect(find.textContaining('private-database'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final dark in [true, false]) {
    testWidgets(
      'emergency view survives without the application theme dark=$dark',
      (tester) async {
        await tester.pumpWidget(
          Theme(
            data: ThemeData(
              brightness: dark ? Brightness.dark : Brightness.light,
            ),
            child: const AppFailureView(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Could not start'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('retry recreates storage after a transient open failure', (
    tester,
  ) async {
    final failures = ValueNotifier<AppFailure?>(null);
    addTearDown(failures.dispose);
    var opens = 0;
    await tester.pumpWidget(
      buildApplication(
        loadConfig: AppConfig.fromValues,
        failures: failures,
        openDatabase: () => AppDatabase(
          NativeDatabase.memory(
            setup: (_) {
              if (++opens == 1) throw StateError('transient');
            },
          ),
        ),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FormaApp)),
    );
    await tester.runAsync(
      () => expectLater(
        container.read(localStorageProvider.future),
        throwsStateError,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppFailureView), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.runAsync(() async {
      await container.read(localStorageProvider.future);
    });
    await tester.pumpAndSettle();
    expect(opens, 2);
    expect(find.byType(AppFailureView), findsNothing);
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets('framework and asynchronous errors use a safe fallback', (
    tester,
  ) async {
    final failures = ValueNotifier<AppFailure?>(null);
    addTearDown(failures.dispose);
    await tester.pumpWidget(
      buildApplication(
        openDatabase: () => AppDatabase(NativeDatabase.memory()),
        loadConfig: AppConfig.fromValues,
        failures: failures,
      ),
    );
    await finishStorage(tester);
    final restoreFramework = installErrorHandlers(failures);
    late Widget replacement;
    try {
      FlutterError.onError!(
        FlutterErrorDetails(exception: StateError('private-diary')),
      );
      replacement = ErrorWidget.builder(
        FlutterErrorDetails(exception: StateError('private-build')),
      );
    } finally {
      // Restore the test binding's handler before pumping/asserting.
      restoreFramework();
    }
    await tester.pump();
    await tester.pump();
    expect(failures.value, AppFailure.framework);
    expect(find.byType(AppFailureView), findsOneWidget);
    expect(find.textContaining('private-diary'), findsNothing);
    expect(replacement, isA<AppFailureView>());

    final restorePlatform = installErrorHandlers(failures);
    late bool handled;
    try {
      handled = PlatformDispatcher.instance.onError!(
        StateError('private-photo'),
        StackTrace.current,
      );
    } finally {
      restorePlatform();
    }
    await tester.pump();
    await tester.pump();
    expect(handled, isTrue);
    expect(failures.value, AppFailure.unhandled);
    expect(find.textContaining('private-photo'), findsNothing);
    await disposeApp(tester);
  });
}

Future<void> disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
  await tester.runAsync(
    () async => Future<void>.delayed(const Duration(milliseconds: 10)),
  );
}

Future<void> finishStorage(WidgetTester tester) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(FormaApp)),
  );
  await tester.runAsync(() async {
    await container.read(localStorageProvider.future);
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pumpAndSettle();
}
