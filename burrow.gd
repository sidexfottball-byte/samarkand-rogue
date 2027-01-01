extends RefCounted
# Логово как база: вор копает стены и строит прямо под землёй. Комната из den.gd остаётся на месте, вокруг неё глина.
# Ударил по стене (ЛКМ): посыпались глина и камень, стало просторнее. B открывает ту же стройку, что во дворе (yard.gd),
# только разделы другие: кухня, кузница, стойки, загон, мебель. Что делают вещи, решает stead.gd, склад один на всё.
const B := preload("res://blocks.gd")
const Art := preload("res://burrow_art.gd")
const Furnish := preload("res://furnish.gd")
const Turns := preload("res://turns.gd")
const Tableware := preload("res://tableware.gd")
const Rooms := preload("res://rooms.gd")
const Grow := preload("res://grow.gd")        # раздвинуть и улучшить комнату
const Gears := preload("res://gears.gd")      # механизмы
const Nest := preload("res://nest.gd")        # логово растёт по сюжету
const TS := 48.0
const ORG := Vector2i(1, 2)                   # где на карте логова клетка 0,0
const ROOM := Rect2i(0, 0, 11, 7)             # комната, с которой всё началось
const RANGE := Rect2i(-30, -8, 76, 56)        # дальше скала
const PIPE := Rect2i(4, -8, 5, 8)             # над туннелем не копают: обвалится
const REACH := 66.0
const BEAT := 0.3                             # пауза между ударами
const NONE := Vector2i(999, 999)
const TABS := Furnish.TABS
const WORK := ["horn", "anvil", "kazan", "tandir", "larder", "trough", "trophy", "rack", "armor", "mirror", "master", "jug", "gifts"]      # переезжает со двора

static var lot := blank()
# самое нужное стоит с первого дня: в зале оружие и броня, слева кухня, справа мастерская
const START := [["rack", Vector2i(0, 0)], ["armor", Vector2i(2, 0)], ["kazan", Vector2i(-7, 0)], ["tandir", Vector2i(-5, 0)], ["larder", Vector2i(-3, 0)], ["jug", Vector2i(-8, 2)],
	["horn", Vector2i(13, 0)], ["anvil", Vector2i(15, 0)], ["master", Vector2i(18, 0)], ["workbench", Vector2i(15, 3)]]
const HALLS := {"tiles": [Rect2i(-8, 0, 7, 6), Rect2i(-1, 3, 1, 1)], "planks": [Rect2i(12, 0, 8, 6), Rect2i(11, 3, 1, 1)]}      # комнаты с проходами в зал и их пол
const LIGHTS := [Vector2i(-2, 5), Vector2i(12, 5), Vector2i(19, 5)]
# где это стояло, пока комната была одна: нетронутое переезжает само
const BEFORE := {"horn": Vector2i(8, 0), "anvil": Vector2i(10, 0), "kazan": Vector2i(0, 6), "larder": Vector2i(2, 6), "master": Vector2i(6, 6)}

static var halls := false         # кухня и мастерская уже есть
static var ready := false         # уже расставили: разобранное само назад не встанет
static var bench := true          # верстак уже выдан: в старых сохранениях его ставят один раз
static var news := 0              # сколько вещей переехало со двора
static var hot := NONE            # стена под прицелом
static var cracks := {}           # стена -> сколько ударов уже было
static var chips: Array = []
static var swing := 0.0
static var dirty := -1.0          # сохраним, когда вор передохнёт
static var aim := Vector2.INF     # прицел для проверок
# готовое к рисованию, пересчитывается после каждой перемены
static var things: Array = []
static var solids: Array = []
static var lamps: Array = []
static var faces: Array = []
static var rims: Array = []
static var area := Rect2()
static var carpets: Array = []      # [вид, клетки, своя клетка]


static func blank() -> Dictionary:
	return {"id": "lair", "cell": "home", "own": "", "land": [], "dug": {}, "blocks": {}, "floors": {}, "beds": {}, "boxes": {}, "spots": {}, "off": {}, "rooms": [], "grown": {}, "grades": {}, "mine": {}, "dog": 0}


static func fresh() -> void:
	lot = blank()
	ready = false
	halls = false
	bench = true
	news = 0
	cracks = {}
	chips = []
	Nest.fresh()
	Gears.fresh()
	rebuild()


# чьи трофеи стоят: другу в гостях видны твои, а не его
static func g_won() -> Array:
	return load("res://bosses.gd").beaten.keys()


