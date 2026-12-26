extends RefCounted
# Батут: сыромятная кожа, натянутая на раму. Наступил или прыгнул на неё — прогнулась и подбросила, куда держишь клавиши.
# Пробел, пока кожа прогнута: выше и дальше. Клавиши отпущены — прыгает на месте, можно ждать, пока уйдёт маятник.
# В городе рамы кожевников стоят у канатов: с них вор взлетает прямо на край крыши, без лестницы.
# В старых лазах (vaults.gd): 'j' кожа на полу, 'k' кожа над провалом, 'D' высокий уступ, на него иначе не забраться.
# Полёт — обычное сальто (leaps.gd, tents.gd): leap["skin"] — на какую кожу летит, leap["shelf"] — на уступ.
const TS := 48.0
const Lanes := preload("res://lanes.gd")
const Pix := preload("res://pix.gd")
const Tents := preload("res://tents.gd")
const HALF := Vector2(40, 27)      # где кожа ловит ногу
const SINK := 0.24                 # столько она прогибается: успей нажать Пробел
const FAR := 236.0
const BOOST := 346.0
const NEXT := 306.0                # до соседней кожи
const TALL := 66.0                 # уступ над полом
const WALK := 175.0
const DEEP := -7                   # кожа в старом лазе, у городских тут номер района
const ROOMS := {
	"skins": [
		"########################",
		"########################",
		".....DDD.....oooooo.....",
		".....DDD.....oooooo.....",
		"S..j.DDD....joooooo.....",
		".....DDD.....oooooo.....",
		".....DDD.....oooooo.....",
		"########################",
		"########################"],
	"skinmix": [
		"##########################",
		"##########################",
		"....ooooooooooooooooo.....",
		"....ooooooooooooooooo.....",
		"S..joooookoopookooooo.....",
		"....ooooooooooooooooo.....",
		"....ooooooooooooooooo.....",
		"##########################",
		"##########################"],
}

static var list: Array = []        # {pos, hit, key, prop}
static var was := Vector2.ZERO


# ---------- расстановка ----------

static func cell(g, ch: String, c: Vector2i, u: Vector2) -> bool:
	match ch:
		"j", "k":
			if ch == "k":
				g.Vaults._pit(g, c, true)
			_put(g, u + Vector2(0, 0.5), ch == "k", DEEP)
		"D":
			g._prop("vault_shelf", u.x, u.y, [[Vector2.ZERO, 23.0]], false, "deco", {"draw": func(_c, _p): pass})
			g.Vaults.run["shelf"] = g.Vaults.run.get("shelf", {}).merged({c: true})
		_: return false
	return true


static func _put(g, v: Vector2, hung: bool, home) -> void:
	var p: Dictionary = g._prop("skin", v.x, v.y, [] if hung else [[Vector2(-12, -4), 12.0], [Vector2(12, -4), 12.0]], false, "deco")
	var t := {"pos": p["pos"], "hit": -9.0, "prop": p, "hung": hung, "home": home}
	list.append(t)
	p["draw"] = func(cv, _q): _draw(g, cv, t)


# те, что в этом месте: в домах городских нет, и наоборот
static func near(g) -> Array:
	if g.houses.on and not g.Vaults.on(g):
		return []
	return list.filter(func(t): return (t["home"] == DEEP) == g.Vaults.on(g))


static func clear(home: int) -> void:
	list = list.filter(func(t): return t["home"] != home)


# у могил и мечетей не прыгают: ни в самих этих местах, ни у их ограды
const HOLY := ["oldgrave", "shahizinda", "gur", "bibi", "registan"]
const AWAY := 5
const SPOTS := [Vector2(60, 130), Vector2(60, -130), Vector2(30, 150), Vector2(30, -150), Vector2(110, 120), Vector2(110, -120), Vector2(80, 170), Vector2(80, -170), Vector2(150, 110), Vector2(150, -110), Vector2(190, 60), Vector2(190, -80), Vector2(140, 180), Vector2(140, -180),
	Vector2(60, 200), Vector2(60, -200), Vector2(200, 130), Vector2(200, -130), Vector2(230, 20), Vector2(230, -40), Vector2(20, 230), Vector2(20, -230), Vector2(110, 230), Vector2(110, -230)]
