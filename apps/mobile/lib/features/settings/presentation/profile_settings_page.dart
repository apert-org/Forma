import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/tokens.dart';
import '../../workouts/application/workout_device.dart';
import '../../workouts/application/workout_provider.dart';
import 'settings_widgets.dart';

class ProfileSettingsPage extends ConsumerStatefulWidget {
  const ProfileSettingsPage({super.key});
  @override
  ConsumerState<ProfileSettingsPage> createState() =>
      _ProfileSettingsPageState();
}

class _ProfileSettingsPageState extends ConsumerState<ProfileSettingsPage> {
  bool? sound, vibration, notifications;
  bool busy = false;
  bool notificationsDenied = false;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => error = null);
    try {
      final prefs = await (await ref.read(workoutStoreProvider.future))
          .restPreferences();
      if (mounted) {
        setState(() {
          sound = prefs.sound;
          vibration = prefs.vibration;
          notifications = prefs.notifications;
        });
      }
    } catch (_) {
      if (mounted) setState(() => error = 'Could not load settings.');
    }
  }

  Future<void> change({
    bool? nextSound,
    bool? nextVibration,
    bool? nextNotifications,
  }) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      var allowed = nextNotifications ?? notifications!;
      var denied = false;
      if (nextNotifications == true) {
        allowed = await ref.read(workoutDeviceProvider).requestNotifications();
        denied = !allowed;
        if (denied && mounted) {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              const SnackBar(
                content: Text(
                  'Notifications are disabled. Rest timer works inside the app.',
                ),
              ),
            );
        }
      }
      final activeId = await (await ref.read(workoutStoreProvider.future))
          .saveRestPreferences(
            sound: nextSound ?? sound!,
            vibration: nextVibration ?? vibration!,
            notifications: allowed,
            time: await ref.read(workoutDeviceProvider).sample(),
          );
      if (mounted) {
        setState(() {
          sound = nextSound ?? sound;
          vibration = nextVibration ?? vibration;
          notifications = allowed;
          if (nextNotifications != null) {
            notificationsDenied = denied;
          }
        });
        if (activeId != null) await reconcileWorkoutDevice(ref, activeId);
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not save setting. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return FormaScaffold(
      title: 'Rest timer',
      onBack: () => context.canPop() ? context.pop() : context.go('/settings'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (sound == null && error == null)
            const FormaStatus(
              kind: FormaStatusKind.loading,
              message: 'Loading settings…',
            )
          else if (sound == null && error != null)
            FormaStatus(
              kind: FormaStatusKind.error,
              message: error!,
              action: FormaButton(
                label: 'Retry',
                secondary: true,
                onPressed: load,
              ),
            )
          else ...[
            FormaIsland(
              child: Column(
                children: [
                  FormaSettingRow(
                    leading: const FormaIcon(FormaSymbol.sound),
                    title: 'Sound',
                    onTap: busy ? null : () => change(nextSound: !sound!),
                    control: FormaSwitch(
                      value: sound!,
                      semanticLabel: 'Rest timer sound',
                      onChanged: busy ? null : (v) => change(nextSound: v),
                    ),
                  ),
                  Divider(height: 1, thickness: 1, color: p.track),
                  FormaSettingRow(
                    leading: const FormaIcon(FormaSymbol.vibration),
                    title: 'Vibration',
                    onTap: busy
                        ? null
                        : () => change(nextVibration: !vibration!),
                    control: FormaSwitch(
                      value: vibration!,
                      semanticLabel: 'Rest timer vibration',
                      onChanged: busy ? null : (v) => change(nextVibration: v),
                    ),
                  ),
                  Divider(height: 1, thickness: 1, color: p.track),
                  FormaSettingRow(
                    leading: const FormaIcon(FormaSymbol.bell),
                    title: 'Completion notification',
                    subtitle: notificationsDenied
                        ? 'Permission denied in system settings'
                        : null,
                    onTap: busy
                        ? null
                        : () => change(nextNotifications: !notifications!),
                    control: FormaSwitch(
                      value: notifications!,
                      semanticLabel: 'Rest timer notification',
                      onChanged: busy
                          ? null
                          : (v) => change(nextNotifications: v),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Rest duration is configured inside each workout program.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(error!, style: TextStyle(color: p.errorText)),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
