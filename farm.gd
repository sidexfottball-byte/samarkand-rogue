extends RefCounted
# Огород по образцу Stardew Valley. На своём участке внизу полоса: кетмень, кумган с водой, семена, удобрения,
# поливалка и пугало. Выбрал и щёлкай по клеткам (или веди с зажатой кнопкой); ПКМ убирает из рук.
# Без воды не растёт, но и не гибнет. У каждой культуры свои времена года: не в сезон вянет.
# Урожай бывает отборный и золотой. Поливалка поит четыре клетки рядом, пугало отгоняет ворон.
const Pix := preload("res://pix.gd")
const F := preload("res://fine.gd")
const Seasons := preload("res://seasons.gd")
const Garden := preload("res://garden.gd")
const Art := preload("res://farm_art.gd")

const CAN := 12           # поливов в кумгане
const SEASONS := {"sabzi": [0, 1, 2], "piyoz": [0, 1], "turp": [0, 1, 2, 3], "qovun": [0, 1], "tarvuz": [0, 1], "qovoq": [0, 1, 2]}
const TOOLS := ["hoe", "can", "sabzi", "piyoz", "turp", "qovun", "tarvuz", "qovoq", "navoz", "kul", "sprinkler", "scarecrow"]
const NAMES := {"hoe": "Кетмень", "can": "Кумган", "navoz": "Навоз: урожай лучше", "kul": "Зола: на день быстрее", "sprinkler": "Поливалка: четыре клетки рядом", "scarecrow": "Пугало: от ворон"}
const PRICE := {"navoz": 2, "kul": 3, "sprinkler": 30, "scarecrow": 15}
const GRADE := ["", "отборный", "золотой"]
const REACH := 118.0
const SCARE := 4          # на столько клеток пугало гоняет ворон
const FLOCK := 6          # столько грядок вороны не замечают
const STRIP := Rect2(331, 586, 618, 60)

static var tool := ""
static var water := CAN
static var gave: Array = []        # каким участкам уже поставлен кувшин
static var last := Vector2i(999, 999)
static var luck := -1.0            # для проверок: вместо случая


static func data() -> Dictionary:
	return {"water": water, "gave": gave}


static func restore(d) -> void:
	tool = ""
	water = CAN
	gave = []
	last = Vector2i(999, 999)
	if d is Dictionary:
		water = clampi(int(d.get("water", CAN)), 0, CAN)
		if d.get("gave") is Array:
			gave = d["gave"].map(func(q): return String(q))


# ---------- правила ----------

static func in_season(g, crop: String, season := -1) -> bool:
	return not SEASONS.has(crop) or (g.season() if season < 0 else season) in SEASONS[crop]


static func when(crop: String) -> String:
	var list: Array = SEASONS.get(crop, [0, 1, 2, 3])
	return "круглый год" if list.size() == 4 else ", ".join(list.map(func(s): return Seasons.NAMES[s]))


static func fill() -> bool:
	if water >= CAN:
		return false
	water = CAN
	return true


# посадить в пустую землю: удобрение, что лежит в ней, остаётся
static func sow(g, b: Dictionary, crop: String) -> void:
	b.merge({"crop": crop, "grow": 0, "dry": 0, "watered": g.day_n - 1, "rot": false, "v": 1, "miss": 0, "fert": String(b.get("fert", ""))}, true)


static func quality(b: Dictionary) -> int:
	var rich: bool = String(b.get("fert", "")) == "navoz"
	var gold := 0.15 if rich else 0.04
	var silver := 0.35 if rich else 0.14
	if b.has("v") and int(b.get("miss", 0)) == 0:      # поливал каждый день
		gold += 0.05
		silver += 0.1
	var r := randf() if luck < 0.0 else luck
	return 2 if r < gold else (1 if r < gold + silver else 0)


# насколько вырастет за политый день
static func step(b: Dictionary) -> int:
	return 1 if String(b.get("fert", "")) == "kul" and int(b["grow"]) == 0 else 0


static func _near(k: String, q: String, r: int) -> bool:
	return maxi(absi(int(k.get_slice(",", 0)) - int(q.get_slice(",", 0))), absi(int(k.get_slice(",", 1)) - int(q.get_slice(",", 1)))) <= r


static func _all(g, lot: Dictionary, id: String) -> Array:
	return lot["blocks"].keys().filter(func(k): return lot["blocks"][k][0] == id and g.Yard.whole(lot, k))


