<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/logo-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/logo-light.svg">
    <img src="docs/assets/logo-light.svg" alt="Forma logo" width="88" height="88">
  </picture>
</p>

<h1 align="center">Forma</h1>

<p align="center">
  <strong>A private, offline-first workout, nutrition, and progress tracker that lives completely on your phone.</strong>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-5EA58C.svg" alt="License: GPL-3.0"></a>
  <a href="https://github.com/apert-org/Forma/actions/workflows/ci.yml"><img src="https://github.com/apert-org/Forma/actions/workflows/ci.yml/badge.svg" alt="CI status"></a>
  <img src="https://img.shields.io/badge/built%20with-Flutter-54C5F8.svg?logo=flutter&logoColor=white" alt="Built with Flutter">
  <img src="https://img.shields.io/badge/offline--first-100%25-3A3A40.svg" alt="100% Offline-First">
  <img src="https://img.shields.io/badge/no%20account-zero%20tracking-3A3A40.svg" alt="No Account, Zero Tracking">
</p>

Forma brings workouts, nutrition, water intake, and body progress together in one private app. Everything is stored locally on your device with no sign-up, no subscription, no ads, and no tracking servers. If you want help logging meals or building a routine, you can optionally connect your own AI provider.

<p align="center">
  <img src="docs/assets/hero-banner.png" alt="Forma dark-mode preview featuring the Bench Press exercise detail, Today overview, and Progress tracker" width="100%">
</p>

<details>
<summary><strong>Screenshots</strong> — Today, Workouts, Nutrition, Progress &amp; AI Assistant</summary>

<br>

<table align="center">
  <tr>
    <td align="center" width="20%">
      <img src="docs/assets/screenshots/today.png" alt="Forma Today overview screen with workout, calories, macros, water, and weight" width="160"><br>
      <strong>Today</strong><br>
      <sub>Daily overview</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/assets/screenshots/workouts.png" alt="Forma Workouts screen showing training schedule and Push/Pull/Legs routine" width="160"><br>
      <strong>Workouts</strong><br>
      <sub>Programs &amp; sessions</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/assets/screenshots/nutrition.png" alt="Forma Nutrition diary screen showing daily calories, macros, and meal log" width="160"><br>
      <strong>Nutrition</strong><br>
      <sub>Macros &amp; meal log</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/assets/screenshots/progress.png" alt="Forma Progress screen showing body weight chart, volume, calories, and consistency calendar" width="160"><br>
      <strong>Progress</strong><br>
      <sub>Weight, volume &amp; streak</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/assets/screenshots/assistant.png" alt="Forma optional bring-your-own-key AI assistant settings with DeepSeek, OpenRouter, and Custom presets" width="160"><br>
      <strong>AI Assistant</strong><br>
      <sub>BYOK provider setup</sub>
    </td>
  </tr>
</table>

</details>

## What You Can Do

### Workouts & 302 Offline Exercises
- Build custom multi-day training programs (like Push / Pull / Legs or Full Body) or start a quick workout anytime.
- Follow active sessions with live set logging, automatic rest timers, sound/vibration alerts, and haptics.
- Browse **302 built-in illustrated exercises** completely offline, with animations, target muscles, step-by-step technique cues, and common mistakes.
- Create your own custom exercises when you need something outside the catalog.

### Nutrition & Water Diary
- Maintain a **personal food library** with custom portions (bowls, scoops, fillets, and grams) and track daily calories, protein, fat, carbs, and water intake.
- Unknown nutrition values stay blank instead of defaulting to zero, so incomplete entries are clearly marked.
- Edit your daily calorie, macro, and hydration targets anytime without rewriting past history.

### Progress & Strength Analytics
- Track body weight and measurements (waist, chest, hips, or custom metrics) over time, with charts that show real gaps instead of fabricating missing days.
- Follow your monthly training volume, calorie log, **workout consistency calendar**, estimated **1RM personal records**, and an interactive **muscle map** (front & back, 7-day & 30-day views).

### Full Ownership & Local Backups
- Everything is stored locally on your device and works completely offline.
- Export and restore **JSON backups** as files or via copy/paste without overwriting existing records.
- Copy a privacy-safe diagnostic log from Settings if you need to report a bug.

### Optional AI Assistant (Bring Your Own Key)
- Forma works 100% without AI. If you choose to enable it in **Settings → AI Assistant**, the app connects **directly from your phone** to **DeepSeek** *(recommended — native web food search and photo food recognition)*, **OpenRouter**, or **Custom** *(any OpenAI-compatible API)*.
- Estimate meals from a **photo** (with explicit confirmation before anything is sent), dictate notes using your phone's built-in **voice input** (it only fills the text box so you can edit before sending), or look up packaged foods via **web food search** (DeepSeek Search with automatic **Open Food Facts** fallback).
- Changes to your diary always show a clear, **editable confirmation preview** before anything is saved. API keys stay strictly inside your device's secure storage and are never included in backups or logs.

## Getting Started

### Install the App (For Everyone)
1. **Android:** Open the [GitHub Releases](https://github.com/apert-org/Forma/releases) page on your phone and download the latest `.apk` file.
2. Tap the downloaded file and allow installation from your browser or file manager if Android asks.
3. Open **Forma** and start tracking right away — no account required.

> **iOS:** Prebuilt App Store releases are not available yet, so iPhone users can currently build and install Forma from source using Xcode on a Mac.

### Build from Source (For Developers)
See [CONTRIBUTING.md](CONTRIBUTING.md) for pinned SDK versions and contributor workflow.

```sh
git clone https://github.com/apert-org/Forma.git
cd Forma
flutter pub get
flutter run
```

To build a release APK or run the full verification suite:

```sh
flutter build apk --release
make check
```

## Documentation

| Document | Description |
| --- | --- |
| [Architecture](docs/architecture.md) | Local SQLite schema, backup format, BYOK AI design & diagnostics |
| [Design System](docs/design.md) | Visual language, themes, motion & accessibility guidelines |
| [Exercise Catalog](data/exercises/README.md) | Exercise sources, build verification & third-party licenses |
| [Contributing](CONTRIBUTING.md) | Setup, formatting, testing & pull request workflow |
| [License](LICENSE) | GNU General Public License v3.0 |

## Attributions

- **Exercise catalog & illustrations** — Derived from the [Workout Guide / Everkinetic](docs/legal/third-party/exercises/workout-guide/ATTRIBUTION.md) dataset under Creative Commons Attribution-ShareAlike (see [LICENSES.md](docs/legal/third-party/exercises/workout-guide/LICENSES.md)).
- **Icons** — Bundled [Solar Icons](docs/legal/third-party/icons/solar/ATTRIBUTION.md) by 480 Design under Creative Commons Attribution 4.0 (CC BY 4.0).
- **Typography** — [Onest](assets/fonts/OFL.txt) font family licensed under the SIL Open Font License 1.1.

## License

Crafted by [Apert](https://github.com/apert-org) · Copyright (C) 2026 Forma contributors · Released under the [GNU General Public License v3.0](LICENSE).
