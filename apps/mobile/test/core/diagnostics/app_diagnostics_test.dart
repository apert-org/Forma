import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/diagnostics/app_diagnostics.dart';

void main() {
  setUp(() {
    AppDiagnostics.instance.clear();
  });

  test('redacts emails, bearer tokens, JWTs and hex secrets', () {
    final sanitized = sanitizeDiagnosticText(
      'auth failed for user@example.com with Bearer secret_token_12345 '
      'jwt=eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.signature12345 '
      'hex=${'a' * 48}\nnewline',
    );
    expect(sanitized, isNot(contains('user@example.com')));
    expect(sanitized, isNot(contains('secret_token_12345')));
    expect(sanitized, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
    expect(sanitized, isNot(contains('a' * 40)));
    expect(sanitized, isNot(contains('\n')));
    expect(sanitized, contains('[redacted-email]'));
    expect(sanitized, contains('Bearer [redacted]'));
    expect(sanitized, contains('[redacted-jwt]'));
    expect(sanitized, contains('[redacted-token]'));
  });

  test('enforces ring buffer cap, exportText format, and upload batching', () {
    final diag = AppDiagnostics.instance;
    for (var i = 0; i < AppDiagnostics.maxEntries + 25; i++) {
      diag.info('test', 'tick_$i');
    }
    expect(diag.entries.length, AppDiagnostics.maxEntries);
    expect(diag.entries.first.event, 'tick_25');
    expect(diag.pendingUploadCount, 0);

    diag.error(
      'assistant',
      'tool_failed',
      code: 'invalid_arguments',
      toolName: 'preview_program',
      detail: 'email user@test.ru leaked?',
    );
    expect(diag.pendingUploadCount, 1);

    final text = diag.exportText(version: '1.0.1', platform: 'android');
    expect(text, contains('# Forma Client Diagnostics'));
    expect(text, contains('App: 1.0.1 | Platform: android'));
    expect(text, contains('assistant.tool_failed'));
    expect(text, contains('tool=preview_program'));
    expect(text, contains('[redacted-email]'));
    expect(text, isNot(contains('user@test.ru')));

    final batch = diag.takeUploadBatch(maxCount: 20);
    expect(batch, hasLength(1));
    expect(diag.pendingUploadCount, 0);
    diag.requeueUploadBatch(batch);
    expect(diag.pendingUploadCount, 1);
  });
}
