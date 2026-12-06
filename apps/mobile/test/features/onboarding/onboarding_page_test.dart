import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/onboarding/application/onboarding_provider.dart';
import 'package:forma/features/onboarding/presentation/onboarding_page.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:go_router/go_router.dart';

class _MockProfileController extends LocalProfileController {
  _MockProfileController(this._profile);
  final LocalProfile _profile;
  @override
  Future<LocalProfile> build() async => _profile;
}

void main() {
  late AppDatabase db;
  Map<String, dynamic>? submitted;

  setUp(() async {
    submitted = null;
    db = AppDatabase(NativeDatabase.memory());
    await db
        .into(db.localProfiles)
        .insert(
          LocalProfilesCompanion.insert(
            id: localProfileId,
            createdAt: '2026-11-01T00:00:00Z',
            updatedAt: '2026-11-01T00:00:00Z',
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  Widget createTestApp({int initialStep = 0, bool dark = true}) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        workoutSetupProvider.overrideWith((ref) async => null),
        onboardingSaveProvider.overrideWithValue((
          profileId,
          payload,
          zone,
        ) async {
          submitted = Map.of(payload);
        }),
        deviceZoneProvider.overrideWithValue(() async => 'UTC'),
        activeProfileProvider.overrideWith(
          () => _MockProfileController(const LocalProfile(id: localProfileId)),
        ),
      ],
      child: MaterialApp.router(
        theme: dark ? FormaTheme.dark : FormaTheme.light,
        routerConfig: GoRouter(
          initialLocation: '/onboarding',
          routes: [
            GoRoute(
              path: '/onboarding',
              builder: (_, _) => OnboardingPage(initialStep: initialStep),
            ),
            GoRoute(
              path: '/today',
              builder: (_, _) => const Scaffold(
                key: ValueKey('today_page_stub'),
                body: Text('Today stub'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void setMobileScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(393 * 2.75, 852 * 2.75);
    tester.view.devicePixelRatio = 2.75;
  }

  testWidgets(
    'renders welcome step with Forma branding and navigates to goal',
    (tester) async {
      setMobileScreen(tester);
      await tester.pumpWidget(createTestApp(initialStep: 0));
      await tester.pumpAndSettle();

      expect(find.text('At your\nown pace.'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('onboarding_start_btn')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('onboarding_start_btn')));
      await tester.pumpAndSettle();

      expect(find.text('What is your goal?'), findsOneWidget);
      expect(find.text('Lose weight'), findsOneWidget);
      expect(find.text('Build muscle'), findsOneWidget);
    },
  );

  testWidgets('full flow from goal to params, activity and plan reveal', (
    tester,
  ) async {
    setMobileScreen(tester);
    await tester.pumpWidget(createTestApp(initialStep: 1));
    await tester.pumpAndSettle();

    expect(find.text('What is your goal?'), findsOneWidget);
    await tester.tap(find.text('Build muscle'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('onboarding_next_btn_1')));
    await tester.pumpAndSettle();

    expect(find.text('About you'), findsOneWidget);
    expect(find.byKey(const ValueKey('onboarding_name_input')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('onboarding_name_input')),
      'Alex',
    );
    await tester.tap(find.text('Male'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('onboarding_next_btn_2')));
    await tester.pumpAndSettle();

    expect(find.text('Body metrics'), findsOneWidget);
    expect(find.text('Age, years'), findsOneWidget);
    expect(find.text('Height, cm'), findsOneWidget);
    expect(find.text('Weight, kg'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding_next_btn_3')));
    await tester.pumpAndSettle();

    expect(find.text('Activity level'), findsOneWidget);
    await tester.tap(find.text('Moderately active'));
    await tester.ensureVisible(find.text('1–3 years'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1–3 years'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('onboarding_calculate_btn')));
    await tester.pumpAndSettle();

    expect(find.text('Initial targets'), findsOneWidget);
    expect(find.text('Nutrition target'), findsOneWidget);
    expect(find.text('Protein'), findsOneWidget);
    expect(find.text('Fat'), findsOneWidget);
    expect(find.text('Carbs'), findsOneWidget);
    expect(find.textContaining('Suggested rhythm:'), findsOneWidget);
    expect(find.text('Water'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding_finish_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(find.byKey(const ValueKey('today_page_stub')), findsNothing);
    final fades = tester.widgetList<FadeTransition>(
      find.ancestor(
        of: find.byKey(const ValueKey('onboarding_finish_btn')),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(
      fades.any((fade) => fade.opacity.value > 0 && fade.opacity.value < 1),
      isTrue,
    );
    await tester.pumpAndSettle();

    expect(submitted?['completed'], true);
    for (final key in [
      'age',
      'height',
      'weight',
      'weight_text',
      'target_kcal',
      'protein_g',
      'fat_g',
      'carbs_g',
      'water_ml',
    ]) {
      expect(submitted!.containsKey(key), true);
      expect(submitted![key], isNull, reason: key);
    }

    expect(find.byKey(const ValueKey('today_page_stub')), findsOneWidget);
  });

  testWidgets('renders cleanly in light mode without overflow', (tester) async {
    setMobileScreen(tester);
    await tester.pumpWidget(createTestApp(initialStep: 5, dark: false));
    await tester.pumpAndSettle();

    expect(find.text('Initial targets'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'ruler drag activates from anchor and clear resets parameter to null',
    (tester) async {
      setMobileScreen(tester);
      await tester.pumpWidget(createTestApp(initialStep: 3));
      await tester.pumpAndSettle();

      expect(find.text('Not set'), findsNWidgets(3));

      final ageRuler = find.byKey(const ValueKey('ruler_age'));
      await tester.drag(ageRuler, const Offset(-42, 0));
      await tester.pumpAndSettle();

      expect(find.text('Not set'), findsNWidgets(2));
      final clearBtn = find.byTooltip('Clear Age, years');
      expect(clearBtn, findsOneWidget);

      await tester.tap(clearBtn);
      await tester.pumpAndSettle();

      expect(find.text('Not set'), findsNWidgets(3));
      expect(find.byTooltip('Clear Age, years'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('onboarding_next_btn_3')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('onboarding_calculate_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('onboarding_finish_btn')));
      await tester.pumpAndSettle();

      expect(submitted?['age'], isNull);
    },
  );
}
