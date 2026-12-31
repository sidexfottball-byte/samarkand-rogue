extends RefCounted
# Материал и стройки. Тополя в кишлаке, глина у реки, обжиг кирпича у мастеров, камень и руда под кладбищем.
# В каждом месте строят два дома: у прораба можно подработать, доски и кирпич можно стянуть, но увидят — стража не простит.
# Ночью разбойники ломятся в чужие дома: прогонишь — квартал запомнит. Не успел — дом стоит в пробоинах два-три дня, пока его чинят.
const TS := 48.0
const Pix := preload("res://pix.gd")
const F := preload("res://fine.gd")
const B := preload("res://blocks.gd")
const Yard := preload("res://yard.gd")
const Talk := preload("res://talk.gd")
const Fest := preload("res://fest.gd")
const Places := preload("res://places.gd")
const Builders := preload("res://builders.gd")
# что где растёт и копается, в клетках места: вид, x, y
const NODES := {
	"village": [["poplar", 9, 38], ["poplar", 13, 30], ["poplar", 27, 36], ["poplar", 39, 30], ["poplar", 56, 38], ["poplar", 50, 29], ["clay", 22, 35], ["clay", 8, 35], ["clay", 40, 21]],
	"craft": [["clay", 9, 40], ["clay", 24, 40], ["clay", 40, 40], ["clay", 54, 33], ["kiln", 30, 12], ["poplar", 34, 33]],
	"mahalla": [["poplar", 8, 33], ["poplar", 16, 40], ["poplar", 27, 33]], "slums": [["clay", 20, 20]], "oldgrave": [["rock", 34, 30], ["rock", 47, 28]], "observatory": [["rock", 20, 34], ["rock", 43, 33]]}
const KIND := {
	"poplar": {"label": "Рубить тополь", "res": "wood", "n": 4, "hits": 3, "sound": "stick", "back": 2, "noise": 4.0, "col": 13.0, "left": "stump"},
	"clay": {"label": "Копать глину", "res": "clay", "n": 5, "hits": 2, "sound": "thud", "back": 1, "noise": 2.0, "col": 0.0, "left": "dug"},
	"rock": {"label": "Колоть камень", "res": "stone", "n": 4, "hits": 4, "sound": "stone_hit", "back": 3, "noise": 5.0, "col": 18.0, "left": "gravel"},
	"ore_cu": {"label": "Бить жилу", "res": "ore_cu", "n": 2, "hits": 5, "sound": "anvil", "back": 3, "noise": 5.0, "col": 18.0, "left": "gravel"},
	"ore": {"label": "Бить жилу", "res": "ore", "n": 2, "hits": 5, "sound": "anvil", "back": 3, "noise": 5.0, "col": 18.0, "left": "gravel"}}
const STEPS := 12                   # столько дней строят дом
const HEAL := 3                     # за столько чинят
const PAY := 12
const LOADS := 5

static var on := false              # в проверках сам по себе не идёт
static var off := false
static var taken := {}              # что срубил и выкопал: место и номер -> день
static var ruins := {}              # дом -> день разгрома
static var hurried := {}            # стройка -> день, когда ей заплатили за спешку
static var lifted := {}             # стройка -> [день, сколько стянул]
static var job := {}                # подработка: {id, left, hand}
static var raid := {}
static var night_n := -1
static var wait := 0.0
static var tip := false             # куплена наводка у скупщика


static func restore(d) -> void:
	taken = {}
	ruins = {}
	lifted = {}
	hurried = {}
	job = {}
	raid = {}
	night_n = -1
	tip = false
	if d is Dictionary:
		for k in d.get("taken", {}):
			taken[String(k)] = int(d["taken"][k])
		for k in d.get("ruins", {}):
			ruins[String(k)] = int(d["ruins"][k])
		night_n = int(d.get("night", -1))
		tip = bool(d.get("tip", false))
		for k in d.get("lifted", {}):
			var q = d["lifted"][k]
			if q is Array and q.size() == 2:
				lifted[String(k)] = [int(q[0]), int(q[1])]
		for k in d.get("hurried", {}):
			hurried[String(k)] = int(d["hurried"][k])
		if String(d.get("raid", "")) != "":      # закрыл игру посреди налёта: дом не отстояли
			ruins[String(d["raid"])] = maxi(night_n, 1)


