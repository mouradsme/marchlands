extends Control
## Main menu, match setup and the multiplayer lobby.

const D := preload("res://scripts/defs.gd")
var root: Control
var players := []                 # {name, nation, team, color, cpu, diff, peer}
var opt := {map = 0, biome = 0, mode = 0, pace = 1, reveal = 0}
var online := false
var chat_label: Label
var status_label: Label
var _screen := ""

func _ready() -> void:
	theme = Ui.theme(); set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := TextureRect.new(); bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT); bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/ui/title.jpg"): bg.texture = load("res://assets/ui/title.jpg")
	add_child(bg)
	Net.lobby_changed.connect(_net_lobby); Net.status.connect(_status); Net.start_match.connect(_net_start)
	Net.ended.connect(func(why): if online: online = false; main(); _status(why, true))
	Sfx.set_music(true)
	if Net.active: Net.leave()
	main()

func _clear(name: String) -> void:
	_screen = name
	if root: root.queue_free()
	root = Control.new(); root.set_anchors_and_offsets_preset(PRESET_FULL_RECT); root.mouse_filter = MOUSE_FILTER_IGNORE; add_child(root)

func _panel(w: float, title := "") -> VBoxContainer:
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(PRESET_FULL_RECT); root.add_child(cc)
	var p := PanelContainer.new(); p.custom_minimum_size.x = w; cc.add_child(p)
	var m := MarginContainer.new(); p.add_child(m)
	for q in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + q, 10)
	var v := Ui.vbox(9); m.add_child(v)
	if title != "": var l := Ui.label(title, 28, Ui.GOLD, true); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	return v

func _status(s: String, bad := false) -> void:
	if status_label and is_instance_valid(status_label):
		status_label.text = s; status_label.add_theme_color_override("font_color", Ui.BAD if bad else Ui.INK)

func main() -> void:
	_clear("main"); online = false
	var ins := 60.0
	var sh := ColorRect.new(); sh.color = Color(.04, .07, .1, .78); sh.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE); sh.offset_right = 440; root.add_child(sh)
	var v := Ui.vbox(10); v.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE); v.offset_left = ins; v.offset_right = 400; v.offset_top = 40; v.offset_bottom = -20; root.add_child(v)
	v.add_child(Ui.label("Marchlands", 52, Ui.GOLD, true))
	v.add_child(Ui.label("Raise cities. Push your borders. Rule the age.", 16, Ui.INK))
	var sp := Control.new(); sp.custom_minimum_size.y = 12; v.add_child(sp)
	if _has_save(): v.add_child(Ui.button("Continue match", func(): App.resume = true; get_tree().change_scene_to_file("res://scenes/game.tscn"), 24))
	for q in [["Play against the computer", solo], ["Multiplayer", multi], ["Settings", settings], ["How to play", help]]: v.add_child(Ui.button(q[0], q[1], 24))
	if not OS.has_feature("mobile"): v.add_child(Ui.button("Quit", func(): get_tree().quit(), 24))
	status_label = Ui.label("", 16); status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(status_label)
	var ver := Ui.label("Version " + str(ProjectSettings.get_setting("application/config/version")), 13, Ui.DIM); v.add_child(ver)

func _has_save() -> bool:
	var f := FileAccess.open(App.MATCH_SAVE, FileAccess.READ)
	if f == null or f.get_length() < 100: return false
	f.get_32(); return f.get_32() == D.VERSION

func settings() -> void: _clear("settings"); Ui.settings(_panel(500, "Settings"), main)
func help() -> void: _clear("help"); Ui.help(_panel(880, "How to play"), main)

# ---------------------------------------------------------------- setup
func solo() -> void:
	online = false; players = []
	players.append({name = App.player_name, nation = App.nation, team = 0, color = 0, cpu = false, diff = 1, peer = 1})
	_add_cpu(); setup()

func _add_cpu() -> void:
	if players.size() >= 8: return
	var used := players.map(func(p): return p.nation); var free := range(8).filter(func(i): return not used.has(i))
	var cols := players.map(func(p): return p.color); var fc := range(8).filter(func(i): return not cols.has(i))
	var na: int = free[randi() % free.size()]
	players.append({name = D.NATIONS[na].name, nation = na, team = players.size() % 2, color = fc[0], cpu = true, diff = players[-1].diff if players[-1].cpu else 1, peer = 0})

func _changed() -> void:
	if online and Net.is_host: Net.set_lobby(players, opt)
	setup()

