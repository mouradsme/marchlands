extends Node
## One end of a multiplayer check: -- role=host|join peers=1 ticks=600 name=A   (host starts once "peers" have joined)
var a := {"role": "host", "peers": "1", "ticks": "600", "name": "A", "drop": "0", "cpu": "1", "bad": "0"}
var g: Game
var hist := {}
var t0 := 0
func _ready() -> void:
	for q in OS.get_cmdline_user_args():
		var kv := q.split("=", true, 1); a[kv[0]] = kv[1]
	t0 = Time.get_ticks_msec()
	Net.status.connect(func(m, _b): print(a.name, " status: ", m))
	Net.ended.connect(func(m): print(a.name, " ended: ", m); if g == null: get_tree().quit())
	Net.start_match.connect(func(c):
		App.match_cfg = c; g = load("res://scenes/game.tscn").instantiate(); add_child(g); g.ticked.connect(_tick); print(a.name, " starts as ", c.me, " of ", c.players.size()))
	Net.lobby_changed.connect(func():
		print(a.name, " lobby ", Net.players.map(func(p): return p.name))
		if Net.is_host and Net.players.size() == int(a.peers) + 1 and not Net.in_match:
			for i in int(a.cpu): Net.players.append({name = "CPU", nation = 5 + i, team = 0, color = 5 + i, cpu = true, diff = 2, peer = 0})
			var ps := []
			for p in Net.players: ps.append({name = p.name, nation = p.nation, team = p.team, color = p.color, cpu = p.cpu, diff = p.diff})
			Net.start({seed = 11, size = 96, map = 0, mode = 2, pace = 220, players = ps, me = 0}))
	if a.role == "host": print("host: '", Net.host(a.name, 1), "' ", Net.join_text())
	else:
		await get_tree().create_timer(1.5).timeout
		if a.role == "find":
			Net.search(true); await get_tree().create_timer(2.5).timeout; print(a.name, " found ", Net.found); Net.search(false)
		print(a.name, " join '", Net.join(Net.encode("127.0.0.1"), a.name, 2 + int(a.name.unicode_at(0)) % 3), "'")
func _process(_d: float) -> void:
	if Time.get_ticks_msec() - t0 > 55000: print(a.name, " TIMEOUT tick ", g.sim.tick if g else -1); get_tree().quit()
func _tick() -> void:
	var t := g.sim.tick
	hist[t] = g.sim.digest()
	if t % 100 == 0: print("%s tick %d hash %d units %d" % [a.name, t, hist[t], g.sim.units.size()])
	if t % 25 == 5:
		var ids := []
		for u in g.sim.units:
			if u.o == g.me: ids.append(u.id)
		if not ids.is_empty(): g.cmd([Sim.C_MOVE, ids.slice(0, 3), randi_range(4, 90) * 1024, randi_range(4, 90) * 1024, 0])
		for b in g.sim.blds:
			if b.o == g.me and b.t == Defs.CITY: g.cmd([Sim.C_TRAIN, b.id, 0, 1])
		if a.bad == "1": for c in [[0, 99, 1], [0, 0], [0, 3, 1, 77, 2], [0, 0, "x", 1, 2, 3], [1, 13], "zz"]: if c is Array: Net.send_cmd(c)
	if a.role != "host" and int(a.drop) and t >= int(a.drop): print(a.name, " dropping"); Net.leave(); get_tree().quit()
	if a.has("skew") and t == int(a.skew): g.sim.nats[0].res[0] += 5; print(a.name, " skewed state on purpose")
	if t >= int(a.ticks): print(a.name, " done"); await get_tree().create_timer(1.5).timeout; get_tree().quit()
