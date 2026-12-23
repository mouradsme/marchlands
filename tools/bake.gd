extends Node
## Builds every model into assets/models. Split over processes: -- part=0 of=4
func _ready() -> void:
	var part := 0; var of := 1; var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="): part = int(a.substr(5))
		if a.begins_with("of="): of = int(a.substr(3))
		if a.begins_with("only="): only = a.substr(5)
	var jobs := []
	for u in UnitModels.LIST:
		for t in UnitModels.LIST[u]:
			if u == "siege" and t == 0: continue
			jobs.append(["u_%s_%d" % [u, t], func(): return UnitModels.build(u, t)])
	for B in Defs.BLDS:
		if B.key.begins_with("w") and B.key.length() == 2: jobs.append(["b_%s_0" % B.key, func(): return BldModels.build(B.key, 0)]); continue
		for e in 3:
			if B.key == "oil" and e != 2: continue
			if B.key == "city":
				for l in 3: jobs.append(["b_city_%d_%d" % [e, l], func(): return BldModels.build("city", e, l)])
			else: jobs.append(["b_%s_%d" % [B.key, e], func(): return BldModels.build(B.key, e)])
	for G in Defs.GOODS: jobs.append(["g_" + G.key, func(): var k := Kit.new(); BldModels.good(k, G.key); BldModels.strip(k); return k])
	for s in ["oak0", "oak1", "pine0", "pine1", "snow0", "snow1", "palm0", "palm1", "rock0", "rock1", "rock2", "oilseep", "grass", "flower", "stone"]: jobs.append(["s_" + s, func(): var k := Kit.new(); BldModels.scenery(k, s); return k])
	jobs.append(["scaffold", func(): var k := Kit.new(); BldModels.scaffold(k); return k])
	var tot := 0
	for i in jobs.size():
		if i % of != part or (only != "" and not jobs[i][0].contains(only)): continue
		var k: Kit = jobs[i][1].call()
		var m := k.mesh(jobs[i][0] != "s_grass")
		ResourceSaver.save(m, "res://assets/models/%s.res" % jobs[i][0], ResourceSaver.FLAG_COMPRESS)
		tot += 1
		print(jobs[i][0], " tris ", k.v.size() / 3)
	print("baked ", tot); get_tree().quit()
