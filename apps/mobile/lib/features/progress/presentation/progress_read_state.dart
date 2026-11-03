import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/components.dart';
import '../../workouts/application/workout_provider.dart';
import '../application/progress_provider.dart';

/// A failed source must never be presented as an empty history.
Widget? progressReadState(
  WidgetRef ref, {
  bool entries = false,
  bool workouts = false,
}) {
  final sources = <AsyncValue<Object?>>[
    if (entries) ref.watch(progressEntriesProvider),
    if (workouts) ref.watch(workoutLibraryProvider),
  ];
  if (sources.any((s) => s.hasError)) {
    return FormaStatus(
      kind: FormaStatusKind.error,
      message: 'Could not load history.',
      action: FormaButton(
        label: 'Retry',
        secondary: true,
        onPressed: () {
          if (entries) ref.invalidate(progressEntriesProvider);
          if (workouts) ref.invalidate(workoutLibraryProvider);
        },
      ),
    );
  }
  if (sources.any((s) => !s.hasValue)) {
    return const FormaStatus(
      kind: FormaStatusKind.loading,
      message: 'Loading history…',
    );
  }
  return null;
}
