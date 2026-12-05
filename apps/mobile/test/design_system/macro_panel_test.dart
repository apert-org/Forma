import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/components.dart';
import 'package:forma/design_system/theme.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });

  for (final dark in [true, false]) {
    testWidgets(
      'FormaMacroPanel renders values, unknown dashes and adapts to 320px at 200% dark=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 740));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? FormaTheme.dark : FormaTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                size: const Size(320, 740),
                textScaler: const TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    FormaMacroPanel(
                      caption: 'Total',
                      kcal: 290,
                      proteinG: 33,
                      fatG: 7.1,
                      carbsG: 5.8,
                    ),
                    SizedBox(height: 16),
                    FormaMacroPanel(
                      compact: true,
                      caption: 'per 100 g',
                      kcal: 120,
                      proteinG: null,
                      fatG: 4.5,
                      carbsG: null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('290 kcal'), findsOneWidget);
        expect(find.text('33 g'), findsOneWidget);
        expect(find.text('7.1 g'), findsOneWidget);
        expect(find.text('5.8 g'), findsOneWidget);
        expect(find.text('120 kcal'), findsOneWidget);
        expect(find.text('4.5 g'), findsOneWidget);
        expect(find.text('—'), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
