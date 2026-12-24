class_name View
extends Node3D
## Draws a match. Reads the Sim and never changes it.

const D := preload("res://scripts/defs.gd")
const FP := 1024.0
const US := 0.76          # unit model scale
const CHUNK := 16
const FOG := 256
const FXN := 256
const MODEL_TIER := {D.CIT: [0, 0, 1, 1, 2, 2], D.SCOUT: [0, 0, 0, 0, 1, 1], D.SUPPLY: [0, 0, 0, 0, 1, 1], D.GENERAL: [0, 0, 1, 1, 2, 2], D.CARAVAN: [0, 0, 0, 0, 1, 1]}
const ERA := [0, 0, 1, 1, 2, 2]
const UNIT_H := {D.CAV: 1.4, D.GENERAL: 1.6, D.SCOUT: 1.35, D.SIEGE: 1.2, D.SUPPLY: 1.1, D.CARAVAN: 1.15}
## grass a, grass b, forest floor, sand, rock low, rock high, peak, seabed, water deep, water shallow, sky
const BIOME := [
	["86b552", "74a546", "5d8f3c", "dccb92", "8f8a7e", "a8a295", "f4f6f8", "6f8f86", "1d5f8f", "49b3c4"],
	["dfc27e", "d3b26c", "bfa25c", "ecd9a3", "b18a5e", "c49b6c", "e3c08f", "9c9a74", "1f6f8a", "58c2b8"],
	["d3dce3", "c4d0d9", "b2c2cd", "c9c5b4", "8b8f96", "a9aeb5", "ffffff", "6f8792", "1c4f78", "4f9fc0"],
]
const TREES := [["s_oak0", "s_oak1", "s_pine0"], ["s_palm0", "s_palm1", "s_palm0"], ["s_snow0", "s_snow1", "s_snow0"]]

class Group:
	var mm: MultiMesh
	var n := 0
	var cap := 0
	var h := 1.0

var sim: Sim
var me := 0
var mats := {}
var ug := {}               # unit groups by model name
var bg := {}               # building groups by model name
var decals: Group
var fx: MultiMesh
var fx_i := 0
var clock := 0.0
var fog_mm: MultiMesh
var fog_vp: Array[SubViewport] = []
var fog_img: Image
var seen_img: Image
var fog_t := 0.0
var reveal := false
var borders_img: Image
var borders_tex: ImageTexture
var minimap_tex: ImageTexture
var detail_tex: ImageTexture
var selected := {}         # unit and building ids
var rally := Vector3(-1, 0, -1)
var ghost: MultiMeshInstance3D
var ghost_key := ""
var hts := PackedFloat32Array()
var decor := {}            # chunk index -> Array of MultiMeshInstance3D
var nat_model := []        # per nation: per unit kind model name
var biome := 0
var _names := PackedStringArray()
var hover_enemy := 0
var frac := 0.0
var smoke_n := 0
var cycle: ColorCycle      # color tables of the color-cycling style, null in the normal one
var cyc_tables := ColorCycle.new()
var clip := Rect2(-99, -99, 999, 999) # only things in here are sent to the GPU

func setup(s: Sim, my_id: int) -> void:
	sim = s; me = my_id
	biome = s.cfg.get("biome", 0)
	reveal = s.cfg.get("reveal", false)
	_make_detail()
	_make_fog()
	for n in ["unit", "bld", "terrain", "water", "decal", "fx"]:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % n); mats[n] = m
		m.set_shader_parameter("map_size", float(s.w))
		m.set_shader_parameter("fog_now", fog_vp[0].get_texture()); m.set_shader_parameter("fog_seen", fog_vp[1].get_texture())
		m.set_shader_parameter("fog_on", 0.0 if reveal else 1.0)
		m.set_shader_parameter("detail", detail_tex)
	var tc := []
	for i in 8:
		var c: Color = D.COLORS[s.nats[i].color if i < s.nats.size() else i].srgb_to_linear()
		tc.append(Vector3(c.r, c.g, c.b))
	mats.unit.set_shader_parameter("team_cols", tc); mats.bld.set_shader_parameter("team_cols", tc)
	var B: Array = BIOME[biome]
	mats.water.set_shader_parameter("deep", _lin(B[8])); mats.water.set_shader_parameter("shallow", _lin(B[9]))
	mats.fx.set_shader_parameter("pal", [Color("f6efd9"), Color("ffe27a"), Color(.12, .11, .1, 1), Color(.85, .85, .82, .55), Color(.72, .62, .46, .6), Color(1, .62, .18, .95), Color(1, 1, 1, .9), Color(1, .25, .2, .95), Color(.25, .95, .4, .9), Color(.18, .17, .17, .7), Color(1, .9, .3, .9), Color(.5, .8, 1, .9)])
	var cols := []; var hue := []
	for i in 8:
		var c: Color = D.COLORS[s.nats[i].color if i < s.nats.size() else i]
		cols.append(c); hue.append(Vector3(c.r, c.g, c.b).normalized() if i < s.nats.size() else Vector3.ZERO)
	mats.terrain.set_shader_parameter("hue", hue)
	cyc_tables.setup(Color(B[8]), Color(B[9]), Color(B[3]), cols)
	for n in ["water", "terrain", "decal", "fx"]: mats[n].set_shader_parameter("cyc_tex", cyc_tables.tex)
	set_cycling(App.cycling)
	borders_img = Image.create(s.w * 2, s.w * 2, false, Image.FORMAT_RGBA8)
	borders_tex = ImageTexture.create_from_image(borders_img)
	mats.terrain.set_shader_parameter("borders", borders_tex)
	_build_terrain()
	_build_static()
	decals = Group.new(); decals.mm = _mm(QuadMesh.new(), mats.decal, 64, true); decals.cap = 64
	fx = _mm(QuadMesh.new(), mats.fx, FXN, true)
	for i in FXN:
		fx.set_instance_transform(i, Transform3D.IDENTITY); fx.set_instance_custom_data(i, Color(0, 0, 0, 0)); fx.set_instance_color(i, Color(0, 0.001, 0, 0))
	ghost = MultiMeshInstance3D.new(); ghost.material_override = mats.bld; ghost.visible = false; add_child(ghost)
	update_borders()
	sync()

