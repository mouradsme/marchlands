class_name AI
## CPU nation. Runs on the host only, reads the match and answers with ordinary commands.

const D := preload("res://scripts/defs.gd")
const FP := 1024

var sim: Sim
var o := 0
var rng := RandomNumberGenerator.new()
var taste := {}          # personality: research weights and army mix
var attack_on := 0       # building id being attacked
var attack_t := 0
var next_attack := 0
var defend_t := 0
var out := []

func _init(s: Sim, id: int, sd: int) -> void:
	sim = s; o = id
	rng.seed = sd * 31 + id * 977
	taste = {war = rng.randf_range(0.8, 1.25), cav = rng.randf_range(0.6, 1.5), rng = rng.randf_range(0.7, 1.4), boom = rng.randf_range(0.8, 1.2), trust = rng.randf_range(0.6, 1.3)}
	next_attack = [9000, 5400, 4200, 3300][s.nats[id].diff] + rng.randi_range(-600, 900)

## Called every tick; thinks now and then depending on difficulty.
func tick() -> Array:
	out = []
	var N := sim.nats[o]
	if not N.alive or sim.over: return out
	var every: int = [40, 20, 12, 10][N.diff]
	var t := sim.tick + o * 3
	if t % every == 0: _economy(N)
	if t % every == every / 2: _war(N)
	if sim.cfg.mode == 2 and t % 100 == 50: _talk(N)
	return out

func _send(a: Array) -> void: out.append([o] + a)
func _pay_ok(c: PackedInt32Array, keep := 0) -> bool:
	for i in 6:
		if sim.nats[o].res[i] < (c[i] + (keep if c[i] > 0 else 0)) * 1000: return false
	return true

func _economy(N: Sim.Nation) -> void:
	var mine := {}; var cits := []; var free_slots := 0; var pending := 0; var cities := []; var unfinished := []
	for b in sim.blds:
		if b.o != o: continue
		if not mine.has(b.t): mine[b.t] = []
		mine[b.t].append(b)
		if not b.done: pending += 1; unfinished.append(b)
		elif D.BLDS[b.t].slots > 0: free_slots += maxi(0, sim.slots_of(b) - b.workers.size())
		if b.t == D.CITY and b.done and b.assim == 0: cities.append(b)
	for u in sim.units:
		if u.o == o and u.k == D.CIT: cits.append(u)
	if cities.is_empty(): return
	# citizens
	var want := int(minf(N.popcap * [0.55, 0.5, 0.46, 0.42, 0.4, 0.38][N.age] * taste.boom, 14 + cities.size() * 12))
	if cits.size() < want and free_slots + 4 > 0:
		for c in cities:
			if c.queue.size() < 2 and (free_slots > 0 or cits.size() < 10): _send([Sim.C_TRAIN, c.id, D.CIT, 1])
	for b in unfinished:
		if b.workers.size() == 0:
			var w := _pick(cits, b.mx(), b.my(), 2)
			if w.size() > 0: _send([Sim.C_TARGET, w, b.id])
	_research(N, mine)
	if pending < (1 if N.diff == 0 else 2 + cities.size() / 3): _build_next(N, mine, cits, cities, free_slots)
	_balance(N, cits)
	# trade
	for m in mine.get(D.MARKET, []):
		if m.done and m.queue.is_empty() and sim.unit_locked(o, D.CARAVAN) == "" and (cities.size() > 1 or N.uc[D.CARAVAN] < 1): _send([Sim.C_TRAIN, m.id, D.CARAVAN, 1])
	if mine.has(D.MARKET):
		for r in [0, 1, 2]:
			if N.res[r] < 60000 and N.res[D.WEALTH] > 180000 and N.price[r] < 220: _send([Sim.C_TRADE, r, 1]); break
			if N.res[r] > 450000 and N.res[D.WEALTH] < 400000 and N.price[r] > 45: _send([Sim.C_TRADE, r, -1]); break
	# scout
	if (sim.tick / 10 + o) % 9 == 0:
		for u in sim.units:
			if u.o == o and u.k == D.SCOUT and u.ord == Sim.IDLE:
				_send([Sim.C_MOVE, [u.id], rng.randi_range(6, sim.w - 6) * FP, rng.randi_range(6, sim.w - 6) * FP, 0])

