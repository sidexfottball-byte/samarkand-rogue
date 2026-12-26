extends RefCounted
# Большой Базар: к старой площади добавлены ряды, в каждом своя хитрость.
# Ткани: за развешенным шёлком вора не видно. Оружейники: стойка щитов падает на стражу.
# Ювелиры: пока смотрит в лупу — бери. Еда: мешок красного перца. Скот: открой загон — овцы снесут всех.
# Арба отвозит добычу домой, не дожидаясь конца вылазки.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const Tricks := preload("res://tricks.gd")
const Village := preload("res://village.gd")
# Ряды лежат вокруг старой карты; скотный ряд ниже 44-й строки, поэтому они есть только в большом городе.
const ROOMS := [[4, 19, 16, 8, 6, "bz_silk"], [19, 3, 12, 4, 6, "bz_food"], [38, 2, 14, 5, 6, "bz_gem"], [18, 42, 12, 9, 0, "bz_stock"]]
const HALLS := [[20, 22, 2, 3], [9, 27, 3, 3], [31, 4, 2, 2], [22, 7, 3, 3], [36, 3, 2, 2], [43, 7, 3, 3], [30, 43, 2, 2], [22, 39, 3, 3]]
const SILKS := [Vector2(6.2, 22.6), Vector2(7.45, 22.6), Vector2(8.7, 22.6), Vector2(13.4, 22.6), Vector2(14.65, 22.6), Vector2(15.9, 22.6),
	Vector2(7.6, 25.0), Vector2(8.85, 25.0), Vector2(12.4, 25.0), Vector2(13.65, 25.0), Vector2(14.9, 25.0)]
const SELLERS := [
	["bz_silk", 5.6, 20.6, {"name": "Ковровщица Ойдин", "style": "trader_w", "goods": ["gilam", "suzani", "atlas"]}],
	["bz_silk", 12.0, 20.6, {"name": "Шёлковник Мирзо", "style": "merchant", "goods": ["atlas", "suzani", "karakul"]}],
	["bz_silk", 8.8, 25.9, {"name": "Старьёвщица Ойша", "style": "trader_w", "goods": ["d_farmer", "d_water", "d_dervish", "d_trader"]}],
	["bz_food", 21.4, 5.0, {"name": "Пекарь Тургун", "style": "cook", "goods": ["non", "samsa", "manty", "lagman"]}],
	["bz_food", 26.0, 5.0, {"name": "Пряничная Саодат", "style": "trader_w", "goods": ["spice", "chai", "grapes"]}],
	["alley", 26.4, 12.4, {"name": "Щитник Тахир", "style": "smith", "goods": ["shield", "armor", "mace"]}],
	["alley", 41.4, 12.4, {"name": "Сабельник Искандар", "style": "merchant", "goods": ["sabre", "spear", "axe"]}],
]
# третья вещь у двух оружейников каждый день новая (feats.gd)
const FRESH := ["chakra", "throwing", "zulfikar", "blowpipe", "war_fan", "fire_pot", "whip", "kard", "staff", "twin", "kisten", "claws", "flail", "chekan"]
const GEMS := [["Рубин", 52], ["Нитка жемчуга", 44], ["Бирюзовый перстень", 38]]
# загон, выход, круг по площади вокруг фонтана, обратно в загон
const RUN := [Vector2(24.0, 47.4), Vector2(23.6, 44.0), Vector2(23.6, 38.8), Vector2(24.8, 34.0), Vector2(24.8, 29.4), Vector2(29.0, 28.8), Vector2(39.0, 28.8), Vector2(43.4, 30.0),
	Vector2(43.4, 34.0), Vector2(38.0, 34.6), Vector2(29.0, 34.6), Vector2(24.8, 34.4), Vector2(23.6, 38.8), Vector2(23.6, 44.0)]
const PACE := 215.0
const FEE := 0.1


static func grow(d: Dictionary) -> Dictionary:
	var out := d.duplicate(true)
	out["rooms"].append_array(ROOMS.duplicate(true))
	out["halls"].append_array(HALLS.duplicate(true))
	out["grass"] = out.get("grass", []) + ["bz_stock"]
	return out


