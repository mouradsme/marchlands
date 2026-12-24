class_name Game extends Node3D
## One match on screen: runs the simulation clock, the camera, picking and orders.

const D := preload("res://scripts/defs.gd")
const FP := 1024.0
const PITCH := deg_to_rad(52.0)
const PHASES := 6

var sim: Sim
var retro: ColorRect
var view: View
var hud: Hud
var cam: Camera3D
var me := 0
var ais: Array = []
var pending := []                 # commands for the next tick
var phase := 0
var acc := 0.0
var speed := 1.0
var paused := false
var focus := Vector2(20, 20)
var dist := 21.0
var vel := Vector2.ZERO
var sel: Array[int] = []          # selected unit ids, or one building id
var sel_b := 0
var sel_enemy := 0
var groups := {}
var armed := ""                   # "", "amove", "garrison", "rally"
var place_t := -1
var place_c := Vector2i.ZERO
var place_why := ""
var place_drag := false
# pointers
var touches := {}                 # index -> {pos, start, t, moved}
var pinch := 0.0
var box_on := false
var box_a := Vector2.ZERO
var box_b := Vector2.ZERO
var mouse_down := false
var mid_down := false
var last_tap := 0
var last_tap_id := 0
var last_group := [-1, 0]
var turns := {}                   # client: tick -> commands
var ended := false
var save_t := 60.0
var smoke_t := 0.0
var hover_t := 0.0
var spectate := false
var worst_ms := 0.0
var wait_net := 0.0

func _ready() -> void:
	if App.resume: _load_match()
	if sim == null:
		sim = Sim.new(); sim.setup(App.match_cfg); me = App.match_cfg.get("me", 0)
	App.resume = false
	spectate = sim.nats[me].cpu
	if not Net.active or Net.is_host:
		for N in sim.nats:
			if N.cpu: ais.append(AI.new(sim, N.id, sim.cfg.seed + sim.tick))
	cam = Camera3D.new(); cam.fov = 40; cam.near = 1.0; cam.far = 140.0; add_child(cam)
	view = View.new(); add_child(view); view.setup(sim, me)
	var low := CanvasLayer.new(); low.layer = 0; add_child(low) # palette step, under the interface
	retro = ColorRect.new(); retro.mouse_filter = Control.MOUSE_FILTER_IGNORE; retro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rm := ShaderMaterial.new(); rm.shader = load("res://shaders/palette.gdshader"); rm.set_shader_parameter("lut", load("res://assets/ui/palette_lut.png")); retro.material = rm; low.add_child(retro)
	App.style_changed.connect(_style); get_window().size_changed.connect(_style); _style()
	var layer := CanvasLayer.new(); add_child(layer)
	hud = Hud.new(); hud.g = self; layer.add_child(hud)
	focus = home(); _cam()
	if Net.active:
		Net.turn.connect(func(t, c): turns[t] = c)
		Net.got_state.connect(_on_state)
		Net.ended.connect(func(why): hud.net_lost(why))
		Net.game_ready(self)
	Sfx.set_music(true)

func _load_match() -> void:
	var f := FileAccess.open(App.MATCH_SAVE, FileAccess.READ)
	if f == null: return
	var m := f.get_32(); var v := f.get_32()
	if v != D.VERSION: return
	sim = Sim.restore(f.get_buffer(f.get_length() - 8)); me = m

func save_match() -> void:
	settle()
	if Net.active or sim.over or spectate or not sim.nats[me].alive: return
	var f := FileAccess.open(App.MATCH_SAVE, FileAccess.WRITE)
	if f: f.store_32(me); f.store_32(D.VERSION); f.store_buffer(sim.save())

static func clear_save() -> void:
	if FileAccess.file_exists(App.MATCH_SAVE): DirAccess.remove_absolute(App.MATCH_SAVE)

func home() -> Vector2:
	for b in sim.blds:
		if b.o == me and b.t == D.CITY: return Vector2(b.mx(), b.my()) / FP
	return Vector2(sim.w, sim.w) * .5

# ---------------------------------------------------------------- clock
func cmd(a: Array) -> void:
	if spectate or sim.over: return
	var c := [me] + a
	if Net.active and not Net.is_host: Net.send_cmd(c)
	else: pending.append(c)

