extends Node
## Multiplayer: lobby, LAN discovery and lockstep transport over ENet.
## The host orders every command into a tick and sends that tick to everyone, so all devices run the same simulation.
## Only commands travel; if a device drifts, the host sends it the full state again.

signal lobby_changed
signal status(msg: String, bad: bool)
signal start_match(cfg: Dictionary)
signal turn(tick: int, cmds: Array)
signal got_state(bytes: PackedByteArray)
signal ended(reason: String)

const PORT := 7790
const BEACON := 7791              # joiners listen here
const QUERY := 7792               # hosts listen here
const TAG := "MARCH1"
const ABC := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
var active := false
var is_host := false
var in_match := false
var players := []
var opt := {map = 0, biome = 0, mode = 0, pace = 1, reveal = 0}
var seats := {}                   # host: peer -> nation index
var waiting := {}                 # host: peers still loading
var go := false
var game: Game
var digests := {}
var resync := {}                  # host: peer -> last time a state was sent
var want_state := []
var found := {}
var found_cb: Callable
var _found_t := {}
var _scan: PacketPeerUDP
var _query: PacketPeerUDP
var _beacon: PacketPeerUDP
var _t := 0.0
var _join_t := -1.0
var _hello := {}
var _me := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_peer_in); multiplayer.peer_disconnected.connect(_peer_out)
	multiplayer.connected_to_server.connect(func(): _join_t = -1; _rpc_hello.rpc_id(1, Defs.VERSION, _me.name, _me.nation))
	multiplayer.connection_failed.connect(func(): leave(); status.emit("Could not reach that host. Check the code and that both devices share a network.", true))
	multiplayer.server_disconnected.connect(func(): var was := active; leave(); if was: ended.emit("The host left the match."))

func my_id() -> int: return multiplayer.get_unique_id() if active and multiplayer.multiplayer_peer else 1

# ---------------------------------------------------------------- opening and joining
func host(nm: String, nation: int) -> String:
	leave()
	var p := ENetMultiplayerPeer.new()
	if p.create_server(PORT, 7) != OK: return "Port %d is in use. Is another match already open on this device?" % PORT
	multiplayer.multiplayer_peer = p; active = true; is_host = true
	players = [{name = nm, nation = nation, team = 0, color = 0, cpu = false, diff = 1, peer = 1}]
	opt = {map = 0, biome = 0, mode = 0, pace = 1, reveal = 0}
	_query = PacketPeerUDP.new(); _query.bind(QUERY)
	_beacon = PacketPeerUDP.new(); _beacon.set_broadcast_enabled(true)
	return ""

func join(t: String, nm: String, nation: int) -> String:
	leave()
	t = t.strip_edges()
	var ip := t; var port := PORT
	if not t.contains("."):
		ip = decode(t)
		if ip == "": return "That code is not valid. Codes have seven letters and digits."
	elif t.count(":") == 1: port = int(t.get_slice(":", 1)); ip = t.get_slice(":", 0)
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, port) != OK: return "That address is not valid."
	multiplayer.multiplayer_peer = p; active = true; is_host = false; _me = {name = nm, nation = nation}; _join_t = 0.0
	return ""

func leave() -> void:
	if multiplayer.multiplayer_peer and active: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	active = false; is_host = false; in_match = false; go = false; game = null; players = []; seats = {}; waiting = {}; digests = {}; want_state = []; _hello = {}; _join_t = -1
	for u in [_query, _beacon]:
		if u: u.close()
	_query = null; _beacon = null; search(false)

static func local_ip() -> String:
	var best := ""
	for a in IP.get_local_addresses():
		if a.begins_with("192.168."): return a
		if a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32)): best = a
	return best if best != "" else "127.0.0.1"

static func encode(ip: String) -> String:
	var n := 0
	for q in ip.split("."): n = n * 256 + int(q)
	var s := ""
	for i in 7: s = ABC[n % 32] + s; n /= 32
	return s

