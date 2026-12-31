import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../../../design_system/design_system.dart';
import '../domain/assistant.dart';

class EmptyAgent extends StatelessWidget {
  const EmptyAgent({
    super.key,
    required this.suggestions,
    required this.onPrompt,
    required this.onFillPrompt,
    required this.onPhoto,
    required this.enabled,
  });

  final List<String> suggestions;
  final ValueChanged<String> onPrompt;
  final ValueChanged<String> onFillPrompt;
  final VoidCallback onPhoto;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    final actions = [
      (FormaSymbol.camera, 'Identify food', onPhoto),
      (
        FormaSymbol.search,
        'Look up nutrition',
        () => onFillPrompt('Find nutrition per 100g for '),
      ),
      (
        FormaSymbol.workouts,
        'Build a workout plan',
        () => onPrompt(
          'Help me build a workout program. First ask about my goals, experience, days, and equipment.',
        ),
      ),
      (
        FormaSymbol.progress,
        'Review my day',
        () =>
            onPrompt('Review my day from my diaries: nutrition and workouts.'),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('How can I help?', style: t.headlineMedium),
          const SizedBox(height: 10),
          Text(
            'Ask about your nutrition, look up a food, or pick a quick action.',
            style: t.bodyMedium?.copyWith(color: p.secondary),
          ),
          const SizedBox(height: 22),
          for (final action in actions)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FormaButton(
                label: action.$2,
                leading: FormaIcon(action.$1, color: p.accentText),
                secondary: true,
                onPressed: enabled ? action.$3 : null,
              ),
            ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Ideas for today',
              style: t.labelMedium?.copyWith(color: p.secondary),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final suggestion in suggestions)
                  FormaPress(
                    enabled: enabled,
                    child: Material(
                      color: p.inset,
                      shape: StadiumBorder(
                        side: BorderSide(color: p.hairline, width: 0.5),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: enabled ? () => onPrompt(suggestion) : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Text(
                            suggestion,
                            style: t.bodySmall?.copyWith(
                              color: enabled ? p.text : p.secondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class MessageEntrance extends StatefulWidget {
  const MessageEntrance({
    super.key,
    required this.animate,
    required this.child,
    this.slide = true,
    this.onComplete,
  });

  final bool animate;
  final bool slide;
  final VoidCallback? onComplete;
  final Widget child;

  @override
  State<MessageEntrance> createState() => _MessageEntranceState();
}

class _MessageEntranceState extends State<MessageEntrance>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: FormaMotion.message,
  );
  bool started = false;
  bool notified = false;

  void _notifyComplete() {
    if (notified) return;
    notified = true;
    widget.onComplete?.call();
  }

  @override
  void initState() {
    super.initState();
    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _notifyComplete();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      controller.value = 1;
      _notifyComplete();
    } else if (!started) {
      controller.forward();
    }
    started = true;
  }

  @override
  void dispose() {
    if (started) {
      _notifyComplete();
    }
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    child: widget.child,
    builder: (context, child) {
      final value = FormaMotion.curve.transform(controller.value);
      final faded = Opacity(opacity: value, child: child);
      if (!widget.slide) return faded;
      return Transform.translate(
        offset: Offset(0, 8 * (1 - value)),
        child: faded,
      );
    },
  );
}

class AssistantMessageBubble extends StatelessWidget {
  const AssistantMessageBubble({
    super.key,
    required this.item,
    this.animate = false,
    this.onRevealProgress,
    this.onRevealComplete,
  });

  final AgentItem item;
  final bool animate;
  final VoidCallback? onRevealProgress;
  final VoidCallback? onRevealComplete;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final user = item.role == 'user';
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: user ? .88 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: user ? p.tint : Colors.transparent,
            borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          ),
          child: Padding(
            padding: user
                ? const EdgeInsets.symmetric(horizontal: 15, vertical: 10)
                : EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.photo != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        FormaTokens.fieldRadius,
                      ),
                      child: Image.memory(
                        item.photo!.bytes,
                        height: 150,
                        fit: BoxFit.cover,
                        semanticLabel: 'Food photo',
                        errorBuilder: (_, _, _) => const SizedBox(
                          height: 48,
                          child: Center(child: FormaIcon(FormaSymbol.photo)),
                        ),
                      ),
                    ),
                  ),
                if (user)
                  SelectableText(
                    item.text,
                    style: Theme.of(context).textTheme.bodyMedium,
                  )
                else
                  _SmoothAgentMarkdown(
                    text: item.text,
                    animate: animate,
                    onProgress: onRevealProgress,
                    onComplete: onRevealComplete,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Returns a markdown-safe prefix of [text] near [targetLength] without
/// splitting surrogate pairs, words, or leaving unclosed inline/link syntax.
String markdownSafePrefix(String text, int targetLength) {
  if (targetLength <= 0) return '';
  if (targetLength >= text.length) return text;

  var cut = targetLength;
  if (cut > 0 && cut < text.length) {
    final prev = text.codeUnitAt(cut - 1);
    final next = text.codeUnitAt(cut);
    if (prev >= 0xD800 && prev <= 0xDBFF && next >= 0xDC00 && next <= 0xDFFF) {
      cut--;
    }
  }
  if (cut <= 0) return '';

  if (cut < text.length && !RegExp(r'\s').hasMatch(text[cut])) {
    final back = text.lastIndexOf(RegExp(r'\s'), cut - 1);
    if (back > (cut * 0.6).floor()) {
      cut = back + 1;
    }
  }

  var prefix = text.substring(0, cut);

  final unclosedLink = RegExp(r'\[([^\[\]\n]+)\]\([^)\n]*$').firstMatch(prefix);
  if (unclosedLink != null) {
    prefix = prefix.substring(0, unclosedLink.start) + unclosedLink.group(1)!;
  } else {
    final openUrl = RegExp(r'\[([^\[\]\n]+)\]\($').firstMatch(prefix);
    if (openUrl != null) {
      prefix = prefix.substring(0, openUrl.start) + openUrl.group(1)!;
    } else {
      prefix = prefix.replaceFirst(RegExp(r'\[[^\]\n]*$'), '');
    }
  }

  prefix = prefix.replaceFirst(
    RegExp(r'(?:^|\n)(?:#{1,6}|[-*+>]|\d+\.)\s*$'),
    '',
  );

  if (prefix.isEmpty) return '';

  final fenceCount = RegExp(r'```').allMatches(prefix).length;
  final inFence = fenceCount.isOdd;
  if (!inFence) {
    final tickCount = '`'.allMatches(prefix).length;
    if (tickCount.isOdd) {
      if (RegExp(r'`\s*$').hasMatch(prefix)) {
        prefix = prefix.replaceFirst(RegExp(r'`\s*$'), '');
      } else {
        prefix = '${prefix.replaceFirst(RegExp(r'[ \t]+$'), '')}`';
      }
    }
    final boldCount = '**'.allMatches(prefix).length;
    if (boldCount.isOdd) {
      if (RegExp(r'\*\*\s*$').hasMatch(prefix)) {
        prefix = prefix.replaceFirst(RegExp(r'\*\*\s*$'), '');
      } else {
        prefix = '${prefix.replaceFirst(RegExp(r'[ \t]+$'), '')}**';
      }
    }
  } else {
    prefix = '$prefix\n```';
  }

  return prefix;
}

class _AgentMarkdown extends StatelessWidget {
  const _AgentMarkdown({required this.text, this.selectable = true});

  final String text;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    return MarkdownBody(
      data: text,
      selectable: selectable,
      shrinkWrap: true,
      // Model output cannot trigger network requests or read local images.
      imageBuilder: (uri, title, alt) =>
          Text(alt ?? 'Image', style: t.bodySmall),
      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
        p: t.bodyMedium?.copyWith(height: 1.65),
        h1: t.titleLarge?.copyWith(height: 1.35),
        h2: t.titleMedium?.copyWith(height: 1.4),
        h3: t.titleSmall?.copyWith(height: 1.4),
        strong: const TextStyle(fontWeight: FontWeight.w700),
        a: TextStyle(color: p.accentText, decoration: TextDecoration.underline),
        listBullet: t.bodyMedium,
        blockSpacing: 12,
        listIndent: 20,
        blockquote: t.bodyMedium?.copyWith(color: p.secondary),
        blockquoteDecoration: BoxDecoration(
          color: p.inset,
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
        ),
        blockquotePadding: const EdgeInsets.all(12),
        code: t.bodySmall?.copyWith(
          fontFamily: 'monospace',
          backgroundColor: p.inset,
        ),
        codeblockDecoration: BoxDecoration(
          color: p.inset,
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
        ),
        codeblockPadding: const EdgeInsets.all(12),
        tableHead: t.bodySmall?.copyWith(fontWeight: FontWeight.w700),
        tableBody: t.bodySmall,
        tableBorder: TableBorder.all(color: p.track, width: .5),
        tableCellsPadding: const EdgeInsets.all(8),
      ),
    );
  }
}

class _MonotonicHeight extends SingleChildRenderObjectWidget {
  const _MonotonicHeight({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMonotonicHeight();
}

class _RenderMonotonicHeight extends RenderProxyBox {
  double _maxHeight = 0;

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    c.layout(constraints, parentUsesSize: true);
    _maxHeight = math.max(_maxHeight, c.size.height);
    size = constraints.constrain(Size(c.size.width, _maxHeight));
  }
}

class _SmoothAgentMarkdown extends StatefulWidget {
  const _SmoothAgentMarkdown({
    required this.text,
    required this.animate,
    this.onProgress,
    this.onComplete,
  });

