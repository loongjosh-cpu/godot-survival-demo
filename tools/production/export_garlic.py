"""Garlic crop from the sole agriculture specification; no new recipe costs."""
import json, re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / 'art-tests/expedition/data'

def export():
    text = (ROOT / 'docs/种植与烹饪设计.md').read_text(encoding='utf-8')
    rows = [[v.strip() for v in line.strip('|').split('|')]
            for line in text.splitlines() if line.startswith('| 大蒜 |')]
    growth = next(v for v in rows if len(v) == 7)
    food = next(v for v in rows if len(v) == 4)
    number = lambda v: int(re.search(r'\d+', v).group())
    read = lambda n: json.loads((DATA / n).read_text(encoding='utf-8'))
    items, quality, crops = read('items.json'), read('item_quality.json'), read('crop_catalog.json')
    crops = [v for v in crops if v['id'] != 'garlic'] + [{
        'id': 'garlic', 'name': '大蒜', 'seed': 'garlic_seeds',
        'temperature': number(growth[1]), 'light': number(growth[2]),
        'days': number(growth[3]), 'yield_count': number(growth[4]),
        'shelf_days': number(growth[5]), 'water_cost': 1, 'cooked_ingredient': True}]
    items['garlic'] = {'name': '大蒜', 'size': [1, 1], 'stack': 10,
        'tier': 0, 'icon': 0, 'raw_hunger': number(food[1]), 'raw_sanity': -2,
        'shelf_days': number(growth[5]), 'raw_cure': 'parasites',
        'description': '生食饱腹+8、精神-2，立即治愈寄生虫；无饱餐效果。保存10游戏日，也可用作熟食原料；烹饪后不保留专治作用。'}
    items['garlic_seeds'] = {'name': '大蒜种子', 'size': [1, 1], 'stack': 20,
        'tier': 0, 'icon': 0, 'seed_for': 'garlic',
        'description': '需温度等级1、光照2；3标准日成熟，收获大蒜4及同种种子1。'}
    quality['items'].update(garlic=2, garlic_seeds=2)
    stock = read('test_starting_supplies.json'); stock.update(garlic=10, garlic_seeds=5)
    points = [v for v in read('school_ground_loot.json') if v['key'] != 'school-seed-garlic']
    points.append({'key': 'school-seed-garlic', 'floor': 2, 'position': [816, 864], 'id': 'garlic_seeds', 'quantity': 1})
    for name, value in [('items.json', items), ('item_quality.json', quality),
                        ('crop_catalog.json', crops), ('test_starting_supplies.json', stock),
                        ('school_ground_loot.json', points)]:
        (DATA / name).write_text(json.dumps(value, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    print('Garlic exported from crop table; one finite school seed point; no recipe changes')

if __name__ == '__main__': export()
