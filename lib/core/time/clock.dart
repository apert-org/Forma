abstract interface class Clock {
  DateTime nowUtc();
}

final class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime nowUtc() => DateTime.now().toUtc();
}

// Persist instants at the contract's millisecond precision, independent of zone.
extension StoredTimestamp on Clock {
  String timestampUtc() => DateTime.fromMillisecondsSinceEpoch(
    nowUtc().millisecondsSinceEpoch,
    isUtc: true,
  ).toIso8601String();
}

String diaryDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

DateTime parseDay(String value) {
  final parsed = DateTime.parse(value);
  if (diaryDate(parsed) != value) {
    throw ArgumentError('Invalid date');
  }
  return parsed;
}
