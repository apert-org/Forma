import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/diagnostics/app_diagnostics.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../nutrition/application/food_provider.dart';
import '../../nutrition/application/nutrition_diary_provider.dart';
import '../../nutrition/domain/food_library.dart';
import '../../workouts/application/workout_provider.dart';
import '../../workouts/domain/workout_plan.dart';
import '../data/agent_protocol.dart';
import '../data/assistant_history_store.dart';
import '../data/assistant_tools.dart';
import '../data/byok_agent_api.dart';
import '../data/food_web_search.dart';
import '../domain/assistant.dart';
import 'ai_settings_provider.dart';

final foodWebSearchClientProvider = Provider<FoodWebSearchClient>(
  (ref) => FoodWebSearchClient(),
);

final agentApiProvider = Provider<AgentApi>((ref) {
  final api = ByokAgentApi(
    readSettings: () =>
        ref.read(aiSettingsProvider).value ?? const AiSettings(),
    webSearchClient: ref.read(foodWebSearchClientProvider),
  );
  ref.onDispose(api.close);
  return api;
}, retry: (_, _) => null);

final assistantToolsProvider = FutureProvider<AssistantTools>((ref) async {
  final profileFuture = ref.watch(activeProfileProvider.future);
  final foodFuture = ref.watch(foodStoreProvider.future);
  final nutritionFuture = ref.watch(nutritionDiaryStoreProvider.future);
  final workoutFuture = ref.watch(workoutStoreProvider.future);
  final db = ref.watch(databaseProvider);
  final clock = ref.watch(clockProvider);
  final ids = ref.watch(idGeneratorProvider);
  final zoneFuture = ref.watch(deviceZoneProvider)();
  final profile = await profileFuture;
  return AssistantTools(
    db: db,
    clock: clock,
    ids: ids,
    accountId: profile.id,
    ensureActive: () {},
    foods: await foodFuture,
    nutrition: await nutritionFuture,
    workouts: await workoutFuture,
    zoneId: await zoneFuture,
  );
}, retry: (_, _) => null);

/// With BYOK, the assistant entry is always visible so users can open it
/// and configure their provider key or local Ollama endpoint.
bool isAgentEntryVisible(WidgetRef ref) => true;

class AgentState {
  AgentState({
    this.threadId,
    List<AgentItem> items = const [],
    this.draft = '',
    this.photo,
    this.busy = false,
    this.activity,
    this.statusText,
    this.error,
    this.retryable = false,
  }) : items = List.unmodifiable(items);
  final String? threadId;
  final List<AgentItem> items;
  final String draft;
  final AgentPhoto? photo;
  final bool busy, retryable;
  final AgentActivity? activity;
  final String? statusText;
  final String? error;

  String get effectiveStatusText =>
      statusText ?? activity?.label ?? 'Thinking...';
}

final agentControllerProvider = NotifierProvider<AgentController, AgentState>(
  AgentController.new,
);

class AgentController extends Notifier<AgentState> {
  static const int _maxRoundsPerTurn = 18;
  final _messages = <AgentMessage>[];
  final _pendingActionNotes = <String>[];
  int _epoch = 0, _rounds = 0;
  bool _photoTurn = false;
  List<AgentCall> _pendingCalls = [];
  String? _turnId, _threadId, _turnToday;

  @override
  AgentState build() {
    ref.watch(activeProfileProvider.select((p) => p.value?.id));
    _epoch++;
    _messages.clear();
    _pendingActionNotes.clear();
    _pendingCalls = [];
    _turnId = null;
    _threadId = null;
    _turnToday = null;
    _rounds = 0;
    _photoTurn = false;
    ref.onDispose(() => _epoch++);
    return AgentState();
  }

  void draft(String value) {
    state = AgentState(
      threadId: _threadId,
      items: state.items,
      draft: value,
      photo: state.photo,
      busy: state.busy,
      activity: state.activity,
      statusText: state.statusText,
      error: state.error,
      retryable: state.retryable,
    );
  }

  void attachPhoto(AgentPhoto? photo) {
    if (state.busy || state.retryable) return;
    state = AgentState(
      threadId: _threadId,
      items: state.items,
      draft: state.draft,
      photo: photo,
    );
  }

