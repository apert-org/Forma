import '../../../core/time/clock.dart' show diaryDate, parseDay;

enum ProgressKind {
  weight('Weight', 'kg', 1000000),
  waist('Waist', 'cm', 10),
  hip('Hips', 'cm', 10),
  chest('Chest', 'cm', 10),
  other('Custom measurement', 'cm', 10),
  wellbeing('Wellbeing', '', 1);

  const ProgressKind(this.label, this.unit, this.scale);
  final String label, unit;
  final int scale;
}

class StaleProgressEdit implements Exception {}

/// A diary date is explicit and never reinterpreted using the current zone.
class ProgressEntry {
  const ProgressEntry({
    required this.id,
    required this.day,
    required this.zoneId,
    required this.offsetMinutes,
    required this.kind,
    this.value,
    this.customName,
    this.note,
    this.revision = 0,
    this.createdAt,
  });
  factory ProgressEntry.fromJson(
    Map<String, dynamic> j, [
    int revision = 0,
    String? createdAt,
  ]) => ProgressEntry(
    id: j['id'] as String,
    day: j['diary_date'] as String,
    zoneId: j['zone_id'] as String,
    offsetMinutes: j['offset_minutes'] as int,
    kind: ProgressKind.values.byName(j['kind'] as String),
    value: j['value'] as int?,
    customName: j['custom_name'] as String?,
    note: j['note'] as String?,
    revision: revision,
    createdAt: createdAt ?? j['created_at'] as String?,
  );
  final String id, day, zoneId;
  final int offsetMinutes, revision;
  final ProgressKind kind;
  final int? value;
  final String? customName, note;
  final String? createdAt;
  String get title => kind == ProgressKind.other ? customName! : kind.label;
  void validate() {
    if (id.isEmpty ||
        zoneId.trim().isEmpty ||
        offsetMinutes.abs() > 840 ||
        diaryDate(parseDay(day)) != day ||
        (kind == ProgressKind.wellbeing
            ? value != null || (note?.trim().isEmpty ?? true)
            : value == null || value! <= 0 || value! > 9007199254740991) ||
        (kind == ProgressKind.other && (customName?.trim().isEmpty ?? true)) ||
        (customName?.length ?? 0) > 80 ||
        (note?.length ?? 0) > 2000) {
      throw ArgumentError('Invalid progress entry');
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'diary_date': day,
    'zone_id': zoneId,
    'offset_minutes': offsetMinutes,
    'kind': kind.name,
    'value': value,
    'custom_name': customName,
    'note': note,
    'unit': kind == ProgressKind.weight
        ? 'mg'
        : kind == ProgressKind.wellbeing
        ? null
        : 'mm',
  };
}
