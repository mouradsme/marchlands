class_name Sim
## One match. Integer maths only, no graphics, no network: the same config, seed and commands
## give the same state on every device. Advance with step(), or begin()/slice()/finish().

const FP := 1024
const D := preload("res://scripts/defs.gd")
enum {IDLE, MOVE, AMOVE, ATTACK, BUILD, WORK, ENTER, TRADE}
enum {A_IDLE, A_WALK, A_ATTACK, A_WORK}
enum {C_MOVE, C_TARGET, C_BUILD, C_TRAIN, C_TECH, C_CANCEL, C_RALLY, C_STOP, C_DELETE, C_DIP, C_TRIBUTE, C_TRADE, C_ALARM, C_RESIGN, C_EJECT, C_CPU}
const WAR := 0
const PEACE := 1
const ALLY := 2
const SLICES := 4
const PATHS_PER_TICK := 7

class Unit:
	var id := 0; var o := 0; var k := 0
	var x := 0; var y := 0; var px := 0; var py := 0
	var hp := 0; var mhp := 0; var cd := 0
	var ord := 0; var tgt := 0; var foe := 0
	var gx := 0; var gy := 0          # where the path leads
	var ax := 0; var ay := 0          # attack-move destination
	var hx := 0; var hy := 0          # post to return to when idle
	var path := PackedInt32Array(); var pi := 0; var wait := false
	var fx := 0; var fy := 1024; var anim := 0
	var inb := 0; var idle := 0; var stuck := 0; var aura := 0; var ta := 0; var tb := 0
	var strike := 0
	var vyaw := 0.0                  # view only
	const F := ["id", "o", "k", "x", "y", "px", "py", "hp", "mhp", "cd", "ord", "tgt", "foe", "gx", "gy", "ax", "ay", "hx", "hy", "path", "pi", "wait", "fx", "fy", "anim", "inb", "idle", "stuck", "aura", "ta", "tb", "strike"]

class Bld:
	var id := 0; var o := 0; var t := 0; var cx := 0; var cy := 0; var s := 1
	var hp := 0; var mhp := 0; var done := false; var prog := 0
	var city := 0; var lvl := 0; var name := 0; var capital := false
	var queue := []                   # [0 unit | 1 tech, what, left, total, cost]
	var rx := -1; var ry := -1; var rt := 0
	var workers := PackedInt32Array(); var gar := PackedInt32Array(); var spots := PackedInt32Array()
	var cd := 0; var hit := -9999; var broken := false; var assim := 0; var first := 0
	const F := ["id", "o", "t", "cx", "cy", "s", "hp", "mhp", "done", "prog", "city", "lvl", "name", "capital", "queue", "rx", "ry", "rt", "workers", "gar", "spots", "cd", "hit", "broken", "assim", "first"]
	func mx() -> int: return cx * 1024 + s * 512
	func my() -> int: return cy * 1024 + s * 512

class Nation:
	var id := 0; var name := ""; var nat := 0; var team := 0; var color := 0; var cpu := false; var diff := 1
	var alive := true; var res := PackedInt64Array([0, 0, 0, 0, 0, 0])
	var tech := {}; var busy := {}; var age := 0
	var pop := 0; var qpop := 0; var popcap := 30
	var rate := PackedInt32Array([0, 0, 0, 0, 0, 0]); var raw := PackedInt32Array([0, 0, 0, 0, 0, 0]); var cap := 80
	var uc := PackedInt32Array(); var bc := PackedInt32Array()
	var goods := 0; var terr := 0; var pts := 0; var cap_t := 0; var alarm := false
	var kills := 0; var lost := 0; var taken := 0; var price := PackedInt32Array([100, 100, 110, 100, 100, 130])
	var stat := []; var warn := -9999; var rank := 0; var hist := PackedInt32Array()
	const F := ["id", "name", "nat", "team", "color", "cpu", "diff", "alive", "res", "tech", "busy", "age", "pop", "qpop", "popcap", "rate", "raw", "cap", "uc", "bc", "goods", "terr", "pts", "cap_t", "alarm", "kills", "lost", "taken", "price", "stat", "warn", "rank", "hist"]

var cfg := {}
var w := 0
var tick := 0
var pace := 100
var cells: PackedByteArray         # terrain
var occ: PackedInt32Array          # building id per cell
var nob: PackedByteArray           # cells kept free of buildings
var goods := []
var oils := []
var starts := []
var units: Array[Unit] = []
var blds: Array[Bld] = []
var nats: Array[Nation] = []
var ud := {}
var bd := {}
var next_id := 1
var dip := PackedByteArray()
var offers := {}
var notices := {}
var war := PackedInt32Array()      # bit masks
var ally := PackedInt32Array()
var tw := 0
var terr := PackedByteArray()      # half resolution, 255 = nobody
var terr_dirty := true
var land := 1
var shots := []                    # delayed siege impacts [tick, owner, x, y, damage, splash]
var over := false
var winners := PackedInt32Array()
var win_how := ""
var land_t := 0; var land_team := -1
var won_t := 0; var won_team := -1
var pathq := PackedInt32Array()
var truce := {}                    # pair -> tick before which war cannot be declared again
var paused := false

# not part of the state
var events := []
var grid := AStarGrid2D.new()
var bw := 0
var buckets := []
var bmask := PackedInt32Array()
var wagons := []
var _t_dead := false

# ================================================================ setup
static func isqrt(n: int) -> int:
	var r := int(sqrt(float(n)))
	while r * r > n: r -= 1
	while (r + 1) * (r + 1) <= n: r += 1
	return r

func setup(c: Dictionary) -> void:
	cfg = c
	pace = c.get("pace", 100)
	var mg := MapGen.new()
	mg.generate(c.seed, c.size, c.map, c.players.size())
	w = mg.w; cells = mg.cells; goods = mg.goods; oils = mg.oils; starts = mg.starts
	occ = PackedInt32Array(); occ.resize(w * w)
	nob = PackedByteArray(); nob.resize(w * w)
	for g in goods: nob[g[2] * w + g[1]] = 1
	for g in oils:
		for q in [0, 1, w, w + 1]: nob[g.y * w + g.x + q] = 2
	tw = w / 2
	terr.resize(tw * tw); terr.fill(255)
	land = 0
	for i in w * w:
		if cells[i] == 0: land += 1
	land = maxi(1, land / 4)
	_init_grid()
	var n: int = c.players.size()
	dip.resize(n * n)
	for i in n:
		var p: Dictionary = c.players[i]
		var N := Nation.new()
		N.id = i; N.name = p.name; N.nat = p.nation; N.team = p.team; N.color = p.color; N.cpu = p.cpu; N.diff = p.get("diff", 1)
		N.uc.resize(D.U_COUNT); N.bc.resize(D.B_COUNT)
		for t in D.TECHS: N.tech[t] = 0
		N.tech["siege"] = 1
		N.res = PackedInt64Array([220000, 220000, 120000, 100000, 0, 0])
		nats.append(N)
	for a in n:
		for b in n:
			var st := WAR
			if a == b: st = ALLY
			elif c.mode == 1 and nats[a].team == nats[b].team: st = ALLY
			elif c.mode == 2: st = PEACE
			dip[a * n + b] = st
	_masks()
	for i in n:
		_refresh(nats[i])
		var p: Vector2i = starts[i]
		var city := _add_bld(i, D.CITY, p.x - 2, p.y - 2, true)
		city.capital = true
		_add_bld(i, D.LIBRARY, p.x + 4, p.y - 2, true).city = city.id
		var f := _add_bld(i, D.FARM, p.x - 6, p.y - 2, true); f.city = city.id
	_update_terr()
	for i in n:
		var p: Vector2i = starts[i]
		for k in 6:
			var u := _add_unit(i, D.CIT, (p.x - 3 + k) * FP + 512, (p.y + 3) * FP + 512)
			if k == 0:
				for b in blds:
					if b.o == i and b.t == D.FARM: _assign(u, b)
		_add_unit(i, D.SCOUT, (p.x + 1) * FP, (p.y + 4) * FP + 700)
		if D.NATIONS[nats[i].nat].b.has("cavspd"):
			for k in 2: _add_unit(i, D.CAV, (p.x - 2 + k * 2) * FP, (p.y + 5) * FP)
	events.clear()

func _init_grid() -> void:
	grid = AStarGrid2D.new()
	grid.region = Rect2i(0, 0, w, w)
	# Chebyshev costs are whole numbers, so every device finds the same path
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_CHEBYSHEV
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN # looks at far fewer cells
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in w:
		for x in w:
			if blocked(x, y): grid.set_point_solid(Vector2i(x, y), true)
	bw = w / 4 + 1
	buckets.resize(bw * bw); bmask.resize(bw * bw)
	for i in buckets.size(): buckets[i] = []

func blocked(x: int, y: int) -> bool:
	if x < 1 or y < 1 or x >= w - 1 or y >= w - 1: return true
	var c := cells[y * w + x]
	if c != 0 and c != 4: return true
	var id := occ[y * w + x]
	if id == 0: return false
	var b: Bld = bd.get(id)
	return b != null and b.t != D.FARM

func bonus(o: int, key: String) -> int:
	return D.NATIONS[nats[o].nat].b.get(key, 0)

func has_wonder(o: int, i: int) -> bool:
	return nats[o].bc[D.W0 + i] > 0 and blds.any(func(b): return b.o == o and b.t == D.W0 + i and b.done)

func lib_levels(o: int) -> int:
	var t: Dictionary = nats[o].tech
	return t.mil + t.civ + t.com + t.sci

