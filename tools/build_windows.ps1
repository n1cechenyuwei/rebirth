# Run from PowerShell 7. Build products and logs stay outside res://.
param(
    [string]$Godot = $env:GODOT_PATH,
    [switch]$Versioned,
    [switch]$TestsOnly
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root 'game'
$builds = Join-Path $root 'builds'
$windows = Join-Path $builds 'windows'
if ($Versioned) {
    $match = Select-String -LiteralPath (Join-Path $game 'project.godot') -Pattern '^config/version="([0-9.]+)"$'
    if (-not $match) { throw 'Missing project version' }
    $windows = Join-Path $builds ('windows-' + $match.Matches[0].Groups[1].Value)
}
if (-not $Godot) {
    $Godot = Join-Path $root '..\.tools\godot-4.8\Godot_v4.8-stable_win64.exe'
}
$Godot = (Resolve-Path -LiteralPath $Godot).Path
$version = (& $Godot --version | Out-String).Trim()
if ($version -notmatch '^4\.8\.stable\.') { throw "Expected Godot 4.8 stable, got $version" }
[IO.Directory]::CreateDirectory($builds) | Out-Null

function Invoke-GodotStage([string]$Stage, [string[]]$Arguments, [string]$Expected = '') {
    $log = Join-Path $builds "$Stage.log"
    Write-Host "[$Stage]"
    & $Godot --headless --path $game --log-file $log @Arguments | Out-Host
    $code = $LASTEXITCODE
    $report = Get-Content -Raw -LiteralPath $log
    # Godot may log a script exception and still exit successfully.
    if ($code -ne 0 -or $report -match '(?m)^(SCRIPT )?ERROR:' -or
            ($Expected -and $report -notmatch $Expected)) {
        throw "$Stage failed. See $log"
    }
}

Invoke-GodotStage 'import' @('--import')
foreach ($suite in @('movement', 'practice', 'combat', 'duel', 'feedback', 'ranged')) {
    Invoke-GodotStage $suite @('--script', "res://tests/$($suite)_test.gd", '--fixed-fps', '60', '--quit-after', '1500') "$suite checks: [1-9][0-9]*, failures: 0"
}
Invoke-GodotStage 'startup' @('--quit-after', '15')
if ($TestsOnly) { return }

[IO.Directory]::CreateDirectory($windows) | Out-Null
$exe = Join-Path $windows 'WanBingZhong.exe'
$notices = Join-Path $windows 'GODOT-NOTICES.txt'
$readme = Join-Path $windows 'PLAY.txt'
Invoke-GodotStage 'export' @('--export-release', 'Windows Desktop', $exe)
Invoke-GodotStage 'notices' @('--script', (Join-Path $PSScriptRoot 'engine_notices.gd'), '--', $notices)
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'PLAY.txt') -Destination $readme
$zip = Join-Path $builds 'WanBingZhong-Win64.zip'
Compress-Archive -LiteralPath $exe,$notices,$readme -DestinationPath $zip -Force
Get-Item -LiteralPath $exe,$zip | Select-Object FullName,Length
