#!/usr/bin/env python3
"""Check the public archive installer without access to licensed SDK source."""
import json
import pathlib
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]


class ConfigureTests(unittest.TestCase):
    def test_each_example_selects_only_its_declared_packages(self):
        expected = {
            'flutter': ['sdk-flutter', 'sdk-flutter-native', 'sdk-flutter-avatar', 'sdk-flutter-live'],
            'flutter-standard': ['sdk-flutter', 'sdk-flutter-native', 'sdk-flutter-avatar'],
            'flutter-premium': ['sdk-flutter', 'sdk-flutter-native', 'sdk-flutter-live'],
        }
        for mode, packages in expected.items():
            with self.subTest(mode=mode), tempfile.TemporaryDirectory() as temporary:
                base = pathlib.Path(temporary)
                archive = base / 'licensed archive with spaces'
                for name in packages:
                    directory = archive / 'packages' / name
                    directory.mkdir(parents=True)
                    (directory / 'pubspec.yaml').write_text('name: fixture\n')
                example = base / mode
                (example / 'tool').mkdir(parents=True)
                for relative in ['tool/configure.py', 'pubspec.yaml']:
                    shutil.copyfile(ROOT / 'examples' / mode / relative, example / relative)
                subprocess.run([sys.executable, str(example / 'tool/configure.py'), str(archive)], check=True, capture_output=True)
                overrides = (example / 'pubspec_overrides.yaml').read_text()
                paths = [json.loads(line.split('path:', 1)[1].strip()) for line in overrides.splitlines() if 'path:' in line]
                self.assertEqual(set(paths), {str(archive / 'packages' / p) for p in packages})
                self.assertNotIn('client_secret', overrides)
                # A failed reconfiguration must preserve the previous valid setup.
                previous = overrides
                result = subprocess.run([sys.executable, str(example / 'tool/configure.py'), str(base / 'missing')], capture_output=True)
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual((example / 'pubspec_overrides.yaml').read_text(), previous)

    def test_usage_is_explicit_when_no_archive_is_given(self):
        result = subprocess.run([sys.executable, str(ROOT / 'examples/flutter/tool/configure.py')], capture_output=True, text=True)
        self.assertEqual(result.returncode, 2)
        self.assertIn('usage:', result.stderr)


if __name__ == '__main__':
    unittest.main()