## Cached numbers that depend on research, wonders and goods
func _refresh(N: Nation) -> void:
	N.age = N.tech.age
	var mx: int = D.MAX_POP[mini(nats.size() if nats.size() > 0 else 2, 8)]
	N.popcap = mx * D.POP_PCT[N.tech.mil] / 100
	N.cap = D.COM_CAP[N.tech.com] + bonus(N.id, "cap") + (50 if has_wonder(N.id, 0) else 0)
	var b: Dictionary = D.NATIONS[N.nat].b
	var st := []
	for k in D.U_COUNT:
		var U: Dictionary = D.UNITS[k]
		var tier: int = tier_of(N.id, k)
		var hp: int = U.hp * (100 + 24 * tier) / 100
		var atk: int = U.atk * (100 + 27 * tier) / 100
		var arm: int = U.arm + tier * (1 if U.arm > 0 else 0)
		var spd: int = U.spd
		var rng: int = U.rng
		if k == D.INF:
			if tier >= 3: rng = 3600 + (tier - 3) * 700
			if N.goods & (1 << D.G_IRON): arm += 1
		if k == D.RNG and tier == 3: rng = 5000
		if k == D.RNG and tier > 3: rng = 6600
		if k == D.CAV:
			spd = spd * (100 + b.get("cavspd", 0)) / 100
			if tier >= 3: rng = 1400
			if tier >= 4: rng = 5200; arm += 3
		if k == D.CIT: hp += N.age * 8
		st.append([hp, atk, arm, rng, U.cd, spd, U.sight + N.tech.sci / 2, U.r])
	N.stat = st

func tier_of(o: int, k: int) -> int:
	match k:
		D.INF: return nats[o].tech.inf
		D.RNG: return nats[o].tech.rng
		D.CAV: return nats[o].tech.cav
		D.SIEGE: return nats[o].tech.siege
		D.SUPPLY, D.GENERAL, D.CARAVAN, D.SCOUT, D.CIT: return nats[o].age
	return 0

func _masks() -> void:
	var n := nats.size()
	war.resize(n); ally.resize(n)
	for a in n:
		war[a] = 0; ally[a] = 0
		for b in n:
			if a != b and dip[a * n + b] == WAR: war[a] |= 1 << b
			if dip[a * n + b] == ALLY: ally[a] |= 1 << b

func at_war(a: int, b: int) -> bool: return war[a] & (1 << b) != 0
func allied(a: int, b: int) -> bool: return ally[a] & (1 << b) != 0

# ================================================================ objects
func _add_unit(o: int, k: int, x: int, y: int) -> Unit:
	var u := Unit.new()
	u.id = next_id; next_id += 1
	u.o = o; u.k = k
	var c := _free_near(x / FP, y / FP)
	if c.x == x / FP and c.y == y / FP: u.x = x; u.y = y
	else: u.x = c.x * FP + 512; u.y = c.y * FP + 512
	u.px = u.x; u.py = u.y; u.hx = u.x; u.hy = u.y
	u.mhp = nats[o].stat[k][0]; u.hp = u.mhp
	units.append(u); ud[u.id] = u
	nats[o].uc[k] += 1; nats[o].pop += D.UNITS[k].pop
	return u

func _free_near(cx: int, cy: int) -> Vector2i:
	if not blocked(cx, cy): return Vector2i(cx, cy)
	for r in range(1, 14):
		for i in range(-r, r + 1):
			for q in [[i, -r], [r, i], [-i, r], [-r, -i]]:
				if not blocked(cx + q[0], cy + q[1]): return Vector2i(cx + q[0], cy + q[1])
	return Vector2i(cx, cy)

func _add_bld(o: int, t: int, cx: int, cy: int, done: bool) -> Bld:
	var b := Bld.new()
	b.id = next_id; next_id += 1
	b.o = o; b.t = t; b.cx = cx; b.cy = cy; b.s = D.BLDS[t].s
	b.mhp = bld_hp(o, t, 0)
	b.done = done
	b.hp = b.mhp if done else maxi(1, b.mhp / 10)
	if t == D.CITY:
		b.name = nats[o].taken + nats[o].bc[D.CITY]; b.first = o
	else:
		var c := city_near(o, b.mx(), b.my(), 16)
		b.city = c.id if c else 0
	blds.append(b); bd[b.id] = b
	nats[o].bc[t] += 1
	for y in b.s:
		for x in b.s:
			occ[(cy + y) * w + cx + x] = b.id
			if t != D.FARM: grid.set_point_solid(Vector2i(cx + x, cy + y), true)
	if t == D.CAMP or t == D.MINE: _find_spots(b)
	if done: _bld_done(b)
	return b

func bld_hp(o: int, t: int, lvl: int) -> int:
	var h: int = D.BLDS[t].hp
	if t == D.CITY: h = h * (100 + lvl * 45) / 100
	h = h * (100 + nats[o].age * 14) / 100
	if has_wonder(o, 4): h = h * 3 / 2
	return h

## Free cells next to trees or rock, one per worker
func _find_spots(b: Bld) -> void:
	b.spots = PackedInt32Array()
	var want := 2 if b.t == D.CAMP else 3
	var reach := 4 if b.t == D.CAMP else 3
	for r in range(1, reach + 1):
		for y in range(-r, b.s + r):
			for x in range(-r, b.s + r):
				if x > -r and x < b.s + r - 1 and y > -r and y < b.s + r - 1: continue
				if b.spots.size() >= D.BLDS[b.t].slots * 2: return
				var cx := b.cx + x; var cy := b.cy + y
				if blocked(cx, cy): continue
				for q in [[0, -1], [1, 0], [0, 1], [-1, 0]]:
					var ex: int = cx + q[0]; var ey: int = cy + q[1]
					if ex > 0 and ey > 0 and ex < w and ey < w and cells[ey * w + ex] == want:
						b.spots.append_array([cx * FP + 512 + q[0] * 260, cy * FP + 512 + q[1] * 260]); break

func slots_of(b: Bld) -> int:
	var s: int = D.BLDS[b.t].slots
	return mini(s, b.spots.size() / 2) if b.t == D.CAMP or b.t == D.MINE else s

func _bld_done(b: Bld) -> void:
	b.done = true
	if b.t == D.CITY or b.t == D.TEMPLE or b.t == D.FORT or D.is_wonder(b.t): terr_dirty = true
	if D.is_wonder(b.t):
		_refresh(nats[b.o])
		if b.t == D.W4:
			for e in blds:
				if e.o == b.o: _rescale(e)
	events.append(["built", b.id, b.o, b.t])

func _rescale(b: Bld) -> void:
	var m := bld_hp(b.o, b.t, b.lvl)
	b.hp = maxi(1, b.hp * m / b.mhp) if b.hp > 0 else 0
	b.mhp = m

func city_near(o: int, x: int, y: int, cells_r: int) -> Bld:
	var best: Bld = null; var bdist := cells_r * cells_r
	for b in blds:
		if b.t == D.CITY and b.o == o and b.done:
			var dx := (b.mx() - x) / FP; var dy := (b.my() - y) / FP
			var d := dx * dx + dy * dy
			if d < bdist: bdist = d; best = b
	return best

func terr_at(cx: int, cy: int) -> int:
	return terr[mini(cy / 2, tw - 1) * tw + mini(cx / 2, tw - 1)]

func _update_terr() -> void:
	terr_dirty = false
	terr.fill(255)
	var best := PackedInt32Array(); best.resize(tw * tw)
	for N in nats: N.terr = 0
	for b in blds:
		if not b.done or b.assim > 0: continue
		var r := 0
		if b.t == D.CITY: r = 11 + b.lvl * 3
		elif b.t == D.FORT: r = 10
		else: continue
		var N: Nation = nats[b.o]
		r += N.tech.civ + N.tech.tax + bonus(b.o, "border") * 2
		if b.t == D.CITY:
			for e in blds:
				if e.city == b.id and e.t == D.TEMPLE and e.done and e.o == b.o: r += 3
		if has_wonder(b.o, 2): r += 2
		if has_wonder(b.o, 5): r += 4
		r = r / 2 + (r & 1)
		var mx := b.mx() / 2048; var my := b.my() / 2048
		for y in range(maxi(0, my - r), mini(tw, my + r + 1)):
			for x in range(maxi(0, mx - r), mini(tw, mx + r + 1)):
				var v := r * r - (x - mx) * (x - mx) - (y - my) * (y - my)
				if v > best[y * tw + x]:
					best[y * tw + x] = v; terr[y * tw + x] = b.o
	for i in tw * tw:
		if terr[i] != 255 and cells[(i / tw) * 2 * w + (i % tw) * 2] == 0: nats[terr[i]].terr += 1
	for N in nats:
		var g := 0
		for q in goods:
			if terr_at(q[1], q[2]) == N.id: g |= 1 << q[0]
		if g != N.goods:
			N.goods = g; _refresh(N)
	events.append(["terr"])

# ================================================================ costs and rules
func unit_cost(o: int, k: int) -> PackedInt32Array:
	var c := PackedInt32Array(D.UNITS[k].cost)
	var N := nats[o]; var t := tier_of(o, k) if D.LINES.has(k) else 0
	if k == D.INF and t >= 3: c[2] += 15
	if k == D.RNG and t >= 3: c[2] += 20
	if k == D.CAV and t >= 4: c[5] += 25; c[0] = 0; c[2] += 30
	if k == D.SIEGE and t >= 4: c[5] += 25
	var p := 100 + (t * 10 if D.LINES.has(k) else 0) + N.uc[k] * (3 if k == D.CIT else (12 if k == D.CARAVAN else 1))
	if k == D.INF: p -= bonus(o, "infcost")
	if k == D.RNG: p -= bonus(o, "rngcost")
	if k == D.CAV: p -= bonus(o, "cavcost") + (15 if N.goods & (1 << D.G_HORSES) else 0)
	for i in 6: c[i] = c[i] * p / 100
	return c

