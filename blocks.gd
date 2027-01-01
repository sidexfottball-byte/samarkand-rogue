extends RefCounted
# Детали для своего двора (yard.gd). Клетка двора 48 точек мира, картинка рисуется кодом 32 точки на клетку.
# Стена сама понимает соседей: спереди видно кладку, сзади только верх. Крыша ложится над закрытой комнатой.
const F := preload("res://fine.gd")
const Stead := preload("res://stead_art.gd")
const LandArt := preload("res://land_art.gd")
const Gears := preload("res://gears.gd")           # механизмы
const Furnish := preload("res://furnish.gd")       # мебель логова: свой список и свои картинки
const K := 1.5
const TALL := 44            # высота стены на картинке
# cost — что уходит со склада; hp — сколько ударов выдержит; solid — не пройти; dark — не видно насквозь; low — ниже пояса
static var LIST: Dictionary = BASE.merged(Furnish.LIST).merged(Gears.LIST)
static var FLOORS: Dictionary = BASE_FLOORS.merged(Furnish.FLOORS)
const BASE := {
	"fence": {"name": "Плетень", "cost": {"wood": 1}, "hp": 1, "solid": true, "low": true},
	"gate": {"name": "Калитка", "cost": {"wood": 2}, "hp": 1, "low": true},
	"bush": {"name": "Куст с цветами", "cost": {"coins": 5}, "hp": 1, "solid": true, "low": true},
	"clay_wall": {"name": "Глиняная стена", "cost": {"clay": 2}, "hp": 2, "solid": true, "dark": true, "wall": true},
	"wood_wall": {"name": "Дощатая стена", "cost": {"wood": 2}, "hp": 2, "solid": true, "dark": true, "wall": true},
	"brick_wall": {"name": "Кирпичная стена", "cost": {"brick": 2}, "hp": 4, "solid": true, "dark": true, "wall": true},
	"stone_wall": {"name": "Каменная стена", "cost": {"stone": 2}, "hp": 6, "solid": true, "dark": true, "wall": true},
	"window": {"name": "Окно с решёткой", "cost": {"brick": 1, "wood": 1}, "hp": 2, "solid": true, "wall": true},
	"door": {"name": "Дверь", "cost": {"wood": 2}, "hp": 3, "wall": true},
	"counter": {"name": "Прилавок на один товар", "cost": {"wood": 2}, "hp": 2, "solid": true, "low": true, "slots": 1},
	"shelf": {"name": "Шкаф на три товара", "cost": {"wood": 3}, "hp": 2, "solid": true, "slots": 3},
	"till": {"name": "Касса: здесь копится выручка", "cost": {"wood": 2}, "hp": 3, "solid": true, "low": true},
	"chest": {"name": "Сундук: прячет товар", "cost": {"wood": 3, "iron": 1}, "hp": 4, "solid": true, "low": true},
	"sign": {"name": "Вывеска: зовёт людей", "cost": {"wood": 1}, "hp": 1, "solid": true, "low": true},
	"lamp": {"name": "Фонарь", "cost": {"iron": 1}, "hp": 1, "solid": true},
	"kennel": {"name": "Будка для пса", "cost": {"wood": 3}, "hp": 2, "solid": true, "low": true},
	"stable": {"name": "Стойло для осла или коня", "cost": {"wood": 4}, "hp": 2, "low": true},
	"cellar": {"name": "Погреб: ход в логово", "cost": {"stone": 4, "wood": 2}, "hp": 9, "low": true, "one": true},
	# хозяйство: действия и живое поверх картинки в stead.gd
	"horn": {"name": "Горн: плавить руду, точить и чинить", "cost": {"brick": 6, "stone": 3}, "hp": 5, "solid": true, "low": true},
	"anvil": {"name": "Наковальня: ковать и закалять", "cost": {"iron": 3, "wood": 2}, "hp": 6, "solid": true, "low": true},
	"kazan": {"name": "Казан: плов, шурпа, лагман, манты", "cost": {"clay": 4, "iron": 2, "coins": 25}, "hp": 3, "solid": true, "low": true, "furn": true},
	"tandir": {"name": "Тандыр: самса и шашлык", "cost": {"clay": 6, "brick": 2}, "hp": 3, "solid": true, "low": true},
	"larder": {"name": "Ларь с продуктами", "cost": {"wood": 4}, "hp": 2, "solid": true, "low": true},
	"bed": {"name": "Грядка", "cost": {"wood": 1, "clay": 1}, "hp": 1, "low": true},
	"sprinkler": {"name": "Поливалка", "cost": {"coins": 30}, "hp": 1, "low": true, "land": true},
	"scarecrow": {"name": "Пугало", "cost": {"coins": 15}, "hp": 1, "solid": true, "low": true, "land": true},
	"trough": {"name": "Кормушка: загон на четырёх зверей", "cost": {"wood": 6}, "hp": 3, "solid": true, "low": true, "one": true},
	"trophy": {"name": "Полка на три трофея", "cost": {"wood": 4, "coins": 10}, "hp": 2, "solid": true, "low": true},
	# дом: всё, что раньше стояло в логове
	"rack": {"name": "Стойка с оружием", "cost": {"wood": 4, "iron": 1}, "hp": 3, "solid": true, "low": true},
	"armor": {"name": "Стойка с бронёй и одеждой", "cost": {"wood": 3}, "hp": 3, "solid": true, "low": true},
	"mirror": {"name": "Зеркало: другой наряд", "cost": {"wood": 2, "coins": 15}, "hp": 1, "solid": true, "low": true},
	"master": {"name": "Стол мастера: стать лучше", "cost": {"wood": 4, "stone": 2}, "hp": 3, "solid": true, "low": true},
	"jug": {"name": "Кувшин с водой", "cost": {"clay": 2}, "hp": 1, "solid": true, "low": true},
	"gifts": {"name": "Полка с сувенирами", "cost": {"wood": 3}, "hp": 2, "solid": true, "low": true},
	"arable": {"name": "Пашня", "cost": {"wood": 1}, "hp": 2, "low": true, "land": true},
	"vine": {"name": "Виноградник: корзина винограда каждые три дня", "cost": {"wood": 6, "coins": 15}, "hp": 2, "solid": true, "low": true, "land": true},
	"orch": {"name": "Плодовое дерево", "cost": {}, "hp": 3, "solid": true, "land": true},
	"water": {"name": "Хауз", "cost": {"stone": 1, "coins": 2}, "hp": 9, "solid": true, "low": true, "land": true},
	"byre": {"name": "Кормушка хлева: до двенадцати мест", "cost": {"wood": 8}, "hp": 3, "solid": true, "low": true, "one": true, "land": true},
	"cot": {"name": "Топчан дехканина", "cost": {"wood": 6, "coins": 30}, "hp": 3, "solid": true, "low": true, "one": true, "land": true},
	"tahta": {"name": "Кровать: спать до утра или до вечера", "cost": {"wood": 3, "coins": 40}, "hp": 2, "solid": true, "low": true, "furn": true},
	"kovyor": {"name": "Бухарский ковёр: +1 сердце на вылазке", "cost": {"coins": 70}, "hp": 1, "low": true, "furn": true, "one": true},
	"dastarkhan": {"name": "Дастархан: узелок в дорогу", "cost": {"coins": 60}, "hp": 1, "solid": true, "low": true, "furn": true, "one": true},
	"sunduk": {"name": "Сундук: ещё 500 монет в тайник", "cost": {"coins": 60}, "hp": 4, "solid": true, "low": true, "furn": true},
	"divan": {"name": "Бордовый диван", "cost": {"coins": 45}, "hp": 2, "solid": true, "low": true},
	"divan_blue": {"name": "Бирюзовый диван", "cost": {"coins": 45}, "hp": 2, "solid": true, "low": true},
	"plant": {"name": "Цветок", "cost": {"coins": 15}, "hp": 1, "solid": true, "low": true},
	"lantern": {"name": "Напольный фонарь", "cost": {"coins": 20}, "hp": 1, "solid": true, "low": true},
	"widen": {"name": "Раздвинуть стену", "cost": {}, "hp": 1},
	"grade": {"name": "Улучшить комнату", "cost": {}, "hp": 1},
	"annex": {"name": "Своя комната", "cost": {}, "hp": 1},
	"cushion": {"name": "Подушка", "cost": {"coins": 10}, "hp": 1, "low": true},
	"urn": {"name": "Кувшин", "cost": {"coins": 25}, "hp": 1, "solid": true, "low": true},
	"hay": {"name": "Сено", "cost": {"wood": 1}, "hp": 1, "solid": true, "low": true},
	"crate": {"name": "Ящики", "cost": {"wood": 2}, "hp": 2, "solid": true, "low": true},
	"bench": {"name": "Топчан", "cost": {"wood": 2}, "hp": 1, "solid": true, "low": true},
	"tree": {"name": "Тутовник", "cost": {"coins": 8}, "hp": 3, "solid": true},
	"pot": {"name": "Цветок в горшке", "cost": {"clay": 1}, "hp": 1, "solid": true, "low": true},
}
const BASE_FLOORS := {
	"planks": {"name": "Дощатый пол", "cost": {"wood": 1}},
	"soil": {"name": "Земля", "cost": {}},
	"stonepath": {"name": "Каменная дорожка", "cost": {"stone": 1}},
	"tiles": {"name": "Кирпичный пол", "cost": {"brick": 1}},
	"rug": {"name": "Ковёр", "cost": {"coins": 6}},
}
# готовые части: список [вид, x, y] от левого верхнего угла; floor — чем выстлать внутри
const KITS := {
	"room": {"name": "Кладовая 5 на 4", "w": 5, "h": 4, "wall": "clay_wall", "door": 2, "windows": [], "floor": "planks", "more": []},
	"shop": {"name": "Лавка 7 на 5", "w": 7, "h": 5, "wall": "clay_wall", "door": 3, "windows": [1, 5], "floor": "planks", "more": [["counter", 1, 2], ["counter", 2, 2], ["counter", 4, 2], ["counter", 5, 2]]},
	"house": {"name": "Большая лавка 9 на 6", "w": 9, "h": 6, "wall": "brick_wall", "door": 4, "windows": [2, 6], "floor": "tiles", "more": [["shelf", 1, 1], ["shelf", 2, 1], ["shelf", 6, 1], ["shelf", 7, 1], ["counter", 2, 3], ["counter", 6, 3]]},
	"hall": {"name": "Торговый дом 13 на 8", "w": 13, "h": 8, "wall": "stone_wall", "door": 6, "windows": [2, 4, 8, 10], "floor": "tiles", "rug": [5, 2, 3, 5], "more": [["shelf", 1, 1], ["shelf", 2, 1], ["shelf", 3, 1], ["shelf", 9, 1], ["shelf", 10, 1], ["shelf", 11, 1],
		["chest", 4, 1], ["chest", 8, 1], ["till", 6, 1], ["counter", 2, 3], ["counter", 3, 3], ["counter", 9, 3], ["counter", 10, 3], ["counter", 2, 5], ["counter", 10, 5], ["lantern", 4, 6], ["lantern", 8, 6], ["plant", 1, 6], ["plant", 11, 6]]},
	"store": {"name": "Склад 5 на 4", "w": 5, "h": 4, "wall": "clay_wall", "door": 2, "windows": [], "floor": "planks", "more": [["chest", 1, 1], ["chest", 2, 1], ["cellar", 3, 1]]},
	"vines": {"name": "Четыре лозы", "w": 4, "h": 1, "bare": true, "more": [["vine", 0, 0], ["vine", 1, 0], ["vine", 2, 0], ["vine", 3, 0]]},
	"yard": {"name": "Плетень 6 клеток", "w": 6, "h": 1, "row": "fence"},
	"smithy": {"name": "Кузница 5 на 5", "w": 5, "h": 5, "wall": "brick_wall", "door": 2, "windows": [], "floor": "tiles", "more": [["horn", 1, 1], ["anvil", 3, 1]]},
	"kitchen": {"name": "Кухня 6 на 5", "w": 6, "h": 5, "wall": "clay_wall", "door": 2, "windows": [4], "floor": "tiles", "more": [["tandir", 1, 1], ["kazan", 3, 1], ["larder", 4, 1]]},
	"garden": {"name": "Огород на шесть грядок", "w": 3, "h": 2, "bare": true, "more": [["bed", 0, 0], ["bed", 1, 0], ["bed", 2, 0], ["bed", 0, 1], ["bed", 1, 1], ["bed", 2, 1]]},
	"pen": {"name": "Загон 7 на 6", "w": 7, "h": 6, "wall": "fence", "gap": [3], "windows": [], "more": [["trough", 3, 1]]},
	"orchard": {"name": "Сад: топчан и кувшин с водой", "w": 3, "h": 1, "bare": true, "more": [["bench", 0, 0], ["jug", 2, 0]]},
	"field": {"name": "Поле 5 на 3: пшеница на муку", "w": 5, "h": 3, "bare": true, "more": [["arable", 0, 0], ["arable", 1, 0], ["arable", 2, 0], ["arable", 3, 0], ["arable", 4, 0], ["arable", 0, 1], ["arable", 1, 1], ["arable", 2, 1], ["arable", 3, 1], ["arable", 4, 1], ["arable", 0, 2], ["arable", 1, 2], ["arable", 2, 2], ["arable", 3, 2], ["arable", 4, 2]]},
	"pond": {"name": "Хауз 4 на 3: сам поит грядки вокруг", "w": 4, "h": 3, "bare": true, "more": [["water", 0, 0], ["water", 1, 0], ["water", 2, 0], ["water", 3, 0], ["water", 0, 1], ["water", 1, 1], ["water", 2, 1], ["water", 3, 1], ["water", 0, 2], ["water", 1, 2], ["water", 2, 2], ["water", 3, 2]]},
	"byre": {"name": "Хлев 9 на 7", "w": 9, "h": 7, "wall": "fence", "gap": [4], "windows": [], "more": [["byre", 4, 1]]},
	"hands": {"name": "Дом работника: поливает и собирает урожай, 5 монет в день", "w": 5, "h": 4, "wall": "clay_wall", "door": 2, "windows": [], "floor": "planks", "more": [["cot", 1, 1]]},
}
const RES := {"wood": "дерево", "clay": "глина", "brick": "кирпич", "stone": "камень", "iron": "железо", "coins": "монеты",
	"ore": "железная руда", "grit": "дроблёная руда", "pure": "чистая руда", "ore_cu": "медная руда", "grit_cu": "дроблёная медная руда", "pure_cu": "чистая медная руда", "copper": "медь", "coal": "древесный уголь"}
