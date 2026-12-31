import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../application/ai_settings_provider.dart';

class AiSettingsPage extends ConsumerStatefulWidget {
  const AiSettingsPage({super.key});

  @override
  ConsumerState<AiSettingsPage> createState() => _AiSettingsPageState();
}

class _AiSettingsPageState extends ConsumerState<AiSettingsPage> {
  final _baseUrlCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _apiKeyCtrl = TextEditingController();

  AiProviderPreset _preset = AiProviderPreset.deepseek;
  bool _webSearchEnabled = true;
  bool _obscureKey = true;
  bool _initialized = false;
  bool _dirty = false;
  bool _saving = false;
  bool _testing = false;
  bool _clearing = false;
  AiConnectionResult? _testResult;
  String? _statusMessage;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(aiSettingsProvider);
    if (initial.hasValue) {
      _initialized = true;
      _applySettings(initial.value!);
    }
  }

  @override
  void dispose() {
    _baseUrlCtrl.dispose();
    _modelCtrl.dispose();
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  void _applySettings(AiSettings settings) {
    _preset = settings.providerPreset;
    _baseUrlCtrl.text = settings.baseUrl;
    _modelCtrl.text = settings.model;
    _apiKeyCtrl.text = settings.apiKey;
    _webSearchEnabled = settings.webSearchEnabled;
    _dirty = false;
  }

  AiSettings _draft() => AiSettings(
    providerPreset: _preset,
    baseUrl: _baseUrlCtrl.text.trim(),
    model: _modelCtrl.text.trim(),
    apiKey: _apiKeyCtrl.text.trim(),
    webSearchEnabled: _webSearchEnabled,
  );

  void _selectPreset(AiProviderPreset preset) {
    if (_preset == preset) return;
    HapticFeedback.selectionClick();
    setState(() {
      _preset = preset;
      if (preset != AiProviderPreset.custom) {
        _baseUrlCtrl.text = preset.defaultBaseUrl;
        _modelCtrl.text = preset.defaultModel;
      }
      _dirty = true;
      _testResult = null;
      _statusMessage = null;
      _statusIsError = false;
    });
  }

  Future<void> _save() async {
    if (_saving || _testing || _clearing) return;
    final draft = _draft();
    final validation = draft.validationError;
    if (validation != null) {
      setState(() {
        _statusMessage = validation;
        _statusIsError = true;
        _testResult = null;
      });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _statusMessage = null;
      _statusIsError = false;
    });
    try {
      await ref.read(aiSettingsProvider.notifier).save(draft);
      if (!mounted) return;
      unawaited(HapticFeedback.lightImpact());
      setState(() {
        _dirty = false;
        _statusMessage = 'AI settings saved on this device.';
        _statusIsError = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Could not save settings to secure storage.';
        _statusIsError = true;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _testConnection() async {
    if (_saving || _testing || _clearing) return;
    final draft = _draft();
    FocusScope.of(context).unfocus();
    setState(() {
      _testing = true;
      _testResult = null;
      _statusMessage = null;
      _statusIsError = false;
    });
    try {
      final result = await ref
          .read(aiSettingsProvider.notifier)
          .testConnection(draft);
      if (!mounted) return;
      setState(() => _testResult = result);
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _clear() async {
    if (_saving || _testing || _clearing) return;
    final confirmed = await showFormaConfirmDialog(
      context: context,
      title: 'Clear AI settings?',
      message: 'Your saved API key and provider settings will be removed from this device. Your diary entries and chat history stay intact.',
      confirmLabel: 'Clear',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _clearing = true;
      _testResult = null;
      _statusMessage = null;
      _statusIsError = false;
    });
    try {
      await ref.read(aiSettingsProvider.notifier).clear();
      if (!mounted) return;
      _applySettings(const AiSettings());
      setState(() {
        _statusMessage = 'AI settings and API key cleared.';
        _statusIsError = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Could not clear settings. Please try again.';
        _statusIsError = true;
      });
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<AiSettings>>(aiSettingsProvider, (_, next) {
      if (!_initialized && next.hasValue) {
        setState(() {
          _initialized = true;
          _applySettings(next.value!);
        });
      }
    });
    final settingsAsync = ref.watch(aiSettingsProvider);
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;

    final busy = _saving || _testing || _clearing;
    final draft = _draft();
    final keyOptional = !draft.requiresApiKey;

    return FormaScaffold(
      title: 'AI Assistant',
      body: settingsAsync.isLoading && !_initialized
          ? const Center(
              child: FormaDelayedReveal(
                child: FormaStatus(
                  kind: FormaStatusKind.loading,
                  message: 'Loading AI settings...',
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                FormaTokens.screenPadding,
                8,
                FormaTokens.screenPadding,
                FormaTokens.screenPadding,
              ),
              children: [
                Text(
                  'Connect DeepSeek, OpenRouter, or any OpenAI-compatible provider (including local servers).',
                  style: t.bodyMedium?.copyWith(color: p.secondary),
                ),
                const SizedBox(height: 16),
                FormaIsland(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('Provider', style: t.titleSmall),
                          if (_preset.recommended)
                            Container(
                              key: const ValueKey(
                                'ai-preset-recommended-badge',
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: p.tint,
                                borderRadius: BorderRadius.circular(
                                  FormaTokens.chipRadius,
                                ),
                              ),
                              child: Text(
                                'Recommended',
                                style: t.labelMedium?.copyWith(
                                  color: p.accentText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final preset in AiProviderPreset.values)
                            FormaChoiceChip(
                              key: ValueKey('ai-preset-${preset.id}'),
                              label: preset.label,
                              selected: _preset == preset,
                              onTap: busy ? null : () => _selectPreset(preset),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _preset.description,
                        style: t.bodySmall?.copyWith(color: p.secondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: FormaTokens.islandGap),
                FormaIsland(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Connection', style: t.titleSmall),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey('ai-base-url-field'),
                        controller: _baseUrlCtrl,
                        enabled: !busy,
                        autocorrect: false,
                        enableSuggestions: false,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Base URL',
                          hintText: 'https://api.deepseek.com/v1',
                        ),
                        onChanged: (_) => setState(() {
                          _dirty = true;
                          _testResult = null;
                          _statusMessage = null;
                        }),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey('ai-model-field'),
                        controller: _modelCtrl,
                        enabled: !busy,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Model',
                          hintText: 'deepseek-chat',
                        ),
                        onChanged: (_) => setState(() {
                          _dirty = true;
                          _testResult = null;
                          _statusMessage = null;
                        }),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey('ai-api-key-field'),
                        controller: _apiKeyCtrl,
                        enabled: !busy,
                        obscureText: _obscureKey,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          labelText: keyOptional
                              ? 'API Key (optional)'
                              : 'API Key',
                          hintText: keyOptional
                              ? 'Leave blank for local servers'
                              : 'Paste your API key',
                          suffixIcon: IconButton(
                            tooltip: _obscureKey
                                ? 'Show API key'
                                : 'Hide API key',
                            onPressed: () =>
                                setState(() => _obscureKey = !_obscureKey),
                            icon: Icon(
                              _obscureKey
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: p.secondary,
                            ),
                          ),
                        ),
                        onChanged: (_) => setState(() {
                          _dirty = true;
                          _testResult = null;
                          _statusMessage = null;
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: FormaTokens.islandGap),
                FormaIsland(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    borderRadius: BorderRadius.circular(
                      FormaTokens.islandRadius - 8,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: SwitchListTile(
                      key: const ValueKey('ai-web-search-switch'),
                      value: _webSearchEnabled,
                      onChanged: busy
                          ? null
                          : (next) {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _webSearchEnabled = next;
                                _dirty = true;
                                _statusMessage = null;
                              });
                            },
                      title: Text('Web Food Search', style: t.titleSmall),
                      subtitle: Text(
                        'Uses DeepSeek Search when connected to DeepSeek, with automatic Open Food Facts fallback for OpenRouter and custom endpoints.',
                        style: t.bodySmall?.copyWith(color: p.secondary),
                      ),
                      activeTrackColor: FormaTokens.accent,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                    ),
                  ),
                ),
                if (_testResult != null) ...[
                  const SizedBox(height: FormaTokens.islandGap),
                  Semantics(
                    liveRegion: true,
                    child: FormaIsland(
                      wash: _testResult!.ok,
                      borderColor: _testResult!.ok
                          ? FormaTokens.accent
                          : p.errorText,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FormaIcon(
                            _testResult!.ok
                                ? FormaSymbol.check
                                : FormaSymbol.info,
                            color: _testResult!.ok ? p.accentText : p.errorText,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _testResult!.latencyMs != null
                                  ? '${_testResult!.message} (${_testResult!.latencyMs} ms)'
                                  : _testResult!.message,
                              style: t.bodySmall?.copyWith(
                                color: _testResult!.ok ? p.text : p.errorText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (_statusMessage != null) ...[
                  const SizedBox(height: FormaTokens.islandGap),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _statusMessage!,
                      style: t.bodyMedium?.copyWith(
                        color: _statusIsError ? p.errorText : p.accentText,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                FormaButton(
                  key: const ValueKey('ai-save-btn'),
                  label: _saving ? 'Saving...' : 'Save',
                  loading: _saving,
                  onPressed: busy ? null : _save,
                ),
                const SizedBox(height: 10),
                FormaButton(
                  key: const ValueKey('ai-test-btn'),
                  label: _testing ? 'Testing...' : 'Test Connection',
                  secondary: true,
                  loading: _testing,
                  onPressed: busy ? null : _testConnection,
                ),
                const SizedBox(height: 10),
                FormaButton(
                  key: const ValueKey('ai-clear-btn'),
                  label: 'Clear',
                  secondary: true,
                  destructive: true,
                  onPressed: busy ? null : _clear,
                ),
                const SizedBox(height: 18),
                FormaIsland(
                  wash: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FormaIcon(FormaSymbol.info, color: p.secondary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Privacy: Your API key is stored exclusively in device secure storage and is never logged or included in backups. Requests go directly from your device to the provider you select.',
                          style: t.bodySmall?.copyWith(color: p.secondary),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_dirty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Unsaved changes',
                    textAlign: TextAlign.center,
                    style: t.bodySmall?.copyWith(color: p.secondary),
                  ),
                ],
              ],
            ),
    );
  }
}
