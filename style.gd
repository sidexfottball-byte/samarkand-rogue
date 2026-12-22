extends Node2D
# Доски стиля. Запуск:
#   Godot --path . res://style.tscn -- --shot=файл.png --board=districts|chars|mock [--district=registan]

const Pix := preload("res://pix.gd")
const Rig := preload("res://rig.gd")

var board := "districts"
var district := "registan"
var shot := ""
var t := 0.0
var light_mat: ShaderMaterial
var mock_lights: Array = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--board="):
			board = a.substr(8)
		if a.begins_with("--district="):
			district = a.substr(11)
		if a.begins_with("--shot="):
			shot = a.substr(7)
	if board == "mock":
		var cr := ColorRect.new()
		cr.size = Vector2(1280, 720)
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		light_mat = ShaderMaterial.new()
		light_mat.shader = load("res://light.gdshader")
		cr.material = light_mat
		cr.z_index = 50
		add_child(cr)
		var hud := Node2D.new()
		hud.set_script(load("res://hud.gd"))
		hud.main = self
		hud.z_index = 60
		add_child(hud)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if light_mat and mock_lights.size() > 0:
		var arr := PackedVector4Array()
		for L in mock_lights:
			arr.append(L)
		while arr.size() < 24:
			arr.append(Vector4(0, 0, 1, 0))
		light_mat.set_shader_parameter("lights", arr)
		light_mat.set_shader_parameter("light_count", mock_lights.size())
		var warm := PackedVector4Array()
		warm.resize(24)
		warm.fill(Vector4(1.0, 0.64, 0.32, 0.0))
		light_mat.set_shader_parameter("tints", warm)
	if shot != "" and t > 0.8:
		get_viewport().get_texture().get_image().save_png(shot)
		print("SHOT ", shot)
		get_tree().quit()


func _label(s: String, pos: Vector2, size: int = 16, col: Color = Color(1, 1, 1, 0.9), width: float = -1.0, al: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(ThemeDB.fallback_font, pos, s, al, width, size, col)


func _draw() -> void:
	match board:
		"districts":
			_draw_districts()
		"chars":
			_draw_chars()
		"models":
			_draw_models()
		"anims":
			_draw_anims("hero")
		"anims2":
			_draw_anims("guard")
		"anims3":
			_draw_anims("archer")
		"anims4":
			_draw_anims("hero", 1)
		"mock":
			_draw_mock(district)


# человек: спрайт, тень, оружие в руке по направлению ang
func _person(name: String, pos: Vector2, ang: float, weapon: String, s: int, frame: int = 0) -> void:
	Pix.cast_shadow(self, pos + Vector2(0, -2 * s), 10.0 * s, 14.0 * s, 0.3)
	Pix.shadow(self, pos + Vector2(0, -2 * s), 7.0 * s)
	Pix.spr(self, name, pos, s, frame)
	if name == "guard":
		Pix.spr(self, "shield", pos + Vector2(-9.0 * s, -3.0 * s), s)
	if weapon != "":
		var h := Pix.size_of(Pix.tex(name, 0)).y * s
		var pivot := pos + Vector2(0, -h * 0.4) + Vector2.from_angle(ang) * 4.0 * s
		Pix.weapon(self, weapon, pivot, ang, s)


var _rooms := {}


func _room(key: String, tw: int, th: int, seed: int, glow: float = 0.34) -> Dictionary:
	var k := "%s_%d_%d_%d" % [key, tw, th, seed]
	if not _rooms.has(k):
		var im := Pix.bake_room(key, tw, th, seed, glow)
		_rooms[k] = {"tex": Pix.texture(im), "size": Vector2(im.get_width(), im.get_height()), "torches": Pix.last_torches.duplicate()}
	return _rooms[k]


func _flames(torches: Array, org: Vector2, s: int) -> void:
	for tp in torches:
		Pix.spr(self, "flame", org + (tp + Vector2(1, 3)) * float(s), s, int(t * 6.0 + tp.x) % 2)


# ---------- районы ----------

func _draw_districts() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("0e0b12"))
	_label("ТЕНЬ САМАРКАНДА · стиль 2 (как в Enter the Gungeon) · районы", Vector2(40, 36), 22, Color("f4d03f"))
	for i in Pix.ORDER.size():
		var key: String = Pix.ORDER[i]
		var room := _room(key, 6, 4, 7 + i)
		var s := 2
		var org := Vector2(48 + (i % 4) * 312, 64 + (i / 4) * 268)
		draw_texture_rect(room["tex"], Rect2(org, room["size"] * float(s) * 0.5), false)
		_flames(room["torches"], org, s)
		var fl := org + Vector2(16, 32) * float(s)
		Pix.spr(self, "barrel", fl + Vector2(26, 52) * float(s), s)
		Pix.spr(self, "urn", fl + Vector2(84, 58) * float(s), s)
		_person("hero", fl + Vector2(40, 54) * float(s), 0.0, "dagger", s, 1)
		_person("guard", fl + Vector2(60, 40) * float(s), PI, "spear", s)
		Pix.spr(self, "bullet_r", fl + Vector2(52, 42) * float(s), s)
		_label(Pix.PAL[key]["name"], org + Vector2(0, 112 * s + 18), 18, Color.WHITE)
	var x0 := 48.0 + 3.0 * 312.0
	var y0 := 64.0 + 268.0
	draw_rect(Rect2(x0, y0, 256, 224), Color("1a1520"))
	var lines := ["Стиль:", "пиксель-арт, пиксель арта", "= 2-3 пикселя экрана", "тёмное подземелье, вид 3/4", "факелы: тёплый свет и тени", "орнамент: плитка, ниши, звёзды", "круглые пули, большие головы"]
	for k in lines.size():
		_label(lines[k], Vector2(x0 + 12, y0 + 30 + k * 28), 14 if k > 0 else 18, Color("f4d03f") if k == 0 else Color(1, 1, 1, 0.85), 240.0)

