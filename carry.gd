extends RefCounted
# Руки в сумке: вещь берут мышью и кладут куда угодно. Зажал и перетащил, или щёлкнул, перенёс и щёлкнул ещё раз.
# Правая кнопка, E и Shift+щелчок делают с вещью главное: взять в руку, съесть, надеть. Q — бросить одну, за край — всю стопку.
# Двойного щелчка нет нарочно: взял и тут же положил обратно — вещь просто лежит, а не съедена.
# Место вещи: у оружия, еды и добычи ключ "cell" в самой вещи, у своего снаряжения и одежды — в cells.
# Здесь же размер сумки и одежда, которую вор снял и носит с собой.
const Opt := preload("res://options.gd")
const Pix := preload("res://pix.gd")
const Bodies := preload("res://bodies.gd")
const Lesson := preload("res://bag_lesson.gd")
const PAGE := 24
const ARM := Rect2(265, 460, 158, 66)
const HEAD := Rect2(205, 245, 58, 58)
const BODY := Rect2(205, 348, 58, 58)
const SORT := Rect2(858, 189, 132, 27)      # кнопка «Сортировать»
const SPACE := Rect2(730, 189, 118, 27)     # «Места 5/10»
const MEAL := Rect2(425, 348, 58, 58)
const THIEF := Rect2(279, 245, 130, 203)
const MORE := 4                          # столько мест даёт каждая ступень
const PRICE := [200, 450, 900]
const GEAR := ["kit", "hand", "blade", "weapon"]

static var cells := {}
static var packed: Array = []            # снял с себя, но несёт
static var up := 0
static var held := {}                    # что в руке: {"key", "ref", "from", "at", "sticky"}
static var told := ""
static var told_t := 0.0


static func data() -> Dictionary:
	return {"cells": cells, "packed": packed, "up": up, "lesson": Lesson.done.keys()}


static func restore(d) -> void:
	cells = {}
	packed = []
	up = 0
	held = {}
	told = ""
	Lesson.done = {}
	if not d is Dictionary:
		return
	if d.get("cells") is Dictionary:
		for k in d["cells"]:
			if d["cells"][k] is float or d["cells"][k] is int:
				cells[str(k)] = clampi(int(d["cells"][k]), -1, 239)
	if d.get("packed") is Array:
		for id in d["packed"]:
			if id is String and not id in packed:
				packed.append(id)
	if d.get("up") is float or d.get("up") is int:
		up = clampi(int(d["up"]), 0, PRICE.size())
	if d.get("lesson") is Array:
		for id in d["lesson"]:
			Lesson.done[str(id)] = true


# из файла: место вещи и метка «есть по X»
static func load_item(to: Dictionary, from: Dictionary) -> Dictionary:
	if from.get("cell") is float or from.get("cell") is int:
		to["cell"] = clampi(int(from["cell"]), -1, 239)
	if from.get("pin", false) is bool and from.get("pin", false):
		to["pin"] = true
	if from.get("age") is float:      # сколько еда пролежала
		to["age"] = float(from["age"])
	return to


static func say(s: String) -> void:
	told = Opt.say(s, false)
	told_t = 3.5


# ---------- места в сумке ----------

static func offer(g) -> Dictionary:
	if up >= PRICE.size():
		return {}
	var price: int = PRICE[up]
	return {"t": "Больше мест в сумке: +%d" % MORE, "sub": "%d" % price, "price": price, "act": func(): return grow(g)}


static func grow(g) -> bool:
	if up >= PRICE.size() or g.Yard.have(g, "coins") < PRICE[up]:
		return false
	var price: int = PRICE[up]
	preload("res://stead.gd").paid(g, price, func():
		up += 1
		g.bank -= price)
	g._sfx("rustle", null, 0.0)
	g._save()
	return true


# ---------- одежда ----------

static func _mine(g, id: String) -> bool:
	return id in g.hero.new_clothes or id in g.clothes_own and not g._stash_has("cloth", id)


# одежда при себе, но не на себе
static func spare(g) -> Array:
	var out := []
	for id in packed + g.hero.new_clothes + (["uniform"] if Bodies._has_uniform(g) else []):
		if id in out or not g.CLOTHES.has(id) or not _mine(g, id) or g.worn[g.CLOTHES[id]["slot"]] == id:
			continue
		if id == Bodies.under and g.worn["body"] == "uniform":
			continue             # под формой
		out.append(id)
	return out