static func data() -> Dictionary:
	return {"taken": taken, "ruins": ruins, "night": night_n, "tip": tip, "lifted": lifted, "hurried": hurried, "raid": String(raid["d"]["id"]) if not raid.is_empty() else ""}


# ---------- добыча ----------

static func fill(g, id: String) -> void:
	if id == "bazaar":
		var spot := Fest._free(g, 38, 30, 30.0)
		if spot.x > 0.0:
			var p := Places._use(g, "ledger", spot.x, spot.y, [[Vector2(0, -6), 10.0]], "Доска купцов: кто больше наторговал", func(gm, q): load("res://shop.gd").board(gm, q))
			p["draw"] = func(c, w):
				Pix.shadow(c, w["pos"] + Vector2(0, -3), 22.0, 0.4)
				B.spr(c, "ledger", w["pos"])
	for k in NODES.get(id, []).size():
		var q: Array = NODES[id][k]
		var at := Fest._free(g, q[1], q[2], 30.0)
		if at.x < 0.0:
			continue
		if q[0] == "kiln":
			var p := Places._use(g, "kiln", at.x, at.y, [[Vector2(-14, -10), 20.0], [Vector2(14, -10), 20.0]], "Обжечь кирпич из глины", _burn, true)
			p["draw"] = func(c, w):
				Pix.shadow(c, w["pos"] + Vector2(0, -3), 38.0, 0.4)
				B.spr(c, "kiln", w["pos"])
			p["glow"] = func(): return [p["pos"] + Vector2(0, -14), 170.0, 0.9 + 0.08 * sin(g.time * 9.0), Color(1.0, 0.58, 0.26)]
			continue
		node(g, q[0], at.x, at.y, "%s%d" % [id, k])


static func node(g, kind: String, x: float, y: float, id := "") -> Dictionary:
	var d: Dictionary = KIND[kind]
	var p := Places._use(g, "node", x, y, [[Vector2(0, -6), float(d["col"])]] if float(d["col"]) > 0.0 else [], "%s: %s +%d" % [d["label"], B.RES[d["res"]], int(d["n"])], func(gm, q): gm.Orchard.swing(gm, q))
	p["node"] = kind
	p["nid"] = id
	p["hits"] = int(d["hits"])
	p["shake"] = 0.0
	if id != "" and g.day_n - int(taken.get(id, -99)) < int(d["back"]):
		_bare(p)
	p["draw"] = func(c, q):
		var bare: bool = q.get("bare", false)
		var art: String = d["left"] if bare else kind
		if not bare and kind != "clay":
			Pix.shadow(c, q["pos"] + Vector2(0, -3), 20.0, 0.4)
		q["shake"] = maxf(0.0, q["shake"] - 0.016)
		B.spr(c, art, q["pos"] + Vector2(roundf(sin(g.time * 60.0) * q["shake"] * 14.0), 4))
		g.Supply.plate(g, q)
	return p


static func _bare(p: Dictionary) -> void:
	p["bare"] = true
	p["kind"] = "deco"
	p["label"] = ""
	p["cols"] = []


static func _dig(g, p: Dictionary) -> void:
	var d: Dictionary = KIND[p["node"]]
	if Yard.free_for(g, d["res"]) <= 0:
		g._float("Больше не унести: %d" % Yard.cap(g), g.hero.pos + Vector2(-60, -110), Color("ffb07a"))
		return
	p["hits"] -= g.Copper.bite(g, g.Orchard.TOOL.get(p["node"], "axe"))
	p["shake"] = 0.25
	g.hero.face = (p["pos"] - g.hero.pos).angle()
	g._sfx(d["sound"], p["pos"], -2.0)
	g._noise(p["pos"], float(d["noise"]) * g._quiet_k(), true)
	g.juice.chips(p["pos"] + Vector2(0, -26), 5, [B.TINT[d["res"]], B.TINT[d["res"]].darkened(0.3)], Vector2.DOWN, 0.8, 8.0)
	if p["hits"] > 0:
		return
	if p["nid"] != "":
		taken[p["nid"]] = g.day_n
	_bare(p)
	if not g.net.swapped and not g.foreign:
		g.Supply.did["dig"] = true
	Yard.grab(g, d["res"], int(d["n"]), p["pos"])
	g.juice.dust(p["pos"], 6)


