extends RefCounted
# Зиндан без меню: вор сам ходит по камере. Спит на курпаче, смотрит в окошко,
# ждёт, пока надзиратель уснёт, тащит у него ключ по полоске, копает ложкой.
# Что из этого выходит, решают прежние функции game.gd (_jail_act).

const Pix = preload("res://pix.gd")
const CELL := Rect2(250, 236, 596, 368)     # где может стоять вор
const BARS_X := 870.0
const START := Vector2(520, 430)
const SPEED := 200.0
const SCOOPS := 6                           # столько раз копнуть за ночь
const WINDOW := Vector2(470, 210)
const BED := Vector2(320, 560)
const HOLE := Vector2(800, 580)
const GUARD := Vector2(930, 450)
const DOOR := Vector2(870, 300)

var pos := START
var face := Vector2.DOWN
var motion := Vector2.ZERO
var gait := 0.0
var key := false        # ключ у вора
var scoops := 0
var lock := {}          # полоска, пока тянется ключ


func enter() -> void:
	pos = START
	motion = Vector2.ZERO
	face = Vector2.DOWN
	key = false
	scoops = 0
	lock = {}


func objects(g) -> Array:
	var night: bool = not g._clock_is_day()
	var out := [
		{"kind": "bed", "pos": BED, "r": 80.0, "verb": "спать: день долой"},
	]
	if not night:
		out.append({"kind": "window", "pos": WINDOW, "r": 80.0, "verb": "ждать ночи"})
		out.append({"kind": "guard", "pos": GUARD, "r": 120.0, "verb": "подкупить  %d" % g._jail_bribe_cost()})
	else:
		if not key:
			out.append({"kind": "guard", "pos": GUARD, "r": 120.0, "verb": "стащить ключ"})
		out.append({"kind": "hole", "pos": HOLE, "r": 80.0, "verb": "копать"})
	if key:
		out.append({"kind": "door", "pos": DOOR, "r": 90.0, "verb": "отпереть"})
	return g.net.den.jail_objects(g, out)


func nearest(list: Array) -> Dictionary:
	var best := {}
	var bd := 1.0
	for o in list:
		var d: float = pos.distance_to(o["pos"]) / float(o["r"])
		if d < bd:
			bd = d
			best = o
	return best


func update(g, dt: float) -> void:
	if g.jail != null and g.jail.get("key", false):
		key = true
	# 81: рассвело, надзиратель проснулся: ночная затея прерывается без попытки
	if not lock.is_empty() and g._clock_is_day():
		lock = {}
		g._lair_say("Надзиратель проснулся. Ключ только ночью.")
	motion = g.inp["move"].limit_length(1.0)
	if motion.length() > 0.1:
		face = motion
		var before := pos
		pos = (pos + motion * SPEED * dt).clamp(CELL.position, CELL.end)
		gait = fposmod(gait+pos.distance_to(before)/5.0,12.0)
		motion = before.direction_to(pos)
		lock = {}
	if not lock.is_empty():
		_tick_lock(g, dt)
		return
	if not g.inp["interact"]:
		return
	var o := nearest(objects(g))
	if o.is_empty():
		return
	match o["kind"]:
		"bed":
			scoops = 0
			key = false
			g.jail.erase("key")
			g._jail_act(0)
		"window":
			g._jail_act(1)
		"guard":
			if g._clock_is_day():
				g._jail_act(2)
			else:
				lock = {"cur": 0, "pins": 2, "pos": 0.0, "dir": 1.0, "zone": randf_range(0.35, 0.7), "flash": 0.0}
		"hole":
			scoops += 1
			g._sfx("dig", null, 0.0)
			if scoops >= SCOOPS:
				scoops = 0
				key = false
				g.jail.erase("key")
				g._jail_act(4)
		"door":
			g._jail_free("Замок щёлкнул. Свобода!", true)


