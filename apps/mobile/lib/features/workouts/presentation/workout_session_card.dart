import 'package:flutter/material.dart';

import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/tokens.dart';
import '../domain/workout_plan.dart';

/// Shared day/active summary; the detailed exercise list stays on Workouts.
class WorkoutSessionCard extends StatelessWidget {
  const WorkoutSessionCard({
    required this.template,
    required this.status,
    required this.onAction,
    this.blockedReason,
    this.active = false,
    this.busy = false,
    this.onDetails,
    this.menu,
    this.details,
    super.key,
  });
  final SessionTemplate template;
  final String status;
  final String? blockedReason;
  final Widget? menu, details;
  final bool active, busy;
  final VoidCallback? onAction, onDetails;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;
    final count = template.exercises.fold<int>(0, (n, e) => n + e.sets.length);
    return FormaCard(
      onTap: onDetails,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  status,
                  style: text.bodySmall?.copyWith(
                    color: active ? palette.accentText : palette.secondary,
                    fontWeight: active ? FontWeight.w600 : null,
                  ),
                ),
              ),
              ?menu,
            ],
          ),
          const SizedBox(height: 8),
          Text(template.title, style: text.titleLarge),
          const SizedBox(height: 8),
          Text(
            '${exerciseCount(template.exercises.length)} · ${setCount(count)}',
            style: text.bodySmall,
          ),
          if (details != null) ...[const SizedBox(height: 12), details!],
          if (onAction != null) ...[
            const SizedBox(height: 16),
            FormaButton(
              label: active ? 'Resume' : 'Start',
              secondary: !active,
              leading: const FormaIcon(FormaSymbol.play),
              loading: busy,
              onPressed: onAction,
            ),
          ] else if (blockedReason != null) ...[
            const SizedBox(height: 12),
            Text(
              blockedReason!,
              style: text.bodySmall?.copyWith(color: palette.secondary),
            ),
          ] else if (onDetails != null) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Summary',
                  style: text.bodySmall?.copyWith(
                    color: palette.accentText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                FormaIcon(
                  FormaSymbol.next,
                  size: 16,
                  color: palette.accentText,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
