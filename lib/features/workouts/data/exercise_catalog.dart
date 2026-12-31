import 'dart:convert';

import '../domain/workout_plan.dart';

/// Immutable asset snapshot; replacing it never edits workout history.
class ExerciseCatalog {
  ExerciseCatalog._(List<Exercise> rows)
    : exercises = List.unmodifiable(
        rows..sort((a, b) => _normalize(a.name).compareTo(_normalize(b.name))),
      ) {
    _index = [
      for (final exercise in exercises)
        _IndexedExercise(
          name: _terms(exercise.name),
          primaryMuscle: exercise.muscles.isEmpty
              ? const []
              : _terms(
                  '${exercise.muscles.first} ${_muscleAliases[exercise.muscles.first] ?? ''}',
                ),
          equipment: _terms(
            '${exercise.equipment} ${_equipmentAliases[exercise.equipment] ?? ''} ${_exerciseExtraAliases[exercise.sourceId] ?? ''}',
          ),
          secondary: _terms(
            [
              exercise.searchAlias,
              for (final muscle in exercise.muscles.skip(1)) muscle,
              for (final muscle in exercise.muscles.skip(1))
                _muscleAliases[muscle] ?? '',
            ].join(' '),
          ),
        ),
    ];
  }
  final List<Exercise> exercises;
  late final List<_IndexedExercise> _index;

  List<String> get muscleOptions =>
      {for (final e in exercises) ...e.muscles}.toList()..sort();
  List<String> get equipmentOptions =>
      {for (final e in exercises) e.equipment}.toList()..sort();

  factory ExerciseCatalog.decode(String text) {
    final root = jsonDecode(text) as Map<String, dynamic>;
    if (root['schema_version'] != 1) {
      throw const FormatException('Unsupported exercise catalog');
    }
    const kinds = {
      'load_reps': ResultKind.loadReps,
      'reps': ResultKind.reps,
      'duration': ResultKind.duration,
      'duration_distance': ResultKind.durationDistance,
      'assisted_reps': ResultKind.assistedReps,
    };
    final seen = <String>{};
    final exercises = <Exercise>[];
    final rows = root['exercises'] as List<dynamic>;
    if (rows.isEmpty || rows.length > 2000) {
      throw const FormatException('Invalid catalog size');
    }
    for (final row in rows) {
      String field(String key) {
        final value = row[key];
        if (value is! String || value.trim().isEmpty || value.length > 10000) {
          throw const FormatException('Missing exercise field');
        }
        return value;
      }

      String asset(String key) {
        final value = field(key);
        if (!RegExp(r'^assets/exercises/[a-z0-9-]+\.(png|webp)$')
            .hasMatch(value)) {
          throw const FormatException('Invalid exercise media');
        }
        return value;
      }

      if (!RegExp(r'^exercise-[a-z0-9-]{1,100}$')
          .hasMatch(field('source_id'))) {
        throw const FormatException('Invalid source identity');
      }
      final kind = kinds[field('result_kind')];
      if (kind == null ||
          field('source_namespace') != 'workout-guide' ||
          field('language') != 'en') {
        throw const FormatException('Unsupported exercise source or kind');
      }
      final muscles = (row['muscles'] as List<dynamic>).cast<String>();
      if (muscles.isEmpty || muscles.any((x) => x.trim().isEmpty)) {
        throw const FormatException('Missing muscles');
      }
      final exercise = Exercise(
        sourceNamespace: field('source_namespace'),
        sourceId: field('source_id'),
        name: field('name'),
        resultKind: kind,
        muscles: muscles,
        equipment: field('equipment'),
        image: asset('image'),
        animation: asset('animation'),
        technique: field('technique'),
        commonErrors: field('common_errors'),
        searchAlias: field('search_alias'),
      );
      if (!seen.add(exercise.key)) {
        throw const FormatException('Duplicate exercise');
      }
      exercises.add(exercise);
    }
    return ExerciseCatalog._(exercises);
  }

