extends RefCounted
# Новые места Самарканда. Карта каждого 64×44 плитки, как у старых районов (level.gd), координаты свои.
# В городе (town.gd) они стоят рядом и соединены улицами: links — проходы от места к улицам вокруг.
# Здесь же вещи и люди каждого места: fill(g, имя).

const NONE := Vector2i(-9, -9)
const MAPS := {
	"home": {
		"look": "mahalla",
		"rooms": [[12, 14, 40, 13, 8, "hm_square"], [14, 4, 14, 6, 7, "hm_shop"], [6, 31, 18, 9, 0, "hm_garden"], [30, 31, 28, 9, 7, "hm_yard"]],
		"halls": [[19, 10, 3, 4], [15, 27, 3, 4], [42, 27, 3, 4]],
		"links": [[31, -2, 3, 16], [18, 40, 3, 6], [44, 40, 3, 6], [-1, 19, 13, 3], [52, 19, 13, 3]],
		"carpets": [], "gate": NONE, "start": Vector2(40.0, 16.4), "bell": Vector2(16.0, 24.0),
		"brick": [], "grass": ["hm_garden"], "pish": [], "closed": ["hm_shop"],
	},
	"koksaray": {
		"look": "registan",
		"rooms": [[22, 28, 20, 12, 6, "ks_court"], [22, 17, 20, 7, 6, "ks_guard"], [22, 4, 20, 9, 9, "ks_hall"], [4, 6, 12, 14, 7, "ks_treasury"],
			[48, 6, 12, 18, 0, "ks_prison"], [4, 26, 12, 13, 6, "ks_barracks"], [48, 28, 12, 11, 6, "ks_stores"]],
		"halls": [[31, 24, 3, 4], [31, 13, 3, 4], [16, 8, 6, 3], [42, 19, 6, 3], [16, 32, 6, 3], [42, 32, 6, 3]],
		"links": [[31, 40, 3, 6], [60, 33, 5, 2]],
		"carpets": [[27, 6, 10, 6, 3], [6, 8, 8, 5, 5]], "gate": NONE, "start": Vector2(32.5, 38.4), "bell": Vector2(36.0, 30.0),
		"brick": ["ks_prison", "ks_court"], "pish": [[512, 2, 80, "tiger"]],
		"closed": ["ks_court", "ks_guard", "ks_hall", "ks_treasury", "ks_prison", "ks_barracks", "ks_stores"],
	},
	"gur": {
		"look": "registan",
		"rooms": [[20, 24, 24, 13, 6, "gr_court"], [25, 7, 14, 11, 9, "gr_tomb"], [6, 8, 12, 11, 6, "gr_medrese"], [46, 8, 12, 11, 6, "gr_khanaka"], [4, 28, 8, 10, 0, "gr_crypt"]],
		"halls": [[31, 18, 2, 6], [14, 19, 3, 6], [14, 25, 6, 3], [47, 19, 3, 6], [44, 25, 6, 3]],
		"links": [[30, 37, 4, 9], [-1, 12, 7, 3], [58, 12, 7, 3]],
		"carpets": [[8, 11, 8, 4, 4]], "gate": NONE, "start": Vector2(32.0, 35.4), "bell": Vector2(40.0, 30.0),
		"brick": ["gr_court", "gr_crypt"], "pish": [[512, 5, 80, "gold"], [192, 6, 64, "stars"], [832, 6, 64, "stars"]],
		"traps": [[31, 16], [6, 33], [9, 31], [32, 14]], "closed": ["gr_tomb", "gr_crypt"],
	},
	"bibi": {
		"look": "registan",
		"rooms": [[16, 14, 32, 20, 7, "bb_court"], [22, 4, 20, 6, 8, "bb_main"], [4, 18, 7, 14, 6, "bb_west"], [53, 18, 7, 14, 6, "bb_east"], [4, 4, 14, 4, 0, "bb_top"], [46, 4, 14, 4, 0, "bb_top"]],
		"halls": [[31, 10, 3, 4], [11, 28, 5, 2], [48, 28, 5, 2]],
		"links": [[29, 34, 6, 12], [-1, 36, 30, 3], [35, 36, 30, 3]],
		"carpets": [], "gate": NONE, "start": Vector2(32.0, 32.6), "bell": Vector2(32.0, 24.0),
		"brick": ["bb_court"], "planks": ["bb_top"], "pish": [[512, 2, 80, "gold"]], "closed": ["bb_west", "bb_east", "bb_top"],
	},
	"observatory": {
		"look": "observatory",
		"rooms": [[18, 20, 28, 17, 6, "ob_yard"], [22, 4, 20, 11, 9, "ob_hall"], [4, 8, 13, 12, 6, "ob_books"], [47, 8, 13, 12, 6, "ob_tools"], [50, 26, 10, 10, 6, "ob_vault"]],
		"halls": [[31, 15, 3, 5], [17, 11, 5, 3], [42, 11, 5, 3], [46, 29, 4, 2]],
		"links": [[30, 37, 4, 9], [-1, 12, 5, 3], [60, 12, 5, 3]],
		"carpets": [[6, 11, 9, 5, 4]], "gate": NONE, "start": Vector2(32.0, 35.4), "bell": Vector2(40.0, 33.0),
		"brick": [], "pish": [[512, 2, 80, "stars"]], "closed": ["ob_hall", "ob_books", "ob_tools", "ob_vault"],
	},
	"craft": {
		"look": "bazaar",
		"rooms": [[4, 20, 56, 7, 8, "cr_street"], [4, 5, 14, 11, 7, "cr_forge"], [23, 5, 14, 11, 7, "cr_kilns"], [42, 5, 18, 11, 7, "cr_weavers"], [4, 31, 56, 11, 0, "cr_bank"]],
		"halls": [[10, 16, 3, 4], [29, 16, 3, 4], [50, 16, 3, 4], [14, 27, 3, 4], [46, 27, 3, 4]],
		"links": [[-1, 22, 5, 3], [60, 22, 5, 3], [30, 42, 4, 4], [19, -2, 3, 22]],
		"carpets": [], "gate": NONE, "start": Vector2(32.0, 25.4), "bell": Vector2(20.0, 23.0),
		"brick": [], "grass": ["cr_bank"], "pish": [], "ariks": [[4, 35, 56, 3]], "bridges": [[14, 35, 3, 3], [30, 35, 4, 3], [46, 35, 3, 3]],
	},
	"caravan": {
		"look": "caravan",
		"rooms": [[18, 14, 28, 22, 7, "cv_court"], [18, 4, 8, 6, 6, "cv_cell1"], [28, 4, 8, 6, 6, "cv_cell2"], [38, 4, 8, 6, 6, "cv_cell3"],
			[4, 14, 9, 22, 0, "cv_stable"], [51, 14, 9, 9, 6, "cv_store"], [51, 28, 9, 9, 6, "cv_owner"]],
		"halls": [[21, 10, 2, 4], [31, 10, 2, 4], [41, 10, 2, 4], [13, 22, 5, 4], [46, 18, 5, 2], [46, 32, 5, 2]],
		"links": [[29, 36, 6, 10], [-1, 30, 5, 2]],
		"carpets": [[53, 31, 5, 4, 3]], "gate": NONE, "start": Vector2(32.0, 34.4), "bell": Vector2(24.0, 30.0),
		"brick": [], "pish": [], "closed": ["cv_cell1", "cv_cell2", "cv_cell3", "cv_store", "cv_owner"],
	},
	"rich": {
		"look": "bazaar",
		"rooms": [[4, 20, 56, 6, 8, "rc_street"], [4, 5, 16, 11, 8, "rc_yard1"], [24, 5, 16, 11, 8, "rc_yard2"], [44, 5, 16, 11, 8, "rc_yard3"], [4, 30, 25, 11, 0, "rc_garden"], [35, 30, 25, 11, 7, "rc_house"]],
		"halls": [[11, 16, 2, 4], [31, 16, 2, 4], [51, 16, 2, 4], [15, 26, 3, 4], [46, 26, 3, 4], [29, 34, 6, 3]],
		"links": [[-1, 21, 5, 4], [60, 21, 5, 4], [16, 41, 3, 5], [21, -2, 2, 22]],
		"carpets": [[38, 32, 9, 5, 5], [50, 33, 7, 5, 3]], "gate": NONE, "start": Vector2(17.0, 23.6), "bell": Vector2(32.0, 23.0),
		"brick": ["rc_yard1", "rc_yard3"], "grass": ["rc_garden"], "pish": [], "closed": ["rc_yard1", "rc_yard2", "rc_yard3", "rc_garden", "rc_house"],
	},
	"slums": {
		"look": "mahalla",
		"rooms": [[4, 4, 11, 7, 0, "sl_den"], [20, 6, 9, 7, 0, "sl_yard1"], [34, 4, 10, 8, 0, "sl_yard2"], [49, 5, 11, 8, 6, "sl_buyer"], [4, 17, 18, 6, 0, "sl_lane"], [27, 18, 12, 8, 7, "sl_well"],
			[44, 18, 16, 6, 0, "sl_lane"], [4, 29, 12, 11, 0, "sl_yard3"], [21, 31, 16, 9, 9, "sl_lane"], [42, 29, 18, 11, 0, "sl_yard4"]],
		"halls": [[8, 11, 2, 6], [22, 19, 5, 3], [24, 13, 2, 6], [36, 12, 2, 6], [39, 20, 5, 2], [53, 13, 2, 5], [9, 23, 2, 6], [31, 26, 2, 5], [50, 24, 2, 5], [16, 34, 5, 2], [37, 34, 5, 2], [15, 7, 5, 2], [29, 8, 5, 2], [44, 8, 5, 2]],
		"links": [[-1, 19, 5, 3], [60, 19, 5, 3], [28, 40, 3, 6], [23, -2, 2, 8]],
		"carpets": [], "gate": NONE, "start": Vector2(33.0, 24.6), "bell": Vector2(33.0, 22.0),
		"brick": [], "pish": [], "closed": ["sl_den"],
	},
	"village": {
		"look": "mahalla",
		"rooms": [[4, 17, 56, 6, 0, "vl_street"], [4, 4, 15, 9, 0, "vl_yard1"], [24, 4, 15, 9, 0, "vl_yard2"], [45, 4, 15, 9, 0, "vl_yard3"], [4, 27, 27, 14, 0, "vl_field"], [36, 27, 24, 14, 0, "vl_pasture"]],
		"halls": [[10, 13, 2, 4], [31, 13, 2, 4], [52, 13, 2, 4], [15, 23, 3, 4], [46, 23, 3, 4], [31, 33, 5, 3]],
		"links": [[20, 41, 3, 5], [60, 18, 5, 4], [-1, 18, 5, 4], [20, -2, 3, 19]],
		"carpets": [], "gate": NONE, "start": Vector2(16.0, 21.0), "bell": Vector2(32.0, 20.0),
		"brick": [], "soil": ["vl_field"], "grass": ["vl_pasture"], "pish": [],
		"ariks": [[4, 22, 56, 1], [4, 33, 27, 1]], "bridges": [[15, 22, 3, 1], [46, 22, 3, 1], [28, 33, 2, 1], [16, 33, 2, 1]], "closed": ["vl_yard3"],
	},
	"oldgrave": {
		"look": "shahizinda",
		"rooms": [[4, 6, 34, 29, 0, "og_graves"], [43, 6, 17, 10, 7, "og_chapel"], [43, 20, 17, 10, 0, "og_wells"], [6, 39, 30, 4, 8, "og_kariz"], [42, 34, 18, 9, 8, "og_cave"]],
		"halls": [[38, 10, 5, 3], [38, 24, 5, 3], [36, 40, 6, 2]],
		"links": [[-1, 20, 5, 3], [20, -2, 3, 8], [60, 24, 5, 3]],
		"carpets": [], "gate": NONE, "start": Vector2(36.0, 25.0), "bell": Vector2(30.0, 20.0),
		"brick": ["og_chapel", "og_kariz", "og_cave"], "grass": ["og_graves", "og_wells"], "pish": [[824, 4, 64, "stars"]],
		"traps": [[20, 40], [28, 41], [47, 37]], "closed": ["og_cave", "og_kariz"],
	},
}