func bld_cost(o: int, t: int) -> PackedInt32Array:
	var c := PackedInt32Array(D.BLDS[t].cost)
	var N := nats[o]; var p := 100
	if D.is_wonder(t): p -= bonus(o, "wonder") + (20 if N.goods & (1 << D.G_MARBLE) else 0)
	elif t == D.CITY: p += 60 * maxi(0, N.bc[t] - 1)
	elif t == D.FARM or t == D.CAMP or t == D.MINE: p += 7 * N.bc[t]
	else: p += 30 * N.bc[t]
	for i in 6: c[i] = c[i] * p / 100
	return c

func tech_cost(o: int, id: String) -> PackedInt32Array:
	var T: Dictionary = D.TECHS[id]; var N := nats[o]; var l: int = N.tech[id]
	var c := PackedInt32Array(T.cost)
	var p: int = 100 - 8 * N.tech.sci - bonus(o, "tech") - (5 if N.goods & (1 << D.G_PAPYRUS) else 0) - (10 if has_wonder(o, 1) else 0)
	if id == "sci": p += 8 * N.tech.sci
	for i in 6: c[i] = (c[i] + T.step[i] * l) * p / 100
	return c

func can_pay(o: int, c: PackedInt32Array) -> bool:
	for i in 6:
		if nats[o].res[i] < c[i] * 1000: return false
	return true

func _pay(o: int, c: PackedInt32Array, m := 1) -> void:
	for i in 6: nats[o].res[i] -= c[i] * 1000 * m

func city_limit(o: int) -> int: return 1 + nats[o].tech.civ
func caravan_limit(o: int) -> int: return D.CARAVANS[nats[o].tech.com] + bonus(o, "caravan") + (2 if has_wonder(o, 3) else 0)

const NEEDS := {D.BARRACKS: "mil", D.STABLE: "mil", D.MARKET: "com", D.TEMPLE: "civ", D.UNIV: "sci", D.WORKSHOP: "mil", D.TOWER: "mil", D.FORT: "civ"}

## Why this building type is not available yet, or ""
func bld_locked(o: int, t: int) -> String:
	var N := nats[o]
	if N.age < D.BLDS[t].age: return "Needs the " + D.AGES[D.BLDS[t].age]
	if NEEDS.has(t):
		var k: String = NEEDS[t]
		if N.tech[k] < 1: return "Needs %s 1 at the Library" % D.TECHS[k].name
	if t == D.CITY and N.bc[t] >= city_limit(o): return "City limit reached. Research Civics"
	if D.BLDS[t].has("tot") and N.bc[t] >= D.BLDS[t].tot: return "You already have one"
	return ""

func _trees(cx: int, cy: int, s: int, want: int, r: int) -> int:
	var n := 0
	for y in range(cy - r, cy + s + r):
		for x in range(cx - r, cx + s + r):
			if x > 0 and y > 0 and x < w and y < w and cells[y * w + x] == want: n += 1
	return n

func can_place(o: int, t: int, cx: int, cy: int) -> String:
	var L := bld_locked(o, t)
	if L != "": return L
	var s: int = D.BLDS[t].s
	if cx < 2 or cy < 2 or cx + s > w - 2 or cy + s > w - 2: return "Off the map"
	for y in range(cy - 1, cy + s + 1):
		for x in range(cx - 1, cx + s + 1):
			var i := y * w + x
			var inside := x >= cx and y >= cy and x < cx + s and y < cy + s
			if inside:
				if cells[i] != 0: return "Needs flat, dry land"
				if nob[i] == 1 or (nob[i] == 2 and t != D.OILWELL): return "Something valuable is here"
				var tr := terr_at(x, y)
				if tr != o and not (t == D.CITY and tr == 255): return "Outside your borders"
			if occ[i] != 0:
				if inside: return "Something is in the way"
				if bd.has(occ[i]) and bd[occ[i]].t != D.FARM and t != D.FARM: return "Too close to another building"
	# The ring around a building must be one unbroken way round, so open land always stays connected
	if t != D.FARM:
		var gaps := 0
		var last := blocked(cx - 1, cy)
		for i in 4 * (s + 1):
			var side := i / (s + 1); var k := i % (s + 1)
			var q := Vector2i(cx - 1 + k, cy - 1) if side == 0 else (Vector2i(cx + s, cy - 1 + k) if side == 1 else (Vector2i(cx + s - k, cy + s) if side == 2 else Vector2i(cx - 1, cy + s - k)))
			var now := blocked(q.x, q.y)
			if now and not last: gaps += 1
			last = now
		if gaps > 1: return "Would block the way"
	var x0 := cx * FP + s * 512; var y0 := cy * FP + s * 512
	if t == D.CITY:
		for b in blds:
			if b.t == D.CITY:
				var dx := (b.mx() - x0) / FP; var dy := (b.my() - y0) / FP
				if dx * dx + dy * dy < 225: return "Too close to another city"
	elif not D.BLDS[t].has("mil"):
		var c := city_near(o, x0, y0, 14)
		if c == null: return "Too far from your cities"
		if D.BLDS[t].lim > 0:
			var n := 0
			for b in blds:
				if b.city == c.id and b.t == t: n += 1
			if n >= D.BLDS[t].lim: return "This city already has its %s" % (D.BLDS[t].name if D.BLDS[t].lim == 1 else "five farms")
		if D.is_wonder(t):
			for b in blds:
				if b.city == c.id and D.is_wonder(b.t): return "One wonder per city"
	if t == D.CAMP and _trees(cx, cy, s, 2, 3) < 4: return "Place it beside trees"
	if t == D.MINE and _trees(cx, cy, s, 3, 2) < 3: return "Place it beside mountains"
	if t == D.OILWELL:
		if not oils.any(func(q): return q.x == cx and q.y == cy): return "Place it on an oil seep"
	return ""

func tech_locked(o: int, id: String) -> String:
	var N := nats[o]; var l: int = N.tech[id]; var T: Dictionary = D.TECHS[id]
	if l >= T.max: return "Complete"
	if N.busy.has(id): return "In progress"
	if D.LIB.has(id): return "" if N.age >= l else "Needs the " + D.AGES[l]
	if id == "age":
		var need: int = D.AGE_REQ[l + 1] - lib_levels(o)
		return "" if need <= 0 else "Needs %d more Library level%s" % [need, "" if need == 1 else "s"]
	var a: int = T.ages[l] if T.has("ages") else l + 1
	if N.age < a: return "Needs the " + D.AGES[a]
	if not T.has("ages") and N.tech.mil < mini(5, l + 1): return "Needs Military %d" % (l + 1)
	return ""

func unit_locked(o: int, k: int) -> String:
	var N := nats[o]
	if k == D.CARAVAN and N.uc[k] >= caravan_limit(o): return "Caravan limit. Research Commerce"
	if k == D.GENERAL and N.uc[k] >= 1 + N.age / 2: return "You have enough generals"
	return ""

## Checks the shape of a command that came over the network
const SHAPE := {C_MOVE: "aiii", C_TARGET: "ai", C_BUILD: "aiii", C_TRAIN: "iui", C_TECH: "it", C_CANCEL: "ii", C_RALLY: "iiii", C_STOP: "a", C_DELETE: "a", C_DIP: "ii", C_TRIBUTE: "iii", C_TRADE: "ii", C_ALARM: "i", C_RESIGN: "", C_EJECT: "i", C_CPU: ""}
static func valid(c: Array) -> bool:
	if c.size() < 2 or not c[0] is int or not c[1] is int or not SHAPE.has(c[1]): return false
	var s: String = SHAPE[c[1]]
	if c.size() != s.length() + 2: return false
	for i in s.length():
		var v = c[i + 2]
		if s[i] == "a":
			if not v is Array or v.size() > 400: return false
			for q in v:
				if not q is int: return false
		elif not v is int or absi(v) > 1 << 24: return false
		elif s[i] == "u" and (v < 0 or v >= D.U_COUNT): return false
		elif s[i] == "t" and (v < 0 or v >= D.TECHS.size()): return false
		elif c[1] == C_CANCEL and v < 0: return false
	return true

