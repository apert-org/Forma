import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/components.dart';
import 'package:forma/design_system/scroll_behavior.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/design_system/tokens.dart';

void main() {
  for (final dark in [true, false]) {
    testWidgets(
      'edges dissolve only hidden content and preserve field focus dark=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final controller = ScrollController();
        final focus = FocusNode();
        final text = TextEditingController();
        addTearDown(controller.dispose);
        addTearDown(focus.dispose);
        addTearDown(text.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? FormaTheme.dark : FormaTheme.light,
            scrollBehavior: const FormaScrollBehavior(),
            home: FormaScaffold(
              title: 'Form',
              bottomAction: FormaButton(label: 'Save', onPressed: () {}),
              body: RepaintBoundary(
                key: const ValueKey('viewport'),
                child: ListView(
                  controller: controller,
                  children: [
                    TextField(focusNode: focus, controller: text),
                    for (var i = 0; i < 25; i++)
                      const SizedBox(
                        height: 80,
                        child: ColoredBox(color: Colors.red),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Title');
        await tester.pumpAndSettle();
        final editable = tester.element(find.byType(EditableText));
        final before = tester.getTopLeft(find.byType(TextField));
        expect(focus.hasFocus, isTrue);
        controller.jumpTo(160);
        await tester.pumpAndSettle();
        expect(controller.offset, 160);
        expect(
          tester.element(find.byType(EditableText, skipOffstage: false)),
          same(editable),
        );
        expect(focus.hasFocus, isTrue);
        Future<Color> pixel(int y) async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('viewport')),
          );
          return (await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 1);
            final data = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            final offset = (y * image.width + 160) * 4;
            final result = Color.fromARGB(
              data.getUint8(offset + 3),
              data.getUint8(offset),
              data.getUint8(offset + 1),
              data.getUint8(offset + 2),
            );
            image.dispose();
            return result;
          }))!;
        }

        // The screenshot boundary is transparent behind the masked viewport.
        expect((await pixel(0)).a, lessThan(0.1));
        expect((await pixel(48)).a, greaterThan(0.95));
        controller.jumpTo(0);
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(find.byType(TextField)), before);
        expect(text.text, 'Title');
        controller.jumpTo(controller.position.maxScrollExtent);
        await tester.pumpAndSettle();
        // The lazy list refines its extent once its final children are laid out.
        controller.jumpTo(controller.position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(controller.position.extentAfter, 0);
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('viewport')),
        );
        expect(
          (await pixel(boundary.size.height.floor() - 1)).a,
          greaterThan(0.95),
        );
        expect(find.text('Save').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a short form is unshaded at both edges dark=$dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? FormaTheme.dark : FormaTheme.light,
          scrollBehavior: const FormaScrollBehavior(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Container(
                height: 80,
                color: FormaPalette(dark: dark).surface,
                child: const TextField(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
