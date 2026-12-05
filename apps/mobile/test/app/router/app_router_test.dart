import 'dart:ui' show SemanticsAction;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/app.dart';
import 'package:forma/app/app_config.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/app/router/app_router.dart';
import 'package:forma/app/router/app_shell.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/design_system/page_motion.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';
import 'package:forma/features/onboarding/application/onboarding_provider.dart';
import 'package:forma/features/onboarding/data/onboarding_store.dart';
import 'package:forma/features/progress/application/progress_provider.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';
import 'package:forma/features/workouts/presentation/workout_pages.dart';
import 'package:go_router/go_router.dart';

// Match the reference calendar independently of the day the tests run.
class RouterTestClock implements Clock {
  const RouterTestClock();

  @override
  DateTime nowUtc() => DateTime(2026, 11, 3, 12).toUtc();
}

Widget host(
  GoRouter router, {
  bool dark = true,
  double scale = 1,
  bool reduced = true,
}) => ProviderScope(
  overrides: [
    monthlyNutritionCaloriesProvider.overrideWith(
      (ref) => const Stream.empty(),
    ),
    clockProvider.overrideWithValue(const RouterTestClock()),
    progressEntriesProvider.overrideWith((ref) => Stream.value([])),
    workoutSetupProvider.overrideWith((ref) async => null),
    workoutLibraryProvider.overrideWith(
      (ref) => Stream.value(const WorkoutLibrary()),
    ),
    todayNutritionSummaryProvider.overrideWith(
      (ref) => Stream.value(DayNutritionSummary(date: '2026-11-03')),
    ),
    currentNutritionSummaryProvider.overrideWith(
      (ref) => Stream.value(DayNutritionSummary(date: '2026-11-03')),
    ),
    weekActivityProvider.overrideWith((ref, monday) => Stream.value(const {})),
    activeProfileProvider.overrideWith(
      () => FixtureProfile(
        const LocalProfile(id: localProfileId, displayName: 'Alex Carter'),
      ),
    ),
    localStorageProvider.overrideWith((ref) async {}),
  ],
  child: MaterialApp.router(
    debugShowCheckedModeBanner: false,
    routerConfig: router,
    theme: dark ? FormaTheme.dark : FormaTheme.light,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
        disableAnimations: reduced,
      ),
      child: child!,
    ),
  ),
);

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  setUpAll(() async {
    final loader = FontLoader('Onest')
      ..addFont(rootBundle.load('assets/fonts/Onest.ttf'));
    await loader.load();
  });

  testWidgets('diary fades in after replacing the onboarding route', (
    tester,
  ) async {
    final router = createAppRouter(initialLocation: '/onboarding');
    addTearDown(router.dispose);
    await tester.pumpWidget(host(router, reduced: false));
    await tester.pumpAndSettle();

    router.go('/today');
    await tester.pump();
    double diaryOpacity() => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.byType(AppShell),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    expect(diaryOpacity(), 0);
    await tester.pump(const Duration(milliseconds: 120));
    expect(diaryOpacity(), allOf(greaterThan(0), lessThan(1)));
    await tester.pumpAndSettle();
    expect(diaryOpacity(), 1);
  });

  testWidgets(
    'tabs preserve scroll and nutrition date; empty workout library has a real week selector',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 420));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = createAppRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(host(router, scale: 2));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Next day'), findsNothing);
      await tester.tap(find.byTooltip('Workouts'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Next day'), findsNothing);
      expect(find.byKey(const ValueKey('date-Workouts')), findsOneWidget);
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(WorkoutsPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, -180));
      await tester.pumpAndSettle();
      final offset = scroll.position.pixels;
      expect(offset, greaterThan(0));
      await tester.tap(find.byTooltip('Nutrition'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/nutrition');
      final initial = tester
          .widget<Text>(find.byKey(const ValueKey('date-Nutrition')))
          .data;
      await tester.tap(find.byTooltip('Next day'));
      await tester.tap(find.byTooltip('Next day'));
      await tester.pumpAndSettle();
      final nutritionDate = tester
          .widget<Text>(find.byKey(const ValueKey('date-Nutrition')))
          .data;
      expect(nutritionDate, isNot(initial));
      await tester.tap(find.byTooltip('Workouts'));
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, offset);
      await tester.tap(find.byTooltip('Workouts'));
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, offset);
      await tester.drag(find.byType(ListView).first, const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('date-Workouts')), findsOneWidget);
      await tester.tap(find.byTooltip('Nutrition'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('date-Nutrition'))).data,
        nutritionDate,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'profile and active workout are fullscreen and system Back restores branch',
    (tester) async {
      final router = createAppRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(host(router, reduced: false));
      await tester.pumpAndSettle();
      for (final label in ['Workouts', 'Nutrition', 'Progress']) {
        await tester.tap(find.byTooltip(label));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/profile');
      expect(find.byType(FormaDock), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/progress');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/today');
      await tester.tap(find.byTooltip('Workouts'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Create').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create').first);
      await tester.pumpAndSettle();
      expect(find.text('New program'), findsOneWidget);
      expect(router.state.uri.path, '/workouts/editor');
      expect(find.byType(FormaDock), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/workouts');
      expect(find.byType(FormaDock), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/today');
      // False hands Back to the platform when no app page remains to pop.
      expect(await tester.binding.handlePopRoute(), isFalse);
    },
  );

  for (final dark in [true, false]) {
    testWidgets(
      'dock semantics, safe areas, 200% text and keyboard ${dark ? 'dark' : 'light'}',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 720));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        tester.view.devicePixelRatio = 1;
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 34);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPadding);
        final router = createAppRouter(initialLocation: '/workouts');
        addTearDown(router.dispose);
        await tester.pumpWidget(host(router, dark: dark, scale: 2));
        await tester.pumpAndSettle();
        final semantics = tester.ensureSemantics();
        for (final label in FormaDock.labels) {
          expect(find.bySemanticsLabel(label), findsWidgets);
          expect(
            tester
                .getSemantics(find.bySemanticsLabel(label).last)
                .getSemanticsData()
                .hasAction(SemanticsAction.tap),
            isTrue,
          );
        }
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        expect(
          tester.getBottomRight(find.byType(FormaDock)).dy,
          lessThanOrEqualTo(720 - 34 - 16),
        );
        await tester.drag(find.byType(ListView).first, const Offset(0, -1600));
        await tester.pumpAndSettle();
        final actionBottom = tester.getBottomRight(find.text('Create').last).dy;
        expect(
          actionBottom,
          lessThan(tester.getTopLeft(find.byType(FormaDock)).dy),
        );
        await expectLater(
          find.byType(Scaffold).first,
          matchesGoldenFile(
            'goldens/shell_${dark ? 'dark' : 'light'}_large.png',
          ),
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        expect(find.byType(FormaDock), findsNothing);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(find.byType(FormaDock), findsOneWidget);
        expect(tester.takeException(), isNull);
        semantics.dispose();
      },
    );
  }
  testWidgets('direct active-workout URL has a predictable back destination', (
    tester,
  ) async {
    final router = createAppRouter(initialLocation: '/workouts/active');
    addTearDown(router.dispose);
    await tester.pumpWidget(host(router));
    await tester.pumpAndSettle();
    expect(find.byType(FormaDock), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/workouts');
    expect(find.byType(FormaDock), findsOneWidget);
  });
  testWidgets('unknown URL is safe and can return home', (tester) async {
    final router = createAppRouter(initialLocation: '/missing');
    addTearDown(router.dispose);
    await tester.pumpWidget(host(router));
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/today');
  });
  testWidgets(
    'dock transitions end without width overflow and reduced motion is immediate',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = createAppRouter();
      addTearDown(router.dispose);
      for (final reduced in [false, true]) {
        await tester.pumpWidget(host(router, reduced: reduced, scale: 2));
        await tester.pumpAndSettle();
        for (final label in ['Workouts', 'Nutrition', 'Progress', 'Today']) {
          await tester.tap(find.byTooltip(label));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));
          expect(tester.takeException(), isNull);
          await tester.pumpAndSettle();
        }
        if (!reduced) {
          final selection = find.byKey(const ValueKey('dock-selection'));
          await tester.tap(find.byTooltip('Workouts'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 80));
          final before = tester.getTopLeft(selection);
          await tester.tap(find.byTooltip('Nutrition'));
          await tester.pump();
          expect(tester.getTopLeft(selection).dx, closeTo(before.dx, .01));
          await tester.pump(const Duration(milliseconds: 60));
          await tester.tap(find.byTooltip('Progress'));
          await tester.pumpAndSettle();
          expect(router.state.uri.path, '/progress');
          expect(tester.takeException(), isNull);
        }
      }
    },
  );
  for (final (dark, scale, reduced, width, columns) in [
    (true, 1.0, false, 390.0, 4),
    (false, 2.0, true, 400.0, 2),
    (true, 2.6, true, 320.0, 1),
  ]) {
    testWidgets(
      'held dock capsule follows touch and commits on release ($columns columns)',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 720));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final router = createAppRouter(initialLocation: '/today');
        addTearDown(router.dispose);
        await tester.pumpWidget(
          host(router, dark: dark, scale: scale, reduced: reduced),
        );
        await tester.pumpAndSettle();
        final capsule = find.byKey(const ValueKey('dock-selection'));
        final today = tester.getCenter(find.byTooltip('Today'));
        final workouts = tester.getCenter(find.byTooltip('Workouts'));
        final progress = tester.getCenter(find.byTooltip('Progress'));
        final start = tester.getCenter(capsule);
        expect(workouts.dy > today.dy, columns == 1);
        expect(progress.dy > today.dy, columns < 4);

        Future<TestGesture> hold(Offset position) async {
          final touch = await tester.startGesture(position);
          await tester.pump(const Duration(milliseconds: 550));
          return touch;
        }

        final swipe = await tester.startGesture(today);
        await swipe.moveTo(progress);
        await tester.pump(const Duration(milliseconds: 550));
        await swipe.up();
        await tester.pumpAndSettle();
        expect(tester.getCenter(capsule), start);
        expect(router.state.uri.path, '/today');

        final inactive = await hold(workouts);
        await inactive.moveTo(progress);
        await inactive.up();
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/today');

        final stationary = await hold(today);
        await stationary.up();
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/today');

        final drag = await hold(today);
        final halfway = Offset.lerp(today, progress, .5)!;
        await drag.moveTo(halfway);
        await tester.pump();
        expect((tester.getCenter(capsule) - halfway).distance, lessThan(.01));
        expect(router.state.uri.path, '/today');
        await drag.moveTo(today);
        await tester.pump();
        expect(tester.getCenter(capsule), start);
        await drag.moveTo(progress);
        await tester.pump();
        expect((tester.getCenter(capsule) - progress).distance, lessThan(.01));
        final drop = Offset.lerp(progress, today, .04)!;
        await drag.moveTo(drop);
        await tester.pump();
        await drag.up();
        await tester.pump();
        expect(
          (tester.getCenter(capsule) - (reduced ? progress : drop)).distance,
          lessThan(.01),
        );
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/progress');

        final cancelled = await hold(progress);
        await cancelled.moveTo(today);
        await tester.pump();
        await cancelled.cancel();
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/progress');
        expect((tester.getCenter(capsule) - progress).distance, lessThan(.01));

        final outside = await hold(progress);
        await outside.moveTo(today);
        await tester.pump();
        await outside.moveBy(const Offset(0, -300));
        await outside.up();
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/progress');
        expect((tester.getCenter(capsule) - progress).distance, lessThan(.01));
        final back = await hold(progress);
        await back.moveTo(today);
        await back.up();
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/today');
        await tester.tap(find.byTooltip('Workouts'));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/workouts');
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'depth transitions scale and dissolve symmetrically without pop delay',
    (tester) async {
      final router = createAppRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(host(router, reduced: false));
      await tester.pumpAndSettle();
      final title = find.byKey(const ValueKey('section-title-Today'));
      final origin = tester.getTopLeft(title);
      double opacityOf(Finder finder) {
        final motion = find
            .ancestor(of: finder, matching: find.byType(FormaPageMotion))
            .first;
        return tester
            .widget<Opacity>(
              find.descendant(of: motion, matching: find.byType(Opacity)).first,
            )
            .opacity;
      }

      double scaleOf(Finder finder) {
        final motion = find
            .ancestor(of: finder, matching: find.byType(FormaPageMotion))
            .first;
        return tester
            .widget<Transform>(
              find
                  .descendant(of: motion, matching: find.byType(Transform))
                  .first,
            )
            .transform
            .storage[0];
      }

      await tester.tap(find.byTooltip('Profile'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final enteringProfile = find.byKey(
        const ValueKey('standalone-title-Profile'),
      );
      expect(scaleOf(title), greaterThan(1.0));
      expect(opacityOf(title), lessThan(1.0));
      expect(scaleOf(enteringProfile), lessThan(1.0));
      expect(opacityOf(enteringProfile), allOf(greaterThan(0), lessThan(1)));

      await tester.pump(const Duration(milliseconds: 30));
      expect(
        opacityOf(title) + opacityOf(enteringProfile),
        greaterThanOrEqualTo(0.70),
      );

      await tester.pumpAndSettle();
      expect(scaleOf(enteringProfile), closeTo(1.0, .001));
      expect(opacityOf(enteringProfile), 1.0);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(opacityOf(enteringProfile), lessThan(1.0));
      expect(scaleOf(enteringProfile), lessThan(1.0));
      expect(opacityOf(title), greaterThan(0.0));
      expect(scaleOf(title), greaterThan(1.0));
      await tester.pump(const Duration(milliseconds: 53));
      expect(opacityOf(enteringProfile), lessThan(0.5));

      await tester.pumpAndSettle();
      expect(tester.getTopLeft(title), origin);
      expect(scaleOf(title), closeTo(1.0, .001));
      expect(opacityOf(title), 1.0);

      await tester.tap(find.byTooltip('Progress'));
      await tester.pump();
      final progress = find.byKey(const ValueKey('section-title-Progress'));
      final enteringY = tester.getTopLeft(progress).dy;
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(progress).dy, enteringY);
    },
  );
  testWidgets(
    'main dock tabs slide directionally right and left with steady dock',
    (tester) async {
      final router = createAppRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(host(router, reduced: false));
      await tester.pumpAndSettle();

      final dock = tester.getRect(find.byType(FormaDock));
      final today = find.byKey(const ValueKey('section-title-Today'));
      final todayOrigin = tester.getTopLeft(today);

      // Moving right: Today (0) -> Workouts (1)
      await tester.tap(find.byTooltip('Workouts'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final workouts = find.byKey(const ValueKey('section-title-Workouts'));
      expect(tester.getTopLeft(workouts).dx, greaterThan(todayOrigin.dx));
      expect(tester.getTopLeft(today).dx, lessThan(todayOrigin.dx));
      expect(tester.getTopLeft(workouts).dy, closeTo(todayOrigin.dy, .01));
      expect(tester.getRect(find.byType(FormaDock)), dock);
      await tester.pumpAndSettle();
      final workoutsOrigin = tester.getTopLeft(workouts);
      expect(workoutsOrigin.dx, closeTo(todayOrigin.dx, .01));

      // Moving left: Workouts (1) -> Today (0)
      await tester.tap(find.byTooltip('Today'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.getTopLeft(today).dx, lessThan(todayOrigin.dx));
      expect(tester.getTopLeft(workouts).dx, greaterThan(workoutsOrigin.dx));
      expect(tester.getTopLeft(today).dy, closeTo(todayOrigin.dy, .01));
      expect(tester.getRect(find.byType(FormaDock)), dock);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(today), todayOrigin);
    },
  );
  testWidgets('rapid dock bursts never trigger framework failures', (
    tester,
  ) async {
    final failures = ValueNotifier<AppFailure?>(null);
    addTearDown(failures.dispose);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await OnboardingStore(
        db,
        const RouterTestClock(),
      ).save({'completed': true});
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          appConfigProvider.overrideWithValue(AppConfig.fromValues()),
        ],
        child: FormaApp(failures: failures),
      ),
    );
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    for (var step = 0; step < 120; step++) {
      final index = [1, 2, 0, 3, 2, 1, 3, 0][step % 8];
      await tester.tap(find.byTooltip(FormaDock.labels[index]));
      await tester.pump(Duration(milliseconds: [1, 8, 16, 0][step % 4]));
      expect(tester.takeException(), isNull, reason: 'burst step $step');
    }
    await tester.pumpAndSettle();
    final router = ProviderScope.containerOf(
      tester.element(find.byType(FormaApp)),
    ).read(appRouterProvider);
    expect(router.state.uri.path, '/today');
    expect(failures.value, isNull);
    expect(find.byType(AppFailureView), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  for (final dark in [true, false]) {
    testWidgets(
      'overlapping screens share canvas and dock stays fixed ${dark ? 'dark' : 'light'}',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final router = createAppRouter();
        addTearDown(router.dispose);
        const frame = ValueKey('motion-frame');
        await tester.pumpWidget(
          RepaintBoundary(
            key: frame,
            child: host(router, dark: dark, reduced: false),
          ),
        );
        await tester.pumpAndSettle();
        final dock = tester.getRect(find.byType(FormaDock));
        final today = find.byKey(const ValueKey('section-title-Today'));
        final initialY = tester.getTopLeft(today).dy;
        await tester.tap(find.byTooltip('Workouts'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        final workouts = find.byKey(const ValueKey('section-title-Workouts'));
        List<double> opacities(Finder finder) => tester
            .widgetList<Opacity>(
              find.ancestor(of: finder, matching: find.byType(Opacity)),
            )
            .map((w) => w.opacity)
            .toList();
        expect(opacities(today).any((v) => v > 0 && v < 1), isTrue);
        expect(opacities(workouts).any((v) => v > 0 && v < 1), isTrue);
        expect(tester.getTopLeft(today).dy, closeTo(initialY, .01));
        expect(tester.getRect(find.byType(FormaDock)), dock);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Profile'));
        await tester.pumpAndSettle();
        // Warm the supplied back SVG before recording an in-flight frame.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        final workoutsOriginX = tester.getTopLeft(workouts).dx;
        await tester.tap(find.byTooltip('Profile'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        final profile = find.byKey(const ValueKey('standalone-title-Profile'));
        expect(opacities(workouts).any((v) => v < 1), isTrue);
        expect(opacities(profile).any((v) => v > 0 && v < 1), isTrue);
        expect(tester.getTopLeft(workouts).dx, lessThan(workoutsOriginX));
        expect(
          tester.getTopLeft(profile).dx,
          allOf(greaterThan(0), lessThan(120)),
        );
        await expectLater(
          find.byKey(frame),
          matchesGoldenFile('goldens/dissolve_${dark ? 'dark' : 'light'}.png'),
        );
        await tester.pumpAndSettle();
        expect(workouts, findsNothing);
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(tester.getRect(find.byType(FormaDock)), dock);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'reduced motion hides covered content instead of blending pages',
    (tester) async {
      final router = createAppRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(host(router));
      await tester.pumpAndSettle();
      final today = find.byKey(const ValueKey('section-title-Today'));
      double opacity(Finder finder) => tester
          .widgetList<Opacity>(
            find.ancestor(of: finder, matching: find.byType(Opacity)),
          )
          .last
          .opacity;
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      expect(today, findsNothing);
      expect(
        opacity(find.byKey(const ValueKey('standalone-title-Profile'))),
        1,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(opacity(today), 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('first startup opens onboarding without requiring sign-in', (
    tester,
  ) async {
    final failures = ValueNotifier<AppFailure?>(null);
    addTearDown(failures.dispose);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          appConfigProvider.overrideWithValue(AppConfig.fromValues()),
        ],
        child: FormaApp(failures: failures),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FormaApp)),
    );
    await tester.runAsync(() async {
      await container.read(localStorageProvider.future);
      await container.read(workoutSetupProvider.future);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    final router = container.read(appRouterProvider);
    expect(router.state.uri.path, '/onboarding');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
  });

  testWidgets(
    'dragging dock capsule while tapping navigation button never triggers AppFailureView',
    (tester) async {
      final failures = ValueNotifier<AppFailure?>(null);
      addTearDown(failures.dispose);
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.runAsync(() async {
        await OnboardingStore(
          db,
          const RouterTestClock(),
        ).save({'completed': true});
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            appConfigProvider.overrideWithValue(AppConfig.fromValues()),
          ],
          child: FormaApp(failures: failures),
        ),
      );
      await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Nutrition'));
      await tester.pumpAndSettle();
      expect(find.byType(FormaDock), findsOneWidget);

      final nutritionTab = tester.getCenter(find.byTooltip('Nutrition'));
      final todayTab = tester.getCenter(find.byTooltip('Today'));
      final drag = await tester.startGesture(nutritionTab);
      await tester.pump(const Duration(milliseconds: 550));
      await drag.moveTo(Offset.lerp(nutritionTab, todayTab, .4)!);
      await tester.pump();

      final addProduct = find.text('Add').first;
      await tester.ensureVisible(addProduct);
      await tester.pump();
      await tester.tap(addProduct);
      await tester.pumpAndSettle();

      expect(find.byType(FormaDock), findsNothing);

      // Release and cancel the held capsule touch AFTER the dock unmounted.
      await drag.moveTo(todayTab);
      await tester.pump();
      await drag.up();
      await tester.pumpAndSettle();

      expect(failures.value, isNull);
      expect(find.byType(AppFailureView), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}

class FixtureProfile extends LocalProfileController {
  FixtureProfile(this.profile);
  final LocalProfile profile;
  @override
  Future<LocalProfile> build() async => profile;
}
