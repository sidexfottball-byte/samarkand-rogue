extends RefCounted
# Провалы в полу и комнаты, где дорогу читают глазами: следы на стене, яма, клад на том берегу.
# Шагом и перекатом в провал не попасть: край держит. Падают только с прыжка и со стены: минус сердце, но не последнее,
# и вор снова у входа. Поэтому застрять нельзя. Чудища через провал не ходят, факел в нём пропадает.
#   build(game, комната, стена, с какого конца клад, раскладка)
#   раскладка 0: пробежал по стене — клад.  1: пробежал и прыгнул со стены Пробелом.  2: канат (lines.gd).
const TS := 48.0
const Pix := preload("res://pix.gd")
const SIDES := ["n", "e", "w", "s"]
const FALL := 0.55

var tiles := {}                # клетки провала
var safe := Vector2.ZERO       # куда выбирается упавший
var marks: Array = []          # следы на стене: {p, k, big}
var tip := {}                  # картинки с кнопками, пока вор не научился: {run, jump, key, how}
var lines: Array = []          # канаты над провалом (lines.gd)
var home = null                # чей это пол: город, ярус; в чужом доме провала нет
var live := false
var over := false              # бежал по стене над провалом
var leapt := false             # и прыгнул с неё


func clear() -> void:
	tiles = {}
	marks = []
	lines = []
	tip = {}
	over = false
	home = null
	live = false


func at(p: Vector2) -> bool:
	return live and tiles.has(Vector2i(floori(p.x / TS), floori(p.y / TS)))


# ---------- комната ----------

# сторона без двери: север виден лучше всех
static func free_side(r: Dictionary) -> String:
	var b: Rect2i = r["box"]
	var shut := []
	for v: Vector2i in r["bars"]:
		shut.append("w" if v.x < b.position.x else ("e" if v.x >= b.end.x else ("n" if v.y < b.position.y else "s")))
	for s in SIDES:
		if not (s in shut):
			return s
	return "s"


static func spot(b: Rect2i, side: String, rev: bool, u: float, v: float) -> Vector2:
	var long := b.size.x if side in ["n", "s"] else b.size.y
	if rev:
		u = long - u
	match side:
		"n": return Vector2(b.position.x + u, b.position.y + v)
		"s": return Vector2(b.position.x + u, b.end.y - v)
		"w": return Vector2(b.position.x + v, b.position.y + u)
	return Vector2(b.end.x - v, b.position.y + u)


# комната считается в клетках уровня, build_off уже внутри. Повторный вызов (новый день) ставит только вещи
func build(g, r: Dictionary, side: String, rev: bool, kind: int) -> Vector2:
	if home != g.lvl:
		clear()
		home = g.lvl
	live = true
	var again := not tiles.is_empty()
	var b: Rect2i = r["box"]
	var long := b.size.x if side in ["n", "s"] else b.size.y
	var from := long - 8
	for u in range(from, long):
		for v in 5:
			var isle := u >= long - 3 and (v < 3 if kind != 1 else v in [1, 2])
			if not isle:
				var c := Vector2i(spot(b, side, rev, u + 0.5, v + 0.5).floor())
				tiles[c] = true
				g.lvl.astar.set_point_solid(c, true)
	safe = spot(b, side, rev, maxf(1.6, from - 0.8), 5.9) * TS
	# следы подошв: от края и до места, где соскочить
	var n: Vector2 = {"n": Vector2.DOWN, "s": Vector2.UP, "w": Vector2.RIGHT, "e": Vector2.LEFT}[side]
	var last := long - 2.8 if kind != 1 else from + 3.6
	var u := from - 1.1
	var k := 0
	if kind == 2:
		preload("res://lines.gd").add(g, spot(b, side, rev, from, 1.5) * TS, spot(b, side, rev, long - 3.0, 1.5) * TS)
	while kind != 2 and u < last and not again:
		var high := 40.0 * smoothstep(0.0, 1.0, (u - from + 1.1) / 0.9) + (4.0 if k % 2 == 0 else -4.0)
		if kind == 0:
			high *= smoothstep(0.0, 1.0, (last - u) / 1.2)
		marks.append({"p": spot(b, side, rev, u, 0.0) * TS + _on_wall(side, high), "k": k, "big": false, "side": side})
		u += 0.62
		k += 1
	if kind == 1 and not again:
		marks.append({"p": spot(b, side, rev, last, 0.0) * TS + _on_wall(side, 40.0), "k": k, "big": true, "side": side})
	# клад и свеча при нём видны издалека; лампа на краю закрывает короткий путь по торцевой стене
	var c: Vector2 = spot(b, side, rev, long - 1.3, 1.9) - g.build_off
	var lamp: Vector2 = spot(b, side, rev, long - 2.6, 2.5) - g.build_off
	var wick: Dictionary = g._prop("candle", lamp.x, lamp.y, [])
	wick["glow"] = func(): return [wick["pos"] + Vector2(0, -30), 210.0, 0.85 + 0.05 * sin(g.time * 9.0), Color(1.0, 0.72, 0.4)]
	lamp = spot(b, side, rev, long - 0.35, 5.35) - g.build_off
	g._prop("lampstand", lamp.x, lamp.y, [[Vector2.ZERO, 10.0]], true)
	var key: String = {"n": "D", "s": "D", "w": "S", "e": "S"}[side]
	if rev:
		key = {"D": "A", "S": "W"}[key]
	var down := n * (104.0 if side in ["n", "s"] else 58.0) + _on_wall(side, 40.0)
	if kind == 2:
		return c            # канат виден сам, картинки не нужны
	tip = {"run": spot(b, side, rev, from - 1.0, 0.0) * TS + down, "jump": spot(b, side, rev, last, 0.0) * TS + down, "key": key, "how": kind}
	return c


