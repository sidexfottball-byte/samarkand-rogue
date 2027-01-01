extends RefCounted
# Механизмы логова. Сила — это вращение: колесо на подземном ручье, ветряк или рукоятка крутят валы, валы крутят пилу, бур,
# пресс, ленты, котёл и динамо. Соседние по сторонам клетки сцеплены сами. Каждый механизм берёт силу, и чем быстрее крутится,
# тем больше: не хватило — встаёт вся линия. Динамо даёт ток по медным проводам, кувшины его копят, шпиль ловит молнию.
# Работает и пока вор в городе. Рисунки и движение в gears_art.gd, детали ставят в стройке (B), раздел «Механизмы».
const Chores := preload("res://chores.gd")      # поливалка, точило, мельница, кормушка, подъёмник, сигналка
const LIST := {
	"crank": {"name": "Рукоятка: покрутил, и минуту крутится", "cost": {"wood": 2, "iron": 1}, "hp": 2, "solid": true, "low": true},
	"waterwheel": {"name": "Водяное колесо: у дальней стены, там ручей", "cost": {"wood": 7, "iron": 2}, "hp": 4, "solid": true, "low": true},
	"windshaft": {"name": "Ветряк: у дальней стены, крылья на крыше", "cost": {"wood": 6, "iron": 2, "coins": 30}, "hp": 4, "solid": true, "low": true},
	"shaft": {"name": "Вал: передаёт вращение", "cost": {"wood": 1}, "hp": 2, "low": true},
	"gearbox": {"name": "Шестерни: меняют скорость линии", "cost": {"wood": 2, "iron": 1}, "hp": 3, "solid": true, "low": true},
	"saw": {"name": "Лесопилка: валит тополь рядом", "cost": {"wood": 3, "iron": 3}, "hp": 4, "solid": true, "low": true},
	"fan": {"name": "Вентилятор: дует сквозь чан, жаровню или печь на ленту", "cost": {"wood": 3, "iron": 3}, "hp": 3, "solid": true, "low": true},
	"vat": {"name": "Чан с водой: для вентилятора и паровой машины", "cost": {"wood": 5, "iron": 1}, "hp": 3, "solid": true, "low": true},
	"furnace": {"name": "Плавильная печь: из руды слитки", "cost": {"brick": 6, "stone": 2}, "hp": 6, "solid": true, "low": true},
	"engine": {"name": "Паровая машина: крутит валы на огне и воде", "cost": {"brick": 3, "iron": 3, "copper": 3}, "hp": 6, "solid": true, "low": true},
	"poplar": {"name": "Тополь в кадке: растёт под пилу", "cost": {"wood": 2, "clay": 2}, "hp": 2, "solid": true},
	"drill": {"name": "Бур: ставь у земли, грызёт камень и медь", "cost": {"wood": 2, "iron": 5}, "hp": 5, "solid": true, "low": true},
	"press": {"name": "Пресс: кирпич из глины или дроблёная руда", "cost": {"stone": 3, "iron": 3}, "hp": 5, "solid": true, "low": true},
	"belt": {"name": "Лента: везёт добытое", "cost": {"wood": 1}, "hp": 1, "low": true},
	"bunker": {"name": "Приёмный ларь: складывает на склад", "cost": {"wood": 4}, "hp": 4, "solid": true, "low": true},
	"loader": {"name": "Загрузчик: берёт из сундука на ленту", "cost": {"wood": 3, "iron": 3}, "hp": 3, "solid": true, "low": true},
	"sorter": {"name": "Сортировщик: разводит вещи по сторонам", "cost": {"wood": 3, "iron": 3}, "hp": 3, "solid": true, "low": true},
	"unloader": {"name": "Выгрузчик: снимает с ленты в сундук", "cost": {"wood": 3, "iron": 2}, "hp": 3, "solid": true, "low": true},
	"rail": {"name": "Рельсы: срастаются сами, по ним ходит вагонетка", "cost": {"wood": 2, "iron": 1}, "hp": 2, "low": true},
	"cart": {"name": "Вагонетка: ставь на рельсы, везёт груз и вора", "cost": {"wood": 4, "iron": 3}, "hp": 3, "low": true},
	"stop": {"name": "Остановка: здесь вагонетку грузят и разгружают", "cost": {"wood": 2, "iron": 1}, "hp": 3, "low": true},
	"winch": {"name": "Лебёдка: ставь у рельсов, тянет вагонетку тросом", "cost": {"wood": 3, "iron": 2}, "hp": 3, "solid": true, "low": true},
	"cauldron": {"name": "Большой казан: варит на весь дом", "cost": {"iron": 4, "brick": 4, "clay": 1}, "hp": 6, "solid": true, "low": true},
	"mixer": {"name": "Мешалка: ставь вплотную к большому казану", "cost": {"wood": 3, "iron": 2}, "hp": 3, "solid": true, "low": true},
	"boiler": {"name": "Котёл с мехами: греет комнату и трубы", "cost": {"brick": 6, "iron": 2}, "hp": 6, "solid": true, "low": true},
	"pipe": {"name": "Тёплая труба: ведёт жар по комнатам", "cost": {"clay": 1}, "hp": 1, "low": true},
	"dynamo": {"name": "Динамо: из вращения ток", "cost": {"wood": 2, "iron": 3, "copper": 2, "coins": 20}, "hp": 4, "solid": true, "low": true},
	"wire": {"name": "Медный провод", "cost": {"copper": 1}, "hp": 1, "low": true},
	"bulb": {"name": "Лампа на токе", "cost": {"coins": 10, "iron": 1}, "hp": 1, "solid": true, "low": true},
	"heater": {"name": "Электропечь: греет без дров", "cost": {"iron": 3, "coins": 15}, "hp": 3, "solid": true, "low": true},
	"jar": {"name": "Кувшин с зарядом: копит ток", "cost": {"clay": 3, "iron": 1, "coins": 5}, "hp": 1, "solid": true, "low": true},
	"spire": {"name": "Медный шпиль: у дальней стены, ловит молнию", "cost": {"copper": 3, "coins": 40}, "hp": 3, "solid": true, "low": true},
	"pump": {"name": "Поливалка: сама поливает огород на участке", "cost": {"wood": 3, "iron": 2}, "hp": 4, "solid": true, "low": true},
	"grindstone": {"name": "Точило: само чинит чужое оружие из сундука рядом", "cost": {"stone": 4, "wood": 3}, "hp": 4, "solid": true, "low": true},
	"mill": {"name": "Мельница: твоя пшеница в муку, вдвое больше", "cost": {"stone": 6, "wood": 2}, "hp": 5, "solid": true, "low": true},
	"feeder": {"name": "Кормушка на валу: кормит хлев и собирает молоко", "cost": {"wood": 6, "iron": 1}, "hp": 3, "solid": true, "low": true},
	"lift": {"name": "Подъёмник: товар из логова прямо в лавку", "cost": {"wood": 5, "iron": 3}, "hp": 4, "solid": true, "low": true},
	"siren": {"name": "Сигналка: гонит воров, нужен ток и кувшин", "cost": {"iron": 3, "wood": 1}, "hp": 2, "solid": true, "low": true},
}
const FLAT := ["shaft", "belt", "wire", "pipe", "rail", "stop"]      # лежат на полу, по ним ходят
const POWER := ["crank", "waterwheel", "windshaft", "engine", "shaft", "gearbox"]
const TAB := ["waterwheel", "windshaft", "crank", "shaft", "gearbox", "saw", "poplar", "drill", "press", "vat", "fan", "furnace", "engine", "belt", "bunker", "loader", "sorter", "unloader", "rail", "cart", "stop", "winch", "cauldron", "mixer", "boiler", "pipe", "dynamo", "wire", "bulb", "heater", "jar", "spire", "pump", "grindstone", "mill", "feeder", "lift", "siren"]
const VOLTS := ["dynamo", "wire", "bulb", "heater", "jar", "spire", "siren"]
const HELP := ["pump", "grindstone", "mill", "feeder", "lift"]
const HINT := ["Колесо или ветряк ставь у дальней стены, от них веди валы. Соседние клетки сцепляются сами.",
	"Дальше пила, бур, пресс, котёл. Лента везёт добытое в ларь. Не хватит силы, встанет вся линия.",
	"Загрузчик ставь к сундуку, от него ленту, на развилку сортировщик, у других сундуков выгрузчики.",
	"E у сортировщика: выбери, что в какую сторону. E у загрузчика: что брать. Выгрузчик кладёт и в яхчал.",
	"Пресс дробит руду (ПКМ), вентилятор сквозь чан моет, печь плавит. С каждым шагом больше слитков.",
	"Паровой машине нужны огонь и вода: ставь рядом чан, а дрова и уголь она возьмёт со склада.",
	"Динамо подключи к валу, от него веди провод к лампам и печам. Кувшины на проводе копят ток.",
	"Шпиль на том же проводе в грозу ловит молнию, и все кувшины полны разом.",
	"Вагонетку ставь на рельсы. Лебёдка на валу тянет её туда и обратно, можно и толкать.",
	"На остановках её грузит загрузчик, а разгружает выгрузчик или ларь. ПКМ: прокатиться.",
	"Мешалку ставь вплотную к большому казану и веди к ней вал. Дрова и продукты возьмёт из запасов.",
	"E у казана: плов или шурпа. Готовое уносит выгрузчик в яхчал, шкаф или сундук, или забери сам.",
	"Помощники служат участку наверху: поливалка грядкам, мельница полю, кормушка хлеву.",
	"Подъёмник ставь к сундуку: вещи поедут на витрины лавки. Точило точит само, стоит только дать ему силу."]
