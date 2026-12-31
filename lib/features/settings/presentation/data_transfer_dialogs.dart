import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../core/diagnostics/app_diagnostics.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../design_system/design_system.dart';
import '../../assistant/application/assistant_provider.dart';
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
  bool loading = false, savingFile = false, copying = false;

  @override
  void initState() {
    super.initState();
    unawaited(load());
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

  Future<void> saveFile() async {
    if (savingFile || copying || archive == null) return;
    setState(() {
      savingFile = true;
      error = null;
      message = null;
    });
    try {
      final saved = await ref
          .read(dataTransferServiceProvider)
          .saveBackupFile(archive!);
      if (mounted) {
        setState(() => message = 'Saved local file: ${saved.name}');
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not save backup file. Please try again.');
      }
    } finally {
      if (mounted) setState(() => savingFile = false);
    }
  }

  Future<void> copy() async {
    if (copying || savingFile || archive == null) return;
    if (archive!.sizeBytes > DataTransferService.maxClipboardBytes) {
      setState(
        () => error = 'Backup is larger than 900 KB (Android clipboard limit). Save it as a JSON file instead.',
      );
      return;
    }
    setState(() {
      copying = true;
      error = null;
      message = null;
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
    final busy = loading || savingFile || copying;
    final showPrimary = archive != null || error != null;
    return PopScope(
      canPop: !savingFile && !copying,
      child: FormaDialog(
        title: archive == null ? 'Export backup' : 'Backup ready',
        actions: FormaActionGroup(
          labels: [
            if (showPrimary) archive == null ? 'Retry' : 'Save JSON file',
            if (archive != null) 'Copy JSON',
            'Close',
          ],
          children: [
            if (showPrimary)
              FormaButton(
                key: const ValueKey('export-save-file-btn'),
                label: archive == null ? 'Retry' : 'Save JSON file',
                loading: savingFile,
                onPressed: busy
                    ? null
                    : archive == null
                    ? load
                    : saveFile,
              ),
            if (archive != null)
              FormaButton(
                key: const ValueKey('export-copy-json-btn'),
                label: 'Copy JSON',
                secondary: true,
                loading: copying,
                onPressed: busy ? null : copy,
              ),
            FormaButton(
              label: 'Close',
              secondary: true,
              onPressed: savingFile || copying
                  ? null
                  : () => Navigator.of(context).pop(),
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
                'Saved inside the app backups folder. This backup does not include API keys, chat history, or photos.',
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
  List<SavedBackupFile> _files = const [];
  bool _loadingFiles = true;
  bool busy = false, pasting = false;
  String? error, message;

  @override
  void initState() {
    super.initState();
    unawaited(_loadFiles());
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> _loadFiles() async {
    try {
      final files = await ref
          .read(dataTransferServiceProvider)
          .listBackupFiles();
      if (mounted) {
        setState(() {
          _files = files;
          _loadingFiles = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingFiles = false);
      }
    }
  }

  Future<void> _restoreFromFile(SavedBackupFile file) async {
    if (busy || pasting) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final summary = await ref
          .read(dataTransferServiceProvider)
          .importBackupFile(file.path);
      if (!mounted) return;
      _invalidateAfterImport();
      setState(
        () => message =
            'Added ${formaNumber(summary.inserted, decimals: 0)}, skipped ${formaNumber(summary.skipped, decimals: 0)}',
      );
    } on BackupValidationException catch (failure) {
      if (mounted) setState(() => error = failure.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not restore backup file. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _invalidateAfterImport() {
    ref.invalidate(localStorageProvider);
    ref.invalidate(activeProfileProvider);
    ref.invalidate(workoutSetupProvider);
    ref.invalidate(settingsStoreProvider);
    ref.invalidate(settingsPreferencesProvider);
    ref.invalidate(progressEntriesProvider);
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
    final service = ref.read(dataTransferServiceProvider);
    final data = input.text.trim();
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
      _invalidateAfterImport();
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
    final t = Theme.of(context).textTheme;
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
                    style: t.bodyMedium?.copyWith(color: p.accentText),
                  ),
                ),
              )
            else ...[
              if (!_loadingFiles && _files.isNotEmpty) ...[
                Text('Saved backups', style: t.labelMedium),
                const SizedBox(height: 8),
                for (final file in _files.take(3)) ...[
                  FormaButton(
                    label:
                        '${file.name} (${formaNumber(file.sizeBytes / 1024)} KB)',
                    secondary: true,
                    compact: true,
                    onPressed: busy || pasting
                        ? null
                        : () => _restoreFromFile(file),
                  ),
                  const SizedBox(height: 6),
                ],
                const SizedBox(height: 8),
              ],
              Text(
                'Paste a Forma JSON backup. Existing records will be kept.',
                style: t.bodySmall,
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
                style: t.bodySmall?.copyWith(fontFamily: 'monospace'),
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
      AppDiagnostics.instance.clear();
      ref.invalidate(agentControllerProvider);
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
              'All workouts, nutrition logs, body measurements, preferences, diagnostic logs, and assistant history on this device will be permanently erased. Export a backup first if you want to keep a copy.\n\n'
              'Your AI provider settings and API key remain in device secure storage and can be cleared separately in AI settings.',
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
