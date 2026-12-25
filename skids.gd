extends RefCounted
# Подкат: с разбега и тем же Пробелом вор едет на бедре под низкой решёткой. Без разбега выйдет простой перекат, и решётка не пустит.
# Низкая решётка — буква 'g' в комнатах старых лазов (vaults.gd). Так же он проскочит и под обычной решёткой 'G', пока та падает.
# Движение "slide" снято в tools/blender/moves.py, время и след — в leaps.gd.
const TS := 48.0
const Pix := preload("res://pix.gd")
const GAP := 25.0                  # просвет под решёткой
const NEAR := 150.0                # с какого расстояния уже можно падать на бедро
const EARLY := 236.0
const RUN := 0.2                   # столько надо пробежать без остановки
const PAST := 74.0                 # докуда выносит за решётку
const ROOMS := {
	"slip": [
		"####################",
		"####################",
		".....#...111..#.....",
		".....#...111..#.....",
		"S....g...111..g.....",
		".....g...111..g.....",
		".....#...111..#.....",
		"####################",
		"####################"],
	"slipmix": [
		"###########################",
		"###########################",
		".....#.ooooo.#.........#...",
		".....#.ooooo.#.........#...",
		"S....g.ccccc.g....b....g...",
		".....g.ccccc.g.........g...",
		".....#.ooooo.#.........#...",
		"###########################",
		"###########################"],
}


static func cell(g, ch: String, _c: Vector2i, u: Vector2) -> bool:
	if ch != "g":
		return false
	var p: Dictionary = g._prop("vault_low", u.x, u.y, [[Vector2(-8, 0), 21.0], [Vector2(8, 0), 21.0]], false, "deco")
	g.Vaults.run["low"] = g.Vaults.run.get("low", []) + [p]
	p["draw"] = func(cv, q): _draw(g, cv, q)
	return true


# под чем сейчас можно проехать
static func _bars(g) -> Array:
	if not g.Vaults.on(g):
		return []
	var out: Array = g.Vaults.run.get("low", []).duplicate()
	for k in g.Vaults.run["gates"]:
		for p in g.Vaults.run["gates"][k]:
			if float(p["up"]) > 0.3 and not p["cols"].is_empty():
				out.append(p)
	return out


# ближайшая решётка впереди: [куда вынесет, далеко ли] или пусто
static func ahead(g, dir: Vector2, far := NEAR) -> Array:
	var h = g.hero
	if absf(dir.x) < 0.8:
		return []                # решётки стоят поперёк хода
	var way := signf(dir.x)
	for p in _bars(g):
		var v: Vector2 = p["pos"] - h.pos
		if v.x * way < 12.0 or v.x * way > far or absf(v.y) > 30.0:
			continue
		var to := Vector2(p["pos"].x + way * PAST, clampf(h.pos.y, p["pos"].y - 22.0, p["pos"].y + 22.0))
		return [to, v.x * way]
	return []


# Пробел. true — поехал
static func press(g, dir: Vector2) -> bool:
	var h = g.hero
	var a := ahead(g, dir)
	if a.is_empty():
		if h.run_t >= RUN and not h.sneaking and not ahead(g, dir, EARLY).is_empty():
			g.Vaults.run["skid"] = 0.5       # нажал рановато: поедет, как только добежит
			return true
		return false
	if h.run_t < RUN or h.sneaking:
		g._float("Нужен разбег", h.pos + Vector2(-150, -62), Color("ffe08a"))
		return false
	if g._blocked(a[0], 12.0):
		return false
	go(g, a[0])
	return true


# каждый кадр в лазе
static func tick(g, dt: float) -> void:
	var left: float = g.Vaults.run.get("skid", 0.0)
	if left <= 0.0:
		return
	g.Vaults.run["skid"] = left - dt
	var mv: Vector2 = g.inp["move"]
	if mv.length() < 0.1 or g.hero.roll_t > 0.0 or g.hero.ride != null:
		return
	if not ahead(g, mv.normalized()).is_empty():
		g.Vaults.run["skid"] = 0.0
		press(g, mv.normalized())