static func put_on(g, id: String) -> bool:
	if g.Bath.on:
		say("В бане без одежды.")
		return false
	if not _mine(g, id):
		return false
	var slot: String = g.CLOTHES[id]["slot"]
	var was: String = g.worn[slot]
	packed.erase(id)
	if id == "uniform":
		Bodies.dressed(g)          # своё остаётся под формой
	elif slot == "body":
		if was == "uniform":
			was = Bodies.under
		Bodies.under = ""
		_fit(g, was, id)
		if was != "" and not was in packed:
			packed.append(was)
	elif was != "" and not was in packed:
		packed.append(was)
	g.worn[slot] = id
	if slot == "body":
		# только что надетая броня первый удар сразу не держит: переодеваться посреди драки без толку
		g.hero.armor_cd = maxf(g.hero.armor_cd, g.Suits.plate(g))
	g._sfx("rustle", null, -2.0)
	return true


static func take_off(g, slot: String) -> bool:
	var id: String = g.worn[slot]
	if id == "" or g.Bath.on:
		return false
	if not id in packed:
		packed.append(id)
	if id == "uniform":
		return Bodies.swap(g, "body")
	g.worn[slot] = ""
	if slot == "body":
		_fit(g, id, "")
	g._sfx("rustle", null, -2.0)
	return true


# лишнее сердце от брони приходит пустым: переодеванием не лечатся
static func _fit(g, was: String, now: String) -> void:
	var hp: int = g.hero.hp
	g.Suits.fit(g, was, now)
	g.hero.hp = mini(hp, g.hero.max_hp)


# ---------- места ----------

static func _key(e: Dictionary) -> String:
	match e["k"]:
		"kit": return "kit"
		"blade": return "b:" + String(e["id"])
		"cloth": return "c:" + String(e["id"])
		"pouch": return "p:" + String(e["id"])
	return ""


static func cell_of(e: Dictionary) -> int:
	return int(e["ref"].get("cell", -1)) if e.has("ref") else int(cells.get(_key(e), -1))


static func put(e: Dictionary, n: int) -> void:
	if e.has("ref"):
		for it in e.get("refs", [e["ref"]]):
			it["cell"] = n
	else:
		cells[_key(e)] = n


# раскладка: у кого места нет или оно занято, тот встаёт в первое свободное
static func arrange(list: Array, arm: int) -> Dictionary:
	var at := {}
	var late := []
	var meal := -1
	for i in list.size():
		var e: Dictionary = list[i]
		if i == arm:
			continue
		if meal < 0 and e["k"] == "food" and e["ref"].get("pin", false):
			meal = i
			continue
		var n := cell_of(e)
		if n >= 0 and not at.has(n):
			at[n] = i
		else:
			late.append(i)
	var free_n := 0
	for i in late:
		while at.has(free_n):
			free_n += 1
		at[free_n] = i
		put(list[i], free_n)
	return {"at": at, "meal": meal}


# разложить по порядку: оружие, одежда, еда, материал и семена, добыча
static func sort(bag, g) -> void:
	var list: Array = bag.entries(g)
	var layout: Dictionary = bag._inventory_layout(list)
	var row := []
	for n in layout["at"]:
		var e: Dictionary = list[layout["at"][n]]
		var name := String(e.get("good", e.get("id", e["ref"]["id"] if e.has("ref") else "")))
		if e["k"] == "weapon":
			name = g.Tiers.base(name) + ":" + name
		row.append([[["kit", "hand", "blade", "weapon", "cloth", "food", "pouch", "loot"].find(e["k"]), "" if e["k"] == "pouch" else name, -int(e.get("dur", e.get("refs", []).size())), layout["at"][n]], e])
	row.sort_custom(func(a, b): return a[0] < b[0])
	for i in row.size():
		put(row[i][1], i)
	bag._inventory_page = 0
	g._sfx("rustle", null, -2.0)
	bag._keep(g)


# что под мышкой
static func target(bag, mouse: Vector2, offset: int) -> Dictionary:
	for q in [["arm", ARM], ["head", HEAD], ["body", BODY], ["meal", MEAL]]:
		if q[1].has_point(mouse):
			return {"t": q[0]}
	for i in PAGE:
		if bag._inventory_slot(i).has_point(mouse):
			return {"t": "cell", "n": i + offset}
	if THIEF.has_point(mouse):
		return {"t": "thief"}
	return {"t": "none" if bag.PANEL_BOX.has_point(mouse) else "out"}


