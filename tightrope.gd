extends RefCounted
# Регистан, первое задание: вор вместо Бахрома идёт по канатам над площадью (сценка вокруг: stage.gd, "wire").
#   три каната змейкой: по первому вправо, прыжок, по второму влево, прыжок, по третьему к крыше караульни
#   идти: A и D. Держать равновесие: W и S, стрелка на дуге должна быть посередине. Трюк: E, прыжок у метки: Пробел
#   толпа скучает, трюки её веселят. Заскучала совсем — стражник лезет на канат: левая кнопка, пинок
# Упал — заново с начала того же каната. Проверка: tools/tightrope_test.gd
const TS := 48.0
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const HIGH := 102.0                    # высота каната, как у stage.gd ROPE
const X0 := 49.5
const X1 := 60.5
const ROWS := [29.3, 26.0, 22.62]      # земля под канатами
const WAY := [1.0, -1.0, 1.0]
const HOP := [59.4, 50.6]              # метки прыжка на следующий канат
const PACE := 50.0
const DULL := 14.0                     # за столько толпа заскучает совсем
const TRICKS := ["сальто", "волчок", "прыжок"]
const CHEER := ["Ого!", "Браво!", "Вот это да!", "Ай, молодец!"]
const YAWN := ["Скучно…", "И всё?", "Пойдём домой"]
const CROWD := {"c1": Vector2(52.6, 31.0), "c2": Vector2(54.3, 31.2), "c3": Vector2(57.6, 30.7), "c4": Vector2(53.8, 27.7), "c5": Vector2(58.3, 27.6), "c6": Vector2(51.6, 24.3), "c7": Vector2(57.9, 24.2)}

static var q := {}
static var demo := {}      # для съёмки и проверки: {act, hop, hit}


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func begin(g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "row": 0, "tries": 0, "moved": 0.0, "done": 0.0, "joy": 0.7, "tricks": 0, "fights": 0, "ready": false}
	_reset(g, on)


static func _reset(g, on: Dictionary) -> void:
	var men: Dictionary = on["men"]
	var h: Dictionary = men["hero"]
	q["tilt"] = 0.0
	q["vel"] = 0.0
	q["trick"] = {}          # {k, t}
	q["rest"] = 0.0          # передышка между трюками
	q["fall"] = 0.0
	q["leap"] = {}           # {a, b, t}
	q["foe"] = {}
	q["kick"] = 0.0
	q["gait"] = 0.0
	q["say"] = {}
	q["over"] = 0.0
	q["mood"] = ""
	q["joy"] = maxf(q["joy"], 0.65)
	var row: int = q["row"]
	Kit.put(h, _at(Vector2(X0 + 0.5 if WAY[row] > 0 else X1 - 0.5, ROWS[row])), 0.0 if WAY[row] > 0 else PI, "tight", 0.0)
	h["z"] = HIGH
	for k in ["g1"]:
		men[k].erase("gone")
		Kit.put(men[k], _at(Vector2(58.5, 19.7)), PI / 2, "breathe", 5.0)
		men[k]["z"] = 0.0
	for k in CROWD:
		Kit.put(men[k], _at(CROWD[k]), -PI / 2, "look", 1.8)
	on["at"] = _eye(h["pos"])
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}
	g.town.stream(g, 1.0)
	g.town.ready_now(g)


