import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/speech_voice_input.dart';
import '../domain/voice_input.dart';

final voiceInputProvider = Provider<VoiceInput>((ref) {
  final service = SpeechVoiceInput();
  ref.onDispose(() => unawaited(service.cancel().catchError((Object _) {})));
  return service;
});

enum VoicePhase { idle, starting, listening, finishing, transcribing }

class VoiceCaptureState {
  const VoiceCaptureState({
    this.phase = VoicePhase.idle,
    this.text = '',
    this.error,
  });
  final VoicePhase phase;
  final String text;
  final String? error;
  bool get active => phase != VoicePhase.idle;
}

/// Scoped to the sheet; callbacks from an earlier capture cannot commit a
/// transcript. Recognition only prepares an editable draft, never sends a turn.
class VoiceCapture extends ValueNotifier<VoiceCaptureState> {
  VoiceCapture(this.input) : super(const VoiceCaptureState());
  final VoiceInput input;
  int _generation = 0;
  bool _disposed = false;
  Timer? _deadline, _finishTimer, _doneTimer;
  void Function()? _guard;
  void Function(String)? _accept;

  bool _current(int generation) {
    if (_disposed || generation != _generation) return false;
    try {
      _guard?.call();
      return true;
    } catch (_) {
      unawaited(cancel());
      return false;
    }
  }

  Future<void> start({
    required void Function() ensureCurrent,
    required void Function(String) onReady,
  }) async {
    if (value.active || _disposed) return;
    final generation = ++_generation;
    _guard = ensureCurrent;
    _accept = onReady;
    if (!_current(generation)) return;
    value = const VoiceCaptureState(phase: VoicePhase.starting);
    _deadline = Timer(
      const Duration(seconds: 30),
      () => _fail(generation, 'unavailable'),
    );
    try {
      await input.start((event) {
        if (!_current(generation)) return;
        switch (event.kind) {
          case VoiceEventKind.listening:
            _deadline?.cancel();
            _deadline = Timer(
              const Duration(seconds: 50),
              () => unawaited(stop()),
            );
            value = VoiceCaptureState(
              phase: VoicePhase.listening,
              text: value.text,
            );
          case VoiceEventKind.partial:
            value = VoiceCaptureState(phase: value.phase, text: event.text);
          case VoiceEventKind.transcribing:
            _deadline?.cancel();
            _finishTimer?.cancel();
            _finishTimer = Timer(
              const Duration(seconds: 48),
              () => _fail(generation, 'network'),
            );
            value = VoiceCaptureState(
              phase: VoicePhase.transcribing,
              text: value.text,
            );
          case VoiceEventKind.finalText:
            _doneTimer?.cancel();
            _finish(generation, event.text);
          case VoiceEventKind.done:
            if (value.phase == VoicePhase.starting) break;
            if (value.text.trim().isEmpty) {
              _finish(generation, value.text);
              break;
            }
            _doneTimer?.cancel();
            _doneTimer = Timer(
              const Duration(milliseconds: 400),
              () => _finish(generation, value.text),
            );
          case VoiceEventKind.error:
            _doneTimer?.cancel();
            _fail(generation, event.code);
        }
      });
    } catch (error) {
      _fail(generation, error is VoiceFailure ? error.code : 'unavailable');
    }
  }

  void _finish(int generation, String text) {
    if (!_current(generation)) return;
    _deadline?.cancel();
    _finishTimer?.cancel();
    _doneTimer?.cancel();
    final accept = _accept;
    _generation++;
    value = VoiceCaptureState(
      error: text.trim().isEmpty
          ? const VoiceFailure('no_speech').message
          : null,
    );
    if (text.trim().isNotEmpty) accept?.call(text.trim());
    unawaited(_cancelInput());
  }

  void _fail(int generation, String code) {
    if (!_current(generation)) return;
    _deadline?.cancel();
    _finishTimer?.cancel();
    _doneTimer?.cancel();
    final text = value.text;
    final accept = _accept;
    _generation++;
    value = VoiceCaptureState(error: VoiceFailure(code).message);
    // Even an incomplete transcript remains editable; it is never sent.
    if (text.trim().isNotEmpty) accept?.call(text.trim());
    unawaited(_cancelInput());
  }

  Future<void> stop() async {
    if (!value.active ||
        _disposed ||
        value.phase == VoicePhase.finishing ||
        value.phase == VoicePhase.transcribing) {
      return;
    }
    if (value.phase == VoicePhase.starting) {
      await cancel();
      return;
    }
    final generation = _generation;
    value = VoiceCaptureState(phase: VoicePhase.finishing, text: value.text);
    _finishTimer?.cancel();
    _finishTimer = Timer(
      const Duration(seconds: 2),
      () => _finish(generation, value.text),
    );
    try {
      await input.stop();
    } catch (_) {
      _finish(generation, value.text);
    }
  }

  Future<void> cancel() async {
    _generation++;
    _deadline?.cancel();
    _finishTimer?.cancel();
    _doneTimer?.cancel();
    _accept = null;
    _guard = null;
    if (!_disposed) value = const VoiceCaptureState();
    try {
      await input.cancel();
    } catch (_) {
      /* Cancellation does not submit text. */
    }
  }

  Future<void> _cancelInput() async {
    try {
      await input.cancel();
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(cancel());
    super.dispose();
  }
}