static func entry_at(g, list: Array, layout: Dictionary, q: Dictionary) -> Dictionary:
	match q["t"]:
		"arm":
			return list[layout["weapon"]]
		"meal":
			return list[layout["meal"]] if layout["meal"] >= 0 else {}
		"cell":
			return list[layout["at"][q["n"]]] if layout["at"].has(q["n"]) else {}
		"head", "body":
			var id := String(g.worn.get(q["t"], ""))
			return worn(g, id) if g.CLOTHES.has(id) else {}
	return {}


static func worn(g, id: String) -> Dictionary:
	return {"k": "cloth", "id": id, "name": cloth_name(g, id), "on": true}


static func same(a: Dictionary, e: Dictionary) -> bool:
	if a.is_empty() or e.is_empty():
		return false
	return is_same(a["ref"], e["ref"]) if a.has("ref") and e.has("ref") else not a.has("ref") and not e.has("ref") and a["key"] == _key(e)


static func _held(g, list: Array) -> Dictionary:
	for e in list:
		if same(held, e):
			return e
	if held.get("key", "").begins_with("c:"):
		var id: String = held["key"].substr(2)
		if g.worn[g.CLOTHES[id]["slot"]] == id:
			return worn(g, id)
	return {}


# ---------- руки ----------

static func grab(g, e: Dictionary, q: Dictionary, mouse: Vector2) -> bool:
	if e.is_empty():
		return false
	held = {"key": _key(e), "from": q, "at": mouse, "sticky": false}
	if e.has("ref"):
		held["ref"] = e["ref"]
	g._sfx("ui_move", null, -8.0)
	return true


static func frame(bag, g, mouse: Vector2, act: Dictionary) -> void:
	var list: Array = bag.entries(g)
	var layout: Dictionary = bag._inventory_layout(list)
	var q := target(bag, mouse, layout["offset"])
	var under := entry_at(g, list, layout, q)
	if not held.is_empty() and _held(g, list).is_empty():
		held = {}
	if q["t"] == "body" and g.Robe.on != "" and held.is_empty() and (act.get("press", false) or act.get("use", false) or act.get("drop", false)):
		g.Robe.shed(g)
		g._sfx("rustle", null, -2.0)
		return
	if act.get("drop", false):
		var e := _held(g, list) if not held.is_empty() else under
		held = {}
		throw(bag, g, e)
	elif act.get("use", false):
		if held.is_empty():
			quick(bag, g, under)
		else:
			held = {}
	elif act.get("press", false):
		if held.is_empty():
			if act.get("shift", false):
				quick(bag, g, under)
			else:
				grab(g, under, q, mouse)
		else:
			place(bag, g, list, layout, q)
	elif act.get("release", false) and not held.is_empty() and not held["sticky"]:
		if q == held["from"] and mouse.distance_to(held["at"]) < 8.0:
			held["sticky"] = true         # щёлкнул: вещь осталась на курсоре
		else:
			place(bag, g, list, layout, q)


# положить то, что в руке, в цель q
static func place(bag, g, list: Array, layout: Dictionary, q: Dictionary) -> void:
	var e := _held(g, list)
	var from: Dictionary = held["from"]
	held = {}
	if e.is_empty() or q == from:
		return
	var there := entry_at(g, list, layout, q)
	var ok := false
	match q["t"]:
		"cell":
			ok = _to_cell(bag, g, list, e, from, there, int(q["n"]))
			if ok:
				Lesson.did(g, "move")
		"arm":
			if e["k"] in GEAR:
				ok = arm(bag, g, list, e, cell_of(e))
			else:
				say("Сюда кладут оружие.")
		"head", "body":
			if e["k"] == "cloth" and g.CLOTHES[e["id"]]["slot"] == q["t"]:
				ok = _dress(g, e, cell_of(e))
			else:
				say("Сюда кладут одежду." if q["t"] == "body" else "Сюда кладут шапку.")
		"meal":
			if e["k"] == "food":
				if not there.is_empty():
					_unpin(there)
					put(there, cell_of(e))
				_pin(e)
				Lesson.did(g, "eat")
				ok = true
			else:
				say("Сюда кладут еду: проголодается и съест сам.")
		"thief":
			ok = quick(bag, g, e) if not e.get("on", false) else false
		"out":
			ok = throw(bag, g, e, true)
	g._sfx("gear" if ok else "ui_back", null, -6.0)
	if ok:
		bag._keep(g)


