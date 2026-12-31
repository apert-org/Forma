part of 'assistant_tools.dart';

extension AssistantActions on AssistantTools {
  Future<AgentJson> undo(String id, String expectedOperation) =>
      db.transaction(() async {
        final last = await db
            .customSelect(
              "SELECT id FROM assistant_operations WHERE account_id = ? AND tool = 'add_food' AND state IN ('completed','confirmed') ORDER BY rowid DESC LIMIT 1",
              variables: [Variable(accountId)],
            )
            .getSingleOrNull();
        if (last?.read<String>('id') != expectedOperation) {
          throw const AgentFailure('conflict');
        }
        return execute(id, 'undo_food', {});
      });

  Future<AssistantOperation?> _receipt(String id) => (db.select(
    db.assistantOperations,
  )..where((r) => r.id.equals(id))).getSingleOrNull();

  Future<AgentJson> _operate(
    String id,
    String tool,
    AgentJson args, {
    String? referenceToday,
  }) async {
    if (id.isEmpty || id.length > 200) {
      throw const AgentFailure('invalid_arguments', 'Invalid operation ID.');
    }
    final previous = await _receipt(id);
    if (previous != null) {
      if (previous.accountId != accountId ||
          previous.tool != tool ||
          previous.requestJson != _canonical(args)) {
        throw const AgentFailure(
          'conflict',
          'Duplicate operation ID called with different arguments.',
        );
      }
      return jsonDecode(previous.resultJson) as AgentJson;
    }
    final result = switch (tool) {
      'preview_photo_food' => await _previewPhotoFood(args),
      'add_food' => await _addFood(args),
      'change_food' => await _changeFood(args),
      'undo_food' => await _undoFood(),
      'preview_program' => await _previewProgram(
        args,
        referenceToday: referenceToday,
      ),
      _ => throw AgentFailure('invalid_arguments', 'Unknown tool "$tool".'),
    };
    await db
        .into(db.assistantOperations)
        .insert(
          AssistantOperationsCompanion.insert(
            id: id,
            accountId: accountId,
            tool: tool,
            requestJson: _canonical(args),
            resultJson: jsonEncode(result),
            state: result['status'] == 'awaiting_confirmation'
                ? 'pending'
                : 'completed',
            createdAt: clock.timestampUtc(),
          ),
        );
    return result;
  }

  Future<AgentJson> _addFood(
    AgentJson args, {
    bool confirmedDuplicate = false,
  }) async {
    final date = _date(args, 'date'), grams = _grams(args), meal = _meal(args);
    final productId = _text(args, 'product_id');
    final product = (await _products())
        .where((p) => p.id == productId)
        .firstOrNull;
    if (product == null) {
      throw AgentFailure(
        'conflict',
        'Product "$productId" was not found in the personal catalog. Find a valid product_id with search_food or propose creating one via preview_photo_food.',
      );
    }
    if (!confirmedDuplicate) {
      final recent = await db
          .customSelect(
            "SELECT result_json FROM assistant_operations WHERE account_id = ? AND tool = 'add_food' AND state IN ('completed','confirmed') AND created_at >= ? ORDER BY rowid DESC LIMIT 1",
            variables: [
              Variable(accountId),
              Variable(
                clock
                    .nowUtc()
                    .subtract(const Duration(minutes: 5))
                    .toIso8601String(),
              ),
            ],
          )
          .getSingleOrNull();
      if (recent != null) {
        final result =
            jsonDecode(recent.read<String>('result_json')) as AgentJson;
        final e = result['entry'] as AgentJson?;
        if (result['status'] != 'undone' &&
            e?['date'] == date &&
            e?['meal'] == meal.value &&
            e?['product_id'] == productId &&
            e?['grams'] == grams) {
          final row = await _foodRow(e!['id'] as String);
          if (row != null &&
              row.deletedAt == null &&
              _canonical(row.toJson()) == result['_snapshot']) {
            return {
              'status': 'awaiting_confirmation',
              'reason': 'duplicate_requires_confirmation',
              'card': {
                'title': 'This serving was already added',
                'rows': [
                  {
                    'label': product.name,
                    'value': '${_fmt(grams)} g · ${assistantMealLabel(meal)}',
                  },
                ],
              },
              'action_label': 'Add another serving',
              '_kind': 'duplicate',
              '_args': args,
            };
          }
        }
      }
    }
    final n = product.nutrientsPer100g.forMass((grams * 1000).round());
    final values = AssistantTools._nutrients(n);
    final id = await nutrition.addEntry(
      diaryDate: date,
      zoneId: zoneId,
      offsetMinutes: offsetMinutes,
      meal: meal,
      name: product.name,
      grams: grams,
      productId: product.id,
      energyKcal: n.energyMkcal == null ? null : n.energyMkcal! / 1000,
      proteinG: n.proteinMg == null ? null : n.proteinMg! / 1000,
      fatG: n.fatMg == null ? null : n.fatMg! / 1000,
      carbsG: n.carbsMg == null ? null : n.carbsMg! / 1000,
      isComplete: n.isComplete,
    );
    await foods.remember(product.id);
    final day = await nutrition.loadDay(date);
    final entry = day.entries.firstWhere((e) => e.id == id);
    return {
      'status': 'completed',
      'entry': AssistantTools._entry(entry),
      'nutrition': AssistantTools._summary(day),
      '_snapshot': _canonical((await _foodRow(id))!.toJson()),
      'undoable': true,
      'card': _foodCard(
        'Added · ${assistantMealLabel(meal)}',
        product.name,
        grams,
        values,
      ),
    };
  }

