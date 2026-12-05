import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/components.dart';
import 'package:forma/design_system/theme.dart';

void main() {
  testWidgets('short loads stay silent; slow loads fade in accessibly', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        home: const FormaDelayedReveal(
          child: Text('Loading', semanticsLabel: 'Pending operation'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel('Pending operation'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
      MaterialApp(
        home: const FormaDelayedReveal(
          child: Text('Loading', semanticsLabel: 'Pending operation'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Pending operation'), findsOneWidget);
    semantics.dispose();
  });

  for (final dark in [true, false]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'last item clears dynamic footer and system inset dark=$dark scale=$scale',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(320, 800));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          var extra = false;
          late StateSetter update;
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? FormaTheme.dark : FormaTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: const EdgeInsets.only(bottom: 34),
                  textScaler: TextScaler.linear(scale),
                ),
                child: child!,
              ),
              home: StatefulBuilder(
                builder: (context, setState) {
                  update = setState;
                  return FormaScaffold(
                    title: 'Program',
                    body: ListView(
                      children: List.generate(
                        40,
                        (i) => SizedBox(height: 80, child: Text('Exercise $i')),
                      ),
                    ),
                    bottomAction: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (extra)
                          const Text(
                            'Could not save program. Please try again.',
                          ),
                        FormaButton(
                          key: const ValueKey('save'),
                          label: 'Save program',
                          onPressed: () {},
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          );
          for (final showError in [false, true]) {
            update(() => extra = showError);
            await tester.pumpAndSettle();
            await tester.drag(find.byType(ListView), const Offset(0, -5000));
            await tester.pumpAndSettle();
            final last = tester.getRect(find.text('Exercise 39'));
            final button = tester.getRect(find.byKey(const ValueKey('save')));
            expect(last.bottom, lessThanOrEqualTo(button.top));
            expect(button.bottom, lessThanOrEqualTo(800 - 34));
            expect(tester.takeException(), isNull);
          }
        },
      );
    }
  }
  testWidgets('screens without a fixed action also respect system navigation', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: FormaTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(padding: const EdgeInsets.only(bottom: 64)),
          child: child!,
        ),
        home: FormaScaffold(
          body: ListView(
            children: List.generate(
              40,
              (i) => SizedBox(height: 80, child: Text('Item $i')),
            ),
          ),
        ),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -5000));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Item 39')).bottom,
      lessThanOrEqualTo(800 - 64),
    );
  });
}
