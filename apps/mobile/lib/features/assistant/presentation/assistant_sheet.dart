import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/page_motion.dart';
import '../../../design_system/tokens.dart';
import '../../workouts/domain/workout_plan.dart';
import '../application/ai_settings_provider.dart';
import '../application/assistant_provider.dart';
import '../application/voice_capture.dart';
import '../data/assistant_history_store.dart';
import '../data/food_photo_input.dart';
import '../domain/assistant.dart';
import 'assistant_activity.dart';
import 'assistant_consent.dart';
import 'assistant_glow.dart';
import 'assistant_photo_review.dart';

part 'assistant_visuals.dart';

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

/// Entry pill shown on main screens so users can chat or open AI setup.
class AgentComposer extends ConsumerWidget {
  const AgentComposer({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isAgentEntryVisible(ref)) {
      return const SizedBox.shrink();
    }
    final p = FormaPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: FormaTokens.islandGap),
      child: FormaPress(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: p.islandShadow,
          ),
          child: Material(
            color: p.surface,
            shape: StadiumBorder(
              side: BorderSide(color: p.hairline, width: 0.5),
            ),
            child: Semantics(
              button: true,
              explicitChildNodes: true,
              label: 'Open AI Assistant',
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => showAssistant(context),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 58),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 7, 7, 7),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Ask or log something...',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: p.secondary,
                                ),
                            textHeightBehavior: FormaText.height,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Voice input',
                          onPressed: () => showAssistant(context, voice: true),
                          style: IconButton.styleFrom(
                            backgroundColor: p.tint,
                            minimumSize: const Size(44, 44),
                            fixedSize: const Size(44, 44),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: FormaIcon(
                            FormaSymbol.microphone,
                            color: p.accentText,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
      DateTime(parsedDay.year, parsedDay.month, parsedDay.day - 6),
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
  bool expanded = false,
      awayFromBottom = false,
      pickingPhoto = false,
      showingHistory = false;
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
      text: ref.read(agentControllerProvider).draft,
    );
    if (widget.initialPrompt != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          input.text = widget.initialPrompt!;
          ref.read(agentControllerProvider.notifier).draft(input.text);
        }
      });
    }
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

  bool _checkingConsent = false;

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

  Future<void> _send([String? text]) async {
    if (mounted) setState(() => entryError = null);
    if (voice.value.active) return;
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
        await ref.read(agentControllerProvider.notifier).send(text);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => entryError =
              'Could not send your message. Please reopen the assistant.',
        );
      }
    }
  }

  Future<void> _toggleVoice() async {
    if (mounted) setState(() => entryError = null);
    final aiSettings = ref.read(aiSettingsProvider);
    if (aiSettings.hasValue && !aiSettings.value!.isConfigured) {
      return;
    }
    if (voice.value.phase == VoicePhase.finishing ||
        voice.value.phase == VoicePhase.transcribing) {
      return;
    }
    if (voice.value.active) {
      await voice.stop();
      return;
    }
    final agent = ref.read(agentControllerProvider);
    if (agent.busy || agent.retryable) return;
    try {
      if (!await _ensureConsent() || !mounted || !foreground) return;
      final draft = ref.read(agentControllerProvider).draft;
      focus.unfocus();
      await voice.start(
        ensureCurrent: () {},
        onReady: (text) {
          if (!mounted) return;
          ref
              .read(agentControllerProvider.notifier)
              .draft([draft.trim(), text].where((t) => t.isNotEmpty).join(' '));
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
    if (state.busy || state.retryable || voice.value.active || pickingPhoto) {
      return;
    }
    focus.unfocus();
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
    setState(() {
      pickingPhoto = true;
      entryError = null;
    });
    try {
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
        state.draft.trim().isNotEmpty ||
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
      if (input.text != next.draft) {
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
                                ? Row(
                                    children: [
                                      IconButton(
                                        tooltip: 'Back to chat',
                                        style: headerButtonStyle,
                                        onPressed: () => setState(
                                          () => showingHistory = false,
                                        ),
                                        icon: const FormaIcon(
                                          FormaSymbol.back,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          'Chat history',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'New chat',
                                        style: headerButtonStyle,
                                        onPressed: state.busy
                                            ? null
                                            : () => _startNewDialog(
                                                pending,
                                                state,
                                              ),
                                        icon: const FormaIcon(
                                          FormaSymbol.compose,
                                          size: 20,
                                        ),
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
                                  )
                                : Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Forma Assistant',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'AI settings',
                                        style: headerButtonStyle,
                                        onPressed: _openAiSettings,
                                        icon: const FormaIcon(
                                          FormaSymbol.settings,
                                          size: 20,
                                        ),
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
                                                  _markAllCompleted(
                                                    state.threadId,
                                                    state.items.length,
                                                  );
                                                  setState(() {
                                                    showingHistory = true;
                                                    entryError = null;
                                                  });
                                                }
                                              },
                                        icon: const FormaIcon(
                                          FormaSymbol.history,
                                          size: 20,
                                        ),
                                      ),
                                      if (state.items.isNotEmpty)
                                        IconButton(
                                          tooltip: 'New chat',
                                          style: headerButtonStyle,
                                          onPressed: state.busy
                                              ? null
                                              : () => _startNewDialog(
                                                  pending,
                                                  state,
                                                ),
                                          icon: const FormaIcon(
                                            FormaSymbol.compose,
                                            size: 20,
                                          ),
                                        ),
                                      IconButton(
                                        tooltip: expanded
                                            ? 'Exit full screen'
                                            : 'Full screen',
                                        style: headerButtonStyle,
                                        onPressed: () => setState(
                                          () => expanded = !expanded,
                                        ),
                                        icon: FormaIcon(
                                          expanded
                                              ? FormaSymbol.collapse
                                              : FormaSymbol.expand,
                                        ),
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
                                  ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: showingHistory
                              ? _AgentHistoryView(
                                  activeThreadId: state.threadId,
                                  error: entryError,
                                  onSelect: _openHistoryThread,
                                  onDelete: _deleteHistoryThread,
                                  onClearAll: _clearAllHistory,
                                  onStartNew: () =>
                                      _startNewDialog(pending, state),
                                )
                              : Stack(
                                  children: [
                                    Positioned.fill(
                                      child: NotificationListener<ScrollNotification>(
                                        onNotification:
                                            _handleScrollNotification,
                                        child: ListView(
                                          controller: scroll,
                                          padding: const EdgeInsets.only(
                                            bottom: 16,
                                          ),
                                          keyboardDismissBehavior:
                                              ScrollViewKeyboardDismissBehavior
                                                  .onDrag,
                                          children: [
                                            if (state.items.isEmpty)
                                              _EmptyAgent(
                                                suggestions:
                                                    ref
                                                        .watch(
                                                          agentSuggestionsProvider,
                                                        )
                                                        .value ??
                                                    const [],
                                                onPrompt: (text) {
                                                  focus.unfocus();
                                                  unawaited(_send(text));
                                                },
                                                onFillPrompt: (text) {
                                                  input.text = text;
                                                  input.selection =
                                                      TextSelection.collapsed(
                                                        offset: text.length,
                                                      );
                                                  ref
                                                      .read(
                                                        agentControllerProvider
                                                            .notifier,
                                                      )
                                                      .draft(text);
                                                  focus.requestFocus();
                                                },
                                                onPhoto: _pickPhoto,
                                                enabled: canCompose,
                                              ),
                                            for (
                                              var i = 0;
                                              i < state.items.length;
                                              i++
                                            )
                                              Builder(
                                                builder: (context) {
                                                  final key = _itemKey(
                                                    state.threadId,
                                                    i,
                                                  );
                                                  final item = state.items[i];
                                                  final shouldReveal =
                                                      i >= initialItemCount &&
                                                      !_completedRevealKeys
                                                          .contains(key);
                                                  final shouldEnter =
                                                      i >= initialItemCount &&
                                                      !_completedEntranceKeys
                                                          .contains(key);
                                                  final isAssistantProse =
                                                      item.result == null &&
                                                      item.role != 'user';
                                                  return _MessageEntrance(
                                                    key: ValueKey(key),
                                                    animate: shouldEnter,
                                                    slide: !isAssistantProse,
                                                    onComplete: () =>
                                                        _completedEntranceKeys
                                                            .add(key),
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            bottom: 20,
                                                          ),
                                                      child: item.result != null
                                                          ? _ResultCard(
                                                              item: item,
                                                              enabled:
                                                                  !state.busy &&
                                                                  !state
                                                                      .retryable,
                                                            )
                                                          : _Message(
                                                              item: item,
                                                              animate:
                                                                  shouldReveal,
                                                              onRevealProgress:
                                                                  _followReveal,
                                                              onRevealComplete:
                                                                  () =>
                                                                      _completedRevealKeys
                                                                          .add(
                                                                            key,
                                                                          ),
                                                            ),
                                                    ),
                                                  );
                                                },
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (awayFromBottom &&
                                        state.items.isNotEmpty)
                                      Positioned(
                                        bottom: 8,
                                        right: 0,
                                        child: IconButton.filledTonal(
                                          tooltip: 'Jump to latest message',
                                          onPressed: _toLatest,
                                          icon: const FormaIcon(
                                            FormaSymbol.arrowDown,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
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
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Material(
                                        color: p.tint,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            FormaTokens.fieldRadius,
                                          ),
                                          side: BorderSide(
                                            color: p.hairline,
                                            width: 0.5,
                                          ),
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: InkWell(
                                          onTap:
                                              !state.busy && !voice.value.active
                                              ? () {
                                                  if (pending
                                                          .last
                                                          .result?['photo_food'] !=
                                                      null) {
                                                    _reviewAction(
                                                      context,
                                                      pending.last,
                                                    );
                                                  } else {
                                                    _toLatest();
                                                  }
                                                }
                                              : null,
                                          child: Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: Row(
                                              children: [
                                                FormaIcon(
                                                  FormaSymbol.checklist,
                                                  color: p.accentText,
                                                  size: 20,
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    pending.length == 1
                                                        ? 'Review: ${pending.last.result!['card']['title']}'
                                                        : 'Pending review: ${pending.length} · open',
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall,
                                                  ),
                                                ),
                                                const FormaIcon(
                                                  FormaSymbol.next,
                                                  size: 20,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (state.error != null ||
                                      entryError != null ||
                                      voice.value.error != null)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Semantics(
                                        liveRegion: true,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Text(
                                              state.error ??
                                                  entryError ??
                                                  voice.value.error!,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: p.errorText,
                                              ),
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
                                                                .read(
                                                                  agentControllerProvider
                                                                      .notifier,
                                                                )
                                                                .retry(),
                                                      child: const Text(
                                                        'Retry',
                                                      ),
                                                    ),
                                                    TextButton(
                                                      onPressed: state.busy
                                                          ? null
                                                          : () => ref
                                                                .read(
                                                                  agentControllerProvider
                                                                      .notifier,
                                                                )
                                                                .dismissError(),
                                                      child: const Text(
                                                        'Cancel',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  if (voice.value.active)
                                    _VoicePanel(
                                      value: voice.value,
                                      onCancel: () => voice.cancel(),
                                    ),
                                  if (state.photo != null)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              FormaTokens.fieldRadius,
                                            ),
                                            child: Image.memory(
                                              state.photo!.bytes,
                                              width: 64,
                                              height: 64,
                                              fit: BoxFit.cover,
                                              semanticLabel:
                                                  'Attached food photo',
                                              errorBuilder: (_, _, _) =>
                                                  const SizedBox(
                                                    width: 64,
                                                    height: 64,
                                                    child: Center(
                                                      child: FormaIcon(
                                                        FormaSymbol.photo,
                                                      ),
                                                    ),
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          const Expanded(
                                            child: Text('Photo ready to send'),
                                          ),
                                          IconButton(
                                            tooltip: 'Remove photo',
                                            onPressed: enabled
                                                ? () => ref
                                                      .read(
                                                        agentControllerProvider
                                                            .notifier,
                                                      )
                                                      .attachPhoto(null)
                                                : null,
                                            icon: const FormaIcon(
                                              FormaSymbol.clear,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (notConfigured)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      child: FormaIsland(
                                        wash: true,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Text(
                                              'Set up AI Assistant',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Add your own API key (DeepSeek, OpenAI, OpenRouter) or connect a local Ollama server. Keys stay exclusively on this device.',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color: p.secondary,
                                                  ),
                                            ),
                                            const SizedBox(height: 12),
                                            FormaButton(
                                              key: const ValueKey(
                                                'assistant-configure-ai-btn',
                                              ),
                                              label: 'Configure AI Assistant',
                                              compact: true,
                                              onPressed: _openAiSettings,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  AgentGlow(
                                    active: state.busy,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: p.inset,
                                        borderRadius: BorderRadius.circular(
                                          FormaTokens.tileRadius,
                                        ),
                                      ),
                                      padding: const EdgeInsets.all(5),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          AnimatedSwitcher(
                                            duration: FormaMotion.duration(
                                              context,
                                              const Duration(milliseconds: 280),
                                            ),
                                            switchInCurve: const Interval(
                                              0.45,
                                              1.0,
                                              curve: Curves.easeOutCubic,
                                            ),
                                            switchOutCurve: const Interval(
                                              0.55,
                                              1.0,
                                              curve: Curves.easeOutCubic,
                                            ),
                                            layoutBuilder:
                                                (
                                                  currentChild,
                                                  previousChildren,
                                                ) => Stack(
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  children: [
                                                    ...previousChildren,
                                                    ?currentChild,
                                                  ],
                                                ),
                                            child: state.busy
                                                ? AgentActivityInputBar(
                                                    key: const ValueKey(
                                                      'agent-activity-bar',
                                                    ),
                                                    activity:
                                                        state.activity ??
                                                        AgentActivity.thinking,
                                                  )
                                                : !voice.value.active
                                                ? TextField(
                                                    key: const ValueKey(
                                                      'agent-input-field',
                                                    ),
                                                    controller: input,
                                                    focusNode: focus,
                                                    minLines: 1,
                                                    maxLines: 5,
                                                    maxLength: 8000,
                                                    buildCounter: (
                                                      context, {
                                                      required currentLength,
                                                      required isFocused,
                                                      required maxLength,
                                                    }) => null,
                                                    onChanged: ref
                                                        .read(
                                                          agentControllerProvider
                                                              .notifier,
                                                        )
                                                        .draft,
                                                    textInputAction:
                                                        TextInputAction.newline,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodyMedium,
                                                    decoration:
                                                        const InputDecoration(
                                                          hintText: 'Message assistant...',
                                                          contentPadding:
                                                              EdgeInsets.fromLTRB(
                                                                14,
                                                                12,
                                                                14,
                                                                8,
                                                              ),
                                                          border:
                                                              InputBorder.none,
                                                          enabledBorder:
                                                              InputBorder.none,
                                                          focusedBorder:
                                                              InputBorder.none,
                                                          filled: false,
                                                        ),
                                                  )
                                                : const SizedBox.shrink(
                                                    key: ValueKey(
                                                      'agent-input-voice',
                                                    ),
                                                  ),
                                          ),
                                          Row(
                                            children: [
                                              IconButton(
                                                tooltip: 'Attach food photo',
                                                onPressed: canCompose
                                                    ? _pickPhoto
                                                    : null,
                                                icon: FormaIcon(
                                                  pickingPhoto
                                                      ? FormaSymbol.hourglass
                                                      : FormaSymbol.photo,
                                                  size: 22,
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: voice.value.active
                                                    ? 'Stop recording'
                                                    : 'Voice input',
                                                onPressed:
                                                    state.busy ||
                                                        state.retryable ||
                                                        pickingPhoto ||
                                                        notConfigured ||
                                                        voice.value.phase ==
                                                            VoicePhase
                                                                .transcribing ||
                                                        voice.value.phase ==
                                                            VoicePhase.finishing
                                                    ? null
                                                    : _toggleVoice,
                                                style: IconButton.styleFrom(
                                                  backgroundColor:
                                                      voice.value.active
                                                      ? p.tint
                                                      : null,
                                                ),
                                                icon: FormaIcon(
                                                  voice.value.active
                                                      ? FormaSymbol.stop
                                                      : FormaSymbol.microphone,
                                                  color: p.accentText,
                                                  size: 22,
                                                ),
                                              ),
                                              const Spacer(),
                                              IconButton.filled(
                                                tooltip: 'Send message',
                                                onPressed:
                                                    !canCompose ||
                                                        (state.draft
                                                                .trim()
                                                                .isEmpty &&
                                                            state.photo == null)
                                                    ? null
                                                    : () {
                                                        focus.unfocus();
                                                        unawaited(_send());
                                                      },
                                                style: IconButton.styleFrom(
                                                  backgroundColor:
                                                      FormaTokens.accent,
                                                  foregroundColor:
                                                      FormaTokens.onAccent,
                                                  disabledBackgroundColor:
                                                      p.track,
                                                  disabledForegroundColor:
                                                      p.secondary,
                                                  minimumSize: const Size(
                                                    44,
                                                    44,
                                                  ),
                                                ),
                                                icon: FormaIcon(
                                                  FormaSymbol.arrowUp,
                                                  color:
                                                      canCompose &&
                                                          (state.draft
                                                                  .trim()
                                                                  .isNotEmpty ||
                                                              state.photo !=
                                                                  null)
                                                      ? FormaTokens.onAccent
                                                      : p.secondary,
                                                  size: 22,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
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
}

class _MessageEntrance extends StatefulWidget {
  const _MessageEntrance({
    required this.animate,
    required this.child,
    this.slide = true,
    this.onComplete,
    super.key,
  });
  final bool animate;
  final bool slide;
  final VoidCallback? onComplete;
  final Widget child;
  @override
  State<_MessageEntrance> createState() => _MessageEntranceState();
}

class _MessageEntranceState extends State<_MessageEntrance>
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

class _Message extends StatelessWidget {
  const _Message({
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
    final p = FormaPalette.of(context), user = item.role == 'user';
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

class _ResultCard extends ConsumerStatefulWidget {
  const _ResultCard({
    required this.item,
    required this.enabled,
    this.expanded = false,
  });
  final AgentItem item;
  final bool enabled;
  final bool expanded;

  @override
  ConsumerState<_ResultCard> createState() => _ResultCardState();
}

class _ResultCardState extends ConsumerState<_ResultCard> {
  late bool _expanded = widget.expanded;

  double? _parseCardMacro(String? raw) {
    if (raw == null || raw == 'Unknown') return null;
    final cleaned = raw
        .replaceAll('kcal', '')
        .replaceAll('g', '')
        .replaceAll(',', '')
        .replaceAll('\u00a0', '')
        .replaceAll(' ', '')
        .trim();
    return double.tryParse(cleaned);
  }

  String _compactRowValue(String value) {
    final parts = value.split(' / ');
    if (parts.length < 2) return value;
    final first = parts.first.trim();
    if (first.isNotEmpty && parts.every((p) => p.trim() == first)) {
      return '${parts.length} × $first';
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    final r = widget.item.result!;
    final card = r['card'] as AgentJson?;
    if (card == null) return const SizedBox.shrink();
    final status = r['status'] as String?;
    final pending = status == 'awaiting_confirmation';
    final isPhotoFood = r['photo_food'] != null;
    final rows = (card['rows'] as List).cast<Map>();

    double? kcal;
    double? protein;
    double? fat;
    double? carbs;
    var hasMacroRows = false;
    final regularRows = <Map>[];
    for (final row in rows) {
      final label = row['label'] as String? ?? '';
      final value = row['value'] as String? ?? '';
      switch (label) {
        case 'Calories':
          hasMacroRows = true;
          kcal = _parseCardMacro(value);
        case 'Protein':
          hasMacroRows = true;
          protein = _parseCardMacro(value);
        case 'Fat':
          hasMacroRows = true;
          fat = _parseCardMacro(value);
        case 'Carbs':
          hasMacroRows = true;
          carbs = _parseCardMacro(value);
        default:
          regularRows.add(row);
      }
    }

    final showAll = widget.expanded || _expanded;
    final visibleRegular = showAll || regularRows.length <= 4
        ? regularRows
        : regularRows.take(4).toList();
    final hiddenCount = regularRows.length - visibleRegular.length;
    final actionLabel = r['action_label'] as String? ?? 'Confirm';
    final isDestructive = actionLabel.toLowerCase().contains('delete');

    final (badgeText, badgeColor, badgeBg) = switch (status) {
      'awaiting_confirmation' => ('Pending', p.accentText, p.tint),
      'confirmed' => ('Done', p.accentText, p.surface),
      'cancelled' || 'undone' => ('Cancelled', p.secondary, p.surface),
      _ => (null, p.secondary, p.surface),
    };

    return Container(
      decoration: BoxDecoration(
        color: p.inset,
        borderRadius: BorderRadius.circular(FormaTokens.tileRadius),
        border: Border.all(color: p.hairline, width: 0.5),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(card['title'] as String, style: t.titleSmall),
                ),
              ),
              if (badgeText != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.hairline, width: 0.5),
                  ),
                  child: Text(
                    badgeText,
                    style: t.labelSmall?.copyWith(
                      color: badgeColor,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          FormaAnimatedSize(
            duration: FormaMotion.duration(context, FormaMotion.message),
            curve: FormaMotion.curve,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final row in visibleRegular)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: FormaFactRow(
                      label: row['label'] as String,
                      value: _compactRowValue(row['value'] as String),
                    ),
                  ),
                if (hasMacroRows) ...[
                  if (visibleRegular.isNotEmpty) const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(
                        FormaTokens.fieldRadius,
                      ),
                      border: Border.all(color: p.hairline, width: 0.5),
                    ),
                    child: FormaMacroPanel(
                      compact: true,
                      kcal: kcal,
                      proteinG: protein,
                      fatG: fat,
                      carbsG: carbs,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!widget.expanded && regularRows.length > 4) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _expanded = !_expanded);
                },
                child: Text(_expanded ? 'Show less' : 'Show $hiddenCount more'),
              ),
            ),
          ],
          if (pending && widget.item.operationId != null) ...[
            const SizedBox(height: 12),
            if (isPhotoFood)
              FormaButton(
                label: r['action_label'] as String? ?? 'Review and save',
                onPressed: widget.enabled
                    ? () => _reviewAction(context, widget.item)
                    : null,
              )
            else
              FormaActionGroup(
                labels: [actionLabel, 'Cancel'],
                children: [
                  FormaButton(
                    label: actionLabel,
                    destructive: isDestructive,
                    secondary: isDestructive,
                    onInset: isDestructive,
                    onPressed: widget.enabled
                        ? () {
                            HapticFeedback.lightImpact();
                            ref
                                .read(agentControllerProvider.notifier)
                                .confirm(widget.item.operationId!, true);
                          }
                        : null,
                  ),
                  FormaButton(
                    label: 'Cancel',
                    secondary: true,
                    onInset: true,
                    onPressed: widget.enabled
                        ? () {
                            HapticFeedback.selectionClick();
                            ref
                                .read(agentControllerProvider.notifier)
                                .confirm(widget.item.operationId!, false);
                          }
                        : null,
                  ),
                ],
              ),
          ],
          if (r['undoable'] == true && widget.item.operationId != null) ...[
            const SizedBox(height: 10),
            FormaButton(
              label: 'Undo entry',
              secondary: true,
              onInset: true,
              onPressed: widget.enabled
                  ? () {
                      HapticFeedback.selectionClick();
                      ref
                          .read(agentControllerProvider.notifier)
                          .undo(widget.item.operationId!);
                    }
                  : null,
            ),
          ],
          if (status == 'cancelled' || status == 'undone') ...[
            const SizedBox(height: 8),
            Text(
              status == 'undone' ? 'Entry removed' : 'Changes cancelled',
              style: t.bodySmall?.copyWith(color: p.secondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _Wave extends StatelessWidget {
  const _Wave();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (final height in [7.0, 13.0, 9.0, 14.0, 8.0])
          Container(
            width: 2.5,
            height: height,
            margin: const EdgeInsets.symmetric(horizontal: 1.25),
            decoration: BoxDecoration(
              color: FormaPalette.of(context).accentText,
              borderRadius: BorderRadius.circular(FormaTokens.chipRadius),
            ),
          ),
      ],
    ),
  );
}

class _ListeningWave extends StatefulWidget {
  const _ListeningWave();
  @override
  State<_ListeningWave> createState() => _ListeningWaveState();
}

class _ListeningWaveState extends State<_ListeningWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      animation.stop();
    } else {
      animation.repeat();
    }
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedBuilder(
      animation: animation,
      builder: (context, _) => SizedBox(
        height: 20,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 5; i++)
              Container(
                width: 3,
                height:
                    6 +
                    (math.sin(animation.value * math.pi * 2 + i) * .5 + .5) *
                        14,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  color: FormaPalette.of(context).accentText,
                  borderRadius: BorderRadius.circular(FormaTokens.chipRadius),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