# ---------- герои и предметы ----------

func _draw_chars() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("0e0b12"))
	_label("Герои и враги (увеличено в 6 раз)", Vector2(40, 34), 20, Color("f4d03f"))
	draw_rect(Rect2(30, 44, 1220, 272), Color("1a1520"))
	var s := 6
	var names := ["Вор (герой)", "Стражник", "Лучник", "Начальник стражи"]
	var xs := [170.0, 430.0, 690.0, 980.0]
	var fy := 270.0
	Pix.shadow(self, Vector2(xs[0], fy), 7.0 * s)
	Pix.spr(self, "hero", Vector2(xs[0], fy), s, 0)
	Pix.weapon(self, "dagger", Vector2(xs[0] + 50, fy - 60), -0.5, s)
	Pix.shadow(self, Vector2(xs[1], fy), 7.0 * s)
	Pix.spr(self, "guard", Vector2(xs[1], fy), s, 0)
	Pix.weapon(self, "spear", Vector2(xs[1] + 40, fy - 55), -1.2, 4)
	Pix.shadow(self, Vector2(xs[2], fy), 7.0 * s)
	Pix.spr(self, "archer", Vector2(xs[2], fy), s, 0)
	Pix.weapon(self, "bow", Vector2(xs[2] + 50, fy - 60), 0.0, s)
	Pix.shadow(self, Vector2(xs[3], fy), 10.0 * s)
	Pix.spr(self, "boss", Vector2(xs[3], fy), s, 0)
	Pix.weapon(self, "mace", Vector2(xs[3] + 70, fy - 70), -0.9, 5)
	for k in 4:
		_label(names[k], Vector2(xs[k] - 100, 306), 16, Color(1, 1, 1, 0.9), 200.0, HORIZONTAL_ALIGNMENT_CENTER)
	_label("Шаг ходьбы (2 кадра)", Vector2(40, 346), 16, Color(1, 1, 1, 0.7))
	for k in 2:
		Pix.spr(self, "hero", Vector2(110 + k * 90, 446), 3, k)
		Pix.spr(self, "guard", Vector2(330 + k * 90, 446), 3, k)
		Pix.spr(self, "archer", Vector2(520 + k * 90, 446), 3, k)

	_label("Предметы, оружие, пули", Vector2(40, 486), 20, Color("f4d03f"))
	draw_rect(Rect2(30, 496, 1220, 214), Color("1a1520"))
	var items := [["barrel", 50.0, 4], ["crate", 140.0, 4], ["urn", 230.0, 4], ["pillar", 320.0, 3], ["stall", 450.0, 3], ["fountain", 640.0, 3]]
	for it in items:
		Pix.spr(self, it[0], Vector2(it[1], 640), it[2])
	var lab := ["Бочка", "Ящик", "Кувшин", "Колонна", "Лавка", "Фонтан"]
	var lx := [50.0, 140.0, 230.0, 320.0, 450.0, 640.0]
	for k in lab.size():
		_label(lab[k], Vector2(lx[k] - 40, 700), 14, Color(1, 1, 1, 0.85), 80.0, HORIZONTAL_ALIGNMENT_CENTER)
	Pix.spr(self, "torch", Vector2(780, 640), 5)
	Pix.spr(self, "flame", Vector2(780, 608), 5, int(t * 6.0) % 2)
	Pix.spr(self, "coin", Vector2(860, 640), 5)
	Pix.spr(self, "heart", Vector2(930, 640), 5)
	Pix.spr(self, "heart0", Vector2(990, 640), 5)
	Pix.spr(self, "bullet_r", Vector2(1050, 620), 5)
	Pix.spr(self, "bullet_c", Vector2(1100, 620), 5)
	Pix.weapon(self, "dagger", Vector2(1040, 670), 0.0, 4)
	Pix.weapon(self, "spear", Vector2(790, 540), 0.0, 3)
	var lab2 := ["Факел", "Монета", "Сердце", "Пустое", "Пули"]
	var lx2 := [780.0, 860.0, 930.0, 990.0, 1075.0]
	for k in 5:
		_label(lab2[k], Vector2(lx2[k] - 36, 700), 14, Color(1, 1, 1, 0.85), 72.0, HORIZONTAL_ALIGNMENT_CENTER)


