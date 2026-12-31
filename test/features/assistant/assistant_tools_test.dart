import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/database/app_database.dart' hide WorkoutProgram;
import 'package:forma/core/time/clock.dart';
import 'package:forma/features/assistant/data/assistant_tools.dart';
import 'package:forma/features/assistant/domain/assistant.dart';
import 'package:forma/features/nutrition/data/food_store.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/domain/food_product.dart';
import 'package:forma/features/settings/data/data_transfer_store.dart';
import 'package:forma/features/workouts/data/exercise_catalog.dart';
import 'package:forma/features/workouts/data/workout_store.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';

import '../../support/test_helpers.dart';

void main() {
  late Directory dir;
  late File file;
  late AppDatabase db;
  late AssistantTools tools;
  late FoodStore foods;
  late NutritionDiaryStore nutrition;
  late WorkoutStore workouts;
  final clock = FixedClock();
  late SequenceIds ids;
  final catalog = ExerciseCatalog.decode(
    File('assets/exercises/catalog.json').readAsStringSync(),
  );

  void open() {
    db = AppDatabase(NativeDatabase(file));
    foods = FoodStore(db, clock, ids, 'a');
    nutrition = NutritionDiaryStore(db, clock, ids);
    workouts = WorkoutStore(db, clock, ids, catalog);
    tools = AssistantTools(
      db: db,
      clock: clock,
      ids: ids,
      accountId: 'a',
      foods: foods,
      nutrition: nutrition,
      workouts: workouts,
      zoneId: 'UTC',
      offsetMinutes: 0,
    );
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('forma_agent_');
    file = File('${dir.path}/db.sqlite');
    ids = SequenceIds();
    open();
    await db
        .into(db.localProfiles)
        .insert(
          LocalProfilesCompanion.insert(
            id: 'a',
            createdAt: clock.timestampUtc(),
            updatedAt: clock.timestampUtc(),
          ),
        );
    for (final owner in ['a', 'b']) {
      await FoodStore(db, clock, ids, owner).save(
        FoodProduct(
          id: 'food-$owner',
          name: owner == 'a' ? 'Cottage Cheese' : 'Other Profile Food',
          accountId: owner,
          nutrientsPer100g: FoodNutrients(
            energyMkcal: 121000,
            proteinMg: 16000,
            fatMg: 5000,
          ),
        ),
        expectedRevision: 0,
      );
    }
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  final add = <String, dynamic>{
    'product_id': 'food-a',
    'grams': 200,
    'date': '2026-11-01',
    'meal': 'lunch',
  };
  final fails = throwsA(isA<AgentFailure>());
  final photoDraft = <String, dynamic>{
    'date': '2026-11-01',
    'meal': 'lunch',
    'items': [
      {'name': 'Cottage Cheese', 'product_id': 'food-a', 'grams': 180},
      {'name': 'Unknown Side', 'product_id': null, 'grams': null},
    ],
  };

  test('photo estimates survive review and saved products remain searchable for a new request', () async {
    final draft = await tools.execute('estimate', 'preview_photo_food', {
      ...photoDraft,
      'items': [
        {
          'name': 'Omelette',
          'product_id': null,
          'grams': 150,
          'per_100g': {
            'energy_kcal': 180,
            'protein_g': 12.5,
            'fat_g': 0,
            'carbs_g': null,
          },
        },
      ],
    });
    final item = (draft['photo_food']['items'] as List).single;
    expect(item['per_100g']['protein_g'], 12.5);
    expect((await nutrition.loadDay('2026-11-01')).entries, isEmpty);
    await foods.save(
      FoodProduct(
        id: 'omelette',
        name: 'My Omelette',
        accountId: 'a',
        nutrientsPer100g: FoodNutrients(
          energyMkcal: 175000,
          proteinMg: 13000,
          fatMg: 0,
        ),
      ),
      expectedRevision: 0,
    );
    await db.close();
    open();
    final found = await tools.execute('new-dialog', 'search_food', {
      'query': 'omelette',
    });
    expect((found['products'] as List).single['id'], 'omelette');
    final added = await tools.execute('later-add', 'add_food', {
      'product_id': 'omelette',
      'grams': 200,
      'date': '2026-11-01',
      'meal': 'lunch',
    });
    expect(added['entry']['kcal'], 350);
    expect(
      (await nutrition.loadDay('2026-11-01')).entries.single.carbsG,
      isNull,
    );
    await expectLater(
      tools.execute('bad-estimate', 'preview_photo_food', {
        ...photoDraft,
        'items': [
          {
            'name': 'bad',
            'grams': 150,
            'per_100g': {'protein_g': -1},
          },
        ],
      }),
      fails,
    );
  });

  test('photo draft edits remain local, survive reopen, and confirm exactly once with catalog nutrition', () async {
    final draft = await tools.execute(
      'photo',
      'preview_photo_food',
      photoDraft,
    );
    expect(draft['status'], 'awaiting_confirmation');
    expect((await nutrition.loadDay('2026-11-01')).entries, isEmpty);
    await expectLater(tools.confirm('photo', accept: true), fails);
    final corrected = {
      ...photoDraft,
      'meal': 'dinner',
      'items': [
        {'name': 'Renamed Item', 'product_id': 'food-a', 'grams': 250},
        {'name': 'Cottage Cheese', 'product_id': 'food-a', 'grams': 100},
      ],
    };
    await tools.updatePhoto('photo', corrected);
    expect((await nutrition.loadDay('2026-11-01')).entries, isEmpty);
    await db.close();
    open();
    final result = await tools.confirm('photo', accept: true);
    expect(await tools.confirm('photo', accept: true), result);
    final day = await nutrition.loadDay('2026-11-01');
    expect(day.entries.length, 2);
    expect(day.entries.map((e) => e.name).toSet(), {'Cottage Cheese'});
    expect(day.entries.every((e) => e.meal.value == 'dinner'), isTrue);
    expect(day.entries.first.carbsG, isNull);
    expect(day.entries.fold<double>(0, (sum, e) => sum + e.proteinG!), 56);
    await expectLater(tools.updatePhoto('photo', corrected), fails);
  });

  test(
    'photo cancel, foreign product and inactive guard never add diary facts',
    () async {
      await expectLater(
        tools.execute('foreign-photo', 'preview_photo_food', {
          ...photoDraft,
          'items': [
            {'name': 'Foreign', 'product_id': 'food-b', 'grams': 100},
          ],
        }),
        fails,
      );
      await tools.execute('cancel-photo', 'preview_photo_food', photoDraft);
      await tools.confirm('cancel-photo', accept: false);
      await tools.confirm('cancel-photo', accept: true);
      expect((await nutrition.loadDay('2026-11-01')).entries, isEmpty);
      // change_food with explicit null optional fields succeeds on preview and confirm.
      final added = await tools.execute('add-for-null-test', 'add_food', add);
      final entryId = (added['entry'] as AgentJson)['id'] as String;
      final editPreview = await tools.execute(
        'change-null-grams',
        'change_food',
        {'entry_id': entryId, 'grams': null, 'meal': 'dinner', 'delete': false},
      );
      expect(editPreview['status'], 'awaiting_confirmation');
      final confirmed = await tools.confirm('change-null-grams', accept: true);
      expect(confirmed['status'], 'confirmed');
      final updated = (await nutrition.loadDay('2026-11-01')).entries
          .firstWhere((e) => e.id == entryId);
      expect(updated.grams, 200);
      expect(updated.meal.value, 'dinner');
    },
  );

  test('photo batch rollback keeps every row and receipt pending after a write failure', () async {
    await tools.execute('atomic-photo', 'preview_photo_food', {
      ...photoDraft,
      'items': [
        {'name': 'Cottage Cheese', 'product_id': 'food-a', 'grams': 100},
        {'name': 'Cottage Cheese', 'product_id': 'food-a', 'grams': 200},
      ],
    });
    await db.customStatement(
      "CREATE TRIGGER fail_photo_receipt BEFORE UPDATE ON assistant_operations BEGIN SELECT RAISE(ABORT, 'fail'); END",
    );
    await expectLater(
      tools.confirm('atomic-photo', accept: true),
      throwsA(anything),
    );
    expect((await nutrition.loadDay('2026-11-01')).entries, isEmpty);
    await db.customStatement('DROP TRIGGER fail_photo_receipt');
    await tools.confirm('atomic-photo', accept: true);
    expect((await nutrition.loadDay('2026-11-01')).entries.length, 2);
  });

  test('web food preview preserves source, brand, source_note and rejects invalid source', () async {
    final webDraft = await tools.execute('web-food', 'preview_photo_food', {
      'date': '2026-11-01',
      'meal': 'snack',
      'source': 'web',
      'items': [
        {
          'name': 'Raspberry Protein Bar',
          'brand': 'Example Nutrition',
          'source_note': 'Open Food Facts',
          'product_id': null,
          'grams': 60,
          'per_100g': {
            'energy_kcal': 290,
            'protein_g': 33,
            'fat_g': 7.1,
            'carbs_g': 5.8,
          },
        },
      ],
    });
    expect(webDraft['card']['title'], 'Food from search');
    expect(webDraft['photo_food']['source'], 'web');
    final item = (webDraft['photo_food']['items'] as List).single as Map;
    expect(item['brand'], 'Example Nutrition');
    expect(item['source_note'], 'Open Food Facts');

    await expectLater(
      tools.execute('bad-source', 'preview_photo_food', {
        ...photoDraft,
        'source': 'other',
      }),
      fails,
    );
  });

  test('food operation survives lost response/reopen, preserves unknown nutrients and is undoable once', () async {
    final first = await tools.execute('op1', 'add_food', add);
    expect(first['entry']['kcal'], 242);
    expect(first['entry']['protein_g'], 32);
    expect(first['entry']['carbs_g'], isNull);
    expect(first['nutrition']['remaining']['carbs_g'], isNull);
    await db.close();
    open();
    expect(await tools.execute('op1', 'add_food', add), first);
    expect((await nutrition.loadDay('2026-11-01')).entries.length, 1);
    await expectLater(
      tools.execute('op1', 'add_food', {...add, 'grams': 250}),
      fails,
    );
    final result = await tools.undo('undo1', 'op1');
    expect(result['status'], 'completed');
    expect((await nutrition.loadDay('2026-11-01')).entries, isEmpty);
    expect((await tools.execute('op1', 'add_food', add))['status'], 'undone');
    await tools.execute('undo1', 'undo_food', {});
    expect((await nutrition.loadDay('2026-11-01')).entries, isEmpty);
  });

  test('new request for duplicate portion requires confirmation and applies only once', () async {
    await tools.execute('one', 'add_food', add);
    final duplicate = await tools.execute('two', 'add_food', add);
    expect(duplicate['reason'], 'duplicate_requires_confirmation');
    expect((await nutrition.loadDay('2026-11-01')).entries.length, 1);
    await tools.confirm('two', accept: true);
    await tools.confirm('two', accept: true);
    expect((await nutrition.loadDay('2026-11-01')).entries.length, 2);
    await expectLater(tools.undo('old-undo', 'one'), fails);
    await tools.undo('current-undo', 'two');
    expect((await nutrition.loadDay('2026-11-01')).entries.length, 1);
  });

  test('preview respects manual edits even with unchanged device timestamp; deletion needs confirmation', () async {
    final added = await tools.execute('add', 'add_food', add);
    final id = added['entry']['id'] as String;
    await tools.execute('edit', 'change_food', {
      'entry_id': id,
      'grams': 250,
      'delete': false,
    });
    expect((await nutrition.loadDay('2026-11-01')).entries.single.grams, 200);
    await nutrition.updateEntry(id, newGrams: 300);
    await expectLater(tools.confirm('edit', accept: true), fails);
    expect((await nutrition.loadDay('2026-11-01')).entries.single.grams, 300);
    await expectLater(tools.undo('undo', 'add'), fails);
    await tools.execute('delete', 'change_food', {
      'entry_id': id,
      'delete': true,
    });
    await tools.confirm('delete', accept: false);
    await tools.confirm('delete', accept: true);
    expect((await nutrition.loadDay('2026-11-01')).entries.single.grams, 300);
    await tools.execute('delete2', 'change_food', {
      'entry_id': id,
      'delete': true,
    });
    await tools.confirm('delete2', accept: true);
    expect((await nutrition.loadDay('2026-11-01')).entries, isEmpty);
  });

  test('other profile products, unexpected arguments and inactive guard cannot read or write', () async {
    final search = await tools.execute('s', 'search_food', {'query': 'Other'});
    expect(search['products'], isEmpty);
    await expectLater(
      tools.execute('bad', 'add_food', {...add, 'product_id': 'food-b'}),
      fails,
    );
    await expectLater(
      tools.execute('bad', 'add_food', {...add, 'confirmed': true}),
      fails,
    );
    await expectLater(
      tools.execute('bad', 'add_food', {...add, 'meal': 'unknown'}),
      fails,
    );
    expect(await db.select(db.assistantOperations).get(), isEmpty);
    expect((await nutrition.loadDay('2026-11-01')).entries, isEmpty);
  });

  test('failed receipt commit rolls diary write back atomically', () async {
    await db.customStatement(
      "CREATE TRIGGER fail_receipt BEFORE INSERT ON assistant_operations BEGIN SELECT RAISE(ABORT, 'fail'); END",
    );
    await expectLater(tools.execute('add', 'add_food', add), throwsA(anything));
    expect((await nutrition.loadDay('2026-11-01')).entries, isEmpty);
    await db.customStatement('DROP TRIGGER fail_receipt');
    await tools.execute('add', 'add_food', add);
    expect((await nutrition.loadDay('2026-11-01')).entries.length, 1);
  });

  test(
    'report card formats thousands with commas and dots in English',
    () async {
      await tools.execute('large', 'add_food', {...add, 'grams': 2000});
      final result = await tools.execute('grouped-report', 'read_period', {
        'start': '2026-11-01',
        'end': '2026-11-01',
      });
      final rows = result['card']['rows'] as List;
      expect(
        rows.singleWhere((row) => row['label'] == 'Average calories')['value'],
        '2,420 kcal',
      );
    },
  );

  test('report uses recorded complete days, no absent-day zero or invented trend/tonnage', () async {
    await tools.execute('add', 'add_food', add);
    final r = await tools.execute('report', 'read_period', {
      'start': '2026-10-26',
      'end': '2026-11-01',
    });
    expect(r['nutrition_days_recorded'], 1);
    expect(r['nutrition']['average_kcal_on_recorded_complete_days'], 242);
    expect(r['nutrition']['average_carbs_g_on_recorded_complete_days'], isNull);
    expect(r['weight']['change_between_first_and_last_kg'], isNull);
    expect(r['workouts']['external_tonnage_kg'], isNull);
    await expectLater(
      tools.execute('long', 'read_period', {
        'start': '2026-01-01',
        'end': '2026-11-01',
      }),
      fails,
    );
  });

  AgentJson programArgs() => {
    'title': 'My Program',
    'effective_from': '2026-11-01',
    'weekdays': [1, 3, 5],
    'exercises': [
      {
        'exercise_key': 'workout-guide:exercise-bench-press',
        'rest_seconds': 90,
        'sets': [
          {'reps': 8, 'load_mg': null},
        ],
      },
    ],
  };

  test(
    'program preview/confirmation/reopen are idempotent and preserve snapshots',
    () async {
      final preview = await tools.execute(
        'program',
        'preview_program',
        programArgs(),
      );
      expect(preview['status'], 'awaiting_confirmation');
      expect((await workouts.load()).programs, isEmpty);
      await db.close();
      open();
      final applied = await tools.confirm('program', accept: true);
      await tools.confirm('program', accept: true);
      var library = await workouts.load();
      expect(library.programs.length, 1);
      final p = library.programs.single;
      expect(library.selectedProgramId, p.id);
      expect(
        p.current.sessions.single.exercises.single.sets.single.loadMg,
        isNull,
      );
      final session = await workouts.start(
        programId: p.id,
        templateId: p.current.sessions.single.id,
        day: '2026-11-01',
        zoneId: 'UTC',
        offsetMinutes: 0,
        time: const DeviceTime(1000, 1000, 'boot'),
      );
      await tools.execute('change-program', 'preview_program', {
        ...programArgs(),
        'program_id': applied['program_id'],
        'title': 'Updated Plan',
      });
      await tools.confirm('change-program', accept: true);
      library = await workouts.load();
      expect(library.active!.template.title, session.template.title);
      expect(library.programs.single.revisions.length, 2);
      expect(library.programs.single.current.title, 'Updated Plan');
      final backup = await DataTransferStore(db, clock).exportData();
      expect(backup['schema_version'], 5);
      expect(jsonEncode(backup), isNot(contains('assistant_operations')));
      expect(jsonEncode(backup), isNot(contains('assistant_threads')));
      expect(jsonEncode(backup), isNot(contains('assistant_thread_photos')));
    },
  );

  test(
    'stale program preview and model-supplied confirmation do not change plan',
    () async {
      await tools.execute('p', 'preview_program', programArgs());
      await tools.confirm('p', accept: true);
      final p = (await workouts.load()).programs.single;
      await tools.execute('change', 'preview_program', {
        ...programArgs(),
        'program_id': p.id,
      });
      await workouts.saveProgram(
        id: p.id,
        expectedRevision: p.localRevision,
        standalone: p.standalone,
        title: 'Manual Edit',
        sessions: p.current.sessions,
        effectiveFrom: '2026-11-01',
      );
      await expectLater(
        tools.confirm('change', accept: true),
        throwsA(isA<StaleWorkoutEdit>()),
      );
      expect(
        (await workouts.load()).programs.single.current.title,
        'Manual Edit',
      );
      await expectLater(
        tools.execute('forged', 'preview_program', {
          ...programArgs(),
          'confirmed': true,
        }),
        fails,
      );
    },
  );

  test('multi-session preview_program, custom exercises, and detailed error reasons work end-to-end', () async {
    final custom = await workouts.saveCustom(
      expectedRevision: 0,
      name: 'My Push-up',
      kind: ResultKind.reps,
      equipment: 'Bodyweight',
      muscles: const ['Chest'],
      technique: 'Straight body line',
    );
    final foundCustom = await tools.execute(
      'search-custom',
      'search_exercises',
      {'query': 'push-up'},
    );
    expect(
      (foundCustom['exercises'] as List).any(
        (e) => e['exercise_key'] == custom.key,
      ),
      isTrue,
    );

    final multiPreview = await tools.execute('multi', 'preview_program', {
      'program_id': null,
      'title': 'Upper/Lower',
      'effective_from': '2026-11-01',
      'sessions': [
        {
          'title': 'Upper',
          'weekdays': [1, 4],
          'exercises': [
            {
              'exercise_key': custom.key,
              'rest_seconds': 60,
              'sets': [
                {'reps': 12.0},
                {'reps': 12},
              ],
            },
          ],
        },
        {
          'title': 'Lower',
          'weekdays': [2, 5],
          'exercises': [
            {
              'exercise_key': 'workout-guide:exercise-bench-press',
              'rest_seconds': 90,
              'sets': [
                {'reps': 8, 'load_mg': 40000000},
              ],
            },
          ],
        },
      ],
    });
    expect(multiPreview['status'], 'awaiting_confirmation');
    await tools.confirm('multi', accept: true);

    final created = (await workouts.load()).programs.single;
    expect(created.current.sessions, hasLength(2));
    expect(created.current.sessions[0].title, 'Upper');
    expect(created.current.sessions[1].title, 'Lower');

    // Single-session update targeting weekdays [1, 4] replaces Upper while preserving Lower.
    final singleEdit = await tools.execute('edit-upper', 'preview_program', {
      'program_id': created.id,
      'title': 'Upper/Lower',
      'effective_from': '2026-11-01',
      'weekdays': [1, 4],
      'exercises': [
        {
          'exercise_key': 'workout-guide:exercise-bench-press',
          'rest_seconds': 90,
          'sets': [
            {'reps': 10},
          ],
        },
      ],
    });
    expect(singleEdit['status'], 'awaiting_confirmation');
    await tools.confirm('edit-upper', accept: true);
    final updated = (await workouts.load()).programs.single;
    expect(updated.current.sessions, hasLength(2));
    expect(
      updated.current.sessions.any(
        (s) => s.title == 'Lower' && s.weekdays.contains(2),
      ),
      isTrue,
    );

    try {
      await tools.execute('bad-kind', 'preview_program', {
        'title': 'Kind Error',
        'effective_from': '2026-11-01',
        'weekdays': [1],
        'exercises': [
          {
            'exercise_key': custom.key,
            'sets': [
              {'reps': 10, 'load_mg': 10000000},
            ],
          },
        ],
      });
      fail('expected AgentFailure');
    } on AgentFailure catch (e) {
      expect(e.code, 'invalid_arguments');
      expect(e.detail, isNotNull);
      expect(e.detail, contains('load_mg'));
      expect(e.toolReason, contains('reps'));
    }
  });
}
