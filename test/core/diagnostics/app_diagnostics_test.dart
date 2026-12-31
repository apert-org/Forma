import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/diagnostics/app_diagnostics.dart';

void main() {
  setUp(() {
    AppDiagnostics.instance.clear();
  });

  test(
    'redacts emails, bearer tokens, JWTs, API keys, queries, paths and hex',
    () {
      final sanitized = sanitizeDiagnosticText(
        'auth failed for user@example.com with Bearer secret_token_12345 '
        'jwt=eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.signature12345 '
        'openai=sk-1234567890abcdef openrouter=sk-or-v1-1234567890abcdef '
        'alt=or-1234567890abcdef '
        'url=https://api.example.com/v1?api_key=my_secret_123&token=tok_456 '
        'mac=/Users/alice/Documents/forma.sqlite '
        'linux=/home/bob/data '
        'android=/data/user/0/app.apert.forma/databases '
        'hex=${'a' * 48}\nnewline',
      );
      expect(sanitized, isNot(contains('user@example.com')));
      expect(sanitized, isNot(contains('secret_token_12345')));
      expect(sanitized, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(sanitized, isNot(contains('sk-1234567890abcdef')));
      expect(sanitized, isNot(contains('sk-or-v1-1234567890abcdef')));
      expect(sanitized, isNot(contains('or-1234567890abcdef')));
      expect(sanitized, isNot(contains('my_secret_123')));
      expect(sanitized, isNot(contains('tok_456')));
      expect(sanitized, isNot(contains('/Users/alice')));
      expect(sanitized, isNot(contains('/home/bob')));
      expect(sanitized, isNot(contains('/data/user/0/app.apert.forma')));
      expect(sanitized, isNot(contains('a' * 40)));
      expect(sanitized, isNot(contains('\n')));
      expect(sanitized, contains('[redacted-email]'));
      expect(sanitized, contains('Bearer [redacted]'));
      expect(sanitized, contains('[redacted-jwt]'));
      expect(sanitized, contains('[redacted-key]'));
      expect(sanitized, contains('api_key=[redacted]'));
      expect(sanitized, contains('token=[redacted]'));
      expect(sanitized, contains('[redacted-path]'));
      expect(sanitized, contains('[redacted-token]'));
    },
  );

  test('enforces ring buffer cap and exportText format', () {
    final diag = AppDiagnostics.instance;
    for (var i = 0; i < AppDiagnostics.maxEntries + 25; i++) {
      diag.info('test', 'tick_$i');
    }
    expect(diag.entries.length, AppDiagnostics.maxEntries);
    expect(diag.entries.first.event, 'tick_25');

    diag.error(
      'assistant',
      'tool_failed',
      code: 'invalid_arguments',
      toolName: 'preview_program',
      detail: 'email user@test.ru leaked?',
    );

    final text = diag.exportText(version: '1.0.1', platform: 'android');
    expect(text, contains('# Forma Client Diagnostics'));
    expect(text, contains('App: 1.0.1 | Platform: android'));
    expect(text, contains('assistant.tool_failed'));
    expect(text, contains('tool=preview_program'));
    expect(text, contains('[redacted-email]'));
    expect(text, isNot(contains('user@test.ru')));

    diag.clear();
    expect(diag.entries, isEmpty);
  });
}
