class_name BldModels
## Buildings in three looks: 0 ancient and classical, 1 medieval and gunpowder, 2 industrial and modern. Origin = centre of the footprint.

static func C(h: String, t := 0.0) -> Color: return Kit.col(h, t)
static func T(v := 1.0) -> Color: return Kit.team(v)

const WALL := ["ecdcb8", "efe2c4", "b5694a"]
const STONE := ["d2bd94", "a9a59b", "b9b4a8"]
const ROOF := ["cf6f43", "7b4a3a", "56606a"]
const WOOD := ["8a5a34", "5b3b26", "4a4f52"]

## Building with walls, door, windows and a roof. rt: roof tint, "gable" or "hip" or "flat"
static func house(k: Kit, e: int, p: Vector3, s: Vector3, yaw := 0.0, roof := "gable", rk = null, rh := 0.0, door := true) -> void:
	k.at(p, yaw)
	var wall := C(WALL[e]); var st := C(STONE[e]); var wd := C(WOOD[e])
	var r: Color = rk if rk != null else C(ROOF[e])
	if rh <= 0.0: rh = s.z * [.32, .62, .4][e]
	k.box(Vector3.ZERO, Vector3(s.x + .08, .14, s.z + .08), st, 1.0, .02)
	k.box(Vector3(0, .1, 0), Vector3(s.x, s.y - .1, s.z), wall, .98 if e == 0 else 1.0)
	if e == 1: # timber frame
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]: k.box(Vector3(s.x / 2 * x, .12, s.z / 2 * z), Vector3(.09, s.y - .12, .09), wd)
		for z in [-1.0, 1.0]:
			k.box(Vector3(0, s.y - .1, s.z / 2 * z), Vector3(s.x + .04, .08, .06), wd); k.box(Vector3(0, s.y * .52, s.z / 2 * z), Vector3(s.x, .06, .05), wd)
			for i in int(s.x / .45): k.box(Vector3(-s.x / 2 + .3 + i * .45, .12, s.z / 2 * z), Vector3(.05, s.y - .15, .05), wd)
	if e == 2:
		k.box(Vector3(0, s.y - .12, 0), Vector3(s.x + .07, .1, s.z + .07), C("d9d0bd"))
		k.box(Vector3(0, s.y * .5, 0), Vector3(s.x + .04, .05, s.z + .04), C("d9d0bd"))
	if door:
		k.box(Vector3(0, .1, s.z / 2), Vector3(.3, .46, .07), st); k.box(Vector3(0, .1, s.z / 2 + .02), Vector3(.22, .4, .07), C("4a2f1d"))
	var gl := C("3b4d5c") if e < 2 else C("8fc9de")
	var rows := 1 if s.y < 1.1 else 2
	for f in rows:
		var y := s.y * (.45 if rows == 1 else (.22 + .45 * f))
		for z in [-1.0, 1.0]:
			var n := maxi(1, int(s.x / .5))
			for i in n:
				var x := (i - (n - 1) / 2.0) * .5
				if z > 0 and f == 0 and door and absf(x) < .26: continue
				k.box(Vector3(x, y, s.z / 2 * z), Vector3(.21, .27, .05), wd if e < 2 else C("e6ddcb")); k.box(Vector3(x, y + .03, s.z / 2 * z + .012 * z), Vector3(.14, .2, .05), gl)
		for x in [-1.0, 1.0]:
			var n := maxi(1, int(s.z / .55))
			for i in n:
				k.box(Vector3(s.x / 2 * x, y, (i - (n - 1) / 2.0) * .5), Vector3(.05, .27, .21), wd if e < 2 else C("e6ddcb")); k.box(Vector3(s.x / 2 * x + .012 * x, y + .03, (i - (n - 1) / 2.0) * .5), Vector3(.05, .2, .14), gl)
	match roof:
		"gable": k.gable(Vector3(0, s.y, 0), Vector3(s.x, rh, s.z), r, wall, .13)
		"hip": k.hip(Vector3(0, s.y, 0), Vector3(s.x, rh, s.z), r)
		"flat":
			k.box(Vector3(0, s.y, 0), Vector3(s.x + .1, .1, s.z + .1), st, 1.0, .02)
			for q in [[0, -1], [0, 1], [-1, 0], [1, 0]]: k.box(Vector3(q[0] * (s.x / 2), s.y + .08, q[1] * s.z / 2), Vector3(s.x + .1 if q[0] == 0 else .1, .13, s.z + .1 if q[1] == 0 else .1), wall)
	k.pop()

static func tower(k: Kit, e: int, p: Vector3, r: float, h: float, top := "cone", rk = null) -> void:
	k.at(p)
	var st := C(["d9c59c", "aaa69c", "a5573c"][e]); var sd := 8
	k.lathe(Vector3.ZERO, [[r * 1.18, 0.0], [r * 1.05, .22], [r, h * .5], [r * .96, h]], st, sd, false)
	k.lathe(Vector3(0, h, 0), [[r * .96, -.12], [r * 1.22, 0.0], [r * 1.22, .2]], C(STONE[e]), sd, false)
	for i in sd: k.box(Vector3(sin(TAU * (i + .5) / sd) * r * 1.12, h + .2, cos(TAU * (i + .5) / sd) * r * 1.12), Vector3(r * .42, .14, r * .3), C(STONE[e]), 1.0, 0, Vector3(0, TAU * (i + .5) / sd, 0))
	for i in 4:
		var a := TAU * i / 4 + TAU / 16; k.box(Vector3(sin(a) * r * .95, h * .6, cos(a) * r * .95), Vector3(.09, .3, .09), C("2f2a26"), 1.0, 0, Vector3(0, a, 0))
	var c: Color = rk if rk != null else T()
	match top:
		"cone": k.lathe(Vector3(0, h + .2, 0), [[r * .9, 0.0], [r * .9, .26], [r * 1.34, .26], [r * .72, .7], [0.0, 1.35]], [C(WALL[e]), C(WALL[e]), c, c], sd, false); k.ball(Vector3(0, h + 1.56, 0), Vector3(.05, .08, .05), C("e8c25a"), 6, 4)
		"open": k.flag(Vector3(0, h + .1, 0), .95, .5)
	k.pop()

static func column(k: Kit, p: Vector3, h: float, r := .09, c := "f3ead6") -> void:
	k.box(p, Vector3(r * 2.9, .07, r * 2.9), C(c)); k.lathe(p + Vector3(0, .07, 0), [[r * 1.15, 0.0], [r, .08], [r * .86, h - .2], [r * 1.3, h - .12], [r * 1.3, h - .07]], C(c), 9); k.box(p + Vector3(0, h - .07, 0), Vector3(r * 2.9, .07, r * 2.9), C(c))

static func crate(k: Kit, p: Vector3, s := .26, yaw := 0.0) -> void:
	k.box(p, Vector3(s, s, s), C("a9763f"), 1.0, .02, Vector3(0, yaw, 0)); k.box(p + Vector3(0, s * .38, 0), Vector3(s * 1.06, s * .2, s * 1.06), C("7a5230"), 1.0, 0, Vector3(0, yaw, 0))
static func barrel(k: Kit, p: Vector3, r := .13, c := "8a5a34") -> void:
	k.lathe(p, [[r * .8, 0.0], [r, r], [r, r * 1.6], [r * .8, r * 2.6]], [C(c), C("4a4f52"), C(c)], 9)
static func logs(k: Kit, p: Vector3, l := .8, yaw := 0.0) -> void:
	k.at(p, yaw)
	for q in [[0, 0], [.2, 0], [-.2, 0], [.1, .17], [-.1, .17], [0, .34]]:
		k.cyl(Vector3(-l / 2, .1 + q[1], q[0]), .1, l, C("7a5230"), 7, -1.0, Vector3(0, 0, -PI / 2))
		for x in [-l / 2 - .004, l / 2 - .02]: k.cyl(Vector3(x, .1 + q[1], q[0]), .078, .024, C("d9b27a"), 7, -1.0, Vector3(0, 0, -PI / 2))
	k.pop()
static func chimney(k: Kit, p: Vector3, h: float, r := .14) -> void:
	k.lathe(p, [[r * 1.25, 0.0], [r, h * .3], [r * .82, h - .1], [r * 1.0, h - .06], [r * 1.0, h]], [C("a5573c"), C("a5573c"), C("e6ddcb"), C("3b3532")], 9)
static func pad(k: Kit, s: float, c := "b7a27b") -> void: k.box(Vector3(0, -.02, 0), Vector3(s, .07, s), C(c), .97, .0)
static func bush(k: Kit, p: Vector3, r: float) -> void: k.ball(p + Vector3(0, r * .7, 0), Vector3(r, r * .85, r), C("5f9a3e"), 7, 4)
static func tree(k: Kit, p: Vector3, s := 1.0) -> void:
	k.cyl(p, .05 * s, .4 * s, C("6b4427"), 5); k.ball(p + Vector3(0, .6 * s, 0), Vector3(.28, .32, .28) * s, C("5a9440"), 7, 5)

