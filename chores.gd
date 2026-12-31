extends RefCounted
# Шесть помощников по хозяйству. Все стоят в логове и работают от вала, сигналка от тока. Участок прямо над логовом, поэтому
# вода, корм и товар идут наверх трубой и подъёмником: нужна своя земля с тем, чему помогать (огород, хлев, лавка).
# pump поливалка: грядки политы каждый день, пока есть сила, до BEDS на одну. grindstone точило: тупое своё оружие и то, что в сундуке рядом.
# mill мельница: зерно с поля копится у неё и выходит вдвое больше муки. feeder кормушка: кормит хлев (монета за голову, как у кормушки во дворе)
# и собирает молоко, яйца и шерсть. lift подъёмник: вещи из сундука рядом или с ленты прямо на витрины своей лавки.
# siren сигналка: за заряд в кувшине прогоняет разбойников, а вору в лавке запирает дверь. Вора-хозяина и друга не держит.
const Depot := preload("res://depot.gd")
const EVERY := {"pump": 5.0, "grindstone": 4.0, "mill": 10.0, "feeder": 6.0, "lift": 3.0}
const TAKE := ["loot", "weapon", "food", "mat", "all"]
const BEDS := 12
const FLOUR := 2             # из одной меры зерна
const ZAP := 240.0           # столько заряда съедает прогнать разбойников
const RATTLE := 60.0         # а столько запереть дверь перед воришкой

static var grain := 0        # зерно у мельницы
static var ring := 0.0       # звенит
static var gave := {}        # что собрала кормушка и поднял подъёмник, пока вора не было


static func G():
	return load("res://gears.gd")


static func all(id: String) -> Array:
	var lot: Dictionary = G().U().lot
	return lot["blocks"].keys().filter(func(k): return lot["blocks"][k][0] == id and int(lot["blocks"][k][1]) > 0)


static func working(id: String) -> Array:
	return all(id).filter(func(k): return G().runs(k))


# силы и сцепки посчитаны на сейчас: сон перескакивает дни сразу
static func _fresh(g) -> void:
	if G().dirty:
		G().rebuild()
	G()._measure(g, 0.0)


# ---------- ход ----------

static func step(g, k: String, id: String, dt: float) -> void:
	var q: Dictionary = G().of(k)
	var ready := false
	match id:
		"pump": ready = not dry(g, g.day_n).is_empty()
		"grindstone": ready = not dull(g, k).is_empty()
		"mill": ready = grain > 0
		"feeder": ready = _feeds(g) or g.Herd.own.any(func(a): return a["ready"])
		"lift": ready = _ware(g, k, q) or q.has("load")
	q["busy"] = ready
	if not ready:
		q["t"] = 0.0
		return
	q["t"] = float(q.get("t", 0.0)) + dt
	if q["t"] < EVERY[id]:
		return
	q["t"] = 0.0
	match id:
		"pump": dry(g, g.day_n)[0]["watered"] = g.day_n
		"grindstone": _grind(dull(g, k))
		"mill":
			grain -= 1
			g.larder["un"] = int(g.larder.get("un", 0)) + FLOUR
			_tell("мука", FLOUR)
		"feeder": _serve(g, k, g.day_n)
		"lift": _raise(g, k, q)
	Depot._mark(g)


static func _tell(what: String, n: int) -> void:
	if G().out:
		gave[what] = int(gave.get(what, 0)) + n


# ---------- поливалка ----------

static func beds(g) -> Array:
	return g.Stead.beds(g).filter(func(b): return b["crop"] != "" and not b["rot"] and b["crop"] != "uzum")


static func dry(g, d: int) -> Array:
	return beds(g).filter(func(b): return int(b["watered"]) < d and (g.Orchard.stage(b) < 3 if g.Orchard.mine(b) else int(b["grow"]) < int(g.CROPS[b["crop"]]["days"])))


# день d прожит: что поливалки и кормушки успели, даже если вор проспал его весь
static func morning(g, d: int) -> void:
	if g.foreign or all("pump").is_empty() and all("feeder").is_empty():
		return
	_fresh(g)
	var left := BEDS * working("pump").size()
	for b in dry(g, d).slice(0, left):
		b["watered"] = d
	for k in working("feeder").slice(0, 1):
		if g.Herd.byre(g).is_empty():
			return
		for a in g.Herd.own:
			if int(a["fed"]) < d and g.bank > 0:
				g.bank -= 1
				a["fed"] = d


# ---------- точило ----------