  Future<NutritionDiaryEntry?> _foodRow(String id) => (db.select(
    db.nutritionDiaryEntries,
  )..where((r) => r.id.equals(id))).getSingleOrNull();

  Future<AgentJson> _changeFood(AgentJson args) async {
    final entryId = _text(args, 'entry_id');
    final row = await _foodRow(entryId);
    if (row == null || row.deletedAt != null) {
      throw AgentFailure(
        'conflict',
        'Diary entry "$entryId" was not found or has already been deleted. Re-read the day with read_day.',
      );
    }
    if (args['delete'] is! bool) {
      throw const AgentFailure(
        'invalid_arguments',
        'Field "delete" is required and must be true or false.',
      );
    }
    final hasGrams = args['grams'] != null;
    final hasMeal = args['meal'] != null;
    if (args['delete'] == false && !hasGrams && !hasMeal) {
      throw const AgentFailure(
        'invalid_arguments',
        'When delete=false, provide at least one field to update: grams or meal.',
      );
    }
    final grams = hasGrams ? _grams(args) : row.grams;
    final meal = hasMeal ? _meal(args) : MealType.fromValue(row.meal);
    return {
      'status': 'awaiting_confirmation',
      '_kind': 'food',
      '_snapshot': _canonical(row.toJson()),
      '_args': args,
      'action_label': args['delete'] == true ? 'Delete entry' : 'Save change',
      'card': {
        'title': args['delete'] == true ? 'Delete entry?' : 'Edit entry?',
        'rows': [
          {
            'label': row.nameSnapshot,
            'value':
                '${_fmt(row.grams)} g · ${assistantMealLabel(MealType.fromValue(row.meal))}',
          },
          {'label': 'Date', 'value': row.diaryDate},
          if (args['delete'] != true)
            {
              'label': 'Updated',
              'value': '${_fmt(grams)} g · ${assistantMealLabel(meal)}',
            },
        ],
      },
    };
  }

