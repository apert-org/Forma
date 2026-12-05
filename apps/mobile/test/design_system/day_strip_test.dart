import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/components.dart';
import 'package:forma/design_system/theme.dart';

void main() {
  final today = DateTime(2026, 11, 6);

  for (final dark in [true, false]) {
    for (final reduced in [true, false]) {
      testWidgets(
        'calendar ignores page offset and returns to today: dark=$dark reduced=$reduced',
        (tester) async {
          final bucket = PageStorageBucket();
          var selected = today;
          var generation = 0;
          late StateSetter update;
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? FormaTheme.dark : FormaTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(disableAnimations: reduced),
                child: child!,
              ),
              home: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) {
                    update = setState;
                    return PageStorage(
                      bucket: bucket,
                      child: ListView(
                        key: const PageStorageKey('diary'),
                        children: [
                          FormaDayStrip(
                            key: ValueKey(generation),
                            stripKey: const ValueKey('calendar'),
                            selected: selected,
                            today: today,
                            onToday: () => setState(() => selected = today),
                            dayBuilder: (date) => FormaDayCell(
                              date: date,
                              isSelected: date == selected,
                              onTap: () => setState(() => selected = date),
                            ),
                          ),
                          const SizedBox(height: 1200),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final calendar = find.byKey(const ValueKey('calendar'));
          // Emulate a saved offset from the containing diary after a route return.
          bucket.writeState(tester.element(calendar), 240.0);
          update(() => generation++);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('day-cell-2026-11-06')),
            findsOneWidget,
          );
          expect(find.byTooltip('Back to today'), findsNothing);
          final height = tester.getSize(find.byType(FormaDayStrip)).height;
          final contentTop = tester.getTopLeft(find.byType(FormaDayStrip)).dy;
          await tester.drag(calendar, const Offset(-1600, 0));
          await tester.pumpAndSettle();
          expect(find.byTooltip('Back to today'), findsOneWidget);
          expect(tester.getSize(find.byType(FormaDayStrip)).height, height);
          expect(tester.getTopLeft(find.byType(FormaDayStrip)).dy, contentTop);
          expect(
            tester
                .getRect(find.byType(FormaDayStrip))
                .contains(tester.getCenter(find.byTooltip('Back to today'))),
            isTrue,
          );
          await tester.tap(find.byTooltip('Back to today'));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('day-cell-2026-11-06')),
            findsOneWidget,
          );
          expect(find.byTooltip('Back to today'), findsNothing);
          expect(selected, today);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
