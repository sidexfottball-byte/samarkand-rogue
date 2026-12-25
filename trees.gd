extends RefCounted
# Дерево стоит на земле и не жмётся к стенам: вокруг ствола свободные клетки.
# Место тесное — сдвигаем на пару шагов, совсем некуда — дерева не будет.
const REACH := 3


# at — клетка на карте города; Vector2.INF — места нет
static func settle(g, at: Vector2) -> Vector2:
	var near := []
	for y in range(-REACH, REACH + 1):
		for x in range(-REACH, REACH + 1):
			near.append(Vector2i(x, y))
	near.sort_custom(func(a, b): return a.length_squared() < b.length_squared() or a.length_squared() == b.length_squared() and (a.y < b.y or a.y == b.y and a.x < b.x))
	var from := Vector2i(at.floor())
	var room: String = g.lvl.room_name_at(from.x, from.y)
	for wide in [2, 1]:      # сперва просторное место, потом хотя бы шаг до стены
		for d: Vector2i in near:
			var t := from + d
			if g.lvl.room_name_at(t.x, t.y) == room and _open(g, t, wide):
				var spot := at if d == Vector2i.ZERO else Vector2(t) + Vector2(0.5, 0.6)
				if _free(g, spot * g.TS):
					return spot
	return Vector2.INF


static func _open(g, t: Vector2i, wide: int) -> bool:
	for y in range(-wide, 2):
		for x in range(-wide, wide + 1):
			if not g.lvl.is_floor(t.x + x, t.y + y):
				return false
	return true


static func _free(g, p: Vector2) -> bool:
	for q in g.props:
		var gap: float = q["pos"].distance_to(p)
		if gap < (130.0 if q["name"] == "tut" else 52.0):
			return false
		for c in q["cols"]:
			if (q["pos"] + c[0]).distance_to(p) < float(c[1]) + 46.0:
				return false
	return true
