import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/diagnostics/app_diagnostics.dart';
import 'local_storage.dart';
import 'app.dart';
import 'app_config.dart';

AppConfig loadAppConfig() => AppConfig.fromValues(
  environment: const String.fromEnvironment(
    'FORMA_ENV',
    defaultValue: kReleaseMode ? 'production' : 'dev',
  ),
  releaseMode: kReleaseMode,
);

Widget buildApplication({
  required AppConfig Function() loadConfig,
  required ValueNotifier<AppFailure?> failures,
  AppDatabase Function()? openDatabase,
  VoidCallback? onFirstFrameReady,
}) {
  AppConfig? config;
  try {
    config = loadConfig();
  } catch (_) {
    // Do not expose configuration values or exception contents.
    failures.value = AppFailure.configuration;
  }
  return ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(config),
      if (openDatabase != null)
        databaseProvider.overrideWith((ref) {
          final database = openDatabase();
          ref.onDispose(() => unawaited(database.close()));
          return database;
        }),
    ],
    child: FormaApp(failures: failures, onFirstFrameReady: onFirstFrameReady),
  );
}

// Restore hooks when a test or another application owner releases them.
VoidCallback installErrorHandlers(ValueNotifier<AppFailure?> failures) {
  final previousFramework = FlutterError.onError;
  final previousPlatform = PlatformDispatcher.instance.onError;
  final previousBuilder = ErrorWidget.builder;

  void report(AppFailure failure) {
    // A framework failure may occur during build. Notify after that stack ends.
    scheduleMicrotask(() => failures.value = failure);
  }

  FlutterError.onError = (details) {
    if (details.silent) return;
    AppDiagnostics.instance.error(
      'app',
      'flutter_error',
      code: details.exception.runtimeType.toString(),
      detail: details.exceptionAsString(),
    );
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
    report(AppFailure.framework);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppDiagnostics.instance.error(
      'app',
      'platform_error',
      code: error.runtimeType.toString(),
      detail: '$error',
    );
    if (kDebugMode) {
      debugPrint('Unhandled async error: $error\n$stack');
    }
    report(AppFailure.unhandled);
    return true;
  };
  ErrorWidget.builder = (_) => const AppFailureView();
  return () {
    FlutterError.onError = previousFramework;
    PlatformDispatcher.instance.onError = previousPlatform;
    ErrorWidget.builder = previousBuilder;
  };
}

void startApplication({AppDatabase Function()? openDatabase}) {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  binding.deferFirstFrame();
  var released = false;
  void releaseFirstFrame() {
    if (released) return;
    released = true;
    binding.allowFirstFrame();
  }

  final failures = ValueNotifier<AppFailure?>(null);
  installErrorHandlers(failures);
  runApp(
    buildApplication(
      loadConfig: loadAppConfig,
      failures: failures,
      openDatabase: openDatabase,
      onFirstFrameReady: releaseFirstFrame,
    ),
  );
}