func _pick(cits: Array, x: int, y: int, n: int) -> Array:
	var a := cits.filter(func(u): return u.ord != Sim.BUILD and u.hp > 0)
	a.sort_custom(func(p, q): return _far(p, x, y) < _far(q, x, y))
	return a.slice(0, n).map(func(u): return u.id)

func _far(u: Sim.Unit, x: int, y: int) -> int:
	return absi(u.x - x) + absi(u.y - y) + (0 if u.ord == Sim.IDLE else 4 * FP) + (12 * FP if u.inb > 0 else 0)

var goal := PackedInt32Array()     # what the Library is saving for
func _research(N: Sim.Nation, mine: Dictionary) -> void:
	for b in mine.get(D.LIBRARY, []):
		if not b.done or b.queue.size() > 0: continue
		var pick := ""
		if sim.tech_locked(o, "age") == "": pick = "age"
		else:
			var best := 1e9
			for k in D.LIB:
				if sim.tech_locked(o, k) != "": continue
				var v: float = N.tech[k] + {"com": 0.1, "civ": 0.15, "mil": 0.2 / taste.war, "sci": 0.3}[k]
				if v < best: best = v; pick = k
		if pick != "":
			goal = sim.tech_cost(o, pick)
			if _pay_ok(goal): _send([Sim.C_TECH, b.id, D.TECHS.keys().find(pick)]); goal = PackedInt32Array()
	for id in ["food", "timber", "metal", "tax", "attr", "inf", "rng", "cav", "siege"]:
		if sim.tech_locked(o, id) != "": continue
		var line: int = {"inf": D.INF, "rng": D.RNG, "cav": D.CAV, "siege": D.SIEGE}.get(id, -1)
		if line >= 0 and N.uc[line] < 2: continue
		for b in mine.get(D.TECHS[id].at, []):
			if b.done and b.queue.size() < 2 and _pay_ok(sim.tech_cost(o, id), 60):
				_send([Sim.C_TECH, b.id, D.TECHS.keys().find(id)]); return

func _build_next(N: Sim.Nation, mine: Dictionary, cits: Array, cities: Array, free_slots: int) -> void:
	var cnt := func(t: int) -> int: return mine.get(t, []).size()
	var list := []
	var nc := cities.size()
	if not mine.has(D.LIBRARY): list.append(D.LIBRARY)
	if N.bc[D.CITY] < sim.city_limit(o): list.append(D.CITY)
	if free_slots < 3 or (N.raw[0] < N.raw[1] and N.raw[0] < N.cap * 90 and cnt.call(D.FARM) < nc * 5):
		# the poorest income first
		var opts := []
		if cnt.call(D.FARM) < nc * 5: opts.append([N.raw[0] * 5 / 8, D.FARM])
		opts.append([N.raw[1] + 200, D.CAMP]); opts.append([N.raw[2] + (900 if N.res[2] < 400000 else 6000), D.MINE])
		opts.sort_custom(func(a, b): return a[0] < b[0])
		for q in opts: list.append(q[1])
	if N.tech.mil >= 1 and cnt.call(D.BARRACKS) < 1 + nc / 2: list.append(D.BARRACKS)
	if cnt.call(D.MARKET) < 1: list.append(D.MARKET)
	if N.age >= 1:
		if cnt.call(D.UNIV) < nc and N.res[4] < 300000: list.append(D.UNIV)
		if cnt.call(D.STABLE) < 1: list.append(D.STABLE)
		if cnt.call(D.TEMPLE) < nc: list.append(D.TEMPLE)
		if cnt.call(D.GRANARY) < nc: list.append(D.GRANARY)
		if cnt.call(D.SAWMILL) < nc: list.append(D.SAWMILL)
		if cnt.call(D.WORKSHOP) < 1: list.append(D.WORKSHOP)
		if cnt.call(D.TOWER) < nc: list.append(D.TOWER)
	if N.age >= 2:
		if cnt.call(D.SMELTER) < nc: list.append(D.SMELTER)
		if cnt.call(D.FORT) < 1 + nc / 3: list.append(D.FORT)
	if N.age >= 4 and cnt.call(D.OILWELL) < 5: list.push_front(D.OILWELL)
	if N.diff > 0 and N.age >= 2:
		for i in 6:
			if not mine.has(D.W0 + i): list.append(D.W0 + i); break
	for t in list:
		if sim.bld_locked(o, t) != "": continue
		var c := sim.bld_cost(o, t)
		if not goal.is_empty() and t != D.CITY and t != D.LIBRARY and free_slots >= 3:
			for i in 6:
				if c[i] > 0: c[i] += goal[i] / 2
		if not _pay_ok(c):
			if t == D.CITY or t == D.LIBRARY: return # save up
			continue
		var p := _spot(t, cities)
		if p.x < 0: continue
		var x := p.x * FP; var y := p.y * FP
		_send([Sim.C_BUILD, _pick(cits, x, y, 4 if t == D.CITY or D.is_wonder(t) or t == D.FORT else 2), t, p.x, p.y])
		return

