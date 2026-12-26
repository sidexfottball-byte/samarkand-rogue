extends RefCounted
# Тихие вылазки. Две: ночной пир у бека и сад дворца. Драки нет: заметили — всё с начала.
# Стража и слуги ходят своими кругами, перед каждым виден его взгляд. В темноте взгляд короче: гаси светильники.
# Под столами и в бочках не видно. На пиру надо снять ключ с пояса бека, пока он дремлет, и открыть его сундук.
# В саду дорогу до калитки показывает Нигора, дальше один, до дверей тронного зала.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Art := preload("res://house_art.gd")
const Places := preload("res://places.gd")
const Talk := preload("res://talk.gd")
const Bosses := preload("res://bosses.gd")
const HOLD := 2.4                      # столько снимать ключ
const REST := 6                        # через сколько дней бек снова зовёт гостей
const DARK := 18.0                     # потом погашенный светильник зажгут, если рядом стража
const NAP := [4.6, 0.7, 2.7]           # бек: дремлет, шевелится, смотрит
const SEE := {"guard": [6.2, 0.56, 2.0], "servant": [4.8, 0.6, 1.5], "guest": [2.4, 0.7, 0.8], "host": [6.0, 0.6, 2.4]}      # плиток, полуугол, как быстро замечает
const WALK := {"guard": 74.0, "servant": 88.0}
# комнаты и проходы: x, y, ширина, высота. men: кто, вид, круг по точкам
const MAPS := {
	"feast": {"name": "Пир у бека", "cell": "rich", "near": Vector2(38.0, 20.3), "start": Vector2(3.0, 26.6), "exit": Vector2(3.0, 29.72),
		"rooms": [[0, 20, 14, 9, "yard", true], [16, 20, 16, 9, "grass", true], [34, 21, 11, 8, "clay", false], [36, 5, 9, 13, "marble", false], [12, 5, 22, 13, "marble", false], [0, 5, 10, 9, "carpet", false]],
		"halls": [[2, 29, 2, 1], [14, 23, 2, 3], [32, 24, 2, 3], [39, 18, 3, 3], [34, 11, 2, 3], [10, 9, 2, 2]],
		"lamps": [[7.0, 20.8], [18.0, 20.8], [29.6, 20.8], [35.0, 21.8], [44.0, 21.8], [37.0, 5.8], [14.0, 5.8], [19.6, 5.8], [27.4, 5.8], [32.8, 5.8], [14.0, 16.6], [32.8, 16.6], [1.2, 5.8], [19.8, 9.2], [26.2, 9.2], [19.8, 15.0], [26.2, 15.0]],
		"tables": [[16.4, 9.4], [16.4, 14.2], [23.0, 14.2], [29.6, 9.4], [29.6, 14.2]],
		"barrels": [[1.0, 21.0], [12.8, 21.0], [17.0, 28.2], [35.0, 28.2], [44.2, 25.4], [36.8, 16.8]],
		"trees": [[21.0, 23.4], [27.0, 23.4], [21.0, 27.4], [27.6, 27.6]],
		"plants": [[23.6, 21.0], [24.6, 21.0], [12.8, 5.8], [44.2, 5.8]],
		"boxes": [[8.4, 24.4], [9.3, 24.4], [38.0, 25.2], [40.6, 25.2]],
		"men": [["guard", "guard", [[5.0, 22.2], [12.0, 22.2], [12.0, 27.2], [5.6, 27.2]]],
			["guard", "guard", [[18.0, 25.4], [30.4, 25.4]]],
			["servant", "cook", [[36.0, 23.6], [43.0, 23.6], [43.0, 27.2], [36.0, 27.2]]],
			["servant", "citizen2", [[40.5, 22.6], [40.5, 14.6], [38.0, 14.6], [38.0, 12.4], [31.6, 12.0], [19.6, 12.0], [31.6, 12.0], [38.0, 12.4], [38.0, 14.6], [40.5, 14.6]]],
			["servant", "trader_w", [[42.8, 7.0], [42.8, 16.6], [37.6, 16.6], [37.6, 7.0]]],
			["guard", "guard", [[13.4, 7.4], [13.4, 16.2], [19.8, 16.8], [13.4, 16.2]]]]},
	"garden": {"name": "Сад дворца", "cell": "palace", "near": Vector2(20.0, 38.0), "start": Vector2(1.6, 26.6), "exit": Vector2(1.0, 29.72),
		"rooms": [[0, 22, 10, 7, "yard", true], [12, 13, 19, 16, "grass", true], [33, 11, 10, 18, "marble", false], [12, 0, 31, 8, "grass", true], [20, -12, 14, 8, "marble", false]],
		"halls": [[0, 29, 2, 1], [10, 25, 2, 3], [31, 15, 2, 3], [37, 8, 3, 3], [25, -4, 3, 4]],
		"lamps": [[5.0, 22.8], [15.0, 13.8], [22.0, 13.8], [29.6, 13.8], [34.0, 11.8], [42.0, 11.8], [34.2, 27.6], [14.0, 0.8], [22.6, 0.8], [30.6, 0.8], [41.0, 0.8], [21.0, -11.2], [33.0, -11.2]],
		"tables": [], "hauz": [[21.5, 21.6]],
		"barrels": [[13.0, 28.2], [30.0, 28.2], [30.0, 19.4], [42.2, 20.6], [33.8, 16.0], [42.0, 7.2], [13.0, 7.2], [21.0, -4.8]],
		"trees": [[16.0, 17.2], [26.6, 17.2], [16.0, 24.6], [26.6, 24.8], [18.6, 4.4], [32.4, 4.4]],
		"plants": [[18.6, 28.2], [19.6, 28.2], [24.0, 28.2], [25.0, 28.2], [12.8, 13.8], [36.0, 0.8], [18.0, 0.8]],
		"boxes": [], "pillars": [[35.6, 15.4], [40.4, 15.4], [35.6, 20.6], [40.4, 20.6], [35.6, 25.4], [40.4, 25.4], [23.2, -8.4], [30.8, -8.4]],
		"men": [["guard", "guard", [[14.0, 19.0], [14.0, 26.6], [23.4, 26.6], [14.0, 26.6]]],
			["guard", "guard", [[28.6, 26.4], [28.6, 15.6], [18.6, 15.6], [28.6, 15.6]]],
			["guard", "guard", [[38.0, 13.6], [38.0, 27.4]]],
			["servant", "trader_w", [[34.4, 18.0], [41.6, 18.0], [41.6, 23.2], [34.4, 23.2]]],
			["guard", "guard", [[40.6, 5.6], [21.4, 6.4], [21.4, 2.6], [40.6, 2.6]]],
			["guard", "guard", [[14.6, 3.0], [26.6, 6.6]]],
			["guard", "guard", [[22.0, -6.2], [32.0, -6.2], [32.0, -10.0], [22.0, -10.0]]]]},
}

