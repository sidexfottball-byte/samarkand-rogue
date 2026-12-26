extends RefCounted
# Где цель: золотой ромб на карте и золотая стрелка над самой целью. Под городом ездят на вагонетке, это under.gd.
const GOLD := Color("ffcf4a")
const HOLES := {"deep": "oldgrave", "rune": "oldgrave", "dev": "oldgrave", "sneak:feast": "rich", "sneak:garden": "palace"}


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


# на карте в логове: золотой ромб у места цели
static func draw(g, c: CanvasItem, list: Array) -> void:
	if g.mode != "lair":
		return
	var chart = load("res://chart.gd")
	var goal := aim(g)
	for i in list.size():
		var b: Rect2 = chart.box(i)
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
