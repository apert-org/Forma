import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/diagnostics/app_diagnostics.dart';
import '../../../design_system/components.dart';
import '../../../design_system/tokens.dart';

Future<void> showDiagnosticsSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      sheetAnimationStyle: FormaMotion.overlayStyle(context),
      builder: (_) => const _DiagnosticsSheet(),
    );

class _DiagnosticsSheet extends StatelessWidget {
  const _DiagnosticsSheet();

  Future<void> _copy(BuildContext context) async {
    final text = AppDiagnostics.instance.exportText();
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(const SnackBar(content: Text('Diagnostic log copied.')));
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: AppDiagnostics.instance,
      builder: (context, _) {
        final entries = AppDiagnostics.instance.entries.reversed.toList();
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Diagnostic log', style: t.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    'Technical events and errors for troubleshooting. No chats, photos, or diary entries are included.',
                    style: t.bodySmall?.copyWith(color: p.secondary),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FormaButton(
                          key: const ValueKey('diagnostics-copy-btn'),
                          label: 'Copy log',
                          compact: true,
                          onPressed: () => _copy(context),
                        ),
                      ),
                      if (entries.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        FormaButton(
                          key: const ValueKey('diagnostics-clear-btn'),
                          label: 'Clear',
                          secondary: true,
                          compact: true,
                          onPressed: AppDiagnostics.instance.clear,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: entries.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 28),
                            child: Text(
                              'No errors or technical events recorded yet.',
                              textAlign: TextAlign.center,
                              style: t.bodyMedium?.copyWith(color: p.secondary),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: entries.length,
                            separatorBuilder: (_, _) =>
                                Divider(height: 1, color: p.track),
                            itemBuilder: (context, index) {
                              final e = entries[index];
                              final levelColor = switch (e.level) {
                                AppDiagnosticLevel.error => p.errorText,
                                AppDiagnosticLevel.warn => p.accentText,
                                AppDiagnosticLevel.info => p.secondary,
                              };
                              final time = e.timestampUtc
                                  .toLocal()
                                  .toIso8601String()
                                  .substring(11, 19);
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          time,
                                          style: t.labelSmall?.copyWith(
                                            color: p.secondary,
                                            fontFamily: 'monospace',
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          e.level.wire.toUpperCase(),
                                          style: t.labelSmall?.copyWith(
                                            color: levelColor,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${e.category}.${e.event}'
                                            '${e.toolName.isNotEmpty ? ' · ${e.toolName}' : ''}'
                                            '${e.code.isNotEmpty ? ' (${e.code})' : ''}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: t.bodySmall?.copyWith(
                                              fontFamily: 'monospace',
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (e.detail.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        e.detail,
                                        style: t.bodySmall?.copyWith(
                                          color: p.secondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
