class_name Hud extends Control
## Everything drawn over the match.

const D := preload("res://scripts/defs.gd")
const KEYS := [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B]
const KN := ["Q", "W", "E", "R", "T", "A", "S", "D", "F", "G", "Z", "X", "C", "V", "B"]
const ECO := [D.CITY, D.FARM, D.CAMP, D.MINE, D.MARKET, D.GRANARY, D.SAWMILL, D.SMELTER, D.TEMPLE, D.UNIV, D.LIBRARY, D.OILWELL]
const MIL := [D.BARRACKS, D.STABLE, D.WORKSHOP, D.TOWER, D.FORT]
const RI := ["x_food", "x_timber", "x_metal", "x_wealth", "x_know", "x_oil"]
const HINTS := [
	["Select your city and train citizens. They look for work on their own.", "cits"],
	["Select a citizen and build a Lumber Camp beside trees.", "camp"],
	["Build a Mine beside a mountain for metal.", "mine"],
	["At the Library, research Military, Civics, Commerce or Science.", "lib"],
	["Civics lets you found a second city. More cities, more land.", "city"],
	["Build a Barracks and train an army.", "army"],
	["Two Library levels open the next age. Advance!", "age"],
]

var g: Game
var top: Control
var mini_map: Minimap
var card: Slots
var quick: Slots
var queue: Slots
var kinds: Slots
var sel_panel: PanelContainer
var sel_icon: TextureRect
var sel_name: Label
var sel_text: Label
var sel_close: Button
var info: PanelContainer
var info_text: RichTextLabel
var toasts: VBoxContainer
var place_bar: PanelContainer
var place_label: Label
var place_ok: Button
var scores: Control
var countdown: Label
var hint_box: PanelContainer
var hint_label: Label
var hint_i := 0
var box_c: Control
var modal: Control
var dip_open := false
var trib_res := 3
var page := 0
var alert_pos := Vector2(-1, 0)
var insets := Vector2.ZERO
var info_item = null
var _sig := ""
var pause_label: Label
var arm_label: Label

class Draw extends Control:
	var fn: Callable
	func _draw() -> void: fn.call(self)

func _ready() -> void:
	theme = Ui.theme(); set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	page = 0
	top = Draw.new(); top.fn = _draw_top; add_child(top); top.mouse_filter = MOUSE_FILTER_STOP
	top.gui_input.connect(_top_input)
	mini_map = Minimap.new(); add_child(mini_map); mini_map.setup(g)
	card = Slots.new(5, 76); add_child(card); card.info.connect(_info)
	quick = Slots.new(1, 62); add_child(quick); quick.info.connect(_info)
	sel_panel = PanelContainer.new(); add_child(sel_panel)
	var h := Ui.hbox(10); sel_panel.add_child(h)
	sel_icon = TextureRect.new(); sel_icon.custom_minimum_size = Vector2(84, 84); sel_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; sel_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; sel_icon.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(sel_icon)
	var v := Ui.vbox(3); v.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(v)
	sel_name = Ui.label("", 20, Ui.INK, true); v.add_child(sel_name)
	sel_text = Ui.label("", 15, Ui.DIM); v.add_child(sel_text)
	queue = Slots.new(8, 46); v.add_child(queue); kinds = Slots.new(7, 58); v.add_child(kinds)
	sel_close = Ui.button("✕", func(): g.select([]), 22, 48); sel_close.size_flags_vertical = SIZE_SHRINK_BEGIN; h.add_child(sel_close)
	info = PanelContainer.new(); info.mouse_filter = MOUSE_FILTER_IGNORE; add_child(info)
	info_text = RichTextLabel.new(); info_text.bbcode_enabled = true; info_text.fit_content = true; info_text.custom_minimum_size = Vector2(380, 0); info_text.mouse_filter = MOUSE_FILTER_IGNORE; info_text.add_theme_font_size_override("normal_font_size", 16); info_text.add_theme_font_size_override("bold_font_size", 18); info.add_child(info_text); info.visible = false
	toasts = Ui.vbox(4); add_child(toasts)
	place_bar = PanelContainer.new(); add_child(place_bar)
	var ph := Ui.hbox(12); place_bar.add_child(ph)
	var no := Ui.button("✕", func(): g.stop_place(), 30, 84); no.custom_minimum_size.y = 68; ph.add_child(no)
	place_label = Ui.label("", 17); place_label.custom_minimum_size = Vector2(250, 0); place_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; place_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; place_label.size_flags_vertical = SIZE_SHRINK_CENTER; ph.add_child(place_label)
	place_ok = Ui.button("✓", func(): g.confirm_place(), 30, 84); ph.add_child(place_ok); place_bar.visible = false
	scores = Draw.new(); scores.fn = _draw_scores; add_child(scores); scores.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: open_diplomacy())
	countdown = Ui.label("", 22, Ui.GOLD, true); countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; countdown.add_theme_constant_override("outline_size", 8); countdown.add_theme_color_override("font_outline_color", Color.BLACK); add_child(countdown)
	arm_label = Ui.label("", 20, Ui.GOLD, true); arm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; arm_label.add_theme_constant_override("outline_size", 8); arm_label.add_theme_color_override("font_outline_color", Color.BLACK); add_child(arm_label)
	hint_box = PanelContainer.new(); add_child(hint_box); hint_box.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: hint_i += 1; _hint())
	hint_label = Ui.label("", 16); hint_label.custom_minimum_size = Vector2(290, 0); hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; hint_box.add_child(hint_label)
	if not App.hints or g.sim.tick > 100: hint_i = 99
	box_c = Draw.new(); box_c.fn = _draw_box; box_c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); box_c.mouse_filter = MOUSE_FILTER_IGNORE; box_c.visible = false; add_child(box_c)
	pause_label = Ui.label("PAUSED", 44, Ui.GOLD, true); pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; pause_label.visible = false; add_child(pause_label)
	get_viewport().size_changed.connect(_layout)
	_layout(); refresh(true); tick()

