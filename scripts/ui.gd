class_name Ui
## Look of the interface: colours, theme, small helpers.

const INK := Color("f3ead6")
const DIM := Color("a9b4bd")
const GOLD := Color("e8c25a")
const BG := Color(0.07, 0.105, 0.14, 0.94)
const BG2 := Color(0.12, 0.17, 0.22, 1.0)
const BAD := Color("ff6b5a")
const GOOD := Color("7fe08a")
static var _theme: Theme
static var _icons := {}
static var font: FontFile

static func icon(name: String) -> Texture2D:
	if not _icons.has(name):
		var p := "res://assets/ui/icons/%s.png" % name
		_icons[name] = load(p) if ResourceLoader.exists(p) else null
	return _icons[name]

static func box(bg: Color, border := Color(0, 0, 0, 0), radius := 8, bw := 0, pad := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = border; s.set_border_width_all(bw); s.set_corner_radius_all(radius); s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s

static func theme() -> Theme:
	if _theme: return _theme
	var t := Theme.new()
	font = load("res://assets/fonts/Rubik-Variable.ttf")
	var f := FontVariation.new(); f.base_font = font; f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500}
	t.default_font = f; t.default_font_size = 18
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("panel", "PanelContainer", box(BG, Color(GOLD, .55), 10, 2, 10))
	t.set_stylebox("panel", "Panel", box(BG, Color(GOLD, .55), 10, 2, 10))
	for st in [["normal", BG2, Color(GOLD, .35)], ["hover", BG2.lightened(.12), Color(GOLD, .8)], ["pressed", BG2.darkened(.3), GOLD], ["disabled", Color(BG2, .5), Color(1, 1, 1, .08)], ["focus", Color(0, 0, 0, 0), Color(0, 0, 0, 0)]]:
		t.set_stylebox(st[0], "Button", box(st[1], st[2], 8, 2, 8))
		t.set_stylebox(st[0], "OptionButton", box(st[1], st[2], 8, 2, 8))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: t.set_color(c, "Button", INK); t.set_color(c, "OptionButton", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, .35))
	t.set_stylebox("normal", "LineEdit", box(Color(0, 0, 0, .35), Color(GOLD, .4), 6, 2, 8)); t.set_stylebox("focus", "LineEdit", box(Color(0, 0, 0, .35), GOLD, 6, 2, 8))
	t.set_color("font_color", "LineEdit", INK)
	t.set_stylebox("panel", "PopupMenu", box(BG, Color(GOLD, .55), 8, 2, 6)); t.set_color("font_color", "PopupMenu", INK); t.set_font_size("font_size", "PopupMenu", 20)
	t.set_constant("v_separation", "PopupMenu", 12)
	t.set_stylebox("background", "ProgressBar", box(Color(0, 0, 0, .5), Color(0, 0, 0, 0), 4, 0, 0)); t.set_stylebox("fill", "ProgressBar", box(GOOD, Color(0, 0, 0, 0), 4, 0, 0))
	t.set_stylebox("slider", "HSlider", box(Color(0, 0, 0, .5), Color(0, 0, 0, 0), 4, 0, 4)); t.set_stylebox("grabber_area", "HSlider", box(GOLD, Color(0, 0, 0, 0), 4, 0, 4)); t.set_stylebox("grabber_area_highlight", "HSlider", box(GOLD, Color(0, 0, 0, 0), 4, 0, 4))
	_theme = t
	return t

static func label(text: String, size := 18, col := INK, bold := false) -> Label:
	var l := Label.new(); l.text = text; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col)
	if bold:
		var f := FontVariation.new(); f.base_font = font if font else load("res://assets/fonts/Rubik-Variable.ttf"); f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}; l.add_theme_font_override("font", f)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func button(text: String, cb: Callable, size := 20, min_w := 0) -> Button:
	var b := Button.new(); b.text = text; b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(min_w, 52); b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): Sfx.play("ui"); cb.call())
	return b

