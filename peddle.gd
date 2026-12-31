extends RefCounted
# Своё оружие на прилавок: то, что в руке, что в сумке и что стоит дома на стойке. Праща и клинки с вязью остаются у вора.
# Товар помнит "kit": снял с прилавка обратно, и оружие снова своё, с закалкой. Закалка уходит только вместе с покупателем.
const PAGE := 5
const NO := "Это оружие не продать"


static func good(g, wid: String) -> String:
	for id in g.GOODS:
		if g.GOODS[id]["kind"] == "weapon" and g.GOODS[id]["wid"] == wid:
			return id
	return ""


# домашнее оружие общее с хозяином города: гость его не продаёт
static func guest(g) -> bool:
	return g.net.den.on(g) and g.net.guest()


# всё, что можно продать: {name, wid, from, i}
static func list(g) -> Array:
	var h = g.hero
	var out := []
	if h.weapon != null and not g.Javelin.bare(h) and good(g, h.weapon["id"]) != "":
		out.append({"name": g.Svoe.name_of(g, h.weapon["id"], h.weapon), "wid": h.weapon["id"], "from": "hand", "note": "в руке"})
	for i in h.inv.size():
		if h.inv[i]["k"] == "weapon" and good(g, h.inv[i]["id"]) != "":
			out.append({"name": g.Svoe.name_of(g, h.inv[i]["id"], h.inv[i]), "wid": h.inv[i]["id"], "from": "inv", "i": i, "note": "в сумке"})
	if not guest(g):
		for id in g.kits_own:
			if id != "sling" and good(g, g.KITS[id]["wid"]) != "":
				out.append({"name": g.KITS[id]["name"], "wid": g.KITS[id]["wid"], "from": "kit", "kit": id, "note": "из логова"})
	return out


# забрать у вора. Пусто — не отдаст
static func take(g, e: Dictionary) -> Dictionary:
	var h = g.hero
	match e["from"]:
		"hand":
			if h.weapon == null or g.Javelin.bare(h):
				return {}
			var it: Dictionary = h.weapon.duplicate(true)
			it["k"] = "weapon"
			h.weapon = null
			_still(h)
			return it
		"inv":
			var it: Dictionary = h.inv[e["i"]]
			h.inv.remove_at(e["i"])
			g._carry_release(it)
			return it
		"kit":
			var id: String = e["kit"]
			if id == "sling" or guest(g) or not id in g.kits_own:
				return {}
			g.kits_own.erase(id)
			if not "sling" in g.kits_own:
				g.kits_own.append("sling")
			if g.kit == id:
				g.kit = "sling"
				_still(h)
			return {"k": "weapon", "id": g.KITS[id]["wid"], "dur": 1, "max": 1, "src": "", "kit": id}
	return {}


# начатый замах не достанется другому оружию
static func _still(h) -> void:
	h.charge = 0.0
	h.primed = false
	h.atk_t = 0.0
	h.atk_hit = true


# снял с прилавка: своё снова своё
static func back(g, it: Dictionary) -> void:
	var id: String = it["kit"]
	if id in g.kits_own:      # успел купить такое же: старое ушло за деньги
		g.hero.coins += int(g.GOODS[good(g, it["id"])]["price"])
	else:
		g.kits_own.append(id)
		g.Mettle.mend(g.KITS[id]["wid"])


# купили: закалка ушла с оружием, руны из него возвращаются
static func sold(g, x: Dictionary) -> void:
	var id := String(x.get("kit", ""))
	if id == "" or id in g.kits_own:
		return
	for r in g.runes.inside(id):
		g.runes.bag[r] = int(g.runes.bag.get(r, 0)) + 1
	g.runes.arms.erase(id)
	g.smithy.temper.erase(id)
	g.Mettle.Made.arms.erase(g.KITS[id]["wid"])


static func ware(g, it: Dictionary) -> Dictionary:
	var x: Dictionary = g.Shop.ware(g, good(g, it["id"]), String(it.get("src", "")).begins_with("stall:"))
	x["w"] = {"dur": it["dur"], "max": it.get("max", it["dur"]), "src": it.get("src", "")}
	if it.has("kit"):
		x["kit"] = it["kit"]
	return x


static func put(g, lot: Dictionary, e: Dictionary) -> bool:
	if lot["shop"]["goods"].size() >= g.Shop.FULL:
		return false
	var it := take(g, e)
	if it.is_empty():
		return false
	var x := ware(g, it)
	g.Shop.add(lot, x)
	if g.Shop.slot_of(lot, x["id"]) == "" and g.Shop.vacant(lot) != "":      # есть свободный прилавок — сразу на него
		g.Shop.show(lot, g.Shop.vacant(lot), x["id"])
	g._sfx("gear", null, -4.0)
	g._save()
	return true


# разговор у прилавка: щёлкнул по оружию, оно на витрине
static func page(g, lot: Dictionary, back_to: Callable, from := 0, line := "") -> Dictionary:
	var all := list(g)
	from = 0 if from >= all.size() else from
	var opts := []
	for e in all.slice(from, from + PAGE):
		var cost: int = g.Shop.usual(g, lot, {"id": good(g, e["wid"])})
		opts.append({"t": "%s, %s" % [e["name"], e["note"]], "sub": "%d" % cost, "act": func():
			var ok := put(g, lot, e)
			return page(g, lot, back_to, from, ("%s на прилавке. Передумал: сними у самого прилавка." if g.Shop.slot_of(lot, good(g, e["wid"])) != "" else "%s в запасе лавки: свободных прилавков нет.") % e["name"] if ok else "Склад полон.")})
	if all.size() > PAGE:
		opts.append({"t": "Ещё оружие", "sub": "%d" % all.size(), "act": func(): return page(g, lot, back_to, from + PAGE)})
	opts.append({"t": "Назад", "act": back_to})
	if line == "":
		line = "Что выставить? Деньги придут в кассу, когда купят." if not all.is_empty() else "Продавать нечего: праща не в счёт."
	return {"line": line, "opts": opts}