func set_cycling(on: bool) -> void:
	cycle = cyc_tables if on else null
	for n in ["water", "terrain", "decal", "fx"]: mats[n].set_shader_parameter("cyc", 1.0 if on else 0.0)

static func _lin(hex: String) -> Vector3:
	var c := Color(hex).srgb_to_linear(); return Vector3(c.r, c.g, c.b)

func _mm(mesh: Mesh, mat: Material, cap: int, colors := true) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = colors
	mm.mesh = mesh; mm.instance_count = cap; mm.visible_instance_count = 0 if mat != mats.get("fx") else -1
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-4, -2, -4), Vector3(sim.w + 8, 12, sim.w + 8))
	add_child(mi)
	return mm

func _group(d: Dictionary, name: String, mat: Material) -> Group:
	var g: Group = d.get(name)
	if g == null:
		g = Group.new()
		var mesh: Mesh = load("res://assets/models/%s.res" % name)
		g.h = mesh.get_aabb().end.y
		g.cap = 8; g.mm = _mm(mesh, mat, 8)
		d[name] = g
	return g

func _grow(g: Group, need: int) -> void:
	if need <= g.cap: return
	while g.cap < need: g.cap *= 2
	g.mm.instance_count = g.cap

func _make_detail() -> void:
	var n := 64
	var img := Image.create(n, n, true, Image.FORMAT_L8)
	var r := RandomNumberGenerator.new(); r.seed = 11
	var a := PackedFloat32Array(); a.resize(n * n)
	for i in n * n: a[i] = r.randf()
	for pass_ in 2: # blur, wrapping
		var b := a.duplicate()
		for y in n:
			for x in n:
				var s := 0.0
				for q in [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]: s += b[((y + q[1] + n) % n) * n + (x + q[0] + n) % n]
				a[y * n + x] = s / 5.0
	for i in n * n: img.set_pixel(i % n, i / n, Color(clampf((a[i] - .5) * 3.0 + .5, 0, 1), 0, 0))
	img.generate_mipmaps()
	detail_tex = ImageTexture.create_from_image(img)

# ---------------------------------------------------------------- fog of war
func _make_fog() -> void:
	fog_mm = MultiMesh.new(); fog_mm.transform_format = MultiMesh.TRANSFORM_2D
	var q := QuadMesh.new(); q.size = Vector2.ONE; fog_mm.mesh = q; fog_mm.instance_count = 768; fog_mm.visible_instance_count = 0
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.72, 1.0]); g.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(0, 0, 0, 1)])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(.5, .5); gt.fill_to = Vector2(1, .5); gt.width = 64; gt.height = 64
	for i in 2:
		var vp := SubViewport.new(); vp.size = Vector2i(FOG, FOG); vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS if i == 0 else SubViewport.CLEAR_MODE_ONCE
		var bgr := ColorRect.new(); bgr.color = Color.BLACK; bgr.size = Vector2(FOG, FOG)
		if i == 0: vp.add_child(bgr)
		var mi := MultiMeshInstance2D.new(); mi.multimesh = fog_mm; mi.texture = gt
		var cm := CanvasItemMaterial.new(); cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; mi.material = cm
		vp.add_child(mi); add_child(vp); fog_vp.append(vp)

