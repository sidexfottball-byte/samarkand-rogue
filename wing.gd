extends RefCounted
# Лавка комнатами (решение хозяина 28.12): участка с бурьяном больше нет. Сначала одна торговая комната с дверью на улицу,
# торгуют внутри неё. Её расширяют (lot["lvl"]), остальные комнаты открываются вместе с постройками (estate.gd, lot["land"]).
# Клетки участка прежние: ворота Yard.GATE снизу, 0,0 левее и выше. Здесь: где какая комната, проходы между ними и их вид.
const SIZE := Vector2i(60, 42)               # вся карта, чтобы при расширении ничего не сдвигалось
const ORG := Vector2i(16, 21)                # где на карте клетка 0,0
const SHOP := [Rect2i(8, 9, 10, 6), Rect2i(8, 9, 10, 6), Rect2i(6, 8, 14, 7), Rect2i(4, 6, 18, 9)]      # по lot["lvl"]: лоток, лавка, большая, торговый дом
# остальные комнаты тоже растут в три шага, lot["big"]: сдвигаются только дальние стены, проходы стоят на месте
const ROOMS := {
	"store": [Rect2i(25, 9, 7, 6), Rect2i(25, 8, 9, 7), Rect2i(25, 7, 11, 9)],                  # склад с погребом
	"garden": [Rect2i(-7, 5, 8, 10), Rect2i(-10, 4, 11, 11), Rect2i(-13, 4, 14, 14)],            # земледелие
	"orchard": [Rect2i(-10, -9, 13, 10), Rect2i(-11, -12, 15, 13), Rect2i(-12, -16, 18, 17)],    # деревья
	"byre": [Rect2i(11, -5, 11, 7), Rect2i(10, -7, 13, 9), Rect2i(9, -8, 15, 10)],               # животные
}
const FREE := Rect2i(-2, -1, 30, 16)        # пустой зал для проверок: деталям нужно место. В игре его не бывает
const DOOR := Rect2i(12, 15, 2, 1)
const FLOOR := {"store": {2: "planks", 3: "brick"}, "byre": {2: "planks", 3: "brick"}}      # чем выложен пол после расширения
const OPEN := ["garden", "orchard", "byre"]      # здесь светло: растениям и скотине нужно небо
# стены каждой комнаты свои; ключи как в house_plans.WALLS
const WALL := {
	"shop0": {"void": Color("0b0809"), "wall1": Color("b98a5e"), "wall2": Color("a87a52"), "mortar": Color("7a5538"), "cornice": Color("8a5a3a"), "band1": Color("8f4a34"), "band2": Color("d8b98a"), "trim": Color("9a6a40"), "niche": false, "face": "mud", "floor": "planks"},
	"shop1": {"void": Color("0b0809"), "wall1": Color("c99a6a"), "wall2": Color("b8895c"), "mortar": Color("835d3e"), "cornice": Color("a86c40"), "band1": Color("1f7f7d"), "band2": Color("ead9b0"), "trim": Color("d9a040"), "niche": true, "face": "check", "floor": "planks"},
	"shop2": {"void": Color("0b0809"), "wall1": Color("a8683f"), "wall2": Color("985c37"), "mortar": Color("6a3d26"), "cornice": Color("c08a50"), "band1": Color("b8392b"), "band2": Color("f0dcb0"), "trim": Color("e0b040"), "niche": true, "face": "girih", "floor": "planks"},
	"shop3": {"void": Color("090a12"), "wall1": Color("dccdae"), "wall2": Color("cfbf9f"), "mortar": Color("9c8c70"), "cornice": Color("e6d8b4"), "band1": Color("1d5fa8"), "band2": Color("2fb0c0"), "trim": Color("e6b422"), "niche": true, "face": "girih", "floor": "tile"},
	"store": {"void": Color("0b0809"), "wall1": Color("8f7c6c"), "wall2": Color("7d6b5e"), "mortar": Color("4c3f3a"), "cornice": Color("6e5444"), "band1": Color("5a4638"), "band2": Color("a08a70"), "trim": Color("7a5a40"), "niche": false, "face": "mud", "floor": "clay"},
	"garden": {"void": Color("0b0809"), "wall1": Color("c8a274"), "wall2": Color("b58f62"), "mortar": Color("7f6040"), "cornice": Color("7c8a4a"), "band1": Color("4f7a3a"), "band2": Color("d8d09a"), "trim": Color("8aa04a"), "niche": false, "face": "mud", "floor": "lush", "green": true},
	"orchard": {"void": Color("0b0809"), "wall1": Color("d2b48c"), "wall2": Color("bf9f76"), "mortar": Color("86694a"), "cornice": Color("3f7a5a"), "band1": Color("2f7f6a"), "band2": Color("e8dcb4"), "trim": Color("5aa07a"), "niche": false, "face": "mud", "floor": "grass"},
	"byre": {"void": Color("0b0809"), "wall1": Color("8a5c3a"), "wall2": Color("7a4f32"), "mortar": Color("4a2e1e"), "cornice": Color("a5703f"), "band1": Color("6a4028"), "band2": Color("c89a5a"), "trim": Color("b98048"), "niche": false, "face": "mud", "floor": "clay"},
}


