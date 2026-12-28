extends RefCounted
# Обсерватория, первое задание: звёздные круги на полу перед башней (сценка вокруг: stage.gd, "rings").
#   наверху небо: три круга звёзд. На полу такие же, но сбитые. Встал к рукояти, держишь E и идёшь: круг едет за тобой
#   большой тянет за собой средний, средний малый, поэтому начинать с большого. Верный круг загорается, все три — дверь открыта
# Проверка: tools/rings_test.gd
const TS := 48.0
const D := 1.5
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const AREA := [Rect2(24.0, 4.9, 16.0, 9.0)]
const MID := Vector2(32.0, 9.2)          # середина кругов
const EYE := Vector2(32.0, 8.14)
const START := Vector2(28.1, 11.9)
const BOY := Vector2(27.3, 9.0)
const R := [52.0, 96.0, 140.0]           # малый, средний, большой
const BAND := 19.0
const STARS := [[-1.2, 0.7, 2.6], [-2.5, -1.0, 0.4, 1.9], [-1.75, -0.6, 0.35, 1.5, 2.9]]      # где звёзды на небе, первая самая яркая
const HAND := [2.2, 0.2, 2.4]            # где на круге рукоять, когда он встал верно
const FROM := [-1.7, 2.1, -2.2]           # насколько сбиты
const PULL := 0.5                        # сосед едет назад вполовину
const NEAR := 0.16
const SPIN := [1.25, 1.1, 0.8]
const HUE := ["7fd8ff", "ffd45a", "ff9a6a"]
const SKY := Vector2(640, 122)           # круги на небе, точки экрана
const SKY_R := [36.0, 68.0, 100.0]

static var q := {}
static var demo_hold := false
static var _base: ImageTexture


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func begin(_g, on: Dictionary) -> void:
	var men: Dictionary = on["men"]
	q = {"off": on["off"], "t": 0.0, "ang": FROM.duplicate(), "held": -1, "way": 1.0, "moved": 0.0, "turned": 0.0, "lit": [false, false, false], "done": 0.0, "creak": 0.0, "calm": 0.0, "word": ["", 0.0]}
	Kit.put(men["hero"], _at(START), -0.6, "breathe", 5.0)
	Kit.put(men["boy"], _at(BOY), 0.3, "breathe", 5.4)
	on["at"] = _at(EYE)
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}
	on["free"] = true


static func grip(n: int) -> Vector2:      # где стоит рукоять
	return _at(MID) + Vector2.from_angle(HAND[n] + q["ang"][n]) * R[n]


static func off_by(n: int) -> float:
	return absf(wrapf(q["ang"][n], -PI, PI))


static func near(p: Vector2) -> int:
	var best := -1
	var far := 46.0
	for n in 3:
		var d := p.distance_to(grip(n))
		if d < far:
			far = d
			best = n
	return best


static func want() -> int:      # с какого начать: самый большой из несобранных
	for n in [2, 1, 0]:
		if off_by(n) >= NEAR:
			return n
	return -1


static func turn(n: int, d: float) -> void:
	q["ang"][n] = wrapf(q["ang"][n] + d, -PI, PI)
	if n > 0:
		q["ang"][n - 1] = wrapf(q["ang"][n - 1] - d * PULL, -PI, PI)


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	q["calm"] += dt
	q["word"][1] -= dt
	var h: Dictionary = on["men"]["hero"]
	if q["done"] > 0.0:
		q["done"] += dt
		return q["done"] > 2.2
	var hold: bool = demo_hold or g.Opt.down("interact")
	if q["held"] < 0 and hold and q["t"] > 0.4:
		q["held"] = near(h["pos"])
		if q["held"] >= 0:
			g._sfx("latch", null, -4.0)
	elif not hold:
		q["held"] = -1
	if q["held"] >= 0:
		_push(g, h, dt)
	else:
		if Kit.walk(g, h, g.inp["move"], g.inp["sneak"], dt, q["off"], AREA, []):
			q["moved"] += dt
		for n in 3:      # отпустил рядом с верным местом — круг доехал сам
			if off_by(n) < NEAR:
				q["ang"][n] = move_toward(wrapf(q["ang"][n], -PI, PI), 0.0, dt * 0.5)
	for n in 3:
		var good := off_by(n) < NEAR
		if good and not q["lit"][n]:
			g._sfx("rune", null, -3.0)
			q["calm"] = 0.0
			if q["word"][1] <= 0.0:
				q["word"] = [["Малый горит!", "Средний встал!", "Большой есть!"][n], 1.6]
		q["lit"][n] = good
	if q["held"] < 0 and [0, 1, 2].all(func(n): return off_by(n) < 0.01):
		q["done"] = 0.001
		h["walk"] = false
		Kit.act(h, "breathe", 5.0)
		g._sfx("good", null, 0.0)
		on["jolt"] = 0.3
	elif q["calm"] > 25.0:      # долго не выходит: ученик подсказывает
		q["calm"] = 8.0
		q["word"] = ["Большой тянет средний! Начни с него." if not q["lit"][2] else "Теперь средний, потом малый." if not q["lit"][1] else "Остался малый!", 4.0]
	return false


