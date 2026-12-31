extends RefCounted
# Край крыши над улицей. На стене железное кольцо: забросил крюк, пошёл ногами по стене и вылез наверх.
# Наверху A и D — ходить, E — сундук, лаз на другую крышу этого же квартала или спуститься по верёвке, Пробел — спрыгнуть.
# Большой сундук один раз за игру, потом мелочь раз в BACK дней. Лаз не выводит из квартала: закрытое место крышей не обойти.
# Колец нет на мечетях, мавзолеях и у кладбища. По сюжету крыши не нужны нигде.
# Крыши стоят над улицами и открытыми дворами: в чужой двор (town.closed) или к цели дела по ним не попасть.
# Добавить крышу: строка в LIST. Стена под ней гладкая (без домов), пола в трёх клетках за ней нет: это смотрит tools/grapple_test.gd.
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const F := preload("res://fine.gd")
const Grapple := preload("res://grapple.gd")
const TS := 48.0
const HIGH := 106.0             # подошвы над мостовой
const RING := 84.0
const UP := 118.0               # так быстро лезет
const SLIDE := 300.0
const WALK := 165.0
const CREEP := 80.0
const BACK := 4
# место, клетки города от и до, строка мостовой под стеной, кольцо, что на другом конце: сундук и сколько в нём, или пусто
const LIST := [
	["craft", 108, 121, 39, 118, 60], ["craft", 126, 140, 13, 130, 0],
	["village", 41, 50, 41, 43, 0], ["village", 40, 54, 31, 52, 50],
	["mahalla", 222, 234, 185, 232, 70], ["mahalla", 188, 200, 166, 190, 0],
	["caravan", 254, 262, 143, 256, 80], ["caravan", 283, 290, 143, 289, 0],
	["slums", 298, 307, 202, 300, 90], ["slums", 285, 294, 229, 292, 0],
	["rich", 123, 130, 218, 129, 0], ["rich", 106, 113, 219, 107, 120],
	["bazaar", 194, 208, 86, 196, 60], ["bazaar", 251, 257, 97, 256, 0],
]

static var got := {}            # номер крыши -> день
static var _art := {}


static func data() -> Dictionary:
	return got


static func restore(d) -> void:
	got = {}
	if d is Dictionary:
		for k in d:
			if str(k).is_valid_int() and int(str(k)) >= 0 and int(str(k)) < LIST.size() and (d[k] is float or d[k] is int):
				got[str(k)] = int(d[k])


static func on(h) -> bool:
	return h.ride != null and h.ride.get("how", "") == "roof"


# ---------- расстановка ----------

static func fill(g, c: Dictionary) -> void:
	for i in LIST.size():
		if LIST[i][0] != c["id"]:
			continue
		var o: Array = LIST[i]
		var org: Vector2 = c["org"]
		var p: Dictionary = g._prop("roof_ring", o[4] + 0.5 - org.x, o[3] + 0.08 - org.y, [], false, "deco")
		p["grip"] = {"high": RING, "kind": "roof", "foot": foot(i, (o[4] + 0.5) * TS), "roof": i}
		p["draw"] = func(cv, q): _draw_ring(cv, q)
		var r: Dictionary = g._prop("roof_edge", (o[1] + o[2] + 1) * 0.5 - org.x, o[3] - 0.02 - org.y, [], false, "deco")
		r["roof"] = i
		r["draw"] = func(cv, _q): _draw_roof(g, cv, i)


static func foot(i: int, x: float) -> Vector2:
	return Vector2(x, LIST[i][3] * TS + 17.0)


static func ends(i: int) -> Vector2:
	return Vector2(LIST[i][1] * TS + 20.0, (LIST[i][2] + 1) * TS - 20.0)


static func ring_x(i: int) -> float:
	return (LIST[i][4] + 0.5) * TS


# сундук и лаз стоят у дальнего от кольца края
static func far_x(i: int, k: float) -> float:
	var e := ends(i)
	return e.x + k if absf(ring_x(i) - e.x) > absf(ring_x(i) - e.y) else e.y - k


static func pair(i: int) -> int:
	for k in LIST.size():
		if k != i and LIST[k][0] == LIST[i][0]:
			return k
	return -1


# ---------- по верёвке ----------