func _sync_fog() -> void:
	var k := float(FOG) / sim.w
	var n := 0
	for u in sim.units:
		if n >= 760: break
		if u.o == me or sim.allied(me, u.o):
			var r: float = sim.nats[u.o].stat[u.k][6] * k * 2.0
			fog_mm.set_instance_transform_2d(n, Transform2D(0.0, Vector2(r, r), 0.0, Vector2(u.x, u.y) / FP * k)); n += 1
	for b in sim.blds:
		if n >= 768: break
		if b.o == me or sim.allied(me, b.o):
			var r: float = (D.BLDS[b.t].sight if b.done else 3) * k * 2.0
			fog_mm.set_instance_transform_2d(n, Transform2D(0.0, Vector2(r, r), 0.0, Vector2(b.mx(), b.my()) / FP * k)); n += 1
	fog_mm.visible_instance_count = n

## Can the local player see this spot right now? x, z in cells.
func sees(x: float, z: float) -> bool:
	if reveal or fog_img == null: return true
	var px := clampi(int(x / sim.w * fog_img.get_width()), 0, fog_img.get_width() - 1); var py := clampi(int(z / sim.w * fog_img.get_height()), 0, fog_img.get_height() - 1)
	return fog_img.get_pixel(px, py).r > 0.22

func has_seen(x: float, z: float) -> bool:
	if reveal or seen_img == null: return true
	var px := clampi(int(x / sim.w * seen_img.get_width()), 0, seen_img.get_width() - 1); var py := clampi(int(z / sim.w * seen_img.get_height()), 0, seen_img.get_height() - 1)
	return seen_img.get_pixel(px, py).r > 0.2

func set_reveal(on: bool) -> void:
	reveal = on
	for m in mats.values(): m.set_shader_parameter("fog_on", 0.0 if on else 1.0)

# ---------------------------------------------------------------- terrain
func _cell(x: int, y: int) -> int:
	return sim.cells[y * sim.w + x] if x >= 0 and y >= 0 and x < sim.w and y < sim.w else 3

func height(x: float, z: float) -> float:
	var w := sim.w
	var ix := clampi(int(x), 0, w - 1); var iz := clampi(int(z), 0, w - 1)
	var fx_ := clampf(x - ix, 0, 1); var fz := clampf(z - iz, 0, 1)
	var a := lerpf(hts[iz * (w + 1) + ix], hts[iz * (w + 1) + ix + 1], fx_); var b := lerpf(hts[(iz + 1) * (w + 1) + ix], hts[(iz + 1) * (w + 1) + ix + 1], fx_)
	return lerpf(a, b, fz)

