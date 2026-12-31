extends RefCounted
# Трущобы, первое задание: в одежде водоноса подслушать, где берлога (сценка вокруг: stage.gd, "water").
#   три кучки разбойников по дороге к колодцу. Внутри бирюзового круга слышно, внутри красного узнают в лицо
#   оглянулись — держи E: водонос льёт воду, и на него не смотрят. Пока льёт, разговора не слышно
#   вторая кучка идёт по улице, третья ещё и зовёт: «Налей!» Узнали — заново с этой кучки, услышанное раньше остаётся
# Проверка: tools/water_test.gd
const TS := 48.0
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const AREA := [Rect2(42.2, 29.4, 17.6, 10.2), Rect2(37.5, 34.1, 5.4, 1.8), Rect2(50.2, 23.0, 1.7, 7.0), Rect2(44.2, 18.4, 15.6, 5.4), Rect2(38.4, 20.1, 6.6, 1.8), Rect2(27.3, 18.7, 11.5, 7.0)]
const HARD := [[33.0, 20.1, 26.0]]
const DOOR := Vector2(30.8, 18.3)      # ковёр на стене, за ним берлога
const FLAT := 0.62                     # круги лежат на земле: по высоте они ниже, и слышно так же
const LINE := 2.7                      # столько слушать одну реплику
const POUR := 1.2
const WARN := 0.95                     # от «Кто там?» до взгляда
const LOOK := 1.7
const PACE := 104.0
# men — кто стоит и куда смотрит; hear, close — докуда слышно и откуда узнают; talk — сколько болтают между оглядками; ask — после какой реплики зовут
const GROUPS := [
	{"men": {"b1": [Vector2(51.0, 36.0), 0.0], "b2": [Vector2(52.5, 36.1), PI]}, "start": Vector2(43.6, 35.2), "hear": 3.7, "close": 1.9, "talk": 4.4, "ask": {},
		"lines": [["b1", "Атаман опять не вышел?"], ["b2", "Он в берлоге. Туда чужих не водят."], ["b1", "Она же тут рядом, у колодца."]], "clue": "Берлога у колодца"},
	{"men": {"b3": [Vector2(56.4, 20.6), PI], "b4": [Vector2(57.6, 20.9), PI]}, "start": Vector2(51.0, 27.8), "hear": 3.5, "close": 1.9, "talk": 4.0, "ask": {}, "way": [47.4, 56.4],
		"lines": [["b4", "Я у колодца был. Нет там двери!"], ["b3", "Есть. Её просто не видно."], ["b4", "Как это?"], ["b3", "Красный ковёр на стене. Дверь за ним."]], "clue": "Дверь за красным ковром"},
	{"men": {"b5": [Vector2(30.5, 23.3), 0.0], "b6": [Vector2(32.0, 23.2), PI], "b7": [Vector2(31.3, 24.1), -PI / 2]}, "start": Vector2(41.6, 21.0), "hear": 3.4, "close": 1.9, "talk": 3.7, "ask": {1: "b6", 3: "b7"},
		"lines": [["b5", "Слово помнишь? Без него не пустят."], ["b7", "Забыл… Напомни."], ["b6", "Тише ты! Скажешь: «Ночь длинная»."], ["b7", "«Ночь длинная». Теперь запомню."]], "clue": "Слово: «Ночь длинная»"},
]

static var q := {}
static var demo_hold := false


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func begin(g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "i": 0, "tries": 0, "moved": 0.0, "done": 0.0, "gait": 0.0, "won": -1.0, "caught": 0.0}
	_reset(g, on)


static func _reset(g, on: Dictionary) -> void:
	var men: Dictionary = on["men"]
	q["heard"] = 0.0
	q["line"] = -1
	q["phase"] = [0, 5.0]      # 0 болтают, 1 насторожились, 2 оглядываются
	q["notice"] = 0.0
	q["pour"] = 0.0
	q["ask"] = {}              # зовут: {who, t}
	q["asked"] = 0
	q["kind"] = 0.0            # после «Налей!» дают спокойно отойти
	q["leg"] = 0
	q["caught"] = 0.0
	q["cry"] = ""
	for n in range(q["i"], GROUPS.size()):
		_stand(men, n)
	Kit.put(men["hero"], _at(GROUPS[q["i"]]["start"]), men["hero"]["face"], "yoke", 0.0)
	on["at"] = _eye(men)
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}
	g.town.stream(g, 1.0)
	g.town.ready_now(g)


static func _stand(men: Dictionary, n: int) -> void:
	for k in GROUPS[n]["men"]:
		Kit.put(men[k], _at(GROUPS[n]["men"][k][0]), GROUPS[n]["men"][k][1], "breathe", 5.0)