static func decode(c: String) -> String:
	c = c.to_upper().replace("O", "0").replace("I", "1").replace("L", "1").replace(" ", "").replace("-", "")
	if c.length() != 7: return ""
	var n := 0
	for ch in c:
		var i := ABC.find(ch)
		if i < 0: return ""
		n = n * 32 + i
	if n > 0xFFFFFFFF: return ""
	return "%d.%d.%d.%d" % [n >> 24 & 255, n >> 16 & 255, n >> 8 & 255, n & 255]

func join_text() -> String:
	var ip := local_ip()
	return "Room code %s   (address %s)" % [encode(ip), ip]

func search(on: bool) -> void:
	if on and _scan == null:
		_scan = PacketPeerUDP.new(); _scan.set_broadcast_enabled(true)
		if _scan.bind(BEACON) != OK: _scan.bind(0)
		found = {}; _found_t = {}; _t = 1.0
	elif not on and _scan: _scan.close(); _scan = null; found_cb = Callable()

func _process(delta: float) -> void:
	_t += delta
	if _join_t >= 0:
		_join_t += delta
		if _join_t > 8.0: leave(); status.emit("No answer from that host.", true)
	if _query and not in_match:
		var msg := "%s|%s|%d" % [TAG, players[0].name if players else "", players.size()]
		while _query.get_available_packet_count() > 0:
			if _query.get_packet().get_string_from_utf8() == TAG + "?":
				_query.set_dest_address(_query.get_packet_ip(), _query.get_packet_port()); _query.put_packet(msg.to_utf8_buffer())
		if _t > 1.0:
			for a in ["255.255.255.255", "127.0.0.1"]: _beacon.set_dest_address(a, BEACON); _beacon.put_packet(msg.to_utf8_buffer())
	if _scan:
		var ch := false
		while _scan.get_available_packet_count() > 0:
			var s := _scan.get_packet().get_string_from_utf8().split("|"); var ip := _scan.get_packet_ip()
			if s.size() == 3 and s[0] == TAG and ip != "":
				var tx := "%s, %d in the lobby" % [s[1].substr(0, 12), int(s[2])]
				if found.get(ip) != tx: found[ip] = tx; ch = true
				_found_t[ip] = Time.get_ticks_msec()
		if _t > 1.0:
			for a in ["255.255.255.255", "127.0.0.1"]: _scan.set_dest_address(a, QUERY); _scan.put_packet((TAG + "?").to_utf8_buffer())
			for ip in found.keys():
				if Time.get_ticks_msec() - _found_t[ip] > 5000: found.erase(ip); ch = true
			if found.size() > 1 and found.has("127.0.0.1"): found.erase("127.0.0.1"); _found_t["127.0.0.1"] = 0; ch = true
		if ch and found_cb.is_valid(): found_cb.call(found)
	if _t > 1.0: _t = 0.0
	if is_host:
		for p in _hello.keys():
			_hello[p] += delta
			if _hello[p] > 6.0: _hello.erase(p); multiplayer.multiplayer_peer.disconnect_peer(p)
		for p in waiting.keys():
			waiting[p] += delta
			if waiting[p] > 45.0: waiting.erase(p); multiplayer.multiplayer_peer.disconnect_peer(p)
		if in_match and game and waiting.is_empty(): go = true

# ---------------------------------------------------------------- lobby
func _peer_in(id: int) -> void:
	if is_host: _hello[id] = 0.0

func _peer_out(id: int) -> void:
	if not is_host: return
	_hello.erase(id); waiting.erase(id)
	if in_match:
		if seats.has(id) and game: game.pending.append([seats[id], Sim.C_CPU])
		seats.erase(id)
	else:
		players = players.filter(func(p): return p.peer != id); _push()

