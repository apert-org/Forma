# Exercise Catalog

The source dataset is [bryllim/workout-guide](https://github.com/bryllim/workout-guide), package 1.0.0. `sources/workout-guide/` preserves the metadata and 906 original 512 × 512 PNG frames for 302 exercises. Source IDs are preserved unchanged. `catalog.json` is the catalog index and `checksums.json` records SHA-256 digests for both source files and built Flutter assets.

`localization.en.json` stores English names, muscle and equipment dictionaries, technique cues, and common errors keyed by source ID. The `search_alias` field retains the source exercise name from Workout Guide. Technique instructions and common errors were authored for Forma.

The bundled Flutter assets in `assets/exercises/` contain a compact 4-bit palette PNG cover preview and a lossless animated WebP for each exercise. Because the source frames are pure white monochrome silhouettes on transparent canvases, the builder strips invisible alpha noise and quantizes alpha to 8 evenly spaced levels (`0..255`), preserving crisp edges and full transparency. Animations play the original poses in a 1-2-3-2 cycle with 450/300/450/300 ms frame durations. Reduced motion falls back to the static PNG preview.

## Verification and Build

```sh
make catalog-check
python3 tools/build_exercises.py --build
python3 tools/build_exercises.py --check --rebuild
```

`make catalog-check` verifies source and asset checksums, localization coverage, legal notices, transparency, frame timing, and the builder unit tests. `--build` regenerates `assets/exercises/`, `data/exercises/catalog.json`, and `data/exercises/checksums.json` directly from the source files. `--check --rebuild` also re-encodes every asset and verifies byte-for-byte parity. All commands run offline with the dependency listed in [tools/requirements.txt](../../tools/requirements.txt).

## Licenses and Attribution

The repository retains the [original Workout Guide notices](../../docs/legal/third-party/exercises/workout-guide): MIT for code and documentation, CC BY-SA 4.0 for images and derived animations, and per-frame attribution for Bryl Lim / Everkinetic. Notices and attribution data are bundled inside `assets/exercises/`. Exercise cards do not currently display per-card authorship separately.
