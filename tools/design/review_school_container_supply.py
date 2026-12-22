"""Read-only gameplay inputs; compare v4 with an unapproved material-quantity alternative."""
from pathlib import Path
from itertools import combinations
from math import ceil
import ast
import hashlib
import json
import re

ROOT=Path(__file__).resolve().parents[2]
evidence=ROOT/'art-tests/evidence'
proposal_path=evidence/'container-loot-v4-proposal.json'
proposal_hash=hashlib.sha256(proposal_path.read_bytes()).hexdigest()
proposal=json.loads(proposal_path.read_text(encoding='utf-8'))
analysis=json.loads((evidence/'container-loot-v4-analysis.json').read_text(encoding='utf-8'))
items=json.loads((ROOT/'art-tests/expedition/data/items.json').read_text(encoding='utf-8'))
legacy=(ROOT/'art-tests/expedition/school_layout.gd').read_text(encoding='utf-8').split('var specs = [',1)[1].split('var result:',1)[0]
old_loot=[ast.literal_eval(x) for x in re.findall(r'\{[^{}]*\}',legacy)]
assert len(old_loot)==16
old={}
for box in old_loot:
    for item,quantity in box.items():old[item]=old.get(item,0)+quantity
expected={}
for _,pool,grade in proposal['school']:
    rates=analysis['statistics'][pool][grade]['item_inclusion_probabilities']
    for entry in proposal['pools'][pool]['normal']+proposal['pools'][pool]['rare']:
        item=entry['id']
        expected[item]=expected.get(item,0)+rates.get(item,0)*sum(entry['quantity'])/2

pool=proposal['pools']['materials']
lookup={entry['id']:entry for entry in pool['normal']+pool['rare']}
def max_quantity(item):return 15 if item in ['wood','iron'] else lookup[item]['quantity'][1]
def fits(group,width,height):
    sizes=[]
    for item in group:
        sizes.extend([items[item]['size']]*ceil(max_quantity(item)/items[item]['stack']))
    sizes.sort(key=lambda size:size[0]*size[1],reverse=True)
    def place(index,mask):
        if index==len(sizes):return True
        w,h=sizes[index]
        for y in range(height-h+1):
            for x in range(width-w+1):
                shape=sum(((1<<w)-1)<<(x+(y+dy)*width) for dy in range(h))
                if not shape&mask and place(index+1,mask|shape):return True
        return False
    return place(0,0),sum(w*h for w,h in sizes),len(sizes)
normal=[e['id'] for e in pool['normal']]
rare=[e['id'] for e in pool['rare']]
bindings=[e for e in proposal['entities'] if 'materials' in e[4]]
checks=0;max_cells=0;max_stacks=0
for entity,width,height,_,_ in bindings:
    for count in map(int,proposal['counts'][pool['count']]):
        groups=list(combinations(normal,count))
        groups.extend(group+(item,) for group in combinations(normal,count-1) for item in rare)
        for group in groups:
            ok,cells,stacks=fits(group,width,height)
            assert ok,(entity,group)
            checks+=1;max_cells=max(max_cells,cells);max_stacks=max(max_stacks,stacks)
alternate=dict(expected)
for item in ['wood','iron']:alternate[item]=expected[item]*6 # mean quantity 2 -> 12; same inclusion odds.
assert hashlib.sha256(proposal_path.read_bytes()).hexdigest()==proposal_hash
report={'status':'unapproved_design_review_only','date':'2026-11-10',
    'existing_runtime':{'points_with_original_loot':16,'new_empty_points':6,'units':sum(old.values()),'distinct_id_entries_across_boxes':sum(len(b) for b in old_loot)},
    'v4_all_22':analysis['school_all_22_proposal_only'],
    'candidate_b':{'change':'materials pool wood/iron 9..15 uniformly, other items/weights/counts/rare rates unchanged; same ID may use multiple legal stacks.',
        'scope':'School 22-point rollout; other map instances remain future proposals.',
        'mean_units_all_22':sum(alternate.values()),'maximum_material_cells':max_cells,'maximum_material_stacks':max_stacks,
        'packing_id_sets_across_bindings':checks,'bindings_checked':len(bindings),'failed':0},
    'comparison':{item:{'old_fixed':old.get(item,0),'v4_mean_all_22':expected.get(item,0),'candidate_b_mean_all_22':alternate.get(item,0)} for item in ['wood','iron','parts','electronics','bandage','medicine','antibiotics','water','gold']},
    'limitations':['Existing fixed test supply and proposed random supply differ in kinds and value; unit counts alone are not balance or price.',
        'Maximum quantity packing covers all lower quantities by monotonicity; no runtime loot generation or refresh implemented.',
        'Original v4 proposal/analysis unchanged. Candidate B is not approved and is not loaded by the game.',
        'Higher wood/iron quantities occupy more stacks under the original stack limit of three; K still counts unique IDs.']}
(evidence/'container-supply-review.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
print(json.dumps(report,ensure_ascii=False))