# ---------- макет боевой комнаты ----------

var mock_room := {}
var mock_key := ""


func _draw_mock(key: String) -> void:
	mock_key = key
	var p: Dictionary = Pix.PAL[key]
	draw_rect(Rect2(0, 0, 1280, 720), p["void"])
	mock_room = _room(key, 23, 10, 3, 0.16)
	var org := Vector2(48, 60)
	draw_texture_rect(mock_room["tex"], Rect2(org, mock_room["size"] * 1.5), false)
	_flames(mock_room["torches"], org, 3)

	var ents := []
	for pp in [Vector2(300, 330), Vector2(300, 600), Vector2(996, 330), Vector2(996, 600)]:
		ents.append([pp.y, "tall", "pillar", pp])
	ents.append([476.0, "tall", "fountain", Vector2(648, 476)])
	for pp in [Vector2(150, 250), Vector2(190, 268), Vector2(1150, 596), Vector2(1112, 610)]:
		ents.append([pp.y, "spr", "barrel", pp])
	ents.append([330.0, "spr", "crate", Vector2(160, 330)])
	ents.append([350.0, "spr", "sack", Vector2(200, 350)])
	ents.append([330.0, "spr", "urn", Vector2(1150, 330)])
	ents.append([600.0, "spr", "plant", Vector2(120, 600)])
	ents.append([420.0, "spr", "chest", Vector2(1160, 440)])
	ents.append([260.0, "spr", "table", Vector2(520, 250)])
	ents.append([590.0, "spr", "cushion", Vector2(560, 600)])
	ents.append([590.0, "spr", "cushion", Vector2(740, 612)])
	ents.append([420.0, "person", "hero", Vector2(250, 420), 0.0, "dagger", 1])
	ents.append([350.0, "person", "guard", Vector2(560, 350), PI, "spear", 0])
	ents.append([500.0, "person", "guard", Vector2(700, 520), PI - 0.2, "spear", 1])
	ents.append([410.0, "person", "archer", Vector2(1060, 410), PI, "bow", 0])
	ents.sort_custom(func(a, b): return a[0] < b[0])
	for e in ents:
		if e[1] == "tall":
			var nm: String = e[2]
			Pix.cast_shadow(self, e[3], 40.0 if nm == "pillar" else 120.0, 90.0 if nm == "pillar" else 50.0, 0.5)
			Pix.shadow(self, e[3] + Vector2(0, -3), 14.0 if nm == "pillar" else 70.0, 0.5)
			Pix.spr(self, nm, e[3], 3)
		elif e[1] == "spr":
			var nm: String = e[2]
			Pix.cast_shadow(self, e[3], 30.0, 26.0, 0.35)
			Pix.shadow(self, e[3] + Vector2(0, -3), 11.0 * 3.0 * (0.8 if nm == "cushion" else 1.0), 0.45)
			Pix.spr(self, nm, e[3], 3)
		else:
			_person(e[2], e[3], e[4], e[5], 3, e[6])

	# пули со следом, монета, сердце, искры
	var bullets := [Vector2(1000, 400), Vector2(930, 404), Vector2(860, 412)]
	for b in bullets:
		for k in 3:
			var tp: Vector2 = b + Vector2(14.0 * (k + 1), 0.0)
			draw_rect(Rect2(tp - Vector2(3, 3) * (1.0 - k * 0.2), Vector2(6, 6) * (1.0 - k * 0.2)), Color(0.95, 0.3, 0.15, 0.45 - k * 0.12))
		Pix.spr_center(self, "bullet_r", b, 3)
	Pix.spr_center(self, "bullet_c", Vector2(380, 412), 3)
	draw_rect(Rect2(332, 409, 9, 6), Color(1, 1, 0.8, 0.4))
	Pix.spr_center(self, "coin", Vector2(480, 520 + sin(t * 4.0) * 3.0), 3)
	Pix.spr_center(self, "heart", Vector2(420, 330 + sin(t * 3.0) * 3.0), 3)
	# взмах кинжала: три слоя дуги и вспышка
	draw_arc(Vector2(260, 392), 74.0, -0.95, 0.95, 14, Color(1, 1, 1, 0.25), 12.0)
	draw_arc(Vector2(260, 392), 78.0, -0.95, 0.95, 14, Color(1, 1, 1, 0.8), 6.0)
	draw_arc(Vector2(260, 392), 84.0, -0.7, 0.7, 12, Color(0.8, 0.9, 1.0, 0.5), 3.0)
	for sp in [Vector2(530, 340), Vector2(522, 330), Vector2(538, 352), Vector2(516, 346)]:
		draw_rect(Rect2(sp, Vector2(3, 3)), Color(1, 0.9, 0.4, 0.9))
	# пыль и угольки
	for k in 50:
		var bx := 100.0 + fmod(float(k) * 97.0 + t * 7.0, 1100.0)
		var by := 170.0 + fmod(float(k) * 53.0 + sin(t * 0.4 + k) * 20.0, 440.0)
		draw_rect(Rect2(floorf(bx / 3.0) * 3.0, floorf(by / 3.0) * 3.0, 3, 3), Color(1, 0.9, 0.7, 0.16))
	for tp in mock_room["torches"]:
		var tpos: Vector2 = org + (tp + Vector2(1, 3)) * 3.0
		for k in 3:
			var ph := fmod(t * 0.9 + k * 0.33 + tp.x * 0.01, 1.0)
			draw_rect(Rect2(tpos.x + sin(ph * 6.0 + k) * 8.0, tpos.y - 18.0 - ph * 60.0, 3, 3), Color(1, 0.6, 0.2, 1.0 - ph))

	# источники света для шейдера
	mock_lights = []
	var i := 0
	for tp in mock_room["torches"]:
		var tpos: Vector2 = org + (tp + Vector2(1, 3)) * 3.0
		var fl := 0.9 + 0.1 * sin(t * 9.0 + float(i) * 2.1) + 0.05 * sin(t * 23.0 + float(i))
		mock_lights.append(Vector4(tpos.x, tpos.y + 12.0, 400.0, 1.0 * fl))
		i += 1
	mock_lights.append(Vector4(250, 400, 260, 0.8))
	for b in bullets:
		mock_lights.append(Vector4(b.x, b.y, 90, 0.45))
	mock_lights.append(Vector4(648, 440, 200, 0.45))