static func wall_ring(k: Kit, e: int, s: float, h: float) -> void:
	var c := C(["d9c59c", "aaa69c", "b9b4a8"][e]); var a := s / 2 - .14
	for q in [[0, -1], [-1, 0], [1, 0]]:
		k.box(Vector3(q[0] * a, 0, q[1] * a), Vector3(s if q[0] == 0 else .24, h, s if q[1] == 0 else .24), c, 1.0, .03)
	for x in [-1.0, 1.0]: k.box(Vector3(x * (s / 4 + .16), 0, a), Vector3(s / 2 - .34, h, .24), c, 1.0, .03)
	k.push(Transform3D(Basis.IDENTITY, Vector3(0, h, 0))); 
	for q in [[0, -1], [-1, 0], [1, 0], [0, 1]]:
		var n := int(s / .34)
		for i in n:
			var t := (i + .5) / n * s - s / 2
			if q[1] == 1 and absf(t) < .4: continue
			k.box(Vector3(q[0] * a + (t if q[0] == 0 else 0.0), 0, q[1] * a + (t if q[1] == 0 else 0.0)), Vector3(.17, .13, .17), c)
	k.pop()
	for x in [-1.0, 1.0]: k.box(Vector3(.36 * x, 0, a), Vector3(.2, h + .28, .32), c, 1.0, .03)
	k.box(Vector3(0, h - .02, a), Vector3(.56, .2, .26), c); k.box(Vector3(0, h + .2, a + .02), Vector3(.62, .16, .28), T())

static func city(k: Kit, e: int, l: int) -> void:
	pad(k, 3.95, ["d6bd8a", "a39a88", "9b9a96"][e])
	k.box(Vector3(0, .0, 1.1), Vector3(.7, .06, 1.8), C(["e8d5a8", "bdb5a4", "c4c1ba"][e]))
	if l >= 1: wall_ring(k, e, 3.96, .52 if l == 1 else .72)
	if l == 2:
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]: tower(k, e, Vector3(1.78 * x, 0, 1.78 * z), .27, 1.15, "cone")
	var g := .82 if l == 0 else (.94 if l == 1 else 1.08)
	match e:
		0:
			# a columned hall on steps
			k.at(Vector3(0, 0, -.55), 0, g)
			for i in 3: k.box(Vector3(0, .05 + i * .08, 0), Vector3(2.3 - i * .14, .09, 1.7 - i * .14), C("efe3c9"), 1.0, .015)
			k.box(Vector3(0, .28, -.05), Vector3(1.5, 1.0, .98), C("e4d1a8"))
			for i in 5: column(k, Vector3(-.88 + i * .44, .28, .64), 1.05)
			for i in 3: column(k, Vector3(-.88, .28, .25 - i * .44), 1.05); column(k, Vector3(.88, .28, .25 - i * .44), 1.05)
			k.box(Vector3(0, .3, .45), Vector3(.36, .72, .06), C("5b3b26")); k.box(Vector3(0, 1.32, 0), Vector3(2.06, .16, 1.52), C("f3ead6")); k.box(Vector3(0, 1.36, .02), Vector3(2.09, .06, 1.53), T())
			k.gable(Vector3(0, 1.48, 0), Vector3(1.52, .5, 2.02), T(.95), C("efe3c9"), .1, C("e8c25a")) if false else null
			k.push(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 1.48, 0))); k.gable(Vector3.ZERO, Vector3(1.48, .52, 2.02), T(.95), C("efe3c9"), .1, C("e8c25a")); k.pop()
			k.pop()
			house(k, 0, Vector3(-1.2, 0, .8), Vector3(.85, .68, .7), .1, "flat"); house(k, 0, Vector3(1.22, 0, .75), Vector3(.8, .75, .85), -PI / 2, "gable")
			if l >= 1: house(k, 0, Vector3(1.25, 0, -.45), Vector3(.62, .95, .7), 0, "flat"); house(k, 0, Vector3(-1.3, 0, -.4), Vector3(.6, .82, .8), PI / 2, "gable")
			tree(k, Vector3(-.62, 0, 1.45), .8); barrel(k, Vector3(.72, 0, 1.4)); crate(k, Vector3(.95, 0, 1.52), .22, .4)
			k.flag(Vector3(0, 1.95 * g, -.55), .95, .55)
		1:
			k.at(Vector3(0, 0, -.6), 0, g)
			k.box(Vector3.ZERO, Vector3(1.75, 1.35, 1.25), C("b3afa4"), .98, .04); k.merlons(Vector3(0, 1.35, 0), 1.65, 1.15, C("a9a59b"))
			k.box(Vector3(0, 1.3, 0), Vector3(1.1, .75, .8), C("efe2c4")); k.gable(Vector3(0, 2.0, 0), Vector3(1.1, .75, .8), T(.95), C("efe2c4"), .14, C("5b3b26"))
			for x in [-1.0, 1.0]: tower(k, 1, Vector3(.88 * x, 0, .6), .28, 1.6, "cone")
			k.box(Vector3(0, .05, .62), Vector3(.5, .72, .1), C("8d897f")); k.box(Vector3(0, .05, .65), Vector3(.36, .6, .1), C("4a2f1d")); k.box(Vector3(0, .84, .635), Vector3(.34, .36, .03), T())
			for x in [-1.0, 1.0]: k.box(Vector3(.4 * x, 1.52, .41), Vector3(.16, .28, .03), C("3b4d5c"))
			k.pop()
			house(k, 1, Vector3(-1.2, 0, .85), Vector3(.75, .72, .8), PI / 2, "gable"); house(k, 1, Vector3(1.22, 0, .8), Vector3(.9, .65, .68), 0, "gable", C("a8563a"))
			if l >= 1: house(k, 1, Vector3(1.32, 0, -.35), Vector3(.55, .95, .62), PI / 2, "gable", C("a8563a")); house(k, 1, Vector3(-1.35, 0, -.3), Vector3(.5, .9, .7), 0, "gable")
			barrel(k, Vector3(.62, 0, 1.35)); crate(k, Vector3(-.58, 0, 1.45), .22, .3)
			k.flag(Vector3(0, 2.7 * g, -.6), .9, .55)
		2:
			k.at(Vector3(0, 0, -.55), 0, g)
			house(k, 2, Vector3.ZERO, Vector3(1.95, 1.35, 1.15), 0, "hip", C("4d6b63"), .5, false)
			for i in 4: column(k, Vector3(-.42 + i * .28, .1, .72), .95, .06, "efe9dc")
			k.box(Vector3(0, .02, .74), Vector3(1.1, .1, .42), C("d9d0bd")); k.box(Vector3(0, 1.05, .7), Vector3(1.05, .12, .36), C("efe9dc")); k.box(Vector3(0, 1.17, .7), Vector3(1.05, .08, .3), T())
			k.box(Vector3(0, 1.4, .1), Vector3(.56, 1.15, .56), C("b5694a"), 1.0, .03); k.box(Vector3(0, 2.5, .1), Vector3(.66, .1, .66), C("efe9dc")); k.hip(Vector3(0, 2.6, .1), Vector3(.56, .62, .56), T(.95), .06, 0.0)
			for a in 4: k.lathe(Vector3(0, 2.18, .1) + Basis(Vector3.UP, a * PI / 2) * Vector3(0, 0, .285), [[.17, 0.0], [.17, .03]], C("fbf4dd"), 12, false, Vector3(PI / 2, a * PI / 2, 0)); k.box(Vector3(0, 2.18, .1) + Basis(Vector3.UP, a * PI / 2) * Vector3(0, 0, .325), Vector3(.03, .13, .02), C("23282c"), 1, 0, Vector3(0, a * PI / 2, 0))
			k.pop()
			house(k, 2, Vector3(-1.25, 0, .8), Vector3(.75, 1.05, .8), 0, "flat"); house(k, 2, Vector3(1.25, 0, .82), Vector3(.75, .85, .75), 0, "gable")
			if l >= 1: house(k, 2, Vector3(1.38, 0, -.35), Vector3(.5, 1.35, .7), 0, "flat"); chimney(k, Vector3(-1.4, 0, -.5), 1.7)
			if l == 2: house(k, 2, Vector3(-1.32, 0, .05), Vector3(.5, 1.7, .55), 0, "flat")
			tree(k, Vector3(-.6, 0, 1.4), .75); tree(k, Vector3(.6, 0, 1.4), .75)