static func _eye(p: Vector2) -> Vector2:      # канат, толпа под ним и следующий канат
	return Vector2(lerpf(_at(Vector2(55.0, 0)).x, p.x, 0.22), p.y - HIGH + 0.5 * TS)


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	var men: Dictionary = on["men"]
	var h: Dictionary = men["hero"]
	g.town.stream(g, dt)
	for k in q["say"].keys():
		q["say"][k][1] -= dt
		if q["say"][k][1] <= 0.0:
			q["say"].erase(k)
	if q["done"] > 0.0:
		q["done"] += dt
		return q["done"] > 0.6
	if q["fall"] > 0.0:
		_falling(g, on, h, dt)
		return false
	on["at"] = (on["at"] as Vector2).lerp(_eye(h["pos"]), 1.0 - exp(-dt * 2.5))
	if not q["leap"].is_empty():
		_leap(g, h, dt)
		return false
	_hero(g, men, dt)
	if q["leap"].is_empty() and q["fall"] <= 0.0:
		_balance(g, h, dt)
	_joy(g, men, dt)
	_foe(g, men, dt)
	if q["row"] == 2 and h["pos"].x >= _at(Vector2(X1 - 0.35, 0)).x and q["trick"].is_empty():
		q["done"] = 0.001
		h["walk"] = false
		_cheer(men, 1.6)
	return false


# ---------- вор на канате ----------

static func _keys(g) -> Dictionary:
	var act: bool = demo.get("act", false) or demo.is_empty() and g.Opt.down("interact")
	var hop: bool = demo.get("hop", false) or demo.is_empty() and bool(g.inp["roll"])
	var hit: bool = demo.get("hit", false) or demo.is_empty() and bool(g.inp["attack"])
	if not q["ready"]:      # кнопка, которой листали разговор, не считается
		q["ready"] = not act and not hit
		return {"act": false, "hop": false, "hit": false}
	return {"act": act, "hop": hop, "hit": hit}


static func _hero(g, men: Dictionary, dt: float) -> void:
	var h: Dictionary = men["hero"]
	var key := _keys(g)
	q["rest"] = maxf(0.0, q["rest"] - dt)
	q["kick"] = maxf(0.0, q["kick"] - dt)
	if not q["trick"].is_empty():
		_trick(g, men, dt)
		return
	if q["kick"] > 0.0:
		return
	if key["hit"] and not q["foe"].is_empty():
		q["kick"] = 0.42
		h["face"] = 0.0 if q["foe"]["x"] > h["pos"].x else PI
		h["walk"] = false
		Kit.act(h, "kick", 17.0, true)
		g._sfx("sw_kick", h["pos"], 0.0)
		_strike(g, men)
		return
	if key["hop"] and near_mark(h["pos"]):
		q["leap"] = {"a": h["pos"], "b": Vector2(h["pos"].x, _at(Vector2(0, ROWS[q["row"] + 1])).y), "t": 0.0}
		h["walk"] = false
		Kit.act(h, "somersault", 24.0, true)
		g._sfx("leap", h["pos"], 0.0)
		return
	if key["act"] and q["rest"] <= 0.0 and q["foe"].is_empty():
		q["trick"] = {"k": q["tricks"] % TRICKS.size(), "t": 0.0, "face": h["face"]}
		h["walk"] = false
		Kit.act(h, ["somersault", "tight", "vault"][q["trick"]["k"]], [21.0, 0.0, 9.0][q["trick"]["k"]], true)
		g._sfx("leap", h["pos"], -4.0)
		return
	var mv: float = g.inp["move"].x
	var a: Dictionary = h
	if absf(mv) > 0.1:
		var x: float = clampf(a["pos"].x + mv * PACE * dt, _at(Vector2(X0 + 0.3, 0)).x, _at(Vector2(X1 - 0.3, 0)).x)
		if not q["foe"].is_empty() and signf(q["foe"]["x"] - x) != signf(q["foe"]["x"] - a["pos"].x + 0.01):      # мимо стражника не пройти
			x = a["pos"].x
		if not q["foe"].is_empty() and absf(q["foe"]["x"] - x) < 34.0:
			x = a["pos"].x
		q["gait"] = fposmod(q["gait"] + absf(x - a["pos"].x) / 5.5, 12.0)
		a["pos"].x = x
		a["face"] = 0.0 if mv > 0.0 else PI
		q["moved"] += dt
	a["walk"] = absf(mv) > 0.1
	a["gait"] = q["gait"]
	a["anim"] = "teeter" if absf(q["tilt"]) > 0.62 else "tight"
	a["fps"] = 12.0 if a["anim"] == "teeter" else 0.0
	a["once"] = false
	if a["anim"] == "teeter":
		a["walk"] = false


