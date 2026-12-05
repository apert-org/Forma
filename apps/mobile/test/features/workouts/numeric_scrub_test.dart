import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';
import 'package:forma/features/workouts/presentation/workout_controls.dart';

void main() {
  testWidgets(
    'numeric swipe preserves precision, direction, bounds and keyboard entry',
    (tester) async {
      final controller = TextEditingController(text: '20.125');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: FormaTheme.dark,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 220,
                child: QuantityControl(
                  label: 'Weight, kg',
                  controller: controller,
                  step: 2500000,
                  compact: true,
                ),
              ),
            ),
          ),
        ),
      );
      final field = find.byType(TextField);
      await tester.drag(find.byType(NumericScrub), const Offset(120, 0));
      await tester.pumpAndSettle();
      final increased = parseQuantity(controller.text, 1000000)!;
      expect(increased, greaterThan(20125000));
      expect((increased - 20125000) % 2500000, 0);
      await tester.drag(find.byType(NumericScrub), const Offset(-80, 0));
      await tester.pumpAndSettle();
      expect(parseQuantity(controller.text, 1000000), lessThan(increased));
      controller.text = '0';
      await tester.drag(find.byType(NumericScrub), const Offset(-120, 0));
      await tester.pumpAndSettle();
      expect(parseQuantity(controller.text, 1000000), 0);
      await tester.tap(find.byType(NumericScrub));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.enterText(field, '17.375');
      await tester.pumpAndSettle();
      expect(parseQuantity(controller.text, 1000000), 17375000);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'vertical scrolling does not scrub numbers; invalid input is retained',
    (tester) async {
      final controller = TextEditingController(text: '8');
      final scroll = ScrollController();
      addTearDown(controller.dispose);
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: FormaTheme.dark,
          home: Scaffold(
            body: ListView(
              controller: scroll,
              children: [
                const SizedBox(height: 200),
                QuantityControl(
                  label: 'Reps',
                  controller: controller,
                  step: 1,
                  scale: 1,
                  minimum: 1,
                  compact: true,
                ),
                const SizedBox(height: 1500),
              ],
            ),
          ),
        ),
      );
      await tester.drag(find.byType(NumericScrub), const Offset(0, -140));
      await tester.pumpAndSettle();
      expect(controller.text, '8');
      expect(scroll.offset, greaterThan(0));
      scroll.jumpTo(80);
      await tester.pumpAndSettle();
      controller.text = '1.2';
      await tester.drag(find.byType(NumericScrub), const Offset(120, 0));
      await tester.pumpAndSettle();
      expect(controller.text, '1.2');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