const BY_WALL := ["waterwheel", "windshaft", "spire"]
const LOAD := {"saw": 4.0, "drill": 5.0, "press": 4.0, "fan": 3.0, "furnace": 2.0, "belt": 0.5, "loader": 1.5, "sorter": 1.0, "unloader": 1.5, "winch": 2.0, "mixer": 3.0, "boiler": 3.0, "dynamo": 6.0, "pump": 3.0, "grindstone": 3.0, "mill": 5.0, "feeder": 2.0, "lift": 3.0}
const GIVES := {"crank": 5.0, "waterwheel": 12.0}
const WIND := 90.0           # на столько заводится рукоятка
const TURN := 30.0           # за один раз
const TRAY := 12             # столько лежит в самом механизме, если рядом нет ни ленты, ни ларя
const EVERY := {"saw": 6.0, "drill": 28.0, "press": 14.0}
const VEIN := ["stone", "ore_cu", "clay", "stone", "coal", "ore_cu", "clay", "stone", "coal", "stone"]      # железной руды под домом нет: она только в подземелье
const GROW := 40.0           # секунд на ступень тополя, ступеней три
const RIDE := 1.1            # столько едет вещь по одной ленте
const LOG := 150.0           # полено в котле горит столько
const FLOW := 8.0            # ток динамо на первой скорости
const DRAW := {"bulb": 1.0, "heater": 4.0, "siren": 0.5}
const JAR := 900.0           # заряд кувшина: ток на секунды
const DIRS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

