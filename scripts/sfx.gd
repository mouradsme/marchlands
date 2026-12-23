extends Node
## Sound effects and music. Sounds missing from assets/audio are skipped silently.

var streams := {}
var players: Array[AudioStreamPlayer] = []
var last := {}
var music: AudioStreamPlayer
var idx := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new(); add_child(p); players.append(p)
	music = AudioStreamPlayer.new(); add_child(music)
	var d := DirAccess.open("res://assets/audio")
	if d:
		for f in d.get_files():
			var n := f.trim_suffix(".import").trim_suffix(".remap")
			if n.ends_with(".wav") or n.ends_with(".ogg"): streams[n.get_basename()] = load("res://assets/audio/" + n)
	if streams.has("music"): streams.music.loop = true
	set_music(true)

func play(name: String, vol := 1.0, min_gap := 0.05) -> void:
	if not streams.has(name) or App.sound <= 0.01: return
	var now := Time.get_ticks_msec()
	if now - last.get(name, -9999) < min_gap * 1000: return
	last[name] = now
	var p := players[idx]; idx = (idx + 1) % players.size()
	p.stream = streams[name]; p.volume_db = linear_to_db(clampf(vol * App.sound, 0.001, 1.0)); p.pitch_scale = randf_range(0.94, 1.06); p.play()

func set_music(on: bool) -> void:
	if not streams.has("music"): return
	music.volume_db = linear_to_db(maxf(App.music * 0.6, 0.0001))
	if on and App.music > 0.01:
		if not music.playing:
			music.stream = streams["music"]; music.play()
	else: music.stop()