static func add(g) -> void:
	var day: bool = g._is_day()
	for q in SELLERS:
		if day:
			var who: Dictionary = q[3]
			if q[0] == "alley":
				who = who.duplicate(true)
				who["goods"][2] = FRESH[(g.day_n * 2 + (1 if q[1] > 30.0 else 0)) % FRESH.size()]
			g._trade_stall(q[1], q[2], who)
	# ткани
	for k in SILKS.size():
		var v: Vector2 = SILKS[k]
		var p: Dictionary = g._prop("silk", v.x, v.y, [], false, "deco", {"hue": k % 4})
		p["draw"] = func(c, q): _draw_silk(g, c, q)
	Places._loot(g, "suzani", 18.6, 20.4, "Свадебное сюзане", 36, 1.0)
	Places._chest(g, 18.8, 25.6, "Сундук шёлковника", 48, 3)
	Places._lamps(g, [Vector2(4.8, 25.8), Vector2(17.2, 25.8)])
	g._enemy("guard", 6.0, 23.4, [Vector2(6.0, 23.4), Vector2(18.4, 23.4)])
	# оружейники
	Places._use(g, "anvil", 29.4, 11.4, g._circ(20), "Наточить клинок", Places._grind)
	Tricks.iron(g, 27.8, 11.2)
	Tricks.iron(g, 45.8, 11.2)
	for v: Vector2 in [Vector2(32.4, 11.0), Vector2(39.0, 11.0)]:
		var p := Places._use(g, "shield_rack", v.x, v.y, [[Vector2(-18, -6), 16.0], [Vector2(18, -6), 16.0]], "Толкнуть стойку", topple)
		p["draw"] = func(c, q): _draw_rack(g, c, q)
	# ювелиры: днём сидят над камнями, ночью камни под замком
	Places._lamps(g, [Vector2(38.8, 3.0), Vector2(51.2, 3.0)])
	for k in 3:
		_jeweller(g, 41.0 + 4.0 * k, 4.2, k, day)
	g._enemy("shield", 49.6, 6.2, [Vector2(49.6, 6.2), Vector2(39.6, 6.2)])
	# еда
	g._prop("tandir", 23.8, 4.2, g._circ(22))
	g._prop("kazan", 28.6, 4.2, g._circ(20))
	Places._snack(g, 29.8, 6.4, "Ломоть дыни", "Дыня", 14)
	for v: Vector2 in [Vector2(24.8, 6.3), Vector2(30.2, 3.9)]:
		var p := Places._use(g, "pepper", v.x, v.y, g._circ(12), "Пнуть мешок перца", pepper)
		p["cloud"] = 0.0
		p["draw"] = func(c, q): _draw_pepper(g, c, q)
	g._enemy("guard", 20.4, 6.2, [Vector2(20.4, 6.2), Vector2(28.4, 6.2)])
	_stock(g)


static func _jeweller(g, x: float, y: float, k: int, day: bool) -> void:
	var p: Dictionary
	if not day:
		p = Places._chest(g, x, y, "Витрина: " + String(GEMS[k][0]).to_lower(), GEMS[k][1], 3)
	else:
		p = g._prop("chest", x, y, g._circ(20), false, "loot", {"label": GEMS[k][0], "value": GEMS[k][1], "time": 0.7})
		var e = g._civ("citizen", ["elder", "merchant", "elder"][k], (Vector2(x, y - 0.62) + g.build_off) * TS)
		e.face = PI / 2.0
		e.robbed = true
		e.offer = {"done": true}
		e.job = {"run": loupe, "case": p, "eye": true, "t": k * 1.1, "cry": 0.0, "home": e.pos}
		p["seller"] = e
	p["k"] = k
	p["draw"] = func(c, q): _draw_case(g, c, q)