  final String text;
  final bool animate;
  final VoidCallback? onProgress;
  final VoidCallback? onComplete;

  @override
  State<_SmoothAgentMarkdown> createState() => _SmoothAgentMarkdownState();
}

class _SmoothAgentMarkdownState extends State<_SmoothAgentMarkdown>
    with SingleTickerProviderStateMixin {
  static const _curve = Curves.easeOutCubic;
  static const _reparseInterval = Duration(milliseconds: 55);

  AnimationController? _controller;
  String _visibleText = '';
  int _maxTarget = 0;
  Duration? _lastReparseAt;
  bool _done = false;
  bool _notifiedComplete = false;

  void _notifyComplete() {
    if (_notifiedComplete) return;
    _notifiedComplete = true;
    widget.onComplete?.call();
  }

  @override
  void initState() {
    super.initState();
    _visibleText = widget.animate ? '' : widget.text;
    _done = !widget.animate;
    if (_done) _notifyComplete();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant _SmoothAgentMarkdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _controller?.dispose();
      _controller = null;
      _maxTarget = 0;
      _lastReparseAt = null;
      _notifiedComplete = false;
      _done = !widget.animate;
      _visibleText = _done ? widget.text : '';
      _syncController();
    } else if (!widget.animate && !_done) {
      _controller?.stop();
      _done = true;
      _visibleText = widget.text;
      _notifyComplete();
    }
  }