const VALUE := {"home": 0, "koksaray": 260, "gur": 190, "bibi": 170, "observatory": 220, "craft": 130, "caravan": 180, "rich": 200, "slums": 140, "village": 90, "oldgrave": 150}
const AIR := {"home": Color(1.06, 1.02, 0.90), "koksaray": Color(0.94, 0.99, 1.10), "gur": Color(0.98, 1.02, 1.04), "bibi": Color(1.06, 1.02, 0.96), "observatory": Color(0.92, 0.98, 1.12), "craft": Color(1.12, 1.00, 0.86),
	"caravan": Color(1.12, 1.0, 0.84), "rich": Color(1.10, 1.02, 0.94), "slums": Color(0.96, 0.98, 0.92), "village": Color(1.04, 1.06, 0.90), "oldgrave": Color(0.88, 1.02, 1.0)}

# подписи: имя, вторая строка, что здесь берут, что сказать, когда взял
const NAMES := {
	"home": ["Квартал Каризгах", "Твой дом", "", "", ""],
	"koksaray": ["Кок-Сарай", "Цитадель и темница", "Казна эмира: за тронным залом", "Казна Кок-Сарая вскрыта! Донеси её до дома.", "Казна"],
	"gur": ["Гур-Эмир", "Усыпальница", "Хранитель спрятал чашу под полом, в склепе", "Нефритовая чаша у тебя! Донеси её до дома.", "Нефритовая чаша"],
	"bibi": ["Биби-Ханым", "Великая стройка", "Шкатулка зодчего за охраной. Сверху, по лесам, никто не стережёт", "Шкатулка зодчего у тебя! Донеси её до дома.", "Шкатулка"],
	"observatory": ["Обсерватория", "Холм Улугбека", "Каменную дверь держат три звёздных круга", "Чертежи Улугбека у тебя! Донеси их до дома.", "Чертежи"],
	"craft": ["Квартал мастеров", "Кузницы, гончары, бумага", "Казна цеха стоит в кузнице", "Казна цеха у тебя! Донеси её до дома.", "Казна цеха"],
	"caravan": ["Караван-сарай", "Двор купцов", "Касса хозяина в дальней комнате", "Касса караван-сарая у тебя! Донеси её до дома.", "Касса"],
	"rich": ["Дома беков", "Сады и айваны", "Ларец бека в большом доме", "Ларец бека у тебя! Донеси его до дома.", "Ларец"],
	"slums": ["Трущобы", "Стража сюда не ходит", "Общак разбойников в их логове", "Общак у тебя! Разбойники будут в ярости.", "Общак"],
	"village": ["Кишлак", "Хлопок, сады и скот", "Староста прячет деньги во дворе", "Кубышка старосты у тебя! Донеси её до дома.", "Кубышка"],
	"oldgrave": ["Старое кладбище", "Колодцы и ходы под землёй", "В колодцах есть ходы вниз", "Клад из колодца у тебя! Донеси его до дома.", "Клад"],
}


