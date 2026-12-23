class_name Kit
## Modelling kit. Vertex colour = colour x baked occlusion, alpha = how much of the nation colour shows.
## CUSTOM0 = pivot of the moving part, and its part number.

enum {BODY, LEG_L, LEG_R, ARM_L, ARM_R, WHEEL, GUN, LEG_A, LEG_B, FLAG, ROTOR, BOB}

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var q := PackedFloat32Array()
var xf := Transform3D.IDENTITY
var part := 0
var pivot := Vector3.ZERO
var stack := []
var jitter := 0.035          # small colour variation per face so surfaces do not look flat
var rng := RandomNumberGenerator.new()

func push(t: Transform3D) -> void: stack.append(xf); xf = xf * t
func pop() -> void: xf = stack.pop_back()
func at(p: Vector3, yaw := 0.0, s := 1.0) -> void: push(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p))
func limb(p: int, piv: Vector3) -> void: part = p; pivot = xf * piv
func body() -> void: part = 0; pivot = Vector3.ZERO

static func col(hex: String, team := 0.0) -> Color:
	var k := Color(hex); k.a = team; return k
static func team(v := 1.0) -> Color: return Color(v, v, v, 1)

func tri(a: Vector3, b: Vector3, d: Vector3, out: Vector3, k: Color, na = null, nb = null, nd = null) -> void:
	var g := (d - a).cross(b - a)
	if g.length_squared() < 1e-12: return
	g = g.normalized()
	if g.dot(out) < 0:
		g = -g
		var t := b; b = d; d = t
		var tn = nb; nb = nd; nd = tn
	if xf.basis.determinant() < 0.0:
		var t := b; b = d; d = t
		var tn = nb; nb = nd; nd = tn
	var ps := [a, b, d]; var ns := [na, nb, nd]
	var pv := pivot
	for i in 3:
		v.append(xf * ps[i]); n.append((xf.basis * (ns[i] if ns[i] != null else g)).normalized()); c.append(k)
		q.append_array([pv.x, pv.y, pv.z, part])

func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, out: Vector3, k: Color) -> void:
	var j := rng.randf_range(1.0 - jitter, 1.0 + jitter)
	k = Color(k.r * j, k.g * j, k.b * j, k.a)
	tri(a, b, d, out, k); tri(a, d, e, out, k)

## Box standing on p. taper = top size / bottom size, bev = worn top edge.
func box(p: Vector3, s: Vector3, k: Color, taper := 1.0, bev := 0.0, rot := Vector3.ZERO, topk = null) -> void:
	push(Transform3D(Basis.from_euler(rot), p))
	var h := s * 0.5
	var rows := [[0.0, 1.0]]
	if bev > 0.0: rows.append_array([[s.y - bev, taper], [s.y, taper - bev * 2.0 / minf(s.x, s.z)]])
	else: rows.append([s.y, taper])
	var ring := func(r: Array) -> Array:
		return [Vector3(-h.x * r[1], r[0], -h.z * r[1]), Vector3(h.x * r[1], r[0], -h.z * r[1]), Vector3(h.x * r[1], r[0], h.z * r[1]), Vector3(-h.x * r[1], r[0], h.z * r[1])]
	var dirs := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
	for i in rows.size() - 1:
		var a: Array = ring.call(rows[i]); var b: Array = ring.call(rows[i + 1])
		var kk := k if i == 0 else Color(minf(1, k.r * 1.18), minf(1, k.g * 1.18), minf(1, k.b * 1.18), k.a)
		for j in 4: quad(a[j], a[(j + 1) % 4], b[(j + 1) % 4], b[j], dirs[j] + Vector3(0, 0.01, 0), kk)
	var t: Array = ring.call(rows[rows.size() - 1])
	quad(t[0], t[1], t[2], t[3], Vector3.UP, k if topk == null else topk)
	var u: Array = ring.call(rows[0])
	quad(u[0], u[1], u[2], u[3], Vector3.DOWN, Color(k.r * .7, k.g * .7, k.b * .7, k.a))
	pop()