func _drop(items: Array, cur: int, cb: Callable, w: float, off := false) -> Button:
	var b := OptionButton.new(); b.focus_mode = FOCUS_NONE; b.custom_minimum_size = Vector2(w, 46); b.fit_to_longest_item = false; b.clip_text = true; b.add_theme_font_size_override("font_size", 17)
	for q in items: b.add_item(q)
	b.selected = cur; b.disabled = off
	b.item_selected.connect(func(i): Sfx.play("ui"); cb.call(i))
	return b

func _step(arr: Array, d: int, i: int, key: String, n: int) -> void:
	arr[i][key] = posmod(arr[i][key] + d, n); _changed()

func setup() -> void:
	_clear("setup")
	var host := not online or Net.is_host
	var v := _panel(1120, "Match setup" if not online else ("Your lobby" if host else "Lobby"))
	if online:
		status_label = Ui.label(Net.join_text() if host else "Waiting for the host to start.", 17, Ui.GOLD); status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(status_label)
	var h := Ui.hbox(18); v.add_child(h)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(700, 440 if not online else 410); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; h.add_child(sc)
	var l := Ui.vbox(5); l.size_flags_horizontal = SIZE_EXPAND_FILL; sc.add_child(l)
	for i in players.size():
		var p: Dictionary = players[i]; var r := Ui.hbox(6); l.add_child(r)
		var mine: bool = (p.peer == Net.my_id()) if online else not p.cpu
		var edit: bool = mine or (host and p.cpu)
		var cb := Button.new(); cb.custom_minimum_size = Vector2(46, 46); cb.focus_mode = FOCUS_NONE; cb.disabled = not edit
		for st in ["normal", "hover", "pressed", "disabled"]: cb.add_theme_stylebox_override(st, Ui.box(D.COLORS[p.color], Color(1, 1, 1, .5), 8, 2, 4))
		cb.pressed.connect(func():
			var c: int = p.color
			for k in 8:
				c = (c + 1) % 8
				if players.all(func(q): return q.color != c): break
			_edit(i, "color", c))
		r.add_child(cb)
		if mine and not online:
			var e := LineEdit.new(); e.text = p.name; e.max_length = 12; e.custom_minimum_size = Vector2(150, 46); e.text_changed.connect(func(t): p.name = t; App.player_name = t; App.save()); r.add_child(e)
		else:
			var nl := Ui.label(p.name + (" (you)" if mine else ""), 17, Ui.GOLD if mine else Ui.INK); nl.custom_minimum_size = Vector2(150, 0); nl.clip_text = true; r.add_child(nl)
		r.add_child(_drop(D.NATIONS.map(func(n): return n.name), p.nation, func(k): _edit(i, "nation", k), 150, not edit))
		if opt.mode == 1: r.add_child(_drop(["Team 1", "Team 2", "Team 3", "Team 4"], p.team, func(k): _edit(i, "team", k), 112, not edit))
		if p.cpu:
			r.add_child(_drop(D.DIFFS, p.diff, func(k): _edit(i, "diff", k), 112, not host))
			if host and players.size() > 2:
				var x := Ui.button("✕", func(): players.remove_at(i); _changed(), 18, 46); x.custom_minimum_size.y = 46; r.add_child(x)
	if host and players.size() < 8:
		var a := Ui.button("+ Add a computer player", func(): _add_cpu(); _changed(), 18); l.add_child(a)
	var me_p: Dictionary = {}
	for p in players:
		if (p.peer == Net.my_id()) if online else not p.cpu: me_p = p
	if not me_p.is_empty():
		var nd := Ui.label("%s: %s" % [D.NATIONS[me_p.nation].name, D.NATIONS[me_p.nation].desc], 15, Ui.DIM); nd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_child(nd)
	var o := Ui.vbox(7); o.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(o)
	for q in [["Mode", "mode", D.MODES], ["Map", "map", D.MAPS], ["Land", "biome", D.BIOMES], ["Speed", "pace", ["Relaxed", "Standard", "Quick"]], ["Fog", "reveal", ["Fog of war", "All visible"]]]:
		var r := Ui.hbox(8); o.add_child(r); var t := Ui.label(q[0], 18); t.custom_minimum_size.x = 70; r.add_child(t)
		var dd := _drop(q[2], opt[q[1]], func(k): opt[q[1]] = k; _changed(), 220, not host); dd.size_flags_horizontal = SIZE_EXPAND_FILL; r.add_child(dd)
	var mt := Ui.label(["Every nation for itself. Last one standing wins.", "Fixed teams share sight and win together.", "Everyone starts at peace. Make allies, break treaties, declare war."][opt.mode], 15, Ui.DIM); mt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; mt.custom_minimum_size.x = 300; o.add_child(mt)
	var why := _problem()
	if why != "": var w := Ui.label(why, 16, Ui.BAD); w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; w.custom_minimum_size.x = 300; o.add_child(w)
	var b := Ui.hbox(12); v.add_child(b); b.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(Ui.button("Back", func(): Net.leave(); main(), 22, 180))
	if host: var s := Ui.button("Start", _start, 24, 260); s.disabled = why != ""; b.add_child(s)

