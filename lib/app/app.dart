import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/diagnostics/app_diagnostics.dart';
import '../design_system/design_system.dart';
import '../features/settings/application/settings_provider.dart';
import '../features/settings/domain/settings_preferences.dart';
import 'local_storage.dart';
import 'router/app_router.dart';

enum AppFailure { startup, framework, unhandled }

class FormaApp extends ConsumerStatefulWidget {
  const FormaApp({required this.failures, this.onFirstFrameReady, super.key});

  final ValueNotifier<AppFailure?> failures;
  final VoidCallback? onFirstFrameReady;

  @override
  ConsumerState<FormaApp> createState() => _FormaAppState();
}

class _FormaAppState extends ConsumerState<FormaApp> {
  Timer? _firstFrameSafetyTimer;
  bool _firstFrameReleased = false;

  @override
  void initState() {
    super.initState();
    if (widget.onFirstFrameReady != null) {
      _firstFrameSafetyTimer = Timer(
        const Duration(milliseconds: 1500),
        _releaseFirstFrame,
      );
    }
  }

  @override
  void dispose() {
    _firstFrameSafetyTimer?.cancel();
    _firstFrameSafetyTimer = null;
    super.dispose();
  }

  void _releaseFirstFrame() {
    if (_firstFrameReleased) return;
    _firstFrameReleased = true;
    _firstFrameSafetyTimer?.cancel();
    _firstFrameSafetyTimer = null;
    widget.onFirstFrameReady?.call();
  }

