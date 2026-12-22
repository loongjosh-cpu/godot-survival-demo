"""Configure the user-authorized isolated D-drive ComfyUI installation."""
from pathlib import Path
import json

base=Path('D:/AI-Art/ComfyUI')
portable=base/'ComfyUI_windows_portable'
for name in ['input','output','temp','user/default/workflows','workflows','logs','cache/huggingface','cache/torch','cache/cuda','cache/python','cache/inductor']:
    (base/name).mkdir(parents=True,exist_ok=True)

def workflow(subject,prefix):
    return {
        '1':{'class_type':'CheckpointLoaderSimple','inputs':{'ckpt_name':'sd_xl_base_1.0_0.9vae.safetensors'}},
        '2':{'class_type':'LoraLoader','inputs':{'model':['1',0],'clip':['1',1],'lora_name':'pixel-art-xl.safetensors','strength_model':0.8,'strength_clip':0.8}},
        '3':{'class_type':'CLIPTextEncode','inputs':{'clip':['2',1],'text':subject}},
        '4':{'class_type':'CLIPTextEncode','inputs':{'clip':['2',1],'text':'photograph, realistic, 3d render, glossy, blurry, anti aliasing, text, watermark, signature, people, character, perspective distortion, fisheye, cropped object'}},
        '5':{'class_type':'EmptyLatentImage','inputs':{'width':512,'height':512,'batch_size':1}},
        '6':{'class_type':'KSampler','inputs':{'model':['2',0],'positive':['3',0],'negative':['4',0],'latent_image':['5',0],'seed':3430938205,'steps':20,'cfg':6.0,'sampler_name':'euler','scheduler':'normal','denoise':1.0}},
        '7':{'class_type':'VAEDecode','inputs':{'samples':['6',0],'vae':['1',2]}},
        '8':{'class_type':'SaveImage','inputs':{'images':['7',0],'filename_prefix':prefix}},
    }

def ui_graph(api):
    schema={
        'CheckpointLoaderSimple':([],['MODEL','CLIP','VAE'],['ckpt_name']),
        'LoraLoader':(['model','clip'],['MODEL','CLIP'],['lora_name','strength_model','strength_clip']),
        'CLIPTextEncode':(['clip'],['CONDITIONING'],['text']),
        'EmptyLatentImage':([],['LATENT'],['width','height','batch_size']),
        'KSampler':(['model','positive','negative','latent_image'],['LATENT'],['seed','steps','cfg','sampler_name','scheduler','denoise']),
        'VAEDecode':(['samples','vae'],['IMAGE'],[]),
        'SaveImage':(['images'],[],['filename_prefix']),
        'LoadImage':([],['IMAGE','MASK'],['image']),
        'VAEEncode':(['pixels','vae'],['LATENT'],[]),
        'SetLatentNoiseMask':(['samples','mask'],['LATENT'],[]),
    }
    types={'model':'MODEL','clip':'CLIP','positive':'CONDITIONING','negative':'CONDITIONING','latent_image':'LATENT','samples':'LATENT','vae':'VAE','images':'IMAGE','pixels':'IMAGE','mask':'MASK'}
    nodes=[];byid={};links=[]
    positions={1:[20,30],2:[370,30],3:[730,30],4:[730,280],5:[370,520],9:[730,560],10:[1080,560],6:[1200,50],7:[1560,50],8:[1800,50]}
    for key,item in api.items():
        inputs,outputs,widgets=schema[item['class_type']]
        values=[item['inputs'][w] for w in widgets]
        if item['class_type']=='KSampler':values.insert(1,'fixed')
        node={'id':int(key),'type':item['class_type'],'pos':positions[int(key)],'size':[320,220],'flags':{},'order':int(key)-1,'mode':0,
              'inputs':[{'name':n,'type':types[n],'link':None} for n in inputs],
              'outputs':[{'name':t,'type':t,'links':[],'slot_index':i} for i,t in enumerate(outputs)],
              'properties':{'Node name for S&R':item['class_type']},'widgets_values':values}
        if item['class_type']=='CLIPTextEncode':node['size']=[420,220]
        nodes.append(node);byid[key]=node
    for key,item in api.items():
        for slot,input in enumerate(byid[key]['inputs']):
            source,source_slot=item['inputs'][input['name']]
            index=len(links)+1
            links.append([index,int(source),source_slot,int(key),slot,input['type']])
            input['link']=index;byid[source]['outputs'][source_slot]['links'].append(index)
    return {'last_node_id':max(map(int,api)),'last_link_id':len(links),'nodes':nodes,'links':links,'groups':[],'config':{},'extra':{'ds':{'scale':0.7,'offset':[0,0]}},'version':0.4}