const TINT := {"wood": Color("b98048"), "clay": Color("c98a5a"), "brick": Color("d88850"), "stone": Color("a8b0bc"), "iron": Color("c8d4e4"), "coins": Color("f4d03f"),
	"ore": Color("b8643c"), "grit": Color("a05a40"), "pure": Color("6c6474"), "ore_cu": Color("4fa88a"), "grit_cu": Color("5a9a80"), "pure_cu": Color("3f7f78"), "copper": Color("e08a50"), "coal": Color("4a4450")}

static var cache := {}


# из чего сложена готовая часть: клетки стен, двери, окна и начинка
static func kit_cells(id: String) -> Array:
	var k: Dictionary = KITS[id]
	var out := []
	for y in int(k["h"]):
		for x in int(k["w"]):
			if k.has("row"):
				out.append([k["row"], x, y])
				continue
			if k.get("bare", false):
				continue
			var edge: bool = x == 0 or y == 0 or x == int(k["w"]) - 1 or y == int(k["h"]) - 1
			if not edge:
				continue
			if y == int(k["h"]) - 1 and x in k.get("gap", []):
				continue
			var what: String = k["wall"]
			if y == int(k["h"]) - 1 and x == int(k.get("door", -1)):
				what = "door"
			elif y == int(k["h"]) - 1 and x in k["windows"]:
				what = "window"
			out.append([what, x, y])
	for m in k.get("more", []):
		out.append(m.duplicate())
	return out


