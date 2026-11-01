import 'package:flutter/material.dart';

import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/tokens.dart';
import '../domain/workout_plan.dart';
import 'catalog_pages.dart';
import 'workout_session_card.dart';

class WorkoutAction extends StatelessWidget {
  const WorkoutAction({
    required this.label,
    required this.symbol,
    required this.onPressed,
    this.selected = false,
    super.key,
  });
  final String label;
  final FormaSymbol symbol;
  final VoidCallback? onPressed;
  final bool selected;
  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final wideRow = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    return Semantics(
      toggled: selected,
      child: FormaPress(
        enabled: onPressed != null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(FormaTokens.tileRadius),
            boxShadow: p.islandShadow,
          ),
          child: Material(
            color: selected ? FormaTokens.accent : p.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(FormaTokens.tileRadius),
              side: selected
                  ? BorderSide.none
                  : BorderSide(color: p.hairline, width: 0.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: wideRow ? 16 : 4,
                  vertical: 16,
                ),
                child: wideRow
                    ? Row(
                        children: [
                          FormaIcon(
                            symbol,
                            size: 23,
                            color: selected
                                ? FormaTokens.onAccent
                                : p.accentText,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              label,
                              textHeightBehavior: FormaText.height,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? FormaTokens.onAccent
                                    : p.secondary,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          FormaIcon(
                            symbol,
                            size: 23,
                            color: selected
                                ? FormaTokens.onAccent
                                : p.accentText,
                          ),
                          const SizedBox(height: 7),
                          Text(
                            label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? FormaTokens.onAccent
                                  : p.secondary,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WorkoutDayPlan extends StatefulWidget {
  const WorkoutDayPlan({
    required this.template,
    required this.status,
    required this.onStart,
    this.blockedReason,
    this.onMenu,
    this.headerAction,
    this.onDetails,
    this.menuItems,
    this.onMenuItemSelected,
    super.key,
  });
  final SessionTemplate template;
  final String status;
  final String? blockedReason;
  final VoidCallback? onStart, onMenu, onDetails;
  final Widget? headerAction;
  final List<FormaMenuItem<String>>? menuItems;
  final ValueChanged<String>? onMenuItemSelected;

  @override
  State<WorkoutDayPlan> createState() => _WorkoutDayPlanState();
}

class _WorkoutDayPlanState extends State<WorkoutDayPlan> {
  static const _collapsedLimit = 4;
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final total = widget.template.exercises.length;
    final canCollapse = total > _collapsedLimit;
    final visible = canCollapse && !expanded
        ? _collapsedLimit
        : widget.template.exercises.length;

    return WorkoutSessionCard(
      template: widget.template,
      status: widget.status,
      onAction: widget.onStart,
      blockedReason: widget.blockedReason,
      onDetails: widget.onDetails,
      menu:
          widget.headerAction ??
          (widget.menuItems != null && widget.onMenuItemSelected != null
              ? FormaPopupMenuButton<String>(
                  tooltip: 'Workout actions',
                  items: widget.menuItems!,
                  onSelected: widget.onMenuItemSelected!,
                )
              : widget.onMenu == null
              ? null
              : FormaIconButton(
                  symbol: FormaSymbol.more,
                  tooltip: 'Workout actions',
                  onPressed: widget.onMenu,
                )),
      details: FormaAnimatedSize(
        alignment: Alignment.topCenter,
        duration: FormaMotion.duration(context, FormaMotion.press),
        curve: FormaMotion.curve,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < visible; i++)
              PlanExerciseRow(
                prescription: widget.template.exercises[i],
                index: i,
              ),
            if (canCollapse)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FormaPress(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(
                        FormaTokens.chipRadius,
                      ),
                      onTap: () => setState(() => expanded = !expanded),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Text(
                          expanded
                              ? 'Collapse'
                              : '${exerciseCount(total - _collapsedLimit)} more',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: p.accentText,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class PlanExerciseRow extends StatelessWidget {
  const PlanExerciseRow({
    required this.prescription,
    required this.index,
    this.trailing,
    this.onTap,
    super.key,
  });
  final Prescription prescription;
  final int index;
  final Widget? trailing;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context), e = prescription;
    final summaries = e.sets.map((s) => s.summary(e.exercise.kind)).toSet();
    return FormaPress(
      child: InkWell(
        borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
        onTap: onTap ?? () => showWorkoutExercise(context, e.exercise),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.inset,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.secondary,
                    fontFeatures: FormaText.figures,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.exercise.name,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${setCount(e.sets.length)} · ${summaries.length == 1 ? summaries.single : 'Mixed targets'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              trailing ??
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: FormaIcon(FormaSymbol.next, size: 18),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A continuous calendar: selecting a day recenters it without a week switcher.
class WorkoutDayStrip extends StatelessWidget {
  const WorkoutDayStrip({
    required this.selected,
    required this.enabled,
    required this.dayBuilder,
    required this.onToday,
    required this.today,
    super.key,
  });

  final DateTime selected;
  final DateTime today;
  final VoidCallback onToday;
  final bool enabled;
  final Widget Function(DateTime) dayBuilder;

  @override
  Widget build(BuildContext context) => FormaDayStrip(
    stripKey: const ValueKey('workout-day-strip'),
    selected: selected,
    enabled: enabled,
    dayBuilder: dayBuilder,
    onToday: onToday,
    today: today,
  );
}
