extends RefCounted
# Автосклад: загрузчик берёт вещи из сундука и кладёт на ленту, сортировщик разводит их по сторонам, выгрузчик убирает в другой сундук.
# По ленте едут узелки: {k, id, list, fresh} — та же стопка, что лежит в сундуке (coffer.gd), не больше BUNDLE штук. Поэтому
# износ, свежесть, метка краденого и порча едут вместе с вещью. Узелок всегда ровно в одном месте: в сундуке, на ленте или в руке выгрузчика.
# Сундук, который вор сейчас открыл, механизмы не трогают. Разобрал ленту с грузом — груз вернулся домой.
const Coffer := preload("res://coffer.gd")
const Pix := preload("res://pix.gd")
const BUNDLE := 8
const ARM := 2.4             # так часто загрузчик берёт узелок
const LAY := 0.9             # столько выгрузчик кладёт
const MATS := preload("res://pouch.gd").MATS
# что бывает: метка, слово, картинка
const CATS := {"food": "еда", "bad": "порченое", "weapon": "оружие", "mat": "ресурсы", "ore": "руда", "seed": "семена", "thing": "мебель и детали", "loot": "добыча"}
const TAKE := ["all", "food", "bad", "weapon", "mat", "ore", "seed", "thing", "loot"]                   # что берёт загрузчик
const SIDE := ["rest", "food", "bad", "weapon", "mat", "ore", "seed", "thing", "loot", "shut"]          # что пускает сторона сортировщика
const WORDS := {"all": "всё подряд", "rest": "всё остальное", "shut": "закрыто"}


static func G():
	return load("res://gears.gd")


static func U():
	return load("res://burrow.gd")


static func word(cat: String) -> String:
	return WORDS.get(cat, CATS.get(cat, ""))


# ---------- узелок ----------

static func raw(r: String, n := 1, fresh := true) -> Dictionary:
	var list := []
	for i in n:
		list.append({})
	return {"k": "pouch", "id": "mat:" + r, "list": list, "fresh": fresh}


static func cat(p: Dictionary) -> String:
	match p["k"]:
		"weapon": return "weapon"
		"food": return "bad" if p["list"].any(func(it): return it.get("bad", false)) else "food"
		"loot": return "loot"
	var id := String(p["id"])
	match id.get_slice(":", 0):
		"mat": return "ore" if load("res://ore.gd").is_ore(id.substr(4)) else "mat"
		"sap", "seed", "crop": return "seed"
		"thing": return "thing"
	return "mat" if id == "herb:jun" else "food"


# из сохранения. Раньше по ленте ехали только слова: "wood"
static func clean(p) -> Dictionary:
	if p is String:
		return raw(p) if p in MATS else {}
	if not p is Dictionary:
		return {}
	var box: Dictionary = Coffer.clean({"@trunk": {"0": p}}, {}).get("@trunk", {}).get("0", {})
	if not box.is_empty() and p.get("fresh", false) is bool and p.get("fresh", false):
		box["fresh"] = true
	return box


static func title(g, p: Dictionary) -> String:
	var n: int = p["list"].size()
	return String(Coffer.name_of(g, p)).to_lower() + (" %d" % n if n > 1 else "")


# ---------- сундуки рядом ----------

static func busy(g, k: String) -> bool:
	return g.pause.open == "box" and not Coffer.lot.is_empty() and Coffer.lot.get("id", "") == "lair" and k in [Coffer.at, Coffer.at2]


# ящики всех сундуков по соседству, у большого сундука оба
static func boxes(g, k: String) -> Array:
	var u = U()
	var out := []
	for d: Vector2i in G().DIRS:
		var n: String = u.key(u.cell(k) + d)
		var b: Array = u.lot["blocks"].get(n, ["", 0])
		if not b[0] in u.Furnish.CHESTS or int(b[1]) <= 0:
			continue
		var two: Array = Coffer.pair(u.lot, n)
		for q in two if not two.is_empty() else [n]:
			if not q in out and not busy(g, q):
				out.append(q)
	return out


static func _cells(box: Dictionary) -> Array:
	var out := box.keys()
	out.sort_custom(func(a, b): return int(a) < int(b))
	return out


