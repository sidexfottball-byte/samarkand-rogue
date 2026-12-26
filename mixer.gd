extends RefCounted
# Большой казан и мешалка: еда на весь дом без рук. Мешалка стоит вплотную, вал крутит лопасть, под казаном горит полено.
# Закладка тройная, порций восемь, дольше ручной и никогда не пригорает. Продукты и дрова берёт из запасов кухни, готовое стоит
# чашками на краю: его уносит выгрузчик, лента или вор. Не забрали — новое не варит.
# В клетке казана: mode — что велено варить (0 ничего), batch — что в нём сейчас, t — сколько уже, done — готовый узелок.
const Pix := preload("res://pix.gd")
const F := preload("res://fine.gd")
const DISH := ["", "plov", "shurpa"]
const TIME := 90.0
const TRIPLE := 3
const PORTIONS := 8
const WOOD := Color("9a5c38")
const IRON := Color("6f7a8c")
const BRICK := Color("a5613c")
const SOUP := {"plov": Color("e0a03c"), "shurpa": Color("c8743a")}


static func G():
	return load("res://gears.gd")


static func _around(k: String, id: String) -> Array:
	var gg = G()
	return gg.DIRS.map(func(d): return gg.key(gg.cell(k) + d)).filter(func(n): return gg.kind(n) == id)


# ---------- продукты ----------

static func lacks(g, dish: String) -> Array:
	var need: Dictionary = g.den.RECIPES[dish]["need"]
	return need.keys().filter(func(id): return g.den.have(g, id) < int(need[id]) * TRIPLE)


static func title(g, dish: String) -> String:
	return String(g.GOODS[dish]["name"]).to_lower()


# ---------- ход ----------

static func stir(g, k: String, dt: float, n: Dictionary) -> void:
	var gg = G()
	var pots := _around(k, "cauldron")
	gg.of(k)["busy"] = false
	if pots.is_empty():
		return
	var pot: String = pots[0]
	if _around(pot, "mixer")[0] != k:      # у казана одна мешалка
		return
	var q: Dictionary = gg.of(pot)
	carry(g, pot, q)
	q["busy"] = false
	if not n["run"]:
		return
	if not q.has("batch"):
		var dish: String = DISH[clampi(int(q.get("mode", 0)), 0, 2)]
		if dish == "" or q.has("done") or g.Yard.have(g, "wood") < 1 or not lacks(g, dish).is_empty():
			return
		g.Yard.spend(g, {"wood": 1})
		for i in TRIPLE:
			g.den._spend(g, dish)
		q["batch"] = dish
		q["t"] = 0.0
	q["busy"] = true
	gg.of(k)["busy"] = true
	q["t"] = float(q["t"]) + dt * float(n["speed"])
	if q["t"] < TIME:
		return
	var list := []
	for i in PORTIONS:
		list.append({"k": "food", "id": q["batch"], "bad": false})
	q["done"] = {"k": "food", "id": q["batch"], "list": list}
	q.erase("batch")
	q["t"] = 0.0
	q["busy"] = false
	if g.mode == "lair" and not gg.out:
		g._sfx("good", null, -10.0)


# готовое забирают соседи
static func carry(g, k: String, q: Dictionary) -> void:
	if not q.has("done"):
		return
	var gg = G()
	for d: Vector2i in gg.DIRS:
		var n: String = gg.key(gg.cell(k) + d)
		if gg.kind(n) in ["unloader", "belt", "sorter", "bunker", "stop"] and gg.Depot.accept(g, n, q["done"], d):
			q.erase("done")
			gg.Depot._mark(g)
			return


# казан убирают: недоваренное снова продуктами, готовое вернёт gears.gd
static func empty(g, q: Dictionary) -> void:
	if q.has("batch"):
		var need: Dictionary = g.den.RECIPES[q["batch"]]["need"]
		for id in need:
			g.larder[id] = int(g.larder.get(id, 0)) + int(need[id]) * TRIPLE
		q.erase("batch")


# другу: варка долями, чтобы логово не летело ему целиком
static func brief(q: Dictionary, one: Dictionary) -> void:
	one["t"] = floorf(float(q.get("t", 0.0)) / 15.0) * 15.0
	if q.has("batch"):
		one["batch"] = q["batch"]
	if q.has("done"):
		one["done"] = {"k": "food", "id": q["done"]["id"], "list": q["done"]["list"].slice(0, 6)}