func _layout() -> void:
	var r := get_viewport_rect().size
	insets = Vector2(8, 8)
	if OS.has_feature("mobile"):
		var s := DisplayServer.get_display_safe_area(); var full := Vector2(DisplayServer.screen_get_size())
		if full.x > 0: insets = Vector2(maxf(8, s.position.x / full.x * r.x), maxf(8, (full.x - s.end.x) / full.x * r.x))
	top.position = Vector2.ZERO; top.size = Vector2(r.x, 50)
	mini_map.size = Vector2(196, 196); mini_map.position = Vector2(insets.x, r.y - 204)
	quick.position = Vector2(insets.x, r.y - 204 - 4 * 67 - 2)
	scores.size = Vector2(190, g.sim.nats.size() * 25 + 8); scores.position = Vector2(r.x - insets.y - 190, 56)
	toasts.size = Vector2(620, 10); toasts.position = Vector2(r.x * .5 - 310, 58)
	countdown.size = Vector2(700, 30); countdown.position = Vector2(r.x * .5 - 350, 200)
	arm_label.size = Vector2(700, 30); arm_label.position = Vector2(r.x * .5 - 350, r.y - 250)
	hint_box.position = Vector2(insets.x, 58)
	pause_label.size = Vector2(r.x, 60); pause_label.position = Vector2(0, r.y * .36)
	_place_panels()

func _place_panels() -> void:
	var r := get_viewport_rect().size
	card.position = Vector2(r.x - insets.y - card.size.x, r.y - 8 - card.size.y)
	var x := insets.x + 204
	sel_panel.position = Vector2(x, 0); sel_panel.size = Vector2(clampf(r.x - insets.y - 408 - x, 300, 560), 0)
	sel_panel.position.y = r.y - 8 - sel_panel.get_combined_minimum_size().y
	info.reset_size(); info.position = Vector2(r.x - insets.y - info.size.x, minf(card.position.y, r.y - 8) - info.size.y - 8)
	place_bar.reset_size(); place_bar.position = Vector2((r.x - place_bar.size.x) * .5, r.y - place_bar.size.y - 10)

func over_ui() -> bool:
	return modal != null or get_viewport().gui_get_hovered_control() != null
func typing() -> bool: return get_viewport().gui_get_focus_owner() is LineEdit

# ---------------------------------------------------------------- top bar and scores
func N() -> Sim.Nation: return g.sim.nats[g.me]

