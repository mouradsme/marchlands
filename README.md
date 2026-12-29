<p align="center">
  <img src="docs/store/banner.png" alt="Marchlands: a blue castle between an army of knights and an army of tanks" width="100%">
</p>

<p align="center"><b>Raise cities. Push your borders. Rule the age.</b></p>

<p align="center">
  <img alt="Godot: 4.7" src="https://img.shields.io/badge/Godot-4.7-478cbf?style=for-the-badge&logo=godotengine&logoColor=white">
  <img alt="Runs on: Windows and Android" src="https://img.shields.io/badge/Runs on-Windows%20and%20Android-2ea44f?style=for-the-badge">
  <img alt="Players: 2 to 8" src="https://img.shields.io/badge/Players-2%20to%208-d9a441?style=for-the-badge">
</p>

Marchlands (working title) is a mobile-first real-time strategy game about building a nation. Found cities, claim land with borders that matter, research your way from the Ancient Age to the Modern Age, and settle things with your neighbours by treaty or by tank. It runs on Android and on low-end PCs.

![A blue city and its farms along a red and blue border](docs/store/screenshot_1_borders.png)

## Highlights
- 🏰 **Six ages**, from spears and horsemen to rifles and tanks
- 🗺️ **Living borders**: your land grows with your cities, and enemy armies wear down inside it
- 🤝 **Free-for-all, tag teams or diplomacy**, for 2 to 8 nations, people or computer
- 🌍 **8 nations, 4 map types, 3 landscapes**: meadow, desert and snow
- 🏛️ **Generals, caravans, rare goods and six wonders**
- 📱 **Touch first**, and just as playable with mouse and keyboard

## Screenshots
<table>
  <tr>
    <td width="50%"><img src="docs/store/screenshot_2_snow_battle.png" alt="A battle in the snow"><br><sub>A battle in the snow</sub></td>
    <td width="50%"><img src="docs/store/screenshot_3_desert_city.png" alt="A desert city in the Medieval Age"><br><sub>A desert city in the Medieval Age</sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/store/screenshot_4_border_clash.png" alt="Armies meet at the border"><br><sub>Armies meet at the border</sub></td>
    <td width="50%"><img src="docs/store/screenshot_5_captured_capital.png" alt="A captured capital"><br><sub>A captured capital</sub></td>
  </tr>
</table>

## The nations
| Nation | What it does best |
|---|---|
| **Numidia** | Cavalry is 12% faster and trains 25% quicker. Starts with two Horsemen. |
| **Rome** | Infantry costs 12% less. Borders reach further. |
| **Egypt** | Farms give 15% more. Wonders cost 20% less. |
| **Greece** | Research costs 12% less. Knowledge +20%. |
| **China** | Citizens train 40% quicker. Buildings go up 20% faster. |
| **Mongolia** | Cavalry costs 15% less. Suffers half attrition. |
| **Persia** | One extra caravan. Income limits +25. |
| **Mali** | Wealth +20%. Ranged infantry costs 10% less. |

## Color cycling style
<img src="docs/images/color_cycling.webp" alt="Water, fire and borders animated by rotating colors" width="480" align="right">

An old 8-bit trick, under Settings > Style: the picture stays still and only the colors rotate, so water flows, borders march and fire flickers.

`scripts/cycle.gd` holds the rotating color tables (water, shore, fire, selection, borders); the shaders paint fixed color numbers when `cyc` is 1. `shaders/palette.gdshader` then reduces the picture to about 360 rows and 256 colors. After changing colors, rebuild the palette with `python tools/make_palette.py shots/a.png shots/b.png ...` from normal-style pictures.

<br clear="both">

## Play
Open the project in Godot 4.7 and press F5, or export it for Windows or Android (see Export below). "How to play" in the menu covers rules and controls.

## Multiplayer
One player hosts, the others pick the match from the list or type the room code. Same network works directly. Over the internet the host opens UDP port 7790. All players need the same version. A player who leaves is replaced by the computer.

# For developers

## Structure
- `scripts/sim.gd` rules, integer-only and deterministic, 10 ticks a second. Everything a player does is a command array.
- `scripts/defs.gd` all units, buildings, technologies, nations and costs. `scripts/ai.gd` computer players. `scripts/mapgen.gd` maps.
- `scripts/game.gd` clock, camera and input. `scripts/view.gd` drawing. `scripts/hud.gd` interface. `scripts/net.gd` lockstep multiplayer.
- `tools/` builds every model, icon and sound from code: `sh tools/bake.sh [name]`, `tools/icons.tscn`, `python tools/make_audio.py`.

## Checks
- `sh tests/m.sh "n=2 seed=3" "n=4 mode=1 verify=1"` computer against computer; logs in `build/m1.log` and so on. `verify=1` also tests saving.
- `sh tests/net.sh` three players on one PC, with a forced desync and a dropout.
- Run `res://tests/input.tscn` for touch, mouse, keyboard and saving.
- `sh tests/shot.sh "out=a n=4 ticks=5000"` saves `shots/a.png`.

## Export
`Godot --headless --path . --export-release "Windows Desktop" build/windows/Marchlands.exe` and `--export-debug "Android" build/android/marchlands.apk`. The APK is signed with the debug key: fine for testing, not for a store.

Raise `VERSION` in `defs.gd` whenever rules change, so old saves and different versions do not mix.

The font is Rubik (SIL Open Font License, `assets/fonts/OFL-Rubik.txt`). All models, icons, sounds and music are original.

## Store cover and banner
`Godot --path . res://tools/cover.tscn -- "title=Marchlands" out=docs/store/cover.png` renders the 630x500 cover for itch.io. For a new name, change `title`. Add `size=1280x480 out=docs/store/banner.png` for the wide banner at the top of this page.