## Stack of rings: prof = [[radius, height], ...]. Round things: towers, columns, domes, barrels, helmets.
func lathe(p: Vector3, prof: Array, k, sides := 10, smooth := true, rot := Vector3.ZERO, sq := Vector2.ONE, caps := true, turn := 0.0) -> void:
	push(Transform3D(Basis.from_euler(rot), p))
	var pt := func(i: int, j: int) -> Vector3:
		var a := TAU * j / sides + turn
		return Vector3(sin(a) * prof[i][0] * sq.x, prof[i][1], cos(a) * prof[i][0] * sq.y)
	for i in prof.size() - 1:
		var kk: Color = k[mini(i, k.size() - 1)] if k is Array else k
		var dr: float = prof[i + 1][0] - prof[i][0]; var dy: float = prof[i + 1][1] - prof[i][1]
		for j in sides:
			var a: Vector3 = pt.call(i, j); var b: Vector3 = pt.call(i, j + 1); var d: Vector3 = pt.call(i + 1, j + 1); var e: Vector3 = pt.call(i + 1, j)
			var am := TAU * (j + 0.5) / sides + turn
			var up := -dr if absf(dy) > 1e-5 or dr < 0 else -dr
			var out := Vector3(sin(am) * absf(dy), up * signf(dy) if absf(dy) > 1e-5 else (1.0 if dr < 0 else -1.0), cos(am) * absf(dy))
			if dy < 0: out = Vector3(sin(am) * absf(dy), dr, cos(am) * absf(dy))
			if smooth:
				var n1 := Vector3(sin(TAU * j / sides + turn) * absf(dy), out.y, cos(TAU * j / sides + turn) * absf(dy)).normalized()
				var n2 := Vector3(sin(TAU * (j + 1) / sides + turn) * absf(dy), out.y, cos(TAU * (j + 1) / sides + turn) * absf(dy)).normalized()
				tri(a, b, d, out, kk, n1, n2, n2); tri(a, d, e, out, kk, n1, n2, n1)
			else: quad(a, b, d, e, out, kk)
	if caps:
		for e in [0, prof.size() - 1]:
			if prof[e][0] < 0.002: continue
			var kk: Color = k[mini(e, k.size() - 1)] if k is Array else k
			for j in range(1, sides - 1): tri(pt.call(e, 0), pt.call(e, j), pt.call(e, j + 1), Vector3.DOWN if e == 0 else Vector3.UP, kk)
	pop()

func cyl(p: Vector3, r: float, h: float, k: Color, sides := 8, r2 := -1.0, rot := Vector3.ZERO) -> void:
	lathe(p, [[r, 0.0], [r if r2 < 0 else r2, h]], k, sides, true, rot)

func ball(p: Vector3, r: Vector3, k: Color, sides := 8, rings := 5) -> void:
	var prof := []
	for i in rings + 1:
		var a := PI * i / rings - PI / 2
		prof.append([maxf(cos(a), 0.0) , sin(a)])
	push(Transform3D(Basis.from_scale(r), p)); lathe(Vector3.ZERO, prof, k, sides, true, Vector3.ZERO, Vector2.ONE, false); pop()

