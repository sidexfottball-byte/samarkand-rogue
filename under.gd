extends RefCounted
# Ходы под городом. Старый лаз (vaults.gd) — начало хода: за комнатой с призом развилка, дальше новые комнаты и выход в другом
# квартале. Под комнатами во всю длину лежат рельсы. Дошёл и дёрнул рычаг — решётка ушла, и по этому куску ездит вагонетка:
# из логова, с развилки, из дальнего квартала, туда и обратно. Непройденное закрыто, выйти наверх можно с любой станции.
# Награды без фарма: большой сундук один раз за игру, мелочь случайная и не раньше чем через BACK дней после последней.
# Свои буквы: 'e' рычаг хода, 'u' верёвка наверх в дальнем квартале, 'w' верёвка наверх на развилке, 's' лестница в логово, 'n' назад к началу лаза,
# 'm' место для мелочи, 'K' большой сундук, 't' рельсы, 'i' решётка поперёк рельсов, 'v' указатель.
# Новый ход: строка в EDGES, комнаты в MAPS, выход в EXITS.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Lanes := preload("res://lanes.gd")
const Signs := preload("res://signs.gd")
const BACK := 4                    # через сколько дней снова мелочь
const RAIL := 12                   # строка рельсов
const DEEP := 16                   # строк в ходе с рельсами
const FAST := 1900.0
const PUSH := 1500.0
const STOP := 2200.0
const NEAR := 84.0
# кусок рельсов: между какими местами, в каком лазе лежит. Бежать его первый раз всегда от a к b
const EDGES := {
	"home": {"map": "bazaar", "a": "home", "b": "bazaar"},
	"craft": {"map": "bazaar", "a": "bazaar", "b": "craft"},
	"observatory": {"map": "observatory", "a": "observatory", "b": "bazaar"},
	"slums": {"map": "slums", "a": "slums", "b": "home"},
	"caravan": {"map": "caravan", "a": "caravan", "b": "slums"},
	"village": {"map": "village", "a": "craft", "b": "village"},
	"rich": {"map": "rich", "a": "home", "b": "rich"},
	"koksaray": {"map": "koksaray", "a": "rich", "b": "koksaray"},
	"palace": {"map": "palace", "a": "palace", "b": "rich"},
}
# что за развилкой. Два имени — ловушки меняются вместе с мелочью. gift — подарок из большого сундука
const MAPS := {
	"bazaar": {"stops": ["home", "bazaar", "craft"], "pay": 60, "gift": "Перчатки верхолаза", "what": "руки на краю не устают, а первое падение в каждом спуске не ранит",
		"tail": [["sluice", "blades"], ["ropeway", "slipmix"], ["hoard"], ["rotbars", "poles"], ["pressleap", "skinmix"]]},
	"observatory": {"stops": ["observatory", "bazaar"], "pay": 60, "gift": "Песочные часы звездочёта", "what": "ловушки во всех ходах теперь медленнее",
		"tail": [["stars"], ["lineblades", "line"], ["starbox"], ["starblades"], ["poles", "rotbars"]]},
	"slums": {"stops": ["slums", "home"], "pay": 60, "gift": "Пояс атамана", "what": "в сумке на два места больше",
		"tail": [["darts"], ["pressleap", "slipmix"], ["dartbox"], ["dartcrumb"], ["swings", "poles"]]},
	"caravan": {"stops": ["caravan", "slums"], "pay": 80, "gift": "Бурдюк погонщика", "what": "пить хочется реже",
		"tail": [["sands"], ["ropeway", "lineblades"], ["sandbox"], ["sandballs"], ["crushpikes", "spikes"]]},
	"village": {"stops": ["craft", "village"], "name": "Старая мельница", "pay": 60, "gift": "Мельничная смазка", "what": "вагонетка едет в полтора раза быстрее",
		"tail": [["flood"], ["mill", "swings"], ["floodbox"], ["ropeway", "line"], ["floodpits"]]},
	"rich": {"stops": ["home", "rich"], "name": "Ход беков", "pay": 80, "gift": "Шёлковый платок", "what": "шаги тише",
		"tail": [["chase"], ["slip", "slipmix"], ["pressbox"], ["chasecrumb"], ["blades", "crush"]]},
	"koksaray": {"stops": ["rich", "koksaray"], "name": "Огненный ход", "pay": 80, "gift": "Оберег огнепоклонника", "what": "на одно сердце больше",
		"tail": [["fire"], ["leaps", "skinmix"], ["firebox"], ["firepits"], ["barblades", "bars"]]},
	"palace": {"stops": ["palace", "rich"], "pay": 150, "gift": "Золочёная вагонетка", "what": "ездить теперь по-царски",
		"tail": [["guards"], ["starfire"], ["palacebox"], ["guardchase"], ["crush", "spikes"]]},
}
# где вор вылезает, клетки места. Не у мечетей, мавзолеев и кладбища
const EXITS := {"craft": Vector2(40.0, 40.0), "village": Vector2(18.0, 37.0), "rich": Vector2(23.6, 30.9), "koksaray": Vector2(53.0, 33.5)}
const NAMES := {"home": "Логово", "bazaar": "Базар", "craft": "Мастера", "observatory": "Обсерватория", "slums": "Трущобы", "caravan": "Караван-сарай",
	"village": "Кишлак", "rich": "Дома беков", "koksaray": "Кок-Сарай", "palace": "Дворец"}
const ROOMS := {
	"fork": [
		"#################",
		"#################",
		"##......a......##",
		"#n.............##",
		"S....T...........",
		".................",
		"#..w....e.v....v#",
		"############..###",
		"############..###",
		"############..###",
		"############..###"],
	"hall": [
		"#################",
		"#################",
		"##......a......##",
		"#n.............##",
		"S....T...........",
		".................",
		"#..w......v....v#",
		"############..###",
		"############..###",
		"############..###",
		"############..###"],
	"mouth": [
		"#################",
		"#################",
		"......a...a....##",
		"...............##",
		"S................",
		".................",
		"..........v....v#",
		"############..###",
		"############..###",
		"############..###",
		"############..###"],
	"gate": [
		"###############",
		"###############",
		"##.a..a...#####",
		"#..........####",
		"S..........####",
		"...........####",
		"#..u..e.v..####",
		"#########..####",
		"#########..####",
		"#########..####",
		"#########..####"],
	"sluice": [
		"########################",
		"########################",
		"..111..oooom...ooo..222.",
		"..111..oooo....ooo..222.",
		"S.111..oooo..b.ooo..222.",
		"..111..oooo....ooo..222.",
		"..111..oooo...mooo..222.",
		"########################",
		"########################"],
	"ropeway": [
		"##########################",
		"##########################",
		".....#..ooooooooooo...#...",
		".....#..ooooooooooo...#.m.",
		"S....g..=====r=====...g...",
		".....g..ooooooooooo...g...",
		"..m..#..ooooooooooo...#...",
		"##########################",
		"##########################"],
	"hoard": [
		"#################",
		"#####q#####q#####",
		"..ooooo.K.ooooo..",
		"..ooooooooooooo..",
		"S.ccccccccccccc..",
		"..ccccccccccccc..",
		"..ooooooooooooo..",
		"#####Q#####Q#####",
		"#################"],
	"pressleap": [
		"######################",
		"######################",
		"..XX......XX..oooXX...",
		"..XX.oooo.XX..oooXX...",
		"S.XX.cccc.XX..oooXX...",
		"..XX.cccc.XX..oooXX...",
		"..XX.oooom.X..oooXX.m.",
		"######################",
		"######################"],
}
const LOOT := [["coins", 5, 11], ["coins", 6, 12], ["coal", 1, 1], ["coal", 1, 1]]      # металла под городом нет (31.12): уголь горну тоже нужен

static var open := {}              # кусок -> рельсы работают
static var chest := {}             # лаз -> большой сундук открыт
static var trove := {}             # лаз -> {day, left: [[место, что, сколько]]}
static var turn := {}              # лаз -> вариант ловушек, выбран при входе
static var way := ""               # куда едем: рельсы и пересадки вагонетка находит сама
static var art := {}               # готовые полы ходов: красить их долго, три последних держим
static var ahead := {}             # пол следующего хода, что красится в стороне, пока вагонетка едет


static func fresh() -> void:
	open = {}
	chest = {}
	trove = {}
	way = ""


static func data() -> Dictionary:
	return {"open": open.keys(), "chest": chest.keys(), "trove": trove}


# в старой игре лаз уже пройден: до Базара из логова можно ехать
static func restore(d, got: Dictionary) -> void:
	fresh()
	if not d is Dictionary:
		if got.has("bazaar"):
			open["home"] = true
		return
	for q in [["open", open, EDGES], ["chest", chest, MAPS]]:
		if d.get(q[0]) is Array:
			for k in d[q[0]]:
				if q[2].has(str(k)):
					q[1][str(k)] = true
	if d.get("trove") is Dictionary:
		for k in d["trove"]:
			var t = d["trove"][k]
			if not MAPS.has(str(k)) or not t is Dictionary:
				continue
			var left := []
			for q in t.get("left", []) if t.get("left") is Array else []:
				if q is Array and q.size() == 3 and q[1] in ["iron", "copper"]:
					q = [q[0], "coal", 1]      # старое сохранение: слитки лежали здесь
				if q is Array and q.size() == 3 and q[1] is String and LOOT.any(func(l): return l[0] == q[1]):
					left.append([int(q[0]), q[1], clampi(int(q[2]), 1, 12)])
			trove[str(k)] = {"day": int(t.get("day", 0)), "left": left}