# следующий узелок по вкусу: {box, cell}
static func find(g, k: String, want: String) -> Dictionary:
	for b in boxes(g, k):
		var box: Dictionary = U().lot.get("boxes", {}).get(b, {})
		for c in _cells(box):
			if want == "all" or cat(box[c]) == want:
				return {"key": b, "box": box, "cell": c}
	return {}


static func pull(at: Dictionary) -> Dictionary:
	var p: Dictionary = at["box"][at["cell"]]
	var out := {"k": p["k"], "id": p["id"], "list": []}
	while out["list"].size() < BUNDLE and not p["list"].is_empty():
		out["list"].append(p["list"].pop_front())
	if p["list"].is_empty():
		at["box"].erase(at["cell"])
		if at["box"].is_empty():
			U().lot["boxes"].erase(at["key"])
	return out


static func suits(b: String, p: Dictionary) -> bool:
	return U().lot["blocks"].get(b, [""])[0] != "yaxchal" or p["k"] == "food" or String(p["id"]).begins_with("herb:")


# по одной в ящик: к таким же, потом в пустую ячейку. true — всё легло. Что не влезло, остаётся в узелке
static func fill(box: Dictionary, p: Dictionary) -> bool:
	var top: int = Coffer.top_of(p["k"])
	while not p["list"].is_empty():
		var it: Dictionary = p["list"][0]
		var to := ""
		for i in Coffer.PAGE:
			var there: Dictionary = box.get(str(i), {})
			if there.is_empty():
				if to == "":
					to = str(i)
			elif p["k"] != "weapon" and there["k"] == p["k"] and there["id"] == p["id"] and there["list"].size() < top \
					and bool(there["list"][0].get("bad", false)) == bool(it.get("bad", false)):
				to = str(i)
				break
		if to == "":
			return false
		if not box.has(to):
			box[to] = {"k": p["k"], "id": p["id"], "list": []}
		box[to]["list"].append(p["list"].pop_front())
	return true


static func push(g, k: String, p: Dictionary) -> bool:
	var u = U()
	for b in boxes(g, k):
		if not suits(b, p):
			continue
		if not u.lot.has("boxes"):
			u.lot["boxes"] = {}
		var box: Dictionary = u.lot["boxes"].get(b, {})
		var done := fill(box, p)
		if not box.is_empty():
			u.lot["boxes"][b] = box
		if done:
			return true
	return false


# приёмный ларь: материал на склад, остальное в сундучок у входа
static func stash(g, p: Dictionary) -> bool:
	var u = U()
	var id := String(p["id"])
	if id.begins_with("mat:"):
		g.Pouch._store(g, id.substr(4), g.Pouch.store(g, id.substr(4)) + p["list"].size())
		p["list"].clear()
		return true
	if busy(g, g.Pouch.TRUNK):
		return false
	if not u.lot.has("boxes"):
		u.lot["boxes"] = {}
	var box: Dictionary = u.lot["boxes"].get(g.Pouch.TRUNK, {})
	var done := fill(box, p)
	if not box.is_empty():
		u.lot["boxes"][g.Pouch.TRUNK] = box
	return done


# ленту разобрали: груз вернулся вору. Всегда находит место
static func home(g, p: Dictionary) -> void:
	if p.is_empty() or p["list"].is_empty():
		return
	if p["k"] == "pouch" and not String(p["id"]).begins_with("mat:"):
		for it in p["list"]:
			g.Pouch.give(g, p["id"], it, true)
		return
	if not stash(g, p):
		Coffer._to_bag(g, p, true)


# ---------- ход ----------

# отдать узелок соседу n; d — куда едет. true — тот взял
static func accept(g, n: String, p: Dictionary, d: Vector2i) -> bool:
	var gg = G()
	var q: Dictionary = gg.of(n)
	match gg.kind(n):
		"belt":
			return gg.way(n) != -d and gg._board(n, p)
		"sorter":
			if q.has("load"):
				return false
			q["load"] = [p, 0.0]
			q["from"] = gg.DIRS.find(-d)
			return true
		"unloader":
			if q.has("load"):
				return false
			q["load"] = [p, 0.0]
			return true
		"lift":
			return gg.Chores.accept(g, n, p)
		"bunker":
			return gg.store_load(g, n, p)
		"press", "furnace":
			return gg.Foundry.accept(g, n, p)
		"stop":
			return gg.Rails.accept(n, p)
	return false


