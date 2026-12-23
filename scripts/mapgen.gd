class_name MapGen
## Builds the map from a seed with integer maths, so every device gets the same one.
## Cells: 0 grass, 1 water, 2 tree, 3 mountain, 4 ford (walkable, shallow)

var w := 0
var cells: PackedByteArray
var starts: Array = []   # Vector2i per seat
var goods: Array = []    # [kind, cx, cy]
var oils: Array = []     # Vector2i
var s := 1

func rnd(n: int) -> int:
	s = (s * 1103515245 + 12345) & 0x7fffffff
	return (s >> 8) % n

static func _h(x: int, y: int, k: int) -> int:
	var v := (x * 374761393 + y * 668265263 + k * 1274126177) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1103515245) & 0x7fffffff
	return ((v ^ (v >> 16)) & 1023)

## Smooth integer noise, 0..1023
static func noise(x: int, y: int, cell: int, k: int) -> int:
	var gx := x / cell; var gy := y / cell
	var fx := (x % cell) * 1024 / cell; var fy := (y % cell) * 1024 / cell
	fx = fx * fx / 1024 * (3072 - 2 * fx) / 1024
	fy = fy * fy / 1024 * (3072 - 2 * fy) / 1024
	var a := _h(gx, gy, k) * (1024 - fx) + _h(gx + 1, gy, k) * fx
	var b := _h(gx, gy + 1, k) * (1024 - fx) + _h(gx + 1, gy + 1, k) * fx
	return (a / 1024 * (1024 - fy) + b / 1024 * fy) / 1024

# cos and sin of k/16 turns, times 1024
const COS := [1024, 946, 724, 392, 0, -392, -724, -946, -1024, -946, -724, -392, 0, 392, 724, 946]

func at(x: int, y: int) -> int:
	return cells[y * w + x] if x >= 0 and y >= 0 and x < w and y < w else 1

func put(x: int, y: int, v: int) -> void:
	if x >= 0 and y >= 0 and x < w and y < w: cells[y * w + x] = v

func generate(sd: int, size: int, style: int, seats: int) -> void:
	s = (sd * 7919 + 13) & 0x7fffffff
	w = size
	cells = PackedByteArray(); cells.resize(w * w)
	var mid := w / 2
	# seats on a ring
	var off := rnd(16)
	for i in seats:
		var a := (off * 100 + i * 1600 / seats) % 1600
		var i0 := a / 100; var f := a % 100
		var cx: int = (COS[i0] * (100 - f) + COS[(i0 + 1) % 16] * f) / 100
		var cy: int = (COS[(i0 + 12) % 16] * (100 - f) + COS[(i0 + 13) % 16] * f) / 100
		var rr := mid - 14
		# push towards the corners so the square map is used well
		var m := maxi(absi(cx), absi(cy))
		var k := (1024 * 1024 / m + 1024 * 2) / 3
		starts.append(Vector2i(clampi(mid + cx * rr / 1024 * k / 1024, 13, w - 14), clampi(mid + cy * rr / 1024 * k / 1024, 13, w - 14)))
	var k1 := rnd(9999); var k2 := rnd(9999); var k3 := rnd(9999)
	for y in w:
		for x in w:
			var v := 0
			var n := noise(x + 64, y + 64, 11, k1) * 2 / 3 + noise(x, y, 5, k2) / 3
			var m := noise(x + 32, y + 9, 13, k3) * 2 / 3 + noise(x, y, 4, k1) / 3
			if n > 655: v = 2
			var mt := 700
			if style == 2: mt = 632
			if m > mt: v = 3
			if style == 1:
				# a winding river from edge to edge
				var c := mid + (noise(y + 50, 7, 17, k2) - 512) * w / 4200
				var d := absi(x - c)
				if d <= 3: v = 1
				elif d <= 5 and v == 3: v = 0
				if d <= 4 and (absi(y - w / 5) <= 3 or absi(y - w / 2) <= 3 or absi(y - w * 4 / 5) <= 3): v = 4 if d <= 3 else 0
			if style == 3:
				var dx := x - mid; var dy := y - mid
				var rr2 := (w * 17 / 100 + (noise(x, y, 9, k2) - 512) / 130)
				var d2 := dx * dx + dy * dy
				if d2 < rr2 * rr2: v = 1
				elif d2 < (rr2 + 2) * (rr2 + 2): v = 0
			if style == 0 or style == 2:
				if noise(x + 5, y + 90, 12, k2 + 7) > 860: v = 1
			var e := mini(mini(x, y), mini(w - 1 - x, w - 1 - y))
			if e < 2: v = 3 if noise(x, y, 6, k3) > 480 else 2
			cells[y * w + x] = v
	for p in starts: _start_area(p)
	_connect()
	_fill_pockets()
	_place_specials(seats)