func _tick_lock(g, dt: float) -> void:
	lock["pos"] += lock["dir"] * dt * 1.05 * g._steal_k()
	if lock["pos"] > 1.0 or lock["pos"] < 0.0:
		lock["pos"] = clampf(lock["pos"], 0.0, 1.0)
		lock["dir"] = -lock["dir"]
	lock["flash"] = maxf(0.0, lock["flash"] - dt)
	if not g.inp["interact"]:
		return
	if absf(lock["pos"] - lock["zone"]) < 0.06:
		lock["cur"] += 1
		lock["flash"] = 0.2
		lock["zone"] = randf_range(0.15, 0.85)
		g._sfx("pin", null, 0.0)
		if lock["cur"] >= lock["pins"]:
			lock = {}
			key = true
			g.jail["key"] = true
			g._save()
			g._lair_say("Ключ у тебя. К двери.")
	else:
		lock = {}
		g._sfx("shout", null, -2.0)
		g._jail_act(3, 1.0)


func lights() -> PackedVector4Array:
	var arr := PackedVector4Array()
	arr.append(Vector4(330, 200, 300, 0.8))
	arr.append(Vector4(930, 250, 320, 0.9))
	arr.append(Vector4(WINDOW.x, WINDOW.y + 40, 260, 0.5))
	arr.append(Vector4(pos.x, pos.y - 40, 240, 0.65))
	return arr


static var _room: ImageTexture
# камера мелким пикселем: кладка с выбоинами, плиты, солома, кольца и цепи, зарубки узников
static func _cell() -> ImageTexture:
	if _room != null:
		return _room
	const F := preload("res://fine.gd")
	var im := Image.create(534, 334, false, Image.FORMAT_RGBA8)
	im.fill(Color("241913"))
	for row in 10:
		for k in 38:
			var x := k * 15 - (row % 2) * 7
			var c := F.tone(Color("5b4230"), (F.h(k, row, 801) - 0.5) * 0.34)
			F.box(im, x + 1, 2 + row * 7, 13, 5, c)
			F.box(im, x + 1, 2 + row * 7, 13, 1, F.tone(c, 0.25))
			F.box(im, x + 1, 6 + row * 7, 13, 1, F.tone(c, -0.35))
			if F.h(k, row, 802) > 0.88:
				F.box(im, x + 4, 3 + row * 7, 5, 3, F.tone(c, -0.5))
	F.box(im, 0, 72, 534, 2, Color("120c0a"))
	for y in 11:
		var x := -10
		while x < 530:
			var w := 26 + int(F.h(x, y, 803) * 22)
			F.slab(im, Rect2i(maxi(14, x), 74 + y * 23, mini(w, 520 - maxi(14, x)), 23), F.tone(Color("4b3a2e"), (F.h(y, x, 804) - 0.5) * 0.2), Color("261b15"))
			x += w
	for x in 534:
		for j in 9:
			F.soft(im, x, 74 + j, -0.5 + j * 0.05)
	# боковые стены
	for y in range(74, 334):
		F.box(im, 0, y, 14, 1, Color("34251c") if y % 7 else Color("1d1410"))
		F.box(im, 520, y, 14, 1, Color("34251c") if y % 7 else Color("1d1410"))
	F.box(im, 0, 326, 534, 8, Color("2c1f18"))
	# солома
	for k in 150:
		var p := Vector2(34 + F.h(k, 1, 805) * 100, 272 + F.h(k, 2, 805) * 44)
		var a := F.h(k, 3, 805) * 3.0
		F.line(im, p, p + Vector2(cos(a) * 9, sin(a) * 4), 1, [Color("c9a552"), Color("a5823c"), Color("e2c678")][k % 3])
	# кольцо с цепью и зарубки по дням
	for q in 2:
		var o := Vector2(250 + q * 46, 40)
		F.ell(im, o.x, o.y, 4, 4, Color("7a7a88")); F.ell(im, o.x, o.y, 2, 2, Color("33261e"))
		for j in 6:
			F.box(im, int(o.x) - 1 + j % 2, int(o.y) + 5 + j * 4, 2, 3, Color("8d8d9a"))
	for k in 17:
		F.box(im, 370 + k * 4 + k / 5 * 5, 34, 1, 9, Color("c2a888"))
	for k in 3:
		F.line(im, Vector2(368 + k * 25, 42), Vector2(384 + k * 25, 35), 1, Color("c2a888"))
	_room = ImageTexture.create_from_image(im)
	return _room


