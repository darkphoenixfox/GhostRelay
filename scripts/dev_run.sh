#!/usr/bin/env sh
# Claude's test runs: the window never takes focus and opens on the monitor
# that isn't the main one (or off the desktop with GR_DEV_HIDDEN=1).
#   scripts/dev_run.sh --press=start --screenshot=<dir> --screenshot-delay=120
# Silent by default (dummy audio driver); GR_DEV_SOUND=1 keeps the sound.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT_BIN:-/c/Users/Phoenixfox/Dev/Godot/Godot_v4.7.2-stable_win64_console.exe}"
OVERRIDE="$ROOT/override.cfg"
START="-32000, -32000"
if [ "${GR_DEV_HIDDEN:-0}" != "1" ] && command -v powershell.exe >/dev/null 2>&1; then
	OTHER="$(powershell.exe -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; \$s = [System.Windows.Forms.Screen]::AllScreens | Where-Object { -not \$_.Primary } | Select-Object -First 1; if (\$s) { '{0}, {1}' -f (\$s.WorkingArea.X + 20), (\$s.WorkingArea.Y + 40) }" 2>/dev/null | tr -d '\r')"
	[ -n "$OTHER" ] && START="$OTHER"
fi
printf '; written by scripts/dev_run.sh for one test run
[display]

window/size/no_focus=true
window/size/initial_position_type=0
window/size/initial_position=Vector2i(%s)
' "$START" > "$OVERRIDE"
trap 'rm -f "$OVERRIDE"' EXIT
python "$ROOT/scripts/tools/room_psd.py" paint || true
"$GODOT" --headless --path "$ROOT" --script res://tools/paint_imports.gd >/dev/null 2>&1 || true
"$GODOT" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
AUDIO="--audio-driver Dummy"
[ "${GR_DEV_SOUND:-0}" = "1" ] && AUDIO=""
OFF="--dev-offscreen --dev-screen=other"
[ "${GR_DEV_HIDDEN:-0}" = "1" ] && OFF="--dev-offscreen"
"$GODOT" --path "$ROOT" $AUDIO -- $OFF "$@"
