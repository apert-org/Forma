import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../application/ai_settings_provider.dart';

Future<bool> ensureAgentConsent(BuildContext context, WidgetRef ref) async {
  final granted = await ref.read(aiConsentProvider.future);
  if (!context.mounted) return false;
  if (granted) return true;
  final settings = await ref.read(aiSettingsProvider.future);
  if (!context.mounted) return false;
  FocusManager.instance.primaryFocus?.unfocus();
  final host = settings.parsedBaseUri?.host;
  final providerLabel =
      (settings.isLocalEndpoint ||
              settings.providerPreset == AiProviderPreset.custom) &&
          host != null &&
          host.isNotEmpty
      ? '${settings.providerPreset.label} ($host)'
      : settings.providerPreset.label;
  if (await showAgentConsent(context, providerLabel: providerLabel) != true ||
      !context.mounted) {
    return false;
  }
  await ref.read(aiConsentProvider.notifier).grant();
  return context.mounted;
}

Future<bool?> showAgentConsent(
  BuildContext context, {
  String providerLabel = 'your configured AI provider',
}) => showDialog<bool>(
  context: context,
  animationStyle: FormaMotion.overlayStyle(context),
  builder: (context) => AlertDialog(
    scrollable: true,
    backgroundColor: FormaPalette.of(context).surface,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(FormaTokens.islandRadius),
    ),
    title: Text(
      'Data sharing notice',
      style: Theme.of(context).textTheme.titleMedium,
    ),
    content: Text(
      'Messages, optional food photos, and diary records requested by assistant tools are sent directly from this device to $providerLabel. When Web Food Search is enabled, product lookup queries may be sent to DeepSeek Search or Open Food Facts.\n\n'
      'Your API key is stored only in device secure storage. Chat history and attached photos stay locally on this device and are not included in backups. Retention and privacy for requests are governed by your selected provider.\n\n'
      'Voice input uses your device speech recognition service. Transcripts and photo estimates are always editable before sending or saving.',
      style: Theme.of(context).textTheme.bodyMedium,
    ),
    actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
    actions: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormaButton(
            label: 'Allow data sharing',
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 8),
          FormaButton(
            label: 'Not now',
            secondary: true,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    ],
  ),
);
