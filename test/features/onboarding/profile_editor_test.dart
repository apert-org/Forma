import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';
import 'package:forma/features/onboarding/application/onboarding_provider.dart';
import 'package:forma/features/onboarding/presentation/onboarding_sections.dart';
import 'package:forma/features/onboarding/presentation/profile_editor_page.dart';
import 'package:go_router/go_router.dart';

import '../../support/test_helpers.dart';
import 'profile_persistence_test.dart' show profilePayload;

class _Profile extends LocalProfileController {
  @override
  Future<LocalProfile> build() async => const LocalProfile(id: localProfileId);
}

void main() {
  test('normalizeOnboardingGoal maps legacy goal values accurately', () {
    expect(normalizeOnboardingGoal('weight_loss'), 'cut');
    expect(normalizeOnboardingGoal('strength'), 'muscle');
    expect(normalizeOnboardingGoal('endurance'), 'active');
    expect(normalizeOnboardingGoal('maintain'), 'maintain');
    expect(normalizeOnboardingGoal('cut'), 'cut');
    expect(normalizeOnboardingGoal(null), 'muscle');
  });

  for (final dark in [true, false]) {
    testWidgets(
      'prefilled editor saves only changed profile and preserves manual targets at 200% dark=$dark',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        final clock = FixedClock(DateTime.utc(2026, 11, 3, 12));
        final store = NutritionDiaryStore(db, clock, SequenceIds());
        await tester.runAsync(
          () => store.saveTarget(
            const DiaryNutritionTarget(
              id: 'target',
              energyKcal: 2875,
              proteinG: 175,
              fatG: 80,
              carbsG: 350,
              waterMl: 2500,
            ),
            effectiveFrom: '2026-11-03',
          ),
        );
        Map<String, dynamic>? saved;
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const ProfileEditorPage()),
            GoRoute(
              path: '/today',
              builder: (_, _) => const Scaffold(body: Text('Saved profile')),
            ),
          ],
        );
        await tester.binding.setSurfaceSize(const Size(320, 850));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              activeProfileProvider.overrideWith(_Profile.new),
              workoutSetupProvider.overrideWith(
                (ref) async => {...profilePayload, 'goal': 'weight_loss'},
              ),
              nutritionDiaryStoreProvider.overrideWith((ref) async => store),
              clockProvider.overrideWithValue(clock),
              profileSaveProvider.overrideWithValue((
                payload, {
                initialWeightZone,
              }) async {
                expect(initialWeightZone, isNull);
                saved = payload;
              }),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              theme: dark ? FormaTheme.dark : FormaTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  disableAnimations: true,
                  textScaler: const TextScaler.linear(2),
                ),
                child: child!,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Your metrics'), findsOneWidget);
        expect(find.text('At your\nown pace.'), findsNothing);
        expect(find.text('Continue'), findsNothing);
        final name = find.byKey(const ValueKey('onboarding_name_input'));
        expect(tester.widget<TextField>(name).controller!.text, 'Test');
        await tester.ensureVisible(name);
        await tester.pumpAndSettle();
        await tester.enterText(name, 'Edited');
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);
        await tester.tap(find.text('Stay'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('profile_save_btn')));
        await tester.runAsync(
          () async => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pumpAndSettle();
        expect(saved?['name'], 'Edited');
        expect(saved?['goal'], 'cut');
        expect(saved?['age'], 30);
        expect(saved?['weight'], 65);
        expect(saved?['target_kcal'], 2875);
        expect(saved?['protein_g'], 175);
        expect(saved?['days'], [1, 3, 5]);
        expect(find.text('Saved profile'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        router.dispose();
        await tester.runAsync(db.close);
      },
    );
  }
}