static func room(n: String, d: Vector2i) -> bool:
	var gg = G()
	var q: Dictionary = gg.of(n)
	match gg.kind(n):
		"belt": return gg.way(n) != -d and gg._free(q)
		"sorter": return not q.has("load")
		"stop": return gg.Rails.can_take(n)
	return false


static func load_up(g, k: String, dt: float) -> void:
	var gg = G()
	var q: Dictionary = gg.of(k)
	q["t"] = minf(ARM, float(q.get("t", 0.0)) + dt)
	q["busy"] = false
	var at := find(g, k, String(q.get("take", "all")))
	if at.is_empty():
		return
	for d: Vector2i in gg.DIRS:
		var n: String = gg.key(gg.cell(k) + d)
		if room(n, d):
			q["busy"] = true
			if q["t"] >= ARM:
				q["t"] = 0.0
				var p := pull(at)
				if not accept(g, n, p, d):
					home(g, p)
				_mark(g)
			return


static func unload(g, k: String, dt: float) -> void:
	var q: Dictionary = G().of(k)
	q["busy"] = q.has("load")
	if not q.has("load"):
		return
	q["load"][1] = minf(1.0, float(q["load"][1]) + dt / LAY)
	if q["load"][1] < 1.0:
		return
	var n: int = q["load"][0]["list"].size()
	var done := push(g, k, q["load"][0])
	G().count_load(g, q["load"][0], n - q["load"][0]["list"].size())
	if done:
		q.erase("load")
		_mark(g)
	else:
		q["busy"] = false


static func sides(q: Dictionary) -> Array:
	var s: Array = q.get("sides", [])
	return s if s.size() == 4 else ["rest", "rest", "rest", "rest"]


# куда сортировщик отдаёт такой узелок: сперва стороны с его словом, если их нет — «всё остальное»
static func routes(k: String, p: Dictionary) -> Array:
	var gg = G()
	var q: Dictionary = gg.of(k)
	var s := sides(q)
	var exits := [0, 1, 2, 3].filter(func(i):
		var n: String = gg.key(gg.cell(k) + gg.DIRS[i])
		return i != int(q.get("from", -1)) and (gg.kind(n) == "belt" and gg.way(n) != -gg.DIRS[i] or gg.kind(n) in ["unloader", "bunker", "sorter", "press", "furnace", "stop", "lift"]))
	var mine: Array = exits.filter(func(i): return s[i] == cat(p))
	return mine if not mine.is_empty() else exits.filter(func(i): return s[i] == "rest")


static func sort(g, k: String, dt: float) -> void:
	var gg = G()
	var q: Dictionary = gg.of(k)
	q["busy"] = q.has("load")
	if not q.has("load"):
		return
	q["load"][1] = minf(1.0, float(q["load"][1]) + dt / gg.RIDE)
	if q["load"][1] < 1.0:
		return
	var to := routes(k, q["load"][0])
	var next := int(q.get("turn", 0))
	for i in to.size():      # по очереди, если дорог несколько
		var d: int = to[(next + i) % to.size()]
		if accept(g, gg.key(gg.cell(k) + gg.DIRS[d]), q["load"][0], gg.DIRS[d]):
			q["way"] = d
			q["turn"] = (next + i + 1) % to.size()
			q.erase("load")
			return
	q["busy"] = false


static func _mark(g) -> void:
	if g.mode == "lair":
		U().dirty = maxf(U().dirty, 2.0)      # переложил — скоро запишем


# всё, что сейчас в пути в клетке
static func loads(q: Dictionary) -> Array:
	var out := []
	for it in q.get("ride", []):
		out.append(it[0])
	if q.has("load"):
		out.append(q["load"][0])
	if q.has("done"):      # готовое в большом казане
		out.append(q["done"])
	return out


# прошёл день: еда в пути стареет, как в сундуке
static func older(g, d: int, lost: Dictionary) -> void:
	var st: Dictionary = G().st
	for k in st:
		var q: Dictionary = st[k]
		for p in loads(q):
			_age(g, p, d, lost)
		if q.has("done") and q["done"]["list"].is_empty():
			q.erase("done")
		if q.has("ride"):
			q["ride"] = q["ride"].filter(func(it): return not it[0]["list"].is_empty())
		if q.has("load") and q["load"][0]["list"].is_empty():
			q.erase("load")
	for w in G().Rails.carts:
		for p in w["cargo"]:
			_age(g, p, d, lost)
		w["cargo"] = w["cargo"].filter(func(p): return not p["list"].is_empty())


