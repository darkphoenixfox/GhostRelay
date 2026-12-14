# Builds the Windows version (D-170): builds\windows\GhostRelay.exe + .pck, and a zip of both for testers.
#   scripts\build_pc.ps1
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$godot = if ($env:GODOT) { $env:GODOT } else { "C:\Users\Phoenixfox\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe" }
$out = Join-Path $root "builds\windows"
if (Test-Path $out) { Remove-Item -Recurse -Force $out }
New-Item -ItemType Directory -Force $out | Out-Null
& $godot --headless --path $root --import | Out-Null
& $godot --headless --path $root --export-release "Windows" (Join-Path $out "GhostRelay.exe")
if (-not (Test-Path (Join-Path $out "GhostRelay.exe")) -or -not (Test-Path (Join-Path $out "GhostRelay.pck"))) { throw "the export wrote no game" }
$zip = Join-Path $root "builds\GhostRelay-windows.zip"
if (Test-Path $zip) { Remove-Item -Force $zip }
Compress-Archive -Path (Join-Path $out "*") -DestinationPath $zip
"{0:N0} MB  {1}" -f ((Get-Item $zip).Length / 1MB), $zip
