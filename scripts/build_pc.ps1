# Build the Windows executable, pack and checklist. Preserve earlier builds with timestamped paths.
#   scripts\build_pc.ps1
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$godot = if ($env:GODOT) { $env:GODOT } else { "C:\Users\Phoenixfox\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe" }
$out = Join-Path $root "builds\windows"
if (Test-Path $out) {
    $out = Join-Path $root ("builds\windows-{0}" -f (Get-Date -Format "yyyyMMdd-HHmmss"))
    if (Test-Path $out) { throw "Already exists $out" }
}
New-Item -ItemType Directory -Force $out | Out-Null
& $godot --headless --path $root --import | Out-Null
if ($LASTEXITCODE) { throw "Import failed" }
& $godot --headless --path $root --export-release "Windows" (Join-Path $out "GhostRelay.exe")
if ($LASTEXITCODE -or -not (Test-Path (Join-Path $out "GhostRelay.exe")) -or -not (Test-Path (Join-Path $out "GhostRelay.pck"))) { throw "the export wrote no game" }
$zip = Join-Path $root ("builds\GhostRelay-windows-{0}.zip" -f (Get-Date -Format "yyyyMMdd-HHmmss"))
if (Test-Path $zip) { throw "Already exists $zip" }
Copy-Item -LiteralPath (Join-Path $root "docs\ACT1_TESTER.txt") -Destination $out
Compress-Archive -Path (Join-Path $out "*") -DestinationPath $zip
"{0:N0} MB  {1}" -f ((Get-Item $zip).Length / 1MB), $zip
