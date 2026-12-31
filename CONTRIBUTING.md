# Contributing to Forma

Thank you for contributing to Forma! Forma is licensed under the [GNU General Public License v3.0](LICENSE).

## Workflow

1. Check `git status --short` before making edits and keep unrelated changes intact.
2. Start from [README](README.md) and read the docs relevant to your area ([product](docs/product.md), [architecture](docs/architecture.md), [design](docs/design.md), [development setup](docs/development/SETUP.md)).
3. Keep code, identifiers, filenames, comments, documentation, and commit messages in clear English.
4. Preserve local data integrity: keep migrations forward-compatible, writes atomic, snapshots of past logs immutable when templates/foods change, and unknown values as `null`.
5. Keep AI API keys exclusively in device secure storage (`flutter_secure_storage`). Never log secrets, API keys, personal diary contents, photos, or assistant conversations.
6. Preserve all third-party licenses and attribution notices, especially in [data/exercises](data/exercises/README.md), [workout-guide notices](docs/legal/third-party/exercises/workout-guide/ATTRIBUTION.md), and [Onest OFL](apps/mobile/assets/fonts/OFL.txt).

## Checks

Choose checks matching your changes:

- Markdown/documentation: `make docs-check`
- Dart formatting: `make format-check` (or `make format` to apply)
- Static analysis: `make analyze`
- Flutter tests: `make mobile-test`
- Exercise catalog: `make catalog-check`
- Full verification suite: `make check`

For UI changes, verify both light and dark themes, narrow screens, text scaling up to 200%, open keyboard states where applicable, and reduced motion ([motion and accessibility](docs/design.md#motion-and-accessibility)).

## Pull requests

- Keep changes focused and explain why the change is needed.
- Include the checks you ran and note anything that could not be verified locally.
- Do not commit API keys, signing keystores, local `.env` files, or `.db`/`.sqlite` diary files.
- Ensure `git diff --exit-code` passes after running `make check`.

By submitting a contribution, you agree that your work will be licensed under [GPL-3.0](LICENSE).
