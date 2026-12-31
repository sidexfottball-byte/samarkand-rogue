extends RefCounted
const Hone := preload("res://hone.gd")        # выбор вещи для закалки
# Кто переехал из логова в город: скупщик Ходжа Салим на Базаре (товар, заказы, рядом стойки с оружием и бронёй)
# писец Мирзо-домла у стены медресе на Регистане и кузнец Равшан-уста в квартале мастеров: ступени оружия и руны. Они на месте днём и ночью: вору нужны все.
const TS := 48.0
const Strangers := preload("res://strangers.gd")
const Works := preload("res://works.gd")
const Talk := preload("res://talk.gd")
const Stead := preload("res://stead.gd")
const Kuznya := preload("res://kuznya.gd")
const Pix := preload("res://pix.gd")
const B := preload("res://blocks.gd")
const LIST := {
	"salim": {"cell": "bazaar", "at": Vector2(44.6, 33.8), "style": "merchant", "name": "Ходжа Салим"},
	"domla": {"cell": "registan", "at": Vector2(30.6, 21.4), "style": "elder", "name": "Мирзо-домла"},
	"temirchi": {"cell": "craft", "at": Vector2(45.4, 22.6), "style": "smith", "name": "Равшан-уста"},
}
# стойки у навеса Салима: та же вещь, что на своём участке (stead.gd)
const POSTS := [["bazaar", "rack", Vector2(42.6, 33.6)], ["bazaar", "armor", Vector2(46.5, 33.6)]]


static func fill(g, cell: String) -> void:
	for id in LIST:
		var d: Dictionary = LIST[id]
		if d["cell"] != cell:
			continue
		var e = Strangers._man(g, d["style"], 0, 0, _live, {"master": id})
		e.pos = (d["at"] + g.build_off) * TS
		e.job["home"] = e.pos
		e.nm = String(d["name"])
		e.robbed = true                      # к своим в карман не лезут
	for q in POSTS:
		if q[0] == cell:
			var p: Dictionary = g._prop("post", q[2].x, q[2].y, [[Vector2(0, -8), 18.0]], false, "deco", {"post": q[1], "label": ""})
			p["draw"] = func(c, it): _draw_post(g, c, it)
	if cell == "craft":
		var o: Vector2 = LIST["temirchi"]["at"]
		var p: Dictionary = g._prop("forge", o.x, o.y - 0.75, [[Vector2(-34, -8), 20.0], [Vector2(30, 0), 20.0]], false, "deco", {"label": "", "hot": true})
		p["draw"] = func(c, it): _draw_forge(g, c, it["pos"])
		p["glow"] = func(): return [p["pos"] + Vector2(-34, -20), 130.0, 0.8 + 0.08 * sin(g.time * 6.0), Color(1.0, 0.66, 0.32)]
	if cell == "bazaar":
		var mat: Dictionary = g._prop("mat", LIST["salim"]["at"].x, LIST["salim"]["at"].y - 0.9, [[Vector2(0, -6), 14.0], [Vector2(-22, -6), 12.0], [Vector2(22, -6), 12.0]], false, "deco", {"label": ""})
		mat["draw"] = func(c, it): _draw_stall(g, c, it["pos"])