func _process(delta: float) -> void:
	delta = minf(delta, 0.25)
	var t0 := Time.get_ticks_usec()
	_run(delta)
	worst_ms = maxf(worst_ms, (Time.get_ticks_usec() - t0) / 1000.0)
	view.frac = clampf(acc / 0.1, 0.0, 1.0)
	_move_cam(delta)
	smoke_t -= delta
	if smoke_t <= 0: smoke_t = .22; view.smoke()
	hover_t -= delta
	if hover_t <= 0: hover_t = .1; _hover()
	_long_press()
	save_t -= delta

## Finish the tick in progress, so the state can be saved
func settle() -> void:
	while phase != 0:
		if phase < PHASES - 1: sim.slice(phase - 1); phase += 1
		else: acc = 0.0; sim.finish(); phase = 0; _after()

signal ticked
func _run(delta: float) -> void:
	if ended and Net.active: return
	if paused and not Net.active: return
	if Net.active and Net.is_host and not Net.go: return
	var sp := speed
	if Net.active and not Net.is_host:
		sp = 1.0
		var ahead := turns.size()
		if ahead > 2: sp = 1.0 + ahead * .25
	acc += delta * sp
	var guard := 0
	while guard < 60:
		guard += 1
		if phase == 0:
			var c := []
			if Net.active and not Net.is_host:
				if not turns.has(sim.tick):
					acc = minf(acc, 0.0999); wait_net += delta; return
				c = turns[sim.tick]; turns.erase(sim.tick); wait_net = 0.0
			else:
				c = pending; pending = []
				if Net.active: Net.send_turn(sim.tick, c)
			sim.begin(c); phase = 1
		elif phase < PHASES - 1:
			if acc < phase * 0.1 / PHASES: return
			sim.slice(phase - 1)
			for i in ais.size():
				if i % 4 == phase - 1: pending.append_array(ais[i].tick())
			phase += 1
		else:
			if acc < 0.1: return
			acc -= 0.1
			sim.finish(); phase = 0
			_after()

func _after() -> void:
	var ev := sim.events
	sim.events = []
	_prune()
	_clip(); view.sync()
	for e in ev:
		view.on_event(e); hud.on_event(e)
		match e[0]:
			"tribute":
				for a in ais:
					if a.o == e[2]: a.gift(e[1], e[4])
			"cpu":
				if (not Net.active or Net.is_host) and ais.all(func(a): return a.o != e[1]): ais.append(AI.new(sim, e[1], sim.tick))
			"over": ended = true; clear_save()
	if Net.active and sim.tick % 50 == 0: Net.send_digest(sim.tick, sim.digest())
	hud.tick()
	if save_t <= 0: save_t = 60; save_match()
	ticked.emit()

func _on_state(bytes: PackedByteArray) -> void:
	var s := Sim.restore(bytes)
	if s == null: return
	sim = s; phase = 0; acc = 0; view.sim = s
	for t in turns.keys():
		if t < s.tick: turns.erase(t)
	view.update_borders(); view.sync(); _prune()

## Tests: run many ticks at once
func fast(n: int) -> void:
	for i in n:
		var c := pending; pending = []
		for a in ais: c.append_array(a.tick())
		sim.step(c)
		for e in sim.events:
			if e[0] == "placed" or e[0] == "terr" or e[0] == "fall": view.on_event(e)
		sim.events.clear()
	_prune(); view.update_borders(); _clip(); view.sync()

# ---------------------------------------------------------------- selection
func _prune() -> void:
	var keep: Array[int] = []
	for id in sel:
		if sim.ud.has(id): keep.append(id)
	var changed := keep.size() != sel.size()
	sel = keep
	if sel_b and (not sim.bd.has(sel_b) or (sim.bd[sel_b].o != me)): sel_b = 0; changed = true
	if sel_enemy and not sim.bd.has(sel_enemy) and not sim.ud.has(sel_enemy): sel_enemy = 0; changed = true
	if changed: _sel_changed()

func select(ids: Array, b := 0, enemy := 0, quiet := false) -> void:
	sel.assign(ids); sel_b = b; sel_enemy = enemy; armed = ""
	if place_t >= 0 and citizens().is_empty(): stop_place()
	_sel_changed()
	if not quiet and (not ids.is_empty() or b): Sfx.play("select", .6)

func _sel_changed() -> void:
	view.selected.clear()
	for id in sel: view.selected[id] = true
	if sel_b: view.selected[sel_b] = true
	if sel_enemy: view.selected[sel_enemy] = true
	view.rally = Vector3(-1, 0, -1)
	if hud: hud.refresh(true)

