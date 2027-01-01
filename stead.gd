extends RefCounted
# Хозяйство на своём участке: кузница, кухня, огород, загон и полки трофеев (детали в blocks.gd, раздел «Хозяйство»).
# Правила те же, что были в логове: рецепты в den.gd, ковка в smithy.gd, коллекция в museum.gd, грядки в game.gd.
# Здесь только место: что стоит на клетке, что с ним делают E и ПКМ и как оно выглядит, когда живёт.
const Pix := preload("res://pix.gd")
const Pets := preload("res://pets.gd")
const Masonry := preload("res://masonry.gd")
const Art := preload("res://stead_art.gd")
const KINDS := ["workbench", "yaxchal", "sushila", "tub", "lotok", "horn", "anvil", "kazan", "tandir", "larder", "bed", "trough", "trophy", "rack", "armor", "mirror", "master", "jug", "gifts", "tahta", "dastarkhan", "sunduk", "cupboard", "chest_blue", "chest_iron"]
# эти детали рисует не blocks.gd: у них своя живая картинка
const OWN := ["bed", "mirror", "jug", "gifts", "tahta", "kovyor", "dastarkhan", "sunduk", "divan", "divan_blue", "plant", "lantern", "cushion", "urn", "arable", "vine", "water", "cot", "orch", "byre"]
const REACH := 78.0
const PER_SHELF := 3
const SPOTS := [Vector2(-66, 46), Vector2(70, 50), Vector2(-14, 78), Vector2(104, 92), Vector2(-104, 96), Vector2(44, 112)]

static var spot := Vector2.ZERO     # у чего работаем
static var near := {}             # вещь под рукой в этом кадре
static var pets := 0              # какого зверя предлагают у кормушки


static func Y(g):
	return g.Yard


static func blank() -> Dictionary:
	return {"crop": "", "grow": 0, "dry": 0, "watered": 0, "rot": false}


# грядка из сохранения или письма
static func clean_bed(b) -> Dictionary:
	if not b is Dictionary:
		return blank()
	var crop := String(b.get("crop", ""))
	if not crop in ["", "bugdoy", "uzum"] + preload("res://garden.gd").ORDER + preload("res://orchard.gd").TREES:
		return blank()
	var out := {"crop": crop, "grow": clampi(int(b.get("grow", 0)), 0, 99), "dry": clampi(int(b.get("dry", 0)), 0, 99), "watered": int(b.get("watered", 0)), "rot": bool(b.get("rot", false))}
	if b.has("v"):      # посажено по новым правилам (farm.gd)
		out["v"] = 1
		out["miss"] = clampi(int(b.get("miss", 0)), 0, 99)
	if String(b.get("fert", "")) in ["navoz", "kul"]:
		out["fert"] = String(b["fert"])
	return out


# где вор хозяин: логово и свои участки
static func homes(g) -> Array:
	return [Y(g).Burrow.lot] + Y(g).own(g)


# есть ли такая постройка в логове или хоть на одном своём участке
static func has(g, id: String) -> bool:
	return homes(g).any(func(l): return Y(g).has(l, id))


static func count(g, id: String) -> int:
	var n := 0
	for l in homes(g):
		n += Y(g).count(l, id)
	return n


static func bed(lot: Dictionary, k: String) -> Dictionary:
	if not lot.has("beds"):
		lot["beds"] = {}
	if not lot["beds"].has(k):
		lot["beds"][k] = blank()
	return lot["beds"][k]


# все засеянные грядки: их растит _garden_sync вместе со старыми
static func beds(g) -> Array:
	var out := []
	for l in Y(g).own(g):
		for k in l.get("beds", {}):
			if Y(g).whole(l, k):
				out.append(l["beds"][k])
	return out


# можно ли разобрать: из загона сперва уводят зверей
static func keeps(g, lot: Dictionary, id: String) -> String:
	if g.mode != "lair" and id == "trough" and count(g, "trough") <= 1 and g.pen.size() > 1:
		return "Сначала пристрой зверей"
	return ""


static func gone(lot: Dictionary, k: String) -> void:
	lot.get("beds", {}).erase(k)


# ---------- что под рукой ----------

