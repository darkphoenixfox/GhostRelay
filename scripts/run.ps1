# Runs the game. Extra arguments go to the game, e.g.  scripts\run.ps1 --gr-god
$godot = $env:GODOT_BIN
if (-not $godot) { $godot = 'C:\Users\Phoenixfox\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe' }
$root = Split-Path -Parent $PSScriptRoot
& $godot --path $root -- @args