static func data() -> Dictionary:
	load("res://annex.gd").flush()
	return {"dug": lot["dug"].keys(), "blocks": lot["blocks"], "floors": lot["floors"], "boxes": lot.get("boxes", {}), "turns": lot.get("turns", {}), "top": lot.get("top", {}), "tea_set": lot.get("tea_set", false), "tea_put": lot.get("tea_put", false), "snug": lot.get("snug", false), "spots": lot.get("spots", {}), "off": lot.get("off", {}).keys(), "rooms": lot.get("rooms", []), "ready": ready, "halls": halls, "bench": bench, "nest": Nest.done, "won": g_won(), "mach": Gears.data()}.merged(Grow.data())


# из сохранения или из письма друга: битое отбрасываем
static func restore(d) -> void:
	fresh()
	if not d is Dictionary:
		return
	ready = d.get("ready", false) is bool and d.get("ready", false)
	halls = d.get("halls", false) is bool and d.get("halls", false)
	bench = not ready or d.get("bench", false) is bool and d.get("bench", false)
	Nest.restore(d, ready)
	if d.get("dug") is Array:
		for k in d["dug"]:
			var c := cell(str(k))
			if RANGE.has_point(c) and not ROOM.has_point(c) and not PIPE.has_point(c):
				lot["dug"][key(c)] = true
	lot["rooms"] = Rooms.clean(d.get("rooms"))
	Grow.restore(d)
	lot["spots"] = Furnish.clean_spots(d.get("spots"))
	if d.get("blocks") is Dictionary:
		for k in d["blocks"]:
			var b = d["blocks"][k]
			var c := cell(str(k))
			if b is Array and b.size() == 2 and b[0] is String and B.LIST.has(str(b[0])) and (Furnish.hang_ok(c) if B.LIST[str(b[0])].has("hang") else open(c) and not kept(c)):
				lot["blocks"][key(c)] = [str(b[0]), int(B.LIST[str(b[0])]["hp"])]
	lot["turns"] = Turns.clean(d.get("turns"), lot["blocks"])
	lot["top"] = Tableware.clean(d.get("top"), lot["blocks"])
	lot["tea_set"] = bool(d.get("tea_set", false))
	lot["tea_put"] = bool(d.get("tea_put", false))
	lot["snug"] = bool(d.get("snug", false))
	if d.get("floors") is Dictionary:
		for k in d["floors"]:
			if B.FLOORS.has(str(d["floors"][k])) and open(cell(str(k))):
				lot["floors"][key(cell(str(k)))] = str(d["floors"][k])
	if d.get("off") is Array:
		for k in d["off"]:
			if lot["blocks"].has(str(k)):
				lot["off"][str(k)] = true
	lot["boxes"] = load("res://coffer.gd").clean(d.get("boxes"), lot["blocks"])
	Gears.restore(d.get("mach"))
	rebuild()


# старое сохранение: кухня, кузница и стойки стояли на участке. Теперь ждут в запасе и ставятся в логове даром
static func take_home(lots: Array, crates: Dictionary) -> void:
	for l in lots:
		if l["own"] != "":
			continue
		for k in l["blocks"].keys():
			var id: String = l["blocks"][k][0]
			if id in WORK:
				l["blocks"].erase(k)
				crates[id] = mini(99, int(crates.get(id, 0)) + 1)
				news += 1


# один раз: и в новой игре, и в старом сохранении. Что уже построено, не трогаем, своё из запаса идёт первым
static func furnish(g) -> void:
	if g.foreign:
		return
	if not ready and Nest.grows(g) and lot["blocks"].is_empty() and lot["dug"].is_empty() and g.runs <= 3 and g.Bosses.beaten.is_empty() and news == 0:
		halls = true
		ready = true
		Nest.start(g)
		rebuild()
		return
	var first := not ready
	if first:
		Nest.done = Nest.all()
	if not bench:
		bench = true
		if halls and not _place(g, "workbench", Vector2i(15, 3)):
			g.Yard.crates["workbench"] = int(g.Yard.crates.get("workbench", 0)) + 1
		rebuild()
	# без верстака ничего не сделать: разобрал его в старой игре — вернулся
	if ready and Nest.has("bench") and g.Yard.stock(g, "workbench") <= 0 and not lot["blocks"].values().any(func(b): return b[0] == "workbench"):
		g.Yard.crates["workbench"] = 1
	if not halls:
		_halls(g)
	elif ready:
		return
	ready = true
	for q in START:
		# в старом сохранении даром встаёт только новое: разобранное хозяином назад не ставим
		if first or q[0] in ["tandir", "jug", "workbench"]:
			_place(g, q[0], q[1])
	rebuild()


