$ErrorActionPreference='Stop'
$workspace=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$localArt=Join-Path $workspace 'tools/runtime/hospital-sample'
foreach($dir in @('input','output','temp','user')){New-Item -ItemType Directory -Force -Path (Join-Path $localArt $dir) | Out-Null}
$env:PYTHONPYCACHEPREFIX=Join-Path $localArt 'cache/python'
$env:HF_HOME=Join-Path $localArt 'cache/huggingface'
$env:TORCH_HOME=Join-Path $localArt 'cache/torch'
$env:TEMP=Join-Path $localArt 'temp';$env:TMP=$env:TEMP
$argsList=@('-s','D:/AI-Art/ComfyUI/ComfyUI_windows_portable/ComfyUI/main.py','--windows-standalone-build','--base-directory','D:/AI-Art/ComfyUI','--user-directory',('"'+(Join-Path $localArt 'user')+'"'),'--disable-assets','--input-directory',('"'+(Join-Path $localArt 'input')+'"'),'--output-directory',('"'+(Join-Path $localArt 'output')+'"'),'--temp-directory',('"'+(Join-Path $localArt 'temp')+'"'),'--listen','127.0.0.1','--port','8188','--lowvram','--preview-method','none','--cache-none','--disable-all-custom-nodes','--offline','--disable-auto-launch')
$server=Start-Process -FilePath 'D:/AI-Art/ComfyUI/ComfyUI_windows_portable/python_embeded/python.exe' -ArgumentList $argsList -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $localArt 'server-continuation-out.log') -RedirectStandardError (Join-Path $localArt 'server-continuation-error.log')
$server.Id | Set-Content (Join-Path $localArt 'server.pid')
Write-Output $server.Id
