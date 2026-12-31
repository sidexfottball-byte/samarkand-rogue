extends RefCounted
# Звездочёт эмира: сова, на крыльях ночное небо. Дерётся светом глаз, ветром крыльев и звёздами.
#   Первая повадка: луч по кругу (зеркало его возвращает, но трескается), пике с высоты по полосе, взмах крыльев, что сносит с ног,
#   падающие звёзды. В воздухе не достать: бей, когда села.
#   Ниже половины гаснет свет: взлетает и рисует на полу созвездие. Пока линии не замкнулись, вор разбивает все пять звёзд ударом,
#   и небо рушится вместе с совой. Не успел: всё внутри контура горит. Отсидеться снаружи нельзя: кто вышел из круга, на того
#   сова пикирует, и небо тем временем замыкается. Между созвездиями двойное пике, быстрый луч и ветер.
# Всё видно заранее по отметкам на полу. Вдвоём: у гостя рисуется по имени шага и его времени; звёзды созвездия считаются
# от F["dir"], разбитые — биты F["left"].

const Arcs := preload("res://boss_arcs.gd")

const CENTER := Vector2(11.0, 6.2)      # середина зала (клетки)
const HIGH := 170.0                     # на какой высоте кружит
const RISE := 0.55
const HOVER := 1.15                     # ведёт тенью за вором
const LOCK := 0.45                      # полоса на полу: сейчас ударит
const DIVE := 0.36
const LAND := [0.95, 0.75]              # села после пике: тут бить
const GUST := 0.72
const SKY_EVERY := 19.0
const SKY_STEP := 1.1                   # через столько появляется следующая линия
const SKY_GRACE := 1.0
const BURN := 0.7
const FALL := 0.45                      # падает вместе с небом
const DOWN := 2.4                       # и лежит: награда за разбитое созвездие
const NODES := 5
const REACH := 84.0                     # с какого расстояния удар разбивает звезду
const SPREAD := Vector2(262.0, 158.0)
const SKY := ["ow_sky", "ow_hunt", "ow_swoop"]      # пока созвездие замыкается; сколько прошло — F["lamp_s"] (едет и другу)
const GAP := 34.0                       # дальше этого от контура — значит вышел
const OUT_WAIT := 0.8                   # столько можно побыть снаружи: перебежать от звезды к звезде
const EARLY := 1.4                      # в начале есть время войти в круг
const HUNT := 0.7                       # полоса на полу к беглецу
const SWOOP := 0.6
const SWOOP_LOW := 0.6                  # на этой доле пути сова у пола


static func lift(F: Dictionary) -> float:
	var st: float = F["st"]
	match F["step"]:
		"ow_rise": return HIGH * smoothstep(0.0, 1.0, st / RISE)
		"ow_aim", "ow_sky", "ow_hunt": return HIGH
		"ow_swoop":
			var u := clampf(st / SWOOP, 0.0, 1.0)
			return HIGH * (1.0 - u / SWOOP_LOW if u < SWOOP_LOW else smoothstep(SWOOP_LOW, 1.0, u))
		"ow_dive": return HIGH * (1.0 - clampf(st / DIVE, 0.0, 1.0))
		"ow_burn": return HIGH * (1.0 - clampf((st - 0.3) / (BURN - 0.3), 0.0, 1.0))
		"ow_fall": return HIGH * (1.0 - pow(clampf(st / FALL, 0.0, 1.0), 2.0))
	return 0.0


# высоко в небе клинком не достать
static func high(F: Dictionary) -> bool:
	return lift(F) > 40.0


static func center(B, g) -> Vector2:
	return B.at(g, CENTER.x, CENTER.y)


static func node(B, g, k: int) -> Vector2:
	var v := Vector2.from_angle((B.F["dir"] as Vector2).angle() + k * TAU / NODES)
	return center(B, g) + Vector2(v.x * SPREAD.x, v.y * SPREAD.y)


static func broken(F: Dictionary, k: int) -> bool:
	return int(F.get("left", 0)) & (1 << k) != 0


# ---------- голова ----------