static func _on_wall(side: String, high: float) -> Vector2:
	match side:
		"n": return Vector2(0, -high + 6.0)
		"s": return Vector2(0, 8)
		"w": return Vector2(7, -high * 0.7)
	return Vector2(-7, -high * 0.7)


# ---------- падение ----------

func update(g) -> void:
	live = home == g.lvl and not tiles.is_empty()
	if not live:
		return
	var h = g.hero
	if h.ride != null and h.ride.get("how", "") == "hook":      # держит верёвка
		return
	var here := at(h.pos)
	var up: bool = h.roll_t > 0.0 and g.Leaps.lift(h) > 5.0
	if g.Leaps.Walls.on(h) and here:
		over = true
	if h.dodge == "walloff" and h.roll_t > 0.0 and here and over:
		leapt = true
	if h.dead or up or h.dodge == "plunge" and h.roll_t > 0.0:
		return
	if not here:
		if over:
			g.wall_known = maxi(g.wall_known, 2 if leapt else 1)      # научился: картинки больше не нужны
		over = false
		leapt = false
		return
	# сел на самый край — выбрался
	for d in [8.0, 14.0]:
		for w: Vector2 in [h.roll_dir, Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
			var q: Vector2 = h.pos + w * d
			if not at(q) and not g._blocked(q, 12.0):
				h.pos = q
				return
	over = false
	leapt = false
	h.dodge = "plunge"
	h.dodge_duration = FALL
	h.roll_t = FALL
	h.grip = false
	h.leap = {"tail": [], "down": true}
	h.kb = Vector2.ZERO
	h.inv_t = maxf(h.inv_t, FALL + 0.1)
	g._sfx("sw_light", null, -4.0, 0.1)
	g.juice.dust(h.pos, 3, Vector2.ZERO, 0.8)


# долетел: ушибся и вылез у входа
func out(g) -> void:
	var h = g.hero
	h.pos = safe
	h.hp = maxi(1, h.hp - (0 if g.Under.spare(g) else 1))
	h.breath = 0.0
	h.hurt_t = 0.28
	h.flash = 0.25
	h.inv_t = 1.2
	h.sneaking = false
	g.cam_f = safe - Vector2(640, 380)
	g.blink = 0.9
	g.shake = 0.3
	g._sfx("body", null, 0.0)
	g._sfx("hurt", null, -3.0)
	g.juice.dust(safe, 8, Vector2.ZERO, 1.2, g._dust_col(safe))


# ---------- рисунок ----------

func draw_floor(g, c: CanvasItem) -> void:
	if not live:
		return
	for t: Vector2i in tiles:
		var p := Vector2(t) * TS
		if not g._in_view(p, 80.0):
			continue
		c.draw_rect(Rect2(p, Vector2(TS, TS)), Color("040609"))
	for t: Vector2i in tiles:
		var p := Vector2(t) * TS
		if not g._in_view(p, 80.0):
			continue
		var h0 := absi(t.x * 73 + t.y * 191)
		var top := not tiles.has(t + Vector2i.UP)
		if top:
			# дальняя стенка колодца: кладка уходит в темноту
			for row in 4:
				var col := Color("4a4438").lerp(Color("040609"), 0.12 + row * 0.24)
				c.draw_rect(Rect2(p + Vector2(0, row * 12), Vector2(TS, 11)), col)
				for k in 3:
					c.draw_rect(Rect2(p + Vector2(k * 18.0 + (9.0 if row % 2 == 0 else 0.0), row * 12), Vector2(3, 11)), col.darkened(0.45))
			c.draw_rect(Rect2(p, Vector2(TS, 3)), Color("8a7c62"))
			c.draw_rect(Rect2(p + Vector2(0, 3), Vector2(TS, 3)), Color("2a251e"))
			if h0 % 3 == 0:      # выбитый кирпич
				c.draw_rect(Rect2(p + Vector2(6 + h0 % 24, 0), Vector2(15, 9)), Color("16130f"))
		if not tiles.has(t + Vector2i.LEFT):
			c.draw_rect(Rect2(p, Vector2(3, TS)), Color("5e5443"))
			c.draw_rect(Rect2(p + Vector2(3, 0), Vector2(6, TS)), Color(0.12, 0.11, 0.09, 0.8))
		if not tiles.has(t + Vector2i.RIGHT):
			c.draw_rect(Rect2(p + Vector2(TS - 3, 0), Vector2(3, TS)), Color("5e5443"))
			c.draw_rect(Rect2(p + Vector2(TS - 9, 0), Vector2(6, TS)), Color(0.12, 0.11, 0.09, 0.8))
		if not tiles.has(t + Vector2i.DOWN):
			c.draw_rect(Rect2(p + Vector2(0, TS - 3), Vector2(TS, 3)), Color("a4947a"))
			if h0 % 2 == 0:
				c.draw_rect(Rect2(p + Vector2(9 + h0 % 21, TS - 6), Vector2(12, 6)), Color("040609"))
	for m in marks:
		_scuff(c, m)


# стёртая подошвой полоса: светлая крошка на кладке
func _scuff(c: CanvasItem, m: Dictionary) -> void:
	var p: Vector2 = m["p"].snapped(Vector2(3, 3))
	var flat: bool = m["side"] in ["n", "s"]
	var a := Color(0.95, 0.88, 0.70, 0.62)
	if m["big"]:
		for q in [[-9, -9, 6, 3], [3, -12, 3, 6], [9, -6, 6, 3], [-3, -3, 9, 6], [-12, 3, 6, 3], [6, 6, 6, 3], [-3, 9, 3, 6]]:
			c.draw_rect(Rect2(p + Vector2(q[0], q[1]), Vector2(q[2], q[3])), a)
		return
	var s := Vector2(12, 6) if flat else Vector2(6, 12)
	c.draw_rect(Rect2(p - s * 0.5, s), a)
	c.draw_rect(Rect2(p - s * 0.5 + (Vector2(-9, 3) if flat else Vector2(0, 15)), Vector2(6, 3) if flat else Vector2(3, 6)), Color(a, 0.38))
	c.draw_rect(Rect2(p + (Vector2(6, -6) if flat else Vector2(-3, -9)), Vector2(3, 3)), Color(a, 0.45))


# первая комната учит сама: клавиша и мышь с горящей правой кнопкой над следами
func draw_top(g, c: CanvasItem) -> void:
	if not live or tip.is_empty() or g.wall_known > tip["how"] or g.hero.dead:
		return
	var f := ThemeDB.fallback_font
	var beat := 0.5 + 0.5 * sin(g.time * 5.0)
	var sway := Vector2(-42, -20 + 3.0 * sin(g.time * 3.0))
	if tip["how"] == 1 and g.hero.pos.distance_to(tip["jump"]) < 400.0:
		preload("res://school.gd").keycap(c, f, tip["jump"] + sway, "ПРОБЕЛ", beat)
	if g.wall_known > 0 or g.hero.pos.distance_to(tip["run"]) > 330.0:
		return
	var p: Vector2 = tip["run"] + sway
	preload("res://school.gd").keycap(c, f, p, tip["key"], beat)
	var m := p + Vector2(48, -4)
	c.draw_rect(Rect2(m + Vector2(3, 0), Vector2(24, 39)), Color("20192c"))
	c.draw_rect(Rect2(m + Vector2(0, 3), Vector2(30, 33)), Color("20192c"))
	c.draw_rect(Rect2(m + Vector2(3, 3), Vector2(24, 33)), Color("f3e2bd"))
	c.draw_rect(Rect2(m + Vector2(15, 3), Vector2(12, 15)), Color("d8a860").lerp(Color("ff7a3a"), beat))
	c.draw_rect(Rect2(m + Vector2(13, 3), Vector2(3, 15)), Color("20192c"))
	c.draw_rect(Rect2(m + Vector2(3, 18), Vector2(24, 3)), Color("20192c"))
