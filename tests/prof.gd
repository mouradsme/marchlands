extends SceneTree
## Where a tick spends its time
func _init() -> void:
	var ps := []
	for i in 8: ps.append({name = "P%d" % i, nation = i, team = i % 2, color = i, cpu = true, diff = 2})
	var s := Sim.new(); s.setup({seed = 2, size = Defs.SIZES[8], map = 2, mode = 0, pace = 150, players = ps})
	var ai := []
	for i in 8: ai.append(AI.new(s, i, 1))
	var T := {}; var W := {}
	var add := func(k: String, t: int) -> void:
		var d := Time.get_ticks_usec() - t; T[k] = T.get(k, 0) + d; W[k] = maxi(W.get(k, 0), d)
	var t00 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t00 < 20000:
		var c := []
		var t := Time.get_ticks_usec()
		for p in ai: c.append_array(p.tick())
		add.call("ai", t)
		t = Time.get_ticks_usec(); s.pathq.size(); var q := s.pathq.size(); s.begin(c); add.call("begin+paths", t)
		T["nq"] = T.get("nq", 0) + mini(q, 7)
		for i in 4: t = Time.get_ticks_usec(); s.slice(i); add.call("slice", t)
		t = Time.get_ticks_usec()
		for b in s.blds: s._bld(b)
		add.call("blds", t); t = Time.get_ticks_usec()
		if s._t_dead: s._sweep()
		add.call("sweep", t); t = Time.get_ticks_usec()
		if s.tick % 10 == 0: s._economy()
		add.call("eco", t); t = Time.get_ticks_usec()
		if s.terr_dirty: s._update_terr()
		add.call("terr", t)
		s.events.clear()
	for k in T: print("%s avg %d worst %d" % [k, T[k] / s.tick, W.get(k, 0)])
	print("ticks ", s.tick, " units ", s.units.size(), " blds ", s.blds.size()); quit()