# сырая глина в печи: кирпич выходит один к одному
static func _burn(g, p: Dictionary) -> void:
	var n := int(Yard.bag.get("clay", 0))
	if n <= 0:
		g._say("Печь ждёт глину. Её копают у реки, в этом же квартале и в кишлаке.", 4.0)
		return
	Yard.bag["clay"] = 0
	Yard.bag["brick"] = int(Yard.bag.get("brick", 0)) + n
	g._sfx("fire_hit", p["pos"], -4.0)
	g._float("+%d кирпич" % n, p["pos"] + Vector2(-30, -110), B.TINT["brick"])


# под кладбищем: в комнатах боя и с камнем вязи
static func deep(g, box: Rect2i, floor_n: int, n: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(floor_n * 31 + g.deep.made, n))
	for k in 2:
		var at := Vector2(box.position.x + r.randf_range(1.6, 3.0) if k == 0 else box.end.x - r.randf_range(1.6, 3.0), box.position.y + r.randf_range(2.0, 3.4))
		if g._prop_pen(at * TS, 24.0) <= 0.0 and not g.enemies.any(func(e): return e.pos.distance_to(at * TS) < 60.0):
			var what := "ore" if r.randf() < 0.42 else "rock"
			if what == "ore" and hash(Vector3i(floor_n * 31 + g.deep.made, n, k)) % 4 == 0:
				what = "ore_cu"      # каждая четвёртая жила медная
			node(g, what, at.x, at.y)


# ---------- стройки и разбитые дома: какие двери ----------

static func mark(g, doors: Array) -> void:
	for id in ruins.keys():
		if g.day_n - int(ruins[id]) >= HEAL or int(ruins[id]) > g.day_n:
			ruins.erase(id)
	var by := {}
	for d in doors:
		if ruins.has(d["id"]) and d["kind"] in ["poor", "upper", "rich"]:
			d["was"] = d["kind"]
			d["kind"] = "ruin"
		elif d["site"].is_empty() and d["kind"] in ["poor", "upper"]:
			if not by.has(d["cell"]):
				by[d["cell"]] = []
			by[d["cell"]].append(d)
	for c in by:
		var list: Array = by[c]
		if list.size() < 5:
			continue
		list.sort_custom(func(a, b): return hash(a["id"] + "site") < hash(b["id"] + "site"))
		var day: int = g.day_n + posmod(hash(c), STEPS)
		for k in 2:
			var d: Dictionary = list[(day / STEPS * 2 + k) % list.size()]
			d["was"] = d["kind"]
			d["kind"] = "site"
			d["stage"] = clampi((day % STEPS + k * 4) % STEPS / 3, 0, 3)
			if hurried.has(d["id"]) and g.day_n - int(hurried[d["id"]]) in range(0, STEPS):
				d["stage"] = 3
	if tip:
		tip = false
		var rich: Array = doors.filter(func(d): return d["kind"] == "rich" and not g.houses.tips.has(d["id"]))
		if not rich.is_empty():
			var d: Dictionary = rich[(g.day_n * 7) % rich.size()]
			g.houses.tips[d["id"]] = g.day_n
			g._say("Наводка скупщика: богатый дом, место «%s». На двери меловой круг." % g.DTEXT[d["cell"]]["name"], 7.0)


static func label(d: Dictionary) -> String:
	if d["kind"] == "ruin":
		return "Разбитый дом: помочь с починкой"
	return "Положить ношу на леса" if job.get("id", "") == d["id"] and job["hand"] else "Стройка: поговорить с прорабом"