static func near_mark(p: Vector2) -> bool:
	return q["row"] < 2 and absf(p.x - _at(Vector2(HOP[q["row"]], 0)).x) < 34.0


static func _trick(g, men: Dictionary, dt: float) -> void:
	var h: Dictionary = men["hero"]
	var T: Dictionary = q["trick"]
	T["t"] += dt
	var u: float = T["t"] / 1.0
	match T["k"]:
		0: h["z"] = HIGH + 46.0 * sin(PI * clampf((u - 0.12) / 0.76, 0.0, 1.0))
		1:
			h["face"] = T["face"] + TAU * 2.0 * smoothstep(0.0, 1.0, u)
			h["z"] = HIGH + 8.0 * sin(PI * u)
		2: h["z"] = HIGH + 62.0 * absf(sin(PI * 2.0 * u)) * (1.0 if u < 0.5 else 0.7)
	if u < 1.0:
		return
	h["z"] = HIGH
	h["face"] = T["face"]
	q["tricks"] += 1
	q["trick"] = {}
	q["rest"] = 1.7
	q["joy"] = minf(1.0, q["joy"] + 0.36)
	q["vel"] += (1.25 if fposmod(q["t"] * 7.3, 2.0) > 1.0 else -1.25)      # после трюка надо поймать равновесие
	Kit.act(h, "tight", 0.0)
	_cheer(men, 1.3)
	g._sfx("cheer", h["pos"], -2.0)


static func _balance(g, h: Dictionary, dt: float) -> void:
	if not q["trick"].is_empty():
		return
	var gust := 0.62 * sin(q["t"] * 1.13) + 0.5 * sin(q["t"] * 2.37 + 1.0) + 0.3 * sin(q["t"] * 4.1)
	var acc: float = 1.7 * q["tilt"] + gust * (0.95 if h.get("walk", false) else 0.55) + g.inp["move"].y * 3.1
	q["vel"] += acc * dt
	q["vel"] *= exp(-dt * 1.5)
	q["tilt"] += q["vel"] * dt
	if absf(q["tilt"]) > 1.0:
		q["tilt"] = signf(q["tilt"])
		q["over"] += dt
		if q["over"] > 0.3:
			q["fall"] = 0.001
			q["tries"] += 1
			h["walk"] = false
			Kit.act(h, "tumble", 20.0, true)
			g._sfx("leap", h["pos"], 0.0)
	else:
		q["over"] = 0.0


static func _falling(g, on: Dictionary, h: Dictionary, dt: float) -> void:
	var was: float = q["fall"]
	q["fall"] += dt
	h["z"] = HIGH * (1.0 - pow(minf(1.0, q["fall"] / 0.6), 2.0))
	if was < 0.6 and q["fall"] >= 0.6:
		g.juice.dust(h["pos"], 8, Vector2.ZERO, 0.8)
		on["jolt"] = 0.3
		g._sfx("body", h["pos"], 2.0)
		Kit.act(h, "die", 9.0, true)
		q["say"]["c4"] = ["Упал!", 1.2]
	if q["fall"] > 1.9:
		_reset(g, on)
		on["dip"] = 0.5


static func _leap(g, h: Dictionary, dt: float) -> void:
	var L: Dictionary = q["leap"]
	L["t"] += dt
	var u: float = minf(1.0, L["t"] / 0.85)
	h["pos"] = (L["a"] as Vector2).lerp(L["b"], smoothstep(0.08, 0.92, u))
	h["z"] = HIGH + 54.0 * sin(PI * u)
	if u < 1.0:
		return
	h["z"] = HIGH
	q["leap"] = {}
	q["row"] += 1
	h["face"] = 0.0 if WAY[q["row"]] > 0 else PI
	Kit.act(h, "tight", 0.0)
	q["vel"] += 1.0
	q["foe"] = {}
	q["joy"] = minf(1.0, q["joy"] + 0.14)
	_cheer(g.Stage.on["men"], 1.2)
	g._sfx("cheer", h["pos"], -4.0)


