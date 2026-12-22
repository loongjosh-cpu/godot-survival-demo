"""Export enabled sewing recipes and construction cost from the sole recipe document."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / 'art-tests/expedition/data'
NAMES = {'木材': 'wood', '丝线': 'thread', '布料': 'cloth', '紧固件': 'fasteners',
         '胶料': 'adhesive', '绳索': 'rope', '布袋': 'cloth_bag', '帆布背包': 'canvas_pack'}
NAMES.update({'塑料':'plastic','加固板':'reinforced_plate','碳纤维板':'carbon_plate','战术背包':'tactical_pack','远征背包':'expedition_pack'})

def counts(text):
    values = re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)', text)
    result = {NAMES[name.strip()]: int(qty) for name, qty in values}
    assert result, text
    return result

def export():
    recipes = []
    build = None
    for line in (ROOT / 'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
        if not line.startswith('|'): continue
        cells = [cell.strip() for cell in line.strip('|').split('|')]
        if cells[0].split(' ')[0] not in {'MAT-005', 'GEAR-012', 'GEAR-013', 'GEAR-014', 'GEAR-015', 'BUILD-004'}: continue
        rid, name = cells[0].split(' ', 1)
        if rid == 'BUILD-004':
            build = dict(id='sewing_table', recipe=rid, name=name, footprint=[2, 1],
                         inputs=counts(cells[1]), minutes=int(cells[4]), energy=int(cells[5]),
                         kind='sewing', slots=0, capacity=[0, 0], shared=False, enabled=True,
                         reason='', art='res://expedition/art/home/sewing-runtime-v1.png',
                         source='docs/生产配方总表.md', approval=cells[7])
        else:
            assert cells[3] == '缝纫台' and cells[6] == '无', line
            recipes.append(dict(id=rid, name=name, inputs=counts(cells[1]), outputs=counts(cells[2]),
                                minutes=int(cells[4]), energy=int(cells[5]), facility=cells[3], approval=cells[7]))
    assert build and len(recipes) == 5
    (TARGET / 'sewing_recipes.json').write_text(json.dumps(recipes, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    builds = json.loads((TARGET / 'homestead_builds.json').read_text(encoding='utf-8'))
    builds = [entry for entry in builds if entry['id'] != 'sewing_table'] + [build]
    (TARGET / 'homestead_builds.json').write_text(json.dumps(builds, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    print('Exported BUILD-004 and five sewing recipes; approval annotations preserved')

if __name__ == '__main__': export()