subjects={
    'school_desk':('pixel art, single old wooden two-student school desk with two chairs, slightly top-down orthographic game view, horizontal front edge, front and top visible, muted warm brown wood, dark gray green metal legs, subtle worn corners, simple readable silhouette, whole object centered with margin, isolated on plain white background, no floor, no room, no cast shadow','local-test/school-desk'),
    'school_floor':('pixel art, flat top down old gray green school floor tile texture, uniform soft lighting, low contrast mottled concrete, fine grout, subtle wear, no furniture, no objects, no text, no cast shadows','local-test/school-floor'),
}
for name,(prompt,prefix) in subjects.items():
    graph=workflow(prompt,prefix)
    (base/'workflows'/f'{name}_api.json').write_text(json.dumps(graph,ensure_ascii=False,indent=2),encoding='utf-8')
    encoded=json.dumps(ui_graph(graph),ensure_ascii=False,indent=2)
    (base/'workflows'/f'{name}.json').write_text(encoded,encoding='utf-8')
    (base/'user/default/workflows'/f'{name}.json').write_text(encoded,encoding='utf-8')

launch=r'''@echo off
setlocal
cd /d "%~dp0"
set "HF_HOME=%~dp0cache\huggingface"
set "TORCH_HOME=%~dp0cache\torch"
set "CUDA_CACHE_PATH=%~dp0cache\cuda"
set "TORCHINDUCTOR_CACHE_DIR=%~dp0cache\inductor"
set "PYTHONPYCACHEPREFIX=%~dp0cache\python"
set "TEMP=%~dp0temp"
set "TMP=%~dp0temp"
"%~dp0ComfyUI_windows_portable\python_embeded\python.exe" -s "%~dp0ComfyUI_windows_portable\ComfyUI\main.py" --windows-standalone-build --base-directory "%~dp0." --listen 127.0.0.1 --port 8188 --lowvram --preview-method none --cache-none --disable-all-custom-nodes --offline --disable-auto-launch
pause
'''
(base/'Start_ComfyUI_Local.cmd').write_text(launch,encoding='ascii')
stop=r'''@echo off
powershell.exe -NoProfile -Command "$f='D:/AI-Art/ComfyUI/logs/server.pid'; if(Test-Path -LiteralPath $f){$ownedId=[int](Get-Content -LiteralPath $f); $p=Get-CimInstance Win32_Process -Filter ('ProcessId='+$ownedId); if($p -and $p.ExecutablePath -eq 'D:\AI-Art\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe' -and $p.CommandLine.Contains('ComfyUI/main.py')){Stop-Process -Id $ownedId; Write-Host 'Stopped local ComfyUI'}else{Write-Host 'No matching owned background process'}}"
pause
'''
(base/'Stop_ComfyUI_Background.cmd').write_text(stop,encoding='ascii')

