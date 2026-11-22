import copy
import importlib.util
import json
from pathlib import Path
import re
import unittest

SPEC = importlib.util.spec_from_file_location('mobile_catalog', Path(__file__).resolve().parents[1] / 'build_mobile_catalog.py')
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class MobileCatalogTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = json.loads((MODULE.DATA / 'sources/workout-guide/exercises.json').read_text())
        cls.locale = json.loads((MODULE.DATA / 'localization.en.json').read_text())

    def small_build(self, rows, locale=None):
        locale = copy.deepcopy(locale or self.locale)
        locale['exercises'] = {r['id']: locale['exercises'][r['id']] for r in rows}
        return MODULE.build(rows, localization=locale)

    def test_repeatable_source_identity_and_complete_english_text(self):
        first = MODULE.build(self.rows)
        self.assertEqual(first, MODULE.build(list(reversed(self.rows))))
        catalog = json.loads(first['catalog.json'])['exercises']
        self.assertEqual(len(catalog), 302)
        self.assertEqual(set(self.locale['exercises']), {r['id'] for r in self.rows})
        by_id = {x['source_id']: x for x in catalog}
        for row in self.rows:
            result = by_id[row['id']]
            translated = self.locale['exercises'][row['id']]
            self.assertEqual(result['search_alias'], row['name'])
            self.assertEqual(translated['source_name'], row['name'])
            self.assertEqual(result['name'], translated['name'])
            self.assertEqual(result['equipment'], self.locale['equipment'][row['equipment']])
            self.assertEqual(result['muscles'], [self.locale['muscles'][m] for m in dict.fromkeys([row['primaryMuscle']] + row['secondaryMuscles'])])
            self.assertEqual(result['result_kind'], MODULE.KINDS[row['exerciseType']])
            self.assertEqual(result['source_namespace'], 'workout-guide')
            self.assertEqual(result['language'], 'en')
            # ID-based files, never a guessed match to another exercise's name.
            self.assertEqual(first[row['slug'] + '.png'], (MODULE.DATA / 'sources/workout-guide' / row['frames'][0]['path']).read_bytes())
            self.assertEqual(first[row['slug'] + '.webp'], (MODULE.DATA / 'animations/workout-guide' / (row['slug'] + '.webp')).read_bytes())
            for text in [result['name'], result['equipment'], *result['muscles'], result['technique'], result['common_errors']]:
                self.assertFalse(re.search(r'[\u0400-\u04FF]', text), (row['id'], text))
                self.assertTrue(re.search('[a-zA-Z]', text), (row['id'], text))
        self.assertNotEqual(by_id['exercise-dumbbell-skull-crusher']['name'], by_id['exercise-single-dumbbell-skullcrusher']['name'])
        self.assertNotEqual(by_id['exercise-chin-up']['technique'], by_id['exercise-pull-up']['technique'])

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
            MODULE.build(self.rows, localization=locale)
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


if __name__ == '__main__':
    unittest.main()