# порядок полок: сперва то, что вор уже добыл, потом пустые места
static func shelf(g, i: int) -> Array:
	var list: Array = g.museum.ITEMS.filter(func(it): return int(g.museum.state.get(it[0], 0)) != 0)
	list += g.museum.ITEMS.filter(func(it): return int(g.museum.state.get(it[0], 0)) == 0)
	return list.slice(i * PER_SHELF, i * PER_SHELF + PER_SHELF)


static func _order(lot: Dictionary, k: String, id: String) -> int:
	var ks: Array = lot["blocks"].keys().filter(func(q): return lot["blocks"][q][0] == id)
	ks.sort_custom(func(a, b): return int(a.get_slice(",", 1)) * 100 + int(a.get_slice(",", 0)) < int(b.get_slice(",", 1)) * 100 + int(b.get_slice(",", 0)))
	return ks.find(k)


# где стоят звери загона: у кормушки, но не в стенах
static func animal_at(g, lot: Dictionary, k: String, i: int) -> Vector2:
	var c: Vector2 = Y(g).foot(g, Y(g).cell(k))
	for q in SPOTS.size():
		var at: Vector2 = c + SPOTS[(i + q) % SPOTS.size()]
		var tile: Vector2i = Vector2i(((at + Vector2(0, -6)) / 48.0).floor()) - Y(g).org(g)
		if Y(g).inside(lot, tile) and not (Y(g).whole(lot, Y(g).key(tile)) and Y(g).B.LIST[lot["blocks"][Y(g).key(tile)][0]].get("solid", false)):
			return at + g.den.stroll(g, i, 9.0)
	return c + Vector2(0, 40)


static func objects(g, lot: Dictionary) -> Array:
	var out := []
	var den = g.den
	for k in lot["blocks"]:
		var id: String = lot["blocks"][k][0]
		if g.Yard.Burrow.Gears.LIST.has(id):
			if lot["id"] == "lair" and Y(g).whole(lot, k):
				out.append(g.Yard.Burrow.Gears.object(g, k, id, Y(g).foot(g, Y(g).cell(k)) - Vector2(0, 14)))
			continue
		if not id in KINDS and not g.Cosy.USE.has(id) or not Y(g).whole(lot, k):
			continue
		var at: Vector2 = Y(g).foot(g, Y(g).cell(k)) - Vector2(0, 14)
		if g.Cosy.USE.has(id):
			var cosy: Dictionary = g.Cosy.object(g, lot, k, id, at)
			if not cosy.is_empty():
				out.append(cosy)
			continue
		match id:
			"workbench":
				out.append(g.pause.Bench.Joiner.object(g, at))
			"yaxchal":
				out.append(g.Cellar.icehouse(g, lot, k, at))
			"sushila":
				out.append(g.Cellar.rack(g, at))
			"tub":
				out.append(g.Tub.object(g, at))
			"lotok":
				out.append(Y(g).Smelt.pan(g, at))
			"anvil":
				out.append(g.smithy.anvil(g, at))
			"horn":
				out.append(g.smithy.fire(g, at))
			"kazan":
				out.append(den.stove(g, at, true))
			"tandir":
				out.append(den.stove(g, at, false))
			"larder":
				out.append(_larder(g, at))
			"bed":
				var o: Dictionary = den.garden_bed(g, bed(lot, k), at)
				o["alt"] = "другие семена" if o["state"] == "empty" else ""
				o["alt_act"] = func(): den.next_seed(g)
				out.append(o)
			"trough":
				out.append(_trough(g, at))
				if _order(lot, k, "trough") == 0:
					for i in g.pen.size():
						if g.mode != "lair":
							g.pen[i]["with"] = false       # кто в загоне, тот отдыхает; из логова зверь уйдёт вместе с вором
						out.append(den.beast(g, i, animal_at(g, lot, k, i)))
			"rack":
				out.append(den.kit_rack(g, at))
			"armor":
				out.append(den.cloth_rack(g, at))
			"mirror":
				out.append(_put(g.dress.object(g), at))
			"master":
				out.append(den.master(g, at))
			"gifts":
				var o: Dictionary = _put(g.Guide.shelf(g), at)
				if g.Guide.own.is_empty():
					o["info"] = "пусто: сувениры дарят гости города"
				out.append(o)
			"jug":
				out.append({"kind": "jug", "pos": at, "verb": "набрать воды и напиться", "info": "вода для чайника и грядок · " + g.Needs.note(), "act": func(): return g.Needs.jug(g), "done": "Напился", "fail": "Пить не хочется"})
			"tahta":
				out.append({"kind": "tahta", "pos": at, "verb": "спать", "info": "до вечера" if g._clock_is_day() else "до утра", "act": func(): return _rest(g), "fail": ""})
			"sunduk", "cupboard", "chest_blue", "chest_iron":
				var two: Array = g.pause.Coffer.pair(lot, k)
				if not two.is_empty() and k == two[1]:
					continue            # вторая половина большого сундука
				var n: int = g.pause.Coffer.inside(lot, k)
				out.append({"kind": "sunduk", "cell": k, "pos": at + Vector2(24 if not two.is_empty() else 0, 0), "verb": "открыть шкаф" if id == "cupboard" else ("открыть большой сундук" if not two.is_empty() else "открыть сундук"), "info": "вещей: %d" % n if n > 0 else "пусто", "act": func():
					g.pause.Coffer.open(g, lot, k)
					return true, "keep": true, "fail": ""})
			"dastarkhan":
				out.append({"kind": "table", "pos": at, "verb": "поесть", "info": "узелок с едой пойдёт с тобой", "act": func(): return g.Cosy.dine(g, at), "fail": ""})
			"trophy":
				var n := _order(lot, k, "trophy")
				var row := shelf(g, n)
				for i in row.size():
					var o: Dictionary = g.museum.item(g, row[i], at + Vector2((i - 1) * 15, 0))
					o["r"] = 50.0
					out.append(o)
	if g.mode == "lair":
		for o in out:
			o["r"] = float(o.get("r", REACH))
		return out
	g.Yard.Land.objects(g, lot, out)
	if g.net.den.on(g):
		g.net.den.objects(g, out, false)
	return out


