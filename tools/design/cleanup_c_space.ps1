$ErrorActionPreference = 'Stop'
$reportPath = Join-Path $PSScriptRoot 'c_space_cleanup_result.json'
$report = [ordered]@{ started=(Get-Date -Format o); before=@(); actions=@(); after=@() }
function DiskState { @(Get-CimInstance Win32_LogicalDisk | Where-Object { $_.DeviceID -in @('C:','D:') } | Select-Object DeviceID,FreeSpace,Size) }
function Assert-ExactDirectory([string]$Target) {
    $item = Get-Item -LiteralPath $Target -Force
    if (-not $item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Unsafe directory: $Target" }
    if ($item.FullName.TrimEnd('\') -ine $Target.TrimEnd('\')) { throw "Unexpected resolved path: $Target" }
    return $item.FullName.TrimEnd('\')
}
function Clear-CacheFiles([string]$Target, [int]$MinimumAgeDays=0) {
    if (-not (Test-Path -LiteralPath $Target)) { return }
    $root = Assert-ExactDirectory $Target
    $queue = [Collections.Generic.Stack[string]]::new()
    $queue.Push($root)
    [long]$removedBytes=0; $removed=0; $skipped=0
    while ($queue.Count -gt 0) {
        $dir=$queue.Pop()
        foreach ($item in @(Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue)) {
            if (-not $item.FullName.StartsWith($root+'\',[StringComparison]::OrdinalIgnoreCase)) { throw 'Outside cache root' }
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { $skipped++; continue }
            if ($item.PSIsContainer) { $queue.Push($item.FullName); continue }
            if ($MinimumAgeDays -gt 0 -and ($item.LastWriteTime -gt (Get-Date).AddDays(-$MinimumAgeDays) -or $item.CreationTime -gt (Get-Date).AddDays(-$MinimumAgeDays))) { $skipped++; continue }
            try { $size=$item.Length; Remove-Item -LiteralPath $item.FullName -Force -ErrorAction Stop; $removedBytes+=$size; $removed++ } catch { $skipped++ }
        }
    }
    $report.actions += [ordered]@{action='clear_cache_files';path=$root;minimumAgeDays=$MinimumAgeDays;removedBytes=$removedBytes;removedFiles=$removed;skippedFiles=$skipped}
    $report | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $reportPath -Encoding utf8
    Write-Output "Cache $root : removed $removed files, $([math]::Round($removedBytes/1GB,3)) GiB; skipped $skipped"
}
if (Test-Path -LiteralPath $reportPath) {
    $prior=Get-Content -LiteralPath $reportPath -Raw | ConvertFrom-Json
    $report.started=$prior.started
    $report.before=@($prior.before)
    $report.actions=@($prior.actions)
} else { $report.before=DiskState }
foreach ($path in @('C:\Users\20694\AppData\Local\NVIDIA\DXCache','C:\Users\20694\AppData\Local\NVIDIA\GLCache','C:\Users\20694\AppData\LocalLow\NVIDIA\PerDriverVersion\DXCache')) { Clear-CacheFiles $path }
Clear-CacheFiles 'C:\Users\20694\AppData\Roaming\Code\CachedExtensionVSIXs'
Clear-CacheFiles 'C:\Users\20694\AppData\Local\pip\Cache'
Clear-CacheFiles 'C:\Users\20694\AppData\Local\Temp' 7
$gamePath='C:\Users\20694\Downloads\Game+of+Sultans_7.802_APKPure.xapk'
if (Test-Path -LiteralPath $gamePath) {
    $file=Get-Item -LiteralPath $gamePath -Force
    if ($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $file.FullName -ine $gamePath) { throw 'Unexpected game package path' }
    Remove-Item -LiteralPath $gamePath -Force
    $report.actions += [ordered]@{action='delete_game_installer';path=$gamePath;removedBytes=$file.Length}
    Write-Output "Deleted game installer: $([math]::Round($file.Length/1GB,3)) GiB"
}
$destinationRoot='D:\C盘迁移\2026-11-04'
foreach ($source in @('C:\Users\20694\Desktop\文件\杂七杂八\VMware 16 Pro\VMware-workstation-full-16.2.2-19200509.exe','C:\Users\20694\Downloads\Clash.Verge_2.4.7_x64-setup.exe')) {
if (Test-Path -LiteralPath $source) {
    $file=Get-Item -LiteralPath $source -Force
    if ($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $file.FullName -ine $source) { throw 'Unexpected installer path' }
    New-Item -ItemType Directory -Path $destinationRoot -Force | Out-Null
    $destination=Join-Path (Assert-ExactDirectory $destinationRoot) $file.Name
    if (Test-Path -LiteralPath $destination) { throw 'Destination exists; refusing overwrite' }
    Copy-Item -LiteralPath $source -Destination $destination
    $sourceHash=(Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
    $destinationHash=(Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash
    if ($sourceHash -ne $destinationHash) { throw 'Migration hash mismatch; source retained' }
    Remove-Item -LiteralPath $source -Force
    $report.actions += [ordered]@{action='verified_migration';source=$source;destination=$destination;bytes=$file.Length;sha256=$sourceHash}
    Write-Output "Migrated verified installer $($file.Name): $([math]::Round($file.Length/1GB,3)) GiB"
}
}
$report.after=DiskState
$report.finished=Get-Date -Format o
$report | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $reportPath -Encoding utf8
$report.after | Format-Table DeviceID,@{N='FreeGiB';E={[math]::Round($_.FreeSpace/1GB,3)}}