static func go(g, to: Vector2) -> void:
	var h = g.hero
	h.dodge = "slide"
	h.dodge_duration = 0.40 + h.pos.distance_to(to) / 1100.0
	h.roll_t = h.dodge_duration
	h.dodge_distance = h.pos.distance_to(to)
	h.roll_dir = h.pos.direction_to(to)
	h.face = h.roll_dir.angle()
	h.step_dir = Vector2.ZERO
	h.roll_cd = h.dodge_duration
	h.after_t = 0.0
	h.kb = Vector2.ZERO
	h.leap = {"from": h.pos, "to": to, "high": 0.0, "down": true, "tail": []}
	g._noise(h.pos, 2.4 * g._quiet_k(), true)
	g._sfx("scrape", null, -4.0, 0.12)
	g._sfx("sw_light", null, -6.0, 0.12)


# где он в пути: разогнался и тормозит бедром. Зовёт Leaps.advance
static func advance(g, was: float, now: float) -> void:
	var h = g.hero
	h.pos = h.leap["from"].lerp(h.leap["to"], _way(now))
	if int(was * 9.0) != int(now * 9.0) and now < 0.8:
		g.juice.dust(h.pos - h.roll_dir * 12.0, 2, -h.roll_dir, 0.9, g._dust_col(h.pos))
	if was < 0.98 and now >= 0.98:
		g.tutor.tips.learn("skid")
		h.run_t = RUN            # встал на бегу: можно сразу под следующую


static func _way(u: float) -> float:
	return clampf(1.0 - pow(1.0 - clampf(u / 0.92, 0.0, 1.0), 1.6), 0.0, 1.0)


# ---------- рисунок ----------

static func _draw(g, c: CanvasItem, p: Dictionary) -> void:
	var o: Vector2 = p["pos"] + Vector2(-24, 24)
	# вытертый пол под прутьями: здесь ездят
	c.draw_rect(Rect2(o + Vector2(-20, -22), Vector2(88, 16)), Color(1.0, 0.92, 0.74, 0.10))
	c.draw_rect(Rect2(o + Vector2(-8, -18), Vector2(64, 6)), Color(1.0, 0.92, 0.74, 0.12))
	c.draw_rect(Rect2(o + Vector2(0, -8), Vector2(48, 7)), Color(0, 0, 0, 0.32))
	_rods(c, o)


static func _rods(c: CanvasItem, o: Vector2) -> void:
	for k in 4:
		var x := o.x + 5.0 + k * 11.0
		c.draw_rect(Rect2(x, o.y - 92.0, 6, 92.0 - GAP), Color("2a2622"))
		c.draw_rect(Rect2(x + 1, o.y - 92.0, 3, 90.0 - GAP), Color("8a8f98"))
		c.draw_rect(Rect2(x + 1, o.y - 92.0, 1, 90.0 - GAP), Color("c2c8d2"))
		# острия вниз
		c.draw_rect(Rect2(x + 1, o.y - GAP, 4, 3), Color("2a2622"))
		c.draw_rect(Rect2(x + 2, o.y - GAP, 2, 6), Color("d8dee6"))
	for y in [36.0, 72.0]:
		c.draw_rect(Rect2(o.x + 1, o.y - y - 1, 46, 8), Color("2a2622"))
		c.draw_rect(Rect2(o.x + 2, o.y - y, 44, 5), Color("6a707a"))
		c.draw_rect(Rect2(o.x + 2, o.y - y, 44, 1), Color("a4abb6"))


# первый раз клавиша над решёткой
static func hint(g, c: CanvasItem) -> void:
	if g.hero.roll_t > 0.0 and g.hero.dodge == "slide":      # едет: прутья перед ним
		for p in g.Vaults.run.get("low", []):
			if absf(p["pos"].x - g.hero.pos.x) < 70.0:
				_rods(c, p["pos"] + Vector2(-24, 24))
	if g.tutor.tips.known.has("skid"):
		return
	for p in g.Vaults.run.get("low", []):
		var v: Vector2 = p["pos"] - g.hero.pos
		if v.x > 0.0 and v.x < 300.0:
			preload("res://school.gd").keycap(c, ThemeDB.fallback_font, p["pos"] + Vector2(-46, -128), "ПРОБЕЛ", 0.5 + 0.5 * sin(g.time * 5.0) if v.x < NEAR else 0.0)
			return