static func _push(g, h: Dictionary, dt: float) -> void:
	var n: int = q["held"]
	var a: float = HAND[n] + q["ang"][n]
	var side := Vector2.from_angle(a).orthogonal()      # куда едет рукоять, если угол растёт
	var mv: Vector2 = g.inp["move"]
	var w: float = 0.0
	if mv.length() > 0.1:
		w = mv.limit_length().dot(-side)
		w = 0.0 if absf(w) < 0.25 else signf(w)
	if w != 0.0:
		q["way"] = w
		turn(n, w * SPIN[n] * dt)
		q["turned"] += dt
		q["creak"] -= dt
		if q["creak"] <= 0.0:
			q["creak"] = 0.55
			g._sfx("scrape", h["pos"], -8.0)
	a = HAND[n] + q["ang"][n]
	var to: Vector2 = _at(MID) + Vector2.from_angle(a - q["way"] * 26.0 / R[n]) * (R[n] + 2.0)      # упёрся в рукоять сзади
	var was: Vector2 = h["pos"]
	h["pos"] = was.lerp(to, 1.0 - exp(-dt * 16.0))
	h["face"] = rotate_toward(h["face"], (grip(n) - to).angle(), 12.0 * dt)
	h["walk"] = w != 0.0
	h["fps"] = 4.0
	h["anim"] = "prowl" if w != 0.0 else "steal"
	h["gait"] = fposmod(h["gait"] + was.distance_to(h["pos"]) / 5.0, 12.0)
	g.hero.pos = h["pos"]


# ---------- рисунок ----------

static func _plate() -> ImageTexture:      # каменный диск с тремя дорожками: сам не крутится
	if _base == null:
		var n := 224
		var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var v := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0)
				var r := v.length() * D
				if r > 166.0:
					continue
				var c := Color("241a38")
				var grain := Pix._h(x / 3, y / 2, 5)
				if r > 163.0:
					c = Color("1a1026")
				elif r > 159.0:
					c = Color("d8b04a") if int(v.angle() * 40.0) % 3 else Color("9a7430")
				else:
					c = Color("5a4c7c") if grain > 0.5 else Color("54467a")
					for k in 3:
						var d: float = absf(r - R[k])
						if d < BAND:
							c = [Color("1f2f66"), Color("22295c"), Color("1c2450")][k]
							if grain > 0.72: c = c.lightened(0.06)
						if d >= BAND - 2.5 and d < BAND:
							c = Color("c89a40") if r < R[k] else Color("e6c060")
						elif d >= BAND and d < BAND + 1.5:
							c = Color("1a1026")
					if r < 26.0:
						c = Color("d8b04a") if r > 22.0 else Color("1c2450")
						if r < 18.0 and absf(fposmod(v.angle(), PI / 4.0) - PI / 8.0) > 0.22 * r / 12.0 - 0.05: c = Color("e6c060")
				im.set_pixel(x, y, c)
		_base = ImageTexture.create_from_image(im)
	return _base