static func _to_cell(bag, g, list: Array, e: Dictionary, from: Dictionary, there: Dictionary, n: int) -> bool:
	match from["t"]:
		"cell":
			var old := cell_of(e)
			if not there.is_empty():
				put(there, old)
			put(e, n)
			return true
		"meal":
			_unpin(e)
			if not there.is_empty() and _alike(e, there):
				put(there, n)             # легла к своим
			elif not there.is_empty():
				if there["k"] == "food":
					_pin(there)
				else:
					put(there, -1)
			for x in list:
				if _alike(e, x):
					put(x, n)
			put(e, n)
			return true
		"head", "body":
			if not there.is_empty() and there["k"] == "cloth" and g.CLOTHES[there["id"]]["slot"] == from["t"]:
				return _dress(g, there, n)
			if not take_off(g, from["t"]):
				return false
			if not there.is_empty():
				put(there, -1)
			put(e, n)
			return true
		"arm":
			if there.get("k", "") in GEAR:
				return arm(bag, g, list, there, n)
			if e["k"] == "kit":
				say("Своё оружие всегда при тебе. Положи сверху другое.")
				return false
			# в руке остаётся своё
			bag.use(g, list[0])
			if not there.is_empty():
				put(there, -1)
			put(e, n)
			g.runes.sync(g, true)
			return true
	return false


static func _pin(e: Dictionary) -> void:
	for it in e["refs"]:
		it["pin"] = true


static func _unpin(e: Dictionary) -> void:
	for it in e["refs"]:
		it.erase("pin")


# такая же еда: лежала бы одной стопкой
static func _alike(a: Dictionary, b: Dictionary) -> bool:
	return a["k"] == "food" and b["k"] == "food" and a["good"] == b["good"] and bool(a["ref"].get("bad", false)) == bool(b["ref"].get("bad", false))


# оружие e в руку, прежнее на его место n
static func arm(bag, g, list: Array, e: Dictionary, n: int) -> bool:
	if e.get("on", false):
		return false
	if e["k"] == "blade" and not g._blade_known(e["id"]):
		say("Надпись ещё не прочитана.")
		return false
	var last := {}
	for x in list:
		if x["on"]:
			last = x
	var hand = g.hero.weapon
	bag.use(g, e)
	if e["k"] == "weapon" and hand != null:
		# прежнее из руки легло в сумку новым словарём
		g.hero.inv.back()["cell"] = n if last.get("k", "") == "hand" else int(hand.get("cell", -1))
	if not last.is_empty() and last["k"] != "hand":
		put(last, n)
	elif not last.is_empty() and e["k"] != "weapon":
		put(last, n)
	g.runes.sync(g, true)
	Lesson.did(g, "arm")
	return true


static func _dress(g, e: Dictionary, n: int) -> bool:
	var was := String(g.worn[g.CLOTHES[e["id"]]["slot"]])
	if not put_on(g, e["id"]):
		return false
	if was != "":
		cells["c:" + was] = n
	return true


# главное дело вещи
static func quick(bag, g, e: Dictionary) -> bool:
	if e.is_empty():
		return false
	var ok := false
	var list: Array = bag.entries(g)
	match e["k"]:
		"kit", "hand", "blade", "weapon":
			if not e.get("on", false):
				ok = arm(bag, g, list, e, cell_of(e))
			elif e["k"] != "kit":
				ok = arm(bag, g, list, list[0], cell_of(list[0]))      # убрал в сумку, в руке своё
		"pouch":
			ok = g.Pouch.use(g, e["id"])
		"food":
			bag.use(g, e)
			Lesson.did(g, "eat")
			ok = true
		"cloth":
			ok = take_off(g, g.CLOTHES[e["id"]]["slot"]) if e.get("on", false) else _dress(g, e, cell_of(e))
		"loot":
			if g.GOODS[e["good"]].has("suit"):
				ok = g.Taken.from_bag(g, e["i"])
			else:
				say("Добыча. Донеси домой, продашь в своей лавке.")
	if ok:
		g._sfx("gear", null, -6.0)
		bag._keep(g)
	return ok


