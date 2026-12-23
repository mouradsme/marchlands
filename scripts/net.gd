extends Node
## Multiplayer lobby and lockstep transport (filled in later)
signal lobby_changed
signal status(msg: String, bad: bool)
signal turn(tick: int, cmds: Array)
signal got_state(bytes: PackedByteArray)
signal ended(reason: String)
var active := false
var is_host := false
var seat := 0
func send_cmd(_c: Array) -> void: pass
func send_turn(_t: int, _c: Array) -> void: pass
func send_digest(_t: int, _h: int) -> void: pass
func leave() -> void: pass

func game_ready(_g) -> void: pass
