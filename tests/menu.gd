extends Node
## Screens of the menu: -- s=main,solo,multi,settings,help
func _ready() -> void:
	var list := "main,solo,multi,settings"
	for q in OS.get_cmdline_user_args(): list = q.trim_prefix("s=")
	var m = load("res://scenes/main.tscn").instantiate(); add_child(m)
	for s in list.split(","):
		m.call(s)
		if s == "solo":
			for i in 3: m._add_cpu()
			m.opt.mode = 1; m.setup()
		for i in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://shots/m_%s.png" % s)
	get_tree().quit()
