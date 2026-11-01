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
