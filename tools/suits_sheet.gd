extends SceneTree
# Лист брони: godot --headless -s res://tools/suits_sheet.gd -- /путь.png
func _init() -> void:
	var H3 := preload("res://hero3d.gd")
	var ids := ["leather", "mail", "lamellar", "heavy", "black", "spike", "mirror", "dev", "pocket", "felt"]
	var k := 3
	var out := Image.create(62 * 5 * k, 60 * ids.size() * k, false, Image.FORMAT_RGBA8)
	out.fill(Color("5c5a64"))
	for j in ids.size():
		for d in 5:
			var fr: Array = H3.frame("hero_" + ids[j], H3.DIRS[d], "breathe", 0)
			var im: Image = fr[0]
			im.resize(62 * k, 60 * k, Image.INTERPOLATE_NEAREST)
			out.blend_rect(im, Rect2i(0, 0, 62 * k, 60 * k), Vector2i(d * 62 * k, j * 60 * k))
	out.save_png(OS.get_cmdline_user_args()[0])
	quit()