static func lamps() -> Array:
	var out := []
	var gg = G()
	for k in gg.st:
		if gg.kind(k) == "cauldron" and gg.st[k].get("busy", false):
			var p: Vector2 = gg.U().foot(gg.cell(k))
			out.append(Vector4(p.x, p.y - 20.0, 240.0, 0.8))
	return out


# из сохранения
static func clean(q: Dictionary, one: Dictionary) -> void:
	if str(q.get("batch", "")) in DISH and str(q.get("batch", "")) != "":
		one["batch"] = str(q["batch"])
	if q.has("done"):
		var p: Dictionary = G().Depot.clean(q["done"])
		if not p.is_empty():
			one["done"] = p


# ---------- под рукой ----------

static func object(g, k: String, id: String, at: Vector2, o: Dictionary) -> void:
	var gg = G()
	var q: Dictionary = gg.of(k)
	if id == "mixer":
		if gg.runs(k):
			o["info"] = "ставь вплотную к большому казану" if _around(k, "cauldron").is_empty() else ("мешает" if q.get("busy", false) else "ждёт казан")
		return
	var mode := clampi(int(q.get("mode", 0)), 0, 2)
	var next: String = DISH[(mode + 1) % 3]
	var pick := func():
		q["mode"] = (mode + 1) % 3
		g._sfx("ui_move", null, -6.0)
		g._save()
		return true
	var turn: String = "варить " + g.den.RECIPES[next]["name"] if next != "" else "больше не варить"
	o["info"] = _word(g, k, q, mode)
	if q.has("done"):
		o["verb"] = "забрать: %s %d" % [title(g, q["done"]["id"]), q["done"]["list"].size()]
		o["fail"] = "Сумка полна"
		o["alt"] = turn
		o["alt_act"] = pick
		o["act"] = func():
			var was: int = q["done"]["list"].size()
			gg.Depot.Coffer._to_bag(g, q["done"])
			var left: int = q["done"]["list"].size()
			if left == 0:
				q.erase("done")
			g._save()
			return left < was
		return
	o["verb"] = turn
	o["act"] = pick


static func _word(g, k: String, q: Dictionary, mode: int) -> String:
	var gg = G()
	if q.has("batch"):
		return "варится %s: %d%%" % [title(g, q["batch"]), int(100.0 * float(q.get("t", 0.0)) / TIME)] + ("" if q.get("busy", false) else " · мешалка стоит")
	var arm := _around(k, "mixer")
	if arm.is_empty():
		return "поставь вплотную мешалку на валу"
	if mode == 0:
		return "выбери, что варить"
	if q.has("done"):
		return "готово: рядом поставь выгрузчик или ленту"
	if not gg.runs(arm[0]):
		return gg.state(g, arm[0])
	var no := lacks(g, DISH[mode])
	if not no.is_empty():
		return "на %s не хватает: " % g.den.RECIPES[DISH[mode]]["name"] + ", ".join(no.map(func(id): return "%s %d" % [String(g.INGREDIENTS[id][0]).to_lower(), int(g.den.RECIPES[DISH[mode]]["need"][id]) * TRIPLE - g.den.have(g, id)]))
	return "нет дров" if g.Yard.have(g, "wood") < 1 else "сейчас заложит"


# ---------- рисунки ----------

static func A():
	return load("res://gears_art.gd")


# кирпичная печь и чугунный казан шире неё
static func pot() -> Image:
	var i := F.blank(46, 40)
	F.box(i, 5, 18, 36, 21, F.INK)
	for y in range(19, 38):
		for x in range(6, 40):
			var row := (y - 19) / 4
			var seam := (y - 19) % 4 == 3 or (x + row % 2 * 4) % 8 == 0
			i.set_pixel(x, y, F.tone(BRICK, -0.38 if seam else 0.22 - (y - 19) * 0.012 - absf(x - 17.0) * 0.008 + (F.h(x / 8, row, 91) - 0.5) * 0.16))
	F.box(i, 16, 27, 14, 12, F.INK)      # топка
	F.box(i, 17, 28, 12, 10, Color("140c10"))
	F.box(i, 16, 26, 14, 2, F.tone(IRON, 0.1))
	for y in range(6, 24):      # бок казана
		var w := 21.0 * sqrt(maxf(0.0, 1.0 - pow((y - 6) / 19.0, 2.0)))
		for x in range(int(22.5 - w), int(23.5 + w)):
			var u := (x - 22.5) / maxf(1.0, w)
			i.set_pixel(x, y, F.INK if absf(u) > 0.95 else F.tone(IRON, -0.2 - absf(u + 0.35) * 0.45 - (y - 6) * 0.012))
	F.ell(i, 22.5, 8, 22, 7, F.INK)
	F.ell(i, 22.5, 7.6, 21, 6.2, F.tone(IRON, 0.18))
	F.ell(i, 22.5, 8, 18.5, 4.9, F.INK)
	F.ell(i, 22.5, 8.4, 17.5, 4.2, Color("1c1720"))
	for x in [0, 42]:      # ушки
		F.box(i, x, 9, 4, 5, F.INK)
		F.box(i, x + 1, 10, 2, 2, F.tone(IRON, 0.4))
	return i