static func _age(g, p: Dictionary, d: int, lost: Dictionary) -> void:
	var box := {"0": p}
	g.Cellar._box(g, box, d, false, lost)
	for c in box:
		if c != "0":
			p["list"].append_array(box[c]["list"])
	if not box.has("0"):
		p["list"] = []


# ---------- под рукой ----------

static func cycle(list: Array, now: String, by := 1) -> String:
	return list[posmod(list.find(now) + by, list.size())]


static func object(g, k: String, id: String, o: Dictionary) -> void:
	var q: Dictionary = G().of(k)
	var runs: bool = G().runs(k)
	var near := not boxes(g, k).is_empty()
	match id:
		"loader":
			var take := String(q.get("take", "all"))
			o["verb"] = "брать: " + word(take)
			o["alt"] = "назад"
			if runs:
				o["info"] = "поставь вплотную к сундуку" if not near else ("ленты рядом нет или она полна" if not find(g, k, take).is_empty() and not q.get("busy", false) else ("в сундуке такого нет" if find(g, k, take).is_empty() else "кладёт из сундука на ленту"))
			o["act"] = func(): return _pick(g, q, cycle(TAKE, take))
			o["alt_act"] = func(): return _pick(g, q, cycle(TAKE, take, -1))
		"unloader":
			o["verb"] = "выгрузчик"
			if runs:
				o["info"] = "поставь вплотную к сундуку" if not near else ("ждёт ленту" if not q.has("load") else ("кладёт: " if q.get("busy", false) else "не лезет, места нет: ") + title(g, q["load"][0]))
		"sorter":
			o["verb"] = "выбрать, что куда"
			if q.has("load") and not q.get("busy", false):
				o["info"] = "не знает, куда: " + title(g, q["load"][0]) if routes(k, q["load"][0]).is_empty() else "там полно: " + title(g, q["load"][0])
			o["act"] = func():
				window(g, k)
				return true


static func _pick(g, q: Dictionary, take: String) -> bool:
	q["take"] = take
	q["t"] = 0.0
	g._sfx("gear", null, -6.0)
	g._save()
	return true


# ---------- окно сортировщика: он сам посередине, вокруг четыре стороны ----------

const BOX := Rect2(330, 96, 620, 520)
const WAYS := ["вправо", "вниз", "влево", "вверх"]


static func _card(i: int) -> Rect2:
	var m := BOX.get_center() + Vector2(0, 22)
	return Rect2(m + [Vector2(96, -46), Vector2(-90, 84), Vector2(-276, -46), Vector2(-90, -176)][i], Vector2(180, 92))


static func window(g, k: String) -> void:
	var opts := []
	for i in 4:
		opts.append({"t": WAYS[i], "act": func():
			var q: Dictionary = G().of(k)
			var s := sides(q).duplicate()
			s[i] = cycle(SIDE, s[i], -1 if Input.is_key_pressed(KEY_SHIFT) else 1)
			q["sides"] = s
			g._save()
			return "+"})
	opts.append({"t": "Готово", "act": func(): return ""})
	g.Talk.open(g, null, "Сортировщик", "sorter", "", opts)
	var rows := [0, 1, 2, 3].map(func(i): return _card(i))
	rows.append(Rect2(BOX.end.x - 170, BOX.end.y - 52, 148, 36))
	g.Talk.on["rows"] = rows
	g.Talk.on["paint"] = func(c, f): _paint(g, c, f, k)


