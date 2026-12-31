"""Build and verify the Workout Guide exercise catalog and Flutter assets offline."""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from io import BytesIO
from pathlib import Path
import re

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / 'data/exercises'
SOURCE = DATA / 'sources/workout-guide'
TARGET = ROOT / 'assets/exercises'
LEGAL = ROOT / 'docs/legal/third-party/exercises/workout-guide'

SEQUENCE = [0, 1, 2, 1]
DURATIONS = [450, 300, 450, 300]
EXPECTED_COUNT = 302
EXPECTED_SIZE = (512, 512)
KINDS = {
    'weight_reps': 'load_reps',
    'bodyweight_reps': 'reps',
    'duration': 'duration',
    'distance_duration': 'duration_distance',
    'assisted_bodyweight': 'assisted_reps',
}
LEGAL_FILES = [
    'LICENSE',
    'LICENSE-ASSETS',
    'LICENSES.md',
    'ATTRIBUTION.md',
    'attributions.json',
]
SLUG_RE = re.compile(r'^[a-z0-9-]+$')

# Source frames are pure white monochrome silhouettes on transparent 512x512 canvases.
# Quantizing alpha to 8 evenly spaced levels with a small noise floor strips invisible
# compression artifacts (a=1..12, a=243..254) while preserving crisp lossless WebP edges.
ALPHA_LEVELS = 8
ALPHA_FLOOR = 12
ALPHA_VALUES = tuple(round(i * 255 / (ALPHA_LEVELS - 1)) for i in range(ALPHA_LEVELS))
ALPHA_INDEX = {val: idx for idx, val in enumerate(ALPHA_VALUES)}
ALPHA_LUT = [
    0
    if v <= ALPHA_FLOOR
    else (255 if v >= 255 - ALPHA_FLOOR else min(ALPHA_VALUES, key=lambda s: abs(s - v)))
    for v in range(256)
]


def required(value: object) -> str:
    if not isinstance(value, str) or not value.strip():
        raise ValueError('Expected nonempty text')
    return value


def encode_json(value: object) -> bytes:
    return (json.dumps(value, ensure_ascii=False, indent=2) + '\n').encode()


def read_json(path: Path):
    return json.loads(path.read_text())


def write_json(path: Path, value: object) -> None:
    path.write_bytes(encode_json(value))


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_file(path: Path) -> str:
    return sha256_bytes(path.read_bytes())


def safe_source_path(relative: str, source_root: Path = SOURCE) -> Path:
    path = source_root / relative
    if not path.resolve().is_relative_to(source_root.resolve()):
        raise ValueError(f'Unsafe source path: {relative}')
    return path


def _assert_monochrome_white(rgba: Image.Image, label: str) -> None:
    colors = rgba.getcolors(maxcolors=65536)
    if colors is None:
        raise ValueError(f'Unexpectedly high color count in monochrome source: {label}')
    for _, (r, g, b, a) in colors:
        if a > 0 and max(255 - r, 255 - g, 255 - b) > 2:
            raise ValueError(f'Non-white opaque pixel {(r, g, b, a)} in {label}')


def _clean_alpha(image: Image.Image, label: str) -> Image.Image:
    rgba = image.convert('RGBA')
    _assert_monochrome_white(rgba, label)
    return rgba.getchannel('A').point(ALPHA_LUT)


def encode_cover_png(image: Image.Image, label: str = '<frame>') -> bytes:
    """Encode a clean 8-level monochrome silhouette as a compact 4-bit palette PNG."""
    alpha = _clean_alpha(image, label)
    palette_img = Image.new('P', alpha.size)
    palette_img.putdata([ALPHA_INDEX[v] for v in alpha.get_flattened_data()])
    palette_img.putpalette([255, 255, 255] * ALPHA_LEVELS)
    palette_img.info['transparency'] = bytes(ALPHA_VALUES)
    buf = BytesIO()
    palette_img.save(buf, format='PNG', optimize=True)
    return buf.getvalue()


