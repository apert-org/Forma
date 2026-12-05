import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/components.dart';
import 'package:forma/design_system/operation_dialog.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/design_system/tokens.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });
  Widget host(Widget child, {bool dark = true, double scale = 1}) =>
      MaterialApp(
        theme: dark ? FormaTheme.dark : FormaTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(body: child),
      );
  for (final dark in [true, false]) {
    testWidgets(
      'select scrolls a bottom field into space before anchoring dark=$dark',
      (t) async {
        await t.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => t.binding.setSurfaceSize(null));
        var selected = 1;
        await t.pumpWidget(
          host(
            ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              children: [
                const SizedBox(height: 480),
                StatefulBuilder(
                  builder: (context, set) => FormaSelect<int>(
                    label: 'Units',
                    value: selected,
                    items: const {1: 'Grams', 2: 'Servings'},
                    onChanged: (value) => set(() => selected = value),
                  ),
                ),
              ],
            ),
            dark: dark,
            scale: 2,
          ),
        );
        await t.pumpAndSettle();
        await t.ensureVisible(find.byType(FormaSelect<int>));
        await t.pumpAndSettle();
        final triggerBefore = t.getRect(
          find
              .ancestor(of: find.text('Units'), matching: find.byType(Material))
              .first,
        );
        await t.tap(find.text('Grams'));
        await t.pumpAndSettle();
        final triggerAfter = t.getRect(
          find
              .ancestor(of: find.text('Units'), matching: find.byType(Material))
              .first,
        );
        expect(triggerAfter.top, closeTo(triggerBefore.top, .01));
        final menu = t.getRect(find.byKey(const ValueKey('forma-select-menu')));
        expect(menu.height, greaterThanOrEqualTo(88));
        expect(menu.bottom, lessThanOrEqualTo(640));
        await t.tap(find.text('Servings'));
        await t.pumpAndSettle();
        expect(selected, 2);
        expect(find.byKey(const ValueKey('forma-select-menu')), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      'sheet remains scrollable in a short keyboard viewport dark=$dark',
      (t) async {
        await t.binding.setSurfaceSize(const Size(640, 320));
        addTearDown(() => t.binding.setSurfaceSize(null));
        await t.pumpWidget(
          MaterialApp(
            theme: dark ? FormaTheme.dark : FormaTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2),
                viewInsets: const EdgeInsets.only(bottom: 280),
              ),
              child: child!,
            ),
            home: const Scaffold(
              resizeToAvoidBottomInset: false,
              body: Align(
                alignment: Alignment.bottomCenter,
                child: FormaSheetBody(
                  title: 'Edit entry',
                  action: FormaButton(label: 'Save', onPressed: null),
                  child: Text('Very long form content'),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'operation dialog prevents duplicate commits and keeps error for a retry',
    (t) async {
      var calls = 0;
      var pending = Completer<void>();
      await t.pumpWidget(
        host(
          Builder(
            builder: (context) => FormaButton(
              label: 'Open',
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => FormaOperationDialog(
                  title: 'Delete entry?',
                  message: 'This data will be removed.',
                  confirmLabel: 'Delete',
                  errorMessage: 'Could not delete. Please retry.',
                  destructive: true,
                  onConfirm: () {
                    calls++;
                    return pending.future;
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      await t.tap(find.text('Delete'));
      await t.pump();
      await t.tap(find.text('Delete'));
      await t.pump();
      expect(calls, 1);
      pending.completeError(StateError('storage failure'));
      await t.pumpAndSettle();
      expect(find.text('Could not delete. Please retry.'), findsOneWidget);
      pending = Completer<void>();
      await t.tap(find.text('Delete'));
      await t.pump();
      expect(calls, 2);
      pending.complete();
      await t.pumpAndSettle();
      expect(find.byType(FormaOperationDialog), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'leading label fits narrow large text and busy keeps button geometry',
    (t) async {
      await t.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => t.binding.setSurfaceSize(null));
      var loading = false;
      late StateSetter update;
      await t.pumpWidget(
        host(
          Center(
            child: SizedBox(
              width: 200,
              child: StatefulBuilder(
                builder: (context, set) {
                  update = set;
                  return FormaButton(
                    label: 'Show movement',
                    leading: const SizedBox.square(dimension: 22),
                    loading: loading,
                    onPressed: () {},
                  );
                },
              ),
            ),
          ),
          scale: 2,
        ),
      );
      await t.pumpAndSettle();
      final before = t.getSize(find.byType(FilledButton));
      update(() => loading = true);
      await t.pump();
      await t.pump(const Duration(milliseconds: 700));
      await t.pumpAndSettle();
      expect(t.getSize(find.byType(FilledButton)), before);
      expect(t.takeException(), isNull);
    },
  );
  for (final dark in [true, false]) {
    testWidgets(
      'select follows off-center field width and selection dark=$dark',
      (t) async {
        await t.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => t.binding.setSurfaceSize(null));
        var selected = 1;
        await t.pumpWidget(
          host(
            Padding(
              padding: const EdgeInsets.only(left: 24, top: 60, right: 76),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StatefulBuilder(
                    builder: (context, set) => FormaSelect<int>(
                      key: const ValueKey('select'),
                      label: 'Metric',
                      value: selected,
                      items: const {
                        1: 'Weight',
                        2: 'Long metric label that wraps onto another line',
                      },
                      onChanged: (v) => set(() => selected = v),
                    ),
                  ),
                ],
              ),
            ),
            dark: dark,
            scale: 2,
          ),
        );
        await t.pumpAndSettle();
        final fieldBefore = t.getRect(find.byKey(const ValueKey('select')));
        await t.tap(find.text('Weight'));
        await t.pumpAndSettle();
        final fieldAfter = t.getRect(find.byKey(const ValueKey('select')));
        expect(fieldAfter.top, closeTo(fieldBefore.top, .01));
        final menu = t.getRect(find.byKey(const ValueKey('forma-select-menu')));
        expect(menu.height, greaterThan(0));
        await t.tap(
          find.text('Long metric label that wraps onto another line'),
        );
        await t.pumpAndSettle();
        expect(selected, 2);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'confirmation stacks equal full-width actions and marks destructive',
    (t) async {
      await t.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => t.binding.setSurfaceSize(null));
      late BuildContext context;
      await t.pumpWidget(
        host(
          Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
          scale: 2,
        ),
      );
      final done = showFormaConfirmDialog(
        context: context,
        title: 'Delete program?',
        message: 'History will be preserved.',
        confirmLabel: 'Delete program',
      );
      await t.pumpAndSettle();
      final actions = t
          .widgetList<FormaButton>(find.byType(FormaButton))
          .toList();
      expect(actions.last.destructive, isTrue);
      final cancel = t.getRect(find.byType(FormaButton).first),
          confirm = t.getRect(find.byType(FormaButton).last);
      expect(cancel.width, confirm.width);
      expect(confirm.top, greaterThanOrEqualTo(cancel.bottom + 12));
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(await done, isFalse);
      expect(t.takeException(), isNull);
    },
  );
  test('number and timer format preserve unknown versus known zero', () {
    expect(formaNumber(null), '—');
    expect(formaNumber(0), '0');
    expect(formaNumber(1450), '1,450');
    expect(formaNumber(62.5), '62.5');
    expect(formaTime(90000), '01:30');
    expect(formaPlural(0, 'set'), 'sets');
    expect(formaPlural(1, 'set'), 'set');
    expect(formaPlural(2, 'set'), 'sets');
    expect(formaCount(1, 'entry', 'entries'), '1 entry');
    expect(formaCount(3, 'entry', 'entries'), '3 entries');
    expect(FormaTokens.onAccent, const Color(0xFF17171B));
  });
}