const STORE := ["belt", "bunker", "loader", "sorter", "unloader", "lift"]
const EATS := ["press", "furnace"]      # тоже берут с ленты (foundry.gd)
const Foundry := preload("res://foundry.gd")      # чан, вентилятор, печь, паровая машина
const Rails := preload("res://rails.gd")          # рельсы, вагонетка, лебёдка
const Mixer := preload("res://mixer.gd")          # большой казан и мешалка
const Art := preload("res://gears_art.gd")
const Depot := preload("res://depot.gd")      # автосклад

static var out := false      # вор в городе: придёт — расскажем, что наработано
static var st := {}          # клетка -> своё состояние механизма
static var nets: Array = []  # линии вращения: {cells, power, load, speed, run}
static var wires: Array = [] # сети тока: {cells, make, need, on, full}
static var pipes: Array = [] # трубы: {cells, on}
static var where := {}       # клетка -> номер своей линии
static var dirty := true
static var stamp := -1.0     # до какого времени игры всё посчитано
static var bolt := 0.0       # вспышка молнии
static var next_bolt := 20.0
static var pops: Array = []  # что куда легло: {p, t, r}
static var made := {}        # сколько наделано с тех пор, как вор вышел из логова
static var weather := [0, 0.0]


static func U():
	return load("res://burrow.gd")