static func farm(k: Kit, e: int) -> void:
	k.box(Vector3(0, -.03, 0), Vector3(2.9, .07, 2.9), C("8a6238"), .99)
	for i in 6: k.box(Vector3(-1.12 + i * .36, .03, .28), Vector3(.22, .07, 2.0), C("6e4a2a"), .8)
	for i in 6:
		for j in 9:
			var x := -1.12 + i * .36; var z := -.62 + j * .23; var h := .26 + k.rng.randf() * .1
			var c := C(["e8c04a", "9cc24a", "e0b23e"][(i / 2 + e) % 3])
			k.box(Vector3(x + k.rng.randf_range(-.03, .03), .06, z), Vector3(.13, h, .11), c, .55, 0, Vector3(k.rng.randf_range(-.15, .15), k.rng.randf() * 3, 0))
	if e < 2: house(k, e, Vector3(-.75, 0, -1.05), Vector3(.95, .55, .62), 0, "gable", T(.95) if e == 1 else null)
	else:
		house(k, 1, Vector3(-.75, 0, -1.02), Vector3(1.05, .6, .7), 0, "gable", C("a83c32"))
		k.lathe(Vector3(.25, 0, -1.1), [[.24, 0.0], [.24, 1.0], [.17, 1.17], [0.0, 1.24]], [C("c9d0d2"), C("9aa5aa"), C("9aa5aa")], 10)
	k.box(Vector3(.95, 0, -1.05), Vector3(.05, .62, .05), C("6b4427")); k.box(Vector3(.95, .42, -1.05), Vector3(.5, .05, .05), C("6b4427")); k.box(Vector3(.95, .24, -1.05), Vector3(.24, .26, .12), T()); k.ball(Vector3(.95, .68, -1.05), Vector3(.09, .1, .09), C("e3c777"), 7, 4)
	for i in 7: k.box(Vector3(-1.4 + i * .467, 0, 1.4), Vector3(.05, .24, .05), C("7a5230"))
	k.box(Vector3(0, .14, 1.4), Vector3(2.8, .04, .03), C("8a6238"))

static func camp(k: Kit, e: int) -> void:
	pad(k, 1.95, "a58a5e")
	if e < 2:
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]: k.box(Vector3(-.2 + .58 * x, 0, -.35 + .42 * z), Vector3(.1, .75, .1), C("6b4427"))
		k.gable(Vector3(-.2, .75, -.35), Vector3(1.3, .42, .95), T(.95) if e == 1 else C("c79a5a"), C("8a6238"), .1, T() if e == 0 else C("5b3b26"))
	else: house(k, 2, Vector3(-.2, 0, -.35), Vector3(1.25, .8, .95), 0, "gable", T(.95)); chimney(k, Vector3(.7, 0, -.7), 1.25, .1)
	logs(k, Vector3(-.2, .02, .55), 1.0); logs(k, Vector3(-.25, .02, -.3), .8)
	k.cyl(Vector3(.7, 0, .15), .17, .22, C("7a5230"), 8); k.cyl(Vector3(.7, .22, .15), .14, .01, C("d9b27a"), 8)
	k.box(Vector3(.72, .22, .15), Vector3(.03, .38, .04), C("8a6238"), 1, 0, Vector3(0, 0, .5)); k.box(Vector3(.56, .5, .15), Vector3(.2, .1, .035), C("c9d3da"), .8, 0, Vector3(0, 0, .5))
	k.flag(Vector3(-.85, 0, .85), 1.1, .4)

static func mine(k: Kit, e: int) -> void:
	pad(k, 1.95, "8d8577")
	var r := C("8b857b")
	k.ball(Vector3(-.1, .1, -.45), Vector3(.88, .85, .5), r, 7, 5); k.ball(Vector3(.55, .05, -.35), Vector3(.4, .5, .5), C("7a746b"), 6, 4)
	k.box(Vector3(-.12, 0, -.05), Vector3(.62, .75, .3), C("17120f"))
	for x in [-.42, .2]: k.box(Vector3(x, 0, .1), Vector3(.12, .75, .14), C("6b4427"))
	k.box(Vector3(-.11, .72, .1), Vector3(.86, .13, .16), C("7a5230")); k.box(Vector3(-.11, .86, .12), Vector3(.5, .18, .06), T())
	for x in [-.27, .05]: k.box(Vector3(x, .05, .52), Vector3(.04, .04, .9), C("5a6168"))
	for i in 4: k.box(Vector3(-.11, .04, .22 + i * .2), Vector3(.5, .025, .07), C("6b4427"))
	k.box(Vector3(-.11, .14, .62), Vector3(.38, .24, .42), C("5a6168") if e else C("8a6238"), 1.15); k.ball(Vector3(-.11, .38, .62), Vector3(.17, .1, .19), C("c98a4a") if e == 0 else C("c9d3da"), 7, 4)
	for q in [[.6, .5, .14], [.78, .3, .1], [.72, .62, .09]]: k.ball(Vector3(q[0], .06, q[1]), Vector3.ONE * q[2], C("b9743f") if e == 0 else C("9aa5ad"), 6, 4)
	if e == 2: k.box(Vector3(.6, .3, -.3), Vector3(.1, 1.5, .1), C("4a4f52"), 1, 0, Vector3(0, 0, .25)); k.box(Vector3(.1, .3, -.3), Vector3(.1, 1.5, .1), C("4a4f52"), 1, 0, Vector3(0, 0, -.25)); k.limb(Kit.ROTOR, Vector3(.35, 1.75, -.3)); k.lathe(Vector3(.35, 1.75, -.34), [[.24, 0.0], [.24, .08]], C("2b2f2c"), 10, true, Vector3(PI / 2, 0, 0)); k.box(Vector3(.35, 1.53, -.3), Vector3(.05, .44, .1), C("d9a23e")); k.body()

static func oil(k: Kit) -> void:
	pad(k, 1.95, "8d8a80")
	for x in [-1.0, 1.0]: k.box(Vector3(.2 * x, .1, -.1), Vector3(.08, 1.1, .1), C("4a4f52"), 1, 0, Vector3(0, 0, .16 * x))
	k.box(Vector3(0, .05, -.1), Vector3(.8, .12, 1.5), C("5a6168"))
	k.limb(Kit.BOB, Vector3(0, 1.2, -.1)); k.box(Vector3(0, 1.14, -.05), Vector3(.13, .15, 1.5), T()); k.box(Vector3(0, .86, .7), Vector3(.16, .5, .2), T(), .8); k.box(Vector3(0, .95, -.72), Vector3(.3, .32, .25), C("2b2f2c")); k.body()
	k.cyl(Vector3(0, 0, .72), .08, .5, C("2b2f2c"), 7)
	k.lathe(Vector3(.62, .05, -.5), [[.27, 0.0], [.27, .5], [.18, .6], [0.0, .62]], [C("c9c4b5"), C("9b978c"), C("9b978c")], 10); k.lathe(Vector3(.62, .3, -.5), [[.278, 0.0], [.278, .1]], T(), 10)
	barrel(k, Vector3(-.68, .05, .45), .12, "c0392b"); barrel(k, Vector3(-.7, .05, .15), .12, "2f5d7a"); barrel(k, Vector3(-.45, .05, .62), .12, "c0392b")

static func mill(k: Kit, kind: String, e: int) -> void:
	pad(k, 1.95, "b7a27b")
	match kind:
		"granary":
			if e < 2:
				k.lathe(Vector3(-.1, .1, -.1), [[.62, 0.0], [.66, .3], [.6, .9]], C(WALL[e]), 10); k.lathe(Vector3(-.1, 1.0, -.1), [[.82, -.08], [.8, 0.0], [.42, .38], [0.0, .72]], T(.95) if e else C("dcb25c"), 10, false)
				k.lathe(Vector3(-.1, .55, -.1), [[.665, 0.0], [.65, .1]], T(), 10); k.box(Vector3(-.1, .1, .48), Vector3(.3, .5, .1), C("5b3b26"))
			else:
				for x in [-.45, .2]: k.lathe(Vector3(x, 0, -.25), [[.32, 0.0], [.32, 1.45], [.2, 1.68], [0.0, 1.74]], [C("d5d9d8"), T(), T()], 12)
				k.box(Vector3(-.12, 1.45, -.25), Vector3(1.1, .12, .2), C("5a6168")); house(k, 2, Vector3(-.1, 0, .5), Vector3(1.1, .5, .5), 0, "gable")
			for q in [[.62, .55], [.78, .3], [.5, .78]]: k.lathe(Vector3(q[0], 0, q[1]), [[.12, 0.0], [.14, .12], [.08, .26], [.1, .3]], C("e3cd95"), 7)
		"sawmill":
			house(k, e, Vector3(-.15, 0, -.4), Vector3(1.3, .75, .85), 0, "gable", T(.95) if e != 0 else null)
			k.box(Vector3(-.1, .1, .45), Vector3(1.4, .12, .4), C("8a6238")); k.limb(Kit.ROTOR, Vector3(.1, .3, .45)); k.lathe(Vector3(.1, .3, .43), [[.3, 0.0], [.3, .03]], C("c9d3da"), 14, false, Vector3(PI / 2, 0, 0)); k.box(Vector3(.1, .05, .445), Vector3(.05, .5, .05), C("8b949b")); k.body()
			k.cyl(Vector3(-.75, .32, .45), .1, .75, C("7a5230"), 7, -1.0, Vector3(0, 0, -PI / 2))
			for i in 3: k.box(Vector3(.72, .02 + i * .09, .2), Vector3(.35, .07, .9 - i * .1), C("dcb27a"))
			if e == 0: k.box(Vector3(-.15, .55, .04), Vector3(.6, .16, .04), T())
		"smelter":
			house(k, e, Vector3(-.3, 0, -.3), Vector3(1.05, .75, 1.0), 0, "gable", T(.95)); chimney(k, Vector3(.55, 0, -.45), 1.6 if e < 2 else 2.1, .2)
			k.box(Vector3(.52, 0, .2), Vector3(.62, .6, .55), C("8d5a45"), .8, .03); k.box(Vector3(.52, .08, .47), Vector3(.28, .28, .06), C("ff8a2a"))
			for i in 3: k.box(Vector3(-.5 + i * .2, .03, .68), Vector3(.15, .1, .36), C("c9d3da"), .85); 
			for i in 2: k.box(Vector3(-.4 + i * .2, .13, .68), Vector3(.15, .1, .36), C("c9d3da"), .85)