func draw_hud(c: CanvasItem) -> void:
	if board != "mock" or mock_key == "":
		return
	var p: Dictionary = Pix.PAL[mock_key]
	for k in 6:
		Pix.spr_center(c, "heart" if k < 5 else "heart0", Vector2(62 + k * 36, 34), 3)
	c.draw_rect(Rect2(40, 58, 120, 36), Color(0, 0, 0, 0.55))
	c.draw_rect(Rect2(40, 58, 120, 36), Color(p["gold"], 0.7), false, 3.0)
	Pix.spr_center(c, "coin", Vector2(62, 76), 3)
	c.draw_string(ThemeDB.fallback_font, Vector2(84, 86), "17", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4d03f"))
	c.draw_string(ThemeDB.fallback_font, Vector2(0, 704), "%s · комната 2 из 5" % p["name"], HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 20, Color(1, 1, 1, 0.85))
	var mm := Vector2(1130, 24)
	var cells := [Vector2(1, 1), Vector2(2, 1), Vector2(3, 1), Vector2(2, 0), Vector2(2, 2), Vector2(4, 1)]
	for cell in cells:
		c.draw_rect(Rect2(mm + cell * 24 + Vector2(-2, -2), Vector2(24, 18)), Color(0, 0, 0, 0.7))
		c.draw_rect(Rect2(mm + cell * 24, Vector2(20, 14)), Color("e6b422") if cell == Vector2(2, 1) else Color("5a6080"))
	c.draw_rect(Rect2(1100, 640, 150, 56), Color(0, 0, 0, 0.6))
	c.draw_rect(Rect2(1100, 640, 150, 56), Color(p["gold"], 0.7), false, 3.0)
	Pix.weapon(c, "dagger", Vector2(1118, 668), 0.0, 5)
	c.draw_string(ThemeDB.fallback_font, Vector2(1190, 680), "∞", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1, 0.9))