static var got := {}                   # вылазка -> день, когда удалась
static var S := {}                     # что идёт сейчас


static func data() -> Dictionary:
	return got


static func restore(d) -> void:
	got = {}
	S = {}
	if d is Dictionary:
		for k in d:
			if MAPS.has(k) and (d[k] is float or d[k] is int):
				got[k] = int(d[k])


static func on(g) -> bool:
	return not S.is_empty() and g.houses.on


static func at(g, x: float, y: float) -> Vector2:
	return (Vector2(g.houses.plan.vault_at) + Vector2(x, y)) * TS


static func _u(g, x: float, y: float) -> Vector2:
	return Vector2(g.houses.plan.vault_at) + Vector2(x, y)


# ---------- вход из города ----------

static func fill(g, cell: String) -> void:
	for key in MAPS:
		var m: Dictionary = MAPS[key]
		if m["cell"] != cell:
			continue
		var spot := Bosses._wall(g, m["near"])
		if spot.x < 0.0:
			continue
		var p := Places._use(g, "sneak_" + key, spot.x, spot.y, [], "Через забор: пир у бека" if key == "feast" else "Калитка гарема", func(gm, q): _knock(gm, key, q["pos"] + Vector2(0, 30)))
		p["draw"] = func(c, q): _draw_door(g, c, q, key)
		p["glow"] = func(): return [p["pos"] + Vector2(0, -40), 120.0, 0.55 + 0.08 * sin(g.time * 4.0), Color(1.0, 0.72, 0.4)] if ready(g, key) == "" else []


static func _draw_door(g, c: CanvasItem, p: Dictionary, key: String) -> void:
	if key == "feast":
		Pix.spr(c, "ladder", p["pos"] + Vector2(0, 2), 3)
		return
	Art.spr(c, "door_rich", p["pos"] + Vector2(0, 4))
	if ready(g, key) == "":
		g.streets.person(c, "trader_w", p["pos"] + Vector2(44, 12), Vector2.DOWN, g.time, true)


# куда вести: калитка или забор. INF — это место ещё не построено или идти незачем
static func spot(g, key: String) -> Vector2:
	if key == "garden" and ready(g, key).begins_with("Заперто"):
		return Vector2.INF
	for p in g.town.cell_of(MAPS[key]["cell"]).get("props", []):
		if p["name"] == "sneak_" + key:
			return p["pos"]
	return Vector2.INF