# true — внутрь не войти
static func door(g, d: Dictionary) -> bool:
	if d["kind"] == "ruin":
		_help(g, d)
		return true
	if d["kind"] != "site":
		return false
	if job.get("id", "") == d["id"] and job["hand"]:
		job["hand"] = false
		job["left"] -= 1
		g._sfx("thud", d["at"], -2.0)
		g.juice.dust(d["at"], 5)
		if job["left"] > 0:
			g._float("Осталось ходок: %d" % job["left"], d["at"] + Vector2(-60, -100), Color("ffe08a"))
		else:
			_paid(g)
		return true
	_foreman(g, d)
	return true


static func _foreman(g, d: Dictionary) -> void:
	if not g._is_day():
		g._say("Ночью на стройке никого. Прораб придёт утром.", 3.0)
		return
	var line: String = ["Копаем и кладём первые ряды.", "Стены растут, рук не хватает.", "Скоро крыша, а доски всё пропадают.", "Осталось оштукатурить."][d["stage"]]
	var opts := []
	if job.is_empty():
		opts.append({"t": "Дай работу: %d ходок" % LOADS, "sub": "%d монет и материал" % PAY, "act": func():
			job = {"id": d["id"], "left": LOADS, "hand": false}
			_relabel(g)
			return "Бери кирпич из кучи и неси к двери. Упадёт — твоя забота."})
	elif job["id"] == d["id"]:
		opts.append({"t": "Устал я, брошу", "act": func():
			job = {}
			_relabel(g)
			return ""})
	if g._story_seen("end_throne") and int(d["stage"]) < 3:
		opts.append({"t": "Именем эмира: вот деньги, строй быстрее", "sub": "60", "act": func():
			if not Yard._pay(g, 60):
				return "Казна пуста, повелитель."
			d["stage"] = 3
			hurried[d["id"]] = g.day_n
			g.houses.trust[d["cell"]] = mini(5, int(g.houses.trust.get(d["cell"], 0)) + 1)
			return "К вечеру закончим! Да продлятся твои дни."})
	opts.append({"t": "Уйти", "act": func(): return ""})
	Talk.open(g, null, "Прораб Рустам", "smith", line, opts)


static func _paid(g) -> void:
	job = {}
	_relabel(g)
	g.hero.coins += PAY
	g._sfx("coins", null, 0.0)
	var wood: int = Yard.grab(g, "wood", 3)
	var brick: int = Yard.grab(g, "brick", 3)
	if wood == 3 and brick == 3:
		g._say("Прораб отсчитал %d монет и отдал остатки: 3 доски и 3 кирпича." % PAY, 5.0)
	elif wood + brick > 0:
		g._say("Прораб отсчитал %d монет. Из остатков унёс, сколько смог: доски %d, кирпич %d." % [PAY, wood, brick], 5.0)
	else:
		g._say("Прораб отсчитал %d монет. Доски и кирпич предлагал тоже, но нести уже некуда." % PAY, 5.0)


static func _relabel(g) -> void:
	for p in g.props:
		if p.has("pile"):
			p["label"] = "Взять ношу" if job.get("id", "") == p["pile"] else ("Стянуть доски" if p["res"] == "wood" else "Стянуть кирпич")


static func _pile(g, p: Dictionary) -> void:
	if job.get("id", "") == p["pile"]:
		if job["hand"]:
			g._float("Руки заняты: неси к двери", g.hero.pos + Vector2(-90, -110), Color("ffd08a"))
			return
		job["hand"] = true
		g._sfx("stick", null, -4.0)
		return
	var l: Array = lifted.get(p["pile"], [g.day_n, 0])
	if int(l[0]) != g.day_n:
		l = [g.day_n, 0]
	if int(l[1]) >= 3:
		g._float("Больше незаметно не взять", g.hero.pos + Vector2(-90, -110), Color("ffd08a"))
		return
	if Yard.grab(g, p["res"], 3) <= 0:
		return
	l[1] += 1
	lifted[p["pile"]] = l
	g._sfx("stick", null, 0.0)
	g._noise(p["pos"], 3.0 * g._quiet_k(), true)
	for e in g.enemies:
		if e.job.has("builder") and not e.dead and e.pos.distance_to(g.hero.pos) < 330.0 and absf(angle_difference(e.face, (g.hero.pos - e.pos).angle())) < 1.3 and not g._hero_hidden() and g._los(e.pos, g.hero.pos):
			_caught(g, e)
			return