# ---------- толпа ----------

static func _cheer(men: Dictionary, secs: float) -> void:
	q["mood"] = "glad"
	q["cheer"] = secs
	for k in CROWD:
		Kit.act(men[k], "hop", 13.0 + hash(k) % 4)
		men[k]["turn"] = -PI / 2
	var who: String = CROWD.keys()[(q["tricks"] * 3 + q["row"]) % CROWD.size()]
	q["say"][who] = [CHEER[(q["tricks"] + q["row"]) % CHEER.size()], 1.4]


static func _joy(g, men: Dictionary, dt: float) -> void:
	if q["foe"].is_empty():      # на драку смотрят не дыша
		q["joy"] = maxf(0.0, q["joy"] - dt / DULL)
	if q["mood"] == "glad":
		q["cheer"] -= dt
		if q["cheer"] > 0.0:
			return
		q["mood"] = ""
	var mood := "dull" if q["joy"] < 0.33 else "look"
	if mood != q["mood"]:
		q["mood"] = mood
		var n := 0
		for k in CROWD:
			n += 1
			if mood == "dull" and n % 2 == 0:
				Kit.act(men[k], "yawn", 7.0)
			elif mood == "dull":
				men[k]["turn"] = 1.2 + n
				Kit.act(men[k], "breathe", 5.0)
			else:
				men[k]["turn"] = -PI / 2
				Kit.act(men[k], "look", 1.8)
		if mood == "dull":
			q["say"][CROWD.keys()[int(q["t"]) % 7]] = [YAWN[int(q["t"]) % 3], 1.8]
			g._sfx("hmm", null, 0.0)
	if q["joy"] <= 0.0 and q["foe"].is_empty():
		_climb(g, men)


# ---------- стражник на канате ----------

static func _climb(g, men: Dictionary) -> void:
	q["fights"] += 1
	var way: float = WAY[q["row"]]
	var x: float = _at(Vector2(X1 - 0.3 if way > 0 else X0 + 0.3, 0)).x
	if absf(x - men["hero"]["pos"].x) < 170.0:      # вор уже у того края: лезет с другого
		x = _at(Vector2(X0 + 0.3 if way > 0 else X1 - 0.3, 0)).x
	q["foe"] = {"x": x, "hp": 3, "st": "up", "t": 0.0, "gait": 0.0}
	var m: Dictionary = men["g1"]
	Kit.put(m, Vector2(x, _at(Vector2(0, ROWS[q["row"]])).y), 0.0, "climb", 9.0)
	m["z"] = 0.0
	q["say"]["g1"] = ["Толпа зевает. А ну слезай!", 2.4]
	g._sfx("shout", m["pos"], 0.0)


