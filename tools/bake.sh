#!/bin/sh
# Rebuilds all models in four processes. Optional: a name to bake only matching models.
cd "$(dirname "$0")/.."; G="${GODOT:-/z/Godot/Godot_v4.7.2-stable_win64.exe}"; mkdir -p build
for i in 0 1 2 3; do timeout ${T:-110} "$G" --headless --path . res://tools/bake.tscn -- part=$i of=4 only=$1 > build/bake$i.log 2>&1 & done; wait
grep -ahE "SCRIPT ERROR|Parse|at: .*gd|baked" build/bake?.log | sort | uniq -c | head -30
