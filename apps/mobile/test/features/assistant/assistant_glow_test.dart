import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/features/assistant/presentation/assistant_glow.dart';

void main() {
  for (final dark in [true, false]) {
    testWidgets(
      'glow moves only during request and freezes with reduced motion dark=$dark',
      (tester) async {
        Widget scene({required bool active, required bool reduced}) =>
            MaterialApp(
              theme: ThemeData(
                brightness: dark ? Brightness.dark : Brightness.light,
              ),
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: reduced),
                child: Scaffold(
                  body: Center(
                    child: RepaintBoundary(
                      key: const ValueKey('glow'),
                      child: Padding(
                        padding: const EdgeInsets.all(30),
                        child: AgentGlow(
                          active: active,
                          child: Container(
                            width: 280,
                            height: 90,
                            decoration: BoxDecoration(
                              color: dark ? Colors.black : Colors.white,
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
        Future<List<int>> pixels() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('glow')),
          );
          return (await tester.runAsync(() async {
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            );
            image.dispose();
            return bytes!.buffer.asUint8List().toList();
          }))!;
        }

        await tester.pumpWidget(scene(active: true, reduced: false));
        await tester.pump();
        final offPixels = await pixels();
        await tester.pump(const Duration(milliseconds: 180));
        final fadingIn = await pixels();
        expect(fadingIn, isNot(orderedEquals(offPixels)));
        await tester.pump(const Duration(milliseconds: 900));
        expect(await pixels(), isNot(orderedEquals(fadingIn)));

        await tester.pumpWidget(scene(active: true, reduced: true));
        await tester.pumpAndSettle();
        final frozen = await pixels();
        await tester.pump(const Duration(seconds: 1));
        expect(await pixels(), orderedEquals(frozen));
        expect(tester.binding.transientCallbackCount, 0);

        // Smooth fade-out when active becomes false.
        await tester.pumpWidget(scene(active: false, reduced: false));
        await tester.pump(const Duration(milliseconds: 200));
        final fadingOut = await pixels();
        expect(fadingOut, isNot(orderedEquals(offPixels)));

        await tester.pumpAndSettle();
        expect(tester.binding.transientCallbackCount, 0);
        expect(await pixels(), orderedEquals(offPixels));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