# ---------- карта из букв ----------

static func has(key: String) -> bool:
	return MAPS.has(key)


static func on(g) -> bool:
	return g.Vaults.on(g) and has(g.Vaults.run["key"])


# какой сейчас вариант ловушек: по календарю, поэтому у друга он тот же
static func seed_of(key: String) -> int:
	return int(turn.get(key, 0))


# комнаты лаза подряд, вместе с развилкой и выходом
static func chain(key: String, first: Array) -> Array:
	var out := first + ["fork" if key == "bazaar" else ("mouth" if first.is_empty() else "hall")]
	var n := seed_of(key)
	for q in MAPS[key]["tail"]:
		out.append(q[n % q.size()])
		n /= 2
	return out + ["gate"]


# ---------- где что ----------

# комнаты старого лаза; у новых ходов их нет, начало сразу у рельсов
static func base(key: String) -> Array:
	var S: Dictionary = load("res://vaults.gd").SETS
	return S[key]["rooms"] if S.has(key) else []


static func name_of(key: String) -> String:
	return MAPS[key]["name"] if MAPS[key].has("name") else load("res://vaults.gd").SETS[key]["name"]


# кусок, что открывает рычаг в конце хода
static func tail_of(key: String) -> String:
	return "craft" if key == "bazaar" else key


# станция у развилки: откуда бегут новые комнаты
static func first_of(key: String) -> String:
	return MAPS[key]["stops"][-2]


static func last_of(key: String) -> String:
	return MAPS[key]["stops"][-1]


# в каком ходе спускаются из этого места города
static func map_of(id: String) -> String:
	return "bazaar" if id in ["home", "craft"] else id


static func fork_of(key: String) -> int:
	return g_starts(key)[base(key).size()]


# что подарил большой сундук
static func gift(key: String) -> bool:
	return chest.has(key)


# под комнатами рельсы: дописывает строки снизу. Влево от развилки они идут только на Базаре, к логову
static func rails(key: String, map: Array, fork: int, gate: int) -> Array:
	var w := String(map[0]).length()
	while map.size() < DEEP:
		map.append("#".repeat(w))
	for y in [RAIL - 1, RAIL, RAIL + 1]:
		var line := String(map[y])
		for x in range(1 if key == "bazaar" else fork + 3, w - 2):
			line[x] = "t" if y == RAIL else "."
		map[y] = line
	map[RAIL][fork + 17] = "i"
	if key == "bazaar":
		map[RAIL][fork - 1] = "i"
		map[RAIL - 1][2] = "s"
		map[RAIL - 1][9] = "v"
		map[RAIL - 1][4] = "a"
		map[RAIL - 1][12] = "a"
	map[RAIL + 1][fork + 5] = "v"
	map[RAIL + 1][fork + 14] = "v"
	map[RAIL + 1][gate + 3] = "v"
	return map


static func stops(key: String) -> Array:
	var st: Array = g_starts(key)
	var at := [fork_of(key) + 9.5, st[-1] + 6.5]
	return [6.5] + at if key == "bazaar" else at


static func g_starts(key: String) -> Array:
	return load("res://vaults.gd").starts(key)


# ---------- вход ----------

static func _art_id(key: String) -> String:
	return "%s %d" % [key, seed_of(key)]


# пол хода: готовый, начатый заранее или с нуля. Зовёт house_plans.gd
static func floor_of(plan) -> Image:
	if not has(plan.trade):
		return plan._paint()
	var id := _art_id(plan.trade)
	if not ahead.is_empty():
		WorkerThreadPool.wait_for_task_completion(ahead["task"])
		_keep(ahead["id"], ahead["plan"].floor_im)
		ahead = {}
	if not art.has(id):
		_keep(id, plan._paint())
	return art[id]


static func _keep(id: String, im: Image) -> void:
	art.erase(id)
	art[id] = im
	while art.size() > 3:
		art.erase(art.keys()[0])


# впереди пересадка: пол следующего хода красим, пока едем
static func _ready_floor(g, key: String) -> void:
	lay(g, key)
	if not ahead.is_empty() or art.has(_art_id(key)):
		return
	var plan = load("res://house_plans.gd").new()
	plan.draft("vault", 3, key)
	plan.season = g.lvl.season
	plan._dig()
	var day: bool = g._clock_is_day()      # лампа у выхода такая же, как в houses._furnish
	var lamps: Array = [Vector4(plan.exit_at.x * TS, plan.exit_at.y * TS, 260.0 if day else 150.0, 0.9 if day else 0.35)]
	lamps.append_array(load("res://vaults.gd").lamps_of(key, plan.vault_at))
	load("res://lightmap.gd").start(plan, {"torches": [], "lamps": lamps, "fronts": plan.city.fronts, "props": []})
	ahead = {"id": _art_id(key), "plan": plan, "task": WorkerThreadPool.add_task(func(): plan.floor_im = plan._paint())}


static func edge_ok(id: String) -> bool:
	return open.has(id)


# какой кусок рельсов справа от станции n
static func edge(key: String, n: int) -> String:
	for id in EDGES:
		var e: Dictionary = EDGES[id]
		if e["map"] == key and e["a"] == MAPS[key]["stops"][n]:
			return id
	return ""


# места, куда из логова довезёт вагонетка; run — докуда рельсы, дальше бегом
static func reach(id: String) -> String:
	if id == "home":
		return "door"
	var p := plan("home", id)
	return "" if p.is_empty() else ("run" if p["run"] else "ride")


# дорога по открытым рельсам: места подряд. Сеть без колец, поэтому она одна
static func road(from: String, to: String, was := "") -> Array:
	if from == to:
		return [from]
	for id in EDGES:
		if open.has(id):
			var e: Dictionary = EDGES[id]
			var next: String = e["b"] if e["a"] == from else (e["a"] if e["b"] == from else "")
			if next != "" and next != was:
				var rest := road(next, to, from)
				if not rest.is_empty():
					return [from] + rest
	return []


# как попасть в место: road — рельсы, run — дальше бегом по непройденному ходу
static func plan(from: String, id: String) -> Dictionary:
	var all := road(from, id)
	if not all.is_empty():
		return {"road": all, "run": false}
	if EDGES.has(id) and EDGES[id]["b"] == id:
		all = road(from, EDGES[id]["a"])
	return {"road": all, "run": true} if not all.is_empty() else {}


# куда можно доехать отсюда
static func dests(from: String) -> Array:
	return ends().filter(func(id): return id != from and not road(from, id).is_empty())


static func _edge_between(a: String, b: String) -> String:
	for id in EDGES:
		if EDGES[id]["a"] in [a, b] and EDGES[id]["b"] in [a, b]:
			return id
	return ""


# станция, где стоит вагонетка
static func here(g) -> String:
	return MAPS[g.Vaults.run["key"]]["stops"][g.Vaults.run["cart"]["n"]]


# едет к way: по своим рельсам до конца, потом в соседний ход, на месте вылезает
static func go_on(g) -> void:
	if not riding(g) or way == "":
		return
	var key: String = g.Vaults.run["key"]
	var at := here(g)
	var p := plan(at, way)
	if p.is_empty():
		way = ""
		get_off(g)
		return
	var list: Array = p["road"]
	if list.size() == 1:
		var id := way
		if not p["run"]:
			way = ""
			up(g, id)
		elif EDGES[id]["map"] != key:
			hop(g, EDGES[id]["map"], at)
		else:
			way = ""
			get_off(g)
			g._say("Дальше рельсы закрыты: пробеги ход сам, рычаг в конце. M: карта ходов.", 6.0)
		return
	var m: String = EDGES[_edge_between(list[0], list[1])]["map"]
	if m != key:
		hop(g, m, at)
		return
	var k := 1
	while k + 1 < list.size() and EDGES[_edge_between(list[k], list[k + 1])]["map"] == key:
		k += 1
	if k + 1 < list.size():
		_ready_floor(g, EDGES[_edge_between(list[k], list[k + 1])]["map"])
	elif p["run"] and EDGES[way]["map"] != key:
		_ready_floor(g, EDGES[way]["map"])
	roll(g, MAPS[key]["stops"].find(list[k]))


# из хода в ход, не вылезая
static func hop(g, m: String, node: String) -> void:
	var to := way
	var back := hole(g, node)
	var luck: bool = g.Vaults.run.get("spare", false)
	g.hero.ride = null
	g.houses.leave(g, back, true)
	enter_at(g, m, node, to)
	g.Vaults.run["spare"] = luck


static func places() -> Array:
	return ends().filter(func(id): return reach(id) != "")


# у чего стоит вход в городе
static func hole(g, id: String) -> Vector2:
	var c: Dictionary = g.houses.run["town"].cell_of(id) if g.houses.on else g.town.cell_of(id)
	for p in c.get("props", []):
		if p["name"] == ("vault_hatch" if g.Vaults.SETS.has(id) else "under_hatch"):
			return p["pos"] + Vector2(0, 26)
	if id == "home":
		return c["start"] * TS
	return (Vector2(c["org"]) + (EXITS[id] if EXITS.has(id) else g.Vaults.SETS[id]["at"] + Vector2(0, 0.6))) * TS