# "" — можно идти, иначе почему нельзя
static func ready(g, key: String) -> String:
	if key == "garden":
		if Bosses.beaten.has("palace") or String(g.story.get("ending", "")) != "":
			return "Калитка открыта, сад пуст. Идти больше не к кому."
		if not g._story_seen("palace"):
			return "Заперто изнутри. Нужен свой человек во дворце."
	elif got.has(key) and g.day_n - int(got[key]) < REST:
		return "За забором тихо. Бек зовёт гостей не каждый день."
	if g._clock_is_day():
		return "За забором режут барана и ставят столы. Гости придут ночью." if key == "feast" else "Нигора выйдет к калитке ночью."
	return ""


static func _knock(g, key: String, back: Vector2) -> void:
	var no := ready(g, key)
	if no != "":
		g._say(no, 4.0)
		return
	if g.wanted or g.enemies.any(func(e): return not e.dead and e.state == "chase" and e.pos.distance_to(g.hero.pos) < 600.0):
		g._say("Сначала оторвись от погони.", 3.0)
		return
	var feast := key == "feast"
	Talk.open(g, null, MAPS[key]["name"] if feast else "Нигора", "merchant" if feast else "trader_w",
		"За забором шумно, полный дом гостей. Ключ от сундука бек носит на поясе. Драться нельзя: увидят и выставят." if feast else "Идём, я знаю, когда сменяется стража. До сада доведу, дальше ты один. Не дерись: на шум сбежится весь дворец.",
		[{"t": "Лезу" if feast else "Веди", "act": func():
			go(g, key, back)
			return ""}, {"t": "Не сейчас", "act": func(): return ""}])


static func go(g, key: String, back: Vector2) -> void:
	g.houses.enter(g, {"id": "sneak_" + key, "cell": MAPS[key]["cell"], "seed": 4, "kind": "sneak", "trade": key, "at": back, "site": [], "painted": false, "base": back})


# ---------- расстановка ----------

static func enter(g) -> void:
	var key: String = g.houses.home["trade"]
	var m: Dictionary = MAPS[key]
	S = {"key": key, "m": m, "men": [], "lamps": [], "out": 0.0, "steal": -1.0, "has": false, "tries": 0, "dim": 1.0, "nap": 0.0, "sure": Vector2.ZERO, "maid": {}, "won": false, "t": 0.0}
	for q in m["lamps"]:
		var u := _u(g, q[0], q[1])
		var p: Dictionary = g._prop("lampstand", u.x, u.y, [[Vector2(0, -4), 10.0]], false, "use", {"label": "Погасить", "time": 0.0, "use": func(gm, w): _snuff(gm, w)})
		p["lamp"] = g.lamps.size()
		p["dark"] = 0.0
		g.lamps.append(Vector4(p["pos"].x, p["pos"].y - 60.0, 330.0, 1.0))
		S["lamps"].append(p)
	for q in m["trees"]:
		var u := _u(g, q[0], q[1])
		g._prop("tut", u.x, u.y, [[Vector2(0, -8), 16.0]], true)
	for q in m["plants"]:
		var u := _u(g, q[0], q[1])
		g._prop("plant", u.x, u.y, g._circ(14))
	for q in m.get("pillars", []):
		var u := _u(g, q[0], q[1])
		g._prop("pillar", u.x, u.y, [[Vector2(0, -6), 18.0]], true)
	for q in m["boxes"]:
		var u := _u(g, q[0], q[1])
		g._prop("crate", u.x, u.y, [[Vector2(0, -8), 22.0]], true)
	for q in m["barrels"]:
		var u := _u(g, q[0], q[1])
		Places._hide(g, u.x, u.y)
		g.props[-1]["roomy"] = true
	for q in m.get("hauz", []):
		var u := _u(g, q[0], q[1])
		g.houses._own(g, "hauz", u.x, u.y, [[Vector2(-44, -34), 30.0], [Vector2(0, -34), 34.0], [Vector2(44, -34), 30.0]])
	for k in m["tables"].size():
		_table(g, k, _u(g, m["tables"][k][0], m["tables"][k][1]))
	for w in m["men"]:
		_man(g, w[0], w[1], w[2])
	if key == "feast":
		_set_feast(g)
	else:
		_set_garden(g)
	_reset(g)


static func _man(g, kind: String, style: String, way: Array) -> Dictionary:
	var w := {"kind": kind, "style": style, "way": way.map(func(q): return at(g, q[0], q[1])), "k": 1, "face": PI / 2.0, "notice": 0.0, "wait": 0.0, "hush": 0.0, "turn": PI / 2.0, "moving": false, "pos": Vector2.ZERO, "phase": randf() * 9.0}
	w["pos"] = w["way"][0]
	var u: Vector2 = w["pos"] / TS
	var p: Dictionary = g._prop("sneak_man", u.x, u.y, [])
	w["p"] = p
	p["draw"] = func(c, _q): _draw_man(g, c, w)
	S["men"].append(w)
	return w