static func key(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


static func cell(k: String) -> Vector2i:
	return Vector2i(int(k.get_slice(",", 0)), int(k.get_slice(",", 1)))


static func id_at(c: Vector2i) -> String:
	var b: Array = U().lot["blocks"].get(key(c), ["", 0])
	return b[0] if LIST.has(b[0]) and int(b[1]) > 0 else ""


static func of(k: String) -> Dictionary:
	if not st.has(k):
		st[k] = {}
	return st[k]


# ---------- сохранение ----------

static func data() -> Dictionary:
	var out := {}
	for k in st:
		if not st[k].is_empty() and U().lot["blocks"].has(k):
			out[k] = st[k]
	return {"st": out, "stamp": stamp, "made": made, "grain": Chores.grain, "carts": Rails.data()}


# другу по сети: только то, что видно. Без хода времени, иначе логово летело бы ему целиком каждую секунду
static func brief() -> Dictionary:
	var out := {}
	for k in data()["st"]:
		var q: Dictionary = st[k]
		var one := {}
		for part in ["dir", "speed", "off", "busy", "tray", "take", "sides", "mode", "metal", "coal"]:
			if q.has(part) and not (part == "busy" and kind(k) in STORE + ["feeder"]):
				one[part] = q[part]
		if kind(k) == "cauldron":
			Mixer.brief(q, one)
		one["grow"] = floorf(float(q.get("grow", 0.0)))
		one["wound"] = ceilf(float(q.get("wound", 0.0)) / 60.0) * 60.0
		one["charge"] = ceilf(float(q.get("charge", 0.0)) / 150.0) * 150.0
		if q.has("water"):
			one["water"] = ceilf(float(q["water"]) / 60.0) * 60.0 if kind(k) == "engine" else ceilf(float(q["water"]) / 10.0) * 10.0
		one["fire"] = 1.0 if float(q.get("fire", 0.0)) > 0.0 else 0.0
		out[k] = one
	return {"st": out, "live": true}      # вагонетки едут своим письмом (net_yard.gd)


static func fresh() -> void:
	st = {}
	nets = []
	wires = []
	pipes = []
	where = {}
	dirty = true
	stamp = -1.0
	pops = []
	made = {}
	bolt = 0.0
	Chores.grain = 0
	Chores.ring = 0.0
	Chores.gave = {}
	Foundry.fresh()
	Rails.fresh()


static func restore(d) -> void:
	var was := [Rails.carts, Rails.rider, Rails.pal]
	fresh()
	if d is Dictionary and d.get("live", false) is bool and d.get("live", false):      # письмо хозяина: кто едет, тот и едет
		Rails.carts = was[0]
		Rails.rider = was[1]
		Rails.pal = was[2]
	else:
		Rails.restore(d.get("carts") if d is Dictionary else null)
	if not d is Dictionary:
		return
	stamp = float(d.get("stamp", -1.0))
	if d.get("grain") is float or d.get("grain") is int:
		Chores.grain = clampi(int(d["grain"]), 0, 9999)
	if d.get("st") is Dictionary:
		for k in d["st"]:
			var q = d["st"][k]
			if not q is Dictionary or id_at(cell(str(k))) == "":
				continue
			var one := {}
			for part in ["wound", "grow", "t", "charge", "fire", "water"]:
				if q.get(part) is float or q.get(part) is int:
					one[part] = clampf(float(q[part]), 0.0, 100000.0)
			for part in ["dir", "speed", "vein", "turn", "way", "mode", "metal", "half_iron", "half_copper"]:
				if q.get(part) is float or q.get(part) is int:
					one[part] = clampi(int(q[part]), 0, 9)
			for part in ["off", "busy", "shut", "coal"]:
				if q.get(part) is bool:
					one[part] = q[part]
			if q.get("tray") is Array:
				one["tray"] = q["tray"].slice(0, TRAY).filter(func(r): return str(r) in Depot.MATS)
			if q.get("hold") is Array:
				one["hold"] = q["hold"].slice(0, Foundry.HOLD).filter(func(r): return str(r) in Depot.MATS)
			if q.get("ride") is Array:
				one["ride"] = []
				for it in q["ride"].slice(0, 3):
					var p := _parcel(it)
					if not p.is_empty():
						one["ride"].append(p)
			Mixer.clean(q, one)
			if q.has("load") and not _parcel(q["load"]).is_empty():
				one["load"] = _parcel(q["load"])
			if q.get("from") is float or q.get("from") is int:
				one["from"] = clampi(int(q["from"]), -1, 3)
			if str(q.get("take", "")) in Depot.TAKE:
				one["take"] = str(q["take"])
			if q.get("sides") is Array and q["sides"].size() == 4 and q["sides"].all(func(s): return str(s) in Depot.SIDE):
				one["sides"] = q["sides"].map(func(s): return str(s))
			st[str(k)] = one
	if d.get("made") is Dictionary:
		for r in d["made"]:
			if str(r) in Depot.MATS:
				made[str(r)] = int(d["made"][r])


# узелок и сколько он проехал
static func _parcel(it) -> Array:
	if not it is Array or it.size() != 2 or not (it[1] is float or it[1] is int):
		return []
	var p := Depot.clean(it[0])
	return [] if p.is_empty() else [p, clampf(float(it[1]), 0.0, 1.0)]


# ---------- линии ----------

static func _spread(list: Array) -> Array:
	var blocks: Dictionary = U().lot["blocks"]
	var out := []
	var seen := {}
	for k in blocks:
		if seen.has(k) or not blocks[k][0] in list or int(blocks[k][1]) <= 0:
			continue
		var group := []
		var todo := [k]
		seen[k] = true
		while not todo.is_empty():
			var q: String = todo.pop_back()
			group.append(q)
			for d: Vector2i in DIRS:
				var n := key(cell(q) + d)
				if not seen.has(n) and blocks.has(n) and blocks[n][0] in list and int(blocks[n][1]) > 0:
					seen[n] = true
					todo.append(n)
		out.append(group)
	return out


static func rebuild() -> void:
	dirty = false
	nets = []
	wires = []
	pipes = []
	where = {}
	Rails.rebuild()
	for cells in _spread(POWER + LOAD.keys()):
		for k in cells:
			where[k] = nets.size()
		nets.append({"cells": cells, "power": 0.0, "load": 0.0, "speed": 1, "run": false})
	for cells in _spread(VOLTS):
		wires.append({"cells": cells, "make": 0.0, "need": 0.0, "on": false, "charge": 0.0, "room": 0.0})
	for cells in _spread(["boiler", "pipe"]):
		pipes.append({"cells": cells, "on": false})
	for k in st.keys():
		if not U().lot["blocks"].has(k):
			st.erase(k)


static func kind(k: String) -> String:
	return U().lot["blocks"].get(k, [""])[0]


# ветер на крыше: в бурю и дождь крутит вовсю, в тихий день еле-еле
static func wind(g) -> float:
	var clock: float = g.clock
	var phase := fposmod(clock, 150.0)
	var what: int = [0, 1, 0, 3, 0, 2, 1, 2][(int(clock / 150.0) + int(g.day_n) * 3 + 5) % 8]
	var k := smoothstep(15, 35, phase) * (1.0 - smoothstep(104, 136, phase))
	if g.air.forced >= 0:
		what = g.air.forced
		k = 1.0
	weather = [what, k if what > 0 else 0.0]
	return 7.0 + 2.0 * sin(clock * 0.021) + float(weather[1]) * [0.0, 5.0, -5.0, 9.0, 0.0][what]


static func net_of(k: String) -> Dictionary:
	return nets[where[k]] if where.has(k) and where[k] < nets.size() else {}


static func runs(k: String) -> bool:
	var n := net_of(k)
	return not n.is_empty() and n["run"]


static func _measure(g, dt: float) -> void:
	var blow := wind(g)
	for n in nets:
		n["power"] = 0.0
		n["load"] = 0.0
		n["speed"] = 1
		for k in n["cells"]:
			if kind(k) == "gearbox":
				n["speed"] = maxi(n["speed"], int(of(k).get("speed", 1)))
		for k in n["cells"]:
			var id := kind(k)
			if id == "crank":
				var q := of(k)
				q["wound"] = maxf(0.0, float(q.get("wound", 0.0)) - dt)
				n["power"] += GIVES[id] if q["wound"] > 0.0 else 0.0
			elif id == "windshaft":
				n["power"] += maxf(0.0, blow)
			elif id == "engine":
				n["power"] += Foundry.push(of(k))
			else:
				n["power"] += GIVES.get(id, 0.0)
			if LOAD.has(id) and not of(k).get("off", false):
				n["load"] += LOAD[id] * n["speed"]
		n["run"] = n["power"] > 0.0 and n["power"] >= n["load"]


# ---------- ход ----------

# game — прошло секунд игры. В логове идёт кадр за кадром, из города досчитывает крупными шагами
static func tick(g, dt: float) -> void:
	bolt = maxf(0.0, bolt - dt)
	Chores.ring = maxf(0.0, Chores.ring - dt)
	for p in pops:
		p["t"] -= dt
	pops = pops.filter(func(p): return p["t"] > 0.0)
	if g.foreign:
		if dirty:
			rebuild()
		_measure(g, 0.0)
		for p in pipes:
			p["on"] = p["cells"].any(func(k): return kind(k) == "boiler" and of(k).get("busy", false))
		for w in wires:
			_current(w, 0.0)
		Foundry.ghost(dt)
		Rails.ghost(dt)
		return
	var now: float = g.day_n * g.CYCLE + g.clock
	if stamp < 0.0 or now < stamp:
		stamp = now
	var gone := now - stamp
	if gone <= 0.0:
		return
	stamp = now
	if dirty:
		rebuild()
	if nets.is_empty() and wires.is_empty() and Rails.carts.is_empty() and not U().lot["blocks"].values().any(func(b): return b[0] == "poplar"):
		return
	gone = minf(gone, 2.0 * g.CYCLE)
	while gone > 0.0:
		var s := minf(gone, 0.1 if gone < 0.5 else 1.0)
		_step(g, s, gone > 5.0)
		gone -= s
	if g.mode == "lair" and out:
		out = false
		var news := home(g)
		if news != "":
			g._lair_say(news)


# в городе: раз в две секунды
static func away(g) -> void:
	if g.mode == "lair" or g.foreign:
		return
	out = true
	if Rails.rider != null:
		Rails.off(g)
	if g.day_n * g.CYCLE + g.clock > stamp + (0.0 if Rails.guest_home(g) else 2.0) or stamp < 0.0:      # друг дома: ему видно каждый кадр
		tick(g, 0.0)


static func _step(g, dt: float, rough := false) -> void:
	_measure(g, dt)
	var blocks: Dictionary = U().lot["blocks"]
	for k in blocks:
		if blocks[k][0] == "poplar":
			var q := of(k)
			if float(q.get("grow", 0.0)) < 3.0:
				q["grow"] = minf(3.0, float(q.get("grow", 0.0)) + dt / GROW)
	for p in pipes:
		p["on"] = false
	Foundry.blow()
	Rails.step(g, dt)
	for n in nets:
		for k in n["cells"]:
			match kind(k):
				"furnace":
					Foundry.furnace(g, k, dt)
				"engine":
					Foundry.engine(g, k, dt)
				"mixer":
					Mixer.stir(g, k, dt, n)
				"saw", "drill", "press":
					if n["run"]:
						_work(g, k, kind(k), dt * n["speed"])
				"belt":
					if n["run"]:
						_ride(g, k, dt * n["speed"], rough)
				"loader":
					if n["run"]:
						Depot.load_up(g, k, dt * n["speed"])
				"sorter":
					if n["run"]:
						Depot.sort(g, k, dt * n["speed"])
				"unloader":
					if n["run"]:
						Depot.unload(g, k, dt * n["speed"])
				"pump", "grindstone", "mill", "feeder", "lift":
					if n["run"]:
						Chores.step(g, k, kind(k), dt * n["speed"])
				"boiler":
					_burn(g, k, dt, n["run"])
	for w in wires:
		_current(w, dt)
	_storm(g, dt)


static func stuck(q: Dictionary) -> bool:
	return q.get("tray", []).size() >= TRAY


static func trees(k: String) -> Array:
	return DIRS.map(func(d): return key(cell(k) + d)).filter(func(n): return kind(n) == "poplar")


# бур грызёт землю: сосед, который ещё не вырыт
static func face(k: String) -> Vector2i:
	for d: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN]:
		if not U().open(cell(k) + d):
			return d
	return Vector2i.ZERO