# что точить: {w} своё, {it} вещь из сундука рядом. Оружие, что сейчас с вором в городе, до точила не достаёт
static func dull(g, k: String) -> Dictionary:
	for w in g.Mettle.blunt(g):
		if g.mode == "lair" and not G().out or w != g.Mettle.hand(g):
			return {"w": w}
	for b in Depot.boxes(g, k):
		for p in G().U().lot.get("boxes", {}).get(b, {}).values():
			if p["k"] == "weapon" and int(p["list"][0]["dur"]) < int(p["list"][0]["max"]):
				return {"it": p["list"][0]}
	return {}


static func _grind(q: Dictionary) -> void:
	if q.has("it"):
		q["it"]["dur"] = int(q["it"]["dur"]) + 1
		return
	var worn: Dictionary = load("res://mettle.gd").worn
	worn[q["w"]] = int(worn[q["w"]]) - 1
	if worn[q["w"]] <= 0:
		worn.erase(q["w"])


# ---------- мельница ----------

# сжали поле: с мельницей зерно едет к ней, без неё вор мелет сам, как раньше. Вернёт, что сказать
static func reaped(g, n: int) -> String:
	if all("mill").is_empty() or g.foreign:
		g.larder["un"] = int(g.larder.get("un", 0)) + n
		return "Сжал и смолол: муки +%d. Лежит в ларе." % n
	grain += n
	return "Сжал пшеницу: %d. Мельница в логове смелет в %d муки." % [n, n * FLOUR]


# мельницу разобрали: зерно вор домолол руками
static func gone(g, id: String) -> void:
	if id == "mill" and all("mill").size() <= 1 and grain > 0:
		g.larder["un"] = int(g.larder.get("un", 0)) + grain
		grain = 0


# ---------- кормушка ----------

static func _feeds(g) -> bool:
	return not g.Herd.byre(g).is_empty() and not g.Herd.hungry(g).is_empty() and g.bank > 0


static func _serve(g, k: String, d: int) -> void:
	for a in g.Herd.own:
		if a["ready"] and not g.Herd.Zoo.away(g, a):
			a["ready"] = false
			var q: Dictionary = g.Herd.KIND[a["kind"]]
			var list := []
			for i in int(q["n"]):
				list.append({"day": d, "age": 0.0})
			var p := {"k": "pouch", "id": "herb:" + String(q["give"]), "list": list}
			_tell(String(g.CROPS[q["give"]]["name"]).to_lower(), list.size())
			if not Depot.push(g, k, p):      # рядом яхчал — сразу туда, нет — в запасы
				Depot.home(g, p)
			return
	if _feeds(g):
		g.bank -= 1
		g.Herd.hungry(g)[0]["fed"] = d


# ---------- подъёмник ----------

static func shop(g) -> Dictionary:
	for lot in g.Yard.own(g):
		if g.Shop.stage(lot) > 0:
			return lot
	return {}


static func sells(g, p: Dictionary) -> bool:
	if String(p["id"]).begins_with("thing:"):      # мебель сам не увозит: её продают только своей рукой
		return false
	return Depot.Coffer._refuse(g, p) == ""


static func room(g) -> bool:
	var lot := shop(g)
	return not lot.is_empty() and lot["shop"]["goods"].size() <= g.Shop.FULL - Depot.BUNDLE


static func _find(g, k: String, want: String) -> Dictionary:
	for b in Depot.boxes(g, k):
		var box: Dictionary = G().U().lot.get("boxes", {}).get(b, {})
		for c in Depot._cells(box):
			if (want == "all" or Depot.cat(box[c]) == want) and sells(g, box[c]):
				return {"key": b, "box": box, "cell": c}
	return {}


static func _ware(g, k: String, q: Dictionary) -> bool:
	return room(g) and not _find(g, k, String(q.get("take", "loot"))).is_empty()


static func _raise(g, k: String, q: Dictionary) -> void:
	if not room(g):
		return
	var p := {}
	if q.has("load"):
		p = q["load"][0]
		q.erase("load")
	else:
		var at := _find(g, k, String(q.get("take", "loot")))
		if at.is_empty():
			return
		p = Depot.pull(at)
	_tell("в лавку", p["list"].size())
	while not p["list"].is_empty():
		var x: Dictionary = Depot.Coffer._ware(g, p, p["list"].pop_back())
		if p["k"] == "pouch":
			var n := 1
			while n < g.Wares.PACK and not p["list"].is_empty():
				p["list"].pop_back()
				n += 1
			x["n"] = n
		g.Shop.add(shop(g), x)


