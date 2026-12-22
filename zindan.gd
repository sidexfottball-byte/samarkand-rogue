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
	return out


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
			g._sfx("scrape", null, -6.0)
			if scoops >= SCOOPS:
				scoops = 0
				key = false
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
		g._sfx("click", null, -4.0)
		if lock["cur"] >= lock["pins"]:
			lock = {}
			key = true
			g._lair_say("Ключ у тебя. К двери.")
	else:
		lock = {}
		g._sfx("shout", null, -4.0)
		g._jail_act(3, 1.0)


func lights() -> PackedVector4Array:
	var arr := PackedVector4Array()
	arr.append(Vector4(330, 200, 300, 0.8))
	arr.append(Vector4(930, 250, 320, 0.9))
	arr.append(Vector4(WINDOW.x, WINDOW.y + 40, 260, 0.5))
	arr.append(Vector4(pos.x, pos.y - 40, 240, 0.65))
	return arr


func draw(g, c) -> void:
	var night: bool = not g._clock_is_day()
	c.draw_rect(Rect2(0, 0, 1280, 720), Color("0b0710"))
	# стены из сырого кирпича и пол
	c.draw_rect(Rect2(210, 130, 800, 500), Color("2a1e18"))
	for row in 5:
		var y := 134 + row * 20
		for k in 20:
			var x := 214 + k * 40 + (row % 2) * 20
			c.draw_rect(Rect2(x, y, minf(36, 1006 - x), 16), Color("4a3628") if (k + row) % 3 else Color("533d2c"))
	c.draw_rect(Rect2(230, 236, 760, 376), Color("3a2c22"))
	for row in 9:
		for k in 18:
			if (row * 7 + k * 3) % 5 == 0:
				c.draw_rect(Rect2(244 + k * 41, 250 + row * 40, 22, 4), Color("2e231b"))
	# окошко: по нему видно, день или ночь
	c.draw_rect(Rect2(WINDOW.x - 44, 146, 88, 62), Color("140e0a"))
	c.draw_rect(Rect2(WINDOW.x - 38, 152, 76, 50), Color("1c2448") if night else Color("8ac4e8"))
	c.draw_circle(Vector2(WINDOW.x + 14, 166), 8.0, Color("e8e0c0") if night else Color("f2c230"))
	for k in 4:
		c.draw_rect(Rect2(WINDOW.x - 30 + k * 18, 150, 5, 54), Color("6a6a76"))
	# солома, миска, постель
	for k in 26:
		c.draw_rect(Rect2(262 + (k * 37) % 130, 540 + (k * 23) % 56, 18, 3), Color("a88a4a"))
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
	c.draw_string(f, Vector2(42, 48), "Зиндан: %s" % g._days(int(g.jail["days"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ff8a70"))
	g._draw_sun_icon(c, Vector2(54, 66))
	c.draw_string(f, Vector2(76, 72), "день %d, %s" % [g.day_n, g._clock_text()], HORIZONTAL_ALIGNMENT_LEFT, 150.0, 14, Color(1, 1, 1, 0.75))
	var o := nearest(objects(g))
	if not o.is_empty() and lock.is_empty():
		var s := "E  " + String(o["verb"])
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