static func market(k: Kit, e: int) -> void:
	pad(k, 2.95, ["dcc08a", "a8a090", "a8a6a0"][e])
	house(k, e, Vector3(-.35, 0, -.9), Vector3(1.9, .85, .85), 0, "gable" if e < 2 else "flat", T(.95) if e == 1 else null)
	for q in [[-.85, .5, 0.0], [.45, .62, 0.0], [1.05, -.6, -PI / 2]]:
		k.at(Vector3(q[0], 0, q[1]), q[2])
		for x in [-1.0, 1.0]:
			k.box(Vector3(.42 * x, 0, .28), Vector3(.05, .62, .05), C("7a5230")); k.box(Vector3(.42 * x, 0, -.28), Vector3(.05, .82, .05), C("7a5230"))
		for i in 5:
			var x0 := -.5 + i * .2
			var c := T() if i % 2 == 0 else C("f7f0dd")
			k.quad(Vector3(x0, .6, .42), Vector3(x0 + .2, .6, .42), Vector3(x0 + .2, .88, -.34), Vector3(x0, .88, -.34), Vector3(0, 1, .4), c); k.quad(Vector3(x0, .6, .42), Vector3(x0 + .2, .6, .42), Vector3(x0 + .2, .5, .43), Vector3(x0, .5, .43), Vector3(0, 0, 1), c); k.quad(Vector3(x0, .59, .42), Vector3(x0 + .2, .59, .42), Vector3(x0 + .2, .87, -.34), Vector3(x0, .87, -.34), Vector3(0, -1, 0), C("8a8070"))
		k.box(Vector3(0, 0, .12), Vector3(.86, .3, .36), C("a9763f"), 1.0, .02)
		for i in 6: k.ball(Vector3(-.32 + (i % 3) * .3, .33, .05 + (i / 3) * .15), Vector3(.07, .06, .07), C(["e0552f", "f2b21d", "7fb23e"][(i + int(q[0] * 3 + 9)) % 3]), 6, 4)
		k.pop()
	barrel(k, Vector3(-.2, 0, 1.2)); crate(k, Vector3(.1, 0, 1.15), .26, .3); crate(k, Vector3(1.2, 0, .85), .3); crate(k, Vector3(1.18, .3, .85), .22, .5)
	k.flag(Vector3(-1.32, 0, -.2), 1.7, .5)

static func temple(k: Kit, e: int) -> void:
	pad(k, 2.95, ["e4cf9f", "a8a496", "b5b2a8"][e])
	match e:
		0:
			for i in 4: k.box(Vector3(0, i * .1, 0), Vector3(2.4 - i * .16, .11, 2.5 - i * .16), C("f0e5cc"), 1.0, .015)
			k.box(Vector3(0, .4, -.05), Vector3(1.05, 1.15, 1.45), C("e4d1a8")); k.box(Vector3(0, .4, .66), Vector3(.36, .8, .06), C("5b3b26"))
			for i in 4: column(k, Vector3(-.72 + i * .48, .4, .92), 1.2, .095); column(k, Vector3(-.72 + i * .48, .4, -.92), 1.2, .095)
			for i in 3: column(k, Vector3(-.72, .4, .46 - i * .46), 1.2, .095); column(k, Vector3(.72, .4, .46 - i * .46), 1.2, .095)
			k.box(Vector3(0, 1.6, 0), Vector3(1.74, .17, 2.14), C("f3ead6")); k.box(Vector3(0, 1.65, 0), Vector3(1.77, .07, 2.17), T())
			k.push(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 1.77, 0))); k.gable(Vector3.ZERO, Vector3(2.1, .5, 1.7), C("d9824e"), C("efe3c9"), .08, C("e8c25a")); k.pop()
			k.ball(Vector3(0, 1.95, 1.07), Vector3(.13, .13, .04), C("e8c25a"), 8, 5)
			for x in [-1.0, 1.0]: k.lathe(Vector3(1.0 * x, .1, 1.25), [[.1, 0.0], [.06, .25], [.16, .42], [.14, .45]], C("d9a23e"), 8); k.ball(Vector3(1.0 * x, .6, 1.25), Vector3(.09, .14, .09), C("ff9a2e"), 6, 4)
		1: # domed prayer hall with a minaret
			k.box(Vector3(0, .05, -.15), Vector3(2.0, 1.0, 1.9), C("f0e4c8"), .99, .04); k.merlons(Vector3(0, 1.05, -.15), 1.9, 1.8, C("e4d3ad"), .13, .24)
			k.lathe(Vector3(0, 1.0, -.15), [[.72, 0.0], [.72, .3]], C("f0e4c8"), 12, false); k.lathe(Vector3(0, 1.3, -.15), [[.74, 0.0], [.78, .15], [.7, .45], [.4, .78], [.1, .95], [0.0, 1.05]], T(.95), 14); k.lathe(Vector3(0, 2.3, -.15), [[.03, 0.0], [.03, .2], [.07, .24], [0.0, .36]], C("e8c25a"), 6)
			k.box(Vector3(0, .05, .84), Vector3(.8, 1.12, .16), C("e4d3ad"), 1.0, .03); k.box(Vector3(0, .05, .9), Vector3(.42, .6, .14), C("3f6f73")); k.lathe(Vector3(0, .65, .88), [[.21, 0.0], [.21, .1]], C("3f6f73"), 12, false, Vector3(PI / 2, 0, 0))
			k.at(Vector3(1.12, 0, .95)); k.box(Vector3.ZERO, Vector3(.5, 1.6, .5), C("f0e4c8"), .92, .03); k.box(Vector3(0, 1.6, 0), Vector3(.58, .12, .58), C("d9c08a")); k.box(Vector3(0, 1.7, 0), Vector3(.3, .5, .3), C("f0e4c8")); k.lathe(Vector3(0, 2.2, 0), [[.2, 0.0], [.21, .08], [.12, .26], [0.0, .36]], T(), 10); k.box(Vector3(0, 1.0, .235), Vector3(.18, .3, .03), C("3f6f73")); k.pop()
			tree(k, Vector3(-1.2, 0, 1.15), .85)
		2:
			house(k, 2, Vector3(0, 0, -.2), Vector3(1.4, 1.3, 1.9), 0, "flat", null, 0, false)
			k.push(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 1.3, -.2))); k.gable(Vector3.ZERO, Vector3(1.9, .85, 1.4), C("4d6b63"), C("b5694a"), .1); k.pop()
			k.box(Vector3(0, 0, 1.0), Vector3(.72, 2.2, .72), C("b5694a"), .98, .03); k.box(Vector3(0, 2.15, 1.0), Vector3(.82, .12, .82), C("e6ddcb")); k.lathe(Vector3(0, 2.27, 1.0), [[.5, 0.0], [.22, .5], [0.0, 1.15]], T(.95), 4, false, Vector3.ZERO, Vector2.ONE, true, PI / 4)
			k.box(Vector3(0, .02, 1.34), Vector3(.34, .62, .07), C("4a2f1d")); k.lathe(Vector3(0, 1.3, 1.35), [[.2, 0.0], [.2, .04]], C("8fc9de"), 12, false, Vector3(PI / 2, 0, 0)); tree(k, Vector3(1.1, 0, .9), .9); tree(k, Vector3(-1.1, 0, .9), .9)

