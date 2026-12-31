import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/identity/id_generator.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/features/assistant/data/ai_settings_store.dart';

/// Deterministic clock for tests.
class FixedClock implements Clock {
  FixedClock([DateTime? instant])
    : _instant = (instant ?? DateTime.utc(2026, 11, 1, 12)).toUtc();

  DateTime _instant;

  void setNow(DateTime instant) => _instant = instant.toUtc();

  void advance(Duration delta) => _instant = _instant.add(delta);

  @override
  DateTime nowUtc() => _instant;
}

/// Deterministic UUID-shaped ID generator for tests.
class SequenceIds implements IdGenerator {
  int _counter = 0;

  @override
  String next() =>
      '00000000-0000-4000-8000-${(++_counter).toString().padLeft(12, '0')}';
}

/// In-memory [SecureKeyValueStore] for tests.
class MemoryKeyValueStore implements SecureKeyValueStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}

/// Loads the bundled Onest font into Flutter's test font cache.
Future<void> loadFormaTestFonts() async {
  final loader = FontLoader('Onest')
    ..addFont(rootBundle.load('assets/fonts/Onest.ttf'));
  await loader.load();
}

/// Pumps queued async work and settles widget frames.
Future<void> drain(WidgetTester tester, {int rounds = 4}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}
