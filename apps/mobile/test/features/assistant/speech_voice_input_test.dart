import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/features/assistant/data/speech_voice_input.dart';
import 'package:forma/features/assistant/domain/voice_input.dart';
import 'package:speech_to_text/speech_to_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugin.csdcorp.com/speech_to_text');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late SpeechVoiceInput input;
  late List<MethodCall> calls;
  late bool available, permission;
  late List<String> locales;

  setUp(() {
    calls = [];
    available = true;
    permission = true;
    locales = ['fr_FR:French', 'en_US:English'];
    input = SpeechVoiceInput(speech: SpeechToText.withMethodChannel());
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'initialize' => available,
        'has_permission' => permission,
        'locales' => locales,
        'listen' => true,
        _ => null,
      };
    });
  });

  tearDown(() async {
    await input.cancel();
    messenger.setMockMethodCallHandler(channel, null);
  });

  Future<void> native(String method, Object value) async {
    await messenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall(method, value)),
      (_) {},
    );
  }

  test('native adapter disables logging/bluetooth, selects en_US and forwards partial/final results', () async {
    final events = <VoiceEvent>[];
    await input.start(events.add);
    final init =
        calls.firstWhere((c) => c.method == 'initialize').arguments as Map;
    expect(init['debugLogging'], false);
    expect(init['noBluetooth'], true);
    final listen =
        calls.firstWhere((c) => c.method == 'listen').arguments as Map;
    expect(listen['localeId'], 'en_US');
    expect(listen['partialResults'], true);
    await native('notifyStatus', 'listening');
    await native(
      'textRecognition',
      jsonEncode({
        'alternates': [
          {'recognizedWords': 'Add Greek yogurt', 'confidence': .9},
        ],
        'resultType': 0,
      }),
    );
    await native(
      'textRecognition',
      jsonEncode({
        'alternates': [
          {'recognizedWords': 'Add 200 g Greek yogurt', 'confidence': .9},
        ],
        'resultType': 2,
      }),
    );
    expect(events.any((e) => e.kind == VoiceEventKind.listening), isTrue);
    expect(events.any((e) => e.text == 'Add Greek yogurt'), isTrue);
    expect(events.last.text, 'Add 200 g Greek yogurt');
    await input.cancel();
    final count = events.length;
    await native(
      'textRecognition',
      jsonEncode({
        'alternates': [
          {'recognizedWords': 'late', 'confidence': 1.0},
        ],
        'resultType': 2,
      }),
    );
    expect(events.length, count);
  });

  test('falls back to device locale when en_US is missing and fails cleanly on denied permission', () async {
    available = false;
    permission = false;
    await expectLater(
      input.start((_) {}),
      throwsA(isA<VoiceFailure>().having((e) => e.code, 'code', 'permission')),
    );
    expect(calls.any((c) => c.method == 'listen'), isFalse);

    available = true;
    locales = ['en_GB:English UK'];
    await input.start((_) {});
    final listen =
        calls.firstWhere((c) => c.method == 'listen').arguments as Map;
    expect(listen['localeId'], 'en_GB');

    await input.cancel();
    locales = [];
    await expectLater(
      input.start((_) {}),
      throwsA(isA<VoiceFailure>().having((e) => e.code, 'code', 'language')),
    );
  });
}
