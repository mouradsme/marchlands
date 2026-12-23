class_name Slots extends Control
## A grid of icon buttons drawn by one control. Each item is a dictionary:
## icon, col (tint/border), text (bottom), top (corner), key, off (greyed), prog 0..1, on (highlight), cb, info (Callable returning text)

signal info(item)                 # item under the pointer, or null
var items := []
var cols := 5
var cell := Vector2(76, 76)
var gap := 5.0
var down := -1
var over := -1
var held := 0.0
static var _bg := {}

func _init(c := 5, size_px := 76.0) -> void:
	cols = c; cell = Vector2(size_px, size_px)
	mouse_filter = MOUSE_FILTER_IGNORE
	mouse_exited.connect(func(): _over(-1))

func put(list: Array) -> void:
	items = list
	var n := 0
	for i in items.size():
		if items[i] != null: n = i + 1
	var rows := ceili(n / float(cols))
	custom_minimum_size = Vector2(mini(n, cols) * (cell.x + gap) - gap if n else 0.0, rows * (cell.y + gap) - gap if n else 0.0)
	size = custom_minimum_size
	mouse_filter = MOUSE_FILTER_STOP if n else MOUSE_FILTER_IGNORE
	queue_redraw()

func rect(i: int) -> Rect2: return Rect2(Vector2(i % cols, i / cols) * (cell + Vector2(gap, gap)), cell)

func at(p: Vector2) -> int:
	for i in items.size():
		if items[i] != null and rect(i).grow(gap * .5).has_point(p): return i
	return -1

func _has_point(p: Vector2) -> bool: return at(p) >= 0

func _over(i: int) -> void:
	if i == over: return
	over = i; info.emit(items[i] if i >= 0 and i < items.size() else null); queue_redraw()

func _process(delta: float) -> void:
	if down >= 0: held += delta

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion: _over(at(e.position))
	elif e is InputEventMouseButton and (e.button_index == MOUSE_BUTTON_LEFT or e.button_index == MOUSE_BUTTON_RIGHT):
		accept_event()
		if e.pressed:
			down = at(e.position); held = 0.0; _over(down); queue_redraw()
		else:
			var i := at(e.position)
			if i >= 0 and i == down and not (App.touch and held > .45): fire(i, e.button_index == MOUSE_BUTTON_RIGHT)
			down = -1; queue_redraw()
			if App.touch:
				await get_tree().create_timer(1.6).timeout
				if down < 0: _over(-1)

func fire(i: int, alt := false) -> void:
	if i < 0 or i >= items.size() or items[i] == null: return
	var it: Dictionary = items[i]
	if alt and it.has("alt"): it.alt.call(); return
	if it.has("cb"): it.cb.call()

static func bg(id: String) -> StyleBoxFlat:
	if _bg.is_empty():
		_bg["n"] = Ui.box(Color(.13, .19, .25, .96), Color(Ui.GOLD, .45), 9, 2, 0)
		_bg["h"] = Ui.box(Color(.2, .28, .36, 1), Color(Ui.GOLD, .95), 9, 2, 0)
		_bg["d"] = Ui.box(Color(.08, .12, .16, 1), Ui.GOLD, 9, 3, 0)
		_bg["o"] = Ui.box(Color(.09, .12, .15, .9), Color(1, 1, 1, .1), 9, 2, 0)
		_bg["on"] = Ui.box(Color(.32, .27, .1, 1), Ui.GOLD, 9, 3, 0)
	return _bg[id]

func _draw() -> void:
	var f := get_theme_default_font()
	for i in items.size():
		if items[i] == null: continue
		var it: Dictionary = items[i]; var r := rect(i); var off: bool = it.get("off", false)
		draw_style_box(bg("d" if i == down else ("on" if it.get("on", false) else ("o" if off else ("h" if i == over and not App.touch else "n")))), r)
		if it.has("col"): draw_rect(Rect2(r.position + Vector2(4, 4), r.size - Vector2(8, 8)), it.col)
		var tx: Texture2D = Ui.icon(it.icon) if it.get("icon", "") != "" else null
		var has_t: bool = it.get("text", "") != ""
		var pad := 5.0 if i != down else 8.0
		if tx:
			var s := minf(r.size.x - pad * 2, r.size.y - pad * 2 - (11.0 if has_t and r.size.y > 60 else 0.0))
			draw_texture_rect(tx, Rect2(r.position + Vector2((r.size.x - s) * .5, pad), Vector2(s, s)), false, Color(1, 1, 1, .32) if off else Color.WHITE)
		if it.get("prog", -1.0) >= 0:
			draw_rect(Rect2(r.position + Vector2(5, r.size.y - 11), Vector2(r.size.x - 10, 6)), Color(0, 0, 0, .7))
			draw_rect(Rect2(r.position + Vector2(5, r.size.y - 11), Vector2((r.size.x - 10) * it.prog, 6)), it.get("pcol", Ui.GOOD))
		if has_t:
			var fs: int = it.get("fs", 15)
			var y := r.end.y - 6 - (8 if it.has("prog") else 0)
			if tx == null: y = r.position.y + r.size.y * .5 + fs * .36
			while fs > 10 and f.get_string_size(it.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 6: fs -= 1
			_txt(f, Vector2(r.position.x, y), it.text, r.size.x, fs, it.get("tcol", Ui.BAD if off and it.get("poor", false) else (Color(Ui.INK, .5) if off else Ui.INK)), HORIZONTAL_ALIGNMENT_CENTER)
		if it.get("top", "") != "": _txt(f, r.position + Vector2(6, 19), it.top, r.size.x - 12, 16, Ui.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		if it.get("key", "") != "" and not App.touch: _txt(f, r.position + Vector2(6, 17), it.key, r.size.x - 12, 13, Color(Ui.INK, .65), HORIZONTAL_ALIGNMENT_LEFT)

func _txt(f: Font, p: Vector2, s: String, w: float, fs: int, c: Color, al: int) -> void:
	draw_string_outline(f, p, s, al, w, fs, 5, Color(0, 0, 0, .8)); draw_string(f, p, s, al, w, fs, c)