  List<Exercise> search(String query, {String? muscle, String? equipment}) {
    final terms = _terms(query);
    if (terms.isEmpty) {
      return [
        for (var i = 0; i < exercises.length; i++)
          if ((muscle == null || exercises[i].muscles.contains(muscle)) &&
              (equipment == null || exercises[i].equipment == equipment))
            exercises[i],
      ];
    }
    final scored = <(int index, int score)>[];
    for (var i = 0; i < exercises.length; i++) {
      if ((muscle != null && !exercises[i].muscles.contains(muscle)) ||
          (equipment != null && exercises[i].equipment != equipment)) {
        continue;
      }
      final idx = _index[i];
      var totalScore = 0;
      var matchedAll = true;
      for (final term in terms) {
        final s = idx.matchScore(term);
        if (s == 0) {
          matchedAll = false;
          break;
        }
        totalScore += s;
      }
      if (matchedAll) {
        // Slightly prefer shorter, simpler canonical names on ties.
        scored.add((i, totalScore));
      }
    }
    scored.sort((a, b) {
      final diff = b.$2.compareTo(a.$2);
      if (diff != 0) return diff;
      return a.$1.compareTo(b.$1);
    });
    return [for (final item in scored) exercises[item.$1]];
  }

  Exercise? byId(String id) {
    for (final exercise in exercises) {
      if (exercise.key == id) return exercise;
    }
    return null;
  }
}

class _IndexedExercise {
  const _IndexedExercise({
    required this.name,
    required this.primaryMuscle,
    required this.equipment,
    required this.secondary,
  });

  final List<String> name;
  final List<String> primaryMuscle;
  final List<String> equipment;
  final List<String> secondary;

  int matchScore(String term) {
    var best = 0;
    for (final w in name) {
      if (w == term) {
        if (best < 100) best = 100;
      } else if (w.startsWith(term)) {
        if (best < 75) best = 75;
      }
    }
    for (final w in primaryMuscle) {
      if (w == term) {
        if (best < 50) best = 50;
      } else if (w.startsWith(term)) {
        if (best < 40) best = 40;
      }
    }
    for (final w in equipment) {
      if (w == term) {
        if (best < 35) best = 35;
      } else if (w.startsWith(term)) {
        if (best < 25) best = 25;
      }
    }
    for (final w in secondary) {
      if (w == term) {
        if (best < 15) best = 15;
      } else if (w.startsWith(term)) {
        if (best < 10) best = 10;
      }
    }
    return best;
  }
}

// Small catalog-specific normalization for English exercise queries.
String normalizeExerciseText(String text) => text.toLowerCase();
String _normalize(String text) => normalizeExerciseText(text);
final _word = RegExp(r'[a-z0-9]+');
const _stopWords = {
  'a',
  'an',
  'the',
  'of',
  'with',
  'without',
  'on',
  'in',
  'to',
  'for',
  'and',
  'or',
  'at',
  'by',
  'from',
};

const _querySynonyms = {
  'squats': 'squat',
  'lunges': 'lunge',
  'planks': 'plank',
  'dips': 'dip',
  'curls': 'curl',
  'rows': 'row',
  'raises': 'raise',
  'presses': 'press',
  'extensions': 'extension',
  'flyes': 'fly',
  'flies': 'fly',
  'bicep': 'biceps',
  'tricep': 'triceps',
  'calves': 'calf',
  'quadricep': 'quads',
  'quadriceps': 'quads',
  'quad': 'quads',
  'ham': 'hamstrings',
  'hams': 'hamstrings',
  'hamstring': 'hamstrings',
  'glute': 'glutes',
  'lat': 'lats',
  'delt': 'shoulders',
  'delts': 'shoulders',
  'deltoid': 'shoulders',
  'deltoids': 'shoulders',
  'pec': 'chest',
  'pecs': 'chest',
  'pectoral': 'chest',
  'pectorals': 'chest',
  'ab': 'abs',
  'abdominal': 'abs',
  'abdominals': 'abs',
  'trap': 'traps',
  'trapezius': 'traps',
  'pullupbar': 'pullup bar',
};

