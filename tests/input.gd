extends Node
## Drives a real match with synthetic touches, mouse and keys and checks what they do.
var g: Game
var bad := 0
func ok(c: bool, what: String) -> void:
	print("ok   " if c else "FAIL ", what)
	if not c: bad += 1
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func touch(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = on; Input.parse_input_event(e)
func drag(i: int, a: Vector2, b: Vector2) -> void:
	for k in range(1, 9):
		var e := InputEventScreenDrag.new(); e.index = i; e.position = a.lerp(b, k / 8.0); e.relative = (b - a) / 8.0; Input.parse_input_event(e); await get_tree().process_frame
func tap(p: Vector2) -> void: touch(0, p, true); await wait(.08); touch(0, p, false); await wait(.15)
func mouse(p: Vector2, btn: int, on: bool) -> void:
	var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p; Input.parse_input_event(m)
	var e := InputEventMouseButton.new(); e.button_index = btn; e.position = p; e.global_position = p; e.pressed = on; Input.parse_input_event(e)
func click(p: Vector2, btn := MOUSE_BUTTON_LEFT) -> void: mouse(p, btn, true); await wait(.06); mouse(p, btn, false); await wait(.15)
func key(k: int) -> void:
	for on in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); await get_tree().process_frame
	await wait(.15)
func at(u: Sim.Unit) -> Vector2: return g.cam.unproject_position(Vector3(u.x / 1024.0, .4, u.y / 1024.0))
func gnd(x: float, z: float) -> Vector2: return g.cam.unproject_position(Vector3(x, 0, z))
func mine(k: int) -> Array: return g.sim.units.filter(func(u): return u.o == 0 and u.k == k)
func card(text: String) -> Vector2:
	for i in g.hud.card.items.size():
		var it = g.hud.card.items[i]
		if it != null and it.text.begins_with(text): return g.hud.card.global_position + g.hud.card.rect(i).get_center()
	print("no button ", text, " in ", g.hud.card.items.map(func(q): return q.text if q else "-")); return Vector2(-9, -9)