static func shop(lot: Dictionary) -> Rect2i:
	return SHOP[clampi(int(lot.get("lvl", 1)), 0, 3)]


# какого размера комната сейчас: 1, 2 или 3
static func big(lot: Dictionary, id: String) -> int:
	return clampi(int(lot.get("lvl", 1)), 0, 3) if id == "shop" else clampi(int(lot.get("big", {}).get(id, 1)), 1, 3)


static func room(lot: Dictionary, id: String) -> Rect2i:
	return shop(lot) if id == "shop" else ROOMS[id][big(lot, id) - 1]


# открытые комнаты: [имя, прямоугольник]
static func list(lot: Dictionary) -> Array:
	if "free" in lot.get("land", []):
		return [["shop", FREE]]
	var out := [["shop", shop(lot)]]
	for id in ROOMS:
		if id in lot.get("land", []):
			out.append([id, room(lot, id)])
	return out


# проходы между открытыми комнатами
static func ways(lot: Dictionary) -> Array:
	var s := shop(lot)
	var on: Array = lot.get("land", [])
	var out := [DOOR]
	if "free" in on:
		return out
	if "store" in on:
		out.append(Rect2i(s.end.x, 11, room(lot, "store").position.x - s.end.x, 2))
	if "garden" in on:
		out.append(Rect2i(room(lot, "garden").end.x, 11, s.position.x - room(lot, "garden").end.x, 2))
		if "orchard" in on:
			out.append(Rect2i(-6, room(lot, "orchard").end.y, 2, room(lot, "garden").position.y - room(lot, "orchard").end.y))
	if "byre" in on:
		out.append(Rect2i(15, room(lot, "byre").end.y, 2, s.position.y - room(lot, "byre").end.y))
	return out


static func at(lot: Dictionary, c: Vector2i) -> String:
	for q in list(lot):
		if q[1].has_point(c):
			return q[0]
	for r in ways(lot):
		if r.has_point(c):
			return "way"
	return ""


# проход и клетка перед ним: туда ничего не ставят
static func clear(lot: Dictionary, c: Vector2i) -> bool:
	return ways(lot).any(func(r): return r.grow(1).has_point(c))


static func look(lot: Dictionary, id: String) -> Dictionary:
	var n := big(lot, id)
	if id == "shop":
		return WALL["shop%d" % n]
	var w: Dictionary = WALL[id]
	if n == 1:
		return w
	# второй шаг: ровная кладка с поясом изразца и нишами; третий: светлый камень, узор и золотая кромка
	w = w.duplicate()
	w["niche"] = true
	w["face"] = "check" if n == 2 else "girih"
	w["floor"] = FLOOR.get(id, {}).get(n, w["floor"])
	for q in ["wall1", "wall2", "mortar"]:
		w[q] = (w[q] as Color).lightened(0.05) if n == 2 else (w[q] as Color).lerp(Color("e6dabc") if q != "mortar" else Color("a08c6c"), 0.5)
	if n == 3:
		w["trim"] = Color("e6b422")
		w["cornice"] = (w["cornice"] as Color).lerp(Color("e6d8b4"), 0.45)
	return w


# по этому видно, что лавку расширили или открыли комнату и план пора рисовать заново
static func mark(lot: Dictionary) -> Array:
	return [int(lot.get("lvl", 1)), lot.get("land", []).duplicate(), ROOMS.keys().map(func(id): return big(lot, id))]


# ---------- план для house_plans.gd ----------

static func plan(p, lot: Dictionary) -> void:
	p.W = SIZE.x
	p.H = SIZE.y
	p.looks = []
	p.made = mark(lot)
	for q in list(lot):
		var r: Rect2i = q[1]
		var w := look(lot, q[0])
		p._room(r.position.x + ORG.x, r.position.y + ORG.y, r.size.x, r.size.y, w["floor"], p.OPEN if q[0] in OPEN else p.IN)
		p.looks.append(w)
	for r: Rect2i in ways(lot):
		p.halls.append([r.position.x + ORG.x, r.position.y + ORG.y, r.size.x, r.size.y])
	p.exit_at = Vector2(DOOR.position + ORG) + Vector2(1.0, 0.72)


# чья это стена: ближайшая комната
static func side(p, x: int, y: int) -> Dictionary:
	var best := {}
	var far := 1e9
	for k in p.looks.size():
		var r: Array = p.rooms[k]
		var dx := maxi(maxi(r[0] - x, x - (r[0] + r[2] - 1)), 0)
		var dy := maxi(maxi(r[1] - y, y - (r[1] + r[3] - 1)), 0)
		if dx * dx + dy * dy < far:
			far = dx * dx + dy * dy
			best = p.looks[k]
	return best
