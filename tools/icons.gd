extends Node3D
## Renders an icon for every model into assets/ui/icons, plus small models made just for icons.
const S := 112

static func C(h: String) -> Color: return Kit.col(h)

func extra(name: String) -> Kit:
	var k := Kit.new()
	match name:
		"food":
			for i in 5: k.box(Vector3(-.3 + i * .15, 0, 0), Vector3(.04, .8, .04), C("c9a03c"), 1, 0, Vector3(0, 0, (i - 2) * -.12)); k.lathe(Vector3(-.3 + i * .15 + (i - 2) * .1, .72, 0), [[.02, 0.0], [.085, .12], [.07, .3], [0.0, .42]], C("f2c84b"), 6, false, Vector3(0, 0, (i - 2) * -.12))
			k.lathe(Vector3(0, .3, 0), [[.2, 0.0], [.2, .1]], C("b5713a"), 8)
		"timber": BldModels.logs(k, Vector3.ZERO, .9, .5)
		"metal":
			for q in [[-.24, 0, 0], [.24, 0, 0], [0, .2, 0]]: k.box(Vector3(q[0], q[1], q[2]), Vector3(.42, .2, .7), C("9fb2c2"), .78, .0)
		"wealth":
			for q in [[-.25, 5, .05], [.2, 7, -.05], [0, 3, .3]]:
				for i in q[1]: k.lathe(Vector3(q[0], i * .075, q[2]), [[.2, 0.0], [.2, .055]], C("f2c230") if i % 2 else C("ddab1e"), 12)
		"know":
			k.box(Vector3(0, 0, 0), Vector3(1.0, .1, .7), C("3565a8")); 
			for s in [-1.0, 1.0]: k.box(Vector3(.24 * s, .1, 0), Vector3(.46, .1, .64), C("fbf4dd"), 1, 0, Vector3(0, 0, .12 * s))
			k.box(Vector3(.33, .22, .1), Vector3(.05, .05, .5), C("d23b2e"), 1, 0, Vector3(0, 0, -.12))
		"oil":
			k.lathe(Vector3.ZERO, [[.3, 0.0], [.33, .1], [.33, .7], [.3, .8]], [C("2b2f33"), C("c0392b"), C("2b2f33")], 12); k.lathe(Vector3(0, .8, 0), [[.3, 0.0], [.3, .02]], C("3a3f44"), 12); k.lathe(Vector3(.38, .0, .25), [[.12, 0.0], [.14, .1], [0.0, .36]], C("17151a"), 8)
		"mil":
			k.lathe(Vector3(0, .5, 0), [[.5, 0.0], [.48, .06], [.1, .12]], [C("d9b45a"), C("c0392b"), C("d9b45a")], 14, true, Vector3(PI / 2, 0, 0))
			for s in [-1.0, 1.0]: k.box(Vector3(0, -.05, .14), Vector3(.09, 1.15, .03), C("dfe6ea"), .7, 0, Vector3(0, 0, .7 * s)); k.box(Vector3(-.3 * s, .22, .14), Vector3(.3, .07, .05), C("d9b45a"), 1, 0, Vector3(0, 0, .7 * s))
		"civ":
			k.box(Vector3.ZERO, Vector3(1.1, .1, .5), C("efe3c9"))
			for i in 3: BldModels.column(k, Vector3(-.4 + i * .4, .1, 0), .65, .08)
			k.box(Vector3(0, .75, 0), Vector3(1.1, .1, .45), C("f3ead6")); k.lathe(Vector3(0, .85, 0), [[.62, 0.0], [0.0, .3]], C("d9824e"), 4, false, Vector3.ZERO, Vector2(1, .4), true, PI / 4)
		"com":
			k.box(Vector3.ZERO, Vector3(.9, .45, .6), C("a9763f"), 1, .03); k.box(Vector3(0, .45, -.25), Vector3(.9, .1, .6), C("8a5a34"), 1, 0, Vector3(-.9, 0, 0))
			for i in 9: k.lathe(Vector3(-.3 + (i % 3) * .3, .42 + (i % 2) * .04, -.15 + (i / 3) * .15), [[.11, 0.0], [.11, .04]], C("f2c230"), 9, true, Vector3(.3 * (i % 3 - 1), 0, .2))
		"sci":
			k.lathe(Vector3.ZERO, [[.38, 0.0], [.4, .08], [.1, .55], [.1, .85], [.14, .88]], [C("5fd08a"), C("5fd08a"), C("cfe8ee"), C("cfe8ee")], 12); k.ball(Vector3(.1, .95, 0), Vector3(.06, .06, .06), C("5fd08a"), 6, 4); k.ball(Vector3(-.08, 1.1, 0), Vector3(.04, .04, .04), C("5fd08a"), 6, 4)
		"age":
			k.lathe(Vector3(0, .5, 0), [[.5, 0.0], [.5, .06]], C("f2c230"), 16, true, Vector3(PI / 2, 0, 0))
			k.box(Vector3(0, .25, .07), Vector3(.16, .35, .04), C("ffffff")); k.lathe(Vector3(0, .58, .07), [[.3, 0.0], [0.0, .3]], C("ffffff"), 3, false, Vector3.ZERO, Vector2(1, .15), true, PI)
		"tax":
			k.lathe(Vector3.ZERO, [[.2, 0.0], [.4, .15], [.38, .45], [.14, .7], [.2, .85]], [C("b5894f"), C("b5894f"), C("b5894f"), C("8a5a34")], 10); k.lathe(Vector3(0, .35, .36), [[.14, 0.0], [.14, .03]], C("f2c230"), 10, true, Vector3(PI / 2, 0, 0))
		"attr":
			k.lathe(Vector3.ZERO, [[.3, 0.0], [.38, .2], [.2, .6], [0.0, 1.0]], [C("e0552f"), C("f28a2a"), C("f2c230")], 7, false); k.lathe(Vector3(.15, 0, .2), [[.16, 0.0], [.2, .12], [0.0, .5]], C("f2c230"), 6, false)
		"pop":
			k.ball(Vector3(0, .72, 0), Vector3(.24, .26, .24), C("e0a77c"), 10, 6); k.lathe(Vector3(0, 0, 0), [[.42, 0.0], [.4, .3], [.16, .5]], C("5c83c4"), 10, true, Vector3.ZERO, Vector2(1, .7)); k.lathe(Vector3(0, .78, -.02), [[.26, 0.0], [.2, .14], [0.0, .22]], C("3a2a1e"), 9)
		"rally": k.flag(Vector3(-.2, 0, 0), 1.0, .6)
		"alarm":
			k.lathe(Vector3(0, .15, 0), [[.42, 0.0], [.36, .1], [.26, .45], [.12, .65], [0.0, .7]], C("e8c25a"), 12); k.ball(Vector3(0, .1, 0), Vector3(.09, .09, .09), C("8a6238"), 7, 4); k.box(Vector3(0, .84, 0), Vector3(.1, .12, .1), C("8a6238"))
	BldModels.strip(k)
	return k

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/ui/icons")
	var vp := SubViewport.new(); vp.size = Vector2i(S, S); vp.transparent_bg = true; vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; vp.add_child(cam)
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/bld.gdshader")
	var tc := []
	for i in 8: tc.append(Vector3(.80, .82, .86))
	mat.set_shader_parameter("team_cols", tc); mat.set_shader_parameter("fog_on", 0.0)
	var mi := MultiMeshInstance3D.new(); mi.material_override = mat; vp.add_child(mi)
	var jobs := []
	for f in DirAccess.get_files_at("res://assets/models"):
		if f.ends_with(".res") and not f.begins_with("s_") and f != "scaffold.res": jobs.append([f.get_basename(), null])
	for n in ["food", "timber", "metal", "wealth", "know", "oil", "mil", "civ", "com", "sci", "age", "tax", "attr", "pop", "rally", "alarm"]: jobs.append(["x_" + n, extra(n).mesh()])
	for j in jobs:
		var mesh: Mesh = j[1] if j[1] else load("res://assets/models/%s.res" % j[0])
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = mesh; mm.instance_count = 1
		var unit: bool = j[0].begins_with("u_")
		mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, 0.6 if unit else (0.5 if j[0].begins_with("x_") else 0.0)), Vector3.ZERO)); mm.set_instance_custom_data(0, Color(99, 0, 0, 0)); mm.set_instance_color(0, Color.WHITE)
		mi.multimesh = mm
		var bb := mesh.get_aabb(); var c := bb.get_center()
		var r := maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) * (0.64 if unit else 0.6)
		if unit: r = maxf(r, .62)
		var dir := Vector3(0, sin(deg_to_rad(38)), cos(deg_to_rad(38)))
		cam.size = r * 2.0; cam.position = c + dir * 20.0; cam.look_at(c)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image(); img.convert(Image.FORMAT_RGBA8)
		img.save_png("res://assets/ui/icons/%s.png" % j[0])
	print("icons ", jobs.size())
	get_tree().quit()
