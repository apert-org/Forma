import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart' hide WorkoutProgram;
import '../../../core/formatters.dart';
import '../../../core/identity/id_generator.dart';
import '../../../core/time/clock.dart';
import '../../nutrition/data/food_store.dart';
import '../../nutrition/data/nutrition_diary_store.dart';
import '../../nutrition/domain/food_library.dart';
import '../../nutrition/domain/food_photo_estimate.dart';
import '../../nutrition/domain/food_product.dart';
import '../../nutrition/domain/food_search.dart';
import '../../nutrition/domain/nutrition_diary.dart';
import '../../workouts/data/workout_store.dart';
import '../../workouts/domain/exercise.dart';
import '../../workouts/domain/workout_plan.dart';
import '../domain/assistant.dart';

part 'assistant_actions.dart';
part 'assistant_photo_actions.dart';

/// All local tool execution runs under the same SQLite snapshot and active
/// profile check. This class owns only assistant_operations; domain stores own
/// diary writes.
class AssistantTools {
  AssistantTools({
    required this.db,
    required this.clock,
    required this.ids,
    required this.accountId,
    required this.ensureActive,
    required this.foods,
    required this.nutrition,
    required this.workouts,
    required this.zoneId,
    int? offsetMinutes,
  }) : _fixedOffsetMinutes = offsetMinutes;

  final AppDatabase db;
  final Clock clock;
  final IdGenerator ids;
  final String accountId, zoneId;
  final int? _fixedOffsetMinutes;
  int get offsetMinutes =>
      _fixedOffsetMinutes ?? clock.nowUtc().toLocal().timeZoneOffset.inMinutes;
  final void Function() ensureActive;
  final FoodStore foods;
  final NutritionDiaryStore nutrition;
  final WorkoutStore workouts;

  Future<void> _guard() async {
    ensureActive();
    final owner = await db.select(db.localProfiles).getSingleOrNull();
    if (owner?.id != accountId) throw const AgentFailure('session_changed');
    ensureActive();
  }

  Future<AgentJson> execute(
    String operationId,
    String name,
    AgentJson args, {
    String? referenceToday,
  }) => db.transaction(() async {
    await _guard();
    _fields(name, args);
    final result = switch (name) {
      'read_day' => await _day(_date(args, 'date')),
      'read_period' => await _period(_date(args, 'start'), _date(args, 'end')),
      'search_food' => await _searchFood(_text(args, 'query', 120)),
      'search_exercises' => await _searchExercises(_text(args, 'query', 120)),
      'read_programs' => await _programs(),
      'preview_photo_food' ||
      'add_food' ||
      'change_food' ||
      'undo_food' ||
      'preview_program' => await _operate(
        operationId,
        name,
        args,
        referenceToday: referenceToday,
      ),
      _ => throw AgentFailure('invalid_arguments', 'Unknown tool "$name".'),
    };
    await _guard();
    return result;
  });

  Future<FoodLibrary> _foodLibrary() => foods.load();

  Future<List<FoodProduct>> _products() async {
    final library = await _foodLibrary();
    return library.products
        .map((p) => p.product)
        .where((p) => p.accountId == accountId)
        .toList();
  }

  Future<AgentJson> _searchFood(String query) async {
    final library = await _foodLibrary();
    final products = library.products
        .map((p) => p.product)
        .where((p) => p.accountId == accountId)
        .toList();
    return {
      'products': FoodSearch(accountId: accountId, products: products)
          .search(
            query,
            favoriteIds: library.favorites,
            recentIds: library.recent,
          )
          .take(10)
          .map(
            (p) => {
              'id': p.id,
              'name': p.name,
              'brand': p.brand,
              'per_100g': _nutrients(p.nutrientsPer100g),
              'nutrients_estimated': p.nutrientsEstimated,
              'portions': p.portions
                  .map((p) => {'name': p.name, 'grams': p.massMg / 1000})
                  .toList(),
            },
          )
          .toList(),
    };
  }

  Future<AgentJson> _searchExercises(String query) async {
    final library = await workouts.load();
    final normalized = query.toLowerCase().trim();
    final terms = normalized
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final customMatches = library.customExercises
        .where((e) {
          final hay = '${e.name} ${e.equipment} ${e.muscles.join(' ')}'
              .toLowerCase();
          return terms.every(hay.contains);
        })
        .map(
          (e) => {
            'exercise_key': e.key,
            'name': e.name,
            'result_kind': e.kind.name,
            'muscles': e.muscles,
            'equipment': e.equipment,
            'custom': true,
          },
        );
    final catalogMatches = workouts.catalog
        .search(query)
        .map(
          (e) => {
            'exercise_key': e.key,
            'name': e.name,
            'result_kind': e.resultKind.name,
            'muscles': e.muscles,
            'equipment': e.equipment,
          },
        );
    return {
      'exercises': [...customMatches, ...catalogMatches].take(20).toList(),
    };
  }

