import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/components.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/assistant/presentation/assistant_sheet.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';
import 'package:forma/features/progress/application/progress_provider.dart';
import 'package:forma/features/today/presentation/today_page.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';

void main() {
  for (final dark in [true, false]) {
    testWidgets('Today keeps read errors local to the weight tile dark=$dark', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workoutLibraryProvider.overrideWith(
              (ref) => Stream.value(const WorkoutLibrary()),
            ),
            todayNutritionSummaryProvider.overrideWith(
              (ref) => Stream.value(DayNutritionSummary(date: '2026-11-14')),
            ),
            progressEntriesProvider.overrideWith(
              (ref) => Stream.error(StateError('test read failure')),
            ),
          ],
          child: MaterialApp(
            theme: dark ? FormaTheme.dark : FormaTheme.light,
            home: const Scaffold(body: TodayPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).first, const Offset(0, -1200));
      await tester.pumpAndSettle();
      expect(find.byType(FormaStatus), findsOneWidget);
      expect(
        find.textContaining('history', findRichText: true),
        findsOneWidget,
      );
    });
  }

  testWidgets('Today keeps the assistant composer visible for BYOK setup', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          workoutLibraryProvider.overrideWith(
            (ref) => Stream.value(const WorkoutLibrary()),
          ),
          todayNutritionSummaryProvider.overrideWith(
            (ref) => Stream.value(DayNutritionSummary(date: '2026-11-28')),
          ),
          progressEntriesProvider.overrideWith((ref) => Stream.value(const [])),
        ],
        child: MaterialApp(
          theme: FormaTheme.dark,
          home: const Scaffold(body: TodayPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AgentComposer), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(AgentComposer), findsOneWidget);
  });
}