func _build_terrain() -> void:
	var w := sim.w; var B: Array = BIOME[biome]
	var col := []
	for h in B: col.append(Color(h))
	# how deep inside a mountain range each cell is
	var depth := PackedInt32Array(); depth.resize(w * w)
	var q := PackedInt32Array()
	for i in w * w:
		if sim.cells[i] != 3: q.append(i)
		else: depth[i] = 99
	var qi := 0
	while qi < q.size():
		var c := q[qi]; qi += 1
		for d in [1, -1, w, -w]:
			var e: int = c + d
			if e < 0 or e >= w * w or (d == 1 and e % w == 0) or (d == -1 and c % w == 0): continue
			if depth[e] > depth[c] + 1: depth[e] = depth[c] + 1; q.append(e)
	hts.resize((w + 1) * (w + 1))
	var vcol := PackedColorArray(); vcol.resize((w + 1) * (w + 1))
	var mini := Image.create(w, w, false, Image.FORMAT_RGB8)
	for vy in w + 1:
		for vx in w + 1:
			var water := 0; var ford := 0; var rock := 0; var tree := 0; var n := 0; var dsum := 0.0; var dmin := 99
			for o in [[-1, -1], [0, -1], [-1, 0], [0, 0]]:
				var cx: int = vx + o[0]; var cy: int = vy + o[1]
				if cx < 0 or cy < 0 or cx >= w or cy >= w: continue
				n += 1
				match sim.cells[cy * w + cx]:
					1: water += 1
					4: ford += 1
					2: tree += 1
					3: rock += 1; dsum += mini(depth[cy * w + cx], 5); dmin = mini(dmin, depth[cy * w + cx])
			var nz := MapGen._h(vx, vy, 3) / 1023.0
			var big := MapGen.noise(vx * 8, vy * 8, 40, 5) / 1023.0
			var h := 0.0; var c: Color = col[0].lerp(col[1], clampf(big * 1.6 - .3 + nz * .25, 0, 1))
			if water == n: h = -0.75; c = col[7]
			elif water > 0 and ford == 0 and water + rock + tree < n or (water > 0 and tree + rock == 0): c = col[3]
			if ford > 0:
				h = -0.07 if water > 0 else 0.0; c = col[3].lerp(col[4], .25)
			elif water > 0 and water < n: h = [0.0, 0.06, -0.17, -0.36][mini(water, 3)]
			if tree > 0 and water == 0: c = c.lerp(col[2], .25 + .2 * tree)
			if rock > 0:
				if rock == n:
					h = dsum / n * 0.62 + (nz - .5) * minf(dmin, 3) * .45
					c = col[4].lerp(col[5], clampf(h / 1.6, 0, 1))
					if h > 2.1: c = col[6]
				else: c = c.lerp(col[4], .5)
			hts[vy * (w + 1) + vx] = h; vcol[vy * (w + 1) + vx] = c
	for y in w:
		for x in w:
			var c: Color = vcol[y * (w + 1) + x].lerp(vcol[(y + 1) * (w + 1) + x + 1], .5)
			var t := sim.cells[y * w + x]
			if t == 1: c = col[8].lerp(col[9], .35)
			elif t == 2: c = col[2].darkened(.28)
			mini.set_pixel(x, y, c)
	minimap_tex = ImageTexture.create_from_image(mini)
	var shore := Image.create(w, w, false, Image.FORMAT_L8) # how close land is, for shallows and foam
	for y in w:
		for x in w:
			var s := 0.0
			for o in [[0, 0, .4], [1, 0, .1], [-1, 0, .1], [0, 1, .1], [0, -1, .1], [1, 1, .05], [-1, 1, .05], [1, -1, .05], [-1, -1, .05]]:
				if sim.cells[clampi(y + o[1], 0, w - 1) * w + clampi(x + o[0], 0, w - 1)] != 1: s += o[2]
			shore.set_pixel(x, y, Color(s, s, s))
	mats.water.set_shader_parameter("shore", ImageTexture.create_from_image(shore))
	for cy0 in range(0, w, CHUNK):
		for cx0 in range(0, w, CHUNK):
			var nx := mini(CHUNK, w - cx0); var ny := mini(CHUNK, w - cy0)
			var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var I := PackedInt32Array()
			for y in ny + 1:
				for x in nx + 1:
					var vx := cx0 + x; var vy := cy0 + y
					V.append(Vector3(vx, hts[vy * (w + 1) + vx], vy)); C.append(vcol[vy * (w + 1) + vx])
					var hl := hts[vy * (w + 1) + maxi(vx - 1, 0)]; var hr := hts[vy * (w + 1) + mini(vx + 1, w)]
					var hu := hts[maxi(vy - 1, 0) * (w + 1) + vx]; var hd := hts[mini(vy + 1, w) * (w + 1) + vx]
					N.append(Vector3(hl - hr, 2.0, hu - hd).normalized())
			for y in ny:
				for x in nx:
					var a := y * (nx + 1) + x
					I.append_array([a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1])
			var arr := []; arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_COLOR] = C; arr[Mesh.ARRAY_INDEX] = I
			var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = mats.terrain; add_child(mi)
			_scenery(cx0, cy0, nx, ny, depth)
	var wm := PlaneMesh.new(); wm.size = Vector2(w + 60, w + 60)
	var wi := MeshInstance3D.new(); wi.mesh = wm; wi.material_override = mats.water; wi.position = Vector3(w / 2.0, -0.17, w / 2.0); add_child(wi)
	# the world beyond the map edge
	var skirt := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(w + 400, w + 400); skirt.mesh = pm
	var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.albedo_color = Color(0.012, 0.02, 0.03) if not reveal else Color("23303a"); skirt.material_override = sm
	skirt.position = Vector3(w / 2.0, -0.9, w / 2.0); add_child(skirt)

func _static_mm(name: String, xfs: Array, parent: Node3D = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true
	mm.mesh = load("res://assets/models/%s.res" % name); mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i]); mm.set_instance_custom_data(i, Color(99, 0, 0, 0)); mm.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mats.bld
	(parent if parent else self).add_child(mi)
	return mi

func _scenery(cx0: int, cy0: int, nx: int, ny: int, depth: PackedInt32Array) -> void:
	var w := sim.w; var sets := {}
	var dense := App.quality > 0
	for y in range(cy0, cy0 + ny):
		for x in range(cx0, cx0 + nx):
			var t := sim.cells[y * w + x]; var h := MapGen._h(x, y, 9)
			var name := ""; var s := 1.0; var p := Vector3(x + .5, 0, y + .5)
			if t == 2:
				name = TREES[biome][h % 3]; s = 0.95 + (h >> 3) % 50 / 100.0
				p += Vector3(((h >> 5) % 60 - 30) / 100.0, 0, ((h >> 2) % 60 - 30) / 100.0)
			elif t == 3 and depth[y * w + x] == 1 and h % 3 == 0:
				name = "s_rock%d" % (h % 3); s = 0.7 + (h >> 4) % 40 / 100.0
			elif t == 3 and depth[y * w + x] >= 2 and h % 11 == 0 and biome != 1:
				name = TREES[2 if biome == 2 else 0][2]; s = 0.8
			if name == "": continue
			p.y = height(p.x, p.z) - 0.03
			if not sets.has(name): sets[name] = []
			sets[name].append(Transform3D(Basis(Vector3.UP, (h % 628) / 100.0).scaled(Vector3.ONE * s), p))
			if t == 2 and dense and h % 4 == 0:
				var p2 := Vector3(x + .5 - ((h >> 5) % 60 - 30) / 80.0, 0, y + .5 - ((h >> 2) % 60 - 30) / 80.0)
				sets[name].append(Transform3D(Basis(Vector3.UP, (h % 311) / 50.0).scaled(Vector3.ONE * s * .8), p2))
	for name in sets: _static_mm(name, sets[name])
	_decor(cx0, cy0)

