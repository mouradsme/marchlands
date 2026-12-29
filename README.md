# Marchlands (working title)

A mobile-first real-time strategy game for Godot 4.7: cities, national borders, six ages and diplomacy, for 2 to 8 nations against people or the computer. Runs on Android and on low-end PCs.

## Play
Press F5 in Godot, or use `build/windows/Marchlands.exe` or `build/android/marchlands.apk`. "How to play" in the menu covers rules and controls.

## Multiplayer
One player hosts, the others pick the match from the list or type the room code. Same network works directly. Over the internet the host opens UDP port 7790. All players need the same version. A player who leaves is replaced by the computer.

## Structure
- `scripts/sim.gd` rules, integer-only and deterministic, 10 ticks a second. Everything a player does is a command array.
- `scripts/defs.gd` all units, buildings, technologies, nations and costs. `scripts/ai.gd` computer players. `scripts/mapgen.gd` maps.
- `scripts/game.gd` clock, camera and input. `scripts/view.gd` drawing. `scripts/hud.gd` interface. `scripts/net.gd` lockstep multiplayer.
- `tools/` builds every model, icon and sound from code: `sh tools/bake.sh [name]`, `tools/icons.tscn`, `python tools/make_audio.py`.

## Color cycling style
Settings > Style. `scripts/cycle.gd` holds the rotating color tables (water, shore, fire, selection, borders); the shaders paint fixed color numbers when `cyc` is 1. `shaders/palette.gdshader` then reduces the picture to about 360 rows and 256 colors. After changing colors, rebuild the palette with `python tools/make_palette.py shots/a.png shots/b.png ...` from normal-style pictures.

## Checks
- `sh tests/m.sh "n=2 seed=3" "n=4 mode=1 verify=1"` computer against computer; logs in `build/m1.log` and so on. `verify=1` also tests saving.
- `sh tests/net.sh` three players on one PC, with a forced desync and a dropout.
- Run `res://tests/input.tscn` for touch, mouse, keyboard and saving.
- `sh tests/shot.sh "out=a n=4 ticks=5000"` saves `shots/a.png`.

## Export
`Godot --headless --path . --export-release "Windows Desktop" build/windows/Marchlands.exe` and `--export-debug "Android" build/android/marchlands.apk`. The APK is signed with the debug key: fine for testing, not for a store.

Raise `VERSION` in `defs.gd` whenever rules change, so old saves and different versions do not mix.

The font is Rubik (SIL Open Font License, `assets/fonts/OFL-Rubik.txt`). All models, icons, sounds and music are original.

## Store cover
`Godot --path . res://tools/cover.tscn -- "title=Marchlands" out=docs/store/cover.png` renders the 630x500 cover for itch.io. For a new name, change `title`.
