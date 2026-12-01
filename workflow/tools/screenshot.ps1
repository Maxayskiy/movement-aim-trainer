# Saves a proof screenshot (debug overlay on) of a scene, from this checkout.
# Run from anywhere:
#   powershell -NoProfile -ExecutionPolicy Bypass -File workflow/tools/screenshot.ps1 [-Scene res://...] [-Frames 128] [-Out file.png] [-TimeoutSec 60]
# Prints "SCREENSHOT SAVED <path>" and exits 0, or "SCREENSHOT FAILED: <reason>" and exits 1.
# Godot runs windowed (headless renders nothing).
param(
    # res:// path of the scene. Default: run/main_scene from project.godot.
    [string]$Scene = '',
    # Physics frames to wait (128 = 1 s at 128 Hz).
    [int]$Frames = 128,
    # PNG path. Default: .godot/proof/<scene file name>.png (.godot/ is gitignored).
    [string]$Out = '',
    # Kill Godot if it is still running after this many seconds.
    [int]$TimeoutSec = 60
)

$ErrorActionPreference = 'Continue'
# Two levels up: workflow/tools -> repo root (the checkout this script lives in).
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $root

$godot = $env:GODOT
if (-not $godot) { $godot = 'C:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe' }

$windowWidth = 1920
$windowHeight = 1080
# Godot's own backstop, in frames. Far above any normal wait, so the timeout below fires first.
$quitAfterFrames = [Math]::Max(100000, $Frames * 100)

function Fail([string]$reason, [string[]]$log = @()) {
    Write-Host "SCREENSHOT FAILED: $reason"
    $log | Select-Object -Last 20 | ForEach-Object { Write-Host $_ }
    exit 1
}

if (-not (Test-Path $godot)) { Fail "Godot not found at $godot (set `$env:GODOT)" }

if (-not $Scene) {
    $line = Select-String -Path (Join-Path $root 'project.godot') -Pattern '^run/main_scene="(.+)"' | Select-Object -First 1
    if (-not $line) { Fail 'no run/main_scene in project.godot and no -Scene given' }
    $Scene = $line.Matches[0].Groups[1].Value
}
if (-not $Out) {
    $Out = Join-Path $root ".godot\proof\$([IO.Path]::GetFileNameWithoutExtension($Scene)).png"
}
if (-not [IO.Path]::IsPathRooted($Out)) { $Out = Join-Path $root $Out }
$Out = [IO.Path]::GetFullPath($Out)
New-Item -ItemType Directory -Force (Split-Path -Parent $Out) | Out-Null
# A stale PNG must never pass.
if (Test-Path $Out) { Remove-Item $Out -Force }

# A fresh checkout (or worktree) has no import cache; class_name scripts need it.
if (-not (Test-Path (Join-Path $root '.godot\imported'))) {
    Write-Host 'No .godot/imported: importing first'
    & $godot --headless --path $root --import --quiet
    if ($LASTEXITCODE -ne 0) { Fail "import failed (exit code $LASTEXITCODE)" }
}

$helper = Join-Path $PSScriptRoot 'screenshot.gd'
$stdout = Join-Path ([IO.Path]::GetTempPath()) "screenshot-$PID.out.txt"
$stderr = Join-Path ([IO.Path]::GetTempPath()) "screenshot-$PID.err.txt"
$argList = @(
    '--path', "`"$root`"", '--windowed', '--resolution', "${windowWidth}x${windowHeight}",
    '--audio-driver', 'Dummy', '--quit-after', $quitAfterFrames,
    '-s', "`"$helper`"", '--', $Scene, $Frames, "`"$Out`""
)
$proc = Start-Process -FilePath $godot -ArgumentList $argList -PassThru -NoNewWindow `
    -RedirectStandardOutput $stdout -RedirectStandardError $stderr
# Reading Handle keeps it open, or ExitCode comes back empty (Windows PowerShell 5.1).
$null = $proc.Handle
$exited = $proc.WaitForExit($TimeoutSec * 1000)
if ($exited) {
    # The parameterless call finishes reading redirected output and fills in ExitCode.
    $proc.WaitForExit()
} else {
    # taskkill /T also ends child processes (Windows PowerShell 5.1 has no Kill($true)).
    taskkill /F /T /PID $proc.Id | Out-Null
    $proc.WaitForExit()
}
$log = @()
foreach ($f in @($stdout, $stderr)) {
    if (Test-Path $f) { $log += @(Get-Content $f); Remove-Item $f -Force -ErrorAction SilentlyContinue }
}
if (-not $exited) { Fail "Godot still running after $TimeoutSec s, killed" $log }

$saved = @($log | Where-Object { $_ -match '^SCREENSHOT SAVED ' })
if ($proc.ExitCode -ne 0 -or $saved.Count -eq 0) {
    Fail "Godot exited with code $($proc.ExitCode) and no SCREENSHOT SAVED line" $log
}
if (-not (Test-Path $Out) -or (Get-Item $Out).Length -eq 0) { Fail "PNG missing or empty: $Out" $log }

$log | Where-Object { $_ -match '^SCREENSHOT (PROJECT|OVERLAYS) ' } | ForEach-Object { Write-Host $_ }
Write-Host "SCREENSHOT SAVED $Out"
exit 0
