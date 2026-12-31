import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'action_group.dart';
import 'buttons.dart';
import 'scroll_behavior.dart';
import 'tokens.dart';

class FormaDialog extends StatelessWidget {
  const FormaDialog({
    required this.title,
    required this.child,
    required this.actions,
    super.key,
  });

  final String title;
  final Widget child, actions;

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    return Dialog(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(FormaTokens.islandRadius),
        side: BorderSide(color: palette.overlayHairline, width: 0.75),
      ),
      child: SizedBox(
        width: (MediaQuery.sizeOf(context).width - 40).clamp(0, 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 16),
              child,
              const SizedBox(height: 24),
              actions,
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool?> showFormaConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Delete',
  String cancelLabel = 'Cancel',
  bool destructive = true,
}) => showDialog<bool>(
  context: context,
  animationStyle: FormaMotion.overlayStyle(
    context,
    duration: FormaMotion.message,
  ),
  builder: (context) => FormaDialog(
    title: title,
    actions: FormaActionGroup(
      labels: [cancelLabel, confirmLabel],
      children: [
        FormaButton(
          label: cancelLabel,
          secondary: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        FormaButton(
          label: confirmLabel,
          destructive: destructive,
          secondary: destructive,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    ),
    child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
  ),
);

Future<T?> showFormaSheet<T>({
  required BuildContext context,
  required String title,
  required Widget child,
  Widget? action,
  Key? bodyKey,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  useSafeArea: true,
  sheetAnimationStyle: FormaMotion.overlayStyle(context),
  builder: (context) =>
      FormaSheetBody(key: bodyKey, title: title, action: action, child: child),
);

class FormaSheetBody extends StatelessWidget {
  const FormaSheetBody({
    required this.title,
    required this.child,
    this.action,
    super.key,
  });

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: LayoutBuilder(
      builder: (context, outer) => Padding(
        padding: EdgeInsets.only(
          bottom: math.min(
            MediaQuery.viewInsetsOf(context).bottom,
            outer.maxHeight,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, space) {
            final bottom = math.min(24.0, space.maxHeight * .1);
            final gap = math.min(
              FormaTokens.islandPadding,
              space.maxHeight * .1,
            );
            return Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          const SizedBox(height: FormaTokens.islandPadding),
                          child,
                        ],
                      ),
                    ),
                  ),
                  if (action != null) ...[
                    SizedBox(height: gap),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight:
                            math.max(0, space.maxHeight - bottom - gap) * .45,
                      ),
                      child: ScrollConfiguration(
                        behavior: const FormaScrollBehavior(fadeEdges: false),
                        child: SingleChildScrollView(
                          child: SizedBox(
                            width: double.infinity,
                            child: action!,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}