static func _caught(g, e) -> void:
	g._float("Стой! Доски наши! Стража!", e.pos + Vector2(-90, -110), Color("ff6a5a"))
	g._sfx("shout", e.pos, 0.0)
	g._alarm(g.hero.pos, 12.0, e)      # как любой свидетель: сперва добежит до стражи
	g.ever_chase = true
	g.houses.trust[g.lvl.key] = maxi(-5, int(g.houses.trust.get(g.lvl.key, 0)) - 1)
	g._say("Попался на стройке: строитель зовёт стражу.", 4.0)


static func _help(g, d: Dictionary) -> void:
	var left: int = HEAL - (g.day_n - int(ruins.get(d["id"], g.day_n)))
	var need := {"wood": 4, "brick": 4}
	Talk.open(g, null, "Хозяин дома", "elder", "Ночью разбили дверь и стену. Чинить ещё %s." % g._days(maxi(1, left)), [
		{"t": "Возьми мой материал", "sub": "4 доски, 4 кирпича", "act": func():
			for r in need:
				if Yard.have(g, r) < int(need[r]):
					return "Спасибо, но тут и половины нет."
			Yard.spend(g, need)
			ruins.erase(d["id"])
			d["kind"] = d["was"]
			g.houses.trust[d["cell"]] = mini(5, int(g.houses.trust.get(d["cell"], 0)) + 2)
			g._sfx("good", null, 0.0)
			g._say("Дом починен. Соседи этого не забудут: спрячут от стражи.", 5.0)
			return ""},
		{"t": "Крепись, отец", "act": func(): return ""}])


# ---------- кадр ----------

static func update(g, dt: float) -> void:
	if not raid.is_empty():
		_raid(g, dt)
	wait -= dt
	if wait > 0.0:
		return
	wait = 1.0
	_healed(g)
	for d in g.houses.doors:
		if d["kind"] in ["site", "ruin"] and d["at"].distance_to(g.hero.pos) < 1150.0:
			_stage(g, d)
	if raid.is_empty() and (g.live and not off or on) and not g.net.den.on(g):
		_trouble(g)


# три дня прошли, пока вор гулял: дом починили и без него
static func _healed(g) -> void:
	for id in ruins.keys():
		if g.day_n - int(ruins[id]) < HEAL:
			continue
		ruins.erase(id)
		for d in g.houses.doors:
			if d["id"] == id and d["kind"] == "ruin":
				d["kind"] = d["was"]
				for p in d.get("set", []):
					p["gone"] = true
				d["set"] = []
				d["set_day"] = -1


# кучи и люди у стройки ставятся, когда вор подошёл, и заново каждое утро
static func _stage(g, d: Dictionary) -> void:
	var day: bool = g._is_day()
	if d.get("set_day", -1) == g.day_n * 2 + int(day):
		return
	d["set_day"] = g.day_n * 2 + int(day)
	for p in d.get("set", []):
		p["gone"] = true
	d["set"] = []
	var was: Vector2 = g.build_off
	g.build_off = Vector2.ZERO
	if d["kind"] == "site":
		for k in 2:
			var at: Vector2 = d["at"] + Vector2([-74, 74][k], 6)
			if g._blocked(at, 14.0) or g._prop_pen(at, 14.0) > 0.0:
				at = d["at"] + Vector2([-52, 52][k], 26)
				if g._blocked(at, 12.0):
					continue
			var p := Places._use(g, "pile", at.x / TS, at.y / TS, [], "", _pile)
			p["pile"] = d["id"]
			p["res"] = ["wood", "brick"][k]
			p["draw"] = func(c, q):
				Pix.shadow(c, q["pos"] + Vector2(0, -3), 24.0, 0.4)
				B.spr(c, "boards" if q["res"] == "wood" else "bricks", q["pos"])
			d["set"].append(p)
		_relabel(g)
	if day:
		Builders.add(g, d)
	g.build_off = was


# ---------- ночной разбой по соседству ----------

