# Forma Architecture

Forma is a local-first Flutter application backed by SQLite via Drift, using Riverpod for state management and `go_router` for navigation. Inside each feature module, presentation calls application operations while domain models stay independent of Flutter, HTTP, and SQL.

| Area | Location |
| --- | --- |
| Local database & migrations | [apps/mobile/lib/core/database](../apps/mobile/lib/core/database) |
| Design system & tokens | [apps/mobile/lib/design_system](../apps/mobile/lib/design_system) |
| Settings & JSON backup/restore | [apps/mobile/lib/features/settings](../apps/mobile/lib/features/settings) |
| BYOK AI assistant & web food search | [apps/mobile/lib/features/assistant](../apps/mobile/lib/features/assistant) |
| Workouts & exercise catalog | [apps/mobile/lib/features/workouts](../apps/mobile/lib/features/workouts) |
| Nutrition, foods, recipes & water | [apps/mobile/lib/features/nutrition](../apps/mobile/lib/features/nutrition) |
| Progress & personal records | [apps/mobile/lib/features/progress](../apps/mobile/lib/features/progress) |
| Today overview | [apps/mobile/lib/features/today](../apps/mobile/lib/features/today) |
| Local onboarding profile | [apps/mobile/lib/features/onboarding](../apps/mobile/lib/features/onboarding) |

## Ownership and precision

- All diary data belongs to a single local profile stored on the device. There is no remote account system or cloud database.
- Editing a workout template, food item, recipe, or daily target preserves snapshots of past events, active workout contents, and historical targets. Edits are guarded by revisions. UUIDs are generated before writes; imports keep original IDs while copies generate new IDs.
- In domain calculations, weights and nutrients use milligrams, energy uses thousandths of a kilocalorie, water volume uses milliliters, distances use millimeters, and durations use milliseconds. Existing SQLite nutrition and target columns also store `REAL` values in kcal/g. Exported JSON keeps actual units. Rounding happens at storage write boundaries; UI formatting is separate.
- Unknown values are stored as `null`. Totals sum known values and explicitly mark completeness when any entry is missing data. Serving sizes and recipe yields must be positive. Training tonnage counts external load on completed sets; body weight and assistance are tracked separately.
- Diary dates are stored as `YYYY-MM-DD` strings so timezone changes do not shift historical entries. Event timestamps use UTC. Weeks start on Monday.
- SQLite schema v5 stores local assistant conversation history and attachments alongside workout, nutrition, water, body weight, measurement, and profile tables.

## Local backup and restore

- JSON export writes a versioned backup (`forma_export_version=1`, `schema_version=5`, capped at 50 MiB) covering programs, completed workouts, active workout sessions, personal foods, recipes, nutrition logs, water, targets, progress entries, profile details, and rest timer settings.
- Export preserves original record IDs and values, including `null` for unknown fields.
- Import accepts schema versions v4 and v5 and inserts missing IDs within a single database transaction.
- API keys, secure storage credentials, photos, assistant conversation history, assistant operation receipts, and diagnostics are excluded from JSON backups.

## BYOK AI Assistant

The AI assistant runs entirely client-side directly from the Flutter app to the endpoint configured by the user in `/settings/ai`.

- **Supported providers** — DeepSeek, OpenAI, OpenRouter, Ollama (local/LAN), and custom OpenAI-compatible HTTP endpoints.
- **Credential handling** — API keys, base URLs, and model settings are stored on-device using `flutter_secure_storage` and never written to SQLite diaries, JSON backups, or diagnostic logs.
- **Tool calling & safety** — The model can read selected diary context, add a saved food serving with undo support, or propose edits, photo-estimated foods, and workout programs (including multi-day splits and `custom:*` exercises). Write proposals require explicit user confirmation via an editable preview before committing. Tool validation errors return explicit technical `reason` strings so the model can correct its call or explain the issue.
- **History & idempotency** — Operations validate against current revisions or snapshots and record diary writes and operation receipts inside a single SQLite transaction so retries with the same ID and arguments return the saved result. Conversations and photo attachments stay locally in SQLite (bounded by conversation count and total photo size). Old heavy tool outputs are compacted at full user-turn boundaries to avoid overflowing model context windows.
- **Photo nutrition estimates** — Sent only after explicit user consent, normalized in memory with metadata stripped. The photo workflow restricts allowed tools and requires separate confirmation before saving a food or diary entry.
- **Client-side web food search** — Provides the `web_search_food` tool directly from the client using DeepSeek Search when configured, with automatic fallback to the public **Open Food Facts** API. External results are treated as untrusted data; ambiguous matches prompt clarifying questions, and new items go through an editable preview (`source: "web"`) before being saved to the personal food library.
- **Device-local voice input** — Uses OS speech recognition via `speech_to_text`. Recognized speech is always placed into an editable text field for review and manual submission.

## Diagnostics

Forma maintains an in-memory local ring buffer of technical diagnostic events (`AppDiagnostics`, up to 300 entries). Diagnostics exclude API keys, tokens, personal data, diary contents, photos, and assistant transcripts. Users can review and copy the log from Settings when filing a bug report. No diagnostic data is uploaded automatically.