func _t(c: Control, p: Vector2, s: String, fs: int, col := Ui.INK, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	c.draw_string(get_theme_default_font(), p, s, al, w, fs, col)

func _draw_top(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Ui.BG); c.draw_rect(Rect2(0, c.size.y - 2, c.size.x, 2), Color(Ui.GOLD, .6))
	var x := insets.x; var n := N()
	for i in 6:
		if i == 5 and n.age < 4: continue
		c.draw_texture_rect(Ui.icon(RI[i]), Rect2(x, 4, 40, 40), false)
		_t(c, Vector2(x + 43, 23), str(n.res[i] / 1000), 20)
		var capped: bool = n.raw[i] > n.cap * 100
		_t(c, Vector2(x + 43, 41), "+%d%s" % [n.rate[i] / 100, " max" if capped else ""], 14, Color("ffb84a") if capped else Ui.GOOD)
		x += 118
	c.draw_texture_rect(Ui.icon("x_pop"), Rect2(x, 4, 40, 40), false)
	var full := n.pop + n.qpop >= n.popcap
	_t(c, Vector2(x + 43, 23), "%d/%d" % [n.pop, n.popcap], 20, Ui.BAD if full else Ui.INK)
	_t(c, Vector2(x + 43, 41), "land %d%%" % (n.terr * 100 / g.sim.land), 14, Ui.DIM)
	var rx := c.size.x - insets.y
	for q in [["menu", 0], ["dip", 1]]:
		var rc := Rect2(rx - 56 - q[1] * 60, 3, 54, 42); c.draw_style_box(Slots.bg("n"), rc)
		if q[0] == "menu":
			for k in 3: c.draw_rect(Rect2(rc.position + Vector2(14, 11 + k * 8), Vector2(26, 4)), Ui.INK)
		else:
			c.draw_texture_rect(Ui.icon("x_rally"), Rect2(rc.position + Vector2(8, 2), Vector2(38, 38)), false, Ui.GOLD if _offers_to_me() else Color.WHITE)
	var s := g.sim.tick / 10
	_t(c, Vector2(rx - 330, 23), D.AGES[n.age], 18, Ui.GOLD, 200, HORIZONTAL_ALIGNMENT_RIGHT)
	_t(c, Vector2(rx - 330, 41), "%d:%02d%s" % [s / 60, s % 60, "" if g.speed == 1.0 else "  ×%s" % g.speed], 14, Ui.DIM, 200, HORIZONTAL_ALIGNMENT_RIGHT)

func _top_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		var rx := top.size.x - insets.y
		if e.position.x > rx - 58: open_menu()
		elif e.position.x > rx - 118: open_diplomacy()

func _offers_to_me() -> bool:
	for k in g.sim.offers:
		if k % g.sim.nats.size() == g.me: return true
	return false

func _draw_scores(c: Control) -> void:
	c.draw_style_box(Ui.box(Color(.05, .08, .11, .72), Color(0, 0, 0, 0), 8, 0, 0), Rect2(Vector2.ZERO, c.size))
	var list := range(g.sim.nats.size()); var sc := list.map(func(i): return g.sim.score(i))
	list.sort_custom(func(a, b): return sc[a] > sc[b])
	var y := 4.0
	for i in list:
		var n := g.sim.nats[i]
		c.draw_rect(Rect2(8, y + 5, 14, 14), D.COLORS[n.color])
		var st := "" if i == g.me else ("ally" if g.sim.allied(g.me, i) else ("war" if g.sim.at_war(g.me, i) else "peace"))
		var col := Color(Ui.INK, .4) if not n.alive else (Ui.GOLD if i == g.me else Ui.INK)
		_t(c, Vector2(28, y + 18), n.name, 15, col, 78)
		_t(c, Vector2(106, y + 18), st if n.alive else "out", 13, {"war": Ui.BAD, "ally": Ui.GOOD}.get(st, Ui.DIM), 40)
		_t(c, Vector2(140, y + 18), str(sc[i]), 15, col, 42, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 25

func _draw_box(c: Control) -> void:
	var r := Rect2(g.box_a, Vector2.ZERO).expand(g.box_b)
	c.draw_rect(r, Color(.4, 1, .5, .14)); c.draw_rect(r, Color(.5, 1, .6, .95), false, 2)
	if r.size.length() < 20: c.draw_arc(g.box_a, 38, 0, TAU, 32, Color(.5, 1, .6, .9), 3)
func box(on: bool) -> void: box_c.visible = on; box_c.queue_redraw()

# ---------------------------------------------------------------- every tick
func tick() -> void:
	if g.sim.tick % 3 == 0: mini_map.queue_redraw()
	if g.sim.tick % 5 == 0: top.queue_redraw(); _hint()
	if g.sim.tick % 20 == 0: scores.queue_redraw()
	if g.sim.tick % 3 == 1: refresh(false)
	if g.sim.tick % 10 == 0:
		var s := g.sim; var tx := ""
		if s.land_team >= 0: tx = "%s holds most of the land and wins in %d s" % [_side_name(s.land_team), maxi(0, (s.land_t - s.tick) / 10)]
		elif s.won_team >= 0: tx = "%s leads in wonders and wins in %d s" % [_side_name(s.won_team), maxi(0, (s.won_t - s.tick) / 10)]
		for n in s.nats:
			if n.alive and n.cap_t > 0 and (n.id == g.me or tx == ""): tx = "%s lost the capital: %d s to retake it" % ["You" if n.id == g.me else n.name, maxi(0, (n.cap_t - s.tick) / 10)]
		countdown.text = tx
		if g.place_t >= 0: place_info()

func _side_name(i: int) -> String:
	if i == g.me: return "Your side"
	return g.sim.nats[i].name + ("'s side" if g.sim._ally_count(i) > 1 else "")

func _hint() -> void:
	if hint_i >= HINTS.size() or g.spectate: hint_box.visible = false; return
	var n := N(); var ok := false
	match HINTS[hint_i][1]:
		"cits": ok = n.uc[D.CIT] >= 9
		"camp": ok = n.bc[D.CAMP] > 0
		"mine": ok = n.bc[D.MINE] > 0
		"lib": ok = g.sim.lib_levels(g.me) > 0
		"city": ok = n.bc[D.CITY] > 1
		"army": ok = n.uc[D.INF] + n.uc[D.RNG] + n.uc[D.CAV] >= 5
		"age": ok = n.age > 0
	if ok: hint_i += 1; _hint(); return
	hint_box.visible = true; hint_label.text = "%s\n(tap to skip)" % HINTS[hint_i][0]; hint_box.reset_size()

# ---------------------------------------------------------------- selection panel and command card
func refresh(force: bool) -> void:
	if g.view == null: return
	var idle := g.idle_cits().size()
	quick.put([
		{icon = "u_cit_%d" % 0, top = str(idle) if idle else "", off = idle == 0, cb = g.pick_idle, info = func(): return "[b]Idle citizens[/b]\nJump to the next citizen without work. (.)"},
		{icon = "x_mil", cb = g.pick_army, info = func(): return "[b]Army[/b]\nSelect all your troops. (M)"},
		{icon = "b_city_0_0", cb = func(): g.pick_bld(D.CITY), info = func(): return "[b]Cities[/b]\nGo to your next city. (H for the capital)"},
		{icon = "b_library_0", cb = func(): g.pick_bld(D.LIBRARY, false), prog = _lib_prog(), info = func(): return "[b]Library[/b]\nResearch without moving the map. (L)"},
	])
	if force: info.visible = false; info_item = null
	arm_label.text = {"amove": "Attack-move: tap where to go", "rally": "Tap where new units should gather", "garrison": "Tap a city, tower, fort or barracks to enter"}.get(g.armed, "")
	place_bar.visible = g.place_t >= 0
	sel_panel.visible = (not g.sel.is_empty() or g.sel_b or g.sel_enemy) and not (g.place_t >= 0 and App.touch)
	if g.place_t >= 0: card.put([]); place_info(); _place_panels(); return
	if g.sel_b and g.sim.bd.has(g.sel_b): _show_bld(g.sim.bd[g.sel_b], true)
	elif g.sel_enemy:
		if g.sim.bd.has(g.sel_enemy): _show_bld(g.sim.bd[g.sel_enemy], false)
		elif g.sim.ud.has(g.sel_enemy): _show_unit(g.sim.ud[g.sel_enemy], false)
	elif not g.sel.is_empty(): _show_units()
	else: card.put([])
	sel_close.visible = App.touch
	if info_item != null and info.visible and info_item.has("info"): info_text.text = info_item.info.call()
	_place_panels()

func _lib_prog() -> float:
	for b in g.sim.blds:
		if b.o == g.me and b.t == D.LIBRARY and not b.queue.is_empty(): return 1.0 - float(b.queue[0][2]) / b.queue[0][3]
	return -1.0

func _show_unit(u: Sim.Unit, own: bool) -> void:
	sel_icon.visible = true; sel_icon.texture = Ui.icon(g.view.model_of(u.o, u.k))
	var n := g.sim.nats[u.o]; var s: Array = n.stat[u.k]
	sel_name.text = D.unit_name(u.k, g.sim.tier_of(u.o, u.k)) + ("" if own else "  (%s)" % n.name)
	var tx := "Health %d/%d" % [u.hp, u.mhp]
	if s[1] > 0 and u.k != D.CIT: tx += "   Attack %d   Armour %d%s" % [s[1], s[2], "   Range %.1f" % (s[3] / 1024.0) if s[3] > 2000 else ""]
	if own: tx += "\n" + ["Idle", "Moving", "Attack-moving", "Attacking", "Building", "Working", "Entering", "Trading"][u.ord]
	var beats: String = {D.INF: "Strong against cavalry", D.RNG: "Strong against heavy infantry", D.CAV: "Strong against ranged and siege", D.SIEGE: "Strong against buildings and cities", D.SUPPLY: "Stops attrition and lets siege fire far from home", D.GENERAL: "Troops nearby take less damage"}.get(u.k, "")
	if beats != "": tx += "   " + beats if own else "\n" + beats
	sel_text.text = tx; queue.put([]); kinds.put([])

func _show_units() -> void:
	var by := {}
	for id in g.sel:
		var u: Sim.Unit = g.sim.ud.get(id)
		if u: by[u.k] = by.get(u.k, []) + [id]
	if g.sel.size() == 1 and g.sim.ud.has(g.sel[0]): _show_unit(g.sim.ud[g.sel[0]], true)
	else:
		sel_icon.visible = false; sel_name.text = "%d selected" % g.sel.size(); sel_text.text = ""; queue.put([])
		var l := []
		for k in by:
			var hp := 0.0
			for id in by[k]: hp += float(g.sim.ud[id].hp) / g.sim.ud[id].mhp
			var ids: Array = by[k]
			l.append({icon = g.view.model_of(g.me, k), top = str(ids.size()), prog = hp / ids.size(), cb = func(): g.select(ids), alt = func(): g.select(g.sel.filter(func(i): return not ids.has(i)))})
		kinds.put(l)
	var c := []
	if by.has(D.CIT) and by[D.CIT].size() == g.sel.size():
		var e: int = View.ERA[N().age]
		if page == 0:
			for t in ECO: c.append(_bld_item(t, e))
			c.append({icon = "b_barracks_%d" % e, text = "Military", cb = func(): page = 1; refresh(true)})
			c.append({icon = "b_w0_0", text = "Wonders", cb = func(): page = 2; refresh(true)})
			c.append({icon = "", text = "Stop", cb = func(): g.cmd([Sim.C_STOP, g.sel.duplicate()])})
		else:
			var list: Array = MIL if page == 1 else range(D.W0, D.B_COUNT)
			for t in list: c.append(_bld_item(t, e))
			while c.size() < 14: c.append(null)
			c.append({icon = "", text = "Back", cb = func(): page = 0; refresh(true)})
	else:
		page = 0
		if not g.fighters().is_empty():
			c.append({icon = "x_mil", text = "Attack", on = g.armed == "amove", cb = func(): _arm("amove"), info = func(): return "[b]Attack-move[/b]\nMarch somewhere and fight everything on the way."})
		c.append({icon = "", text = "Stop", cb = func(): g.cmd([Sim.C_STOP, g.sel.duplicate()])})
		if not by.has(D.CARAVAN) or by.size() > 1: c.append({icon = "b_city_0_1", text = "Garrison", on = g.armed == "garrison", cb = func(): _arm("garrison"), info = func(): return "[b]Garrison[/b]\nHide inside a city, tower, fort or barracks. Troops inside heal, and the building shoots harder."})
		c.append({icon = "", text = "Disband", cb = delete_sel})
		if App.touch and g.sel.size() == 1: c.append({icon = "", text = "All alike", cb = func(): g.pick_same(g.sel[0]), info = func(): return "Select every unit of this kind on screen."})
	card.put(_keys(c))

func _keys(c: Array) -> Array:
	for i in mini(c.size(), 15):
		if c[i] != null: c[i].key = KN[i]
	return c

func hotkey(k: int) -> void:
	var i := KEYS.find(k)
	if i >= 0 and i < card.items.size() and modal == null: card.fire(i)

func _arm(m: String) -> void: g.armed = "" if g.armed == m else m; refresh(true)

func _short(c: PackedInt32Array) -> bool: return not g.sim.can_pay(g.me, c)

func _bld_item(t: int, e: int) -> Dictionary:
	var B: Dictionary = D.BLDS[t]; var lock := g.sim.bld_locked(g.me, t); var c := g.sim.bld_cost(g.me, t)
	var nm := "b_%s_0" % B.key if D.is_wonder(t) else ("b_city_%d_0" % e if t == D.CITY else ("b_oil_2" if t == D.OILWELL else "b_%s_%d" % [B.key, e]))
	return {icon = nm, text = B.name, off = lock != "" or _short(c), poor = lock == "",
		cb = func():
			if g.sim.bld_locked(g.me, t) != "": toast(g.sim.bld_locked(g.me, t), true); Sfx.play("deny")
			elif _short(g.sim.bld_cost(g.me, t)): toast("Not enough resources for a %s." % B.name, true); Sfx.play("deny")
			else: Sfx.play("ui"); g.start_place(t),
		info = func(): return "[b]%s[/b]\n%s\n%s%s" % [B.name, Ui.cost_text(g.sim.bld_cost(g.me, t), N().res), B.desc, ("\n[color=#ffb84a]%s[/color]" % g.sim.bld_locked(g.me, t)) if g.sim.bld_locked(g.me, t) != "" else ""]}

func _show_bld(b: Sim.Bld, own: bool) -> void:
	var B: Dictionary = D.BLDS[b.t]; var n := g.sim.nats[b.o]; kinds.put([])
	sel_icon.visible = true; sel_icon.texture = Ui.icon(g.view.bld_model(b))
	var title: String = B.name
	if b.t == D.CITY: title = ("Capital" if b.capital else ["Small City", "Large City", "Major City"][clampi(b.lvl, 0, 2)])
	sel_name.text = title + ("" if own else "  (%s)" % n.name)
	var tx := "Health %d/%d" % [maxi(0, b.hp), b.mhp]
	if not b.done: tx += "   Under construction %d%%" % (b.prog / B.time)
	elif b.broken: tx += "   Broken! Infantry can capture it"
	elif b.assim > 0: tx += "   Settling in: %d s" % (b.assim / 10)
	if own and b.done:
		if B.slots > 0: tx += "   Workers %d/%d" % [b.workers.size(), g.sim.slots_of(b)]
		if not b.gar.is_empty(): tx += "   Inside %d/%d" % [b.gar.size(), g.sim.gar_max(b)]
	elif not own and g.sim.at_war(g.me, b.o) and b.t == D.CITY: tx += "\nWear it down with siege, then walk infantry in"
	sel_text.text = tx
	if not own: queue.put([]); card.put([]); return
	var ql := []
	for i in b.queue.size():
		var q: Array = b.queue[i]
		ql.append({icon = g.view.model_of(g.me, q[1]) if q[0] == 0 else _tech_icon(D.TECHS.keys()[q[1]]), prog = (1.0 - float(q[2]) / q[3]) if i == 0 else 0.0, cb = func(): g.cmd([Sim.C_CANCEL, b.id, i]), info = func(): return "Tap to cancel. You get the cost back."})
	queue.put(ql)
	var c := []
	if not b.done or b.assim > 0:
		if not b.done: c.append({icon = "", text = "Cancel", cb = func(): g.cmd([Sim.C_DELETE, [b.id]])})
		card.put(_keys(c)); return
	for k in D.U_COUNT:
		if D.UNITS[k].at == b.t: c.append(_unit_item(b, k))
	for id in D.TECHS:
		if D.TECHS[id].at == b.t: c.append(_tech_item(b, id))
	if b.t == D.MARKET:
		for r in [0, 1, 2, 5]:
			if r == 5 and N().age < 4: continue
			c.append({icon = RI[r], text = "Buy %d" % (N().price[r] * 125 / 100), off = N().res[3] < N().price[r] * 1250, cb = func(): g.cmd([Sim.C_TRADE, r, 1]); Sfx.play("coin"), info = func(): return "[b]Buy 100 %s[/b]\nCosts %d wealth. The price rises as you buy." % [D.RES[r], N().price[r] * 125 / 100]})
			c.append({icon = RI[r], text = "Sell %d" % (N().price[r] * 70 / 100), off = N().res[r] < 100000, cb = func(): g.cmd([Sim.C_TRADE, r, -1]); Sfx.play("coin"), info = func(): return "[b]Sell 100 %s[/b]\nPays %d wealth." % [D.RES[r], N().price[r] * 70 / 100]})
	if b.t == D.CITY:
		var al: bool = N().alarm
		c.append({icon = "x_alarm", text = "All clear" if al else "Alarm", on = al, cb = func(): g.cmd([Sim.C_ALARM, 0 if al else 1]); Sfx.play("bell"), info = func(): return "[b]Alarm bell[/b]\nCitizens hide in the nearest city. Ring again to send them back to work."})
	if not b.gar.is_empty(): c.append({icon = "", text = "Send out", cb = func(): g.cmd([Sim.C_EJECT, b.id])})
	if D.UNITS.any(func(u): return u.at == b.t): c.append({icon = "x_rally", text = "Gather at", on = g.armed == "rally", cb = func(): _arm("rally"), info = func(): return "[b]Gather point[/b]\nWhere new units go. Pick a farm, camp or mine and new citizens start working there."})
	if b.t != D.CITY:
		while c.size() < 14: c.append(null)
		c.append({icon = "", text = "Demolish", cb = delete_sel})
	card.put(_keys(c))
	if b.rx >= 0: g.view.rally = Vector3(b.rx / 1024.0, 0, b.ry / 1024.0)

func _unit_item(b: Sim.Bld, k: int) -> Dictionary:
	var c := g.sim.unit_cost(g.me, k); var lock := g.sim.unit_locked(g.me, k); var n := N()
	var full: bool = n.pop + n.qpop + D.UNITS[k].pop > n.popcap
	var go := func(cnt: int):
		var why := g.sim.unit_locked(g.me, k)
		if why == "" and N().pop + N().qpop + D.UNITS[k].pop > N().popcap: why = "Population limit reached. Research Military."
		if why == "" and _short(g.sim.unit_cost(g.me, k)): why = "Not enough resources."
		if why == "" and g.sim.bd[b.id].queue.size() >= 8: why = "The queue is full."
		if why != "": toast(why, true); Sfx.play("deny")
		else: g.cmd([Sim.C_TRAIN, b.id, k, cnt]); Sfx.play("ui")
	var nm := D.unit_name(k, g.sim.tier_of(g.me, k))
	return {icon = g.view.model_of(g.me, k), text = nm, off = lock != "" or full or _short(c), poor = lock == "" and not full,
		cb = func(): go.call(5 if Input.is_key_pressed(KEY_SHIFT) else 1), alt = func(): go.call(5),
		info = func():
			var s: Array = N().stat[k]
			return "[b]%s[/b]   %d pop\n%s\nHealth %d  Attack %d  Armour %d%s" % [nm, D.UNITS[k].pop, Ui.cost_text(g.sim.unit_cost(g.me, k), N().res), s[0], s[1], s[2], ("\n[color=#ffb84a]%s[/color]" % g.sim.unit_locked(g.me, k)) if g.sim.unit_locked(g.me, k) != "" else ("" if App.touch else "\n[color=#a9b4bd]Shift or right click: train five[/color]")]}

func _tech_icon(id: String) -> String:
	return {"mil": "x_mil", "civ": "x_civ", "com": "x_com", "sci": "x_sci", "age": "x_age", "food": "x_food", "timber": "x_timber", "metal": "x_metal", "tax": "x_tax", "attr": "x_attr"}.get(id, g.view.model_of(g.me, {"inf": D.INF, "rng": D.RNG, "cav": D.CAV, "siege": D.SIEGE}.get(id, 0)))

func _tech_item(b: Sim.Bld, id: String) -> Dictionary:
	var T: Dictionary = D.TECHS[id]; var l: int = N().tech[id]; var lock := g.sim.tech_locked(g.me, id); var mx: bool = l >= T.max
	var poor: bool = not mx and _short(g.sim.tech_cost(g.me, id))
	return {icon = _tech_icon(id), text = "Next age" if id == "age" else ("Upgrade" if id in ["inf", "rng", "cav", "siege"] else T.name), top = "%d" % l if id != "age" else "", off = lock != "" or poor, poor = lock == "",
		cb = func():
			var why := g.sim.tech_locked(g.me, id)
			if why == "" and _short(g.sim.tech_cost(g.me, id)): why = "Not enough resources."
			if why != "": toast(why, true); Sfx.play("deny")
			else: g.cmd([Sim.C_TECH, b.id, D.TECHS.keys().find(id)]); Sfx.play("ui"),
		info = func():
			var lv: int = N().tech[id]; var why := g.sim.tech_locked(g.me, id)
			var nm: String = T.name + " %d" % (lv + 1)
			if id == "age" and lv < 5: nm = "Advance to the " + D.AGES[lv + 1]
			if lv >= T.max: return "[b]%s[/b]\nFully researched." % T.name
			var nxt := ""
			if D.TIER_NAMES.has({"inf": D.INF, "rng": D.RNG, "cav": D.CAV, "siege": D.SIEGE}.get(id, -1)): nxt = " Next: %s." % D.TIER_NAMES[{"inf": D.INF, "rng": D.RNG, "cav": D.CAV, "siege": D.SIEGE}[id]][lv + 1]
			return "[b]%s[/b]\n%s\n%s%s%s" % [nm, Ui.cost_text(g.sim.tech_cost(g.me, id), N().res), T.desc, nxt, ("\n[color=#ffb84a]%s[/color]" % why) if why != "" else ""]}

func delete_sel() -> void:
	var ids := g.sel.duplicate() if not g.sel.is_empty() else [g.sel_b]
	if ids == [0]: return
	ask("Demolish this building?" if g.sel.is_empty() else "Disband %d unit%s?" % [ids.size(), "" if ids.size() == 1 else "s"], func(): g.cmd([Sim.C_DELETE, ids]))

func _info(it) -> void:
	info_item = it
	info.visible = it != null and it.has("info")
	if info.visible: info_text.text = it.info.call(); _place_panels(); _place_panels.call_deferred()

func place_info() -> void:
	if g.place_t < 0: return
	place_label.text = "%s\n%s" % [D.BLDS[g.place_t].name, g.place_why if g.place_why != "" else ("Drag it, or tap a spot" if App.touch else "Click to build. Shift for more")]
	place_label.add_theme_color_override("font_color", Ui.BAD if g.place_why != "" else Ui.INK); place_ok.disabled = g.place_why != ""
	place_ok.visible = App.touch

# ---------------------------------------------------------------- messages
func toast(s: String, bad := false, pos := Vector2(-1, 0)) -> void:
	for c in toasts.get_children():
		if c.text == s: toasts.move_child(c, 0); return
	while toasts.get_child_count() > 3: var o := toasts.get_child(toasts.get_child_count() - 1); toasts.remove_child(o); o.queue_free()
	var b := Button.new(); b.text = s; b.focus_mode = FOCUS_NONE; b.size_flags_horizontal = SIZE_SHRINK_CENTER; b.add_theme_font_size_override("font_size", 17)
	for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, Ui.box(Color(.24, .07, .06, .88) if bad else Color(.05, .08, .11, .85), Color(Ui.BAD if bad else Ui.GOLD, .5), 7, 1, 7))
	if pos.x >= 0: b.pressed.connect(func(): g.look(pos.x, pos.y))
	else: b.mouse_filter = MOUSE_FILTER_IGNORE
	toasts.add_child(b); toasts.move_child(b, 0)
	var tw := b.create_tween(); tw.tween_interval(4.5); tw.tween_property(b, "modulate:a", 0.0, .6); tw.tween_callback(b.queue_free)

func jump_alert() -> void:
	if alert_pos.x >= 0: g.look(alert_pos.x, alert_pos.y)

func _nm(i: int) -> String: return "You" if i == g.me else g.sim.nats[i].name

func on_event(e: Array) -> void:
	var s := g.sim; var me := g.me
	match e[0]:
		"alert":
			if e[1] == me:
				alert_pos = Vector2(e[2], e[3]) / 1024.0; toast("You are under attack! Tap to look.", true, alert_pos); mini_map.ping(alert_pos.x, alert_pos.y, Ui.BAD); Sfx.play("alarm", .9, 3.0)
		"shot", "bshot", "melee":
			var p := g.view._pos(e[1])
			if p.x >= 0 and absf(p.x - g.focus.x) < 18 and absf(p.z - g.focus.y) < 14 and g.view.sees(p.x, p.z):
				if e[0] == "melee": Sfx.play("sword", .4, .07)
				elif e[0] == "bshot": Sfx.play("gun" if s.nats[s.bd[e[1]].o].age >= 3 else "arrow", .4, .09)
				else:
					var u: Sim.Unit = s.ud[e[1]]; var t := s.tier_of(u.o, u.k)
					Sfx.play(("cannon" if t >= 3 else "catapult") if u.k == D.SIEGE else ("gun" if t >= 3 or u.k == D.CAV else "arrow"), .75 if u.k == D.SIEGE else .4, .08)
		"boom":
			if Vector2(e[1], e[2]).distance_to(g.focus * 1024) < 18000: Sfx.play("boom", .8, .1)
		"fall":
			if Vector2(e[4], e[5]).distance_to(g.focus * 1024) < 20000: Sfx.play("collapse", .8, .2)
			if e[2] == me and s.tick > 5: toast("Your %s is gone." % D.BLDS[e[3]].name, true, Vector2(e[4], e[5]) / 1024.0)
		"built":
			if e[2] == me: Sfx.play("built", .6, .5)
			if D.is_wonder(e[3]): toast("%s finished the %s." % [_nm(e[2]), D.BLDS[e[3]].name])
			elif e[3] == D.CITY and e[2] == me: toast("New city founded.")
		"placed":
			if D.is_wonder(e[3]) and e[2] != me: toast("%s started building the %s." % [_nm(e[2]), D.BLDS[e[3]].name], s.at_war(me, e[2]))
		"trained":
			if e[2] == me: Sfx.play("ready", .4, 1.0)
		"tech":
			if e[2] == "age":
				toast("%s entered the %s." % [_nm(e[1]), D.AGES[e[3]]])
				if e[1] == me: Sfx.play("age")
			elif e[1] == me: toast("Researched: %s %d" % [D.TECHS[e[2]].name, e[3]]); Sfx.play("tech", .7)
		"broken":
			var b: Sim.Bld = s.bd.get(e[1])
			if b and (e[2] == me or e[3] == me): toast("Your city is broken! Keep enemy infantry out." if e[2] == me else "City broken. Send infantry in to take it!", e[2] == me, Vector2(b.mx(), b.my()) / 1024.0)
		"captured":
			var b: Sim.Bld = s.bd.get(e[1])
			if b: toast("%s captured %s%s." % [_nm(e[3]), "your " if e[2] == me else s.nats[e[2]].name + "'s ", "capital" if e[4] else "city"], e[2] == me, Vector2(b.mx(), b.my()) / 1024.0)
			if e[2] == me or e[3] == me: Sfx.play("alarm" if e[2] == me else "age")
		"grew":
			if e[2] == me: toast("Your city grew.")
		"out":
			toast("%s %s out of the game." % [_nm(e[1]), "are" if e[1] == me else "is"], e[1] == me)
			if e[1] == me and not s.over: _defeated()
		"over": end_screen()
		"count":
			if e[2] != "stop": Sfx.play("bell")
		"notice": toast("%s declared war on %s. Fighting starts in 15 s." % [_nm(e[1]), "you" if e[2] == me else _nm(e[2])], e[2] == me); if e[2] == me or e[1] == me: Sfx.play("horn")
		"offer":
			if e[2] == me: toast("%s offers %s. Open the flag menu to answer." % [_nm(e[1]), "peace" if e[3] == Sim.PEACE else "an alliance"]); Sfx.play("horn", .6)
		"truce":
			if e[1] == me: toast("You just made peace. The truce still holds.", true)
		"full":
			if e[1] == me or e[2] == me: toast("That alliance would be too large.", true)
		"dip":
			toast("%s and %s are now %s." % [_nm(e[1]), "you" if e[2] == me else _nm(e[2]), ["at war", "at peace", "allies"][e[3]]], e[3] == Sim.WAR and (e[1] == me or e[2] == me))
		"tribute":
			if e[2] == me: toast("%s sent you %d %s." % [_nm(e[1]), e[4] * 9 / 10, D.RES[e[3]].to_lower()]); Sfx.play("coin")
		"cpu": toast("%s left. The computer takes over." % s.nats[e[1]].name)
	if e[0] in ["dip", "offer", "notice", "tribute"] and dip_open: open_diplomacy()

# ---------------------------------------------------------------- windows
func _open(title: String, w := 560.0) -> VBoxContainer:
	close_modal()
	modal = Control.new(); modal.set_anchors_and_offsets_preset(PRESET_FULL_RECT); modal.mouse_filter = MOUSE_FILTER_STOP; add_child(modal)
	var shade := ColorRect.new(); shade.color = Color(0, 0, 0, .5); shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT); shade.mouse_filter = MOUSE_FILTER_IGNORE; modal.add_child(shade)
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(PRESET_FULL_RECT); cc.mouse_filter = MOUSE_FILTER_IGNORE; modal.add_child(cc)
	var p := PanelContainer.new(); p.custom_minimum_size.x = w; cc.add_child(p)
	var m := MarginContainer.new(); p.add_child(m)
	for q in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + q, 12)
	var v := Ui.vbox(9); m.add_child(v)
	if title != "": var l := Ui.label(title, 28, Ui.GOLD, true); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	return v