static func library(k: Kit, e: int) -> void:
	pad(k, 2.95, ["e4cf9f", "a8a496", "b5b2a8"][e])
	k.box(Vector3(0, .04, 0), Vector3(2.5, .12, 2.3), C(STONE[e]), 1.0, .02)
	if e == 0: k.box(Vector3(0, .1, -.15), Vector3(2.0, 1.05, 1.5), C("e8d6ae")); k.box(Vector3(0, 1.12, -.15), Vector3(2.16, .14, 1.66), C("f3ead6"))
	else: house(k, e, Vector3(0, .1, -.15), Vector3(2.1, 1.15, 1.5), 0, "hip", C("7b4a3a") if e == 1 else C("4d6b63"), .5, false)
	for i in 4: column(k, Vector3(-.66 + i * .44, .14, .85), 1.02, .085)
	k.box(Vector3(0, .14, .6), Vector3(.4, .75, .08), C("5b3b26")); k.box(Vector3(0, 1.16, .84), Vector3(1.66, .14, .34), C("f3ead6"))
	k.push(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 1.3, .8))); k.gable(Vector3.ZERO, Vector3(.42, .36, 1.6), T(.95), C("f3ead6"), .06, C("e8c25a")); k.pop()
	k.lathe(Vector3(0, 1.24 if e == 0 else 1.55, -.2), [[.5, 0.0], [.5, .22], [.56, .22], [.5, .46], [.28, .66], [0.0, .74]], [C("f3ead6"), C("e8c25a"), T(.95), T(.95), T(.95)], 14)
	k.box(Vector3(.98, .1, 1.05), Vector3(.34, .3, .3), C("d2bd94")); k.box(Vector3(.9, .42, 1.05), Vector3(.24, .03, .28), C("fbf4dd"), 1, 0, Vector3(.3, 0, .18)); k.box(Vector3(1.07, .42, 1.05), Vector3(.24, .03, .28), C("fbf4dd"), 1, 0, Vector3(.3, 0, -.18)) # an open book
	bush(k, Vector3(-1.1, 0, 1.15), .2); bush(k, Vector3(-.8, 0, 1.25), .15)

static func univ(k: Kit, e: int) -> void:
	pad(k, 2.95, "9fb36a")
	k.box(Vector3(0, 0, .5), Vector3(.5, .05, 1.8), C("dccba0")); k.box(Vector3(0, 0, .3), Vector3(1.9, .05, .4), C("dccba0"))
	house(k, e, Vector3(0, 0, -.95), Vector3(2.4, .95, .75), 0, "gable", T(.95)); house(k, e, Vector3(-1.05, 0, .25), Vector3(1.5, .75, .6), PI / 2, "gable"); house(k, e, Vector3(1.05, 0, .25), Vector3(1.5, .75, .6), PI / 2, "gable")
	k.at(Vector3(0, 0, -.9)); k.box(Vector3.ZERO, Vector3(.62, 1.75, .62), C(["e8d6ae", "b3afa4", "b5694a"][e]), .95, .03)
	k.lathe(Vector3(0, 1.75, 0), [[.4, 0.0], [.4, .1], [.36, .1], [.36, .16]], C("e6ddcb"), 10); k.lathe(Vector3(0, 1.9, 0), [[.35, 0.0], [.33, .16], [.2, .32], [0.0, .38]], C("4f8f86") if e else C("d9a23e"), 12); k.cyl(Vector3(0, 2.05, .05), .06, .5, C("d9a23e"), 7, .075, Vector3(.8, 0, 0)); k.pop()
	k.lathe(Vector3(0, 0, .35), [[.34, 0.0], [.34, .12], [.27, .12], [.27, .06]], C("cfc7b4"), 12); k.lathe(Vector3(0, .08, .35), [[.27, 0.0], [.27, .02]], C("5db3d6"), 12); k.lathe(Vector3(0, .1, .35), [[.05, 0.0], [.04, .25], [.13, .3], [.12, .33]], C("cfc7b4"), 8)
	for q in [[-.55, 1.0], [.55, 1.0]]: tree(k, Vector3(q[0], 0, q[1]), .85)

static func barracks(k: Kit, e: int) -> void:
	pad(k, 2.95, ["cfa86c", "9c8c70", "9b9a92"][e])
	house(k, e, Vector3(0, 0, -.85), Vector3(2.5, .95, .95), 0, "gable", T(.95)); house(k, e, Vector3(-1.05, 0, .35), Vector3(1.3, .75, .65), PI / 2, "gable" if e != 0 else "flat", T(.95))
	# training yard: targets, weapon rack
	for i in 2:
		k.at(Vector3(.35 + i * .62, 0, .25 - i * .1)); k.box(Vector3.ZERO, Vector3(.05, .5, .05), C("6b4427")); k.lathe(Vector3(0, .62, .0), [[.24, 0.0], [.24, .07]], C("f7f0dd"), 12, false, Vector3(PI / 2, 0, 0)); k.lathe(Vector3(0, .62, .072), [[.17, 0.0], [.17, .006]], C("d23b2e"), 12, false, Vector3(PI / 2, 0, 0)); k.lathe(Vector3(0, .62, .08), [[.09, 0.0], [.09, .006]], C("f7f0dd"), 10, false, Vector3(PI / 2, 0, 0)); k.pop()
	k.box(Vector3(.75, .3, 1.1), Vector3(.95, .06, .06), C("7a5230"))
	for x in [-.45, .45]: k.box(Vector3(.75 + x, 0, 1.1), Vector3(.06, .5, .06), C("7a5230"))
	for i in 4:
		if e < 2: k.cyl(Vector3(.42 + i * .22, 0, 1.18), .018, .95, C("a77b4c"), 5, -1.0, Vector3(-.12, 0, 0)); k.lathe(Vector3(.42 + i * .22, .94, 1.065), [[.05, 0.0], [0.0, .18]], C("c9d3da"), 4, false)
		else: k.box(Vector3(.42 + i * .22, 0, 1.18), Vector3(.05, .72, .06), C("5e3f26") if i % 2 else C("2f3439"), .7, 0, Vector3(-.12, 0, 0))
	k.at(Vector3(0, 0, -.36)); k.box(Vector3(0, .55, .02), Vector3(.5, .4, .06), T(.9)); k.box(Vector3(-.0, .58, .06), Vector3(.05, .34, .03), C("f3ead6"), 1, 0, Vector3(0, 0, .6)); k.box(Vector3(0, .58, .06), Vector3(.05, .34, .03), C("f3ead6"), 1, 0, Vector3(0, 0, -.6)); k.pop()
	k.flag(Vector3(1.25, 0, -.2), 1.75, .55); k.flag(Vector3(-1.3, 0, 1.25), 1.3, .45)

static func stable(k: Kit, e: int) -> void:
	pad(k, 2.95, ["cfa86c", "a08c62", "9b9a92"][e])
	if e < 2:
		house(k, e, Vector3(0, 0, -.8), Vector3(2.6, .85, 1.05), 0, "gable", T(.95), 0, false)
		for i in 3: k.box(Vector3(-.8 + i * .8, .08, -.26), Vector3(.5, .62, .06), C("2f2119")); k.box(Vector3(-.8 + i * .8, .08, -.23), Vector3(.5, .3, .06), C("8a5a34")); k.box(Vector3(-.8 + i * .8, .5, -.2), Vector3(.13, .15, .26), C(["9c6b43", "3b2b22", "d9d2c4"][i]), .8, 0, Vector3(.4, 0, 0))
		for i in 6: k.box(Vector3(-1.35 + i * .54, 0, 1.35), Vector3(.07, .4, .07), C("7a5230"))
		for z in 3:
			for x in [-1.35, 1.35]: k.box(Vector3(x, 0, .25 + z * .5), Vector3(.07, .4, .07), C("7a5230"))
		for y in [.18, .33]: k.box(Vector3(0, y, 1.35), Vector3(2.7, .05, .04), C("a77b4c")); k.box(Vector3(-1.35, y, .75), Vector3(.04, .05, 1.2), C("a77b4c")); k.box(Vector3(1.35, y, .75), Vector3(.04, .05, 1.2), C("a77b4c"))
		for q in [[-.75, .55], [-.5, .8]]: k.lathe(Vector3(q[0] - .2, .16, q[1]), [[.16, 0.0], [.16, .36]], C("e3c25c"), 10, false, Vector3(0, 0, -PI / 2))
		k.at(Vector3(.45, 0, .7), 2.2, .72); UnitModels.horse(k, "9c6b43", "3d2a1d"); k.pop()
		# part numbers inside a building would swing with the unit animation, so freeze them
	else:
		house(k, 2, Vector3(0, 0, -.6), Vector3(2.6, 1.15, 1.4), 0, "flat", null, 0, false)
		for i in 3: # saw-tooth roof
			var x := -.86 + i * .86
			k.quad(Vector3(x - .43, 1.25, -1.28), Vector3(x + .43, 1.7, -1.28), Vector3(x + .43, 1.7, .08), Vector3(x - .43, 1.25, .08), Vector3(-.5, 1, 0), T(.95)); k.quad(Vector3(x + .43, 1.25, -1.28), Vector3(x + .43, 1.7, -1.28), Vector3(x + .43, 1.7, .08), Vector3(x + .43, 1.25, .08), Vector3(1, 0, 0), C("8fc9de"))
			for z in [-1.28, .08]: k.tri(Vector3(x - .43, 1.25, z), Vector3(x + .43, 1.25, z), Vector3(x + .43, 1.7, z), Vector3(0, 0, z + .6), C("b5694a"))
		for x in [-.7, .7]:
			k.box(Vector3(x, .05, .1), Vector3(.85, .85, .06), C("4a4f52"))
			for i in 4: k.box(Vector3(x, .1 + i * .2, .135), Vector3(.8, .03, .03), C("7b8489"))
		chimney(k, Vector3(1.2, 0, -1.1), 2.3, .16)
		for i in 2: UnitModels.wheel(k, Vector3(1.0 + i * .0, .16 + i * .0, .75 + i * .4), .16, false, .1)
		crate(k, Vector3(-.95, 0, .8), .34, .2); crate(k, Vector3(-.6, 0, 1.05), .28); barrel(k, Vector3(-1.2, 0, 1.15), .13, "c0392b")
	k.flag(Vector3(-1.3, 0, -.1), 1.75, .5)

