"""Submit one native-node local workflow and record observed timings/GPU usage."""
from pathlib import Path
import json,time,urllib.request,subprocess,sys,re
base=Path('D:/AI-Art/ComfyUI')
url='http://127.0.0.1:8188'
def call(path,data=None):
    request=urllib.request.Request(url+path,data=json.dumps(data).encode() if data is not None else None,headers={'Content-Type':'application/json'})
    with urllib.request.urlopen(request,timeout=30) as response:return json.load(response)
name=sys.argv[1] if len(sys.argv)>1 else 'school_desk'
assert re.fullmatch(r'(?:school_(desk|floor)(?:_i2i_v\d+)?|school_outdoor_(?:concrete|asphalt|grass|entrance|plaster|door|window|metaldoor|roof|soil)_v\d+)',name)
graph=json.loads((base/'workflows'/f'{name}_api.json').read_text(encoding='utf-8'))
ready_deadline=time.monotonic()+180
while True:
    try:
        schema=call('/object_info');break
    except (OSError,TimeoutError):
        if time.monotonic()>ready_deadline:raise
        time.sleep(2)
assert all(item['class_type'] in schema for item in graph.values())
assert set(item['class_type'] for item in graph.values())<=set(['CheckpointLoaderSimple','LoraLoader','CLIPTextEncode','EmptyLatentImage','KSampler','VAEDecode','SaveImage','LoadImage','VAEEncode','SetLatentNoiseMask'])
start=time.monotonic()
job=call('/prompt',{'prompt':graph,'client_id':'local-school-validation'})
assert not job.get('node_errors'),job
job_id=job['prompt_id']
print('Queued local native workflow:',name,job_id,flush=True)
samples=[]
while time.monotonic()-start<600:
    history=call('/history/'+job_id)
    result=history.get(job_id)
    try:
        measured=subprocess.check_output(['nvidia-smi','--query-gpu=temperature.gpu,memory.used,utilization.gpu,power.draw','--format=csv,noheader,nounits'],text=True,timeout=8).strip()
        samples.append({'elapsed_s':round(time.monotonic()-start,1),'gpu':measured})
    except Exception:pass
    if result:
        report={'workflow':name,'prompt_id':job_id,'wall_seconds':round(time.monotonic()-start,2),'status':result.get('status'),'outputs':result.get('outputs'),'gpu_samples':samples,'note':'Whole-GPU readings include desktop and other applications; not an isolated model benchmark.'}
        (base/'logs'/f'{name}-validation.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
        print(json.dumps(report,ensure_ascii=False,indent=2),flush=True)
        assert result.get('status',{}).get('status_str')=='success','Local workflow failed; inspect saved report'
        break
    time.sleep(2)
else:raise TimeoutError('Still running after ten minutes; do not duplicate submission; inspect prompt_id '+job_id)
