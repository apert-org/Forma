import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:forma/features/assistant/application/voice_capture.dart';
import 'package:forma/features/assistant/domain/voice_input.dart';

class FakeVoiceInput implements VoiceInput {
  final callbacks = <void Function(VoiceEvent)>[];
  Completer<void>? pending;
  VoiceFailure? failure;
  int cancels = 0, stops = 0;
  void Function()? onStop;

  @override
  Future<void> start(void Function(VoiceEvent) onEvent) async {
    callbacks.add(onEvent);
    if (failure != null) throw failure!;
    await pending?.future;
  }

  @override
  Future<void> stop() async {
    stops++;
    onStop?.call();
  }

  @override
  Future<void> cancel() async {
    cancels++;
  }

  void emit(VoiceEvent e) => callbacks.last(e);
}

void main() {
  late FakeVoiceInput input;
  late VoiceCapture voice;
  late List<String> ready;
  bool active = true;

  setUp(() {
    input = FakeVoiceInput();
    voice = VoiceCapture(input);
    ready = [];
    active = true;
  });

  tearDown(() => voice.dispose());

  Future<void> start() => voice.start(
    ensureCurrent: () {
      if (!active) throw StateError('stale');
    },
    onReady: ready.add,
  );

  test(
    'recognition shows partial text and only one final editable draft',
    () async {
      await start();
      input.emit(const VoiceEvent(VoiceEventKind.listening));
      input.emit(
        const VoiceEvent(VoiceEventKind.partial, text: 'Add Greek yogurt'),
      );
      expect(voice.value.text, 'Add Greek yogurt');
      expect(ready, isEmpty);
      input.emit(
        const VoiceEvent(
          VoiceEventKind.finalText,
          text: 'Add 200 grams of Greek yogurt for lunch',
        ),
      );
      input.emit(const VoiceEvent(VoiceEventKind.finalText, text: 'duplicate'));
      expect(ready, ['Add 200 grams of Greek yogurt for lunch']);
      expect(voice.value.active, isFalse);
    },
  );

  test('cancel during permission/start prevents a late transcript and a new capture ignores old callbacks', () async {
    input.pending = Completer<void>();
    final opening = start();
    await Future<void>.delayed(Duration.zero);
    final old = input.callbacks.single;
    await voice.cancel();
    input.pending!.complete();
    await opening;
    old(const VoiceEvent(VoiceEventKind.finalText, text: 'Cancelled'));
    expect(ready, isEmpty);
    input.pending = null;
    await start();
    old(const VoiceEvent(VoiceEventKind.finalText, text: 'Old capture'));
    expect(voice.value.phase, VoicePhase.starting);
    input.emit(const VoiceEvent(VoiceEventKind.finalText, text: 'New capture'));
    expect(ready, ['New capture']);
  });

  test(
    'invalidated guard and disposal cancel microphone and ignore late results',
    () async {
      await start();
      final callback = input.callbacks.single;
      active = false;
      callback(
        const VoiceEvent(
          VoiceEventKind.finalText,
          text: 'Must not reach new session',
        ),
      );
      expect(ready, isEmpty);
      expect(voice.value.active, isFalse);
      active = true;
      await start();
      final disposed = input.callbacks.last;
      voice.dispose();
      disposed(const VoiceEvent(VoiceEventKind.finalText, text: 'Disposed'));
      expect(ready, isEmpty);
      expect(input.cancels, greaterThan(0));
      voice = VoiceCapture(FakeVoiceInput());
    },
  );

  test(
    'manual stop accepts the final result and no result is submitted on cancel',
    () async {
      await start();
      input.emit(const VoiceEvent(VoiceEventKind.listening));
      input.emit(const VoiceEvent(VoiceEventKind.partial, text: 'partial'));
      input.onStop = () =>
          input.emit(const VoiceEvent(VoiceEventKind.finalText, text: 'final'));
      await voice.stop();
      expect(input.stops, 1);
      expect(ready, ['final']);
      await start();
      input.emit(const VoiceEvent(VoiceEventKind.partial, text: 'discard'));
      await voice.cancel();
      expect(ready, ['final']);
    },
  );

  test(
    'permission, unsupported language and network failures preserve typed path',
    () async {
      input.failure = const VoiceFailure('permission');
      await start();
      expect(voice.value.error, contains('microphone'));
      expect(ready, isEmpty);
      input.failure = const VoiceFailure('language');
      await start();
      expect(voice.value.error, contains('Speech recognition'));
      input.failure = null;
      await start();
      input.emit(
        const VoiceEvent(VoiceEventKind.partial, text: 'Partial request'),
      );
      input.emit(const VoiceEvent(VoiceEventKind.error, code: 'network'));
      expect(voice.value.error, contains('network'));
      expect(ready, ['Partial request']);
      expect(voice.value.active, isFalse);
    },
  );

  test(
    'transcribing phase prevents duplicate stop and delivers final draft',
    () async {
      await start();
      input.emit(const VoiceEvent(VoiceEventKind.listening));
      input.onStop = () {
        input.emit(const VoiceEvent(VoiceEventKind.transcribing));
      };
      await voice.stop();
      expect(voice.value.phase, VoicePhase.transcribing);
      expect(voice.value.active, isTrue);
      await voice.stop();
      expect(input.stops, 1);
      input.emit(
        const VoiceEvent(
          VoiceEventKind.finalText,
          text: 'Hi, add a protein bar.',
        ),
      );
      expect(ready, ['Hi, add a protein bar.']);
      expect(voice.value.active, isFalse);
    },
  );
}
