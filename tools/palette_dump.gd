extends SceneTree
## Prints the fixed colors of the color-cycling style for make_palette.py
func _init() -> void:
	var out := {}
	for B in View.BIOME:
		for r in ColorCycle.ramps(Color(B[8]), Color(B[9]), Color(B[3]), Defs.COLORS):
			for c in r: out[c.to_html(false)] = 1
	print("PAL ", ",".join(out.keys())); quit()
