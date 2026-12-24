extends RefCounted
# Кто переехал из логова в город: скупщик Ходжа Салим на Базаре (товар, заказы, рядом стойки с оружием и бронёй)
# и писец Мирзо-домла у стены медресе на Регистане. Они на месте днём и ночью: вору нужны оба.
const TS := 48.0
const Strangers := preload("res://strangers.gd")
const Works := preload("res://works.gd")
const Talk := preload("res://talk.gd")
const Stead := preload("res://stead.gd")
const Pix := preload("res://pix.gd")
const B := preload("res://blocks.gd")
const LIST := {
	"salim": {"cell": "bazaar", "at": Vector2(44.6, 33.8), "style": "merchant", "name": "Ходжа Салим"},
	"domla": {"cell": "registan", "at": Vector2(30.6, 21.4), "style": "elder", "name": "Мирзо-домла"},
}
# стойки у навеса Салима: та же вещь, что на своём участке (stead.gd)
const POSTS := [["bazaar", "rack", Vector2(42.6, 33.6)], ["bazaar", "armor", Vector2(46.5, 33.6)]]


static func fill(g, cell: String) -> void:
	for id in LIST:
		var d: Dictionary = LIST[id]
		if d["cell"] != cell:
			continue
		var gone: bool = id == "salim" and g._story_seen("betrayal")
		var e = Strangers._man(g, "citizen2" if gone else d["style"], 0, 0, _live, {"master": id})
		e.pos = (d["at"] + g.build_off) * TS
		e.job["home"] = e.pos
		e.nm = "Карим" if gone else String(d["name"])
		e.robbed = true                      # к своим в карман не лезут
	for q in POSTS:
		if q[0] == cell:
			var p: Dictionary = g._prop("post", q[2].x, q[2].y, [[Vector2(0, -8), 18.0]], false, "deco", {"post": q[1], "label": ""})
			p["draw"] = func(c, it): _draw_post(g, c, it)
	if cell == "bazaar":
		var mat: Dictionary = g._prop("mat", LIST["salim"]["at"].x, LIST["salim"]["at"].y - 0.9, [[Vector2(0, -6), 14.0], [Vector2(-22, -6), 12.0], [Vector2(22, -6), 12.0]], false, "deco", {"label": ""})
		mat["draw"] = func(c, it): _draw_stall(g, c, it["pos"])


static func _live(g, e, dt: float) -> void:
	if e.state in ["flee", "home"]:
		if e.pos.distance_to(g.hero.pos) > 700.0:
			e.pos = e.job["home"]
			e.state = "cell"
		return
	e.alert = 0.0
	e.state = "cell"
	e.moving = false
	if e.pos.distance_to(e.job["home"]) > 20.0:
		if not g._follow(e, e.job["home"], 66.0, dt):
			e.moving = true
		return
	var to: Vector2 = g.hero.pos - e.pos
	e.face = lerp_angle(e.face, to.angle() if to.length() < 150.0 else PI / 2.0 + 0.4 * sin(g.time * 0.4), minf(1.0, dt * 5.0))


static func near(g) -> Dictionary:
	if Talk.on != null:
		return {}
	for e in g.enemies:
		if e.job.has("master") and not e.dead and e.stun <= 0.0 and not e.state in ["flee", "home"] and e.pos.distance_to(g.hero.pos) < 78.0:
			if g.enemies.any(func(o): return not o.dead and not g._is_civ(o) and o.state == "chase" and not o.far):
				return {}
			var id: String = e.job["master"]
			return {"type": "use", "label": e.nm + (": товар и заказы" if id == "salim" else ": прочесть вязь"), "obj": {"use": func(gm, _q): _chat(gm, e, id), "m": e, "pos": e.pos}}
	return {}


# стойки рядом с вором: предметы для stead.gd
static func posts(g) -> Array:
	var out := []
	if g.town == null or g.houses.on:
		return out
	for p in g.props:
		if p.has("post") and p["pos"].distance_to(g.hero.pos) < 120.0:
			var at: Vector2 = p["pos"] - Vector2(0, 12)
			out.append(g.den.kit_rack(g, at) if p["post"] == "rack" else g.den.cloth_rack(g, at))
	if g.net.den.on(g):
		g.net.den.objects(g, out, false)
	return out


static func _chat(g, e, id: String) -> void:
	var m := _salim(g) if id == "salim" else _domla(g)
	Talk.open(g, e, e.nm, e.style, m["line"], m["opts"])


# ---------- Салим: товар и заказы ----------