static func think(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	for p in g.props:
		if p.get("mirror", false) and p["set"] > 0.0:
			p["set"] = maxf(0.0, p["set"] - dt)
			if p["set"] == 0.0:
				p["kind"] = "use"
	var two: bool = F["phase"] > 1
	match F["step"]:
		"walk": _walk(B, g, e, dt, to)
		"warm":      # тонкий луч показывает, откуда пойдёт
			e.face = F["beam"]
			if F["st"] > 0.8:
				B._to("beam")
		"beam":
			F["beam"] += dt * F["turn"] * (1.7 if two else 1.25)
			e.face = F["beam"]
			for p in g.props:
				if p.get("mirror", false) and p["set"] > 0.0 and absf(angle_difference(F["beam"], (p["pos"] - e.pos).angle())) < 0.09:
					p["set"] = 0.0      # от своего же луча зеркало трескается: второй раз тем же не поймать
					p["cracked"] = true
					g._float("Зеркало треснуло", p["pos"] + Vector2(-70, -60), Color("cfe8ff"))
					B._burn(g, e, 8)
					return
			if F["st"] > (3.4 if two else 4.2):
				F["beam"] = -1.0
				B._rest(1.3)
		"stars":
			e.anim = "alert"
			if F["st"] > (2.4 if two else 2.2):
				e.anim = ""
				B._rest(1.2)
		"ow_rise":
			e.face = to.angle()
			if F["st"] > RISE:
				if F.get("sky", false):
					_start_sky(B, g, e)
				else:
					B._to("ow_aim")
		"ow_aim": _aim(B, g, e, dt, to)
		"ow_dive":
			var wall: bool = B._dash(g, e, F["dir"], F.get("run", 800.0), dt)
			if F["st"] > DIVE or wall and F["st"] > 0.1:      # в стене не вязнет: просто садится
				B._to("ow_land")
				g.shake = 0.3
				g._sfx("crash", e.pos, -6.0)
				g.juice.dust(e.pos, 16, Vector2.ZERO, 1.4)
		"ow_land":
			if F["st"] > LAND[1 if two else 0]:
				if int(F.get("jumps", 0)) > 0:
					F["jumps"] -= 1
					_rise(B, g, e, false)
				else:
					B._to("walk")
		"ow_gust":
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > GUST + 0.4:
				if two:      # ветер снёс, и туда же сыплются звёзды
					_stars(B, g, 3)
				else:
					B._rest(0.8)
		"ow_sky", "ow_hunt", "ow_swoop": _sky(B, g, e, dt)
		"ow_burn":
			if F["st"] > BURN:
				B._rest(1.0)
		"ow_fall":
			if F["st"] > FALL and F["st"] - dt <= FALL:
				g.shake = 0.55
				g._sfx("crash", e.pos, 2.0)
				g.juice.dust(e.pos, 26, Vector2.ZERO, 1.8)
			if F["st"] > FALL + DOWN:
				B._rest(0.5)
		_:
			B._to("walk")


# кружит поодаль от вора и выбирает, чем ударить
static func _walk(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var two: bool = F["phase"] > 1
	var c := center(B, g)
	var side: Vector2 = (c - g.hero.pos).normalized() if c.distance_to(g.hero.pos) > 40.0 else Vector2.UP
	if B._go(g, e, c + side * 90.0, 150.0, dt):
		e.moving = false
	e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 6.0))
	if F["st"] < (0.55 if two else 0.9):
		return
	var t: float = F["t"]
	if two and t >= F.get("sky_at", 0.0):
		F["sky_at"] = t + SKY_EVERY
		_rise(B, g, e, true)
		return
	if to.length() < 130.0 and t >= F.get("gust_at", 0.0):      # подошёл вплотную: крылом по воздуху
		F["gust_at"] = t + 8.0
		_gust(B, g, e, to)
		return
	F["n"] += 1
	match int(F["n"]) % 4:
		1: _beam(B, g, e, to)
		3: _stars(B, g, 9 if two else 5)
		_:      # пике чаще всего: после него и бить
			F["jumps"] = 1 if two else 0
			_rise(B, g, e, false)


static func _beam(B, g, e, to: Vector2) -> void:
	var F: Dictionary = B.F
	F["turn"] = -1.0 if int(F["n"]) % 8 == 5 else 1.0
	F["beam"] = to.angle() - 1.5 * F["turn"]
	g._sfx("fire_hit", e.pos, -4.0)
	B._to("warm")