# ================================================================ commands
func apply(c: Array) -> void:
	var o: int = c[0]
	if o < 0 or o >= nats.size() or not nats[o].alive or over: return
	match int(c[1]):
		C_MOVE: _cmd_move(o, c[2], c[3], c[4], c[5])
		C_TARGET: _cmd_target(o, c[2], c[3])
		C_BUILD: _cmd_build(o, c[2], c[3], c[4], c[5])
		C_TRAIN:
			var b: Bld = bd.get(c[2])
			if b and b.o == o and b.done and b.assim == 0 and D.UNITS[c[3]].at == b.t:
				for i in clampi(c[4], 1, 5):
					if b.queue.size() >= 8 or unit_locked(o, c[3]) != "": break
					var pc := unit_cost(o, c[3])
					var p: int = D.UNITS[c[3]].pop
					if not can_pay(o, pc) or nats[o].pop + nats[o].qpop + p > nats[o].popcap: break
					_pay(o, pc); nats[o].qpop += p
					var tm: int = D.UNITS[c[3]].time * 100
					if c[3] == D.CIT: tm = tm * (100 - bonus(o, "cittime")) / 100
					if c[3] == D.CAV: tm = tm * (100 - bonus(o, "cavtime")) / 100
					b.queue.append([0, c[3], tm, tm, pc])
		C_TECH:
			var b: Bld = bd.get(c[2])
			var id: String = D.TECHS.keys()[c[3]]
			if b and b.o == o and b.done and b.assim == 0 and D.TECHS[id].at == b.t and b.queue.size() < 8 and tech_locked(o, id) == "":
				var pc := tech_cost(o, id)
				if can_pay(o, pc):
					_pay(o, pc)
					var tm: int = D.TECHS[id].time * (100 - 8 * nats[o].tech.sci) * (4 + nats[o].tech[id]) / 4
					b.queue.append([1, c[3], tm, tm, pc]); nats[o].busy[id] = b.id
		C_CANCEL:
			var b: Bld = bd.get(c[2])
			if b and b.o == o and c[3] < b.queue.size(): _unqueue(b, c[3], true)
		C_RALLY:
			var b: Bld = bd.get(c[2])
			if b and b.o == o:
				b.rx = clampi(c[3], 0, w * FP - 1); b.ry = clampi(c[4], 0, w * FP - 1); b.rt = c[5]
		C_STOP:
			for id in c[2]:
				var u: Unit = ud.get(id)
				if u and u.o == o and u.inb == 0: _order(u, IDLE)
		C_DELETE:
			for id in c[2]:
				var u: Unit = ud.get(id)
				if u and u.o == o: u.hp = 0; _t_dead = true
				var b: Bld = bd.get(id)
				if b and b.o == o and b.t != D.CITY: b.hp = 0; _t_dead = true
				elif b and b.o == o and not b.done: b.hp = 0; _t_dead = true
		C_DIP: _cmd_dip(o, c[2], c[3])
		C_TRIBUTE:
			var to: int = c[2]; var r: int = c[3]; var a: int = clampi(c[4], 0, 5000)
			if to != o and to >= 0 and to < nats.size() and nats[to].alive and r >= 0 and r < 6 and nats[o].res[r] >= a * 1000 and a > 0:
				nats[o].res[r] -= a * 1000; nats[to].res[r] += a * 900
				events.append(["tribute", o, to, r, a])
		C_TRADE: # resource, +1 buy or -1 sell, 100 at a time
			var r: int = c[2]
			if nats[o].bc[D.MARKET] > 0 and r in [FOOD_, TIMBER_, METAL_, OIL_]:
				var N := nats[o]
				if c[3] > 0:
					var p: int = N.price[r] * 125 / 100
					if N.res[D.WEALTH] >= p * 1000:
						N.res[D.WEALTH] -= p * 1000; N.res[r] += 100000; N.price[r] = mini(400, N.price[r] + 9)
				elif N.res[r] >= 100000:
					N.res[r] -= 100000; N.res[D.WEALTH] += N.price[r] * 700; N.price[r] = maxi(20, N.price[r] - 8)
		C_ALARM:
			nats[o].alarm = c[2] == 1
			if nats[o].alarm:
				for u in units:
					if u.o == o and u.k == D.CIT and u.inb == 0:
						var b := city_near(o, u.x, u.y, 60)
						if b: _order(u, ENTER, b.id)
			else:
				for b in blds:
					if b.o == o and b.t == D.CITY: _eject(b)
		C_RESIGN: _eliminate(o, -1, "resigned")
		C_EJECT:
			var b: Bld = bd.get(c[2])
			if b and b.o == o: _eject(b)
		C_CPU:
			nats[o].cpu = true; events.append(["cpu", o])

const FOOD_ := 0
const TIMBER_ := 1
const METAL_ := 2
const OIL_ := 5

func _unqueue(b: Bld, i: int, refund: bool) -> void:
	var q: Array = b.queue[i]
	b.queue.remove_at(i)
	if q[0] == 0: nats[b.o].qpop -= D.UNITS[q[1]].pop
	else: nats[b.o].busy.erase(D.TECHS.keys()[q[1]])
	if refund: _pay(b.o, q[4], -1)

func _order(u: Unit, ord: int, tgt := 0) -> void:
	if u.ord == WORK or u.ord == BUILD:
		var b: Bld = bd.get(u.tgt)
		if b:
			var i := b.workers.find(u.id)
			if i >= 0: b.workers.remove_at(i)
	if u.inb > 0:
		var b: Bld = bd.get(u.inb)
		if b:
			var i := b.gar.find(u.id)
			if i >= 0: b.gar.remove_at(i)
			var c := _edge_cell(b, u.x, u.y)
			u.x = c.x * FP + 512; u.y = c.y * FP + 512; u.px = u.x; u.py = u.y
		u.inb = 0
	u.ord = ord; u.tgt = tgt; u.foe = 0; u.path = PackedInt32Array(); u.pi = 0; u.idle = 0; u.stuck = 0; u.wait = false
	u.hx = u.x; u.hy = u.y
	u.anim = A_IDLE

func _mine(o: int, ids) -> Array:
	var a := []
	for id in ids:
		var u: Unit = ud.get(id)
		if u and u.o == o and u.hp > 0: a.append(u)
	return a

## Lines up the group facing its direction of travel: riders and foot in front, missiles behind, siege last.
func _cmd_move(o: int, ids: Array, x: int, y: int, mode: int) -> void:
	var us := _mine(o, ids)
	if us.is_empty(): return
	x = clampi(x, FP, (w - 1) * FP - 1); y = clampi(y, FP, (w - 1) * FP - 1)
	var sx := 0; var sy := 0
	for u in us: sx += u.x; sy += u.y
	var dx: int = x - sx / us.size(); var dy: int = y - sy / us.size()
	var l := maxi(1, isqrt(dx * dx + dy * dy))
	dx = dx * FP / l; dy = dy * FP / l
	if l < 1500: dx = us[0].fx; dy = us[0].fy
	var rank := {D.CAV: 0, D.INF: 1, D.GENERAL: 2, D.SCOUT: 3, D.RNG: 4, D.CIT: 5, D.SUPPLY: 6, D.SIEGE: 7, D.CARAVAN: 8}
	us.sort_custom(func(a, b): return a.id < b.id if rank[a.k] == rank[b.k] else rank[a.k] < rank[b.k])
	var per := clampi(isqrt(us.size() * 3), 1, 12)
	var i := 0; var back := 0
	while i < us.size():
		var row := []; var gap := 0
		while i < us.size() and row.size() < per and (row.is_empty() or rank[us[i].k] == rank[row[0].k] or us.size() < 9):
			row.append(us[i]); gap = maxi(gap, D.UNITS[us[i].k].r * 2 + 240); i += 1
		for j in row.size():
			var off: int = (2 * j - row.size() + 1) * gap / 2
			var tx := x - dy * off / FP - dx * back / FP
			var ty := y + dx * off / FP - dy * back / FP
			var c := _free_near(clampi(tx / FP, 1, w - 2), clampi(ty / FP, 1, w - 2))
			if c.x != tx / FP or c.y != ty / FP: tx = c.x * FP + 512; ty = c.y * FP + 512
			var u: Unit = row[j]
			var m := AMOVE if mode == 1 and D.UNITS[u.k].atk > 0 and u.k != D.CIT else MOVE
			_order(u, m)
			u.ax = tx; u.ay = ty
		back += gap

## What a tap on a thing means depends on who taps what
func _cmd_target(o: int, ids: Array, eid: int) -> void:
	var us := _mine(o, ids)
	var b: Bld = bd.get(eid); var t: Unit = ud.get(eid)
	for u: Unit in us:
		if t:
			if t.id == u.id: continue
			if at_war(o, t.o):
				if D.UNITS[u.k].atk > 0: _order(u, ATTACK, eid)
			else:
				_order(u, MOVE); u.ax = t.x; u.ay = t.y
		elif b:
			if at_war(o, b.o):
				if D.UNITS[u.k].atk == 0: continue
				if b.t == D.CITY and b.broken: # walk in and take it
					var c := _edge_cell(b, u.x, u.y)
					_order(u, MOVE); u.ax = c.x * FP + 512; u.ay = c.y * FP + 512
				else: _order(u, ATTACK, eid)
			elif b.o == o:
				if u.k == D.CIT:
					if not b.done or b.hp < b.mhp: _order(u, BUILD, eid); b.workers.append(u.id)
					elif D.BLDS[b.t].slots > 0: _assign(u, b)
					elif b.t == D.CITY or b.t == D.FORT or b.t == D.TOWER: _order(u, ENTER, eid)
				elif u.k == D.CARAVAN: pass
				elif b.done and (b.t == D.CITY or b.t == D.FORT or b.t == D.TOWER or b.t == D.BARRACKS): _order(u, ENTER, eid)

func _assign(u: Unit, b: Bld) -> bool:
	if u.ord == WORK and u.tgt == b.id: return true
	if b.workers.size() >= slots_of(b):
		for e in blds: # full: the nearest similar site with room
			if e.o == u.o and e.t == b.t and e.done and e.id != b.id and e.workers.size() < slots_of(e) and e.city == b.city: return _assign(u, e)
		return false
	_order(u, WORK, b.id)
	b.workers.append(u.id)
	return true

func _cmd_build(o: int, ids: Array, t: int, cx: int, cy: int) -> void:
	if t < 0 or t >= D.B_COUNT or can_place(o, t, cx, cy) != "": return
	var c := bld_cost(o, t)
	if not can_pay(o, c): return
	_pay(o, c)
	var b := _add_bld(o, t, cx, cy, false)
	for u in _mine(o, ids):
		if u.k == D.CIT: _order(u, BUILD, b.id); b.workers.append(u.id)
	events.append(["placed", b.id, o, t])

func alliance_limit() -> int: return maxi(2, nats.size() / 2) if nats.size() > 2 else 1

func _cmd_dip(o: int, to: int, kind: int) -> void:
	if cfg.mode != 2 or to == o or to < 0 or to >= nats.size() or not nats[to].alive: return
	var n := nats.size(); var st := dip[o * n + to]
	if kind == st: return
	if kind == WAR:
		if truce.get(mini(o, to) * n + maxi(o, to), 0) > tick: events.append(["truce", o, to]); return
		if not notices.has(o * n + to):
			notices[o * n + to] = tick + 150
			events.append(["notice", o, to])
		return
	if kind == PEACE and st == ALLY:
		_set_dip(o, to, PEACE); return
	if offers.get(to * n + o, [-1, 0])[0] == kind and offers[to * n + o][1] > tick:
		if kind == ALLY and (_ally_count(o) >= alliance_limit() or _ally_count(to) >= alliance_limit()):
			events.append(["full", o, to]); return
		offers.erase(to * n + o); notices.erase(o * n + to); notices.erase(to * n + o)
		_set_dip(o, to, kind)
	else:
		offers[o * n + to] = [kind, tick + 600]
		events.append(["offer", o, to, kind])

