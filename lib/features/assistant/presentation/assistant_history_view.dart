import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../design_system/design_system.dart';
import '../data/assistant_history_store.dart';

class AgentHistoryView extends ConsumerWidget {
  const AgentHistoryView({
    super.key,
    required this.activeThreadId,
    required this.error,
    required this.onSelect,
    required this.onDelete,
    required this.onClearAll,
    required this.onStartNew,
  });

  final String? activeThreadId;
  final String? error;
  final ValueChanged<String> onSelect;
  final ValueChanged<AssistantThreadSummary> onDelete;
  final VoidCallback onClearAll;
  final VoidCallback onStartNew;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threadsAsync = ref.watch(assistantThreadsProvider);
    final nowLocal = ref.watch(clockProvider).nowUtc().toLocal();
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    return threadsAsync.when(
      loading: () => const Center(
        child: FormaDelayedReveal(child: Text('Opening history...')),
      ),
      error: (_, _) => Center(
        child: FormaStatus(
          kind: FormaStatusKind.error,
          message: 'Could not open chat history.',
          action: FormaButton(
            label: 'Retry',
            secondary: true,
            onPressed: () => ref.invalidate(assistantThreadsProvider),
          ),
        ),
      ),
      data: (threads) {
        if (threads.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('No chats yet', style: t.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    'Your conversations with the assistant will appear here — stored only on this device.',
                    style: t.bodyMedium?.copyWith(color: p.secondary),
                  ),
                  const SizedBox(height: 20),
                  FormaButton(
                    label: 'Start a chat',
                    secondary: true,
                    onPressed: onStartNew,
                  ),
                ],
              ),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            if (error != null) ...[
              Text(error!, style: TextStyle(fontSize: 14, color: p.errorText)),
              const SizedBox(height: 12),
            ],
            for (final thread in threads) ...[
              _HistoryThreadCard(
                thread: thread,
                active: thread.id == activeThreadId,
                dateLabel: _formatThreadDate(thread.updatedAt, nowLocal),
                onTap: () => onSelect(thread.id),
                onDelete: () => onDelete(thread),
              ),
              const SizedBox(height: FormaTokens.islandGap),
            ],
            const SizedBox(height: 4),
            Text(
              'Chats stay strictly on this device and are excluded from backups.',
              style: t.bodySmall?.copyWith(color: p.secondary),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onClearAll,
                style: TextButton.styleFrom(foregroundColor: p.errorText),
                child: const Text('Clear all'),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HistoryThreadCard extends StatelessWidget {
  const _HistoryThreadCard({
    required this.thread,
    required this.active,
    required this.dateLabel,
    required this.onTap,
    required this.onDelete,
  });

  final AssistantThreadSummary thread;
  final bool active;
  final String dateLabel;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    return Material(
      color: active ? p.tint : p.inset,
      borderRadius: BorderRadius.circular(FormaTokens.islandRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(FormaTokens.islandRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            dateLabel,
                            style: t.bodySmall?.copyWith(color: p.secondary),
                          ),
                        ),
                        if (active) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: p.surface,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Open',
                              style: t.labelSmall?.copyWith(
                                color: p.accentText,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      thread.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall,
                    ),
                    if (thread.preview.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        thread.preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(color: p.secondary),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete "${thread.title}"',
                onPressed: onDelete,
                style: IconButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  fixedSize: const Size(44, 44),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: FormaIcon(
                  FormaSymbol.trash,
                  color: p.secondary,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatThreadDate(String iso, DateTime nowLocal) {
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return '';
  final targetDay = DateTime(dt.year, dt.month, dt.day);
  final today = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
  final yesterday = DateTime(nowLocal.year, nowLocal.month, nowLocal.day - 1);
  if (targetDay == today) return 'Today';
  if (targetDay == yesterday) return 'Yesterday';
  return '${formaShortMonths[dt.month]} ${dt.day}';
}