  void startNewThread() {
    if (state.busy) return;
    _epoch++;
    _messages.clear();
    _pendingActionNotes.clear();
    _pendingCalls = [];
    _turnId = null;
    _threadId = null;
    _turnToday = null;
    _rounds = 0;
    _photoTurn = false;
    state = AgentState();
  }

  void clear() => startNewThread();

  Future<void> openThread(String threadId) async {
    if (state.busy) return;
    final epoch = ++_epoch;
    final store = await ref.read(assistantHistoryStoreProvider.future);
    final record = await store.loadThread(threadId);
    if (!ref.mounted || epoch != _epoch || record == null) return;
    _messages
      ..clear()
      ..addAll(record.messages);
    _pendingActionNotes
      ..clear()
      ..addAll(record.pendingNotes);
    _pendingCalls = [];
    _turnId = null;
    _threadId = record.id;
    _turnToday = null;
    _rounds = 0;
    _photoTurn = false;
    state = AgentState(threadId: record.id, items: record.items);
  }

  Future<void> deleteThread(String threadId) async {
    if (state.busy) return;
    final epoch = _epoch;
    final store = await ref.read(assistantHistoryStoreProvider.future);
    await store.deleteThread(threadId);
    if (!ref.mounted || epoch != _epoch) return;
    if (_threadId == threadId) startNewThread();
  }

  Future<void> clearHistory() async {
    if (state.busy) return;
    final epoch = _epoch;
    final store = await ref.read(assistantHistoryStoreProvider.future);
    await store.clearAll();
    if (!ref.mounted || epoch != _epoch) return;
    startNewThread();
  }

  void dismissError() {
    if (state.busy || !state.retryable) return;
    if (_pendingCalls.isEmpty &&
        _messages.isNotEmpty &&
        _messages.last.role == 'user' &&
        state.items.isNotEmpty &&
        state.items.last.role == 'user') {
      _messages.removeLast();
      final lastItem = state.items.last;
      final remaining = state.items.sublist(0, state.items.length - 1);
      if (remaining.isEmpty) _threadId = null;
      state = AgentState(
        threadId: _threadId,
        items: remaining,
        draft: state.draft.isEmpty ? lastItem.text : state.draft,
        photo: state.photo ?? lastItem.photo,
      );
      if (_threadId != null) {
        unawaited(_persist(_epoch));
      }
      return;
    }
    for (final call in _pendingCalls) {
      _messages.add(
        AgentMessage(
          role: 'tool',
          toolCallId: call.id,
          content: '{"status":"error","code":"cancelled"}',
        ),
      );
    }
    _pendingCalls = [];
    if (_messages.isNotEmpty &&
        (_messages.last.role == 'tool' || _messages.last.role == 'user')) {
      _messages.add(
        AgentMessage(role: 'assistant', content: 'Request cancelled by user.'),
      );
    }
    state = AgentState(
      threadId: _threadId,
      items: state.items,
      draft: state.draft,
      photo: state.photo,
    );
    unawaited(_persist(_epoch));
  }

  Future<void> _persist(int epoch) async {
    final id = _threadId;
    if (id == null || state.items.isEmpty || !ref.mounted || epoch != _epoch) {
      return;
    }
    try {
      final store = await ref.read(assistantHistoryStoreProvider.future);
      if (!ref.mounted || epoch != _epoch || _threadId != id) return;
      await store.saveThread(
        id: id,
        messages: List.of(_messages),
        items: List.of(state.items),
        pendingNotes: List.of(_pendingActionNotes),
      );
    } catch (_) {
      /* History persistence never interrupts live conversation flow. */
    }
  }

