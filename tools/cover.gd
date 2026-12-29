extends Node
## Store cover (630x500) staged with the game's own models and shaders:
##   Godot --path . res://tools/cover.tscn -- "title=Marchlands" out=docs/store/cover.png
var OUT := Vector2i(630, 500) # size=1280x480 makes the wide README banner
const SS := 3 # drawn this many times larger, then scaled down
const BLUE := 0
const RED := 1
var root: Node3D
var mats := {}
var sets := {} # model name -> [[transform, custom data]]
var shadows := []

func _ready() -> void:
	var a := {title = "Marchlands", out = "docs/store/cover.png"}
	for q in OS.get_cmdline_user_args():
		var kv := q.split("=", true, 1)
		if kv.size() == 2: a[kv[0]] = kv[1]
	if a.has("size"): OUT = Vector2i(int(a.size.get_slice("x", 0)), int(a.size.get_slice("x", 1)))
	var vp := SubViewport.new(); vp.size = OUT * SS; vp.msaa_3d = Viewport.MSAA_4X; vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	root = Node3D.new(); vp.add_child(root)
	_world(); _stage(); _flush()
	_title(vp, a.title)
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image(); img.convert(Image.FORMAT_RGB8)
	img.resize(OUT.x, OUT.y, Image.INTERPOLATE_LANCZOS)
	print("saved ", a.out, " ", error_string(img.save_png("res://" + a.out)))
	get_tree().quit()

func _world() -> void:
	var sky := ShaderMaterial.new(); sky.shader = Shader.new()
	sky.shader.code = "shader_type sky; void sky() { float h = clamp(EYEDIR.y * 2.6, 0.0, 1.0); COLOR = mix(vec3(1.0, 0.62, 0.27), mix(vec3(0.42, 0.42, 0.62), vec3(0.05, 0.13, 0.32), smoothstep(0.35, 1.0, h)), smoothstep(0.0, 0.5, h)); }"
	var env := Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = Sky.new(); env.sky.sky_material = sky
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_light_color = Color("f0a765"); env.fog_depth_begin = 14.0; env.fog_depth_end = 75.0; env.fog_density = 0.85; env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 38
	cam.position = Vector3(0, 2.5, 10.5); cam.look_at(Vector3(0, 2.55, 0)); cam.current = true
	var tc := []
	for c in Defs.COLORS: var l: Color = c.srgb_to_linear(); tc.append(Vector3(l.r, l.g, l.b))
	for n in ["unit", "bld"]:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % n); mats[n] = m
		m.set_shader_parameter("team_cols", tc); m.set_shader_parameter("fog_on", 0.0)
		m.set_shader_parameter("sun_col", Vector3(1.15, 0.92, 0.66))
	# rolling ground
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1)
	for z in range(-60, 14):
		for x in range(-50, 50):
			for o in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var p := Vector3(x + o[0], 0, z + o[1]); p.y = _h(p.x, p.z)
				st.set_color(Color("a9d468").lerp(Color("86b84f"), fposmod(sin(p.x * 12.9 + p.z * 78.2) * 43758.5, 1.0))); st.add_vertex(p)
	st.generate_normals()
	var gm := StandardMaterial3D.new(); gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; gm.vertex_color_use_as_albedo = true; gm.vertex_color_is_srgb = true
	var g := MeshInstance3D.new(); g.mesh = st.commit(); g.material_override = gm; root.add_child(g)

func _h(x: float, z: float) -> float:
	var far := smoothstep(-9.0, -30.0, z)
	return far * (1.6 + sin(x * .21 + 1.0) * 1.1 + sin(x * .09 + z * .13) * 1.2) + sin(x * .7) * sin(z * .6) * .05

func _put(name: String, x: float, z: float, yaw: float, s := 1.0, team := BLUE, anim := 1.0, ph := 0.0) -> void:
	var unit := name.begins_with("u_")
	if not sets.has(name): sets[name] = []
	sets[name].append([Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * s), Vector3(x, _h(x, z), z)), Color(0, 0, anim + ph, team) if unit else Color(99, 0, 0, team)])
	if unit: shadows.append([Vector3(x, _h(x, z) + .03, z), s * (1.1 if name.contains("cav") or name.contains("gen") or name.contains("siege") else .6)])

func _stage() -> void:
	_put("b_city_1_2", 0, -9, 0, 1.5)
	# blue, an old army: knights and pikes
	_put("u_cav_2", -1.95, 2.9, 48, 1.15, BLUE, 1, .1)
	_put("u_general_0", -3.7, .9, 55, 1.1, BLUE, 1, .5)
	for i in 14: _put("u_inf_2", -1.7 - (i % 5) * .95 - (i / 5) * .3, -.9 - (i / 5) * 1.3, 70, 1.0, BLUE, 1, fmod(i * .37, .95))
	# red, a modern one: tanks and riflemen
	_put("u_cav_5", 2.1, 2.7, -42, 1.0, RED, 0)
	_put("u_cav_5", 4.7, -.6, -50, 1.0, RED, 0)
	for i in 14: _put("u_inf_4", 1.7 + (i % 5) * .95 + (i / 5) * .3, -.9 - (i / 5) * 1.3, -70, 1.0, RED, 1, fmod(i * .37, .95))
	var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 90:
		var x := r.randf_range(-26, 26); var z := r.randf_range(-34, -8)
		if absf(x) < 5.5 and z > -16: continue
		_put(["s_oak0", "s_oak1", "s_pine0", "s_pine1"][i % 4], x, z, r.randf() * 360, r.randf_range(1.2, 1.8))
	for i in 60: _put(["s_grass", "s_flower", "s_grass"][i % 3], r.randf_range(-6, 6), r.randf_range(-2, 7), r.randf() * 360, 1.1)

func _flush() -> void:
	for n in sets:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true
		mm.mesh = load("res://assets/models/%s.res" % n); mm.instance_count = sets[n].size()
		for i in sets[n].size(): mm.set_instance_transform(i, sets[n][i][0]); mm.set_instance_custom_data(i, sets[n][i][1]); mm.set_instance_color(i, Color.WHITE)
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mats.unit if n.begins_with("u_") else mats.bld; root.add_child(mi)
	var gr := Gradient.new(); gr.set_color(0, Color(.05, .08, .1, .6)); gr.set_color(1, Color(.05, .08, .1, 0))
	var gt := GradientTexture2D.new(); gt.gradient = gr; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(.5, .5); gt.fill_to = Vector2(1, .5)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = gt
	for s in shadows:
		var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(2.4, 2.0) * s[1]; q.mesh = pm; q.material_override = m; q.position = s[0]; root.add_child(q)

func _title(vp: SubViewport, text: String) -> void:
	var f := FontVariation.new(); f.base_font = load("res://assets/fonts/Rubik-Variable.ttf"); f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
	var size := 200 * SS
	while f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > minf(OUT.x, OUT.y * 1.26) * SS * .9: size -= SS
	var l := Label.new(); l.text = text; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.size = Vector2(OUT.x * SS, 0); l.position.y = 22 * SS
	l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("fff3d6")); l.add_theme_color_override("font_outline_color", Color("14202b")); l.add_theme_constant_override("outline_size", 14 * SS)
	l.add_theme_color_override("font_shadow_color", Color("14202b")); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 5 * SS); l.add_theme_constant_override("shadow_outline_size", 14 * SS)
	vp.add_child(l)