# дальний люк в городе: снизу заперт, пока ход не пройден
static func fill(g, id: String) -> void:
	if not EXITS.has(id):
		return
	var spot := preload("res://fest.gd")._free(g, EXITS[id].x, EXITS[id].y, 20.0)
	if spot.x < 0.0:
		return
	var p: Dictionary = g.Places._use(g, "under_hatch", spot.x, spot.y, [], "", func(gm, q): _down(gm, id, q))
	p["draw"] = func(c, q):
		q["label"] = "Спуститься к вагонетке" if open.has(id) else "Люк заперт снизу"
		g.Vaults.Art.spr(c, "hatch", q["pos"] + Vector2(0, 14))
		if not open.has(id):
			for x in [-10.0, 10.0]:
				c.draw_line(q["pos"] + Vector2(-x * 1.6, -14), q["pos"] + Vector2(x * 1.6, 6), Color("20192c"), 7.0)
				c.draw_line(q["pos"] + Vector2(-x * 1.6, -14), q["pos"] + Vector2(x * 1.6, 6), Color("7a4c28"), 4.0)
	p["glow"] = func(): return [p["pos"], 90.0, 0.5 + 0.08 * sin(g.time * 5.0), Color(1.0, 0.72, 0.4)] if open.has(id) else []


static func _down(g, id: String, _p: Dictionary) -> void:
	if not open.has(id):
		g._sfx("bars", null, -6.0)
		g._say("Люк заперт снизу. Сюда ведёт ход: %s." % NAMES[EDGES[id]["a"]], 3.0)
		return
	enter_at(g, map_of(id), id)


# спуститься сразу на станцию
static func enter_at(g, key: String, stop: String, to := "") -> void:
	way = to
	g.Vaults.go(g, key, hole(g, stop), stop)


# выбрал место на карте в логове: вышел, и сразу под землю
static func depart(g) -> void:
	var to := way
	way = ""
	if to in ["", "home"] or g.town == null or reach(to) == "":
		return
	# сразу в тот ход, где лежит первый кусок дороги
	var p := plan("home", to)
	var list: Array = p["road"]
	enter_at(g, EDGES[_edge_between(list[0], list[1]) if list.size() > 1 else to]["map"], "home", to)


# зовёт vaults.gd, пока свет ещё не запечён: лампы над рельсами и вагонетка на станции
static func build(g) -> void:
	var V = g.Vaults
	var key: String = V.run["key"]
	var stop: String = g.houses.home.get("stop", key)
	var n: int = maxi(0, MAPS[key]["stops"].find(stop))
	V.run["t"] = seed_of(key) * 1.7
	V.run["cart"] = {"x": V.at(g, stops(key)[n], 0).x, "v": 0.0, "to": -1, "n": n, "spin": 0.0, "bell": 0.0, "end": "", "from": n}
	V.run["spare"] = gift("bazaar")
	_cart_prop(g)


# лампы над рельсами
static func lamps_of(key: String, from: Vector2i) -> Array:
	var out := []
	for k in range(3 if key == "bazaar" else fork_of(key) + 6, g_starts(key)[-1] + 15, 9):
		out.append(Vector4((from.x + k) * TS, (from.y + RAIL - 1.6) * TS, 330.0, 0.85))
	return out


# уже внутри: встать у своей станции, а выбрал место на карте в логове — сразу поехать
static func enter(g, stop: String) -> void:
	var V = g.Vaults
	var key: String = V.run["key"]
	var from := first_of(key)
	g.houses.run["at"] = hole(g, from)      # верёвка у входа ведёт к своему люку, откуда бы вор ни пришёл
	if from == "home":
		for p in g.props:
			if p["name"] == "rope" and p["pos"].x < V.at(g, 2.0, 0).x:
				p["label"] = "Вылезти в логово"
				p["use"] = func(gm, _p): lair(gm)
	var at: Array = stops(key)
	var n: int = MAPS[key]["stops"].find(stop)
	if stop == "":
		if open.has("home" if key == "bazaar" else key) or key != "bazaar" and V.got.has(key):      # лаз пройден: верёвка ведёт прямо к развилке
			g.houses._place(g, V.at(g, fork_of(key) + 4.0, 5.6), 0.0)
	else:
		var off: Vector2 = Vector2(-2.6, 5.4) if n == at.size() - 1 else (Vector2(-5.5, 5.6) if n == at.size() - 2 else Vector2(-2.6, RAIL - 0.4))
		g.houses._place(g, V.at(g, at[maxi(0, n)] + off.x, off.y), 0.0)
	if way != "":
		sit(g)
		go_on(g)


# ---------- буквы ----------

static func cell(g, ch: String, c: Vector2i, u: Vector2) -> bool:
	var V = g.Vaults
	match ch:
		"t": pass
		"m":
			V.run["spots"] = V.run.get("spots", 0) + 1
			_penny(g, u, V.run["spots"] - 1)
		"K": _hoard(g, u)
		"e":
			var id := "home" if V._room_of(c.x) == base(V.run["key"]).size() else tail_of(V.run["key"])
			var p: Dictionary = g.Places._use(g, "under_lever", u.x, u.y - 0.1, [[Vector2(0, -4), 12.0]], "", func(gm, q): pull(gm, id, q))
			p["draw"] = func(cv, q):
				if open.has(id):
					q["kind"] = "deco"
				q["label"] = "Рычаг: пустить вагонетку до логова" if id == "home" else "Рычаг: пустить вагонетку"
				V.Art.spr(cv, "lever:on" if open.has(id) else "lever:off", q["pos"] + Vector2(0, 14), Color.WHITE, 2.0)
			p["glow"] = func(): return [p["pos"] + Vector2(0, -20), 120.0, 0.6 + 0.15 * sin(g.time * 4.0), Color(1.0, 0.8, 0.45)] if not open.has(id) else []
		"u":
			var to := last_of(V.run["key"])
			g.Places._use(g, "rope", u.x, u.y, [], "Вылезти: " + NAMES[to] if to != "home" else "Вылезти в логово", func(gm, _p): up(gm, to) if to != "home" else lair(gm))
		"w": g.Places._use(g, "rope", u.x, u.y, [], "Вылезти: " + NAMES[first_of(V.run["key"])], func(gm, _p): up(gm, first_of(V.run["key"])))
		"a": _arch(g, c, u)
		"s":
			var p: Dictionary = g.Places._use(g, "ladder", u.x, u.y, [], "Вылезти в логово", func(gm, _p): lair(gm))
			p["draw"] = func(cv, q): _ladder(cv, q["pos"])
			p["glow"] = func(): return [p["pos"] + Vector2(0, -40), 170.0, 0.8, Color(1.0, 0.76, 0.45)]
		"n":
			var p: Dictionary = g.Places._use(g, "under_back", u.x, u.y, [], "К началу лаза, снова через ловушки", func(gm, _p): gm.houses._place(gm, V.at(gm, 1.0, 5.2), 0.0))
			p["draw"] = func(cv, q): V.Art.spr(cv, "hatch", q["pos"] + Vector2(4, 14), Color.WHITE, 1.1)
		"i":
			var id := "home" if c.x < fork_of(V.run["key"]) else tail_of(V.run["key"])
			for dy in [-1, 0, 1]:
				var p: Dictionary = g._prop("vault_gate", u.x, u.y + dy, [[Vector2(-8, 0), 21.0], [Vector2(8, 0), 21.0]], false, "deco")
				p["up"] = 1.0 if open.has(id) else 0.0
				if open.has(id):
					p["cols"] = []
				V.run["bars_of"] = V.run.get("bars_of", {})
				V.run["bars_of"][id] = V.run["bars_of"].get(id, []) + [p]
				p["draw"] = func(cv, q):
					if float(q["up"]) < 0.95:      # поднятая ушла в потолок
						V._draw_gate(cv, q)
		"v": _post(g, c, u)
		_: return false
	return true


# проход в соседний ход: из одного места их может быть несколько
static func _arch(g, c: Vector2i, u: Vector2) -> void:
	var V = g.Vaults
	var key: String = V.run["key"]
	var node := "home" if c.y >= RAIL - 1 else (last_of(key) if V._room_of(c.x) > base(key).size() else first_of(key))
	var list := MAPS.keys().filter(func(m): return m != key and node in MAPS[m]["stops"])
	V.run["arches"] = V.run.get("arches", {})
	var k: int = V.run["arches"].get(node, 0)
	V.run["arches"][node] = k + 1
	if k >= list.size():
		return
	var m: String = list[k]
	var far: String = "bazaar" if m == "bazaar" and node != "bazaar" else (first_of(m) if node == last_of(m) else last_of(m))
	# в чужой конец пускают, только если ход пройден
	var free := func() -> bool: return node == first_of(m) and (base(m).is_empty() or V.got.has(m)) or open.has("home" if m == "bazaar" and node != "craft" else tail_of(m))
	var p: Dictionary = g.Places._use(g, "under_arch", u.x, u.y - 0.2, [], "", func(gm, _q):
		if free.call():
			way = ""
			hop(gm, m, node)
		else:
			gm._sfx("bars", null, -6.0)
			gm._say("Заперто с той стороны. Начало хода: %s." % NAMES[EDGES[tail_of(m)]["a"]], 3.0))
	p["towns"] = [far]
	p["draw"] = func(cv, q):
		q["label"] = ("Ход: " if free.call() else "Заперто: ") + NAMES[far]
		_draw_arch(g, cv, q["pos"] + Vector2(0, -10), free.call(), far)
	p["glow"] = func(): return [p["pos"] + Vector2(0, -40), 120.0, 0.6, Color(1.0, 0.76, 0.45)] if free.call() else []


