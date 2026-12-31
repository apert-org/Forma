import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/workout_plan.dart';
import 'workout_provider.dart';

class WorkoutDevice {
  static const channel = MethodChannel('app.apert.forma/workout');
  Future<DeviceTime> sample() async {
    final data = await channel.invokeMapMethod<String, dynamic>('sample');
    if (data == null) throw StateError('Device clock unavailable');
    return DeviceTime(
      data['utc_ms'] as int,
      data['elapsed_ms'] as int,
      data['boot_id'] as String,
    );
  }

  Future<bool> requestNotifications() async =>
      await channel.invokeMethod<bool>('requestNotifications') ?? false;
  Future<void> cancel() => channel.invokeMethod<void>('cancel');
  Future<void> schedule(WorkoutDeviceState state, DeviceTime now) async {
    if (state.timerState != 'running' || state.remaining(now) <= 0) {
      await cancel();
      return;
    }
    await channel.invokeMethod<void>('schedule', {
      'remaining_ms': state.remaining(now),
      'sound': state.sound,
      'vibration': state.vibration,
      'notifications': state.notifications,
    });
  }
}

final workoutDeviceProvider = Provider<WorkoutDevice>((ref) => WorkoutDevice());

/// Notification failure never turns a committed sports fact into a failed save.
final workoutDeviceWarningProvider =
    NotifierProvider<WorkoutDeviceWarning, String?>(WorkoutDeviceWarning.new);

class WorkoutDeviceWarning extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? value) => state = value;
}

Future<void> reconcileWorkoutDevice(WidgetRef ref, String sessionId) async {
  try {
    final store = await ref.read(workoutStoreProvider.future);
    final state = await store.deviceState(sessionId);
    if (!ref.context.mounted) return;
    if (state != null) {
      final device = ref.read(workoutDeviceProvider);
      await device.schedule(state, await device.sample());
    }
    if (!ref.context.mounted) return;
    ref.read(workoutDeviceWarningProvider.notifier).set(null);
  } catch (_) {
    if (!ref.context.mounted) return;
    ref
        .read(workoutDeviceWarningProvider.notifier)
        .set(
          'Rest saved. OS alert unavailable; check the timer when you return.',
        );
  }
}