func _ready() -> void:
	var w := get_window(); print("window ", w.size)
	App.match_cfg = {seed = 4, size = 84, map = 0, mode = 0, pace = 220, me = 0, players = [{name = "Me", nation = 1, team = 0, color = 0, cpu = false}, {name = "Foe", nation = 0, team = 1, color = 1, cpu = true, diff = 0}]}
	g = load("res://scenes/game.tscn").instantiate(); add_child(g)
	await wait(.6)
	App.touch = true
	# --- touch
	var c: Sim.Unit = mine(Defs.SCOUT)[0]
	await tap(at(c)); ok(g.sel == [c.id], "tap selects the scout")
	var h := g.home(); var x0 := c.x
	await tap(gnd(h.x + 5, h.y + 6)); await wait(1.0); ok(c.x != x0, "tap on ground moves it")
	g.select([])
	var f0 := g.focus
	touch(0, Vector2(700, 330), true); await wait(.03); await drag(0, Vector2(700, 330), Vector2(560, 300)); touch(0, Vector2(560, 300), false); await wait(.2)
	ok(g.focus.x > f0.x + 1, "one finger drags the map"); ok(g.sel.is_empty(), "dragging selects nothing")
	g.look(h.x, h.y); await wait(.1)
	var d0 := g.dist
	touch(0, Vector2(500, 300), true); touch(1, Vector2(700, 300), true); await wait(.05)
	drag(0, Vector2(500, 300), Vector2(400, 300)); await drag(1, Vector2(700, 300), Vector2(800, 300)); touch(0, Vector2(400, 300), false); touch(1, Vector2(800, 300), false); await wait(.1)
	ok(g.dist < d0 - 1, "pinch zooms in (%.1f to %.1f)" % [d0, g.dist]); g.dist = 21; g.look(h.x, h.y); await wait(.1)
	touch(0, Vector2(330, 130), true); await wait(.5); await drag(0, Vector2(330, 130), Vector2(1000, 600)); touch(0, Vector2(1000, 600), false); await wait(.2)
	ok(g.sel.size() >= 3, "hold and drag box-selects (%d)" % g.sel.size())
	g.select([mine(Defs.CIT)[1].id]); await wait(.2)
	var nf := g.sim.nats[0].bc[Defs.FARM]
	await tap(card("Farm")); ok(g.place_t == Defs.FARM and g.place_why == "", "build button starts placing on a free spot")
	var pc := g.place_c
	await tap(g.hud.place_ok.global_position + g.hud.place_ok.size / 2); await wait(.4); ok(g.sim.nats[0].bc[Defs.FARM] == nf + 1 or g.sim.blds.any(func(b): return b.o == 0 and b.cx == pc.x and b.cy == pc.y), "the tick places it")
	g.select([]); g.look(h.x, h.y); await wait(.1)
	await tap(gnd(h.x, h.y - .5)); ok(g.sel_b > 0 and g.sim.bd[g.sel_b].t == Defs.CITY, "tap selects the city")
	var q0 := g.sim.nats[0].pop + g.sim.nats[0].qpop
	await tap(card("Citizen")); await wait(.3); ok(g.sim.nats[0].pop + g.sim.nats[0].qpop > q0, "tap trains a citizen")
	await tap(g.hud.mini_map.global_position + (Vector2(150, 150) if h.x + h.y < 84 else Vector2(40, 40))); ok(g.focus.distance_to(h) > 5, "tap on the minimap moves the view")
	await tap(g.hud.quick.global_position + g.hud.quick.rect(3).get_center()); ok(g.sel_b > 0 and g.sim.bd[g.sel_b].t == Defs.LIBRARY, "quick button opens the Library")
	await tap(card("Civics")); await wait(.4); ok(g.sim.nats[0].busy.has("civ"), "tap researches Civics")
	await tap(Vector2(g.hud.top.size.x - g.hud.insets.y - 28, 24)); ok(g.hud.modal != null and g.paused, "menu opens and pauses")
	g.hud.close_top(); ok(not g.paused, "closing the menu goes on")
	# --- mouse and keys
	g.select([]); g.look(h.x, h.y); await wait(.2)
	c = mine(Defs.SCOUT)[0]; g.look(c.x / 1024.0, c.y / 1024.0); await wait(.1)
	await click(at(c)); ok(g.sel == [c.id] and not App.touch, "left click selects")
	x0 = c.x; var y0 := c.y
	await click(at(c) + Vector2(-120, 60), MOUSE_BUTTON_RIGHT); await wait(.8); ok(c.x != x0 or c.y != y0, "right click moves")
	await key(KEY_H); ok(g.sel_b > 0 and g.sim.bd[g.sel_b].t == Defs.CITY, "H selects the capital")
	q0 = g.sim.nats[0].pop + g.sim.nats[0].qpop
	await key(KEY_Q); await wait(.3); ok(g.sim.nats[0].pop + g.sim.nats[0].qpop > q0, "Q trains a citizen")
	d0 = g.dist; await click(Vector2(640, 300), MOUSE_BUTTON_WHEEL_UP); ok(g.dist < d0, "wheel zooms"); g.dist = 21
	g.look(h.x, h.y); await wait(.1); mouse(Vector2(330, 130), MOUSE_BUTTON_LEFT, true); await wait(.05)
	for k in 6: var m := InputEventMouseMotion.new(); m.position = Vector2(330 + k * 120, 130 + k * 85); m.button_mask = 1; Input.parse_input_event(m); await get_tree().process_frame
	mouse(Vector2(1000, 560), MOUSE_BUTTON_LEFT, false); await wait(.2); ok(g.sel.size() >= 2, "mouse box selects (%d)" % g.sel.size())
	await key(KEY_ESCAPE); ok(g.sel.is_empty(), "Escape clears the selection")
	# --- save and load
	g.save_match(); var dg := g.sim.digest(); var tk := g.sim.tick; g.paused = true; g.queue_free(); await wait(.2)
	App.resume = true; g = load("res://scenes/game.tscn").instantiate(); g.paused = true; add_child(g); await wait(.2)
	ok(g.sim.tick == tk and g.sim.digest() == dg, "saved match loads exactly")
	Game.clear_save()
	print("RESULT %d failed" % bad); get_tree().quit()