static func _work(g, k: String, id: String, dt: float) -> void:
	var q := of(k)
	_empty(g, k, q)
	if stuck(q):
		q["busy"] = false
		return
	if id == "press":
		Foundry.press(g, k, q, dt)
		return
	var ready := true
	match id:
		"saw": ready = trees(k).any(func(n): return float(of(n).get("grow", 0.0)) >= 3.0)
		"drill": ready = face(k) != Vector2i.ZERO
	q["busy"] = ready
	if not ready:
		q["t"] = 0.0
		return
	q["t"] = float(q.get("t", 0.0)) + dt
	if q["t"] < EVERY[id]:
		return
	q["t"] = 0.0
	match id:
		"saw":
			for n in trees(k):
				if float(of(n).get("grow", 0.0)) >= 3.0:
					of(n)["grow"] = 0.0
					for i in 3:
						_out(g, k, q, "wood")
					break
		"drill":
			q["vein"] = (int(q.get("vein", 0)) + 1) % VEIN.size()
			_out(g, k, q, VEIN[q["vein"]])


static func _out(g, k: String, q: Dictionary, r: String) -> void:
	if not q.has("tray"):
		q["tray"] = []
	q["tray"].append(r)
	_empty(g, k, q)


# из механизма: сперва в ларь рядом, потом на ленту
static func _empty(g, k: String, q: Dictionary) -> void:
	var tray: Array = q.get("tray", [])
	if tray.is_empty():
		return
	for d: Vector2i in DIRS:
		if kind(key(cell(k) + d)) == "bunker":
			for r in tray:
				store(g, key(cell(k) + d), r)
			tray.clear()
			return
	for d: Vector2i in DIRS:
		var n := key(cell(k) + d)
		if (kind(n) in STORE and kind(n) != "loader" or kind(n) in EATS or kind(n) == "stop") and Depot.accept(g, n, Depot.raw(tray[0]), d):
			tray.pop_front()
			return