static func _stars(B, g, n: int) -> void:
	for k in n:
		var p: Vector2 = g.hero.pos if k % 3 == 0 else B.at(g, randf_range(1.0, 21.0), randf_range(2.4, 11.2))
		_star(B, g, p, 1.0 + k * 0.2)
	B._to("stars")


static func _star(B, g, p: Vector2, wait: float) -> void:
	B.mark(g, "circle", {"at": p, "r": 66.0, "max": wait, "star": true, "done": B._star_down.bind(g)})


static func _rise(B, g, e, sky: bool) -> void:
	B.F["sky"] = sky
	B.F["marks"] = B.F["marks"].filter(func(m): return m.get("star", false))
	B._to("ow_rise")
	g._sfx("leap", e.pos, 2.0, 0.05)
	g.juice.dust(e.pos, 12, Vector2.ZERO, 1.3)


# висит: тень ползёт за вором, потом замирает и на полу ложится полоса
static func _aim(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	if F["st"] < HOVER - LOCK:
		var away: Vector2 = (e.pos - g.hero.pos).normalized() if to.length() > 1.0 else Vector2.UP
		B._go(g, e, g.hero.pos + away * 210.0, 330.0, dt)
		e.pos.y = maxf(e.pos.y, B.top(g))
		e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 10.0))
		F["locked"] = false
		return
	if not F.get("locked", false):
		F["locked"] = true
		var d := to.normalized() if to.length() > 1.0 else Vector2.DOWN
		F["dir"] = d
		var far := to.length() + 70.0
		F["run"] = far / DIVE
		B.mark(g, "line", {"at": e.pos, "dir": d, "len": far, "wide": 66.0, "max": LOCK, "dmg": 0, "cry": "roar"})
	e.face = (F["dir"] as Vector2).angle()
	if F["st"] > HOVER:
		F["hit"] = false
		B._to("ow_dive")
		g._sfx("sw_heavy", e.pos, 2.0, 0.1)


static func _gust(B, g, e, to: Vector2) -> void:
	var F: Dictionary = B.F
	var d := to.normalized() if to.length() > 1.0 else Vector2.DOWN
	F["dir"] = d
	e.face = d.angle()
	B._to("ow_gust")
	B.mark(g, "cone", {"at": e.pos, "dir": d, "len": 330.0, "half": 0.62, "max": GUST, "dmg": 0, "cry": "sw_light", "caught": func():
		g.hero.kb = d * 950.0
		g._float("Сносит!", g.hero.pos + Vector2(-34, -108), Color("cfe8ff"))})


# ---------- созвездие ----------

static func _start_sky(B, g, e) -> void:
	var F: Dictionary = B.F
	F["left"] = 0
	F["dir"] = Vector2.from_angle(randf() * TAU)
	F["fall_at"] = 1.5
	F["lamp_s"] = 0.0
	F["out_t"] = [0.0, 0.0]
	F["calm"] = EARLY
	F["last"] = false
	B._to("ow_sky")
	g._sfx("shout", e.pos, -2.0)
	g._float("Бей по звёздам!", center(B, g) + Vector2(-72, -60), Color("fff6dc"))


static func _sky(B, g, e, dt: float) -> void:
	var F: Dictionary = B.F
	F["lamp_s"] += dt
	var long: float = F["lamp_s"]
	if int(F.get("left", 0)) == (1 << NODES) - 1:
		B._to("ow_fall")
		g._sfx("good", null, 0.0)
		g._float("Небо рухнуло!", e.pos + Vector2(-70, -150), Color("9fe8c8"))
		F["marks"] = []
		return
	if long > F.get("fall_at", 1.5):      # пока вор бегает, звёзды падают и на него
		F["fall_at"] = long + 1.5
		_star(B, g, g.hero.pos, 0.95)
		_star(B, g, node(B, g, randi() % NODES), 1.3)
	var away := _watch(B, g, dt)
	match F["step"]:
		"ow_sky":
			B._go(g, e, center(B, g), 260.0, dt)
			e.face = (g.hero.pos - e.pos).angle()
			var shut := long > SKY_STEP * NODES + SKY_GRACE
			if shut and not F["last"] and not away.is_empty():      # замкнулось, а кто-то снаружи: сперва за ним
				F["last"] = true
				_hunt(B, g, e, away[0]["pos"])
			elif shut:
				B._to("ow_burn")
				F["marks"] = []
			elif long > F["calm"]:
				for q in away:
					if q["long"] > OUT_WAIT:
						_hunt(B, g, e, q["pos"])
						break
		"ow_hunt":
			e.face = (F["way"] as Vector2).angle()
			if F["st"] > HUNT:
				F["hit"] = false
				B._to("ow_swoop")
				g._sfx("sw_heavy", e.pos, 2.0, 0.1)
		"ow_swoop":
			B._dash(g, e, F["way"], F["run"], dt)
			if F["st"] > SWOOP:
				F["calm"] = long + 1.2
				F["out_t"] = [0.0, 0.0]
				B._to("ow_sky")


