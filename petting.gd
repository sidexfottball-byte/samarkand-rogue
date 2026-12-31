extends RefCounted
# Погладить зверя: своего питомца, вьючного, овцу у пастуха, а дома любого в загоне. E рядом, когда ничего важнее под рукой нет.
# Питомца лечит, и раз в день он после ласки дерётся злее (GLAD секунд бьёт на 1 сильнее).
const Pets := preload("res://pets.gd")
const Pix := preload("res://pix.gd")
const LONG := 1.9
const GLAD := 120.0
const TALL := ["horse", "camel", "donkey", "falcon", "cow"]     # гладит стоя
const SAY := {"dog": "Гав!", "cat": "Мур-р…", "monkey": "И-и!", "falcon": "Кли-и…", "sheep": "Бе-е…", "goat": "Ме-е!", "cow": "Му-у!", "hen": "Ко-ко…", "donkey": "Иа!", "camel": "Ф-фр…", "horse": "Фыр-р…", "goose": "Га-га!", "pheasant": "Кох-кох!", "rabbit": "Фыр!"}


static func near(g) -> Dictionary:
	var h = g.hero
	if h.ride != null or h.sneaking or g.wanted or g.houses.on and g.houses.home["kind"] in ["boss", "sneak"]:
		return {}
	var best := {}
	var bd := 64.0
	for a in h.pets:
		if g.Steed.out(g, a) or a.has("st") and a["st"] != "follow" or a.get("lift", 0.0) > 6.0 or a.get("walk", false):
			continue
		var d: float = h.pos.distance_to(a["pos"])
		# сегодня уже гладил: подсказка только если навёл на зверя прицел
		if int(a.get("pat_day", -1)) == g.day_n and g.aim_at.distance_to(a["pos"] + Vector2(0, -18)) > 46.0:
			continue
		if d < bd:
			bd = d
			best = {"a": a, "kind": a["kind"], "name": Pets.title(a) if Pets.fighter(a) else String(g.ANIMALS[a["kind"]]["name"])}
	if best.is_empty() and g.lvl.key in ["village", "bazaar"] and not g.houses.on:
		for p in g.props:
			if p["name"] == "sheep" and h.pos.distance_to(p["pos"]) < bd:
				bd = h.pos.distance_to(p["pos"])
				best = {"a": p, "kind": "sheep", "name": "овца"}
	if best.is_empty():
		return {}
	return {"type": "use", "label": "Погладить: " + String(best["name"]).to_lower(), "obj": {"use": func(gm, _q): start(gm, best), "pos": best["a"]["pos"]}}


static func start(g, b: Dictionary) -> void:
	var h = g.hero
	var at: Vector2 = b["a"]["pos"]
	var side := -1.0 if h.pos.x <= at.x else 1.0
	var to := at + Vector2(side * (41.0 if not b["kind"] in ["horse", "camel", "donkey", "cow"] else 54.0), -2)
	if not g._blocked(to, 11.0) and g.lvl.is_floor(floori(to.x / 48.0), floori(to.y / 48.0)):
		h.pos = to
	g._leave_everything()
	h.face = 0.0 if h.pos.x <= at.x else PI
	h.ride = {"how": "pet", "t": 0.0, "a": b["a"], "kind": b["kind"], "at": at, "said": false}


static func on(h) -> bool:
	return h.ride != null and h.ride.get("how", "") == "pet"


# этого зверя сейчас гладят: пусть стоит
static func holds(g, a: Dictionary) -> bool:
	return on(g.hero) and is_same(g.hero.ride["a"], a)


# зовёт tricks.ride
static func tick(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	r["t"] += dt
	h.moving = false
	h.charge = 0.0
	var a: Dictionary = r["a"]
	a["pos"] = r["at"]
	a["face"] = 1 if h.pos.x >= a["pos"].x else -1
	a["walk"] = false
	if a.has("still"):
		a["still"] = 3.0      # сел и щурится
	if not r["said"] and r["t"] > 0.5:
		r["said"] = true
		g._float(SAY.get(r["kind"], "…"), a["pos"] + Vector2(-20, -76), Color("fff0d0"))
		g._sfx("rustle", null, -8.0)
		var first: bool = int(a.get("pat_day", -1)) != g.day_n
		if not r["kind"] in ["sheep", "goat", "cow", "hen", "goose", "pheasant", "rabbit"]:
			a["pat_day"] = g.day_n
		if Pets.fighter(a):
			Pets._ready_pet(a)
			a["hp"] = Pets.full(a)
			if first:
				a["glad"] = GLAD
				g._float("Сил прибавилось", a["pos"] + Vector2(-70, -108), Color("8ff0a0"))
	if r["t"] >= LONG or g.inp["move"].length() > 0.1 and r["t"] > 0.35 or g.inp["roll"] or g.wanted:
		h.ride = null


static func pose(h) -> Array:
	var r: Dictionary = h.ride
	if r["kind"] in TALL:
		return ["warm", int(r["t"] * 7.0) % 4]
	return ["dig", [0, 1, 2, 1][int(r["t"] * 7.0) % 4]]


static func draw_hero(g) -> bool:
	var h = g.hero
	if h.dead or not on(h):
		return false
	var style: String = g._hero_style()
	var p := pose(h)
	Pix.shadow(g.world, h.pos + Vector2(0, -3), 22.0, 0.45)
	g.hero_look = [style, p[0], p[1], h.face]
	g._spr_rig(style, h.face, p[0], p[1], h.pos)
	return true


# сердечки
static func draw_over(g, c: CanvasItem) -> void:
	if not on(g.hero):
		return
	var r: Dictionary = g.hero.ride
	for k in 5:
		var t: float = r["t"] - 0.45 - k * 0.24
		if t < 0.0 or t > 1.0:
			continue
		var o: Vector2 = r["at"] + Vector2((14.0 if r["at"].x > g.hero.pos.x else -14.0) + sin(k * 2.4) * 14.0 + sin(t * 6.0 + k) * 4.0, -40.0 - t * 40.0)
		heart(c, o.round(), 1.0 - maxf(0.0, t - 0.6) / 0.4)


static func heart(c: CanvasItem, o: Vector2, a: float) -> void:
	for q in [[0, -1, 5, 5], [6, -1, 5, 5], [-2, 1, 15, 5], [0, 5, 11, 3], [2, 7, 7, 3], [4, 9, 3, 3]]:
		c.draw_rect(Rect2(o + Vector2(q[0] - 7, q[1] - 7), Vector2(q[2] + 2, q[3] + 2)), Color(0.12, 0.08, 0.14, a))
	for q in [[1, 0, 4, 4], [7, 0, 4, 4], [0, 2, 12, 4], [2, 6, 8, 2], [4, 8, 4, 2]]:
		c.draw_rect(Rect2(o + Vector2(q[0] - 7, q[1] - 7), Vector2(q[2], q[3])), Color(0.93, 0.29, 0.38, a))
	c.draw_rect(Rect2(o + Vector2(-5, -6), Vector2(2, 2)), Color(1.0, 0.8, 0.82, a))