static func _draw_arch(g, c: CanvasItem, o: Vector2, ok: bool, far: String) -> void:
	var ink := Color("120c0e")
	for q: Array in [[27.0, Color("20140f")], [24.0, Color("8a6a4a")], [17.0, ink]]:      # каменный проём и темнота за ним
		c.draw_circle(o + Vector2(0, -52), q[0], q[1])
		c.draw_rect(Rect2(o + Vector2(-q[0], -52), Vector2(q[0] * 2.0, 52)), q[1])
	for k in 5:
		var v := Vector2.from_angle(PI + (k + 0.5) * PI / 5.0)
		c.draw_line(o + Vector2(0, -52) + v * 17.0, o + Vector2(0, -52) + v * 24.0, Color("4a3426"), 2.0)
	for y in [-36.0, -18.0]:
		for x in [-24.0, 17.0]:
			c.draw_rect(Rect2(o + Vector2(x, y), Vector2(7, 2)), Color("4a3426"))
	if ok:
		c.draw_circle(o + Vector2(0, -30), 7.0, Color(1.0, 0.7, 0.3, 0.16 + 0.05 * sin(g.time * 5.0)))
		c.draw_circle(o + Vector2(0, -30), 2.5, Color(1.0, 0.8, 0.45))
	else:
		for x in [-12.0, -4.0, 4.0, 12.0]:
			c.draw_rect(Rect2(o + Vector2(x - 1.5, -64), Vector2(4, 64)), Color("4a525c"))
			c.draw_rect(Rect2(o + Vector2(x - 1.5, -64), Vector2(1.5, 64)), Color("98a4b2"))
	_plate(c, o + Vector2(0, -98), NAMES[far], false, 12)


# указатели: что где
static func _post(g, c: Vector2i, u: Vector2) -> void:
	var V = g.Vaults
	var key: String = V.run["key"]
	var fork: int = fork_of(key)
	var last := last_of(key)
	var back: Array = ["bazaar", "home"] if key == "bazaar" else [first_of(key)]
	var left: Array = ["home"] if key == "bazaar" else back
	var list := [left if key == "bazaar" else [last], Vector2(0, 1)]                      # у спуска к рельсам
	if c.y >= RAIL:
		list = [left, Vector2.LEFT] if c.x == fork + 5 else ([[last], Vector2.RIGHT] if c.x == fork + 14 else [back, Vector2.LEFT])
	elif c.y == RAIL - 1:
		list = [[key, last], Vector2.RIGHT]
	elif c.x == fork + 15:
		list = [[last], Vector2.RIGHT]
	elif c.x > fork + 20:
		list = [back, Vector2(0, 1)]
	if c.y >= RAIL and c.x == fork + 5 and key != "bazaar":
		return
	var p: Dictionary = g._prop("signpost", u.x, u.y + 0.1, [], false, "deco")
	p["towns"] = list[0]
	p["side"] = list[1]
	p["draw"] = func(cv, q): Signs._draw(g, cv, q)
	p["glow"] = func(): return [p["pos"] + Vector2(0, -50), 90.0, 0.35, Color(1.0, 0.85, 0.55)]


# ---------- награды ----------

# новая мелочь: только если прошло BACK дней и с прошлой раскладки, и с последней находки
static func lay(g, key: String) -> void:
	turn[key] = absi(hash("%s %d" % [key, g.day_n / BACK])) % 32 if g.day_n >= BACK else 0
	if trove.has(key) and g.day_n - int(trove[key]["day"]) < BACK and g.day_n >= int(trove[key]["day"]):
		return
	var rng := RandomNumberGenerator.new()
	var first := not trove.has(key)
	var n: int = g.day_n / BACK
	rng.seed = hash("мелочь %s %d" % [key, n])
	trove[key] = {"day": g.day_n, "left": []}
	var spots := range(_many(key))
	if rng.randf() < 0.25 and not first:      # бывает и пусто
		return
	for k in 3:
		if spots.is_empty() or k > 0 and rng.randf() < 0.35:
			break
		var at: int = spots.pop_at(rng.randi() % spots.size())
		var q: Array = LOOT[rng.randi() % LOOT.size()]
		trove[key]["left"].append([at, q[0], rng.randi_range(q[1], q[2])])


static func _many(key: String) -> int:
	var V = load("res://vaults.gd")
	var n := 0
	for name in V.chain(key):
		for line in V.room(name):
			n += String(line).count("m")
	return n


static func _penny(g, u: Vector2, n: int) -> void:
	var key: String = g.Vaults.run["key"]
	for q in trove.get(key, {}).get("left", []):
		if int(q[0]) % maxi(1, _many(key)) != n:
			continue
		var word: String = {"coins": "монеты", "coal": "уголь"}[q[1]]
		var p: Dictionary = g.Places._use(g, "under_bit", u.x, u.y, [], "Взять: " + word, func(gm, r): _take(gm, q, r))
		p["draw"] = func(cv, r):
			Pix.shadow(cv, r["pos"] + Vector2(0, 2), 15.0, 0.4)
			if q[1] == "coins":
				Pix.spr(cv, "coinpile", r["pos"] + Vector2(0, 4), 3)
			else:
				g.Tricks.lumps(cv, r["pos"])
		p["glow"] = func(): return [p["pos"] + Vector2(0, -8), 80.0, 0.5 + 0.1 * sin(g.time * 3.0), Color(1.0, 0.86, 0.5)] if not p.get("gone", false) else []
		return


static func _take(g, q: Array, p: Dictionary) -> void:
	p["kind"] = "deco"
	p["gone"] = true
	p["taken"] = true
	var t: Dictionary = trove[g.Vaults.run["key"]]
	t["left"].erase(q)
	t["day"] = g.day_n
	match q[1]:
		"coins":
			g.hero.coins += int(q[2])
			g._fx_coins(g.hero.pos)
		"coal": g.Pouch.give(g, "mat:coal", {}, true)
	g._sfx("coins" if q[1] == "coins" else "brick", null, -2.0)
	g._float("+%d" % int(q[2]) if q[1] == "coins" else "+1 уголь", p["pos"] + Vector2(-24, -60), Color("ffe08a"))
	g._save()


static func _hoard(g, u: Vector2) -> void:
	var key: String = g.Vaults.run["key"]
	var p: Dictionary = g.Places._use(g, "under_chest", u.x, u.y - 0.15, [[Vector2(0, 0), 14.0]], "Открыть сундук", func(gm, q): _open(gm, key, q))
	p["t0"] = -9.0
	if chest.has(key):
		p["kind"] = "deco"
		if g.Relics.waits(g, key):      # сундук открыли до того, как акинак появился в игре
			p["kind"] = "use"
			p["label"] = "Заглянуть в сундук ещё раз"
	p["draw"] = func(cv, q):
		Pix.shadow(cv, q["pos"] + Vector2(0, 8), 26.0, 0.45)
		var f := 0 if not chest.has(key) else clampi(int((g.time - float(q["t0"])) * 9.0) + 1, 1, 5)
		Pix.spr(cv, "chest", q["pos"] + Vector2(0, 12), 3, f)
	p["glow"] = func(): return [p["pos"] + Vector2(0, -20), 190.0, 0.9, Color(1.0, 0.84, 0.46)] if not chest.has(key) else []


static func _open(g, key: String, p: Dictionary) -> void:
	var more: bool = g.Relics.waits(g, key)
	if chest.has(key):
		if more:
			p["kind"] = "deco"
			g.Relics.take(g, "akinak")
		return
	chest[key] = true
	var M: Dictionary = MAPS[key]
	p["kind"] = "deco"
	p["t0"] = g.time
	if key == "bazaar":
		g.Vaults.run["spare"] = true
	if key == "koksaray":
		g.hero.max_hp += 1
		g.hero.hp += 1
	g.hero.coins += int(M["pay"])
	g._fx_coins(g.hero.pos)
	g._sfx("good", null, 0.0)
	g._float(M["gift"], g.hero.pos + Vector2(-80, -110), Color("ffe08a"))
	var word: String = "%s: %s. И %d монет." % [M["gift"], M["what"], M["pay"]]
	if more:
		g.Relics.take(g, "akinak", word + "\n")
	else:
		g._say(word, 8.0)
	g._save()


# сорвался в перчатках: первый раз без раны
static func spare(g) -> bool:
	if not g.Vaults.on(g) or not (g.Vaults.run.get("spare", false) or gift("bazaar") and not g.Vaults.run.has("spare")):
		return false
	g.Vaults.run["spare"] = false
	g._float("Перчатки спасли", g.hero.pos + Vector2(-60, -100), Color("9be0b0"))
	return true


# ---------- рычаг, решётка ----------

static func pull(g, id: String, p: Dictionary) -> void:
	if open.has(id):
		return
	open[id] = true
	tell(g)
	p["kind"] = "deco"
	var V = g.Vaults
	var key: String = V.run["key"]
	g._sfx("lever", null, 0.0)
	g._sfx("bars", null, -2.0)
	g.shake = maxf(g.shake, 0.2)
	# вагонетка сама приезжает сюда, пустая
	var C: Dictionary = V.run["cart"]
	var n: int = 1 if id == "home" else MAPS[key]["stops"].size() - 1
	C["n"] = n
	C["to"] = n
	C["end"] = "empty"
	C["v"] = 500.0
	C["x"] = V.at(g, stops(key)[n], 0).x - 1500.0
	g._say("Решётка поднялась. Теперь отсюда на вагонетке до логова и обратно." if id == "home" else "Ход открыт! Вагонетка теперь ездит: %s и %s." % [NAMES[EDGES[id]["a"]], NAMES[EDGES[id]["b"]]], 6.0)
	g._save()