static func _star(c: CanvasItem, p: Vector2, r: float, col: Color, px: float) -> void:
	p = p.snapped(Vector2(px, px))
	c.draw_rect(Rect2(p - Vector2(r, px * 0.5), Vector2(r * 2.0, px)), col)
	c.draw_rect(Rect2(p - Vector2(px * 0.5, r), Vector2(px, r * 2.0)), col)
	c.draw_rect(Rect2(p - Vector2(r, r) * 0.42, Vector2(r, r) * 0.84), col)
	c.draw_rect(Rect2(p - Vector2(px, px) * 0.75, Vector2(px, px) * 1.5), Color(1, 1, 1, col.a))


static func spots(n: int, mid: Vector2, r: float, turned: float) -> Array:
	return STARS[n].map(func(a): return mid + Vector2.from_angle(a + turned) * r)


static func draw_floor(on: Dictionary, c: CanvasItem) -> void:
	var up: float = on["v"].get("rise", 0.0)
	if up <= 0.0:
		return
	var o: Vector2 = (MID + on["off"]) * TS
	var ang: Array = q["ang"] if not q.is_empty() else FROM
	c.draw_texture_rect(_plate(), Rect2(o - Vector2(168, 168), Vector2(336, 336)), false, Color(1, 1, 1, up))
	if up < 1.0:
		return
	for n in 3:
		var lit: bool = not q.is_empty() and q["lit"][n]
		var tone := Color(HUE[n])
		if lit:
			c.draw_arc(o, R[n], 0, TAU, 80, Color(tone, 0.30 + 0.08 * sin(on["t"] * 4.0)), BAND * 2.0 - 6.0)
		for k in 24 + n * 12:      # насечки едут вместе с кругом
			var p: Vector2 = (o + Vector2.from_angle(ang[n] + k * TAU / (24 + n * 12)) * (R[n] + (12.0 if k % 2 else -12.0))).snapped(Vector2(D, D))
			c.draw_rect(Rect2(p, Vector2(3, 3)), Color(tone, 0.85) if lit else Color("6a78b8"))
		var ls := spots(n, o, R[n], ang[n])
		for k in ls.size():
			var w := 1.0 + 0.12 * sin(on["t"] * 3.0 + k * 2.0 + n)
			_star(c, ls[k], (13.0 if k == 0 else 8.5) * w, tone if lit or k == 0 else Color("dfe8ff"), D)


static func draw_low(_g, _on: Dictionary, _c: CanvasItem) -> void:
	pass


static func draw_thing(g, k: String, p: Vector2) -> void:
	var c: CanvasItem = g.world
	if k == "stardoor":
		g.Stage.Art.draw(g, k, p, g.Stage.on["v"], g.Stage.on["t"])


# рукояти стоят на кругах и едут с ними: для порядка по глубине их просит stage.gd
static func ents(on: Dictionary, list: Array) -> void:
	if on["v"].get("rise", 0.0) < 1.0:
		return
	for n in 3:
		list.append([_post_at(on, n).y, "stage", "post%d" % n])


static func _post_at(on: Dictionary, n: int) -> Vector2:
	return (MID + on["off"]) * TS + Vector2.from_angle(HAND[n] + (q["ang"][n] if not q.is_empty() else FROM[n])) * R[n]


static func post(g, n: int) -> void:
	var c: CanvasItem = g.world
	var p := _post_at(g.Stage.on, n).snapped(Vector2(D, D))
	Pix.shadow(c, p + Vector2(0, -1), 11.0, 0.5)
	var held: bool = not q.is_empty() and q["held"] == n
	var dot := func(x: float, y: float, w: float, h: float, col: Color): c.draw_rect(Rect2(p + Vector2(x, y) * D, Vector2(w, h) * D), col)
	dot.call(-6, -6, 12, 7, Color("1a1026"))
	dot.call(-5, -5, 10, 5, Color("9a7430"))
	dot.call(-5, -5, 10, 1, Color("ffe08a"))
	dot.call(-3, -24, 6, 19, Color("1a1026"))
	dot.call(-2, -23, 4, 18, Color("c89a40"))
	dot.call(-2, -23, 1, 18, Color("ffe9a8"))
	dot.call(-6, -31, 12, 9, Color("1a1026"))
	dot.call(-5, -30, 10, 7, Color(HUE[n]).darkened(0.12))
	dot.call(-5, -30, 10, 2, Color(HUE[n]).lightened(0.4))
	if held:
		dot.call(-5, -30, 10, 7, Color(1, 1, 1, 0.35))


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	var h: Vector2 = on["men"]["hero"]["pos"]
	if q["done"] > 0.0:
		var o := _at(MID)      # круги сошлись: звёзды соединяет линия
		_lines(c, [0, 1, 2].map(func(n): return spots(n, o, R[n], 0.0)), clampf(q["done"] / 1.3, 0.0, 1.0), 4.5)
		return
	if q["held"] < 0:
		var n := near(h)
		for k in 3:
			if k == want():
				Kit.arrow(c, grip(k) + Vector2(0, -62 if k != n else -72), q["t"] + k)
	if q["word"][1] > 0.0:
		Kit.say(g, c, on["men"]["boy"]["pos"] + Vector2(6, -74), q["word"][0], "ffe6a8", 15)


