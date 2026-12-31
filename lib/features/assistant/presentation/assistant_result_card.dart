import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../application/assistant_provider.dart';
import '../domain/assistant.dart';
import 'assistant_photo_review.dart';

/// Safely extracts a display title from a persisted result card map.
String assistantCardTitle(AgentJson? result, {String fallback = 'Review'}) {
  final card = result?['card'];
  if (card is Map && card['title'] is String) {
    final title = (card['title'] as String).trim();
    if (title.isNotEmpty) return title;
  }
  return fallback;
}

class AssistantResultCard extends ConsumerStatefulWidget {
  const AssistantResultCard({
    super.key,
    required this.item,
    required this.enabled,
    this.expanded = false,
  });

  final AgentItem item;
  final bool enabled;
  final bool expanded;

  @override
  ConsumerState<AssistantResultCard> createState() =>
      _AssistantResultCardState();
}

class _AssistantResultCardState extends ConsumerState<AssistantResultCard> {
  late bool _expanded = widget.expanded;

  double? _parseCardMacro(String? raw) {
    if (raw == null || raw == 'Unknown') return null;
    final cleaned = raw
        .replaceAll('kcal', '')
        .replaceAll('g', '')
        .replaceAll(',', '')
        .replaceAll('\u00a0', '')
        .replaceAll(' ', '')
        .trim();
    return double.tryParse(cleaned);
  }

  String _compactRowValue(String value) {
    final parts = value.split(' / ');
    if (parts.length < 2) return value;
    final first = parts.first.trim();
    if (first.isNotEmpty && parts.every((p) => p.trim() == first)) {
      return '${parts.length} × $first';
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    final r = widget.item.result;
    if (r == null) return const SizedBox.shrink();
    final rawCard = r['card'];
    if (rawCard is! Map) return const SizedBox.shrink();
    final title = rawCard['title'] is String
        ? rawCard['title'] as String
        : 'Result';
    final status = r['status'] is String ? r['status'] as String : null;
    final pending = status == 'awaiting_confirmation';
    final isPhotoFood = r['photo_food'] != null;
    final rawRows = rawCard['rows'];
    final rows = rawRows is List
        ? rawRows.whereType<Map<Object?, Object?>>().toList(growable: false)
        : const <Map<Object?, Object?>>[];

    double? kcal;
    double? protein;
    double? fat;
    double? carbs;
    var hasMacroRows = false;
    final regularRows = <(String, String)>[];
    for (final row in rows) {
      final label = row['label'] is String ? row['label'] as String : '';
      final value = row['value'] is String ? row['value'] as String : '';
      switch (label) {
        case 'Calories':
          hasMacroRows = true;
          kcal = _parseCardMacro(value);
        case 'Protein':
          hasMacroRows = true;
          protein = _parseCardMacro(value);
        case 'Fat':
          hasMacroRows = true;
          fat = _parseCardMacro(value);
        case 'Carbs':
          hasMacroRows = true;
          carbs = _parseCardMacro(value);
        default:
          if (label.isNotEmpty || value.isNotEmpty) {
            regularRows.add((label, value));
          }
      }
    }

    final showAll = widget.expanded || _expanded;
    final visibleRegular = showAll || regularRows.length <= 4
        ? regularRows
        : regularRows.take(4).toList();
    final hiddenCount = regularRows.length - visibleRegular.length;
    final actionLabel = r['action_label'] is String
        ? r['action_label'] as String
        : 'Confirm';
    final isDestructive = actionLabel.toLowerCase().contains('delete');

    final (badgeText, badgeColor, badgeBg) = switch (status) {
      'awaiting_confirmation' => ('Pending', p.accentText, p.tint),
      'confirmed' => ('Done', p.accentText, p.surface),
      'cancelled' || 'undone' => ('Cancelled', p.secondary, p.surface),
      _ => (null, p.secondary, p.surface),
    };

    return Container(
      decoration: BoxDecoration(
        color: p.inset,
        borderRadius: BorderRadius.circular(FormaTokens.tileRadius),
        border: Border.all(color: p.hairline, width: 0.5),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: t.titleSmall),
                ),
              ),
              if (badgeText != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.hairline, width: 0.5),
                  ),
                  child: Text(
                    badgeText,
                    style: t.labelSmall?.copyWith(
                      color: badgeColor,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          FormaAnimatedSize(
            duration: FormaMotion.duration(context, FormaMotion.message),
            curve: FormaMotion.curve,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final row in visibleRegular)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: FormaFactRow(
                      label: row.$1,
                      value: _compactRowValue(row.$2),
                    ),
                  ),
                if (hasMacroRows) ...[
                  if (visibleRegular.isNotEmpty) const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(
                        FormaTokens.fieldRadius,
                      ),
                      border: Border.all(color: p.hairline, width: 0.5),
                    ),
                    child: FormaMacroPanel(
                      compact: true,
                      kcal: kcal,
                      proteinG: protein,
                      fatG: fat,
                      carbsG: carbs,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!widget.expanded && regularRows.length > 4) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _expanded = !_expanded);
                },
                child: Text(_expanded ? 'Show less' : 'Show $hiddenCount more'),
              ),
            ),
          ],
          if (pending && widget.item.operationId != null) ...[
            const SizedBox(height: 12),
            if (isPhotoFood)
              FormaButton(
                label: r['action_label'] is String
                    ? r['action_label'] as String
                    : 'Review and save',
                onPressed: widget.enabled
                    ? () => reviewPhotoFoodAction(context, widget.item)
                    : null,
              )
            else
              FormaActionGroup(
                labels: [actionLabel, 'Cancel'],
                children: [
                  FormaButton(
                    label: actionLabel,
                    destructive: isDestructive,
                    secondary: isDestructive,
                    onInset: isDestructive,
                    onPressed: widget.enabled
                        ? () {
                            HapticFeedback.lightImpact();
                            ref
                                .read(agentControllerProvider.notifier)
                                .confirm(widget.item.operationId!, true);
                          }
                        : null,
                  ),
                  FormaButton(
                    label: 'Cancel',
                    secondary: true,
                    onInset: true,
                    onPressed: widget.enabled
                        ? () {
                            HapticFeedback.selectionClick();
                            ref
                                .read(agentControllerProvider.notifier)
                                .confirm(widget.item.operationId!, false);
                          }
                        : null,
                  ),
                ],
              ),
          ],
          if (r['undoable'] == true && widget.item.operationId != null) ...[
            const SizedBox(height: 10),
            FormaButton(
              label: 'Undo entry',
              secondary: true,
              onInset: true,
              onPressed: widget.enabled
                  ? () {
                      HapticFeedback.selectionClick();
                      ref
                          .read(agentControllerProvider.notifier)
                          .undo(widget.item.operationId!);
                    }
                  : null,
            ),
          ],
          if (status == 'cancelled' || status == 'undone') ...[
            const SizedBox(height: 8),
            Text(
              status == 'undone' ? 'Entry removed' : 'Changes cancelled',
              style: t.bodySmall?.copyWith(color: p.secondary),
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> reviewPhotoFoodAction(BuildContext context, AgentItem item) async {
  if (item.result?['photo_food'] == null ||
      item.result?['status'] != 'awaiting_confirmation') {
    return;
  }
  FocusScope.of(context).unfocus();
  await Navigator.of(context).push<void>(
    FormaPageRoute(
      builder: (_) => AssistantPhotoReview(item: item),
      fullscreenDialog: true,
    ),
  );
}