static func way(k: String) -> Vector2i:
	return DIRS[int(of(k).get("dir", 0)) % 4]


static func _free(q: Dictionary) -> bool:
	var ride: Array = q.get("ride", [])
	return ride.is_empty() or ride.size() < 3 and float(ride[-1][1]) >= 0.34


static func _board(k: String, p: Dictionary) -> bool:
	var q := of(k)
	if not _free(q):
		return false
	if not q.has("ride"):
		q["ride"] = []
	q["ride"].append([p, 0.0])
	return true


static func _ride(g, k: String, dt: float, rough: bool) -> void:
	var q := of(k)
	var ride: Array = q.get("ride", [])
	if ride.is_empty():
		return
	var top := 1.0
	for it in ride:
		it[1] = minf(top, float(it[1]) + dt / RIDE)
		top = maxf(0.0, float(it[1]) - 0.33)
	if Foundry.air(g, k, ride, dt) or ride.is_empty():
		if not ride.is_empty():
			ride[0][1] = minf(float(ride[0][1]), 0.55)      # струя ещё работает
		return
	if ride[0][1] < 1.0:
		return
	var n := key(cell(k) + way(k))
	if (kind(n) in STORE or kind(n) in EATS or kind(n) == "stop") and Depot.accept(g, n, ride[0][0], way(k)):
		ride.pop_front()


static func store(g, k: String, r: String) -> void:
	if r == "iron":
		g.smithy.iron += 1
	else:
		g.Yard.res[r] = int(g.Yard.res.get(r, 0)) + 1
	if g.mode != "lair" or out:
		made[r] = int(made.get(r, 0)) + 1
	if g.mode == "lair" and not out and pops.size() < 8:
		pops.append({"k": k, "t": 1.0, "r": r})
		g._sfx("stick", null, -16.0)


# узелок доехал до приёмного ларя. false — сундучок полон, лента подождёт
static func store_load(g, k: String, p: Dictionary) -> bool:
	var n: int = p["list"].size()
	if not Depot.stash(g, p):
		return false
	count_load(g, p, n)
	if g.mode == "lair" and not out and pops.size() < 8:
		pops.append({"k": k, "t": 1.0, "p": p.merged({"list": [{}]}, true)})
		g._sfx("stick", null, -16.0)
	return true


# добытое механизмами: пока вора нет, считаем, чтобы рассказать
static func count_load(g, p: Dictionary, n: int) -> void:
	if p.get("fresh", false) and (g.mode != "lair" or out):
		var r := String(p["id"]).substr(4)
		made[r] = int(made.get(r, 0)) + n


# деталь убирают: всё, что в ней лежало, возвращается домой
static func empty(g, k: String) -> void:
	Chores.gone(g, kind(k))
	if not st.has(k):
		return
	var q: Dictionary = st[k]
	for r in q.get("tray", []) + q.get("hold", []):
		Depot.home(g, Depot.raw(r))
	for p in Depot.loads(q):
		Depot.home(g, p)
	Mixer.empty(g, q)
	st.erase(k)


static func _burn(g, k: String, dt: float, blown: bool) -> void:
	var q := of(k)
	var on: bool = blown and not q.get("off", false)
	if on and float(q.get("fire", 0.0)) <= 0.0:
		if g.Yard.have(g, "wood") > 0:
			g.Yard.spend(g, {"wood": 1})
			q["fire"] = LOG
		else:
			on = false
	if on:
		q["fire"] = float(q["fire"]) - dt
		for p in pipes:
			if k in p["cells"]:
				p["on"] = true
	q["busy"] = on


# ---------- ток ----------