func _decor(cx0: int, cy0: int) -> void:
	var key := cy0 * 1000 + cx0
	for n in decor.get(key, []): n.queue_free()
	decor[key] = []
	var w := sim.w; var sets := {}
	for y in range(cy0, mini(cy0 + CHUNK, w)):
		for x in range(cx0, mini(cx0 + CHUNK, w)):
			if sim.cells[y * w + x] != 0 or sim.occ[y * w + x] != 0: continue
			var h := MapGen._h(x, y, 21)
			if h % (5 if App.quality > 0 else 11) != 0: continue
			var name: String = ["s_grass", "s_grass", "s_flower", "s_stone", "s_grass"][(h >> 4) % 5]
			if biome != 0 and name != "s_stone": continue
			if not sets.has(name): sets[name] = []
			sets[name].append(Transform3D(Basis(Vector3.UP, h % 6).scaled(Vector3.ONE * (1.0 + (h >> 6) % 5 * .12)), Vector3(x + .2 + (h >> 3) % 7 * .09, 0, y + .2 + (h >> 7) % 7 * .09)))
	for name in sets: decor[key].append(_static_mm(name, sets[name]))

func _build_static() -> void:
	for g in sim.goods: _static_mm("g_" + D.GOODS[g[0]].key, [Transform3D(Basis(Vector3.UP, g[1]), Vector3(g[1] + .5, 0, g[2] + .5))])
	var xs := []
	for o in sim.oils: xs.append(Transform3D(Basis.IDENTITY, Vector3(o.x + 1, 0, o.y + 1)))
	if xs.size() > 0: _static_mm("s_oilseep", xs)

func update_borders() -> void:
	borders_img.fill(Color(0, 0, 0, 0))
	var tw := sim.tw
	for y in tw:
		for x in tw:
			var o := sim.terr[y * tw + x]
			if o == 255: continue
			var c: Color = D.COLORS[sim.nats[o].color]
			var e := Color(c.r, c.g, c.b, .9)
			borders_img.fill_rect(Rect2i(x * 4, y * 4, 4, 4), Color(c.r, c.g, c.b, .1))
			var l: bool = x > 0 and sim.terr[y * tw + x - 1] != o; var r: bool = x < tw - 1 and sim.terr[y * tw + x + 1] != o
			var t: bool = y > 0 and sim.terr[(y - 1) * tw + x] != o; var d: bool = y < tw - 1 and sim.terr[(y + 1) * tw + x] != o
			if (l != r) and (t != d): # cut the corner
				for i in 4:
					var px := i if l else 3 - i
					var py := 3 - i if t else i
					borders_img.set_pixel(x * 4 + px, y * 4 + py, e)
					if i < 3: borders_img.set_pixel(x * 4 + (px + 1 if l else px - 1), y * 4 + py, e)
					for q in range(0, i): borders_img.set_pixel(x * 4 + (q if l else 3 - q), y * 4 + py, Color(0, 0, 0, 0))
				continue
			if x == 0 or sim.terr[y * tw + x - 1] != o: borders_img.fill_rect(Rect2i(x * 4, y * 4, 1, 4), e)
			if x == tw - 1 or sim.terr[y * tw + x + 1] != o: borders_img.fill_rect(Rect2i(x * 4 + 3, y * 4, 1, 4), e)
			if y == 0 or sim.terr[(y - 1) * tw + x] != o: borders_img.fill_rect(Rect2i(x * 4, y * 4, 4, 1), e)
			if y == tw - 1 or sim.terr[(y + 1) * tw + x] != o: borders_img.fill_rect(Rect2i(x * 4, y * 4 + 3, 4, 1), e)
	borders_tex.update(borders_img)

# ---------------------------------------------------------------- every tick
func model_of(o: int, k: int) -> String:
	var t := sim.tier_of(o, k)
	if MODEL_TIER.has(k): t = MODEL_TIER[k][sim.nats[o].age]
	return "u_%s_%d" % [D.UNITS[k].key, t]

