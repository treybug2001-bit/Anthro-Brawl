# Builds the Windows game and packs it as build\AnthroBrawl-Windows.zip, the file every GitHub release needs.
# Before: raise config/version in project.godot and both versions in export_presets.cfg.
#   powershell -ExecutionPolicy Bypass -File tools\release.ps1 -Godot C:\path\to\Godot_console.exe
param([Parameter(Mandatory)][string]$Godot)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot
$build = Join-Path $root "build"
New-Item -ItemType Directory -Force $build | Out-Null
$files = "AnthroBrawl.exe", "AnthroBrawl.pck", "LICENSES.txt" | ForEach-Object { Join-Path $build $_ }
$zip = Join-Path $build "AnthroBrawl-Windows.zip"
foreach ($old in $files + $zip) { if (Test-Path $old) { Remove-Item $old } }
& $Godot --headless --path $root --import | Out-Null
& $Godot --headless --path $root --export-release "Windows" "build/AnthroBrawl.exe" | Out-Null
& $Godot --headless --path $root --script res://tools/licenses.gd -- (Join-Path $build "LICENSES.txt") | Out-Null
foreach ($file in $files) { if (-not (Test-Path $file)) { throw "Missing: $file. Are Godot's export templates installed?" } }
# A virus scanner may still be holding the new program for some seconds.
for ($try = 1; $true; $try++) {
	try { Compress-Archive -Path $files -DestinationPath $zip -Force; break }
	catch { if ($try -ge 10) { throw }; Start-Sleep -Seconds 3 }
}
Get-Item $zip | Select-Object Name, Length