static func _salim(g, line := "") -> Dictionary:
	var job: int = g.streets.job
	var opts := [{"t": "Показывай товар", "act": func(): return _wares(g)}]
	if job < 0:
		opts.append({"t": "Есть заказ?", "act": func(): return _order(g)})
	else:
		opts.append({"t": "Другой заказ", "act": func(): return _order(g)})
		opts.append({"t": "Отказаться от заказа", "act": func():
			g.streets.job = -1
			g._save()
			return _salim(g, "Как знаешь. Заказчик подождёт другого.")})
	opts.append({"t": "Уйти"})
	if line == "":
		line = "Краденое сам не беру: открывай лавку и торгуй. Зато доски, железо и отмычки у меня всегда." if job < 0 else "Заказ прежний: %s · %s, заплатят %d." % [g.streets.HOMES[job], g.streets.GOODS[job], _fee(g, job)]
	return {"line": line, "opts": opts}


static func _fee(g, job: int) -> int:
	return int(g.streets.FEES[job]) + maxi(int(g.streets.rep), 0) * 3


static func _order(g) -> Dictionary:
	g.streets.job = (int(g.streets.job) + 1) % 6
	var job: int = g.streets.job
	g.dest = "bazaar" if job < 3 else "mahalla"
	g._save()
	return _salim(g, "%s держит дома %s. Принесёшь, заплатят %d." % [g.streets.HOMES[job], g.streets.GOODS[job], _fee(g, job)])


static func _wares(g, line := "Выбирай. Цена честная, для своих.") -> Dictionary:
	var opts := []
	for w in Works.WARES:
		opts.append({"t": _up(w[3]), "sub": "%d" % int(w[2]), "act": func(): return _buy(g, w)})
	opts.append({"t": "Назад", "act": func(): return _salim(g)})
	return {"line": line, "opts": opts}


static func _up(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


static func _buy(g, w: Array) -> Dictionary:
	if g.Yard.have(g, "coins") < int(w[2]):
		return _wares(g, "Монет не хватает, сынок.")
	return _wares(g, "Держи: %s." % w[3] if Stead.paid(g, int(w[2]), func(): return Works.sell(g, w)) else "Наводка у тебя уже есть. Иди в город.")


# ---------- писец ----------

static func _domla(g, line := "") -> Dictionary:
	var b: String = g._scribe_blade()
	var opts := []
	if b != "":
		var days := int(g.blades_own[b]["days"])
		var price: int = g.SCRIBE_COST if days < 0 else g.SCRIBE_WAIT
		opts.append({"t": "Прочесть надпись: " + String(g.BLADES[b]["name"]).to_lower() if days < 0 else "Посидеть за чаем день", "sub": "%d" % price, "act": func():
			g.lair_msg_t = 0.0
			Stead.paid(g, price, func(): return g._scribe())
			return _domla(g, g.lair_msg)})
		if line == "":
			line = "Вижу вязь на клинке. Прочту, но быстро такое не читают." if days < 0 else "Разбираю буква за буквой. Осталось: %s." % g._days(days)
	elif line == "":
		line = "Все надписи прочитаны. Принеси новый клинок с вязью." if not g.blades_own.is_empty() else "Принеси клинок с надписью, и я прочту, что на нём."
	opts.append({"t": "Уйти"})
	return {"line": line, "opts": opts}


# ---------- вид ----------

static func _draw_post(g, c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	Pix.shadow(c, at + Vector2(0, -3), 24.0, 0.4)
	B.spr(c, p["post"], at)
	Stead.draw_on(g, c, {}, "", at, p["post"])


# навес и ящики за спиной у Салима
static func _draw_stall(g, c: CanvasItem, at: Vector2) -> void:
	Pix.shadow(c, at + Vector2(0, -2), 44.0, 0.4)
	B.spr(c, "boards", at + Vector2(-26, 2))
	B.spr(c, "bricks", at + Vector2(27, 2))
	for x: float in [-46.0, 43.0]:
		c.draw_rect(Rect2(at + Vector2(x, -92), Vector2(5, 92)), Color("20130c"))
		c.draw_rect(Rect2(at + Vector2(x + 1, -92), Vector2(3, 92)), Color("8a5632"))
	for k in 10:
		var tone := Color("1f6f78") if k % 2 == 0 else Color("f0dfb4")
		var x := -50.0 + k * 10.0
		var sway := sin(g.time * 1.4 + k * 0.5) * 1.5
		c.draw_rect(Rect2(at + Vector2(x, -108), Vector2(10, 22)), tone)
		c.draw_rect(Rect2(at + Vector2(x, -86), Vector2(10, 7 + sway)), tone.darkened(0.16))
	c.draw_rect(Rect2(at + Vector2(-51, -110), Vector2(102, 3)), Color("6a3b30"))