static func _apart(at: Vector2) -> bool:
	for q in Lanes.CELLS:
		if q[0] in HOLY and Rect2(q[1]).grow(AWAY).has_point(at / TS):
			return false
	return true


# у канатов города, на той стороне, где есть место
static func fill(g, c: Dictionary) -> void:
	clear(c["n"])
	for i in g.Ropes.by:
		var r: Dictionary = g.Ropes.by[i]
		if g.Ropes.where(i) != c["id"] or c["id"] in HOLY:
			continue
		var spot := Vector2.INF
		for clear in [62.0, 44.0]:
			for side in ([0] if r.get("perch", false) else [0, 1]):
				var from: Vector2 = g.Ropes.foot(r, side)
				for d: Vector2 in SPOTS:
					var at := from + Vector2(d.x * (1.0 if side == 0 else -1.0), d.y)
					if spot == Vector2.INF and Tents._room(g, at, clear) and _clear(g, at) and g._los(at, from + Vector2(20.0 if side == 0 else -20.0, 0)):
						spot = at
				for n in [150.0, 210.0, 270.0, 320.0] if clear < 50.0 else []:      # тесно: ищем по кругу
					for k in 24:
						var at: Vector2 = from + Vector2.from_angle(k * TAU / 24.0) * n
						if spot == Vector2.INF and Tents._room(g, at, clear) and _clear(g, at) and g._los(at, from + Vector2(20.0 if side == 0 else -20.0, 0)):
							spot = at
		if spot != Vector2.INF:
			_put(g, spot.round() / TS - c["org"], false, c["n"])


static func _clear(g, at: Vector2) -> bool:
	return _apart(at) and Tents.list.all(func(t): return absf(t["pos"].x - at.x) > 120.0 or absf(t["pos"].y - at.y) > 90.0) and list.all(func(t): return t["pos"].distance_to(at) > 150.0)


# ---------- вор ----------

static func on(h) -> bool:
	return h.ride != null and h.ride.get("how", "") in ["skin", "shelf"]


# наступил на кожу. Зовёт игра после шага вора; true — дальше его ведём мы
static func tick(g) -> bool:
	var h = g.hero
	if on(h):
		return true
	if h.roll_t > 0.0 and h.leap.has("off_skin") and g.Leaps.u(h) < 0.8:
		return true                # летит: яма под ним не в счёт
	_ghost(g)
	var step: Vector2 = h.pos - was
	was = h.pos
	if h.ride != null or h.dead or h.roll_t > 0.0 or h.faint_t > 0.0 or h.rope != null or h.hide != null or h.steal != null or h.pick != null or h.carry != null or g.hero_drag != null or h.sneaking:
		return false
	if g.inp["move"].length() < 0.1 or step.length() > 60.0:
		return false
	for t in near(g):
		var d: Vector2 = t["pos"] - h.pos
		if absf(d.x) < HALF.x and absf(d.y) < HALF.y and d.dot(g.inp["move"]) > 0.0 and not t["prop"].get("gone", false):
			step_on(g, t, g.inp["move"].normalized())
			return true
	return false


static func step_on(g, t: Dictionary, dir: Vector2, boost := false) -> void:
	var h = g.hero
	g._leave_everything()
	h.roll_t = 0.0
	h.leap = {}
	h.kb = Vector2.ZERO
	h.grip = false
	h.charge = 0.0
	h.ward_on = false
	h.ride = {"how": "skin", "t": 0.0, "at": t, "from": h.pos, "dir": dir, "boost": boost}
	t["hit"] = g.time
	g._sfx("flap", null, 1.0, 0.1)
	g._sfx("creak", null, -8.0, 0.1)
	g._noise(h.pos, 2.6 * g._quiet_k(), true)


# вор на коже или на уступе. Зовёт tricks.ride
static func ride(g, dt: float) -> void:
	var h = g.hero
	h.crowd = false
	h.sneaking = false
	h.kb = Vector2.ZERO
	h.ride["t"] += dt
	if h.ride["how"] == "shelf":
		_walk(g, dt)
		return
	h.moving = false
	h.step_dir = Vector2.ZERO
	var r: Dictionary = h.ride
	var move: Vector2 = g.inp["move"]
	if move.length() > 0.1:
		h.face = move.angle()
	if g.inp["roll"] and r["t"] > 0.02:
		g.inp["roll"] = false
		r["boost"] = true
	h.pos = r["from"].lerp(r["at"]["pos"], clampf(r["t"] / 0.06, 0.0, 1.0))
	if r["t"] >= SINK:
		toss(g, r["at"], move.normalized() if move.length() > 0.1 else Vector2.ZERO, r["boost"])