func _spot(t: int, cities: Array) -> Vector2i:
	if t == D.OILWELL:
		for q in sim.oils:
			if sim.can_place(o, t, q.x, q.y) == "": return q
		return Vector2i(-1, -1)
	var c: Sim.Bld = cities[rng.randi_range(0, cities.size() - 1)]
	var best := Vector2i(-1, -1); var bs := -1e9
	var s: int = D.BLDS[t].s
	var lo := 4; var hi := 13
	if t == D.CITY: lo = 15; hi = 24
	elif t == D.FARM: hi = 8
	for i in (160 if t == D.CITY else (70 if t == D.CAMP or t == D.MINE else 36)):
		var a := rng.randf() * TAU; var r := rng.randf_range(lo, hi)
		var p := Vector2i(c.cx + 2 + int(cos(a) * r) - s / 2, c.cy + 2 + int(sin(a) * r) - s / 2)
		if sim.can_place(o, t, p.x, p.y) != "": continue
		var v := -Vector2(p - Vector2i(c.cx, c.cy)).length()
		if t == D.CAMP: v = v * 0.7 + sim._trees(p.x, p.y, s, 2, 3)
		elif t == D.MINE: v = v * 0.7 + sim._trees(p.x, p.y, s, 3, 2)
		elif t == D.CITY:
			v = mini(20, sim._trees(p.x, p.y, s, 2, 8)) + mini(20, sim._trees(p.x, p.y, s, 3, 8)) - Vector2(p - Vector2i(sim.w / 2, sim.w / 2)).length() * 0.2
			for g in sim.goods:
				if absi(g[1] - p.x) < 11 and absi(g[2] - p.y) < 11: v += 9
		elif t == D.TOWER or t == D.FORT: v = -v
		if v > bs: bs = v; best = p
	return best

## Moves workers away from income that is over its limit
func _balance(N: Sim.Nation, cits: Array) -> void:
	for r in 3:
		if N.raw[r] > N.cap * 100 + 1000:
			var t: int = [D.FARM, D.CAMP, D.MINE][r]
			for u in cits:
				if u.ord == Sim.WORK and sim.bd.has(u.tgt) and sim.bd[u.tgt].t == t:
					for b in sim.blds:
						if b.o == o and b.done and b.t in [D.FARM, D.CAMP, D.MINE, D.UNIV] and b.t != t and b.workers.size() < sim.slots_of(b) and N.raw[{D.FARM: 0, D.CAMP: 1, D.MINE: 2, D.UNIV: 4}[b.t]] < N.cap * 100 - 1000:
							_send([Sim.C_TARGET, [u.id], b.id]); return
					return

# ---------------------------------------------------------------- war
static func power(s: Sim, u: Sim.Unit) -> int:
	return {D.INF: 10, D.RNG: 9, D.CAV: 17, D.SIEGE: 14, D.GENERAL: 14}.get(u.k, 0) * (10 + 4 * s.tier_of(u.o, u.k)) / 10

