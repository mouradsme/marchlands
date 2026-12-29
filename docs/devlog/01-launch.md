# Marchlands is out: the first playable version

Hi everyone! Today I'm releasing the first version of **Marchlands**, a real-time strategy game about building a nation, pushing your borders and fighting through six ages, from Ancient to Modern. It runs on Windows and Android, and it's inspired by classics like Rise of Nations.

## What's in this version

- 2 to 8 nations, against the computer or other players
- Free-for-all, team battles and diplomacy
- Borders that matter, with attrition and supply wagons
- 8 nations, 4 map types and 3 landscapes
- Generals, caravans, rare goods and six wonders
- A retro Color Cycling graphics mode, under Settings > Style

## How it was made

I didn't write the code or draw the art by hand. I built Marchlands with **Claude**, an AI model, working in Claude Code on my own PC. I described the game I wanted: an RTS in the spirit of Rise of Nations, with diplomacy, teams and free-for-all, good-looking, designed for phones first and able to run on weak PCs. Claude designed it, wrote it, tested it and exported the builds. Later I asked for the Color Cycling mode.

**Engine.** Godot 4.7.2 with GDScript and the Compatibility renderer, which is the safe choice for old laptops and phones. All together it's about 7,000 lines of scripts, shaders and tools.

**Rules.** The simulation is separate from the graphics. It runs 10 ticks a second and uses only whole numbers, so two computers given the same orders get exactly the same result. Everything a player does is a small command, such as "move these units there".

**Art.** There is no modelling software in the pipeline. Scripts assemble all 118 3D models from boxes, cylinders, spheres and roofs, coloured per vertex. The icons are rendered from those models. Small shaders animate the soldiers, water and fog of war, and identical models are drawn in one batch to keep it fast.

**Sound and music.** A Python script synthesises the sound effects and the music loop from scratch. The one thing not made for the game is the Rubik font (open licence).

**Computer players.** They give the same commands a human can: gather, research, expand, then attack. Computer-only matches were run over and over to find balance problems.

**Multiplayer.** This is called lockstep. The host puts everyone's commands in order, and every device runs the same simulation, so only commands travel over the network. Devices compare a checksum regularly, and if one drifts, the host sends it a fresh copy of the game. If someone leaves, the computer takes over.

**Color Cycling.** An old 8-bit trick: the picture stays still and only the colours rotate, which makes water flow, borders march and fire flicker. A final shader turns the game world into big pixels with a 256-colour palette.

**Testing.** Automated matches, simulated touch and mouse input, three players on one PC, and lots of screenshots, which Claude looked at to catch visual problems.

## How you could make a similar game

You need a computer, [Godot](https://godotengine.org) (free) and, if you want to work the way I did, Claude Code. For Android builds you also need the Android SDK, a JDK and Godot's export templates.

1. **Describe the game.** Name the genre, the features you care about, the devices it must run on and the look you want. Ask for your own name, art and sound, not a copy of another game.
2. **Ask for a small complete match first.** One map, two players, one resource, one unit, a way to win. Then add one system at a time.
3. **Keep rules and graphics apart** from day one, and if you want multiplayer, make the rules deterministic. It is very hard to add later.
4. **Make assets with code** if you can't draw. Simple shapes and a consistent palette go a long way.
5. **Make it testable.** Ask for computer-versus-computer matches without graphics, automatic screenshots and a frame-rate measurement.
6. **Check the results yourself.** Play it, say what feels wrong, and test on the weakest device you care about.
7. **Commit to Git after each working step**, so you can always go back.

A first prompt could look like this:

> Make a small real-time strategy game in Godot 4 that works with touch and mouse on low-end devices. Start with one complete match against the computer: gather one resource, build a barracks, train soldiers, destroy the enemy base. Keep the rules separate from the graphics, make all art and sound from code, and add a way to run computer-only matches to test it.

## Good to know

This is an early version. It hasn't been tested on a real phone yet, and team matches can run long. To play together, use a room code on the same Wi-Fi. For internet play, the host has to forward UDP port 7790. Ships, aircraft, the two latest ages of history and a campaign aren't in the game yet.

## What's next

I'd like to add ships and aircraft.

## I'd love your feedback

How did your first match go? Were the buttons easy to use on your screen? Tell me in the comments.

Thanks for playing!