static func _put(o: Dictionary, at: Vector2) -> Dictionary:
	o["pos"] = at
	o.erase("solid")
	return o


# лечь в свою кровать. Пока во дворе чужие, не спится
static func _rest(g) -> bool:
	if g.mode == "play" and g.enemies.any(func(e): return not e.dead and not g._is_civ(e) and e.state == "chase"):
		g._lair_say("Не до сна: во дворе чужие.")
		return false
	g._sleep()
	g.hero.fresh = g.rested
	return true


static func _larder(g, at: Vector2) -> Dictionary:
	var list := []
	for id in g.INGREDIENTS:
		var n: int = g.den.have(g, id)
		if n > 0:
			list.append("%s %d" % [String(g.INGREDIENTS[id][0]).to_lower(), n])
	return {"kind": "larder", "pos": at, "r": REACH, "verb": "поесть из запасов", "info": ", ".join(list) if not list.is_empty() else "пусто: купи продукты на Базаре или собери с грядок",
		"act": func(): return g._eat_pantry(), "done": "Вкусно", "keep": true, "fail": ""}


# кормушка: завести своих зверей или купить нового
static func _trough(g, at: Vector2) -> Dictionary:
	var o: Dictionary = g.den.pet_shop(g, at)
	var mine: Array = g.hero.pets.filter(func(a): return a.get("own", false) and not a.has("herd"))
	if not mine.is_empty():
		o = {"kind": "trough", "verb": "завести зверей в загон: %d" % mine.size(), "act": func(): return _home(g), "done": "Отдыхают", "fail": "Загон полон"}
	o["pos"] = at
	o["r"] = REACH
	o["kind"] = "trough"
	o["fail"] = "Загон полон"
	o["info"] = "в загоне %d из %d" % [g.pen.size(), g._pen_cap()]
	return o


static func _home(g) -> bool:
	if g.pen.size() + g.hero.pets.filter(func(a): return a.get("own", false) and not a.has("herd")).size() > g._pen_cap():
		return false
	for a in g.hero.pets:
		a["with"] = false
	g._pets_home()
	g._save()
	return true


# зверь пошёл за вором сразу, а не со следующей вылазки
static func _follow(g) -> void:
	var was: int = g.hero.pets.size()
	g._pets_out()
	for a in g.hero.pets.slice(was):
		a["pos"] = g.hero.pos + Vector2(-40, 20)