func _clear(c: Vector2i, r: int) -> void:
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			if x * x + y * y <= r * r and c.x + x > 1 and c.y + y > 1 and c.x + x < w - 2 and c.y + y < w - 2: put(c.x + x, c.y + y, 0)

func _blob(c: Vector2i, r: int, v: int) -> void:
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var j := _h(c.x + x, c.y + y, 5) % 3
			if x * x + y * y <= r * r - j and at(c.x + x, c.y + y) == 0: put(c.x + x, c.y + y, v)

func _start_area(p: Vector2i) -> void:
	_clear(p, 9)
	# two woods and one hill, turned towards the inside of the map
	var o := rnd(16)
	for i in 3:
		var a := (o + i * 5) % 16
		var c := p + Vector2i(COS[a] * 9 / 1024, COS[(a + 12) % 16] * 9 / 1024)
		c = Vector2i(clampi(c.x, 5, w - 6), clampi(c.y, 5, w - 6))
		_blob(c, 2 if i == 2 else 3, 3 if i == 2 else 2)

## Carves roads where a seat cannot reach the first one.
func _connect() -> void:
	for i in range(1, starts.size() + 1):
		var a: Vector2i = starts[i % starts.size()]; var b: Vector2i = starts[i - 1]
		if _reach(a, b): continue
		var n := maxi(absi(a.x - b.x), absi(a.y - b.y))
		for k in n + 1:
			var c := Vector2i(b.x + (a.x - b.x) * k / n, b.y + (a.y - b.y) * k / n)
			for y in range(-2, 3):
				for x in range(-2, 3):
					var q := at(c.x + x, c.y + y)
					if q == 1: put(c.x + x, c.y + y, 4)
					elif q > 1 and q < 4: put(c.x + x, c.y + y, 0)

func _reach(a: Vector2i, b: Vector2i) -> bool:
	var seen := PackedByteArray(); seen.resize(w * w)
	var q := PackedInt32Array([a.y * w + a.x]); seen[q[0]] = 1
	var i := 0; var goal := b.y * w + b.x
	while i < q.size():
		var c := q[i]; i += 1
		if c == goal: return true
		for d in [1, -1, w, -w]:
			var e: int = c + d
			if e >= 0 and e < w * w and seen[e] == 0 and (cells[e] == 0 or cells[e] == 4):
				seen[e] = 1; q.append(e)
	return false

func _free2(c: Vector2i) -> bool:
	for y in range(-1, 3):
		for x in range(-1, 3):
			if at(c.x + x, c.y + y) != 0: return false
	return true

func _place_specials(seats: int) -> void:
	var taken: Array = []
	var n := seats + 2
	var tries := 0
	var kind := rnd(6)
	while goods.size() < n and tries < 900:
		tries += 1
		var c := Vector2i(6 + rnd(w - 12), 6 + rnd(w - 12))
		if goods.size() < seats: # one near each seat, just outside the first border
			var p: Vector2i = starts[goods.size()]
			c = p + Vector2i(rnd(27) - 13, rnd(27) - 13)
			if (c - p).length_squared() < 64 or c.x < 4 or c.y < 4 or c.x > w - 6 or c.y > w - 6: continue
		if not _free2(c) or taken.any(func(t): return (t - c).length_squared() < 90): continue
		taken.append(c); goods.append([kind, c.x, c.y]); kind = (kind + 1) % 6
	tries = 0
	while oils.size() < seats * 2 and tries < 1500:
		tries += 1
		var c := Vector2i(5 + rnd(w - 10), 5 + rnd(w - 10))
		if oils.size() < seats and tries < 900:
			var p: Vector2i = starts[oils.size()]
			c = p + Vector2i(rnd(25) - 12, rnd(25) - 12)
			if (c - p).length_squared() < 49 or c.x < 4 or c.y < 4 or c.x > w - 6 or c.y > w - 6: continue
		if not _free2(c) or taken.any(func(t): return (t - c).length_squared() < 30): continue
		taken.append(c); oils.append(c)

## Clearings nobody can walk to become forest, so no path search ever fails
func _fill_pockets() -> void:
	var seen := PackedByteArray(); seen.resize(w * w)
	var q := PackedInt32Array([starts[0].y * w + starts[0].x]); seen[q[0]] = 1
	var i := 0
	while i < q.size():
		var c := q[i]; i += 1
		for d in [1, -1, w, -w]:
			var e: int = c + d
			if e >= 0 and e < w * w and seen[e] == 0 and (cells[e] == 0 or cells[e] == 4) and e % w > 0 and e % w < w - 1:
				seen[e] = 1; q.append(e)
	for k in w * w:
		if seen[k] == 0:
			if cells[k] == 0: cells[k] = 2
			elif cells[k] == 4: cells[k] = 1