static func bars(g, dt: float) -> void:
	var all: Dictionary = g.Vaults.run.get("bars_of", {})
	for id in all:
		for p in all[id]:
			var was: float = p["up"]
			p["up"] = move_toward(was, 1.0 if open.has(id) else 0.0, dt * 1.6)
			if p["up"] > 0.6:
				p["cols"] = []


# друг уже за решёткой: значит, ход открыт
static func _friend(g) -> void:
	if not g.net.seen_by(g):
		return
	var V = g.Vaults
	var p: Vector2 = (g.net.ghost.pos - V.at(g, 0, 0)) / TS
	if p.y < RAIL - 1.5:
		return
	var key: String = V.run["key"]
	var at: Array = stops(key)
	if key == "bazaar" and p.x > 1.0 and p.x < at[1] - 12.0:
		open["home"] = true
	elif p.x > at[-2] + 9.0 and p.x < at[-1] - 10.0:
		open[tail_of(key)] = true


# друг дёрнул рычаг: ход открыт обоим, где бы второй сейчас ни был
static func tell(g) -> void:
	if g.net.role == g.net.OFF or not g.net.there:
		return
	var p = g.net.Pen.new(g.net.Msg.UNDER)
	var bits := 0
	for k in EDGES.size():
		bits |= int(open.has(EDGES.keys()[k])) << k
	p.s.put_u16(bits)
	g.net.say(p)


static func heard(g, l) -> bool:
	var bits: int = l.u16()
	if not l.done() or bits >= 1 << EDGES.size():
		return false
	var fresh_ := []
	for k in EDGES.size():
		var id: String = EDGES.keys()[k]
		if bits >> k & 1 and not open.has(id):
			open[id] = true
			fresh_.append(id)
	if fresh_.size() == 1:
		g._sfx("lever", null, -4.0)
		g._say("Друг открыл ход: %s и %s. Вагонетка ездит и у тебя." % [NAMES[EDGES[fresh_[0]]["a"]], NAMES[EDGES[fresh_[0]]["b"]]], 6.0)
	if not fresh_.is_empty():
		g._save()
	return true


# ---------- вагонетка ----------

# имя места наверху экрана
static func title(g) -> String:
	var key: String = g.Vaults.run["key"]
	var p: Vector2 = (g.hero.pos - g.Vaults.at(g, 0, 0)) / TS
	var fork: int = fork_of(key)
	if p.y > RAIL - 2.0 and p.x > (0 if key == "bazaar" else fork):
		return "Рельсы под городом"
	if p.x < fork or base(key).is_empty():
		return name_of(key)
	return "Развилка" if p.x < fork + 17 else "Ход: %s и %s" % [NAMES[first_of(key)], NAMES[last_of(key)]]


static func riding(g) -> bool:
	return g.hero.ride != null and g.hero.ride.get("how", "") == "mine"


static func _spot(g, C: Dictionary) -> Vector2:
	return Vector2(C["x"], g.Vaults.at(g, 0, RAIL + 0.5).y)


static func _cart_prop(g) -> void:
	var C: Dictionary = g.Vaults.run["cart"]
	var p: Dictionary = g.Places._use(g, "under_cart", 0.0, 0.0, [], "", func(gm, _q): sit(gm))
	C["prop"] = p
	p["draw"] = func(cv, _q): draw_cart(g, cv, _spot(g, C), C, null if not riding(g) else g.hero)
	p["glow"] = func(): return [_spot(g, C) + Vector2(0, -30), 210.0, 0.8, Color(1.0, 0.8, 0.5)]
	_seat(g, C)


static func _seat(g, C: Dictionary) -> void:
	var p: Dictionary = C["prop"]
	p["pos"] = _spot(g, C) + Vector2(0, 8)
	var still: bool = C["to"] < 0 and not riding(g)
	var ways := dests(here(g))
	p["cols"] = [[Vector2(-10, -8), 16.0], [Vector2(10, -8), 16.0]] if still else []
	p["kind"] = "use" if still and not ways.is_empty() else "deco"
	p["label"] = "Сесть в вагонетку" + (": " + " или ".join(ways.map(func(id): return NAMES[id])) if ways.size() < 3 else "")


# соседние станции, до которых есть рельсы
static func ways_from(key: String, n: int) -> Array:
	var out := []
	if n > 0 and open.has(edge(key, n - 1)):
		out.append(n - 1)
	if n < MAPS[key]["stops"].size() - 1 and open.has(edge(key, n)):
		out.append(n + 1)
	return out


static func sit(g) -> void:
	var h = g.hero
	g._leave_everything()
	h.roll_t = 0.0
	h.leap = {}
	h.kb = Vector2.ZERO
	h.ride = {"how": "mine", "t": 0.0}
	h.pos = _spot(g, g.Vaults.run["cart"])
	h.face = PI / 2.0
	g._sfx("rustle", null, -6.0)


static func roll(g, to: int) -> void:
	var C: Dictionary = g.Vaults.run["cart"]
	C["from"] = C["n"]
	C["to"] = to
	C["v"] = maxf(C["v"], 40.0)
	g._sfx("creak", null, -4.0)
	g._sfx("gear", null, -8.0)


static func get_off(g) -> void:
	var h = g.hero
	h.ride = null
	h.inv_t = 0.3
	h.pos = _spot(g, g.Vaults.run["cart"]) + Vector2(0, 40)
	g._sfx("step_stone", null, 0.0)


# вор в вагонетке. Зовёт tricks.ride
static func ride(g, dt: float) -> void:
	var h = g.hero
	var C: Dictionary = g.Vaults.run["cart"]
	h.ride["t"] += dt
	h.moving = false
	h.sneaking = false
	h.crowd = false
	h.inv_t = 0.0
	h.step_dir = Vector2.ZERO
	if C["to"] < 0:
		var ways := ways_from(g.Vaults.run["key"], C["n"])
		var far := dests(here(g))
		var x: float = g.inp["move"].x
		var pick := -1
		if h.ride["t"] > 0.45 and not h.ride.has("asked"):
			h.ride["asked"] = true
			if far.size() > 1 and far.size() > ways.size():      # дорог много: место выбирают на карте
				g.pause.open_map(g)
				return
			if far.size() == 1 and ways.is_empty():
				way = far[0]
				go_on(g)
				return
		for n in ways:
			if far.size() == 1 and h.ride["t"] > 0.45 and h.ride["t"] < 0.6 or x > 0.5 and n > C["n"] or x < -0.5 and n < C["n"]:
				pick = n
		if pick >= 0:
			roll(g, pick)
		elif h.ride["t"] > 0.3 and (g.inp.get("interact", false) or g.inp["roll"] or absf(g.inp["move"].y) > 0.7):
			g.inp["interact"] = false
			g.inp["roll"] = false
			get_off(g)
			return
	h.pos = _spot(g, C)
	h.face = (0.0 if C["to"] > C["from"] else PI) if C["to"] >= 0 else PI / 2.0


static func tick(g, dt: float) -> void:
	if not on(g):
		return
	bars(g, dt)
	_friend(g)
	var C: Dictionary = g.Vaults.run["cart"]
	if C["to"] >= 0:
		var goal: float = g.Vaults.at(g, stops(g.Vaults.run["key"])[C["to"]], 0).x
		var left := absf(goal - float(C["x"]))
		var k := 1.5 if gift("village") else 1.0      # смазка
		C["v"] = minf(minf(float(C["v"]) + PUSH * k * dt, FAST * k), sqrt(2.0 * STOP * k * left) + 26.0)
		var step: float = C["v"] * dt
		C["spin"] = fposmod(float(C["spin"]) + step / 7.0 * signf(goal - float(C["x"])), 8.0)
		C["bell"] -= dt
		if C["bell"] <= 0.0:
			C["bell"] = clampf(260.0 / maxf(60.0, C["v"]), 0.16, 0.7)
			g._sfx("creak", _spot(g, C), -17.0, 0.15)
		if riding(g):
			g.shake = maxf(g.shake, 0.05 * float(C["v"]) / FAST)
		C["x"] = move_toward(float(C["x"]), goal, step)
		if absf(goal - float(C["x"])) < 0.5:
			_halt(g, C)
			if not on(g):
				return
	if riding(g):
		g.hero.pos = _spot(g, C)
	_seat(g, C)


static func _halt(g, C: Dictionary) -> void:
	C["n"] = C["to"]
	C["from"] = C["n"]
	C["to"] = -1
	C["v"] = 0.0
	g._sfx("thud", _spot(g, C), 0.0)
	g.juice.dust(_spot(g, C) + Vector2(0, 10), 6, Vector2.ZERO, 1.0)
	C["end"] = ""
	if not riding(g):
		return
	g.shake = maxf(g.shake, 0.15)
	g.hero.ride["t"] = 1.0
	if way != "":
		go_on(g)
	elif ways_from(g.Vaults.run["key"], C["n"]).size() < 2:
		get_off(g)


# ---------- наверх ----------

static func up(g, id: String) -> void:
	way = ""
	var here: String = g.houses.home.get("stop", "")
	if here != id:      # вылез в другом месте: след потерян
		for e in g.houses.run["chasers"]:
			if not e.dead and e.state == "chase":
				e.state = "patrol"
				e.alert = 0.0
		g.wanted = false
	g.hero.ride = null
	g.houses.leave(g, hole(g, id), true)
	g.Road.slip(g)


static func lair(g) -> void:
	up(g, "home")
	g.go_home(true)