# true — стоит
static func _place(g, id: String, where: Vector2i) -> bool:
	if lot["blocks"].values().any(func(b): return b[0] == id):
		return true
	var spots := [where]
	for y in [0, 6, 5, 1]:
		for x in ROOM.size.x:
			spots.append(Vector2i(x, y))
	for c: Vector2i in spots:
		if fits(g, [id, c, false]):
			g.Yard._use_stock(g, id)
			lot["blocks"][key(c)] = [id, int(B.LIST[id]["hp"])]
			return true
	return false


# подарок встаёт только на свои места: куда попало (на место стойки) его не суём, не вышло — попробуем в другой раз
static func _place_at(g, id: String, spots: Array) -> bool:
	for c: Vector2i in spots:
		if fits(g, [id, c, false]):
			g.Yard._use_stock(g, id)
			lot["blocks"][key(c)] = [id, int(B.LIST[id]["hp"])]
			rebuild()
			return true
	return false


# вырыть кухню и мастерскую, постелить пол и перенести туда очаг и кузницу
static func _halls(g) -> void:
	halls = true
	for tile in HALLS:
		for r: Rect2i in HALLS[tile]:
			for x in range(r.position.x, r.end.x):
				for y in range(r.position.y, r.end.y):
					var k := key(Vector2i(x, y))
					lot["dug"][k] = true
					if not lot["floors"].has(k):
						lot["floors"][k] = tile
	for id in BEFORE:
		var old := key(BEFORE[id])
		var spot: Vector2i = START.filter(func(q): return q[0] == id)[0][1]
		if lot["blocks"].get(old, [""])[0] == id and not lot["blocks"].has(key(spot)):
			lot["blocks"][key(spot)] = lot["blocks"][old]
			lot["blocks"].erase(old)
	for c: Vector2i in LIGHTS:
		if not lot["blocks"].has(key(c)):
			lot["blocks"][key(c)] = ["lantern", int(B.LIST["lantern"]["hp"])]