static func mid(men: Dictionary, n: int) -> Vector2:
	var sum := Vector2.ZERO
	for k in GROUPS[n]["men"]:
		sum += men[k]["pos"]
	return sum / GROUPS[n]["men"].size()


# сколько плиток до кучки: круг лежит на земле
static func far(men: Dictionary, n: int) -> float:
	var d: Vector2 = men["hero"]["pos"] - mid(men, n)
	return Vector2(d.x, d.y / FLAT).length() / TS


static func _eye(men: Dictionary) -> Vector2:
	var h: Vector2 = men["hero"]["pos"]
	var o := mid(men, q["i"])
	return h.lerp(o, 0.45) if h.distance_to(o) < 9.0 * TS else h


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	var men: Dictionary = on["men"]
	g.town.stream(g, dt)
	if q["done"] > 0.0:
		q["done"] += dt
		return q["done"] > 1.8
	if q["caught"] > 0.0:
		q["caught"] += dt
		if q["caught"] > 1.7:
			_reset(g, on)
			on["dip"] = 0.5
		return false
	if q["won"] >= 0.0:
		q["won"] += dt
	_hero(g, men, dt)
	_group(g, men, dt)
	on["at"] = (on["at"] as Vector2).lerp(_eye(men), 1.0 - exp(-dt * 3.0))
	return false


static func pours() -> bool:
	return q["pour"] > 0.0


static func _hero(g, men: Dictionary, dt: float) -> void:
	var m: Dictionary = men["hero"]
	if demo_hold or g.Opt.down("interact"):
		if q["pour"] <= 0.0:
			Kit.act(m, "decant", 12.0)
			g._sfx("splash", m["pos"], -8.0)
		q["pour"] += dt
		m["walk"] = false
		var o: Vector2 = men[q["ask"]["who"]]["pos"] if not q["ask"].is_empty() else mid(men, q["i"])
		if m["pos"].distance_to(o) < 5.0 * TS:
			m["face"] = rotate_toward(m["face"], (o - m["pos"]).angle(), 7.0 * dt)
		return
	q["pour"] = 0.0
	var was: Vector2 = m["pos"]
	var going := Kit.walk(g, m, g.inp["move"], false, dt, q["off"], AREA, HARD, PACE)
	m["anim"] = "yoke"
	m["fps"] = 0.0
	if going:
		q["moved"] += dt
		q["gait"] = fposmod(q["gait"] + maxf(m["pos"].distance_to(was), PACE * dt * 0.35) * 24.0 / 43.0, 24.0)
		m["gait"] = q["gait"]


static func _group(g, men: Dictionary, dt: float) -> void:
	var n: int = q["i"]
	var G: Dictionary = GROUPS[n]
	var d := far(men, n)
	q["kind"] = maxf(0.0, q["kind"] - dt)
	if not q["ask"].is_empty():
		_asked(g, men, dt)
		return
	_cycle(g, men, G, d, dt)
	_stroll(men, G)
	var why := ""
	if d < G["close"] and q["kind"] <= 0.0:
		why = "Э, да это не водонос!"
	elif q["phase"][0] == 2 and d < G["hear"] + 0.8 and not pours():
		why = "Водонос, а воду не льёт?"
	var was: float = q["notice"]
	q["notice"] = clampf(was + (dt / 0.6 if why != "" else -dt * 1.2), 0.0, 1.0)
	if was <= 0.0 and why != "":
		g._sfx("rustle", mid(men, n), 0.0)
	if q["notice"] >= 1.0:
		_caught(g, men, why)
		return
	if d < G["hear"] and not pours() and q["phase"][0] != 2:
		_listen(g, men, G, dt)


static func _listen(g, men: Dictionary, G: Dictionary, dt: float) -> void:
	var lines: Array = G["lines"]
	q["heard"] += dt
	var now := int(q["heard"] / LINE)
	if now > q["asked"] and G["ask"].has(q["asked"]):
		q["ask"] = {"who": G["ask"][q["asked"]], "t": 0.0, "got": 0.0}
		q["asked"] = now
		q["heard"] = now * LINE
		var m: Dictionary = men[q["ask"]["who"]]
		m["turn"] = (men["hero"]["pos"] - m["pos"]).angle()
		Kit.act(m, "point", 9.0, true)
		g._sfx("rustle", m["pos"], 2.0)
		return
	q["asked"] = maxi(q["asked"], now)
	if now >= lines.size():
		_learned(g, men)
		return
	if now != q["line"]:
		q["line"] = now
		var who: Dictionary = men[lines[now][0]]
		if who["to"] == null:
			Kit.act(who, "point" if now % 2 == 0 else "breathe", 9.0 if now % 2 == 0 else 6.0, now % 2 == 0)