static func throw(bag, g, e: Dictionary, all := false) -> bool:
	if e.is_empty():
		return false
	var ok := false
	match e["k"]:
		"food", "weapon", "loot":
			var ids: Array = e.get("is", [e["i"]]).duplicate()
			ids.reverse()                 # с конца: номера остальных не сдвинутся
			for i in ids if all else ids.slice(0, 1):
				var one := e.duplicate()
				one["i"] = i
				if not bag._drop_selected(g, one):
					break
				ok = true
		"pouch":
			ok = g.Pouch.throw(g, e["id"], 999 if all else 1)
		"hand":
			var item: Dictionary = g.hero.weapon.duplicate(true)
			item["k"] = "weapon"
			ok = g._put_bag_item_on_ground("weapon", item)
			if ok:
				g._carry_release(item)
				g.hero.weapon = null
				g.hero.holster = false
				g.runes.sync(g, true)
		"cloth":
			if e["id"] != "uniform":
				say("Это своё, не выбросишь.")
				return false
			ok = g.Taken.fold(g)              # чужое складывают товаром: оттуда его и бросят, и продадут
			if ok:
				say("Сложил в сумку. Ещё раз Q — бросить.")
		_:
			say("Это своё, не выбросишь.")
			return false
	if ok:
		Lesson.did(g, "drop")
		bag._keep(g)
	else:
		say("Здесь не бросить." if g.mode == "play" else "Дома вещи не разбрасывают.")
	return ok


# ---------- вид ----------

# картинка одежды: у чужой формы своя, чья она. Одна и в клетке, и на воре
static func cloth_spr(g, id: String) -> String:
	return "cl_" + g.dress.coat if id == "uniform" else "c_" + id


static func cloth_name(g, id: String) -> String:
	return g.Taken.KINDS[g.dress.coat]["name"] if id == "uniform" and g.Taken.KINDS.has(g.dress.coat) else g.CLOTHES[id]["name"]


static func icon(bag, g, c, e: Dictionary, mid: Vector2) -> void:
	if e.has("good"):
		Pix.spr_center(c, g.GOODS[e["good"]]["spr"], mid, 3)
	elif e["k"] == "cloth":
		Pix.spr_center(c, cloth_spr(g, e["id"]), mid, 3)
	elif e["k"] == "pouch":
		g.Pouch.icon(g, c, e["id"], mid)
	else:
		bag._inv_item_weapon(c, e, mid + Vector2(-16, 15), -PI / 4.0, 62.0)


# сколько ещё прослужит: 0..1, меньше нуля — вечное
static func life(g, e: Dictionary) -> float:
	if e["k"] == "cloth":
		return g.Suits.life(e["id"])
	if e.has("wid") and (not e.has("dur") or e.get("mine", false)):
		return float(g.Mettle.left(e["wid"])) / float(g.Mettle.life(e["wid"]))
	if e.has("dur") and g.Mettle.forged(e.get("ref")):
		return 1.0
	if e.has("dur"):
		return clampf(float(e["dur"]) / maxf(1.0, float(e["ref"].get("max", e["dur"]))), 0.0, 1.0)
	return -1.0


static func bar(g, c, e: Dictionary, box: Rect2) -> void:
	var k := life(g, e)
	if k < 0.0 or k >= 1.0:
		return
	var r := Rect2(box.position.x + 8, box.end.y - 8, box.size.x - 16, 3)
	c.draw_rect(r.grow(1.0), Color("0a1216"))
	c.draw_rect(Rect2(r.position, Vector2(maxf(1.0, r.size.x * k), r.size.y)), Color("6fd08a") if k > 0.5 else (Color("eabf5a") if k > 0.22 else Color("f06954")))


# сколько вещей в стопке
static func count(bag, c, e: Dictionary, box: Rect2) -> void:
	var n: int = e.get("n", e.get("refs", []).size())
	if n > 1:
		bag._inv_label(c, box.position + Vector2(1, box.size.y - 7), str(n), 16, Color("0a1216"), box.size.x - 6, HORIZONTAL_ALIGNMENT_RIGHT)
		bag._inv_label(c, box.position + Vector2(0, box.size.y - 8), str(n), 16, bag.IVORY, box.size.x - 6, HORIZONTAL_ALIGNMENT_RIGHT)


# в стопке самое старое
static func stalest(e: Dictionary) -> Dictionary:
	var out: Dictionary = e["ref"]
	for it in e.get("refs", []):
		if float(it.get("age", 0.0)) > float(out.get("age", 0.0)):
			out = it
	return out


