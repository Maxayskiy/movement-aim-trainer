# Runs one sandboxed Codex review of a feature and checks it only wrote its report.
# Run from the repo or worktree root:
#   powershell -NoProfile -ExecutionPolicy Bypass -File workflow/tools/review.ps1 <plan> <round>
# Exits 0 and prints the report path, or exits 1 and prints what failed.
# Nothing is retried, reverted or deleted.
# Known limit: the before/after check doesn't see changes to ignored files, or new
# content in a file that was already untracked.
param(
    [string]$Plan,
    [string]$Round,
    [int]$TimeoutSec = 900
)

$ErrorActionPreference = 'Stop'
# A script error must exit 1 too.
trap { Write-Host "`nFAILED: $_" -ForegroundColor Red; exit 1 }
# Two levels up: workflow/tools -> repo root.
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $root

function Fail([string]$why) {
    Write-Host "`nFAILED: $why" -ForegroundColor Red
    exit 1
}

# Runs git and returns its output lines; a git error fails the script.
function Invoke-Git {
    $ErrorActionPreference = 'Continue'
    $lines = @(git @args)
    if ($LASTEXITCODE -ne 0) { Fail "git $($args -join ' ') failed" }
    $lines
}

# Quotes one argument the way Windows programs split their command line, because
# Start-Process -ArgumentList doesn't.
function ConvertTo-NativeArg([string]$value) {
    if ($value -ne '' -and $value -notmatch '[\s"]') { return $value }
    # Backslashes are doubled only before a quote and at the end.
    $escaped = $value -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1'
    '"' + $escaped + '"'
}

function Find-Codex {
    if ($env:CODEX) {
        if (-not (Test-Path -LiteralPath $env:CODEX -PathType Leaf)) { Fail "`$env:CODEX not found: $env:CODEX" }
        return (Resolve-Path -LiteralPath $env:CODEX).ProviderPath
    }
    $found = @(Get-ChildItem "$env:LOCALAPPDATA\OpenAI\Codex\bin\*\codex.exe" -File -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending)
    if ($found.Count -eq 0) { Fail "codex.exe not found under $env:LOCALAPPDATA\OpenAI\Codex\bin (set `$env:CODEX)" }
    $found[0].FullName
}

# The tree as Codex may not change it. Ideas writes plans and state during a run.
function Get-TreeStatus {
    Invoke-Git status --porcelain --untracked-files=all -- . ':(exclude)workflow/plans' ':(exclude)workflow/state'
}

