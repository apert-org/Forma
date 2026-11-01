"""Build and verify the sole retained Workout Guide source, entirely offline."""
import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / 'data/exercises'
SOURCE = DATA / 'sources/workout-guide'
SEQUENCE = [0, 1, 2, 1]
DURATIONS = [450, 300, 450, 300]


def read(path):
    return json.loads(path.read_text())


def write(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + '\n')


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def source_path(relative):
    path = SOURCE / relative
    if not path.resolve().is_relative_to(SOURCE.resolve()):
        raise ValueError('Unsafe source path')
    return path


def build():
    entries = []
    for exercise in read(SOURCE / 'exercises.json'):
        if [f['index'] for f in exercise['frames']] != [1, 2, 3]:
            raise ValueError('Expected three ordered source poses')
        frames = []
        for frame in exercise['frames']:
            with Image.open(source_path(frame['path'])) as image:
                if image.size != (frame['width'], frame['height']):
                    raise ValueError('Source dimensions differ')
                frames.append(image.convert('RGBA'))
        relative = f"animations/workout-guide/{exercise['slug']}.webp"
        target = DATA / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        frames[0].save(target, format='WEBP', save_all=True,
                       append_images=[frames[i] for i in SEQUENCE[1:]],
                       duration=DURATIONS, loop=0, lossless=True, method=4)
        entries.append({'id': 'workout-guide:' + exercise['id'],
                        'source_id': exercise['id'], 'source': 'workout-guide',
                        'name': exercise['name'], 'language': 'en',
                        'exercise_type': exercise['exerciseType'],
                        'animations': [{'variant': 'original', 'path': relative}]})
    write(DATA / 'catalog.json', {'schema_version': 1,
                                'animation_format': 'animated_webp',
                                'workout_guide_sequence': [1, 2, 3, 2],
                                'workout_guide_duration_ms': DURATIONS,
                                'exercises': entries})
    refresh_checksums()


def refresh_checksums():
    write(DATA / 'checksums.json', {
        p.relative_to(DATA).as_posix(): digest(p)
        for p in sorted(DATA.rglob('*'))
        if p.is_file() and p.name != 'checksums.json'})


def verify():
    expected = read(DATA / 'checksums.json')
    actual = {p.relative_to(DATA).as_posix() for p in DATA.rglob('*')
              if p.is_file() and p.name != 'checksums.json'}
    assert actual == set(expected), 'Unexpected or missing source files'
    for relative, checksum in expected.items():
        assert digest(DATA / relative) == checksum, relative
    for item in read(DATA / 'import-report.json')['copied_files']:
        assert digest(ROOT / item['target']) == item['sha256'], item['target']
    rows = read(SOURCE / 'exercises.json')
    entries = read(DATA / 'catalog.json')['exercises']
    assert len(rows) == len(entries) == 302
    assert len({x['id'] for x in entries}) == 302
    assert all(e['source'] == 'workout-guide' for e in entries)
    by_id = {e['source_id']: e for e in entries}
    for row in rows:
        entry = by_id[row['id']]
        assert entry['name'] == row['name']
        assert entry['exercise_type'] == row['exerciseType']
        assert [f['index'] for f in row['frames']] == [1, 2, 3]
        with Image.open(DATA / entry['animations'][0]['path']) as animation:
            assert animation.format == 'WEBP' and animation.n_frames == 4
            assert animation.info.get('loop') == 0
            for index, original in enumerate(SEQUENCE):
                animation.seek(index)
                with Image.open(source_path(row['frames'][original]['path'])) as frame:
                    actual = animation.convert('RGBA')
                    expected_frame = frame.convert('RGBA')
                    assert actual.size == expected_frame.size == (512, 512)
                    blank = Image.new('RGBA', actual.size)
                    assert Image.alpha_composite(blank, actual).tobytes() == Image.alpha_composite(blank, expected_frame).tobytes(), row['id']
                    assert actual.getextrema()[3][0] == 0, row['id']
                assert animation.info['duration'] == DURATIONS[index]
    print('OK: 302 Workout Guide exercises; source hashes, transparency and 302 exact frame sequences')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--build', action='store_true')
    parser.add_argument('--verify', action='store_true')
    args = parser.parse_args()
    if args.build:
        build()
    if args.verify:
        verify()
