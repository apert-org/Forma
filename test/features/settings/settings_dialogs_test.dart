import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart'
    hide LocalProfile, WorkoutDeviceState;
import 'package:forma/core/diagnostics/app_diagnostics.dart';
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/assistant/application/assistant_provider.dart';
import 'package:forma/features/assistant/domain/assistant.dart';
import 'package:forma/features/settings/application/data_transfer_service.dart';
import 'package:forma/features/settings/data/data_transfer_store.dart';
import 'package:forma/features/settings/presentation/data_transfer_dialogs.dart';
import 'package:forma/features/settings/presentation/diagnostics_sheet.dart';
import 'package:forma/features/settings/presentation/rest_timer_settings_page.dart';
import 'package:forma/features/workouts/application/workout_device.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:forma/features/workouts/data/exercise_catalog.dart';
import 'package:forma/features/workouts/data/workout_store.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';
import 'package:go_router/go_router.dart';

import '../../support/test_helpers.dart';

class _FakeWorkoutDevice extends WorkoutDevice {
  @override
  Future<bool> requestNotifications() async => true;

  @override
  Future<DeviceTime> sample() async => DeviceTime(
    DateTime.utc(2026, 11, 1, 12).millisecondsSinceEpoch,
    1000,
    'boot-1',
  );

  @override
  Future<void> schedule(WorkoutDeviceState state, DeviceTime now) async {}

  @override
  Future<void> cancel() async {}
}

class _SeededAgentController extends AgentController {
  _SeededAgentController(this.onBuild);
  final VoidCallback onBuild;
  @override
  AgentState build() {
    onBuild();
    ref.watch(activeProfileProvider.select((p) => p.value?.id));
    return AgentState(
      items: [AgentItem(role: 'user', text: 'In-memory conversation')],
    );
  }
}