func _ally_count(o: int) -> int:
	var c := 0
	for i in nats.size():
		if nats[i].alive and allied(o, i): c += 1
	return c

func _set_dip(a: int, b: int, st: int) -> void:
	var n := nats.size()
	dip[a * n + b] = st; dip[b * n + a] = st
	_masks()
	if st == PEACE: truce[mini(a, b) * n + maxi(a, b)] = tick + 1800
	events.append(["dip", a, b, st])
	if st != WAR:
		for u in units:
			if u.o == a or u.o == b:
				if u.foe > 0: u.foe = 0
				if u.ord == ATTACK: _order(u, IDLE)

# ================================================================ time
func step(cmds := []) -> void:
	begin(cmds)
	for i in SLICES: slice(i)
	finish()

func begin(cmds: Array) -> void:
	tick += 1
	for c in cmds: apply(c)
	for i in buckets.size():
		if bmask[i] != 0: buckets[i].clear(); bmask[i] = 0
	for u in units:
		u.px = u.x; u.py = u.y
		if u.inb == 0:
			var i := (u.y >> 12) * bw + (u.x >> 12)
			buckets[i].append(u); bmask[i] |= 1 << u.o
	if tick % 10 == 0:
		wagons.clear()
		var gens := []
		for u in units:
			if u.inb > 0: continue
			if u.k == D.SUPPLY: wagons.append(u)
			elif u.k == D.GENERAL: gens.append(u)
			u.aura = 0
		for g in gens:
			for u in _around(g.x, g.y, 7 * FP, 1 << g.o): u.aura = 2 + nats[g.o].age / 2
	var n := mini(pathq.size(), PATHS_PER_TICK)
	for i in n:
		var u: Unit = ud.get(pathq[i])
		if u and u.wait: _find_path(u)
	if n > 0: pathq = pathq.slice(n)

func slice(i: int) -> void:
	var n := units.size()
	for j in range(n * i / SLICES, n * (i + 1) / SLICES): _unit(units[j])

func finish() -> void:
	for b in blds: _bld(b)
	var i := 0
	while i < shots.size():
		if shots[i][0] <= tick:
			_impact(shots[i]); shots.remove_at(i)
		else: i += 1
	if tick % 20 == 7: _attrition()
	if _t_dead: _sweep()
	if tick % 10 == 0: _economy()
	if terr_dirty: _update_terr()
	if tick % 10 == 5 and not over: _check_win()
	if tick % 300 == 0:
		for N in nats: N.hist.append(score(N.id))

func _around(x: int, y: int, r: int, mask: int) -> Array:
	var out := []
	var r2 := r * r
	for by in range(maxi(0, (y - r) >> 12), mini(bw - 1, (y + r) >> 12) + 1):
		for bx in range(maxi(0, (x - r) >> 12), mini(bw - 1, (x + r) >> 12) + 1):
			if bmask[by * bw + bx] & mask == 0: continue
			for u in buckets[by * bw + bx]:
				if mask & (1 << u.o) and u.hp > 0 and (u.x - x) * (u.x - x) + (u.y - y) * (u.y - y) <= r2: out.append(u)
	return out

func _nearest(x: int, y: int, r: int, mask: int, me: Unit) -> Unit:
	var best: Unit = null; var bs := r * r
	for by in range(maxi(0, (y - r) >> 12), mini(bw - 1, (y + r) >> 12) + 1):
		for bx in range(maxi(0, (x - r) >> 12), mini(bw - 1, (x + r) >> 12) + 1):
			if bmask[by * bw + bx] & mask == 0: continue
			for u: Unit in buckets[by * bw + bx]:
				if mask & (1 << u.o) == 0 or u.hp <= 0: continue
				var d := (u.x - x) * (u.x - x) + (u.y - y) * (u.y - y)
				if d > r * r: continue
				# prefer the enemies this unit is good against, and soldiers over civilians
				if me:
					var bo: int = D.BONUS.get(me.k, {}).get(u.k, 100)
					d = d * 100 / bo
				if u.k == D.CIT or u.k == D.CARAVAN or u.k == D.SCOUT: d *= 3
				if d < bs or best == null: bs = d; best = u
	return best

# ================================================================ units
func _unit(u: Unit) -> void:
	if u.hp <= 0: return
	if u.cd > 0: u.cd -= 1
	if u.inb > 0:
		if u.ord != WORK and tick % 10 == u.id % 10: u.hp = mini(u.mhp, u.hp + u.mhp / 40 + 1)
		return
	if (tick + u.id) & 1 == 0 and u.anim != A_WORK: _separate(u)
	var fighter := u.k == D.INF or u.k == D.RNG or u.k == D.CAV or u.k == D.SIEGE or u.k == D.GENERAL
	if u.ord == ATTACK:
		var alive: bool = ud.has(u.tgt) or (bd.has(u.tgt) and not bd[u.tgt].broken)
		if not alive:
			var old := u.tgt
			_order(u, IDLE)
			if bd.has(old) and (u.k == D.INF or u.k == D.GENERAL):
				var c := _edge_cell(bd[old], u.x, u.y)
				_order(u, MOVE); u.ax = c.x * FP + 512; u.ay = c.y * FP + 512
		else:
			_fight(u, u.tgt); return
	if fighter and (u.ord == IDLE or u.ord == AMOVE):
		if (tick + u.id) % 5 == 0:
			var near: int = nats[u.o].stat[u.k][6] * FP
			var e := _nearest(u.x, u.y, near, war[u.o], u)
			if e and not (u.k == D.SIEGE and bd.has(u.foe)): u.foe = e.id
			elif not ud.has(u.foe): u.foe = _enemy_bld(u, near) if (tick + u.id) % 10 == 0 or not bd.has(u.foe) else u.foe
		if u.foe > 0:
			if (ud.has(u.foe) and at_war(u.o, ud[u.foe].o)) or (bd.has(u.foe) and at_war(u.o, bd[u.foe].o) and not bd[u.foe].broken):
				var dx := u.x - u.hx; var dy := u.y - u.hy
				if u.ord == IDLE and dx * dx + dy * dy > 100 * FP * FP:
					u.foe = 0; u.ord = MOVE; u.ax = u.hx; u.ay = u.hy; u.path = PackedInt32Array()
				else:
					_fight(u, u.foe); return
			else:
				u.foe = 0; u.path = PackedInt32Array()
	match u.ord:
		IDLE:
			u.anim = A_IDLE
			if u.k == D.CIT:
				u.idle += 1
				if u.idle == 40 or (u.idle > 40 and u.idle % 80 == u.id % 80): _auto_job(u)
			elif u.k == D.CARAVAN and (tick + u.id) % 20 == 0: _trade_route(u)
		MOVE, AMOVE:
			if _go(u, u.ax, u.ay):
				u.ord = IDLE; u.hx = u.x; u.hy = u.y; u.idle = 0
		BUILD: _build(u)
		WORK: _work(u)
		ENTER:
			var b: Bld = bd.get(u.tgt)
			if b == null or b.o != u.o or b.gar.size() >= gar_max(b): _order(u, IDLE); return
			if _reach_bld(u, b, 700):
				u.inb = b.id; b.gar.append(u.id); u.ord = IDLE; u.anim = A_IDLE
				u.x = b.mx(); u.y = b.my()
		TRADE:
			var b: Bld = bd.get(u.ta if u.tgt == 0 else u.tb)
			if b == null or not (b.o == u.o or allied(u.o, b.o)): _order(u, IDLE); return
			if _reach_bld(u, b, 900): u.tgt = 1 - u.tgt; u.path = PackedInt32Array()

func gar_max(b: Bld) -> int:
	return {D.CITY: 15 + b.lvl * 5, D.FORT: 20, D.TOWER: 5, D.BARRACKS: 10}.get(b.t, 0)

func _separate(u: Unit) -> void:
	var ra: int = D.UNITS[u.k].r
	var px := 0; var py := 0; var n := 0
	for v: Unit in buckets[(u.y >> 12) * bw + (u.x >> 12)]:
		if v == u: continue
		var dx := u.x - v.x; var dy := u.y - v.y
		var rr: int = ra + D.UNITS[v.k].r
		if dx < rr and dx > -rr and dy < rr and dy > -rr:
			var d2 := dx * dx + dy * dy
			if d2 < rr * rr:
				if d2 == 0: dx = (u.id % 3 - 1) * 40 + 7; dy = (u.id % 5 - 2) * 30 + 5; d2 = dx * dx + dy * dy
				var d := maxi(1, isqrt(d2))
				px += dx * (rr - d) / d; py += dy * (rr - d) / d
				n += 1
				if n > 5: break
	if n > 0:
		var lim := 90
		var nx := u.x + clampi(px / 3, -lim, lim); var ny := u.y + clampi(py / 3, -lim, lim)
		if not blocked(nx / FP, ny / FP): u.x = nx; u.y = ny

func _los(x0: int, y0: int, x1: int, y1: int) -> bool:
	var dx := x1 - x0; var dy := y1 - y0
	var n := maxi(absi(dx), absi(dy)) / 400 + 1
	var l := maxi(1, isqrt(dx * dx + dy * dy))
	var ox := -dy * 260 / l; var oy := dx * 260 / l
	for i in n + 1:
		var x := x0 + dx * i / n; var y := y0 + dy * i / n
		if grid.is_point_solid(Vector2i((x + ox) >> 10, (y + oy) >> 10)) or grid.is_point_solid(Vector2i((x - ox) >> 10, (y - oy) >> 10)): return false
	return true