func close_modal() -> void:
	if modal: modal.queue_free(); modal = null
	dip_open = false

func close_top() -> bool:
	if modal == null: return false
	if g.ended: return true
	close_modal()
	if g.paused: toggle_pause()
	return true

func ask(q: String, yes: Callable) -> void:
	var v := _open(q, 420); var h := Ui.hbox(12); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h)
	h.add_child(Ui.button("No", close_modal, 22, 150)); h.add_child(Ui.button("Yes", func(): close_modal(); yes.call(), 22, 150))

func toggle_pause() -> void:
	if Net.active: return
	g.paused = not g.paused; pause_label.visible = g.paused and modal == null

func open_menu() -> void:
	if g.ended: end_screen(); return
	var v := _open("Marchlands", 440)
	if not Net.active: g.paused = true; pause_label.visible = false
	var back := func(): close_modal(); g.paused = false
	v.add_child(Ui.button("Back to the match", back, 22))
	if not Net.active:
		var h := Ui.hbox(); v.add_child(h); h.add_child(Ui.label("Speed", 20))
		for s in [0.5, 1.0, 1.5, 2.0, 3.0]:
			var b := Ui.button("×%s" % s, func(): g.speed = s; open_menu(), 18, 66); b.disabled = g.speed == s; b.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(b)
	v.add_child(Ui.button("Settings", func(): var q := _open("Settings", 480); Ui.settings(q, open_menu), 22))
	v.add_child(Ui.button("How to play", func(): var q := _open("How to play", 860); Ui.help(q, open_menu), 22))
	if N().alive and not g.spectate: v.add_child(Ui.button("Resign", func(): ask("Give up this match?", func(): g.paused = false; g.cmd([Sim.C_RESIGN])), 22))
	v.add_child(Ui.button("Leave" if Net.active or g.spectate else "Save and leave", leave, 22))