static func _foe(g, men: Dictionary, dt: float) -> void:
	var f: Dictionary = q["foe"]
	if f.is_empty():
		return
	var m: Dictionary = men["g1"]
	var h: Dictionary = men["hero"]
	f["t"] += dt
	var to: float = h["pos"].x - f["x"]
	m["walk"] = false
	match f["st"]:
		"up":
			m["z"] = HIGH * minf(1.0, f["t"] / 1.0)
			if f["t"] > 1.0:
				_do(f, "come")
				Kit.act(m, "tight", 0.0)
		"come":
			m["face"] = 0.0 if to > 0.0 else PI
			if absf(to) > 48.0:
				f["x"] += signf(to) * 50.0 * dt
				f["gait"] = fposmod(f["gait"] + 50.0 * dt / 5.5, 12.0)
				m["walk"] = true
				m["gait"] = f["gait"]
			elif f["t"] > 0.5:
				_do(f, "wind")
				Kit.act(m, "alert", 8.0, true)
				g._sfx("rustle", m["pos"], 0.0)
		"wind":      # замахнулся: успей пнуть или отойди
			if f["t"] > 0.85:
				_do(f, "blow")
				Kit.act(m, "slash", 16.0, true)
				g._sfx("sw_heavy", m["pos"], 0.0)
				if absf(to) < 66.0:
					q["vel"] += 2.5 * (1.0 if q["tilt"] >= 0.0 else -1.0)
					g._sfx("hit_blunt", h["pos"], 0.0)
					g.Stage.on["jolt"] = 0.25
		"blow":
			if f["t"] > 0.9:
				_do(f, "come")
				Kit.act(m, "tight", 0.0)
		"hurt":
			if f["t"] > 0.65:
				_do(f, "come")
				Kit.act(m, "tight", 0.0)
		"down":
			m["z"] = HIGH * (1.0 - pow(minf(1.0, f["t"] / 0.55), 2.0))
			if f["t"] - dt < 0.55 and f["t"] >= 0.55:
				g.juice.dust(m["pos"], 9, Vector2.ZERO, 0.9)
				g._sfx("body", m["pos"], 3.0)
				Kit.act(m, "die", 9.0, true)
				q["say"]["g1"] = ["Ай! Моя спина!", 2.0]
				_cheer(men, 1.8)
				g._sfx("cheer", m["pos"], 2.0)
			if f["t"] > 2.4:
				q["foe"] = {}
				m["gone"] = true
				q["joy"] = 0.9
			return
	m["pos"] = Vector2(f["x"], m["pos"].y)


static func _do(f: Dictionary, what: String) -> void:
	f["st"] = what
	f["t"] = 0.0


static func _strike(g, men: Dictionary) -> void:
	var f: Dictionary = q["foe"]
	if f["st"] in ["up", "down"] or absf(men["hero"]["pos"].x - f["x"]) > 70.0:
		return
	var way := signf(f["x"] - men["hero"]["pos"].x)
	f["hp"] -= 1
	f["x"] = clampf(f["x"] + way * 34.0, _at(Vector2(X0 + 0.3, 0)).x, _at(Vector2(X1 - 0.3, 0)).x)
	q["vel"] += 0.5 * (1.0 if fposmod(q["t"], 1.0) > 0.5 else -1.0)
	g._sfx("hit_blunt", men["g1"]["pos"], 2.0)
	if f["hp"] <= 0:
		_do(f, "down")
		Kit.act(men["g1"], "tumble", 18.0, true)
	else:
		_do(f, "hurt")
		Kit.act(men["g1"], "teeter", 13.0)


# ---------- рисунок ----------

static func _line(n: int) -> Dictionary:      # канат тем же рисунком, что и городские (ropes.gd)
	var a := _at(Vector2(X0, ROWS[n]))
	var b := _at(Vector2(X1, ROWS[n]))
	return {"i": -1, "a": a, "b": b, "len": b.x - a.x, "cut": false, "side": 0, "nodes": [], "rest": 0.0, "soft": [], "props": [], "post": true, "ride": 0.0, "day": 0}


