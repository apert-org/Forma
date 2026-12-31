import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/assistant/application/ai_settings_provider.dart';
import 'package:forma/features/assistant/data/food_photo_input.dart';
import 'package:forma/features/assistant/domain/assistant.dart';
import 'package:forma/features/nutrition/application/food_photo_estimator.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/data/food_store.dart';
import 'package:forma/features/nutrition/domain/food_photo_estimate.dart';
import 'package:forma/features/nutrition/domain/food_product.dart';
import 'package:forma/features/nutrition/presentation/food_editor_page.dart';
import 'package:forma/features/nutrition/presentation/food_photo_page.dart';

import '../../support/test_helpers.dart';
import 'food_pages_test.dart' show field, tap;
import 'food_photo_flow_test.dart' show CameraFixture;

class _FixtureProfile extends LocalProfileController {
  @override
  Future<LocalProfile> build() async => const LocalProfile(id: localProfileId);
}

class _GrantedConsent extends AiConsentController {
  @override
  Future<bool> build() async => true;
}

class DelayedEstimator extends FoodPhotoEstimator {
  DelayedEstimator(super.ref, this.pending);
  final Completer<FoodPhotoEstimate> pending;
  int calls = 0;
  bool failNext = false;
  bool Function()? lastIsCancelled;

  @override
  Future<FoodPhotoEstimate> estimate(
    AgentPhoto photo, {
    bool Function()? isCancelled,
  }) {
    calls++;
    lastIsCancelled = isCancelled;
    if (failNext) {
      failNext = false;
      return Future.error(const AgentFailure('network'));
    }
    return calls == 1 ? pending.future : Future.value(estimateValue);
  }
}

final estimateValue = FoodPhotoEstimate(
  name: 'Test food',
  nutrients: FoodNutrients(energyMkcal: 121000, proteinMg: 0),
);

void main() {
  setUpAll(loadFormaTestFonts);

  for (final dark in [true, false]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'AI entry without image, visible recognition, cancel and retry dark=$dark scale=$scale',
        (tester) async {
          await tester.binding.setSurfaceSize(
            Size(scale == 1 ? 390 : 320, 844),
          );
          final db = AppDatabase(NativeDatabase.memory());
          final clock = FixedClock(), ids = SequenceIds();
          final foods = FoodStore(db, clock, ids, localProfileId);
          final pending = Completer<FoodPhotoEstimate>();
          final container = ProviderContainer(
            overrides: [
              activeProfileProvider.overrideWith(_FixtureProfile.new),
              aiConsentProvider.overrideWith(_GrantedConsent.new),
              foodStoreProvider.overrideWith((ref) async => foods),
              foodPhotoInputProvider.overrideWithValue(CameraFixture()),
              foodPhotoEstimatorProvider.overrideWith(
                (ref) => DelayedEstimator(ref, pending),
              ),
            ],
          );
          addTearDown(() async {
            await tester.pumpWidget(const SizedBox());
            await tester.pump();
            container.dispose();
            await db.close();
            await tester.binding.setSurfaceSize(null);
          });
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: dark ? FormaTheme.dark : FormaTheme.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(scale),
                    disableAnimations: true,
                  ),
                  child: child!,
                ),
                home: Scaffold(
                  body: Builder(
                    builder: (context) => TextButton(
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => const FoodEditorPage(),
                        ),
                      ),
                      child: const Text('Create'),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tap(tester, find.text('Create'));
          expect(find.text('Fill from photo with AI'), findsOneWidget);
          expect(find.byType(Image), findsNothing);
          await tap(tester, find.text('Fill from photo with AI'));
          expect(find.byType(FoodPhotoPage), findsOneWidget);
          expect(find.text('Take photo'), findsOneWidget);
          expect(find.text('Choose from gallery'), findsOneWidget);
          await tester.tap(find.text('Take photo'));
          await drain(tester);
          expect(find.text('Recognizing food…'), findsOneWidget);
          expect(find.text('Cancel recognition'), findsOneWidget);
          expect(await db.select(db.nutritionProducts).get(), isEmpty);
          final estimator =
              container.read(foodPhotoEstimatorProvider) as DelayedEstimator;
          expect(estimator.lastIsCancelled?.call(), isFalse);
          await tap(tester, find.text('Cancel recognition'));
          expect(estimator.lastIsCancelled?.call(), isTrue);
          expect(find.byType(FoodPhotoPage), findsNothing);
          pending.complete(estimateValue);
          await drain(tester);
          expect(tester.widget<TextField>(field('Name')).controller!.text, '');
          expect(find.byTooltip('Remove photo'), findsNothing);
          estimator.failNext = true;
          await tap(tester, find.text('Fill from photo with AI'));
          await tap(tester, find.text('Take photo'));
          expect(find.byType(FoodPhotoPage), findsOneWidget);
          expect(find.text('Recognizing food…'), findsNothing);
          expect(find.text('Try again'), findsOneWidget);
          expect(find.text('Fill in manually'), findsOneWidget);
          await tap(tester, find.text('Try again'));
          expect(find.byType(FoodPhotoPage), findsNothing);
          expect(find.text('Test food'), findsOneWidget);
          await tester.ensureVisible(find.byTooltip('Remove photo'));
          await tester.pumpAndSettle();
          await tap(tester, find.byTooltip('Remove photo'));
          expect(find.byTooltip('Remove photo'), findsNothing);
          await tester.drag(find.byType(ListView).last, const Offset(0, 800));
          await tester.pumpAndSettle();
          expect(find.text('Fill from photo with AI'), findsOneWidget);
          expect(await db.select(db.nutritionProducts).get(), isEmpty);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
