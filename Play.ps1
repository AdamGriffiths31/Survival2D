param([string]$Godot = $env:GODOT_EXE)

$ErrorActionPreference = 'Stop'
if (-not $Godot) {
    $Godot = (Get-Command godot.exe -ErrorAction SilentlyContinue).Source
}
if (-not $Godot) {
    $Godot = Join-Path $HOME 'Downloads\Godot_v4.4-stable_win64.exe'
}
if (-not (Test-Path -LiteralPath $Godot -PathType Leaf)) {
    throw 'Godot 4 not found. Run .\Play.ps1 -Godot "C:\path\to\Godot.exe"'
}

$Godot = (Resolve-Path -LiteralPath $Godot).Path
New-Item -ItemType Directory -Force -Path "$PSScriptRoot\tmp\logs" | Out-Null
if (-not (Test-Path "$PSScriptRoot\.godot\global_script_class_cache.cfg")) {
    $import = Start-Process $Godot -WorkingDirectory $PSScriptRoot -ArgumentList '--headless --import --log-file tmp/logs/import.log' -WindowStyle Hidden -Wait -PassThru
    if ($import.ExitCode) { throw 'Godot project import failed.' }
}
Start-Process $Godot -WorkingDirectory $PSScriptRoot -ArgumentList '--path . --log-file tmp/logs/game.log'