func draw(g, c) -> void:
	var night: bool = not g._clock_is_day()
	c.draw_rect(Rect2(0, 0, 1280, 720), Color("0b0710"))
	# стены из сырого кирпича и каменный пол
	c.draw_texture_rect(_cell(), Rect2(210, 130, 800, 500), false)
	# окошко: по нему видно, день или ночь
	c.draw_rect(Rect2(WINDOW.x - 44, 146, 88, 62), Color("140e0a"))
	c.draw_rect(Rect2(WINDOW.x - 38, 152, 76, 50), Color("1c2448") if night else Color("8ac4e8"))
	c.draw_circle(Vector2(WINDOW.x + 14, 166), 8.0, Color("e8e0c0") if night else Color("f2c230"))
	for k in 4:
		c.draw_rect(Rect2(WINDOW.x - 30 + k * 18, 150, 5, 54), Color("6a6a76"))
	# миска, постель
	Pix.spr(c, "kurpacha", BED + Vector2(0, 16), 3)
	c.draw_circle(Vector2(420, 590), 14.0, Color("6a4a30"))
	c.draw_circle(Vector2(420, 586), 9.0, Color("c8b080"))
	# подкоп
	var depth: int = int(g.jail["dig"])
	if depth > 0 or scoops > 0:
		var r := 10.0 + depth * 9.0 + scoops * 1.5
		c.draw_circle(HOLE, r + 6, Color("5a4330"))
		c.draw_circle(HOLE, r, Color("0e0a08"))
	else:
		c.draw_rect(Rect2(HOLE.x - 16, HOLE.y - 4, 32, 4), Color("241a12"))
		Pix.spr_center(c, "keyscroll", HOLE + Vector2(0, -8), 1)
	# надзиратель за решёткой
	Pix.shadow(c, GUARD, 22.0, 0.5)
	Pix.spr(c, "rig:watch:left:%s" % ("die" if night else "idle"), GUARD, 3, 2 if night else int(g.time * 2.0) % 2)
	if night:
		var zz := sin(g.time * 2.0) * 4.0
		c.draw_string(ThemeDB.fallback_font, GUARD + Vector2(18, -60 + zz), "z z", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.8, 0.9, 1.0, 0.85))
	if not key:
		var kp := GUARD + Vector2(-30, -26)
		c.draw_circle(kp, 6.0, Color("f2c230"))
		c.draw_circle(kp, 2.5, Color("2a1e18"))
		c.draw_rect(Rect2(kp.x - 2, kp.y + 4, 4, 13), Color("f2c230"))
		c.draw_rect(Rect2(kp.x + 2, kp.y + 12, 6, 3), Color("f2c230"))
	# вор
	Pix.shadow(c, pos, 20.0, 0.5)
	var look: Array = Pix.Thief.facing(face)
	var moving := motion.length() > 0.1
	Pix.spr(c, "rig:%s:%s:%s" % [g._hero_style(), look[0], "stride" if moving else "breathe"], pos.round(), 3, int(gait) if moving else int(g.time*5)%16, look[1])
	# решётка и дверь
	for k in 14:
		var y := 150 + k * 33
		c.draw_rect(Rect2(BARS_X - 3, y, 7, 30), Color("7a7a88"))
		c.draw_rect(Rect2(BARS_X - 1, y, 3, 30), Color("a8a8b8"))
	for y in [150, 250, 352, 608]:
		c.draw_rect(Rect2(BARS_X - 8, y, 17, 7), Color("5a5a66"))
	c.draw_rect(Rect2(BARS_X - 8, 292, 17, 18), Color("f2c230") if key else Color("5a5a66"))
	if not lock.is_empty():
		var bp := Vector2(pos.x - 90, pos.y - 130)
		c.draw_rect(Rect2(bp.x - 6, bp.y - 6, 192, 36), Color(0, 0, 0, 0.8))
		c.draw_rect(Rect2(bp.x, bp.y + 10, 180, 14), Color("2a2438"))
		c.draw_rect(Rect2(bp.x + 180.0 * (lock["zone"] - 0.06), bp.y + 10, 180.0 * 0.12, 14), Color("49b36a"))
		c.draw_rect(Rect2(bp.x + 180.0 * lock["pos"] - 2, bp.y + 5, 5, 24), Color("ffe08a") if lock["flash"] <= 0.0 else Color.WHITE)
		for k in int(lock["pins"]):
			c.draw_rect(Rect2(bp.x + k * 22, bp.y - 4, 16, 8), Color("f4d03f") if k < int(lock["cur"]) else Color("5a5470"))


