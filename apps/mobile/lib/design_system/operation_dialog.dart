import 'package:flutter/material.dart';

import 'action_group.dart';
import 'components.dart' show FormaButton;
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
  Widget build(BuildContext context) => Dialog(
    backgroundColor: FormaPalette.of(context).surface,
    surfaceTintColor: Colors.transparent,
    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(FormaTokens.islandRadius),
      side: BorderSide(
        color: FormaPalette.of(context).overlayHairline,
        width: 0.75,
      ),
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
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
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

/// Keeps confirmation, progress and retry in one mounted dialog.
class FormaOperationDialog extends StatefulWidget {
  const FormaOperationDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.errorMessage,
    this.onConfirm,
    this.fallbackLabel,
    this.onFallback,
    this.confirmationCheckboxLabel,
    this.destructive = false,
    this.cancelLabel = 'Cancel',
    this.confirmKey,
    this.cancelKey,
    super.key,
  });
  final String title, message, confirmLabel, cancelLabel, errorMessage;
  final Future<void> Function()? onConfirm;
  final String? fallbackLabel;
  final Future<void> Function()? onFallback;
  final String? confirmationCheckboxLabel;
  final bool destructive;
  final Key? confirmKey, cancelKey;
  @override
  State<FormaOperationDialog> createState() => _FormaOperationDialogState();
}

class _FormaOperationDialogState extends State<FormaOperationDialog> {
  bool busy = false;
  bool _confirmed = false;
  String? error;
  Future<void> _execute(Future<void> Function()? action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action?.call();
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) setState(() => error = widget.errorMessage);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final hasFallback =
        error != null &&
        widget.fallbackLabel != null &&
        widget.onFallback != null;
    final canConfirm =
        !busy && (widget.confirmationCheckboxLabel == null || _confirmed);
    final confirmLabel = hasFallback ? 'Retry' : widget.confirmLabel;
    final confirmDestructive = hasFallback ? false : widget.destructive;
    return PopScope(
      canPop: !busy,
      child: FormaDialog(
        title: widget.title,
        actions: FormaActionGroup(
          labels: [widget.cancelLabel, confirmLabel],
          children: [
            FormaButton(
              key: widget.cancelKey,
              label: widget.cancelLabel,
              secondary: true,
              onPressed: busy ? null : () => Navigator.of(context).pop(false),
            ),
            FormaButton(
              key: widget.confirmKey,
              label: confirmLabel,
              secondary: confirmDestructive || hasFallback,
              destructive: confirmDestructive,
              loading: busy,
              onPressed: canConfirm ? () => _execute(widget.onConfirm) : null,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.message, style: Theme.of(context).textTheme.bodyMedium),
            if (widget.confirmationCheckboxLabel != null) ...[
              const SizedBox(height: 16),
              Semantics(
                checked: _confirmed,
                button: true,
                label: widget.confirmationCheckboxLabel,
                child: InkWell(
                  borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
                  onTap: busy
                      ? null
                      : () => setState(() => _confirmed = !_confirmed),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 2,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: FormaMotion.duration(
                            context,
                            FormaMotion.press,
                          ),
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: _confirmed
                                ? (widget.destructive
                                      ? FormaTokens.error
                                      : FormaTokens.accent)
                                : p.inset,
                            borderRadius: BorderRadius.circular(
                              FormaTokens.checkboxRadius,
                            ),
                            border: Border.all(
                              color: _confirmed
                                  ? Colors.transparent
                                  : p.overlayHairline,
                              width: 1,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: _confirmed
                              ? CustomPaint(
                                  size: const Size(12, 10),
                                  painter: _CheckmarkPainter(
                                    widget.destructive
                                        ? Colors.white
                                        : FormaTokens.onAccent,
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.confirmationCheckboxLabel!,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: p.text),
                          ),
                        ),
                      ],
                    ),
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
              if (hasFallback) ...[
                const SizedBox(height: 12),
                FormaButton(
                  label: widget.fallbackLabel!,
                  secondary: true,
                  destructive: widget.destructive,
                  onPressed: busy ? null : () => _execute(widget.onFallback),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _CheckmarkPainter extends CustomPainter {
  const _CheckmarkPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * 0.12, size.height * 0.52)
      ..lineTo(size.width * 0.42, size.height * 0.85)
      ..lineTo(size.width * 0.9, size.height * 0.15);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CheckmarkPainter oldDelegate) =>
      color != oldDelegate.color;
}
