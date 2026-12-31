import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/app_version.dart';

void main() {
  test('appVersion matches pubspec.yaml version', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*([^\s+]+)',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec.yaml must declare version:');
    expect(appVersion, match!.group(1));
  });
}
