import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../core/time/clock.dart';
import '../../../design_system/design_system.dart';
import '../application/ai_settings_provider.dart';
import '../application/assistant_provider.dart';
import '../application/voice_capture.dart';
import '../data/assistant_history_store.dart';
import '../data/food_photo_input.dart';
import '../domain/assistant.dart';
import 'assistant_composer.dart';
import 'assistant_consent.dart';
import 'assistant_history_view.dart';
import 'assistant_messages.dart';
import 'assistant_result_card.dart';
import 'assistant_voice_panel.dart';

export 'assistant_composer.dart' show AgentComposer;
export 'assistant_messages.dart' show markdownSafePrefix;

Future<void> showAssistant(
  BuildContext context, {
  String? prompt,
  bool voice = false,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: false,
  sheetAnimationStyle: FormaMotion.overlayStyle(context),
  builder: (context) =>
      AssistantSheet(initialPrompt: prompt, startWithVoice: voice),
);

final agentSuggestionsProvider = FutureProvider<List<String>>((ref) async {
  final tools = await ref.watch(assistantToolsProvider.future);
  final day = diaryDate(ref.watch(clockProvider).nowUtc().toLocal());
  final data = await tools.execute('suggestions', 'read_day', {'date': day});
  final suggestions = <String>[];
  final protein = data['nutrition']['remaining']['protein_g'] as num?;
  if (protein != null &&
      protein > 0 &&
      data['nutrition']['has_food_records'] == true) {
    suggestions.add('How much protein do I have left?');
  }
  if ((data['planned_workouts'] as List).isNotEmpty ||
      (data['completed_workouts'] as List).isNotEmpty) {
    suggestions.add('What should I eat after my workout?');
  }
  if ((data['planned_workouts'] as List).isNotEmpty) {
    suggestions.add('What is today\'s workout?');
  }
  if (suggestions.length < 3) {
    final parsedDay = parseDay(day);
    final start = diaryDate(
      DateTime.utc(parsedDay.year, parsedDay.month, parsedDay.day - 6),
    );
    final period = await tools.execute('suggestions', 'read_period', {
      'start': start,
      'end': day,
    });
    if ((period['nutrition_days_recorded'] as int) >= 3 ||
        (period['workouts']['completed'] as int) > 0) {
      suggestions.add('How did my week go?');
    }
  }
  return suggestions.take(3).toList();
}, retry: (_, _) => null);

class AssistantSheet extends ConsumerStatefulWidget {
  const AssistantSheet({
    super.key,
    this.initialPrompt,
    this.startWithVoice = false,
  });

  final String? initialPrompt;
  final bool startWithVoice;

  @override
  ConsumerState<AssistantSheet> createState() => _AssistantSheetState();
}

class _AssistantSheetState extends ConsumerState<AssistantSheet>
    with WidgetsBindingObserver {
  late final TextEditingController input;
  final focus = FocusNode();
  final scroll = ScrollController();
  Animation<double>? entrance;
  bool focused = false;
  String? entryError;
  bool foreground = true;
  bool expanded = false;
  bool awayFromBottom = false;
  bool pickingPhoto = false;
  bool showingHistory = false;
  bool _sending = false;
  bool _checkingConsent = false;
  bool _autoFollow = true;
  bool _followRunning = false;
  final Set<String> _completedRevealKeys = <String>{};
  final Set<String> _completedEntranceKeys = <String>{};
  late int initialItemCount;
  late final VoiceCapture voice;

  String _itemKey(String? threadId, int index) =>
      '${threadId ?? 'draft'}:$index';

  void _markAllCompleted(String? threadId, int count) {
    for (var i = 0; i < count; i++) {
      final key = _itemKey(threadId, i);
      _completedRevealKeys.add(key);
      _completedEntranceKeys.add(key);
    }
  }

  void _pruneCompleted(String? threadId, int count) {
    final prefix = '${threadId ?? 'draft'}:';
    bool shouldRemove(String key) {
      if (!key.startsWith(prefix)) return false;
      final index = int.tryParse(key.substring(prefix.length));
      return index != null && index >= count;
    }

    _completedRevealKeys.removeWhere(shouldRemove);
    _completedEntranceKeys.removeWhere(shouldRemove);
  }

  @override
  void initState() {
    super.initState();
    final initialState = ref.read(agentControllerProvider);
    initialItemCount = initialState.items.length;
    _markAllCompleted(initialState.threadId, initialItemCount);
    WidgetsBinding.instance.addObserver(this);
    scroll.addListener(() {
      final away = scroll.hasClients && scroll.position.extentAfter > 120;
      if (away) {
        _autoFollow = false;
      }
      if (mounted && away != awayFromBottom) {
        setState(() => awayFromBottom = away);
      }
    });
    voice = VoiceCapture(ref.read(voiceInputProvider))
      ..addListener(_voiceChanged);
    ref.invalidate(agentSuggestionsProvider);
    input = TextEditingController(
      text: widget.initialPrompt ?? initialState.draft,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    entrance ??= ModalRoute.of(context)?.animation;
    if (entrance == null || entrance!.status == AnimationStatus.completed) {
      _focus();
    } else {
      entrance!.removeStatusListener(_animation);
      entrance!.addStatusListener(_animation);
    }
  }

  void _animation(AnimationStatus status) {
    if (status == AnimationStatus.completed) _focus();
  }

  void _focus() {
    if (focused) return;
    focused = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (widget.startWithVoice) {
          unawaited(_toggleVoice());
        } else if (widget.initialPrompt != null) {
          focus.requestFocus();
        }
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    voice.removeListener(_voiceChanged);
    voice.dispose();
    entrance?.removeStatusListener(_animation);
    input.dispose();
    focus.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _voiceChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      foreground = false;
      unawaited(voice.cancel());
    } else if (state == AppLifecycleState.resumed) {
      foreground = true;
    }
  }

  Future<bool> _ensureConsent() async {
    if (_checkingConsent) return false;
    _checkingConsent = true;
    try {
      return await ensureAgentConsent(context, ref);
    } finally {
      _checkingConsent = false;
    }
  }

  void _openAiSettings() {
    unawaited(voice.cancel());
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      Navigator.of(context).pop();
      router.push('/settings/ai');
    } else {
      context.push('/settings/ai');
    }
  }

  Future<void> _send([String? explicitText]) async {
    if (_sending || voice.value.active) return;
    final state = ref.read(agentControllerProvider);
    if (state.busy || state.retryable) return;
    _sending = true;
    if (mounted) setState(() => entryError = null);
    try {
      final settings = await ref.read(aiSettingsProvider.future);
      if (!mounted) return;
      if (!settings.isConfigured) {
        setState(
          () => entryError = const AgentFailure('not_configured').message,
        );
        return;
      }
      if (await _ensureConsent() && mounted) {
        final rawText = explicitText ?? input.text;
        final sendArg =
            rawText.trim().isEmpty &&
                ref.read(agentControllerProvider).photo != null
            ? null
            : rawText;
        await ref.read(agentControllerProvider.notifier).send(sendArg);
        if (mounted &&
            explicitText == null &&
            ref.read(agentControllerProvider).error == null) {
          input.clear();
        }
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => entryError =
              'Could not send your message. Please reopen the assistant.',
        );
      }
    } finally {
      _sending = false;
    }
  }

  Future<void> _toggleVoice() async {
    if (mounted) setState(() => entryError = null);
    final aiSettings = ref.read(aiSettingsProvider);
    if (aiSettings.hasValue && !aiSettings.value!.isConfigured) {
      return;
    }
    if (voice.value.phase == VoicePhase.finishing) {
      return;
    }
    if (voice.value.active) {
      await voice.stop();
      return;
    }
    final agent = ref.read(agentControllerProvider);
    if (agent.busy || agent.retryable || _sending) return;
    try {
      if (!await _ensureConsent() || !mounted || !foreground) return;
      final existing = input.text;
      focus.unfocus();
      await voice.start(
        ensureCurrent: () {},
        onReady: (text) {
          if (!mounted) return;
          final combined = [
            existing.trim(),
            text,
          ].where((t) => t.isNotEmpty).join(' ');
          input.value = TextEditingValue(
            text: combined,
            selection: TextSelection.collapsed(offset: combined.length),
          );
          focus.requestFocus();
        },
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => entryError =
              'Could not start voice input. You can continue by typing.',
        );
      }
    }
  }

  int _scrollRequest = 0;

  void _followReveal() {
    if (_followRunning || !mounted || awayFromBottom || !_autoFollow) return;
    _followRunning = true;
    WidgetsBinding.instance.addPostFrameCallback(_stepFollowReveal);
  }

  void _stepFollowReveal(Duration _) {
    if (!mounted || awayFromBottom || !_autoFollow || !scroll.hasClients) {
      _followRunning = false;
      return;
    }
    final maxExtent = scroll.position.maxScrollExtent;
    final remaining = maxExtent - scroll.offset;
    if (remaining <= 0.5) {
      if (remaining > 0) {
        scroll.jumpTo(maxExtent);
      }
      _followRunning = false;
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      scroll.jumpTo(maxExtent);
      _followRunning = false;
      return;
    }
    final step = math.min(remaining, math.max(1.0, remaining * 0.24));
    scroll.jumpTo(scroll.offset + step);
    WidgetsBinding.instance.addPostFrameCallback(_stepFollowReveal);
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _autoFollow = false;
      _scrollRequest++;
    } else if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null) {
      final delta = notification.scrollDelta ?? 0;
      if (delta < 0) {
        _autoFollow = false;
        _scrollRequest++;
      } else if (delta > 0 && notification.metrics.extentAfter <= 24) {
        _autoFollow = true;
      }
    } else if (notification is UserScrollNotification &&
        notification.direction == ScrollDirection.forward) {
      _autoFollow = false;
      _scrollRequest++;
    } else if (notification is ScrollEndNotification &&
        notification.metrics.extentAfter <= 24 &&
        !awayFromBottom) {
      _autoFollow = true;
    }
    return false;
  }

  void _toLatest({bool immediate = false}) {
    _autoFollow = true;
    final request = ++_scrollRequest;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      for (var attempt = 0; attempt < 4; attempt++) {
        if (!mounted || !scroll.hasClients || request != _scrollRequest) return;
        final target = scroll.position.maxScrollExtent;
        if (immediate || MediaQuery.disableAnimationsOf(context)) {
          scroll.jumpTo(target);
        } else {
          await scroll.animateTo(
            target,
            duration: FormaMotion.message,
            curve: FormaMotion.curve,
          );
        }
        if (!mounted || !scroll.hasClients || request != _scrollRequest) return;
        WidgetsBinding.instance.ensureVisualUpdate();
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted ||
            !scroll.hasClients ||
            request != _scrollRequest ||
            scroll.position.extentAfter < 1) {
          return;
        }
      }
    });
  }

  Future<void> _pickPhoto() async {
    final state = ref.read(agentControllerProvider);
    if (state.busy ||
        _sending ||
        state.retryable ||
        voice.value.active ||
        pickingPhoto) {
      return;
    }
    setState(() {
      pickingPhoto = true;
      entryError = null;
    });
    focus.unfocus();
    try {
      final camera = await showModalBottomSheet<bool>(
        context: context,
        useSafeArea: true,
        showDragHandle: true,
        sheetAnimationStyle: FormaMotion.overlayStyle(context),
        builder: (context) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Food photo',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Pick a photo and send it to the assistant. You can edit foods and weights before saving.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                FormaButton(
                  label: 'Take photo',
                  onPressed: () => Navigator.pop(context, true),
                ),
                const SizedBox(height: 8),
                FormaButton(
                  label: 'Choose from gallery',
                  secondary: true,
                  onPressed: () => Navigator.pop(context, false),
                ),
              ],
            ),
          ),
        ),
      );
      if (camera == null || !mounted) return;
      final photo = await ref.read(foodPhotoInputProvider).pick(camera: camera);
      if (!mounted || photo == null) return;
      ref.read(agentControllerProvider.notifier).attachPhoto(photo);
    } catch (e) {
      if (mounted) {
        setState(
          () => entryError = e is AgentFailure ? e.message : 'Could not open the photo. Check permissions or choose another image.',
        );
      }
    } finally {
      if (mounted) setState(() => pickingPhoto = false);
    }
  }

  Future<void> _startNewDialog(
    List<AgentItem> pending,
    AgentState state,
  ) async {
    if (state.busy) return;
    focus.unfocus();
    await voice.cancel();
    if (!mounted) return;
    final needsConfirm =
        pending.isNotEmpty ||
        input.text.trim().isNotEmpty ||
        state.photo != null;
    if (needsConfirm) {
      final discard = await showFormaConfirmDialog(
        context: context,
        title: 'Start a new chat?',
        message: 'Your current chat stays in history, while any unsent draft and unconfirmed proposals will be cleared.',
        confirmLabel: 'Start new',
        destructive: false,
      );
      if (discard != true || !mounted) return;
    }
    input.clear();
    ref.read(agentControllerProvider.notifier).startNewThread();
    setState(() {
      showingHistory = false;
      entryError = null;
    });
  }

  Future<void> _openHistoryThread(String threadId) async {
    try {
      await ref.read(agentControllerProvider.notifier).openThread(threadId);
      if (mounted) {
        input.clear();
        setState(() {
          showingHistory = false;
          entryError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => entryError = 'Could not open this chat. Please try again.',
        );
      }
    }
  }

  Future<void> _deleteHistoryThread(AssistantThreadSummary thread) async {
    final confirm = await showFormaConfirmDialog(
      context: context,
      title: 'Delete chat?',
      message:
          'The chat "${thread.title}" will be removed from this device. Your diary records stay intact.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirm != true || !mounted) return;
    try {
      await ref.read(agentControllerProvider.notifier).deleteThread(thread.id);
    } catch (_) {
      if (mounted) {
        setState(
          () => entryError = 'Could not delete this chat. Please try again.',
        );
      }
    }
  }

  Future<void> _clearAllHistory() async {
    final confirm = await showFormaConfirmDialog(
      context: context,
      title: 'Clear chat history?',
      message: 'All saved chats and attached photos will be removed from this device. Your diary records stay intact.',
      confirmLabel: 'Clear',
      destructive: true,
    );
    if (confirm != true || !mounted) return;
    try {
      await ref.read(agentControllerProvider.notifier).clearHistory();
      if (mounted) {
        input.clear();
        setState(() {
          showingHistory = false;
          entryError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => entryError = 'Could not clear history. Please try again.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(activeProfileProvider, (previous, next) {
      if (previous?.value?.id != next.value?.id) {
        unawaited(voice.cancel());
        if (mounted && showingHistory) {
          setState(() => showingHistory = false);
        }
      }
    });
    final state = ref.watch(agentControllerProvider);
    final aiSettingsAsync = ref.watch(aiSettingsProvider);
    final aiSettings = aiSettingsAsync.value;
    final notConfigured =
        aiSettingsAsync.hasValue && aiSettings?.isConfigured == false;
    final p = FormaPalette.of(context);

    ref.listen(agentControllerProvider, (previous, next) {
      final prevLen = previous?.items.length ?? 0;
      if (previous?.threadId != next.threadId) {
        _completedRevealKeys.clear();
        _completedEntranceKeys.clear();
        initialItemCount = next.items.length;
        _markAllCompleted(next.threadId, next.items.length);
        awayFromBottom = false;
        _autoFollow = true;
        _toLatest(immediate: true);
      } else if (next.items.isEmpty) {
        initialItemCount = 0;
        _completedRevealKeys.clear();
        _completedEntranceKeys.clear();
        _autoFollow = true;
      } else if (next.items.length < prevLen) {
        initialItemCount = math.min(initialItemCount, next.items.length);
        _pruneCompleted(next.threadId, next.items.length);
      } else if (next.items.length - prevLen > 3) {
        initialItemCount = next.items.length;
        _markAllCompleted(next.threadId, next.items.length);
      } else if (next.items.length > prevLen) {
        _markAllCompleted(next.threadId, prevLen);
      }
      // Sync controller-driven draft updates (e.g. restored draft after error).
      if (previous?.draft != next.draft &&
          next.draft.isNotEmpty &&
          input.text != next.draft) {
        input.value = TextEditingValue(
          text: next.draft,
          selection: TextSelection.collapsed(offset: next.draft.length),
        );
      }
      final newItems = next.items.length != prevLen;
      final lastItem = next.items.isNotEmpty ? next.items.last : null;
      final sent = newItems && lastItem != null && lastItem.role == 'user';
      final lastWillReveal =
          newItems &&
          lastItem != null &&
          lastItem.role == 'assistant' &&
          lastItem.result == null &&
          next.items.length - 1 >= initialItemCount &&
          !MediaQuery.disableAnimationsOf(context);
      if (sent) {
        _autoFollow = true;
        _toLatest();
      } else if (newItems && !awayFromBottom && _autoFollow) {
        if (lastWillReveal) {
          _followReveal();
        } else {
          _toLatest();
        }
      }
    });

    final pending = state.items
        .where(
          (i) =>
              i.result?['status'] == 'awaiting_confirmation' &&
              i.operationId != null,
        )
        .toList();
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final enabled =
        !state.busy && !state.retryable && !voice.value.active && !pickingPhoto;
    final canCompose = enabled && !notConfigured;
    final headerButtonStyle = IconButton.styleFrom(
      minimumSize: const Size(44, 44),
      fixedSize: const Size(44, 44),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = math.max(
          0.0,
          math.min(
            expanded
                ? constraints.maxHeight
                : MediaQuery.sizeOf(context).height * .92,
            constraints.maxHeight - keyboard,
          ),
        );
        final room = math.max(
          0.0,
          available - MediaQuery.paddingOf(context).bottom - 28,
        );
        return Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: AnimatedContainer(
            duration: keyboard > 0 || MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : FormaMotion.message,
            curve: FormaMotion.curve,
            height: available,
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: room * .27),
                          child: SingleChildScrollView(
                            child: showingHistory
                                ? _buildHistoryHeader(
                                    headerButtonStyle,
                                    pending,
                                    state,
                                  )
                                : _buildChatHeader(
                                    headerButtonStyle,
                                    pending,
                                    state,
                                  ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: showingHistory
                              ? AgentHistoryView(
                                  activeThreadId: state.threadId,
                                  error: entryError,
                                  onSelect: _openHistoryThread,
                                  onDelete: _deleteHistoryThread,
                                  onClearAll: _clearAllHistory,
                                  onStartNew: () =>
                                      _startNewDialog(pending, state),
                                )
                              : _buildMessageList(state, canCompose),
                        ),
                        if (!showingHistory)
                          ConstrainedBox(
                            constraints: BoxConstraints(maxHeight: room * .52),
                            child: SingleChildScrollView(
                              reverse: true,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (pending.isNotEmpty && awayFromBottom)
                                    _buildPendingBanner(pending, state, p),
                                  if (state.error != null ||
                                      entryError != null ||
                                      voice.value.error != null)
                                    _buildErrorBanner(state, p),
                                  if (voice.value.active)
                                    AssistantVoicePanel(
                                      value: voice.value,
                                      onCancel: () => voice.cancel(),
                                    ),
                                  if (state.photo != null)
                                    _buildPhotoPreview(state, enabled),
                                  if (notConfigured) _buildSetupCard(p),
                                  AssistantInputBar(
                                    input: input,
                                    focusNode: focus,
                                    busy: state.busy,
                                    retryable: state.retryable,
                                    pickingPhoto: pickingPhoto,
                                    notConfigured: notConfigured,
                                    hasPhoto: state.photo != null,
                                    activity: state.activity,
                                    voiceState: voice.value,
                                    onPickPhoto: _pickPhoto,
                                    onToggleVoice: _toggleVoice,
                                    onSend: () => unawaited(_send()),
                                  ),
                                ],
                              ),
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
      },
    );
  }

  Widget _buildHistoryHeader(
    ButtonStyle headerButtonStyle,
    List<AgentItem> pending,
    AgentState state,
  ) => Row(
    children: [
      IconButton(
        tooltip: 'Back to chat',
        style: headerButtonStyle,
        onPressed: () => setState(() => showingHistory = false),
        icon: const FormaIcon(FormaSymbol.back, size: 20),
      ),
      const SizedBox(width: 4),
      Expanded(
        child: Text(
          'Chat history',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      IconButton(
        tooltip: 'New chat',
        style: headerButtonStyle,
        onPressed: state.busy ? null : () => _startNewDialog(pending, state),
        icon: const FormaIcon(FormaSymbol.compose, size: 20),
      ),
      IconButton(
        tooltip: 'Close assistant',
        style: headerButtonStyle,
        onPressed: () {
          unawaited(voice.cancel());
          Navigator.of(context).pop();
        },
        icon: const FormaIcon(FormaSymbol.down),
      ),
    ],
  );

  Widget _buildChatHeader(
    ButtonStyle headerButtonStyle,
    List<AgentItem> pending,
    AgentState state,
  ) => Row(
    children: [
      Expanded(
        child: Text(
          'Forma Assistant',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      IconButton(
        tooltip: 'AI settings',
        style: headerButtonStyle,
        onPressed: _openAiSettings,
        icon: const FormaIcon(FormaSymbol.settings, size: 20),
      ),
      IconButton(
        tooltip: 'Chat history',
        style: headerButtonStyle,
        onPressed: state.busy
            ? null
            : () async {
                focus.unfocus();
                await voice.cancel();
                if (mounted) {
                  _markAllCompleted(state.threadId, state.items.length);
                  setState(() {
                    showingHistory = true;
                    entryError = null;
                  });
                }
              },
        icon: const FormaIcon(FormaSymbol.history, size: 20),
      ),
      if (state.items.isNotEmpty)
        IconButton(
          tooltip: 'New chat',
          style: headerButtonStyle,
          onPressed: state.busy ? null : () => _startNewDialog(pending, state),
          icon: const FormaIcon(FormaSymbol.compose, size: 20),
        ),
      IconButton(
        tooltip: expanded ? 'Exit full screen' : 'Full screen',
        style: headerButtonStyle,
        onPressed: () => setState(() => expanded = !expanded),
        icon: FormaIcon(expanded ? FormaSymbol.collapse : FormaSymbol.expand),
      ),
      IconButton(
        tooltip: 'Close assistant',
        style: headerButtonStyle,
        onPressed: () {
          unawaited(voice.cancel());
          Navigator.of(context).pop();
        },
        icon: const FormaIcon(FormaSymbol.down),
      ),
    ],
  );

  Widget _buildMessageList(AgentState state, bool canCompose) => Stack(
    children: [
      Positioned.fill(
        child: NotificationListener<ScrollNotification>(
          onNotification: _handleScrollNotification,
          child: state.items.isEmpty
              ? SingleChildScrollView(
                  controller: scroll,
                  padding: const EdgeInsets.only(bottom: 16),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: EmptyAgent(
                    suggestions:
                        ref.watch(agentSuggestionsProvider).value ?? const [],
                    onPrompt: (text) {
                      focus.unfocus();
                      unawaited(_send(text));
                    },
                    onFillPrompt: (text) {
                      input.value = TextEditingValue(
                        text: text,
                        selection: TextSelection.collapsed(offset: text.length),
                      );
                      focus.requestFocus();
                    },
                    onPhoto: _pickPhoto,
                    enabled: canCompose,
                  ),
                )
              : ListView.builder(
                  controller: scroll,
                  padding: const EdgeInsets.only(bottom: 16),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: state.items.length,
                  itemBuilder: (context, i) {
                    final key = _itemKey(state.threadId, i);
                    final item = state.items[i];
                    final shouldReveal =
                        i >= initialItemCount &&
                        !_completedRevealKeys.contains(key);
                    final shouldEnter =
                        i >= initialItemCount &&
                        !_completedEntranceKeys.contains(key);
                    final isAssistantProse =
                        item.result == null && item.role != 'user';
                    return MessageEntrance(
                      key: ValueKey(key),
                      animate: shouldEnter,
                      slide: !isAssistantProse,
                      onComplete: () => _completedEntranceKeys.add(key),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: item.result != null
                            ? AssistantResultCard(
                                item: item,
                                enabled: !state.busy && !state.retryable,
                              )
                            : AssistantMessageBubble(
                                item: item,
                                animate: shouldReveal,
                                onRevealProgress: _followReveal,
                                onRevealComplete: () =>
                                    _completedRevealKeys.add(key),
                              ),
                      ),
                    );
                  },
                ),
        ),
      ),
      if (awayFromBottom && state.items.isNotEmpty)
        Positioned(
          bottom: 8,
          right: 0,
          child: IconButton.filledTonal(
            tooltip: 'Jump to latest message',
            onPressed: _toLatest,
            icon: const FormaIcon(FormaSymbol.arrowDown),
          ),
        ),
    ],
  );

  Widget _buildPendingBanner(
    List<AgentItem> pending,
    AgentState state,
    FormaPalette p,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: p.tint,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
        side: BorderSide(color: p.hairline, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: !state.busy && !voice.value.active
            ? () {
                if (pending.last.result?['photo_food'] != null) {
                  unawaited(reviewPhotoFoodAction(context, pending.last));
                } else {
                  _toLatest();
                }
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              FormaIcon(FormaSymbol.checklist, color: p.accentText, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  pending.length == 1
                      ? 'Review: ${assistantCardTitle(pending.last.result)}'
                      : 'Pending review: ${pending.length} · open',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const FormaIcon(FormaSymbol.next, size: 20),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildErrorBanner(AgentState state, FormaPalette p) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            state.error ?? entryError ?? voice.value.error!,
            style: TextStyle(fontSize: 14, color: p.errorText),
          ),
          if (state.retryable)
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () => ref
                              .read(agentControllerProvider.notifier)
                              .retry(),
                    child: const Text('Retry'),
                  ),
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () => ref
                              .read(agentControllerProvider.notifier)
                              .dismissError(),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  Widget _buildPhotoPreview(AgentState state, bool enabled) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          child: Image.memory(
            state.photo!.bytes,
            width: 64,
            height: 64,
            fit: BoxFit.cover,
            semanticLabel: 'Attached food photo',
            errorBuilder: (_, _, _) => const SizedBox(
              width: 64,
              height: 64,
              child: Center(child: FormaIcon(FormaSymbol.photo)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(child: Text('Photo ready to send')),
        IconButton(
          tooltip: 'Remove photo',
          onPressed: enabled
              ? () =>
                    ref.read(agentControllerProvider.notifier).attachPhoto(null)
              : null,
          icon: const FormaIcon(FormaSymbol.clear),
        ),
      ],
    ),
  );

  Widget _buildSetupCard(FormaPalette p) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: FormaIsland(
      wash: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Set up AI Assistant',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Add your own API key (DeepSeek or OpenRouter) or connect any OpenAI-compatible or local server. Keys stay exclusively on this device.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: p.secondary),
          ),
          const SizedBox(height: 12),
          FormaButton(
            key: const ValueKey('assistant-configure-ai-btn'),
            label: 'Configure AI Assistant',
            compact: true,
            onPressed: _openAiSettings,
          ),
        ],
      ),
    ),
  );
}
