extends Node3D
## Renders models to build/g_*.png for checking: -- set=units|blds|wonders|misc
func _ready() -> void:
	var set_ := "units"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("set="): set_ = a.substr(4)
	get_window().size = Vector2i(1800, 1000)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("7fa653")
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var cam := Camera3D.new(); add_child(cam)
	var names := []
	for f in DirAccess.get_files_at("res://assets/models"):
		if not f.ends_with(".res"): continue
		var n := f.get_basename()
		var ok := false
		match set_:
			"units": ok = n.begins_with("u_")
			"blds": ok = n.begins_with("b_") and not n.begins_with("b_w") and not n.begins_with("b_city") and not n.begins_with("b_fort")
			"big": ok = n.begins_with("b_w") and n.length() == 6 or n.begins_with("b_city") or n.begins_with("b_fort")
			"misc": ok = n.begins_with("g_") or n.begins_with("s_") or n == "scaffold"
		if n.begins_with("b_workshop") and set_ == "blds": ok = true
		if ok: names.append(n)
	names.sort()
	var unit := set_ == "units"
	var cols := 9 if unit else (10 if set_ == "blds" else (6 if set_ == "big" else 8))
	var gap := 1.9 if unit else (3.6 if set_ == "blds" else (5.6 if set_ == "big" else 2.4))
	var gz := gap * (1.25 if unit else 1.1)
	var rows := ceili(names.size() / float(cols))
	for i in names.size():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true
		mm.mesh = load("res://assets/models/%s.res" % names[i]); mm.instance_count = 1
		var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/unit.gdshader" if unit else "res://shaders/bld.gdshader")
		var tc := []
		for c in Defs.COLORS: tc.append(Vector3(c.srgb_to_linear().r, c.srgb_to_linear().g, c.srgb_to_linear().b))
		mat.set_shader_parameter("team_cols", tc); mat.set_shader_parameter("fog_on", 0.0)
		var x := (i % cols - (cols - 1) / 2.0) * gap; var z := (i / cols - (rows - 1) / 2.0) * gz
		mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, 0.5 if unit else 0.0), Vector3(x, 0, z)))
		mm.set_instance_color(0, Color.WHITE)
		mm.set_instance_custom_data(0, Color(0, 0, 1.0 + fmod(i * .37, 1.0) if unit else 0.0, i % 8) if unit else Color(99, 0, 0, i % 8))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; add_child(mi)
		var l := Label3D.new(); l.text = names[i].substr(2); l.font_size = 40; l.pixel_size = .004 * gap / 1.9; l.position = Vector3(x, .02, z + gz * .42); l.rotation.x = -PI / 2; l.modulate = Color.BLACK; l.outline_size = 0; add_child(l)
	cam.fov = 30
	var span := maxf(cols * gap / 1.78, rows * gz * 1.1)
	var d := span / (2.0 * tan(deg_to_rad(15))) * 0.98
	cam.position = Vector3(0, d * sin(deg_to_rad(52)), d * cos(deg_to_rad(52))); cam.look_at(Vector3(0, .3, 0))
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png("res://build/g_%s.png" % set_)
	get_tree().quit()
