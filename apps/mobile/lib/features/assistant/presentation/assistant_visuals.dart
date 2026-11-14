part of 'assistant_sheet.dart';

class _EmptyAgent extends StatelessWidget {
  const _EmptyAgent({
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
    final p = FormaPalette.of(context), t = Theme.of(context).textTheme;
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
  AnimationController? _controller;
  String _visibleText = '';
  int _maxTarget = 0;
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
    final eased = _curve.transform(ctrl.value.clamp(0.0, 1.0));
    final target = math.max(_maxTarget, (widget.text.length * eased).ceil());
    if (target <= _maxTarget && _visibleText.isNotEmpty) return;
    _maxTarget = target;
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

class _AgentHistoryView extends ConsumerWidget {
  const _AgentHistoryView({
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

class _VoicePanel extends StatelessWidget {
  const _VoicePanel({required this.value, required this.onCancel});
  final VoiceCaptureState value;
  final VoidCallback onCancel;
  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          color: p.tint,
          borderRadius: BorderRadius.circular(FormaTokens.tileRadius),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (value.phase == VoicePhase.listening)
                  const _ListeningWave()
                else
                  const _Wave(),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    switch (value.phase) {
                      VoicePhase.starting => 'Starting microphone...',
                      VoicePhase.finishing => 'Finishing recording...',
                      VoicePhase.transcribing => 'Transcribing speech...',
                      _ => 'Listening',
                    },
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: p.accentText),
                  ),
                ),
                IconButton(
                  tooltip: 'Cancel recording',
                  onPressed: onCancel,
                  icon: const FormaIcon(FormaSymbol.clear),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value.text.isNotEmpty
                  ? value.text
                  : value.phase == VoicePhase.transcribing
                  ? 'Formatting text. You can review it before sending.'
                  : 'Speak now. You can review the transcript before sending.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _reviewAction(BuildContext context, AgentItem item) async {
  FocusScope.of(context).unfocus();
  if (item.result?['photo_food'] != null &&
      item.result?['status'] == 'awaiting_confirmation') {
    await Navigator.of(context).push<void>(
      FormaPageRoute(
        builder: (_) => AssistantPhotoReview(item: item),
        fullscreenDialog: true,
      ),
    );
    return;
  }
  final wasPending = item.result?['status'] == 'awaiting_confirmation';
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    sheetAnimationStyle: FormaMotion.overlayStyle(context),
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final state = ref.watch(agentControllerProvider);
        final current =
            state.items
                .where((i) => i.operationId == item.operationId)
                .firstOrNull ??
            item;
        if (wasPending &&
            current.result?['status'] != 'awaiting_confirmation') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted && Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          });
        }
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .85,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ResultCard(
                    item: current,
                    enabled: !state.busy,
                    expanded: true,
                  ),
                  if (state.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        state.error!,
                        style: TextStyle(
                          color: FormaPalette.of(context).errorText,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  FormaButton(
                    label: 'Back to chat',
                    secondary: true,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
