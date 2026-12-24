[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Room,
    [Parameter(Mandatory)][string]$Spawn,
    [Parameter(Mandatory)][string]$Tag,
    [string]$Baseline,
    [ValidateSet('0','1')][string]$Power,
    [string]$Godot = $env:GODOT_BIN
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path scripts/tools/room_review.gd)) { throw 'Run from the GhostRelay root.' }
if (-not $Godot) { $Godot = 'C:/Users/Phoenixfox/Dev/Godot/Godot_v4.7.2-stable_win64_console.exe' }
foreach ($key in @($Room,$Spawn,$Tag,$Baseline)) {
    if ($key -and $key -notmatch '^[a-zA-Z_][a-zA-Z0-9_-]*$') { throw "Invalid key $key" }
}
$out = "temp/room-art/$Room-$Tag"
if (Test-Path -LiteralPath $out) { throw "Choose a fresh tag to preserve $out" }
$roomData = Get-Content -Raw -LiteralPath "assets/rooms/$Room/room.json" | ConvertFrom-Json
if ($Spawn -notin $roomData.spawns.PSObject.Properties.Name) { throw "Unknown spawn $Spawn in $Room" }
$flags = @('--gr-play','--gr-gun','--gr-ammo=30','--gr-armor','--gr-give=shotgun,data_core,blodex,blodex',
    "--gr-room=$Room","--gr-spawn=$Spawn","--review=$Tag")
if ($Baseline) { $flags += "--baseline=$Baseline" }
if ($Power) { $flags += "--power=$Power" }
& $Godot --path . --position 4000,4000 --resolution 960x540 --fixed-fps 60 --quit-after 1500 --script res://scripts/tools/room_review.gd -- @flags
if ($LASTEXITCODE -ne 0 -or -not (Test-Path "$out/review.json")) { throw 'Incomplete Godot capture. Inspect the console log.' }
$rows = Get-Content -Raw "$out/review.json" | ConvertFrom-Json
$rows = @($rows)
if ($rows.Count -ne $roomData.cameras.Count) { throw 'Camera count mismatch' }
$rows | Format-Table camera,samples,hidden,cropped,matched,file
Write-Output (Resolve-Path $out).Path

