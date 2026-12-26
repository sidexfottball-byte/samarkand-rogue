extends RefCounted
# Окно с двумя сетками: сверху сундук или прилавок, снизу сумка. Вещь берут мышью и кладут, куда хочется.
# ЛКМ берёт стопку и кладёт её, ПКМ берёт половину и кладёт по одной, Shift+ЛКМ перекидывает на другую сторону.
# Сундук двора и сундук логова помнят свои ячейки: lot["boxes"][клетка] = {"номер ячейки": {k, id, list}}.
# На прилавке у каждой вещи своя цена: − и + на ценнике или колёсико над витриной. Не тронул цену — идёт обычная.
const Pix := preload("res://pix.gd")
const Shop := preload("res://shop.gd")
const Counter := preload("res://counter.gd")     # вид прилавка
const SIDE := 8
const ROWS := 3
const PAGE := SIDE * ROWS
const STACK := 128
const BOX := Rect2(176, 62, 928, 596)
const TOP := Vector2(206, 150)
const LOW := Vector2(206, 424)
const INFO := Rect2(846, 150, 230, 484)
const STEP := Vector2(78, 74)
const CELL := Vector2(70, 66)
# два сундука рядом — один большой: 48 ячеек, у каждой половины свой ящик, поэтому разъехались — и ничего не потерялось
const WIDE := 12
const BOX2 := Rect2(40, 54, 1200, 612)
const TOP2 := Vector2(66, 138)
const LOW2 := Vector2(66, 462)
const INFO2 := Rect2(984, 138, 232, 502)
const STEP2 := Vector2(75, 70)
const PAIRS := ["sunduk", "chest_blue", "chest_iron"]      # эти срастаются между собой, шкаф только со шкафом
const DEAREST := 5               # во столько раз дороже обычного ещё можно просить

static var lot := {}
static var at := ""              # клетка сундука, у прилавка пусто
static var at2 := ""             # вторая половина большого сундука
static var shop := false
static var held := {}            # что в руке: {k, id, list}
static var home := true          # откуда взял: true — из сумки
static var from := Vector2.ZERO
static var cell0 := -1
static var dragging := false
static var sel := -1             # чья цена справа
static var page := 0
static var low_page := 0
static var wheel := 0
static var grab := []            # прилавок: на что нажали, пока не потащили
static var hold := []            # держат − или +: [вещь, в какую сторону]
static var hold_t := 0.0
static var held_n := 0
static var sprinkle := []        # ведут правой: по одной в каждую ячейку, здесь последняя
static var note := ""
static var note_t := 0.0
static var t := 0.0


static func open(g, where: Dictionary, k: String) -> void:
	lot = where
	at = k
	shop = k == ""
	at2 = ""
	var two := pair(lot, k) if not shop else []
	if not two.is_empty():
		at = two[0]
		at2 = two[1]
		k = at
	held = {}
	grab = []
	hold = []
	dragging = false
	sel = -1
	page = 0
	low_page = 0
	wheel = 0
	note = ""
	t = 0.0
	if not shop and not lot.has("boxes"):
		lot["boxes"] = {}
	if not shop and not lot["boxes"].has(k):
		lot["boxes"][k] = {}
	if at2 != "" and not lot["boxes"].has(at2):
		lot["boxes"][at2] = {}
	if k == "@trunk":
		g.Pouch.spill(g, lot["boxes"][k])      # склад логова лежит здесь стопками
	g.pause.open = "box"
	g._sfx("chest", null, -6.0)


# закрыли любым путём: из руки вещь возвращается, откуда взяли
static func shut(g) -> void:
	if lot.is_empty():
		return
	if not held.is_empty():
		if home:
			_to_bag(g, held, true)
		elif not _toss(g, held):
			_to_bag(g, held, true)
	held = {}
	if at == "@trunk":
		g.Pouch.gather(g, lot["boxes"].get(at, {}))
	for k in [at, at2]:
		if not shop and lot["boxes"].get(k, {}).is_empty():
			lot["boxes"].erase(k)
	at2 = ""
	lot = {}
	g._sfx("lid", null, -8.0)
	g._save()


# соседи в ряду: [левая клетка, правая] или пусто. Три подряд — пара и один
static func pair(where: Dictionary, k: String) -> Array:
	var blocks: Dictionary = where.get("blocks", {})
	if not blocks.has(k) or _kin(blocks, k) == "":
		return []
	var x := int(k.get_slice(",", 0))
	var y := int(k.get_slice(",", 1))
	var x0 := x
	while _kin(blocks, "%d,%d" % [x0 - 1, y]) == _kin(blocks, k):
		x0 -= 1
	var left := x - (x - x0) % 2
	var right := "%d,%d" % [left + 1, y]
	return ["%d,%d" % [left, y], right] if _kin(blocks, right) == _kin(blocks, k) else []


