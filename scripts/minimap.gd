class_name Minimap extends Control
var g: Game
var base: TextureRect
var mat: ShaderMaterial
var pings := []                   # [x, z, until, colour]
var press := false

func setup(game: Game) -> void:
	g = game; clip_contents = true
	base = TextureRect.new(); base.texture = g.view.minimap_tex; base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; base.mouse_filter = MOUSE_FILTER_IGNORE
	base.set_anchors_and_offsets_preset(PRESET_FULL_RECT); base.show_behind_parent = true
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/minimap.gdshader")
	mat.set_shader_parameter("borders", g.view.borders_tex); mat.set_shader_parameter("fog_now", g.view.fog_vp[0].get_texture()); mat.set_shader_parameter("fog_seen", g.view.fog_vp[1].get_texture())
	base.material = mat; add_child(base)

func ping(x: float, z: float, c: Color) -> void: pings.append([x, z, Time.get_ticks_msec() + 4000, c])

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		accept_event()
		var q: Vector2 = e.position / size * g.sim.w
		if e.button_index == MOUSE_BUTTON_LEFT:
			press = e.pressed
			if press: g.look(q.x, q.y)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed and not g.sel.is_empty():
			g.cmd([Sim.C_MOVE, g.sel.duplicate(), int(q.x * 1024), int(q.y * 1024), 0]); ping(q.x, q.y, Ui.GOOD)
	elif e is InputEventMouseMotion and press:
		var q: Vector2 = e.position / size * g.sim.w
		g.look(q.x, q.y)

func _draw() -> void:
	mat.set_shader_parameter("fog_on", 0.0 if g.view.reveal else 1.0)
	var k := size.x / g.sim.w
	for b in g.sim.blds:
		if b.o != g.me and not g.view.has_seen(b.cx + b.s * .5, b.cy + b.s * .5): continue
		var s := 7.0 if b.t == Defs.CITY else 3.6
		var c := Defs.COLORS[g.sim.nats[b.o].color] as Color
		var p := Vector2(b.cx + b.s * .5, b.cy + b.s * .5) * k
		if b.t == Defs.CITY: draw_rect(Rect2(p - Vector2(s, s) * .5 - Vector2.ONE, Vector2(s + 2, s + 2)), Color.WHITE if not b.capital else Ui.GOLD)
		draw_rect(Rect2(p - Vector2(s, s) * .5, Vector2(s, s)), c)
	for u in g.sim.units:
		if u.inb > 0 or (u.o != g.me and not g.view.sees(u.x / 1024.0, u.y / 1024.0)): continue
		draw_rect(Rect2(Vector2(u.x, u.y) / 1024.0 * k - Vector2(1.2, 1.2), Vector2(2.6, 2.6)), (Defs.COLORS[g.sim.nats[u.o].color] as Color).lightened(.35))
	var r := get_viewport_rect().size; var pts := PackedVector2Array()
	for q in [Vector2.ZERO, Vector2(r.x, 0), r, Vector2(0, r.y), Vector2.ZERO]: pts.append(g.screen_to_ground(q) * k)
	draw_polyline(pts, Color(1, 1, 1, .9), 1.5)
	var now := Time.get_ticks_msec()
	pings = pings.filter(func(p): return p[2] > now)
	for p in pings:
		var f := fmod((p[2] - now) / 700.0, 1.0)
		draw_arc(Vector2(p[0], p[1]) * k, 4 + f * 14, 0, TAU, 20, Color(p[3], 1.0 - f * .6), 2.5)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.GOLD, .7), false, 3)
