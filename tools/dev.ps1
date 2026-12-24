# Project tasks: powershell -ExecutionPolicy Bypass -File tools\dev.ps1 play|city|crown|edit|test|balance|profile|soak|capture|level|models|pack|export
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
    "models"  {
        $blender = if ($env:BLENDER) { $env:BLENDER } else { "blender" }
        foreach ($s in "viewmodels", "collector", "citizen", "cabin", "statue") { & $blender -b --factory-startup -P "tools/blender/$s.py" -- assets/models }
        & $blender -b --factory-startup -P tools/blender/collector.py -- assets/models --weigher
        & $blender -b --factory-startup -P tools/blender/strangers.py -- assets/models
        & $blender -b --factory-startup -P tools/blender/strangers.py -- assets/models --heavy
        & $blender -b --factory-startup -P tools/blender/citizen.py -- assets/models --man
        & $godot --headless --path . --import
    }
    "pack"    { & $godot --headless --path . --export-pack "Windows Desktop" build/vesperine.pck }
    "export"  { & $godot --headless --path . --export-release "Windows Desktop" build/Vesperine.exe }
    default   { Write-Error "Unknown task: $Task"; exit 2 }
}
exit $LASTEXITCODE