func leave() -> void:
	if not Net.active and not g.ended:
		g.save_match()
	Net.leave(); get_tree().change_scene_to_file("res://scenes/main.tscn")

func net_lost(why: String) -> void:
	if g.ended: return
	g.ended = true; var v := _open("Connection lost", 460)
	var l := Ui.label(why, 18); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	v.add_child(Ui.button("Go on against the computer", func():
		g.ended = false; close_modal(); g.turns.clear()
		for n in g.sim.nats:
			if n.id != g.me and n.alive: g.pending.append([n.id, Sim.C_CPU]), 22))
	v.add_child(Ui.button("Main menu", leave, 22))

func _defeated() -> void:
	var v := _open("Your nation has fallen", 460)
	v.add_child(Ui.button("Keep watching", func(): close_modal(); g.view.set_reveal(true), 22))
	v.add_child(Ui.button("Main menu", func(): Game.clear_save(); g.ended = true; leave(), 22)); Sfx.play("defeat")

func open_diplomacy() -> void:
	var s := g.sim; var v := _open("Nations", 860); dip_open = true
	if s.cfg.mode != 2: var q := Ui.label("Teams are fixed in this match. You can still send resources to allies." if s.cfg.mode == 1 else "Free-for-all: everyone is at war with everyone.", 16, Ui.DIM); q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(q)
	var th := Ui.hbox(6); th.add_child(Ui.label("Send:", 17))
	for r in 6:
		if r == 5 and N().age < 4: continue
		var b := Ui.button("", func(): trib_res = r; open_diplomacy(), 16, 58); b.icon = Ui.icon(RI[r]); b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.custom_minimum_size.y = 48; if trib_res == r: b.add_theme_stylebox_override("normal", Slots.bg("on"))
		b.modulate = Color(1, 1, 1, 1) if trib_res == r else Color(1, 1, 1, .55); th.add_child(b)
	th.add_child(Ui.label("  %s (you have %d)" % [D.RES[trib_res], N().res[trib_res] / 1000], 16, Ui.DIM))
	if s.cfg.mode != 0: v.add_child(th)
	var n := s.nats.size()
	for i in n:
		if i == g.me: continue
		var q := s.nats[i]; var h := Ui.hbox(8); v.add_child(h)
		var sw := ColorRect.new(); sw.color = D.COLORS[q.color]; sw.custom_minimum_size = Vector2(22, 48); h.add_child(sw)
		var l := Ui.label("%s\n%s, %s" % [q.name, D.NATIONS[q.nat].name, D.AGES[q.age]], 16, Ui.INK if q.alive else Color(Ui.INK, .4)); l.custom_minimum_size.x = 220; h.add_child(l)
		var st: int = s.dip[g.me * n + i]
		var l2 := Ui.label(["At war", "At peace", "Allies"][st] if q.alive else "Out", 18, [Ui.BAD, Ui.INK, Ui.GOOD][st]); l2.custom_minimum_size.x = 90; h.add_child(l2)
		if not q.alive or not N().alive: continue
		if s.cfg.mode == 2:
			var of: Array = s.offers.get(i * n + g.me, [-1, 0]); var mine: Array = s.offers.get(g.me * n + i, [-1, 0])
			if st != Sim.WAR and st != Sim.ALLY: h.add_child(Ui.button("War soon" if s.notices.has(g.me * n + i) else "Declare war", func(): g.cmd([Sim.C_DIP, i, Sim.WAR]); close_modal(), 16, 116))
			if st == Sim.WAR: h.add_child(_offer_btn("peace", of[0] == Sim.PEACE, mine[0] == Sim.PEACE, func(): g.cmd([Sim.C_DIP, i, Sim.PEACE]); close_modal()))
			if st == Sim.PEACE: h.add_child(_offer_btn("alliance", of[0] == Sim.ALLY, mine[0] == Sim.ALLY, func(): g.cmd([Sim.C_DIP, i, Sim.ALLY]); close_modal()))
			if st == Sim.ALLY: h.add_child(Ui.button("End alliance", func(): g.cmd([Sim.C_DIP, i, Sim.PEACE]); close_modal(), 16, 130))
		if s.cfg.mode == 2 or st == Sim.ALLY:
			var b := Ui.button("Send 100", func(): g.cmd([Sim.C_TRIBUTE, i, trib_res, 100]); Sfx.play("coin"); close_modal(), 16, 100); b.disabled = N().res[trib_res] < 100000; h.add_child(b)
	v.add_child(Ui.button("Close", close_modal, 20))

