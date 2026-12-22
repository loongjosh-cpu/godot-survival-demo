"""Read approved runtime inputs; exact first-generation supply, not a balance change.

Whole-map potential is not a trip reward. Ignore neither locked boxes nor the
bootstrap cost of online trade. Later anti-repeat generations are conditional.
"""
from collections import defaultdict
from functools import lru_cache
from itertools import product
from pathlib import Path
import hashlib
import json
import math

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / 'art-tests/expedition/data'


def read(name):
    return json.loads((DATA / (name + '.json')).read_text(encoding='utf-8'))


RULES = read('school_loot_rules')
ITEMS = read('items')
BUILDS = {r['recipe']: r for r in read('homestead_builds')}
RECIPES = {r['id']: r for r in read('workbench_recipes') + read('drone_recipes')}
LOCKS = {'C02', 'C08', 'C14', 'C16'}


@lru_cache(None)
def subsets(pool_id, count):
    entries = RULES['pools'][pool_id]['normal']
    weights = [e['weight'] for e in entries]
    states = {0: 1.0}
    for _ in range(count):
        following = defaultdict(float)
        for mask, probability in states.items():
            remaining = sum(w for i, w in enumerate(weights) if not mask >> i & 1)
            for i, weight in enumerate(weights):
                if not mask >> i & 1:
                    following[mask | 1 << i] += probability * weight / remaining
        states = dict(following)
    assert abs(sum(states.values()) - 1) < 1e-10
    return states


@lru_cache(None)
def id_groups(pool_id, grade):
    pool = RULES['pools'][pool_id]
    rare_rate = RULES['rare_rates'][grade] if pool['rare'] else 0
    result = defaultdict(float)
    for k, weight in RULES['counts'][pool['count']].items():
        for rare, branch in [(False, 1 - rare_rate), (True, rare_rate)]:
            if not branch:
                continue
            for mask, probability in subsets(pool_id, int(k) - int(rare)).items():
                ids = tuple(e['id'] for i, e in enumerate(pool['normal']) if mask >> i & 1)
                p = probability * branch * weight / 100
                if rare:
                    total = sum(e['weight'] for e in pool['rare'])
                    for e in pool['rare']:
                        result[ids + (e['id'],)] += p * e['weight'] / total
                else:
                    result[ids] += p
    assert abs(sum(result.values()) - 1) < 1e-10
    return dict(result)


def distribution(point, targets):
    """Exact joint quantities, capped at each goal; keeps ID correlations."""
    pool = RULES['pools'][point['pool']]
    lookup = {e['id']: e for e in pool['normal'] + pool['rare']}
    ids = tuple(targets)
    result = defaultdict(float)
    projected_groups = defaultdict(float)
    for group, probability in id_groups(point['pool'], point['grade']).items():
        projected_groups[tuple(item for item in ids if item in group)] += probability
    for group, probability in projected_groups.items():
        ranges = [range(*[lookup[item]['quantity'][0], lookup[item]['quantity'][1] + 1]) for item in group]
        combinations = math.prod(map(len, ranges))
        for values in product(*ranges):
            quantities = dict(zip(group, values))
            result[tuple(min(targets[item], quantities.get(item, 0)) for item in ids)] += probability / combinations
    assert abs(sum(result.values()) - 1) < 1e-10
    return dict(result)


def goal_probability(targets, points):
    ids = tuple(targets)
    cap = tuple(targets.values())
    states = {tuple(0 for _ in ids): 1.0}
    for point in points:
        additions = distribution(point, targets)
        next_states = defaultdict(float)
        for a, pa in states.items():
            for b, pb in additions.items():
                next_states[tuple(min(c, x + y) for c, x, y in zip(cap, a, b))] += pa * pb
        states = dict(next_states)
    assert abs(sum(states.values()) - 1) < 1e-9
    return states.get(cap, 0.0)


def material_cost(*recipe_ids):
    cost = defaultdict(int)
    for recipe_id in recipe_ids:
        recipe = BUILDS.get(recipe_id) or RECIPES[recipe_id]
        for item, quantity in recipe['inputs'].items():
            cost[item] += quantity
    return dict(cost)