# стол с гостями: под ним можно лежать
static func _table(g, k: int, u: Vector2) -> void:
	g.houses._nook(g, "topchan", u.x, u.y, [[Vector2(-34, -16), 24.0], [Vector2(0, -16), 24.0], [Vector2(34, -16), 24.0]], "Залезть под стол")
	var t: Dictionary = g._prop("tray", u.x, u.y + 0.01, [])
	t["draw"] = func(c, q): Art.spr(c, "tray", q["pos"] + Vector2(0, -39 if Pix.Props.has("h_tray") else -32))
	var faces := ["elder", "merchant", "citizen", "elder", "smith", "merchant", "citizen2", "elder", "citizen", "merchant"]
	for s in 2:
		var w := _man(g, "guest", faces[(k * 2 + s) % faces.size()], [[0, 0]])
		w["pos"] = (u + Vector2(-0.9 if s == 0 else 0.9, 0.03)) * TS
		w["way"] = [w["pos"]]
		w["seat"] = 0.25 if s == 0 else PI - 0.25
		w["p"]["pos"] = w["pos"]


static func _set_feast(g) -> void:
	# бек на почётном месте, за спиной у него пусто
	var w := _man(g, "host", "merchant", [[23.0, 8.8]])
	w["seat"] = PI / 2.0
	S["host"] = w
	var u := _u(g, 23.0, 10.2)
	var t: Dictionary = g._prop("table", u.x, u.y, [[Vector2(-14, -8), 18.0], [Vector2(14, -8), 18.0]])
	t["draw"] = func(c, q):
		Pix.spr(c, "table", q["pos"], 3)
		Pix.spr(c, "plov", q["pos"] + Vector2(0, -36), 2)
	_door(g, 11.0, 10.98, "Отпереть ключом бека")
	u = _u(g, 4.6, 6.0)
	var box: Dictionary = Places._use(g, "sneak_chest", u.x, u.y, g._circ(20), "Открыть сундук бека", func(gm, _p): _win(gm))
	box["draw"] = func(c, q):
		Pix.shadow(c, q["pos"] + Vector2(0, -3), 20.0, 0.4)
		Pix.spr(c, "chest", q["pos"], 3)
		g.houses._glint(g, c, q["pos"] + Vector2(0, -34))
	for q in [[1.4, 8.6], [8.6, 6.0]]:
		u = _u(g, q[0], q[1])
		g._prop("urn", u.x, u.y, g._circ(12))


static func _set_garden(g) -> void:
	var u := _u(g, 2.6, 26.0)
	var p: Dictionary = g._prop("sneak_man", u.x, u.y, [])
	S["maid"] = {"pos": p["pos"], "way": [[2.6, 26.0], [5.6, 24.4], [9.2, 26.6]].map(func(q): return at(g, q[0], q[1])), "k": 0, "face": PI / 2.0, "moving": false, "p": p, "said": 0}
	p["draw"] = func(c, _q):
		var n: Dictionary = S["maid"]
		g.streets.person(c, "trader_w", n["pos"], Vector2.from_angle(n["face"]), g.time, not n["moving"])
	_door(g, 10.4, 27.0, "Калитка сада: её откроет Нигора", true)
	u = _u(g, 27.0, -11.3)
	var d := Places._use(g, "sneak_throne", u.x, u.y, [], "Двери тронного зала", func(gm, _p): _win(gm))
	d["draw"] = func(c, q): Art.spr(c, "door_rich", q["pos"] + Vector2(0, 4))
	d["glow"] = func(): return [d["pos"] + Vector2(0, -40), 130.0, 0.7, Color(1.0, 0.7, 0.4)]