# в городе у старых мест свои слова: добыча сдаётся дома, а не у ворот
const CITY := {
	"bazaar": ["Здесь: золотой ключ в хранилище менялы", "Золотой ключ у тебя! Донеси его до дома."],
	"registan": ["Здесь: астролябия в библиотеке Улугбека", "Астролябия Улугбека у тебя! Донеси её до дома."],
	"mahalla": ["Здесь: сундук сборщика податей", "Подати махалли у тебя! Донеси их до дома."],
	"shahizinda": ["Здесь: серебро Зулмат-бека в дальнем склепе", "Серебро Зулмат-бека у тебя! Донеси его до дома."],
	"palace": ["Здесь: перстень Зулмат-бека", "Перстень Зулмат-бека у тебя! Донеси его до дома."],
}


static func text(id: String) -> Dictionary:
	var n: Array = NAMES[id]
	return {"name": n[0], "sub": n[1], "goal_line": n[2], "got": n[3], "got_float": n[4] + "!", "hud": n[3],
		"gate_open": "", "gate_locked": "", "gate_msg": "", "goal": n[4], "left": n[4]}


# ---------- вещи ----------

const COVER := preload("res://atmosphere.gd").COVER

static func _hide(g, x: float, y: float) -> void:
	g._prop("hbarrel", x, y, g._circ(22), false, "hide", {"hide": "barrel", "label": "Залезть в бочку"})


static func _box(g, list: Array, name := "crate", r := 20.0) -> void:
	for v: Vector2 in list:
		g._prop(name, v.x, v.y, g._circ(r))


static func _trees(g, list: Array) -> void:
	for v: Vector2 in list:
		g._prop("tut", v.x, v.y, [[Vector2(0, -8), 16.0]], true)


static func _lamps(g, list: Array) -> void:
	for v: Vector2 in list:
		g._prop("lampstand", v.x, v.y, [[Vector2(0, -4), 10.0]], true)


static func _pillars(g, list: Array) -> void:
	for v: Vector2 in list:
		g._prop("pillar", v.x, v.y, [[Vector2(0, -6), 18.0]], true)


static func _loot(g, name: String, x: float, y: float, label: String, value: int, time := 0.8, r := 12.0) -> Dictionary:
	return g._prop(name, x, y, g._circ(r), false, "loot", {"label": label, "value": value, "time": time, "vanish": name != "scrolls"})


static func _chest(g, x: float, y: float, label: String, value: int, pins := 2, goal := false) -> Dictionary:
	return g._prop("chest", x, y, g._circ(20), false, "keychest" if goal else "chest", {"locked": true, "pins": pins, "value": value, "label": label, "time": 0.0, "speed": 0.9 + 0.08 * pins})


static func _knives(g, x: float, y: float, n := 3) -> void:
	g._prop("sack", x, y, [], false, "knives", {"time": 0.0, "amount": n, "label": "Метательные ножи"})


static func _snack(g, x: float, y: float, label: String, food: String, fill: int) -> void:
	g._prop("grapes_plate", x, y, [], false, "snack", {"label": label, "food": food, "fill": fill, "time": 0.6})


static func _weapon(g, x: float, y: float, id: String) -> void:
	g._prop("weapon_drop", x, y, [], false, "drop", {"wid": id, "dur": int(g.WEAPONS[id]["max"]), "label": g.WEAPONS[id]["name"], "time": 0.5})


static func _hatch(g, x: float, y: float) -> void:
	g._prop("hatch", x, y, [], false, "hatch", {"time": 0.0, "label": "Люк в кяриз"})


# вещь, с которой делают что-то своё: use получает игру и сам предмет
static func _use(g, name: String, x: float, y: float, cols: Array, label: String, what: Callable, los := false) -> Dictionary:
	return g._prop(name, x, y, cols, los, "use", {"label": label, "use": what, "time": 0.0})


# лестница или колодец: два конца, вор переходит с одного на другой, стража так не умеет
static func _way(g, name_a: String, a: Vector2, label_a: String, name_b: String, b: Vector2, label_b: String) -> void:
	var pa := _use(g, name_a, a.x, a.y, [], label_a, _go)
	var pb := _use(g, name_b, b.x, b.y, [], label_b, _go)
	pa["to"] = pb["pos"] + Vector2(0, 20)
	pb["to"] = pa["pos"] + Vector2(0, 20)


static func _go(g, p: Dictionary) -> void:
	g.hero.pos = p["to"]
	g.hero.kb = Vector2.ZERO
	g.cam_f = g.hero.pos - Vector2(640, 380)
	g._sfx("hatch" if p["name"] in ["well", "rope"] else "click", null, -8.0)
	g.blink = 1.0


# ---------- места ----------

static func fill(g, id: String) -> void:
	match id:
		"home": _home(g)
		"koksaray": _koksaray(g)
		"gur": _gur(g)
		"bibi": _bibi(g)
		"observatory": _observatory(g)
		"craft": _craft(g)
		"caravan": _caravan(g)
		"rich": _rich(g)
		"slums": _slums(g)
		"village": _village(g)
		"oldgrave": _oldgrave(g)
	for tr in MAPS[id].get("traps", []):
		g.traps.append({"t": Vector2i(tr[0], tr[1]) + Vector2i(g.build_off), "seen": false, "sprung": false})


static func _home(g) -> void:
	_use(g, "darvoza", 40.0, 14.3, [], "Домой", func(gm, _p): gm.go_home())
	_lamps(g, [Vector2(37.4, 15.2), Vector2(42.6, 15.2)])
	g._prop("fountain", 26.0, 21.6, [[Vector2(0, -22), 66.0]])
	_trees(g, [Vector2(15.0, 16.6), Vector2(48.6, 25.0), Vector2(9.0, 34.4), Vector2(17.0, 37.6)])
	_hide(g, 13.4, 25.6)
	_hide(g, 56.6, 32.6)
	g._prop("table", 46.0, 17.4, [[Vector2(0, -8), 30.0]])
	g._prop("cushion", 48.4, 17.8, [], false, "deco")
	_loot(g, "kumgan", 16.0, 5.6, "Медный кумган", 20)
	_loot(g, "scrolls", 26.0, 5.4, "Книги переписчика", 28, 1.1, 22.0)
	_chest(g, 20.6, 5.4, "Сундук переписчика", 34)
	_loot(g, "suzani", 33.0, 32.8, "Сюзане на верёвке", 24, 1.0)
	_snack(g, 54.0, 37.4, "Дыня с бахчи", "Дыня", 14)
	_box(g, [Vector2(31.4, 38.6), Vector2(47.0, 32.4)])
	_loot(g, "sack", 21.6, 38.6, "Мешок риса", 12, 0.9)
	g._prop("urn", 7.4, 38.4, [], false, "heart", {"label": "Целебный кувшин", "time": 0.0})