  Future<AgentJson> _undoFood() async {
    final last = await db
        .customSelect(
          "SELECT id, result_json FROM assistant_operations WHERE account_id = ? AND tool = 'add_food' AND state IN ('completed','confirmed') ORDER BY rowid DESC LIMIT 1",
          variables: [Variable(accountId)],
        )
        .getSingleOrNull();
    if (last == null) return {'status': 'nothing_to_undo'};
    final result = jsonDecode(last.read<String>('result_json')) as AgentJson;
    if (result['status'] == 'undone' || result['entry'] == null) {
      return {'status': 'nothing_to_undo'};
    }
    final e = result['entry'] as AgentJson;
    final row = await _foodRow(e['id'] as String);
    if (row == null ||
        row.deletedAt != null ||
        _canonical(row.toJson()) != result['_snapshot']) {
      throw const AgentFailure('conflict');
    }
    await nutrition.deleteEntry(row.id);
    result['status'] = 'undone';
    result['undoable'] = false;
    await (db.update(
      db.assistantOperations,
    )..where((r) => r.id.equals(last.read<String>('id')))).write(
      AssistantOperationsCompanion(resultJson: Value(jsonEncode(result))),
    );
    return {
      'status': 'completed',
      'undone_operation': last.read<String>('id'),
      'nutrition': AssistantTools._summary(
        await nutrition.loadDay(row.diaryDate),
      ),
      'card': {
        'title': 'Entry removed',
        'rows': [
          {'label': row.nameSnapshot, 'value': '${_fmt(row.grams)} g'},
        ],
      },
    };
  }

