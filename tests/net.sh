#!/bin/sh
# Host plus two players on this PC (one drops out, one is pushed out of sync on purpose and must recover)
cd "$(dirname "$0")/.."; G="${GODOT:-/z/Godot/Godot_v4.7.2-stable_win64.exe}"
r() { timeout 65 "$G" --headless --path . res://tests/net.tscn -- "$@" 2>&1 | grep -avE "^$|Godot Engine|WARN|leak|icon.png|load_image|cleanup|at: " ; }
r role=host name=H peers=2 ticks=400 > build/n0.log & r role=find name=B ticks=400 skew=120 bad=1 > build/n1.log & r role=join name=C drop=230 > build/n2.log & wait