static func _current(w: Dictionary, dt: float) -> void:
	w["make"] = 0.0
	w["need"] = 0.0
	w["charge"] = 0.0
	w["room"] = 0.0
	for k in w["cells"]:
		match kind(k):
			"dynamo":
				if runs(k):
					w["make"] += FLOW * net_of(k)["speed"]
			"bulb", "heater", "siren":
				if not of(k).get("off", false):
					w["need"] += DRAW[kind(k)]
			"jar":
				w["charge"] += float(of(k).get("charge", 0.0))
				w["room"] += JAR
	var left: float = w["make"] - w["need"]
	if left >= 0.0:
		w["on"] = w["make"] > 0.0
		pour(w, left * dt)
	elif w["charge"] > -left * dt:
		w["on"] = true
		pour(w, left * dt)
	else:
		w["on"] = false
		pour(w, w["make"] * dt)      # на всё не хватает: ток копится, пока не хватит


static func pour(w: Dictionary, n: float) -> void:
	for k in w["cells"]:
		if kind(k) != "jar" or n == 0.0:
			continue
		var q := of(k)
		var was := float(q.get("charge", 0.0))
		q["charge"] = clampf(was + n, 0.0, JAR)
		n -= q["charge"] - was
	w["charge"] = 0.0
	for k in w["cells"]:
		if kind(k) == "jar":
			w["charge"] += float(of(k).get("charge", 0.0))


static func wire_of(k: String) -> Dictionary:
	for w in wires:
		if k in w["cells"]:
			return w
	return {}


static func lit(k: String) -> bool:
	var w := wire_of(k)
	return not w.is_empty() and w["on"] and not of(k).get("off", false)


# гроза: шпиль ловит молнию, и все кувшины на его проводе полны разом
static func _storm(g, dt: float) -> void:
	if int(weather[0]) != 1 or float(weather[1]) < 0.5 or g.season() == 3:
		return
	next_bolt -= dt
	if next_bolt > 0.0:
		return
	next_bolt = randf_range(18.0, 34.0)
	strike(g)


static func strike(g) -> void:
	var hit := false
	for w in wires:
		if w["cells"].any(func(k): return kind(k) == "spire"):
			hit = true
			pour(w, w["room"])
	if not hit:
		return
	bolt = 0.9
	if g.mode == "lair":
		g._sfx("crash", null, 0.0)
		g._lair_say("Молния ударила в шпиль: кувшины полны!")


# ---------- тепло ----------

# лампы на токе светят (den.gd)
static func lamps() -> Array:
	var out_ := []
	for w in wires:
		if w["on"]:
			for k in w["cells"]:
				if kind(k) == "bulb" and not of(k).get("off", false):
					var p: Vector2 = U().foot(cell(k))
					out_.append(Vector4(p.x, p.y - 58.0, 420.0, 1.1))
	return out_ + Foundry.lamps() + Mixer.lamps()


# сколько тепла механизмы дают комнате (frost.gd)
static func heat(r: Rect2i) -> float:
	var out := 0.0
	var piped := false
	for p in pipes:
		if not p["on"]:
			continue
		for k in p["cells"]:
			if r.has_point(cell(k)):
				if kind(k) == "boiler":
					out += 40.0
				else:
					piped = true
	var stoves := 0
	for w in wires:
		if w["on"]:
			for k in w["cells"]:
				if kind(k) == "heater" and r.has_point(cell(k)) and not of(k).get("off", false):
					stoves += 1
	return out + Foundry.heat(r) + (35.0 if piped else 0.0) + 32.0 * mini(stoves, 2)


# ---------- под рукой ----------

static func counts(list: Array) -> String:
	var n := {}
	for r in list:
		n[r] = int(n.get(r, 0)) + 1
	return ", ".join(n.keys().map(func(r): return "%s %d" % [load("res://blocks.gd").RES[r], n[r]]))


# почему стоит или как идёт
static func state(g, k: String) -> String:
	var n := net_of(k)
	if n.is_empty():
		return ""
	if n["power"] <= 0.0:
		return "стоит: нечем крутить, веди вал от колеса или ветряка"
	if not n["run"]:
		return "стоит: силы %d, а надо %d" % [int(n["power"]), int(ceil(n["load"]))]
	return "крутится: занято %d из %d" % [int(ceil(n["load"])), int(n["power"])]


