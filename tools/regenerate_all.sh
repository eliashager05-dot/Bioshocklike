#!/usr/bin/env bash
# Rebuilds every generated asset. Usage: GODOT=/path/to/godot_console tools/regenerate_all.sh
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$(ls -d "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine*/Godot*/*_console.exe | head -1)}"
timeout 240 "$GODOT" --headless --path . res://tools/generate_textures.tscn
"$GODOT" --headless --path . --import
# 3D import defaults: VRAM compression, mipmaps, normal-map encoding.
for f in assets/textures/*.png.import; do
  sed -i 's/^compress\/mode=.*/compress\/mode=2/; s/^mipmaps\/generate=.*/mipmaps\/generate=true/; s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' "$f"
  case "$f" in *_normal.png.import) sed -i 's/^compress\/normal_map=.*/compress\/normal_map=1/' "$f";; esac
done
"$GODOT" --headless --path . --import
timeout 240 "$GODOT" --headless --path . res://tools/generate_audio.tscn
timeout 240 "$GODOT" --headless --path . res://tools/build_station.tscn
