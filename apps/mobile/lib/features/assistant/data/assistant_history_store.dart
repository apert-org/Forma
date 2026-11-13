import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart' hide LocalProfile;
import '../../../core/identity/id_generator.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../core/time/clock.dart';
import '../application/assistant_provider.dart';
import '../domain/assistant.dart';

class AssistantThreadSummary {
  const AssistantThreadSummary({
    required this.id,
    required this.title,
    required this.preview,
    required this.messageCount,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String preview;
  final int messageCount;
  final String createdAt;
  final String updatedAt;
}

class AssistantThreadRecord {
  const AssistantThreadRecord({
    required this.id,
    required this.title,
    required this.preview,
    required this.messages,
    required this.items,
    required this.pendingNotes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String preview;
  final List<AgentMessage> messages;
  final List<AgentItem> items;
  final List<String> pendingNotes;
  final String createdAt;
  final String updatedAt;
}

final assistantHistoryStoreProvider = FutureProvider<AssistantHistoryStore>((
  ref,
) async {
  final tools = await ref.watch(assistantToolsProvider.future);
  return AssistantHistoryStore(
    db: tools.db,
    clock: tools.clock,
    ids: tools.ids,
    accountId: tools.accountId,
    ensureActive: tools.ensureActive,
  );
}, retry: (_, _) => null);

final assistantThreadsProvider = StreamProvider<List<AssistantThreadSummary>>((
  ref,
) async* {
  final profileId = ref.watch(activeProfileProvider.select((p) => p.value?.id));
  if (profileId == null) {
    yield const [];
    return;
  }
  final AssistantHistoryStore store;
  try {
    store = await ref.watch(assistantHistoryStoreProvider.future);
  } catch (_) {
    yield const [];
    return;
  }
  if (store.accountId != profileId) {
    yield const [];
    return;
  }
  yield* store.watchThreads();
}, retry: (_, _) => null);

class AssistantHistoryStore {
  AssistantHistoryStore({
    required this.db,
    required this.clock,
    required this.ids,
    required this.accountId,
    required this.ensureActive,
  });

  static const int maxThreads = 50;
  static const int maxTotalPhotoBytes = 25 * 1024 * 1024;
  static const int _maxSinglePhotoBytes = 2 * 1024 * 1024;

  final AppDatabase db;
  final Clock clock;
  final IdGenerator ids;
  final String accountId;
  final void Function() ensureActive;

  Future<void> _guard() async {
    ensureActive();
    final owner = await db.select(db.localProfiles).getSingleOrNull();
    if (owner?.id != accountId) throw const AgentFailure('session_changed');
    ensureActive();
  }

  Stream<List<AssistantThreadSummary>> watchThreads() {
    final query = db.selectOnly(db.assistantThreads)
      ..addColumns([
        db.assistantThreads.id,
        db.assistantThreads.title,
        db.assistantThreads.preview,
        db.assistantThreads.messageCount,
        db.assistantThreads.createdAt,
        db.assistantThreads.updatedAt,
      ])
      ..where(db.assistantThreads.accountId.equals(accountId))
      ..orderBy([
        OrderingTerm.desc(db.assistantThreads.updatedAt),
        OrderingTerm.desc(db.assistantThreads.createdAt),
      ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          AssistantThreadSummary(
            id: row.read(db.assistantThreads.id)!,
            title: row.read(db.assistantThreads.title)!,
            preview: row.read(db.assistantThreads.preview)!,
            messageCount: row.read(db.assistantThreads.messageCount)!,
            createdAt: row.read(db.assistantThreads.createdAt)!,
            updatedAt: row.read(db.assistantThreads.updatedAt)!,
          ),
      ],
    );
  }

  Future<AssistantThreadRecord?> loadThread(
    String threadId,
  ) => db.transaction(() async {
    await _guard();
    final row =
        await (db.select(db.assistantThreads)..where(
              (t) => t.id.equals(threadId) & t.accountId.equals(accountId),
            ))
            .getSingleOrNull();
    if (row == null) return null;

    final photoRows =
        await (db.select(db.assistantThreadPhotos)..where(
              (p) =>
                  p.threadId.equals(threadId) & p.accountId.equals(accountId),
            ))
            .get();
    final photos = <String, AgentPhoto>{
      for (final p in photoRows) p.id: AgentPhoto(p.bytes, p.mime, id: p.id),
    };

    final rawMessages = (jsonDecode(row.messagesJson) as List<dynamic>)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final lastUserIdx = rawMessages.lastIndexWhere((m) => m['role'] == 'user');
    final lastIsActiveTurn =
        rawMessages.isNotEmpty && rawMessages.last['role'] != 'assistant';
    final messages = <AgentMessage>[
      for (var i = 0; i < rawMessages.length; i++)
        AgentMessage.fromStorageJson(
          rawMessages[i],
          photos: photos,
          attachImage: lastIsActiveTurn && i == lastUserIdx,
        ),
    ];

    final rawItems = (jsonDecode(row.itemsJson) as List<dynamic>)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final items = [
      for (final raw in rawItems)
        AgentItem.fromStorageJson(raw, photos: photos),
    ];

    final rawNotes = (jsonDecode(row.pendingNotesJson) as List<dynamic>)
        .whereType<String>()
        .toList();

    await _guard();
    return AssistantThreadRecord(
      id: row.id,
      title: row.title,
      preview: row.preview,
      messages: messages,
      items: items,
      pendingNotes: rawNotes,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  });

  Future<void> saveThread({
    required String id,
    required List<AgentMessage> messages,
    required List<AgentItem> items,
    required List<String> pendingNotes,
  }) => db.transaction(() async {
    await _guard();
    if (items.isEmpty) return;

    final existing =
        await (db.select(db.assistantThreads)
              ..where((t) => t.id.equals(id) & t.accountId.equals(accountId)))
            .getSingleOrNull();
    final now = clock.timestampUtc();
    final createdAt = existing?.createdAt ?? now;
    final title = _deriveTitle(items);
    final preview = _derivePreview(items);

    final serializedMessages = jsonEncode([
      for (final m in messages) m.toStorageJson(),
    ]);
    final serializedItems = jsonEncode([
      for (final item in items) item.toStorageJson(),
    ]);
    final serializedNotes = jsonEncode(pendingNotes);

    await db
        .into(db.assistantThreads)
        .insertOnConflictUpdate(
          AssistantThreadsCompanion.insert(
            id: id,
            accountId: accountId,
            title: title,
            preview: Value(preview),
            messagesJson: serializedMessages,
            itemsJson: serializedItems,
            pendingNotesJson: Value(serializedNotes),
            messageCount: Value(items.length),
            createdAt: createdAt,
            updatedAt: now,
          ),
        );

    final desiredPhotos = <String, AgentPhoto>{};
    for (final item in items) {
      final photo = item.photo;
      final pid = item.photoId ?? photo?.id;
      if (photo != null && pid != null) {
        desiredPhotos[pid] = photo;
      }
    }

    final existingPhotoIds =
        (await (db.selectOnly(db.assistantThreadPhotos)
                  ..addColumns([db.assistantThreadPhotos.id])
                  ..where(
                    db.assistantThreadPhotos.threadId.equals(id) &
                        db.assistantThreadPhotos.accountId.equals(accountId),
                  ))
                .get())
            .map((r) => r.read(db.assistantThreadPhotos.id)!)
            .toSet();

    for (final entry in desiredPhotos.entries) {
      if (existingPhotoIds.contains(entry.key)) continue;
      if (entry.value.bytes.length > _maxSinglePhotoBytes) continue;
      await db
          .into(db.assistantThreadPhotos)
          .insertOnConflictUpdate(
            AssistantThreadPhotosCompanion.insert(
              id: entry.key,
              threadId: id,
              accountId: accountId,
              mime: entry.value.mime,
              bytes: entry.value.bytes,
              createdAt: now,
            ),
          );
    }

    for (final staleId in existingPhotoIds) {
      if (desiredPhotos.containsKey(staleId)) continue;
      await (db.delete(
            db.assistantThreadPhotos,
          )..where((p) => p.id.equals(staleId) & p.accountId.equals(accountId)))
          .go();
    }

    await _pruneOldThreads(keepThreadId: id);
    await _pruneOldPhotos(keepThreadId: id);
    await _guard();
  });

  Future<void> deleteThread(String threadId) => db.transaction(() async {
    await _guard();
    await (db.delete(db.assistantThreads)
          ..where((t) => t.id.equals(threadId) & t.accountId.equals(accountId)))
        .go();
    await _guard();
  });

  Future<void> clearAll() => db.transaction(() async {
    await _guard();
    await (db.delete(
      db.assistantThreads,
    )..where((t) => t.accountId.equals(accountId))).go();
    await _guard();
  });

  Future<void> _pruneOldThreads({required String keepThreadId}) async {
    final rows =
        await (db.selectOnly(db.assistantThreads)
              ..addColumns([db.assistantThreads.id])
              ..where(db.assistantThreads.accountId.equals(accountId))
              ..orderBy([
                OrderingTerm.desc(db.assistantThreads.updatedAt),
                OrderingTerm.desc(db.assistantThreads.createdAt),
              ]))
            .get();
    if (rows.length <= maxThreads) return;
    final candidates = [
      for (var i = maxThreads; i < rows.length; i++)
        rows[i].read(db.assistantThreads.id)!,
    ].where((id) => id != keepThreadId).toList();
    if (candidates.isEmpty) return;
    await (db.delete(db.assistantThreads)
          ..where((t) => t.id.isIn(candidates) & t.accountId.equals(accountId)))
        .go();
  }

  Future<void> _pruneOldPhotos({required String keepThreadId}) async {
    final rows = await db
        .customSelect(
          'SELECT id, thread_id, length(bytes) AS byte_len '
          'FROM assistant_thread_photos '
          'WHERE account_id = ? '
          'ORDER BY created_at ASC, rowid ASC',
          variables: [Variable(accountId)],
        )
        .get();
    var total = 0;
    for (final row in rows) {
      total += row.read<int>('byte_len');
    }
    if (total <= maxTotalPhotoBytes) return;

    final toDelete = <String>[];
    for (final row in rows) {
      if (total <= maxTotalPhotoBytes) break;
      if (row.read<String>('thread_id') == keepThreadId) continue;
      toDelete.add(row.read<String>('id'));
      total -= row.read<int>('byte_len');
    }
    if (toDelete.isEmpty) return;
    await (db.delete(
      db.assistantThreadPhotos,
    )..where((p) => p.id.isIn(toDelete) & p.accountId.equals(accountId))).go();
  }

  static String _deriveTitle(List<AgentItem> items) {
    for (final item in items) {
      if (item.role != 'user') continue;
      final normalized = _singleLine(item.text);
      if (normalized.isNotEmpty) return _truncateRunes(normalized, 64);
      if (item.photo != null || item.photoId != null) return 'Food photo';
    }
    return 'New chat';
  }

  static String _derivePreview(List<AgentItem> items) {
    for (var i = items.length - 1; i >= 0; i--) {
      final item = items[i];
      if (item.role == 'assistant' && item.text.trim().isNotEmpty) {
        return _truncateRunes(_singleLine(item.text), 100);
      }
      final cardTitle = item.result?['card'] is Map
          ? (item.result!['card'] as Map)['title'] as String?
          : null;
      if (cardTitle != null && cardTitle.trim().isNotEmpty) {
        return _truncateRunes(_singleLine(cardTitle), 100);
      }
      if (item.role == 'user' && item.text.trim().isNotEmpty) {
        return _truncateRunes(_singleLine(item.text), 100);
      }
    }
    return '';
  }

  static String _singleLine(String input) =>
      input.replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _truncateRunes(String text, int maxRunes) {
    final runes = text.runes.toList();
    if (runes.length <= maxRunes) return text;
    return '${String.fromCharCodes(runes.take(maxRunes - 1)).trimRight()}...';
  }
}
