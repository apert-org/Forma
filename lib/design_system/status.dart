import 'package:flutter/material.dart';

import 'async_feedback.dart';
import 'icons.dart';
import 'scroll_behavior.dart';
import 'surfaces.dart';
import 'tokens.dart';

enum FormaStatusKind { empty, loading, error }

class FormaStatus extends StatelessWidget {
  const FormaStatus({
    required this.kind,
    required this.message,
    this.action,
    this.symbol,
    super.key,
  });

  final FormaStatusKind kind;
  final String message;
  final Widget? action;
  final FormaSymbol? symbol;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final isError = kind == FormaStatusKind.error;
    final isLoading = kind == FormaStatusKind.loading;
    final Widget leading = isLoading
        ? Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: p.tint, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++)
                  Container(
                    width: 4,
                    height: 4,
                    margin: EdgeInsets.only(left: i == 0 ? 0 : 3),
                    decoration: BoxDecoration(
                      color: p.accentText.withValues(alpha: 0.35 + i * 0.3),
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          )
        : Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isError
                  ? FormaTokens.error.withValues(alpha: .14)
                  : p.inset,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: FormaIcon(
              symbol ?? FormaSymbol.info,
              size: 18,
              color: isError ? p.errorText : p.secondary,
            ),
          );
    final inner = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isLoading)
          Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: p.secondary),
                ),
              ),
            ],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: p.text),
                  ),
                ),
              ),
            ],
          ),
        if (action != null) ...[
          const SizedBox(height: FormaTokens.islandGap),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  (MediaQuery.sizeOf(context).height -
                          MediaQuery.viewInsetsOf(context).bottom -
                          MediaQuery.paddingOf(context).vertical)
                      .clamp(0, double.infinity) *
                  .45,
            ),
            child: ScrollConfiguration(
              behavior: const FormaScrollBehavior(fadeEdges: false),
              child: SingleChildScrollView(
                child: SizedBox(width: double.infinity, child: action!),
              ),
            ),
          ),
        ],
      ],
    );
    final content = Semantics(
      liveRegion: kind != FormaStatusKind.empty,
      child: isError
          ? Container(
              padding: const EdgeInsets.all(FormaTokens.islandPadding),
              decoration: BoxDecoration(
                color: Color.alphaBlend(
                  FormaTokens.error.withValues(alpha: .08),
                  p.surface,
                ),
                borderRadius: BorderRadius.circular(FormaTokens.islandRadius),
                border: Border.all(
                  color: FormaTokens.error.withValues(alpha: .22),
                  width: 0.75,
                ),
                boxShadow: p.islandShadow,
              ),
              child: inner,
            )
          : FormaIsland(child: inner),
    );
    return isLoading ? FormaDelayedReveal(child: content) : content;
  }
}
