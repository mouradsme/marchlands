extends Node
## Runs a match on screen and saves pictures: -- n=4 mode=2 map=0 biome=0 ticks=6000 watch=1 seed=1 dist=24 at=home|war|x,y sel=city|cit|army|lib shots=1 touch=0
func _ready() -> void:
	var a := {"n": "4", "mode": "0", "map": "0", "biome": "0", "ticks": "0", "watch": "1", "seed": "1", "dist": "24", "at": "home", "sel": "", "out": "play", "touch": "0", "wait": "30", "do": "", "reveal": "0", "q": "2", "cyc": "0", "frames": "1", "burn": "0"}
	for q in OS.get_cmdline_user_args():
		var kv := q.split("=", true, 1); a[kv[0]] = kv[1]
	var ps := []; var n := int(a.n)
	for i in n: ps.append({name = Defs.NATIONS[i].name, nation = i, team = i % 2, color = i, cpu = i > 0 or a.watch == "1", diff = 1})
	App.quality = int(a.q); App.cycling = a.cyc == "1"; App.apply(); Engine.max_fps = 0
	App.match_cfg = {seed = int(a.seed), size = Defs.SIZES[n], map = int(a.map), biome = int(a.biome), mode = int(a.mode), pace = 150, players = ps, reveal = a.reveal == "1", me = 0}
	var g: Game = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child.call_deferred(g)
	await get_tree().process_frame
	await get_tree().process_frame
	App.touch = a.touch == "1"
	if a.has("age"): # start everyone late, with all research and plenty of everything
		for N in g.sim.nats:
			for t in N.tech: N.tech[t] = mini(Defs.TECHS[t].max, int(a.age))
			N.res = PackedInt64Array([3000000, 3000000, 3000000, 3000000, 2000000, 500000]); g.sim._refresh(N)
		for b in g.sim.blds: g.sim._rescale(b)
		for x in g.ais: x.next_attack = 2600
	if int(a.ticks): g.fast(int(a.ticks))
	g.dist = float(a.dist)
	if a.at == "war":
		for u in g.sim.units:
			if u.ord == Sim.ATTACK or u.foe > 0: g.look(u.x / 1024.0, u.y / 1024.0); break
	elif a.at.contains(","): var p: PackedStringArray = a.at.split(","); g.look(float(p[0]), float(p[1]))
	match a.sel:
		"city": g.pick_bld(Defs.CITY, false)
		"lib": g.pick_bld(Defs.LIBRARY, false)
		"army": g.pick_army()
		"barracks": g.pick_bld(Defs.BARRACKS)
		"market": g.pick_bld(Defs.MARKET, false)
		"cit":
			for u in g.sim.units:
				if u.o == 0 and u.k == Defs.CIT and u.inb == 0: g.select([u.id]); break
	if a.has("nohud"): g.hud.visible = false
	if a.has("only"): # icon: no fog, no borders
		g.view.set_reveal(true)
	if a.at == "fight":
		var best := 0; var at := Vector2.ZERO
		for u in g.sim.units:
			if u.foe == 0 and u.ord != Sim.ATTACK: continue
			var c := 0
			for q in g.sim.units:
				if absi(q.x - u.x) + absi(q.y - u.y) < 8000 and q.k != Defs.CIT: c += 1
			if c > best: best = c; at = Vector2(u.x, u.y) / 1024.0
		if best: g.look(at.x, at.y)
	if a.burn == "1":
		for b in g.sim.blds: b.hp = b.mhp / 5
	if a.at == "border": # a place where two nations meet
		var s: Sim = g.sim
		for y in range(4, s.tw - 4):
			for x in range(4, s.tw - 4):
				var o := s.terr[y * s.tw + x]; var r := s.terr[y * s.tw + x + 1]
				if o != 255 and r != 255 and o != r: g.look(x * s.w / float(s.tw), y * s.w / float(s.tw))
	match a.do:
		"flip": # both styles in one match, through the settings switch
			for on in [true, false, true, false]: App.cycling = on; App.apply(); App.style_changed.emit(); await get_tree().process_frame
		"menu": g.hud.open_menu()
		"dip": g.hud.open_diplomacy()
		"help": g.hud.open_menu(); Ui.help(g.hud._open("How to play", 860), func(): pass)
		"set": g.hud.open_menu(); Ui.settings(g.hud._open("Settings", 480), func(): pass)
		"farm": g.start_place(Defs.FARM)
		"end": g.hud.end_screen()
		"info": g.hud.card._over(0)
	for q in [["sync", g.view.sync], ["borders", g.view.update_borders], ["hud", g.hud.refresh.bind(true)], ["clip", g._clip], ["save", g.sim.save]]:
		var t := Time.get_ticks_usec(); q[1].call(); prints("frame ms", q[0], (Time.get_ticks_usec() - t) / 1000.0)
	g.worst_ms = 0
	var t0 := Time.get_ticks_usec(); var worst := 0.0
	for i in int(a.wait):
		var t := Time.get_ticks_usec(); await get_tree().process_frame; worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
	print("frame ms avg %.1f worst %.1f  sim worst %.1f  draws %d  prims %d  units %d  blds %d tick %d" % [(Time.get_ticks_usec() - t0) / 1000.0 / int(a.wait), worst, g.worst_ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), g.sim.units.size(), g.sim.blds.size(), g.sim.tick])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % a.out)
	for i in range(1, int(a.frames)): # more pictures, one per drawn frame (use F=--fixed-fps 12)
		await get_tree().process_frame; await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://shots/%s_%02d.png" % [a.out, i])
	get_tree().quit()