# это ледник (cellar.gd)
static func iced() -> bool:
	return not shop and lot.get("blocks", {}).get(at, [""])[0] == "yaxchal"


static func _kin(blocks: Dictionary, k: String) -> String:
	var b: Array = blocks.get(k, ["", 0])
	if int(b[1]) <= 0:
		return ""
	return "chest" if b[0] in PAIRS else ("cupboard" if b[0] == "cupboard" else "")


# сколько вещей внутри, в большом — в обеих половинах
static func inside(where: Dictionary, k: String) -> int:
	var two := pair(where, k)
	var n := 0
	for q in two if not two.is_empty() else [k]:
		for p in where.get("boxes", {}).get(q, {}).values():
			n += p["list"].size()
	return n


# ячейка окна: чей ящик и какой в нём номер
static func _half(i: int) -> Array:
	return [at2, str(i - PAGE)] if at2 != "" and i >= PAGE else [at, str(i)]


static func size() -> int:
	return PAGE * 2 if at2 != "" else PAGE


static func say(s: String) -> void:
	note = s
	note_t = 3.0


# ---------- сохранение ----------

static func clean(d, blocks: Dictionary) -> Dictionary:
	var out := {}
	var game = load("res://game.gd")
	if not d is Dictionary:
		return out
	for k in d:
		if not d[k] is Dictionary or str(k) != "@trunk" and (not blocks.has(str(k)) or not blocks[str(k)][0] in ["chest", "sunduk", "cupboard", "chest_blue", "chest_iron", "yaxchal"]):
			continue
		var box := {}
		for n in d[k]:
			var p = d[k][n]
			if not str(n).is_valid_int() or int(str(n)) < 0 or int(str(n)) >= PAGE or not p is Dictionary or not p.get("list") is Array:
				continue
			var kind := str(p.get("k", ""))
			var id := str(p.get("id", ""))
			if not (kind == "weapon" and game.WEAPONS.has(id) or kind in ["food", "loot"] and game.GOODS.has(id) or kind == "pouch" and game.Pouch.valid(id)):
				continue
			var list := []
			for it in p["list"].slice(0, top_of(kind)):
				if it is Dictionary:
					list.append(_item(kind, id, it, game))
			if not list.is_empty():
				box[str(int(str(n)))] = {"k": kind, "id": id, "list": list}
		if not box.is_empty():
			out[str(k)] = box
	return out


static func _item(kind: String, id: String, it: Dictionary, game) -> Dictionary:
	match kind:
		"pouch":
			var herb := {"day": int(it["day"])} if it.has("day") else {}
			if it.get("age") is float:
				herb["age"] = float(it["age"])
			if it.get("hot", false) is bool and it.get("hot", false):      # краденая мебель
				herb["hot"] = true
			return herb
		"weapon":
			var top := maxi(1, int(it.get("max", game.WEAPONS[id]["max"])))
			return {"k": "weapon", "id": id, "dur": clampi(int(it.get("dur", top)), 0, 9999), "max": top, "src": str(it.get("src", ""))}
		"food":
			var meal := {"k": "food", "id": id, "bad": bool(it.get("bad", false))}
			if it.get("age") is float:
				meal["age"] = float(it["age"])
			return meal
	var out := {"id": id, "from": str(it.get("from", ""))}
	if it.get("ware") is Dictionary:
		var w: Array = Shop._goods([it["ware"]])
		if not w.is_empty():
			out["ware"] = w[0]
	return out


# сколько штук в одной ячейке
static func top_of(kind: String) -> int:
	return 1 if kind == "weapon" else (999 if kind == "pouch" else STACK)


# в сундуке что-то лежит: такой не разбирают
static func full(where: Dictionary, k: String) -> bool:
	return not where.get("boxes", {}).get(k, {}).is_empty()


# сундук сломали: половина вещей пропала, остальное ждёт починки
static func looted(where: Dictionary, k: String) -> int:
	var box: Dictionary = where.get("boxes", {}).get(k, {})
	var gone := 0
	for n in box.keys():
		if randf() < 0.5:
			gone += box[n]["list"].size()
			box.erase(n)
	return gone


