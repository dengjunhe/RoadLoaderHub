"""Regression checks for the packaged Simplified Chinese translation."""
import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
import hub

MOD = ROOT / 'examples' / 'road.zh-cn'


class ChinesePack(unittest.TestCase):
    def test_release_matches_source_and_credit(self):
        row, = [r for r in hub.catalog() if r['id'] == 'road.zh-cn']
        self.assertEqual(row['author'], 'Dengjunhe')
        self.assertNotIn('portedBy', row)
        self.assertEqual(row['apiVersion'], 1)
        self.assertIn('简体中文', row['title'])
        self.assertIn('汉化', row['summary'])
        self.assertIn('Ctrl+F10', row['summary'])
        manifest, files = hub.read_zip((hub.SITE / 'files' / row['file']).read_bytes())
        self.assertEqual(manifest['author'], row['author'])
        self.assertNotIn('portedBy', manifest)
        self.assertEqual(manifest['requires'], [])
        expected = {p.relative_to(MOD).as_posix(): p.read_bytes().replace(b'\r\n', b'\n')
                    for p in MOD.rglob('*') if p.is_file()}
        self.assertEqual(set(expected), set(files))
        for path, raw in files.items():
            self.assertEqual(raw.replace(b'\r\n', b'\n'), expected[path], path)
            self.assertNotRegex(raw.decode('utf8'), r'(?i)\\Users\\|[A-Z]:[/\\]SteamLibrary|qa\.inspect|RoadLoader_PortQA')

    def test_camera_hints_have_breaks_for_the_native_wheel(self):
        # The game wraps at spaces and cannot split long Chinese words.
        play = json.loads((MOD / 'i18n/play.json').read_text('utf8'))
        hints = {en: cn for en, cn in play.items() if '(again:' in en}
        self.assertGreaterEqual(len(hints), 12)
        for en, cn in hints.items():
            self.assertGreaterEqual(len(cn.split()), 2, en)
            self.assertLessEqual(max(map(len, cn.split())), 9, en)

    def test_dictionaries_and_key_placeholders(self):
        tables = {}
        phrases = {}
        slots = re.compile(r'\{[^{}]+\}')
        for path in sorted((MOD / 'i18n').glob('*.json')):
            entries = json.loads(path.read_text('utf8'), object_pairs_hook=hub.json_dict)
            self.assertTrue(entries, path.name)
            tables[path.stem] = entries
            for en, cn in entries.items():
                self.assertIsInstance(cn, str)
                self.assertTrue(en.strip() and cn.strip())
                self.assertNotIn('\ufffd', en + cn)
                self.assertNotIn(en, phrases, 'Multiple translations for ' + en)
                self.assertCountEqual(slots.findall(en), slots.findall(cn), en)
                phrases[en] = cn
        self.assertEqual(set(tables), {'interface', 'tips', 'play', 'developer', 'items', 'keys'})
        for en, cn in {'Start': '开始游戏', 'Resume': '继续游戏', 'Handbrake': '手刹',
                       'Move forward': '前进', 'Pick up': '拾取', 'Drink': '饮用',
                       'Alcohol': '酒精', 'Chocolate': '巧克力', 'Turn on': '开启',
                       'Settings': '设置', 'Orbit': '环绕', 'World seed': '世界种子'}.items():
            self.assertEqual(phrases[en], cn)
        self.assertTrue(all(slots.search(key) for key in tables['keys']))
        script = (MOD / 'main.gd').read_text('utf8')
        self.assertNotIn('TranslationServer.set_locale', script)
        self.assertNotIn('FileAccess.WRITE', script)
        self.assertNotIn('OS.execute', script)
        self.assertNotIn('HTTPRequest.new', script)