static func _trouble(g) -> void:
	if g._is_day() or g.clock < 800.0 or g.clock > 1100.0 or g.day_n < 3 or night_n == g.day_n or g.town == null:
		return
	if g.enemies.any(func(e): return e.state == "chase" and not e.dead):
		return
	night_n = g.day_n
	if randf() < 0.45:
		begin(g)
	elif randf() < 0.4 and not g.houses.doors.is_empty():
		# где-то на другом конце: утром дом в пробоинах
		var d: Dictionary = g.houses.doors[randi() % g.houses.doors.size()]
		if d["kind"] in ["poor", "upper"] and d["site"].is_empty() and d["at"].distance_to(g.hero.pos) > 1600.0:
			_ruin(g, d)


static func begin(g) -> bool:
	var best := {}
	var near := 1200.0
	for d in g.houses.doors:
		var q: float = d["at"].distance_to(g.hero.pos)
		if d["kind"] in ["poor", "upper", "rich"] and d["site"].is_empty() and q > 380.0 and q < near and not g._blocked(d["at"] + Vector2(0, 30), 20.0):
			near = q
			best = d
	if best.is_empty():
		return false
	var was: Vector2 = g.build_off
	g.build_off = Vector2.ZERO
	var foes := []
	for k in 3:
		var at: Vector2 = best["at"] + Vector2((k - 1) * 40, 30 + absf(k - 1) * 10)
		var e = Places.gang(g, at.x / TS, at.y / TS, [])
		if e == null:
			e = g.enemies[-1]
		e.job["brain"] = _loot
		e.job["loot_t"] = k * 0.4
		foes.append(e)
	g.build_off = was
	raid = {"d": best, "foes": foes, "t": 0.0}
	g._say("Разбойники ломятся в чужой дом! Крик %s отсюда." % _side(best["at"] - g.hero.pos), 6.0)
	g._sfx("shout", best["at"], 4.0)
	return true


static func _side(v: Vector2) -> String:
	return ("восточнее" if v.x > 0.0 else "западнее") if absf(v.x) > absf(v.y) else ("южнее" if v.y > 0.0 else "севернее")


static func _loot(g, e, dt: float) -> void:
	var h = g.hero
	if not h.dead and e.pos.distance_to(h.pos) < 190.0 and not g._hero_hidden() and g._los(e.pos, h.pos) or e.stun > 0.0:
		e.job.erase("brain")
		g._set_chase(e)
		return
	if not raid.is_empty() and e.pos.distance_to(raid["d"]["at"]) > 90.0 and e.pos.distance_to(h.pos) < 1400.0 and not g._follow(e, raid["d"]["at"] + Vector2(0, 34), 130.0, dt) and not g._jammed(e):
		return
	e.moving = false
	e.face = -PI / 2.0
	e.job["loot_t"] += dt
	if e.job["loot_t"] > 1.2:
		e.job["loot_t"] = 0.0
		e.swing = 0.3
		g._sfx("knock", e.pos, 0.0)


static func _raid(g, dt: float) -> void:
	raid["t"] += dt
	var d: Dictionary = raid["d"]
	var foes: Array = raid["foes"].filter(func(e): return not e.dead and not e.gone)
	for e in foes:
		if not e.job.has("brain") and e.state != "chase" and e.stun <= 0.0:      # вор оторвался: вернулись к двери
			e.job["brain"] = _loot
			e.job["loot_t"] = 0.0
	if foes.is_empty():
		raid = {}
		g.houses.trust[d["cell"]] = mini(5, int(g.houses.trust.get(d["cell"], 0)) + 2)
		g.hero.coins += 15
		g._sfx("good", null, 0.0)
		g._float("+15", g.hero.pos + Vector2(-10, -110), Color("f4d03f"))
		g._say("Дом цел. Хозяин сунул 15 монет, а соседи теперь прикроют тебя от стражи.", 6.0)
	elif raid["t"] > 40.0 and foes.all(func(e): return e.job.has("brain")) or g.town == null:
		for e in foes:
			e.gone = true
		raid = {}
		_ruin(g, d)
		if g.town != null:
			g._sfx("crash", d["at"], 0.0)
			g._say("Дом разграбили. Дня три его будут чинить.", 4.0)


