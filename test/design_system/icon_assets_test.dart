import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/icons.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('every functional icon variant is declared and included in the asset bundle', () async {
    final declared = File('pubspec.yaml')
        .readAsLinesSync()
        .map((line) => line.trim())
        .where((line) => line.startsWith('- assets/'))
        .map((line) => line.substring(2))
        .toList();
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final bundled = manifest.listAssets().toSet();
    final paths = {
      for (final symbol in FormaSymbol.values)
        for (final filled in [false, true])
          FormaIcon(symbol, filled: filled).asset,
    };
    for (final path in paths) {
      expect(
        declared.any(
          (entry) =>
              entry == path || (entry.endsWith('/') && path.startsWith(entry)),
        ),
        true,
        reason: '$path must be shipped in APK',
      );
      expect(bundled, contains(path));
      expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
    }
  });
}