# утро дня d, до роста: поливалки поят четыре клетки вокруг
static func before(g, d: int) -> void:
	for lot in g.Yard.own(g):
		var beds: Dictionary = lot.get("beds", {})
		for s in _all(g, lot, "sprinkler"):
			var c: Vector2i = g.Yard.cell(s)
			for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var k: String = g.Yard.key(c + way)
				if beds.has(k):
					beds[k]["watered"] = maxi(int(beds[k]["watered"]), d)


# после роста: что не в сезон, вянет; большой огород без пугала клюют вороны
static func after(g, d: int) -> Array:
	var news := []
	var season: int = Seasons.of_day(d + 1) if g.season_force < 0 else g.season_force
	for lot in g.Yard.own(g):
		var beds: Dictionary = lot.get("beds", {})
		var wilted := 0
		for k in beds:
			var b: Dictionary = beds[k]
			if b.has("v") and b["crop"] != "" and not b["rot"] and int(b["grow"]) < int(g.CROPS[b["crop"]]["days"]) and not in_season(g, b["crop"], season):
				b["rot"] = true
				wilted += 1
		if wilted > 0:
			news.append("не по сезону завяло грядок: %d" % wilted)
		var live: Array = beds.keys().filter(func(k): return lot["blocks"].get(k, ["", 0])[0] == "bed" and beds[k]["crop"] != "" and not beds[k]["rot"])
		if live.size() <= FLOCK:
			continue
		var scare := _all(g, lot, "scarecrow")
		var open: Array = live.filter(func(k): return not scare.any(func(q): return _near(k, q, SCARE)))
		if open.is_empty() or F.h(d, live.size(), 7) > 0.5:
			continue
		var b: Dictionary = beds[open[int(F.h(d, 3, 11) * open.size()) % open.size()]]
		news.append("вороны склевали: %s. Поставь пугало" % String(g.CROPS[b["crop"]]["name"]).to_lower())
		b.merge({"crop": "", "grow": 0, "dry": 0, "watered": 0, "rot": false}, true)
	return news


# ---------- дело ----------

static func lot_of(g) -> Dictionary:
	return g.Stead.lot_here(g) if g.mode == "play" else {}


static func cell_of(g, at: Vector2) -> Vector2i:
	return Vector2i((at / 48.0).floor()) - g.Yard.org(g)


static func centre(g, c: Vector2i) -> Vector2:
	return g.Yard.foot(g, c) - Vector2(0, 24)


static func price(g, id: String) -> int:
	return Garden.cost(g, id) if SEASONS.has(id) else int(PRICE.get(id, 0))


static func _say(g, text: String, at: Vector2) -> void:
	g._float(text, at + Vector2(-70, -40), Color("ffe7a8"))


static func _pay(g, n: int, at: Vector2) -> bool:
	if n == 0 or g.Yard._pay(g, n):
		return true
	_say(g, "Нужно монет: %d" % n, at)
	return false


# кумган пуст, а воды на участке нет: ставим у грядок кувшин, один раз
static func _jug(g, lot: Dictionary) -> bool:
	if g.foreign or lot["id"] in gave or lot["blocks"].values().any(func(b): return b[0] in ["jug", "water"]):
		return false
	for k in lot["blocks"]:
		if not lot["blocks"][k][0] in ["bed", "arable"]:
			continue
		for way: Vector2i in [Vector2i(-1, 0), Vector2i(-2, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 2)]:
			var c: Vector2i = g.Yard.cell(k) + way
			if g.Yard.fits(g, lot, ["jug", c, false]):
				lot["blocks"][g.Yard.key(c)] = ["jug", int(g.Yard.B.LIST["jug"]["hp"])]
				gave.append(lot["id"])
				g.Yard.rebuild(g)
				return true
	return false


static func _place(g, lot: Dictionary, c: Vector2i, id: String) -> void:
	lot["blocks"][g.Yard.key(c)] = [id, int(g.Yard.B.LIST[id]["hp"])]
	g.Yard.rebuild(g)


static func _remove(g, lot: Dictionary, k: String) -> void:
	lot["blocks"].erase(k)
	lot.get("beds", {}).erase(k)
	g.Yard.rebuild(g)


