import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_version.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../design_system/design_system.dart';
import '../application/settings_provider.dart';
import '../domain/settings_preferences.dart';
import 'data_transfer_dialogs.dart';
import 'diagnostics_sheet.dart';
import 'settings_widgets.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});
  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool dialogOpen = false, changingTheme = false;
  String? error;

  Future<void> open(Widget dialog) async {
    if (dialogOpen) return;
    setState(() => dialogOpen = true);
    try {
      await showDialog<void>(
        context: context,
        animationStyle: FormaMotion.overlayStyle(
          context,
          duration: FormaMotion.message,
        ),
        builder: (_) => dialog,
      );
    } finally {
      if (mounted) setState(() => dialogOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final prefs = ref.watch(settingsPreferencesProvider);
    final profile = ref.watch(activeProfileProvider).value;
    final canTransfer = profile != null && !dialogOpen;

    return FormaScaffold(
      title: 'Settings',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const FormaSectionHeader(title: 'Appearance'),
          prefs.when(
            data: (data) => FormaSegmentBar<AppThemePreference>(
              items: const {
                AppThemePreference.dark: 'Dark',
                AppThemePreference.light: 'Light',
                AppThemePreference.system: 'System',
              },
              selected: data.theme,
              onSelected: (theme) async {
                if (changingTheme) return;
                setState(() {
                  changingTheme = true;
                  error = null;
                });
                try {
                  await ref.read(settingsControllerProvider).setTheme(theme);
                } catch (_) {
                  if (mounted) {
                    setState(
                      () => error = 'Could not save theme. Please try again.',
                    );
                  }
                } finally {
                  if (mounted) setState(() => changingTheme = false);
                }
              },
            ),
            loading: () => const FormaStatus(
              kind: FormaStatusKind.loading,
              message: 'Loading settings…',
            ),
            error: (_, _) => FormaStatus(
              kind: FormaStatusKind.error,
              message: 'Could not load settings.',
              action: FormaButton(
                label: 'Retry',
                secondary: true,
                onPressed: () {
                  ref.invalidate(settingsStoreProvider);
                  ref.invalidate(settingsPreferencesProvider);
                },
              ),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(error!, style: TextStyle(color: p.errorText)),
            ),
          ],
          const FormaSectionHeader(title: 'AI Assistant'),
          FormaIsland(
            child: FormaNavigationRow(
              key: const ValueKey('settings-ai-btn'),
              title: 'AI Assistant',
              subtitle: 'API key, local models, and web food search',
              onTap: () => context.push('/settings/ai'),
            ),
          ),
          const FormaSectionHeader(title: 'Workouts'),
          FormaIsland(
            child: FormaNavigationRow(
              title: 'Rest timer',
              subtitle: 'Sound, vibration, and notification',
              onTap: () => context.push('/settings/rest'),
            ),
          ),
          const FormaSectionHeader(title: 'Profile & Body Metrics'),
          FormaIsland(
            child: Column(
              children: [
                FormaNavigationRow(
                  title: 'Profile & metrics',
                  subtitle: 'Goal, age, height, weight, activity',
                  onTap: () => context.push('/setup'),
                ),
                Divider(height: 1, thickness: 1, color: p.track),
                FormaNavigationRow(
                  title: 'Nutrition goals',
                  subtitle: 'Calories, protein, fat, carbs, water',
                  onTap: () => context.push('/nutrition/goals'),
                ),
              ],
            ),
          ),
          const FormaSectionHeader(title: 'Data'),
          FormaIsland(
            child: Column(
              children: [
                FormaNavigationRow(
                  key: const ValueKey('export-backup-btn'),
                  title: 'Export backup',
                  subtitle: 'Save diaries and settings as JSON file or copy',
                  onTap: !canTransfer
                      ? null
                      : () => open(const ExportBackupDialog()),
                ),
                Divider(height: 1, thickness: 1, color: p.track),
                FormaNavigationRow(
                  key: const ValueKey('import-backup-btn'),
                  title: 'Restore backup',
                  subtitle:
                      'Import from saved file or JSON without overwriting',
                  onTap: !canTransfer
                      ? null
                      : () => open(const ImportBackupDialog()),
                ),
                Divider(height: 1, thickness: 1, color: p.track),
                FormaNavigationRow(
                  key: const ValueKey('reset-all-data-btn'),
                  title: 'Reset all data',
                  subtitle:
                      'Erase local diaries, settings, and assistant history',
                  icon: FormaIcon(
                    FormaSymbol.trash,
                    size: 20,
                    color: p.errorText,
                  ),
                  onTap: dialogOpen
                      ? null
                      : () => open(const ResetAllDataDialog()),
                ),
              ],
            ),
          ),
          const FormaSectionHeader(title: 'Diagnostics'),
          FormaIsland(
            child: FormaNavigationRow(
              key: const ValueKey('settings-diagnostics-btn'),
              title: 'Diagnostic log',
              subtitle: 'Technical events and log export',
              onTap: () => showDiagnosticsSheet(context),
            ),
          ),
          const FormaSectionHeader(title: 'About'),
          FormaIsland(
            child: LayoutBuilder(
              builder: (context, size) {
                final textTheme = Theme.of(context).textTheme;
                final details = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Forma by Apert',
                      style: textTheme.titleSmall?.copyWith(color: p.text),
                    ),
                    const SizedBox(height: 2),
                    Text('Open source · GPL-3.0', style: textTheme.bodySmall),
                  ],
                );
                final version = Text(
                  'v$appVersion',
                  style: textTheme.titleSmall?.copyWith(
                    fontFeatures: FormaText.figures,
                    color: p.text,
                  ),
                );
                final compact =
                    size.maxWidth < 260 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.3;
                return Row(
                  children: [
                    const FormaBrandMark(size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: compact
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                details,
                                const SizedBox(height: 4),
                                version,
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(child: details),
                                const SizedBox(width: 12),
                                version,
                              ],
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
