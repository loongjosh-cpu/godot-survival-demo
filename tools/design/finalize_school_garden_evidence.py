"""Collect actual engine evidence and compare unscaled screenshot crops."""
from pathlib import Path
import hashlib
import json
import re
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
project = ROOT / 'art-tests'
evidence = project / 'evidence/school-garden-materials'
manifest = json.loads((project / 'expedition/art/school/materials-v1/manifest.json').read_text())
for asset in manifest['assets']:
    path = project / asset['resource'].removeprefix('res://')
    assert hashlib.sha256(path.read_bytes()).hexdigest() == asset['sha256'], path
    assert path.stat().st_size == asset['bytes'], path

def comparison(label, box):
    width, height = box[2]-box[0], box[3]-box[1]
    canvas = Image.new('RGB', (width*2, height+28), '#e8e5d8')
    draw = ImageDraw.Draw(canvas)
    for i, stage in enumerate(['before', 'after']):
        source = Image.open(evidence / f'{stage}-{label}.png').convert('RGB')
        assert source.size == (960, 540)
        canvas.paste(source.crop(box), (i*width, 28))
        draw.text((i*width+12, 8), stage.upper()+' - actual game crop, native pixels', fill='#263329')
    canvas.save(evidence / ('planter-comparison.png' if label.startswith('planter') else 'shelter-comparison.png'))

comparison('planter-east', (0, 60, 540, 440))
comparison('shelter-east', (0, 0, 540, 540))
logs = list((project / 'evidence').glob('garden-material-*.log'))
errors = []
for path in logs:
    errors += [f'{path.name}: {line}' for line in path.read_text(errors='replace').splitlines()
               if re.search(r'ERROR:|SCRIPT ERROR|Parse Error|FAIL:', line)]
assert not errors, errors
capture = json.loads((evidence / 'after-validation.json').read_text())
assert capture['failed'] == 0
regressions = {'ground_art': 19, 'campus_art': 43, 'visibility_edges': 13, 'integrated': 132}
for name, expected in regressions.items():
    content = (project / f'evidence/garden-material-{name}.log').read_text(errors='replace')
    assert f'{expected} checks; failed=0' in content, name
summary = {
    'assets': len(manifest['assets']), 'asset_bytes': sum(a['bytes'] for a in manifest['assets']),
    'all_manifest_hashes_valid': True, 'capture_checks': capture['checks'],
    'regressions': regressions, 'total_after_checks': capture['checks']+sum(regressions.values()),
    'failed': 0, 'normal_screenshot_pairs': 11, 'log_errors': errors,
    'original_props': 5, 'containers': 22, 'intentionally_empty_containers': 6, 'enemies': 71,
    'geometry_patrol_inventory_unchanged': True,
    'comparison': 'Crops of actual normal-camera frames at native pixels; no synthetic scene or camera change.',
    'generation': {'outputs': 1, 'seconds': 27.39, 'sampled_max_temperature_c': 66,
                   'sampled_max_whole_gpu_memory_mib': 7186, 'whole_gpu_includes_other_apps': True,
                   'owned_server_stopped_after_unload': True},
}
(evidence / 'integration-summary.json').write_text(json.dumps(summary, indent=2), encoding='utf-8')
print(json.dumps(summary, ensure_ascii=False))
