extends RefCounted
# Обсерватория. Загадки: три звёздных круга держат каменную дверь (places.gd),
# и «Семь разбойников» (так у нас зовут Большую Медведицу): пройди по звёздам двора вдоль линии.
# Ловушка: каменный шар катается по жёлобу в хранилище.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const Tricks := preload("res://tricks.gd")
const STARS := [Vector2(22.6, 30.4), Vector2(25.6, 28.4), Vector2(28.6, 30.4), Vector2(34.2, 31.4), Vector2(36.0, 34.8), Vector2(41.8, 34.4), Vector2(41.6, 30.0)]
const HEART := Vector2(38.6, 32.6)


static func fill(g) -> void:
	Tricks.wonder(g, "star_tower", 32.0, 3.9)
	Places._observatory(g)
	Tricks.ball(g, Vector2(52.4, 30.2), Vector2(58.6, 30.2), 4.2)
	g._prop("sphere", 24.6, 23.4, g._circ(20), false, "deco")
	Places._stash(g, 15.4, 18.6, 45)
	# траншея под новый секстант: на том берегу ящик мастера, по стене к нему натоптано
	var org := Vector2i(g.build_off)
	var far: Vector2 = g.parkour.build(g, {"box": Rect2i(18 + org.x, 20 + org.y, 28, 17)}, "n", false, 1)
	Places._chest(g, far.x, far.y, "Ящик мастера секстанта", 90, 3)
	var list := []
	for k in STARS.size():
		var p: Dictionary = g._prop("floor_star", STARS[k].x, STARS[k].y, [], false, "deco", {"k": k, "lit": false, "flat": true})
		p["draw"] = func(c, q): _draw_star(g, c, q)
		list.append(p)
	for p in list:
		p["list"] = list
	# плита в ковше: под ней чертёж
	var plate: Dictionary = g._prop("star_plate", HEART.x, HEART.y, [], false, "deco", {"list": list, "open": false, "way": 0, "last": -1, "flat": true})
	plate["draw"] = func(c, q): Pix.spr(c, "star_plate", q["pos"] + Vector2(0, 26), 3, 1 if q["open"] else 0)


static func _draw_star(g, c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	var list: Array = p["list"]
	var k: int = p["k"]
	if k + 1 < list.size():
		var to: Vector2 = list[k + 1]["pos"]
		var both: bool = p["lit"] and list[k + 1]["lit"]
		c.draw_line(at, to, Color(0.55, 0.85, 1.0, 0.75) if both else Color(0.9, 0.85, 0.6, 0.22), 5.0 if both else 3.0)
	if p["lit"]:
		c.draw_circle(at, 34.0, Color(0.5, 0.9, 1.0, 0.16 + 0.08 * sin(g.time * 5.0 + k)))
	Pix.spr(c, "floor_star", at + Vector2(0, 20), 3, 1 if p["lit"] else 0)


# наступил на соседнюю звезду — зажглась, мимо линии — всё погасло. Идти можно с любого конца
static func step(g, plate: Dictionary, k: int) -> void:
	var list: Array = plate["list"]
	var last: int = plate["last"]
	if k == last or plate["open"]:
		return
	var way: int = plate["way"]
	var start: bool = k == 0 or k == list.size() - 1
	if last < 0 or way != 0 and k != last + way:
		if last >= 0:
			for p in list:
				p["lit"] = false
			plate["last"] = -1
			plate["way"] = 0
			g._sfx("scrape", list[k]["pos"], 0.0)
		if not start:
			return
		plate["way"] = 1 if k == 0 else -1
	plate["last"] = k
	list[k]["lit"] = true
	g._sfx("pin", list[k]["pos"], 0.0)
	if list.all(func(p): return p["lit"]):
		plate["open"] = true
		g.shake = 0.4
		g._sfx("slab", plate["pos"])
		g._float("Семь разбойников!", plate["pos"] + Vector2(-90, -80), Color("9fe4ff"))
		var it: Dictionary = g.GOODS["chertej"]
		var p: Dictionary = g._prop("chertej", 0.0, 0.0, [], false, "loot", {"label": it["name"], "value": it["value"], "time": 0.6, "vanish": true, "good": "chertej"})
		p["pos"] = plate["pos"] + Vector2(0, 4)


# далеко ли вор от отрезка до следующей звезды
static func _strayed(at: Vector2, list: Array, last: int, way: int) -> bool:
	var a: Vector2 = list[last]["pos"]
	var b: Vector2 = list[clampi(last + way, 0, list.size() - 1)]["pos"]
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)) > 150.0


static func update(g, _dt: float) -> void:
	if g.hero.dead or g.hero.ride != null:
		return
	for p in g.props:
		if p["name"] != "star_plate" or p["open"]:
			continue
		var last: int = p["last"]
		if last >= 0 and _strayed(g.hero.pos, p["list"], last, int(p["way"])):
			for q in p["list"]:
				q["lit"] = false
			p["last"] = -1
			p["way"] = 0
			g._sfx("scrape", p["list"][last]["pos"], 0.0)
		for q in p["list"]:
			var off: Vector2 = g.hero.pos - q["pos"]
			if Vector2(off.x, off.y * 1.2).length() < 28.0:
				step(g, p, q["k"])
				return