static func kit_floor(id: String) -> Array:
	var k: Dictionary = KITS[id]
	var out := []
	if k.has("floor"):
		for y in range(1, int(k["h"])):
			for x in range(1, int(k["w"]) - 1):
				if y < int(k["h"]) - 1 or x == int(k["door"]):
					var r: Array = k.get("rug", [0, 0, 0, 0])
					out.append(["rug" if Rect2i(r[0], r[1], r[2], r[3]).has_point(Vector2i(x, y)) else k["floor"], x, y])
	return out


static func price(id: String) -> Dictionary:
	if LIST.has(id):
		return LIST[id]["cost"]
	if FLOORS.has(id):
		return FLOORS[id]["cost"]
	var sum := {}
	for c in kit_cells(id):
		_add(sum, LIST[c[0]]["cost"])
	for c in kit_floor(id):
		_add(sum, FLOORS[c[0]]["cost"])
	return sum


static func _add(sum: Dictionary, more: Dictionary) -> void:
	for r in more:
		sum[r] = int(sum.get(r, 0)) + int(more[r])


static func name_of(id: String) -> String:
	return (LIST[id] if LIST.has(id) else (FLOORS[id] if FLOORS.has(id) else KITS[id]))["name"]


# ---------- картинки ----------

# эти вещи нарисованы в pix.gd: в стройке, на верстаке и призраком показываем ту же картинку
const PICS := {"sunduk": ["f_sunduk", 0], "tahta": ["f_tahta", 0], "dastarkhan": ["f_dastarkhan", 0], "divan": ["divan", 0], "divan_blue": ["divan", 4], "plant": ["plant", 0],
	"lantern": ["lantern", 0], "cushion": ["cushion", 0], "urn": ["urn", 0], "jug": ["urn", 0],
	"sprinkler": ["fm_sprinkler", 0], "scarecrow": ["fm_scarecrow", 0], "gate": ["fm_gate", 0], "bush": ["fm_bush", 0]}


static func tex(name: String) -> Texture2D:
	if PICS.has(name):
		if not cache.has(name):
			cache[name] = load("res://pix.gd").tex(PICS[name][0], PICS[name][1])
		return cache[name]
	if not cache.has(name):
		cache[name] = ImageTexture.create_from_image(_make(name))
	return cache[name]


static func spr(c: CanvasItem, name: String, foot: Vector2, mod := Color.WHITE, k := K) -> void:
	var t := tex(name)
	var s: Vector2 = t.get_size() * k
	c.draw_texture_rect(t, Rect2((foot - Vector2(s.x * 0.5, s.y)).round(), s), false, mod)


# своя комната: пустой прямоугольник в глине и кирка
static func _annex() -> Image:
	var i := Image.create(44, 34, false, Image.FORMAT_RGBA8)
	i.fill(Color("5a3a2a"))
	for n in 40:
		i.fill_rect(Rect2i(hash(n * 7) % 42, hash(n * 13 + 1) % 32, 2, 1), Color("74503a"))
	i.fill_rect(Rect2i(6, 6, 32, 22), Color("2a1a16"))
	i.fill_rect(Rect2i(8, 9, 28, 17), Color("a8703e"))
	for y in [13, 18, 23]:
		i.fill_rect(Rect2i(8, y, 28, 1), Color("7e5029"))
	for q: Vector2i in [Vector2i(3, 3), Vector2i(35, 3), Vector2i(3, 25), Vector2i(35, 25)]:
		i.fill_rect(Rect2i(q, Vector2i(6, 6)), Color("ffe08a"))
		i.fill_rect(Rect2i(q + Vector2i(1, 1), Vector2i(4, 4)), Color("2a1a16"))
	return i


# стена отъезжает: комната, полоса и стрелка наружу
static func _widen() -> Image:
	var i := _annex()
	i.fill_rect(Rect2i(26, 9, 10, 17), Color("9fe08a"))
	for k in 6:
		i.fill_rect(Rect2i(30 + k, 12 + k, 1, 11 - k * 2), Color("1f3a24"))
	return i


