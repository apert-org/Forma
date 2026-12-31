import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../application/workout_device.dart';
import '../application/workout_provider.dart';
import '../domain/workout_plan.dart';

/// Samples the native monotonic clock at 1 Hz only while foregrounded and visible.
class ActiveWorkoutTicker extends ConsumerStatefulWidget {
  const ActiveWorkoutTicker({
    required this.sessionId,
    required this.time,
    required this.onSample,
    required this.onError,
    required this.child,
    super.key,
  });

  final String sessionId;
  final ValueNotifier<DeviceTime?> time;
  final ValueChanged<DeviceTime> onSample;
  final ValueChanged<String> onError;
  final Widget child;

  @override
  ConsumerState<ActiveWorkoutTicker> createState() =>
      _ActiveWorkoutTickerState();
}

class _ActiveWorkoutTickerState extends ConsumerState<ActiveWorkoutTicker>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _sampling = false;
  bool _foreground = true;
  bool _routeActive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    _syncTimer();
    unawaited(_sample());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    if (active != _routeActive) {
      _routeActive = active;
      _syncTimer();
      if (_routeActive && _foreground) unawaited(_sample());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed != _foreground) {
      _foreground = resumed;
      _syncTimer();
    }
    unawaited(_checkpoint(resumed));
  }

  void _syncTimer() {
    if (_foreground && _routeActive) {
      _timer ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => unawaited(_sample()),
      );
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> _sample() async {
    if (_sampling || !mounted) return;
    _sampling = true;
    try {
      final device = ref
          .read(workoutDeviceStateProvider(widget.sessionId))
          .asData
          ?.value;
      final before = widget.time.value;
      final value = await ref.read(workoutDeviceProvider).sample();
      if (!mounted) return;
      if (Platform.isIOS &&
          device != null &&
          before != null &&
          device.timerState == 'running' &&
          device.remaining(before) > 0 &&
          device.remaining(value) == 0 &&
          !device.notifications &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        await WorkoutDevice.channel.invokeMethod<void>('foregroundSignal', {
          'sound': device.sound,
          'vibration': device.vibration,
        });
      }
      if (!mounted) return;
      widget.time.value = value;
      widget.onSample(value);
    } catch (_) {
      if (mounted) {
        widget.onError('Could not read device clock. Please try again.');
      }
    } finally {
      _sampling = false;
    }
  }

  Future<void> _checkpoint(bool resumed) async {
    final device = ref.read(workoutDeviceProvider);
    final storeFuture = ref.read(workoutStoreProvider.future);
    try {
      final sample = await device.sample();
      await (await storeFuture).updateDevice(widget.sessionId, sample);
      if (mounted && resumed) {
        widget.time.value = sample;
        widget.onSample(sample);
        await reconcileWorkoutDevice(ref, widget.sessionId);
      }
    } catch (_) {
      if (mounted) {
        ref
            .read(workoutDeviceWarningProvider.notifier)
            .set('Could not update rest timer state. Please try again.');
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class ActiveWorkoutElapsedLabel extends ConsumerWidget {
  const ActiveWorkoutElapsedLabel({
    required this.sessionId,
    required this.fallbackDurationMs,
    required this.time,
    super.key,
  });

  final String sessionId;
  final int fallbackDurationMs;
  final ValueNotifier<DeviceTime?> time;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final device = ref.watch(workoutDeviceStateProvider(sessionId)).value;
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    return ValueListenableBuilder<DeviceTime?>(
      valueListenable: time,
      builder: (context, now, _) {
        final durationMs = device == null || now == null
            ? fallbackDurationMs
            : device.duration(now);
        return Text(
          'Time · ${formaTime(durationMs)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.titleMedium?.copyWith(
            color: palette.text,
            fontFeatures: FormaText.figures,
          ),
        );
      },
    );
  }
}

class ActiveWorkoutRestFooter extends ConsumerWidget {
  const ActiveWorkoutRestFooter({
    required this.session,
    required this.time,
    required this.editing,
    required this.busy,
    required this.hasNextSlot,
    required this.onTimer,
    required this.onFinish,
    super.key,
  });

  final WorkoutStart session;
  final ValueNotifier<DeviceTime?> time;
  final bool editing;
  final bool busy;
  final bool hasNextSlot;
  final Future<void> Function({String? state, int? remaining}) onTimer;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final device = ref.watch(workoutDeviceStateProvider(session.id)).value;
    return ValueListenableBuilder<DeviceTime?>(
      valueListenable: time,
      builder: (context, now, _) {
        final restActive =
            device != null && now != null && device.timerState != 'idle';
        if (!restActive && editing) {
          return const SizedBox.shrink();
        }
        final left = restActive ? device.remaining(now) : 0;
        final child = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (restActive)
              ActiveWorkoutRestBanner(
                device: device,
                leftMs: left,
                busy: busy,
                onTimer: onTimer,
              ),
            if (!editing) ...[
              if (restActive) const SizedBox(height: FormaTokens.tileGap),
              FormaButton(
                label: 'Finish workout',
                secondary: hasNextSlot,
                onPressed: busy ? null : onFinish,
              ),
            ],
          ],
        );
        return MediaQuery.disableAnimationsOf(context)
            ? child
            : FormaAnimatedSize(
                duration: FormaMotion.press,
                curve: FormaMotion.curve,
                alignment: Alignment.bottomCenter,
                child: child,
              );
      },
    );
  }
}

