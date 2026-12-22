from pathlib import Path
from zipfile import ZipFile
import hashlib, json, shutil, sys
kind = sys.argv[1]
root = Path(__file__).parent
downloads = Path('C:/Users/20694/Downloads')
record = []
for i, direction in enumerate(('front','left','back')):
    name = 'pixelsprite-3x3-9frames'+(f' ({i})' if i else '')+'.zip'
    source = downloads/name
    target = root/f'zombie-{kind}-raw'/f'{direction}.zip'
    target.parent.mkdir(parents=True,exist_ok=True)
    shutil.copyfile(source,target)
    digest = hashlib.sha256(source.read_bytes()).hexdigest()
    assert digest == hashlib.sha256(target.read_bytes()).hexdigest()
    output = target.with_suffix(''); output.mkdir(exist_ok=True)
    with ZipFile(target) as archive:
        for entry in archive.infolist():
            assert (output/entry.filename).resolve().is_relative_to(output.resolve())
        archive.extractall(output)
    record.append({'source':str(source),'copy':str(target.resolve()),'sha256':digest})
(target.parent/'hashes.json').write_text(json.dumps(record,indent=2),encoding='utf-8')
print('Copied and verified',kind)