  Future<AgentJson> _programs() async {
    final library = await workouts.load();
    return {
      'programs': library.programs
          .take(30)
          .map(
            (p) => {
              'id': p.id,
              'revision': p.localRevision,
              'current': p.current.toJson(),
            },
          )
          .toList(),
    };
  }

  Future<AgentJson> _day(String date) async {
    final summary = await nutrition.loadDay(date);
    final library = await workouts.load();
    final setup = await db.select(db.workoutSetup).getSingleOrNull();
    final profile = setup == null
        ? <String, dynamic>{}
        : jsonDecode(setup.payload) as AgentJson;
    final weightRows = await db
        .customSelect(
          r"SELECT payload FROM progress_entries WHERE deleted_at IS NULL AND json_extract(payload, '$.kind') = 'weight' AND json_extract(payload, '$.diary_date') <= ? ORDER BY json_extract(payload, '$.diary_date') DESC, created_at DESC LIMIT 1",
          variables: [Variable(date)],
        )
        .get();
    final weight = weightRows.isEmpty
        ? null
        : jsonDecode(weightRows.first.read<String>('payload')) as AgentJson;
    final occurrence = library.onDay(date);
    return {
      'date': date,
      'profile': {
        for (final key in ['goal', 'experience', 'activity'])
          if (profile[key] != null) key: profile[key],
      },
      'nutrition': _summary(summary),
      'entries': summary.entries.take(100).map(_entry).toList(),
      'entries_truncated': summary.entries.length > 100,
      'water_ml': summary.waterMl,
      'latest_weight': weight == null
          ? null
          : {
              'date': weight['diary_date'],
              'kg': (weight['value'] as num?)?.toDouble() == null
                  ? null
                  : (weight['value'] as num) / 1000000,
            },
      'planned_workouts': occurrence
          .where((o) => o.status != 'skipped')
          .map((o) => o.template.toJson())
          .toList(),
      'active_workout': library.active?.day == date
          ? library.active?.template.toJson()
          : null,
      'completed_workouts': library.history
          .where((s) => s.day == date && s.status != 'abandoned')
          .map(
            (s) => {
              'name': s.template.title,
              'status': s.status,
              'active_minutes': s.activeDurationMs / 60000,
            },
          )
          .toList(),
    };
  }

