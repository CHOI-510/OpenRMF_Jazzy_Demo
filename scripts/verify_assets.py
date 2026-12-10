#!/usr/bin/env python3
"""Verify Office model manifests and the resource references used by their SDFs."""
import argparse
import shlex
from pathlib import Path
from urllib.parse import unquote, urlsplit
from xml.etree import ElementTree as ET

import yaml


class Assets:
    def __init__(self, roots):
        self.roots = roots
        self.checked = set()
        self.errors = set()

    def model(self, name, roots=None):
        for root in self.roots if roots is None else roots:
            config = root / name / 'model.config'
            if config.is_file():
                self.check(config)
                return
        self.errors.add(f'no model.config for {name}')

    def resource(self, ref, parent):
        if ref.startswith('model://'):
            relative = unquote(ref.removeprefix('model://'))
            for root in self.roots:
                candidate = root / relative
                if candidate.is_dir() and (candidate / 'model.config').is_file():
                    self.check(candidate / 'model.config')
                    return
                if candidate.exists() and '/' in relative.rstrip('/'):
                    self.check(candidate)
                    return
            self.errors.add(f'{parent}: unresolved {ref}')
            return
        url = urlsplit(ref)
        if url.scheme not in {'', 'file'}:
            self.errors.add(f'{parent}: external resource {ref}')
            return
        self.check(parent.parent / unquote(url.path))

    def check(self, path):
        if path in self.checked:
            return
        self.checked.add(path)
        if path.is_dir():
            return
        if not path.is_file() or path.stat().st_size == 0:
            self.errors.add(f'missing or empty: {path}')
            return
        suffix = path.suffix.lower()
        if suffix in {'.sdf', '.world', '.config', '.dae'}:
            self.xml(path, suffix)
        if suffix in {'.obj', '.mtl'}:
            self.mesh_materials(path, suffix)

    def xml(self, path, suffix):
        try:
            root = ET.parse(path).getroot()
        except (OSError, ET.ParseError) as error:
            self.errors.add(f'{path}: {error}')
            return
        if suffix == '.config':
            references = root.findall('sdf')
            if not references:
                self.errors.add(f'{path}: no SDF entry')
        elif suffix == '.dae':
            references = root.findall('.//{*}image/{*}init_from')
        else:
            tags = {'uri', 'albedo_map', 'normal_map', 'roughness_map',
                    'metalness_map', 'emissive_map', 'ambient_occlusion_map',
                    'light_map', 'diffuse_map', 'texture'}
            references = [item for item in root.iter() if item.tag in tags]
        for item in references:
            if item.text and item.text.strip():
                self.resource(item.text.strip(), path)

    def mesh_materials(self, path, suffix):
        for line in path.read_text(errors='replace').splitlines():
            field, _, value = line.strip().partition(' ')
            if not value:
                continue
            if suffix == '.obj' and field == 'mtllib':
                # Preserve a single filename with spaces when it exists.
                names = [value] if (path.parent / value).exists() else shlex.split(value)
                for name in names:
                    self.resource(name, path)
            if suffix == '.mtl' and (field.lower().startswith('map_') or field in {'bump', 'disp', 'decal', 'norm'}):
                value = value.strip()
                name = shlex.split(value)[-1] if value.startswith('-') else value
                self.resource(name.strip('"'), path)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--manifest', required=True, type=Path)
    parser.add_argument('--bundled', required=True, type=Path)
    parser.add_argument('--fuel', default=Path.home() / '.gazebo/models', type=Path)
    parser.add_argument('--world', type=Path)
    args = parser.parse_args()
    config = yaml.safe_load(args.manifest.read_text())
    roots = [args.bundled, args.fuel]
    if args.world:
        roots.insert(0, args.world.parent / 'models')
    assets = Assets(roots)
    for name in config['fuel']['models']:
        assets.model(name, [args.fuel])
    for name in config['bundled']:
        assets.model(name, [args.bundled])
    if args.world:
        assets.check(args.world)
        assets.check(args.world.parent / 'nav_graphs/0.yaml')
    for error in sorted(assets.errors):
        print(f'FAIL: {error}')
    if assets.errors:
        return 1
    suffix = ' and the installed world/nav graph' if args.world else ''
    print(f'PASS: {len(assets.checked)} paths checked for Office model/mesh/texture resources{suffix}')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
