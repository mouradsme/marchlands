extends Node
## Settings and things shared by every screen.

signal style_changed
const SAVE := "user://settings.cfg"
const MATCH_SAVE := "user://match.sav"
var quality := 1            # 0 low, 1 medium, 2 high
var cycling := false        # picture style: 8-bit color cycling
var sound := 0.8
var music := 0.5
var player_name := "Player"
var nation := 0
var touch := false
var hints := true
var match_cfg := {}         # what the game scene should start
var resume := false

func _ready() -> void:
	var c := ConfigFile.new()
	touch = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	var n := OS.get_environment("USERNAME")
	if n != "" and n.length() <= 12: player_name = n
	if OS.has_feature("mobile"): quality = 0; player_name = "Commander"
	if c.load(SAVE) == OK:
		quality = c.get_value("s", "quality", quality); cycling = c.get_value("s", "cycling", false); sound = c.get_value("s", "sound", sound); music = c.get_value("s", "music", music)
		player_name = c.get_value("s", "name", player_name); nation = c.get_value("s", "nation", nation); hints = c.get_value("s", "hints", true)
	get_viewport().size_changed.connect(apply)
	apply(); _demo()

func save() -> void:
	var c := ConfigFile.new()
	c.set_value("s", "quality", quality); c.set_value("s", "cycling", cycling); c.set_value("s", "sound", sound); c.set_value("s", "music", music)
	c.set_value("s", "name", player_name); c.set_value("s", "nation", nation); c.set_value("s", "hints", hints)
	c.save(SAVE)

func apply() -> void:
	var vp := get_viewport()
	vp.scaling_3d_scale = 1.0 / pixel() if cycling else [0.67, 0.85, 1.0][quality]
	vp.msaa_3d = Viewport.MSAA_2X if quality == 2 and not cycling else Viewport.MSAA_DISABLED
	Engine.max_fps = 60 if quality > 0 else 45

## Size of one drawn pixel in the color-cycling style: about 360 rows on any screen
func pixel() -> int:
	return maxi(1, roundi(get_window().size.y / 360.0))

func set_cycling(on: bool) -> void:
	cycling = on; apply(); save(); style_changed.emit()

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch: touch = true

func toggle_fullscreen() -> void:
	var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)

## Start-up check for exported builds: -- demo shot=C:/path/file.png  (starts a match, saves a picture, quits)
func _demo() -> void:
	var a := OS.get_cmdline_user_args()
	if not a.has("demo"): return
	await get_tree().create_timer(1.0).timeout
	cycling = a.has("cycling"); apply()
	get_tree().current_scene.solo(); get_tree().current_scene._start()
	await get_tree().create_timer(12.0).timeout
	print("demo: sounds %d, tick %d, fps %d" % [Sfx.streams.size(), get_tree().current_scene.sim.tick, Engine.get_frames_per_second()])
	for q in a:
		if q.begins_with("shot="): get_viewport().get_texture().get_image().save_png(q.trim_prefix("shot="))
	get_tree().quit()