func _find_path(u: Unit) -> void:
	u.wait = false
	var from := Vector2i(u.x / FP, u.y / FP); var to := Vector2i(u.gx / FP, u.gy / FP)
	var p := grid.get_id_path(from, to, true)
	u.path = PackedInt32Array(); u.pi = 0
	if p.size() < 2:
		u.path.append_array([u.gx, u.gy]); return
	var exact := p[p.size() - 1] == to
	if not exact: u.stuck += 4
	# keep only the corners
	var cx := u.x; var cy := u.y; var i := 1
	while i < p.size():
		var j := i
		var hop := 8
		while hop > 0:
			while j + hop < p.size() and _los(cx, cy, p[j + hop].x * FP + 512, p[j + hop].y * FP + 512): j += hop
			hop /= 2
		cx = p[j].x * FP + 512; cy = p[j].y * FP + 512
		if j == p.size() - 1 and exact: cx = u.gx; cy = u.gy
		u.path.append_array([cx, cy]); i = j + 1

## Walks towards a point. True when there.
func _go(u: Unit, tx: int, ty: int) -> bool:
	var dx := tx - u.x; var dy := ty - u.y
	var near := 260 if u.stuck < 3 else 1400
	if absi(dx) < near and absi(dy) < near:
		u.anim = A_IDLE; u.path = PackedInt32Array(); u.wait = false; u.stuck = 0
		return true
	if u.wait: return false
	if u.path.is_empty() or absi(u.gx - tx) + absi(u.gy - ty) > 900:
		u.gx = tx; u.gy = ty; u.pi = 0
		if _los(u.x, u.y, tx, ty): u.path = PackedInt32Array([tx, ty])
		else:
			u.wait = true; pathq.append(u.id); u.path = PackedInt32Array()
			return false
	var spd: int = nats[u.o].stat[u.k][5]
	var wx := u.path[u.pi]; var wy := u.path[u.pi + 1]
	dx = wx - u.x; dy = wy - u.y
	var d := isqrt(dx * dx + dy * dy)
	var nx := wx; var ny := wy
	if d > spd: nx = u.x + dx * spd / d; ny = u.y + dy * spd / d
	if blocked(nx / FP, ny / FP) and not blocked(u.x / FP, u.y / FP):
		u.stuck += 1; u.path = PackedInt32Array()
		if u.stuck > 6: u.stuck = 0; u.anim = A_IDLE; return true
		u.gx = tx; u.gy = ty; u.wait = true; pathq.append(u.id)
		return false
	u.x = nx; u.y = ny; u.anim = A_WALK
	if d > 0: u.fx = dx * FP / d; u.fy = dy * FP / d
	if d <= spd:
		u.pi += 2
		if u.pi >= u.path.size():
			u.path = PackedInt32Array(); u.pi = 0
			if absi(tx - u.x) > near or absi(ty - u.y) > near:
				u.stuck += 3
				if u.stuck > 8: u.stuck = 0; u.anim = A_IDLE; return true
	return false

func _rect_dist2(b: Bld, x: int, y: int) -> int:
	var dx := maxi(maxi(b.cx * FP - x, x - (b.cx + b.s) * FP), 0)
	var dy := maxi(maxi(b.cy * FP - y, y - (b.cy + b.s) * FP), 0)
	return dx * dx + dy * dy

func _edge_cell(b: Bld, x: int, y: int) -> Vector2i:
	var cx := clampi(x / FP, b.cx - 1, b.cx + b.s); var cy := clampi(y / FP, b.cy - 1, b.cy + b.s)
	if cx >= b.cx and cx < b.cx + b.s and cy >= b.cy and cy < b.cy + b.s: cy = b.cy + b.s
	return _free_near(cx, cy)

func _reach_bld(u: Unit, b: Bld, r: int) -> bool:
	if _rect_dist2(b, u.x, u.y) <= r * r:
		u.path = PackedInt32Array(); u.wait = false
		return true
	var c := _edge_cell(b, u.x, u.y) if u.path.is_empty() and not u.wait else Vector2i(u.gx / FP, u.gy / FP)
	if _go(u, c.x * FP + 512, c.y * FP + 512): return _rect_dist2(b, u.x, u.y) <= 4 * FP * FP
	return false

func _enemy_bld(u: Unit, r: int) -> int:
	var best := 0; var bdist := r * r
	for b in blds:
		if b.hp > 0 and not b.broken and at_war(u.o, b.o):
			if u.ord == IDLE and u.k != D.SIEGE and b.t != D.TOWER: continue
			var d := _rect_dist2(b, u.x, u.y)
			if b.t == D.FARM: d *= 3
			if d < bdist: bdist = d; best = b.id
	return best

func _fight(u: Unit, id: int) -> void:
	var S: Array = nats[u.o].stat[u.k]
	var t: Unit = ud.get(id); var b: Bld = null
	var tx := 0; var ty := 0; var ok := false
	if t:
		if t.hp <= 0 or t.inb > 0 or not at_war(u.o, t.o):
			u.foe = 0
			if u.ord == ATTACK: _order(u, IDLE)
			return
		tx = t.x; ty = t.y
		var dx := tx - u.x; var dy := ty - u.y
		var r: int = S[3] + D.UNITS[t.k].r
		ok = dx * dx + dy * dy <= r * r
	else:
		b = bd[id]
		tx = b.mx(); ty = b.my()
		var r: int = maxi(S[3], 1100)
		ok = _rect_dist2(b, u.x, u.y) <= r * r
	if ok:
		var dx := tx - u.x; var dy := ty - u.y; var d := maxi(1, isqrt(dx * dx + dy * dy))
		u.fx = dx * FP / d; u.fy = dy * FP / d
		u.path = PackedInt32Array(); u.wait = false
		u.anim = A_ATTACK
		if u.cd == 0:
			u.cd = S[4]; u.strike = tick
			var a: int = S[1]
			if u.k == D.SIEGE:
				shots.append([tick + 4 + d / 1100, u.o, tx if t == null else t.x, ty if t == null else t.y, a, 1500, u.k, id])
				events.append(["shot", u.id, id, u.k])
			else:
				if S[3] > 2000: events.append(["shot", u.id, id, u.k])
				elif (tick + u.id) % 3 == 0: events.append(["melee", u.id, id])
				if t: _hurt(t, a * D.BONUS.get(u.k, {}).get(t.k, 100) / 100, u.o, u)
				else: _hurt_b(b, a * D.BONUS.get(u.k, {}).get("b", 40) / 100, u.o)
	elif t:
		# aim for where it is, refreshed a few times a second
		if (tick + u.id) % 4 == 0 or u.path.is_empty(): _go(u, tx, ty)
		else: _go(u, u.gx, u.gy)
	else: _reach_bld(u, b, 900)

func _hurt(t: Unit, dmg: int, by: int, from: Unit = null) -> void:
	if t.hp <= 0: return
	t.hp -= maxi(1, dmg - nats[t.o].stat[t.k][2] - t.aura)
	if from and t.foe == 0 and t.ord == IDLE and D.UNITS[t.k].atk > 0 and t.k != D.CIT: t.foe = from.id
	_alert(t.o, t.x, t.y)
	if t.hp <= 0:
		_t_dead = true
		if by >= 0: nats[by].kills += 1
		nats[t.o].lost += 1

func _alert(o: int, x: int, y: int) -> void:
	if tick - nats[o].warn > 120: events.append(["alert", o, x, y])
	nats[o].warn = tick

func _hurt_b(b: Bld, dmg: int, by: int) -> void:
	if b.hp <= 0 or b.broken: return
	b.hp -= maxi(1, dmg - 2 * nats[b.o].age); b.hit = tick
	_alert(b.o, b.mx(), b.my())
	if b.hp <= 0:
		if b.t == D.CITY and b.done:
			b.hp = 1; b.broken = true; _eject(b)
			events.append(["broken", b.id, b.o, by])
		else:
			b.hp = 0; _t_dead = true
			if by >= 0: nats[by].kills += 1

func _impact(s: Array) -> void:
	events.append(["boom", s[2], s[3]])
	var b: Bld = bd.get(s[7])
	if b and at_war(s[1], b.o): _hurt_b(b, s[4] * D.BONUS[D.SIEGE]["b"] / 100, s[1])
	for u in _around(s[2], s[3], s[5], war[s[1]]):
		_hurt(u, s[4] * D.BONUS[D.SIEGE].get(u.k, 100) / 100, s[1])

func _build(u: Unit) -> void:
	var b: Bld = bd.get(u.tgt)
	if b == null or b.o != u.o or (b.done and b.hp >= b.mhp): _next_job(u, b); return
	if not _reach_bld(u, b, 800): return
	var dx := b.mx() - u.x; var dy := b.my() - u.y; var d := maxi(1, isqrt(dx * dx + dy * dy))
	u.fx = dx * FP / d; u.fy = dy * FP / d
	u.anim = A_WORK
	var i := b.workers.find(u.id)
	var part := 100 if i <= 0 else (60 if i < 4 else 35)
	part = part * (100 + bonus(u.o, "build")) / 100 * pace / 100
	if not b.done:
		var tot: int = D.BLDS[b.t].time * 100
		b.prog += part
		b.hp = mini(b.mhp, b.hp + maxi(1, b.mhp * part / tot))
		if b.prog >= tot:
			_bld_done(b); b.hp = b.mhp
			for id in b.workers.duplicate():
				if ud.has(id): _next_job(ud[id], b)
	elif tick - b.hit > 40 and tick % 2 == 0: b.hp = mini(b.mhp, b.hp + maxi(1, b.mhp / 400))

func _next_job(u: Unit, b: Bld) -> void:
	_order(u, IDLE)
	if b and b.o == u.o and b.done and D.BLDS[b.t].slots > 0 and _assign(u, b): return
	for e in blds:
		if e.o == u.o and not e.done and _rect_dist2(e, u.x, u.y) < 200 * FP * FP:
			_order(u, BUILD, e.id); e.workers.append(u.id); return
	u.idle = 25