# подсказка — одна, у ближайшей вещи
func hud(g, c) -> void:
	var f := ThemeDB.fallback_font
	c.draw_rect(Rect2(30, 22, 200, 60), Color(0, 0, 0, 0.55))
	c.draw_string(f, Vector2(42, 48), g.net.den.jail_title(g) if g.net.den.on(g) else "Зиндан: %s" % g._days(int(g.jail["days"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ff8a70"))
	g._draw_sun_icon(c, Vector2(54, 66))
	c.draw_string(f, Vector2(76, 72), "день %d, %s" % [g.day_n, g._clock_text()], HORIZONTAL_ALIGNMENT_LEFT, 150.0, 14, Color(1, 1, 1, 0.75))
	g.draw_vitals(c, Vector2(44, 104))
	# что вообще можно сделать, чтобы выйти
	var way := "Отпереть дверь: ключ у тебя" if key else ("День: дать монет надзирателю у решётки или ждать ночи у окошка" if g._clock_is_day() \
		else "Ночь: стащить ключ у спящего надзирателя или копать пол в углу")
	if g.net.den.on(g) and not key:
		way = g.net.den.jail_hint()
	var ww := f.get_string_size(way, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	c.draw_rect(Rect2(640.0 - ww / 2.0 - 12.0, 28, ww + 24.0, 28), Color(0, 0, 0, 0.55))
	c.draw_string(f, Vector2(640.0 - ww / 2.0, 47), way, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f0dcae"))
	var o := nearest(objects(g))
	if not o.is_empty() and lock.is_empty():
		var s: String = g.Opt.say("E  " + String(o["verb"]))
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 20.0
		var at := Vector2(clampf(pos.x - w / 2.0, 8.0, 1272.0 - w), pos.y - 128.0)
		c.draw_rect(Rect2(at, Vector2(w, 30)), Color(0.04, 0.03, 0.08, 0.9))
		c.draw_rect(Rect2(at, Vector2(w, 30)), Color(0.96, 0.8, 0.5, 0.7), false, 2.0)
		c.draw_string(f, at + Vector2(10, 21), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffe9a0"))
	if g.lair_msg_t > 0.0 and g.lair_msg != "":
		var a := clampf(g.lair_msg_t, 0.0, 1.0)
		var sz := f.get_multiline_string_size(g.lair_msg, HORIZONTAL_ALIGNMENT_CENTER, 700.0, 17, 2)
		c.draw_rect(Rect2(640.0 - sz.x / 2.0 - 12.0, 694.0 - sz.y - 6.0, sz.x + 24.0, sz.y + 12.0), Color(0, 0, 0, 0.65 * a))
		c.draw_multiline_string(f, Vector2(290, 694.0 - sz.y + f.get_ascent(17)), g.lair_msg, HORIZONTAL_ALIGNMENT_CENTER, 700.0, 17, 2, Color(1, 0.95, 0.8, a))