static func object(g, k: String, id: String, at: Vector2) -> Dictionary:
	var q := of(k)
	var o := {"kind": "gear", "id": id, "cell": k, "pos": at, "r": 72.0, "keep": true, "fail": "", "verb": String(LIST[id]["name"]).get_slice(":", 0).to_lower(), "info": state(g, k), "act": func(): return true}
	var tray: Array = q.get("tray", [])
	match id:
		"shaft", "wire", "pipe":
			o["r"] = 26.0
			if id == "wire":
				var w := wire_of(k)
				o["info"] = _flow(w)
			elif id == "pipe":
				o["info"] = "тёплая" if pipes.any(func(p): return p["on"] and k in p["cells"]) else "холодная: подведи к котлу"
		"crank":
			o["verb"] = "крутить рукоятку"
			o["info"] = "завод ещё %d с · " % int(q.get("wound", 0.0)) + state(g, k)
			o["act"] = func():
				q["wound"] = minf(WIND, float(q.get("wound", 0.0)) + TURN)
				g._sfx("gear", null, -6.0)
				return true
		"gearbox":
			o["verb"] = "скорость %d, переключить" % int(q.get("speed", 1))
			o["act"] = func():
				q["speed"] = int(q.get("speed", 1)) % 3 + 1
				g._sfx("gear", null, -4.0)
				g._save()
				return true
		"belt":
			o["r"] = 30.0
			o["verb"] = "повернуть ленту"
			o["act"] = func():
				q["dir"] = (int(q.get("dir", 0)) + 1) % 4
				g._sfx("stick", null, -6.0)
				g._save()
				return true
		"saw", "drill", "press":
			if runs(k):
				if stuck(q):
					o["info"] = "полон: забери или поставь рядом ленту и ларь"
				elif not q.get("busy", false):
					o["info"] = {"saw": "ждёт: поставь рядом тополь в кадке" if trees(k).is_empty() else "ждёт, пока тополь вырастет", "drill": "бурить нечего: ставь вплотную к земле", "press": "нет железной и медной руды" if int(q.get("mode", 0)) == 1 else "нет глины на складе"}[id]
			if id == "press":
				o["verb"] = "пресс: дробит руду" if int(q.get("mode", 0)) == 1 else "пресс: лепит кирпич"
				o["alt"] = "лепить кирпич" if int(q.get("mode", 0)) == 1 else "дробить руду"
				if q.has("no"):
					o["info"] = "не берёт: %s. Поставь на ленте сортировщик" % q["no"]
				o["alt_act"] = func():
					q["mode"] = 1 - int(q.get("mode", 0))
					q["t"] = 0.0
					q.erase("no")
					for r in q.get("hold", []):
						Depot.home(g, Depot.raw(r))
					q.erase("hold")
					g._sfx("gear", null, -6.0)
					g._save()
					return true
			if not tray.is_empty():
				o["verb"] = "забрать: " + counts(tray)
				o["act"] = func(): return grab(g, k, at)
		"fan", "vat", "furnace", "engine":
			Foundry.object(g, k, id, at, o)
		"rail", "stop", "winch":
			Rails.object(g, k, id, o)
		"cauldron", "mixer":
			Mixer.object(g, k, id, at, o)
		"poplar":
			var n := float(q.get("grow", 0.0))
			o["verb"] = "тополь"
			o["info"] = "вырос, зовёт пилу" if n >= 3.0 else "растёт: %d из 3" % int(n)
		"pump", "grindstone", "mill", "feeder", "lift", "siren":
			Chores.object(g, k, id, o)
		"loader", "sorter", "unloader":
			Depot.object(g, k, id, o)
		"bunker":
			o["info"] = "материал кладёт на склад, остальное в сундучок у входа"
		"boiler", "bulb", "heater":
			var off: bool = q.get("off", false)
			o["verb"] = ("включить " if off else "выключить ") + {"boiler": "котёл", "bulb": "лампу", "heater": "печь"}[id]
			if id == "boiler":
				o["info"] = "погашен" if off else ("горит, дров на складе %d" % g.Yard.have(g, "wood") if q.get("busy", false) else ("нет дров" if runs(k) else state(g, k)))
			else:
				o["info"] = _flow(wire_of(k))
			o["act"] = func():
				q["off"] = not off
				g._sfx("ui_move", null, -6.0)
				g._save()
				return true
		"jar":
			o["info"] = "заряд %d%%" % int(100.0 * float(q.get("charge", 0.0)) / JAR)
		"dynamo":
			o["info"] = state(g, k) + ((" · " + _flow(wire_of(k))) if runs(k) else "")
		"spire":
			o["info"] = "ждёт грозу: весной, летом и осенью, когда льёт"
		"windshaft":
			o["info"] = "ветер даёт %d · " % int(wind(g)) + state(g, k)
		"waterwheel":
			o["info"] = "ручей даёт %d · " % int(GIVES[id]) + state(g, k)
	return o


static func grab(g, k: String, at: Vector2) -> bool:
	var tray: Array = of(k).get("tray", [])
	for r in tray:
		store(g, k, r)
	g.den.pop("+ " + counts(tray), at + Vector2(0, -80))
	tray.clear()
	g._save()
	return true


static func _flow(w: Dictionary) -> String:
	if w.is_empty():
		return "не подключено"
	var s := "ток %d, нужно %d" % [int(w["make"]), int(w["need"])]
	if w["room"] > 0.0:
		s += ", в кувшинах %d%%" % int(100.0 * w["charge"] / w["room"])
	return s if w["on"] or w["need"] <= 0.0 else s + ": не хватает"


# вернулся домой: что наделали без него
static func home(g) -> String:
	var more := Chores.news()
	if made.is_empty() and more == "":
		return ""
	var s := "Механизмы наработали: " + ", ".join(made.keys().map(func(r): return "%s %d" % [load("res://blocks.gd").RES[r], made[r]]) + ([more] if more != "" else [])) + "."
	made = {}
	return s