# смотрит в лупу и ничего вокруг не видит, потом поднимает голову. Следит только за своей витриной
static func loupe(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	e.state = "cell"
	e.face = PI / 2.0
	e.pos = j["home"]
	j["cry"] = maxf(0.0, j["cry"] - dt)
	j["t"] += dt
	if j["eye"] and j["t"] > 3.0 or not j["eye"] and j["t"] > 2.1:
		j["eye"] = not j["eye"]
		j["t"] = 0.0
		if not j["eye"] and j["case"]["taken"] and not j.get("knows", false):
			j["knows"] = true
			if not h.dead and h.pos.distance_to(e.pos) < 260.0 and not g._hero_hidden():
				_shout(g, e, "Мой камень! Вор!")
			else:
				g._float("Где мой камень?!", e.pos + Vector2(-60, -110), Color("ffd08a"))
	if not j["eye"] and j["cry"] <= 0.0 and h.pos.distance_to(e.pos) < 125.0 and g.Witness.deed(g) and not g._hero_hidden() and not h.dead:
		_shout(g, e, "Руки прочь! Стража!")


static func _shout(g, e, text: String) -> void:
	e.job["cry"] = 8.0
	e.jump = 0.45
	g._leave_everything()
	g._sfx("shout", e.pos, -2.0)
	g._float(text, e.pos + Vector2(-70, -110), Color("ff6a5a"))
	g._alarm(g.hero.pos, 12.0, e)


# стража рядом оглушена; торговцев не трогаем
static func _daze(g, at: Vector2, r: float, t: float) -> int:
	var n := 0
	for e in g.enemies:
		if e.dead or g._is_civ(e) or e.job.has("brain") or e.pos.distance_to(at) > r:
			continue
		e.stun = maxf(e.stun, t)
		e.windup = 0.0
		e.state = "search" if e.state != "patrol" else e.state
		n += 1
	return n


static func topple(g, p: Dictionary) -> void:
	p["kind"] = "deco"
	p["down"] = true
	p["cols"] = []
	g.shake = 0.35
	g._sfx("stall", p["pos"], -3.0)
	g._noise(p["pos"], 9.0, true)
	g.juice.dust(p["pos"] + Vector2(0, 30), 12, Vector2.ZERO, 1.4)
	_daze(g, p["pos"] + Vector2(0, 40), 120.0, 3.5)
	g._float("ГРОХОТ!", p["pos"] + Vector2(-40, -110), Color("ffe08a"))


static func pepper(g, p: Dictionary) -> void:
	p["kind"] = "deco"
	p["cloud"] = 5.0
	g._sfx("hit_smoke", p["pos"], 4.0)
	g._fx_burst(p["pos"] + Vector2(0, -20), 30, Color("e0482a"), 220.0, 0.9)


static func _stock(g) -> void:
	Places._trees(g, [Vector2(28.6, 43.4)])
	Places._hide(g, 28.8, 50.0)
	g._prop("hay", 19.4, 50.2, g._circ(20))
	g._prop("hay", 20.8, 50.4, g._circ(20))
	var pts := []
	for v: Vector2 in RUN:
		pts.append((v + g.build_off) * TS)
	var long := 0.0
	for k in pts.size():
		long += pts[k].distance_to(pts[(k + 1) % pts.size()])
	var head := {"pts": pts, "long": long, "at": 0.0, "go": false}
	for k in 9:
		var p: Dictionary = g._prop("sheep", 22.2 + (k % 3) * 1.3, 46.6 + (k / 3) * 0.9, [], false, "deco", {"head": head, "n": k, "walk": false, "flip": k % 2 == 0})
		p["pen"] = p["pos"]
		p["draw"] = func(c, q): Village._draw_sheep(g, c, q)
	for k in 6:
		g._prop("fence", 20.8 + k * 0.93, 49.5, [], false, "deco")
	var gate := Places._use(g, "fence_gate", 23.6, 45.7, [], "Открыть загон", stampede)
	gate["head"] = head
	gate["draw"] = func(c, q): Pix.spr(c, "fence_gate", q["pos"], 3, 1 if q["head"]["go"] else 0)
	for x: float in [20.8, 21.73, 22.66, 24.53, 25.46]:
		g._prop("fence", x, 45.7, [], false, "deco")
	var a := Places._use(g, "arba", 27.4, 47.6, [[Vector2(-20, -8), 22.0], [Vector2(20, -8), 22.0]], "Отправить добычу домой", send)
	a["draw"] = func(c, q): _draw_arba(g, c, q)
	g._enemy("guard", 20.0, 43.2, [Vector2(20.0, 43.2), Vector2(27.6, 44.6)])


static func stampede(g, p: Dictionary) -> void:
	var head: Dictionary = p["head"]
	if head["go"]:
		return
	head["go"] = true
	head["at"] = 0.0
	p["kind"] = "deco"
	g._sfx("sheep", p["pos"], 2.0)
	g._float("Бе-е-е!", p["pos"] + Vector2(-30, -80), Color("efe6d0"))


# арба: монеты и краденые ценности сразу уходят домой, арбакеш берёт десятую часть
static func worth(g) -> int:
	return g.hero.coins + g._bag_value()


static func send(g, p: Dictionary) -> void:
	var n := worth(g)
	if n < 10:
		g._float("Везти нечего", p["pos"] + Vector2(-50, -100), Color("c9b9a0"))
		return
	# вещи едут как есть: в лавку или домой, ждать её. За дорогу берут монетами
	var home := maxi(0, g.hero.coins - int(ceilf(n * FEE)))
	g.hero.coins = 0
	g.Yard.Market.home(g)
	g.scribe_news = ""
	if g.net.den.on(g):
		g.own_purse += home
	else:
		g.bank += home
	g._save()
	g._sfx("coin", null, 0.0)
	g._fx_coins(p["pos"])
	g._float("Дома: +%d" % home, p["pos"] + Vector2(-40, -110), Color("f4d03f"))


# за шёлком: стоит вплотную позади полотна
static func covered(g) -> bool:
	for p in g.props:
		if p["name"] == "silk":
			var d: Vector2 = g.hero.pos - p["pos"]
			if absf(d.x) < 34.0 and d.y < 2.0 and d.y > -44.0:
				return true
	return false


static func update(g, dt: float) -> void:
	var h = g.hero
	for p in g.props:
		if p["name"] == "pepper" and p["cloud"] > 0.0:
			p["cloud"] -= dt
			for e in g.enemies:
				if not e.dead and not g._is_civ(e) and not e.job.has("brain") and e.stun <= 0.0 and e.pos.distance_to(p["pos"]) < 125.0:
					e.stun = 2.6
					g._float("Апчхи!", e.pos + Vector2(-30, -110), Color("ff9a7a"))
			if h.pos.distance_to(p["pos"]) < 90.0 and h.numb_t <= 0.0 and p["cloud"] < 4.2 and h.roll_t <= 0.0:
				h.numb_t = 0.6
				g._float("Апчхи!", h.pos + Vector2(-30, -100), Color("ff9a7a"))
				g._noise(h.pos, 3.0, true)
	var sheep := Village.flock(g)
	if sheep.is_empty() or not sheep[0]["head"]["go"]:
		return
	var head: Dictionary = sheep[0]["head"]
	head["at"] += PACE * dt
	var last := true
	for p in sheep:
		var way: float = head["at"] - p["n"] * Village.GAP
		var was: Vector2 = p["pos"]
		if way > head["long"] - 60.0:
			p["pos"] = was.move_toward(p["pen"], PACE * dt)
		else:
			last = false
			p["pos"] = was.move_toward(Village.spot(head, p["n"]) if way > 0.0 else p["pen"], PACE * 1.6 * dt)
		p["walk"] = was.distance_to(p["pos"]) > 0.1
		if absf(p["pos"].x - was.x) > 0.5:
			p["flip"] = p["pos"].x < was.x
		if not p["walk"]:
			continue
		for e in g.enemies:
			if not e.dead and e.stun <= 0.0 and not g._is_civ(e) and not e.job.has("brain") and e.pos.distance_to(p["pos"]) < 40.0:
				e.stun = 3.0
				e.windup = 0.0
				e.kb = (e.pos - was).normalized() * 260.0
				g._sfx("body", e.pos, 0.0)
				g._float("Овцы!", e.pos + Vector2(-26, -110), Color("ffe08a"))
	if last:
		head["go"] = false
		for p in g.town.cell_of("bazaar")["props"] if g.town != null else g.props:
			if p["name"] == "fence_gate":
				p["kind"] = "use"


# ---------- рисование ----------

static func _draw_silk(g, c: CanvasItem, p: Dictionary) -> void:
	var d: Vector2 = g.hero.pos - p["pos"]
	var a := 0.62 if absf(d.x) < 50.0 and d.y < 2.0 and d.y > -90.0 else 1.0
	Pix.shadow(c, p["pos"] + Vector2(0, -2), 40.0, 0.3)
	Pix.spr(c, "silk", p["pos"], 3, int(p["hue"]) * 4 + int(g.time * 4.0 + p["pos"].x * 0.01) % 4 if Pix.Props.has("silk") else int(p["hue"]) * 2 + int(g.time * 1.6 + p["pos"].x * 0.01) % 2, false, Color(1, 1, 1, a))


static func _draw_rack(_g, c: CanvasItem, p: Dictionary) -> void:
	Pix.shadow(c, p["pos"] + Vector2(0, -2), 34.0, 0.4)
	Pix.spr(c, "shield_rack", p["pos"] + (Vector2(0, 34) if p.get("down", false) else Vector2.ZERO), 3, 1 if p.get("down", false) else 0)


static func _draw_case(g, c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	Pix.shadow(c, at + Vector2(0, -2), 26.0, 0.4)
	Pix.spr(c, "gem_case", at, 3, 3 if p["taken"] or p["kind"] in ["chest", "keychest"] and not p.get("locked", true) else int(p["k"]))
	if not p["taken"] and fmod(g.time + p["k"] * 0.7, 2.2) < 0.25:
		g.juice.glint(at + Vector2(6, -38)) if g.juice.has_method("glint") else c.draw_circle(at + Vector2(6, -38), 5.0, Color(1, 1, 1, 0.8))
	var e = p.get("seller")
	if e != null and not e.dead and not e.gone:
		if e.job["eye"]:
			# большая лупа: пока она у глаза, вокруг он ничего не видит
			Pix.spr_center(c, "loupe", e.pos + Vector2(4, -62), 3)
		else:
			c.draw_circle(e.pos + Vector2(0, -104), 9.0, Color("2a1420"))
			c.draw_circle(e.pos + Vector2(0, -104), 7.0, Color("ffb04a"))
			c.draw_rect(Rect2(e.pos + Vector2(-1.5, -109), Vector2(3, 6)), Color("2a1420"))
			c.draw_rect(Rect2(e.pos + Vector2(-1.5, -101), Vector2(3, 2)), Color("2a1420"))


static func _draw_pepper(g, c: CanvasItem, p: Dictionary) -> void:
	Pix.shadow(c, p["pos"] + Vector2(0, -2), 18.0, 0.4)
	Pix.spr(c, "pepper", p["pos"], 3, 0 if p["kind"] == "use" else 1)
	if p["cloud"] > 0.0:
		var a := minf(1.0, float(p["cloud"])) * 0.30
		for k in 9:
			var w: float = k * 2.4 + g.time * 0.5
			c.draw_circle(p["pos"] + Vector2(cos(w) * (34 + k * 8), sin(w * 1.3) * (22 + k * 5) - 24.0), 30.0 + 6.0 * sin(g.time * 2.0 + k), Color(0.88, 0.26, 0.12, a))


static func _draw_arba(g, c: CanvasItem, p: Dictionary) -> void:
	Pix.shadow(c, p["pos"] + Vector2(0, -2), 48.0, 0.45)
	Pix.spr(c, "arba", p["pos"], 3, int(g.time * 0.8) % 2)