  Future<void> send([String? suggestion]) async {
    if (state.busy || state.retryable) return;
    final settings = await ref.read(aiSettingsProvider.future);
    if (!ref.mounted) return;
    if (!settings.isConfigured) {
      state = AgentState(
        threadId: _threadId,
        items: state.items,
        draft: state.draft,
        photo: state.photo,
        error: const AgentFailure('not_configured').message,
      );
      return;
    }
    final consented = await ref.read(aiConsentProvider.future);
    if (!ref.mounted) return;
    if (!consented) {
      state = AgentState(
        threadId: _threadId,
        items: state.items,
        draft: state.draft,
        photo: state.photo,
        error: const AgentFailure('consent_required').message,
      );
      return;
    }
    final rawPhoto = state.photo;
    final text =
        (suggestion ??
                (state.draft.trim().isEmpty && rawPhoto != null
                    ? 'Identify the food in this photo and prepare a preview for review.'
                    : state.draft))
            .trim();
    if (text.isEmpty) return;
    if (text.length > 8000) {
      state = AgentState(
        threadId: _threadId,
        items: state.items,
        draft: state.draft,
        photo: rawPhoto,
        error: 'Message is too long. Please shorten it.',
      );
      return;
    }
    if ((rawPhoto?.dataUrl.length ?? 0) > 3 * 1024 * 1024) {
      state = AgentState(
        threadId: _threadId,
        items: state.items,
        draft: state.draft,
        photo: rawPhoto,
        error: const AgentFailure('photo_size').message,
      );
      return;
    }
    final ids = ref.read(idGeneratorProvider);
    _threadId ??= ids.next();
    final photo = rawPhoto == null
        ? null
        : (rawPhoto.id != null ? rawPhoto : rawPhoto.withId(ids.next()));
    if (_messages.isNotEmpty && _messages.last.role == 'tool') {
      _messages.add(
        AgentMessage(role: 'assistant', content: 'Action prepared.'),
      );
    }
    final modelContent = _pendingActionNotes.isEmpty
        ? text
        : '${_pendingActionNotes.join('\n')}\n$text';
    final boundedContent = modelContent.length <= 8000 ? modelContent : text;
    _pendingActionNotes.clear();
    _turnId = ids.next();
    _turnToday = diaryDate(ref.read(clockProvider).nowUtc().toLocal());
    _rounds = 0;
    _photoTurn = photo != null;
    _messages.add(
      AgentMessage(
        role: 'user',
        content: boundedContent,
        image: photo?.dataUrl,
        photoId: photo?.id,
      ),
    );
    state = AgentState(
      threadId: _threadId,
      items: [
        ...state.items,
        AgentItem(role: 'user', text: text, photo: photo, photoId: photo?.id),
      ],
      busy: true,
      activity: photo != null
          ? AgentActivity.analyzingPhoto
          : AgentActivity.thinking,
    );
    await _run();
  }

  Future<void> retry() async {
    if (state.busy || !state.retryable) return;
    state = AgentState(
      threadId: _threadId,
      items: state.items,
      draft: state.draft,
      photo: state.photo,
      busy: true,
      activity: _photoTurn
          ? AgentActivity.analyzingPhoto
          : AgentActivity.thinking,
    );
    await _run();
  }

