import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide ProgressEntry;
import 'package:forma/design_system/design_system.dart';
import 'package:forma/features/progress/application/progress_provider.dart';
import 'package:forma/features/progress/data/progress_store.dart';
import 'package:forma/features/progress/domain/progress_analytics.dart';
import 'package:forma/features/progress/domain/progress_entry.dart';
import 'package:forma/features/progress/presentation/add_weight_page.dart';
import 'package:forma/features/progress/presentation/progress_widgets.dart';

import '../../support/test_helpers.dart';

Finder _semanticField(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.label == label,
  ),
  matching: find.byType(TextField),
);

void main() {
  setUpAll(loadFormaTestFonts);

  for (final dark in [true, false]) {
    testWidgets(
      'weight edit restores tag, replaces it and preserves exact value dark=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 844));
        final db = AppDatabase(NativeDatabase.memory()), clock = FixedClock();
        final store = ProgressStore(db, clock, SequenceIds());
        const original = ProgressEntry(
          id: 'old',
          day: '2026-10-28',
          zoneId: 'Pacific/Auckland',
          offsetMinutes: 780,
          kind: ProgressKind.weight,
          value: 76625500,
          note: 'Fasted · saved note',
        );
        await tester.runAsync(() => store.save(original));
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
          await tester.runAsync(db.close);
          await tester.binding.setSurfaceSize(null);
        });
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              progressStoreProvider.overrideWith((ref) async => store),
              clockProvider.overrideWithValue(clock),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: dark ? FormaTheme.dark : FormaTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(2),
                  disableAnimations: true,
                ),
                child: child!,
              ),
              home: const Scaffold(body: AddWeightSheet(entry: original)),
            ),
          ),
        );
        await drain(tester);
        expect(
          tester
              .widget<FormaSegmentBar<String>>(
                find.byType(FormaSegmentBar<String>),
              )
              .selected,
          'Fasted',
        );
        final field = _semanticField('Weight, kg');
        expect(tester.widget<TextField>(field).controller!.text, '76.6255');
        await tester.ensureVisible(find.text('After meal'));
        await tester.tap(find.text('After meal'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await drain(tester);
        final saved = (await tester.runAsync(() => store.watch().first))!;
        expect(saved.single.value, 76625500);
        expect(saved.single.day, original.day);
        expect(saved.single.zoneId, original.zoneId);
        expect(saved.single.offsetMinutes, original.offsetMinutes);
        expect(saved.single.note, 'After meal · saved note');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await drain(tester);
      },
    );
  }

  testWidgets(
    'calendar aligns Monday, fits seven columns and exposes accessible tap',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final semantics = tester.ensureSemantics();

      DateTime? selected;
      await tester.pumpWidget(
        MaterialApp(
          theme: FormaTheme.light,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(42),
              child: FormaStreakGrid(
                streak: const MonthlyStreak(
                  year: 2026,
                  month: 11,
                  monthName: 'November',
                  totalDays: 30,
                  trainedDays: {1},
                  totalWorkouts: 1,
                ),
                onDateTap: (date) => selected = date,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('progress-calendar-day-1')),
      );
      await tester.pumpAndSettle();
      final first = find.bySemanticsLabel('November 1, workout logged');
      final node = tester.getSemantics(first);
      expect(node.getSemanticsData().hasAction(ui.SemanticsAction.tap), isTrue);
      tester.binding.renderViews.single.owner!.semanticsOwner!.performAction(
        node.id,
        ui.SemanticsAction.tap,
      );
      await tester.pump();
      expect(selected, DateTime(2026, 11, 1));
      await tester.ensureVisible(first);
      expect(tester.getSize(first).width, closeTo((320 - 84) / 7, .01));
      expect(find.byType(SingleChildScrollView), findsNothing);
      expect(tester.getSize(first).height, greaterThanOrEqualTo(44));
      final x1 = tester
              .getTopLeft(find.byKey(const ValueKey('progress-calendar-day-1')))
              .dx,
          x2 = tester
              .getTopLeft(find.byKey(const ValueKey('progress-calendar-day-2')))
              .dx;
      expect(x1, greaterThan(x2));
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('progress-calendar-day-2')))
            .dy,
        greaterThan(
          tester
              .getTopLeft(find.byKey(const ValueKey('progress-calendar-day-1')))
              .dy,
        ),
      );
      semantics.dispose();
    },
  );

  testWidgets(
    'chart uses elapsed calendar days and a lone point has no trend line',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Future<ui.Image> plot(List<WeightPoint> points) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: FormaTheme.light,
            home: const Scaffold(
              body: RepaintBoundary(
                key: ValueKey('plot'),
                child: SizedBox(width: 300, height: 100),
              ),
            ),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: FormaTheme.light,
            home: Scaffold(
              body: RepaintBoundary(
                key: const ValueKey('plot'),
                child: SizedBox(
                  width: 300,
                  height: 100,
                  child: ColoredBox(
                    color: Colors.white,
                    child: FormaWeightChart(points: points, height: 100),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return (await tester.runAsync(
          () => tester
              .renderObject<RenderRepaintBoundary>(
                find.byKey(const ValueKey('plot')),
              )
              .toImage(pixelRatio: 1),
        ))!;
      }

      WeightPoint point(String day, int kg) =>
          WeightPoint(id: day, day: day, kg: kg.toDouble(), mg: kg * 1000000);
      final uneven = await plot([
        point('2026-11-01', 80),
        point('2026-11-02', 90),
        point('2026-11-11', 85),
      ]);
      final data = (await tester.runAsync(
        () => uneven.toByteData(format: ui.ImageByteFormat.rawRgba),
      ))!;
      var hasDatePoint = false;
      for (var y = 5; y <= 11; y++) {
        for (var x = 33; x <= 39; x++) {
          final offset = (y * 300 + x) * 4;
          if (data.getUint8(offset + 1) > data.getUint8(offset) + 30) {
            hasDatePoint = true;
          }
        }
      }
      expect(hasDatePoint, isTrue);
      uneven.dispose();
      final single = await plot([point('2026-11-01', 80)]);
      final one = (await tester.runAsync(
        () => single.toByteData(format: ui.ImageByteFormat.rawRgba),
      ))!;
      final left = (50 * 300 + 20) * 4;
      expect(one.getUint8(left), 255);
      expect(one.getUint8(left + 1), 255);
      single.dispose();
    },
  );
}