  Future<AgentJson> _period(String start, String end) async {
    final first = parseDay(start), last = parseDay(end);
    final firstUtc = DateTime.utc(first.year, first.month, first.day);
    final lastUtc = DateTime.utc(last.year, last.month, last.day);
    final count = lastUtc.difference(firstUtc).inDays + 1;
    if (count < 1 || count > 31) {
      throw AgentFailure(
        'invalid_arguments',
        'read_period must span between 1 and 31 days (got $start..$end).',
      );
    }
    final days = <DayNutritionSummary>[];
    for (var i = 0; i < count; i++) {
      days.add(
        await nutrition.loadDay(
          diaryDate(DateTime.utc(first.year, first.month, first.day + i)),
        ),
      );
    }
    final library = await workouts.load();
    final sessions = library.history
        .where(
          (s) =>
              s.day.compareTo(start) >= 0 &&
              s.day.compareTo(end) <= 0 &&
              (s.status == 'completed' || s.status == 'partial'),
        )
        .toList();
    final sessionIds = sessions.map((s) => s.id).toSet();
    final completed = sessions.where((s) => s.status == 'completed').length;
    final partial = sessions.where((s) => s.status == 'partial').length;
    final sets = library.historySets
        .where((s) => sessionIds.contains(s.sessionId))
        .toList();
    final tonnage = workoutTonnage(sets);
    final unknownLoadSets = sets.where((s) => s.incompleteLoad).length;
    final weights = await db
        .customSelect(
          r"SELECT payload FROM progress_entries WHERE deleted_at IS NULL AND json_extract(payload, '$.kind') = 'weight' AND json_extract(payload, '$.diary_date') BETWEEN ? AND ? ORDER BY json_extract(payload, '$.diary_date'), created_at, id",
          variables: [Variable(start), Variable(end)],
        )
        .get();
    final weightValues = weights
        .map((r) => jsonDecode(r.read<String>('payload')) as AgentJson)
        .map((j) => (j['value'] as num?)?.toDouble())
        .whereType<double>()
        .toList();
    double? average(double? Function(DiaryFoodEntry) value) {
      final recorded = days
          .where(
            (d) =>
                d.entries.isNotEmpty &&
                d.entries.every((e) => value(e) != null),
          )
          .toList();
      if (recorded.isEmpty) return null;
      return recorded.fold(
            0.0,
            (sum, d) => sum + d.entries.fold(0.0, (sum, e) => sum + value(e)!),
          ) /
          recorded.length;
    }

    final recordedDays = days.where((d) => d.entries.isNotEmpty).length;
    final kcal = average((e) => e.energyKcal);
    final protein = average((e) => e.proteinG);
    final weightDelta = weightValues.length < 2
        ? null
        : (weightValues.last - weightValues.first) / 1000000;
    final planned = days.fold(
      0,
      (sum, d) =>
          sum +
          library.onDay(d.date).where((o) => o.status != 'skipped').length,
    );
    return {
      'period': {'start': start, 'end': end, 'days': count},
      'nutrition_days_recorded': recordedDays,
      'nutrition': {
        'average_kcal_on_recorded_complete_days': kcal,
        'average_protein_g_on_recorded_complete_days': protein,
        'average_fat_g_on_recorded_complete_days': average((e) => e.fatG),
        'average_carbs_g_on_recorded_complete_days': average((e) => e.carbsG),
        'days': days.map((d) => {'date': d.date, ..._summary(d)}).toList(),
      },
      'workouts': {
        'completed': completed,
        'partial': partial,
        'planned_from_current_selection': planned,
        'sets': sets.length,
        'external_tonnage_kg': tonnage == null ? null : tonnage / 1000000,
        'unknown_load_sets': unknownLoadSets,
        'active_minutes':
            sessions.fold(0, (sum, s) => sum + s.activeDurationMs) / 60000,
      },
      'weight': {
        'recorded': weightValues.length,
        'latest_kg': weightValues.isEmpty ? null : weightValues.last / 1000000,
        'change_between_first_and_last_kg': weightDelta,
      },
      'card': {
        'title': 'Period in numbers',
        'rows': [
          {
            'label': 'Workouts',
            'value': '$completed completed · $partial partial',
          },
          {'label': 'On current plan', 'value': '$planned'},
          {
            'label': 'Volume',
            'value': tonnage == null
                ? 'No data'
                : '${_fmt(tonnage / 1000000)} kg${unknownLoadSets > 0 ? ' · incomplete' : ''}',
          },
          {
            'label': 'Nutrition',
            'value': '$recordedDays of $count days logged',
          },
          {
            'label': 'Average calories',
            'value': kcal == null ? 'No data' : '${_fmt(kcal)} kcal',
          },
          {
            'label': 'Average protein',
            'value': protein == null ? 'No data' : '${_fmt(protein)} g',
          },
          {
            'label': 'Weight change',
            'value': weightDelta == null
                ? 'No data'
                : '${_fmt(weightDelta, 1)} kg',
          },
        ],
      },
      'coverage_note': 'Averages include only logged days where the respective nutrient is known; total intake for missing days is unknown. Weight change is between the first and last entry in the period, not a trend. Volume includes known external load only.',
    };
  }

  static AgentJson _nutrients(FoodNutrients n) => {
    'kcal': n.energyMkcal == null ? null : n.energyMkcal! / 1000,
    'protein_g': n.proteinMg == null ? null : n.proteinMg! / 1000,
    'fat_g': n.fatMg == null ? null : n.fatMg! / 1000,
    'carbs_g': n.carbsMg == null ? null : n.carbsMg! / 1000,
  };

  static AgentJson _entry(DiaryFoodEntry e) => {
    'id': e.id,
    'date': e.diaryDate,
    'meal': e.meal.value,
    'name': e.name,
    'grams': e.grams,
    'product_id': e.productId,
    'kcal': e.energyKcal,
    'protein_g': e.proteinG,
    'fat_g': e.fatG,
    'carbs_g': e.carbsG,
    'updated_at': e.updatedAt,
    'revision': e.localRevision,
  };

