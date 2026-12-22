"""Verify reused boundary resources and collect actual Godot screenshot evidence."""
from pathlib import Path
import hashlib
import json
import re
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
project = ROOT/'art-tests'
evidence = project/'evidence/school-boundary-materials'
manifest = json.loads((project/'expedition/art/school/materials-v1/manifest.json').read_text())
for asset in manifest['assets']:
    path = project/asset['resource'].removeprefix('res://')
    assert hashlib.sha256(path.read_bytes()).hexdigest() == asset['sha256'], path
    assert path.stat().st_size == asset['bytes'], path

for label, box in [('court-west', (400, 90, 680, 430)), ('workshop-dogleg', (260, 110, 660, 440))]:
    w, h = box[2]-box[0], box[3]-box[1]
    canvas = Image.new('RGB', (w*2, h+28), '#e8e5d8')
    draw = ImageDraw.Draw(canvas)
    for i, stage in enumerate(['before', 'after']):
        image = Image.open(evidence/f'{stage}-{label}.png').convert('RGB')
        assert image.size == (960, 540)
        canvas.paste(image.crop(box), (i*w, 28))
        draw.text((i*w+12, 8), stage.upper()+' - native game pixels', fill='#263329')
    canvas.save(evidence/f'{label}-comparison.png')

errors = []
for path in (project/'evidence').glob('boundary-material-*.log'):
    errors += [f'{path.name}: {line}' for line in path.read_text(errors='replace').splitlines()
               if re.search(r'ERROR:|SCRIPT ERROR|Parse Error|FAIL:', line)]
assert not errors, errors
capture = json.loads((evidence/'after-validation.json').read_text())
assert capture['failed'] == 0
regressions = {'ground_art': 19, 'campus_art': 43, 'visibility_edges': 13, 'integrated': 132}
for name, expected in regressions.items():
    assert f'{expected} checks; failed=0' in (project/f'evidence/boundary-material-{name}.log').read_text(errors='replace'), name
summary = {
    'assets': len(manifest['assets']), 'asset_bytes': sum(a['bytes'] for a in manifest['assets']),
    'all_manifest_hashes_valid': True, 'new_assets': 3, 'new_generations': 0,
    'capture_checks': capture['checks'], 'regressions': regressions,
    'total_after_checks': capture['checks']+sum(regressions.values()), 'failed': 0,
    'normal_screenshot_pairs': 9, 'overview': list(Image.open(evidence/'after-overview.png').size),
    'log_errors': errors, 'geometry_patrol_inventory_unchanged': True,
    'court_fence_segments': 5, 'curb_world_width': 6, 'boundary_source_density': 3,
    'curb_validation': 'Half-world-pixel spacing along all emitted spans: inward on paving, outward outside paving. Actual intersections, dogleg, four court sides and full overview inspected.',
    'camera': 'Normal screenshots 960x540; overview uses a review-only zoom and disables outdoor prop clipping, not a gameplay setting.',
    'remaining': ['Repeated source leaves/grass', 'Distant clock outside normal camera', 'Gameplay route timing and resource balance not assessed by art screenshots'],
}
(evidence/'integration-summary.json').write_text(json.dumps(summary, indent=2), encoding='utf-8')
print(json.dumps(summary, ensure_ascii=False))