void main() {
  setUpAll(loadFormaTestFonts);

  testWidgets('DiagnosticsSheet displays recorded entries and clears them', (
    tester,
  ) async {
    AppDiagnostics.instance.clear();
    AppDiagnostics.instance.warn(
      'assistant',
      'test_event',
      code: 'network',
      detail: 'Sample detail',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: FormaTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDiagnosticsSheet(context),
              child: const Text('Open diagnostics'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open diagnostics'));
    await tester.pumpAndSettle();

    expect(find.text('Diagnostic log'), findsOneWidget);
    expect(find.textContaining('assistant.test_event'), findsOneWidget);
    expect(find.text('Sample detail'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('diagnostics-clear-btn')));
    await tester.pumpAndSettle();
    expect(
      find.text('No errors or technical events recorded yet.'),
      findsOneWidget,
    );
  });

  testWidgets('RestTimerSettingsPage loads and toggles sound and vibration', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final clock = FixedClock();
    final ids = SequenceIds();
    final catalog = ExerciseCatalog.decode(
      File('assets/exercises/catalog.json').readAsStringSync(),
    );
    final store = WorkoutStore(db, clock, ids, catalog);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          workoutStoreProvider.overrideWith((ref) async => store),
          workoutDeviceProvider.overrideWithValue(_FakeWorkoutDevice()),
        ],
        child: MaterialApp(
          theme: FormaTheme.dark,
          home: const RestTimerSettingsPage(),
        ),
      ),
    );
    await drain(tester);

    expect(find.text('Rest timer'), findsOneWidget);
    expect(find.text('Sound'), findsOneWidget);
    expect(find.text('Vibration'), findsOneWidget);
    expect(find.text('Completion notification'), findsOneWidget);

    await tester.tap(find.text('Sound'));
    await drain(tester);

    final prefs = await tester.runAsync(store.restPreferences);
    expect(prefs!.sound, isFalse);
    expect(prefs.vibration, isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
  });

  testWidgets(
    'ExportBackupDialog saves local JSON file and ImportBackupDialog lists and restores it',
    (tester) async {
      final dir = Directory.systemTemp.createTempSync('forma_backup_dialogs_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final db = AppDatabase(NativeDatabase.memory());
      final clock = FixedClock();
      final backupsDir = Directory('${dir.path}/backups');
      final service = DataTransferService(
        DataTransferStore(db, clock),
        backupsDirectory: () async => backupsDir,
      );

      await tester.runAsync(() async {
        await db
            .into(db.localProfiles)
            .insert(
              LocalProfilesCompanion.insert(
                id: localProfileId,
                displayName: const Value('Alex'),
                createdAt: clock.timestampUtc(),
                updatedAt: clock.timestampUtc(),
              ),
            );
        await db
            .into(db.workoutPrograms)
            .insert(
              WorkoutProgramsCompanion.insert(
                id: 'prog-export-1',
                payload: jsonEncode({'name': 'Push Pull Legs'}),
                createdAt: clock.timestampUtc(),
                updatedAt: clock.timestampUtc(),
              ),
            );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            dataTransferServiceProvider.overrideWithValue(service),
            clockProvider.overrideWithValue(clock),
          ],
          child: MaterialApp(
            theme: FormaTheme.dark,
            home: const Scaffold(body: ExportBackupDialog()),
          ),
        ),
      );
      await drain(tester);

      expect(find.text('Backup ready'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('export-save-file-btn')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('export-save-file-btn')));
      await drain(tester, rounds: 10);
      expect(find.textContaining('Saved local file:'), findsOneWidget);
      final files = (await tester.runAsync(service.listBackupFiles))!;
      expect(files, hasLength(1));

      // Delete the program and restore from the saved file via ImportBackupDialog.
      await tester.runAsync(() => db.delete(db.workoutPrograms).go());
      expect(
        await tester.runAsync(() => db.select(db.workoutPrograms).get()),
        isEmpty,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            dataTransferServiceProvider.overrideWithValue(service),
            clockProvider.overrideWithValue(clock),
          ],
          child: MaterialApp(
            theme: FormaTheme.dark,
            home: const Scaffold(body: ImportBackupDialog()),
          ),
        ),
      );
      await drain(tester);

      expect(find.text('Saved backups'), findsOneWidget);
      await tester.ensureVisible(find.textContaining(files.single.name));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining(files.single.name));
      await drain(tester, rounds: 10);
      expect(find.textContaining('Added'), findsOneWidget);

      final restored = (await tester.runAsync(
        () => db.select(db.workoutPrograms).get(),
      ))!;
      expect(restored.map((r) => r.id), ['prog-export-1']);

      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(db.close);
    },
  );

  testWidgets(
    'ResetAllDataDialog clears diagnostics, invalidates agent state, and documents AI key retention',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final clock = FixedClock();
      final service = DataTransferService(DataTransferStore(db, clock));
      AppDiagnostics.instance.clear();
      AppDiagnostics.instance.warn('settings', 'before_reset');

      var agentBuilds = 0;
      // Use a single pushed dialog route so Navigator.pop() works cleanly and
      // mount a Consumer watching agentControllerProvider so we verify reset
      // invalidates and clears the live in-memory controller.
      final navRouter = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, _) => Consumer(
              builder: (context, ref, _) {
                final items = ref.watch(agentControllerProvider).items;
                return Scaffold(
                  body: Column(
                    children: [
                      Text('Items: ${items.length}'),
                      TextButton(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => const ResetAllDataDialog(),
                        ),
                        child: const Text('Open reset'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          GoRoute(
            path: '/onboarding',
            builder: (_, _) => const Scaffold(body: Text('Onboarding screen')),
          ),
        ],
      );
      addTearDown(navRouter.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            dataTransferServiceProvider.overrideWithValue(service),
            clockProvider.overrideWithValue(clock),
            agentControllerProvider.overrideWith(
              () => _SeededAgentController(() => agentBuilds++),
            ),
          ],
          child: MaterialApp.router(
            theme: FormaTheme.dark,
            routerConfig: navRouter,
          ),
        ),
      );
      await drain(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      final buildsBefore = agentBuilds;
      expect(buildsBefore, greaterThan(0));
      await tester.tap(find.text('Open reset'));
      await drain(tester);
      expect(
        find.textContaining('AI provider settings and API key remain'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('confirm-reset-btn')));
      await drain(tester);

      expect(find.text('Onboarding screen'), findsOneWidget);
      expect(AppDiagnostics.instance.entries, isEmpty);
      // Reading the provider after navigation confirms invalidation reset it.
      container.read(agentControllerProvider);
      expect(agentBuilds, greaterThan(buildsBefore));

      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(db.close);
    },
  );

  testWidgets(
    'DiagnosticsSheet copy button copies diagnostic text without crashing',
    (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      AppDiagnostics.instance.clear();
      AppDiagnostics.instance.info('settings', 'copy_check');
      await tester.pumpWidget(
        MaterialApp(
          theme: FormaTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDiagnosticsSheet(context),
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('diagnostics-copy-btn')));
      await tester.pumpAndSettle();
      expect(copied, contains('settings.copy_check'));
    },
  );
}