static func key(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


static func cell(k: String) -> Vector2i:
	return Vector2i(int(k.get_slice(",", 0)), int(k.get_slice(",", 1)))


static func at(p: Vector2) -> Vector2i:
	return Vector2i((p / TS).floor()) - ORG


static func box(c: Vector2i) -> Rect2:
	return Rect2(Vector2(ORG + c) * TS, Vector2(TS, TS))


static func foot(c: Vector2i) -> Vector2:
	return (Vector2(ORG + c) + Vector2(0.5, 1.0)) * TS


static func open(c: Vector2i) -> bool:
	return ROOM.has_point(c) or lot["dug"].has(key(c))


# клетки, где уже стоят туннель, сундучок, чучело и тайник под ковром
static func kept(c: Vector2i) -> bool:
	return Furnish.TUNNEL.has_point(c) or Furnish.fixed_at(c) != ""


static func fits(g, q: Array) -> bool:
	var c: Vector2i = q[1]
	if q[0] == "cart":
		return Gears.Rails.can_put(c)
	if not q[2] and B.LIST[q[0]].has("hang"):
		return Furnish.hang_ok(c) and not lot["blocks"].has(key(c))
	if not open(c):
		return false
	if q[2]:
		return lot["floors"].get(key(c), "") != q[0]
	if q[0] in Gears.BY_WALL and open(c + Vector2i.UP):
		return false
	if kept(c) or lot["blocks"].has(key(c)) or B.LIST[q[0]].get("one", false) and lot["blocks"].values().any(func(b): return b[0] == q[0]):
		return false
	return not B.LIST[q[0]].get("solid", false) or not box(c).grow(13.0).has_point(g.den.pos)


# может ли вор стоять здесь: сам не в стене и плечами её не задевает
static func can_stand(p: Vector2) -> bool:
	for d: Vector2 in [Vector2(-14, -8), Vector2(14, -8), Vector2(-14, 4), Vector2(14, 4)]:
		if not open(at(p + d)):
			return false
	return true


static func clear_at(p: Vector2) -> bool:
	return can_stand(p) and not solids.any(func(r): return r.has_point(p))


# у наковальни встаём сбоку, но не в стену и не в соседнюю вещь
static func beside(p: Vector2, was: Vector2) -> Vector2:
	for d in [-48.0, 48.0]:
		if clear_at(p + Vector2(d, 10)):
			return p + Vector2(d, 10)
	return was


# ---------- всё, что построено и выкопано ----------

static func rebuild() -> void:
	Gears.dirty = true
	things = []
	solids = []
	lamps = []
	carpets = []
	for k in lot["blocks"]:
		var id: String = lot["blocks"][k][0]
		var d: Dictionary = B.LIST[id]
		var p := foot(cell(k)) - Vector2(0, 2)
		things.append({"kind": "block", "block": k, "id": id, "pos": p})
		if d.get("solid", false):
			solids.append(box(cell(k)) if d.get("wall", false) else Rect2(box(cell(k)).position + Vector2(4, 14), Vector2(40, 32)))
		if (id in ["horn", "kazan", "tandir", "lamp", "lantern"] or d.has("light")) and not lot.get("off", {}).has(k):
			lamps.append(Vector4(p.x, p.y - 26.0, 240.0 if id in ["horn", "kazan", "tandir"] else 330.0, 0.8))
		var wide: Array = Turns.size(Furnish.size_of(id), Turns.of(lot, k))
		if not wide.is_empty():
			carpets.append([id, Furnish.spread(cell(k), wide), cell(k), Turns.of(lot, k)])
	things.append_array(Rooms.things())
	for r in Rooms.near() if ready else []:      # у заколоченного лаза чуть светлее: его видно издалека
		var way: Vector2 = Rooms.mouth(r)
		lamps.append(Vector4(way.x, way.y - 4.0, 190.0, 0.7))
	if Nest.has("trophies"):      # трофеи подсвечены
		for p in Nest.PRIZES:
			lamps.append(Vector4(foot(p["at"]).x, foot(p["at"]).y - 50.0, 200.0, 0.7))
	lamps.append_array(Grow.lamps())
	faces = []
	rims = []
	area = Rect2(box(Vector2i.ZERO).position, Vector2(ROOM.size) * TS)
	for k in lot["dug"]:
		var c := cell(k)
		area = area.merge(box(c))
		if not open(c + Vector2i.UP):
			faces.append(c + Vector2i.UP)
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			if not open(c + d):
				rims.append([c, d])


# ---------- копать ----------

# сам ещё ничего не рыл: только готовые комнаты
static func untouched() -> bool:
	var n := 0
	if halls:
		for list in HALLS.values():
			for r: Rect2i in list:
				n += r.get_area()
	return lot["dug"].size() <= n + Rooms.cells() + Grow.cells()


static func hard(c: Vector2i) -> int:
	var far := maxi(maxi(-c.x, c.x - ROOM.end.x + 1), maxi(-c.y, c.y - ROOM.end.y + 1))
	return clampi(3 + far / 4, 3, 6)


static func can_dig(c: Vector2i) -> bool:
	return RANGE.has_point(c) and not open(c) and not PIPE.has_point(c) and [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(d): return open(c + d))


static func _near(g, c: Vector2i) -> bool:
	var r := box(c)
	return g.den.pos.distance_to(g.den.pos.clamp(r.position, r.end)) <= REACH


static func pointer(g) -> Vector2:
	return aim if aim != Vector2.INF else g.den.mouse(g)


# стена под курсором. Северная стена высокая: её верх тоже считается
static func by_mouse(g) -> Vector2i:
	var c := at(pointer(g))
	for q: Vector2i in [c, c + Vector2i.DOWN]:
		if can_dig(q) and _near(g, q):
			return q
	return NONE


# taken: рука занята вещью рядом, ЛКМ досталась ей
static func dig_input(g, _near_it: Dictionary, taken: bool) -> void:
	hot = NONE
	if g.foreign:
		return
	var m := by_mouse(g) if not taken else NONE
	hot = m
	if swing > 0.0:
		return
	if m != NONE and g.inp.get("attack", false):
		strike(g, m)


static func strike(g, c: Vector2i) -> void:
	swing = BEAT
	var mid := box(c).get_center()
	g.den.face = g.den.pos.direction_to(mid)
	g.den.used = true
	var k := key(c)
	cracks[k] = int(cracks.get(k, 0)) + g.Copper.bite(g, "pick")
	_spray(g.den.pos.lerp(mid, 0.55) + Vector2(0, -16), 5)
	if int(cracks[k]) < hard(c):
		g._sfx("stone_hit", null, -4.0)
		return
	dig(g, c)


static func dig(g, c: Vector2i) -> void:
	cracks.erase(key(c))
	unhang(g, key(c))
	lot["dug"][key(c)] = true
	rebuild()
	var rock := hash(key(c)) % 2 == 0
	g.Pouch.pick(g, "clay", 2)
	if rock:
		g.Pouch.pick(g, "stone", 1)
	g._sfx("crash", null, -8.0)
	_spray(box(c).get_center(), 14)
	g.den.pop("+2 глина" + ("  +1 камень" if rock else ""), g.den.pos + Vector2(0, -100))
	dirty = 2.0


# стену сносят: то, что на ней висело, уходит в запас
static func unhang(g, k: String) -> void:
	if lot["blocks"].has(k):
		var id: String = lot["blocks"][k][0]
		g.Pouch.Hoard.add(g, id)
		lot["blocks"].erase(k)
		lot.get("turns", {}).erase(k)
		lot.get("top", {}).erase(k)


static func _spray(p: Vector2, n: int) -> void:
	for i in n:
		chips.append({"p": p + Vector2(randf_range(-14, 14), randf_range(-10, 10)), "v": Vector2(randf_range(-90, 90), randf_range(-150, -40)), "t": randf_range(0.35, 0.6), "s": 3.0 if i % 3 else 6.0, "c": i % 3})


static func tick(g, dt: float) -> void:
	Nest.tick(g, dt)
	swing = maxf(0.0, swing - dt)
	Gears.tick(g, dt)
	for p in chips:
		p["t"] -= dt
		p["v"].y += 520.0 * dt
		p["p"] += p["v"] * dt
	chips = chips.filter(func(p): return p["t"] > 0.0)
	if dirty > 0.0:
		dirty -= dt
		if dirty <= 0.0:
			g._save()


# ушёл из логова: выкопанное сохраняется сразу
static func leave(g) -> void:
	hot = NONE
	chips = []
	if dirty > 0.0:
		dirty = -1.0
		g._save()


# ---------- рисование ----------

static func draw_ground(g, c: CanvasItem) -> void:
	var view := Rect2(g.den.cam(g), Vector2(1280, 720)).grow(100.0)
	for k in lot["dug"]:
		var q := cell(k)
		if view.has_point(box(q).position):
			Art.ground(c, box(q), hash(k) % 4)
	for k in lot["floors"]:
		var q := cell(k)
		if not view.has_point(box(q).position):
			continue
		if String(lot["floors"][k]).begins_with("rug"):
			Furnish.draw_tile(c, lot["floors"], q, lot["floors"][k], box(q))
		else:
			c.draw_texture_rect(B.tex("floor:" + lot["floors"][k]), box(q), false)
	for q: Vector2i in faces:
		if view.has_point(box(q).position):
			Art.face(c, box(q), hash(key(q)) % 4, not open(q + Vector2i.UP), posmod(q.x, 3) == 0)
	for it in rims:
		if view.has_point(box(it[0]).position):
			Art.rim(c, box(it[0]), it[1])
	Grow.draw_ground(c, view)
	Rooms.draw_ground(g, c)
	for it in carpets:
		if Furnish.carry != key(it[2]):
			Furnish.draw_rug(c, it[0], it[1], Color.WHITE, it[3] == 1)
	for k in lot["blocks"]:
		if lot["blocks"][k][0] in Gears.FLAT and Furnish.carry != k and view.has_point(box(cell(k)).position):
			Gears.Art.ground(g, c, k, foot(cell(k)), lot["blocks"][k][0])
	if g.Yard.building:
		for it in carpets:          # за эту точку ковёр берут
			c.draw_circle(box(it[2]).get_center(), 9.0, Color("241a2b"))
			c.draw_circle(box(it[2]).get_center(), 6.0, Color("efbe75"))
		for y in range(RANGE.position.y, RANGE.end.y):
			for x in range(RANGE.position.x, RANGE.end.x):
				var q := Vector2i(x, y)
				if open(q) and view.has_point(box(q).position):
					c.draw_rect(box(q), Color(1.0, 0.45, 0.4, 0.10) if Furnish.TUNNEL.has_point(q) else Color(1, 0.95, 0.8, 0.12), Furnish.TUNNEL.has_point(q), -1.0 if Furnish.TUNNEL.has_point(q) else 1.0)
	elif hot != NONE:
		Art.mark(c, box(hot), float(cracks.get(key(hot), 0)) / hard(hot), g.time)


static func draw_over(c: CanvasItem) -> void:
	for p in chips:
		c.draw_rect(Rect2((p["p"] / 3.0).round() * 3.0, Vector2(p["s"], p["s"])), Art.CHIP[p["c"]])
