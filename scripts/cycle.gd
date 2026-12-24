class_name ColorCycle
## The "Color cycling" picture style. Moving things are painted as fixed bands of color numbers;
## all their motion comes from rotating these small color tables, as 8-bit artists did.
## Rows: 0 water, 1 waves on the shore, 2 fire, 3 selection rings, 4-11 borders per nation.

const N := 16
const ROWS := 12
const SPEED := [5.0, 3.5, 12.0, 14.0, 7.0]     # steps per second; borders share the last one
const FIRE := ["3a0f0a", "7a1a0c", "b8300e", "e2571a", "f58a24", "ffc040", "ffe98a", "ffc040", "f58a24", "e2571a", "b8300e", "7a1a0c", "3a0f0a", "5a140a", "e2571a", "5a140a"]
var base := []                 # 12 rows of 16 colors
var img := Image.create(N, ROWS, false, Image.FORMAT_RGBA8)
var tex: ImageTexture

static func ramps(deep: Color, shallow: Color, sand: Color, teams: Array) -> Array:
	var r := []
	var hi := shallow.lerp(Color("eafcff"), .55)
	var mid := deep.lerp(shallow, .45)
	var a := []
	for f in [0, .12, .3, .5, .75, 1.0, 1.35, 1.7, 1.0, .7, .45, .25, .1, 0, .06, .02]:
		a.append(deep.lerp(mid, minf(f, 1.0)) if f <= 1.0 else mid.lerp(hi, f - 1.0))
	r.append(a); a = []
	var wet := shallow.lerp(sand, .25)
	for f in [1.0, .85, .6, .4, .25, .12, 0, 0, 0, 0, 0, 0, .1, .3, .6, .9]: a.append(wet.lerp(Color("f2fdff"), f))
	r.append(a)
	r.append(FIRE.map(func(h): return Color(h)))
	a = []
	for i in N: a.append(Color("fffbe0") if i % 8 < 2 else (Color("8df58f") if i % 8 < 5 else Color("2f9e4a")))
	r.append(a)
	for c: Color in teams:
		a = []
		for i in N: a.append(c.lerp(Color.WHITE, .6) if i % 8 == 0 else (c.lightened(.22) if i % 8 in [1, 7] else (c if i % 8 in [2, 6] else c.darkened(.28))))
		r.append(a)
	return r

func setup(deep: Color, shallow: Color, sand: Color, teams: Array) -> void:
	base = ramps(deep, shallow, sand, teams)
	tex = ImageTexture.create_from_image(img)
	update(0.0)

## Rotates every table. Colors blend a little on the way to the next slot, so slow cycles do not tick.
func update(t: float) -> void:
	for y in base.size():
		var s: float = t * SPEED[mini(y, 4)]
		var k := int(floor(s)); var f := smoothstep(.35, 1.0, s - floor(s)); var row: Array = base[y]
		for x in N: img.set_pixel(x, y, (row[posmod(x - k, N)] as Color).lerp(row[posmod(x - k - 1, N)], f))
	tex.update(img)