  Future<AgentJson> _previewProgram(
    AgentJson args, {
    String? referenceToday,
  }) async {
    final title = _text(args, 'title', 120);
    final effective = _date(args, 'effective_from');
    final localToday = diaryDate(clock.nowUtc().toLocal());
    var minToday = localToday;
    if (referenceToday != null && referenceToday.compareTo(localToday) < 0) {
      try {
        final refDate = parseDay(referenceToday);
        final curDate = parseDay(localToday);
        if (curDate.difference(refDate).inDays <= 1) {
          minToday = referenceToday;
        }
      } catch (_) {}
    }
    if (effective.compareTo(minToday) < 0) {
      throw AgentFailure(
        'invalid_arguments',
        'Field effective_from ($effective) is before today ($localToday). Use $localToday or later.',
      );
    }

    final library = await workouts.load();
    final rawProgramId = args['program_id'];
    String? programId;
    if (rawProgramId != null) {
      if (rawProgramId is! String) {
        throw const AgentFailure(
          'invalid_arguments',
          'Field "program_id" must be an existing program ID string, or omitted for a new program.',
        );
      }
      final trimmedId = rawProgramId.trim();
      if (trimmedId.isNotEmpty) {
        if (trimmedId.runes.length > 200) {
          throw const AgentFailure(
            'invalid_arguments',
            'Field "program_id" is too long.',
          );
        }
        programId = trimmedId;
      }
    }
    final old = programId == null
        ? null
        : library.programs.where((p) => p.id == programId).firstOrNull;
    if (programId != null && old == null) {
      throw AgentFailure(
        'conflict',
        'Program with program_id="$programId" was not found. Call read_programs for current IDs.',
      );
    }
    if (old != null && effective.compareTo(old.current.effectiveFrom) < 0) {
      throw AgentFailure(
        'invalid_arguments',
        'Field effective_from ($effective) is before the current revision date (${old.current.effectiveFrom}). Use ${old.current.effectiveFrom} or later.',
      );
    }

    final customByKey = {for (final c in library.customExercises) c.key: c};

    List<int> parseWeekdays(Object? raw, String fieldPath) {
      if (raw is! List || raw.isEmpty || raw.length > 7) {
        throw AgentFailure(
          'invalid_arguments',
          'Field "$fieldPath" must be an array of 1-7 unique integers from 1 (Mon) to 7 (Sun).',
        );
      }
      final parsed = <int>[];
      final seen = <int>{};
      for (final item in raw) {
        final d = _asInt(item);
        if (d == null || d < 1 || d > 7 || !seen.add(d)) {
          throw AgentFailure(
            'invalid_arguments',
            'Field "$fieldPath" must contain unique integers from 1 (Mon) to 7 (Sun).',
          );
        }
        parsed.add(d);
      }
      parsed.sort();
      return parsed;
    }

    List<Prescription> parseExercises(Object? rawList, String fieldPath) {
      if (rawList is! List || rawList.isEmpty || rawList.length > 30) {
        throw AgentFailure(
          'invalid_arguments',
          'Field "$fieldPath" must be an array of 1-30 exercises.',
        );
      }
      final prescriptions = <Prescription>[];
      final exerciseKeys = <String>{};
      for (var i = 0; i < rawList.length; i++) {
        final raw = rawList[i];
        if (raw is! AgentJson) {
          throw AgentFailure(
            'invalid_arguments',
            'Item $fieldPath[$i] must be an object.',
          );
        }
        final unknown = raw.keys
            .where((k) => !['exercise_key', 'sets', 'rest_seconds'].contains(k))
            .toList();
        if (unknown.isNotEmpty) {
          throw AgentFailure(
            'invalid_arguments',
            'Unexpected fields in $fieldPath[$i]: ${unknown.join(', ')}.',
          );
        }
        final key = _text(raw, 'exercise_key');
        final catalogExercise = workouts.catalog.byId(key);
        final snapshot = catalogExercise != null
            ? ExerciseSnapshot.catalog(catalogExercise)
            : customByKey[key];
        if (snapshot == null) {
          throw AgentFailure(
            'invalid_arguments',
            'Exercise "$key" was not found in the catalog. Use an exact exercise_key from search_exercises or read_programs.',
          );
        }
        if (!exerciseKeys.add(snapshot.key)) {
          throw AgentFailure(
            'invalid_arguments',
            'Exercise "${snapshot.name}" ($key) appears twice in the same workout; each exercise_key must be unique.',
          );
        }
        final rawRest = raw['rest_seconds'];
        int? restSeconds;
        if (rawRest != null) {
          restSeconds = _asInt(rawRest);
          if (restSeconds == null || restSeconds < 0 || restSeconds > 3600) {
            throw AgentFailure(
              'invalid_arguments',
              'Field rest_seconds for "${snapshot.name}" ($key) must be an integer between 0 and 3600.',
            );
          }
        }
        final sets = raw['sets'];
        if (sets is! List || sets.isEmpty || sets.length > 20) {
          throw AgentFailure(
            'invalid_arguments',
            'Field sets for "${snapshot.name}" ($key) must be an array of 1-20 sets.',
          );
        }
        final targets = <PlannedSet>[];
        for (var sIdx = 0; sIdx < sets.length; sIdx++) {
          final rawSet = sets[sIdx];
          if (rawSet is! AgentJson) {
            throw AgentFailure(
              'invalid_arguments',
              'Set sets[$sIdx] for "${snapshot.name}" ($key) must be an object.',
            );
          }
          const allowedSetKeys = [
            'reps',
            'load_mg',
            'assistance_mg',
            'duration_ms',
            'distance_mm',
          ];
          final extraSetKeys = rawSet.keys
              .where((k) => !allowedSetKeys.contains(k))
              .toList();
          if (extraSetKeys.isNotEmpty) {
            throw AgentFailure(
              'invalid_arguments',
              'Unexpected fields in set for "${snapshot.name}" ($key): ${extraSetKeys.join(', ')}.',
            );
          }
          final normalizedSet = <String, dynamic>{};
          for (final entry in rawSet.entries) {
            if (entry.value == null) {
              normalizedSet[entry.key] = null;
              continue;
            }
            final intVal = _asInt(entry.value);
            if (intVal == null) {
              throw AgentFailure(
                'invalid_arguments',
                'Field "${entry.key}" in set for "${snapshot.name}" ($key) must be an integer or null.',
              );
            }
            normalizedSet[entry.key] = intVal;
          }
          final target = PlannedSet.fromJson(normalizedSet);
          try {
            target.validate(snapshot.kind);
          } on ArgumentError {
            throw AgentFailure(
              'invalid_arguments',
              _setCompatibilityReason(snapshot, target),
            );
          }
          targets.add(target);
        }
        prescriptions.add(
          Prescription(
            id: ids.next(),
            exercise: snapshot,
            sets: targets,
            restMs: restSeconds == null ? null : restSeconds * 1000,
          ),
        );
      }
      return prescriptions;
    }

    final rawSessions = args['sessions'];
    final List<SessionTemplate> templates;
    String programTitle = title;

    if (rawSessions != null) {
      if (args['weekdays'] != null || args['exercises'] != null) {
        throw const AgentFailure(
          'invalid_arguments',
          'Provide either sessions (for multi-day programs) or weekdays + exercises (for a single list), not both.',
        );
      }
      if (rawSessions is! List ||
          rawSessions.isEmpty ||
          rawSessions.length > 7) {
        throw const AgentFailure(
          'invalid_arguments',
          'Field "sessions" must be an array of 1-7 training sessions.',
        );
      }
      final usedWeekdays = <int>{};
      final built = <SessionTemplate>[];
      final oldSessions = old?.current.sessions ?? const <SessionTemplate>[];
      final usedOldIds = <String>{};
      for (var i = 0; i < rawSessions.length; i++) {
        final rawSession = rawSessions[i];
        if (rawSession is! AgentJson) {
          throw AgentFailure(
            'invalid_arguments',
            'Item sessions[$i] must be an object.',
          );
        }
        final unknownKeys = rawSession.keys
            .where((k) => !['title', 'weekdays', 'exercises'].contains(k))
            .toList();
        if (unknownKeys.isNotEmpty) {
          throw AgentFailure(
            'invalid_arguments',
            'Unexpected fields in sessions[$i]: ${unknownKeys.join(', ')}.',
          );
        }
        final sessionTitle = rawSession['title'] == null
            ? title
            : _text(rawSession, 'title', 120);
        final sessionWeekdays = parseWeekdays(
          rawSession['weekdays'],
          'sessions[$i].weekdays',
        );
        for (final d in sessionWeekdays) {
          if (!usedWeekdays.add(d)) {
            throw AgentFailure(
              'invalid_arguments',
              'Weekday $d is assigned to multiple sessions. Use non-overlapping weekdays.',
            );
          }
        }
        final prescriptions = parseExercises(
          rawSession['exercises'],
          'sessions[$i].exercises',
        );
        final matchedOld = oldSessions
            .where(
              (s) =>
                  !usedOldIds.contains(s.id) &&
                  s.weekdays.toSet().containsAll(sessionWeekdays) &&
                  sessionWeekdays.length == s.weekdays.length,
            )
            .firstOrNull;
        final sessionId = matchedOld?.id ?? ids.next();
        if (matchedOld != null) usedOldIds.add(matchedOld.id);
        final t = SessionTemplate(
          id: sessionId,
          title: sessionTitle,
          exercises: prescriptions,
          weekdays: sessionWeekdays,
        );
        t.validate();
        built.add(t);
      }
      templates = built;
    } else {
      final weekdays = parseWeekdays(args['weekdays'], 'weekdays');
      final prescriptions = parseExercises(args['exercises'], 'exercises');
      if (old != null && old.current.sessions.length > 1) {
        final targetSet = weekdays.toSet();
        String? reusedId;
        final preserved = <SessionTemplate>[];
        for (final existing in old.current.sessions) {
          if (reusedId == null &&
              existing.weekdays.length == targetSet.length &&
              existing.weekdays.every(targetSet.contains)) {
            reusedId = existing.id;
            continue;
          }
          final remainingDays = existing.weekdays
              .where((d) => !targetSet.contains(d))
              .toList();
          if (remainingDays.isNotEmpty) {
            preserved.add(existing.copyWith(weekdays: remainingDays));
          }
        }
        final updated = SessionTemplate(
          id: reusedId ?? ids.next(),
          title: title,
          exercises: prescriptions,
          weekdays: weekdays,
        );
        updated.validate();
        templates = [...preserved, updated]
          ..sort((a, b) {
            final aDay = a.weekdays.isEmpty ? 8 : a.weekdays.first;
            final bDay = b.weekdays.isEmpty ? 8 : b.weekdays.first;
            return aDay.compareTo(bDay);
          });
        if (preserved.isNotEmpty) {
          programTitle = old.current.title;
        }
      } else {
        final template = SessionTemplate(
          id: old?.current.sessions.firstOrNull?.id ?? ids.next(),
          title: title,
          exercises: prescriptions,
          weekdays: weekdays,
        );
        template.validate();
        templates = [template];
      }
    }

    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final cardRows = <AgentJson>[
      if (templates.length == 1) ...[
        {
          'label': 'Days',
          'value': templates.single.weekdays
              .map((d) => names[d - 1])
              .join(', '),
        },
        {'label': 'Starts', 'value': effective},
        if (old != null) {'label': 'Current plan', 'value': old.current.title},
        for (final p in templates.single.exercises)
          {
            'label': p.exercise.name,
            'value': p.sets.map((s) => s.summary(p.exercise.kind)).join(' / '),
          },
      ] else ...[
        {'label': 'Starts', 'value': effective},
        if (old != null) {'label': 'Current plan', 'value': old.current.title},
        for (final t in templates) ...[
          {
            'label': t.weekdays.map((d) => names[d - 1]).join(', '),
            'value':
                '${t.title} · ${formaCount(t.exercises.length, 'exercise')}',
          },
          for (final p in t.exercises)
            {
              'label': p.exercise.name,
              'value': p.sets
                  .map((s) => s.summary(p.exercise.kind))
                  .join(' / '),
            },
        ],
      ],
    ];
    return {
      'status': 'awaiting_confirmation',
      '_kind': 'program',
      '_program_id': programId,
      '_title': programTitle,
      '_revision': old?.localRevision ?? 0,
      '_template': templates.first.toJson(),
      '_sessions': templates.map((t) => t.toJson()).toList(),
      '_effective_from': effective,
      'action_label': old == null ? 'Create program' : 'Apply changes',
      'card': {
        'title': old == null
            ? 'New program · $programTitle'
            : 'Update · $programTitle',
        'rows': cardRows,
      },
    };
  }