# добыча с дела ложится в сундуки логова, если лавки нет. Вернёт, сколько вещей легло
static func keep(g, where: Dictionary) -> int:
	var n := 0
	for k in where["blocks"]:
		if not where["blocks"][k][0] in ["sunduk", "cupboard", "chest_blue", "chest_iron"] or int(where["blocks"][k][1]) <= 0:
			continue
		if not where.has("boxes"):
			where["boxes"] = {}
		var box: Dictionary = where["boxes"].get(k, {})
		while not g.hero.bag.is_empty():
			var it: Dictionary = g.hero.bag[0]
			var pile := {"k": "loot", "id": it["id"], "list": [_plain(it)]}
			if not _drop_in(box, pile):
				break
			g.hero.bag.remove_at(0)
			n += 1
		if not box.is_empty():
			where["boxes"][k] = box
	return n


# ---------- верхняя сетка ----------

static func goods() -> Array:
	return lot["shop"]["goods"]


static func up(g, i: int) -> Dictionary:
	if i < 0:
		return {}
	if shop:
		return _unware(g, goods()[i]) if i < goods().size() else {}
	var h := _half(i)
	return lot["boxes"].get(h[0], {}).get(h[1], {})


static func _plain(it: Dictionary) -> Dictionary:
	var q: Dictionary = it.duplicate(true)
	for x in ["cell", "tag", "pin", "old"]:
		q.erase(x)
	return q


# товар с прилавка снова вещь
static func _unware(g, x: Dictionary) -> Dictionary:
	var d: Dictionary = g.GOODS[x["id"]]
	match d["kind"]:
		"stuff":
			var pile := []
			for k in g.Wares.count(x):
				pile.append({"day": int(x.get("day", g.day_n)), "hot": String(x["id"]).begins_with("thing:") and bool(x.get("hot", false))})
			return {"k": "pouch", "id": x["id"], "list": pile, "ware": x}
		"dress":
			return {"k": "cloth", "id": x["id"], "list": [{"id": String(x["id"]).substr(6), "hot": bool(x.get("hot", false)), "life": float(x.get("life", -1.0))}], "ware": x}
		"weapon":
			var top: int = int(g.WEAPONS[d["wid"]]["max"])
			var w: Dictionary = x.get("w", {})
			var one := {"k": "weapon", "id": d["wid"], "dur": int(w.get("dur", top)), "max": int(w.get("max", top)), "src": String(w.get("src", ""))}
			if x.has("kit"):
				one["kit"] = x["kit"]
			return {"k": "weapon", "id": d["wid"], "list": [one], "ware": x}
		"food":
			return {"k": "food", "id": x["id"], "list": [{"k": "food", "id": x["id"], "bad": false}], "ware": x}
	return {"k": "loot", "id": x["id"], "list": [{"id": x["id"], "from": "", "ware": x}], "ware": x}


# вещь становится товаром; "" — можно, иначе почему нет
static func _refuse(g, p: Dictionary) -> String:
	if p["k"] == "food" and p["list"].any(func(it): return it.get("bad", false)):
		return "Испорченную еду не купят"
	if _good(g, p) == "":
		return "Такое на прилавок не кладут"
	return ""


static func _good(g, p: Dictionary) -> String:
	if p["k"] != "weapon":
		return p["id"] if g.GOODS.has(p["id"]) and int(g.GOODS[p["id"]].get("price", 0)) > 0 else ""
	for id in g.GOODS:
		if g.GOODS[id]["kind"] == "weapon" and g.GOODS[id]["wid"] == p["id"]:
			return id
	return ""


static func _ware(g, p: Dictionary, it: Dictionary) -> Dictionary:
	if it.get("ware") is Dictionary:
		return it["ware"].duplicate(true)
	if p["k"] == "cloth":
		var dress: Dictionary = Shop.ware(g, p["id"], it.get("hot", false))
		if float(it.get("life", -1.0)) >= 0.0:
			dress["life"] = float(it["life"])
		return dress
	var x: Dictionary = Shop.ware(g, _good(g, p), p["k"] == "loot" or String(it.get("src", "")).begins_with("stall:") or p["k"] == "pouch" and bool(it.get("hot", false)))
	if p["k"] == "weapon":
		x["w"] = {"dur": it["dur"], "max": it.get("max", it["dur"]), "src": it.get("src", "")}
		if it.has("kit"):
			x["kit"] = it["kit"]
	return x


