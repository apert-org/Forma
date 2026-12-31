import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'buttons.dart';
import 'icons.dart';
import 'page_motion.dart';
import 'progress.dart';
import 'tokens.dart';

/// Atmospheric radial glow for entry and onboarding surfaces.
class _FormaAmbientCanvas extends StatelessWidget {
  const _FormaAmbientCanvas({required this.child, this.intensity = 1.0});

  final Widget child;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: ExcludeSemantics(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.88),
                  radius: 0.92,
                  colors: [
                    FormaTokens.accent.withValues(
                      alpha: (isDark ? 0.14 : 0.10) * intensity,
                    ),
                    FormaTokens.accent.withValues(
                      alpha: (isDark ? 0.04 : 0.03) * intensity,
                    ),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Adaptive vector Forma brand mark for light and dark themes.
class FormaBrandMark extends StatelessWidget {
  const FormaBrandMark({this.size = 32, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: SvgPicture.asset(
        isDark
            ? 'assets/branding/logo-dark.svg'
            : 'assets/branding/logo-light.svg',
        width: size,
        height: size,
        fit: BoxFit.contain,
      ),
    );
  }
}

class FormaEntryFade extends StatelessWidget {
  const FormaEntryFade({
    required this.animation,
    required this.child,
    this.lift = 0,
    super.key,
  });

  final Animation<double> animation;
  final Widget child;
  final double lift;

  @override
  Widget build(BuildContext context) {
    final progress = MediaQuery.disableAnimationsOf(context)
        ? const AlwaysStoppedAnimation(1.0)
        : animation.drive(CurveTween(curve: Curves.easeInOutCubic));
    final palette = FormaPalette.of(context);
    return AnimatedBuilder(
      animation: progress,
      child: child,
      builder: (context, child) => ColoredBox(
        color: palette.background,
        child: IgnorePointer(
          ignoring: progress.value == 0,
          child: FadeTransition(
            opacity: progress,
            child: Transform.translate(
              offset: Offset(0, lift * (1 - progress.value)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// A replacement route may arrive with its Navigator animation completed.
class FormaEntryReveal extends StatefulWidget {
  const FormaEntryReveal({required this.child, super.key});

  final Widget child;

  @override
  State<FormaEntryReveal> createState() => _FormaEntryRevealState();
}

class _FormaEntryRevealState extends State<FormaEntryReveal>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: FormaMotion.entry,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FormaEntryFade(animation: _controller, lift: 14, child: widget.child);
}

/// Shared layout frame for the onboarding questionnaire.
/// Space and type carry the hierarchy; the keyboard reduces the scroll viewport.
class FormaEntryFrame extends StatelessWidget {
  const FormaEntryFrame({
    required this.child,
    this.footer,
    this.onBack,
    this.caption,
    this.progress,
    this.contentKey,
    super.key,
  });
  final Widget child;
  final Widget? footer;
  final VoidCallback? onBack;
  final String? caption;
  final double? progress;
  final Object? contentKey;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return Scaffold(
      backgroundColor: p.background,
      body: _FormaAmbientCanvas(
        intensity: progress == null && onBack == null ? 1.15 : 0.65,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            if (onBack != null) ...[
                              FormaIconButton(
                                symbol: FormaSymbol.back,
                                tooltip: 'Back',
                                tonal: false,
                                onPressed: onBack,
                              ),
                              const SizedBox(width: 8),
                            ] else ...[
                              const FormaBrandMark(size: 32),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: Text(
                                'Forma',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(letterSpacing: -.5),
                              ),
                            ),
                            if (caption != null) ...[
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: p.inset,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: p.hairline,
                                    width: 0.5,
                                  ),
                                ),
                                child: Text(
                                  caption!,
                                  textAlign: TextAlign.right,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: p.secondary,
                                        fontFeatures: FormaText.figures,
                                      ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (progress != null) ...[
                          const SizedBox(height: 16),
                          FormaProgressBar(
                            value: progress!,
                            label: caption != null
                                ? 'Step $caption'
                                : 'Progress',
                            height: 3,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child: FormaDepthSwitcher(
                      duration: const Duration(milliseconds: 360),
                      reverseDuration: const Duration(milliseconds: 160),
                      slide: true,
                      child: KeyedSubtree(
                        key: ValueKey(contentKey),
                        child: LayoutBuilder(
                          builder: (context, constraints) =>
                              SingleChildScrollView(
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 28,
                                    ),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: child,
                                    ),
                                  ),
                                ),
                              ),
                        ),
                      ),
                    ),
                  ),
                  if (footer != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight:
                              ((MediaQuery.sizeOf(context).height -
                                          MediaQuery.viewInsetsOf(context)
                                              .bottom -
                                          MediaQuery.paddingOf(context)
                                              .vertical) *
                                      .4)
                                  .clamp(80, double.infinity),
                        ),
                        child: SingleChildScrollView(
                          child: SizedBox(
                            width: double.infinity,
                            child: footer,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FormaEntryHeading extends StatelessWidget {
  const FormaEntryHeading(this.title, this.subtitle, {super.key});
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        header: true,
        child: Text(
          title,
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            fontSize: 38,
            height: 1.12,
            letterSpacing: -1.4,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      const SizedBox(height: 16),
      Text(
        subtitle,
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(color: FormaPalette.of(context).secondary, height: 1.5),
      ),
    ],
  );
}