## Idle citizens look for work after a few seconds, starting with what earns least
func _auto_job(u: Unit) -> void:
	if nats[u.o].alarm: return
	var best: Bld = null; var bs := 1 << 40
	var N := nats[u.o]
	for b in blds:
		if b.o != u.o or not b.done or b.workers.size() >= slots_of(b): continue
		var r: int = {D.FARM: FOOD_, D.CAMP: TIMBER_, D.MINE: METAL_, D.UNIV: D.KNOW}.get(b.t, -1)
		if r < 0 or N.raw[r] >= N.cap * 100: continue
		var dx := (b.mx() - u.x) / FP; var dy := (b.my() - u.y) / FP
		if dx * dx + dy * dy > 900: continue
		var sc := dx * dx + dy * dy + N.raw[r] / 100 * (5 if r == FOOD_ else 8)
		if sc < bs: bs = sc; best = b
	if best: _assign(u, best)

func _work(u: Unit) -> void:
	var b: Bld = bd.get(u.tgt)
	if b == null or b.o != u.o: _order(u, IDLE); return
	if u.anim == A_WORK: return
	var i := b.workers.find(u.id)
	if i < 0: _order(u, IDLE); return
	if b.t == D.UNIV:
		if _reach_bld(u, b, 700): u.inb = b.id; u.anim = A_WORK; u.x = b.mx(); u.y = b.my()
		return
	var tx := 0; var ty := 0
	if b.t == D.FARM: tx = b.mx() + (u.id % 3 - 1) * 500; ty = b.my() + 300
	else:
		if i * 2 + 1 >= b.spots.size(): _order(u, IDLE); return
		tx = b.spots[i * 2]; ty = b.spots[i * 2 + 1]
		if b.t == D.CAMP or b.t == D.MINE:
			if blocked(tx / FP, ty / FP): _find_spots(b)
	if _go(u, tx, ty):
		u.anim = A_WORK
		if b.t != D.FARM: # face the tree or rock
			u.fx = signi(tx % FP - 512) * FP; u.fy = signi(ty % FP - 512) * FP
			if u.fx == 0 and u.fy == 0: u.fy = FP

func _trade_route(u: Unit) -> void:
	var a := city_near(u.o, u.x, u.y, 200)
	if a == null: return
	var best: Bld = null; var bs := -1
	for b in blds:
		if b.id == a.id or not b.done or b.broken or not (b.t == D.CITY and (b.o == u.o or allied(u.o, b.o))): continue
		var n := 0
		for v in units:
			if v.k == D.CARAVAN and v.o == u.o and v.ord == TRADE and v.tb == b.id: n += 1
		var sc := maxi(1, trade_value(a, b) * 10 / (1 + n * 2))
		if sc > bs: bs = sc; best = b
	if best == null: # a single city trades with its own market
		for b in blds:
			if b.o == u.o and b.t == D.MARKET and b.done: best = b
	if best:
		_order(u, TRADE); u.ta = a.id; u.tb = best.id

func trade_value(a: Bld, b: Bld) -> int:
	var dx := (a.mx() - b.mx()) / FP; var dy := (a.my() - b.my()) / FP
	return 7 + isqrt(dx * dx + dy * dy) / 3 + (6 if a.o != b.o else 0)

# ================================================================ buildings
func _bld(b: Bld) -> void:
	if b.hp <= 0: return
	if b.assim > 0:
		b.assim -= 1
		if b.assim == 0: terr_dirty = true
		return
	if not b.done: return
	if not b.queue.is_empty() and not b.broken:
		var q: Array = b.queue[0]
		q[2] -= pace
		if q[2] <= 0:
			var N := nats[b.o]
			_unqueue(b, 0, false)
			if q[0] == 0:
				var c := _edge_cell(b, b.rx if b.rx >= 0 else b.mx(), b.ry if b.rx >= 0 else b.my() + 9 * FP)
				var u := _add_unit(b.o, q[1], c.x * FP + 512, c.y * FP + 512)
				events.append(["trained", u.id, b.o, q[1]])
				if b.rx >= 0:
					if b.rt > 0 and (bd.has(b.rt) or ud.has(b.rt)): _cmd_target(b.o, [u.id], b.rt)
					else:
						_order(u, MOVE if u.k in [D.CIT, D.SCOUT, D.CARAVAN, D.SUPPLY] else AMOVE); u.ax = b.rx; u.ay = b.ry
				elif u.k == D.CIT: u.idle = 30
			else:
				var id: String = D.TECHS.keys()[q[1]]
				N.tech[id] += 1
				var old: Array = N.stat.map(func(s): return s[0])
				_refresh(N)
				for u in units:
					if u.o == b.o and N.stat[u.k][0] != u.mhp:
						u.hp = maxi(1, u.hp * N.stat[u.k][0] / u.mhp); u.mhp = N.stat[u.k][0]
				if id == "age":
					for e in blds:
						if e.o == b.o: _rescale(e)
				if id in ["civ", "tax"]: terr_dirty = true
				events.append(["tech", b.o, id, N.tech[id]])
	if b.t == D.CITY:
		if tick % 20 == b.id % 20: _city_care(b)
		if b.broken: _try_capture(b); return
	if b.cd > 0: b.cd -= 1
	if (b.t == D.CITY or b.t == D.TOWER or b.t == D.FORT) and b.cd == 0 and (tick + b.id) % 3 == 0 and war[b.o] != 0:
		var r := (7 if b.t == D.CITY else 9) * FP
		var e := _nearest(b.mx(), b.my(), r + b.s * 512, war[b.o], null)
		if e:
			b.cd = 18 if b.t == D.TOWER else 14
			var a := 14 + nats[b.o].age * 6 + mini(b.gar.size(), 15) * (2 + nats[b.o].age / 2)
			if b.t == D.FORT: a = a * 3 / 2
			events.append(["bshot", b.id, e.id])
			_hurt(e, a, b.o)

func _city_care(b: Bld) -> void:
	if tick - b.hit > 150 and b.hp < b.mhp:
		b.hp = mini(b.mhp, b.hp + b.mhp / 60)
		if b.broken and b.hp > b.mhp / 5: b.broken = false
	if b.lvl < 2:
		var kinds := {}; var n := 0
		for e in blds:
			if e.city == b.id and e.done: kinds[e.t] = 1; n += 1
		var up := (b.lvl == 0 and n >= 6 and kinds.size() >= 4 and nats[b.o].age >= 1) or (b.lvl == 1 and n >= 11 and kinds.size() >= 7 and nats[b.o].age >= 3)
		if up:
			b.lvl += 1; _rescale(b); b.hp = mini(b.mhp, b.hp + b.mhp / 5); terr_dirty = true
			events.append(["grew", b.id, b.o, b.lvl])

func _try_capture(b: Bld) -> void:
	if tick % 5 != 0: return
	var r := b.s * 512 + 2 * FP
	var by := -1
	for u in _around(b.mx(), b.my(), r + 700, 0xffff):
		if u.o == b.o or allied(u.o, b.o):
			if u.k in [D.INF, D.RNG, D.CAV]: return # still defended
		elif (u.k == D.INF or u.k == D.GENERAL) and at_war(u.o, b.o) and by < 0: by = u.o
	if by >= 0: _capture(b, by)

func _capture(b: Bld, by: int) -> void:
	var old := b.o
	_eject(b)
	_flip(b, by)
	b.broken = false; b.hp = b.mhp * 35 / 100; b.assim = 300
	b.hit = tick
	nats[by].taken += 1
	for e in blds:
		if e.city == b.id and e.o == old:
			if D.BLDS[e.t].has("tot"):
				if e.t == D.LIBRARY or nats[by].bc[e.t] > 0: e.hp = 0; _t_dead = true
				else: _flip(e, by)
			else: _flip(e, by)
	var was_cap := b.capital
	if was_cap:
		if by == b.first: nats[by].cap_t = 0
		else:
			b.capital = false
			nats[old].cap_t = tick + 1200
	if b.first == by and not blds.any(func(q): return q.o == by and q.capital): b.capital = true; nats[by].cap_t = 0
	terr_dirty = true
	_refresh(nats[old]); _refresh(nats[by])
	events.append(["captured", b.id, old, by, was_cap])
	if not blds.any(func(q): return q.o == old and q.t == D.CITY and q.done): _eliminate(old, by, "conquered")

func _flip(b: Bld, by: int) -> void:
	while not b.queue.is_empty(): _unqueue(b, 0, false)
	for id in b.workers.duplicate():
		if ud.has(id): _order(ud[id], IDLE)
	b.workers = PackedInt32Array()
	_eject(b)
	nats[b.o].bc[b.t] -= 1; nats[by].bc[b.t] += 1
	b.o = by; b.rx = -1; b.rt = 0
	_rescale(b)

func _eject(b: Bld) -> void:
	for id in b.gar.duplicate():
		if ud.has(id):
			var u: Unit = ud[id]
			var c := _edge_cell(b, b.mx() + (u.id % 7 - 3) * 2 * FP, b.my() + (u.id % 5 - 2) * 3 * FP)
			_order(u, IDLE)
			u.x = c.x * FP + 512; u.y = c.y * FP + 512; u.px = u.x; u.py = u.y; u.hx = u.x; u.hy = u.y
	b.gar = PackedInt32Array()

func _attrition() -> void:
	for u in units:
		if u.k in [D.CIT, D.SCOUT, D.CARAVAN, D.SUPPLY] or u.inb > 0 or u.hp <= 0: continue
		var t := terr_at(u.x / FP, u.y / FP)
		if t == 255 or not at_war(u.o, t) or nats[t].tech.attr == 0: continue
		var safe := false
		for g in wagons:
			if g.hp > 0 and allied(u.o, g.o) and (g.x - u.x) * (g.x - u.x) + (g.y - u.y) * (g.y - u.y) < 81 * FP * FP: safe = true; break
		if safe: continue
		var d: int = u.mhp * (1 + nats[t].tech.attr) / 80
		if has_wonder(t, 2): d = d * 3 / 2
		d = d * (100 - bonus(u.o, "attrres")) / 100
		u.hp -= maxi(1, d)
		if u.hp <= 0: _t_dead = true; nats[u.o].lost += 1