# ---------- рисунок ----------

static func _ladder(c: CanvasItem, o: Vector2) -> void:
	c.draw_rect(Rect2(o + Vector2(-26, -112), Vector2(52, 92)), Color("120c0e"))
	c.draw_rect(Rect2(o + Vector2(-22, -112), Vector2(44, 26)), Color(1.0, 0.74, 0.4, 0.35))
	for x in [-17.0, 11.0]:
		c.draw_rect(Rect2(o + Vector2(x - 1, -108), Vector2(8, 112)), Color("20192c"))
		c.draw_rect(Rect2(o + Vector2(x + 1, -106), Vector2(4, 108)), Color("9a6a3c"))
	for k in 6:
		c.draw_rect(Rect2(o + Vector2(-17, -96 + k * 17), Vector2(34, 6)), Color("20192c"))
		c.draw_rect(Rect2(o + Vector2(-16, -95 + k * 17), Vector2(32, 4)), Color("c08a50"))


static func draw_cart(g, c: CanvasItem, p: Vector2, C: Dictionary, h) -> void:
	var A = load("res://gears_art.gd")
	var R = load("res://rails.gd")
	var n := int(C["spin"]) % 8
	var fast: float = C["v"] / FAST
	var low := (p + Vector2(0, 16 - (1.5 if fast > 0.2 and int(g.time * 14.0) % 3 == 0 else 0.0))).round()
	Pix.shadow(c, p + Vector2(0, 12), 32.0, 0.45)
	var gold := Color(1.5, 1.22, 0.62) if gift("palace") else Color.WHITE
	A.put(c, A.tex("cart_btrue", func(): return R.body(true, true, 0)), low, gold)
	if h != null:
		g._spr_rig_clip(g._hero_style(), h.face, "breathe", int(g.time * 8.0) % 16, low + Vector2(0, 7), low.y - 18.0)
	A.put(c, A.tex("cart_ftrue%d" % n, func(): return R.body(true, false, n)), low, gold)
	if fast > 0.3:      # ветер и искры из-под колёс
		var s := signf(cos(h.face)) if h != null else 1.0
		for x in 5:
			var t := fposmod(g.time * 3.2 + x * 0.23, 1.0)
			var o := low + Vector2(-s * (30.0 + t * 70.0), -62.0 + x * 13.0)
			c.draw_line(o, o - Vector2(s * 30.0 * fast, 0), Color(1, 1, 1, 0.38 * (1.0 - t)), 2.0)
		for x in 4:
			var t := fposmod(g.time * 5.0 + x * 0.31, 1.0)
			c.draw_rect(Rect2(low + Vector2(-s * (16.0 + t * 40.0), -5.0 - sin(t * PI) * (6.0 + x * 3.0)), Vector2(3, 3)), Color(1.0, 0.8, 0.35, 1.0 - t))


static func draw_low(g, c: CanvasItem) -> void:
	if not on(g):
		return
	var A = load("res://gears_art.gd")
	var R = load("res://rails.gd")
	var map: Array = g.Vaults.run["map"]
	var o: Vector2 = g.Vaults.at(g, 0, 0)
	var key: String = g.Vaults.run["key"]
	var x1: int = 1 if key == "bazaar" else fork_of(key) + 3
	var x0 := maxi(x1, int((g.cam_view.x - o.x) / TS) - 1)
	for x in range(x0, mini(String(map[0]).length() - 2, x0 + 30)):
		var sides := [x < String(map[0]).length() - 3, false, x > x1, false]
		A.flat(c, A.tex("rail%s%sfalse-1" % [sides[0], sides[2]], func(): return R.rail(sides, false, -1)), g.Vaults.at(g, x + 0.5, RAIL + 1))
	# крепь через каждые девять клеток: столбы, перекладина и фонарь, на ходу они мелькают
	for k in range(x1 + 2, String(map[0]).length() - 2, 9):
		if k < x0 - 2 or k > x0 + 31 or map[RAIL - 2][k] != "#" or map[RAIL - 2][k - 1] != "#" or map[RAIL - 2][k + 1] != "#":
			continue
		_prop_up(g, c, g.Vaults.at(g, k, RAIL - 1))
	# друг едет мимо: под ним вагонетка
	if g.net.seen_by(g) and absf(g.net.ghost.pos.y - g.Vaults.at(g, 0, RAIL + 0.5).y) < 3.0:
		draw_cart(g, c, g.net.ghost.pos, {"spin": fposmod(g.net.ghost.pos.x / 7.0, 8.0), "v": 0.0}, null)


static func _prop_up(g, c: CanvasItem, o: Vector2) -> void:
	var ink := Color("1c1210")
	c.draw_rect(Rect2(o + Vector2(-46, -92), Vector2(92, 15)), ink)
	c.draw_rect(Rect2(o + Vector2(-44, -90), Vector2(88, 11)), Color("8a5a34"))
	c.draw_rect(Rect2(o + Vector2(-44, -90), Vector2(88, 3)), Color("b98050"))
	for x in [-40.0, 28.0]:
		c.draw_rect(Rect2(o + Vector2(x, -78), Vector2(13, 84)), ink)
		c.draw_rect(Rect2(o + Vector2(x + 2, -78), Vector2(9, 82)), Color("74482a"))
		c.draw_rect(Rect2(o + Vector2(x + 2, -78), Vector2(3, 82)), Color("a06c40"))
		for y in [-66.0, -8.0]:
			c.draw_rect(Rect2(o + Vector2(x + 2, y), Vector2(9, 4)), Color("4d565e"))
	var sway := roundf(sin(g.time * 2.0 + o.x) * 2.0)
	var m := o + Vector2(sway, -56)
	c.draw_line(o + Vector2(0, -78), m, ink, 3.0)
	c.draw_rect(Rect2(m + Vector2(-8, 0), Vector2(16, 20)), ink)
	c.draw_rect(Rect2(m + Vector2(-5, 4), Vector2(10, 12)), Color(1.0, 0.80 + 0.08 * sin(g.time * 9.0 + o.x), 0.42))


# сам вор рисуется вместе с вагонеткой
static func draw_hero(g) -> bool:
	return riding(g) and not g.hero.dead


static func hint(g, c: CanvasItem) -> void:
	if not on(g) or not riding(g):
		return
	var C: Dictionary = g.Vaults.run["cart"]
	if C["to"] >= 0:
		return
	var key: String = g.Vaults.run["key"]
	var f := ThemeDB.fallback_font
	for n in ways_from(key, C["n"]):
		var right: bool = n > C["n"]
		var at: Vector2 = _spot(g, C) + Vector2(64 if right else -98, -46)
		preload("res://school.gd").keycap(c, f, at, "D" if right else "A", 0.5 + 0.5 * sin(g.time * 5.0))
		var word: String = NAMES[MAPS[key]["stops"][n]]
		var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		g._ink(c, f, at + Vector2(17 - w * 0.5, 54), word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color("ffe9bd"))


# ---------- карта ходов ----------

const HUB := Vector2(224, 80)      # развилка, клетки города
const BEND := {"home": [Vector2(238, 168), Vector2(238, 112)], "craft": [Vector2(212, 63), Vector2(132, 62)],
	"observatory": [Vector2(252, 62), Vector2(234, 64)], "slums": [Vector2(300, 240), Vector2(250, 236)], "caravan": [Vector2(302, 180), Vector2(322, 200)],
	"village": [Vector2(98, 57), Vector2(46, 57)], "rich": [Vector2(200, 236), Vector2(160, 238)], "koksaray": [Vector2(104, 196), Vector2(92, 160)],
	"palace": [Vector2(58, 182), Vector2(100, 188), Vector2(112, 206)]}
const PLATE := {"craft": -44.0, "observatory": -44.0, "village": -44.0, "koksaray": -44.0, "slums": -44.0, "palace": -44.0}      # подпись над кружком, у остальных под ним

static var pick := ""


# под землёй и у туннеля в логове M открывает эту карту, а не город
static func page(g) -> bool:
	return on(g) or g.mode == "lair" and g._use_city()


static func C():
	return load("res://chart.gd")


static func _node(id: String) -> Vector2:
	if id == "fork":
		return HUB
	if id == "home":
		return g_way().off("home") + Vector2(40, 14)
	return g_way().off(id) + (EXITS[id] if EXITS.has(id) else load("res://vaults.gd").SETS[id]["at"])


static func g_way():
	return load("res://way.gd")


