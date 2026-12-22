extends SceneTree
# Карта района целиком: -- файл.png район [сезон]
func _initialize():
	var a := OS.get_cmdline_user_args()
	var l = load("res://level.gd").new()
	l.key = a[1]
	l.season = int(a[2]) if a.size() > 2 else 1
	var t := Time.get_ticks_msec()
	l.build()
	print("BAKE ", Time.get_ticks_msec() - t)
	quit(l.texture.get_image().save_png(a[0]))