# убрать n штук из ячейки i
static func _lift(g, i: int, n: int) -> Dictionary:
	var p := up(g, i)
	if p.is_empty():
		return {}
	if shop:
		goods().remove_at(i)
		p.erase("ware")
		return p
	var got: Array = []
	for z in mini(n, p["list"].size()):
		got.append(p["list"].pop_back())
	if p["list"].is_empty():
		lot["boxes"][_half(i)[0]].erase(_half(i)[1])
	return {"k": p["k"], "id": p["id"], "list": got}


static func _alike(a: Dictionary, b: Dictionary) -> bool:
	return a["k"] == b["k"] and a["id"] == b["id"] and a["k"] != "weapon" and bool(a["list"][0].get("bad", false)) == bool(b["list"][0].get("bad", false))


# положить в ячейку i из стопки p не больше n штук. Меняет p. true — что-то легло
static func _lay(g, i: int, p: Dictionary, n: int) -> bool:
	if shop:
		var no := _refuse(g, p)
		if no != "":
			say(no)
			return false
		var ok := false
		while n > 0 and not p["list"].is_empty() and goods().size() < Shop.FULL:
			var x := _ware(g, p, p["list"].pop_back())
			n -= 1
			if p["k"] == "pouch":      # штучное лежит пачкой
				var pack := 1
				while pack < g.Wares.pack(p["id"]) and n > 0 and not p["list"].is_empty():
					p["list"].pop_back()
					pack += 1
					n -= 1
				x["n"] = pack
			goods().insert(mini(i, goods().size()), x)
			ok = true
		if ok:
			sel = mini(i, goods().size() - 1)
		return ok
	var half := _half(i)
	if iced() and p["k"] != "food" and not String(p["id"]).begins_with("herb:"):
		say("В яхчал кладут только еду")
		return false
	var box: Dictionary = lot["boxes"][half[0]]
	var there: Dictionary = box.get(half[1], {})
	if not there.is_empty() and not _alike(there, p):
		return false
	if there.is_empty():
		there = {"k": p["k"], "id": p["id"], "list": []}
	var moved := false
	while n > 0 and not p["list"].is_empty() and there["list"].size() < top_of(p["k"]):
		there["list"].append(_plain(p["list"].pop_back()))
		n -= 1
		moved = true
	if not there["list"].is_empty():
		box[half[1]] = there
	return moved


static func _drop_in(box: Dictionary, p: Dictionary) -> bool:
	for pass_ in 2:
		for i in PAGE:
			var there: Dictionary = box.get(str(i), {})
			if pass_ == 0 and not there.is_empty() and _alike(there, p) and there["list"].size() < STACK or pass_ == 1 and there.is_empty():
				if there.is_empty():
					box[str(i)] = {"k": p["k"], "id": p["id"], "list": []}
				box[str(i)]["list"].append_array(p["list"])
				p["list"] = []
				return true
	return false


# вся стопка наверх, куда влезет
static func _toss(g, p: Dictionary) -> bool:
	if shop:
		return _lay(g, goods().size(), p, 999) and p["list"].is_empty()
	for pass_ in 2:
		for i in size():
			if p["list"].is_empty():
				return true
			if up(g, i).is_empty() == (pass_ == 1):
				_lay(g, i, p, 999)
	return p["list"].is_empty()


# ---------- сумка ----------

static func bag_list(g) -> Array:
	return g.pause.entries(g)


static func bag_at(g, list: Array) -> Dictionary:
	return g.pause._inventory_layout(list)["at"]


static func _from_bag(g, e: Dictionary, n: int) -> Dictionary:
	if e.is_empty():
		return {}
	if shop and e["k"] == "cloth" and e["id"] != "uniform":
		var suit: Dictionary = g.Wares.strip(g, e["id"]) if g.GOODS.has("cloth:" + String(e["id"])) else {}
		if suit.is_empty():
			say("Сначала сними с себя")
			return {}
		return {"k": "cloth", "id": "cloth:" + String(e["id"]), "list": [suit]}
	if shop and e["k"] == "pouch":
		var pack: Array = g.Wares.take(g, e["id"], mini(n, g.Wares.pack(e["id"])))
		return {"k": "pouch", "id": e["id"], "list": pack} if not pack.is_empty() else {}
	if e["k"] == "cloth" and e["id"] == "uniform":
		if g.Taken.fold(g):
			var it: Dictionary = g.hero.bag.pop_back()
			return {"k": "loot", "id": it["id"], "list": [it]}
		return {}
	if e["k"] == "pouch":
		var some: Array = g.Pouch.take(g, e["id"], n)
		if some.is_empty():
			say("Продукты дома сами лягут в ларь")
			return {}
		return {"k": "pouch", "id": e["id"], "list": some}
	if shop and e["k"] in ["hand", "kit"]:      # своё оружие тоже товар
		var arm: Dictionary = g.Peddle.take(g, {"from": e["k"], "kit": g.kit})
		if arm.is_empty():
			say("Без пращи вор не ходит" if e["k"] == "kit" and g.kit == "sling" else g.Peddle.NO)
			return {}
		return {"k": "weapon", "id": arm["id"], "list": [arm]}
	if not e["k"] in ["food", "loot", "weapon"]:
		say("Это своё, всегда при тебе")
		return {}
	var bucket: Array = g.hero.bag if e["k"] == "loot" else g.hero.inv
	var got := []
	var ids: Array = e.get("is", [e.get("i", -1)]).duplicate()
	ids.reverse()
	for i in ids.slice(0, n):
		var it: Dictionary = bucket[i]
		bucket.remove_at(i)
		g._carry_release(it)
		got.append(it)
	return {"k": e["k"], "id": e.get("good", got[0]["id"]), "list": got}


