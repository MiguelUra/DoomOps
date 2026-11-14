extends SceneTree
## Vuelca los sprites procedurales a PNG (x8) para revisarlos de cerca.

func _initialize() -> void:
	var P := load("res://scripts/procgen.gd")
	var out := OS.get_environment("PWD") + "/shots/"
	for name in ["marine_texture", "enemy_texture", "gun_texture", "ads_texture",
			"smg_texture", "smg_ads_texture"]:
		var tex: Texture2D = P.call(name)
		var img := tex.get_image()
		img.resize(img.get_width() * 6, img.get_height() * 6, Image.INTERPOLATE_NEAREST)
		var err := img.save_png(out + name + ".png")
		print("[sprite] ", name, " ", img.get_size(), " err=", err)
	quit()