static func about(g, e: Dictionary) -> String:
	match e["k"]:
		"pouch":
			return g.Pouch.about(g, e["id"])
		"food":
			return "сытость +%d · %s" % [int(g.GOODS[e["good"]].get("fill", 0)), g.Cellar.about(g, stalest(e), e["good"])]
		"cloth":
			var s := String(g.CLOTHES[e["id"]].get("short", ""))
			if g.Suits.KINDS.has(e["id"]):
				s = "порвалась, почини" if g.Suits.broken(e["id"]) else "%s · прочность %d из %d" % [s, g.Suits.left(e["id"]), g.Suits.top(e["id"])] + g.Mettle._made(int(g.Mettle.Made.suits.get(e["id"], 0)))
			return s
		"loot":
			if g.GOODS[e["good"]].has("suit"):
				return "надеть или продать в лавке"
			return e["from"] if e["from"] != "" else "добыча"
	return g.Mettle.about(g, e["wid"], e.get("ref"))


static func draw_slots(bag, g, c, list: Array, layout: Dictionary, mouse: Vector2) -> void:
	for q in [["head", HEAD, 0, "Голова"], ["body", BODY, 1, "Корпус"], ["meal", MEAL, 3, Opt.say("Еда  X")]]:
		var box: Rect2 = q[1]
		var e := entry_at(g, list, layout, {"t": q[0]})
		if same(held, e):
			e = {}
		var robe: bool = q[0] == "body" and g.Robe.on != ""      # чужой халат с верёвки надет поверх всего
		bag._inv_gear(c, q[2], box.get_center(), "Снять" if robe else q[3], "", robe or not e.is_empty(), box.has_point(mouse))
		if robe:
			var tex: Texture2D = g.Robe.Art.icon(g.Robe.on)
			c.draw_texture_rect(tex, Rect2(box.get_center() - tex.get_size() * 0.75, tex.get_size() * 1.5), false)
		elif not e.is_empty():
			if e["k"] == "cloth":
				Pix.spr_center(c, cloth_spr(g, e["id"]), box.get_center(), 2)
			else:
				icon(bag, g, c, e, box.get_center())
			bar(g, c, e, box)
			count(bag, c, e, box)


static func draw_info(bag, g, c, list: Array, layout: Dictionary, mouse: Vector2) -> void:
	var q := target(bag, mouse, layout["offset"])
	var e := entry_at(g, list, layout, q)
	if told_t > 0.0:
		bag._inv_label(c, Vector2(552, 561), told, 16, bag.SAND, 505.0)
	elif not held.is_empty():
		bag._inv_label(c, Vector2(552, 561), "Положи в клетку или в ячейку. За краем: бросить.", 16, bag.MUTED, 505.0)
	elif q["t"] == "body" and g.Robe.on != "":
		bag._inv_label(c, Vector2(552, 561), "Чужой %s: маскировка. Щёлкни, чтобы снять." % g.Robe.NAMES[g.Robe.on], 16, bag.IVORY, 505.0)
	elif SPACE.has_point(mouse):
		bag._inv_label(c, Vector2(552, 561), "Мест %d. %s" % [bag.room(g), "Больше уже не сшить." if up >= PRICE.size() else "Побольше сошьёт Ходжа Салим на Базаре: %d" % PRICE[up]], 16, bag.IVORY, 505.0)
	elif e.is_empty():
		bag._inv_label(c, Vector2(552, 561), Opt.say("ПКМ: взять, съесть, надеть      Q: бросить", false), 15, bag.MUTED, 505.0)
	else:
		# длинное имя и длинное описание делят строку: шрифт мельче, но слова целые
		var f := ThemeDB.fallback_font
		var said := about(g, e)
		var name_size := 18
		while name_size > 15 and f.get_string_size(e["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > 190.0:
			name_size -= 1
		var x := 552.0 + minf(210.0, f.get_string_size(e["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x + 2.0)
		var size := 15
		while size > 12 and f.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > 1044.0 - x:
			size -= 1
		bag._inv_label(c, Vector2(552, 561), e["name"], name_size, bag.IVORY, 210.0)
		bag._inv_label(c, Vector2(x + 12.0, 561), said, size, bag.MUTED, 1044.0 - x, HORIZONTAL_ALIGNMENT_RIGHT)


static func draw_held(bag, g, c, list: Array, mouse: Vector2) -> void:
	var e := _held(g, list) if not held.is_empty() else {}
	if not e.is_empty():
		icon(bag, g, c, e, mouse + Vector2(4, 4))
		count(bag, c, e, Rect2(mouse - Vector2(29, 29), Vector2(66, 66)))