"""Read-only rule-document checks. Run from any directory with Python 3."""
from pathlib import Path
from collections import Counter
from urllib.parse import unquote
import hashlib,json,re,sys
ROOT=Path(__file__).resolve().parents[1]
DOCS=ROOT/'docs'
BACKUP=DOCS/'archive/2026-10-20规则统一前'

def recipe_rows(path):
    rows=[]
    for line_no,line in enumerate(path.read_text(encoding='utf-8-sig').splitlines(),1):
        match=re.match(r'^\|([A-Z]+-\d+)\s+([^|]+)\|',line)
        if match:
            rows.append((match[1],match[2].strip(),line.strip('|').split('|'),line_no))
    return rows

def check():
    result={}
    manifest=json.loads((BACKUP/'manifest.json').read_text(encoding='utf-8'))
    result['backup_files']=len(manifest)
    result['backup_hash_errors']=[m['path'] for m in manifest if hashlib.sha256((BACKUP/m['path']).read_bytes()).hexdigest()!=m['sha256']]
    current=recipe_rows(DOCS/'生产配方总表.md')
    before=recipe_rows(BACKUP/'生产配方总表.md')
    counts=Counter(row[0] for row in current)
    result['recipe_records']=len(current)
    result['recipe_ids_duplicate']=[key for key,count in counts.items() if count>1]
    result['recipe_value_changes']=[]
    result['approved_recipe_changes']=[]
    decisions=json.loads((DOCS/'archive/2026-10-21酿酒确认前/已确认配方字段变更.json').read_text(encoding='utf-8'))
    decisions+=json.loads((DOCS/'archive/2026-10-22堆肥确认前/已确认配方字段变更.json').read_text(encoding='utf-8'))
    decisions+=json.loads((DOCS/'archive/2026-10-24耐储加工确认前/已确认配方字段变更.json').read_text(encoding='utf-8'))
    decisions+=json.loads((DOCS/'已确认狩猎配方字段变更.json').read_text(encoding='utf-8'))
    decisions+=json.loads((DOCS/'已确认苜蓿配方字段变更.json').read_text(encoding='utf-8'))
    # Explicit user-approved 2026-10-26 garage energy completion; all other fields
    # remain protected by the original snapshot comparison below.
    for ident in ['BUILD-064','BUILD-065','BUILD-066']+['MOD-%03d'%i for i in range(1,6)]:
        decisions.append({'id':ident,'column':6,
            'before':'无额外作业能源（建造劳动）' if ident.startswith('BUILD') else '未定',
            'after':'100Wh/批，按进度；另计车库20W待机',
            'source':'2026-10-26用户同意车库三项方案；docs/能源系统设计.md 车库作业供能'})
    approved={(d['id'],int(d['column'])):d for d in decisions}
    approved_new={d['id']:d for d in json.loads((DOCS/'已确认新增配方检查记录.json').read_text(encoding='utf-8'))}
    before_objects={(('GEAR-029' if ident=='GEAR-025' and name=='仇恨指示器' else ident),name):cells for ident,name,cells,_ in before}
    for ident,name,cells,_ in current:
        previous=before_objects.pop((ident,name),None)
        if previous is None:
            new=approved_new.get(ident)
            if new and cells[:7]==new['cells']:
                result['approved_recipe_changes'].append({'id':ident,'source':new['source']})
                continue
            result['recipe_value_changes'].append({'object':name,'issue':'new record'})
            continue
        previous=[cell.replace('GEAR-025 仇恨指示器','GEAR-029 仇恨指示器').replace('见GEAR-025','见GEAR-029') for cell in previous]
        # Eight-column recipe: first7 cover all numerical/production fields.
        # EXTRA navigation table has5 columns: first4 cover redirect only.
        width=7 if len(cells)==8 else len(cells)-1
        for column in range(width):
            decision=approved.get((ident,column))
            if decision and previous[column]==decision['before'] and cells[column]==decision['after']:
                previous[column]=decision['after'];result['approved_recipe_changes'].append({'id':ident,'column':column,'source':decision['source']})
        if cells[:width]!=previous[:width]:
            result['recipe_value_changes'].append({'object':name,'before':previous[:width],'after':cells[:width]})
    result['removed_recipe_objects']=sorted(before_objects)
    known=set(counts)
    result['recipe_ref_missing']=[]
    result['local_links_missing']=[]
    checked=0
    for path in sorted(DOCS.rglob('*.md')):
        if 'archive' in path.relative_to(DOCS).parts: continue
        checked+=1
        text=path.read_text(encoding='utf-8-sig')
        if path.name not in ('开发状态.md','开发状态-近战历史.md'):
            for ref in sorted(set(re.findall(r'\b(?:BUILD|MAT|GEAR|MED|FOOD|BREW|HUNT|MOD|FUEL|COMPOST|WATER|EXTRA)-\d{3}\b',text))):
                if ref not in known:result['recipe_ref_missing'].append({'file':str(path.relative_to(ROOT)),'ref':ref})
        for target in re.findall(r'\]\(([^)]+)\)',text):
            target=target.strip().strip('<>')
            if re.match(r'^(?:https?://|mailto:|app:|codex:|#)',target):continue
            target=unquote(target.split('#',1)[0])
            if not target:continue
            if re.match(r'^[A-Za-z]:',target): resolved=Path(target)
            else: resolved=path.parent/target
            if not resolved.exists():result['local_links_missing'].append({'file':str(path.relative_to(ROOT)),'target':target})
    result['current_markdown_checked']=checked
    result['passed']=not any(result[key] for key in ['backup_hash_errors','recipe_ids_duplicate','recipe_value_changes','removed_recipe_objects','recipe_ref_missing','local_links_missing'])
    return result
if __name__=='__main__':
    result=check()
    output=json.dumps(result,ensure_ascii=False,indent=2)
    if '--output' in sys.argv:
        Path(sys.argv[sys.argv.index('--output')+1]).write_text(output+'\n',encoding='utf-8')
    print(output)
    sys.exit(0 if result['passed'] else 1)