  void _syncController() {
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (!widget.animate || reduced || widget.text.isEmpty) {
      _controller?.stop();
      _visibleText = widget.text;
      _done = true;
      _notifyComplete();
      return;
    }
    if (_done || _controller != null) return;
    final ms = (340 + widget.text.length * 2.1).round().clamp(450, 1850);
    _controller =
        AnimationController(
            vsync: this,
            duration: Duration(milliseconds: ms),
          )
          ..addListener(_onTick)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed && mounted) {
              setState(() {
                _done = true;
                _visibleText = widget.text;
              });
              _notifyComplete();
              widget.onProgress?.call();
            }
          })
          ..forward();
  }

  void _onTick() {
    final ctrl = _controller;
    if (ctrl == null || !mounted) return;
    final elapsed = ctrl.lastElapsedDuration;
    if (elapsed != null &&
        _lastReparseAt != null &&
        elapsed - _lastReparseAt! < _reparseInterval &&
        ctrl.value < 1.0) {
      return;
    }
    final eased = _curve.transform(ctrl.value.clamp(0.0, 1.0));
    final target = math.max(_maxTarget, (widget.text.length * eased).ceil());
    if (target <= _maxTarget && _visibleText.isNotEmpty) return;
    _maxTarget = target;
    _lastReparseAt = elapsed;
    final next = markdownSafePrefix(widget.text, target);
    if (next.isNotEmpty && next != _visibleText) {
      setState(() => _visibleText = next);
      widget.onProgress?.call();
    }
  }

  @override
  void dispose() {
    if (_controller != null || !_done) {
      _notifyComplete();
    }
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) {
      return _AgentMarkdown(text: widget.text, selectable: true);
    }
    final shown = _visibleText.isEmpty
        ? markdownSafePrefix(widget.text, 1)
        : _visibleText;
    final progress = _controller?.value ?? 1.0;
    final tailAlpha = (0.4 + 0.6 * progress).clamp(0.4, 1.0);
    return _MonotonicHeight(
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white,
            Colors.white,
            Colors.white.withValues(alpha: tailAlpha),
          ],
          stops: const [0.0, 0.86, 1.0],
        ).createShader(bounds),
        child: _AgentMarkdown(text: shown, selectable: false),
      ),
    );
  }
}