  Future<void> _run() async {
    final epoch = _epoch;
    bool current() => ref.mounted && epoch == _epoch;
    try {
      final settings = await ref.read(aiSettingsProvider.future);
      if (!current()) return;
      if (!settings.isConfigured) {
        throw const AgentFailure('not_configured');
      }
      final consented = await ref.read(aiConsentProvider.future);
      if (!current()) return;
      if (!consented) {
        throw const AgentFailure('consent_required');
      }
      final tools = await ref.read(assistantToolsProvider.future);
      final api = ref.read(agentApiProvider);
      final webSearch = ref.read(foodWebSearchClientProvider);

      while (current()) {
        // Calls are retained until their tool message has been appended. A
        // network retry continues from these results instead of re-asking LLM.
        while (_pendingCalls.isNotEmpty) {
          final call = _pendingCalls.first;
          final id = '$_turnId:${call.id}';
          final nextActivity = switch (call.name) {
            webSearchToolName => AgentActivity.webSearch,
            'search_food' => AgentActivity.searchingFood,
            'read_day' || 'read_period' => AgentActivity.readingDiary,
            'read_programs' ||
            'search_exercises' => AgentActivity.checkingWorkouts,
            'preview_photo_food' ||
            'preview_program' ||
            'add_food' ||
            'change_food' ||
            'undo_food' => AgentActivity.preparingAction,
            _ => AgentActivity.thinking,
          };
          if (state.activity != nextActivity) {
            state = AgentState(
              threadId: _threadId,
              items: state.items,
              draft: state.draft,
              photo: state.photo,
              busy: true,
              activity: nextActivity,
              statusText: nextActivity.label,
            );
          }
          final toolStarted = Stopwatch()..start();
          AgentJson result;
          try {
            if (call.name == webSearchToolName) {
              if (!settings.webSearchEnabled) {
                result = {
                  'status': 'unavailable',
                  'code': 'web_search_disabled',
                  'reason': 'Web food search is disabled in AI settings.',
                };
              } else {
                final raw = await webSearch.search(settings, call.arguments);
                final decoded = jsonDecode(raw);
                result = decoded is Map
                    ? Map<String, dynamic>.from(decoded)
                    : {'status': 'unavailable'};
              }
            } else {
              final args = jsonDecode(call.arguments);
              if (args is! AgentJson) {
                throw const AgentFailure(
                  'invalid_arguments',
                  'Tool arguments must be a JSON object.',
                );
              }
              if (_photoTurn &&
                  [
                    'add_food',
                    'change_food',
                    'undo_food',
                  ].contains(call.name)) {
                throw const AgentFailure(
                  'invalid_arguments',
                  'For food photos, use only preview_photo_food — direct diary mutations without user review are forbidden.',
                );
              }
              result = await tools.execute(
                id,
                call.name,
                args,
                referenceToday: _turnToday,
              );
            }
          } on AgentFailure catch (e) {
            if (e.code == 'session_changed') rethrow;
            AppDiagnostics.instance.warn(
              'assistant',
              'tool_failed',
              code: e.code,
              toolName: call.name,
              detail: e.toolReason,
              durationMs: toolStarted.elapsedMilliseconds,
            );
            result = {
              'status': 'error',
              'code': e.code,
              'reason': e.toolReason,
              'message': e.message,
            };
          } on ArgumentError catch (e) {
            final detail = e.message?.toString().trim();
            final reason = detail != null && detail.isNotEmpty
                ? detail
                : 'Invalid tool arguments.';
            AppDiagnostics.instance.warn(
              'assistant',
              'tool_argument_error',
              code: 'invalid_arguments',
              toolName: call.name,
              detail: reason,
              durationMs: toolStarted.elapsedMilliseconds,
            );
            result = {
              'status': 'error',
              'code': 'invalid_arguments',
              'reason': reason,
            };
          } on FormatException catch (e) {
            final detail = e.message.trim();
            final reason = detail.isNotEmpty
                ? detail
                : 'Malformed tool arguments.';
            AppDiagnostics.instance.warn(
              'assistant',
              'tool_format_error',
              code: 'invalid_arguments',
              toolName: call.name,
              detail: reason,
              durationMs: toolStarted.elapsedMilliseconds,
            );
            result = {
              'status': 'error',
              'code': 'invalid_arguments',
              'reason': reason,
            };
          } on StaleWorkoutEdit {
            const reason =
                'Workout data changed. Re-read programs with read_programs.';
            AppDiagnostics.instance.warn(
              'assistant',
              'tool_stale_workout',
              code: 'conflict',
              toolName: call.name,
              detail: reason,
              durationMs: toolStarted.elapsedMilliseconds,
            );
            result = {'status': 'error', 'code': 'conflict', 'reason': reason};
          } on StaleFoodEdit {
            const reason =
                'Food or nutrition data changed. Re-read current data first.';
            AppDiagnostics.instance.warn(
              'assistant',
              'tool_stale_food',
              code: 'conflict',
              toolName: call.name,
              detail: reason,
              durationMs: toolStarted.elapsedMilliseconds,
            );
            result = {'status': 'error', 'code': 'conflict', 'reason': reason};
          } on StateError catch (e) {
            final reason = e.message.trim().isNotEmpty
                ? e.message.trim()
                : 'Current data state does not allow this operation.';
            AppDiagnostics.instance.warn(
              'assistant',
              'tool_state_error',
              code: 'conflict',
              toolName: call.name,
              detail: reason,
              durationMs: toolStarted.elapsedMilliseconds,
            );
            result = {'status': 'error', 'code': 'conflict', 'reason': reason};
          } catch (err) {
            final reason = 'Internal tool error (${err.runtimeType}).';
            AppDiagnostics.instance.error(
              'assistant',
              'tool_unexpected_error',
              code: 'tool_error',
              toolName: call.name,
              detail: reason,
              durationMs: toolStarted.elapsedMilliseconds,
            );
            result = {
              'status': 'error',
              'code': 'tool_error',
              'reason': reason,
              'message': 'Could not complete the action.',
            };
          }
          if (!current()) return;
          final visible = {
            for (final e in result.entries)
              if (!e.key.startsWith('_')) e.key: e.value,
          };
          var visibleJson = jsonEncode(visible);
          if (utf8.encode(visibleJson).length > 88 * 1024) {
            visibleJson = jsonEncode({
              'status': 'error',
              'code': 'result_too_large',
              'reason': 'Tool result is too large for the model context. Narrow your query or date range.',
            });
          }
          _messages.add(
            AgentMessage(
              role: 'tool',
              toolCallId: call.id,
              content: visibleJson,
            ),
          );
          _pendingCalls.removeAt(0);
          if (result['card'] != null) {
            state = AgentState(
              threadId: _threadId,
              items: [
                ...state.items,
                AgentItem(role: 'tool', result: visible, operationId: id),
              ],
              draft: state.draft,
              photo: state.photo,
              busy: true,
              activity: state.activity,
              statusText: state.statusText,
            );
          }
          if (result['undone_operation'] != null) {
            _replaceOperation(result['undone_operation'] as String, {
              'status': 'undone',
              'undoable': false,
            });
          }
        }
        if (_rounds >= _maxRoundsPerTurn) {
          const fallback =
              'Could not finish all steps in a single reply. Please clarify or ask me to continue.';
          _messages.add(AgentMessage(role: 'assistant', content: fallback));
          state = AgentState(
            threadId: _threadId,
            items: [
              ...state.items,
              AgentItem(role: 'assistant', text: fallback),
            ],
            draft: state.draft,
          );
          await _persist(epoch);
          return;
        }
        final turnMessages = buildWireMessages(_messages);
        final lastUserIdx = turnMessages.lastIndexWhere(
          (m) => m.role == 'user',
        );
        final hasPhoto =
            lastUserIdx >= 0 && turnMessages[lastUserIdx].image != null;
        final initialActivity = _rounds == 0
            ? (hasPhoto ? AgentActivity.analyzingPhoto : AgentActivity.thinking)
            : (state.activity == AgentActivity.searchingFood
                  ? AgentActivity.searchingFood
                  : AgentActivity.writing);
        if (state.activity != initialActivity ||
            state.statusText != initialActivity.label) {
          state = AgentState(
            threadId: _threadId,
            items: state.items,
            draft: state.draft,
            photo: state.photo,
            busy: true,
            activity: initialActivity,
            statusText: initialActivity.label,
          );
        }
        final today =
            _turnToday ?? diaryDate(ref.read(clockProvider).nowUtc().toLocal());
        final response = await api.turn(
          today,
          turnMessages,
          onActivity: (next) {
            if (!current() || !state.busy || state.activity == next) return;
            state = AgentState(
              threadId: _threadId,
              items: state.items,
              draft: state.draft,
              photo: state.photo,
              busy: true,
              activity: next,
              statusText: next.label,
            );
          },
        );
        if (!current()) return;
        _rounds++;
        _messages.add(response);
        // A model's preamble accompanying a tool call is not a confirmed fact.
        // Show the local result card first and only final model prose.
        if (response.calls.isEmpty && response.content.trim().isNotEmpty) {
          state = AgentState(
            threadId: _threadId,
            items: [
              ...state.items,
              AgentItem(role: 'assistant', text: response.content),
            ],
            draft: state.draft,
            photo: state.photo,
            busy: true,
            activity: state.activity,
            statusText: state.statusText,
          );
        }
        _pendingCalls = List.of(response.calls);
        if (_pendingCalls.isEmpty) {
          state = AgentState(
            threadId: _threadId,
            items: state.items,
            draft: state.draft,
          );
          await _persist(epoch);
          return;
        }
      }
    } catch (e) {
      if (!current()) return;
      final code = e is AgentFailure ? e.code : 'network';
      AppDiagnostics.instance.error(
        'assistant',
        'turn_failed',
        code: code,
        detail: e is AgentFailure ? (e.detail ?? '') : e.runtimeType.toString(),
      );
      var items = state.items;
      var draft = state.draft;
      var photo = state.photo;
      if ((code == 'consent_required' || code == 'not_configured') &&
          _pendingCalls.isEmpty &&
          _messages.isNotEmpty &&
          _messages.last.role == 'user' &&
          items.isNotEmpty &&
          items.last.role == 'user') {
        _messages.removeLast();
        final lastItem = items.last;
        items = items.sublist(0, items.length - 1);
        if (items.isEmpty) _threadId = null;
        if (draft.isEmpty) draft = lastItem.text;
        photo ??= lastItem.photo;
      }
      state = AgentState(
        threadId: _threadId,
        items: items,
        draft: draft,
        photo: photo,
        error: AgentFailure(code).message,
        retryable: ![
          'context_limit',
          'session_changed',
          'invalid_api_key',
          'unauthorized',
          'invalid_request',
          'consent_required',
          'not_configured',
        ].contains(code),
      );
      await _persist(epoch);
    }
  }

