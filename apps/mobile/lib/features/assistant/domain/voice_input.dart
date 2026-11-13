enum VoiceEventKind { listening, partial, transcribing, finalText, done, error }

class VoiceEvent {
  const VoiceEvent(this.kind, {this.text = '', this.code = ''});
  final VoiceEventKind kind;
  final String text, code;
}

abstract interface class VoiceInput {
  Future<void> start(void Function(VoiceEvent) onEvent);
  Future<void> stop();
  Future<void> cancel();
}

class VoiceFailure implements Exception {
  const VoiceFailure(this.code);
  final String code;
  String get message => switch (code) {
    'permission' => 'Allow microphone and speech recognition access in device settings, or type your message.',
    'language' => 'Speech recognition is not available on this device. You can type your message instead.',
    'network' => 'Speech recognition needs a network connection. Check your connection or type your message.',
    'no_speech' =>
      'Could not hear anything. Please try again or type your message.',
    'busy' =>
      'Speech recognition is busy right now. Try again in a few seconds.',
    'too_long' => 'Voice input was too long. Please try a shorter message.',
    _ => 'Voice input is unavailable. You can continue by typing.',
  };
}