  static AgentJson _summary(DayNutritionSummary d) {
    double? sum(double? Function(DiaryFoodEntry) value) =>
        d.entries.any((e) => value(e) == null)
        ? null
        : d.entries.fold<double>(0.0, (s, e) => s + value(e)!);
    final kcal = sum((e) => e.energyKcal),
        protein = sum((e) => e.proteinG),
        fat = sum((e) => e.fatG),
        carbs = sum((e) => e.carbsG);
    double? remain(double? target, double? actual) =>
        target == null || actual == null
        ? null
        : (target - actual).clamp(0, double.infinity);
    return {
      'has_food_records': d.entries.isNotEmpty,
      'recorded': {
        'kcal': kcal,
        'protein_g': protein,
        'fat_g': fat,
        'carbs_g': carbs,
      },
      'target': d.target == null
          ? null
          : {
              'kcal': d.target!.energyKcal,
              'protein_g': d.target!.proteinG,
              'fat_g': d.target!.fatG,
              'carbs_g': d.target!.carbsG,
              'source': d.target!.source,
            },
      'remaining': {
        'kcal': remain(d.target?.energyKcal, kcal),
        'protein_g': remain(d.target?.proteinG, protein),
        'fat_g': remain(d.target?.fatG, fat),
        'carbs_g': remain(d.target?.carbsG, carbs),
      },
    };
  }
}

String _fmt(num value, [int places = 0]) =>
    formaNumber(value, decimals: places, trimFraction: false);

String _text(AgentJson a, String key, [int limit = 200]) {
  final v = a[key];
  if (v is! String) {
    throw AgentFailure('invalid_arguments', 'Field "$key" must be a string.');
  }
  final trimmed = v.trim();
  if (trimmed.isEmpty) {
    throw AgentFailure('invalid_arguments', 'Field "$key" cannot be empty.');
  }
  if (trimmed.runes.length > limit) {
    throw AgentFailure(
      'invalid_arguments',
      'Field "$key" is too long (maximum $limit characters).',
    );
  }
  return trimmed;
}

int? _asInt(Object? v) {
  if (v is int) return v;
  if (v is double && v.isFinite && v == v.truncateToDouble()) {
    return v.toInt();
  }
  return null;
}

String _date(AgentJson a, String key) {
  final v = _text(a, key, 10);
  try {
    parseDay(v);
  } catch (_) {
    throw AgentFailure(
      'invalid_arguments',
      'Field "$key" must be a valid date in YYYY-MM-DD format (got "$v").',
    );
  }
  return v;
}

double _grams(AgentJson a) {
  final v = a['grams'];
  if (v is! num || !v.isFinite || v <= 0 || v > 5000) {
    throw const AgentFailure(
      'invalid_arguments',
      'Field "grams" must be a number greater than 0 and at most 5000.',
    );
  }
  final rounded = (v * 1000).round() / 1000;
  if (rounded <= 0 || rounded > 5000) {
    throw const AgentFailure(
      'invalid_arguments',
      'Field "grams" must be a number greater than 0 and at most 5000.',
    );
  }
  return rounded;
}

MealType _meal(AgentJson a) {
  final v = a['meal'];
  return MealType.values.firstWhere(
    (m) => m.value == v,
    orElse: () => throw AgentFailure(
      'invalid_arguments',
      'Field "meal" must be one of: breakfast, lunch, dinner, snack (got "$v").',
    ),
  );
}

void _fields(String tool, AgentJson a) {
  const allowed = {
    'read_day': ['date'],
    'read_period': ['start', 'end'],
    'search_food': ['query'],
    'search_exercises': ['query'],
    'read_programs': <String>[],
    'preview_photo_food': ['date', 'meal', 'items', 'source'],
    'add_food': ['product_id', 'grams', 'date', 'meal'],
    'change_food': ['entry_id', 'grams', 'meal', 'delete'],
    'undo_food': <String>[],
    'preview_program': [
      'program_id',
      'title',
      'effective_from',
      'weekdays',
      'exercises',
      'sessions',
    ],
  };
  if (!allowed.containsKey(tool)) {
    throw AgentFailure('invalid_arguments', 'Unknown tool "$tool".');
  }
  final unknown = a.keys.where((k) => !allowed[tool]!.contains(k)).toList();
  if (unknown.isNotEmpty) {
    throw AgentFailure(
      'invalid_arguments',
      'Unexpected fields in $tool: ${unknown.join(', ')}. Allowed: ${allowed[tool]!.join(', ')}.',
    );
  }
}

String _canonical(Object? value) {
  Object? sorted(Object? v) {
    if (v is Map) {
      final keys = v.keys.cast<String>().toList()..sort();
      return {for (final k in keys) k: sorted(v[k])};
    }
    if (v is List) return v.map(sorted).toList();
    return v;
  }

  return jsonEncode(sorted(value));
}