  void _scheduleReleaseFirstFrame() {
    if (_firstFrameReleased || widget.onFirstFrameReady == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _releaseFirstFrame();
    });
  }

  @override
  Widget build(BuildContext context) {
    final storage = ref.watch(localStorageProvider);
    return MediaQuery.fromView(
      view: View.of(context),
      child: ValueListenableBuilder<AppFailure?>(
        valueListenable: widget.failures,
        builder: (context, failure, _) {
          if (failure != null) {
            _scheduleReleaseFirstFrame();
            return AppFailureView(
              onRetry: failure == AppFailure.startup
                  ? null
                  : () => widget.failures.value = null,
            );
          }
          final platformDark =
              MediaQuery.platformBrightnessOf(context) == Brightness.dark;
          return storage.when(
            skipLoadingOnReload: true,
            data: (_) => _LoadedFormaApp(onFirstFrameReady: _releaseFirstFrame),
            loading: () => Directionality(
              textDirection: TextDirection.ltr,
              child: ColoredBox(
                color: (platformDark ? FormaTheme.dark : FormaTheme.light)
                    .scaffoldBackgroundColor,
              ),
            ),
            error: (error, _) {
              AppDiagnostics.instance.error(
                'app',
                'storage_open_failed',
                code: error.runtimeType.toString(),
              );
              _scheduleReleaseFirstFrame();
              return AppFailureView(
                onRetry: () {
                  ref.invalidate(databaseProvider);
                  ref.invalidate(localStorageProvider);
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _LoadedFormaApp extends ConsumerStatefulWidget {
  const _LoadedFormaApp({this.onFirstFrameReady});

  final VoidCallback? onFirstFrameReady;

  @override
  ConsumerState<_LoadedFormaApp> createState() => _LoadedFormaAppState();
}

class _LoadedFormaAppState extends ConsumerState<_LoadedFormaApp> {
  static const _platformThemeChannel = MethodChannel('app.apert.forma/theme');

  bool _themeReady = false;
  bool _firstFrameNotified = false;
  AppThemePreference? _syncedPlatformTheme;
  bool _loggedThemeError = false;

  void _syncPlatformTheme(AppThemePreference preference) {
    if (_syncedPlatformTheme == preference) return;
    _syncedPlatformTheme = preference;
    final supported =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (!supported) return;
    unawaited(
      _platformThemeChannel
          .invokeMethod<void>('setTheme', {'mode': preference.name})
          .catchError((Object _) {}),
    );
  }

  void _handlePreferences(AsyncValue<SettingsPreferences> next) {
    if (next.isLoading) return;
    if (next.hasError && !_loggedThemeError) {
      _loggedThemeError = true;
      AppDiagnostics.instance.warn(
        'app',
        'settings_load_failed',
        code: next.error.runtimeType.toString(),
      );
    }
    final preference = next.value?.theme ?? AppThemePreference.system;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!_firstFrameNotified) {
        _firstFrameNotified = true;
        widget.onFirstFrameReady?.call();
      }
      _syncPlatformTheme(preference);
    });
  }

  @override
  void initState() {
    super.initState();
    final initial = ref.read(settingsPreferencesProvider);
    if (!initial.isLoading) {
      _themeReady = true;
      _handlePreferences(initial);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<SettingsPreferences>>(
      settingsPreferencesProvider,
      (_, next) => _handlePreferences(next),
    );
    final router = ref.watch(appRouterProvider);
    final preferences = ref.watch(settingsPreferencesProvider);
    final initialTheme = !_themeReady;
    final restoringTheme = !_themeReady && preferences.isLoading;
    if (!preferences.isLoading) {
      _themeReady = true;
    }
    final ready = !restoringTheme;
    final themeMode = switch (preferences.value?.theme) {
      AppThemePreference.dark => ThemeMode.dark,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.system || null => ThemeMode.system,
    };
    return MaterialApp.router(
      routerConfig: router,
      title: 'Forma',
      scrollBehavior: const FormaScrollBehavior(),
      color: FormaTokens.accent,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: FormaTheme.light,
      darkTheme: FormaTheme.dark,
      themeMode: themeMode,
      themeAnimationDuration: initialTheme
          ? Duration.zero
          : FormaMotion.duration(context, FormaMotion.theme),
      themeAnimationCurve: FormaMotion.curve,
      builder: (context, child) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final background = theme.scaffoldBackgroundColor;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: background,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
          ),
          child: ColoredBox(
            color: background,
            child: _StartupReveal(ready: ready, child: child!),
          ),
        );
      },
    );
  }
}

class _StartupReveal extends StatelessWidget {
  const _StartupReveal({required this.ready, required this.child});

  final bool ready;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: ready ? 1 : 0),
    duration: FormaMotion.duration(context, FormaMotion.screenBack),
    curve: FormaMotion.depthCurve,
    child: child,
    builder: (context, progress, child) => IgnorePointer(
      ignoring: !ready || progress == 0,
      child: ExcludeSemantics(
        excluding: !ready || progress == 0,
        child: Opacity(
          key: const ValueKey('app_theme_visibility'),
          opacity: progress,
          child: child,
        ),
      ),
    ),
  );
}

class AppFailureView extends StatelessWidget {
  const AppFailureView({this.onRetry, super.key});
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final mediaQuery =
        MediaQuery.maybeOf(context) ??
        MediaQueryData.fromView(View.of(context));
    final inherited = Theme.of(context);
    final theme = inherited.extension<FormaPalette>() != null
        ? inherited
        : mediaQuery.platformBrightness == Brightness.light
        ? FormaTheme.light
        : FormaTheme.dark;
    return Theme(
      data: theme,
      child: MediaQuery(
        data: mediaQuery,
        child: Builder(
          builder: (context) => Directionality(
            textDirection: TextDirection.ltr,
            child: ColoredBox(
              color: FormaPalette.of(context).background,
              child: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(FormaTokens.screenPadding),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              onRetry == null
                                  ? 'Could not start the app. Please reopen Forma.'
                                  : 'Could not open Forma data. Please try again.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ),
                          if (onRetry != null) ...[
                            const SizedBox(height: 22),
                            FormaButton(label: 'Retry', onPressed: onRetry),
                          ],
                          if (AppDiagnostics.instance.entries.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            FormaButton(
                              label: 'Copy log',
                              secondary: true,
                              onPressed: () => Clipboard.setData(
                                ClipboardData(
                                  text: AppDiagnostics.instance.exportText(),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