# то, что в руке, по клетке c. true: сделано
static func apply(g, lot: Dictionary, c: Vector2i) -> bool:
	var k: String = g.Yard.key(c)
	var at := centre(g, c)
	var id: String = lot["blocks"][k][0] if lot["blocks"].has(k) else ""
	var soil: bool = id in ["bed", "arable"] and g.Yard.whole(lot, k)
	var b: Dictionary = g.Stead.bed(lot, k) if soil else {}
	var how := ""
	if tool == "hoe" and id in ["bed", "arable", "sprinkler", "scarecrow"] and int(lot["blocks"][k][1]) <= 0:
		lot["blocks"][k][1] = int(g.Yard.B.LIST[id]["hp"])      # разбойники сломали: кетмень чинит даром, посаженное на месте
		g.Yard.rebuild(g)
		_say(g, "Снова целая" if id == "bed" else "Починил", at)
		how = "hoe"
	elif tool == "hoe":
		if id == "" and g.Yard.fits(g, lot, ["bed", c, false]):
			_place(g, lot, c, "bed")
			g.Stead.bed(lot, k)
		elif id in ["sprinkler", "scarecrow"]:
			_remove(g, lot, k)
			g.hero.coins += int(PRICE[id])
			_say(g, "Убрал: +%d" % int(PRICE[id]), at)
		elif id == "bed" and b.get("rot", false):
			b.merge({"crop": "", "grow": 0, "dry": 0, "watered": 0, "rot": false}, true)
		elif id == "bed" and b.get("crop", "?") == "":
			_remove(g, lot, k)
		else:
			return false
		how = "hoe"
	elif tool == "can":
		if id in ["jug", "water"] or id == "" and g.Needs.spring(g) != "":
			_say(g, "Кумган полон" if not fill() else "Набрал воды", at)
			g._sfx("splash", null, -8.0)
			return true
		if not soil or g._bed_state(b) != "grow":
			return false
		if int(b["watered"]) >= g.day_n:
			return false
		if water <= 0:
			_say(g, "Кумган пуст: поставил у грядок кувшин" if _jug(g, lot) else "Кумган пуст: набери у воды", at)
			return false
		water -= 1
		b["watered"] = g.day_n
		how = "water"
	elif SEASONS.has(tool):
		if id != "bed" or not soil or g._bed_state(b) != "empty":
			return false
		if not in_season(g, tool):
			_say(g, "Не сезон: растёт " + when(tool), at)
			return false
		if not _pay(g, price(g, tool), at):
			return false
		Garden.sown(tool)
		sow(g, b, tool)
		how = "sow"
	elif tool in ["navoz", "kul"]:
		if not soil or b["rot"] or int(b["grow"]) > 0 or String(b.get("fert", "")) != "":
			return false
		if not _pay(g, price(g, tool), at):
			return false
		b["fert"] = tool
		how = "sow"
	elif tool in ["sprinkler", "scarecrow"]:
		if id == "bed" and b.get("crop", "?") == "":
			_remove(g, lot, k)
		elif id != "":
			return false
		if not g.Yard.fits(g, lot, [tool, c, false]) or not _pay(g, price(g, tool), at):
			return false
		_place(g, lot, c, tool)
		how = "hoe"
	else:
		return false
	g.hero.ride = null if Garden.on(g) else g.hero.ride
	Garden.show(g, lot, how, at, "")
	g._save()
	return true


# ---------- полоса и мышь ----------

static func near_farm(g, lot: Dictionary) -> bool:
	return lot["blocks"].keys().any(func(k): return lot["blocks"][k][0] in ["bed", "arable", "sprinkler", "scarecrow"] and g.hero.pos.distance_to(g.Yard.foot(g, g.Yard.cell(k))) < 150.0)


static func shown(g) -> bool:
	var lot := lot_of(g)
	if lot.is_empty() or g.Yard.building or g.Talk.on != null or g.pause.open != "" or g.hero.dead or g.Stead.busy(g) or not g.Stage.on.is_empty():
		return false
	if g.enemies.any(func(e): return not e.dead and not g._is_civ(e) and e.state == "chase"):
		return false
	return tool != "" or near_farm(g, lot)


static func strip_box(i: int) -> Rect2:
	return Rect2(STRIP.position.x + 7 + i * 51.0, STRIP.position.y + 7, 47, 46)


static func strip_at(screen: Vector2) -> int:
	for i in TOOLS.size():
		if strip_box(i).has_point(screen):
			return i
	return -1


static func pick(g, id: String) -> void:
	tool = "" if tool == id else id
	if SEASONS.has(id):
		g.seed_pick = id
	g._sfx("ui_move", null, -8.0)