# запертая дверь в проходе; upright — проход слева направо, створка видна ребром
static func _door(g, x: float, y: float, label: String, upright := false) -> void:
	var u := _u(g, x, y)
	var cols := [[Vector2(0, -12), 26.0], [Vector2(0, -60), 26.0], [Vector2(0, -100), 26.0]]
	var p: Dictionary = Places._use(g, "sneak_door", u.x, u.y, cols, label, func(gm, _p): _unlock(gm), true)
	p["tall"] = 144.0 if upright else 96.0
	p["shut"] = cols
	p["shut_label"] = label
	p["draw"] = func(c, q):
		if q["cols"].is_empty():
			return
		var o: Vector2 = q["pos"]
		# створка из досок с железными полосами и кольцом
		var r := Rect2(o.x - 16, o.y - q["tall"] - 30.0, 32, q["tall"] + 30.0)
		c.draw_rect(r.grow(3), Color("20192c"))
		for k in 4:
			c.draw_rect(Rect2(r.position + Vector2(k * 8, 0), Vector2(7, r.size.y)), Color("8a5632") if k % 2 == 0 else Color("7a4a2a"))
		c.draw_rect(Rect2(r.position, Vector2(32, 4)), Color("b07a48"))
		for v: float in [14.0, r.size.y * 0.5 - 4.0, r.size.y - 22.0]:
			c.draw_rect(Rect2(r.position + Vector2(-2, v), Vector2(36, 8)), Color("3a3442"))
			for x0: int in [2, 14, 26]:
				c.draw_rect(Rect2(r.position + Vector2(x0, v + 2), Vector2(4, 4)), Color("c9b27a"))
		c.draw_arc(r.position + Vector2(24, r.size.y * 0.5 + 18.0), 6.0, 0.0, TAU, 14, Color("20192c"), 5.0)
		c.draw_arc(r.position + Vector2(24, r.size.y * 0.5 + 18.0), 6.0, 0.0, TAU, 14, Color("e8c872"), 2.5)
	S["door"] = p


static func _unlock(g) -> void:
	if S["key"] == "garden":
		g._say("Нигора откроет. Иди за ней.", 3.0)
	elif S["has"]:
		_open(g)
		g._say("Ключ подошёл. Сундук за дверью.", 4.0)
	else:
		g._sfx("latch", null, 0.0)
		g._say("Заперто. Ключ у бека на поясе: подойди со спины, пока он дремлет.", 5.0)


static func _open(g) -> void:
	S["door"]["cols"] = []
	S["door"]["los"] = false
	S["door"]["kind"] = "deco"
	g._sfx("door", null, 0.0)


# всё как в начале: светильники горят, ключ на поясе, люди на своих местах
static func _reset(g) -> void:
	S["out"] = 0.0
	S["has"] = false
	S["steal"] = -1.0
	S["nap"] = 0.0
	for p in S["lamps"]:
		p["dark"] = 0.0
		p["kind"] = "use"
		p.erase("draw")
		_light(g, p, 1.0)
	g._bake_light()
	var gate: Dictionary = S["door"]
	var led: bool = S["key"] == "garden" and S["tries"] > 0      # калитка уже открыта: Нигору ждать второй раз не надо
	gate["cols"] = [] if led else gate["shut"]
	gate["los"] = not led
	gate["kind"] = "deco" if led else "use"
	for w in S["men"]:
		w["pos"] = w["way"][0]
		w["k"] = 1 % w["way"].size()
		w["notice"] = 0.0
		w["wait"] = 0.0
		w["face"] = w.get("seat", PI / 2.0)
		w["p"]["pos"] = w["pos"]
	var st: Vector2 = Vector2(8.4, 26.6) if led else S["m"]["start"]
	g._leave_everything()
	g.hero.hide = null
	g.houses._place(g, at(g, st.x, st.y), 0.0)


static func _light(g, p: Dictionary, k: float) -> void:
	var l: Vector4 = g.lamps[p["lamp"]]
	l.w = k
	g.lamps[p["lamp"]] = l


static func _snuff(g, p: Dictionary) -> void:
	p["dark"] = 0.001
	p["kind"] = "deco"
	p["draw"] = func(c, q):
		Pix.shadow(c, q["pos"] + Vector2(0, -3), 14.0, 0.4)
		Pix.spr(c, "lampstand", q["pos"], 3, 0, false, Color(0.42, 0.42, 0.55))
	_light(g, p, 0.0)
	g.Relight.lamp(g, p["lamp"])
	g._sfx("quench", null, 0.0)


static func leave(g) -> void:
	S = {}


# ---------- кто что видит ----------

static func dim(g) -> float:
	var h = g.hero
	var k := lerpf(0.36, 1.0, clampf(g._light_at(h.pos) * 1.5, 0.0, 1.0))
	if h.sneaking:
		k *= 0.82 if h.moving else 0.68
	if g.Torch.lit(h):
		k *= 1.35
	return k


static func awake(w: Dictionary) -> bool:
	return w["kind"] != "host" or S["nap"] >= NAP[0] + NAP[1]


static func sees(g, w: Dictionary) -> float:
	var h = g.hero
	if h.hide != null and h.hide["phase"] == "inside" or not awake(w):
		return 0.0
	var how: Array = SEE[w["kind"]]
	var to: Vector2 = h.pos - w["pos"]
	var d := to.length()
	var reach: float = how[0] * TS * S["dim"]
	var off := absf(angle_difference(w["face"], to.angle()))
	var close: bool = d < 58.0 and (off < 1.9 or not h.sneaking) and w["kind"] != "guest" and w["kind"] != "host"
	if not close and (d > reach or off > how[1]):
		return 0.0
	if not g._los(w["pos"], h.pos):
		return 0.0
	return clampf(1.15 - d / maxf(reach, 1.0) * 0.7, 0.3, 1.0)


