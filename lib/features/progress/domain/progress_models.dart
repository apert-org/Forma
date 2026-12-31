import '../../../core/formatters.dart';
import '../../workouts/domain/workout_plan.dart';
import 'progress_entry.dart';

class WeightPoint {
  const WeightPoint({
    required this.id,
    required this.day,
    required this.kg,
    required this.mg,
    this.note,
    this.revision = 0,
  });

  final String id;
  final String day;
  final double kg;
  final int mg;
  final String? note;
  final int revision;
}

class WeightSummary {
  const WeightSummary({
    this.latestKg,
    this.previousKg,
    this.previousDay,
    this.deltaKg,
    this.deltaText,
    this.points = const [],
    this.historyDesc = const [],
  });

  final double? latestKg;
  final double? previousKg;
  final String? previousDay;
  final double? deltaKg;
  final String? deltaText;
  final List<WeightPoint> points;
  final List<WeightPoint> historyDesc;

  bool get isEmpty => latestKg == null;
}

class BodyMeasurement {
  const BodyMeasurement({
    required this.id,
    required this.kind,
    required this.title,
    required this.currentCm,
    required this.day,
    this.previousCm,
    this.deltaCm,
    this.deltaText,
    this.revision = 0,
  });

  final String id;
  final ProgressKind kind;
  final String title;
  final double currentCm;
  final String day;
  final double? previousCm;
  final double? deltaCm;
  final String? deltaText;
  final int revision;
}

class MonthlyVolumeSummary {
  const MonthlyVolumeSummary({
    required this.tonnageKg,
    required this.workoutCount,
    required this.monthName,
  });

  final double tonnageKg;
  final int workoutCount;
  final String monthName;
}

class MonthlyNutritionSummary {
  const MonthlyNutritionSummary({
    required this.totalEnergyKcal,
    required this.daysCount,
    required this.averageDailyKcal,
    required this.monthName,
    this.isComplete = true,
  });

  final double totalEnergyKcal;
  final int daysCount;
  final double averageDailyKcal;
  final String monthName;
  final bool isComplete;
}

class MonthlyMetricPoint {
  const MonthlyMetricPoint({required this.month, required this.value});
  final DateTime month;
  final double? value;
  String get label => '${formaMonths[month.month]} ${month.year}';
}

class MonthlyStreak {
  const MonthlyStreak({
    required this.year,
    required this.month,
    required this.monthName,
    required this.totalDays,
    required this.trainedDays,
    required this.totalWorkouts,
  });

  final int year;
  final int month;
  final String monthName;
  final int totalDays;
  final Set<int> trainedDays;
  final int totalWorkouts;
}

class PersonalRecord {
  const PersonalRecord({
    required this.exerciseKey,
    required this.exerciseName,
    required this.exercise,
    required this.day,
    required this.formattedDate,
    required this.metric,
    required this.score,
    this.deltaText,
    this.isMain = false,
  });

  final String exerciseKey;
  final String exerciseName;
  final ExerciseSnapshot exercise;
  final String day;
  final String formattedDate;
  final String metric;
  final double score;
  final String? deltaText;
  final bool isMain;
}

enum MuscleZoneId {
  shoulders('Shoulders', true, true),
  chest('Chest', true, false),
  arms('Arms', true, true),
  abs('Abs', true, false),
  quads('Quads', true, false),
  calves('Calves', true, true),
  back('Back', false, true),
  trapezius('Trapezius', true, true),
  glutes('Glutes', false, true),
  hamstrings('Hamstrings', false, true);

  const MuscleZoneId(this.label, this.isFront, this.isBack);
  final String label;
  final bool isFront;
  final bool isBack;
}

class MuscleLoadInfo {
  const MuscleLoadInfo({
    required this.zone,
    required this.setHits,
    this.exercises = const [],
  });
  final MuscleZoneId zone;
  final int setHits;
  final List<({String name, int sets})> exercises;
}

enum RecordAxis {
  chest('Chest', {MuscleZoneId.chest}),
  shoulders('Shoulders', {MuscleZoneId.shoulders}),
  arms('Arms', {MuscleZoneId.arms}),
  core('Core', {MuscleZoneId.abs}),
  legs('Legs', {
    MuscleZoneId.quads,
    MuscleZoneId.hamstrings,
    MuscleZoneId.glutes,
    MuscleZoneId.calves,
  }),
  back('Back', {MuscleZoneId.back, MuscleZoneId.trapezius});

  const RecordAxis(this.label, this.zones);
  final String label;
  final Set<MuscleZoneId> zones;
}

class RecordGrowth {
  const RecordGrowth(this.axis, this.percent, this.exerciseCount);
  final RecordAxis axis;

  /// Null means no exercise measured on at least two distinct diary days.
  final double? percent;
  final int exerciseCount;
}