# в сумку; cell — в какую ячейку. anyway: даже если тесно (вещь вернулась на место)
static func _to_bag(g, p: Dictionary, anyway := false, cell := -1, n := 999) -> bool:
	var ok := false
	if p["k"] == "pouch":
		if cell >= 0:
			g.pause.Carry.cells["p:" + String(p["id"])] = cell
		while n > 0 and not p["list"].is_empty():
			if not g.Pouch.give(g, p["id"], p["list"][-1], anyway):
				say("Больше не унести: %d" % g.Yard.cap(g) if String(p["id"]).begins_with("mat:") else "Больше не влезает")
				break
			p["list"].pop_back()
			n -= 1
			ok = true
		return ok
	if p["k"] == "cloth":
		g.Wares.dress(g, p["list"].pop_back())
		return true
	while n > 0 and not p["list"].is_empty():
		if p["list"][-1].has("kit"):      # своё возвращается к своему, места не занимает
			g.Peddle.back(g, p["list"].pop_back())
			n -= 1
			ok = true
			continue
		if p["k"] != "loot" and not anyway and not g.pause.fits(g, p["k"], p["id"], bool(p["list"][-1].get("bad", false))):
			say("В сумке нет места")
			break
		var it: Dictionary = _plain(p["list"].pop_back())
		if p["k"] != "loot":
			it["k"] = p["k"]
		if cell >= 0:
			it["cell"] = cell
		(g.hero.bag if p["k"] == "loot" else g.hero.inv).append(it)
		n -= 1
		ok = true
	return ok


# ---------- мышь ----------

static func box_of(top: bool, i: int) -> Rect2:
	if shop:
		return Counter.box_of(top, i)
	if at2 != "":
		return Rect2((TOP2 if top else LOW2) + Vector2(i % WIDE, i / WIDE) * STEP2, CELL)
	return Rect2((TOP if top else LOW) + Vector2(i % SIDE, i / SIDE) * STEP, CELL)


# сколько ячеек видно разом: у прилавка витрин меньше, зато они большие
static func page_of(top: bool) -> int:
	return Counter.PAGE if shop and top else (size() if top else PAGE)


static func hit(mouse: Vector2) -> Array:
	for top: bool in [true, false]:
		var many := page_of(top)
		for i in many:
			if box_of(top, i).has_point(mouse):
				return [top, i + (page if top else low_page) * many]
	return []


const ALL := Rect2(854, 594, 214, 34)


static func all_box() -> Rect2:
	return Counter.ALL if shop else (Rect2(993, 596, 214, 34) if at2 != "" else ALL)


static func frame_box() -> Rect2:
	return Counter.BOX if shop else (BOX2 if at2 != "" else BOX)