static func workshop(k: Kit, e: int) -> void:
	pad(k, 2.95, ["cfa86c", "9c8c70", "9b9a92"][e])
	if e < 2:
		for x in [-1.0, 0.0, 1.0]:
			for z in [-1.0, 1.0]: k.box(Vector3(x * 1.15, 0, -.7 + z * .55), Vector3(.13, 1.15, .13), C(WOOD[e]))
		k.box(Vector3(0, .05, -1.25), Vector3(2.3, 1.0, .08), C("a77b4c") if e == 0 else C("efe2c4"))
		k.gable(Vector3(0, 1.15, -.7), Vector3(2.45, .68, 1.3), T(.95), C(WALL[e]), .14, C(WOOD[e]))
	else: house(k, 2, Vector3(0, 0, -.7), Vector3(2.5, 1.25, 1.2), 0, "gable", T(.95), .5, false); k.box(Vector3(0, .05, -.08), Vector3(1.4, .95, .06), C("2f3439")); chimney(k, Vector3(-1.15, 0, -1.15), 2.2, .15)
	k.at(Vector3(.0 if e < 2 else .2, 0, -.65 if e < 2 else .65), .5, .8); UnitModels.siege(k, [1, 3, 4][e]); k.pop()
	k.box(Vector3(-.9, 0, .7), Vector3(.75, .34, .32), C("8a6238"), 1.0, .02); k.box(Vector3(-1.0, .34, .7), Vector3(.2, .12, .12), C("5a6168")); k.box(Vector3(-.72, .34, .66), Vector3(.3, .03, .05), C("c9d3da"))
	logs(k, Vector3(.95, 0, .95), .7, .3) if e < 2 else crate(k, Vector3(1.05, 0, 1.0), .34)
	for i in 3: k.ball(Vector3(-.3 + i * .17, .08, 1.15), Vector3(.085, .085, .085), C("8d897f") if e == 0 else C("2b2b30"), 7, 4)
	k.flag(Vector3(1.3, 0, .1), 1.7, .5)

static func fort(k: Kit, e: int) -> void:
	pad(k, 3.95, ["cdb98c", "8f8b80", "93938c"][e])
	var c := C(["d2bd94", "a5a197", "a9a79d"][e])
	wall_ring(k, mini(e, 1), 3.5, .95)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			if e < 2: tower(k, 1, Vector3(1.55 * x, 0, 1.55 * z), .42, 1.55, "cone")
			else: k.lathe(Vector3(1.5 * x, 0, 1.5 * z), [[.62, 0.0], [.55, .8], [.5, .95], [.0, 1.1]], [c, C("8b897f"), C("7d8565")], 8, false); k.box(Vector3(1.5 * x, .55, 1.5 * z + .5 * z), Vector3(.5, .12, .12), C("23282c"))
	k.box(Vector3(0, 0, -.2), Vector3(1.7, 1.7, 1.5), c, .95, .05); k.merlons(Vector3(0, 1.7, -.2), 1.5, 1.3, c, .17, .3)
	k.box(Vector3(0, .0, .56), Vector3(.46, .7, .1), C("4a2f1d")); k.box(Vector3(0, .85, .555), Vector3(.5, .6, .05), T())
	if e < 2: k.box(Vector3(0, 1.7, -.2), Vector3(.9, .6, .8), C("efe2c4")); k.hip(Vector3(0, 2.3, -.2), Vector3(.9, .6, .8), T(.95), .12, .3)
	else: k.box(Vector3(0, 1.7, -.2), Vector3(.8, .35, .8), C("8b897f"), .85); k.cyl(Vector3(0, 1.95, .1), .07, .9, C("4f5a48"), 8, -1.0, Vector3(PI / 2 - .2, 0, 0))
	k.flag(Vector3(.4 if e < 2 else -.5, 1.75 if e < 2 else 1.7, -.6 if e < 2 else -.6), 1.5, .7)

