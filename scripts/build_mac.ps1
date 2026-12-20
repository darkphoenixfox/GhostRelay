# Local Intel Mac tester archive. Godot preserves bundle file permissions in its zip.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$godot = if ($env:GODOT_BIN) { $env:GODOT_BIN } elseif ($env:GODOT) { $env:GODOT } else { 'C:\Users\Phoenixfox\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe' }
$out = Join-Path $root 'builds'
New-Item -ItemType Directory -Force $out | Out-Null
$zip = Join-Path $out ("GhostRelay-macOS-Intel-{0}.zip" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
if (Test-Path -LiteralPath $zip) { throw "Already exists $zip" }
$version = (& $godot --version).Trim().Split('.')[0..3] -join '.'
$template = Join-Path $env:APPDATA "Godot/export_templates/$version/macos.zip"
python (Join-Path $PSScriptRoot 'tools/intel_template.py') $template (Join-Path $out 'mac-intel-template.zip')
if ($LASTEXITCODE) { throw 'Intel template extraction failed' }
& $godot --headless --path $root --import | Out-Null
if ($LASTEXITCODE) { throw 'Import failed' }
& $godot --headless --path $root --export-release "macOS Intel" $zip
if ($LASTEXITCODE -or !(Test-Path -LiteralPath $zip)) { throw 'Mac export failed' }
Add-Type -AssemblyName System.IO.Compression.FileSystem
$bundle = [IO.Compression.ZipFile]::OpenRead($zip)
try {
    $bin = @($bundle.Entries | Where-Object FullName -Match '\.app/Contents/MacOS/[^/]+$')
    $pack = @($bundle.Entries | Where-Object FullName -Match '\.app/Contents/Resources/[^/]+\.pck$')
    if ($bin.Count -ne 1 -or $pack.Count -ne 1 -or $pack[0].Length -lt 1MB) { throw 'Missing app executable or game pack' }
    $reader = [IO.BinaryReader]::new($bin[0].Open())
    try {
        if ($reader.ReadUInt32() -ne 4277009103 -or $reader.ReadUInt32() -ne 16777223) { throw 'Expected an Intel x86_64 Mach-O executable' }
    } finally { $reader.Dispose() }
} finally { $bundle.Dispose() }
# Add the checklist beside the app without modifying the signed bundle.
python -c "import sys, zipfile; z=zipfile.ZipFile(sys.argv[1],'a'); z.write(sys.argv[2],'ACT1_TESTER.txt'); z.close()" $zip (Join-Path $root 'docs/ACT1_TESTER.txt')
if ($LASTEXITCODE) { throw 'Adding the feedback checklist failed' }
Get-FileHash -LiteralPath $zip | Format-List Path,Hash
