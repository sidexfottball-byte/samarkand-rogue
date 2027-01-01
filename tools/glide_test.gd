extends RefCounted
# Обход угла (glide.gd): подходим к каждой вещи города прямо, с четырёх сторон, и смотрим, где вор встаёт.
#   godot --headless --fixed-fps 60 --path . -- --scn --district=city --only=glide_test
const City := preload("res://tools/city_test.gd")
const Glide := preload("res://glide.gd")
const R := 11.0
const STEP := 3.6          # 215 в секунду при 60 кадрах
const FRAMES := 60
const NEED := 110.0        # прошёл столько вперёд: вещь позади


static func run(g) -> String:
	City.g = g
	City.bad = []
	var tried := 0
	var was := 0
	var now := 0
	var spots := {}
	for p in g.props:
		if p["cols"].is_empty():
			continue
		var mid := Vector2.ZERO
		for c in p["cols"]:
			mid += p["pos"] + c[0]
		mid /= p["cols"].size()
		for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			for off: float in [-8.0, 0.0, 8.0]:
				var from: Vector2 = mid - dir * 60.0 + dir.orthogonal() * off
				var goal: Vector2 = mid + dir * 60.0 + dir.orthogonal() * off
				# считаем только подходы, где и начать, и кончить можно: за вещью есть куда пройти
				if g._blocked(from, R) or g._blocked(goal, R) or g._prop_pen(from, R) > 0.0 or g._prop_pen(goal, R) > 0.0 or g._blocked(mid + dir.orthogonal() * off, 2.0):
					continue
				tried += 1
				var a := from
				var b := from
				for k in FRAMES:
					a = g._slide(a, dir * STEP, R)
					b = Glide.hero(g, b, dir * STEP, R)
				if (a - from).dot(dir) < NEED:
					was += 1
				if (b - from).dot(dir) < NEED:
					now += 1
					spots[p["name"]] = int(spots.get(p["name"], 0)) + 1
	City._say("есть что обходить", tried > 100 and was > 20, "%d подходов, вставал %d" % [tried, was])
	City._say("встаёт намного реже", now * 2 < was, "было %d, стало %d из %d: %s" % [was, now, tried, spots])
	print("GLIDE подходов %d: раньше вставал %d, теперь %d. Где ещё: %s" % [tried, was, now, spots])
	_wall(g)
	_scene(g, "гиря", preload("res://weight.gd"), [preload("res://weight.gd").AREA], preload("res://weight.gd").HARD)
	_scene(g, "ключ", preload("res://belt.gd"), preload("res://belt.gd").AREA, preload("res://belt.gd").HARD)
	return "glide ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


# сценки «гиря» и «ключ»: свой ход (quest_kit.gd), те же вещи и свои круги. Идём на каждую с четырёх сторон
static func _scene(g, what: String, _quest, area: Array, hard: Array) -> void:
	var Kit := preload("res://quest_kit.gd")
	var off: Vector2 = g.town.cell_off("bazaar")
	var mids := []
	for c in hard:
		mids.append((Vector2(c[0], c[1]) + off) * 48.0)
	for p in g.props:
		if not p["cols"].is_empty() and Kit.inside(area, p["pos"] / 48.0 - off):
			mids.append(p["pos"] + p["cols"][0][0])
	var tried := 0
	var was := 0
	var now := 0
	for mid: Vector2 in mids:
		for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			for side: float in [-8.0, 0.0, 8.0]:
				var from: Vector2 = mid - dir * 55.0 + dir.orthogonal() * side
				var goal: Vector2 = mid + dir * 55.0 + dir.orthogonal() * side
				if [from, goal].any(func(p): return not Kit.inside(area, p / 48.0 - off) or g._blocked(p, 12.0) or g._prop_pen(p, 12.0) > 0.0 or Kit.press(hard, off, p) > 0.0):
					continue
				tried += 1
				var a := from
				var m := {"pos": from, "face": 0.0, "gait": 0.0}
				for k in 70:
					a = Kit.step(g, a, dir * 178.0 / 60.0, off, area, hard)
					Kit.walk(g, m, dir, false, 1.0 / 60.0, off, area, hard)
				if (a - from).dot(dir) < 100.0:
					was += 1
				if ((m["pos"] as Vector2) - from).dot(dir) < 100.0:
					now += 1
	City._say("%s: есть что обходить" % what, tried >= 10, "%d %d" % [tried, was])
	City._say("%s: встаёт реже" % what, now < was, "было %d, стало %d из %d" % [was, now, tried])
	print("GLIDE %s: подходов %d, раньше вставал %d, теперь %d" % [what, tried, was, now])


# упёрся в ровную стену посередине: вбок не ведёт
static func _wall(g) -> void:
	var TS := 48.0
	for ty in range(2, g.lvl.H - 2):
		for tx in range(3, g.lvl.W - 3):
			if not range(-2, 3).all(func(i): return g.lvl.is_floor(tx + i, ty) and not g.lvl.is_floor(tx + i, ty - 1)):
				continue
			var at := Vector2(tx + 0.5, ty) * TS + Vector2(0, R + 0.5)
			if g._prop_pen(at, R + 40.0) > 0.0:
				continue
			var p := at
			for k in 30:
				p = Glide.hero(g, p, Vector2.UP * STEP, R)
			City._say("вдоль стены не уводит", absf(p.x - at.x) < 0.5, "%s -> %s" % [at, p])
			return
	City._say("нашлась ровная стена", false, "")