func citizens() -> Array:
	return sel.filter(func(id): return sim.ud.has(id) and sim.ud[id].k == D.CIT)
func fighters() -> Array:
	return sel.filter(func(id): return sim.ud.has(id) and sim.ud[id].k != D.CIT and D.UNITS[sim.ud[id].k].atk > 0)

func pick_army() -> void:
	var a := []
	for u in sim.units:
		if u.o == me and u.inb == 0 and u.k in [D.INF, D.RNG, D.CAV, D.SIEGE, D.GENERAL, D.SUPPLY]: a.append(u.id)
	if a.is_empty(): hud.toast("You have no army yet. Build a Barracks."); return
	select(a)

func idle_cits() -> Array:
	var a := []
	for u in sim.units:
		if u.o == me and u.k == D.CIT and u.inb == 0 and u.ord == Sim.IDLE: a.append(u)
	return a

var _idle_i := 0
func pick_idle() -> void:
	var a := idle_cits()
	if a.is_empty(): hud.toast("No idle citizens."); return
	_idle_i = (_idle_i + 1) % a.size()
	var u: Sim.Unit = a[_idle_i]
	select([u.id]); look(u.x / FP, u.y / FP)

func pick_bld(t: int, go := true) -> void:
	var list := sim.blds.filter(func(b): return b.o == me and b.t == t)
	if list.is_empty(): hud.toast("You have no %s." % D.BLDS[t].name); return
	var i := 0
	for q in list.size():
		if list[q].id == sel_b: i = (q + 1) % list.size()
	select([], list[i].id)
	if go: look(list[i].mx() / FP, list[i].my() / FP)

func pick_same(id: int) -> void:
	if sim.ud.has(id):
		var u: Sim.Unit = sim.ud[id]; var r := get_viewport().get_visible_rect(); var a := []
		for q in sim.units:
			if q.o == me and q.k == u.k and q.inb == 0 and r.has_point(cam.unproject_position(Vector3(q.x / FP, .4, q.y / FP))): a.append(q.id)
		select(a)

func screen_to_ground(p: Vector2) -> Vector2:
	var a := cam.project_ray_origin(p); var d := cam.project_ray_normal(p)
	if d.y > -0.01: return focus
	var q := a - d * (a.y / d.y)
	return Vector2(q.x, q.z)

## What is under this screen point: id of a unit or building, 0 for ground
func pick(p: Vector2, slack: float, own_first := true) -> int:
	var best := 0; var bs := 1e9
	for u in sim.units:
		if u.inb > 0: continue
		var s := cam.unproject_position(Vector3(u.x / FP, .4, u.y / FP))
		var d := s.distance_to(p)
		if d > slack + 340.0 / dist: continue
		if u.o != me and not view.sees(u.x / FP, u.y / FP): continue
		if own_first and u.o != me: d += 6
		if d < bs: bs = d; best = u.id
	if best: return best
	var g := screen_to_ground(p)
	for up in [0.0, .5, 1.1]: # buildings are taller than their footprint
		var q := g + Vector2(0, up * 1.1)
		var x := int(q.x); var y := int(q.y)
		if x < 0 or y < 0 or x >= sim.w or y >= sim.w: continue
		var id := sim.occ[y * sim.w + x]
		if id > 0 and sim.bd.has(id) and (sim.bd[id].o == me or view.has_seen(q.x, q.y)): return id
	return 0

func _hover() -> void:
	view.hover_enemy = 0
	if App.touch or hud.over_ui(): return
	var id := pick(get_viewport().get_mouse_position(), 10, false)
	if id == 0: return
	var o := owner_of(id)
	if o >= 0 and sim.at_war(me, o): view.hover_enemy = id

func owner_of(id: int) -> int:
	if sim.ud.has(id): return sim.ud[id].o
	if sim.bd.has(id): return sim.bd[id].o
	return -1

func _tap(p: Vector2, touch: bool) -> void:
	if place_t >= 0:
		var g := screen_to_ground(p); _place_at(g, touch)
		if not touch: confirm_place(Input.is_key_pressed(KEY_SHIFT))
		return
	var id := pick(p, 30.0 if touch else 10.0)
	var now := Time.get_ticks_msec()
	if armed != "": _armed_tap(p, id); return
	var o := owner_of(id)
	if id and id == last_tap_id and now - last_tap < 420 and o == me and sim.ud.has(id):
		pick_same(id); last_tap = 0; return
	last_tap = now; last_tap_id = id
	if touch and not sel.is_empty() and (id == 0 or o != me or _useful(id)): order(p, id); return
	if id == 0:
		if not touch or sel.is_empty(): select([])
	elif o == me:
		if sim.ud.has(id):
			if Input.is_key_pressed(KEY_SHIFT) and not sel.is_empty():
				var a := sel.duplicate()
				if a.has(id): a.erase(id)
				else: a.append(id)
				select(a)
			else: select([id])
		else: select([], id)
	else: select([], 0, id)

