import 'dart:io';
import 'dart:ui';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/app.dart';
import 'package:forma/app/bootstrap.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart';
import 'package:forma/core/diagnostics/app_diagnostics.dart';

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
    AppDiagnostics.instance.clear();
  });

  testWidgets('startup opens the application cleanly', (tester) async {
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
    expect(find.byType(AppFailureView), findsNothing);
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets('explicit startup failure remains readable and hides details', (
    tester,
  ) async {
    final failures = ValueNotifier<AppFailure?>(AppFailure.startup);
    addTearDown(failures.dispose);
    await tester.pumpWidget(
      buildApplication(
        openDatabase: () => AppDatabase(NativeDatabase.memory()),
        failures: failures,
      ),
    );
    expect(find.byType(AppFailureView), findsOneWidget);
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
      buildApplication(failures: failures, openDatabase: () => database),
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

  testWidgets(
    'non-fatal framework and async errors log sanitized diagnostics without bricking UI',
    (tester) async {
      final failures = ValueNotifier<AppFailure?>(null);
      addTearDown(failures.dispose);
      await tester.pumpWidget(
        buildApplication(
          openDatabase: () => AppDatabase(NativeDatabase.memory()),
          failures: failures,
        ),
      );
      await finishStorage(tester);
      final fakeKey = ['sk', '1234567890abcdef'].join('-');
      final restoreFramework = installErrorHandlers(failures);
      late Widget replacement;
      try {
        FlutterError.onError!(
          FlutterErrorDetails(
            exception: StateError('failed for user@example.com key=$fakeKey'),
            stack: StackTrace.current,
          ),
        );
        replacement = ErrorWidget.builder(
          FlutterErrorDetails(exception: StateError('private-build')),
        );
      } finally {
        restoreFramework();
      }
      await tester.pump();
      await tester.pump();
      expect(failures.value, isNull);
      expect(find.byType(AppFailureView), findsNothing);
      expect(replacement, isA<AppFailureView>());
      final frameworkEntry = AppDiagnostics.instance.entries.last;
      expect(frameworkEntry.event, 'flutter_error');
      expect(frameworkEntry.code, 'StateError');
      expect(frameworkEntry.detail, isNot(contains('user@example.com')));
      expect(frameworkEntry.detail, isNot(contains(fakeKey)));

      final restorePlatform = installErrorHandlers(failures);
      late bool handled;
      try {
        handled = PlatformDispatcher.instance.onError!(
          StateError('photo at /Users/alice/private.jpg'),
          StackTrace.current,
        );
      } finally {
        restorePlatform();
      }
      await tester.pump();
      await tester.pump();
      expect(handled, isTrue);
      expect(failures.value, isNull);
      expect(find.byType(AppFailureView), findsNothing);
      final asyncEntry = AppDiagnostics.instance.entries.last;
      expect(asyncEntry.event, 'platform_error');
      expect(asyncEntry.code, 'StateError');
      expect(asyncEntry.detail, isNot(contains('/Users/alice')));
      await disposeApp(tester);
    },
  );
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