# комната со звёздами ступеней
static func _grade() -> Image:
	var i := _annex()
	i.fill_rect(Rect2i(8, 6, 28, 7), Color("1f6f78"))
	for k in 3:
		var x := 13 + k * 9
		i.fill_rect(Rect2i(x - 3, 18, 7, 1), Color("ffe08a"))
		i.fill_rect(Rect2i(x, 15, 1, 7), Color("ffe08a"))
		i.fill_rect(Rect2i(x - 1, 17, 3, 3), Color("fff4d8"))
		i.fill_rect(Rect2i(9 + k * 9, 8, 5, 3), Color("f4e6c0"))
	return i


static func _make(name: String) -> Image:
	var bits := name.split(":")
	if Furnish.LIST.get(bits[0], {}).has("rug"):
		return Furnish.Art.carpet(bits[0], Vector2i(int(Furnish.LIST[bits[0]]["rug"][0]) * 32 - 12, int(Furnish.LIST[bits[0]]["rug"][1]) * 32 - 8)).get_image()
	match bits[0]:
		"annex": return _annex()
		"widen": return _widen()
		"grade": return _grade()
		"raw": return _raw()
		"shell": return _shell()
		"cap": return _cap(bits[1])
		"face": return _face(bits[1])
		"door": return _door(bits[1] == "open")
		"window": return _window()
		"roof": return _roof()
		"floor": return _floor(bits[1])
		"bed", "arable": return Stead.soil(true)
		"sprinkler": return load("res://farm_art.gd").sprinkler()
		"scarecrow": return load("res://farm_art.gd").scarecrow()
		"vine": return LandArt._vine(3)
		"byre": return Stead._trough()
		"cot": return LandArt._cot()
		"water": return LandArt.pool()
		"rubble": return F.rim(_rubble())
	return F.rim(_thing(bits[0]))


const CLAY := Color("c9925f")
const BRICK := Color("c9793f")
const STONE := Color("98a0ac")


static func _base(kind: String) -> Color:
	return {"clay_wall": CLAY, "wood_wall": F.WOOD, "brick_wall": BRICK, "stone_wall": STONE}.get(kind, CLAY)


# голая кладка стройки
static func _raw() -> Image:
	var i := F.blank(128, 92)
	F.box(i, 0, 0, 128, 92, F.tone(BRICK, -0.36))
	for y in range(0, 92, 5):
		for x in range(-10, 128, 10):
			var t := F.tone(BRICK, (F.h(x, y, 3) - 0.5) * 0.26 - 0.04)
			var at := x + (y / 5 % 2) * 5
			F.box(i, maxi(0, at), y, 9 + mini(0, at), 4, t)
			F.box(i, maxi(0, at), y, 9 + mini(0, at), 1, F.tone(t, 0.14))
	for s in 2:           # проёмы под окна
		F.box(i, 26 + s * 58, 40, 18, 22, F.INK)
		F.box(i, 24 + s * 58, 37, 22, 4, F.BEAM)
	return i


# что видно за недостроенной стеной: балки и пустота
static func _shell() -> Image:
	var i := F.blank(128, 92)
	for y in 92:
		F.box(i, 0, y, 128, 1, F.tone(Color("4a3528"), -0.12 - 0.1 * y / 92.0))
	for x in range(6, 128, 19):
		F.box(i, x, 4, 4, 88, F.tone(F.WOOD, -0.34))
		F.box(i, x, 4, 1, 88, F.tone(F.WOOD, -0.1))
	F.box(i, 0, 4, 128, 5, F.tone(F.WOOD, -0.22))
	F.box(i, 0, 48, 128, 4, F.tone(F.WOOD, -0.28))
	return i


# верх стены
static func _cap(kind: String) -> Image:
	var i := F.blank(32, 32)
	var c := _base(kind)
	F.box(i, 0, 0, 32, 32, F.tone(c, 0.12))
	for y in 32:
		for x in 32:
			var n := F.h(x / 3, y / 2, 7)
			F.px(i, x, y, F.tone(c, 0.10 + (n - 0.5) * 0.12))
	if kind == "wood_wall":
		for x in [0, 8, 16, 24]:
			F.box(i, x, 0, 1, 32, F.tone(c, -0.18))
	elif kind in ["brick_wall", "stone_wall"]:
		for y in [0, 10, 21]:
			F.box(i, 0, y, 32, 1, F.tone(c, -0.16))
			F.box(i, (y * 7) % 32, y, 1, 11, F.tone(c, -0.16))
	F.box(i, 0, 0, 32, 1, F.tone(c, 0.3))
	F.box(i, 0, 30, 32, 2, F.tone(c, -0.12))
	return i


# лицо стены
static func _face(kind: String) -> Image:
	var i := F.blank(32, TALL)
	var c := _base(kind)
	match kind:
		"wood_wall":
			for k in 4:
				var t := F.tone(c, [-0.04, 0.05, -0.1, 0.0][k])
				F.box(i, k * 8, 0, 8, TALL, t)
				F.box(i, k * 8, 0, 1, TALL, F.tone(c, -0.3))
				F.box(i, k * 8 + 1, 0, 1, TALL, F.tone(c, 0.14))
				F.px(i, k * 8 + 4, 5, F.INK)
				F.px(i, k * 8 + 4, TALL - 8, F.INK)
				for y in range(9, TALL - 9, 7):
					F.box(i, k * 8 + 3 + (y + k) % 3, y, 1, 4, F.tone(c, -0.18))
			F.box(i, 0, 9, 32, 3, F.tone(F.BEAM, 0.05))
			F.box(i, 0, TALL - 14, 32, 3, F.tone(F.BEAM, 0.05))
		"brick_wall", "stone_wall":
			var hgt := 6 if kind == "brick_wall" else 9
			var wid := 11 if kind == "brick_wall" else 16
			F.box(i, 0, 0, 32, TALL, F.tone(c, -0.32))
			var row := 0
			for y in range(0, TALL, hgt):
				for x in range(-wid + (row % 2) * wid / 2, 32, wid):
					var t := F.tone(c, (F.h(x, y, 3) - 0.5) * 0.3)
					for v in range(y, mini(TALL, y + hgt - 1)):
						for u in range(maxi(0, x), mini(32, x + wid - 1)):
							F.px(i, u, v, t if v > y else F.tone(t, 0.16))
				row += 1
			if kind == "brick_wall":
				# пояс голубой плитки
				for k in 4:
					F.box(i, k * 8, 7, 7, 5, Color("2f8f9a") if k % 2 == 0 else Color("e8dcc0"))
		_:
			for y in TALL:
				for x in 32:
					var n := F.h(x / 2, y / 2, 5) * 0.6 + F.h(x, y, 9) * 0.4
					F.px(i, x, y, F.tone(c, (n - 0.5) * 0.14 - 0.10 * float(y) / TALL))
			for k in 7:
				var at := Vector2(F.h(k, 1, 2) * 30.0, 6 + F.h(k, 2, 2) * (TALL - 12))
				F.line(i, at, at + Vector2(3, 1), 1, F.tone(Color("e6c88a"), -0.05))      # солома в глине
			for x in [6, 22]:
				F.ell(i, x, 6, 2.4, 2.4, F.tone(F.WOOD, -0.2))
				F.ell(i, x, 5.6, 1.5, 1.5, F.tone(F.WOOD, 0.1))
	F.box(i, 0, 0, 32, 2, F.tone(c, 0.26))
	for x in 32:
		F.soft(i, x, 2, -0.25)
	F.box(i, 0, TALL - 4, 32, 4, F.tone(c, -0.28))
	return i