## Touch: does tapping this own building mean an order for the selected citizens?
func _useful(id: int) -> bool:
	if citizens().is_empty() or not sim.bd.has(id): return false
	var b: Sim.Bld = sim.bd[id]
	return not b.done or b.hp < b.mhp or D.BLDS[b.t].slots > 0

func order(p: Vector2, id: int) -> void:
	var g := screen_to_ground(p)
	if sel_b and sel.is_empty(): _set_rally(g, id); return
	if sel.is_empty(): return
	if id:
		var o := owner_of(id)
		cmd([Sim.C_TARGET, sel.duplicate(), id])
		var foe := sim.at_war(me, o)
		view.ping(Vector3(g.x, .1, g.y), .9, .5, 7 if foe else 8); Sfx.play("attack" if foe else "order", .7)
	else:
		if g.x < 0 or g.y < 0 or g.x >= sim.w or g.y >= sim.w: return
		cmd([Sim.C_MOVE, sel.duplicate(), int(g.x * FP), int(g.y * FP), 1 if armed == "amove" or Input.is_key_pressed(KEY_CTRL) else 0])
		view.ping(Vector3(g.x, .1, g.y), .8, .5, 7 if armed == "amove" else 8); Sfx.play("order", .7)

func _set_rally(g: Vector2, id: int) -> void:
	if D.BLDS[sim.bd[sel_b].t].slots > 0: return
	cmd([Sim.C_RALLY, sel_b, int(g.x * FP), int(g.y * FP), id if owner_of(id) == me else 0])
	view.ping(Vector3(g.x, .1, g.y), .8, .5, 10); Sfx.play("order", .7)

func _armed_tap(p: Vector2, id: int) -> void:
	match armed:
		"rally": _set_rally(screen_to_ground(p), id)
		"garrison":
			if owner_of(id) == me and sim.bd.has(id): order(p, id)
			else: hud.toast("Pick one of your cities, towers, forts or barracks.")
		_: order(p, id if owner_of(id) >= 0 and sim.at_war(me, owner_of(id)) else 0)
	armed = ""; hud.refresh(true)

# ---------------------------------------------------------------- placing buildings
func start_place(t: int) -> void:
	armed = ""; place_t = t
	var c := screen_to_ground(get_viewport().get_visible_rect().size * Vector2(.5, .45)) if App.touch else screen_to_ground(get_viewport().get_mouse_position())
	_place_at(c, App.touch, 9)
	hud.refresh(true)

func _place_at(g: Vector2, snap: bool, r := 2) -> void:
	var s: int = D.BLDS[place_t].s
	var c := Vector2i(roundi(g.x - s * .5), roundi(g.y - s * .5))
	place_c = c; place_why = sim.can_place(me, place_t, c.x, c.y)
	if snap and place_why != "":
		var bd := 1e9
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var d := float(x * x + y * y)
				if d < bd and sim.can_place(me, place_t, c.x + x, c.y + y) == "": bd = d; place_c = c + Vector2i(x, y); place_why = ""
	view.show_ghost(place_t, place_c.x, place_c.y, place_why == "")
	hud.place_info()

func confirm_place(again := false) -> void:
	place_why = sim.can_place(me, place_t, place_c.x, place_c.y)
	var c := sim.bld_cost(me, place_t)
	if place_why != "": hud.toast(place_why, true); Sfx.play("deny"); return
	if not sim.can_pay(me, c): hud.toast("Not enough resources.", true); Sfx.play("deny"); return
	cmd([Sim.C_BUILD, citizens(), place_t, place_c.x, place_c.y]); Sfx.play("place")
	if not again: stop_place()

func stop_place() -> void:
	place_t = -1; place_drag = false; view.hide_ghost()
	if hud: hud.refresh(true)

# ---------------------------------------------------------------- camera
func look(x: float, z: float) -> void:
	focus = Vector2(x, z); vel = Vector2.ZERO; _cam()
	if phase == 0 or not view.clip.has_point(focus): _clip(); view.sync()