func _offer_btn(what: String, got: bool, sent: bool, cb: Callable) -> Button:
	var b := Ui.button(("Accept " if got else ("Asked for " if sent else "Offer ")) + what, cb, 16, 150); b.disabled = sent and not got
	if got: b.modulate = Color(1.2, 1.15, .7)
	return b

func end_screen() -> void:
	var s := g.sim; var won: bool = s.winners.has(g.me)
	var v := _open("Watching: match over" if g.spectate else ("Victory!" if won else "Defeat"), 780)
	var how: String = {"conquest": "No rival was left standing.", "territory": "70% of the land was held.", "wonders": "The wonders stood unmatched.", "capital": "The capital was lost."}.get(s.win_how, "")
	var l := Ui.label("%s  Winner: %s" % [how, ", ".join(Array(s.winners).map(func(i): return s.nats[i].name))], 18); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	var gr := GridContainer.new(); gr.columns = 7; gr.add_theme_constant_override("h_separation", 26); gr.add_theme_constant_override("v_separation", 7); gr.size_flags_horizontal = SIZE_SHRINK_CENTER; v.add_child(gr)
	for q in ["", "Nation", "Score", "Age", "Kills", "Losses", "Cities taken"]: gr.add_child(Ui.label(q, 15, Ui.DIM))
	var list := range(s.nats.size()); list.sort_custom(func(a, b): return s.score(a) > s.score(b))
	for i in list:
		var n := s.nats[i]; var sw := ColorRect.new(); sw.color = D.COLORS[n.color]; sw.custom_minimum_size = Vector2(18, 18); gr.add_child(sw)
		for q in [n.name, s.score(i), D.AGES[n.age], n.kills, n.lost, n.taken]: gr.add_child(Ui.label(str(q), 17, Ui.GOLD if s.winners.has(i) else Ui.INK))
	var h := Ui.hbox(12); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h)
	h.add_child(Ui.button("Look around", func(): close_modal(); g.view.set_reveal(true), 20, 180))
	if not Net.active and not App.match_cfg.is_empty(): h.add_child(Ui.button("Play again", func(): App.match_cfg.seed = randi() % 1000000; get_tree().reload_current_scene(), 20, 180))
	h.add_child(Ui.button("Main menu", leave, 20, 180))
	Sfx.play("victory" if won else "defeat")