class ActiveWorkoutRestBanner extends StatelessWidget {
  const ActiveWorkoutRestBanner({
    required this.device,
    required this.leftMs,
    required this.busy,
    required this.onTimer,
    super.key,
  });

  final WorkoutDeviceState device;
  final int leftMs;
  final bool busy;
  final Future<void> Function({String? state, int? remaining}) onTimer;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final statusLabel = device.timerState == 'paused'
        ? 'Paused'
        : leftMs == 0
        ? 'Rest complete'
        : 'Rest';

    void shift(int deltaMs) {
      HapticFeedback.selectionClick();
      unawaited(
        onTimer(
          remaining: (leftMs + deltaMs).clamp(0, 86400000),
          state: device.timerState == 'paused' ? 'paused' : 'running',
        ),
      );
    }

    Widget timeChip(String label, int deltaMs) => FormaPress(
      child: Material(
        color: palette.surface,
        shape: StadiumBorder(
          side: BorderSide(color: palette.hairline, width: 0.5),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: busy ? null : () => shift(deltaMs),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Center(
                child: Text(
                  label,
                  style: text.labelMedium?.copyWith(
                    color: palette.text,
                    fontWeight: FontWeight.w600,
                    fontFeatures: FormaText.figures,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final pauseBtn = FormaIconButton(
      symbol: device.timerState == 'paused'
          ? FormaSymbol.play
          : FormaSymbol.pause,
      tooltip: device.timerState == 'paused' ? 'Resume rest' : 'Pause',
      onPressed: busy || leftMs == 0
          ? null
          : () => unawaited(
              onTimer(
                state: device.timerState == 'paused' ? 'running' : 'paused',
              ),
            ),
    );
    final skipBtn = FormaIconButton(
      symbol: FormaSymbol.next,
      tooltip: 'Skip rest',
      onPressed: busy
          ? null
          : () => unawaited(onTimer(state: 'idle', remaining: 0)),
    );

    return FormaIsland(
      wash: true,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final singleLine = textScale <= 1.35 && constraints.maxWidth >= 290;
          if (singleLine) {
            return Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        statusLabel,
                        style: text.labelSmall?.copyWith(
                          color: leftMs == 0
                              ? palette.accentText
                              : palette.secondary,
                        ),
                      ),
                      Text(
                        formaTime(leftMs),
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: FormaText.figures,
                        ),
                      ),
                    ],
                  ),
                ),
                timeChip('−15 s', -15000),
                const SizedBox(width: 6),
                timeChip('+30 s', 30000),
                const SizedBox(width: 6),
                pauseBtn,
                const SizedBox(width: 4),
                skipBtn,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      statusLabel,
                      style: text.bodySmall?.copyWith(color: palette.secondary),
                    ),
                  ),
                  Text(
                    formaTime(leftMs),
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: FormaText.figures,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      timeChip('−15 s', -15000),
                      const SizedBox(width: 8),
                      timeChip('+30 s', 30000),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [pauseBtn, const SizedBox(width: 6), skipBtn],
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