static func draw_low(_g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0 or q["row"] > 1:
		return
	# тень метки на земле под прыжком
	var p := _at(Vector2(HOP[q["row"]], ROWS[q["row"] + 1]))
	Kit.ring(c, p, 24.0, q["t"])


static func draw_thing(g, k: String, _p: Vector2) -> void:
	var c: CanvasItem = g.world
	if k == "window":      # окно в крыше караульни: внутри горит свет
		var o := _p + Vector2(0, -58)
		for w in [[Rect2(-27, -21, 54, 42), "20192c"], [Rect2(-24, -18, 48, 36), "8a5230"], [Rect2(-19, -13, 38, 26), "20192c"], [Rect2(-17, -11, 34, 22), "f2b84a"], [Rect2(-17, -11, 34, 7), "ffe29a"], [Rect2(-1.5, -13, 3, 26), "5a3420"], [Rect2(-19, -1.5, 38, 3), "5a3420"]]:
			c.draw_rect(Rect2(o + w[0].position, w[0].size), Color(w[1]))
		return
	if not k.begins_with("wire"):
		return
	if q.is_empty():
		q["off"] = g.Stage.on["off"]
	var r := _line(int(k[4]))
	if k.ends_with("a"):
		g.Ropes._draw_ladder(c, r, 0)
	elif k.ends_with("b"):
		g.Ropes._draw_ladder(c, r, 1)
	else:
		_rope(g, c, r, int(k[4]))


static func _rope(g, c: CanvasItem, r: Dictionary, n: int) -> void:
	var a: Vector2 = r["a"] - Vector2(0, HIGH)
	Pix.shadow(c, (r["a"] + r["b"]) * 0.5, r["len"] * 0.42, 0.10)
	c.draw_line(a, a + Vector2(r["len"], 0), Color("20192c"), 6.0)
	c.draw_line(a, a + Vector2(r["len"], 0), Color("e0c890"), 3.0)
	for x in range(0, int(r["len"]), 9):
		c.draw_rect(Rect2(roundf(a.x + x), a.y - 1.0, 2, 2), Color("a8874e"))
	for s in range(1, 16):      # флажки
		var p := a + Vector2(r["len"] * s / 16.0, 2)
		var sway := 1.6 * sin(g.Stage.on["t"] * 3.0 + s)
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, 0), p + Vector2(7, 0), p + Vector2(sway, 14)]), Color("20192c"))
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-5, 1), p + Vector2(5, 1), p + Vector2(sway, 11)]), Color(["d04434", "f2c230", "2a8a8a"][(s + n) % 3]))


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	var men: Dictionary = on["men"]
	var h: Dictionary = men["hero"]
	var foot: Vector2 = h["pos"] - Vector2(0, h.get("z", 0.0))
	if q["fall"] <= 0.0 and q["trick"].is_empty() and q["leap"].is_empty() and q["kick"] <= 0.0:      # шест
		var hand := foot + Vector2(0, -36)
		var way := Vector2.from_angle(-q["tilt"] * 0.55) * 78.0
		c.draw_line(hand - way, hand + way, Color("20192c"), 6.0)
		c.draw_line(hand - way, hand + way, Color("d04434"), 3.0)
		for s in [-1.0, 1.0]:
			c.draw_line(hand + way * s * 0.8, hand + way * s, Color("f2c230"), 3.0)
	for k in q["say"]:
		if men.has(k) and not men[k].has("gone"):
			g.Stage.Water._bubble(g, c, men[k]["pos"] + Vector2(0, -96.0 - men[k].get("z", 0.0)), q["say"][k][0])
	if q["done"] > 0.0 or q["fall"] > 0.0:
		return
	# метка прыжка на канате
	if q["row"] < 2 and q["leap"].is_empty():
		var a := _at(Vector2(HOP[q["row"]], ROWS[q["row"]])) - Vector2(0, HIGH)
		var b := _at(Vector2(HOP[q["row"]], ROWS[q["row"] + 1])) - Vector2(0, HIGH)
		var hot := near_mark(h["pos"])
		for n in 7:
			var u := fposmod(n / 7.0 + q["t"] * 0.35, 1.0)
			var p := a.lerp(b, u) + Vector2(26.0 * sin(PI * u) * WAY[q["row"]], -10.0)
			c.draw_circle(p, 4.6 if hot else 3.6, Color("2a1118"))
			c.draw_circle(p, 3.0 if hot else 2.2, Color("ffd45a"))
		c.draw_arc(a, 13.0 + 2.0 * sin(q["t"] * 5.0), 0, TAU, 24, Color("2a1118"), 6.0)
		c.draw_arc(a, 13.0 + 2.0 * sin(q["t"] * 5.0), 0, TAU, 24, Color("ffd45a"), 3.0)
	elif q["row"] == 2:
		Kit.arrow(c, _at(Vector2(X1 - 0.3, ROWS[2])) - Vector2(0, HIGH + 84.0), q["t"])
	# дуга равновесия за спиной вора: шарик посередине — стоит ровно
	if q["trick"].is_empty() and q["leap"].is_empty():
		var side := -1.0 if cos(h["face"]) > 0.0 else 1.0
		var o := foot + Vector2(side * 38.0, -42)
		var mid := 0.0 if side > 0.0 else PI
		for w in [[1.08, 13.0, Color(0.1, 0.06, 0.08, 0.85)], [0.98, 7.0, Color("c8402e")], [0.62, 7.0, Color("e8b84a")], [0.32, 7.0, Color("3aa07a")]]:
			c.draw_arc(o, 48.0, mid - w[0], mid + w[0], 24, w[2], w[1])
		var p := o + Vector2.from_angle(mid + q["tilt"] * 0.98 * side) * 48.0
		c.draw_circle(p, 9.0, Color("20192c"))
		c.draw_circle(p, 6.5, Color("fff3d8"))
	if not q["foe"].is_empty() and q["foe"]["st"] == "wind":
		Kit.eye(g, c, men["g1"]["pos"] - Vector2(0, HIGH + 100.0), clampf(q["foe"]["t"] / 0.85, 0.0, 1.0))


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	Kit.goal(c, "Пройди по канатам к крыше караульни", q["t"])
	# толпа: лицо и полоса
	var f := ThemeDB.fallback_font
	var r := Rect2(20, 128, 250, 44)
	c.draw_rect(r.grow(2), Color("2a1118"))
	c.draw_rect(r, Color(0.12, 0.08, 0.1, 0.88))
	c.draw_string(f, r.position + Vector2(12, 18), "Толпа" if q["joy"] >= 0.33 else "Толпа скучает!", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("fdf4d8") if q["joy"] >= 0.33 else Color("ffb09a"))
	c.draw_rect(Rect2(32, 152, 226, 12), Color("2a1118"))
	c.draw_rect(Rect2(34, 154, 222.0 * q["joy"], 8), Color("c8402e").lerp(Color("3aa07a"), smoothstep(0.2, 0.6, q["joy"])))
	for n in 3:      # какой канат
		var o := Vector2(290 + n * 26, 150)
		c.draw_circle(o, 9.0, Color("2a1118"))
		c.draw_circle(o, 6.5, Color("ffd45a") if n == q["row"] else Color("1f7672") if n < q["row"] else Color("4a3a40"))
	if q["fall"] > 0.0:
		Kit.dark(c, q["fall"] - 0.4)
		return
	var h: Dictionary = on["men"]["hero"]
	if not q["foe"].is_empty() and q["foe"]["st"] != "down":
		Kit.tip(c, "Стражник! ЛКМ  пинок, W и S  держись" if q["foe"]["st"] != "wind" else "Замахнулся! Пинай или отойди")
	elif near_mark(h["pos"]) and q["leap"].is_empty():
		Kit.tip(c, "Пробел  прыжок на следующий канат")
	elif absf(q["tilt"]) > 0.6:
		Kit.tip(c, "Падаешь! Жми %s" % ("W" if q["tilt"] > 0.0 else "S"))
	elif q["joy"] < 0.5 and q["rest"] <= 0.0:
		Kit.tip(c, g.Opt.say("E  трюк: толпе скучно"))
	elif q["moved"] < 3.0:
		Kit.tip(c, "A и D  идти.   W и S  держать равновесие")