static func _koksaray(g) -> void:
	_hatch(g, 58.4, 37.4)
	# двор и караульная
	_lamps(g, [Vector2(24.0, 30.0), Vector2(40.0, 30.0), Vector2(24.0, 38.4), Vector2(40.0, 38.4)])
	_box(g, [Vector2(23.2, 34.0), Vector2(40.6, 35.4)])
	_hide(g, 41.0, 39.0)
	_hide(g, 23.0, 23.0)
	g._prop("table", 27.0, 20.0, [[Vector2(0, -8), 30.0]])
	_snack(g, 38.6, 19.0, "Ужин караула", "Плов", 18)
	# тронный зал: Кок-Таш, синий камень, на котором садились на трон
	g._prop("throne", 32.0, 6.2, [[Vector2(0, -14), 34.0]], true, "deco")
	_pillars(g, [Vector2(24.6, 7.4), Vector2(24.6, 11.4), Vector2(39.4, 7.4), Vector2(39.4, 11.4)])
	_loot(g, "candle", 28.6, 5.2, "Золочёный подсвечник", 46, 0.9, 10.0)
	# казна
	_chest(g, 10.0, 7.8, "Казна Кок-Сарая", 0, 5, true)
	_chest(g, 5.4, 7.8, "Сундук с динарами", 95, 4)
	_loot(g, "coinpile", 6.4, 14.4, "Груда серебра", 34, 1.0)
	_loot(g, "coinpile", 13.4, 16.6, "Груда золота", 48, 1.2)
	_loot(g, "kumgan", 14.6, 7.4, "Серебряный кумган", 32, 0.7)
	_box(g, [Vector2(5.2, 18.4)])
	# темница
	for y in [9.0, 14.0]:
		_bars(g, 49.0, y, 10)
	_box(g, [Vector2(49.2, 22.4)], "barrel", 16.0)
	var man := _use(g, "rig:elder:down:idle", 57.0, 7.6, g._circ(14), "Выпустить узника", _free)
	man["stash"] = Vector2(6.0, 37.6)
	g._prop("bones", 51.0, 11.8, [], false, "deco")
	_loot(g, "scrolls", 58.6, 17.4, "Списки узников", 16, 1.0, 14.0)
	# казарма и кладовая
	_weapon(g, 5.6, 28.4, "halberd")
	_weapon(g, 9.0, 28.4, "sabre")
	_knives(g, 14.4, 28.4)
	g._prop("table", 10.0, 33.6, [[Vector2(0, -8), 30.0]])
	_hide(g, 14.6, 37.8)
	_box(g, [Vector2(49.4, 29.6), Vector2(50.8, 29.6), Vector2(58.6, 30.0)])
	_loot(g, "sack", 56.0, 29.4, "Мешок шафрана", 30, 1.0)
	_loot(g, "sack", 49.4, 37.4, "Мешок зерна", 10, 0.8)
	g._enemy("guard", 26.0, 35.0, [Vector2(26, 35), Vector2(38, 35), Vector2(38, 31), Vector2(26, 31)])
	g._enemy("archer", 32.4, 29.4, [Vector2(32.4, 29.4)], PI / 2.0)
	g._enemy("shield", 32.4, 21.0, [Vector2(32.4, 21.0)], PI / 2.0)
	g._enemy("guard", 25.0, 22.0, [Vector2(25, 22), Vector2(40, 22)])
	g._enemy("watch", 27.0, 9.4, [Vector2(27, 9.4), Vector2(38, 9.4)])
	g._enemy("shield", 8.0, 12.0, [Vector2(8, 12), Vector2(13, 12), Vector2(13, 17), Vector2(8, 17)])
	g._enemy("guard", 50.0, 18.6, [Vector2(50, 18.6), Vector2(58, 18.6), Vector2(58, 21), Vector2(50, 21)])
	g._enemy("guard", 7.0, 35.6, [Vector2(7, 35.6), Vector2(13.4, 35.6)])


# решётка темницы: ряд прутьев с проёмом у края
static func _bars(g, x: float, y: float, n: int) -> void:
	for k in n:
		if k != n / 2:
			g._prop("bars", x + k + 0.0, y, [[Vector2(0, -6), 25.0]], false, "deco")


static func _free(g, p: Dictionary) -> void:
	p["taken"] = true
	p["kind"] = "deco"
	p["gone"] = true
	p["cols"] = []
	g.streets.rep = mini(10, g.streets.rep + 2)
	g._sfx("coin", null, -4.0)
	var at: Vector2 = p["stash"]
	g.build_off = g.town.cell_off(g.lvl.key) if g.town != null else Vector2.ZERO
	_loot(g, "coinpile", at.x, at.y, "Тайник узника", 90, 0.8)
	g.build_off = Vector2.ZERO
	g._say("Узник: «Спасибо, брат. Мои деньги в казарме, в углу. Забирай.»", 6.0)
	# узник убегает своей дорогой
	var e = g._civ("citizen", "elder", p["pos"])
	e.state = "flee"
	e.cyc = 6.0


static func _gur(g) -> void:
	_hatch(g, 21.4, 35.6)
	_trees(g, [Vector2(22.4, 26.6), Vector2(41.6, 26.6), Vector2(41.6, 35.4)])
	g._prop("fountain", 32.0, 31.0, [[Vector2(0, -22), 66.0]])
	_lamps(g, [Vector2(29.6, 25.4), Vector2(34.6, 25.4)])
	_hide(g, 24.0, 35.8)
	# мавзолей: чёрный нефрит в середине, вокруг подсвечники
	g._prop("sagana", 32.0, 11.6, g._circ(22), false, "deco")
	_pillars(g, [Vector2(27.0, 10.0), Vector2(37.0, 10.0)])
	_loot(g, "candle", 28.6, 8.6, "Серебряный подсвечник", 38, 0.9, 10.0)
	_loot(g, "candle", 35.4, 8.6, "Серебряный подсвечник", 38, 0.9, 10.0)
	_way(g, "well", Vector2(37.2, 16.8), "Спуститься в склеп", "rope", Vector2(10.4, 29.4), "Подняться")
	# склеп
	_chest(g, 6.0, 36.6, "Тайник хранителя", 0, 4, true)
	_loot(g, "coinpile", 10.4, 36.8, "Старые дирхемы", 36, 1.0)
	g._prop("bones", 5.4, 30.4, [], false, "deco")
	g._prop("bones", 10.0, 34.0, [], false, "deco")
	# медресе и ханака
	_loot(g, "scrolls", 7.4, 9.6, "Коран с золотом", 42, 1.1, 22.0)
	_loot(g, "scrolls", 16.4, 9.6, "Родословная Тимуридов", 30, 1.1, 22.0)
	_chest(g, 12.0, 9.4, "Сундук мутавалли", 46)
	_loot(g, "suzani", 47.6, 17.6, "Молитвенный ковёр", 28, 1.0)
	_loot(g, "kumgan", 56.4, 9.6, "Медный кумган", 20, 0.7)
	_chest(g, 52.0, 9.4, "Пожертвования", 40)
	g._prop("urn", 56.8, 17.6, [], false, "heart", {"label": "Целебный кувшин", "time": 0.0})
	g._enemy("guard", 23.0, 33.4, [Vector2(23, 33.4), Vector2(41, 33.4)])
	g._enemy("watch", 25.0, 28.2, [Vector2(25, 28.2), Vector2(39.6, 28.2)])
	g._enemy("shield", 32.0, 16.0, [Vector2(32, 16)], PI / 2.0)
	g._enemy("guard", 8.0, 15.0, [Vector2(8, 15), Vector2(16, 15)])
	g._enemy("guard", 48.0, 14.0, [Vector2(48, 14), Vector2(56, 14)])