# горн, наковальня и бочка с водой у кузнеца
static func _draw_forge(g, c: CanvasItem, at: Vector2) -> void:
	Pix.shadow(c, at + Vector2(-34, -2), 30.0, 0.45)
	Pix.spr(c, "horn", at + Vector2(-34, 0), 3)
	c.draw_circle(at + Vector2(-34, -20), 9.0 + sin(g.time * 7.0) * 2.0, Color(1.0, 0.62, 0.2, 0.55))
	for k in 5:
		var ph := fmod(g.time * 0.6 + k * 0.2, 1.0)
		c.draw_rect(Rect2(at + Vector2(-34 + sin(ph * 8.0 + k) * 9.0, -40.0 - ph * 44.0), Vector2(3, 3)), Color(1.0, 0.7, 0.3, 1.0 - ph))
	Pix.shadow(c, at + Vector2(30, 6), 26.0, 0.4)
	Pix.spr(c, "anvil_forge_bare" if Kuznya.hammer_out(g) else "anvil_forge", at + Vector2(30, 8), 3)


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
			return {"type": "use", "label": e.nm + {"salim": ": товар и заказы", "domla": ": прочесть вязь", "temirchi": ": ступени оружия и руны"}[id], "obj": {"use": func(gm, _q): _chat(gm, e, id), "m": e, "pos": e.pos}}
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
	var m := _salim(g) if id == "salim" else (_domla(g) if id == "domla" else smith(g))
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
	var sack: Dictionary = g.pause.Carry.offer(g)
	if not sack.is_empty():
		opts.append({"t": sack["t"], "sub": sack["sub"], "act": func(): return _salim(g, "Готово, пришил карманы. Мест в сумке: %d." % g.pause.room(g) if g.pause.Carry.grow(g) else "Монет не хватает, сынок.")})
	opts.append({"t": "Уйти"})
	if line == "":
		line = "Краденое сам не беру: открывай лавку и торгуй. Зато доски, %s и отмычки у меня всегда." % ("камень" if g.Tale.on(g) else "железо") if job < 0 else "Заказ прежний: %s · %s, заплатят %d." % [g.streets.HOMES[job], g.streets.GOODS[job], _fee(g, job)]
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
		if w[0] in ["iron", "copper"] and g.Tale.on(g):
			continue      # металл теперь у кузнеца
		opts.append({"t": _up(w[3]), "sub": "%d" % int(w[2]), "act": func(): return _buy(g, w)})
	opts.append({"t": "Назад", "act": func(): return _salim(g)})
	return {"line": line, "opts": opts}