static func _paint(g, c: CanvasItem, f: Font, k: String) -> void:
	var gg = G()
	g.Talk.Frame.panel(c, BOX, 1.1)
	c.draw_string(f, BOX.position + Vector2(0, 34), "СОРТИРОВЩИК", HORIZONTAL_ALIGNMENT_CENTER, BOX.size.x, 22, Color("ffe08a"))
	c.draw_string(f, BOX.position + Vector2(24, BOX.size.y - 28), "Щёлкни по стороне и выбери, что туда везти", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("cfe0f0"))
	var s := sides(gg.of(k))
	var m := BOX.get_center() + Vector2(0, 22)
	for i in 4:
		var d := Vector2(gg.DIRS[i])
		var n: String = gg.key(gg.cell(k) + gg.DIRS[i])
		var inn: bool = gg.kind(n) == "belt" and gg.way(n) == -gg.DIRS[i]
		var exit: bool = not inn and gg.kind(n) in ["belt", "unloader", "bunker", "sorter", "press", "furnace", "stop", "lift"]
		var col := Color("8fe0a0") if inn else (Color("ffe08a") if exit and s[i] != "shut" else Color("6a6460"))
		var a := m + d * 46.0
		var b := m + d * (84.0 if i % 2 == 0 else 72.0)
		if inn:
			var z := a
			a = b
			b = z
		c.draw_line(a, b, col, 5.0)
		var v := (b - a).normalized()
		c.draw_colored_polygon(PackedVector2Array([b + v * 9.0, b + v.orthogonal() * 9.0, b - v.orthogonal() * 9.0]), col)
		var r := _card(i)
		var lit: bool = int(g.Talk.on["sel"]) == i
		c.draw_rect(r, Color("33464a") if lit else Color("26343a"))
		c.draw_rect(r, Color("ffe08a") if lit else Color("6e4521"), false, 2.0)
		c.draw_string(f, r.position + Vector2(0, 22), WAYS[i] + (": отсюда везут" if inn else ("" if exit else ": пусто")), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color("9fb4bc"))
		if not inn:
			mark(g, c, s[i], r.position + Vector2(r.size.x * 0.5, 45))
		c.draw_string(f, r.position + Vector2(0, 82), "вход" if inn else word(s[i]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, Color("fff4d8"))
	gg.Art.stand(g, c, k, m + Vector2(0, 30), "sorter")
	var ok: Rect2 = g.Talk.on["rows"][4]
	c.draw_rect(ok, Color("6e4521") if int(g.Talk.on["sel"]) != 4 else Color("a06a34"))
	c.draw_string(f, ok.position + Vector2(0, 25), "Готово", HORIZONTAL_ALIGNMENT_CENTER, ok.size.x, 17, Color("fff4d8"))


# значок рода вещей
static func mark(g, c: CanvasItem, what: String, p: Vector2) -> void:
	match what:
		"food": Pix.spr_center(c, g.GOODS["non"]["spr"], p, 2)
		"bad":
			Pix.spr_center(c, g.GOODS["non"]["spr"], p, 2)
			c.draw_circle(p, 13.0, Color(0.3, 0.6, 0.2, 0.5))
		"weapon": c.draw_line(p + Vector2(-13, 9), p + Vector2(5, -5), Color("7a4a2c"), 5.0); c.draw_line(p + Vector2(-5, 3), p + Vector2(14, -11), Color("cfd8e4"), 5.0)
		"mat":
			for i in 3:
				G().Art._chunk(c, p + Vector2(-14 + i * 14, 2 - i % 2 * 6), ["wood", "stone", "iron"][i])
		"ore":
			for i in 3:
				G().Art._chunk(c, p + Vector2(-14 + i * 14, 2 - i % 2 * 6), ["ore", "pure", "ore_cu"][i])
		"seed": Pix.spr_center(c, "s_sabzi", p, 2)
		"thing": c.draw_rect(Rect2(p + Vector2(-13, -4), Vector2(26, 6)), Color("b87a48")); c.draw_rect(Rect2(p + Vector2(-11, 2), Vector2(4, 9)), Color("8a5434")); c.draw_rect(Rect2(p + Vector2(7, 2), Vector2(4, 9)), Color("8a5434"))
		"loot": Pix.spr_center(c, g.GOODS["suzani"]["spr"], p, 2)
		"shut": c.draw_line(p + Vector2(-9, -9), p + Vector2(9, 9), Color("d06050"), 4.0); c.draw_line(p + Vector2(9, -9), p + Vector2(-9, 9), Color("d06050"), 4.0)
		_:
			for i in 3:
				c.draw_circle(p + Vector2(-12 + i * 12, 0), 3.5, Color("e8d8b0"))