static func lot_here(g) -> Dictionary:
	var lot: Dictionary = Y(g).here(g)
	return lot if not lot.is_empty() and g.net.yard.mine(g, lot) else {}


static func busy(g) -> bool:
	return not g.den.cook.is_empty() or not g.smithy.work.is_empty() or Y(g).Smelt.on()


# наковальня или казан, у которых работаем, ещё целы
static func standing(g, lot: Dictionary) -> bool:
	return lot["blocks"].keys().any(func(k): return lot["blocks"][k][0] in ["anvil", "horn", "lotok", "kazan", "tandir"] and Y(g).whole(lot, k) and Y(g).foot(g, Y(g).cell(k)).distance_to(spot) < 30.0)


# для подсказки и клавиши E: что ближе всего. Пусто — пусть решает игра
static func target(g) -> Dictionary:
	if near.is_empty() or Y(g).building:
		return {}
	return {"type": "use", "obj": {"use": func(gm, _q): use(gm, near)}, "label": ""}


# каждый кадр до хода вора. Забирает E и ПКМ, если рука на вещи хозяйства
static func input(g, dt: float) -> void:
	near = {}
	var lot := lot_here(g)
	var street: Array = g.Masters.posts(g) if lot.is_empty() else []
	if lot.is_empty() and street.is_empty():
		if busy(g):
			stop(g)
		return
	var den = g.den
	for p in den.pops:
		p["t"] -= dt
		p["pos"].y -= 20.0 * dt
	den.pops = den.pops.filter(func(p): return p["t"] > 0.0)
	den.pos = g.hero.pos
	if Y(g).building or g.Talk.on != null or g.hero.dead:
		stop(g)
		return
	if busy(g):
		if g.hero.roll_t > 0.0 or g.hero.pos.distance_to(spot) > 90.0 or not lot.is_empty() and not standing(g, lot):
			stop(g)
			return
		if Y(g).Smelt.on():
			Y(g).Smelt.update(g, dt)
		elif not den.cook.is_empty():
			den._tick_cook(g, dt)
		else:
			g.smithy.update(g, dt)
		for k in ["interact", "attack", "left_click", "throw", "steal2", "kick"]:
			g.inp[k] = false
		return
	var list := objects(g, lot) if not lot.is_empty() else street
	near = pick(g, list) if not g.Orchard.on(g) and not g.Garden.on(g) else {}
	if near.is_empty() and not lot.is_empty() and not g.Garden.on(g):
		near = g.Orchard.hole(g, lot)      # пустая земля и саженцы в сумке
	if near.is_empty():
		return
	if near.has("sell") and g.inp.get("left_click", false) and den._sale_box(g, near).has_point(den.mouse(g)):
		g.inp["left_click"] = false
		g.inp["attack"] = false
		near["sell"].call()
		near = {}
		_tell(g)
	elif g.inp.get("throw", false) and near.get("alt", "") != "":
		g.inp["throw"] = false
		use(g, near, true)
	elif g.inp.get("cover", false) and near.has("cover"):
		g.inp["cover"] = false
		near["cover_act"].call()
		_tell(g)


# вор у наковальни или у казана. Молот поднимается, пока сжимается кольцо, и падает с ударом
static func pose(g) -> Array:
	if Y(g).Smelt.on():
		return Y(g).Smelt.pose(g)
	if not g.smithy.work.is_empty():
		var hit := float(g.smithy.work["flash"]) / 0.16
		if hit > 0.0:
			return ["chop", int(lerpf(7.0, 5.0, hit))]
		return ["chop", int(clampf((90.0 - float(g.smithy.work["ring"])) / (90.0 - g.smithy.RING), 0.0, 1.0) * 4.99)]
	return ["hip", 5]


static func tool(g, c: CanvasItem, hand: Vector2) -> void:
	var side := 1.0 if cos(g.hero.face) >= 0.0 else -1.0
	if Y(g).Smelt.on():
		Y(g).Smelt.tool(g, c, hand)
	elif not g.smithy.work.is_empty():
		var hit := float(g.smithy.work["flash"]) / 0.16
		var up := clampf((90.0 - float(g.smithy.work["ring"])) / (90.0 - g.smithy.RING), 0.0, 1.0)
		Art.hammer(c, hand, lerpf(0.5, -0.2, hit) if hit > 0.0 else lerpf(0.2, -2.1, smoothstep(0.0, 0.8, up)), side)
	else:
		Art.ladle(c, hand, spot + (Vector2(cos(g.time * 4.0) * 11.0, -13 + sin(g.time * 4.0) * 3.0) if g.Dishes.POT.has(g.den.cook["rec"]) else Vector2(side * -4.0, -19 + sin(g.time * 5.0) * 4.0)))
	Pix.fist(c, hand, Color("e6a16c"))