static func wonder(k: Kit, i: int) -> void:
	pad(k, 4.9 if i != 3 else 3.9, "d8c290")
	match i:
		0:
			for j in 9: k.box(Vector3(0, j * .32, 0), Vector3(4.5 - j * .47, .33, 4.5 - j * .47), C("e3c98e") if j % 2 else C("dbbf80"), .985, .02)
			k.lathe(Vector3(0, 2.88, 0), [[.38, 0.0], [0.0, .5]], C("f2cf58"), 4, false, Vector3.ZERO, Vector2.ONE, true, PI / 4)
			k.box(Vector3(0, 0, 2.05), Vector3(.8, .75, .5), C("cfb274"), .85); k.box(Vector3(0, 0, 2.28), Vector3(.34, .5, .06), C("3a2a1e"))
			for x in [-1.0, 1.0]: k.lathe(Vector3(.85 * x, 0, 2.2), [[.12, 0.0], [.08, 1.0], [0.0, 1.16]], [C("e8d6ae"), C("f2cf58")], 4, false, Vector3.ZERO, Vector2.ONE, true, PI / 4); k.flag(Vector3(1.5 * x, 0, 2.2), 1.2, .45)
		1:
			for j in 4:
				var s := 4.4 - j * 1.0; var y := j * .62
				k.box(Vector3(0, y, -.0), Vector3(s, .62, s), C("e0b98a"), .97, .02)
				for a in 4:
					k.push(Transform3D(Basis(Vector3.UP, a * PI / 2), Vector3(0, y, 0)))
					for q in int(s / .55): k.box(Vector3(-s / 2 + .35 + q * .55, .05, s / 2 - .02), Vector3(.26, .4, .05), C("a8764c"))
					for q in int(s / .4):
						var x := -s / 2 + .25 + q * .4
						k.ball(Vector3(x, .66, s / 2 - .22), Vector3(.2, .16, .18), C(["5a9440", "6fae4a", "4c8438"][q % 3]), 6, 4)
						if q % 2 == 0: k.box(Vector3(x, .28, s / 2 + .02), Vector3(.12, .38, .06), C("6fae4a"), 1.6)
						if q % 3 == 1: k.ball(Vector3(x, .8, s / 2 - .2), Vector3(.07, .07, .07), C(["e85d8a", "f2b21d", "f7f0dd"][q % 3]), 6, 4)
					k.pop()
			k.box(Vector3(0, .05, 1.55), Vector3(.5, .06, 1.6), C("5db3d6"), 1, 0, Vector3(.62, 0, 0)); tree(k, Vector3(0, 2.48, 0), 1.25)
			for x in [-1.0, 1.0]: k.flag(Vector3(2.1 * x, .62, 2.1), .9, .45)
		2:
			for j in 3:
				var r := 2.25 - j * .1
				k.lathe(Vector3(0, j * .72, 0), [[r, 0.0], [r, .62], [r + .06, .62], [r + .06, .72], [r - .5, .72]], C("e6d3a6"), 24, false, Vector3.ZERO, Vector2(1.0, .86), false)
				for q in 24:
					if j == 2 and q > 6 and q < 13: continue
					var a := TAU * (q + .5) / 24; k.box(Vector3(sin(a) * r * .985, j * .72 + .08, cos(a) * r * .86 * .985), Vector3(.3, .44, .12), C("5b4632"), 1, 0, Vector3(0, a, 0))
			k.lathe(Vector3(0, .1, 0), [[1.25, 0.0], [1.7, 1.0], [1.85, 1.9]], C("d2bd94"), 24, false, Vector3.ZERO, Vector2(1.0, .84), false); k.lathe(Vector3(0, .1, 0), [[1.3, 0.0], [1.3, .03]], C("e8c98a"), 24, false, Vector3.ZERO, Vector2(1.0, .84))
			for q in 6: var a := TAU * q / 6; k.flag(Vector3(sin(a) * 2.0, 2.1, cos(a) * 1.7), .75, .4)
		3:
			k.box(Vector3.ZERO, Vector3(3.2, .6, 3.2), C("cfc7b4"), .92, .04); k.box(Vector3(0, .6, 0), Vector3(1.7, 2.0, 1.7), C("f3ead6"), .8, .04); k.box(Vector3(0, 2.6, 0), Vector3(1.6, .14, 1.6), C("cfc7b4")); k.lathe(Vector3(0, 2.7, 0), [[.62, 0.0], [.5, 1.3]], C("f3ead6"), 8, false); k.lathe(Vector3(0, 4.0, 0), [[.66, 0.0], [.66, .12]], C("cfc7b4"), 8, false)
			for q in 6: var a := TAU * q / 6; column(k, Vector3(sin(a) * .4, 4.1, cos(a) * .4), .6, .05)
			k.ball(Vector3(0, 4.35, 0), Vector3(.22, .3, .22), C("ffb938"), 8, 5); k.lathe(Vector3(0, 4.7, 0), [[.56, 0.0], [.5, .12], [.2, .4], [0.0, .5]], T(), 10); k.box(Vector3(0, 1.75, .78), Vector3(.7, .55, .08), T(), 1, 0, Vector3(-.1, 0, 0))
			for x in [-1.0, 1.0]: k.flag(Vector3(1.35 * x, .6, 1.35), 1.0, .45)
			k.box(Vector3(0, .05, 1.65), Vector3(.7, .3, .5), C("cfc7b4")); k.box(Vector3(0, .6, .84), Vector3(.36, .6, .06), C("5b3b26"))
		4:
			k.box(Vector3.ZERO, Vector3(4.5, .28, 4.5), C("f3ead6"), .98, .03); k.box(Vector3(0, .28, -.2), Vector3(2.3, 1.35, 2.3), C("fbf6ea"), 1.0, .04)
			for a in 4:
				k.push(Transform3D(Basis(Vector3.UP, a * PI / 2), Vector3(0, .28, -.2))); k.box(Vector3(0, 0, 1.12), Vector3(.95, 1.5, .14), C("fbf6ea"), 1, .03); k.box(Vector3(0, 0, 1.18), Vector3(.58, .85, .06), C("8fa7b5")); k.lathe(Vector3(0, .85, 1.17), [[.29, 0.0], [.29, .07]], C("8fa7b5"), 12, false, Vector3(PI / 2, 0, 0)); k.box(Vector3(0, 1.36, 1.2), Vector3(.8, .07, .02), T())
				for x in [-.8, .8]: k.box(Vector3(x, .15, 1.13), Vector3(.28, .42, .05), C("8fa7b5")); k.box(Vector3(x, .75, 1.13), Vector3(.28, .42, .05), C("8fa7b5"))
				k.pop()
			k.lathe(Vector3(0, 1.6, -.2), [[.75, 0.0], [.75, .4], [.8, .42], [.95, .75], [.85, 1.2], [.45, 1.6], [.08, 1.85], [0.0, 1.95]], C("fbf6ea"), 16); k.lathe(Vector3(0, 1.88, -.2), [[.765, 0.0], [.765, .1]], T(), 16); k.lathe(Vector3(0, 3.5, -.2), [[.03, 0.0], [.03, .3], [.08, .34], [0.0, .5]], C("e8c25a"), 6)
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					k.lathe(Vector3(.78 * x, 1.6, -.2 + .78 * z), [[.24, 0.0], [.24, .2], [.29, .34], [.16, .56], [0.0, .68]], [C("fbf6ea"), T(), T(), T()], 10); k.lathe(Vector3(1.95 * x, .28, 1.95 * z), [[.2, 0.0], [.14, 2.2], [.2, 2.25], [.2, 2.33], [.13, 2.33], [.13, 2.6], [.17, 2.65], [0.0, 2.95]], C("fbf6ea"), 9)
			k.box(Vector3(0, .28, 1.75), Vector3(.5, .03, .8), C("5db3d6"))
		5:
			var ir := C("8a5b3c"); var ir2 := C("754a30")
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					k.box(Vector3(1.85 * x, 0, 1.85 * z), Vector3(.95, .35, .95), C("cfc7b4"), .9, .04)
					var pts := [[1.8, .3, .55], [1.18, 1.7, .4], [.72, 3.1, .28], [.36, 4.7, .18], [.1, 6.6, .1]]
					for i2 in 4:
						var a: Array = pts[i2]; var b: Array = pts[i2 + 1]
						for sx in [-1.0, 1.0]:
							for sz in [-1.0, 1.0]:
								var A := Vector3(a[0] * x + a[2] / 2 * sx, a[1], a[0] * z + a[2] / 2 * sz); var B := Vector3(b[0] * x + b[2] / 2 * sx, b[1], b[0] * z + b[2] / 2 * sz)
								strut(k, A, B, .075 - i2 * .012, ir)
						for q in 4:
							var t0 := q / 4.0; var t1 := (q + 1) / 4.0
							for f in [[1, 0], [0, 1]]:
								var s := 1.0 if q % 2 else -1.0
								var A2 := Vector3(lerpf(a[0], b[0], t0) * x, lerpf(a[1], b[1], t0), lerpf(a[0], b[0], t0) * z); var B2 := Vector3(lerpf(a[0], b[0], t1) * x, lerpf(a[1], b[1], t1), lerpf(a[0], b[0], t1) * z); var w: float = lerpf(a[2], b[2], t0) / 2
								var o := Vector3(f[0] * w * s, 0, f[1] * w * s); var oo := Vector3(f[1] * w * x, 0, f[0] * w * z)
								strut(k, A2 + o + oo, B2 - o + oo, .035, ir2)
			for y in [[1.7, 2.9], [3.1, 1.85]]: k.box(Vector3(0, y[0], 0), Vector3(y[1], .16, y[1]), ir, 1, .03); k.box(Vector3(0, y[0] + .16, 0), Vector3(y[1] * .97, .1, y[1] * .97), T())
			k.box(Vector3(0, 4.65, 0), Vector3(.95, .1, .95), ir); k.box(Vector3(0, 6.3, 0), Vector3(.5, .3, .5), ir); k.flag(Vector3(0, 6.6, 0), 1.1, .7)
			for a in 4: # arches
				k.push(Transform3D(Basis(Vector3.UP, a * PI / 2), Vector3.ZERO))
				for q in 8:
					var t0 := PI * q / 8; var t1 := PI * (q + 1) / 8
					strut(k, Vector3(cos(t0) * 1.4, .5 + sin(t0) * 1.05, 1.62 - sin(t0) * .25), Vector3(cos(t1) * 1.4, .5 + sin(t1) * 1.05, 1.62 - sin(t1) * .25), .06, ir)
				k.pop()