static func hbox(sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", sep); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; return h
static func vbox(sep := 8) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; return v

static func cost_text(c: PackedInt32Array, have: PackedInt64Array) -> String:
	var parts := []
	for i in 6:
		if c[i] > 0: parts.append("[color=%s]%d %s[/color]" % ["#ff6b5a" if have[i] < c[i] * 1000 else "#f3ead6", c[i], Defs.RES[i]])
	return "  ".join(parts)

static func settings(v: VBoxContainer, back: Callable) -> void:
	var h := hbox(); v.add_child(h); var l := label("Graphics", 20); l.custom_minimum_size.x = 130; h.add_child(l)
	for i in 3:
		var b := button(["Low", "Medium", "High"][i], func():
			App.quality = i; App.apply(); App.save()
			for c in h.get_children():
				if c is Button: c.disabled = c.text == ["Low", "Medium", "High"][i], 18, 90)
		b.disabled = App.quality == i; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
	var st := hbox(); v.add_child(st); var sl := label("Style", 20); sl.custom_minimum_size.x = 130; st.add_child(sl)
	for i in 2:
		var b := button(["Modern", "Color cycling"][i], func():
			App.set_cycling(i == 1)
			for c in st.get_children():
				if c is Button: c.disabled = (c.text == "Color cycling") == App.cycling, 18, 90)
		b.disabled = App.cycling == (i == 1); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; st.add_child(b)
	for q in [["Sound", "sound"], ["Music", "music"]]:
		var r := hbox(); v.add_child(r); var t := label(q[0], 20); t.custom_minimum_size.x = 130; r.add_child(t)
		var s := HSlider.new(); s.min_value = 0; s.max_value = 1; s.step = .05; s.value = App.get(q[1]); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.custom_minimum_size = Vector2(0, 48); s.size_flags_vertical = Control.SIZE_FILL
		s.value_changed.connect(func(x): App.set(q[1], x); App.save(); Sfx.set_music(true); Sfx.play("ui")); r.add_child(s)
	var c := button("Beginner tips: %s" % ("on" if App.hints else "off"), func(): pass, 20); c.pressed.connect(func(): App.hints = not App.hints; App.save(); c.text = "Beginner tips: %s" % ("on" if App.hints else "off")); v.add_child(c)
	if not OS.has_feature("mobile"): v.add_child(button("Full screen (F11)", App.toggle_fullscreen, 20))
	v.add_child(button("Back", back, 20))

static func help(v: VBoxContainer, back: Callable) -> void:
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(830, 430); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc)
	var t := RichTextLabel.new(); t.bbcode_enabled = true; t.fit_content = true; t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.mouse_filter = Control.MOUSE_FILTER_PASS
	t.add_theme_font_size_override("normal_font_size", 17); t.add_theme_font_size_override("bold_font_size", 19)
	t.text = """[b][color=#e8c25a]Winning[/color][/b]
Conquer every rival, take a capital and hold it for two minutes, hold 70% of the land, or lead by 6 wonder points.

[b][color=#e8c25a]Land[/color][/b]
You can only build inside your borders. Cities, temples, forts and Civics push them out. New cities must stand apart from old ones.

[b][color=#e8c25a]Economy[/color][/b]
Resources flow in steadily while citizens work. The number under each resource is income per 30 seconds; "max" means Commerce must rise first. Caravans travel between cities and earn wealth. Rare goods inside your borders give bonuses.

[b][color=#e8c25a]Research[/color][/b]
The Library holds Military, Civics, Commerce and Science. Enough levels open the next age.

[b][color=#e8c25a]War[/color][/b]
Heavy infantry beats cavalry, cavalry beats ranged and siege, ranged beats heavy infantry. Siege breaks buildings. When a city is broken, walk infantry in to capture it. Enemy land wears your army down: bring a Supply Wagon.

[b][color=#e8c25a]Picture style[/color][/b]
Settings offers Modern and Color cycling. Color cycling draws in big pixels with 256 colors; water, borders and fire move only because their colors rotate.

[b][color=#e8c25a]Touch[/color][/b]
Tap to select, tap again to give an order. Drag to move the map, pinch to zoom. Hold, then drag, to select a group. Double tap a unit to take all of its kind. Hold a button to read about it.

[b][color=#e8c25a]Mouse and keyboard[/color][/b]
Left click or drag selects, right click orders, wheel zooms, arrows or middle drag move the map. Q-T, A-G and Z-B press the command buttons. Ctrl+1 to 9 stores a group. H capital, L Library, M army, full stop for idle citizens, Space for the last alarm, P pause."""
	sc.add_child(t); v.add_child(button("Back", back, 20))
