# Working on Forma

- Write code, filenames, identifiers, comments, documentation, and commit messages in clear, idiomatic English.
- Check `git status --short` before making changes and preserve unrelated work. Keep changes scoped to the task.
- Start from [README](README.md), open docs relevant to your task, and verify them against the code. Keep affected documentation up to date.
- Preserve local data integrity, migration history, atomic writes, and immutable historical snapshots. Keep unknown values as `null` rather than guessing or defaulting to zero.
- Store BYOK AI provider keys exclusively in device secure storage (`flutter_secure_storage`). Exclude API keys, personal data, photos, diary contents, and conversations from logs and diagnostics.
- Preserve all third-party licenses and attribution notices (Workout Guide / Everkinetic CC BY-SA and Onest OFL-1.1).
- Run checks matching your change: `make docs-check` for Markdown, targeted tests for code changes, and `make check` before merging or releasing. For UI changes, follow [motion and accessibility](docs/design.md#motion-and-accessibility). Report which checks passed and what could not be verified.
- Keep `LICENSE` (GPL-3.0) intact. Do not commit secrets, keystores, local `.env` files, or local database files.