def main():
    paths = list(DATA.glob('*.json'))
    before = {str(p): hashlib.sha256(p.read_bytes()).hexdigest() for p in paths}
    points = list(RULES['points'].values())
    open_points = [p for id, p in RULES['points'].items() if id not in LOCKS]
    assert len(points) == 22 and len(open_points) == 18 and len(RULES['pools']) == 11
    all_ids = {e['id'] for pool in RULES['pools'].values() for e in pool['normal'] + pool['rare']}
    expected = defaultdict(float)
    for point in points:
        pool = RULES['pools'][point['pool']]
        lookup = {e['id']: e for e in pool['normal'] + pool['rare']}
        for group, p in id_groups(point['pool'], point['grade']).items():
            for item in group:
                expected[item] += p * sum(lookup[item]['quantity']) / 2
    supply = {}
    for item in sorted(all_ids):
        supply[item] = {'name': ITEMS[item]['name'], 'mean_units_all_22': expected[item],
                        'probability_present_all_22': goal_probability({item: 1}, points),
                        'probability_present_unlocked_18': goal_probability({item: 1}, open_points)}
    assert abs(sum(expected.values()) - 106.1967) < .0001
    core = material_cost('BUILD-001', 'BUILD-008', 'BUILD-017')
    assert core == {'wood': 9, 'iron': 4}
    examples = []
    for name, target in [('workbench', material_cost('BUILD-001')),
                         ('bench_kitchen_planter', core),
                         ('bench_and_crowbar', material_cost('BUILD-001', 'GEAR-018')),
                         ('bench_plus_cutters_all_raw_iron', {'wood': 4, 'iron': 14}),
                         ('core_plus_small_trap', material_cost('BUILD-001', 'BUILD-008', 'BUILD-017', 'BUILD-010'))]:
        examples.append({'example_not_a_quest': name, 'inputs': target,
                         'probability_unlocked_map_raw_inputs_sufficient': goal_probability(target, open_points),
                         'minimum_input_cells': sum(math.ceil(q / ITEMS[i]['stack']) * math.prod(ITEMS[i]['size']) for i, q in target.items())})
    merchant = read('home_merchant')
    market = read('black_market')
    crops = read('crop_catalog')
    seeds = []
    for crop in crops:
        item = crop['seed']
        seeds.append({'crop': crop['id'], 'seed': item, 'name': ITEMS[item]['name'],
                      'school': item in all_ids, 'merchant_stock': merchant['stock'].get(item, 0),
                      'black_market_stock': market['stock'].get(item, 0)})
    kit = material_cost('BUILD-060', 'BUILD-068', 'GEAR-003', 'GEAR-024')
    assert kit == {'sheet': 4, 'wire': 6, 'controller': 4, 'power_module': 4, 'mechanical_module': 1, 'plastic': 4}
    electricity_example = material_cost('BUILD-033', 'BUILD-040')
    # Fully crafted example, using pre-existing ratios; direct loot may reduce this cost.
    to_expand = defaultdict(int, kit)
    for item, q in electricity_example.items():
        to_expand[item] += q
    expansion = {'controller': 'MAT-010', 'power_module': 'MAT-011', 'mechanical_module': 'MAT-009',
                 'sheet': 'MAT-002', 'fasteners': 'MAT-003', 'wire': 'MAT-004'}
    while any(item in expansion for item in to_expand):
        item = next(item for item in to_expand if item in expansion)
        q = to_expand.pop(item)
        recipe = RECIPES[expansion[item]]
        assert recipe['outputs'] == {item: 1}
        for raw, n in recipe['inputs'].items():
            to_expand[raw] += q * n
    for item, q in BUILDS['BUILD-001']['inputs'].items():
        to_expand[item] += q
    # Same-ID two-box probabilities are not multiplied: validate a joint event separately.
    two_materials = [p for p in points if p['pool'] == 'materials']
    assert len(two_materials) == 2
    assert abs(goal_probability({'wood': 9}, two_materials) - supply['wood']['probability_present_all_22']) < 1e-10
    # Independent inclusion-exclusion check of the joint basic-material event.
    groups = id_groups('materials', two_materials[0]['grade'])
    no_wood = sum(p for group, p in groups.items() if 'wood' not in group)
    no_either = sum(p for group, p in groups.items() if 'wood' not in group and 'iron' not in group)
    assert abs(goal_probability(core, two_materials) - (1 - 2 * no_wood ** 2 + no_either ** 2)) < 1e-10
    historical = json.loads((ROOT / 'art-tests/evidence/container-loot-v4-analysis.json').read_text(encoding='utf-8'))
    checked_rates = 0
    for pool_id in RULES['pools']:
        for grade in RULES['rare_rates']:
            rates = defaultdict(float)
            for group, probability in id_groups(pool_id, grade).items():
                for item in group:
                    rates[item] += probability
            old = historical['statistics'][pool_id][grade]['item_inclusion_probabilities']
            assert set(rates) == set(old)
            for item, probability in rates.items():
                assert abs(probability - old[item]) < 1e-10
                checked_rates += 1
    assert all(hashlib.sha256(p.read_bytes()).hexdigest() == before[str(p)] for p in paths)
    report = {'date': '2026-11-12', 'method': 'Exact first-generation weighted subset DP and capped joint quantity convolution, not simulation.',
              'source_hashes': before, 'runtime_data_unchanged': True, 'all_22_expected_units': sum(expected.values()),
              'historical_first_generation_rates_crosschecked': checked_rates,
              'joint_goal_independent_inclusion_exclusion_check': True,
              'supply': supply, 'example_build_goals': examples, 'seeds': seeds,
              'network_kit_inputs_before_electricity': kit, 'example_power_build_inputs': electricity_example,
              'fully_crafted_kit_plus_example_power_and_workbench_raw_inputs': dict(to_expand),
              'network_kit_boundaries': ['Does not assume online market can fund its own prerequisites.',
                                       'Power example is not a weather/night sizing guarantee for the 30W station/50W platform; charging adds no separate wattage.',
                                       'Prebuilt home facilities and test supplies are excluded; this is an illustrative rebuild cost.',
                                       'Existing recipe availability is runtime state, not approval of formal unlock order.'],
              'limitations': ['Whole-map stock is not a trip reward: excludes patrols, travel, health, food, time and inventory packing.',
                              'Basic goal probabilities ignore crafting alternatives and concurrent spending; no starting stock.',
                              '18 open points exclude all four locked points even if a tool could be found mid-trip.',
                              'Later generations use finite anti-repeat; reported probabilities apply to first generation only.',
                              'Seed harvest preserves owned varieties, not acquisition of missing varieties.',
                              'No drop, recipe, trader, map or unlock rules changed.']}
    out = ROOT / 'art-tests/evidence/school-home-supply-analysis.json'
    out.write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(json.dumps({k: report[k] for k in ['all_22_expected_units', 'example_build_goals', 'network_kit_inputs_before_electricity', 'fully_crafted_kit_plus_example_power_and_workbench_raw_inputs']}, ensure_ascii=False, indent=2))
    print('Seeds:', len(seeds), 'merchant:', sum(bool(s['merchant_stock']) for s in seeds), 'online:', sum(bool(s['black_market_stock']) for s in seeds))


if __name__ == '__main__':
    main()
