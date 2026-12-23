extends SceneTree
func _init() -> void:
	var l := []
	for f in DirAccess.get_files_at("res://assets/models"):
		var m: Mesh = load("res://assets/models/" + f.trim_suffix(".remap")); var a := m.surface_get_arrays(0)
		l.append([(a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3, a[Mesh.ARRAY_VERTEX].size(), f])
	l.sort(); l.reverse()
	for q in l: if q[2].begins_with("s_") or q[2].begins_with("u_") or q[2].begins_with("b_farm") or q[2].begins_with("b_camp"): print(q)
	quit()