static func post() -> Image:
	var i := F.blank(34, 52)
	F.box(i, 4, 44, 26, 7, F.INK)
	F.box(i, 5, 45, 24, 5, F.tone(WOOD, -0.05))
	F.box(i, 5, 45, 24, 1, F.tone(WOOD, 0.4))
	F.box(i, 11, 10, 12, 36, F.INK)
	for y in range(11, 45):
		for x in range(12, 22):
			i.set_pixel(x, y, F.tone(WOOD, 0.3 - (x - 12) * 0.05 + (F.h(x, y / 5, 93) - 0.5) * 0.12))
	for y in [18, 36]:
		F.box(i, 10, y, 14, 4, F.INK)
		F.box(i, 11, y + 1, 12, 2, F.tone(IRON, 0.3))
	F.line(i, Vector2(12, 40), Vector2(5, 46), 3, F.tone(WOOD, -0.2))
	F.line(i, Vector2(21, 40), Vector2(28, 46), 3, F.tone(WOOD, -0.2))
	return i


static func bowl(dish: String) -> Image:
	var i := F.blank(16, 13)
	for y in range(4, 12):      # белый бок с синей каймой
		var w := 7.4 - pow((y - 4) / 7.5, 2.0) * 4.0
		for x in range(int(7.5 - w), int(8.5 + w)):
			var edge: bool = absf(x - 7.5) > w - 1.0 or y == 11
			i.set_pixel(x, y, F.INK if edge else (Color("2f7a94") if y in [7, 8] else F.tone(Color("f4efe0"), -0.03 * (x - 4))))
	F.ell(i, 7.5, 4.0, 7.4, 3.4, F.INK)
	F.ell(i, 7.5, 3.9, 6.4, 2.5, Color("fbf6ea"))
	F.ell(i, 7.5, 4.1, 5.2, 1.7, F.tone(SOUP[dish], 0.05))
	for q in [[4, 4, Color("e8702c")], [7, 3, Color("7a4a30")], [9, 4, Color("fff0c8")], [10, 5, Color("e8702c")]]:
		F.box(i, q[0], q[1], 2, 1, q[2])
	return i


static func icon(id: String) -> Image:
	if id == "cauldron":
		return pot()
	var i := post()
	var c: Image = A().cog(8.0, 10, 0, IRON)
	i.blend_rect(c, Rect2i(Vector2i.ZERO, c.get_size()), Vector2i(16 - c.get_width() / 2, 0))
	return i