static func _door(open: bool) -> Image:
	var i := F.blank(32, TALL)
	F.box(i, 0, 0, 32, TALL, Color(0, 0, 0, 0))
	F.box(i, 0, 0, 4, TALL, F.BEAM)
	F.box(i, 28, 0, 4, TALL, F.BEAM)
	F.box(i, 0, 0, 32, 5, F.tone(F.BEAM, 0.1))
	F.box(i, 0, 0, 32, 1, F.tone(F.BEAM, 0.35))
	if open:
		F.box(i, 4, 5, 24, TALL - 5, Color(0.08, 0.05, 0.09, 0.55))
		F.box(i, 4, 5, 5, TALL - 5, F.tone(F.WOOD, -0.1))
		F.box(i, 8, 5, 1, TALL - 5, F.INK)
		return i
	for s in 2:
		var x := 4 + s * 12
		F.box(i, x, 5, 12, TALL - 5, F.tone(F.WOOD, 0.02 - 0.06 * s))
		F.box(i, x, 5, 1, TALL - 5, F.INK)
		F.box(i, x + 3, 9, 6, 12, F.tone(F.WOOD, -0.22))
		F.box(i, x + 4, 10, 4, 10, F.tone(F.WOOD, 0.14))
		F.box(i, x + 3, 25, 6, 13, F.tone(F.WOOD, -0.22))
		F.box(i, x + 4, 26, 4, 11, F.tone(F.WOOD, 0.14))
	F.ell(i, 14, 24, 1.6, 1.6, F.GOLD)
	F.ell(i, 18, 24, 1.6, 1.6, F.GOLD)
	return i


static func _window() -> Image:
	var i := _face("clay_wall")
	F.box(i, 6, 10, 20, 22, F.BEAM)
	F.box(i, 8, 12, 16, 18, Color("33405a"))
	F.box(i, 8, 12, 16, 5, Color("4a6078"))
	for k in 4:
		F.box(i, 10 + k * 4, 12, 1, 18, F.tone(F.WOOD, 0.1))
	for k in 3:
		F.box(i, 8, 16 + k * 5, 16, 1, F.tone(F.WOOD, 0.1))
	F.box(i, 5, 32, 22, 3, F.tone(F.WOOD, 0.2))
	return i


static func _roof() -> Image:
	var i := F.blank(32, 32)
	var c := Color("bd8a5a")
	for y in 32:
		for x in 32:
			var n := F.h(x / 2, y / 2, 21) * 0.7 + F.h(x, y, 4) * 0.3
			F.px(i, x, y, F.tone(c, (n - 0.5) * 0.12))
	for k in 5:
		var at := Vector2(F.h(k, 7, 1) * 28.0, F.h(k, 9, 1) * 30.0)
		F.line(i, at, at + Vector2(4, 1), 1, F.tone(Color("e2c488"), 0.0))
	return i


static func _floor(kind: String) -> Image:
	var i := F.blank(32, 32)
	match kind:
		"marble", "mosaic":
			return Furnish.Art.floor_tile(kind)
		"rug", "rug_b", "rug_g", "rug_s":
			return Furnish.Art.rug_tile(kind, 15).get_image()
		"planks":
			for k in 4:
				var t := F.tone(F.WOOD, [0.06, -0.03, 0.02, -0.07][k])
				F.box(i, 0, k * 8, 32, 8, t)
				F.box(i, 0, k * 8, 32, 1, F.tone(t, -0.26))
				F.box(i, (k * 13 + 5) % 32, k * 8, 1, 8, F.tone(t, -0.26))
				F.box(i, (k * 9 + 3) % 22, k * 8 + 4, 9, 1, F.tone(t, -0.1))
		"soil":      # утоптанная земля: комки и камешки
			F.box(i, 0, 0, 32, 32, Color("8a5a34"))
			for n in 90:
				F.box(i, int(F.h(n, 1, 301) * 30), int(F.h(n, 2, 302) * 31), 2 + n % 3, 1 + n % 2, F.tone(Color("8a5a34"), (F.h(n, 3, 303) - 0.5) * 0.3))
		"stonepath":
			F.box(i, 0, 0, 32, 32, Color("6e6a62"))
			for q in [[1, 1, 17, 13], [19, 1, 12, 9], [19, 11, 12, 11], [1, 15, 9, 16], [11, 15, 7, 8], [11, 24, 20, 7]]:
				var t := F.tone(Color("a8a294"), (F.h(q[0], q[1], 304) - 0.5) * 0.24)
				F.box(i, q[0], q[1], q[2], q[3], t)
				F.box(i, q[0], q[1], q[2], 2, F.tone(t, 0.2))
				F.box(i, q[0], q[1] + q[3] - 2, q[2], 2, F.tone(t, -0.18))
		"tiles":
			F.box(i, 0, 0, 32, 32, F.tone(BRICK, -0.22))
			for y in 4:
				for x in 2:
					var t := F.tone(BRICK, 0.08 + (F.h(x, y, 11) - 0.5) * 0.18)
					F.box(i, x * 16 + (y % 2) * 8 - (16 if x * 16 + (y % 2) * 8 > 24 else 0), y * 8, 15, 7, t)
					F.box(i, x * 16 + (y % 2) * 8, y * 8, 15, 7, t)
		_:
			F.box(i, 0, 0, 32, 32, Color("8e2433"))
			for k in 3:
				var g := 2 + k * 3
				for s in 2:
					F.box(i, g, g + s * (31 - g * 2), 32 - g * 2, 1, [Color("efbe75"), Color("2f8f9a"), Color("f4e6c0")][k])
					F.box(i, g + s * (31 - g * 2), g, 1, 32 - g * 2, [Color("efbe75"), Color("2f8f9a"), Color("f4e6c0")][k])
			F.ell(i, 16, 16, 4, 4, Color("efbe75"))
			F.ell(i, 16, 16, 2, 2, Color("8e2433"))
	return i