static func strut(k: Kit, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var d := b - a; var l := d.length()
	var q := Quaternion(Vector3.UP, d / l)
	k.push(Transform3D(Basis(q), a)); k.box(Vector3.ZERO, Vector3(r * 1.6, l, r * 1.6), c); k.pop()

## Wooden frame shown around unfinished buildings
static func scaffold(k: Kit) -> void:
	var w := C("b98d5c")
	for x in [-1.0, 0.0, 1.0]:
		for z in [-1.0, 1.0]: k.box(Vector3(.47 * x, 0, .47 * z), Vector3(.035, .75, .035), w); k.box(Vector3(.47 * z, 0, .47 * x), Vector3(.035, .75, .035), w)
	for y in [.25, .6]:
		for z in [-1.0, 1.0]: k.box(Vector3(0, y, .47 * z), Vector3(1.0, .025, .06), w); k.box(Vector3(.47 * z, y, 0), Vector3(.06, .025, 1.0), w)
	strut(k, Vector3(-.47, 0, .49), Vector3(0, .7, .49), .015, w); strut(k, Vector3(.49, 0, .47), Vector3(.49, .7, 0), .015, w)
	k.box(Vector3(0, -.02, 0), Vector3(1.0, .05, 1.0), C("b7976a"))

static func good(k: Kit, kind: String) -> void:
	match kind:
		"horses": k.at(Vector3(-.3, 0, .1), .6, .75); UnitModels.horse(k, "9c6b43", "3d2a1d"); strip(k); k.pop(); k.at(Vector3(.45, 0, -.2), -.7, .7); UnitModels.horse(k, "d9d2c4", "8d8577"); strip(k); k.pop()
		"marble":
			for q in [[-.3, 0, 0, .5, .3], [.25, 0, .15, .42, -.2], [0, .38, .05, .4, .6]]: k.box(Vector3(q[0], q[1], q[2]), Vector3(q[3], .36, .4), C("f4f1ea"), .96, .03, Vector3(0, q[4], 0))
			k.ball(Vector3(-.1, .1, -.5), Vector3(.6, .55, .35), C("e2ded4"), 6, 4)
		"spices":
			for q in [[-.35, .1, "e0552f"], [.05, .3, "f2b21d"], [.4, 0, "b5713a"], [0, -.25, "8fae3a"]]: k.lathe(Vector3(q[0], 0, q[1]), [[.17, 0.0], [.22, .12], [.2, .24]], C("e3cd95"), 9); k.lathe(Vector3(q[0], .22, q[1]), [[.19, 0.0], [0.0, .2]], C(q[2]), 9)
		"iron":
			k.ball(Vector3(-.1, .1, -.1), Vector3(.55, .5, .45), C("6b5f5a"), 6, 4); k.ball(Vector3(.4, .05, .2), Vector3(.3, .3, .28), C("7a4a38"), 6, 4)
			for q in [[-.2, .5, .1], [.15, .42, .22], [-.45, .25, .25]]: k.lathe(Vector3(q[0], q[1] - .12, q[2]), [[.09, 0.0], [.06, .2], [0.0, .3]], C("c9a08a"), 5, false)
		"dates":
			for q in [[-.3, 0, 1.0], [.35, -.15, .8]]:
				k.lathe(Vector3(q[0], 0, q[1]), [[.1 * q[2], 0.0], [.065 * q[2], .6 * q[2]], [.07 * q[2], 1.25 * q[2]]], C("8a6a4c"), 7)
				for a in 8:
					k.push(Transform3D(Basis(Vector3.UP, a * TAU / 8), Vector3(q[0], 1.25 * q[2], q[1]))); k.box(Vector3(0, 0, .1), Vector3(.14, .03, .42), C("5a9440"), 1, 0, Vector3(-.35, 0, 0)); k.box(Vector3(0, .08, .42), Vector3(.1, .03, .4), C("6fae4a"), .6, 0, Vector3(.45, 0, 0)); k.pop()
				for a in 3: k.ball(Vector3(q[0] + sin(a * 2.1) * .12, 1.12 * q[2], q[1] + cos(a * 2.1) * .12), Vector3(.07, .1, .07), C("a8501f"), 6, 4)
		"papyrus":
			for i in 14:
				var p := Vector3(k.rng.randf_range(-.5, .5), 0, k.rng.randf_range(-.4, .4)); var h := k.rng.randf_range(.6, 1.0)
				k.box(p, Vector3(.03, h, .03), C("6fae4a"), .7, 0, Vector3(k.rng.randf_range(-.12, .12), 0, k.rng.randf_range(-.12, .12))); k.lathe(p + Vector3(0, h - .04, 0), [[.02, 0.0], [.14, .13], [.08, .17]], C("c9cf6a"), 6, false)

## Turns moving parts into still ones (statues, stabled horses)
static func strip(k: Kit) -> void:
	for i in range(3, k.q.size(), 4): k.q[i] = 0.0

static func scenery(k: Kit, kind: String) -> void:
	k.jitter = .06
	match kind:
		"oak0", "oak1":
			var s := 1.0 if kind == "oak0" else 1.2
			k.cyl(Vector3.ZERO, .1 * s, .55 * s, C("6b4a30"), 6, .065 * s)
			var g := ["5b9a3c", "6cab45", "4f8b36"]
			for q in ([[0, .95, 0, .46], [.28, .75, .12, .33], [-.25, .8, -.1, .34], [.02, 1.28, -.03, .32]] if kind == "oak0" else [[0, .85, 0, .42], [-.27, .72, .15, .3], [.25, .95, -.08, .34], [.0, 1.25, .06, .28]]): k.ball(Vector3(q[0], q[1], q[2]) * s, Vector3(q[3], q[3] * .88, q[3]) * s, C(g[int(q[3] * 100) % 3]), 7, 5)
		"pine0", "pine1":
			var h := 1.0 if kind == "pine0" else 1.25
			k.cyl(Vector3.ZERO, .08, .4, C("5e4027"), 6)
			for i in 4: k.lathe(Vector3(0, .28 * h + i * .33 * h, 0), [[.5 - i * .105, 0.0], [.02, .52 * h]], C(["35693a", "3d7741", "468349", "509054"][i]), 7, false, Vector3.ZERO, Vector2.ONE, true, i * .5)
		"snow0", "snow1":
			var h := 1.0 if kind == "snow0" else 1.25
			k.cyl(Vector3.ZERO, .08, .4, C("5e4027"), 6)
			for i in 4: k.lathe(Vector3(0, .28 * h + i * .33 * h, 0), [[.5 - i * .105, 0.0], [.27 - i * .055, .24 * h], [.02, .52 * h]], [C("4b7a5b"), C("f2f7fb")], 7, false, Vector3.ZERO, Vector2.ONE, true, i * .5)
		"palm0", "palm1":
			var h := 1.35 if kind == "palm0" else 1.0
			k.lathe(Vector3.ZERO, [[.09, 0.0], [.06, h * .5], [.065, h]], C("a07b52"), 6)
			for a in 7:
				k.push(Transform3D(Basis(Vector3.UP, a * TAU / 7 + h), Vector3(0, h, 0))); k.box(Vector3(0, 0, .12), Vector3(.15, .03, .42), C("6a9c3f"), 1, 0, Vector3(-.3, 0, 0)); k.box(Vector3(0, .04, .45), Vector3(.12, .03, .42), C("7fb04b"), .5, 0, Vector3(.5, 0, 0)); k.pop()
		"rock0", "rock1", "rock2":
			var r := RandomNumberGenerator.new(); r.seed = kind.hash()
			var c := C("9b958a"); var n := 3
			for i in n:
				var s := Vector3(r.randf_range(.45, .7), r.randf_range(.8, 1.7) if i == 0 else r.randf_range(.4, .8), r.randf_range(.45, .7))
				k.lathe(Vector3(r.randf_range(-.25, .25) * i, -.1, r.randf_range(-.25, .25) * i), [[s.x, 0.0], [s.x * .82, s.y * .45], [s.x * .45, s.y * .85], [s.x * .12, s.y]], [c, C("aaa498"), C("bdb8ac")], 6, false, Vector3.ZERO, Vector2(1, s.z / s.x), true, r.randf() * 3)
		"oilseep":
			k.lathe(Vector3.ZERO, [[.7, .02], [.6, .05], [0.0, .055]], C("17151a"), 12, true, Vector3.ZERO, Vector2(1, .8)); k.ball(Vector3(.2, .05, .1), Vector3(.16, .07, .16), C("2a2630"), 8, 4); k.ball(Vector3(-.25, .04, -.1), Vector3(.1, .05, .1), C("2a2630"), 7, 4)
			for i in 5: k.ball(Vector3(cos(i * 1.3) * .72, .04, sin(i * 1.3) * .6), Vector3(.14, .1, .12), C("6e675c"), 6, 4)
		"grass": 
			for i in 5: k.box(Vector3(cos(i * 1.3) * .1, 0, sin(i * 1.3) * .1), Vector3(.05, .2 + .06 * (i % 3), .02), C("86b24c"), .2, 0, Vector3(cos(i * 1.3) * .3, i, sin(i * 1.3) * .3))
		"flower":
			for i in 4: var p := Vector3(cos(i * 1.7) * .16, 0, sin(i * 1.7) * .16); k.box(p, Vector3(.02, .16, .02), C("5a9440")); k.ball(p + Vector3(0, .18, 0), Vector3(.05, .035, .05), C(["f7f0dd", "f2b21d", "e85d8a", "f7f0dd"][i]), 6, 3)
		"stone": k.ball(Vector3(0, .03, 0), Vector3(.17, .11, .14), C("a8a297"), 6, 4); k.ball(Vector3(.2, .02, .08), Vector3(.09, .07, .08), C("97917f"), 5, 3)

static func build(key: String, e: int, l := 0) -> Kit:
	var k := Kit.new(); k.rng.seed = hash(key) + e * 7 + l
	match key:
		"city": city(k, e, l)
		"farm": farm(k, e)
		"camp": camp(k, e)
		"mine": mine(k, e)
		"oil": oil(k)
		"granary", "sawmill", "smelter": mill(k, key, e)
		"market": market(k, e)
		"temple": temple(k, e)
		"library": library(k, e)
		"univ": univ(k, e)
		"barracks": barracks(k, e)
		"stable": stable(k, e)
		"workshop": workshop(k, e)
		"tower":
			pad(k, 1.95, "a8a08c"); tower(k, e, Vector3.ZERO, .62, 2.3, "cone" if e == 1 else "open"); crate(k, Vector3(.72, 0, .72), .24, .3)
			if e == 2: k.lathe(Vector3(0, 2.5, 0), [[.6, 0.0], [.6, .3], [.7, .3], [.15, .5]], [C("8fc9de"), T(), T()], 8, false)
		"fort": fort(k, e)
	if key.begins_with("w") and key.length() == 2: wonder(k, int(key[1]))
	if key in ["stable", "workshop"]:
		for i in range(3, k.q.size(), 4):
			if k.q[i] != Kit.FLAG and k.q[i] != Kit.ROTOR: k.q[i] = 0.0
	return k