  /// Only presentation/application calls this method after a real button press.
  /// The model does not have a confirm/apply tool or a confirmation argument.
  Future<AgentJson> confirm(
    String operationId, {
    required bool accept,
  }) => db.transaction(() async {
    final row = await _receipt(operationId);
    if (row == null || row.accountId != accountId) {
      throw const AgentFailure('conflict');
    }
    final prepared = jsonDecode(row.resultJson) as AgentJson;
    if (row.state != 'pending') return prepared;
    if (!accept) {
      prepared['status'] = 'cancelled';
      await (db.update(
        db.assistantOperations,
      )..where((r) => r.id.equals(operationId))).write(
        AssistantOperationsCompanion(
          state: const Value('cancelled'),
          resultJson: Value(jsonEncode(prepared)),
        ),
      );
      return prepared;
    }
    AgentJson result;
    switch (prepared['_kind']) {
      case 'photo_food':
        result = await _savePhotoFood(prepared);
      case 'duplicate':
        result = await _addFood(
          prepared['_args'] as AgentJson,
          confirmedDuplicate: true,
        );
      case 'food':
        final args = prepared['_args'] as AgentJson;
        final current = await _foodRow(args['entry_id'] as String);
        if (current == null ||
            _canonical(current.toJson()) != prepared['_snapshot']) {
          throw const AgentFailure('conflict');
        }
        if (args['delete'] == true) {
          await nutrition.deleteEntry(current.id);
        } else {
          await nutrition.updateEntry(
            current.id,
            newGrams: args['grams'] != null ? _grams(args) : current.grams,
            newMeal: args['meal'] != null ? _meal(args) : null,
          );
        }
        result = {
          'status': 'confirmed',
          'nutrition': AssistantTools._summary(
            await nutrition.loadDay(current.diaryDate),
          ),
          'card': {
            'title': args['delete'] == true ? 'Entry deleted' : 'Entry updated',
            'rows': [
              {'label': current.nameSnapshot, 'value': current.diaryDate},
            ],
          },
        };
      case 'program':
        final rawPreparedSessions = prepared['_sessions'] as List?;
        final sessions = rawPreparedSessions != null
            ? rawPreparedSessions
                  .map((s) => SessionTemplate.fromJson(s as AgentJson))
                  .toList()
            : [SessionTemplate.fromJson(prepared['_template'] as AgentJson)];
        final programTitle =
            prepared['_title'] as String? ?? sessions.first.title;
        final library = await workouts.load();
        final programId = prepared['_program_id'] as String?;
        final old = library.programs
            .where((p) => p.id == programId)
            .firstOrNull;
        if (programId != null && old == null) {
          throw const AgentFailure(
            'conflict',
            'The program was deleted before confirmation.',
          );
        }
        final saved = await workouts.saveProgram(
          id: programId,
          expectedRevision: prepared['_revision'] as int,
          standalone: sessions.length == 1 ? (old?.standalone ?? true) : false,
          title: programTitle,
          sessions: sessions,
          effectiveFrom: prepared['_effective_from'] as String,
        );
        if (library.selectedProgramId == null) {
          await workouts.selectProgram(saved.id);
        }
        final totalExercises = sessions.fold<int>(
          0,
          (sum, s) => sum + s.exercises.length,
        );
        result = {
          'status': 'confirmed',
          'program_id': saved.id,
          'revision': saved.localRevision,
          'card': {
            'title': 'Program saved',
            'rows': [
              {
                'label': programTitle,
                'value': sessions.length == 1
                    ? formaCount(totalExercises, 'exercise')
                    : '${sessions.length} days · ${formaCount(totalExercises, 'exercise')}',
              },
            ],
          },
        };
      default:
        throw const AgentFailure('invalid_arguments');
    }
    result['status'] = 'confirmed';
    await (db.update(
      db.assistantOperations,
    )..where((r) => r.id.equals(operationId))).write(
      AssistantOperationsCompanion(
        state: const Value('confirmed'),
        resultJson: Value(jsonEncode(result)),
      ),
    );
    return result;
  });
}