static func _bibi(g) -> void:
	_hatch(g, 17.4, 32.6)
	# двор стройки: кирпич, брёвна, леса
	for v: Vector2 in [Vector2(20.0, 20.0), Vector2(21.6, 20.4), Vector2(43.0, 21.0), Vector2(27.0, 27.0), Vector2(38.4, 28.4)]:
		g._prop("bricks", v.x, v.y, g._circ(24))
	g._prop("cart", 33.0, 21.6, [[Vector2(-20, -8), 24.0], [Vector2(20, -8), 24.0]], true)
	_box(g, [Vector2(46.6, 16.4), Vector2(46.8, 31.6)])
	_hide(g, 24.0, 32.4)
	_hide(g, 45.0, 23.6)
	_lamps(g, [Vector2(26.0, 17.0), Vector2(38.0, 17.0)])
	_weapon(g, 28.6, 28.8, "warhammer")
	# путь по лесам: лестница вверх, мостки и лестница вниз, прямо за спину охране
	_way(g, "ladder", Vector2(18.0, 15.4), "Залезть на леса", "ladder_top", Vector2(15.8, 6.9), "Спуститься во двор")
	_way(g, "ladder_top", Vector2(5.6, 6.9), "Спуститься внутрь", "ladder", Vector2(5.4, 19.4), "Залезть на леса")
	_way(g, "ladder", Vector2(46.0, 15.4), "Залезть на леса", "ladder_top", Vector2(48.2, 6.9), "Спуститься во двор")
	_way(g, "ladder_top", Vector2(58.4, 6.9), "Спуститься внутрь", "ladder", Vector2(58.6, 19.4), "Залезть на леса")
	_loot(g, "sack", 10.6, 5.6, "Сусальное золото", 26, 0.8)
	_loot(g, "sack", 53.4, 5.6, "Лазурит в мешке", 34, 0.8)
	# кладовые за охраной
	_chest(g, 7.4, 30.6, "Шкатулка зодчего", 0, 4, true)
	_loot(g, "coinpile", 9.6, 20.0, "Плата каменщикам", 40, 1.0)
	_chest(g, 56.4, 30.6, "Сундук подрядчика", 58, 3)
	_loot(g, "kumgan", 54.4, 20.0, "Серебряный кумган", 30, 0.7)
	# главный айван
	_pillars(g, [Vector2(25.0, 7.0), Vector2(39.0, 7.0)])
	_loot(g, "scrolls", 23.4, 5.4, "Чертежи арки", 26, 1.1, 22.0)
	_loot(g, "candle", 40.6, 5.4, "Бронзовый светильник", 36, 0.9, 10.0)
	g._enemy("shield", 14.6, 29.2, [Vector2(14.6, 29.2)], 0.0)
	g._enemy("shield", 49.6, 29.2, [Vector2(49.6, 29.2)], PI)
	g._enemy("watch", 24.0, 24.0, [Vector2(24, 24), Vector2(40, 24), Vector2(40, 30.6), Vector2(24, 30.6)])
	g._enemy("guard", 28.0, 18.4, [Vector2(28, 18.4), Vector2(37, 18.4)])
	g._enemy("archer", 32.4, 8.4, [Vector2(32.4, 8.4)], PI / 2.0)


# Загадка: три круга с знаками. Нужный знак выложен на полу того зала, чей цвет у круга.
const SIGNS := ["солнце", "месяц", "звезда", "рыба"]
const HUES := [Color("e0564a"), Color("f0c04a"), Color("4ac0d0")]

static func _observatory(g) -> void:
	_hatch(g, 44.6, 35.6)
	_trees(g, [Vector2(20.4, 22.6), Vector2(43.6, 22.6), Vector2(20.4, 35.4)])
	_lamps(g, [Vector2(28.6, 21.6), Vector2(35.6, 21.6)])
	_hide(g, 19.4, 29.0)
	_box(g, [Vector2(44.6, 26.4)])
	var secret := []
	for k in 3:
		secret.append(randi() % 4)
	var dials := []
	for k in 3:
		var d := _use(g, "dial", 26.0 + 6.0 * k, 8.4, g._circ(24), "Повернуть круг", _turn)
		d["k"] = k
		d["sign"] = (int(secret[k]) + 1 + randi() % 3) % 4
		d["want"] = secret[k]
		d["draw"] = func(c, p): _draw_dial(g, c, p)
		dials.append(d)
	var spots := [Vector2(10.5, 17.6), Vector2(53.5, 17.6), Vector2(32.0, 28.4)]
	for k in 3:
		var m: Dictionary = g._prop("mosaic", spots[k].x, spots[k].y, [], false, "deco", {"k": k, "sign": secret[k], "flat": true})
		m["draw"] = func(c, p): _draw_mosaic(c, p)
	var door: Dictionary = g._prop("stone_door", 48.0, 30.9, [[Vector2(-24, -24), 26.0], [Vector2(24, -24), 26.0], [Vector2(-24, -60), 26.0], [Vector2(24, -60), 26.0]], true, "deco")
	for d in dials:
		d["dials"] = dials
		d["door"] = door
	# хранилище за каменной дверью
	_chest(g, 55.0, 27.6, "Чертежи Улугбека", 0, 3, true)
	_loot(g, "coinpile", 51.6, 33.6, "Подарок послов", 60, 1.0)
	_loot(g, "kumgan", 58.6, 33.6, "Золотой кумган", 46, 0.7)
	# книги и мастерская
	_loot(g, "scrolls", 5.6, 9.6, "Каталог звёзд", 40, 1.1, 22.0)
	_loot(g, "scrolls", 15.0, 9.6, "Таблицы синусов", 34, 1.1, 22.0)
	_chest(g, 10.2, 9.4, "Сундук Кази-заде", 44)
	_loot(g, "kumgan", 58.6, 9.6, "Медный глобус", 38, 0.8)
	_chest(g, 48.6, 9.4, "Ящик мастера", 36)
	g._prop("table", 53.6, 12.6, [[Vector2(0, -8), 30.0]])
	g._enemy("watch", 24.0, 12.4, [Vector2(24, 12.4), Vector2(40, 12.4)])
	g._enemy("guard", 20.0, 25.4, [Vector2(20, 25.4), Vector2(43, 25.4)])
	g._enemy("guard", 24.0, 33.0, [Vector2(24, 33), Vector2(42, 33)])
	g._enemy("guard", 6.0, 14.0, [Vector2(6, 14), Vector2(15, 14)])
	g._enemy("archer", 58.0, 14.0, [Vector2(58, 14)], PI)