String _expandCompounds(String text) => text
    .replaceAll(RegExp(r'\bpush[- ]?ups?\b'), 'push up')
    .replaceAll(RegExp(r'\bpull[- ]?ups?\b'), 'pull up')
    .replaceAll(RegExp(r'\bchin[- ]?ups?\b'), 'chin up')
    .replaceAll(RegExp(r'\bsit[- ]?ups?\b'), 'sit up')
    .replaceAll(RegExp(r'\bstep[- ]?ups?\b'), 'step up')
    .replaceAll(RegExp(r'\bpull[- ]?downs?\b'), 'pull down')
    .replaceAll(RegExp(r'\bpush[- ]?downs?\b'), 'push down')
    .replaceAll(RegExp(r'\broll[- ]?outs?\b'), 'roll out')
    .replaceAll(RegExp(r'\bskull[- ]?crushers?\b'), 'skull crusher')
    .replaceAll(RegExp(r'\bface[- ]?pulls?\b'), 'face pull')
    .replaceAll(RegExp(r'\bdead[- ]?lifts?\b'), 'deadlift')
    .replaceAll(RegExp(r'\bbody[- ]?weight\b'), 'bodyweight')
    .replaceAll(RegExp(r'\bhand[- ]?stands?\b'), 'handstand')
    .replaceAll(RegExp(r'\bdb\b'), 'dumbbell')
    .replaceAll(RegExp(r'\bbb\b'), 'barbell')
    .replaceAll(RegExp(r'\bkb\b'), 'kettlebell')
    .replaceAll(RegExp(r'\bbw\b'), 'bodyweight')
    .replaceAll(RegExp(r'\brdl\b'), 'romanian deadlift')
    .replaceAll(RegExp(r'\bohp\b'), 'overhead press')
    .replaceAll(RegExp(r'\bbp\b'), 'bench press')
    .replaceAll(RegExp(r'\bdl\b'), 'deadlift');

List<String> _terms(String text) => _word
    .allMatches(_expandCompounds(_normalize(text)))
    .map((match) => match.group(0)!)
    .where((word) => !_stopWords.contains(word))
    .map((word) => _querySynonyms[word] ?? word)
    .map(_stem)
    .toList(growable: false);

String _stem(String word) {
  if (word.length > 4 &&
      word.endsWith('s') &&
      !word.endsWith('ss') &&
      word != 'biceps' &&
      word != 'triceps' &&
      word != 'glutes' &&
      word != 'quads' &&
      word != 'hamstrings' &&
      word != 'traps' &&
      word != 'calves') {
    return word.substring(0, word.length - 1);
  }
  return word;
}

const _muscleAliases = {
  'Chest': 'pec pecs pectoral pectorals',
  'Glutes': 'glute butt hip',
  'Quads': 'quad quadriceps legs front thigh',
  'Hamstrings': 'ham hams legs posterior thigh',
  'Adductors': 'legs inner thigh groin',
  'Calves': 'calf calves legs lower leg',
  'Shoulders': 'delt delts deltoid deltoids',
  'Rear Delts': 'shoulders delt delts posterior deltoid',
  'Core': 'abs ab abdominal abdominals stomach',
  'Lower Back': 'back lumbar erectors',
  'Upper Back': 'back traps trapezius rhomboids',
  'Lats': 'lat latissimus back',
  'Legs': 'quads hamstrings glutes calves',
  'Biceps': 'bicep arms',
  'Triceps': 'tricep arms',
  'Forearms': 'grip wrists arms',
  'Posterior Chain': 'hamstrings glutes lower back',
};

const _equipmentAliases = {
  'Bodyweight': 'bw home no equipment calisthenics',
  'Pull-up Bar': 'bar horizontal bar chinup bar pullup bar',
  'Resistance Band': 'band elastic band tube loop',
  'Cable': 'pulley crossover stack machine',
  'Cardio': 'treadmill bike cycling elliptical rower',
  'Dumbbell': 'db dumbbells',
  'Barbell': 'bb',
  'Kettlebell': 'kb',
  'Stability Ball': 'swiss ball exercise ball gym ball',
};

const _exerciseExtraAliases = {
  'exercise-pull-up': 'bar pull up bar',
  'exercise-chin-up': 'bar pull up bar',
  'exercise-neutral-grip-pull-up': 'bar pull up bar',
  'exercise-assisted-pull-up': 'assisted machine gravitron',
  'exercise-assisted-chin-up': 'assisted machine gravitron',
  'exercise-hanging-leg-raise': 'bar pull up bar',
  'exercise-hanging-knee-raise': 'bar pull up bar',
  'exercise-weighted-pull-up': 'bar pull up bar',
  'exercise-weighted-chin-up': 'bar pull up bar',
  'exercise-dead-hang': 'bar pull up bar',
  'exercise-active-hang': 'bar pull up bar',
  'exercise-wall-sit': 'wall',
  'exercise-wall-calf-stretch': 'wall',
  'exercise-wall-push-up': 'wall',
  'exercise-wall-walk': 'wall',
  'exercise-wall-handstand-push-up': 'wall',
};
