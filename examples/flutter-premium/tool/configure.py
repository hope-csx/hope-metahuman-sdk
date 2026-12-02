#!/usr/bin/env python3
"""Point this example at an extracted licensed archive (or private checkout).
Run this before pub get: packages are private and cannot resolve without overrides.
"""
import argparse
import json
import pathlib
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('sdk_root', type=pathlib.Path)
root = parser.parse_args().sdk_root.resolve()
example = pathlib.Path(__file__).resolve().parents[1]
packages = {
    'hope_metahuman': 'sdk-flutter',
    'hope_metahuman_native': 'sdk-flutter-native',
    'hope_metahuman_avatar': 'sdk-flutter-avatar',
    'hope_metahuman_live': 'sdk-flutter-live',
}
lines = ['dependency_overrides:']
for name, directory in packages.items():
    if name + ":" not in (example / "pubspec.yaml").read_text():
        continue
    path = root / 'packages' / directory
    if not (path / 'pubspec.yaml').is_file():
        raise SystemExit(f'Missing licensed package: {directory}')
    lines.extend([f'  {name}:', f'    path: {json.dumps(str(path))}'])
(example / 'pubspec_overrides.yaml').write_text('\n'.join(lines) + '\n')
print('Configured local licensed packages. Run flutter pub get.')