# шум: ближние оборачиваются и слушают
static func hear(g, from: Vector2, tiles: float) -> void:
	if not on(g) or S["out"] > 0.0:
		return
	for w in S["men"]:
		if w["kind"] in ["guest", "host"]:
			continue
		var d: float = w["pos"].distance_to(from) * (1.0 if g.lvl.los(w["pos"], from) else 1.6)
		if d < 2.0 or d > tiles * TS * 0.9 or w["hush"] > 0.0:
			continue
		w["turn"] = (from - w["pos"]).angle()
		w["wait"] = 1.7
		w["hush"] = 3.0
		w["notice"] = maxf(w["notice"], 0.2)
		g._float("Кто там?", w["pos"] + Vector2(-34, -104), Color("ffd08a"))


# ---------- каждый кадр ----------

static func update(g, dt: float) -> void:
	if not on(g):
		return
	var h = g.hero
	S["t"] += dt
	h.atk_cd = maxf(h.atk_cd, 0.3)      # драки здесь нет
	h.charge = 0.0
	if S["out"] > 0.0:
		S["out"] -= dt
		h.pos = S["sure"]
		h.kb = Vector2.ZERO
		if S["out"] <= 0.0:
			_reset(g)
			g._say("Тебя выставили за ворота. Заходи снова." if S["key"] == "feast" else "Еле ушёл от стражи. Снова от калитки.", 4.0)
		return
	S["dim"] = dim(g)
	if S["key"] == "feast":
		S["nap"] = fmod(S["nap"] + dt, NAP[0] + NAP[1] + NAP[2])
	for w in S["men"]:
		_walk(g, w, dt)
		var see := sees(g, w)
		if see > 0.0:
			var fast: float = SEE[w["kind"]][2] * (2.0 if S["steal"] >= 0.0 else 1.0)
			if w["notice"] < 0.3 and w["notice"] + see * fast * dt >= 0.3 and w["hush"] <= 0.0:
				w["hush"] = 2.5
				g._sfx("hmm", w["pos"], -6.0)
			w["notice"] += see * fast * dt
			w["wait"] = maxf(w["wait"], 0.6)
			w["turn"] = (h.pos - w["pos"]).angle()
			if w["notice"] >= 1.0:
				_caught(g, w)
				return
		else:
			w["notice"] = maxf(0.0, w["notice"] - dt * 0.45)
	_lamps(g, dt)
	if S["key"] == "feast":
		_belt(g, dt)
	else:
		_lead(g, dt)


static func _walk(g, w: Dictionary, dt: float) -> void:
	w["moving"] = false
	w["hush"] = maxf(0.0, w["hush"] - dt)
	if w["kind"] == "guest":
		if w["notice"] > 0.0:
			w["face"] = lerp_angle(w["face"], w["turn"], minf(1.0, dt * 3.0))
		else:
			w["face"] = lerp_angle(w["face"], w["seat"] + 0.5 * sin(g.time * 0.5 + w["phase"]), minf(1.0, dt * 3.0))
		return
	if w["kind"] == "host":
		# проснулся: смотрит вперёд, потом через плечо
		var t: float = S["nap"] - NAP[0] - NAP[1]
		w["face"] = PI / 2.0 + (sin(t / NAP[2] * TAU) * 2.5 if t > 0.0 else 0.0)
		return
	if w["wait"] > 0.0:
		w["wait"] -= dt
		w["face"] = lerp_angle(w["face"], w["turn"], minf(1.0, dt * 6.0))
		return
	var to: Vector2 = w["way"][w["k"]] - w["pos"]
	if to.length() < 4.0:
		w["k"] = (int(w["k"]) + 1) % w["way"].size()
		w["wait"] = 0.9 if w["kind"] == "guard" else 0.5
		w["turn"] = w["face"]
		return
	w["face"] = lerp_angle(w["face"], to.angle(), minf(1.0, dt * 7.0))
	if absf(angle_difference(w["face"], to.angle())) < 0.7:
		w["moving"] = true
		w["pos"] += to.normalized() * minf(to.length(), WALK[w["kind"]] * dt)
		w["p"]["pos"] = w["pos"]


