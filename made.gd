extends RefCounted
# Качество ковки (31.12): чем точнее вор попадал в такт, тем выше шанс, что вещь выйдет лучше обычной.
# Три броска, каждый с шансом от 5% (мимо такта) до 75% (все удары точно): сколько удалось, такая и работа, 0..3.
# Ступень работы: удар +4%, прочность +10%, у брони она ещё и чаще держит удар. Дорогой материал дешёвому не догнать.
# Своё оружие и броню помнит эта страница, вещь из сумки носит ступень на себе: src = "craft:2".
# Отошёл посреди ковки — заготовка помнит уже сделанные удары: перековкой с начала точность не поднять.
# Проверка: tools/made_test.gd
const NAMES := ["Обычная работа", "Добротная работа", "Отличная работа", "Мастерская работа"]
const TOP := 3
const LOW := 0.05
const HIGH := 0.75
const ATK := 0.04
const LIFE := 0.10
const PLATE := 0.05                              # на столько чаще броня держит удар
const BARE := [0.0, 70.0, 60.0, 50.0]            # броня без пластин: раз во сколько секунд держит удар
const ORDER := ["wood", "stone", "copper", ""]   # от слабого к сильному, "" — железо

static var arms := {}        # своё оружие -> ступень работы
static var suits := {}       # броня -> ступень работы
static var looks := {}       # вид оружия -> какую сборку выбирал в прошлый раз (svoe_page.gd)
static var last := {}        # вид оружия -> последняя карточка: рисунок и имя (svoe_card.gd)
static var marks := {}       # начатая заготовка -> [сумма точности, ударов]


static func data() -> Dictionary:
	return {"arms": arms, "suits": suits, "marks": marks, "looks": looks, "last": last, "cards": load("res://svoe_card.gd").book}


static func restore(d, g, all := {}) -> void:
	arms = {}
	suits = {}
	marks = {}
	looks = {}
	last = {}
	if not d is Dictionary:
		return
	g.Svoe.Card.restore(d.get("cards"), all)
	if d.get("last") is Dictionary:
		for id in d["last"]:
			if g.Svoe.BLADES.has(str(id)) and g.Svoe.Card.book.has(str(d["last"][id])):
				last[str(id)] = str(d["last"][id])
	for q in [["arms", arms, g.WEAPONS], ["suits", suits, g.CLOTHES]]:
		if d.get(q[0]) is Dictionary:
			for id in d[q[0]]:
				if q[2].has(str(id)) and (d[q[0]][id] is float or d[q[0]][id] is int):
					q[1][str(id)] = clampi(int(d[q[0]][id]), 1, TOP)
	if d.get("looks") is Dictionary:
		for id in d["looks"]:
			if g.Svoe.BLADES.has(str(id)) and g.Svoe.clean(str(d["looks"][id])) != "":
				looks[str(id)] = g.Svoe.clean(str(d["looks"][id]))
	if d.get("marks") is Dictionary:
		for id in d["marks"]:
			var m = d["marks"][id]
			if m is Array and m.size() == 2 and float(m[1]) >= 1.0:
				marks[str(id)] = [clampf(float(m[0]), 0.0, float(m[1])), int(m[1])]


# ---------- точность ----------

# off — насколько мимо, sure — до скольких это ещё «в самый раз», far — дальше уже промах
static func exact(off: float, sure: float, far: float) -> float:
	return clampf(1.0 - (off - sure) / maxf(0.001, far - sure), 0.0, 1.0)


static func strike(id: String, k: float) -> void:
	var m: Array = marks.get(id, [0.0, 0])
	marks[id] = [m[0] + k, m[1] + 1]


static func share(id: String) -> float:
	var m: Array = marks.get(id, [0.0, 0])
	return m[0] / m[1] if m[1] > 0 else 0.0


# вещь готова: какая вышла. Инструментам и отмычкам работа не считается
static func roll(id: String) -> int:
	var p := lerpf(LOW, HIGH, share(id))
	marks.erase(id)
	var n := 0
	for k in TOP:
		n += int(randf() < p)
	return n


# ---------- прибавки ----------

static func of(it) -> int:
	var src := String(it.get("src", "")) if it is Dictionary else ""
	return clampi(int(src.substr(6, 1)), 0, TOP) if src.begins_with("craft:") else 0


# тот же вид из следующего материала: дальше него прибавка не идёт
static func _next(g, w: String) -> String:
	var m: String = g.Tiers.mat(w)
	if m == "":
		return ""
	for k in range(ORDER.find(m) + 1, ORDER.size()):
		var id: String = (ORDER[k] + "_" if ORDER[k] != "" else "") + g.Tiers.base(w)
		if g.WEAPONS.has(id):
			return id
	return ""


# code — вид своей сборки (svoe.gd): её части тоже меняют удар
static func atk(g, w: String, n: int, code := "") -> int:
	if n <= 0 and code == "":
		return 0
	var plain := int(g.Mettle.ATK.get(w, 10))
	var own: int = g.Svoe.atk(g, w, code) if code != "" else 0
	var add := ceili(plain * ATK * n) + own
	var up := _next(g, w)
	return add if up == "" else mini(add, maxi(int(own > 0), int(g.Mettle.ATK[up]) - plain))


# прочность вещи из сумки: ломается насовсем
static func tough(g, w: String, n: int) -> int:
	var plain: int = g.FoeArms.dur(g, w)
	var add := ceili(plain * LIFE * n)
	var up := _next(g, w)
	return plain + (add if up == "" or int(g.WEAPONS[up]["max"]) < 0 else clampi(add, 0, maxi(0, g.FoeArms.dur(g, up) - plain)))


static func more(plain: int, n: int) -> int:
	return plain + ceili(plain * LIFE * n)


# в руке прямо сейчас: своё помнит страница, чужое носит ступень на себе
static func held(g, w: String) -> int:
	var it = g.hero.weapon if g._stolen_active() else null
	return maxi(int(arms.get(w, 0)), of(it)) if g.Mettle.own(g) else of(it)


# закалил вещь из сумки, она стала своей: ступень переходит вместе с ней
static func adopt(g, w: String) -> void:
	for it in g.hero.inv + [g.hero.weapon]:
		if it is Dictionary and it.get("id", "") == w and of(it) > int(arms.get(w, 0)):
			arms[w] = of(it)


static func plate(id: String, every: float) -> float:
	var n := int(suits.get(id, 0))
	if n == 0:
		return every
	return every * (1.0 - PLATE * n) if every > 0.0 else BARE[n]


# ---------- слова ----------

static func words(g, id: String, n: int, suit: bool, code := "") -> String:
	if n <= 0:
		return NAMES[0]
	if suit:
		var every: float = g.Suits.KINDS[id].get("plate", 0.0)
		return "%s: прочность +%d, %s" % [NAMES[n], more(g.Suits.LIFE[id], n) - g.Suits.LIFE[id], "держит удар на %d%% чаще" % roundi((1.0 / (1.0 - PLATE * n) - 1.0) * 100.0) if every > 0.0 else "раз в %d с держит удар" % int(BARE[n])]
	var kit: bool = g.KITS.has(id)
	var w: String = g.KITS[id]["wid"] if kit else id
	var add := atk(g, w, n, code) - atk(g, w, 0, code)
	var life: int = more(g.Mettle.plain(w), n) - g.Mettle.plain(w) if kit else tough(g, w, n) - g.FoeArms.dur(g, w)
	return "%s: %sпрочность +%d" % [NAMES[n], "удар +%d, " % add if add > 0 else "", life] if add > 0 or life > 0 else NAMES[n]
