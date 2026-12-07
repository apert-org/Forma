import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/assistant/presentation/assistant_consent.dart';

void main() {
  for (final dark in [true, false]) {
    testWidgets(
      'data sharing disclosure fits narrow large font and can be declined dark=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        bool? accepted;
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? FormaTheme.dark : FormaTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                size: const Size(320, 640),
                textScaler: const TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    accepted = await showAgentConsent(
                      context,
                      providerLabel: 'DeepSeek',
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Data sharing notice'), findsOneWidget);
        expect(find.textContaining('DeepSeek'), findsOneWidget);
        expect(find.textContaining('Open Food Facts'), findsOneWidget);
        await tester.tap(find.text('Not now'));
        await tester.pumpAndSettle();
        expect(accepted, isFalse);
      },
    );
  }
}
