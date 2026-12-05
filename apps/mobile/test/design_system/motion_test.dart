import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/motion.dart';
import 'package:forma/design_system/page_motion.dart';
import 'package:forma/design_system/progress.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/design_system/tokens.dart';

Widget host(Widget child, {bool reduced = false}) => MaterialApp(
  theme: FormaTheme.dark,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
    child: child!,
  ),
  home: Scaffold(body: Center(child: child)),
);

Future<List<int>> sample(WidgetTester tester, Key key, int x, int y) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final offset = (y * image.width + x) * 4;
    final pixel = data.buffer.asUint8List(offset, 4).toList();
    image.dispose();
    return pixel;
  }))!;
}

void main() {
  for (final ring in [false, true]) {
    testWidgets(
      '${ring ? 'ring' : 'bar'} fills on entry, replays and respects reduced motion',
      (tester) async {
        const key = ValueKey('progress-paint');
        var epoch = 0;
        var reduced = false;
        late StateSetter update;
        Widget progress() => RepaintBoundary(
          key: key,
          child: ring
              ? const FormaProgressRing(value: .75, label: 'Progress')
              : const SizedBox(
                  width: 200,
                  child: FormaProgressBar(value: .75, label: 'Progress'),
                ),
        );
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return host(
                FormaEntryScope(epoch: epoch, child: progress()),
                reduced: reduced,
              );
            },
          ),
        );
        final x = ring ? 56 : 100, y = ring ? 4 : 3;
        final empty = await sample(tester, key, x, y);
        await tester.pumpAndSettle();
        final filled = await sample(tester, key, x, y);
        expect(filled, isNot(equals(empty)));
        final semantics = tester.ensureSemantics();
        expect(
          tester.getSemantics(find.bySemanticsLabel('Progress')).value,
          '75%',
        );
        update(() => epoch++);
        await tester.pump();
        expect(await sample(tester, key, x, y), empty);
        update(() {
          reduced = true;
          epoch++;
        });
        await tester.pump();
        expect(await sample(tester, key, x, y), filled);
        await tester.pumpAndSettle();
        expect(tester.binding.hasScheduledFrame, isFalse);
        semantics.dispose();
      },
    );
  }
  testWidgets('unknown progress remains unknown, never zero', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      host(const FormaProgressRing(value: null, label: 'Empty')),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Empty')).value,
      'No data',
    );
    expect(tester.binding.hasScheduledFrame, isFalse);
    semantics.dispose();
  });
  testWidgets(
    'block cascade staggers entry and reduced motion reveals immediately',
    (tester) async {
      Widget blocks() => const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FormaReveal(order: 0, child: Text('First')),
          FormaReveal(order: 2, child: Text('Third')),
        ],
      );
      await tester.pumpWidget(host(blocks()));
      await tester.pump(const Duration(milliseconds: 45));
      Opacity opacity(String text) => tester.widget<Opacity>(
        find
            .ancestor(of: find.text(text), matching: find.byType(Opacity))
            .first,
      );
      expect(opacity('First').opacity, greaterThan(0));
      expect(opacity('Third').opacity, 0);
      await tester.pumpWidget(host(blocks(), reduced: true));
      await tester.pump();
      expect(opacity('First').opacity, 1);
      expect(opacity('Third').opacity, 1);
    },
  );

  testWidgets(
    'FormaPageMotion enters smoothly, pops immediately, and supports mid-flight interruption',
    (tester) async {
      final navKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          theme: FormaTheme.dark,
          home: const Scaffold(body: Center(child: Text('RootPage'))),
        ),
      );
      await tester.pumpAndSettle();

      double opacityOf(String label) => tester
          .widgetList<Opacity>(
            find.ancestor(of: find.text(label), matching: find.byType(Opacity)),
          )
          .first
          .opacity;
      double scaleOf(String label) => tester
          .widgetList<Transform>(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(Transform),
            ),
          )
          .first
          .transform
          .storage[0];

      navKey.currentState!.push(
        FormaPageRoute<void>(
          builder: (_) =>
              const Scaffold(body: Center(child: Text('SecondPage'))),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(opacityOf('SecondPage'), allOf(greaterThan(0), lessThan(1)));
      expect(scaleOf('SecondPage'), allOf(greaterThan(0.972), lessThan(1)));

      // Interrupt push mid-flight with a pop and verify continuity without jump.
      final interruptedOpacity = opacityOf('SecondPage');
      navKey.currentState!.pop();
      await tester.pump();
      expect(opacityOf('SecondPage'), closeTo(interruptedOpacity, 0.001));
      await tester.pumpAndSettle();
      expect(find.text('SecondPage'), findsNothing);

      // Push to completion, then verify immediate pop responsiveness and fast dissolve.
      navKey.currentState!.push(
        FormaPageRoute<void>(
          builder: (_) =>
              const Scaffold(body: Center(child: Text('SecondPage'))),
        ),
      );
      await tester.pumpAndSettle();
      expect(opacityOf('SecondPage'), 1.0);
      expect(scaleOf('SecondPage'), closeTo(1.0, 0.001));

      navKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(opacityOf('SecondPage'), lessThan(1.0));
      expect(scaleOf('SecondPage'), lessThan(1.0));
      await tester.pump(const Duration(milliseconds: 55));
      expect(opacityOf('SecondPage'), lessThan(0.5));
      expect(scaleOf('SecondPage'), lessThan(0.99));
      await tester.pumpAndSettle();
      expect(find.text('SecondPage'), findsNothing);
    },
  );

  testWidgets(
    'FormaDepthSwitcher swaps sub-screens sequentially without overlapping',
    (tester) async {
      var step = 0;
      var swapped = 0;
      late StateSetter setHostState;
      await tester.pumpWidget(
        MaterialApp(
          theme: FormaTheme.dark,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                return FormaDepthSwitcher(
                  forward: step == 1,
                  onSwapped: () => swapped++,
                  child: Text(
                    step == 0 ? 'StepZero' : 'StepOne',
                    key: ValueKey('step-$step'),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('StepZero'), findsOneWidget);
      expect(find.text('StepOne'), findsNothing);

      setHostState(() => step = 1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 45));
      // Outgoing dissolves alone before incoming mounts: zero overlap.
      expect(find.text('StepZero'), findsOneWidget);
      expect(find.text('StepOne'), findsNothing);

      await tester.pump(const Duration(milliseconds: 55));
      expect(find.text('StepZero'), findsNothing);
      expect(find.text('StepOne'), findsOneWidget);
      expect(swapped, 1);

      await tester.pumpAndSettle();
      expect(find.text('StepZero'), findsNothing);
      expect(find.text('StepOne'), findsOneWidget);
    },
  );

  testWidgets(
    'FormaTheme applies FormaPageMotion to MaterialPageRoute and respects reduced motion',
    (tester) async {
      for (final dark in [true, false]) {
        for (final reduced in [false, true]) {
          final navKey = GlobalKey<NavigatorState>();
          await tester.pumpWidget(
            MaterialApp(
              navigatorKey: navKey,
              theme: dark ? FormaTheme.dark : FormaTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(disableAnimations: reduced),
                child: child!,
              ),
              home: const Scaffold(body: Center(child: Text('HomeRoute'))),
            ),
          );
          await tester.pumpAndSettle();

          navKey.currentState!.push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  const Scaffold(body: Center(child: Text('DetailRoute'))),
            ),
          );
          await tester.pump();
          expect(find.byType(FormaPageMotion), findsWidgets);

          if (reduced) {
            await tester.pump(const Duration(milliseconds: 16));
            expect(find.text('DetailRoute'), findsOneWidget);
          } else {
            await tester.pump(const Duration(milliseconds: 100));
            final opacity = tester
                .widgetList<Opacity>(
                  find.ancestor(
                    of: find.text('DetailRoute'),
                    matching: find.byType(Opacity),
                  ),
                )
                .first
                .opacity;
            expect(opacity, allOf(greaterThan(0), lessThan(1)));
          }
          await tester.pumpAndSettle();
          navKey.currentState!.pop();
          await tester.pumpAndSettle();
        }
      }
    },
  );

  testWidgets(
    'FormaMotion.overlayStyle uses flipped reverseCurve and honors reduced motion',
    (tester) async {
      late AnimationStyle normalStyle;
      late AnimationStyle reducedStyle;
      await tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              Builder(
                builder: (context) {
                  normalStyle = FormaMotion.overlayStyle(context);
                  return const SizedBox();
                },
              ),
              MediaQuery(
                data: const MediaQueryData(disableAnimations: true),
                child: Builder(
                  builder: (context) {
                    reducedStyle = FormaMotion.overlayStyle(context);
                    return const SizedBox();
                  },
                ),
              ),
            ],
          ),
        ),
      );
      expect(normalStyle.duration, FormaMotion.sheet);
      expect(normalStyle.reverseDuration, FormaMotion.sheetBack);
      expect(normalStyle.curve, FormaMotion.curve);
      expect(normalStyle.reverseCurve, isA<FlippedCurve>());
      expect(
        (normalStyle.reverseCurve! as FlippedCurve).curve,
        FormaMotion.curve,
      );
      expect(normalStyle.reverseCurve!.transform(0.8), lessThan(0.5));
      expect(reducedStyle, AnimationStyle.noAnimation);
    },
  );
}
