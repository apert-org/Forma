import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/operation_dialog.dart';
import '../../../design_system/tokens.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../progress/application/progress_provider.dart';
import '../application/data_transfer_service.dart';
import '../application/settings_provider.dart';
import '../domain/export_archive.dart';

class ExportBackupDialog extends ConsumerStatefulWidget {
  const ExportBackupDialog({super.key});
  @override
  ConsumerState<ExportBackupDialog> createState() => _ExportBackupDialogState();
}

class _ExportBackupDialogState extends ConsumerState<ExportBackupDialog> {
  String? error, message;
  BackupExport? archive;
  bool loading = false, copying = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final service = ref.read(dataTransferServiceProvider);
      final exported = await service.exportBackup();
      if (mounted) {
        setState(() => archive = exported);
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not create backup. Please try again.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> copy() async {
    if (copying || archive == null) return;
    setState(() {
      copying = true;
      error = null;
    });
    try {
      await Clipboard.setData(ClipboardData(text: archive!.json));
      if (mounted) setState(() => message = 'JSON copied to clipboard');
    } catch (_) {
      if (mounted) setState(() => error = 'Could not copy. Please try again.');
    } finally {
      if (mounted) setState(() => copying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final showPrimary = archive != null || error != null;
    return PopScope(
      canPop: !copying,
      child: FormaDialog(
        title: archive == null ? 'Export backup' : 'Backup ready',
        actions: FormaActionGroup(
          labels: [
            if (showPrimary) archive == null ? 'Retry' : 'Copy JSON',
            'Close',
          ],
          children: [
            if (showPrimary)
              FormaButton(
                label: archive == null ? 'Retry' : 'Copy JSON',
                loading: copying,
                onPressed: loading
                    ? null
                    : archive == null
                    ? load
                    : copy,
              ),
            FormaButton(
              label: 'Close',
              secondary: true,
              onPressed: copying ? null : () => Navigator.of(context).pop(),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (loading)
              const FormaStatus(
                kind: FormaStatusKind.loading,
                message: 'Creating backup…',
              ),
            if (archive != null) ...[
              FormaFactRow(
                label: 'Workouts',
                value: formaNumber(archive!.workoutSessions, decimals: 0),
              ),
              const SizedBox(height: 8),
              Divider(height: 1, thickness: 1, color: p.track),
              const SizedBox(height: 8),
              FormaFactRow(
                label: 'Sets',
                value: formaNumber(archive!.workoutSets, decimals: 0),
              ),
              const SizedBox(height: 8),
              Divider(height: 1, thickness: 1, color: p.track),
              const SizedBox(height: 8),
              FormaFactRow(
                label: 'Nutrition entries',
                value: formaNumber(archive!.nutritionEntries, decimals: 0),
              ),
              const SizedBox(height: 8),
              Divider(height: 1, thickness: 1, color: p.track),
              const SizedBox(height: 8),
              FormaFactRow(
                label: 'Weight & measurements',
                value: formaNumber(archive!.measurements, decimals: 0),
              ),
              const SizedBox(height: 8),
              Divider(height: 1, thickness: 1, color: p.track),
              const SizedBox(height: 8),
              FormaFactRow(
                label: 'JSON size',
                value: '${formaNumber(archive!.sizeBytes / 1024)} KB',
              ),
              const SizedBox(height: 14),
              Text(
                'This backup does not include API keys or photos.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (message != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.tint,
                    borderRadius: BorderRadius.circular(
                      FormaTokens.fieldRadius,
                    ),
                  ),
                  child: Text(
                    message!,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: p.accentText),
                  ),
                ),
              ),
            ],
            if (error != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(error!, style: TextStyle(color: p.errorText)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ImportBackupDialog extends ConsumerStatefulWidget {
  const ImportBackupDialog({super.key});
  @override
  ConsumerState<ImportBackupDialog> createState() => _ImportBackupDialogState();
}

class _ImportBackupDialogState extends ConsumerState<ImportBackupDialog> {
  final input = TextEditingController();
  bool busy = false, pasting = false;
  String? error, message;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> paste() async {
    if (busy || pasting) return;
    final previous = input.text;
    setState(() => pasting = true);
    try {
      final data = await Clipboard.getData('text/plain');
      if (mounted &&
          !busy &&
          message == null &&
          input.text == previous &&
          data?.text != null) {
        setState(() {
          input.text = data!.text!;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not read clipboard. Please try again.');
      }
    } finally {
      if (mounted) setState(() => pasting = false);
    }
  }

  Future<void> restore() async {
    if (busy || pasting) return;
    final service = ref.read(dataTransferServiceProvider),
        data = input.text.trim();
    if (data.isEmpty) {
      setState(() => error = 'Field cannot be empty');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final summary = await service.importBackupJson(data);
      if (!mounted) return;
      ref.invalidate(localStorageProvider);
      ref.invalidate(activeProfileProvider);
      ref.invalidate(workoutSetupProvider);
      setState(
        () => message =
            'Added ${formaNumber(summary.inserted, decimals: 0)}, skipped ${formaNumber(summary.skipped, decimals: 0)}',
      );
    } on BackupValidationException catch (failure) {
      if (mounted) setState(() => error = failure.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not restore data. Check the JSON and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return PopScope(
      canPop: !busy,
      child: FormaDialog(
        title: 'Restore backup',
        actions: FormaActionGroup(
          labels: ['Cancel', if (message == null) 'Restore'],
          children: [
            FormaButton(
              label: message == null ? 'Cancel' : 'Close',
              secondary: true,
              onPressed: busy ? null : () => Navigator.of(context).pop(),
            ),
            if (message == null)
              FormaButton(
                key: const ValueKey('confirm-import-btn'),
                label: 'Restore',
                loading: busy,
                onPressed: pasting ? null : restore,
              ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (message != null)
              Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.tint,
                    borderRadius: BorderRadius.circular(
                      FormaTokens.fieldRadius,
                    ),
                  ),
                  child: Text(
                    message!,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: p.accentText),
                  ),
                ),
              )
            else ...[
              Text(
                'Paste a Forma JSON backup. Existing records will be kept.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('import-json-field'),
                controller: input,
                enabled: !busy,
                minLines: 3,
                maxLines: 6,
                onChanged: (_) {
                  if (error != null) setState(() => error = null);
                },
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontFamily: 'monospace'),
                decoration: const InputDecoration(labelText: 'Backup JSON'),
              ),
              const SizedBox(height: 12),
              FormaButton(
                label: 'Paste from clipboard',
                leading: const FormaIcon(FormaSymbol.clipboard, size: 20),
                secondary: true,
                onPressed: busy || pasting ? null : paste,
              ),
            ],
            if (error != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(error!, style: TextStyle(color: p.errorText)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ResetAllDataDialog extends ConsumerStatefulWidget {
  const ResetAllDataDialog({super.key});
  @override
  ConsumerState<ResetAllDataDialog> createState() => _ResetAllDataDialogState();
}

class _ResetAllDataDialogState extends ConsumerState<ResetAllDataDialog> {
  bool busy = false;
  String? error;

  Future<void> _reset() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref.read(dataTransferServiceProvider).resetAllData();
      if (!mounted) return;
      ref.invalidate(activeProfileProvider);
      ref.invalidate(workoutSetupProvider);
      ref.invalidate(settingsStoreProvider);
      ref.invalidate(settingsPreferencesProvider);
      ref.invalidate(progressEntriesProvider);
      ref.invalidate(localStorageProvider);
      Navigator.of(context).pop();
      context.go('/onboarding');
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not reset data. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return PopScope(
      canPop: !busy,
      child: FormaDialog(
        title: 'Reset all data?',
        actions: FormaActionGroup(
          labels: const ['Cancel', 'Reset'],
          children: [
            FormaButton(
              label: 'Cancel',
              secondary: true,
              onPressed: busy ? null : () => Navigator.of(context).pop(),
            ),
            FormaButton(
              key: const ValueKey('confirm-reset-btn'),
              label: 'Reset',
              destructive: true,
              loading: busy,
              onPressed: _reset,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'All workouts, nutrition logs, body measurements, preferences, and assistant history on this device will be permanently erased. Export a backup first if you want to keep a copy.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(error!, style: TextStyle(color: p.errorText)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