# 1. Everything that can fail fast.
if ($Round -cnotmatch '^[1-3]$') { Fail "round must be 1, 2 or 3, got '$Round'" }
if ($TimeoutSec -lt 1 -or $TimeoutSec -gt 3600) { Fail "-TimeoutSec must be 1 to 3600, got $TimeoutSec" }
if (-not $Plan -or -not (Test-Path -LiteralPath $Plan -PathType Leaf)) { Fail "plan not found: '$Plan'" }
$planName = Split-Path -Leaf $Plan
if ($planName -cnotmatch '^\d{3}-[a-z0-9]+(-[a-z0-9]+)*\.md$') { Fail "plan isn't named NNN-slug.md: $planName" }
$planPath = "workflow/plans/$planName"
$planFull = (Resolve-Path -LiteralPath $Plan).ProviderPath
if ($planFull -ne (Join-Path $root ($planPath -replace '/', '\'))) { Fail "plan isn't in workflow/plans: $Plan" }
if (-not (Invoke-Git ls-files -- $planPath)) { Fail "plan is untracked: $planPath" }
if (Invoke-Git status --porcelain -- $planPath) { Fail "plan has uncommitted changes: $planPath" }

$slug = [IO.Path]::GetFileNameWithoutExtension($planName)
$report = "workflow/reviews/$slug-r$Round.md"
if (Test-Path -LiteralPath $report) { Fail "report already exists: $report" }
if ([int]$Round -gt 1) {
    $previous = "workflow/reviews/$slug-r$([int]$Round - 1).md"
    if (-not (Test-Path -LiteralPath $previous)) { Fail "previous report is missing: $previous" }
}
$dirty = @(Invoke-Git status --porcelain --untracked-files=no -- . ':(exclude)workflow/state' ':(exclude)workflow/plans')
if ($dirty.Count -gt 0) { Fail ("uncommitted changes:`n" + ($dirty -join "`n")) }

# 2. check.ps1 must be green on this commit.
$head = Invoke-Git rev-parse HEAD
$checkScript = Join-Path $PSScriptRoot 'check.ps1'
$ErrorActionPreference = 'Continue'
$checkOutput = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $checkScript -IfChanged |
        ForEach-Object { Write-Host $_; $_ })
$checkCode = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
if ($checkCode -ne 0) { Fail 'check.ps1 failed' }
$hash = ''
foreach ($line in $checkOutput) {
    if ($line -match '^(?:Recorded green: ([0-9a-f]+)|Already green at ([0-9a-f]+), skipped)$') {
        $hash = "$($Matches[1])$($Matches[2])"
    }
}
if (-not $hash) { Fail 'check.ps1 reported no green hash (see why it recorded nothing above)' }
if (-not $head.StartsWith($hash) -or (Invoke-Git rev-parse HEAD) -ne $head) {
    Fail "HEAD moved: check.ps1 reported $hash, the run started at $head"
}

# 3. Run Codex.
$codex = Find-Codex
$prompt = "`$review $planPath round $Round. check.ps1 passed in Implement at $hash; " +
    "don't rerun format or lint; run the Godot tests yourself."
$codexArgs = @(
    'exec', '-s', 'workspace-write',
    '-c', 'approval_policy="never"',
    '--disable', 'apps', '--disable', 'plugins', '--disable', 'computer_use',
    '--disable', 'browser_use', '--disable', 'in_app_browser', '--disable', 'image_generation',
    '-c', 'web_search="disabled"',
    '-c', 'mcp_servers.node_repl.enabled=false',
    '--add-dir', "$env:APPDATA\Godot",
    '--add-dir', "$env:LOCALAPPDATA\Godot",
    '-C', $root,
    $prompt
)
$argLine = ($codexArgs | ForEach-Object { ConvertTo-NativeArg $_ }) -join ' '

$logDir = Join-Path $root '.godot\review-logs'
$null = New-Item -ItemType Directory -Force $logDir
$log = Join-Path $logDir "$slug-r$Round.log"
$errLog = Join-Path $logDir "$slug-r$Round.err.log"
Write-Host "`nCodex: $codex"
Write-Host "Prompt: $prompt"
Write-Host "Log: $log"
Write-Host "Error log: $errLog"

$before = @(Get-TreeStatus)
$emptyInput = [IO.Path]::GetTempFileName()
$p = Start-Process -FilePath $codex -ArgumentList $argLine -WorkingDirectory $root -NoNewWindow -PassThru `
    -RedirectStandardInput $emptyInput -RedirectStandardOutput $log -RedirectStandardError $errLog
# Without reading the handle now, ExitCode can be empty later.
$null = $p.Handle
$timedOut = -not $p.WaitForExit($TimeoutSec * 1000)
if ($timedOut) {
    # /T also kills Codex's child processes.
    $ErrorActionPreference = 'Continue'
    & taskkill /T /F /PID $p.Id | Out-Host
    $ErrorActionPreference = 'Stop'
    $null = $p.WaitForExit(10000)
}
Remove-Item -LiteralPath $emptyInput -ErrorAction SilentlyContinue

# 4. Check what Codex did, also after a failure.
$problems = @()
if ($timedOut) {
    $problems += "Codex timed out after $TimeoutSec s and was killed"
} elseif ($p.ExitCode -ne 0) {
    $problems += "Codex exited with code $($p.ExitCode)"
}
$headAfter = Invoke-Git rev-parse HEAD
if ($headAfter -ne $head) { $problems += "HEAD moved: $head -> $headAfter" }
if (Invoke-Git status --porcelain -- $planPath) { $problems += "the reviewed plan has uncommitted changes: $planPath" }
$after = @(Get-TreeStatus)
foreach ($line in $after) {
    if ($before -cnotcontains $line -and $line -cne "?? $report") { $problems += "unexpected change: '$line'" }
}
foreach ($line in $before) {
    if ($after -cnotcontains $line) { $problems += "change gone since the start: '$line'" }
}
if (-not $timedOut -and $p.ExitCode -eq 0 -and -not (Test-Path -LiteralPath $report)) {
    $problems += "no report written: $report"
}
if ($problems.Count -gt 0) {
    Write-Host "Logs: $log"
    Write-Host "      $errLog"
    Fail ($problems -join "`n  ")
}

Write-Host "`nReport: $report" -ForegroundColor Green
exit 0