# кадр окна. false — закрыли
static func frame(g, mouse: Vector2, ev: Dictionary, dt := 0.0) -> bool:
	t += dt
	note_t = maxf(0.0, note_t - dt)
	if shop:
		Counter.run(load("res://coffer.gd"), g, dt)
		page = clampi(page, 0, Counter.pages(load("res://coffer.gd")) - 1)
	var q := hit(mouse)
	if wheel != 0:
		var way := wheel
		wheel = 0
		if shop and not q.is_empty() and q[0] and q[1] < goods().size():
			sel = q[1]
			reprice(g, sel, -way * (10 if ev.get("shift", false) else 1))
		elif not q.is_empty() and not q[0]:
			low_page = clampi(low_page + way, 0, _low_pages(g))
		elif shop:
			page = clampi(page + way, 0, Counter.pages(load("res://coffer.gd")) - 1)
	if ev.get("press", false):
		from = mouse
		held_n = 0
		if shop and held.is_empty() and Counter.press(load("res://coffer.gd"), g, mouse, ev.get("shift", false)):
			return true
		if held.is_empty():
			if q.is_empty():
				if shop and Counter.CROSS.has_point(mouse):
					return false
				if all_box().has_point(mouse):
					_everything(g)
					return true
				return frame_box().has_point(mouse)
			if ev.get("shift", false):
				_quick(g, q)
			elif shop:
				grab = q
			else:
				_pick(g, q, 999)
				dragging = not held.is_empty()
				cell0 = q[1] if not held.is_empty() else -1
		elif q.is_empty():
			if not frame_box().has_point(mouse):
				_put_back(g)
		else:
			_place(g, q, 999)
	elif ev.get("right", false) and not q.is_empty():
		if held.is_empty():
			var p := _size(g, q)
			_pick(g, q, (p + 1) / 2)
		else:
			_place(g, q, 1)
			sprinkle = q
	elif not sprinkle.is_empty():
		if not ev.get("rhold", false):
			sprinkle = []
		elif not q.is_empty() and q != sprinkle and not held.is_empty():
			_place(g, q, 1)
			sprinkle = q
	# прилавок: потащил — вещь в руке, просто щёлкнул — легла на витрину или показала цену
	if not grab.is_empty() and mouse.distance_to(from) > 8.0:
		_pick(g, grab, 999)
		dragging = not held.is_empty()
		cell0 = grab[1] if dragging else -1
		grab = []
	elif not grab.is_empty() and ev.get("release", false):
		if not grab[0]:
			var many: int = goods().size()
			_quick(g, grab)
			sel = goods().size() - 1 if goods().size() > many else sel
			if goods().size() > many:
				page = sel / Counter.PAGE      # показать, куда легла
		elif grab[1] < goods().size():
			sel = grab[1]
			g._sfx("ui_move", null, -10.0)
		grab = []
	if ev.get("release", false) and dragging:
		dragging = false
		if not held.is_empty() and mouse.distance_to(from) > 8.0:
			if q.is_empty() or q[1] == cell0 and q[0] == not home:
				_put_back(g)
			else:
				var was: Dictionary = held
				_place(g, q, 999)
				if not held.is_empty() and is_same(held, was):
					_put_back(g)            # не легло: вернулось на место
	if not held.is_empty() and held["list"].is_empty():
		held = {}
	return true


static func _low_pages(g) -> int:
	return int(g.pause._inventory_layout(bag_list(g))["page_max"])


static func _entry(g, i: int) -> Dictionary:
	var list := bag_list(g)
	var where := bag_at(g, list)
	return list[where[i]] if where.has(i) else {}


static func _size(g, q: Array) -> int:
	if q[0]:
		return up(g, q[1]).get("list", []).size()
	var e := _entry(g, q[1])
	return e.get("n", e.get("refs", [0]).size())


static func _pick(g, q: Array, n: int) -> void:
	home = not q[0]
	if q[0]:
		if shop and q[1] < goods().size():
			sel = -1
		held = _lift(g, q[1], n)
	else:
		held = _from_bag(g, _entry(g, q[1]), n)
	if not held.is_empty():
		g._sfx("rustle", null, -8.0)


static func _place(g, q: Array, n: int) -> void:
	if held.is_empty():
		return
	var ok := false
	if q[0]:
		var there := up(g, q[1])
		if not shop and not there.is_empty() and not _alike(there, held) and n > 1:
			var old := _lift(g, q[1], 999)      # поменялись местами
			_lay(g, q[1], held, 999)
			if held["list"].is_empty():
				held = old
				home = false
			ok = true
		else:
			ok = _lay(g, q[1], held, n)
	else:
		var e := _entry(g, q[1])
		if not e.is_empty() and n > 1 and not (e["k"] == held["k"] and e.get("good", e.get("id", "")) == held["id"]):
			var old := _from_bag(g, e, 999)
			if old.is_empty():
				return
			ok = _to_bag(g, held, false, q[1])
			if held["list"].is_empty():
				held = old
				home = true
			else:
				_to_bag(g, old, true, q[1])
		else:
			ok = _to_bag(g, held, false, q[1], n)
	if not held.is_empty() and held["list"].is_empty():
		held = {}
	g._sfx("gear" if ok else "ui_back", null, -8.0)


static func _put_back(g) -> void:
	if home or not _toss(g, held):
		_to_bag(g, held, true)
	held = {}