def encode_animation_webp(frames: list[Image.Image], label: str = '<exercise>') -> bytes:
    """Encode 3 ordered poses into a 1-2-3-2 lossless animated WebP with clean alpha."""
    cleaned = []
    for idx, frame in enumerate(frames):
        alpha = _clean_alpha(frame, f'{label} frame {idx + 1}')
        white = Image.new('L', alpha.size, 255)
        cleaned.append(Image.merge('RGBA', (white, white, white, alpha)))
    buf = BytesIO()
    cleaned[0].save(
        buf,
        format='WEBP',
        save_all=True,
        append_images=[cleaned[i] for i in SEQUENCE[1:]],
        duration=DURATIONS,
        loop=0,
        lossless=True,
        method=4,
    )
    return buf.getvalue()


def _validate_frames(row: dict, source_root: Path) -> list[Path]:
    frames = row['frames']
    if [f['index'] for f in frames] != [1, 2, 3]:
        raise ValueError(f"Expected three ordered poses for {row['id']}")
    paths = []
    for frame in frames:
        path = safe_source_path(frame['path'], source_root)
        if not path.is_file():
            raise FileNotFoundError(path)
        paths.append(path)
    return paths


def _encode_exercise_media(args: tuple[str, str, list[str]]) -> tuple[str, bytes, bytes]:
    slug, source_id, frame_paths = args
    frames: list[Image.Image] = []
    try:
        for path_str in frame_paths:
            with Image.open(path_str) as image:
                if image.size != EXPECTED_SIZE:
                    raise ValueError(f'Unexpected frame dimensions {image.size} for {source_id}')
                frames.append(image.convert('RGBA'))
        png_bytes = encode_cover_png(frames[0], f'{source_id} cover')
        webp_bytes = encode_animation_webp(frames, source_id)
        return slug, png_bytes, webp_bytes
    finally:
        for frame in frames:
            frame.close()


def _prepare_entries(
    records: list[dict],
    source_root: Path,
    locale: dict,
) -> tuple[list[dict], list[dict], list[tuple[str, str, list[str]]]]:
    if locale['language'] != 'en' or set(locale['exercises']) != {r['id'] for r in records}:
        raise ValueError('Localization must cover exactly the source IDs')
    data_entries = []
    mobile_entries = []
    media_jobs = []
    seen_ids: set[str] = set()
    seen_slugs: set[str] = set()
    for row in records:
        source_id = required(row['id'])
        if source_id in seen_ids:
            raise ValueError(f'Duplicate source ID: {source_id}')
        seen_ids.add(source_id)
        slug = required(row['slug'])
        if not SLUG_RE.fullmatch(slug):
            raise ValueError(f'Unsafe asset slug: {slug}')
        if slug in seen_slugs:
            raise ValueError(f'Duplicate asset slug: {slug}')
        seen_slugs.add(slug)
        if row['exerciseType'] not in KINDS:
            raise ValueError(f"Unknown result kind: {row['exerciseType']}")
        translated = locale['exercises'][source_id]
        if translated['source_name'] != row['name']:
            raise ValueError(f'Localization belongs to a different exercise: {source_id}')
        frame_paths = _validate_frames(row, source_root)
        for idx, path in enumerate(frame_paths):
            with Image.open(path) as image:
                frame = row['frames'][idx]
                if image.size != (frame['width'], frame['height']):
                    raise ValueError(f'Source dimensions differ for {source_id} frame {idx + 1}')
        muscles = [required(row['primaryMuscle'])]
        muscles += [required(m) for m in row['secondaryMuscles']]
        image_name = f'{slug}.png'
        animation_name = f'{slug}.webp'
        media_jobs.append((slug, source_id, [str(p) for p in frame_paths]))
        data_entries.append({
            'id': 'workout-guide:' + source_id,
            'source_id': source_id,
            'source': 'workout-guide',
            'name': required(row['name']),
            'language': 'en',
            'exercise_type': row['exerciseType'],
            'animations': [
                {
                    'variant': 'original',
                    'path': f'assets/exercises/{animation_name}',
                }
            ],
        })
        mobile_entries.append({
            'source_namespace': 'workout-guide',
            'source_id': source_id,
            'name': required(translated['name']),
            'language': 'en',
            'search_alias': required(row['name']),
            'result_kind': KINDS[row['exerciseType']],
            'muscles': [required(locale['muscles'][m]) for m in dict.fromkeys(muscles)],
            'equipment': required(locale['equipment'][row['equipment']]),
            'technique': required(translated['technique']),
            'common_errors': required(translated['common_errors']),
            'image': f'assets/exercises/{image_name}',
            'animation': f'assets/exercises/{animation_name}',
        })
    data_entries.sort(key=lambda x: x['source_id'])
    mobile_entries.sort(key=lambda x: x['source_id'])
    return data_entries, mobile_entries, media_jobs