static func _ruin(g, d: Dictionary) -> void:
	ruins[d["id"]] = g.day_n
	d["was"] = d["kind"]
	d["kind"] = "ruin"
	d["set_day"] = -1


# ---------- рисование ----------

# поверх фасада: голая кладка до высоты стен и леса, у разбитого — пробоины и сажа
static func draw_door(g, c: CanvasItem, d: Dictionary, foot: Vector2) -> void:
	var left: float = d["base"].x
	var y := foot.y - 3.0
	if d["kind"] == "ruin":
		B.spr(c, "hole", Vector2(left + 150.0, y - 14.0))
		c.draw_rect(Rect2(foot + Vector2(-22, -72), Vector2(44, 70)), Color(0.08, 0.06, 0.09, 0.9))
		B.spr(c, "rubble", foot + Vector2(6, 6))
		B.spr(c, "rubble", foot + Vector2(-34, 12))
		return
	var stage: int = d.get("stage", 0)
	var tall: float = [36.0, 72.0, 108.0, 0.0][stage]
	if tall > 0.0:
		# ещё не построено: за кладкой пусто
		c.draw_texture_rect(B.tex("shell"), Rect2(left, y - 138.0, 192, 138), false)
		c.draw_texture_rect_region(B.tex("raw"), Rect2(left, y - tall, 192, tall), Rect2(0, 0, 128, tall / 1.5))
	for x: float in [left + 6.0, left + 66.0, left + 126.0, left + 186.0]:
		c.draw_rect(Rect2(x - 3.0, y - 146.0, 6, 148), Color("6a4426"))
		c.draw_rect(Rect2(x - 3.0, y - 146.0, 2, 148), Color("a8764a"))
	for k in 2:
		var h := y - 52.0 - k * 48.0
		c.draw_rect(Rect2(left - 4.0, h, 200, 7), Color("8a5c34"))
		c.draw_rect(Rect2(left - 4.0, h, 200, 2), Color("c8955e"))
	c.draw_line(Vector2(left + 6, y - 4), Vector2(left + 66, y - 52), Color("7a5030"), 4.0)
	c.draw_line(Vector2(left + 186, y - 52), Vector2(left + 126, y - 100), Color("7a5030"), 4.0)


static func draw_over(g, c: CanvasItem) -> void:
	if g.town != null:
		Builders.draw(g, c)
	if not raid.is_empty() and g.town != null:
		# куда бежать: стрелка у края вокруг вора
		var v: Vector2 = raid["d"]["at"] - g.hero.pos
		if v.length() > 330.0:
			var a := v.angle()
			var at: Vector2 = g.hero.pos + Vector2(0, -40) + Vector2.from_angle(a) * 150.0
			var s := 1.0 + 0.15 * sin(g.time * 7.0)
			var u := Vector2.from_angle(a)
			c.draw_colored_polygon(PackedVector2Array([at + u * 18.0 * s, at + u.orthogonal() * 11.0 * s, at - u.orthogonal() * 11.0 * s]), Color("ff7a4a"))
	if job.get("hand", false):
		B.spr(c, "bricks", g.hero.pos + Vector2(0, -88), Color.WHITE, 1.0)


# ---------- скупщик в логове: продаёт материал, отмычки и наводки, сам больше не покупает ----------

const WARES := [["wood", 5, 14, "5 досок"], ["clay", 5, 9, "5 корзин глины"], ["brick", 5, 18, "5 кирпичей"], ["stone", 5, 22, "5 камней"], ["iron", 2, 90, "2 слитка железа"], ["copper", 2, 60, "2 слитка меди"], ["pick", 3, 30, "3 отмычки"], ["tip", 1, 25, "наводку на богатый дом"]]
static var ware := 0


static func sell(g, w: Array) -> bool:
	if g.bank < int(w[2]) or w[0] == "tip" and tip:
		return false
	g.bank -= int(w[2])
	match w[0]:
		"pick": Yard.picks += int(w[1])
		"tip": tip = true
		_: Yard.gain(g, w[0], int(w[1]))
	g._save()
	return true
