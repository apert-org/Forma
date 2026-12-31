# Forma

Forma is an open-source, offline-first workout, nutrition, and progress tracker built with Flutter and licensed under [GPL-3.0](LICENSE).

All diaries live locally on your device in SQLite (Drift) with zero accounts, zero telemetry servers, and full JSON backup export and import. An optional bring-your-own-key (BYOK) AI assistant connects directly from your device to the provider you choose.

## Key features

- **Local-first diaries** — Workouts, nutrition, water intake, body weight, and measurements in a single local profile. Everything works offline out of the box.
- **Workouts & exercise catalog** — Build multi-day programs, run active workouts with rest timers, and search the bundled offline exercise catalog with technique instructions and common errors.
- **Nutrition & progress** — Keep a personal food and recipe library, set daily targets, distinguish unknown values from zeros, and track training volume and estimated 1RM progression.
- **JSON backup & restore** — Export and import versioned JSON backups locally while preserving record IDs and unknown (`null`) values.
- **Optional BYOK AI Assistant** — Configure your own provider key in `/settings/ai` for **DeepSeek**, **OpenAI**, **OpenRouter**, **Ollama**, or any **OpenAI-compatible** endpoint. Includes confirmation previews before modifying diary data, optional photo nutrition estimates, device-local voice input, and client-side web food search (DeepSeek Search with Open Food Facts fallback).

## Quick start

See [Development setup](docs/development/SETUP.md) for required SDK versions and verification commands.

```sh
make setup
cd apps/mobile && flutter run
```

## Documentation

| Section | Location |
| --- | --- |
| Mobile app | [apps/mobile](apps/mobile), [Product](docs/product.md), [Design](docs/design.md) |
| Architecture & data | [Architecture](docs/architecture.md), [Drift database](apps/mobile/lib/core/database) |
| Development | [Setup & checks](docs/development/SETUP.md), [Contributing](CONTRIBUTING.md), [AGENTS.md](AGENTS.md) |
| Exercise catalog | [Sources, verification, and licenses](data/exercises/README.md) |
| License | [GNU General Public License v3.0](LICENSE) |

## Attribution

- **Exercise catalog & illustrations** — Derived from the [Workout Guide / Everkinetic](docs/legal/third-party/exercises/workout-guide/ATTRIBUTION.md) dataset under Creative Commons Attribution-ShareAlike (see [LICENSES.md](docs/legal/third-party/exercises/workout-guide/LICENSES.md)).
- **Typography** — [Onest](apps/mobile/assets/fonts/OFL.txt) font licensed under the SIL Open Font License 1.1.

## License

Copyright (C) 2026 Forma contributors. Released under the [GNU General Public License v3.0](LICENSE).