# подбросило
static func toss(g, t: Dictionary, dir: Vector2, boost: bool) -> void:
	var h = g.hero
	var from: Vector2 = t["pos"]
	h.ride = null
	h.pos = from
	t["hit"] = g.time
	g._sfx("sw_light", null, 1.0 if boost else -3.0, 0.1)
	g._sfx("flap", null, -2.0, 0.15)
	if boost:
		g.fx.ring(from + Vector2(0, -14), 12.0, 60.0, Color(1.0, 0.92, 0.66, 0.8), 0.28, 4.0)
		g.tutor.tips.learn("skin")
	if dir == Vector2.ZERO:
		_fly(g, t, from + Vector2(0, 0.5), 150.0 if boost else 96.0, {"skin": t})
		return
	if g.Vaults.on(g):
		_deep(g, t, dir, boost)
	else:
		_city(g, t, dir, boost)


static func _fly(g, t: Dictionary, to: Vector2, high: float, more: Dictionary, land := 0.0) -> void:
	var h = g.hero
	Tents._fly(g, t["pos"], to, 0.0, high)
	if land > 0.0:
		h.leap["land"] = land
	h.leap["off_skin"] = true
	h.leap.merge(more, true)
	h.breath = 1.0


static func _city(g, t: Dictionary, dir: Vector2, boost: bool) -> void:
	var from: Vector2 = t["pos"]
	var roof: Array = Tents._ledge(g, from, dir)
	if not roof.is_empty():
		_fly(g, t, g.Ropes.foot(roof[0], roof[1]), 84.0, {"roof": roof}, float(g.Ropes.HIGH))
		return
	var tent = Tents.find(from, dir, Tents.FAR if boost else Tents.REACH)
	if tent != null and absf(angle_difference(dir.angle(), (tent["pos"] - from).angle())) < 0.6:
		_fly(g, t, tent["pos"] + Vector2(0, 3), 84.0, {"tent": tent}, Tents.HIGH)
		return
	for far in [230.0, 190.0, 150.0, 110.0, 70.0] if boost else [140.0, 110.0, 80.0, 60.0]:
		for a in [0.0, 0.3, -0.3, 0.7, -0.7]:
			var to: Vector2 = from + dir.rotated(a) * far
			if Tents._open(g, to, from):
				_fly(g, t, to, 120.0 if boost else 84.0, {"stomp": true})
				return
	_fly(g, t, from + Vector2(0, 0.5), 96.0, {"skin": t})


static func _deep(g, t: Dictionary, dir: Vector2, boost: bool) -> void:
	var from: Vector2 = t["pos"]
	var high := 130.0 if boost else 92.0
	# соседняя кожа
	var best = null
	for o in near(g):
		var d: Vector2 = o["pos"] - from
		if not is_same(o, t) and d.length() < (BOOST if boost else NEXT) and d.normalized().dot(dir) > 0.86 and (best == null or d.length() < from.distance_to(best["pos"])):
			best = o
	if best != null:
		_fly(g, t, best["pos"], high, {"skin": best})
		return
	# уступ
	for k in range(4, 24):
		var p: Vector2 = from + dir * k * 10.0
		if shelf(g, p):
			var to: Vector2 = p + dir * 30.0
			_fly(g, t, to if shelf(g, to) else p, high, {"shelf": true}, TALL)
			return
		if g._blocked(p, 8.0):
			break
	var land: Dictionary = g.Vaults.Acro.settle(g, from, dir, from + dir * (BOOST if boost else FAR))
	_fly(g, t, land["at"], high, {})
	if land["ok"] == "lip":
		g.hero.leap["grab"] = {"lip": land["lip"], "dir": dir}
		g.hero.leap["down"] = true


