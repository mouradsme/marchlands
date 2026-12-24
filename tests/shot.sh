#!/bin/sh
# sh tests/shot.sh "out=a n=4 ticks=3000" "out=b ..."  - one window per argument, two at a time
G=/z/Godot/Godot_v4.7.2-stable_win64.exe
i=0
for a in "$@"; do
  ( timeout ${T:-75} $G $F --path . --resolution ${R:-1280x720} res://tests/play.tscn -- $a 2>&1 | grep -aE "ERROR|frame ms|gd:|WARN" | head -${L:-14} | sed "s/^/[${a%% *}] /" ) &
  i=$((i+1)); [ $((i%2)) = 0 ] && wait
done
wait