static func _learned(g, men: Dictionary) -> void:
	var n: int = q["i"]
	for k in GROUPS[n]["men"]:
		men[k]["to"] = null
		Kit.act(men[k], "laugh", 14.0)
	g._sfx("good", null, 0.0)
	q["won"] = 0.0
	q["heard"] = 0.0
	q["line"] = -1
	q["asked"] = 0
	q["notice"] = 0.0
	q["phase"] = [0, 5.0]
	if n + 1 >= GROUPS.size():
		q["done"] = 0.001
		men["hero"]["walk"] = false
		return
	q["i"] = n + 1


# болтают, потом «Кто там?», потом смотрят
static func _cycle(g, men: Dictionary, G: Dictionary, d: float, dt: float) -> void:
	var p: Array = q["phase"]
	if p[0] == 0 and d > G["hear"] + 1.6:      # вдалеке никого: спокойно болтают
		p[1] = maxf(p[1], 1.6)
		return
	p[1] -= dt
	if p[1] > 0.0:
		return
	p[0] = (p[0] + 1) % 3
	p[1] = [G["talk"] * (0.85 + 0.3 * fposmod(q["t"] * 0.37, 1.0)), WARN, LOOK][p[0]]
	for k in G["men"]:
		var m: Dictionary = men[k]
		m["to"] = null
		match p[0]:
			0:
				m["turn"] = G["men"][k][1] if not G.has("way") else m["face"]
				Kit.act(m, "breathe", 5.0)
			1:
				Kit.act(m, "alert", 9.0, true)
			2:
				m["turn"] = (men["hero"]["pos"] - m["pos"]).angle()
				Kit.act(m, "spy", 13.0, true)
	if p[0] == 1:
		g._sfx("rustle", mid(men, q["i"]), 0.0)


# вторая кучка шагает по улице туда и обратно
static func _stroll(men: Dictionary, G: Dictionary) -> void:
	if not G.has("way") or q["phase"][0] != 0:
		return
	var keys: Array = G["men"].keys()
	if keys.any(func(k): return men[k]["to"] != null):
		return
	var x: float = G["way"][q["leg"]]
	if absf(men[keys[0]]["pos"].x / TS - q["off"].x - x) < 0.3:
		q["leg"] = 1 - q["leg"]
		x = G["way"][q["leg"]]
	for n in keys.size():
		var base: Vector2 = G["men"][keys[n]][0]
		men[keys[n]]["to"] = _at(Vector2(x + n * 1.2, base.y))
		men[keys[n]]["speed"] = 44.0
		men[keys[n]]["once"] = false


# «Эй, водонос, налей!» — подойти к нему и налить
static func _asked(g, men: Dictionary, dt: float) -> void:
	var a: Dictionary = q["ask"]
	a["t"] += dt
	if at_asker(men) and pours():
		a["got"] += dt
		if a["got"] >= POUR:
			Kit.act(men[a["who"]], "sip", 8.0)
			q["ask"] = {}
			q["kind"] = 3.2
			q["phase"] = [0, 5.2]
			g._sfx("good", null, -6.0)
	elif a["t"] > 9.0:
		_caught(g, men, "Оглох? Да ты не водонос!")


static func at_asker(men: Dictionary) -> bool:
	return not q["ask"].is_empty() and men["hero"]["pos"].distance_to(men[q["ask"]["who"]]["pos"]) < 1.55 * TS


static func _caught(g, men: Dictionary, cry: String) -> void:
	q["caught"] = 0.001
	q["cry"] = cry
	q["tries"] += 1
	for k in GROUPS[q["i"]]["men"]:
		men[k]["to"] = null
		men[k]["turn"] = (men["hero"]["pos"] - men[k]["pos"]).angle()
		Kit.act(men[k], "point", 11.0, true)
	men["hero"]["walk"] = false
	Kit.act(men["hero"], "yoke", 0.0)
	g._sfx("block", null, -4.0)


# куда идти дальше: через проход, а не сквозь стену
static func path(men: Dictionary) -> Vector2:
	var v: Vector2 = men["hero"]["pos"] / TS - q["off"]
	if q["i"] == 1:
		if v.y > 29.3:
			return _at(Vector2(51.0, 28.6)) if absf(v.x - 51.0) < 0.6 else _at(Vector2(51.0, 30.6))
		if v.y > 23.6:
			return _at(Vector2(51.0, 22.9))
	if q["i"] == 2 and v.x > 38.6:
		if v.y > 23.6:
			return _at(Vector2(51.0, 22.9))
		return _at(Vector2(38.0, 21.0)) if v.x < 44.6 or absf(v.y - 21.0) < 0.5 else _at(Vector2(45.2, 21.0))
	return mid(men, q["i"])


