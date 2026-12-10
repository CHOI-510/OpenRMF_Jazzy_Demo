#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

bash -n scripts/rmf_demo
for script in scripts/*.sh; do
  bash -n "$script"
  "$script" --help >/dev/null
done
if scripts/rmf_demo --invalid >/dev/null 2>&1; then
  printf 'Invalid command should fail\n' >&2
  exit 1
fi
if scripts/rmf_demo setup --workspace >/dev/null 2>&1; then
  printf 'Missing option value should fail\n' >&2
  exit 1
fi
if rg -n '/home/[^/]+/|jeong-xps|eunjeong' scripts config dependencies.repos; then
  printf 'Found a machine-specific path or name\n' >&2
  exit 1
fi

python3 - <<'PY'
import ast
import importlib.util
from pathlib import Path
import re
from tempfile import TemporaryDirectory

import yaml

for path in Path('scripts').glob('*.py'):
    ast.parse(path.read_text(), filename=str(path))

for pattern in ('config/*.yaml', 'demos/*/*.yaml', '.github/workflows/*.yaml', '*.repos'):
    for path in Path().glob(pattern):
        assert isinstance(yaml.safe_load(path.read_text()), dict), path

repo = yaml.safe_load(Path('dependencies.repos').read_text())['repositories']['rmf_demos']
assert re.fullmatch('[0-9a-f]{40}', repo['version'])

assets = yaml.safe_load(Path('demos/office/assets.yaml').read_text())
assert len(set(assets['fuel']['models'])) == len(assets['fuel']['models']) == 18
assert set(assets['bundled']) == {'TeleportDispenser', 'TeleportIngestor', 'TinyRobot'}

spec = importlib.util.spec_from_file_location('verify_assets', 'scripts/verify_assets.py')
verify = importlib.util.module_from_spec(spec)
spec.loader.exec_module(verify)
with TemporaryDirectory(prefix='rmf asset test ') as directory:
    root = Path(directory)
    model = root / 'test_robot'
    model.mkdir()
    (model / 'model.config').write_text('<model><sdf>model.sdf</sdf></model>')
    (model / 'model.sdf').write_text('<sdf><uri>model://test_robot/a.obj</uri></sdf>')
    (model / 'a.obj').write_text('mtllib robot texture.mtl\n')
    (model / 'robot texture.mtl').write_text('map_Kd texture.png\n')
    (model / 'texture.png').write_bytes(b'fixture')
    audit = verify.Assets([root])
    audit.model('test_robot')
    assert not audit.errors, audit.errors
    (model / 'texture.png').unlink()
    audit = verify.Assets([root])
    audit.model('test_robot')
    assert any('texture.png' in error for error in audit.errors), audit.errors

for path in [*Path().glob('*.md'), *Path('docs').glob('*.md'), *Path('demos').glob('*/*.md')]:
    text = path.read_text()
    assert text.count('```') % 2 == 0, path
    for href in re.findall(r'\]\(([^)]+)\)', text):
        if '://' not in href and not href.startswith('#'):
            assert (path.parent / href.split('#', 1)[0]).exists(), (path, href)

print('PASS: Bash and CLI checks, Python syntax, configuration, pin, asset audit and document links')
PY
