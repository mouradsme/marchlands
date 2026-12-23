extends SceneTree
## CPU against CPU, as fast as possible: --  seed=1 n=4 mode=0 map=0 diff=1 max=20000
func _init() -> void:
	var a := {"seed": 1, "n": 2, "mode": 0, "map": 0, "diff": 1, "max": 18000, "verify": 0, "pace": 150}
	for q in OS.get_cmdline_user_args():
		var kv := q.split("="); a[kv[0]] = int(kv[1])
	var ps := []
	for i in a.n: ps.append({name = "P%d" % i, nation = (i + a.seed) % 8, team = i % 2, color = i, cpu = true, diff = a.diff})
	var s := Sim.new()
	s.setup({seed = a.seed, size = Defs.SIZES[a.n], map = a.map, mode = a.mode, pace = a.pace, players = ps})
	var t2: Sim = null
	var ai := []
	for i in a.n: ai.append(AI.new(s, i, a.seed))
	var worst := 0; var total := 0; var aiw := 0; var ait := 0
	var wall := Time.get_ticks_msec()
	while s.tick < a.max and not s.over and Time.get_ticks_msec() - wall < a.get("secs", 50) * 1000:
		var t0 := Time.get_ticks_usec()
		var c := []
		for p in ai: c.append_array(p.tick())
		var t1 := Time.get_ticks_usec()
		s.step(c)
		var d := Time.get_ticks_usec() - t1
		aiw = maxi(aiw, t1 - t0); ait += t1 - t0
		worst = maxi(worst, d); total += d
		if a.verify:
			if s.tick == 3000: t2 = Sim.restore(s.save())
			elif t2:
				t2.step(c)
				if s.tick % 100 == 0 and t2.digest() != s.digest(): print("DESYNC at ", s.tick); break
		for e in s.events:
			if e[0] in ["captured", "out", "over", "count", "dip", "notice"]: print(s.tick / 600, "m ", e)
		s.events.clear()
		if s.tick % 3000 == 0:
			print("--- %d min  units %d blds %d  tick avg %d us" % [s.tick / 600, s.units.size(), s.blds.size(), total / s.tick])
			for N in s.nats: print("  %s %s age%d lib%d pop%d/%d cit%d inf%d rng%d cav%d sg%d city%d terr%d%% res%s rate%s/%d kills%d" % [N.name, "" if N.alive else "DEAD", N.age, s.lib_levels(N.id), N.pop, N.popcap, N.uc[0], N.uc[2], N.uc[3], N.uc[4], N.uc[5], N.bc[0], N.terr * 100 / s.land, str(Array(N.res).map(func(v): return v / 1000)), str(Array(N.rate).map(func(v): return v / 100)), N.cap, N.kills])
	print("END tick %d (%d min) avg %d us worst %d us, ai avg %d worst %d, verify %s hash %d" % [s.tick, s.tick / 600, total / s.tick, worst, ait / s.tick, aiw, t2 != null and t2.digest() == s.digest(), s.digest()])
	quit()