## Gabled roof along x. over = overhang
func gable(p: Vector3, s: Vector3, k: Color, wall: Color, over := 0.12, trim = null) -> void:
	push(Transform3D(Basis.IDENTITY, p))
	var hx := s.x / 2; var hz := s.z / 2
	for sx in [-1.0, 1.0]: tri(Vector3(hx * sx, 0, -hz), Vector3(hx * sx, 0, hz), Vector3(hx * sx, s.y, 0), Vector3(sx, 0, 0), wall)
	var ox := hx + over; var dz := over; var dy := s.y / hz * over
	var th := 0.07
	for sz in [-1.0, 1.0]:
		var a := Vector3(-ox, -dy, (hz + dz) * sz); var b := Vector3(ox, -dy, (hz + dz) * sz)
		var rows := maxi(2, int(s.z / 0.42))
		# overlapping courses of tiles
		for i in rows:
			var t0 := float(i) / rows; var t1 := float(i + 1) / rows
			var up := Vector3(0, th, 0)
			var lift := Vector3(0, 0.035, 0.035 * sz)
			var a0 := a.lerp(Vector3(-ox, s.y, 0), t0) + up + lift; var b0 := b.lerp(Vector3(ox, s.y, 0), t0) + up + lift
			var a1 := a.lerp(Vector3(-ox, s.y, 0), t1) + up; var b1 := b.lerp(Vector3(ox, s.y, 0), t1) + up
			var sh := 0.93 + 0.12 * t0
			quad(a0, b0, b1, a1, Vector3(0, hz, s.y * sz), Color(k.r * sh, k.g * sh, k.b * sh, k.a))
			quad(a0, b0, b0 - lift, a0 - lift, Vector3(0, -.2, sz), Color(k.r * .7, k.g * .7, k.b * .7, k.a))
		quad(a, b, b + Vector3(0, th, 0), a + Vector3(0, th, 0), Vector3(0, 0, sz), Color(k.r * .75, k.g * .75, k.b * .75, k.a))
		quad(a, b, Vector3(ox, s.y, 0), Vector3(-ox, s.y, 0), Vector3(0, -1, 0), Color(k.r * .5, k.g * .5, k.b * .5, k.a))
		for sx in [-1.0, 1.0]:
			var e := Vector3(ox * sx, -dy, (hz + dz) * sz); var f := Vector3(ox * sx, s.y, 0)
			quad(e, f, f + Vector3(0, th + .04, 0), e + Vector3(0, th + .04, 0), Vector3(sx, 0, 0), trim if trim != null else Color(k.r * .8, k.g * .8, k.b * .8, k.a))
	var rk: Color = trim if trim != null else k
	box(Vector3(0, s.y + th - .03, 0), Vector3(ox * 2 + .03, .09, .12), rk)
	pop()

## Four-sided roof
func hip(p: Vector3, s: Vector3, k: Color, over := 0.12, ridge := 0.35, trim = null) -> void:
	push(Transform3D(Basis.IDENTITY, p))
	var hx := s.x / 2 + over; var hz := s.z / 2 + over; var rx := s.x / 2 * ridge
	var b := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	var t := [Vector3(-rx, s.y, 0), Vector3(rx, s.y, 0), Vector3(rx, s.y, 0), Vector3(-rx, s.y, 0)]
	var d := [Vector3(0, .5, -1), Vector3(1, .5, 0), Vector3(0, .5, 1), Vector3(-1, .5, 0)]
	for j in 4:
		var rows := 3
		for i in rows:
			var t0 := float(i) / rows; var t1 := float(i + 1) / rows; var sh := .94 + .1 * t0
			var l: Vector3 = d[j] * .035
			quad(b[j].lerp(t[j], t0) + l, b[(j + 1) % 4].lerp(t[(j + 1) % 4], t0) + l, b[(j + 1) % 4].lerp(t[(j + 1) % 4], t1), b[j].lerp(t[j], t1), d[j], Color(k.r * sh, k.g * sh, k.b * sh, k.a))
		quad(b[j] + Vector3(0, .02, 0), b[(j + 1) % 4] + Vector3(0, .02, 0), b[(j + 1) % 4] - Vector3(0, .07, 0), b[j] - Vector3(0, .07, 0), d[j], trim if trim != null else Color(k.r * .75, k.g * .75, k.b * .75, k.a))
	quad(b[0] - Vector3(0, .07, 0), b[1] - Vector3(0, .07, 0), b[2] - Vector3(0, .07, 0), b[3] - Vector3(0, .07, 0), Vector3.DOWN, Color(.2, .16, .13, 0))
	pop()