# темно слишком долго: проходящий зажигает снова
static func _lamps(g, dt: float) -> void:
	for p in S["lamps"]:
		if p["dark"] <= 0.0:
			continue
		p["dark"] += dt
		if p["dark"] < DARK:
			continue
		for w in S["men"]:
			if WALK.has(w["kind"]) and w["pos"].distance_to(p["pos"]) < 130.0 and w["wait"] <= 0.0:
				p["dark"] = 0.0
				p["kind"] = "use"
				p.erase("draw")
				w["turn"] = (p["pos"] - w["pos"]).angle()
				w["wait"] = 1.4
				g._float("Опять погасло", w["pos"] + Vector2(-50, -104), Color("d8c8a8"))
				_light(g, p, 1.0)
				g.Relight.lamp(g, p["lamp"])
				break


# ключ на поясе: со спины, пока дремлет, и не дышать
static func _belt(g, dt: float) -> void:
	if S["steal"] < 0.0:
		return
	var h = g.hero
	if not _behind(g):
		S["steal"] = -1.0
		return
	S["steal"] += dt
	h.face = (S["host"]["pos"] - h.pos).angle()
	if S["steal"] >= HOLD:
		S["steal"] = -1.0
		S["has"] = true
		g._sfx("good", null, 0.0)
		g._float("Ключ!", h.pos + Vector2(-20, -110), Color("ffe08a"))
		g._say("Ключ у тебя. Дверь слева, за стражником.", 5.0)


static func _behind(g) -> bool:
	var to: Vector2 = g.hero.pos - S["host"]["pos"]
	return to.length() < 66.0 and to.y < -6.0


static func near(g) -> Dictionary:
	if not on(g) or S["key"] != "feast" or S["has"] or S["steal"] >= 0.0 or S["out"] > 0.0 or not _behind(g):
		return {}
	return {"type": "use", "label": "Снять ключ с пояса", "obj": {"use": func(_g, _q): S["steal"] = 0.0, "pos": S["host"]["pos"]}}


# Нигора идёт впереди и ждёт, если отстал
static func _lead(g, dt: float) -> void:
	var n: Dictionary = S["maid"]
	n["moving"] = false
	var h = g.hero
	if S["tries"] > 0 or n["k"] >= n["way"].size():
		n["face"] = lerp_angle(n["face"], (h.pos - n["pos"]).angle(), minf(1.0, dt * 4.0))
		return
	var to: Vector2 = n["way"][n["k"]] - n["pos"]
	if to.length() < 4.0:
		if n["pos"].distance_to(h.pos) > 130.0:
			n["face"] = (h.pos - n["pos"]).angle()
			return
		n["k"] += 1
		if n["k"] == 1:
			g._say("Нигора: «За мной, и тише».", 3.0)
		elif n["k"] >= n["way"].size():
			_open(g)
			g._say("Нигора: «Дальше ты один. Обойди сад, через галерею выйдешь к дверям зала. Береги себя».", 7.0)
		return
	n["face"] = to.angle()
	n["moving"] = true
	n["pos"] += to.normalized() * minf(to.length(), 96.0 * dt)
	n["p"]["pos"] = n["pos"]


static func _caught(g, w: Dictionary) -> void:
	S["out"] = 1.5
	S["tries"] += 1
	S["sure"] = g.hero.pos
	w["notice"] = 1.0
	w["face"] = (g.hero.pos - w["pos"]).angle()
	g._float({"guard": "Стой! Чужой!", "host": "Мой ключ! Стража!"}.get(w["kind"], "Кто это? Стража!"), w["pos"] + Vector2(-60, -112), Color("ff6a5a"))
	g._sfx("shout", w["pos"], 2.0)
	g.stat["caught"] += 1


static func _win(g) -> void:
	if S["won"]:
		return
	S["won"] = true
	var key: String = S["key"]
	var first := not got.has(key)
	got[key] = g.day_n
	if key == "garden":
		g.houses.leave(g, Vector2.INF, true)
		Bosses.go(g, "palace", g.hero.pos)
		return
	var pay := 240 if first else 110
	g.hero.coins += pay
	g._sfx("good", null, 0.0)
	g.houses.leave(g, Vector2.INF, true)
	g._fx_coins(g.hero.pos)
	g._float("+%d" % pay, g.hero.pos + Vector2(-16, -110), Color("f4d03f"))
	g._say("Сундук бека пуст, а гости всё ещё едят. Ушёл через окно: +%d монет." % pay, 6.0)
	g._save()


# ---------- вид ----------