  void _replaceOperation(String id, AgentJson result) {
    state = AgentState(
      threadId: _threadId,
      items: state.items
          .map(
            (i) => i.operationId == id
                ? AgentItem(
                    role: i.role,
                    text: i.text,
                    photo: i.photo,
                    photoId: i.photoId,
                    operationId: id,
                    result: {...?i.result, ...result},
                  )
                : i,
          )
          .toList(),
      draft: state.draft,
      photo: state.photo,
      busy: state.busy,
      activity: state.activity,
      statusText: state.statusText,
      error: state.error,
      retryable: state.retryable,
    );
  }

  Future<void> updatePhoto(String id, AgentJson args) async {
    if (state.busy || _pendingCalls.isNotEmpty) {
      throw const AgentFailure('conflict');
    }
    final epoch = _epoch;
    final tools = await ref.read(assistantToolsProvider.future);
    final result = await tools.updatePhoto(id, args);
    if (!ref.mounted || epoch != _epoch) {
      throw const AgentFailure('session_changed');
    }
    _replaceOperation(id, {
      for (final e in result.entries)
        if (!e.key.startsWith('_')) e.key: e.value,
    });
    await _persist(epoch);
  }

  Future<void> confirm(String id, bool accept) async {
    if (state.busy || _pendingCalls.isNotEmpty) return;
    final epoch = _epoch;
    state = AgentState(
      threadId: _threadId,
      items: state.items,
      draft: state.draft,
      photo: state.photo,
      busy: true,
      activity: AgentActivity.preparingAction,
      statusText: AgentActivity.preparingAction.label,
    );
    try {
      final tools = await ref.read(assistantToolsProvider.future);
      final result = await tools.confirm(id, accept: accept);
      if (!ref.mounted || epoch != _epoch) return;
      final visible = {
        for (final e in result.entries)
          if (!e.key.startsWith('_')) e.key: e.value,
      };
      _replaceOperation(id, visible);
      // Queued for the next user turn rather than added immediately as a
      // standalone user message, keeping tool/user ordering valid.
      _pendingActionNotes.add(
        'Result of my button tap in the app: ${jsonEncode(visible)}',
      );
      state = AgentState(
        threadId: _threadId,
        items: state.items,
        draft: state.draft,
      );
      await _persist(epoch);
    } catch (e) {
      if (!ref.mounted || epoch != _epoch) return;
      AppDiagnostics.instance.error(
        'assistant',
        'confirm_failed',
        code: e is AgentFailure ? e.code : e.runtimeType.toString(),
        detail: e is AgentFailure ? e.toolReason : '$e',
      );
      state = AgentState(
        threadId: _threadId,
        items: state.items,
        draft: state.draft,
        photo: state.photo,
        error: e is AgentFailure
            ? e.message
            : (e is StaleWorkoutEdit || e is StaleFoodEdit)
            ? const AgentFailure('conflict').message
            : e is ArgumentError
            ? const AgentFailure('invalid_arguments').message
            : 'Could not save this action. Please try again.',
      );
    }
  }