static func near(g) -> Dictionary:
	if g.houses.on or g.hero.ride != null:
		return {}
	var p: Dictionary = Grapple.pick(g, false)
	if p.is_empty() or p["grip"]["kind"] != "roof" or p["grip"]["foot"].distance_to(g.hero.pos) > 84.0:
		return {}
	if not Grapple.own(g):
		return {"type": "use", "label": "Кольцо. Нужен крюк с верёвкой", "obj": {"use": func(gm, _q): gm._say("Кольцо крепкое. Крюк с верёвкой куёт Равшан в квартале мастеров.", 4.0), "pos": g.hero.pos}}
	return {"type": "use", "label": "Забросить крюк", "obj": {"use": func(gm, _q): Grapple.start(gm, p, false), "pos": g.hero.pos}}


# рванул и полетел к стене, ногами вперёд
static func leave_ground(g, r: Dictionary) -> void:
	r["a0"] = g.hero.pos
	r["z"] = 0.0
	r["stage"] = "to"
	r["foot"] = r["ring"]["grip"]["foot"]
	r["time"] = clampf(g.hero.pos.distance_to(r["foot"]) / 430.0, 0.10, 0.5)
	r["step"] = "up"
	r["gait"] = 0.0
	r["armed"] = r["held"]
	g._sfx("creak", null, -4.0, 0.1)
	g.juice.dust(g.hero.pos, 5, Vector2.ZERO, 1.0)


static func climb(g, r: Dictionary, dt: float) -> void:
	var h = g.hero
	var held: bool = g.inp.get("wall", false)
	var i: int = r["ring"]["grip"]["roof"]
	r["len"] = 0.0
	if held:
		r["armed"] = true
	match r["stage"]:
		"to":
			var u := clampf(r["t"] / r["time"], 0.0, 1.0)
			h.pos = (r["a0"] as Vector2).lerp(r["foot"], u)
			r["z"] = 14.0 * u + 26.0 * u * (1.0 - u)
			h.face = -PI / 2.0 if u > 0.6 else h.pos.angle_to_point(r["ring"]["pos"])
			if u >= 1.0:
				g._sfx("wall_step", null, 0.0)
				g.juice.dust(h.pos + Vector2(0, -20), 4, Vector2.DOWN, 0.8)
				r["stage"] = "wall"
		"wall":
			h.face = -PI / 2.0
			var move: Vector2 = g.inp["move"]
			var fast: float = -SLIDE if move.y > 0.3 else UP * (1.25 if move.y < -0.3 else 1.0)
			if r["armed"] and not held or g.inp["roll"]:      # отпустил верёвку: съехал вниз
				g.inp["roll"] = false
				_off(g, r)
				return
			var was: int = int(r["gait"] / 3.0)
			r["z"] += fast * dt
			r["gait"] += absf(fast) * dt / 5.0
			if int(r["gait"] / 3.0) != was:
				g._sfx("wall_step", null, -6.0, 0.12)
			if r["z"] <= 0.0:
				_off(g, r)
			elif r["z"] >= HIGH - 34.0:
				r["stage"] = "over"
				r["t"] = 0.0
				g._sfx("body", null, -8.0)
		"over":      # перевалился через край
			var u := clampf(r["t"] / 0.42, 0.0, 1.0)
			r["z"] = lerpf(HIGH - 34.0, HIGH, smoothstep(0.1, 0.8, u))
			if u >= 1.0:
				g.Acro.well("hook")
				Grapple.loose = {"rope": r["rope"], "hook": r["hook"], "hv": Vector3(0, 0, 60), "len": 40.0, "t": 0.0, "ring": true}
				r["ring"]["grip"]["jig"] = 0.4
				g.net.acts.tell(g, "hook_off")
				step_on(g, i, h.pos.x)


static func _off(g, r: Dictionary) -> void:
	var h = g.hero
	var high: float = r["z"]
	Grapple.drop(g)
	g.net.acts.tell(g, "hook_off")
	r["ring"]["grip"]["jig"] = 0.4
	h.pos = g.Ropes._open(g, r["foot"])
	g.Leaps.drop(g, true)
	h.leap["drop"] = maxf(4.0, high)


static func pose(h) -> Array:
	var r: Dictionary = h.ride
	match r.get("stage", "to"):
		"to": return ["ropeswing", 5]
		"over": return ["hoist", clampi(int(r["t"] / 0.42 * 6.0), 0, 5)]
	return ["ropewalk", posmod(int(r["gait"]), 12)]


