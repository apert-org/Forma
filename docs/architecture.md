# Forma Architecture

Forma is a local-first Flutter application backed by SQLite via Drift, using Riverpod for state management and `go_router` for navigation. Inside each feature module, presentation calls application operations while domain models stay independent of Flutter, HTTP, and SQL.

| Area | Location |
| --- | --- |
| Local database & migrations | [lib/core/database](../lib/core/database) |
| Design system & tokens | [lib/design_system](../lib/design_system) |
| Settings & JSON backup/restore | [lib/features/settings](../lib/features/settings) |
| BYOK AI assistant & web food search | [lib/features/assistant](../lib/features/assistant) |
| Workouts & exercise catalog | [lib/features/workouts](../lib/features/workouts) |
| Nutrition, foods & water | [lib/features/nutrition](../lib/features/nutrition) |
| Progress & personal records | [lib/features/progress](../lib/features/progress) |
| Today overview | [lib/features/today](../lib/features/today) |
| Local onboarding profile | [lib/features/onboarding](../lib/features/onboarding) |

## Ownership and precision

- All diary data belongs to a single local profile stored on the device. There is no remote account system or cloud database.
- Editing a workout template, food item, or daily target preserves snapshots of past events, active workout contents, and historical targets. Edits are guarded by revisions. UUIDs are generated before writes; imports keep original IDs while copies generate new IDs.
- In domain calculations, weights and nutrients use milligrams, energy uses thousandths of a kilocalorie, water volume uses milliliters, distances use millimeters, and durations use milliseconds. Existing SQLite nutrition and target columns also store `REAL` values in kcal/g. Exported JSON keeps actual units. Rounding happens at storage write boundaries; UI formatting is separate.
- Unknown values are stored as `null`. Totals sum known values and explicitly mark completeness when any entry is missing data. Serving sizes must be positive. Training tonnage counts external load on completed sets; body weight and assistance are tracked separately.
- Diary dates are stored as `YYYY-MM-DD` strings so timezone changes do not shift historical entries. Event timestamps use UTC. Weeks start on Monday.
- SQLite schema **v6** runs with `PRAGMA journal_mode = WAL`, `PRAGMA busy_timeout = 5000`, and `PRAGMA foreign_keys = ON`. It stores local assistant conversation history and attachments alongside workout, nutrition, water, body weight, measurement, and profile tables, with additive v6 indexes on `progress_entries`, `assistant_operations`, and `nutrition_targets`.

## Local backup and restore

- JSON export writes a versioned backup (`forma_export_version=1`, `schema_version=5`, capped at 50 MiB) covering programs, completed workouts, active workout sessions, personal foods, nutrition logs, water, targets, progress entries, profile details, and rest timer settings.
- Backups can be saved and restored as local `.json` files via atomic `.tmp` write + rename, with clipboard copy/paste fallback (large clipboard payloads warn above Android's Binder threshold).
- Export preserves original record IDs and values, including `null` for unknown fields.
- Import accepts schema versions `v4` and `v5`, validates records with typed checks, remaps legacy `account_id` UUIDs onto the local profile ID, and inserts missing IDs within a single database transaction.
- API keys, secure storage credentials, photos, assistant conversation history, assistant operation receipts, and diagnostics are excluded from JSON backups.

## BYOK AI Assistant

The AI assistant runs entirely client-side directly from the Flutter app to the endpoint configured by the user in `/settings/ai`.

- **Supported providers** — DeepSeek (recommended), OpenRouter, and Custom (any OpenAI-compatible endpoint, including local/LAN servers such as Ollama).
- **Credential handling** — API keys, base URLs, and model settings are stored on-device using `flutter_secure_storage` and never written to SQLite diaries, JSON backups, or diagnostic logs.
- **Tool calling & safety** — The model can read selected diary context, add a saved food serving with undo support, or propose edits, photo-estimated foods, and workout programs (including multi-day splits and `custom:*` exercises). Write proposals require explicit user confirmation via an editable preview before committing. Tool validation errors return explicit technical `reason` strings so the model can correct its call or explain the issue.
- **History & idempotency** — Operations validate against current revisions or snapshots and record diary writes and operation receipts inside a single SQLite transaction so retries with the same ID and arguments return the saved result. Conversations and photo attachments stay locally in SQLite (bounded by conversation count and total photo size). Old heavy tool outputs are compacted at full user-turn boundaries to avoid overflowing model context windows.
- **Photo nutrition estimates** — Sent only after explicit **provider-scoped consent** (`providerPreset|normalizedBaseUrl`), normalized in memory with metadata stripped. Changing the provider preset or endpoint URL invalidates prior consent, and clearing settings revokes it. The photo workflow restricts allowed tools and requires separate confirmation before saving a food or diary entry.
- **Client-side web food search** — Provides the `web_search_food` tool directly from the client using DeepSeek Search when configured, with automatic fallback to the public **Open Food Facts** API. External results are treated as untrusted data; ambiguous matches prompt clarifying questions, and new items go through an editable preview (`source: "web"`) before being saved to the personal food library.
- **Device-local voice input** — Uses OS speech recognition via `speech_to_text`. Recognized speech is always placed into an editable text field for review and manual submission.

## Diagnostics

Forma maintains an in-memory local ring buffer of sanitized technical diagnostic events (`AppDiagnostics`, up to 300 entries). `sanitizeDiagnosticText` redacts API keys, URL query secrets (`api_key`, `apikey`, `key`, `token`, `secret`), and local filesystem paths. Diagnostics exclude personal data, diary contents, photos, tool reasons, provider response details, and assistant transcripts. Non-fatal framework/async errors log sanitized summaries without bricking an active session. Users can review and copy the log from Settings when filing a bug report. No diagnostic data is uploaded automatically.
