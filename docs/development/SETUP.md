# Development setup and verification

## Prerequisites

- Git
- Flutter SDK pinned in [`.fvmrc`](../../.fvmrc) (with its bundled Dart on `PATH`)
- Python pinned in [`.python-version`](../../.python-version) with `venv` and `pip`
- Android SDK and JDK 17 (for Android builds/emulators) or Xcode on macOS (for iOS builds)

## Initial setup

From the repository root:

```sh
make setup
```

`make setup` verifies pinned tool versions, creates `.venv`, installs locked Python dependencies from [`tools/requirements.txt`](../../tools/requirements.txt), and runs `flutter pub get --enforce-lockfile` inside `apps/mobile`.

## Running the app

List connected devices or emulators:

```sh
flutter devices
flutter emulators
```

Run on a selected device from the repository root:

```sh
make mobile-run
```

Or specify a device explicitly:

```sh
cd apps/mobile
flutter run -d <device-id>
```

The app runs completely offline out of the box with no extra environment flags or local server setup required.

## Configuring the optional BYOK AI Assistant

To test AI features, open **Settings → AI Assistant** (`/settings/ai`) inside the running app and choose a provider:

- **DeepSeek** — API key and model (default DeepSeek endpoints)
- **OpenAI** — API key and model
- **OpenRouter** — API key and model
- **Ollama** — Local/LAN server URL and model (no API key required)
- **Custom OpenAI-compatible** — Custom base URL, optional API key, and model

Credentials are stored locally in `flutter_secure_storage`. When using Ollama from an Android emulator, point the URL to `http://10.0.2.2:11434` (or use `adb reverse tcp:11434 tcp:11434`).

## Verification commands

| Command (from repo root) | Purpose |
| --- | --- |
| `make toolchain-check` | Verify pinned Python, Flutter, bundled Dart, and app versions |
| `make docs-check` | Check local Markdown links and heading anchors |
| `make format` / `make format-check` | Format Dart files / verify formatting without modifying files |
| `make analyze` | Run `flutter analyze --no-pub` |
| `make mobile-test` | Run Flutter unit and widget tests (`--no-pub --concurrency=1`) |
| `make catalog-check` | Verify exercise catalog sources, builder determinism, and unit tests |
| `make check` | Run the full verification suite (`toolchain-check`, `docs-check`, `format-check`, `analyze`, `mobile-test`, `catalog-check`) |

Targets automatically prefer `.venv/bin/python` when available.

## Code generation and goldens

- After editing Drift schema files, regenerate code from `apps/mobile`:
  ```sh
  dart run build_runner build
  ```
  Remember to add a forward-compatible migration and test data from prior schema versions.
- To update a golden image test from `apps/mobile`, run:
  ```sh
  flutter test --no-pub --update-goldens test/<path_test.dart>
  ```
  Inspect the updated image before committing.
- Run Flutter tests and builds sequentially for the same project. After running debug or integration tests, use a clean build without `--no-pub` before shipping a release artifact.