func merlons(p: Vector3, sx: float, sz: float, k: Color, size := 0.16, gap := 0.32) -> void:
	for side in 4:
		var l := sx if side % 2 == 0 else sz
		var cnt := maxi(2, int(l / gap))
		for i in cnt:
			var t := (float(i) + (0.0 if side < 2 else 0.0)) / (cnt - 1) - .5
			var o := Vector3(t * sx, 0, -sz / 2) if side == 0 else (Vector3(sx / 2, 0, t * sz) if side == 1 else (Vector3(t * sx, 0, sz / 2) if side == 2 else Vector3(-sx / 2, 0, t * sz)))
			box(p + o, Vector3(size, size * 1.05, size), k, 1.0)

func flag(p: Vector3, h := 1.0, s := 0.5) -> void:
	cyl(p, .025, h, col("5b4632"), 5)
	ball(p + Vector3(0, h + .02, 0), Vector3(.05, .05, .05), col("e8c25a"), 6, 4)
	limb(FLAG, p + Vector3(0, h - s * .35, 0))
	var y0 := p.y + h - s * .68; var y1 := p.y + h - .03
	for i in 4:
		var x0 := p.x + .02 + s * i / 4.0; var x1 := p.x + .02 + s * (i + 1) / 4.0
		for sd in [-1.0, 1.0]: quad(Vector3(x0, y0, p.z), Vector3(x1, y0, p.z), Vector3(x1, y1, p.z), Vector3(x0, y1, p.z), Vector3(0, 0, sd), team(1.0 if i != 1 else 1.25 if false else 1.0))
	body()

## Occlusion from rays against the model and the ground, multiplied into the colours
func bake_ao(rays := 26, dist := 0.6, strength := 0.62) -> void:
	var am := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var tm := am.generate_triangle_mesh()
	var dirs := []
	for i in rays:
		var y := 1.0 - (i + .5) / rays; var r := sqrt(1 - y * y); var t := i * 2.39996
		dirs.append(Vector3(cos(t) * r, y, sin(t) * r))
	var memo := {}
	for i in v.size():
		var key := [v[i].snapped(Vector3.ONE * .002), n[i].snapped(Vector3.ONE * .05)]
		if not memo.has(key):
			var bs := Basis(Quaternion(Vector3.UP, n[i])) if n[i].y > -.999 else Basis(Vector3.RIGHT, PI)
			# start a little inside the face so corners read their own surroundings
			var tr := i / 3 * 3; var mid := (v[tr] + v[tr + 1] + v[tr + 2]) / 3.0
			var o := v[i].lerp(mid, .06) + n[i] * .012
			o.y = maxf(o.y, .1)
			var occ := 0.0; var tot := 0.0
			for d in dirs:
				var w: float = d.y; var dd: Vector3 = bs * d; tot += w
				var hit := tm.intersect_ray(o, dd)
				if not hit.is_empty():
					var l := (hit.position as Vector3).distance_to(o)
					if l < dist: occ += w * (1.0 - l / dist) * (1.0 - l / dist)
				if dd.y < -.05 and o.y / -dd.y < dist: occ += w * .3 * (1.0 - o.y / -dd.y / dist)
			memo[key] = 1.0 - strength * minf(1.0, occ / tot * 1.25)
		var f: float = memo[key]
		# warm shadows
		c[i] = Color(c[i].r * f, c[i].g * pow(f, 1.06), c[i].b * pow(f, 1.0), c[i].a)

func mesh(ao := true) -> ArrayMesh:
	if ao: bake_ao()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for i in v.size():
		st.set_normal(n[i]); st.set_color(Color(clampf(c[i].r, 0, 1), clampf(c[i].g, 0, 1), clampf(c[i].b, 0, 1), c[i].a))
		st.set_custom(0, Color(q[i * 4], q[i * 4 + 1], q[i * 4 + 2], q[i * 4 + 3]))
		st.add_vertex(v[i])
	st.index(); st.optimize_indices_for_cache()
	return st.commit()