def build_data_catalog(data_entries: list[dict]) -> dict:
    return {
        'schema_version': 1,
        'animation_format': 'animated_webp',
        'alpha_quantization': {
            'levels': ALPHA_LEVELS,
            'floor': ALPHA_FLOOR,
            'values': list(ALPHA_VALUES),
        },
        'workout_guide_sequence': [1, 2, 3, 2],
        'workout_guide_duration_ms': DURATIONS,
        'exercises': data_entries,
    }


def build_mobile_bundle(
    records: list[dict],
    data: Path = DATA,
    legal: Path = LEGAL,
    localization: dict | None = None,
    source: Path | None = None,
    parallel: bool = False,
) -> tuple[dict[str, bytes], dict]:
    """Build mobile asset files and data catalog index in memory."""
    source_root = source if source is not None else data / 'sources/workout-guide'
    locale = localization if localization is not None else read_json(data / 'localization.en.json')
    data_entries, mobile_entries, media_jobs = _prepare_entries(records, source_root, locale)
    files: dict[str, bytes] = {}
    if parallel and len(media_jobs) > 1:
        with ThreadPoolExecutor() as pool:
            results = list(pool.map(_encode_exercise_media, media_jobs))
    else:
        results = [_encode_exercise_media(job) for job in media_jobs]
    for slug, png_bytes, webp_bytes in results:
        files[f'{slug}.png'] = png_bytes
        files[f'{slug}.webp'] = webp_bytes
    files['catalog.json'] = encode_json({'schema_version': 1, 'exercises': mobile_entries})
    for name in LEGAL_FILES:
        files[name] = (legal / name).read_bytes()
    return files, build_data_catalog(data_entries)


def compute_checksums(data_dir: Path = DATA, target_dir: Path = TARGET) -> dict[str, dict[str, str]]:
    return {
        'data': {
            p.relative_to(data_dir).as_posix(): sha256_file(p)
            for p in sorted(data_dir.rglob('*'))
            if p.is_file() and p.name != 'checksums.json'
        },
        'assets': {
            p.relative_to(target_dir).as_posix(): sha256_file(p)
            for p in sorted(target_dir.rglob('*'))
            if p.is_file()
        },
    }


def build() -> None:
    rows = read_json(SOURCE / 'exercises.json')
    files, data_catalog = build_mobile_bundle(rows, parallel=True)
    TARGET.mkdir(parents=True, exist_ok=True)
    for name, content in files.items():
        (TARGET / name).write_bytes(content)
    for path in list(TARGET.rglob('*')):
        if path.is_file() and path.relative_to(TARGET).as_posix() not in files:
            path.unlink()
    write_json(DATA / 'catalog.json', data_catalog)
    write_json(DATA / 'checksums.json', compute_checksums())
    png_bytes = sum(len(v) for k, v in files.items() if k.endswith('.png'))
    webp_bytes = sum(len(v) for k, v in files.items() if k.endswith('.webp'))
    total_bytes = sum(len(v) for v in files.values())
    print(
        f'Built {len(rows)} exercises ({len(files)} files): '
        f'webp={webp_bytes / 1024 / 1024:.2f} MB, '
        f'png={png_bytes / 1024 / 1024:.2f} MB, '
        f'total={total_bytes / 1024 / 1024:.2f} MB'
    )