@rpc("any_peer", "call_remote", "reliable")
func _rpc_hello(ver: int, nm: String, nation: int) -> void:
	if not is_host: return
	var id := multiplayer.get_remote_sender_id()
	if not _hello.has(id): return
	_hello.erase(id)
	var why := ""
	if ver != Defs.VERSION: why = "The host runs a different version of the game."
	elif in_match: why = "That match has already started."
	elif players.size() >= 8:
		var c := players.filter(func(p): return p.cpu)
		if c.is_empty(): why = "That lobby is full."
		else: players.erase(c[-1])
	if why != "":
		_rpc_bye.rpc_id(id, why); await get_tree().create_timer(.5).timeout
		if active and is_host and id in multiplayer.get_peers(): multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	var cols := players.map(func(p): return p.color)
	players.append({name = _clean(nm), nation = clampi(nation, 0, 7), team = players.size() % 2, color = range(8).filter(func(c): return not cols.has(c))[0], cpu = false, diff = 1, peer = id})
	_push()

static func _clean(s: String) -> String:
	s = s.strip_escapes().strip_edges().substr(0, 12)
	return s if s != "" else "Player"

func _push() -> void:
	for p in players:
		if not p.cpu and p.peer != 1: _rpc_lobby.rpc_id(p.peer, players, opt)
	lobby_changed.emit()

func set_lobby(p: Array, o: Dictionary) -> void:
	players = p; opt = o
	for q in players:
		if not q.cpu and q.peer != 1: _rpc_lobby.rpc_id(q.peer, players, opt)

@rpc("authority", "call_remote", "reliable")
func _rpc_lobby(p: Array, o: Dictionary) -> void: players = p; opt = o; lobby_changed.emit()

@rpc("authority", "call_remote", "reliable")
func _rpc_bye(why: String) -> void: leave(); ended.emit(why); status.emit(why, true)

func ask_edit(key: String, val: int) -> void: _rpc_edit.rpc_id(1, key, val)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_edit(key: String, val: int) -> void:
	if not is_host or in_match or not key in ["nation", "team", "color"]: return
	var id := multiplayer.get_remote_sender_id()
	for p in players:
		if p.peer == id and not p.cpu:
			val = clampi(val, 0, 3 if key == "team" else 7)
			if key == "color" and players.any(func(q): return q.color == val): return
			p[key] = val
	_push()

func start(cfg: Dictionary) -> void:
	in_match = true; go = false; seats = {}; waiting = {}; digests = {}
	for i in players.size():
		if not players[i].cpu: seats[players[i].peer] = i
	for id in seats:
		var c := cfg.duplicate(true); c.me = seats[id]
		if id == 1: start_match.emit.call_deferred(c)
		else: waiting[id] = 0.0; _rpc_start.rpc_id(id, c)

@rpc("authority", "call_remote", "reliable")
func _rpc_start(c: Dictionary) -> void: in_match = true; start_match.emit(c)

# ---------------------------------------------------------------- match
func game_ready(g) -> void:
	game = g
	if not is_host: _rpc_ready.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_ready() -> void: waiting.erase(multiplayer.get_remote_sender_id())

func send_cmd(c: Array) -> void: _rpc_cmd.rpc_id(1, c)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_cmd(c: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host or game == null or not seats.has(id) or c.size() < 2: return
	c[0] = seats[id]
	if Sim.valid(c) and c[1] != Sim.C_CPU and game.pending.size() < 600: game.pending.append(c)

func send_turn(t: int, c: Array) -> void:
	for id in seats:
		if id == 1: continue
		if want_state.has(id): _rpc_state.rpc_id(id, game.sim.save()); want_state.erase(id)
		_rpc_turn.rpc_id(id, t, c)

@rpc("authority", "call_remote", "reliable")
func _rpc_turn(t: int, c: Array) -> void: turn.emit(t, c)

@rpc("authority", "call_remote", "reliable")
func _rpc_state(b: PackedByteArray) -> void: got_state.emit(b)

func send_digest(t: int, h: int) -> void:
	if is_host:
		digests[t] = h; digests.erase(t - 1000)
	else: _rpc_digest.rpc_id(1, t, h)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_digest(t: int, h: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host or not seats.has(id) or not digests.has(t) or digests[t] == h: return
	if Time.get_ticks_msec() - resync.get(id, -99999) < 6000: return
	resync[id] = Time.get_ticks_msec(); want_state.append(id); print("resync peer at tick ", t)