func _sweep() -> void:
	_t_dead = false
	var keep: Array[Unit] = []
	for u in units:
		if u.hp > 0: keep.append(u); continue
		if u.ord == WORK or u.ord == BUILD or u.inb > 0: _order(u, IDLE)
		nats[u.o].uc[u.k] -= 1; nats[u.o].pop -= D.UNITS[u.k].pop
		ud.erase(u.id)
		events.append(["die", u.id, u.o, u.k, u.x, u.y, u.fx, u.fy])
	units = keep
	var kb: Array[Bld] = []
	for b in blds:
		if b.hp > 0: kb.append(b); continue
		_eject(b)
		for id in b.workers.duplicate():
			if ud.has(id): _order(ud[id], IDLE)
		while not b.queue.is_empty(): _unqueue(b, 0, false)
		nats[b.o].bc[b.t] -= 1
		bd.erase(b.id)
		for y in b.s:
			for x in b.s:
				occ[(b.cy + y) * w + b.cx + x] = 0
				grid.set_point_solid(Vector2i(b.cx + x, b.cy + y), false)
		if b.t == D.FORT or b.t == D.TEMPLE or D.is_wonder(b.t): terr_dirty = true
		events.append(["fall", b.id, b.o, b.t, b.mx(), b.my(), b.s])
	var changed := kb.size() != blds.size()
	blds = kb
	if changed:
		for N in nats: _refresh(N)

# ================================================================ economy and victory
func _economy() -> void:
	var raw := []
	for N in nats: raw.append(PackedInt32Array([0, 0, 0, 0, 0, 0]))
	var mills := {}
	for b in blds:
		if b.done and (b.t == D.GRANARY or b.t == D.SAWMILL or b.t == D.SMELTER): mills[b.city * 100 + b.t] = 1
	for b in blds:
		if not b.done: continue
		var s := D.BLDS[b.t].slots as int
		if s > 0:
			var n := 0
			for id in b.workers:
				if ud.has(id) and ud[id].anim == A_WORK: n += 1
			if n == 0: continue
			var N := nats[b.o]
			match b.t:
				D.FARM: raw[b.o][0] += n * 10 * (100 + N.tech.food * 20 + (20 if mills.has(b.city * 100 + D.GRANARY) else 0) + bonus(b.o, "food") + (20 if has_wonder(b.o, 0) else 0))
				D.CAMP: raw[b.o][1] += n * 10 * (100 + N.tech.timber * 20 + (20 if mills.has(b.city * 100 + D.SAWMILL) else 0))
				D.MINE: raw[b.o][2] += n * 10 * (100 + N.tech.metal * 20 + (20 if mills.has(b.city * 100 + D.SMELTER) else 0))
				D.UNIV: raw[b.o][4] += n * 8 * (100 + bonus(b.o, "know") + (30 if has_wonder(b.o, 1) else 0))
		elif b.t == D.OILWELL: raw[b.o][5] += 3000 * (150 if has_wonder(b.o, 5) else 100) / 100
		elif b.t == D.CITY and b.assim == 0: raw[b.o][3] += 500 + 300 * b.lvl; raw[b.o][0] += 500; raw[b.o][1] += 500
	for u in units:
		if u.k == D.CARAVAN and u.ord == TRADE and bd.has(u.ta) and bd.has(u.tb): raw[u.o][3] += trade_value(bd[u.ta], bd[u.tb]) * 100
	for N in nats:
		if not N.alive: continue
		var R: PackedInt32Array = raw[N.id]
		R[3] += N.terr * 100 * 100 / land * (3 + 2 * N.tech.tax) / 10
		for q in goods:
			if terr_at(q[1], q[2]) == N.id: R[D.GOODS[q[0]].res] += D.GOODS[q[0]].amt * 100
		R[3] = R[3] * (100 + bonus(N.id, "wealth") + (30 if has_wonder(N.id, 3) else 0)) / 100
		if N.cpu and N.diff != 1:
			var f: int = [80, 100, 115, 140][N.diff]
			for i in 6: R[i] = R[i] * f / 100
		N.raw = R
		for i in 6:
			N.rate[i] = mini(R[i], N.cap * 100)
			N.res[i] += N.rate[i] / 3 * pace / 100
			if i != 3: N.price[i] += signi([100, 100, 110, 100, 100, 130][i] - N.price[i]) if tick % 50 == 0 else 0
	var n := nats.size()
	for k in notices.keys():
		if notices[k] <= tick:
			notices.erase(k); _set_dip(k / n, k % n, WAR)
	for k in offers.keys():
		if offers[k][1] <= tick: offers.erase(k)

func score(o: int) -> int:
	var N := nats[o]
	var s: int = N.terr * 1000 / land + N.age * 100 + lib_levels(o) * 20 + N.kills * 3 + N.taken * 120 + N.pts * 60
	for k in D.LINES: s += N.uc[k] * 6
	s += N.uc[D.CIT] * 4 + N.bc[D.CITY] * 60
	return s

func _eliminate(o: int, by: int, how: String) -> void:
	var N := nats[o]
	if not N.alive: return
	N.alive = false
	N.rank = 1
	for q in nats:
		if q.alive: N.rank += 1
	for u in units:
		if u.o == o: u.hp = 0
	for b in blds:
		if b.o == o: b.hp = 0
	_t_dead = true; terr_dirty = true
	events.append(["out", o, by, how])
	_sweep()

func wonder_pts(o: int) -> int:
	var p := 0
	for b in blds:
		if D.is_wonder(b.t) and b.done and b.o == o: p += D.WONDER_PTS[b.t - D.W0]
	return p

func _check_win() -> void:
	for N in nats:
		N.pts = wonder_pts(N.id)
		if N.alive and N.cap_t > 0 and tick >= N.cap_t: _eliminate(N.id, -1, "capital")
	var alive := []
	for N in nats:
		if N.alive: alive.append(N.id)
	if nats.size() < 2: return
	var one := true
	for a in alive:
		for b in alive:
			if not allied(a, b): one = false
	if alive.is_empty() or one:
		_win(alive, "conquest"); return
	# sides: a nation plus everyone allied with it
	var top := -1; var best := 0; var wt := -1; var wbest := 0; var second := 0
	for a in alive:
		var t := 0; var p := 0
		for b in alive:
			if allied(a, b): t += nats[b].terr; p += nats[b].pts
		if t > best: best = t; top = a
		if p > wbest: wbest = p; wt = a
	for a in alive:
		if wt >= 0 and not allied(a, wt): second = maxi(second, nats[a].pts)
	if best * 100 >= land * 70:
		if land_team != top: land_team = top; land_t = tick + 600; events.append(["count", top, "land", land_t])
		elif tick >= land_t: _win(_side(top), "territory"); return
	else:
		if land_team >= 0: events.append(["count", land_team, "stop", 0])
		land_team = -1
	if wt >= 0 and wbest - second >= 6:
		if won_team != wt: won_team = wt; won_t = tick + 1800; events.append(["count", wt, "wonder", won_t])
		elif tick >= won_t: _win(_side(wt), "wonders"); return
	else:
		if won_team >= 0: events.append(["count", won_team, "stop", 0])
		won_team = -1

func _side(a: int) -> Array:
	var s := []
	for i in nats.size():
		if allied(a, i): s.append(i)
	return s

func _win(who: Array, how: String) -> void:
	over = true; win_how = how
	if cfg.mode == 1 and not who.is_empty(): who = _side(who[0]) # fallen team mates share the win
	winners = PackedInt32Array(who)
	for i in who: nats[i].rank = 1
	events.append(["over", winners, how])

# ================================================================ state
func digest() -> int:
	var h := tick
	for u in units: h = (h * 31 + u.x * 7 + u.y * 13 + u.hp * 3 + u.ord) & 0x3fffffffffff
	for b in blds: h = (h * 31 + b.hp + b.prog + b.o * 5) & 0x3fffffffffff
	for N in nats:
		for i in 6: h = (h * 31 + N.res[i]) & 0x3fffffffffff
	return h

const S_FIELDS := ["cfg", "w", "tick", "pace", "cells", "occ", "nob", "goods", "oils", "starts", "next_id", "dip", "offers", "notices", "tw", "terr", "terr_dirty", "land", "shots", "over", "winners", "win_how", "land_t", "land_team", "won_t", "won_team", "pathq", "truce"]

func save() -> PackedByteArray:
	var d := {}
	for f in S_FIELDS: d[f] = get(f)
	d.u = units.map(func(o): return Unit.F.map(func(f): return o.get(f)))
	d.b = blds.map(func(o): return Bld.F.map(func(f): return o.get(f)))
	d.n = nats.map(func(o): return Nation.F.map(func(f): return o.get(f)))
	d.wg = wagons.map(func(g): return g.id)
	return var_to_bytes(d).compress(FileAccess.COMPRESSION_GZIP)

static func restore(bytes: PackedByteArray) -> Sim:
	var raw := bytes.decompress_dynamic(20000000, FileAccess.COMPRESSION_GZIP)
	var d = bytes_to_var(raw)
	if not d is Dictionary or not d.has("u"): return null
	var s := Sim.new()
	for f in S_FIELDS: s.set(f, d[f])
	for a in d.n:
		var o := Nation.new()
		for i in a.size(): o.set(Nation.F[i], a[i])
		s.nats.append(o)
	for a in d.b:
		var o := Bld.new()
		for i in a.size(): o.set(Bld.F[i], a[i])
		s.blds.append(o); s.bd[o.id] = o
	for a in d.u:
		var o := Unit.new()
		for i in a.size(): o.set(Unit.F[i], a[i])
		s.units.append(o); s.ud[o.id] = o
	for id in d.wg:
		if s.ud.has(id): s.wagons.append(s.ud[id])
	s._init_grid(); s._masks()
	return s
