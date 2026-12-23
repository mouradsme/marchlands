#!/bin/sh
# One CPU match per quoted argument, all at once: sh tests/m.sh "n=2 seed=1" "n=4 mode=1"
cd "$(dirname "$0")/.."; G="${GODOT:-/z/Godot/Godot_v4.7.2-stable_win64.exe}"; mkdir -p build; i=0
for a in "$@"; do i=$((i+1)); timeout ${T:-100} "$G" --headless --path . -s tests/match.gd -- $a > build/m$i.log 2>&1 & done; wait
