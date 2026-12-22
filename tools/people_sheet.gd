extends SceneTree
# Доска людей крупно: -- файл.png [масштаб] [направление:анимация:кадр, ...]
const Pix = preload("res://pix.gd")
const CAST = ["hero","hero_chapan","hero_doppi","guard","captain","shield","watch","archer","merchant","smith","elder","cook","trader_w","citizen","citizen2","citizen_w","changer","emir","boy","girl"]
func _initialize():
	var args := OS.get_cmdline_user_args()
	var looks: Array = (args[2] if args.size() > 2 else "down:breathe:0,right:stride:3,up:stride:6").split(",")
	var s := int(args[1]) if args.size() > 1 else 3
	var cast: Array = (args[3].split(",") if args.size() > 3 else CAST)
	var cols := 9
	var rows := ceili(cast.size() / float(cols)) * looks.size()
	var sheet := Image.create(cols * 52, rows * 62, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("8a6550"))
	for i in cast.size():
		for k in looks.size():
			var q: Array = looks[k].split(":")
			var im := Pix.costume("rig:%s:%s:%s" % [cast[i], q[0], q[1]], int(q[2]))
			sheet.blend_rect(im, Rect2i(5, 0, 52, 60), Vector2i(i % cols * 52, (i / cols * looks.size() + k) * 62 + 1))
	sheet.resize(sheet.get_width() * s, sheet.get_height() * s, Image.INTERPOLATE_NEAREST)
	quit(sheet.save_png(args[0]))