# ход точками на листе
static func line(id: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	var pts: Array = [_node(EDGES[id]["a"]) if EDGES[id]["a"] != "bazaar" else HUB] + BEND[id] + [_node(EDGES[id]["b"]) if EDGES[id]["b"] != "bazaar" else HUB]
	for p in pts:
		out.append(C().at(p * TS))
	return out


static func _along(pts: PackedVector2Array, u: float) -> Vector2:
	var all := 0.0
	for k in pts.size() - 1:
		all += pts[k].distance_to(pts[k + 1])
	var left := clampf(u, 0.0, 1.0) * all
	for k in pts.size() - 1:
		var d := pts[k].distance_to(pts[k + 1])
		if left <= d:
			return pts[k].lerp(pts[k + 1], left / maxf(d, 0.01))
		left -= d
	return pts[-1]


# где вор сейчас, точка на листе
static func me(g) -> Vector2:
	if not on(g):
		return C().at(_node("home") * TS)
	var key: String = g.Vaults.run["key"]
	var p: Vector2 = (g.hero.pos - g.Vaults.at(g, 0, 0)) / TS
	var at := stops(key)
	var fork := fork_of(key)
	var tail := tail_of(key)
	if key == "bazaar":
		if p.y > RAIL - 1.6 and p.x < at[1]:
			return _along(line("home"), (p.x - at[0]) / (at[1] - at[0]))
		if p.x < fork:
			return C().at(_node(key) * TS).lerp(C().at(HUB * TS), clampf(p.x / fork, 0.0, 1.0))
		if p.y <= RAIL - 1.6 and p.x < fork + 17:
			return C().at(HUB * TS)
	return _along(line(tail), (p.x - at[-2]) / (at[-1] - at[-2]))


static func _track(c: CanvasItem, pts: PackedVector2Array, ok: bool, wide := 1.0) -> void:
	if not ok:
		var len := 0.0
		for k in pts.size() - 1:
			len += pts[k].distance_to(pts[k + 1])
		var n := int(len / 13.0)
		for k in n:
			var a := _along(pts, (k + 0.2) / n)
			var b := _along(pts, (k + 0.75) / n)
			c.draw_line(a, b, Color("20140f"), 7.0 * wide)
			c.draw_line(a, b, Color("e8cf98"), 3.6 * wide)
		return
	c.draw_polyline(pts, Color("20140f"), 13.0 * wide)
	c.draw_polyline(pts, Color("8a5a34"), 10.0 * wide)
	for k in pts.size() - 1:
		var v := pts[k].direction_to(pts[k + 1])
		var o := v.orthogonal()
		var n := int(pts[k].distance_to(pts[k + 1]) / 8.0)
		for i in n:
			var m := pts[k] + v * (i + 0.5) * 8.0
			c.draw_line(m - o * 5.5 * wide, m + o * 5.5 * wide, Color("4a2c1c"), 2.5)
	for k in pts.size() - 1:
		var o := pts[k].direction_to(pts[k + 1]).orthogonal() * 3.0 * wide
		c.draw_line(pts[k] + o, pts[k + 1] + o, Color("dfe6ee"), 1.8)
		c.draw_line(pts[k] - o, pts[k + 1] - o, Color("dfe6ee"), 1.8)


static func _badge(c: CanvasItem, o: Vector2, ok: bool, lit: bool) -> void:
	var r := 14.0 if lit else 12.0
	c.draw_circle(o, r + 2.0, Color("20140f"))
	c.draw_circle(o, r, Color("2f7a4a") if ok else Color("7a6a58"))
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(-6, 0), o + Vector2(0, -8), o + Vector2(6, 0)]), Color("f8e8c0"))
	c.draw_rect(Rect2(o + Vector2(-2, -1), Vector2(4, 8)), Color("f8e8c0"))


static func _plate(c: CanvasItem, o: Vector2, word: String, lit: bool, size := 15) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var r := Rect2(o + Vector2(-w * 0.5 - 7, 0), Vector2(w + 14, size + 8))
	if size == 13:      # на листе карты подпись не вылезает за край
		r.position.x = minf(r.position.x, C().ORIGIN.x + Lanes.SIZE.x * C().K - r.size.x - 3.0)
	c.draw_rect(r.grow(2), Color("20140f"))
	c.draw_rect(r, Color("ffe08a") if lit else Color("f4e2b8"))
	c.draw_string(f, r.position + Vector2(7, size + 2), word, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("2a1712"))


static func ends() -> Array:
	return ["home", "bazaar", "craft", "village", "observatory", "slums", "caravan", "rich", "koksaray", "palace"]


static func _seat_of(id: String) -> Vector2:
	return C().at(_node(id) * TS)


static func draw_page(g, c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var Ch = C()
	var all := Rect2(Ch.ORIGIN, Vector2(Lanes.SIZE) * Ch.K)
	c.draw_rect(all.grow(5), Color("20140f"))
	c.draw_rect(all, Color("4a3526"))
	for k in 260:      # земля с камешками
		var p := all.position + Vector2(posmod(k * 137 + 31, int(all.size.x) - 6), posmod(k * k * 29 + k * 43 + 13, int(all.size.y) - 6))
		c.draw_rect(Rect2(p, Vector2(3 + k % 3, 2)), Color("5c4431") if k % 3 else Color("3a291e"))
	for q in Lanes.CELLS:
		var b := Rect2(Ch.ORIGIN + Vector2(q[1].position + q[2]) * Ch.K, Vector2(64, 44) * Ch.K).grow(2)
		c.draw_rect(b, Color(0.93, 0.80, 0.58, 0.20 if q[0] in ends() else 0.09))
		c.draw_rect(b, Color(0.93, 0.80, 0.58, 0.22), false, 1.0)
		if not q[0] in ends():
			c.draw_string(f, b.position + Vector2(0, b.size.y * 0.5 + 5), Signs.SHORT[q[0]], HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 12, Color(0.95, 0.86, 0.68, 0.5))
	var key := "bazaar"
	var stub := PackedVector2Array([_seat_of(key), Ch.at(HUB * TS)])
	_track(c, stub, false, 0.8)
	if open.has("home"):      # лаз пройден: просто дорога
		c.draw_line(stub[0], stub[1], Color("20140f"), 9.0)
		c.draw_line(stub[0], stub[1], Color("c89a5a"), 5.0)
	for id in EDGES:
		_track(c, line(id), open.has(id))
	# развилка: три дороги из одной точки
	var h: Vector2 = Ch.at(HUB * TS)
	c.draw_circle(h, 11.0, Color("20140f"))
	c.draw_circle(h, 9.0, Color("ffcf4a"))
	for v in [Vector2(0, 7), Vector2(-5, -4), Vector2(5, -4)]:
		c.draw_line(h, h + v, Color("3b2418"), 3.0)
	for id in ends():
		var o := _seat_of(id)
		var ok: bool = id in ["home", key] or not road("home", id).is_empty() or open.has(id)
		_badge(c, o, ok, id == pick and choosing(g))
		_plate(c, o + Vector2(0, PLATE.get(id, 19.0)), NAMES[id], id == pick and choosing(g), 13)
	var goal: String = g.Travel.aim(g)
	if goal in ends():
		var o := _seat_of(goal) + Vector2(24, -8)
		for k: Array in [[10.0, Color("20140f")], [7.0, Color("ffcf4a")]]:
			var r: float = k[0]
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -r), o + Vector2(r, 0), o + Vector2(0, r), o + Vector2(-r, 0)]), k[1])
	if on(g):
		var m := me(g)
		var beat := 0.5 + 0.5 * sin(g.time * 5.0)
		c.draw_circle(m, 13.0 + 5.0 * beat, Color(0.3, 0.95, 1.0, 0.35))
		c.draw_circle(m, 8.0, Color("0b2a30"))
		c.draw_circle(m, 6.0, Color("7ee0ff"))
	_side(g, c, Rect2(all.end.x + 20, all.position.y, 1050 - all.end.x - 20, all.size.y))