func bld_model(b: Sim.Bld) -> String:
	var B: Dictionary = D.BLDS[b.t]
	if D.is_wonder(b.t): return "b_%s_0" % B.key
	var e: int = ERA[sim.nats[b.o].age]
	if b.t == D.CITY: return "b_city_%d_%d" % [e, b.lvl]
	if b.t == D.OILWELL: return "b_oil_2"
	return "b_%s_%d" % [B.key, e]

func sync() -> void:
	nat_model.clear()
	for N in sim.nats:
		var a := []
		for k in D.U_COUNT: a.append(model_of(N.id, k))
		nat_model.append(a)
	for g in ug.values(): g.n = 0
	for g in bg.values(): g.n = 0
	var cnt := {}
	for u in sim.units:
		if u.inb > 0 or not clip.has_point(Vector2(u.x, u.y) / FP): continue
		var nm: String = nat_model[u.o][u.k]
		cnt[nm] = cnt.get(nm, 0) + 1
	for nm in cnt: _grow(_group(ug, nm, mats.unit), cnt[nm])
	var dn := 0
	_grow(decals, sim.units.size() + sim.blds.size() * 2 + selected.size() * 2 + 8)
	var dm := decals.mm
	var up := Basis.from_scale(Vector3.ONE * US)
	for u in sim.units:
		if u.inb > 0 or not clip.has_point(Vector2(u.x, u.y) / FP): continue
		var g: Group = ug[nat_model[u.o][u.k]]
		var yaw := atan2(u.fx, u.fy)
		u.vyaw = lerp_angle(u.vyaw, yaw, 0.55)
		var px := u.px / FP; var pz := u.py / FP
		var dx := (u.x - u.px) / FP; var dz := (u.y - u.py) / FP
		g.mm.set_instance_transform(g.n, Transform3D(up.rotated(Vector3.UP, u.vyaw), Vector3(px, 0, pz)))
		g.mm.set_instance_custom_data(g.n, Color(dx, dz, u.anim + (u.id % 16) / 17.0, u.o))
		g.mm.set_instance_color(g.n, Color.WHITE)
		g.n += 1
		var r: float = D.UNITS[u.k].r / FP
		dm.set_instance_transform(dn, Transform3D(Basis.from_scale(Vector3.ONE * (r * 1.5 + .12)), Vector3(px + .06, .035, pz - .04)))
		dm.set_instance_custom_data(dn, Color(dx, dz, 0, 0)); dm.set_instance_color(dn, Color.WHITE); dn += 1
		if selected.has(u.id) or u.id == hover_enemy:
			var own := u.o == me
			dm.set_instance_transform(dn, Transform3D(Basis.from_scale(Vector3.ONE * (r * 1.25 + .2)), Vector3(px, .05, pz)))
			dm.set_instance_custom_data(dn, Color(dx, dz, 1, 0)); dm.set_instance_color(dn, Color(.35, 1, .45, .95) if own else Color(1, .3, .25, .95)); dn += 1
			var hgt: float = UNIT_H.get(u.k, 1.05)
			dm.set_instance_transform(dn, Transform3D(Basis(Vector3(.34, 0, 0), Vector3(0, hgt, 0), Vector3(0, 0, .34)), Vector3(px, 0, pz)))
			dm.set_instance_custom_data(dn, Color(dx, dz, 2, float(u.hp) / u.mhp)); dm.set_instance_color(dn, Color.WHITE); dn += 1
	for g in ug.values(): g.mm.visible_instance_count = g.n
	# buildings
	var bn := {}
	for b in sim.blds:
		if not clip.has_point(Vector2(b.cx, b.cy)): _names.append(""); continue
		var nm := bld_model(b); bn[nm] = bn.get(nm, 0) + 1
		_names.append(nm)
	var scaf := 0
	for b in sim.blds:
		if not b.done: scaf += 1
	for nm in bn: _grow(_group(bg, nm, mats.bld), bn[nm])
	var sg := _group(bg, "scaffold", mats.bld); _grow(sg, scaf)
	_grow(decals, dn + sim.blds.size() * 3 + 4)
	var i := 0
	for b in sim.blds:
		i += 1
		if _names[i - 1] == "": continue
		var g: Group = bg[_names[i - 1]]
		var p := Vector3(b.cx + b.s * .5, 0, b.cy + b.s * .5)
		var cut := 99.0
		if not b.done:
			var f := clampf(float(b.prog) / (D.BLDS[b.t].time * 100), 0, 1)
			cut = 0.1 + f * g.h
			sg.mm.set_instance_transform(sg.n, Transform3D(Basis.from_scale(Vector3(b.s, minf(g.h * 1.15 + .3, 3.5), b.s)), p))
			sg.mm.set_instance_custom_data(sg.n, Color(99, 0, 0, b.o)); sg.mm.set_instance_color(sg.n, Color.WHITE); sg.n += 1
		var f2 := float(b.hp) / b.mhp
		g.mm.set_instance_transform(g.n, Transform3D(Basis.IDENTITY, p))
		g.mm.set_instance_custom_data(g.n, Color(cut, clampf((0.6 - f2) / 0.6, 0, 1) if b.done else 0.0, 0, b.o)); g.mm.set_instance_color(g.n, Color.WHITE); g.n += 1
		if b.t != D.FARM:
			dm.set_instance_transform(dn, Transform3D(Basis.from_scale(Vector3.ONE * b.s * .64), p + Vector3(.3, .03, -.22)))
			dm.set_instance_custom_data(dn, Color(0, 0, 3, 0)); dm.set_instance_color(dn, Color.WHITE); dn += 1
		var sel := selected.has(b.id)
		if sel or b.id == hover_enemy:
			dm.set_instance_transform(dn, Transform3D(Basis.from_scale(Vector3.ONE * b.s * .56), p + Vector3(0, .06, 0)))
			dm.set_instance_custom_data(dn, Color(0, 0, 4, 0)); dm.set_instance_color(dn, Color(.4, 1, .5, 1) if b.o == me else Color(1, .35, .3, 1)); dn += 1
		if sel or b.id == hover_enemy or (b.done and f2 < 0.999 and b.t != D.FARM):
			dm.set_instance_transform(dn, Transform3D(Basis(Vector3(b.s * .3, 0, 0), Vector3(0, g.h + .5, 0), Vector3(0, 0, b.s * .3)), p))
			dm.set_instance_custom_data(dn, Color(0, 0, 2, f2)); dm.set_instance_color(dn, Color.WHITE); dn += 1
	_names.clear()
	for g in bg.values(): g.mm.visible_instance_count = g.n
	if rally.x >= 0:
		dm.set_instance_transform(dn, Transform3D(Basis.from_scale(Vector3.ONE * .55), Vector3(rally.x, .06, rally.z)))
		dm.set_instance_custom_data(dn, Color(0, 0, 1, 0)); dm.set_instance_color(dn, Color(1, .9, .3, 1)); dn += 1
	dm.visible_instance_count = dn
	_sync_fog()