# долетел. Зовёт Leaps.advance
static func land(g) -> void:
	var h = g.hero
	var l: Dictionary = h.leap
	h.roll_t = 0.0
	h.leap = {}
	if l.has("skin"):
		h.pos = l["skin"]["pos"]
		step_on(g, l["skin"], h.roll_dir)
		return
	h.ride = {"how": "shelf", "t": 0.0}
	g._sfx("step_stone", null, 0.0)
	g.juice.dust(h.pos + Vector2(0, -TALL), 5, Vector2.ZERO, 0.9, g._dust_col(h.pos))


# ---------- уступ ----------

static func shelf(g, p: Vector2) -> bool:
	return g.Vaults.on(g) and g.Vaults.run.get("shelf", {}).has(Vector2i(((p - g.Vaults.at(g, 0, 0)) / TS).floor()))


static func _walk(g, dt: float) -> void:
	var h = g.hero
	var move: Vector2 = g.inp["move"]
	h.moving = move.length() > 0.1
	h.step_dir = Vector2.ZERO
	if g.inp["roll"] and h.ride["t"] > 0.1:
		g.inp["roll"] = false
		var dir: Vector2 = move.normalized() if h.moving else Vector2.from_angle(h.face)
		h.ride = null
		g.Vaults.Acro.throw_off(g, dir, h.pos + dir * 190.0)
		h.leap["top"] = TALL
		return
	if not h.moving:
		return
	h.face = move.angle()
	var step: Vector2 = move.normalized() * WALK * dt
	h.gait = fposmod(h.gait + step.length() / 6.0, 12.0)
	if shelf(g, h.pos + step):
		h.pos += step
		h.step_dir = step
		return
	# вбок, вдоль стены
	for s: Vector2 in [Vector2(step.x, 0), Vector2(0, step.y)]:
		if s.length() > 0.2 and shelf(g, h.pos + s):
			h.pos += s
			h.step_dir = s
			return
	var to := Vector2.INF
	for side in [0.0, 18.0, -18.0, 32.0, -32.0]:      # прямо под ногами стена: спрыгнет чуть вбок
		for far in [40.0, 30.0, 22.0]:
			var p: Vector2 = h.pos + move.normalized() * far + move.normalized().orthogonal() * side
			if to == Vector2.INF and not g._blocked(p, 12.0) and not shelf(g, p):
				to = p
	if to == Vector2.INF:
		return
	h.ride = null
	h.pos = to
	g.Leaps.drop(g, false)
	h.leap["drop"] = TALL


# ---------- друг ----------

static func _ghost(g) -> void:
	var o = g.net.ghost
	if o == null or o.roll_t <= 0.0 or o.dodge != "somersault":
		return
	var k: float = g.Leaps.u(o)
	if k > 0.12 and k < 0.80:
		return
	for t in near(g):
		if g.time - float(t["hit"]) > 0.3 and absf(t["pos"].x - o.pos.x) < HALF.x and absf(t["pos"].y - o.pos.y) < HALF.y:
			t["hit"] = g.time


# ---------- рисунок ----------

static func _dip(g, t: Dictionary) -> float:
	if g.hero.ride != null and g.hero.ride.get("how", "") == "skin" and is_same(g.hero.ride["at"], t):
		return 20.0 * sin(clampf(g.hero.ride["t"] / SINK, 0.0, 1.0) * PI * 0.62)
	return Tents.dip(g.time, t["hit"]) * -0.8 if g.time - float(t["hit"]) < 1.6 else 0.0


static var _skins := {}           # место → готовая кожа без прыгуна
# кожа рядами по 3 точки: середина прогибается
static func _hide(b: Vector2, up: float, d: float, put: Callable) -> void:
	for row in 16:
		var v := (row - 7.5) / 8.0
		var half := 36.0 - 5.0 * v * v * 1.0 - (3.0 if row in [0, 15] else 0.0)
		half -= 3.0 * absf(sin(v * 7.0))
		for col in 26:
			var u := (col - 12.5) / 13.0
			var x := u * 39.0
			if absf(x) > half:
				continue
			var sag := d * (1.0 - u * u) * (1.0 - v * v)
			var y := v * 24.0 - 12.0 - up * 0.3 + sag
			var tone := 0.06 * sin(u * 3.0 + v * 2.0) - 0.10 * v - clampf(sag, -8.0, 20.0) * 0.012
			var col0 := Color("c99b66")
			if sin(u * 4.1 + b.x) + sin(v * 3.7 + u * 2.0 + b.y) > 1.05:
				col0 = Color("8a5a36")             # тёмные пятна шкуры
			if absf(x) > half - 3.5 or row in [0, 15]:
				col0 = Color("6a4124")
			put.call((b + Vector2(x - 1.5, y - 1.5)).round(), col0.lightened(tone) if tone > 0.0 else col0.darkened(-tone))