static func _up(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


static func _buy(g, w: Array) -> Dictionary:
	if w[0] == "tip" and Works.tip:
		return _wares(g, "Наводка у тебя уже есть. Иди в город.")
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


# ---------- кузнец: ступени оружия и руны ----------

static var _sel := ""        # о каком оружии речь
static var _hand := ""       # что было в руке: сменил оружие — говорим о новом


static func _steel(g) -> int:
	return g.Yard.have(g, "iron")


static func _spend_iron(g, n: int) -> void:
	g.Yard.spend(g, {"iron": n})


static func smith(g, line := "") -> Dictionary:
	var list: Array = g.smithy.own(g)
	if not _sel in list or _hand != g.runes.held(g):
		_hand = g.runes.held(g)
		_sel = list[0]
	var w := _sel
	var nm: String = g.runes.title(g, w)
	var step := int(g.smithy.temper.get(w, 0))
	var opts := []
	if step < g.smithy.TOP:
		var pal: bool = g.Skills.temper(g)
		var iron: int = g.smithy.STEP_IRON[step] - int(pal)
		var price: int = g.smithy.STEP_COINS[step] * (3 if pal else 4) / 4
		var it := {"t": "Закалить: %s, ступень %d" % [nm.to_lower(), step + 1], "sub": "%d монет, железо %d/%d" % [price, _steel(g), iron], "act": func(): return _temper(g, w, price, iron)}
		if g.Road.treat(g):
			it = {"t": "Закалить даром: %s" % nm.to_lower(), "sub": "за расписки", "act": func(): return _temper(g, w, 0, 0)}
			iron = 0
		if _steel(g) < iron:
			it["off"] = "Железа мало: нужно %d, у тебя %d. %s" % [iron, _steel(g), "Расплавь в горне руду или купи здесь." if g.Kuznya.sells(g) else "Расплавь в горне руду из подземелья."]
		opts.append(it)
	if g.Tale.on(g) and not g.Kuznya.done(g):
		opts.append({"t": "Ковать крюк с верёвкой", "sub": "помощь вместо платы", "act": func():
			g.Kuznya.start(g)
			return ""})
	if g.Kuznya.sells(g):
		opts.append({"t": "Медь и железо", "act": func(): return _metal(g)})
	if not g.foreign:
		opts.append({"t": "Смазки для оружия", "oil": "yad", "act": func(): return _oils(g)})
	if list.size() + g.Talents.suits(g).size() > 1:
		opts.append({"t": "Выбрать другую вещь", "act": func(): return Hone.choose(g, _show.bind(g), smith.bind(g))})
	var torn: String = g.Suits.torn(g)
	if torn != "":
		var cost: int = g.Suits.mend_price(g, torn)
		opts.append({"t": "Починить: %s, прочность %d из %d" % [String(g.CLOTHES[torn]["name"]).to_lower(), g.Suits.left(torn), g.Suits.top(torn)], "sub": str(cost), "act": func(): return _mend(g, cost, func(): g.Suits.mend(g, torn))})
	var edge: Dictionary = g.Mettle.offer(g, 40.0)
	if not edge.is_empty():
		opts.append({"t": edge["t"], "sub": str(edge["price"]), "act": func(): return _mend(g, edge["price"], edge["act"])})
	opts.append({"t": "Уйти"})
	if line == "" and not g.foreign and not g.Goals.Kin.of("temirchi")["met"]:
		line = g.Goals.Kin.d_hello("temirchi")
		g.Goals.Kin.know(g, "temirchi")
	if line == "":
		line = "%s: ступень %d из %d. %s" % [nm, step, g.smithy.TOP, "Каждая закалка прибавляет удару 10 и открывает слот под руну." if step < g.smithy.TOP else "Лучше уже не сделать, дальше дело за рунами."]
	return {"line": line, "opts": opts}


# о какой вещи говорим: оружие или броня
static func _show(id: String, g) -> Dictionary:
	if g.Suits.KINDS.has(id):
		return Hone.suit(g, id, func(price, iron, done): Stead.paid(g, price, func():
			_spend_iron(g, iron)
			done.call()
			g.bank -= price), smith.bind(g))
	_sel = id
	_hand = g.runes.held(g)
	return smith(g)


static func _mend(g, price: int, what: Callable) -> Dictionary:
	if g.Yard.have(g, "coins") < price:
		return smith(g, "Монет не хватает.")
	Stead.paid(g, price, func():
		what.call()
		g.bank -= price)
	g._sfx("anvil", null, -2.0)
	g._save()
	return smith(g, "Готово, как новая вещь.")


static func _temper(g, w: String, price: int, iron: int) -> Dictionary:
	if g.Yard.have(g, "coins") < price:
		return smith(g, "Монет не хватает. Уголь нынче дорог.")
	Stead.paid(g, price, func():
		_spend_iron(g, iron)
		g.smithy.temper[w] = int(g.smithy.temper.get(w, 0)) + 1
		g.Mettle.Made.adopt(g, w)
		g.bank -= price)
	g._sfx("quench", null, 0.0)
	g._sfx("anvil", null, -2.0)
	g._fx_burst(g.hero.pos + Vector2(0, -40), 24, Color("ffb050"), 190.0, 0.6)
	g.runes.sync(g, true)
	g._save()
	return smith(g, "Готово: %s, ступень %d. Удар сильнее, и слот под руну открыт. Вставь её сам: Tab, потом R." % [g.runes.title(g, w).to_lower(), int(g.smithy.temper[w])])


# медь и железо: после побочки с крюком продаёт кузнец
static func _metal(g, line := "Железо и медь, без обмана.") -> Dictionary:
	var opts := []
	for w in Works.WARES:
		if w[0] in ["iron", "copper"]:
			opts.append({"t": _up(w[3]), "sub": "%d" % int(w[2]), "act": func():
				if g.Yard.have(g, "coins") < int(w[2]):
					return _metal(g, "Монет не хватает.")
				Stead.paid(g, int(w[2]), func(): return Works.sell(g, w))
				return _metal(g, "Держи: %s." % w[3])})
	opts.append({"t": "Назад", "act": func(): return smith(g)})
	return {"line": line, "opts": opts}


# смазки (oils.gd): по одному флакону, с собой не больше трёх каждого
static func _oils(g, line := "Намажь клинок или стрелы. Клавиша {смазка}.") -> Dictionary:
	var opts := []
	for q in g.Oils.shelf():
		var k: String = q[0]
		var it := {"oil": k, "t": "%s: %s" % [g.Oils.LIST[k]["name"], g.Oils.LIST[k]["tip"]], "sub": "%d · есть %d" % [q[1], q[2]], "act": func():
			if g.Yard.have(g, "coins") < int(q[1]):
				return _oils(g, "Монет не хватает.")
			Stead.paid(g, int(q[1]), func(): return g.Oils.buy(g, k))
			return _oils(g, "Держи: %s. С тобой %d." % [String(g.Oils.LIST[k]["name"]).to_lower(), g.Oils.have(k)])}
		if int(q[2]) >= g.Oils.CAP:
			it["off"] = "Больше трёх не унести."
		opts.append(it)
	opts.append({"t": "Назад", "act": func(): return smith(g)})
	return {"line": g.Opt.say(line, false), "opts": opts}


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
