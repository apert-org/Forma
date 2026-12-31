import copy
import importlib.util
from io import BytesIO
import json
from pathlib import Path
import re
import unittest

from PIL import Image

SPEC = importlib.util.spec_from_file_location(
    'build_exercises',
    Path(__file__).resolve().parents[1] / 'build_exercises.py',
)
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class ExerciseCatalogBuildTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = json.loads((MODULE.SOURCE / 'exercises.json').read_text())
        cls.locale = json.loads((MODULE.DATA / 'localization.en.json').read_text())

    def small_build(self, rows, locale=None):
        locale = copy.deepcopy(locale or self.locale)
        locale['exercises'] = {r['id']: locale['exercises'][r['id']] for r in rows}
        return MODULE.build_mobile_bundle(rows, localization=locale)

    def test_repeatable_source_identity_and_complete_english_text(self):
        first_files, first_index = MODULE.build_mobile_bundle(self.rows, parallel=True)
        rev_files, rev_index = MODULE.build_mobile_bundle(list(reversed(self.rows)), parallel=True)
        self.assertEqual(first_index, rev_index)
        self.assertEqual(set(first_files), set(rev_files))
        self.assertEqual(first_files['catalog.json'], rev_files['catalog.json'])
        for name in MODULE.LEGAL_FILES:
            self.assertEqual(first_files[name], (MODULE.LEGAL / name).read_bytes())

        catalog = json.loads(first_files['catalog.json'])['exercises']
        self.assertEqual(len(catalog), 302)
        self.assertEqual(len(first_index['exercises']), 302)
        self.assertEqual(set(self.locale['exercises']), {r['id'] for r in self.rows})
        by_id = {x['source_id']: x for x in catalog}
        for row in self.rows:
            result = by_id[row['id']]
            translated = self.locale['exercises'][row['id']]
            self.assertEqual(result['search_alias'], row['name'])
            self.assertEqual(translated['source_name'], row['name'])
            self.assertEqual(result['name'], translated['name'])
            self.assertEqual(result['equipment'], self.locale['equipment'][row['equipment']])
            self.assertEqual(
                result['muscles'],
                [
                    self.locale['muscles'][m]
                    for m in dict.fromkeys([row['primaryMuscle']] + row['secondaryMuscles'])
                ],
            )
            self.assertEqual(result['result_kind'], MODULE.KINDS[row['exerciseType']])
            self.assertEqual(result['source_namespace'], 'workout-guide')
            self.assertEqual(result['language'], 'en')
            self.assertEqual(result['image'], f"assets/exercises/{row['slug']}.png")
            self.assertEqual(result['animation'], f"assets/exercises/{row['slug']}.webp")
            self.assertIn(row['slug'] + '.png', first_files)
            self.assertIn(row['slug'] + '.webp', first_files)
            for text in [
                result['name'],
                result['equipment'],
                *result['muscles'],
                result['technique'],
                result['common_errors'],
            ]:
                self.assertFalse(re.search(r'[\u0400-\u04FF]', text), (row['id'], text))
                self.assertTrue(re.search('[a-zA-Z]', text), (row['id'], text))
        self.assertNotEqual(
            by_id['exercise-dumbbell-skull-crusher']['name'],
            by_id['exercise-single-dumbbell-skullcrusher']['name'],
        )
        self.assertNotEqual(
            by_id['exercise-chin-up']['technique'],
            by_id['exercise-pull-up']['technique'],
        )

    def test_encoded_media_preserves_size_transparency_and_timing(self):
        row = self.rows[0]
        files, _ = self.small_build([row])
        png_bytes = files[row['slug'] + '.png']
        webp_bytes = files[row['slug'] + '.webp']

        with Image.open(BytesIO(png_bytes)) as cover:
            self.assertEqual(cover.format, 'PNG')
            self.assertEqual(cover.mode, 'P')
            self.assertEqual(cover.size, (512, 512))
            self.assertEqual(cover.convert('RGBA').getextrema()[3], (0, 255))

        with Image.open(BytesIO(webp_bytes)) as anim:
            self.assertEqual(anim.format, 'WEBP')
            self.assertEqual(anim.n_frames, 4)
            self.assertEqual(anim.info.get('loop'), 0)
            for idx in range(len(MODULE.SEQUENCE)):
                anim.seek(idx)
                rgba = anim.convert('RGBA')
                self.assertEqual(rgba.size, (512, 512))
                self.assertEqual(rgba.getextrema()[3], (0, 255))
                self.assertEqual(anim.info.get('duration'), MODULE.DURATIONS[idx])

    def test_invalid_records_and_incomplete_or_misassigned_translation(self):
        for key, value in [('name', ''), ('exerciseType', 'unknown'), ('slug', '../outside')]:
            row = copy.deepcopy(self.rows[0])
            row[key] = value
            with self.subTest(key=key), self.assertRaises(ValueError):
                self.small_build([row])
        with self.assertRaises(ValueError):
            self.small_build([self.rows[0], self.rows[0]])
        for field in ['name', 'technique', 'common_errors']:
            locale = copy.deepcopy(self.locale)
            locale['exercises'][self.rows[0]['id']][field] = ''
            with self.subTest(field=field), self.assertRaises(ValueError):
                self.small_build([self.rows[0]], locale)
        locale = copy.deepcopy(self.locale)
        locale['exercises'][self.rows[0]['id']]['source_name'] = 'Different exercise'
        with self.assertRaises(ValueError):
            self.small_build([self.rows[0]], locale)
        locale['exercises'].pop(self.rows[0]['id'])
        with self.assertRaises(ValueError):
            MODULE.build_mobile_bundle(self.rows, localization=locale)
        wrong_lang = copy.deepcopy(self.locale)
        wrong_lang['language'] = 'ru'
        with self.assertRaises(ValueError):
            self.small_build([self.rows[0]], wrong_lang)

    def test_missing_media_and_path_traversal_are_rejected(self):
        row = copy.deepcopy(self.rows[0])
        row['frames'][0]['path'] = 'absent.png'
        with self.assertRaises(FileNotFoundError):
            self.small_build([row])
        row['frames'][0]['path'] = '../../catalog.json'
        with self.assertRaises(ValueError):
            self.small_build([row])
        row = copy.deepcopy(self.rows[0])
        row['frames'][2]['path'] = '../../catalog.json'
        with self.assertRaises(ValueError):
            self.small_build([row])

    def test_non_white_source_frame_is_rejected(self):
        red = Image.new('RGBA', (16, 16), (255, 0, 0, 255))
        with self.assertRaises(ValueError):
            MODULE.encode_cover_png(red, 'red-test')


if __name__ == '__main__':
    unittest.main()
