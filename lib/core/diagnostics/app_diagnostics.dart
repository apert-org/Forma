import 'dart:collection';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../app/app_version.dart';

enum AppDiagnosticLevel {
  info('info'),
  warn('warn'),
  error('error');

  const AppDiagnosticLevel(this.wire);
  final String wire;
}

class DiagnosticEntry {
  const DiagnosticEntry({
    required this.timestampUtc,
    required this.level,
    required this.category,
    required this.event,
    this.code = '',
    this.detail = '',
    this.toolName = '',
    this.httpStatus = 0,
    this.durationMs = 0,
  });

  final DateTime timestampUtc;
  final AppDiagnosticLevel level;
  final String category;
  final String event;
  final String code;
  final String detail;
  final String toolName;
  final int httpStatus;
  final int durationMs;

  String formatLine() {
    final buf = StringBuffer()
      ..write(timestampUtc.toIso8601String())
      ..write(' [')
      ..write(level.wire.toUpperCase())
      ..write('] ')
      ..write(category)
      ..write('.')
      ..write(event);
    if (code.isNotEmpty) buf.write(' code=$code');
    if (toolName.isNotEmpty) buf.write(' tool=$toolName');
    if (httpStatus > 0) buf.write(' http=$httpStatus');
    if (durationMs > 0) buf.write(' ms=$durationMs');
    if (detail.isNotEmpty) buf.write(' | $detail');
    return buf.toString();
  }
}

/// Privacy-safe in-memory ring buffer for technical events and errors.
/// Never stores auth tokens, API keys, emails, photos, local paths, or diary text.
class AppDiagnostics extends ChangeNotifier {
  AppDiagnostics._();

  static final AppDiagnostics instance = AppDiagnostics._();

  static const int maxEntries = 300;

  final ListQueue<DiagnosticEntry> _entries = ListQueue<DiagnosticEntry>();

  List<DiagnosticEntry> get entries => List.unmodifiable(_entries);

  void record({
    required AppDiagnosticLevel level,
    required String category,
    required String event,
    String code = '',
    String detail = '',
    String toolName = '',
    int httpStatus = 0,
    int durationMs = 0,
    DateTime? timestampUtc,
  }) {
    final entry = DiagnosticEntry(
      timestampUtc: (timestampUtc ?? DateTime.now()).toUtc(),
      level: level,
      category: sanitizeDiagnosticId(category, 'app'),
      event: sanitizeDiagnosticId(event, 'event'),
      code: sanitizeDiagnosticId(code, ''),
      detail: sanitizeDiagnosticText(detail),
      toolName: sanitizeDiagnosticId(toolName, ''),
      httpStatus: httpStatus.clamp(0, 599),
      durationMs: durationMs.clamp(0, 3600000),
    );
    _entries.addLast(entry);
    while (_entries.length > maxEntries) {
      _entries.removeFirst();
    }
    notifyListeners();
  }

  void info(
    String category,
    String event, {
    String code = '',
    String detail = '',
    String toolName = '',
    int httpStatus = 0,
    int durationMs = 0,
  }) => record(
    level: AppDiagnosticLevel.info,
    category: category,
    event: event,
    code: code,
    detail: detail,
    toolName: toolName,
    httpStatus: httpStatus,
    durationMs: durationMs,
  );

  void warn(
    String category,
    String event, {
    String code = '',
    String detail = '',
    String toolName = '',
    int httpStatus = 0,
    int durationMs = 0,
  }) => record(
    level: AppDiagnosticLevel.warn,
    category: category,
    event: event,
    code: code,
    detail: detail,
    toolName: toolName,
    httpStatus: httpStatus,
    durationMs: durationMs,
  );

  void error(
    String category,
    String event, {
    String code = '',
    String detail = '',
    String toolName = '',
    int httpStatus = 0,
    int durationMs = 0,
  }) => record(
    level: AppDiagnosticLevel.error,
    category: category,
    event: event,
    code: code,
    detail: detail,
    toolName: toolName,
    httpStatus: httpStatus,
    durationMs: durationMs,
  );

  void clear() {
    _entries.clear();
    notifyListeners();
  }

  String exportText({String? version, String? platform}) {
    final effectiveVersion = version ?? appVersion;
    final effectivePlatform = platform ?? _currentPlatform();
    final buf = StringBuffer()
      ..writeln('# Forma Client Diagnostics')
      ..writeln('# App: $effectiveVersion | Platform: $effectivePlatform')
      ..writeln('# Exported UTC: ${DateTime.now().toUtc().toIso8601String()}')
      ..writeln('# Events: ${_entries.length}');
    if (_entries.isEmpty) {
      buf.writeln('(no diagnostic events recorded)');
    } else {
      for (final entry in _entries) {
        buf.writeln(entry.formatLine());
      }
    }
    return buf.toString();
  }

  static String currentPlatformLabel() => _currentPlatform();

  static String _currentPlatform() {
    if (kIsWeb) return 'web';
    try {
      return Platform.operatingSystem;
    } catch (_) {
      return 'unknown';
    }
  }
}

final _emailRegExp = RegExp(
  r'[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}',
);
final _bearerRegExp = RegExp(
  r'\bbearer\s+[A-Za-z0-9._~+/=\-]{8,}',
  caseSensitive: false,
);
final _jwtRegExp = RegExp(
  r'\beyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{8,}\b',
);
final _apiKeyRegExp = RegExp(r'\b(?:sk-or-|sk-|or-)[A-Za-z0-9_-]{12,}');
final _querySecretRegExp = RegExp(
  r'((?:api_key|apikey|key|token|secret)=)[^&\s]+',
  caseSensitive: false,
);
final _localPathRegExp = RegExp(
  r'(?:/Users/[^/\s]+|/home/[^/\s]+|/data/user/\d+/[^/\s]+)',
);
final _hexSecretRegExp = RegExp(r'\b[0-9a-fA-F]{40,}\b');
final _controlChars = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');
final _nonIdChars = RegExp(r'[^a-zA-Z0-9_\-.:]');

String sanitizeDiagnosticId(String raw, String fallback) {
  final cleaned = raw.trim().replaceAll(_nonIdChars, '');
  if (cleaned.isEmpty) return fallback;
  return cleaned.length <= 64 ? cleaned : cleaned.substring(0, 64);
}

String sanitizeDiagnosticText(String raw, {int maxLength = 400}) {
  if (raw.isEmpty) return '';
  var s = raw
      .replaceAll('\r', ' ')
      .replaceAll('\n', ' ')
      .replaceAll('\t', ' ')
      .replaceAll(_controlChars, '')
      .trim();
  s = s.replaceAll(_bearerRegExp, 'Bearer [redacted]');
  s = s.replaceAll(_jwtRegExp, '[redacted-jwt]');
  s = s.replaceAllMapped(_querySecretRegExp, (m) => '${m[1]}[redacted]');
  s = s.replaceAll(_apiKeyRegExp, '[redacted-key]');
  s = s.replaceAll(_emailRegExp, '[redacted-email]');
  s = s.replaceAll(_localPathRegExp, '[redacted-path]');
  s = s.replaceAll(_hexSecretRegExp, '[redacted-token]');
  final runes = s.runes.toList();
  if (runes.length <= maxLength) return s;
  return '${String.fromCharCodes(runes.take(maxLength - 1))}…';
}