# справа: комнаты этого хода по порядку, где вор и что впереди
static func _side(g, c: CanvasItem, r: Rect2) -> void:
	var f := ThemeDB.fallback_font
	var ink := Color("3b3028")
	var key: String = g.Vaults.run["key"] if on(g) and not choosing(g) else (EDGES[pick]["map"] if EDGES.has(pick) else "bazaar")
	var V = load("res://vaults.gd")
	var list: Array = V.chain(key)
	var fork: int = base(key).size()
	var now := -1
	if on(g) and g.Vaults.run["key"] == key:
		var p: Vector2 = (g.hero.pos - g.Vaults.at(g, 0, 0)) / TS
		now = g.Vaults._room_of(int(p.x)) if p.y < RAIL - 1.6 else -2
	var tail := tail_of(key)
	var parts := [[NAMES[first_of(key)] + " → " + NAMES[last_of(key)], range(fork + 1, list.size() - 1), open.has(tail), "рычаг в конце"]]
	if key == "bazaar":
		parts = [["Базар → развилка", range(0, fork), open.has("home"), "рычаг в конце"], ["Развилка → Мастера", range(fork + 1, list.size() - 1), open.has("craft"), "рычаг в конце"]]
	elif fork > 0:
		parts.push_front([name_of(key), range(0, fork), V.got.has(key), ""])
	var y := r.position.y + 20
	for part in parts:
		c.draw_string(f, Vector2(r.position.x, y), part[0], HORIZONTAL_ALIGNMENT_LEFT, r.size.x, 17 if String(part[0]).length() < 22 else 14, Color("5a2a20"))
		var x := r.position.x
		for k: int in part[1]:
			var rows: Array = V.room(list[k])
			_cell(c, Vector2(x, y + 10), rows, part[2] or now > k, now == k, g.time, chest.has(key))
			x += 36.0
		y += 56.0
		if part[3] != "":      # в конце рычаг
			var o := Vector2(r.position.x, y)
			c.draw_rect(Rect2(o, Vector2(32, 24)), Color("20140f"))
			c.draw_rect(Rect2(o + Vector2(2, 2), Vector2(28, 20)), Color("2f7a4a") if part[2] else Color("a8463a"))
			c.draw_line(o + Vector2(16, 19), o + (Vector2(9, 6) if part[2] else Vector2(23, 6)), Color("f8e8c0"), 3.0)
			c.draw_string(f, o + Vector2(40, 17), "вагонетка ездит" if part[2] else part[3], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40.0, 15, ink)
			y += 44.0
		y += 20.0
	c.draw_string(f, Vector2(r.position.x, y), "Большой сундук", HORIZONTAL_ALIGNMENT_LEFT, r.size.x, 15, Color("5a2a20"))
	c.draw_string(f, Vector2(r.position.x, y + 20), MAPS[key]["gift"] if chest.has(key) else "ещё не открыт", HORIZONTAL_ALIGNMENT_LEFT, r.size.x, 14, ink)
	y += 52.0
	_track(c, PackedVector2Array([Vector2(r.position.x + 4, y), Vector2(r.position.x + 56, y)]), true, 0.8)
	c.draw_string(f, Vector2(r.position.x + 68, y + 5), "вагонетка", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
	_track(c, PackedVector2Array([Vector2(r.position.x + 4, y + 26), Vector2(r.position.x + 56, y + 26)]), false)
	c.draw_string(f, Vector2(r.position.x + 68, y + 31), "не пройдено", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)


# комната картинкой: какая там главная ловушка
static func _cell(c: CanvasItem, o: Vector2, rows: Array, done: bool, here: bool, t: float, got: bool) -> void:
	var s := Vector2(32, 34)
	c.draw_rect(Rect2(o, s), Color("20140f"))
	c.draw_rect(Rect2(o + Vector2(2, 2), s - Vector2(4, 4)), Color("6f8a5c") if done else Color("c89a6a"))
	var all := "".join(rows)
	var m := o + s * 0.5
	var ink := Color("20140f")
	var light := Color("fff0cc")
	if "K" in all:
		c.draw_rect(Rect2(m + Vector2(-10, -4), Vector2(20, 12)), ink)
		c.draw_rect(Rect2(m + Vector2(-8, -2), Vector2(16, 8)), Color("b06a34"))
		c.draw_rect(Rect2(m + Vector2(-10, -15 if got else -9), Vector2(20, 6)), ink)
		c.draw_rect(Rect2(m + Vector2(-8, -13 if got else -7), Vector2(16, 3)), Color("e8b040"))
	elif "f" in all:
		for y in [-7, 1, 9]:
			c.draw_polyline(PackedVector2Array([m + Vector2(-12, y), m + Vector2(-6, y - 4), m + Vector2(0, y), m + Vector2(6, y - 4), m + Vector2(12, y)]), Color("2a6a80"), 3.0)
	elif "F" in all:
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(-8, 11), m + Vector2(-9, 1), m + Vector2(-3, -3), m + Vector2(0, -13), m + Vector2(5, -3), m + Vector2(9, 2), m + Vector2(8, 11)]), Color("c8421c"))
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(-4, 11), m + Vector2(-4, 5), m + Vector2(0, -2), m + Vector2(4, 5), m + Vector2(4, 11)]), Color("ffd060"))
	elif "4" in all:
		for v in [Vector2(-7, 6), Vector2(7, -6)]:
			c.draw_rect(Rect2(m + v - Vector2(6, 6), Vector2(12, 12)), Color("22386a"))
			c.draw_rect(Rect2(m + v - Vector2(3, 3), Vector2(6, 6)), Color("ffd870"))
	elif "V" in all:
		c.draw_rect(Rect2(m + Vector2(-13, -14), Vector2(10, 28)), ink)
		for y in [-9, 0, 9]:
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-3, y - 4), m + Vector2(9, y), m + Vector2(-3, y + 4)]), light)
	elif "Y" in all:
		for x in [-8, 0, 8]:
			c.draw_line(m + Vector2(x, -13), m + Vector2(x, 3 + absi(x)), ink, 2.5)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(x - 4, 2 + absi(x)), m + Vector2(x + 4, 2 + absi(x)), m + Vector2(x, 8 + absi(x))]), light)
	elif "~" in all:
		c.draw_arc(m, 11.0, 0.2, 5.6, 16, ink, 2.5)
		c.draw_arc(m, 6.0, 2.0, 7.4, 12, light, 2.5)
		c.draw_circle(m, 2.0, ink)
	elif "A" in all:
		c.draw_line(m + Vector2(-6, 13), m + Vector2(4, -12), ink, 3.5)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(1, -12), m + Vector2(12, -8), m + Vector2(10, 3), m + Vector2(-1, -3)]), light)
	elif "L" in all:
		for x in [-9, -3, 3, 9]:
			c.draw_line(m + Vector2(x, -10), m + Vector2(x, 10), ink, 3.0)
	elif "H" in all or "h" in all or "B" in all:
		c.draw_line(m + Vector2(-11, -7), m + Vector2(11, -7), ink, 4.0)
		c.draw_circle(m + Vector2(0, 2), 3.5, light)
		c.draw_line(m + Vector2(0, -6), m + Vector2(0, 11), light, 3.0)
	elif "O" in all:
		c.draw_line(m + Vector2(0, -12), m + Vector2(0, 12), ink, 6.0)
		c.draw_arc(m, 9.0, 0.3, 5.4, 14, light, 2.5)
	elif "j" in all:
		c.draw_line(m + Vector2(-11, 7), m + Vector2(11, 7), ink, 5.0)
		c.draw_polyline(PackedVector2Array([m + Vector2(-9, 3), m + Vector2(0, -11), m + Vector2(9, 3)]), light, 2.5)
	elif "=" in all:
		c.draw_line(m + Vector2(-13, 3), m + Vector2(13, 3), light, 3.0)
		c.draw_circle(m + Vector2(0, -8), 3.5, ink)
		c.draw_line(m + Vector2(0, -6), m + Vector2(0, 2), ink, 4.0)
	elif "X" in all:
		c.draw_rect(Rect2(m + Vector2(-9, -13), Vector2(18, 13)), ink)
		c.draw_rect(Rect2(m + Vector2(-9, 8), Vector2(18, 4)), light)
	elif "g" in all:
		for x in [-9, -3, 3, 9]:
			c.draw_line(m + Vector2(x, -12), m + Vector2(x, 2), ink, 3.0)
		c.draw_line(m + Vector2(-9, 9), m + Vector2(9, 9), light, 3.0)
	elif "b" in all and not "1" in all:
		c.draw_line(m + Vector2(-2, -13), m + Vector2(3, 2), ink, 2.5)
		c.draw_arc(m + Vector2(3, 0), 8.0, 0.1, PI - 0.1, 10, light, 5.0)
	elif "1" in all:
		for x in [-8, 0, 8]:
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(x - 4, 9), m + Vector2(x, -9), m + Vector2(x + 4, 9)]), ink)
	else:
		c.draw_rect(Rect2(m + Vector2(-7, -8), Vector2(14, 18)), ink)
	if here:
		var beat := 0.5 + 0.5 * sin(t * 5.0)
		c.draw_rect(Rect2(o, s).grow(2.0), Color(0.49, 0.88, 1.0, 0.6 + 0.4 * beat), false, 3.0)


# выбирает ли место: у туннеля в логове и сидя в стоящей вагонетке
static func choosing(g) -> bool:
	return not on(g) or riding(g) and g.Vaults.run["cart"]["to"] < 0


# "" — ничего, "go" — закрыть карту
static func input(g, mouse: Vector2, moved: bool, click: bool, go: bool, step: int) -> String:
	var list := ends()
	if not choosing(g):
		return "go" if go and not click else ""
	var can := (func(id): return reach(id) != "") if not on(g) else (func(id): return id != here(g) and not plan(here(g), id).is_empty())
	if not pick in list or on(g) and pick == here(g):
		pick = list.filter(can)[0] if list.any(can) else "bazaar"
	if step != 0:      # стрелки ходят только по тем местам, куда можно
		var some: Array = list.filter(func(id): return can.call(id) or id == pick)
		pick = some[posmod(some.find(pick) + step, some.size())]
		g._sfx("ui_move", null, 0.0)
	if moved or click:
		for id in list:
			if _seat_of(id).distance_to(mouse) < 24.0 or Rect2(_seat_of(id) + Vector2(-46, PLATE.get(id, 19.0) - 2.0), Vector2(92, 26)).has_point(mouse):
				pick = id
				go = go or click
	if not go:
		return ""
	if not can.call(pick) or g.jail != null or not on(g) and g.den.leaving >= 0.0:
		g._sfx("bars", null, -8.0)
		return ""
	way = pick
	if on(g):
		go_on.call_deferred(g)
		return "go"
	g.dest = "home"
	g.den.leaving = 0.0
	g._sfx("hatch", null, -4.0)
	return "go"


static func words(g) -> String:
	if not pick in ends():
		pick = "bazaar"
	if not choosing(g):
		return g.Opt.say("M  закрыть")
	var from := here(g) if on(g) else "home"
	if on(g) and pick == from:
		return "Ты здесь"
	if pick == "home" and not on(g):
		return g.Opt.say("E  выйти своей дверью")
	var p := plan(from, pick)
	if not p.is_empty():
		return g.Opt.say("E  поехать: %s" % NAMES[pick]) if not p["run"] else g.Opt.say("E  до начала хода, дальше бегом: %s" % NAMES[pick])
	if pick == "bazaar" or EDGES[pick]["a"] == pick:
		return "Рельсы закрыты. Начало хода: старый лаз, %s" % NAMES[pick]
	var need: String = EDGES[pick]["a"]
	return "Сперва открой дорогу до места: %s" % NAMES[need]


# на карте города: ходы тонко, чтобы видно было, откуда куда
static func draw_city(g, c: CanvasItem) -> void:
	for id in EDGES:
		if open.has(id):
			_track(c, line(id), true, 0.45)
	for id in EXITS:
		if open.has(id):
			g.Way.icon(c, {"key": "under"}, _seat_of(id))