static func _rubble() -> Image:
	var i := F.blank(36, 24)
	for k in 16:
		var at := Vector2(5 + F.h(k, 3, 8) * 24.0, 10 + F.h(k, 5, 8) * 10.0)
		var c: Color = [BRICK, CLAY, F.WOOD, STONE][k % 4]
		F.box(i, int(at.x), int(at.y), 5, 3, F.tone(c, -0.05))
		F.box(i, int(at.x), int(at.y), 5, 1, F.tone(c, 0.15))
	return i


static func _thing(kind: String) -> Image:
	var made := Stead.thing(kind)
	if made == null:
		made = Furnish.Art.thing(kind)
	if made == null and Gears.LIST.has(kind):
		made = load("res://gears_art.gd").icon(kind)
	if made != null:
		return made
	match kind:
		"fence_side":        # плетень вдоль взгляда: видно верхушки кольев, прутья уходят вглубь
			var i := F.blank(12, 44)
			for y in range(6, 42):
				F.box(i, 3, y, 6, 1, F.tone(Color("b08a54"), 0.04 - 0.14 * float((y / 3) % 2)))
				F.px(i, 3 + (y / 3) % 2, y, F.tone(Color("b08a54"), 0.2))
				F.px(i, 8, y, F.tone(Color("b08a54"), -0.3))
			for k in 4:
				F.box(i, 4, 2 + k * 11, 4, 8, F.tone(F.WOOD, -0.12))
				F.box(i, 4, 2 + k * 11, 1, 8, F.tone(F.WOOD, 0.16))
				F.box(i, 4, 2 + k * 11, 4, 2, F.tone(F.WOOD, 0.3))
			return i
		"fence":
			var i := F.blank(34, 30)
			for k in 4:
				F.box(i, 2 + k * 9, 4 + k % 2, 3, 24, F.tone(F.WOOD, -0.15))
				F.box(i, 2 + k * 9, 4 + k % 2, 1, 24, F.tone(F.WOOD, 0.15))
			for k in 5:
				for x in range(1, 33):
					F.box(i, x, 9 + k * 4 + (1 if (x / 9 + k) % 2 == 0 else 0), 1, 2, F.tone(Color("b08a54"), -0.08 * (k % 2)))
			return i
		"hay":
			var i := F.blank(36, 32)
			F.ell(i, 18, 20, 16, 10, F.tone(Color("c89a3c"), -0.3))
			F.ell(i, 18, 18, 15, 10, Color("c89a3c"))
			F.ell(i, 16, 13, 10, 8, Color("dbb250"))
			for k in 46:
				var x := 4 + int(F.h(k, 3, 71) * 28.0)
				var y := 7 + int(F.h(k, 9, 72) * 19.0)
				if i.get_pixel(x, y).a > 0.0:
					F.line(i, Vector2(x, y), Vector2(x + 3 - k % 6, y - 2), 1, Color("f0d47c") if k % 3 else Color("8a6424"))
			return i
		"crate":
			var i := F.blank(34, 40)
			for q in [[3, 20, 28, 18], [6, 4, 20, 16]]:
				F.box(i, q[0], q[1], q[2], q[3], F.tone(F.WOOD, -0.4))
				F.box(i, q[0] + 1, q[1] + 1, q[2] - 2, q[3] - 2, F.tone(F.WOOD, 0.05))
				F.box(i, q[0] + 1, q[1] + 1, q[2] - 2, 2, F.tone(F.WOOD, 0.4))
				for k in range(1, 3):
					F.box(i, q[0] + 1, q[1] + k * (q[3] / 3), q[2] - 2, 1, F.tone(F.WOOD, -0.3))
				F.box(i, q[0] + 4, q[1] + 1, 3, q[3] - 2, F.tone(F.WOOD, -0.15))
				F.box(i, q[0] + q[2] - 7, q[1] + 1, 3, q[3] - 2, F.tone(F.WOOD, -0.15))
			return i
		"counter":
			var i := F.blank(34, 32)
			F.box(i, 1, 8, 32, 8, F.tone(F.WOOD, 0.16))
			F.box(i, 1, 8, 32, 1, F.tone(F.WOOD, 0.4))
			F.box(i, 1, 16, 32, 14, F.tone(F.WOOD, -0.12))
			for k in 4:
				F.box(i, 1 + k * 8, 16, 1, 14, F.tone(F.WOOD, -0.36))
			# сюзане свисает с прилавка
			F.box(i, 8, 14, 18, 11, Color("a8283c"))
			F.box(i, 8, 24, 18, 2, F.GOLD)
			F.ell(i, 17, 19, 3.4, 3.4, Color("f4e6c0"))
			F.ell(i, 17, 19, 1.8, 1.8, Color("2f8f9a"))
			return i
		"shelf":
			var i := F.blank(34, 52)
			F.box(i, 1, 1, 32, 49, F.tone(F.WOOD, -0.32))
			F.box(i, 1, 1, 3, 49, F.WOOD)
			F.box(i, 30, 1, 3, 49, F.WOOD)
			for k in 4:
				F.box(i, 1, 1 + k * 15, 32, 3, F.tone(F.WOOD, 0.14))
				F.box(i, 1, 1 + k * 15, 32, 1, F.tone(F.WOOD, 0.36))
			return i
		"till":      # низкий стол с медным блюдом для монет и счётами
			var i := F.blank(34, 32)
			F.box(i, 2, 10, 30, 7, F.tone(F.WOOD, 0.1))
			F.box(i, 2, 10, 30, 1, F.tone(F.WOOD, 0.4))
			F.box(i, 3, 17, 28, 12, F.tone(F.WOOD, -0.22))
			F.box(i, 12, 19, 10, 7, Color("1f6f78"))
			F.box(i, 16, 21, 2, 3, F.GOLD)
			F.ell(i, 14, 11, 10, 3.4, Color("8a4a24"))
			F.ell(i, 14, 10.4, 9, 2.6, Color("d88850"))
			F.box(i, 25, 5, 6, 8, F.tone(F.WOOD, -0.3))
			for k in 3:
				F.box(i, 26, 6 + k * 2, 4, 1, [Color("a8283c"), F.GOLD, Color("2f8f9a")][k])
			return i
		"chest":
			var i := F.blank(34, 28)
			F.box(i, 3, 9, 28, 17, F.tone(F.WOOD, -0.08))
			F.ell(i, 17, 9, 14, 6, F.tone(F.WOOD, 0.12))
			F.box(i, 3, 13, 28, 1, F.INK)
			for x in [6, 25]:
				F.box(i, x, 5, 3, 21, Color("7d8794"))
				F.box(i, x, 5, 1, 21, Color("b8c4d0"))
			F.box(i, 14, 11, 6, 7, F.GOLD)
			F.box(i, 16, 14, 2, 3, F.INK)
			return i
		"sign":
			var i := F.blank(34, 40)
			F.box(i, 15, 14, 4, 25, F.tone(F.WOOD, -0.18))
			F.box(i, 2, 3, 30, 15, F.tone(F.WOOD, 0.08))
			F.box(i, 2, 3, 30, 1, F.tone(F.WOOD, 0.38))
			F.box(i, 4, 5, 26, 11, Color("1f6f78"))
			F.ell(i, 17, 10, 4.4, 4.2, F.GOLD)
			F.ell(i, 17, 10, 2.8, 2.6, Color("1f6f78"))
			F.box(i, 7, 9, 4, 2, F.GOLD)
			F.box(i, 23, 9, 4, 2, F.GOLD)
			return i
		"lamp":
			var i := F.blank(22, 50)
			F.box(i, 9, 14, 4, 34, F.tone(F.WOOD, -0.25))
			F.box(i, 6, 45, 10, 4, F.tone(F.WOOD, -0.1))
			F.box(i, 5, 3, 12, 13, Color("5a4a3c"))
			F.box(i, 7, 5, 8, 9, Color("ffd27a"))
			F.box(i, 9, 7, 4, 6, Color("fff4c8"))
			F.box(i, 7, 1, 8, 2, Color("5a4a3c"))
			return i
		"kennel":
			var i := F.blank(36, 34)
			F.box(i, 5, 13, 26, 19, F.tone(F.WOOD, -0.04))
			for y in [17, 22, 27]:
				F.box(i, 5, y, 26, 1, F.tone(F.WOOD, -0.26))
			for k in 11:
				F.box(i, 17 - k * 16 / 10 - 2, 3 + k, k * 32 / 10 + 5, 1, F.tone(BRICK, 0.05 * (k % 3)))
			F.ell(i, 18, 25, 6.4, 7.5, F.INK)
			F.box(i, 11, 26, 14, 6, F.INK)
			return i
		"stable":
			var i := F.blank(64, 58)
			for x in [3, 58]:
				F.box(i, x, 14, 4, 42, F.tone(F.WOOD, -0.2))
				F.box(i, x, 14, 1, 42, F.tone(F.WOOD, 0.12))
			for k in 12:
				F.box(i, 1, 3 + k, 62, 1, F.tone(Color("d0a858"), 0.12 - 0.03 * k + 0.05 * (k % 2)))
			for x in range(2, 62, 4):
				F.box(i, x, 14, 2, 3 + (x / 4) % 3, Color("c09a4c"))
			F.box(i, 36, 42, 20, 9, F.tone(F.WOOD, -0.1))
			F.ell(i, 46, 42, 9, 3.4, Color("d8c060"))
			return i
		"cellar":
			var i := F.blank(38, 32)
			F.box(i, 2, 4, 34, 26, F.tone(STONE, -0.1))
			F.box(i, 2, 4, 34, 2, F.tone(STONE, 0.24))
			F.box(i, 6, 8, 26, 19, Color("1a1220"))
			for k in 4:
				F.box(i, 7, 10 + k * 5, 24, 3, F.tone(STONE, -0.12 - 0.1 * (3 - k)))
			return i
		"bench":
			var i := F.blank(40, 28)
			F.box(i, 2, 8, 36, 9, Color("a8283c"))
			for k in 5:
				F.box(i, 4 + k * 7, 8, 3, 9, [Color("efbe75"), Color("2f8f9a")][k % 2])
			F.box(i, 2, 17, 36, 4, F.tone(F.WOOD, 0.08))
			for x in [4, 32]:
				F.box(i, x, 21, 4, 6, F.tone(F.WOOD, -0.2))
			return i
		"tree":
			var i := F.blank(56, 74)
			F.box(i, 25, 42, 6, 30, F.tone(F.WOOD, -0.25))
			F.box(i, 26, 42, 2, 30, F.tone(F.WOOD, 0.02))
			for k in 26:
				var a := k * 2.4
				var r := 4.0 + 17.0 * sqrt(k / 26.0)
				var at := Vector2(28 + cos(a) * r, 26 + sin(a) * r * 0.85)
				F.ell(i, at.x, at.y, 7, 6, F.tone(Color("5a9a48"), 0.14 - 0.012 * at.y))
			for k in 9:
				F.ell(i, 14 + F.h(k, 1, 4) * 30, 12 + F.h(k, 2, 4) * 28, 1.4, 1.8, Color("5a2048"))
			return i
		"pot":
			var i := F.blank(26, 34)
			F.box(i, 7, 20, 12, 12, F.tone(CLAY, -0.05))
			F.box(i, 5, 18, 16, 4, F.tone(CLAY, 0.12))
			for k in 9:
				var a := k * 2.4
				F.ell(i, 13 + cos(a) * 6.0, 12 + sin(a) * 5.0, 3.4, 3.2, F.tone(Color("4f9a50"), 0.05 * (k % 3)))
			for k in 5:
				F.ell(i, 6 + k * 3.6, 7 + (k * 5) % 8, 1.8, 1.8, [Color("f0607a"), Color("ffd76a")][k % 2])
			return i
		"poplar":
			var i := F.blank(40, 108)
			F.box(i, 17, 70, 6, 36, Color("8d8a78"))
			F.box(i, 18, 70, 2, 36, Color("c4c2ae"))
			for y in [76, 84, 95]:
				F.box(i, 18, y, 4, 1, Color("5a564a"))
			for k in 40:
				var t := k / 40.0
				var w := 11.0 * sin(clampf(t * 1.15 + 0.12, 0.0, 1.0) * PI * 0.72)
				var at := Vector2(20 + (F.h(k, 3, 6) - 0.5) * 2.0 * w, 8 + t * 68.0)
				F.ell(i, at.x, at.y, 5.5, 6.5, F.tone(Color("5f9a4a"), 0.16 - 0.26 * F.h(k, 8, 1) + (0.08 if at.x < 20 else -0.06)))
			return i
		"stump":
			var i := F.blank(24, 16)
			F.box(i, 6, 6, 12, 8, Color("8d8a78"))
			F.ell(i, 12, 6, 6, 3, Color("dcc090"))
			F.ell(i, 12, 6, 3, 1.4, Color("b08a54"))
			return i
		"clay", "dug":
			var i := F.blank(40, 24)
			# сырая глина серая, с лужицей и ломтями из-под лопаты: на лепёшку похожа быть не должна
			var grey := Color("7d7470")
			F.ell(i, 20, 14, 17, 8, F.tone(grey, -0.42))
			F.ell(i, 20, 15, 14, 6, F.tone(grey, -0.55))
			if kind == "clay":
				F.ell(i, 24, 17, 8, 2.6, Color("3f6a78"))
				F.ell(i, 25, 16, 5, 1.2, Color("6f9fac"))
				for q in [[7, 9, 9, 5], [16, 5, 10, 6], [26, 8, 8, 5], [12, 13, 7, 4]]:      # ломти с прямым срезом
					F.box(i, q[0], q[1], q[2], q[3], F.tone(grey, -0.22))
					F.box(i, q[0] + 1, q[1], q[2] - 2, q[3] - 2, F.tone(grey, 0.02))
					F.box(i, q[0] + 1, q[1], q[2] - 3, 1, F.tone(grey, 0.26))
			return i
		"rock", "ore", "ore_cu":
			var i := F.blank(38, 32)
			for q in [[13, 20, 11, 10], [26, 22, 9, 8], [19, 13, 9, 9]]:
				F.ell(i, q[0], q[1], q[2], q[3], F.tone(STONE, -0.18))
				F.ell(i, q[0] - 1, q[1] - 2, q[2] - 2, q[3] - 3, F.tone(STONE, 0.04))
				F.ell(i, q[0] - 3, q[1] - 4, q[2] * 0.4, q[3] * 0.3, F.tone(STONE, 0.22))
			if kind != "rock":
				preload("res://ore.gd").specks(i, kind == "ore_cu")
			return i
		"gravel":
			var i := F.blank(30, 14)
			for k in 9:
				F.ell(i, 4 + F.h(k, 1, 3) * 22, 5 + F.h(k, 2, 3) * 6, 2.4, 1.8, F.tone(STONE, -0.2 + 0.05 * (k % 5)))
			return i
		"kiln":
			var i := F.blank(60, 60)
			for y in range(8, 56):
				var w := int(26.0 - 13.0 * pow(1.0 - (y - 8) / 48.0, 2.0))
				for x in range(30 - w, 30 + w):
					var n := F.h((x + (y / 5 % 2) * 4) / 8, y / 5, 3)
					var edge := absf(x - 30) / float(w)
					F.px(i, x, y, F.tone(BRICK, (n - 0.5) * 0.2 - edge * edge * 0.24 - (0.2 if y % 5 == 0 else 0.0)))
			F.box(i, 23, 3, 14, 8, F.tone(BRICK, -0.2))
			F.box(i, 23, 3, 14, 2, F.tone(BRICK, 0.1))
			F.ell(i, 30, 44, 10, 11, F.INK)
			F.box(i, 20, 45, 20, 10, F.INK)
			F.ell(i, 30, 49, 7, 6, Color("e8642c"))
			F.ell(i, 30, 51, 4, 3.4, Color("ffd070"))
			return i
		"boards":
			var i := F.blank(46, 28)
			for k in 5:
				F.box(i, 2 + (k * 5) % 6, 6 + k * 4, 38, 4, F.tone(F.WOOD, 0.14 - 0.07 * (k % 3)))
				F.box(i, 2 + (k * 5) % 6, 6 + k * 4, 38, 1, F.tone(F.WOOD, 0.34))
				F.box(i, 38 + (k * 5) % 6, 6 + k * 4, 2, 4, F.tone(F.WOOD, 0.5))
			return i
		"bricks":
			var i := F.blank(42, 32)
			for y in 5:
				for x in (3 if y == 0 else 4):
					var at := Vector2i(3 + x * 9 + (y % 2) * 3 + (4 if y == 0 else 0), 4 + y * 5)
					F.box(i, at.x, at.y, 8, 4, F.tone(BRICK, 0.10 - 0.18 * F.h(x, y, 2)))
					F.box(i, at.x, at.y, 8, 1, F.tone(BRICK, 0.28))
			return i
		"ledger":
			var i := F.blank(46, 56)
			for x in [5, 37]:
				F.box(i, x, 6, 4, 48, F.tone(F.WOOD, -0.2))
				F.box(i, x, 6, 1, 48, F.tone(F.WOOD, 0.14))
			F.box(i, 2, 8, 42, 30, F.tone(F.WOOD, -0.05))
			F.box(i, 4, 10, 38, 26, Color("efe2c0"))
			for k in 4:
				F.box(i, 8, 14 + k * 5, 18 - k * 2, 2, Color("6a4a3a"))
				F.box(i, 32, 14 + k * 5, 6, 2, Color("a8283c"))
			F.box(i, 1, 5, 44, 4, F.tone(F.WOOD, 0.16))
			return i
		"cup":
			var i := F.blank(26, 30)
			F.box(i, 7, 25, 12, 3, F.tone(F.GOLD, -0.2))
			F.box(i, 11, 19, 4, 7, F.tone(F.GOLD, -0.08))
			for y in 14:
				var w := int(8.5 - 0.034 * y * y)
				F.box(i, 13 - w, 5 + y, w * 2, 1, F.tone(F.GOLD, 0.1 - 0.014 * y))
				F.box(i, 13 - w + 2, 5 + y, 2, 1, F.tone(F.GOLD, 0.45))
			F.box(i, 4, 4, 18, 2, F.tone(F.GOLD, 0.35))
			for s in [3, 21]:
				F.box(i, s, 7, 2, 7, F.tone(F.GOLD, 0.05))
			F.ell(i, 13, 11, 2.2, 2.2, Color("c8283c"))
			F.ell(i, 12.4, 10.4, 0.8, 0.8, Color("ffb0b0"))
			return i
		"guild_mark":
			# медная бляха: рука и монета
			var i := F.blank(26, 26)
			F.ell(i, 13, 13, 11, 11, Color("6a3b30"))
			F.ell(i, 13, 13, 9.6, 9.6, Color("b06a40"))
			F.box(i, 8, 12, 10, 8, Color("3a2418"))
			for k in 4:
				F.box(i, 8 + k * 3 - (1 if k == 3 else 0), 7 + absi(k - 1), 2, 7, Color("3a2418"))
			F.ell(i, 13, 15, 2.6, 2.6, F.GOLD)
			return i
		"hole":
			var i := F.blank(40, 44)
			for k in 12:
				F.ell(i, 20 + (F.h(k, 1, 7) - 0.5) * 18, 20 + (F.h(k, 2, 7) - 0.5) * 22, 7, 7, Color("171019"))
			for k in 6:
				F.box(i, 6 + k * 5, 34 + k % 3, 5, 3, F.tone(BRICK, -0.1 + 0.05 * k))
			return i
	return F.blank(8, 8)