func _process(delta: float) -> void:
	clock += delta
	if cycle: cycle.update(fmod(clock, 6400.0))
	var c := fmod(clock, 1024.0)
	mats.fx.set_shader_parameter("now_s", floorf(c)); mats.fx.set_shader_parameter("now_f", c - floorf(c))
	mats.unit.set_shader_parameter("frac", frac); mats.decal.set_shader_parameter("frac", frac)
	fog_t -= delta
	if fog_t <= 0.0 and not reveal and DisplayServer.get_name() != "headless":
		fog_t = 0.45
		fog_img = fog_vp[0].get_texture().get_image()
		if seen_img == null or Engine.get_frames_drawn() % 3 == 0: seen_img = fog_vp[1].get_texture().get_image()

# ---------------------------------------------------------------- effects
func _fx(kind: int, a: Vector3, d: Vector3, life: float, arc: float, size: float, pal: int) -> void:
	var c := fmod(clock, 1024.0)
	fx.set_instance_transform(fx_i, Transform3D(Basis.from_scale(Vector3.ONE * size), a))
	fx.set_instance_custom_data(fx_i, Color(d.x, d.z, floorf(c), c - floorf(c)))
	fx.set_instance_color(fx_i, Color(kind / 8.0, life / 8.0, arc / 8.0, pal / 16.0))
	fx_i = (fx_i + 1) % FXN

func shot(a: Vector3, b: Vector3, life: float, arc: float, size: float, pal: int) -> void: _fx(0, a, b - a, life, arc, size, pal)
func puff(p: Vector3, size: float, life: float, pal: int, rise := 0.6, drift := Vector3.ZERO) -> void: _fx(1, p, drift, life, rise, size, pal)
func ping(p: Vector3, size: float, life: float, pal: int) -> void: _fx(2, p, Vector3.ZERO, life, 0, size, pal)

func _pos(id: int) -> Vector3:
	var u: Sim.Unit = sim.ud.get(id)
	if u: return Vector3(u.x / FP, .45, u.y / FP)
	var b: Sim.Bld = sim.bd.get(id)
	if b: return Vector3(b.mx() / FP, .6, b.my() / FP)
	return Vector3(-1, 0, -1)

