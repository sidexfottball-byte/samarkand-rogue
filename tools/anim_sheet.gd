extends SceneTree
# Лист анимаций: каждая анимация героя и горожан по кадрам, плюс животные.
# Запуск: xvfb-run godot --rendering-driver opengl3 --path . --script res://tools/anim_sheet.gd -- --out=/tmp/sheet --frames=16
const Rig := preload("res://rig.gd")
const Pix := preload("res://pix.gd")

var out := "/tmp/sheet"
var frames := 1
var n := 0
var canvas: Node2D
var rows := [
	["hero", "Герой: стоит, идёт, бежит", ["idle", "walk", "run"]],
	["hero", "Крадётся, присел, перекат", ["sneak", "crouch"]],
	["hero", "Нож, сабля, праща", ["stab", "slash", "throw"]],
	["hero", "Тихое убийство, удар по нему, тащит тело", ["takedown", "hurt", "drag"]],
	["hero", "Кража, взлом, подкоп, еда", ["steal", "pick", "dig", "eat"]],
	["hero", "Лезет на тутовник, обморок", ["climb", "die"]],
	["merchant", "Торговец: зазывает, дремлет, тревога, бежит", ["beckon", "doze", "alert", "run"]],
	["guard", "Стражник: обход, ищет, взмах, падает", ["walk", "search", "slash", "die"]],
	["elder", "Бахши с дутаром, прохожий", ["play", "walk"]],
	["captain", "Начальник стражи: обход, взмах", ["walk", "slash"]],
]


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--frames="):
			frames = int(a.substr(9))
	canvas = Node2D.new()
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(_draw)
	root.add_child(canvas)
	RenderingServer.set_default_clear_color(Color("16111c"))
	process_frame.connect(_tick)


func _tick() -> void:
	n += 1
	canvas.queue_redraw()
	if n < 4:
		return
	var k := n - 4
	if k % 3 == 0:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png("%s_%02d.png" % [out, k / 3])
		if k / 3 >= frames - 1:
			quit()


func _draw() -> void:
	var f := ThemeDB.fallback_font
	var t := maxi(0, (n - 4) / 3)
	var y := 4.0
	for r in rows:
		canvas.draw_multiline_string(f, Vector2(12, y + 26), r[1], HORIZONTAL_ALIGNMENT_LEFT, 250.0, 14, -1, Color("e8d2a0"))
		var x := 270.0
		for an in r[2]:
			var cnt: int = Rig.FRAMES[an]
			for fr in cnt:
				var shown: int = (fr + t) % cnt if frames > 1 else fr
				var tex := Pix.tex("rig:%s:right:%s" % [r[0], an], shown)
				canvas.draw_texture_rect(tex, Rect2(x, y, tex.get_width() * 2, tex.get_height() * 2), false)
				x += tex.get_width() * 2 + 2
			x += 14
		y += 60
	# животные идут
	canvas.draw_string(f, Vector2(12, y + 30), "Пёс, кошка, верблюд", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e8d2a0"))
	var ax := 270.0
	for nm in ["a_dog", "a_cat", "a_camel"]:
		for fr in 2:
			var tx := Pix.tex(nm, (fr + t) % 2)
			canvas.draw_texture_rect(tx, Rect2(ax, y, tx.get_width() * 2, tx.get_height() * 2), false)
			ax += tx.get_width() * 3 + 8
		ax += 20