static func stand(g, c: CanvasItem, k: String, at: Vector2, id: String) -> void:
	var gg = G()
	var q: Dictionary = gg.of(k)
	var t: float = g.time
	if id == "mixer":
		var run: bool = gg.runs(k)
		A().put(c, A().tex("mixer", func(): return post()), at)
		var n := int(t * 9.0 * int(gg.net_of(k).get("speed", 1))) % 8 if run else 0
		A().mid(c, A().tex("mix_cog%d" % n, func(): return A().cog(8.0, 10, n, IRON)), at + Vector2(0, -62))
		return
	A().put(c, A().tex("cauldron", func(): return pot()), at)
	var top := at + Vector2(-0.75, -47.5)
	var busy: bool = q.get("busy", false)
	var dish := String(q.get("batch", q["done"]["id"] if q.has("done") else ""))
	var u := clampf(float(q.get("t", 0.0)) / TIME, 0.0, 1.0) if q.has("batch") else 1.0
	if q.has("batch"):
		_food(c, top, dish, u, t if busy else 0.0)
	if busy:      # огонь в топке и отсвет
		for x in 5:
			var h := 7.0 + 5.0 * sin(t * 11.0 + x * 2.1)
			c.draw_rect(Rect2((at + Vector2(-9 + x * 4, -3.0 - h)).round(), Vector2(4, h)), [Color("e8582c"), Color("f59a3a"), Color("ffd46a")][x % 3])
		c.draw_circle(at + Vector2(0, -8), 24.0, Color(1.0, 0.55, 0.2, 0.13 + 0.04 * sin(t * 9.0)))
	var arm := _around(k, "mixer")
	if not arm.is_empty():
		_paddle(g, c, top, gg.U().foot(gg.cell(arm[0])) + Vector2(0, -62), t * 2.4 * int(gg.net_of(arm[0]).get("speed", 1)) if busy else 0.6)
	if q.has("done"):      # чашки по краю
		for x in mini(5, q["done"]["list"].size()):
			var a := PI * (0.08 + 0.84 * x / 4.0)
			A().mid(c, A().tex("bowl_" + dish, func(): return bowl(dish)), top + Vector2(cos(a) * 29.0, sin(a) * 9.0 - 1.0))
	if busy or q.has("done"):
		for x in 5:
			var s := fposmod(t * 0.45 + x * 0.21, 1.0)
			c.draw_circle(top + Vector2(-18 + x * 9 + sin(s * 6.0 + x) * 5.0, -6.0 - s * 46.0), 4.0 + s * 7.0, Color(1, 1, 1, 0.26 * (1.0 - s)))


# что в казане: вода и мясо, потом рис поднимается, у шурпы ходят морковь и лук
static func _food(c: CanvasItem, m: Vector2, dish: String, u: float, t: float) -> void:
	var base := Color("a86a3a").lerp(SOUP[dish], u)
	var rise := 4.0 * u if dish == "plov" else 1.0
	for y in range(-4, 5):
		var w := 25.0 * sqrt(1.0 - pow(y / 5.2, 2.0))
		c.draw_rect(Rect2(m + Vector2(-w, y * 1.5 - rise * (1.0 - absf(y) / 6.0)), Vector2(w * 2.0, 2.5 + rise * 0.4)), base.lightened(0.12 - y * 0.03) if y < 1 else base.darkened(y * 0.03))
	for x in 22:
		var a := x * 2.4 + (t * 1.1 if dish == "shurpa" or u < 0.5 else 0.0)
		var r := 4.0 + fposmod(x * 7.3, 18.0)
		var p := m + Vector2(cos(a) * r * 1.15, sin(a) * r * 0.24 - rise * (1.0 - r / 26.0))
		var col: Color = [Color("e8702c"), Color("7a4a30"), Color("f0e0b0")][x % 3]
		if dish == "plov" and x % 3 == 2:
			col = Color("fff0c8")
		c.draw_rect(Rect2(p.round() - Vector2(1.5, 1.5), Vector2(4.5 if x % 3 == 0 else 3.0, 3.0)), col)
	if t > 0.0:
		for x in 4:
			var s := fposmod(t * 1.6 + x * 0.37, 1.0)
			c.draw_arc(m + Vector2(-15 + x * 10, sin(x * 4.0) * 3.0 - rise * 0.5), 1.5 + s * 3.0, 0.0, TAU, 8, Color(1, 0.95, 0.8, 0.5 * (1.0 - s)), 1.5)


# балка от мешалки, шест и лопасть, что ходит по кругу
static func _paddle(_g, c: CanvasItem, m: Vector2, head: Vector2, a: float) -> void:
	var hub := Vector2(m.x, minf(head.y, m.y - 26.0))
	for q in [[F.INK, 9.0], [WOOD, 6.0], [WOOD.lightened(0.3), 2.0]]:
		c.draw_line(head, hub, q[0], q[1])
	var foot := m + Vector2(cos(a) * 14.0, sin(a) * 4.0)
	for q in [[F.INK, 6.0], [IRON, 3.0]]:
		c.draw_line(hub, m + Vector2(0, -8), q[0], q[1])
		c.draw_line(m + Vector2(0, -8), foot, q[0], q[1])
	c.draw_circle(hub, 6.0, F.INK)
	c.draw_circle(hub, 4.0, IRON.lightened(0.3))
	var w := 5.0 + 3.0 * absf(cos(a))
	c.draw_rect(Rect2((foot - Vector2(w, 4)).round(), Vector2(w * 2.0, 6)), F.INK)
	c.draw_rect(Rect2((foot - Vector2(w - 1.5, 2.5)).round(), Vector2(w * 2.0 - 3.0, 3)), WOOD.lightened(0.2))