func _clip() -> void:
	var r := get_viewport().get_visible_rect().size
	var a := screen_to_ground(Vector2.ZERO); var b := screen_to_ground(Vector2(r.x, 0)); var c := screen_to_ground(Vector2(r.x * .5, r.y))
	view.clip = Rect2(a.x, a.y, b.x - a.x, c.y - a.y).grow(6.0)

func _cam() -> void:
	focus = focus.clamp(Vector2(2, 2), Vector2(sim.w - 2, sim.w - 2)); dist = clampf(dist, 11.0, 40.0)
	cam.position = Vector3(focus.x, 0, focus.y) + Vector3(0, sin(PITCH), cos(PITCH)) * dist
	cam.rotation = Vector3(-PITCH, 0, 0)

func _move_cam(delta: float) -> void:
	var v := Vector2.ZERO
	if not hud.typing():
		if Input.is_key_pressed(KEY_LEFT): v.x -= 1
		if Input.is_key_pressed(KEY_RIGHT): v.x += 1
		if Input.is_key_pressed(KEY_UP): v.y -= 1
		if Input.is_key_pressed(KEY_DOWN): v.y += 1
	if not App.touch and get_window().has_focus() and not mid_down and not box_on:
		var m := get_viewport().get_mouse_position(); var r := get_viewport().get_visible_rect().size
		if Rect2(Vector2.ZERO, r).grow(2).has_point(m) and DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_MAXIMIZED:
			if m.x < 4: v.x -= 1
			if m.x > r.x - 5: v.x += 1
			if m.y < 4: v.y -= 1
			if m.y > r.y - 5: v.y += 1
	if v != Vector2.ZERO: focus += v * delta * dist * 1.1; vel = Vector2.ZERO
	elif touches.is_empty() and vel.length() > .3:
		focus += vel * delta; vel *= pow(.02, delta)
	_cam()

func _pan(from: Vector2, to: Vector2) -> void:
	var d := screen_to_ground(from) - screen_to_ground(to)
	focus += d; _cam()

func zoom(f: float, at: Vector2) -> void:
	var a := screen_to_ground(at); dist = clampf(dist * f, 11.0, 40.0); _cam()
	focus += a - screen_to_ground(at); _cam()

# ---------------------------------------------------------------- input
func _long_press() -> void:
	if touches.size() == 1 and not box_on and place_t < 0:
		var t: Dictionary = touches.values()[0]
		if not t.moved and Time.get_ticks_msec() - t.t > 330:
			box_on = true; box_a = t.pos; box_b = t.pos; hud.box(true)
			if OS.has_feature("mobile"): Input.vibrate_handheld(20)