  Future<void> undo(String target) async {
    if (state.busy || _pendingCalls.isNotEmpty) return;
    final epoch = _epoch;
    state = AgentState(
      threadId: _threadId,
      items: state.items,
      draft: state.draft,
      photo: state.photo,
      busy: true,
      activity: AgentActivity.preparingAction,
      statusText: AgentActivity.preparingAction.label,
    );
    try {
      final tools = await ref.read(assistantToolsProvider.future);
      final result = await tools.undo(
        ref.read(idGeneratorProvider).next(),
        target,
      );
      if (!ref.mounted || epoch != _epoch) return;
      _replaceOperation(target, {'status': 'undone', 'undoable': false});
      final visible = {
        for (final e in result.entries)
          if (!e.key.startsWith('_')) e.key: e.value,
      };
      state = AgentState(
        threadId: _threadId,
        items: state.items,
        draft: state.draft,
        photo: state.photo,
      );
      _pendingActionNotes.add(
        'I undid the food addition using the button in the app: ${jsonEncode(visible)}',
      );
      await _persist(epoch);
    } catch (e) {
      if (!ref.mounted || epoch != _epoch) return;
      AppDiagnostics.instance.error(
        'assistant',
        'undo_failed',
        code: e is AgentFailure ? e.code : e.runtimeType.toString(),
        detail: e is AgentFailure ? e.toolReason : '$e',
      );
      state = AgentState(
        threadId: _threadId,
        items: state.items,
        draft: state.draft,
        photo: state.photo,
        error: e is AgentFailure
            ? e.message
            : (e is StaleWorkoutEdit || e is StaleFoodEdit)
            ? const AgentFailure('conflict').message
            : 'Could not undo this entry. Please try again.',
      );
    }
  }
}