static func _quick(g, q: Array) -> void:
	_pick(g, q, 999)
	if held.is_empty():
		return
	if q[0]:
		if not _to_bag(g, held) or not held["list"].is_empty():
			_toss(g, held)
	elif not _toss(g, held):
		if note_t <= 0.0:
			say("Больше не влезает")
		_to_bag(g, held, true)
	held = {}


# вся добыча из сумки разом
static func _everything(g) -> void:
	var n: int = g.hero.bag.size()
	while not g.hero.bag.is_empty():
		var it: Dictionary = g.hero.bag.pop_front()
		g._carry_release(it)
		var p := {"k": "loot", "id": it["id"], "list": [it]}
		if not _toss(g, p):
			_to_bag(g, p, true)
			break
	n -= g.hero.bag.size()
	for r in g.Pouch.MATS if not shop else []:      # и весь материал с плеч
		var p := {"k": "pouch", "id": "mat:" + String(r), "list": g.Pouch.take(g, "mat:" + String(r), 999)}
		var many: int = p["list"].size()
		if many > 0 and not _toss(g, p):
			_to_bag(g, p, true)
			many = 0
		n += many
	say("Складывать нечего" if n == 0 else "Переложил: %d" % n)
	g._sfx("rustle", null, -4.0)


# ---------- цена ----------

static func usual(g, x: Dictionary) -> int:
	return Shop.usual(g, lot, x)


static func reprice(g, i: int, by: int) -> void:
	var x: Dictionary = goods()[i]
	var was := Shop.price(g, lot, x)
	x["cost"] = clampi(was + by, 1, maxi(2, usual(g, x) * DEAREST))
	g._sfx("ui_move", null, -12.0)


# ---------- рисование ----------

static func icon(g, c: CanvasItem, p: Dictionary, mid: Vector2) -> void:
	if p["k"] == "weapon":
		g.pause._inv_item_weapon(c, {"spr": g.Tiers.spr(g, p["id"])}, mid + Vector2(-16, 15), -PI / 4.0, 62.0)
	elif p["k"] == "pouch":
		g.Pouch.icon(g, c, p["id"], mid)
	else:
		Pix.spr_center(c, g.GOODS[p["id"]]["spr"], mid, 3)


static func name_of(g, p: Dictionary) -> String:
	if p["k"] == "pouch":
		return g.Pouch.title(g, p["id"]) + (" ×%d" % p["list"].size() if shop and p["list"].size() > 1 else "")
	return g.WEAPONS[p["id"]]["name"] if p["k"] == "weapon" else g.GOODS[p["id"]]["name"]


static func draw(bag, g, c: CanvasItem) -> void:
	if lot.is_empty():
		return
	if shop:
		Counter.draw(load("res://coffer.gd"), bag, g, c)
		return
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
	var q := hit(mouse)
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.013, 0.023, 0.03, 0.64))
	bag._inv_bevel(c, frame_box().grow(6), 16, Color(0.01, 0.02, 0.02, 0.62), Color(0.02, 0.03, 0.03, 0.0))
	bag._inv_bevel(c, frame_box(), 15, bag.PANEL, bag.COPPER)
	bag._inv_bevel(c, frame_box().grow(-6), 12, Color.TRANSPARENT, Color("253e43"))
	var big := at2 != ""
	var head := Vector2(66 if big else 206, 112 if big else 118)
	var name_ := "БОЛЬШОЙ СУНДУК" if big else ("ЯХЧАЛ" if iced() else "СУНДУК")
	var low := (LOW2 if big else LOW) - Vector2(0, 13)
	c.draw_string(bag.TitleArt.MOSAIC, head, name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, bag.IVORY)
	c.draw_string(bag.TitleArt.TILE_INLAY, head, name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color("41948c"))
	bag._inv_label(c, low, "Сумка", 20, bag.IVORY)
	bag._inv_label(c, low + Vector2(80, 0), "ПКМ половину и по одной · Shift перекинуть", 14, bag.MUTED)
	var list: Array = bag_list(g)
	var where := bag_at(g, list)
	for i in size():
		var n := i + page * size()
		var r := box_of(true, i)
		var hot: bool = r.has_point(mouse)
		bag._inv_bevel(c, r, 4, Color("243e42") if hot else bag.SLOT, bag.GLAZE if hot else bag.STROKE)
		var p := up(g, n)
		if p.is_empty():
			bag._inv_diamond(c, r.get_center(), 1.5, Color("365153"))
			continue
		icon(g, c, p, r.get_center())
		_count(bag, c, p["list"].size(), r)
	for i in PAGE:
		var n := i + low_page * PAGE
		var r := box_of(false, i)
		var hot: bool = r.has_point(mouse)
		bag._inv_bevel(c, r, 4, Color("243e42") if hot else bag.SLOT, bag.GLAZE if hot else bag.STROKE)
		if not where.has(n):
			bag._inv_diamond(c, r.get_center(), 1.5, Color("365153"))
			continue
		var e: Dictionary = list[where[n]]
		bag.Carry.icon(bag, g, c, e, r.get_center())
		if not e["k"] in ["food", "loot", "weapon", "pouch"] and not (e["k"] == "cloth" and e["id"] == "uniform"):
			c.draw_rect(r.grow(-2), Color(0.06, 0.10, 0.12, 0.62))
		bag.Carry.bar(g, c, e, r)
		_count(bag, c, e.get("n", e.get("refs", [0]).size()), r)
	_side(bag, g, c, q, list, where, mouse)
	if not held.is_empty():
		icon(g, c, held, mouse + Vector2(6, 8))
		_count(bag, c, held["list"].size(), Rect2(mouse - Vector2(28, 26), CELL))


