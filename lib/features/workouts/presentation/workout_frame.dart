import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';

String displayDay(String day) {
  final parsed = DateTime.tryParse(day);
  if (parsed == null) return day;
  return '${formaShortMonths[parsed.month]} ${parsed.day}, ${parsed.year}';
}

Widget gap() => const SizedBox(height: FormaTokens.islandGap);

class WorkoutFrame extends StatelessWidget {
  const WorkoutFrame({
    required this.title,
    required this.children,
    this.action,
    this.compact = false,
    this.headerAction,
    this.onBack,
    this.scrollController,
    super.key,
  });
  final String title;
  final List<Widget> children;
  final Widget? action, headerAction;
  final bool compact;
  final VoidCallback? onBack;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      title: title,
      compact: compact,
      headerAction: headerAction,
      bottomAction: action,
      onBack:
          onBack ??
          () => context.canPop()
              ? Navigator.of(context).maybePop()
              : context.go('/workouts'),
      body: SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(
          FormaTokens.screenPadding,
          8,
          FormaTokens.screenPadding,
          FormaTokens.screenPadding + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[children[i], gap()],
          ],
        ),
      ),
    );
  }
}