func _edit(i: int, key: String, val: int) -> void:
	if online and not Net.is_host: Net.ask_edit(key, val); return
	players[i][key] = val
	if players[i].cpu and key == "nation": players[i].name = D.NATIONS[val].name
	if not players[i].cpu and key == "nation" and (not online or players[i].peer == 1): App.nation = val; App.save()
	_changed()

func _problem() -> String:
	if players.size() < 2: return "Add an opponent."
	if opt.mode == 1:
		var t := {}
		for p in players: t[p.team] = 1
		if t.size() < 2: return "Put at least one player on another team."
	return ""

func cfg() -> Dictionary:
	var ps := []; var names := {}
	for p in players:
		var nm: String = p.name.strip_edges() if p.name.strip_edges() != "" else "Player"
		var k := 2
		while names.has(nm): nm = "%s %d" % [p.name, k]; k += 1
		names[nm] = 1
		ps.append({name = nm, nation = p.nation, team = p.team, color = p.color, cpu = p.cpu, diff = p.diff})
	return {seed = randi() % 1000000, size = D.SIZES[ps.size()], map = opt.map, biome = opt.biome, mode = opt.mode, pace = [100, 150, 220][opt.pace], reveal = opt.reveal == 1, players = ps, me = 0}

func _start() -> void:
	if online: Net.start(cfg()); return
	App.match_cfg = cfg(); App.resume = false
	get_tree().change_scene_to_file("res://scenes/game.tscn")

# ---------------------------------------------------------------- multiplayer
func multi() -> void:
	_clear("multi"); online = false
	var v := _panel(720, "Multiplayer")
	var r := Ui.hbox(10); v.add_child(r); r.add_child(Ui.label("Your name", 19))
	var e := LineEdit.new(); e.text = App.player_name; e.max_length = 12; e.custom_minimum_size = Vector2(240, 50); e.text_changed.connect(func(t): App.player_name = t; App.save()); r.add_child(e)
	v.add_child(Ui.button("Host a match", func():
		var why := Net.host(App.player_name, App.nation)
		if why != "": _status(why, true)
		else: online = true; players = Net.players; opt = Net.opt; setup(), 22))
	var j := Ui.hbox(10); v.add_child(j); j.add_child(Ui.label("Join", 19))
	var a := LineEdit.new(); a.placeholder_text = "Room code or address"; a.size_flags_horizontal = SIZE_EXPAND_FILL; a.custom_minimum_size.y = 50; j.add_child(a)
	j.add_child(Ui.button("Join", func(): _join(a.text), 20, 120))
	a.text_submitted.connect(func(t): _join(t))
	v.add_child(Ui.label("Matches on this network", 17, Ui.DIM))
	var list := Ui.vbox(6); v.add_child(list); list.name = "found"
	Net.found_cb = func(found: Dictionary):
		if _screen != "multi" or not is_instance_valid(list): return
		for c in list.get_children(): c.queue_free()
		for ip in found: list.add_child(Ui.button("%s  (%s)" % [found[ip], ip], func(): _join(ip), 18))
		if found.is_empty(): list.add_child(Ui.label("Searching…", 16, Ui.DIM))
	Net.search(true); Net.found_cb.call({})
	status_label = Ui.label("Players on the same Wi-Fi find each other here. Over the internet, the host must open UDP port %d on the router, or everyone can share a VPN such as a virtual LAN." % Net.PORT, 15, Ui.DIM); status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(status_label)
	v.add_child(Ui.button("Back", func(): Net.leave(); main(), 20))

func _join(t: String) -> void:
	var why := Net.join(t, App.player_name, App.nation)
	if why != "": _status(why, true)
	else: _status("Connecting…")

func _net_lobby() -> void:
	online = true; players = Net.players; opt = Net.opt; Net.search(false); setup()

func _net_start(c: Dictionary) -> void:
	App.match_cfg = c; App.resume = false
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _screen == "main": get_tree().quit()
		else: Net.leave(); main()
