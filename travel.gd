extends RefCounted
# Быстрый переход: туннель логова ведёт во все места, где вор уже бывал. M у туннеля, щелчок по месту, и он там.
# Обратно в логово ведёт любой люк, даже с пустыми руками. Место открывается, когда вор дошёл до него пешком (game.gd, places_seen).
const GREEN := Color("2f7a4a")
const GOLD := Color("ffcf4a")
const HOLES := {"deep": "oldgrave", "rune": "oldgrave", "dev": "oldgrave", "sneak:feast": "rich", "sneak:garden": "palace"}


static func open(g) -> Array:
	return g._dests()


# в каком районе нынешняя цель; "" — не привязана к месту
static func aim(g) -> String:
	if g.lvl == null:
		return ""
	var id: String = g.Goals.now(g).get("id", "")
	if id.begins_with("road:"):
		id = id.substr(5)
	if HOLES.has(id):
		return HOLES[id]
	if id.begins_with("kin:"):
		return String(g.Goals.Kin.LIST[id.substr(4)]["cell"])
	var key := id.get_slice(":", 1)
	return key if ":" in id and g.DTEXT.has(key) else ""


# открыл карту в логове: курсор сразу на месте цели, если туда уже есть ход
static func first(g) -> String:
	var at := aim(g)
	return at if at in open(g) else String(g.dest)


# выбрал место: вор сразу уходит туда
static func go(g) -> void:
	if g.mode == "lair" and g.jail == null and g.den.leaving < 0.0:
		g.den.leaving = 0.0
		g._sfx("hatch", null, -4.0)


# вор впервые дошёл до места
static func found(g, id: String) -> void:
	if id != "home" and g.lvl.key != "school":
		g._float("Открыт быстрый переход", g.hero.pos + Vector2(-90, -124), Color("9be0b0"))


# на карте в логове: зелёная рамка и люк у открытых мест, золотой ромб у цели
static func draw(g, c: CanvasItem, list: Array, sel: int, ways: Array) -> void:
	if g.mode != "lair":
		return
	var chart = load("res://chart.gd")
	var goal := aim(g)
	for i in list.size():
		var b: Rect2 = chart.box(i)
		if list[i][0] in ways:
			c.draw_rect(b.grow(-1), GREEN, false, 5.0 if i == sel else 2.5)
			var o := b.position + Vector2(15, 15)
			c.draw_circle(o, 10.0, Color("f8e8c0"))
			c.draw_circle(o, 8.0, GREEN)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(-4, -1), o + Vector2(4, -1), o + Vector2(0, 5)]), Color("f8e8c0"))
			c.draw_rect(Rect2(o + Vector2(-1.5, -5), Vector2(3, 5)), Color("f8e8c0"))
		if list[i][0] == goal:
			var o := Vector2(b.end.x - 16, b.position.y + 16)
			for k: Array in [[11.0, Color("3b3028")], [8.0, GOLD]]:
				var r: float = k[0]
				c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -r), o + Vector2(r, 0), o + Vector2(0, r), o + Vector2(-r, 0)]), k[1])


# на улице: золотая стрелка качается над самой целью, когда она уже на экране
static func mark(g, c: CanvasItem, to: Vector2) -> void:
	var o: Vector2 = (to - g.cam_view) * g.zoom + Vector2(0, -104.0 + 6.0 * sin(g.time * 4.5))
	if not Rect2(30, 60, 1220, 620).has_point(o) or g.hero.dead or g.hero.pos.distance_to(to) < 40.0:
		return
	for k: Array in [[1.0, Color(0.07, 0.05, 0.05, 0.85)], [0.68, GOLD]]:
		var r: float = k[0]
		var m := o + Vector2(0, 2)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(-17, -13) * r, m + Vector2(0, -5) * r, m + Vector2(17, -13) * r, m + Vector2(0, 16) * r]), k[1])
