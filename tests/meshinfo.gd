extends SceneTree
func _init() -> void:
	for nm in ["b_fort_1", "b_fort_0"]:
		var m: ArrayMesh = load("res://assets/models/%s.res" % nm)
		var a := m.surface_get_arrays(0)
		var h := {}
		for i in a[Mesh.ARRAY_VERTEX].size():
			var n: Vector3 = a[Mesh.ARRAY_NORMAL][i]; var v: Vector3 = a[Mesh.ARRAY_VERTEX][i]
			if n.z > .9 and absf(v.z - .55) < .05 and absf(v.x) < .9: print(nm, v, a[Mesh.ARRAY_COLOR][i])
	quit()
