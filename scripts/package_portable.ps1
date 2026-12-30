$ErrorActionPreference = "Stop"

$repo = Split-Path -Parent $PSScriptRoot
$build = Join-Path $repo "build"
$dist = Join-Path $repo "dist"
$pkgName = "VideoProcessingTool-v0.1.0-win64-portable"
$stage = Join-Path $dist $pkgName
$zipPath = Join-Path $dist "$pkgName.zip"

if (-not (Test-Path (Join-Path $build "video-processing-tool.exe"))) {
    throw "build\video-processing-tool.exe not found. Build the project first."
}
if (-not (Test-Path (Join-Path $build "ffmpeg.exe"))) {
    throw "build\ffmpeg.exe not found. Rebuild with updated CMakeLists.txt first."
}

if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }
New-Item -ItemType Directory -Path $stage -Force | Out-Null

# Exact clean runtime manifest (excludes test_ve.exe, .a, .ninja, CMakeCache, logs, ini)
$files = @(
    "video-processing-tool.exe",
    "ffmpeg.exe",
    "LICENSE",
    "THIRD_PARTY_NOTICES.md"
)
foreach ($f in $files) {
    $src = Join-Path $build $f
    if (Test-Path $src) {
        Copy-Item $src -Destination $stage -Force
    }
}
Get-ChildItem $build -Filter "*.dll" -File | ForEach-Object {
    Copy-Item $_.FullName -Destination $stage -Force
}

# Portable marker ensures settings, shortcuts, queue, and logs stay inside this folder
Set-Content -Path (Join-Path $stage "portable.flag") -Value "Keep settings, shortcuts, queue, and logs beside the executable." -Encoding UTF8

# Short quick-start readme inside the portable archive
@"
Video Processing Tool v0.1.0 (Win64 Portable)
=============================================

Quick Start
-----------
1. Extract this ENTIRE folder anywhere (Desktop, Documents, USB drive).
2. Double-click video-processing-tool.exe to launch.
   No installation or admin rights are required.

Portable Mode
-------------
Because portable.flag is present in this folder, all settings (vpt_prefs.ini),
custom shortcuts (vpt_keybinds.ini), batch queue (vpt_queue.json), layout
(imgui.ini), and logs (vpt_log.txt) are saved right inside this folder.

Included Components
-------------------
- video-processing-tool.exe (GUI app, GPL-3.0)
- ffmpeg.exe + FFmpeg 8/N-series shared DLLs (used for Repair & encoding)
- MinGW runtime DLLs (standalone launch)
- Mesa3D OpenGL fallback DLLs (for PCs without native OpenGL drivers)
- LICENSE (GNU GPL-3.0) & THIRD_PARTY_NOTICES.md

Notes
-----
- Keep all DLL files in the same folder as video-processing-tool.exe.
- On Windows SmartScreen, click "More info" -> "Run anyway" for unsigned builds.
- For faster hardware-accelerated encoding (NVENC / QSV / AMF), keep GPU drivers up to date.
"@ | Set-Content -Path (Join-Path $stage "README-PORTABLE.txt") -Encoding UTF8

Write-Output "=== STAGED FILES ==="
Get-ChildItem $stage -File | Select-Object Name, @{N='MB';E={[math]::Round($_.Length/1MB,2)}} | Format-Table -AutoSize
$rawSum = (Get-ChildItem $stage -File | Measure-Object Length -Sum).Sum
Write-Output ("Staged uncompressed total: {0:N2} MB" -f ($rawSum / 1MB))

Write-Output "=== CREATING ZIP ==="
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory(
    $stage,
    $zipPath,
    [System.IO.Compression.CompressionLevel]::Optimal,
    $true
)

$zipSize = (Get-Item $zipPath).Length / 1MB
Write-Output ("Created: {0}" -f $zipPath)
Write-Output ("ZIP size: {0:N2} MB" -f $zipSize)