# кто из воров сейчас вне круга и как долго: [{pos, long}]
static func _watch(B, g, dt: float) -> Array:
	var F: Dictionary = B.F
	var host = g.net.me if g.net.swapped else g.hero      # вдвоём g.hero бывает другом
	var both: Array = [host, g.net.ghost if g.net.boss.both(g) else null]
	var out := []
	for i in 2:
		var h = both[i]
		if h == null or h.dead or not outside(B, g, h.pos):
			F["out_t"][i] = maxf(0.0, F["out_t"][i] - dt * 0.6)
			continue
		F["out_t"][i] += dt
		out.append({"pos": h.pos, "long": F["out_t"][i]})
	out.sort_custom(func(a, b): return a["long"] > b["long"])
	return out


static func outside(B, g, p: Vector2) -> bool:
	var pts := figure(B, g)
	if pts.size() < 3 or Geometry2D.is_point_in_polygon(p, pts):
		return false
	for i in pts.size():
		if Geometry2D.get_closest_point_to_segment(p, pts[i], pts[(i + 1) % pts.size()]).distance_to(p) <= GAP:
			return false
	return true


static func _hunt(B, g, e, p: Vector2) -> void:
	var F: Dictionary = B.F
	var v: Vector2 = p - e.pos
	var d := v.normalized() if v.length() > 1.0 else Vector2.DOWN
	var far := maxf(v.length(), 90.0) / SWOOP_LOW
	F["way"] = d
	F["run"] = far / SWOOP
	e.face = d.angle()
	B.mark(g, "line", {"at": e.pos, "dir": d, "len": far, "wide": 66.0, "max": HUNT, "dmg": 0, "cry": "roar"})
	B._to("ow_hunt")
	g._float("Из круга не уйти!", center(B, g) + Vector2(-84, -60), Color("ffd0a0"))


# ---------- то, что у каждого на своём экране ----------

# целые звёзды по кругу: из них и фигура. Разбил часть — фигура меньше
static func figure(B, g) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in NODES:
		if not broken(B.F, k):
			pts.append(node(B, g, k))
	return pts


static func inside_figure(B, g, p: Vector2) -> bool:
	return figure(B, g).size() > 2 and not outside(B, g, p)


# каждый кадр после шага вора (зовёт bosses.gd): удар разбивает звезду, замкнутое небо жжёт
static func hold(B, g, _e, _dt: float) -> void:
	var F: Dictionary = B.F
	var h = g.hero
	if F["over"] != "":
		return
	if F["step"] != "ow_burn":
		F["burned"] = false
	elif not F.get("burned", false) and F["st"] >= 0.28:
		F["burned"] = true
		g.shake = 0.5
		g._sfx("blast", null, -2.0)
		g._flash(center(B, g), 460.0, 1.3, 0.55, Color(0.85, 0.92, 1.0))
		g.fx.fire_hit(center(B, g), true)
		for k in NODES:
			g.fx.fire_hit(node(B, g, k), false)
		if not h.dead and inside_figure(B, g, h.pos):
			g._hurt_hero(2, h.pos + Vector2(0, 1), false)
			if B.F.is_empty():
				return
	var swing: bool = h.atk_t > 0.0 and not h.dead
	if F["step"] in SKY and swing and not F.get("swung", false):
		var aim := Vector2.from_angle(h.face)
		for k in NODES:
			var v: Vector2 = node(B, g, k) - h.pos
			if not broken(F, k) and v.length() < REACH and (v.length() < 50.0 or absf(aim.angle_to(v)) < 1.5):
				F["left"] = int(F.get("left", 0)) | (1 << k)
				g._sfx("clash", node(B, g, k), 0.0, 0.1)
				g.juice.sparks(node(B, g, k) + Vector2(0, -10), -PI * 0.5, 14, Color("fff0b0"))
				g.shake = maxf(g.shake, 0.2)
				if F.get("far", false):
					g.net.boss.star(g, k)
	F["swung"] = swing