# ---------- модели героев: три вида, покой, ходьба ----------

func _rigspr(style: String, dir: String, anim: String, frame: int, pos: Vector2, s: int) -> void:
	var flip := false
	var d := dir
	if dir == "left":
		d = "right"
		flip = true
	Pix.shadow(self, pos + Vector2(0, -2 * s), 8.0 * s)
	Pix.spr(self, "rig:%s:%s:%s" % [style, d, anim], pos, s, frame, flip)


func _draw_models() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("0e0b12"))
	_label("Модели героев: спереди, сзади, сбоку · покой и ходьба", Vector2(40, 34), 20, Color("f4d03f"))
	draw_rect(Rect2(30, 46, 1220, 316), Color("1a1520"))
	var xs := [150.0, 340.0, 530.0]
	var dirs := ["down", "up", "right"]
	var dn := ["спереди", "сзади", "сбоку"]
	for k in 3:
		_rigspr("hero", dirs[k], "idle", 0, Vector2(xs[k], 330), 8)
		_label("Вор · " + dn[k], Vector2(xs[k] - 70, 352), 14, Color(1, 1, 1, 0.85), 140.0, HORIZONTAL_ALIGNMENT_CENTER)
	var gx := [660.0, 780.0, 940.0, 1060.0]
	_rigspr("guard", "down", "idle", 0, Vector2(gx[0], 330), 6)
	_rigspr("guard", "right", "idle", 0, Vector2(gx[1], 330), 6)
	_rigspr("archer", "down", "idle", 0, Vector2(gx[2], 330), 6)
	_rigspr("archer", "right", "idle", 0, Vector2(gx[3], 330), 6)
	_label("Стражник", Vector2(640, 352), 14, Color(1, 1, 1, 0.85), 220.0, HORIZONTAL_ALIGNMENT_CENTER)
	_label("Лучник", Vector2(920, 352), 14, Color(1, 1, 1, 0.85), 220.0, HORIZONTAL_ALIGNMENT_CENTER)
	# ряды ходьбы
	var styles := ["hero", "guard", "archer"]
	var names := ["Вор", "Стражник", "Лучник"]
	_label("Ходьба: 4 кадра в каждую сторону, покой: 2 кадра", Vector2(40, 392), 16, Color(1, 1, 1, 0.7))
	for r in 3:
		var fy := 508.0 + r * 100.0
		_label(names[r], Vector2(40, fy - 36), 16, Color(1, 1, 1, 0.9))
		var x := 150.0
		for d in dirs:
			for f in 4:
				_rigspr(styles[r], d, "walk", f, Vector2(x, fy), 3)
				x += 56.0
			x += 18.0
		for f in 2:
			_rigspr(styles[r], "down", "idle", f, Vector2(x, fy), 3)
			x += 56.0
		for f in 2:
			_rigspr(styles[r], "right", "idle", f, Vector2(x, fy), 3)
			x += 56.0

