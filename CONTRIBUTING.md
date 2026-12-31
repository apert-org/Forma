# Contributing to Forma

Thank you for contributing to Forma! Forma is licensed under the [GNU General Public License v3.0](LICENSE).

## Prerequisites

- Git
- Flutter SDK pinned in [`.fvmrc`](.fvmrc) (with its bundled Dart on `PATH`)
- Python 3.12+ with `venv` and `pip` (for documentation and exercise catalog tooling)
- Android SDK and JDK 17 (for Android builds/emulators) or Xcode on macOS (for iOS builds)

## Setup & Running

From the repository root (the Flutter project lives directly at the root in [`lib/`](lib), [`test/`](test), [`android/`](android), and [`ios/`](ios)):

```sh
make setup
```

`make setup` creates `.venv`, installs locked Python dependencies from [`tools/requirements.txt`](tools/requirements.txt), and runs `flutter pub get --enforce-lockfile`.

The offline exercise catalog is built and verified with the unified script [`tools/build_exercises.py`](tools/build_exercises.py) (invoked via `make catalog-check`).

Run the app on a connected device or emulator:

```sh
make run
# or specify a device explicitly:
flutter run -d <device-id>
```

Forma runs completely offline out of the box. To test the optional BYOK AI assistant, open **Settings → AI Assistant** (`/settings/ai`) and configure DeepSeek, OpenAI, OpenRouter, Ollama (`http://10.0.2.2:11434` on an Android emulator, or via `adb reverse tcp:11434 tcp:11434`), or a custom OpenAI-compatible endpoint.

After editing Drift schema files, regenerate database code from the repository root:

```sh
dart run build_runner build
```

Remember to add a forward-compatible migration and test data from prior schema versions.

## Workflow

1. Check `git status --short` before making edits and keep unrelated changes intact.
2. Start from [README](README.md) and read the docs relevant to your area ([architecture](docs/architecture.md), [design](docs/design.md)).
3. Keep code, identifiers, filenames, comments, documentation, and commit messages in clear English.
4. Preserve local data integrity: keep migrations forward-compatible, writes atomic, snapshots of past logs immutable when templates/foods change, and unknown values as `null`.
5. Keep AI API keys exclusively in device secure storage (`flutter_secure_storage`). Never log secrets, API keys, personal diary contents, photos, or assistant conversations.
6. Preserve all third-party licenses and attribution notices, especially in [data/exercises](data/exercises/README.md), [workout-guide notices](docs/legal/third-party/exercises/workout-guide/ATTRIBUTION.md), [Solar Icons notice](docs/legal/third-party/icons/solar/ATTRIBUTION.md), and [Onest OFL](assets/fonts/OFL.txt).

## Checks

Choose checks matching your changes (targets automatically prefer `.venv/bin/python` when available):

- Markdown/documentation: `make docs-check`
- Dart formatting: `make format-check` (or `make format` to apply)
- Static analysis: `make analyze`
- Flutter tests: `make test`
- Exercise catalog: `make catalog-check`
- Full verification suite: `make check`

For UI changes, verify both light and dark themes, narrow screens, text scaling up to 200%, open keyboard states where applicable, and reduced motion ([motion and accessibility](docs/design.md#motion-and-accessibility)).

## Pull requests

- Keep changes focused and explain why the change is needed.
- Include the checks you ran and note anything that could not be verified locally.
- Do not commit API keys, signing keystores, local `.env` files, or `.db`/`.sqlite` diary files.
- Ensure `git diff --exit-code` passes after running `make check`.

By submitting a contribution, you agree that your work will be licensed under [GPL-3.0](LICENSE).