/// Prepares the conversation transcript before sending it to the provider:
/// - Strips stale photos and prior-turn reasoning.
/// - Compacts bulky tool results from older turns when the thread grows.
/// - Slides the window strictly on complete user-turn boundaries if the thread
///   exceeds safe wire limits, so long dialogs never fail with `context_limit`.
List<AgentMessage> buildWireMessages(
  List<AgentMessage> messages, {
  int maxMessages = 180,
  int maxTextBytes = 160 * 1024,
}) {
  if (messages.isEmpty) return const [];
  final lastUserIdx = messages.lastIndexWhere((m) => m.role == 'user');
  if (lastUserIdx < 0) return List.of(messages);

  final stripped = <AgentMessage>[
    for (var i = 0; i < messages.length; i++)
      if (i < lastUserIdx)
        AgentMessage(
          role: messages[i].role,
          content: messages[i].content,
          toolCallId: messages[i].toolCallId,
          calls: messages[i].calls,
        )
      else
        messages[i],
  ];

  int estimateBytes(List<AgentMessage> list) {
    var total = 0;
    for (final m in list) {
      total += m.content.length;
      for (final c in m.calls) {
        total += c.arguments.length + c.name.length;
      }
    }
    return total;
  }

  final priorUserIndices = <int>[
    for (var i = 0; i < lastUserIdx; i++)
      if (stripped[i].role == 'user') i,
  ];

  const compactStub =
      '{"status":"compacted","note":"Earlier tool result compacted to save context; call the tool again if needed."}';

  if (stripped.length > 40 || estimateBytes(stripped) > 100 * 1024) {
    final keepVerbatimFrom = priorUserIndices.length > 2
        ? priorUserIndices[priorUserIndices.length - 2]
        : (priorUserIndices.isNotEmpty ? priorUserIndices.first : lastUserIdx);
    for (var i = 0; i < keepVerbatimFrom; i++) {
      if (stripped[i].role == 'tool' && stripped[i].content.length > 600) {
        stripped[i] = AgentMessage(
          role: 'tool',
          toolCallId: stripped[i].toolCallId,
          content: compactStub,
        );
      }
    }
  }

  if (stripped.length > maxMessages || estimateBytes(stripped) > maxTextBytes) {
    for (var i = 0; i < lastUserIdx; i++) {
      if (stripped[i].role == 'tool' && stripped[i].content.length > 600) {
        stripped[i] = AgentMessage(
          role: 'tool',
          toolCallId: stripped[i].toolCallId,
          content: compactStub,
        );
      }
    }
  }

  if (stripped.length <= maxMessages &&
      estimateBytes(stripped) <= maxTextBytes) {
    return stripped;
  }

  final turnStarts = [...priorUserIndices, lastUserIdx];
  for (final start in turnStarts) {
    if (start == 0) continue;
    final candidate = stripped.sublist(start);
    if ((candidate.length <= maxMessages &&
            estimateBytes(candidate) <= maxTextBytes) ||
        start == lastUserIdx) {
      return candidate;
    }
  }
  return stripped.sublist(lastUserIdx);
}