# рама из жердей, на ней кожа с пятнами, стянутая ремнями
static func _draw(g, c: CanvasItem, t: Dictionary) -> void:
	var b: Vector2 = t["pos"]
	var up := 16.0
	var d := _dip(g, t)
	var ink := Color("20140f")
	if t["hung"]:                  # над провалом: четыре верёвки от стен
		for v: Vector2 in [Vector2(-38, -40), Vector2(38, -40), Vector2(-38, 8), Vector2(38, 8)]:
			var far := b + Vector2(v.x * 1.2, -150.0 if v.y < 0.0 else 78.0)
			c.draw_line(b + v, far, ink, 6.0)
			c.draw_line(b + v, far, Color("a8783f"), 3.0)
	else:
		Pix.shadow(c, b + Vector2(0, 6), 50.0, 0.42)
		for x in [-42.0, 42.0]:
			for y in [-34.0, 14.0]:
				c.draw_rect(Rect2(b.x + x - 4.5, b.y + y - 12.0, 9, 20), ink)
				c.draw_rect(Rect2(b.x + x - 3, b.y + y - 12.0, 6, 18), Color("7a5230"))
	# тёмное под кожей
	c.draw_rect(Rect2(b + Vector2(-39, -36 - up * 0.3), Vector2(78, 48)), Color(0.05, 0.03, 0.04, 0.8))
	# кожа: в покое это готовая картинка, на прыжке рисуется по точкам
	if d == 0.0:
		var o := b.round() - Vector2(48, 48)
		if not _skins.has(b):
			var im := Image.create_empty(96, 64, false, Image.FORMAT_RGBA8)
			_hide(b, up, 0.0, func(at: Vector2, col: Color): im.fill_rect(Rect2i(Vector2i(at - o), Vector2i(3, 4)), col))
			_skins[b] = ImageTexture.create_from_image(im)
		c.draw_texture(_skins[b], o)
	else:
		_hide(b, up, d, func(at: Vector2, col: Color): c.draw_rect(Rect2(at, Vector2(3.4, 4.4)), col))
	# ремни к раме
	for k in 7:
		var x := -33.0 + k * 11.0
		for y in [[-40.0, -33.0], [16.0, 8.0]]:
			c.draw_line(b + Vector2(x, y[0] - up * 0.3), b + Vector2(x + 3.0, y[1] - up * 0.3), Color("efd9a8"), 2.0)
	for k in 5:
		var y := -30.0 + k * 9.0
		for s in [-1.0, 1.0]:
			c.draw_line(b + Vector2(43.0 * s, y - up * 0.3), b + Vector2(33.0 * s, y + 3.0 - up * 0.3), Color("efd9a8"), 2.0)
	# жерди
	for q: Array in [[Vector2(-46, -43), Vector2(92, 6)], [Vector2(-46, 13), Vector2(92, 7)], [Vector2(-46, -43), Vector2(6, 62)], [Vector2(40, -43), Vector2(6, 62)]]:
		var r := Rect2(b + q[0] + Vector2(0, -up * 0.3), q[1])
		c.draw_rect(r.grow(1.5), ink)
		c.draw_rect(r, Color("a06c40"))
		c.draw_rect(Rect2(r.position, Vector2(r.size.x, 2) if r.size.x > r.size.y else Vector2(2, r.size.y)), Color("cf9a62"))