def _verify_media_file(png_path: Path, webp_path: Path, source_id: str) -> None:
    with Image.open(png_path) as cover:
        if cover.format != 'PNG' or cover.size != EXPECTED_SIZE:
            raise AssertionError(f'Invalid cover PNG: {source_id}')
        if cover.convert('RGBA').getextrema()[3][0] != 0:
            raise AssertionError(f'Cover PNG missing transparency: {source_id}')
    with Image.open(webp_path) as anim:
        if anim.format != 'WEBP' or anim.n_frames != 4:
            raise AssertionError(f'Invalid animated WebP: {source_id}')
        if anim.info.get('loop') != 0:
            raise AssertionError(f'Animated WebP loop != 0: {source_id}')
        for idx in range(len(SEQUENCE)):
            anim.seek(idx)
            rgba = anim.convert('RGBA')
            if rgba.size != EXPECTED_SIZE:
                raise AssertionError(f'Animated WebP size mismatch: {source_id}')
            if rgba.getextrema()[3][0] != 0:
                raise AssertionError(f'Animated WebP missing transparency: {source_id}')
            if anim.info.get('duration') != DURATIONS[idx]:
                raise AssertionError(f'Animated WebP duration mismatch: {source_id}')


def check(rebuild: bool = False) -> None:
    expected_checksums = read_json(DATA / 'checksums.json')
    actual_checksums = compute_checksums()
    if set(actual_checksums['data']) != set(expected_checksums['data']):
        raise AssertionError('Unexpected or missing files in data/exercises/')
    for rel, expected in expected_checksums['data'].items():
        if actual_checksums['data'][rel] != expected:
            raise AssertionError(f'Source checksum mismatch: data/exercises/{rel}')
    if set(actual_checksums['assets']) != set(expected_checksums['assets']):
        raise AssertionError('Unexpected or missing files in assets/exercises/')
    for rel, expected in expected_checksums['assets'].items():
        if actual_checksums['assets'][rel] != expected:
            raise AssertionError(f'Asset checksum mismatch: assets/exercises/{rel}')

    rows = read_json(SOURCE / 'exercises.json')
    locale = read_json(DATA / 'localization.en.json')
    if len(rows) != EXPECTED_COUNT:
        raise AssertionError(f'Expected {EXPECTED_COUNT} exercises, found {len(rows)}')
    data_entries, mobile_entries, _ = _prepare_entries(rows, SOURCE, locale)

    expected_data_catalog = encode_json(build_data_catalog(data_entries))
    if (DATA / 'catalog.json').read_bytes() != expected_data_catalog:
        raise AssertionError('data/exercises/catalog.json differs from generated output')
    expected_mobile_catalog = encode_json({'schema_version': 1, 'exercises': mobile_entries})
    if (TARGET / 'catalog.json').read_bytes() != expected_mobile_catalog:
        raise AssertionError('assets/exercises/catalog.json differs from generated output')
    for name in LEGAL_FILES:
        if (TARGET / name).read_bytes() != (LEGAL / name).read_bytes():
            raise AssertionError(f'Legal notice differs: assets/exercises/{name}')

    for row in rows:
        _verify_media_file(
            TARGET / f"{row['slug']}.png",
            TARGET / f"{row['slug']}.webp",
            row['id'],
        )

    if rebuild:
        files, _ = build_mobile_bundle(rows, parallel=True)
        for name, content in files.items():
            if (TARGET / name).read_bytes() != content:
                raise AssertionError(f'Rebuilt asset differs: assets/exercises/{name}')

    print(
        f'OK: {len(rows)} exercises, {len(actual_checksums["assets"])} assets verified '
        f'(checksums, localization, legal notices, transparency, frame timing'
        f'{", byte-for-byte rebuild" if rebuild else ""})'
    )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument('--build', action='store_true', help='Rebuild catalog and optimized assets')
    mode.add_argument('--check', action='store_true', help='Verify catalog, checksums, and assets')
    parser.add_argument(
        '--rebuild',
        action='store_true',
        help='With --check, re-encode every asset and verify byte-for-byte parity',
    )
    args = parser.parse_args()
    if args.build:
        build()
    else:
        check(rebuild=args.rebuild)


if __name__ == '__main__':
    main()
