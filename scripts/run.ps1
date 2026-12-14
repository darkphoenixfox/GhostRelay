# Runs the game. Extra arguments go to the game, e.g.  scripts\run.ps1 --gr-god
$godot = $env:GODOT_BIN
if (-not $godot) { $godot = 'C:\Users\Phoenixfox\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe' }
$root = Split-Path -Parent $PSScriptRoot
# Edited room PSDs become painted backgrounds (D-032); those need their
# import settings, then importing (D-031).
python "$root\scripts\tools\room_psd.py" paint
python "$root\scripts\tools\room_env.py"   # each room's environment map, when its paintings changed (D-160)
& $godot --headless --path $root --script res://tools/paint_imports.gd
& $godot --headless --path $root --import | Out-Null
& $godot --path $root -- @args