readme='''# 本地像素美术工作台

位置：D:\\AI-Art\\ComfyUI。由官方 NVIDIA Portable v0.44.0 独立安装，Python随包自带；没有修改系统Python/驱动。

双击 Start_ComfyUI_Local.cmd，看到启动完成后打开 http://127.0.0.1:8188 。浏览器界面只是本机服务，不使用付费模型API。仅监听127.0.0.1，禁用Partner Nodes和全部第三方节点，前端离线模式。

模型在 models/checkpoints 与 models/loras；版本、来源和预期SHA256见 downloads/model-manifest.json。初次下载需要联网，正常最小工作流用本地权重执行。软件/模型/工作流/输出/临时文件和显式缓存均设置在D盘。

界面工作流：workflows/school_desk.json、school_floor.json，也放在user/default/workflows。API版以_api.json结尾，供Codex提交。首轮设置：512×512，单张，20步，固定seed，SDXL Base 0.9 VAE版＋Pixel Art XL LoRA 0.8。不加Refiner、ControlNet、动画或额外语言模型。

output/local-test 为测试结果。输出是512像素的生成原图，不是已验收游戏资产；“白背景”不等于透明PNG，地砖工作流也未保证无缝。后续须统一像素网格、透明边缘、96×66课桌画布/真实足迹和锚点，并在游戏正常镜头核对。

关闭浏览器不会停止后台程序，自己通过启动入口运行时到命令窗口按Ctrl+C即可停止。本次Codex启动的隐藏后台进程可用Stop_ComfyUI_Background.cmd停止（只停止日志PID对应且路径/命令匹配的本安装进程）。服务没有设置开机自启。验证后卸载显存里的模型，避免闲置占用。

本地没有按张推理费；模型和软件分别适用自身许可，不能据此当成所有素材的版权保证。

## 图生图小样（2026-11-04）

workflows/school_desk_i2i_v2～v6.json与school_floor_i2i_v2～v3.json是后续原生图生图流程（对应_api.json可由本地接口提交），所需参考图均在input目录。使用LoadImage→VAEEncode替代空潜空间，其余使用原SDXL/像素LoRA，没有新模型或第三方节点。

课桌v2/v3/v4固定同一96×66草图参考，denoise为0.24/0.38/0.68；地砖v2/v3同一48×48旧地砖参考，denoise为0.25/0.55。单桌v5/v6改用现有细节PNG参考，denoise0.50、LoRA0.35；v5主体未放大、占比太小，仅保留为失败对照，v6修正输入占比。它们不是严格只改一个变量的跨组对照。

原图位于output/local-test/i2i；透明/缩小课桌仅为output/review-i2i的试验导出，未达发布资产验收；透明处理使用边缘连通背景阈值，不保证细节边缘完全合格。课桌对比、地砖3×3拼接、正常游戏镜头、单桌细节参考对比均在output/review-i2i。logs中的逐张validation.json与i2i-capture.log记录实际执行；默认游戏不引用候选。

当前判断：简单草图能固定大轮廓，却没有自动补足可信材质；地砖高强度出现格纹失真，保留原地砖。细节单桌v6结构较稳定，但仍需透明边缘、运行尺寸/锚点、开关一致性和正常镜头验收，不能只替换闭合容器态造成开关风格跳变。用户确认风格样板前不批量生产。

## 成对课桌技术样板

workflows/school_desk_i2i_v7.json为原生遮罩图生图：v6闭合图作主体，input/school-desk-open-guide-v7.png用alpha=0指定抽屉编辑区域，SetLatentNoiseMask限制重绘。开启几何取自原container-desk-open-v1.png，不新增动作或玩法。

生成后必须运行工作空间tools/design/export_comfy_desk_pair.py：把遮罩外RGBA恢复为闭合图，导出output/desk-pair-v1中的透明开关对、pair-toggle.gif与pair-inspection.png。仅依靠潜空间遮罩不保证VAE解码后其它像素完全不变。最终源图和运行图的保护区域差异均为0；运行画布43×40、主体35×32，同一脚底与裁切，符合现有40×32上限。

独立verify_local_comfy_desk_pair.gd使用真实容器会话/暂停/淡化/房间视野流程，28项通过，截图和engine-validation.json在output/desk-pair-v1，日志为logs/desk-pair-engine.log。候选仅在夹具进程中覆盖纹理和Grounding缓存，默认游戏代码/资源保持。这里的四侧检查是显示与可观察性，不是自动实走通路验收。

审美仍需调整：开态把手比闭态亮、两态磨损不同；主体整体比旧素材干净。先统一这两点再推广到其它家具，不能把技术检查通过当成用户已冻结风格。

## 分辨率与世界尺寸对照（2026-11-05）

发现pair-v1把主体先压成35×32再运行，丢失了细节；40×32是世界逻辑显示上限，不是源纹理分辨率上限。旧Demo课桌源画布144×112、有效体108×100，也是由引擎缩到约34.56×32世界尺寸。不要沿用低分辨率导出作为默认生产标准。

output/desk-density-study-v1保存原素材、低密度和保留源细节两组各1/1.25/1.5倍的真实同镜头对照。dense-closed/open.png画布172×160、有效体140×128，在原上限下仍显示35×32世界尺寸；从原始closed/open-source导出，没有调用AI超分或新生图。same-size-comparison.png与density-size-matrix.png是截图原像素裁切拼接，没有放大截图。

独立capture_desk_density_study.gd完成46项检查，10张截图；相机、人物位置、脚底和原24×10碰撞固定。当前这个点位未与其它碰撞重叠，不代表全地图通路验收。倍率仅实验候选；建议维持原世界尺寸、保留源细节后继续校准色板与磨损，未批准扩大正式尺寸，也未替换Demo。

## 室外真实材质小样（2026-11-05）

用户否定上一轮程序色块/大方格道路，批准先用本地生成做室外小样。workflows/school_outdoor_concrete/asphalt/grass_v1/v2.json及_api.json可复现；v1为768像素、Pixel Art XL0.18，出现砖排/条纹已淘汰；v2为1024像素SDXL基础模型、LoRA0，材质作为候选进入实景。这轮同时修改提示、分辨率和采样器，不能据此证明失败仅由LoRA导致，也不能把关闭LoRA当成所有像素素材的默认。

原图在output/local-test/outdoor-materials；处理后素材与实景在output/outdoor-material-study-v1。export_outdoor_material_study.py以Moisan周期分量减弱边缘不连续，再统一色调、限制背景反差、缩为256像素基础纹理；生成1024像素周期相位图集映射384世界像素，保持约2.667纹素/世界像素，减少相邻重复。图集重用原纹理，不是AI超分或新生成的四张独特样本。图集/基础纹理相对边缘像素差为0，但这不等于视觉重复已经完全消除。

outdoor_material_study.gd只在独立夹具替换地面绘制，代码负责原道路铺设/有纹理路缘/草地软边；没有改正式入口。capture_outdoor_material_study.gd保存4张旧地面与6张候选正常镜头，共25项检查通过。outdoor-comparison.png为原像素截图裁切并排，material-contact-sheet.png为素材板。原22容器/6空点、71敌人和全部几何/碰撞保持，建筑仍旧占位，入口与地面衔接、草地密度和全校色板仍待继续改进，未批量替换。

参数、耗时和GPU采样见logs/outdoor-material-study-summary.json；出处/处理记录见outdoor-material-export-validation.json；具体运行结果见output/outdoor-material-study-v1/engine-validation.json。仅使用本地已有权重，无新下载或付费节点，验证后停止后台进程。
'''
(base/'README_使用说明.md').write_text(readme,encoding='utf-8')
print('Configured native-only offline workflows and launcher at',base)