func on_event(e: Array) -> void:
	match e[0]:
		"shot":
			var a := _pos(e[1]); var b := _pos(e[2])
			if a.x < 0 or b.x < 0: return
			var u: Sim.Unit = sim.ud.get(e[1]); var d := a.distance_to(b)
			var tier := sim.tier_of(u.o, u.k)
			if u.k == D.SIEGE:
				shot(a + Vector3(0, .3, 0), b, 0.4 + d / 11.0, d * .28 if tier < 5 else d * .4, .16 if tier < 5 else .1, 2 if tier < 5 else 5)
				if tier >= 3: puff(a + Vector3(u.fx, 0, u.fy) / FP * .6, .5, .8, 3)
			elif tier >= 3 or u.k == D.CAV:
				shot(a, b, 0.09, 0, .035, 1); puff(a + Vector3(u.fx, 0, u.fy) / FP * .35, .16, .45, 3, .3)
			else: shot(a, b, d / 13.0 + .05, d * .1, .045, 0)
		"bshot":
			var a := _pos(e[1]); var b := _pos(e[2])
			if a.x < 0 or b.x < 0: return
			var bb: Sim.Bld = sim.bd[e[1]]
			a.y = 1.6
			if sim.nats[bb.o].age >= 3: shot(a, b, 0.1, 0, .04, 1)
			else: shot(a, b, a.distance_to(b) / 13.0, 1.0, .05, 0)
		"melee":
			var b := _pos(e[2])
			if b.x >= 0: puff(b + Vector3(0, .1, 0), .12, .25, 6, .2)
		"boom":
			var p := Vector3(e[1] / FP, .2, e[2] / FP)
			puff(p, .55, .5, 5, .5); puff(p, .8, 1.3, 9, 1.2); puff(p + Vector3(.2, 0, .1), .5, 1.0, 4, .5)
		"die":
			puff(Vector3(e[4] / FP, .2, e[5] / FP), .35, .8, 4, .4)
		"fall":
			var p := Vector3(e[4] / FP, .3, e[5] / FP); var s: float = e[6]
			for i in 5: puff(p + Vector3(sin(i * 1.3) * s * .3, 0, cos(i * 1.3) * s * .3), s * .45, 1.6 + i * .15, 4 if i % 2 else 9, 1.2)
			puff(p, s * .4, .5, 5, .6)
			var cx := int(e[4] / FP); var cy := int(e[5] / FP)
			_decor(cx / CHUNK * CHUNK, cy / CHUNK * CHUNK)
		"placed":
			var b: Sim.Bld = sim.bd.get(e[1])
			if b:
				for q in [[b.cx, b.cy], [b.cx + b.s, b.cy + b.s]]: _decor(q[0] / CHUNK * CHUNK, q[1] / CHUNK * CHUNK)
		"terr": update_borders()
		"built":
			var b: Sim.Bld = sim.bd.get(e[1])
			if b and (b.o == me or sees(b.mx() / FP, b.my() / FP)): puff(Vector3(b.mx() / FP, .4, b.my() / FP), b.s * .4, .9, 4, .3)
		"captured":
			var b: Sim.Bld = sim.bd.get(e[1])
			if b:
				for i in 3: ping(Vector3(b.mx() / FP, 0, b.my() / FP), 2.5 + i, 1.2 + i * .4, 10)

## Smoke from badly damaged buildings; call a few times a second
func smoke() -> void:
	smoke_n += 1
	for b in sim.blds:
		if b.done and b.hp * 2 < b.mhp and b.t != D.FARM and (b.id + smoke_n) % 3 == 0:
			var p := Vector3(b.cx + b.s * (.3 + .4 * randf()), 1.0, b.cy + b.s * (.3 + .4 * randf()))
			puff(p, .3 + b.s * .08, 1.8, 9, 1.6, Vector3(.5, 0, -.2))
			if b.hp * 4 < b.mhp: # cycling flames burn in place for longer, so their colors have time to climb
				if cycle: puff(p - Vector3(0, .2, 0), .62, 1.8, 5, .1)
				else: puff(p - Vector3(0, .3, 0), .25, .5, 5, .5)

# ---------------------------------------------------------------- placement preview
func show_ghost(t: int, cx: int, cy: int, ok: bool) -> void:
	var e: int = ERA[sim.nats[me].age]
	var B: Dictionary = D.BLDS[t]
	var nm := "b_%s_0" % B.key if D.is_wonder(t) else ("b_city_%d_0" % e if t == D.CITY else ("b_oil_2" if t == D.OILWELL else "b_%s_%d" % [B.key, e]))
	if nm != ghost_key:
		ghost_key = nm
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true
		mm.mesh = load("res://assets/models/%s.res" % nm); mm.instance_count = 1; ghost.multimesh = mm
	ghost.visible = true
	ghost.multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(cx + B.s * .5, .02, cy + B.s * .5)))
	ghost.multimesh.set_instance_custom_data(0, Color(99, 0, 1 if ok else 2, me)); ghost.multimesh.set_instance_color(0, Color.WHITE)

func hide_ghost() -> void: ghost.visible = false