# взгляд каждого лежит на полу. Он короче, когда вор в тени
static func draw_low(g, c: CanvasItem) -> void:
	if not on(g):
		return
	for w in S["men"]:
		if not awake(w) or w["kind"] == "guest" and w["notice"] <= 0.0 and w["pos"].distance_to(g.hero.pos) > 260.0 or not g._in_view(w["pos"], 340):
			continue
		var how: Array = SEE[w["kind"]]
		var reach: float = how[0] * TS * S["dim"]
		var pts := PackedVector2Array([w["pos"]])
		for k in 13:
			var v := Vector2.from_angle(w["face"] + lerpf(-how[1], how[1], k / 12.0))
			var r := 16.0
			while r < reach:
				var t: Vector2i = g.lvl.tile_of(w["pos"] + v * (r + 14.0))
				if not g.lvl.is_floor(t.x, t.y):
					break
				r += 14.0
			pts.append(w["pos"] + v * minf(r, reach))
		var tone := Color("ffd45a").lerp(Color("ff4a3a"), clampf(w["notice"] * 1.3, 0.0, 1.0))
		c.draw_colored_polygon(pts, Color(tone, 0.17 + 0.12 * w["notice"]))
		pts.append(w["pos"])
		c.draw_polyline(pts, Color(tone, 0.42), 2.0)


static func _draw_man(g, c: CanvasItem, w: Dictionary) -> void:
	var o: Vector2 = w["pos"]
	if w["kind"] == "guest":
		g.Meals.guest(g, c, {"style": w["style"], "face": w["seat"]}, g.Meals.TABLE[int(o.x) % g.Meals.TABLE.size()], o + Vector2(0, -16), o.y - 36.0, int(g.time * 9.0 + o.x))
		return
	if w["kind"] == "host":
		var up := awake(w)
		Pix.shadow(c, o + Vector2(0, -3), 22.0, 0.45)
		var nod := 0.0 if up else absf(sin(g.time * 1.3)) * 3.0
		g._spr_rig_clip(w["style"], w["face"] if up else PI / 2.0, "breathe", int(g.time * 5.0) % 16, o + Vector2(0, 10 + nod), o.y - 4.0)
		Pix.spr(c, "cushion", o + Vector2(0, 10), 3)
		if not S["has"]:
			c.draw_circle(o + Vector2(17, -12), 4.0, Color("20192c"))
			c.draw_circle(o + Vector2(17, -12), 2.6, Color("ffd45a"))
			c.draw_line(o + Vector2(17, -9), o + Vector2(17, 0), Color("ffd45a"), 2.5)
		return
	g.streets.person(c, w["style"], o, Vector2.from_angle(w["face"]), g.time + w["phase"], not w["moving"])
	if w["kind"] == "servant" and w["style"] != "cook" and sin(w["face"]) > -0.5:
		Pix.spr(c, "plov", o + Vector2(signf(cos(w["face"])) * 10.0 if absf(cos(w["face"])) > 0.4 else 0.0, -26), 2)


static func draw_high(g, c: CanvasItem) -> void:
	if not on(g):
		return
	var f := ThemeDB.fallback_font
	for w in S["men"]:
		var top: Vector2 = w["pos"] + Vector2(0, -96 if not w.has("seat") else -84)
		if w["kind"] == "host":
			var t: float = S["nap"]
			if t < NAP[0]:
				var ph := fmod(g.time * 0.5, 1.0)
				c.draw_string(f, top + Vector2(10 + ph * 12.0, 6 - ph * 22.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 16 + int(ph * 8.0), Color(0.8, 0.95, 1.0, 1.0 - ph))
			elif t < NAP[0] + NAP[1]:
				g._ink(c, f, top + Vector2(-30, 0), "Хм?", HORIZONTAL_ALIGNMENT_CENTER, 60.0, 17, Color("ffd08a"))
		if w["notice"] > 0.04:
			var k: float = clampf(w["notice"], 0.0, 1.0)
			c.draw_circle(top, 11.0, Color(0.07, 0.05, 0.05, 0.85))
			c.draw_arc(top, 8.5, -PI / 2.0, -PI / 2.0 + TAU * k, 20, Color("ffd45a").lerp(Color("ff4a3a"), k), 4.0)
			g._ink(c, f, top + Vector2(-10, 5), "!" if k > 0.6 else "?", HORIZONTAL_ALIGNMENT_CENTER, 20.0, 13, Color("fff3d8"))
	if S["steal"] >= 0.0:
		var o: Vector2 = g.hero.pos + Vector2(-30, -104)
		c.draw_rect(Rect2(o, Vector2(60, 9)), Color(0.07, 0.05, 0.05, 0.85))
		c.draw_rect(Rect2(o + Vector2(2, 2), Vector2(56.0 * S["steal"] / HOLD, 5)), Color("ffd45a"))


# строка под часами
static func task(g) -> String:
	if S["key"] == "garden":
		return "Иди за Нигорой" if S["tries"] == 0 and S["maid"]["k"] < S["maid"]["way"].size() else "Незаметно дойди до дверей тронного зала"
	return "Открой дверь слева и сундук бека" if S["has"] else "Сними ключ с пояса бека, пока он дремлет"
