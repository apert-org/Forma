import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/exercise_catalog.dart';

final exerciseCatalogProvider = FutureProvider<ExerciseCatalog>((ref) async {
  final text = await rootBundle.loadString('assets/exercises/catalog.json');
  return compute(ExerciseCatalog.decode, text);
}, retry: (_, _) => null);