# ---------- на крыше ----------

static func step_on(g, i: int, x: float) -> void:
	var h = g.hero
	var e := ends(i)
	g.net.acts.tell(g, "roof", "", h.pos, HIGH)
	h.ride = {"how": "roof", "i": i, "x": clampf(x, e.x, e.y), "t": 0.0, "z": HIGH, "down": -1.0}
	h.pos = foot(i, h.ride["x"])
	h.kb = Vector2.ZERO
	g._sfx("step_dirt", null, 0.0)


# что под рукой: chest, hatch, ring или пусто
static func what(g) -> String:
	var r: Dictionary = g.hero.ride
	var i: int = r["i"]
	if chest(i) and full(g, i) and absf(r["x"] - far_x(i, 30.0)) < 34.0:
		return "chest"
	if pair(i) >= 0 and absf(r["x"] - far_x(i, 118.0)) < 34.0:
		return "hatch"
	if absf(r["x"] - ring_x(i)) < 40.0:
		return "ring"
	return ""


static func chest(i: int) -> bool:
	return int(LIST[i][5]) > 0


static func full(g, i: int) -> bool:
	return not got.has(str(i)) or g.day_n - int(got[str(i)]) >= BACK


# зовёт tricks.ride
static func ride(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	r["t"] += dt
	h.crowd = false
	h.kb = Vector2.ZERO
	h.moving = false
	h.sneaking = bool(g.inp["sneak"])
	if r["down"] >= 0.0:
		_slide(g, r, dt)
		return
	var x: float = g.inp["move"].x
	var e := ends(r["i"])
	if absf(x) > 0.2:
		var was: float = r["x"]
		r["x"] = clampf(was + signf(x) * (CREEP if h.sneaking else WALK) * dt, e.x, e.y)
		h.moving = r["x"] != was
		h.face = 0.0 if x > 0.0 else PI
		var gait: float = h.gait
		h.gait += absf(r["x"] - was) / 9.0
		if int(h.gait / 6.0) != int(gait / 6.0):
			g._sfx("step_dirt", null, -12.0 if h.sneaking else -6.0, 0.1)
	h.pos = foot(r["i"], r["x"])
	if r["t"] < 0.15:
		return
	if g.inp["roll"] or g.inp["move"].y > 0.5 and r["t"] > 0.4 and g.inp["interact"]:
		g.inp["roll"] = false
		_jump(g, r)
		return
	if not g.inp["interact"]:
		return
	g.inp["interact"] = false
	match what(g):
		"chest": _open(g, r["i"])
		"hatch":
			var to := pair(r["i"])
			g._sfx("hatch", null, 0.0)
			g.blink = 1.0
			step_on(g, to, far_x(to, 118.0))
			g._update_cam(1.0)
			g.cam_f = g.cam
		"ring":
			r["down"] = HIGH
			g.net.acts.tell(g, "roof")
			r["x"] = ring_x(r["i"])
			g._sfx("rope", null, 0.0)
		_: _jump(g, r)


static func _open(g, i: int) -> void:
	var first := not got.has(str(i))
	got[str(i)] = g.day_n
	var pay: int = LIST[i][5] if first else 9
	g.hero.coins += pay
	g._fx_coins(g.hero.pos + Vector2(0, -HIGH))
	g._sfx("chest", null, 0.0)
	g._float("+%d" % pay, g.hero.pos + Vector2(-16, -HIGH - 100.0), Color("f4d03f"))
	if first:
		g.Yard.res["copper"] = int(g.Yard.res.get("copper", 0)) + 2
		g._float("+2 медь", g.hero.pos + Vector2(-30, -HIGH - 124.0), Color("f0a860"))
	g._save()


# спрыгнул на мостовую: туда, где свободно
static func _jump(g, r: Dictionary) -> void:
	var h = g.hero
	var from := foot(r["i"], r["x"])
	g.net.acts.tell(g, "roof")
	h.ride = null
	h.pos = g.Ropes._open(g, from)
	if g.Tents.hop(g, h.pos, HIGH, Vector2(g.inp["move"].x, 1.0)):      # внизу навес: на него
		return
	var to: Vector2 = h.pos
	for d in [70.0, 52.0, 36.0]:
		if g.Leaps._way(g, h.pos, h.pos + Vector2(g.inp["move"].x * 0.6, 1.0).normalized() * d):
			to = h.pos + Vector2(g.inp["move"].x * 0.6, 1.0).normalized() * d
			break
	g.Leaps._go(g, "somersault", Vector2.DOWN if to == h.pos else h.pos.direction_to(to), to, 34.0)
	h.leap["top"] = HIGH
	h.breath = 1.0
	h.inv_t = maxf(h.inv_t, 0.4)


# по верёвке вниз
static func _slide(g, r: Dictionary, dt: float) -> void:
	var h = g.hero
	r["down"] -= 240.0 * dt
	h.pos = foot(r["i"], r["x"])
	h.face = -PI / 2.0
	if r["down"] <= 6.0:
		h.ride = null
		h.pos = g.Ropes._open(g, h.pos)
		g.Leaps.drop(g, true)
		h.leap["drop"] = 6.0


# ---------- рисунок ----------

static func act(h) -> Array:
	var r: Dictionary = h.ride
	if r["down"] >= 0.0:
		return ["ropewalk", posmod(int(r["down"] / 6.0), 12)]
	if h.moving:
		return ["prowl" if h.sneaking else "stride", int(h.gait) % 12]
	return ["crouch", 0] if h.sneaking else ["breathe", int(h.t * 5.0) % 16]


static func draw_hero(g) -> bool:
	var h = g.hero
	if not on(h) or h.dead:
		return false
	var r: Dictionary = h.ride
	var a := act(h)
	var style: String = g._hero_style()
	var up: float = r["down"] if r["down"] >= 0.0 else HIGH
	var at: Vector2 = h.pos + Vector2(0, -up)
	g.hero_look = [style, a[0], a[1], h.face]
	if r["down"] >= 0.0:
		var o := Vector2(ring_x(r["i"]), LIST[r["i"]][3] * TS + 4.0 - RING)
		g.Ropes._cord(g.world, PackedVector2Array([o, Vector2(at.x + 3.0, at.y - 44.0), at + Vector2(4, -6), Vector2(at.x + 2.0, h.pos.y - 4.0)]))
	else:
		Pix.shadow(g.world, at + Vector2(0, -3), 20.0, 0.45)
	g._spr_rig(style, h.face, a[0], a[1], at.round(), Color.WHITE)
	return true


static func _draw_ring(c: CanvasItem, p: Dictionary) -> void:
	Grapple.ring(c, p["pos"] + Vector2(0, -RING), float(p["grip"].get("jig", 0.0)))


# глиняная кромка поверх стены: светлее крыш вокруг, чтобы было ясно, что тут ходят
static func _strip(i: int) -> ImageTexture:
	if _art.has(i):
		return _art[i]
	var w: int = (LIST[i][2] - LIST[i][1] + 1) * F.T
	var im := Image.create(w, 42, false, Image.FORMAT_RGBA8)
	var clay := Color("c39a68")
	for y in 42:
		for x in w:
			var col := Color(0, 0, 0, 0)
			if y < 5:      # бортик дальше от нас
				col = F.tone(clay, 0.12 - 0.05 * y) if (x / 9 + i) % 7 != 0 or y > 1 else col
			elif y < 32:
				col = F.tone(clay, (F.h(x / 5, y / 3, 700 + i) - 0.5) * 0.12 + (F.h(x, y, 701) - 0.5) * 0.06 - (0.16 if y < 8 else 0.0))
				if F.h(x / 4, y, 702 + i) > 0.965:
					col = Color("e3c78c")      # солома в глине
				elif absf(sin(x * 0.09 + i) * 4.0 + 18.0 - y) < 0.6 and F.h(x / 23, i, 703) > 0.55:
					col = F.tone(clay, -0.28)      # трещина
			elif y < 36:
				col = F.tone(clay, 0.26 if y == 32 else -0.12)
			elif y < 38:
				col = F.INK
			if col.a > 0.0:
				im.set_pixel(x, y, col)
	for x in range(10, w - 6, 26):      # торцы балок под краем
		F.box(im, x - 1, 35, 9, 7, F.INK)
		F.box(im, x, 36, 7, 5, Color("7a4e2c"))
		F.box(im, x + 1, 36, 5, 2, Color("a8703e"))
	_art[i] = ImageTexture.create_from_image(im)
	return _art[i]


static func _draw_roof(g, c: CanvasItem, i: int) -> void:
	var y: float = LIST[i][3] * TS + 17.0 - HIGH
	var x: float = LIST[i][1] * TS
	c.draw_texture_rect(_strip(i), Rect2(x, y - 40.0, _strip(i).get_width() * 1.5, 63.0), false, Color(0.80, 0.77, 0.76))
	var e := ends(i)
	# пожитки хозяев у бортика
	for k in range(1, int((e.y - e.x) / 150.0) + 1):
		var at := Vector2(e.x + k * 150.0 - 60.0, y - 26.0).round()
		if absf(at.x - ring_x(i)) < 60.0 or absf(at.x - far_x(i, 118.0)) < 60.0 or absf(at.x - far_x(i, 30.0)) < 60.0:
			continue
		match (i * 3 + k) % 3:
			0: Pix.spr(c, "urn", at, 3)
			1:      # свёрнутый палас
				c.draw_rect(Rect2(at + Vector2(-27, -15), Vector2(54, 18)), F.INK)
				c.draw_rect(Rect2(at + Vector2(-24, -12), Vector2(48, 12)), Color("a83c3a"))
				c.draw_rect(Rect2(at + Vector2(-24, -12), Vector2(48, 3)), Color("d0624e"))
				for q in 4:
					c.draw_rect(Rect2(at + Vector2(-18 + q * 12, -12), Vector2(3, 12)), Color("e8c06a"))
			2:      # вязанка хвороста
				c.draw_rect(Rect2(at + Vector2(-24, -18), Vector2(48, 21)), F.INK)
				for q in 5:
					c.draw_rect(Rect2(at + Vector2(-21, -15 + q * 3), Vector2(42, 2)), [Color("a8783f"), Color("8a5a34")][q % 2])
				c.draw_rect(Rect2(at + Vector2(-3, -18), Vector2(6, 21)), Color("e0c890"))
	if pair(i) >= 0:      # лаз на чердак
		var at := Vector2(far_x(i, 118.0), y - 14.0).round()
		c.draw_rect(Rect2(at + Vector2(-27, -21), Vector2(54, 27)), F.INK)
		c.draw_rect(Rect2(at + Vector2(-24, -18), Vector2(48, 21)), Color("7a4e2c"))
		c.draw_rect(Rect2(at + Vector2(-18, -12), Vector2(36, 12)), Color("0e0b14"))
		c.draw_rect(Rect2(at + Vector2(-9, -12), Vector2(3, 12)), Color("a8703e"))
		c.draw_rect(Rect2(at + Vector2(6, -12), Vector2(3, 12)), Color("a8703e"))
		c.draw_rect(Rect2(at + Vector2(-9, -6), Vector2(18, 3)), Color("c08a52"))
	if chest(i):
		var at := Vector2(far_x(i, 30.0), y - 16.0).round()
		Pix.shadow(c, at + Vector2(0, -3), 18.0, 0.4)
		Pix.spr(c, "chest", at, 3, 0, false, Color.WHITE if full(g, i) else Color(0.55, 0.55, 0.55))
		if full(g, i):
			g.houses._glint(g, c, at + Vector2(0, -34))


# подсказка у ног: что сделает E
static func draw_high(g, c: CanvasItem) -> void:
	var h = g.hero
	if not on(h) or h.dead or h.ride["down"] >= 0.0:
		return
	var word: String = {"chest": "Открыть сундук", "hatch": "Лаз: на другую крышу", "ring": "Спуститься по верёвке", "": "Спрыгнуть"}[what(g)]
	var key := "ПРОБЕЛ" if what(g) == "" else "E"
	var f := ThemeDB.fallback_font
	var at: Vector2 = h.pos + Vector2(0, -HIGH + 40.0)
	var w := f.get_string_size(key + "  " + word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	c.draw_rect(Rect2(at + Vector2(-w * 0.5 - 10, -18), Vector2(w + 20, 26)), Color(0.05, 0.04, 0.08, 0.78))
	c.draw_string(f, at + Vector2(-w * 0.5, 0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffd76a"))
	c.draw_string(f, at + Vector2(-w * 0.5 + f.get_string_size(key + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffe9b8"))
