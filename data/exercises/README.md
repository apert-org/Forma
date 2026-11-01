# Exercise Catalog

The source dataset is [bryllim/workout-guide](https://github.com/bryllim/workout-guide), package 1.0.0. `sources/workout-guide/` preserves the metadata and 906 original 512 × 512 PNG frames for 302 exercises. Source IDs are preserved unchanged. `catalog.json` is the catalog index, `import-report.json` records provenance and source SHA-256 digests, and `checksums.json` verifies dataset integrity.

`localization.en.json` stores English names, muscle and equipment dictionaries, technique cues, and common errors keyed by source ID. The `search_alias` field retains the source exercise name from Workout Guide. Technique instructions and common errors were authored for Forma and still require expert review.

The mobile bundle contains a PNG preview and a lossless animated WebP for each exercise. Animations play the original poses in a 1-2-3-2 cycle with 450/300/450/300 ms frame durations. Reduced motion falls back to the static PNG preview.

## Verification and Build

```sh
make catalog-check
python3 tools/prepare_exercise_catalog.py --build --verify
python3 tools/build_mobile_catalog.py
```

The first command verifies the source files, frames, localization, and byte-for-byte parity with the mobile bundle. The second rebuilds the index and animations; the third rebuilds the Flutter assets. All three run offline with the dependencies listed in [tools/requirements.txt](../../tools/requirements.txt).

## Licenses and Attribution

The repository retains the [original Workout Guide notices](../../docs/legal/third-party/exercises/workout-guide): MIT for code and documentation, CC BY-SA 4.0 for images and derived animations, and per-frame attribution for Bryl Lim / Everkinetic. Notices and attribution data are bundled inside the mobile package. Exercise cards do not currently display per-card authorship separately. Final rights confirmation for release remains open.