# встать сбоку от печи или наковальни, где свободно, лицом к ней
static func stand(g, at: Vector2) -> void:
	spot = at
	var lot: Dictionary = Y(g).here(g)
	var side := -1.0
	for s in [-1.0, 1.0]:
		var tile: Vector2i = Vector2i(((at + Vector2(s * 48.0, 0)) / 48.0).floor()) - Y(g).org(g)
		if not lot["blocks"].has(Y(g).key(tile)):
			side = s
			break
	g.hero.pos = at + Vector2(side * 42.0, 16)
	g.hero.face = 0.0 if side < 0.0 else PI
	g.den.pos = g.hero.pos


static func stop(g) -> void:
	g.den.cook = {}
	g.smithy.work = {}
	Y(g).Smelt.job = {}


# ближайшая вещь; прилавок или погреб, если они ближе, важнее
static func pick(g, list: Array) -> Dictionary:
	var best := {}
	var bd := 1.0
	for o in list:
		var d: float = g.hero.pos.distance_to(o["pos"]) / (float(o["r"]) if o["kind"] in ["bed_plot", "animal", "exhibit", "herd"] else REACH)
		if d < bd:
			bd = d
			best = o
	if best.is_empty():
		return {}
	var far: float = g.hero.pos.distance_to(best["pos"])
	for p in g.props:
		if p.has("block") and p["kind"] == "use" and g.hero.pos.distance_to(p["pos"]) < minf(far, 70.0):
			return {}
	return best


static func _tell(g) -> void:
	if g.lair_msg_t > 0.0:
		g._say(g.lair_msg, 4.0)
		g.lair_msg_t = 0.0


# заплатить из сумки и тайника вместе, а не вышло, вернуть
static func paid(g, price: int, what: Callable) -> bool:
	var was := [g.hero.coins, g.bank, g.own_purse, g.hero.purse_left]
	if not Y(g)._pay(g, price):
		return false
	g.bank += price
	var before: int = g.bank
	var ok = what.call()
	if g.bank == before:      # не вышло: каждая монета туда, откуда взята
		g.hero.coins = was[0]
		g.bank = was[1]
		g.own_purse = was[2]
		g.hero.purse_left = was[3]
	return not (ok is bool and not ok)


# действие по правилам логова, но платим из сумки и тайника вместе
static func use(g, o: Dictionary, alt := false) -> void:
	if o.is_empty():
		return
	var cb: Callable = o["alt_act"] if alt else o["act"]
	var price: int = 0 if alt else maxi(0, int(o.get("price", 0)))
	g.lair_msg_t = 0.0
	if g.foreign and o["kind"] in g.net.den.MINE:
		price = 0                                # за общее платит общий сундук, решает хозяин города
	if price > 0 and not Y(g)._pay(g, price):
		g.den.pop("Не хватает монет", o["pos"] + Vector2(0, -110))
		return
	g.bank += price
	var hearts: int = g._up("hp")
	var before: int = g.bank
	var how: String = "" if alt else g.Garden.act_of(o)
	var ok = cb.call()
	if ok is bool and ok:
		g.Garden.show(g, lot_here(g), how, o["pos"], g.Garden.fruit(g, o))
	if busy(g):
		stand(g, o["pos"])
	if price > 0 and g.bank == before:       # не вышло: деньги назад
		g.bank -= price
		g.hero.coins += price
	if g._up("hp") > hearts:                 # новое сердце сразу при воре
		g.hero.max_hp += 1
		g.hero.hp += 1
	if o["kind"] == "animal" and alt:
		_follow(g)
	var text := ""
	if ok is bool and not ok:
		text = String(o.get("fail", ""))
	elif not alt:
		text = String(o.get("done", ""))
	if text != "":
		g.lair_msg_t = 0.0
		g.den.pop(text, o["pos"] + Vector2(0, -120))
	_tell(g)