func _war(N: Sim.Nation) -> void:
	var army := []; var siege := []; var mine := 0; var wagon: Sim.Unit = null
	var foes := {}; var intr: Sim.Unit = null; var intr_p := 0
	for u in sim.units:
		if u.o == o:
			if u.k in [D.INF, D.RNG, D.CAV, D.GENERAL]: army.append(u); mine += power(sim, u)
			elif u.k == D.SIEGE: siege.append(u); mine += power(sim, u)
			elif u.k == D.SUPPLY: wagon = u
		elif sim.at_war(o, u.o):
			var p := power(sim, u)
			foes[u.o] = foes.get(u.o, 0) + p
			if p > 0 and sim.terr_at(u.x / FP, u.y / FP) == o: intr = u; intr_p += p
	# production: soldiers up to a share of the limit
	var target := N.popcap - 2
	if N.pop + N.qpop < target:
		var mix := {D.INF: 1.0, D.RNG: 0.9 * taste.rng, D.CAV: 0.7 * taste.cav, D.SIEGE: 0.32 if N.age >= 1 else 0.0, D.SUPPLY: 0.0, D.GENERAL: 0.0}
		if N.age >= 2:
			if N.uc[D.SUPPLY] == 0 and army.size() > 8: mix[D.SUPPLY] = 9.0
			if N.uc[D.GENERAL] == 0 and army.size() > 8: mix[D.GENERAL] = 9.0
		var saving := not goal.is_empty() and intr == null and army.size() > 4 + N.age * 4 + (3 if N.diff > 1 else 0)
		for b in sim.blds:
			if b.o != o or not b.done or b.queue.size() > (1 if N.diff > 1 else 0): continue
			var best := -1; var bv := 0.0
			for k in mix:
				if D.UNITS[k].at != b.t or mix[k] <= 0.0 or sim.unit_locked(o, k) != "": continue
				var v: float = mix[k] / (N.uc[k] + 1.0)
				var c := sim.unit_cost(o, k)
				if saving:
					for i in 6:
						if c[i] > 0: c[i] += goal[i]
				if v > bv and _pay_ok(c, 0 if intr else 20): bv = v; best = k
			if best >= 0: _send([Sim.C_TRAIN, b.id, best, 1])
	var ids := army.map(func(u): return u.id); var sids := siege.map(func(u): return u.id)
	if ids.is_empty(): return
	# defence first
	if intr and (attack_on == 0 or intr_p > 25) and sim.tick > defend_t:
		defend_t = sim.tick + 60
		var near := army.filter(func(u): return u.ord != Sim.ATTACK and (attack_on == 0 or absi(u.x - intr.x) + absi(u.y - intr.y) < 40 * FP))
		if near.size() > 0: _send([Sim.C_MOVE, near.map(func(u): return u.id), intr.x, intr.y, 1])
		if intr_p > mine and attack_on != 0: attack_on = 0
		return
	if attack_on != 0:
		var b: Sim.Bld = sim.bd.get(attack_on)
		if b == null or not sim.at_war(o, b.o) or mine < 30 or sim.tick > attack_t + 3600:
			attack_on = 0; next_attack = sim.tick + [2400, 1300, 800, 500][N.diff]
			_home(ids + sids + ([wagon.id] if wagon else []))
			return
		var idle := army.filter(func(u): return u.ord == Sim.IDLE and u.foe == 0)
		if b.broken:
			var inf := army.filter(func(u): return u.k == D.INF or u.k == D.GENERAL).map(func(u): return u.id)
			if inf.is_empty(): attack_on = 0
			else: _send([Sim.C_TARGET, inf, b.id])
		else:
			var far := idle.filter(func(u): return absi(u.x - b.mx()) + absi(u.y - b.my()) > 16 * FP)
			if far.size() > 0: _send([Sim.C_MOVE, far.map(func(u): return u.id), b.mx(), b.my() + 5 * FP, 1])
			var close := idle.filter(func(u): return absi(u.x - b.mx()) + absi(u.y - b.my()) <= 16 * FP)
			if close.size() > 0: _send([Sim.C_TARGET, close.map(func(u): return u.id), b.id])
			var s := siege.filter(func(u): return u.ord == Sim.IDLE).map(func(u): return u.id)
			if s.size() > 0: _send([Sim.C_TARGET, s, b.id])
		if wagon and army.size() > 0 and sim.tick % 40 < 20: _send([Sim.C_MOVE, [wagon.id], army[army.size() / 2].x, army[army.size() / 2].y, 0])
		return
	if sim.tick >= next_attack and army.size() >= 7 + N.age * 2:
		var tb: Sim.Bld = null; var bs := -1e9
		for b in sim.blds:
			if b.t != D.CITY or not b.done or not sim.at_war(o, b.o): continue
			var d := Sim.isqrt((b.mx() - army[0].x) * (b.mx() - army[0].x) + (b.my() - army[0].y) * (b.my() - army[0].y)) / FP
			var v: float = -d - foes.get(b.o, 0) * 0.35 + (8 if b.capital else 0) + rng.randf() * 10
			if v > bs: bs = v; tb = b
		if tb and mine * taste.war > foes.get(tb.o, 0) * [1.3, 1.0, 0.85, 0.8][N.diff] and (siege.size() > 0 or N.age == 0 or sim.tick > next_attack + 1800):
			attack_on = tb.id; attack_t = sim.tick
			_send([Sim.C_MOVE, ids + sids, tb.mx(), tb.my() + 7 * FP, 1])

