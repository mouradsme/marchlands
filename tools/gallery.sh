#!/bin/sh
# Pictures of the models: sh tools/gallery.sh units blds big misc
cd "$(dirname "$0")/.."; G="${GODOT:-/z/Godot/Godot_v4.7.2-stable_win64.exe}"
for s in "$@"; do timeout 60 "$G" --path . res://tools/gallery.tscn -- set=$s > build/gal_$s.log 2>&1 & done; wait
grep -ahE "SCRIPT ERROR|ERROR|at: .*gd|shader" build/gal_*.log | sort | uniq -c | head -20