# ---------- анимации: строка = одна анимация, слева вид сбоку, справа спереди ----------

func _bang(pos: Vector2, s: int) -> void:
	var p := pos + Vector2(8 * s, -27 * s)
	draw_rect(Rect2(p.x - 1 * s, p.y - 1 * s, 4 * s, 8 * s), Color("14101c"))
	draw_rect(Rect2(p.x, p.y, 2 * s, 4 * s), Color("ff4a3a"))
	draw_rect(Rect2(p.x, p.y + 5 * s, 2 * s, 2 * s), Color("ff4a3a"))


func _draw_anims(style: String, page: int = 0) -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("0e0b12"))
	var title := {"hero": "Вор: анимации", "guard": "Стражник: анимации", "archer": "Лучник: анимации"}
	_label(title[style] + " (слева сбоку, справа спереди)", Vector2(40, 30), 18, Color("f4d03f"))
	var list := []
	if style == "hero":
		list = [["walk", "Ходьба"], ["sneak", "Красться"], ["run", "Бег"], ["steal", "Кража"]]
		if page == 1:
			list = [["stab", "Удар в спину"], ["pick", "Взлом замка"], ["alert", "Испуг"], ["die", "Смерть"]]
	else:
		list = [["walk", "Ходьба"], ["run", "Бег"], ["alert", "Тревога"], ["stab", "Удар"], ["die", "Смерть"]]
	var rh := 140.0
	var sc := 4
	var y := 190.0
	for row in list:
		var anim: String = row[0]
		var n: int = Rig.FRAMES[anim]
		_label(row[1], Vector2(30, y - 50), 14, Color(1, 1, 1, 0.85), 130.0)
		var x := 190.0
		var step := 66.0 if anim != "die" else 96.0
		step = step * sc / 3.0
		for f in n:
			_rigspr(style, "right", anim, f, Vector2(x, y), sc)
			if anim == "alert":
				_bang(Vector2(x, y), sc)
			x += step
		x = 700.0
		for f in n:
			_rigspr(style, "down", anim, f, Vector2(x, y), sc)
			if anim == "alert":
				_bang(Vector2(x, y), sc)
			x += step
		y += rh