# ---------- рисование ----------

# живое поверх картинки: огонь, всходы, вещи на полке. at — низ клетки
static func draw_on(g, c: CanvasItem, lot: Dictionary, k: String, at: Vector2, id: String) -> void:
	var turn: int = g.Yard.Turns.of(lot, k)
	if turn != 0 and id in ["jug", "tahta", "dastarkhan", "sunduk", "divan", "divan_blue", "plant", "lantern", "cushion", "urn"]:      # повёрнуто
		g.Yard.Turns.draw(c, id, at, turn, Color(0.42, 0.42, 0.52) if lot.get("off", {}).has(k) else Color.WHITE)
		return
	match id:
		"horn":
			Art.flame(c, at + Vector2(0, -31), g.time, 1.0)
			for n in mini(g.Yard.have(g, "iron"), 5):
				Art.ingot(c, at + Vector2(-15 + n % 3 * 11, -2 - n / 3 * 5))
		"kazan":
			Art.flame(c, at + Vector2(0, -7), g.time, 0.7)
			Art.steam(c, at + Vector2(0, -36), g.time, 1.0 if not g.den.cook.is_empty() else 0.35)
			if g.den.cook.is_empty() or spot.distance_to(at) > 40.0:
				Art.ladle(c, at + Vector2(23, -46), at + Vector2(9, -28))
		"tandir":
			Art.flame(c, at + Vector2(0, -31), g.time + 3.0, 0.5)
		"bed":
			var b := bed(lot, k)
			Art.crop(c, at, b, g.Garden.seen(g, at, g._bed_state(b)), g.CROPS, int(b["watered"]) >= g.day_n, g.time, 2 if g.mode == "play" else -1)
		"rack":
			var o: Dictionary = g.den.kit_rack(g, at)
			var by_hand: bool = near.get("kind", "") == "kit"
			var set: Array = g.KIT_ORDER.filter(func(q): return q in g.kits_own).slice(0, 5)
			for i in set.size():
				Pix.weapon(c, g.WEAPONS[g.KITS[set[i]]["wid"]]["spr"], at + Vector2(-18 + i * 9, -9), -PI / 2.0 + (0.06 if i % 2 else -0.06), 2)
			if by_hand:
				var t: Texture2D = Pix.tex(g.WEAPONS[g.KITS[o["id"]]["wid"]]["spr"])
				var s := t.get_size() * 1.5
				c.draw_circle(at + Vector2(0, -86), 30.0, Color(1.0, 0.8, 0.45, 0.10))
				c.draw_texture_rect(t, Rect2((at + Vector2(-s.x * 0.5, -86 - s.y * 0.5 + sin(g.time * 2.2) * 2.0)).round(), s), false, Color.WHITE if o["id"] in g.kits_own else Color(0.75, 0.78, 0.9))
		"armor":
			var o: Dictionary = g.den.cloth_rack(g, at)
			var t: Texture2D = Pix.tex("c_" + String(o["id"]))
			var s := t.get_size() * 2.0
			c.draw_texture_rect(t, Rect2((at + Vector2(-s.x * 0.5, -64)).round(), s), false, Color.WHITE if o["id"] in g.clothes_own else Color(0.62, 0.66, 0.78))
			if o["worn"]:
				c.draw_rect(Rect2(at + Vector2(-13, -7), Vector2(26, 4)), Color("7ee0a0"))
		"master":
			var u: Dictionary = g.den.master(g, at)
			Pix.spr_center(c, "ic_" + String(u["id"]), at + Vector2(0, -62 - absf(sin(g.time * 2.0)) * 3.0), 3)
			if u["ready"]:
				g.Talents.star(c, at + Vector2(22, -84), 7.0)      # есть что взять
		"arable", "vine", "water", "cot", "orch", "byre": g.Yard.Land.draw_on(g, c, lot, k, at, id)
		"mirror": g.dress.draw(g, c, at)
		"gifts": g.Guide.draw_shelf(c, at)
		"jug": Pix.spr(c, "urn", at, 3)
		"tahta", "dastarkhan", "sunduk": Pix.spr(c, "f_" + id, at, 3)
		"divan", "divan_blue": Pix.spr(c, "divan", at, 3, 4 if id == "divan_blue" else 0)
		"plant", "lantern", "cushion", "urn": Pix.spr(c, id, at, 3, 0, false, Color(0.42, 0.42, 0.52) if lot.get("off", {}).has(k) else Color.WHITE)
		"trophy":
			var row := shelf(g, _order(lot, k, "trophy"))
			for i in row.size():
				var o := {"k": 0, "id": row[i][0], "st": int(g.museum.state.get(row[i][0], 0))}
				if o["st"] != 0:
					g.museum.draw_piece(g, c, row[i][2], at + Vector2(0, [-54, -31, -8][i]), o["st"], 0.62)


