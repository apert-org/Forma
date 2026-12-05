import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/components.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/design_system/tokens.dart';

Widget host(
  Widget child, {
  bool dark = true,
  double scale = 1,
  bool reduced = false,
}) => MaterialApp(
  theme: dark ? FormaTheme.dark : FormaTheme.light,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      textScaler: TextScaler.linear(scale),
      disableAnimations: reduced,
    ),
    child: child!,
  ),
  home: Scaffold(body: child),
);

Widget gallery() => Padding(
  padding: const EdgeInsets.all(FormaTokens.screenPadding),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Builder(
        builder: (context) => Text(
          'Forma Components',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
      ),
      const SizedBox(height: 14),
      FormaIsland(
        child: Builder(
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Soft islands',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Text('Body text and secondary caption'),
              Text(
                '62.5 kg · 01:30',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              FormaButton(label: 'Continue', onPressed: () {}),
              const SizedBox(height: 14),
              FormaButton(label: 'Cancel', secondary: true, onPressed: () {}),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      const FormaField(label: 'Name', error: 'Enter a name'),
      const SizedBox(height: 14),
      const FormaButton(label: 'Save', onPressed: null),
      const SizedBox(height: 14),
      const FormaButton(label: 'Saving', onPressed: null, loading: true),
      const SizedBox(height: 14),
      const FormaStatus(kind: FormaStatusKind.empty, message: 'No entries yet'),
    ],
  ),
);

void main() {
  setUpAll(() async {
    final loader = FontLoader('Onest')
      ..addFont(rootBundle.load('assets/fonts/Onest.ttf'));
    await loader.load();
  });
  for (final dark in [true, false]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('components ${dark ? 'dark' : 'light'} at $scale', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(390, 1500));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(host(gallery(), dark: dark, scale: scale));
        await tester.pumpAndSettle();
        // Capture the settled slow-operation state, after delayed feedback.
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('goldens/${dark ? 'dark' : 'light'}_$scale.png'),
        );
      });
    }
    testWidgets(
      'accessible actions, field errors and sheet ${dark ? 'dark' : 'light'}',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final semantics = tester.ensureSemantics();

        var taps = 0;
        await tester.pumpWidget(
          host(
            SingleChildScrollView(
              child: Column(
                children: [
                  FormaButton(label: 'Continue', onPressed: () => taps++),
                  const FormaField(label: 'Name', error: 'Enter a name'),
                  const FormaButton(label: 'Unavailable', onPressed: null),
                  Builder(
                    builder: (context) => FormaButton(
                      label: 'Open',
                      secondary: true,
                      onPressed: () => showFormaSheet<void>(
                        context: context,
                        title: 'Action',
                        child: const FormaField(label: 'Comment'),
                        action: FormaButton(
                          label: 'Close',
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            dark: dark,
            scale: 2,
            reduced: true,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Name'), findsOneWidget);
        expect(find.bySemanticsLabel('Enter a name'), findsWidgets);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await tester.tap(find.text('Continue'));
        expect(taps, 1);
        await tester.tap(find.text('Unavailable'));
        expect(taps, 1);
        await tester.tap(find.text('Open'));
        await tester.pump();
        await tester.pump();
        expect(find.text('Action'), findsOneWidget);
        await expectLater(
          find.byType(BottomSheet),
          matchesGoldenFile('goldens/sheet_${dark ? 'dark' : 'light'}.png'),
        );
        await tester.showKeyboard(find.widgetWithText(TextField, 'Comment'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        expect(find.text('Action'), findsNothing);
        semantics.dispose();
      },
    );
  }
  testWidgets(
    'press feedback respects reduced motion and blocks action while loading',
    (tester) async {
      var taps = 0;
      for (final reduced in [false, true]) {
        await tester.pumpWidget(
          host(
            FormaButton(label: 'Add', onPressed: () => taps++),
            reduced: reduced,
          ),
        );
        final gesture = await tester.startGesture(
          tester.getCenter(find.text('Add')),
        );
        await tester.pump(const Duration(milliseconds: 150));
        final scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
        expect(scale.scale, reduced ? 1 : .975);
        expect(scale.duration, reduced ? Duration.zero : FormaMotion.press);
        await gesture.up();
        await tester.pumpAndSettle();
      }
      expect(taps, 2);
      await tester.pumpWidget(
        host(
          FormaButton(label: 'Add', onPressed: () => taps++, loading: true),
          reduced: true,
        ),
      );
      expect(find.text('Add…').hitTestable(), findsNothing);
      await tester.tap(find.text('Add'));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Add…').hitTestable(), findsOneWidget);
      expect(taps, 2);
      // Allow the accessibility/layout frame after the delayed label changes.
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );
  test('readable text contrast including accent and pressed buttons', () {
    double contrast(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return (x > y ? x + .05 : y + .05) / (x > y ? y + .05 : x + .05);
    }

    for (final dark in [true, false]) {
      final p = FormaPalette(dark: dark);
      for (final surface in [p.background, p.surface, p.inset]) {
        expect(contrast(p.text, surface), greaterThanOrEqualTo(4.5));
        for (final foreground in [p.secondary, p.accentText, p.errorText]) {
          expect(contrast(foreground, surface), greaterThanOrEqualTo(4.5));
        }
      }
    }
    for (final background in [FormaTokens.accent, FormaTokens.accentPressed]) {
      expect(
        contrast(FormaTokens.onAccent, background),
        greaterThanOrEqualTo(4.5),
      );
    }
  });
}
