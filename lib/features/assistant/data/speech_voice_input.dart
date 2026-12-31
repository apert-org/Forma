import 'dart:ui';

import 'package:speech_to_text/speech_to_text.dart';

import '../domain/voice_input.dart';

/// One platform recognizer per app. No raw audio file or diagnostic logging.
class SpeechVoiceInput implements VoiceInput {
  SpeechVoiceInput({SpeechToText? speech, this._deviceLocale})
    : _speech = speech ?? SpeechToText();
  final SpeechToText _speech;
  final Locale? _deviceLocale;
  void Function(VoiceEvent)? _event;
  int _generation = 0;
  Future<void> _tail = Future.value();

  @override
  Future<void> start(void Function(VoiceEvent) onEvent) {
    final generation = ++_generation;
    _event = null;
    final task = _tail.then((_) => _start(generation, onEvent));
    _tail = task.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return task;
  }

  Future<void> _start(int generation, void Function(VoiceEvent) onEvent) async {
    if (generation != _generation) return;
    await _speech.cancel().timeout(const Duration(seconds: 2));
    if (generation != _generation) return;
    void event(VoiceEvent value) {
      if (generation == _generation) onEvent(value);
    }

    _event = event;
    final available = await _speech
        .initialize(
          debugLogging: false,
          options: [SpeechToText.androidNoBluetooth],
          onStatus: (status) {
            if (status == SpeechToText.listeningStatus) {
              _event?.call(const VoiceEvent(VoiceEventKind.listening));
            } else if (status == SpeechToText.doneStatus) {
              _event?.call(const VoiceEvent(VoiceEventKind.done));
            }
          },
          onError: (error) {
            final code = error.errorMsg;
            _event?.call(
              VoiceEvent(
                VoiceEventKind.error,
                code: code.contains('permission')
                    ? 'permission'
                    : code.contains('language')
                    ? 'language'
                    : code.contains('network')
                    ? 'network'
                    : code.contains('no_match') ||
                          code.contains('speech_timeout')
                    ? 'no_speech'
                    : 'unavailable',
              ),
            );
          },
        )
        .timeout(const Duration(seconds: 20));
    if (generation != _generation) return;
    if (!available) {
      throw VoiceFailure(
        await _speech.hasPermission ? 'unavailable' : 'permission',
      );
    }
    final locales = await _speech.locales().timeout(const Duration(seconds: 5));
    if (generation != _generation) return;
    final locale = _pickLocale(locales);
    if (locale == null) throw const VoiceFailure('language');
    await _speech
        .listen(
          listenOptions: SpeechListenOptions(
            localeId: locale.localeId,
            partialResults: true,
            cancelOnError: true,
            listenMode: ListenMode.dictation,
            listenFor: const Duration(seconds: 45),
            pauseFor: const Duration(seconds: 3),
          ),
          onResult: (result) => event(
            VoiceEvent(
              result.finalResult
                  ? VoiceEventKind.finalText
                  : VoiceEventKind.partial,
              text: result.recognizedWords,
            ),
          ),
        )
        .timeout(const Duration(seconds: 5));
    // Cancellation can happen while the OS permission/start call is pending.
    if (generation != _generation) {
      await _speech.cancel().timeout(const Duration(seconds: 2));
    }
  }

  LocaleName? _pickLocale(List<LocaleName> locales) {
    if (locales.isEmpty) return null;
    final device = _deviceLocale ?? PlatformDispatcher.instance.locale;
    final deviceLang = device.languageCode.toLowerCase();
    final deviceCountry = device.countryCode?.toLowerCase() ?? '';
    final deviceTag = deviceCountry.isEmpty
        ? deviceLang
        : '${deviceLang}_$deviceCountry';

    String norm(LocaleName l) => l.localeId.toLowerCase().replaceAll('-', '_');

    final exactDevice = locales.where((l) => norm(l) == deviceTag).firstOrNull;
    if (exactDevice != null) return exactDevice;
    if (deviceLang.isNotEmpty) {
      final sameLang = locales.where((l) {
        final id = norm(l);
        return id == deviceLang || id.startsWith('${deviceLang}_');
      }).firstOrNull;
      if (sameLang != null) return sameLang;
    }
    final exactUs = locales.where((l) => norm(l) == 'en_us').firstOrNull;
    if (exactUs != null) return exactUs;
    final anyEnglish = locales.where((l) {
      final id = norm(l);
      return id.startsWith('en_') || id == 'en';
    }).firstOrNull;
    return anyEnglish ?? locales.first;
  }

  @override
  Future<void> stop() => _speech.stop().timeout(const Duration(seconds: 2));

  @override
  Future<void> cancel() async {
    _generation++;
    _event = null;
    await _speech.cancel().timeout(const Duration(seconds: 2));
  }
}