static func _crop(g, c: CanvasItem, lot: Dictionary, k: String, at: Vector2, part: int) -> void:
	if not lot["blocks"].has(k) or not Y(g).whole(lot, k):
		return
	var b := bed(lot, k)
	Art.crop(c, at, b, g.Garden.seen(g, at, g._bed_state(b)), g.CROPS, int(b["watered"]) >= g.day_n, g.time, part)


# ковёр расстелен: по нему ходят, на нём стоят
static func draw_floor(g, c: CanvasItem, lot: Dictionary) -> void:
	for k in lot["blocks"]:
		if g.mode == "play" and lot["blocks"][k][0] in ["bed", "arable"] and Y(g).whole(lot, k):
			_crop(g, c, lot, k, Y(g).foot(g, Y(g).cell(k)), 0)
		if lot["blocks"][k][0] == "kovyor" and Y(g).whole(lot, k):
			Masonry.rug(c, Y(g).foot(g, Y(g).cell(k)) + Vector2(0, -24), Vector2(144, 92), Color("903448"))


# звери загона среди людей: свои предметы на карте, чтобы вор проходил и перед ними, и за ними
static func extras(g, lot: Dictionary) -> Array:
	var out := []
	for k in lot["blocks"]:      # дальний ряд ростков: вор между рядами
		if lot["blocks"][k][0] in ["bed", "arable"] and Y(g).whole(lot, k):
			var at: Vector2 = Y(g).foot(g, Y(g).cell(k))
			out.append({"name": "block", "block": k, "id": "sprouts", "pos": at + Vector2(0, -26), "cols": [], "los": false, "kind": "deco", "taken": false, "t": 0.0, "label": "",
				"draw": func(cv, _q): _crop(g, cv, lot, k, at, 1)})
	for k in lot["blocks"]:
		if lot["blocks"][k][0] == "trough" and Y(g).whole(lot, k) and _order(lot, k, "trough") == 0 and g.net.yard.mine(g, lot):
			for i in 8:
				out.append({"name": "block", "block": k, "id": "beast", "pos": animal_at(g, lot, k, i), "cols": [], "los": false, "kind": "deco", "taken": false, "t": 0.0, "label": "",
					"draw": func(cv, q): _draw_beast(g, cv, lot, k, i, q)})
	return out + g.Herd.extras(g, lot)


static func _draw_beast(g, c: CanvasItem, lot: Dictionary, k: String, i: int, p: Dictionary) -> void:
	if i >= g.pen.size():
		return
	var at := animal_at(g, lot, k, i)
	p["pos"] = at
	g.den._draw_object(g, c, g.den.beast(g, i, at))


# поверх крыш: кольцо ковки, полоска готовки, подсказка, слова
static func draw_high(g, c: CanvasItem) -> void:
	var den = g.den
	if Y(g).Smelt.on():
		Y(g).Smelt.draw(g, c)
	elif not g.smithy.work.is_empty():
		g.smithy.draw_work(g, c, g.smithy.at + Vector2(0, 14))
	elif not den.cook.is_empty():
		den.draw_cook(g, c)
	elif not near.is_empty() and g.mode == "play" and not Y(g).building and g.Talk.on == null and not g.Meals.seated():
		var o: Dictionary = near.duplicate()
		o["up"] = {"exhibit": 86.0, "melt": 84.0, "bed_plot": 62.0, "animal": 104.0}.get(o["kind"], 66.0)
		den._draw_prompt(g, c, o)
	for p in den.pops:
		den._text(c, p["text"], p["pos"], 18, Color(1, 0.93, 0.7, clampf(p["t"], 0.0, 1.0)))