# пике задевает того вора, что на этом экране
static func touch(B, g, e) -> void:
	var F: Dictionary = B.F
	var low: bool = F["step"] == "ow_dive" and F["st"] > DIVE * 0.35 or F["step"] == "ow_swoop" and lift(F) < 60.0
	if low and not F.get("hit", false) and e.pos.distance_to(g.hero.pos) < 52.0:
		F["hit"] = true
		g._hurt_hero(1, e.pos)


# ---------- рисунок на полу ----------

static func draw_low(B, g, c: CanvasItem) -> void:
	var F: Dictionary = B.F
	var step: String = F["step"]
	if not (step in SKY or step == "ow_burn"):
		return
	var st: float = F["st"] if step == "ow_burn" else float(F.get("lamp_s", 0.0))
	var pts := figure(B, g)
	var all := PackedVector2Array(pts)
	if not pts.is_empty():
		all.append(pts[0])
	if step == "ow_burn":      # контур вспыхивает и гаснет
		var u := clampf((st - 0.2) / (BURN - 0.2), 0.0, 1.0)
		if pts.size() > 2:
			c.draw_colored_polygon(pts, Color(0.92, 0.96, 1.0, 0.95 * (1.0 - u)))
			c.draw_polyline(all, Color(1.0, 0.95, 0.7, 1.0 - u * 0.6), 22.0 * (1.0 - u) + 4.0)
			for p in pts:
				_star_shape(c, p, 46.0 * (1.0 - u) + 12.0, Color(1.0, 0.98, 0.85, 1.0 - u))
		return
	var full := clampf(st / (SKY_STEP * NODES + SKY_GRACE), 0.0, 1.0)
	if pts.size() > 2:      # что сгорит, когда замкнётся
		c.draw_colored_polygon(pts, Color(0.35, 0.55, 1.0, 0.14 + 0.3 * full * full))
	var last := st > SKY_STEP * NODES      # замкнулось: сейчас вспыхнет
	for i in pts.size():      # контур виден сразу, линии загораются по одной
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		c.draw_dashed_line(a, b, Color(0.75, 0.86, 1.0, 0.8), 3.0, 10.0)
		var u := clampf(st / SKY_STEP - i, 0.0, 1.0)
		if u > 0.0:
			var z := a.lerp(b, u)
			var hot := Color(1.0, 0.55, 0.3) if last and int(st * 12.0) % 2 == 0 else Color(0.82, 0.93, 1.0)
			c.draw_line(a, z, Color(hot, 0.35), 18.0)
			c.draw_line(a, z, hot, 6.0)
			c.draw_line(a, z, Color.WHITE, 2.0)
	for k in NODES:
		var p := node(B, g, k)
		if broken(F, k):
			for q in 5:
				var v := Vector2.from_angle(q * TAU / 5.0 + k)
				c.draw_line(p + v * 9.0, p + v * 21.0, Color(0.6, 0.68, 0.95, 0.8), 3.0)
			continue
		var beat := 1.0 + 0.12 * sin(st * 6.0 + k)
		c.draw_circle(p, 40.0 * beat, Color(1.0, 0.9, 0.55, 0.2))
		c.draw_circle(p, 27.0 * beat, Color(1.0, 0.92, 0.6, 0.3))
		_star_shape(c, p, 28.0 * beat, Color("15121a"))
		_star_shape(c, p, 23.0 * beat, Color("ffd45a"))
		_star_shape(c, p, 13.0 * beat, Color("fff6c8"))


static func _star_shape(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for q in 10:
		pts.append(p + Vector2.from_angle(q * TAU / 10.0 - PI / 2.0) * (r if q % 2 == 0 else r * 0.45))
	c.draw_colored_polygon(pts, col)


# сбоку крылья видны ребром, поэтому сова вполоборота: вниз-вбок или вверх-вбок
static func turned(v: Vector2) -> Vector2:
	if absf(v.y) < 0.6 * absf(v.x):
		return Vector2(signf(v.x), 1.0 if v.y >= -0.1 else -1.0).normalized()
	return v