static func _count(bag, c: CanvasItem, n: int, r: Rect2) -> void:
	if n > 1:
		bag._inv_label(c, r.position + Vector2(1, r.size.y - 6), str(n), 16, Color("0a1216"), r.size.x - 6, HORIZONTAL_ALIGNMENT_RIGHT)
		bag._inv_label(c, r.position + Vector2(0, r.size.y - 7), str(n), 16, bag.IVORY, r.size.x - 6, HORIZONTAL_ALIGNMENT_RIGHT)


static func _side(bag, g, c: CanvasItem, q: Array, list: Array, where: Dictionary, mouse: Vector2) -> void:
	var info := INFO2 if at2 != "" else INFO
	bag._inv_bevel(c, info, 6, bag.INSET, bag.STROKE)
	var x0 := info.position.x + 12
	var y := info.position.y
	var word := ""
	if not held.is_empty():
		word = name_of(g, held)
	elif not q.is_empty() and not q[0] and where.has(q[1]):
		word = list[where[q[1]]]["name"]
	elif not q.is_empty() and q[0] and not up(g, q[1]).is_empty():
		word = name_of(g, up(g, q[1]))
	var font: Font = ThemeDB.fallback_font
	if word != "":
		c.draw_multiline_string(font, Vector2(x0, y + 30), word, HORIZONTAL_ALIGNMENT_CENTER, info.size.x - 24, 20, 2, bag.IVORY)
	if word == "":
		c.draw_multiline_string(font, Vector2(x0, y + 60), "Возьми вещь мышью и положи в любую ячейку. Что лежит в сундуке, обыск и воры не заберут, пока он цел.", HORIZONTAL_ALIGNMENT_CENTER, info.size.x - 24, 16, 8, bag.MUTED)
	var meal: Dictionary = held if not held.is_empty() else ({} if q.is_empty() or not q[0] else up(g, q[1]))
	if not meal.is_empty() and meal["k"] == "food":
		var cold: bool = iced() and g.Cellar.ice > 0.0 and held.is_empty()
		c.draw_multiline_string(font, Vector2(x0, y + 84), "Лежит: " + g.Cellar.about(g, meal["list"].reduce(func(a, b): return b if float(b.get("age", 0.0)) > float(a.get("age", 0.0)) else a), meal["id"], cold), HORIZONTAL_ALIGNMENT_CENTER, info.size.x - 24, 16, 2, Color("cfe8a8"))
	if iced():
		c.draw_multiline_string(font, Vector2(x0, y + 120), "Яхчал: %s." % g.Cellar.note(), HORIZONTAL_ALIGNMENT_CENTER, info.size.x - 24, 16, 2, Color("bfe4ff"))
	if note_t > 0.0:
		c.draw_multiline_string(font, Vector2(x0, y + 412), note, HORIZONTAL_ALIGNMENT_CENTER, info.size.x - 24, 15, 2, Color("ffc08a"))
	_button(bag, c, all_box(), "Сложить всё", mouse)


static func _button(bag, c: CanvasItem, r: Rect2, s: String, mouse: Vector2) -> void:
	var hot := r.has_point(mouse)
	bag._inv_bevel(c, r, 4, Color("2c4a4e") if hot else bag.SLOT, bag.GLAZE if hot else bag.STROKE)
	bag._inv_label(c, Vector2(r.position.x, r.get_center().y + 6), s, 16, bag.IVORY, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