# каждый кадр до хода вора: щелчки по полосе и по клеткам забирает себе
static func input(g, screen := Vector2.INF, world := Vector2.INF) -> void:
	if not shown(g):
		tool = ""
		return
	if screen == Vector2.INF:
		screen = g.get_viewport().get_mouse_position()
		world = g.world.get_local_mouse_position()
	var click: bool = g.inp.get("left_click", false)
	var held: bool = g.inp.get("attack", false)
	if click and STRIP.has_point(screen):
		var i := strip_at(screen)
		if i >= 0:
			pick(g, TOOLS[i])
		_eat(g)
		return
	if tool == "":
		return
	var away: bool = g.inp.get("throw", false)
	_eat(g)
	if away:
		tool = ""
		return
	if not (click or held) or STRIP.has_point(screen):
		last = Vector2i(999, 999)
		return
	var c := cell_of(g, world)
	if not click and c == last:
		return
	if Garden.on(g) and g.hero.ride["t"] < 0.4:
		return
	last = c
	if g.hero.pos.distance_to(centre(g, c)) > REACH:
		if click:
			_say(g, "Подойди ближе", centre(g, c))
		return
	apply(g, lot_of(g), c)


static func _eat(g) -> void:
	for k in ["attack", "left_click", "left_double", "throw", "wall"]:
		g.inp[k] = false


# ---------- вид ----------

# клетка под курсором, пока что-то в руке
static func draw_over(g, c: CanvasItem) -> void:
	if tool == "" or not shown(g):
		return
	var at := cell_of(g, g.world.get_local_mouse_position())
	var far: bool = g.hero.pos.distance_to(centre(g, at)) > REACH
	var r := Rect2(g.Yard.foot(g, at) - Vector2(23, 47), Vector2(46, 46))
	c.draw_rect(r, Color(1.0, 0.45, 0.35, 0.8) if far else Color(1.0, 0.9, 0.55, 0.9), false, 2.0)
	var t := icon(g, tool)
	c.draw_texture_rect(t, Rect2((r.get_center() - t.get_size() * 0.75 + Vector2(20, -18)).round(), t.get_size() * 1.5), false, Color(1, 1, 1, 0.9))


# у семян на значке сам плод: мешочки все на одно лицо
static func icon(g, id: String) -> Texture2D:
	return Pix.tex(g.GOODS[g.Supply.GOOD[id]]["spr"]) if SEASONS.has(id) else Art.tex(id)


static func draw_hud(g, c: CanvasItem) -> void:
	if not shown(g):
		return
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
	var font := ThemeDB.fallback_font
	c.draw_rect(STRIP, Color(0.06, 0.1, 0.12, 0.92))
	c.draw_rect(STRIP, Color("8a6b55"), false, 1.5)
	for i in TOOLS.size():
		var id: String = TOOLS[i]
		var r := strip_box(i)
		var lit: bool = r.has_point(mouse) or tool == id
		c.draw_rect(r, Color("243e42") if lit else Color("192b31"))
		c.draw_rect(r, Color("ffe7a8") if tool == id else (Color("8ed3c7") if lit else Color("385758")), false, 2.0 if tool == id else 1.0)
		var t := icon(g, id)
		var k: float = minf(32.0 / t.get_width(), 32.0 / t.get_height())
		var s: Vector2 = t.get_size() * k
		c.draw_texture_rect(t, Rect2((r.get_center() - s * 0.5 - Vector2(0, 4)).round(), s), false, Color.WHITE if in_season(g, id) else Color(0.4, 0.4, 0.46))
		var note := ""
		if id == "can":
			c.draw_rect(Rect2(r.position + Vector2(5, r.size.y - 8), Vector2(37, 4)), Color("10202c"))
			c.draw_rect(Rect2(r.position + Vector2(5, r.size.y - 8), Vector2(37.0 * water / CAN, 4)), Color("5ac8f0"))
		elif SEASONS.has(id) and Garden.own(id) > 0:
			note = str(Garden.own(id))
		elif price(g, id) > 0:
			note = "%dм" % price(g, id)
		if note != "":
			c.draw_string(font, r.position + Vector2(0, r.size.y - 3), note, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 3, 12, Color("9ff0b0") if SEASONS.has(id) and Garden.own(id) > 0 else Color("f4d03f"))
	var i := strip_at(mouse)
	var word := line(g, TOOLS[i] if i >= 0 else tool)
	if word != "":
		c.draw_string_outline(font, Vector2(0, STRIP.position.y - 8), word, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 16, 5, Color("1b1014"))
		c.draw_string(font, Vector2(0, STRIP.position.y - 8), word, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 16, Color("ffe7a8"))


static func line(g, id: String) -> String:
	if id == "":
		return ""
	if SEASONS.has(id):
		return "%s: %s%s" % [g.CROPS[id]["name"], when(id), "" if in_season(g, id) else " · сейчас не сезон"]
	if id == "can":
		return "Кумган: вода %d из %d · набрать: щёлкни по кувшину, хаузу, колодцу или арыку" % [water, CAN]
	if id == "hoe":
		return "Кетмень: вскопать грядку; по пустой грядке, пугалу или поливалке — убрать"
	return NAMES[id]
