extends SceneTree
func _init() -> void:
	var out := Image.create(4 * 150, 150, false, Image.FORMAT_RGB8)
	for st in 4:
		var m := MapGen.new(); m.generate(7 + st, 108, st, 4)
		for i in m.w * m.w: out.set_pixel(st * 150 + i % m.w, i / m.w, [Color("6fa046"), Color("3377bb"), Color("1f5a2a"), Color("888070"), Color("88bbdd")][m.cells[i]])
		for p in m.starts: out.fill_rect(Rect2i(st * 150 + p.x - 2, p.y - 2, 4, 4), Color.RED)
		for g in m.goods: out.fill_rect(Rect2i(st * 150 + g[1], g[2], 2, 2), Color.YELLOW)
		for g in m.oils: out.fill_rect(Rect2i(st * 150 + g.x, g.y, 2, 2), Color.BLACK)
	out.resize(1800, 450, Image.INTERPOLATE_NEAREST); out.save_png("res://build/maps.png"); quit()