func _home(ids: Array) -> void:
	for b in sim.blds:
		if b.o == o and b.t == D.CITY and b.done:
			_send([Sim.C_MOVE, ids, b.mx() + (sim.w / 2 * FP - b.mx()) / 5, b.my() + (sim.w / 2 * FP - b.my()) / 5, 0]); return

# ---------------------------------------------------------------- diplomacy
## How much this nation likes another: shared enemies and tribute help, strong neighbours worry it.
var gifts := {}
func opinion(b: int) -> float:
	var v: float = 10.0 * taste.trust + gifts.get(b, 0.0)
	var s := sim.score(o); var t := sim.score(b)
	if t > s * 1.4: v -= 6.0
	for i in sim.nats.size():
		if sim.nats[i].alive and i != o and i != b and sim.at_war(o, i) and sim.at_war(b, i): v += 9.0
	if sim.nats[b].kills > 30: v -= 3.0
	return v

func gift(from: int, amount: int) -> void: gifts[from] = minf(20.0, gifts.get(from, 0.0) + amount / 40.0)

func _talk(N: Sim.Nation) -> void:
	var n := sim.nats.size()
	var enemies := 0
	for b in n:
		if b != o and sim.nats[b].alive and sim.at_war(o, b): enemies += 1
	for b in n:
		if b == o or not sim.nats[b].alive: continue
		var v := opinion(b); var st := sim.dip[o * n + b]
		var of: Array = sim.offers.get(b * n + o, [])
		if of.size() > 0:
			var need := 9.0 if of[0] == Sim.PEACE else 13.0
			if of[0] == Sim.PEACE and _strength(b) > _strength(o): need -= 4.0
			if v >= need: _send([Sim.C_DIP, b, of[0]])
			continue
		if st == Sim.WAR and enemies > 1 and _strength(o) < _strength(b) * 0.7 and rng.randf() < 0.25: _send([Sim.C_DIP, b, Sim.PEACE])
		elif st == Sim.PEACE and v > 17.0 and rng.randf() < 0.1 and sim._ally_count(o) < sim.alliance_limit(): _send([Sim.C_DIP, b, Sim.ALLY])
	# someone has to be the rival
	if enemies == 0 and sim.tick > next_attack - 1200 and not sim.notices.keys().any(func(k): return k / n == o):
		var worst := -1; var bs := 1e9
		for b in n:
			if b == o or not sim.nats[b].alive or sim.allied(o, b): continue
			var v := opinion(b) + _strength(b) * 6.0 / maxf(1.0, _strength(o)) + rng.randf() * 4.0
			if v < bs: bs = v; worst = b
		if worst >= 0 and rng.randf() < 0.3: _send([Sim.C_DIP, worst, Sim.WAR])
		elif worst < 0: # only allies left
			for b in n:
				if b != o and sim.nats[b].alive and rng.randf() < 0.05: _send([Sim.C_DIP, b, Sim.PEACE]); break

func _strength(b: int) -> float:
	var p := 1.0
	for u in sim.units:
		if u.o == b: p += power(sim, u)
	return p
