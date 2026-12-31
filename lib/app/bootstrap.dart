import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/diagnostics/app_diagnostics.dart';
import 'app.dart';
import 'local_storage.dart';

String _formatErrorDetail(Object error, StackTrace? stack) {
  final buffer = StringBuffer();
  if (kDebugMode) {
    buffer.write(error);
  } else {
    buffer.write(error.runtimeType);
  }
  final topFrame = stack
      ?.toString()
      .split('\n')
      .map((line) => line.trim())
      .firstWhere((line) => line.isNotEmpty, orElse: () => '');
  if (topFrame != null && topFrame.isNotEmpty) {
    buffer
      ..write(' @ ')
      ..write(topFrame);
  }
  return sanitizeDiagnosticText(buffer.toString());
}

Widget buildApplication({
  required ValueNotifier<AppFailure?> failures,
  AppDatabase Function()? openDatabase,
  VoidCallback? onFirstFrameReady,
}) {
  return ProviderScope(
    overrides: [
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

/// Installs global error handlers that record sanitized diagnostics.
/// Non-fatal framework/async errors are logged without tearing down an active
/// session; [AppFailureView] is reserved for fatal startup/root failures and
/// broken widget subtrees.
VoidCallback installErrorHandlers(ValueNotifier<AppFailure?> failures) {
  final previousFramework = FlutterError.onError;
  final previousPlatform = PlatformDispatcher.instance.onError;
  final previousBuilder = ErrorWidget.builder;

  FlutterError.onError = (details) {
    if (details.silent) return;
    AppDiagnostics.instance.error(
      'app',
      'flutter_error',
      code: details.exception.runtimeType.toString(),
      detail: _formatErrorDetail(details.exception, details.stack),
    );
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppDiagnostics.instance.error(
      'app',
      'platform_error',
      code: error.runtimeType.toString(),
      detail: _formatErrorDetail(error, stack),
    );
    if (kDebugMode) {
      debugPrint('Unhandled async error: $error\n$stack');
    }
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
      failures: failures,
      openDatabase: openDatabase,
      onFirstFrameReady: releaseFirstFrame,
    ),
  );
}
