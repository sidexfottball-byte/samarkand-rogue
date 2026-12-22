extends SceneTree
# Доска портретов: -- файл.png [настроения через запятую] [кто через запятую]
const P = preload("res://portrait.gd")
func _initialize():
	var a := OS.get_cmdline_user_args()
	var moods := (a[1] if a.size() > 1 else "calm").split(",")
	var who: Array = Array(a[2].split(",")) if a.size() > 2 else ["hero", "mother", "merchant", "elder", "citizen2", "maid", "emir", "captain", "smith", "cook", "changer", "citizen_w"]
	var cols := 6 if who.size() * moods.size() > 4 else 4
	var n := who.size() * moods.size()
	var im := Image.create(cols * 154, ceili(n / float(cols)) * 154, false, Image.FORMAT_RGBA8)
	im.fill(Color("15292c"))
	for i in who.size():
		for j in moods.size():
			var k := i * moods.size() + j
			im.blit_rect(P.make(who[i], moods[j]), Rect2i(0, 0, 150, 150), Vector2i(k % cols * 154 + 2, k / cols * 154 + 2))
	im.resize(im.get_width() * 2, im.get_height() * 2, Image.INTERPOLATE_NEAREST)
	quit(im.save_png(a[0]))