# с ленты: только то, что продаётся
static func accept(g, n: String, p: Dictionary) -> bool:
	var q: Dictionary = G().of(n)
	if q.has("load") or not sells(g, p) or not room(g):
		return false
	q["load"] = [p, 0.0]
	return true


# ---------- сигналка ----------

# есть ли сигналка с зарядом хотя бы n; spend — потратить
static func alert(g, n: float, spend := true) -> bool:
	if g.foreign:
		return false
	for k in all("siren"):
		var w: Dictionary = G().wire_of(k)
		if w.is_empty() or G().of(k).get("off", false):
			continue
		var have := 0.0
		for c in w["cells"]:
			if G().kind(c) == "jar":
				have += float(G().of(c).get("charge", 0.0))
		if have < n:
			continue
		if spend:
			w["charge"] = have
			G().pour(w, -n)
			ring = 4.0
		return true
	return false


# разбойники у ворот. true — ушли ни с чем
static func scare(g, lot: Dictionary) -> bool:
	if not alert(g, ZAP):
		return false
	g._sfx("bell", null, 0.0)
	g.Shop.note(g, lot, "сигналка прогнала разбойников")
	var s := "Сигналка подняла звон: дверь лавки заперта, разбойники ушли ни с чем."
	if g.mode == "lair":
		g._lair_say(s)
	else:
		g._say(s, 6.0)
	return true


# вернулся домой
static func news() -> String:
	if gave.is_empty():
		return ""
	var s := ", ".join(gave.keys().map(func(q): return "%s %d" % [q, gave[q]]))
	gave = {}
	return s


# ---------- под рукой ----------

static func object(g, k: String, id: String, o: Dictionary) -> void:
	var q: Dictionary = G().of(k)
	var runs: bool = G().runs(k)
	var land: bool = not g.Yard.own(g).is_empty()
	match id:
		"pump":
			var n := beds(g).size()
			if runs:
				o["info"] = ("огорода нет: купи землю, строитель поставит грядки" if n == 0 else ("все грядки политы: %d" % n if dry(g, g.day_n).is_empty() else "поливает, сухих ещё %d" % dry(g, g.day_n).size()))
		"grindstone":
			var w := dull(g, k)
			if runs and w.is_empty():
				o["info"] = "всё острое. Чужое оружие клади в сундук рядом"
			elif runs:
				var nm: String = String(g.WEAPONS[w["w"]]["name"]).to_lower() if w.has("w") else g.Svoe.low(g, w["it"]["id"], w["it"])
				o["info"] = "точит: %s, %s" % [nm, "%d из %d" % [g.Mettle.left(w["w"]), g.Mettle.life(w["w"])] if w.has("w") else "%d из %d" % [int(w["it"]["dur"]), int(w["it"]["max"])]]
		"mill":
			if runs:
				o["info"] = "мелет, зерна %d" % grain if grain > 0 else "нет зерна: сожни пшеницу на своём поле"
			o["info"] += " · муки в ларе %d" % int(g.larder.get("un", 0))
		"feeder":
			if runs:
				o["info"] = "хлева нет: его ставит строитель на участке" if g.Herd.byre(g).is_empty() else ("скотины нет, её продают на Базаре" if g.Herd.own.is_empty() else ("нечем платить за корм" if g.bank <= 0 and not g.Herd.hungry(g).is_empty() else "голов %d, голодных %d" % [g.Herd.own.size(), g.Herd.hungry(g).size()]))
		"lift":
			var take := String(q.get("take", "loot"))
			o["verb"] = "поднимать: " + Depot.word(take)
			o["alt"] = "назад"
			if runs:
				o["info"] = "лавки нет: купи землю у маклера" if shop(g).is_empty() else ("в лавке нет места" if not room(g) else ("везёт в лавку" if q.get("busy", false) else "такого в сундуке рядом нет"))
			o["act"] = func(): return Depot._pick(g, q, Depot.cycle(TAKE, take))
			o["alt_act"] = func(): return Depot._pick(g, q, Depot.cycle(TAKE, take, -1))
		"siren":
			var off: bool = q.get("off", false)
			o["verb"] = "включить сигналку" if off else "выключить сигналку"
			o["info"] = "молчит" if off else ("стережёт лавку" + ("" if not shop(g).is_empty() else ", а лавки пока нет") if alert(g, ZAP, false) else "мало заряда: подведи провод к кувшинам")
			o["act"] = func():
				q["off"] = not off
				g._sfx("ui_move", null, -6.0)
				g._save()
				return true
	if not land and id in ["pump", "feeder", "mill"] and not runs:
		o["info"] += " · нужен свой участок"