# ---------- рисунок ----------

static func draw_low(_g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	var G: Dictionary = GROUPS[q["i"]]
	var o := mid(on["men"], q["i"])
	Kit.ring(c, o, G["hear"] * TS, q["t"])
	if q["ask"].is_empty():
		var hot: float = 0.30 + 0.25 * q["notice"]
		c.draw_set_transform(o + Vector2(0, 2), 0.0, Vector2(1.0, FLAT))
		c.draw_circle(Vector2.ZERO, G["close"] * TS, Color(0.95, 0.25, 0.2, hot * (0.4 if q["kind"] > 0.0 else 1.0)))
		c.draw_arc(Vector2.ZERO, G["close"] * TS, 0, TAU, 40, Color(1.0, 0.4, 0.3, 0.9), 3.0)
		if q["phase"][0] == 2:      # смотрят: круг желтеет
			c.draw_arc(Vector2.ZERO, (G["hear"] + 0.8) * TS, 0, TAU, 48, Color("ffd45a"), 5.0)
			c.draw_circle(Vector2.ZERO, (G["hear"] + 0.8) * TS, Color(1.0, 0.8, 0.25, 0.16))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ковёр на стене: open — насколько отодвинут
static func rug(c: CanvasItem, p: Vector2, open: float) -> void:
	var w := int(lerpf(44.0, 9.0, open))
	var x0 := -22
	var dot := func(x: float, y: float, dx: float, dy: float, col: String): c.draw_rect(Rect2((p + Vector2(x, y) * 1.5).snapped(Vector2(1.5, 1.5)), Vector2(dx, dy) * 1.5), Color(col))
	dot.call(x0 - 3, -63, 50, 3, "2a1420")      # палка, на которой он висит
	dot.call(x0 - 2, -62, 48, 1, "a8683a")
	dot.call(x0 - 1, -60, w + 2, 56, "2a1420")
	dot.call(x0, -60, w, 55, "a02c34")
	dot.call(x0 + 2, -58, w - 4, 51, "e0b45a")
	dot.call(x0 + 3, -57, w - 6, 49, "7a1f2c")
	if open < 0.3:
		for k in 3:      # три ромба
			for y in 13:
				var r := 6 - absi(y - 6)
				var yy := -55 + k * 16 + y
				dot.call(x0 + w / 2 - r * 2, yy, r * 4 + 1, 1, "c8404a")
				if r > 2:
					dot.call(x0 + w / 2 - (r - 2) * 2, yy, (r - 2) * 4 + 1, 1, "f0d79a" if r < 5 else "2f7f86")
		for k in 6:
			for x in [x0 + 5, x0 + w - 8]:
				dot.call(x, -54 + k * 8, 3, 3, "f0d79a")
	else:      # собран складками
		for x in range(x0 + 1, x0 + w, 3):
			dot.call(x, -60, 1, 55, "4a121c")
	for x in range(x0, x0 + w, 2):
		dot.call(x, -5, 1, 3, "f0d79a")


static func draw_thing(g, k: String, p: Vector2) -> void:
	if k == "jugs" and g.Stage.on["v"].get("back", 0.0) > 0.0:      # коромысло поставил рядом
		g.Stage._yoke(g, p)


# слова сквозь шум: далеко слышны только обрывки
static func garble(text: String, clear: float) -> String:
	if clear >= 1.0:
		return text
	var out := ""
	for n in text.length():
		out += text[n] if text[n] == " " or fposmod(sin(n * 12.9 + text.length()) * 437.5, 1.0) < clear * 0.6 else "·"
	return out


static func _bubble(g, c: CanvasItem, at: Vector2, text: String, dye := "2a1420", paper := "fdf0d0") -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20.0
	var x := clampf(at.x - w / 2.0, g.Stage.on["at"].x - 466.0, g.Stage.on["at"].x + 466.0 - w)
	var r := Rect2(x, at.y - 24.0, w, 25.0)
	c.draw_rect(r.grow(2.5), Color("2a1118"))
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-8, 1), at + Vector2(8, 1), at + Vector2(0, 12)]), Color("2a1118"))
	c.draw_rect(r, Color(paper))
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 0), at + Vector2(5, 0), at + Vector2(0, 8)]), Color(paper))
	c.draw_string(f, r.position + Vector2(10, 18), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(dye))


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	var men: Dictionary = on["men"]
	var h: Vector2 = men["hero"]["pos"]
	if q["done"] > 0.0:
		return
	var n: int = q["i"]
	var G: Dictionary = GROUPS[n]
	var d := far(men, n)
	var first: String = G["men"].keys()[0]
	if q["caught"] > 0.0:
		_bubble(g, c, men[first]["pos"] + Vector2(0, -96), q["cry"], "8f1f1f")
		return
	if not q["ask"].is_empty():
		_bubble(g, c, men[q["ask"]["who"]]["pos"] + Vector2(0, -96), "Эй, водонос! Налей!", "1f5a6a")
	elif q["phase"][0] == 0:
		if d < G["hear"] + 2.6:
			var clear: float = 0.0 if pours() else 1.0 if d < G["hear"] else 0.6 * (1.0 - (d - G["hear"]) / 2.6)
			var line: Array = G["lines"][mini(int(q["heard"] / LINE), G["lines"].size() - 1)]
			_bubble(g, c, men[line[0]]["pos"] + Vector2(0, -96), garble(line[1], clear), "2a1420" if clear >= 1.0 else "7a6a5a")
	else:
		for k in G["men"]:
			Kit.eye(g, c, men[k]["pos"] + Vector2(0, -92), maxf(q["notice"], 0.3 if q["phase"][0] == 1 else 0.65))
	if q["notice"] > 0.02:
		Kit.eye(g, c, h + Vector2(0, -100), q["notice"])
	elif not q["ask"].is_empty() and at_asker(men):
		Kit.bar(c, h + Vector2(0, 9), q["ask"]["got"] / POUR)
	elif d < G["hear"] and q["ask"].is_empty():
		Kit.bar(c, h + Vector2(0, 9), q["heard"] / (LINE * G["lines"].size()))
	else:      # стрелка, куда идти
		var to: Vector2 = path(men) - h if q["ask"].is_empty() else men[q["ask"]["who"]]["pos"] - h
		var way: Vector2 = Vector2(to.x, to.y).normalized()
		var p := h + Vector2(0, -30) + way * (62.0 + 5.0 * sin(q["t"] * 5.0))
		var side := way.orthogonal()
		for w in [[14.0, "2a1118"], [9.5, "ffd45a"]]:
			c.draw_colored_polygon(PackedVector2Array([p + way * w[0], p - way * w[0] * 0.6 + side * w[0] * 0.9, p - way * w[0] * 0.6 - side * w[0] * 0.9]), Color(w[1]))


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	Kit.goal(c, "Все трое проговорились!" if q["done"] > 0.0 else "Подслушай, где берлога атамана", q["t"])
	for n in GROUPS.size():      # что уже узнал
		var got: bool = n < q["i"] or q["done"] > 0.0
		var r := Rect2(20, 130 + n * 36, 264 if got else 36, 30)
		var fresh: bool = got and n == q["i"] - (0 if q["done"] > 0.0 else 1) and q["won"] >= 0.0 and q["won"] < 2.0
		c.draw_rect(r.grow(2), Color("ffd45a") if fresh else Color("2a1118"))
		c.draw_rect(r, Color("1f7672") if got else Color(0.12, 0.08, 0.1, 0.85))
		c.draw_string(f, r.position + Vector2(12, 21), GROUPS[n]["clue"] if got else "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("fdf4d8"))
	if q["done"] > 0.0:
		return
	if q["caught"] <= 0.0:
		var men: Dictionary = on["men"]
		var G: Dictionary = GROUPS[q["i"]]
		var d := far(men, q["i"])
		if not q["ask"].is_empty():
			Kit.tip(c, g.Opt.say("E  держи: налить ему воды") if at_asker(men) else "Зовут! Подойди и налей воды")
		elif q["phase"][0] > 0 and d < G["hear"] + 1.0:
			Kit.tip(c, g.Opt.say("E  держи: лей воду, пока смотрят"))
		elif d < G["close"] + 0.35 and q["kind"] <= 0.0:
			Kit.tip(c, "Слишком близко! Отойди от красного круга")
		elif pours():
			Kit.tip(c, "Вода шумит, разговора не слышно. Отпусти")
		elif d < G["hear"]:
			Kit.tip(c, "Слушай. Обернутся: лей воду" if q["i"] < 2 else "Слушай. Тут ещё и воды попросят")
		elif q["moved"] < 0.8 or q["won"] > 1.2:
			Kit.tip(c, "Встань в бирюзовый круг: оттуда слышно")
	Kit.dark(c, q["caught"] - 0.2)