static func _lines(c: CanvasItem, all: Array, u: float, wide: float) -> void:
	var way := []
	for ls in all:
		way.append_array(ls)
	var far := u * (way.size() - 1)
	for k in way.size() - 1:
		var w := clampf(far - k, 0.0, 1.0)
		if w > 0.0:
			var b: Vector2 = (way[k] as Vector2).lerp(way[k + 1], w)
			c.draw_line(way[k], b, Color(0.5, 0.85, 1.0, 0.35), wide * 2.4)
			c.draw_line(way[k], b, Color(0.9, 0.98, 1.0, 0.95), wide * 0.6)


static func draw_hud(g, _on: Dictionary, c: CanvasItem) -> void:
	var out := 1.0 - smoothstep(1.6, 2.2, q["done"])
	var u := smoothstep(0.0, 0.7, q["t"]) * out
	for k in 30:      # ночное небо над башней
		c.draw_rect(Rect2(0, k * 8, 1280, 8), Color(0.05, 0.06, 0.20, 0.95 * u * (1.0 - smoothstep(0.82, 1.0, k / 30.0))))
	for k in 110:
		var s := absi(hash(k * 7919))
		var p := Vector2(s % 1280, 4 + (s / 1280) % 214)
		var w := 4.0 if k % 9 == 0 else 2.0
		if p.distance_to(SKY) > 118.0:
			c.draw_rect(Rect2(p.snapped(Vector2(2, 2)), Vector2(w, w)), Color(0.85, 0.92, 1.0, (0.25 + 0.35 * absf(sin(q["t"] * (0.6 + k % 5 * 0.3) + k))) * u))
	for n in 3:
		var tone := Color(HUE[n])
		var lit: bool = q["lit"][n]
		for k in int(SKY_R[n] * 0.8):
			if k % 3:
				var p: Vector2 = SKY + Vector2.from_angle(k * TAU / int(SKY_R[n] * 0.8)) * SKY_R[n]
				c.draw_rect(Rect2(p.snapped(Vector2(2, 2)) - Vector2(1, 1), Vector2(3, 3)), Color(tone, (0.95 if lit else 0.5) * u))
		var ls := spots(n, SKY, SKY_R[n], 0.0)
		for k in ls.size():
			_star(c, ls[k], 14.0 if k == 0 else 9.0, Color(tone if k == 0 or lit else Color("dfe8ff"), u), 2.0)
	if q["done"] > 0.0:
		_lines(c, [0, 1, 2].map(func(n): return spots(n, SKY, SKY_R[n], 0.0)), clampf(q["done"] / 1.3, 0.0, 1.0), 4.0 * out)
		return
	Kit.goal(c, "Поставь круги как на небе", q["t"], 230.0)
	var h: Vector2 = _on["men"]["hero"]["pos"]
	if q["held"] >= 0:
		Kit.tip(c, "Отпусти: круг встал" if off_by(q["held"]) < NEAR else "Иди и толкай, круг поедет")
	elif near(h) >= 0:
		Kit.tip(c, g.Opt.say("E  держи и толкай круг"))
	elif q["t"] < 12.0 and q["turned"] <= 0.0:
		Kit.tip(c, "Подойди к рукояти на круге")