func _finish_box() -> void:
	box_on = false; hud.box(false)
	var r := Rect2(box_a, Vector2.ZERO).expand(box_b)
	if r.size.length() < 14: return
	var mil := []; var civ := []
	for u in sim.units:
		if u.o != me or u.inb > 0: continue
		if r.has_point(cam.unproject_position(Vector3(u.x / FP, .4, u.y / FP))):
			if u.k in [D.CIT, D.CARAVAN, D.SCOUT]: civ.append(u.id)
			else: mil.append(u.id)
	var a := mil if not mil.is_empty() else civ
	if Input.is_key_pressed(KEY_SHIFT):
		for id in sel:
			if not a.has(id): a.append(id)
	if not a.is_empty() or not App.touch: select(a)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = {pos = e.position, start = e.position, t = Time.get_ticks_msec(), moved = false}; vel = Vector2.ZERO
			if touches.size() == 2:
				if box_on: box_on = false; hud.box(false)
				var v := touches.values(); pinch = v[0].pos.distance_to(v[1].pos); v[0].moved = true; v[1].moved = true
			elif place_t >= 0:
				var s: float = D.BLDS[place_t].s * .5
				place_drag = cam.unproject_position(Vector3(place_c.x + s, .5, place_c.y + s)).distance_to(e.position) < 90
		elif touches.has(e.index):
			var t: Dictionary = touches[e.index]; touches.erase(e.index)
			if box_on: box_b = e.position; _finish_box()
			elif not t.moved and touches.is_empty(): _tap(e.position, true)
			place_drag = false
		return
	if e is InputEventScreenDrag:
		if not touches.has(e.index): return
		var t: Dictionary = touches[e.index]; var old: Vector2 = t.pos
		t.pos = e.position
		if box_on: box_b = e.position; hud.box(true); return
		if not t.moved and t.start.distance_to(e.position) > 16: t.moved = true; old = e.position
		if touches.size() >= 2:
			var v := touches.values(); var p: float = v[0].pos.distance_to(v[1].pos)
			var mid: Vector2 = (v[0].pos + v[1].pos) * .5
			_pan(mid - (e.position - old) * .5, mid)
			if pinch > 10 and p > 10: zoom(pinch / p, mid)
			pinch = p
		elif t.moved:
			if place_drag and place_t >= 0: _place_at(screen_to_ground(e.position - Vector2(0, 40)), true, 1)
			else:
				var f0 := focus; _pan(old, e.position)
				vel = vel.lerp((focus - f0) / maxf(get_process_delta_time(), .008), .4)
		return
	if e.device == InputEvent.DEVICE_ID_EMULATION: return
	if e is InputEventMouseButton:
		App.touch = false
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				if e.pressed:
					mouse_down = true; box_a = e.position; box_b = e.position
				elif mouse_down:
					mouse_down = false
					if box_on: box_b = e.position; _finish_box()
					else: _tap(e.position, false)
			MOUSE_BUTTON_RIGHT:
				if e.pressed:
					if place_t >= 0: stop_place()
					elif armed != "": armed = ""; hud.refresh(true)
					else: order(e.position, pick(e.position, 10, false))
			MOUSE_BUTTON_MIDDLE: mid_down = e.pressed
			MOUSE_BUTTON_WHEEL_UP: zoom(.9, e.position)
			MOUSE_BUTTON_WHEEL_DOWN: zoom(1.11, e.position)
	elif e is InputEventMouseMotion:
		if mid_down: _pan(e.position - e.relative, e.position)
		elif mouse_down and place_t < 0:
			box_b = e.position
			if box_on or box_a.distance_to(box_b) > 8: box_on = true; hud.box(true)
		elif place_t >= 0: App.touch = false; _place_at(screen_to_ground(e.position), false)
	elif e is InputEventMagnifyGesture: zoom(1.0 / e.factor, e.position)
	elif e is InputEventKey and e.pressed and not e.echo: _key(e)

func _key(e: InputEventKey) -> void:
	var k: int = e.physical_keycode if e.physical_keycode else e.keycode
	if k >= KEY_0 and k <= KEY_9:
		if e.ctrl_pressed: groups[k] = [sel.duplicate(), sel_b]; hud.toast("Group %d set." % (k - KEY_0))
		elif groups.has(k):
			var ids: Array = groups[k][0].filter(func(id): return sim.ud.has(id))
			var b: int = groups[k][1] if sim.bd.has(groups[k][1]) else 0
			select(ids, b)
			if last_group[0] == k and Time.get_ticks_msec() - last_group[1] < 400:
				if not ids.is_empty(): look(sim.ud[ids[0]].x / FP, sim.ud[ids[0]].y / FP)
				elif b: look(sim.bd[b].mx() / FP, sim.bd[b].my() / FP)
			last_group = [k, Time.get_ticks_msec()]
		return
	match k:
		KEY_ESCAPE:
			if place_t >= 0: stop_place()
			elif armed != "": armed = ""; hud.refresh(true)
			elif hud.close_top(): pass
			elif not sel.is_empty() or sel_b or sel_enemy: select([])
			else: hud.open_menu()
		KEY_SPACE: hud.jump_alert()
		KEY_PERIOD: pick_idle()
		KEY_H: var h := home(); look(h.x, h.y); pick_bld(D.CITY, false)
		KEY_L: pick_bld(D.LIBRARY, false)
		KEY_M: pick_army()
		KEY_P: if not Net.active: hud.toggle_pause()
		KEY_F10: hud.open_menu()
		KEY_F11: App.toggle_fullscreen()
		KEY_DELETE: hud.delete_sel()
		_: hud.hotkey(k)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if sim and hud:
			save_match()
			if what == NOTIFICATION_APPLICATION_PAUSED and not Net.active and not paused and not ended: hud.toggle_pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and hud:
		if place_t >= 0: stop_place()
		elif not hud.close_top(): hud.open_menu()

## Follows the picture style chosen in the settings, also in the middle of a match
func _style() -> void:
	retro.visible = App.cycling; view.set_cycling(App.cycling)
	(retro.material as ShaderMaterial).set_shader_parameter("px", float(App.pixel()))