String assistantMealLabel(MealType meal) => switch (meal) {
  MealType.breakfast => 'Breakfast',
  MealType.lunch => 'Lunch',
  MealType.dinner => 'Dinner',
  MealType.snack => 'Snack',
};

String _setCompatibilityReason(ExerciseSnapshot exercise, PlannedSet target) {
  if (target.reps == 0) {
    return 'In "${exercise.name}" (${exercise.key}), reps cannot be 0 (use > 0 or null).';
  }
  if (target.durationMs == 0) {
    return 'In "${exercise.name}" (${exercise.key}), duration_ms cannot be 0 (use ms > 0 or null).';
  }
  if (target.distanceMm == 0) {
    return 'In "${exercise.name}" (${exercise.key}), distance_mm cannot be 0 (use mm > 0 or null).';
  }
  for (final v in [
    target.reps,
    target.loadMg,
    target.assistanceMg,
    target.durationMs,
    target.distanceMm,
  ]) {
    if (v != null && (v < 0 || v > 9007199254740991)) {
      return 'In "${exercise.name}" (${exercise.key}), set values must be non-negative integers.';
    }
  }
  return switch (exercise.kind) {
    ResultKind.reps =>
      'Exercise "${exercise.name}" (${exercise.key}) has result_kind=reps: set only reps (>0 or null); leave load_mg, assistance_mg, duration_ms, and distance_mm null or omitted.',
    ResultKind.loadReps =>
      'Exercise "${exercise.name}" (${exercise.key}) has result_kind=loadReps: set only reps and/or load_mg (in mg, 1 kg = 1,000,000), without assistance_mg, duration_ms, or distance_mm.',
    ResultKind.assistedReps =>
      'Exercise "${exercise.name}" (${exercise.key}) has result_kind=assistedReps: set only reps and/or assistance_mg, without load_mg, duration_ms, or distance_mm.',
    ResultKind.duration =>
      'Exercise "${exercise.name}" (${exercise.key}) has result_kind=duration: set only duration_ms (>0 in ms, e.g. 30000), without reps, load_mg, assistance_mg, or distance_mm.',
    ResultKind.durationDistance =>
      'Exercise "${exercise.name}" (${exercise.key}) has result_kind=durationDistance: set only duration_ms and/or distance_mm, without reps, load_mg, or assistance_mg.',
  };
}

AgentJson _foodCard(
  String title,
  String name,
  double grams,
  AgentJson values,
) => {
  'title': title,
  'rows': [
    {'label': name, 'value': '${_fmt(grams)} g'},
    for (final entry in {
      'kcal': 'Calories',
      'protein_g': 'Protein',
      'fat_g': 'Fat',
      'carbs_g': 'Carbs',
    }.entries)
      {
        'label': entry.value,
        'value': values[entry.key] == null
            ? 'Unknown'
            : '${_fmt(values[entry.key] as num, 1)} ${entry.key == 'kcal' ? 'kcal' : 'g'}',
      },
  ],
};