static func _turn(g, p: Dictionary) -> void:
	p["sign"] = (int(p["sign"]) + 1) % 4
	p["spin"] = 1.0
	g._sfx("click", null, -4.0)
	g._noise(p["pos"], 1.5, true)
	for d in p["dials"]:
		if d["sign"] != d["want"]:
			return
	var door: Dictionary = p["door"]
	if door["cols"].is_empty():
		return
	door["cols"] = []
	door["los"] = false
	door["open"] = true
	if g.town != null:
		g.town.free_tiles(door["pos"], 2)
	else:
		for y in range(-3, 1):
			for x in range(-2, 2):
				var t: Vector2i = g.lvl.tile_of(door["pos"]) + Vector2i(x, y)
				if g.lvl.is_floor(t.x, t.y):
					g.lvl.astar.set_point_solid(t, false)
	for d in p["dials"]:
		d["kind"] = "deco"
	g.shake = 0.4
	g._sfx("hatch", null, 0.0)
	g._say("Каменная дверь отъехала. Она на востоке, во дворе.", 5.0)


static func _draw_dial(g, c, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	var Pix = preload("res://pix.gd")
	Pix.shadow(c, at + Vector2(0, -3), 26.0, 0.45)
	p["spin"] = maxf(0.0, float(p.get("spin", 0.0)) - 0.06)
	Pix.spr(c, "dial", at, 3, int(p["k"]))
	var ok: bool = p["sign"] == p["want"]
	var glow: Color = HUES[int(p["k"])]
	if ok:
		c.draw_circle(at + Vector2(0, -40), 40.0, Color(glow, 0.12 + 0.05 * sin(g.time * 4.0)))
	Pix.spr(c, "sign%d" % int(p["sign"]), at + Vector2(0, -36 + int(6.0 * float(p["spin"]))), 3, 1 if ok else 0)


static func _draw_mosaic(c, p: Dictionary) -> void:
	var Pix = preload("res://pix.gd")
	Pix.spr(c, "mosaic", p["pos"], 3, int(p["k"]))
	Pix.spr(c, "sign%d" % int(p["sign"]), p["pos"] + Vector2(0, -33), 3, 1)


static func _craft(g) -> void:
	_hatch(g, 58.4, 21.4)
	# кузница
	_use(g, "anvil", 10.6, 10.6, g._circ(20), "Наточить клинок", _grind)
	g._prop("tandir", 7.0, 7.6, g._circ(22))
	_chest(g, 15.6, 7.0, "Казна цеха", 0, 4, true)
	_weapon(g, 5.6, 13.6, "axe")
	_weapon(g, 13.6, 7.6, "mace")
	_box(g, [Vector2(16.4, 14.4)], "barrel", 16.0)
	# гончары: печи и ряды кувшинов
	g._prop("tandir", 25.0, 7.6, g._circ(22))
	g._prop("tandir", 28.0, 7.6, g._circ(22))
	for k in 6:
		_loot(g, "urn", 25.0 + 2.0 * k, 11.4 + (k % 2) * 1.6, "Глазурованный кувшин", 9 + k, 0.5)
	_loot(g, "kumgan", 35.4, 7.2, "Синее блюдо", 26, 0.7)
	# ткачи
	for x in [44.4, 49.0, 53.6]:
		g._prop("loom", x, 8.4, [[Vector2(-16, -8), 20.0], [Vector2(16, -8), 20.0]], false, "deco")
	_loot(g, "suzani", 58.0, 7.6, "Шёлковый ханатлас", 40, 1.0)
	_loot(g, "suzani", 43.6, 14.4, "Рулон адраса", 26, 1.0)
	_chest(g, 58.4, 14.4, "Сундук ткачихи", 38)
	# берег: бумажные мельницы на Сиабе
	for x in [9.0, 38.0, 54.0]:
		var w: Dictionary = g._prop("mill", x, 35.8, [[Vector2(-20, -10), 26.0], [Vector2(20, -10), 26.0]], true, "deco")
		w["draw"] = func(c, p): preload("res://pix.gd").spr(c, "mill", p["pos"], 3, int(g.time * 6.0) % 4)
	_loot(g, "scrolls", 6.0, 40.6, "Самаркандская бумага", 32, 1.0, 22.0)
	_loot(g, "scrolls", 40.4, 32.8, "Самаркандская бумага", 32, 1.0, 22.0)
	_loot(g, "scrolls", 56.4, 40.6, "Лощёная бумага", 38, 1.0, 22.0)
	_trees(g, [Vector2(24.0, 40.6), Vector2(50.0, 33.4), Vector2(20.0, 33.2)])
	_hide(g, 28.0, 33.0)
	_hide(g, 5.4, 25.6)
	_hide(g, 41.0, 21.6)
	_box(g, [Vector2(22.4, 21.4), Vector2(35.0, 25.8)])
	_lamps(g, [Vector2(16.0, 21.4), Vector2(48.0, 21.4)])
	_knives(g, 11.4, 40.8)
	g._enemy("guard", 8.0, 23.4, [Vector2(8, 23.4), Vector2(30, 23.4)])
	g._enemy("guard", 56.0, 24.4, [Vector2(56, 24.4), Vector2(34, 24.4)])
	g._enemy("watch", 8.0, 33.4, [Vector2(8, 33.4), Vector2(56, 33.4)])
	g._enemy("guard", 6.0, 12.4, [Vector2(6, 12.4), Vector2(16, 12.4)])


static func _grind(g, _p: Dictionary) -> void:
	var w = g.hero.weapon
	if w == null:
		g._say("Нужен клинок в руке.", 2.5)
		return
	w["dur"] = int(w["max"])
	g._sfx("click", null, 0.0)
	g._noise(g.hero.pos, 5.0, true)
	g.juice.sparks(g.hero.pos + Vector2(20, -30), 0.0, 14)
	g._float("Наточено!", g.hero.pos + Vector2(-40, -100), Color("ffe08a"))


static func _caravan(g) -> void:
	_hatch(g, 5.4, 34.6)
	g._prop("fountain", 32.0, 25.0, [[Vector2(0, -22), 66.0]])
	_lamps(g, [Vector2(20.0, 16.0), Vector2(44.0, 16.0), Vector2(20.0, 34.0), Vector2(44.0, 34.0)])
	_chest(g, 58.6, 29.6, "Касса хозяина", 0, 4, true)
	_chest(g, 54.0, 15.4, "Сундук купца", 52, 3)
	_loot(g, "sack", 58.0, 15.6, "Мешок перца", 30, 0.9)
	_loot(g, "sack", 58.4, 21.4, "Чай из Китая", 28, 0.9)
	_loot(g, "suzani", 24.4, 5.6, "Шёлк из Мерва", 36, 1.0)
	_loot(g, "kumgan", 34.4, 5.6, "Дамасский кувшин", 32, 0.7)
	_loot(g, "coinpile", 44.4, 5.8, "Кошель купца", 42, 0.9)
	_hide(g, 19.4, 29.4)
	_hide(g, 44.8, 21.6)
	_hide(g, 11.6, 15.6)
	_box(g, [Vector2(26.0, 15.6), Vector2(27.4, 15.4), Vector2(37.0, 34.8)])
	g._enemy("guard", 22.0, 20.0, [Vector2(22, 20), Vector2(42, 20), Vector2(42, 31), Vector2(22, 31)])
	g._enemy("guard", 32.0, 34.4, [Vector2(32, 34.4)], PI / 2.0)
	g._enemy("watch", 52.6, 34.4, [Vector2(52.6, 34.4), Vector2(58, 34.4)])
	g._enemy("shield", 49.0, 19.2, [Vector2(49, 19.2)], PI)


static func _rich(g) -> void:
	_hatch(g, 5.4, 39.6)
	for x in [12.0, 32.0, 52.0]:
		g._prop("aivan", x, 8.6, [[Vector2(-58, -12), 16.0], [Vector2(0, -12), 30.0], [Vector2(58, -12), 16.0]])
	g._prop("fountain", 32.0, 13.6, [[Vector2(0, -22), 66.0]])
	_trees(g, [Vector2(6.0, 14.4), Vector2(18.0, 14.4), Vector2(46.0, 14.4), Vector2(58.0, 14.4), Vector2(8.0, 32.6), Vector2(14.0, 36.4), Vector2(21.0, 32.6), Vector2(26.6, 39.0), Vector2(10.0, 39.4)])
	_loot(g, "suzani", 5.4, 8.0, "Сюзане из Нураты", 38, 1.0)
	_loot(g, "kumgan", 18.6, 8.0, "Серебряный кумган", 34, 0.7)
	_loot(g, "candle", 25.6, 8.0, "Золочёный подсвечник", 44, 0.9, 10.0)
	_chest(g, 38.4, 7.4, "Приданое", 60, 3)
	_loot(g, "kumgan", 45.6, 8.0, "Китайская ваза", 48, 0.9)
	_chest(g, 58.6, 7.4, "Сундук бека", 66, 3)
	# тайники: приметный коврик или кувшин, под которым лежат деньги
	_stash(g, 14.6, 10.6, 40)
	_stash(g, 50.0, 11.4, 45)
	_stash(g, 24.0, 38.6, 55)
	# большой дом
	_chest(g, 57.6, 31.6, "Ларец бека", 0, 5, true)
	_loot(g, "coinpile", 37.0, 38.8, "Проигрыш в нарды", 32, 0.9)
	_loot(g, "scrolls", 48.4, 31.6, "Стихи Навои", 30, 1.1, 22.0)
	g._prop("table", 42.0, 35.4, [[Vector2(0, -8), 30.0]])
	g._prop("cushion", 44.6, 36.0, [], false, "deco")
	g._prop("cushion", 39.4, 36.0, [], false, "deco")
	_snack(g, 45.8, 34.6, "Щербет и пахлава", "Пахлава", 16)
	g._prop("urn", 36.4, 31.8, [], false, "heart", {"label": "Целебный кувшин", "time": 0.0})
	_hide(g, 59.0, 39.6)
	_hide(g, 58.8, 21.6)
	_lamps(g, [Vector2(9.0, 21.4), Vector2(28.0, 21.4), Vector2(40.0, 21.4), Vector2(55.0, 21.4)])
	g._prop("non", 6.0, 24.4, [], false, "treat", {"label": "Лепёшка (для пса)", "time": 0.0})
	g._enemy("watch", 6.0, 23.2, [Vector2(6, 23.2), Vector2(58, 23.2)])
	g._enemy("hound", 10.0, 34.6, [Vector2(10, 34.6), Vector2(26, 34.6)])
	g._enemy("guard", 8.0, 12.6, [Vector2(8, 12.6), Vector2(17, 12.6)])
	g._enemy("guard", 48.0, 13.0, [Vector2(48, 13), Vector2(57, 13)])
	g._enemy("guard", 38.0, 33.0, [Vector2(38, 33), Vector2(56, 33), Vector2(56, 39), Vector2(38, 39)])
	g._enemy("hound", 28.0, 11.6, [Vector2(28, 11.6), Vector2(37, 11.6)])


static func _stash(g, x: float, y: float, value: int) -> void:
	_use(g, "stash", x, y, [], "Приподнять плиту", func(gm, p):
		p["taken"] = true
		p["kind"] = "deco"
		p["open"] = true
		gm.hero.coins += value
		gm.stat["loot"] += 1
		gm._fx_coins(p["pos"])
		gm._sfx("coin", null, -3.0)
		gm._float("Тайник: +%d" % value, p["pos"] + Vector2(-40, -60), Color("f4d03f")))


static func _slums(g) -> void:
	_hatch(g, 58.4, 38.4)
	_use(g, "well", 33.0, 20.4, g._circ(26), "Напиться", func(gm, p):
		p["kind"] = "deco"
		gm.hero.hp = mini(gm.hero.max_hp, gm.hero.hp + 1)
		gm._sfx("eat", null, -6.0)
		gm._float("+здоровье", gm.hero.pos + Vector2(0, -90), Color("ff9a9a")))
	g._trade_stall(55.0, 8.6, {"name": "Скупщик Хасан", "style": "changer", "goods": ["samsa", "pchak", "non"]})
	_box(g, [Vector2(51.0, 6.6), Vector2(58.6, 11.6)])
	# логово разбойников
	_chest(g, 6.0, 5.6, "Общак разбойников", 0, 3, true)
	_loot(g, "sack", 9.0, 5.4, "Чужая поклажа", 26, 0.8)
	_loot(g, "coinpile", 13.4, 9.6, "Делёж добычи", 30, 0.8)
	_weapon(g, 11.6, 5.6, "shamshir")
	g._prop("table", 9.4, 8.4, [[Vector2(0, -8), 30.0]])
	# дворы и закоулки
	_loot(g, "kumgan", 21.4, 7.6, "Мятый кумган", 12, 0.6)
	_loot(g, "sack", 42.6, 5.4, "Краденый ковёр", 24, 0.8)
	_loot(g, "sack", 5.6, 38.6, "Узел с тряпьём", 8, 0.6)
	_chest(g, 14.6, 30.4, "Ржавый сундук", 28)
	_loot(g, "coin", 35.4, 38.8, "Обронённый кошель", 14, 0.4, 0.0)
	_snack(g, 44.0, 38.6, "Котёл похлёбки", "Похлёбка", 12)
	_knives(g, 27.0, 11.8)
	_hide(g, 5.4, 18.6)
	_hide(g, 45.4, 19.4)
	_hide(g, 22.4, 38.6)
	_hide(g, 58.6, 30.6)
	_box(g, [Vector2(20.6, 21.6), Vector2(38.0, 25.0), Vector2(42.6, 10.8), Vector2(14.6, 38.8), Vector2(23.0, 32.4)])
	_trees(g, [Vector2(8.0, 33.6), Vector2(50.4, 33.4)])
	gang(g, 7.0, 8.8, [Vector2(7, 9.6), Vector2(13, 7.4)])
	gang(g, 12.0, 20.6, [Vector2(6, 20.6), Vector2(20, 20.6)])
	gang(g, 30.0, 24.4, [Vector2(29, 24.4), Vector2(37, 22.6)])
	gang(g, 48.0, 21.6, [Vector2(46, 21.6), Vector2(58, 21.6)])
	gang(g, 25.0, 36.0, [Vector2(23, 36), Vector2(35, 36)])
	gang(g, 54.0, 36.4, [Vector2(46, 36.4), Vector2(57, 36.4)])


# разбойник: не стража и не горожанин. Нападает днём и ночью, отбирает монеты; убьёшь — вернёшь
static func gang(g, x: float, y: float, way: Array):
	var e = g._enemy("guard", x, y, way)
	e.gang = true
	e.style = "bandit"
	e.wid = ["dagger", "mace", "sabre"][int(x + y) % 3]
	e.hp = 3
	return e


static func _village(g) -> void:
	_hatch(g, 5.4, 39.6)
	_loot(g, "sack", 9.0, 29.0, "Мешок хлопка", 12, 0.9)
	_loot(g, "sack", 25.0, 30.0, "Мешок хлопка", 12, 0.9)
	_loot(g, "sack", 12.0, 38.6, "Мешок хлопка", 12, 0.9)
	# дворы: виноград, тандыр, кубышка старосты
	g._prop("tandir", 6.4, 6.4, g._circ(20))
	_snack(g, 9.0, 6.8, "Горячая лепёшка", "Лепёшка", 14)
	_loot(g, "suzani", 16.6, 6.4, "Сюзане", 24, 1.0)
	_chest(g, 12.6, 5.6, "Сундук чабана", 24)
	g._prop("aivan", 31.0, 7.8, [[Vector2(-58, -12), 16.0], [Vector2(0, -12), 30.0], [Vector2(58, -12), 16.0]])
	_snack(g, 28.0, 9.4, "Виноград с айвана", "Виноград", 15)
	_loot(g, "kumgan", 37.0, 6.4, "Медный кумган", 18, 0.7)
	_chest(g, 57.6, 5.6, "Кубышка старосты", 0, 3, true)
	_loot(g, "sack", 47.0, 5.8, "Мешок изюма", 16, 0.8)
	_box(g, [Vector2(58.4, 11.6)])
	g._prop("urn", 25.6, 11.4, [], false, "heart", {"label": "Целебный кувшин", "time": 0.0})
	# выпас: овцы и стог
	for v: Vector2 in [Vector2(40.0, 30.6), Vector2(45.0, 35.0), Vector2(52.0, 31.4), Vector2(54.6, 37.0), Vector2(41.6, 38.0)]:
		var s: Dictionary = g._prop("sheep", v.x, v.y, g._circ(14), false, "deco")
		s["draw"] = func(c, p): preload("res://pix.gd").spr(c, "sheep", p["pos"], 3, int(g.time * 0.7 + p["pos"].x) % 2, int(p["pos"].x) % 2 == 0)
	g._prop("hay", 57.0, 29.0, g._circ(26), false, "hide", {"hide": "barrel", "label": "Спрятаться в стоге"})
	_trees(g, [Vector2(7.0, 19.4), Vector2(27.0, 19.0), Vector2(41.0, 19.2), Vector2(37.6, 28.6), Vector2(58.6, 39.4)])
	_hide(g, 23.4, 18.2)
	_hide(g, 4.8, 12.0)
	g._enemy("watch", 8.0, 35.6, [Vector2(8, 35.6), Vector2(28, 35.6), Vector2(28, 31.0), Vector2(8, 31.0)])
	g._enemy("hound", 48.0, 9.6, [Vector2(48, 9.6), Vector2(56, 9.6)])
	g._enemy("guard", 8.0, 20.2, [Vector2(8, 20.2), Vector2(56, 20.2)])
	g._prop("non", 20.6, 21.0, [], false, "treat", {"label": "Лепёшка (для пса)", "time": 0.0})


static func _oldgrave(g) -> void:
	_hatch(g, 5.6, 33.6)
	for gp: Vector2 in [Vector2(7.0, 10.0), Vector2(12.0, 9.0), Vector2(17.0, 12.0), Vector2(26.0, 9.0), Vector2(32.0, 11.0), Vector2(8.0, 16.0), Vector2(14.0, 18.0), Vector2(20.0, 17.0), Vector2(28.0, 16.0), Vector2(34.0, 18.0), Vector2(9.0, 26.0), Vector2(16.0, 25.0), Vector2(22.0, 28.0), Vector2(30.0, 27.0), Vector2(14.0, 32.0), Vector2(26.0, 33.0)]:
		g._prop("sagana", gp.x, gp.y, g._circ(14), false, "deco")
	_trees(g, [Vector2(6.6, 21.0), Vector2(24.0, 13.0), Vector2(35.6, 31.4), Vector2(18.6, 31.6)])
	g._prop("bones", 21.0, 21.6, [], false, "deco")
	_loot(g, "coin", 31.0, 21.6, "Монеты в траве", 12, 0.4, 0.0)
	# два колодца: спуск в кяриз и подъём с другого конца
	_way(g, "well", Vector2(11.0, 29.0), "Спуститься в колодец", "rope", Vector2(8.4, 40.4), "Подняться")
	_way(g, "well", Vector2(52.0, 25.4), "Спуститься в колодец", "rope", Vector2(57.6, 35.4), "Подняться")
	_loot(g, "coinpile", 16.0, 42.0, "Чужой схрон", 28, 0.8)
	_loot(g, "sack", 32.6, 40.4, "Свёрток контрабандистов", 24, 0.8)
	g._prop("bones", 24.0, 42.2, [], false, "deco")
	_chest(g, 44.0, 35.6, "Клад в колодце", 0, 4, true)
	_loot(g, "kumgan", 50.0, 35.4, "Старинный кувшин", 38, 0.7)
	_box(g, [Vector2(59.0, 41.4), Vector2(43.4, 41.6)])
	_hide(g, 53.6, 41.4)
	_lamps(g, [Vector2(51.0, 41.6)])
	# часовня
	_loot(g, "candle", 45.0, 7.6, "Бронзовый светильник", 30, 0.9, 10.0)
	_chest(g, 58.4, 7.6, "Ящик сторожа", 32)
	g._prop("sagana", 51.4, 11.0, g._circ(22), false, "deco")
	_hide(g, 58.8, 14.6)
	_trees(g, [Vector2(45.6, 22.4), Vector2(58.4, 28.4)])
	g._prop("urn", 45.0, 28.6, [], false, "heart", {"label": "Кувшин с водой", "time": 0.0})
	g._enemy("watch", 10.0, 13.6, [Vector2(10, 13.6), Vector2(33, 13.6), Vector2(33, 23.6), Vector2(10, 23.6)])
	g._enemy("hound", 20.0, 30.0, [Vector2(20, 30), Vector2(33, 29.6)])
	g._enemy("guard", 46.0, 13.0, [Vector2(46, 13), Vector2(57, 13)])
	gang(g, 47.0, 39.4, [Vector2(46, 39.4), Vector2(57, 38.6)])
	gang(g, 26.0, 41.0, [Vector2(14, 41), Vector2(33, 41)])