# уступ рисуется вместе с полом: вор ходит поверх
static func draw_low(g, c: CanvasItem) -> void:
	var all: Dictionary = g.Vaults.run.get("shelf", {})
	if all.is_empty():
		return
	var look: Dictionary = g.Vaults.LOOK[g.Vaults.run["key"]]
	for q: Vector2i in all:
		var p: Vector2 = g.Vaults.at(g, q.x, q.y)
		if not g._in_view(p, 160.0):
			continue
		var o := p + Vector2(0, -TALL)
		var left: bool = all.has(q + Vector2i.LEFT)
		var right: bool = all.has(q + Vector2i.RIGHT)
		# верх: светлые плиты
		c.draw_rect(Rect2(o, Vector2(TS, TS)), look["wall1"].darkened(0.10 + 0.05 * ((q.x + q.y) % 2)))
		for k in 3:                # мелкая плитка вразбежку
			c.draw_rect(Rect2(o + Vector2(0, k * 16.0), Vector2(TS, 2)), look["mortar"].lerp(look["wall1"], 0.35))
			c.draw_rect(Rect2(o + Vector2(12.0 + 12.0 * (k % 2), k * 16.0), Vector2(2, 16)), look["mortar"].lerp(look["wall1"], 0.35))
		c.draw_rect(Rect2(o + Vector2(TS - 2, 0), Vector2(2, TS)), look["mortar"])
		if not left:
			c.draw_rect(Rect2(o, Vector2(6, TS)), look["trim"])
			c.draw_rect(Rect2(o + Vector2(6, 0), Vector2(2, TS)), look["mortar"])
			c.draw_rect(Rect2(p + Vector2(-16, -TALL + 30.0), Vector2(16, TS)), Color(0, 0, 0, 0.22))      # тень на полу
		if not right:
			c.draw_rect(Rect2(o + Vector2(TS - 6, 0), Vector2(6, TS)), look["trim"])
			c.draw_rect(Rect2(o + Vector2(TS - 8, 0), Vector2(2, TS)), look["mortar"])
			c.draw_rect(Rect2(p + Vector2(TS, -TALL + 30.0), Vector2(22, TS)), Color(0, 0, 0, 0.30))
		if not all.has(q + Vector2i.DOWN):
			# лицо: кладка до пола
			c.draw_rect(Rect2(p + Vector2(0, TS - TALL), Vector2(TS, TALL)), look["mortar"])
			for row in 5:
				for k in 3:
					var x := k * 18.0 - (9.0 if row % 2 else 0.0)
					var a := maxf(x + 1.0, 0.0)
					var b := minf(x + 17.0, TS)
					if b > a:
						c.draw_rect(Rect2(p + Vector2(a, TS - TALL + 9.0 + row * 11.5), Vector2(b - a, 9.5)), (look["wall1"] if (k + row) % 3 else look["wall2"]).darkened(0.10 + row * 0.05))
			c.draw_rect(Rect2(p + Vector2(0, TS - TALL), Vector2(TS, 7)), look["trim"])


static func draw_hero(g) -> bool:
	var h = g.hero
	if not on(h) or h.dead:
		return false
	var style: String = g._hero_style()
	var mod := Color(1.6, 0.6, 0.6) if h.flash > 0.0 else Color.WHITE
	if h.ride["how"] == "skin":
		var d := _dip(g, h.ride["at"])
		var f := clampi(int(6.0 + h.ride["t"] / SINK * 5.0), 6, 11)
		g.hero_look = [style, "smooth_landing", f, h.face]
		g._spr_rig(style, h.face, "smooth_landing", f, h.pos + Vector2(0, -16.0 + roundf(d)), mod)
		return true
	var act: Array = ["stride", int(h.gait)] if h.moving else ["breathe", int(h.t * 5.0) % 16]
	g.hero_look = [style, act[0], act[1], h.face]
	Pix.shadow(g.world, h.pos + Vector2(0, -3 - TALL), 20.0, 0.45)
	g._spr_rig(style, h.face, act[0], act[1], h.pos + Vector2(0, -TALL), mod)
	return true


static func pose(h) -> Array:
	return ["smooth_landing", 9] if h.ride["how"] == "skin" else (["stride", int(h.gait)] if h.moving else ["breathe", int(h.t * 5.0) % 16])


# первые разы: клавиша над кожей, пока не научился
static func hint(g, c: CanvasItem) -> void:
	if g.tutor.tips.known.has("skin"):
		return
	for t in near(g):
		if t["pos"].distance_to(g.hero.pos) < 190.0 and g._in_view(t["pos"], 60.0):
			var hot: bool = g.hero.ride != null and g.hero.ride.get("how", "") == "skin"
			preload("res://school.gd").keycap(c, ThemeDB.fallback_font, t["pos"] + Vector2(-42, 34), "ПРОБЕЛ", 1.0 if hot else 0.0)
			return
