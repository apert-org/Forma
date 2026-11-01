"""Build the read-only mobile bundle from the audited Workout Guide source."""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / 'data/exercises'
TARGET = ROOT / 'apps/mobile/assets/exercises'
LEGAL = ROOT / 'docs/legal/third-party/exercises/workout-guide'
KINDS = {'weight_reps': 'load_reps', 'bodyweight_reps': 'reps',
         'duration': 'duration', 'distance_duration': 'duration_distance',
         'assisted_bodyweight': 'assisted_reps'}


def required(value):
    if not isinstance(value, str) or not value.strip():
        raise ValueError('Expected nonempty text')
    return value


def encode(value):
    return (json.dumps(value, ensure_ascii=False, indent=2) + '\n').encode()


def build(records, data=DATA, legal=LEGAL, localization=None):
    locale = localization if localization is not None else json.loads((data / "localization.en.json").read_text())
    if locale["language"] != "en" or set(locale["exercises"]) != {r["id"] for r in records}:
        raise ValueError("Localization must cover exactly the source IDs")
    files = {}
    exercises = []
    seen = set()
    for row in records:
        source_id = required(row['id'])
        if source_id in seen:
            raise ValueError('Duplicate source ID')
        seen.add(source_id)
        translated = locale['exercises'][source_id]
        if translated['source_name'] != row['name']:
            raise ValueError('Localization belongs to a different exercise')
        slug = required(row['slug'])
        if any(c not in 'abcdefghijklmnopqrstuvwxyz0123456789-' for c in slug):
            raise ValueError('Unsafe asset slug')
        if row['exerciseType'] not in KINDS:
            raise ValueError('Unknown result kind')
        muscles = [required(row['primaryMuscle'])]
        muscles += [required(x) for x in row['secondaryMuscles']]
        image = f'{slug}.png'
        animation = f'{slug}.webp'
        if image in files or animation in files:
            raise ValueError('Duplicate asset slug')
        frames = row['frames']
        if [f['index'] for f in frames] != [1, 2, 3]:
            raise ValueError('Expected three ordered poses')
        first = data / 'sources/workout-guide' / frames[0]['path']
        if not first.resolve().is_relative_to((data / 'sources/workout-guide').resolve()):
            raise ValueError('Unsafe source path')
        for frame in frames:
            path = data / 'sources/workout-guide' / frame['path']
            if not path.resolve().is_relative_to((data / 'sources/workout-guide').resolve()):
                raise ValueError('Unsafe source path')
            if not path.is_file():
                raise FileNotFoundError(path)
        files[image] = first.read_bytes()
        files[animation] = (data / 'animations/workout-guide' / animation).read_bytes()
        exercises.append({'source_namespace': 'workout-guide', 'source_id': source_id,
                          'name': required(translated['name']), 'language': 'en',
                          'search_alias': required(row['name']),
                          'result_kind': KINDS[row['exerciseType']],
                          'muscles': [required(locale['muscles'][m]) for m in dict.fromkeys(muscles)],
                          'equipment': required(locale['equipment'][row['equipment']]),
                          'technique': required(translated['technique']),
                          'common_errors': required(translated['common_errors']),
                          'image': 'assets/exercises/' + image,
                          'animation': 'assets/exercises/' + animation})
    files['catalog.json'] = encode({'schema_version': 1, 'exercises': sorted(
        exercises, key=lambda x: x['source_id'])})
    # Keep full per-frame credits outside exercise working records.
    for name in ['LICENSE', 'LICENSE-ASSETS', 'LICENSES.md', 'ATTRIBUTION.md', 'attributions.json']:
        files[name] = (legal / name).read_bytes()
    return files


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    rows = json.loads((DATA / 'sources/workout-guide/exercises.json').read_text())
    files = build(rows)
    if args.check:
        actual = {str(p.relative_to(TARGET)) for p in TARGET.rglob('*') if p.is_file()}
        if actual != set(files):
            raise ValueError('Mobile bundle file set differs; rebuild catalog')
        for name, content in files.items():
            if (TARGET / name).read_bytes() != content:
                raise ValueError(f'Mobile bundle differs: {name}')
    else:
        TARGET.mkdir(parents=True, exist_ok=True)
        for name, content in files.items():
            (TARGET / name).write_bytes(content)
        for path in TARGET.rglob('*'):
            if path.is_file() and str(path.relative_to(TARGET)) not in files:
                path.unlink()
    print(f'Mobile catalog: {len(rows)} exercises, {len(files)} verified files')


if __name__ == '__main__':
    main()
