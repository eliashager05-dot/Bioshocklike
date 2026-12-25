# Project tasks: powershell -ExecutionPolicy Bypass -File tools\dev.ps1 play|city|crown|edit|test|balance|profile|soak|capture|level|menu|models|faces|pack|export
param([string]$Task = "play")
$root = Split-Path $PSScriptRoot -Parent
$godot = & "$PSScriptRoot\find_godot.ps1"
Set-Location $root
if (-not (Test-Path ".godot\imported")) { & $godot --headless --path . --import | Out-Null }
switch ($Task) {
    "play"    { & $godot --path . }
    "city"    { & $godot --path . -- --level=city }
    "crown"   { & $godot --path . -- --level=crown }
    "edit"    { & $godot --path . --editor }
    "test"    { & $godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn }
    "balance" { & $godot --headless --path . --fixed-fps 60 res://tests/balance.tscn }
    "profile" { & $godot --path . --resolution 1920x1080 --disable-vsync res://tests/profile.tscn }
    "soak"    { & $godot --headless --path . --fixed-fps 60 res://tests/soak.tscn }
    "capture" { & $godot --path . --resolution 1920x1080 --disable-vsync res://tests/capture.tscn; & $godot --path . --resolution 1920x1080 --disable-vsync res://tests/capture_combat.tscn; & $godot --path . --resolution 1920x1080 --disable-vsync res://tests/capture_ascent.tscn; & $godot --path . --resolution 1920x1080 --disable-vsync res://tests/capture_city.tscn; & $godot --path . --resolution 1920x1080 --disable-vsync res://tests/capture_night.tscn }
    "level"   { foreach ($s in "skyline", "station", "ascent", "city", "crown") { & $godot --headless --path . "res://tools/build_$s.tscn" } }
    "menu"    { & $godot --headless --path . res://tools/generate_font.tscn; & $godot --path . res://tools/build_menu_room.tscn; & $godot --headless --path . --import }
    "models"  {
        $blender = if ($env:BLENDER) { $env:BLENDER } else { "blender" }
        foreach ($s in "viewmodels", "collector", "citizen", "cabin", "statue") { & $blender -b --factory-startup -P "tools/blender/$s.py" -- assets/models }
        & $blender -b --factory-startup -P tools/blender/collector.py -- assets/models --weigher
        & $blender -b --factory-startup -P tools/blender/strangers.py -- assets/models
        & $blender -b --factory-startup -P tools/blender/strangers.py -- assets/models --heavy
        foreach ($k in "lady", "woman_sit", "man", "worker", "boy") { & $blender -b --factory-startup -P tools/blender/citizen.py -- assets/models --kind $k }
        & $godot --headless --path . --import
    }
    "faces"   {  # Needs MPFB and the MakeHuman system assets in Blender.
        $blender = if ($env:BLENDER) { $env:BLENDER } else { "blender" }
        & $blender -b -P tools/blender/face.py -- assets/models/faces
        & $godot --headless --path . --import
        & $godot --headless --path . -s tools/build_faces.gd
    }
    "pack"    { & $godot --headless --path . --export-pack "Windows Desktop" build/aetherfall.pck }
    "export"  { & $godot --headless --path . --export-release "Windows Desktop" build/Aetherfall.exe }
    default   { Write-Error "Unknown task: $Task"; exit 2 }
}
exit $LASTEXITCODE
