extends RefCounted
# Боссы-чудища: облик и движения. Кого, когда и чем ранит, решает bosses.gd, здесь только картинка (tools/blender/beasts.py).
# F2 возвращает прежних людей: тогда draw() отвечает «нет», и bosses.gd рисует по-старому.
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const KIND := {"registan": "hound"}
const BIG := {"hound": 1.0}


static func on(key: String) -> bool:
	return KIND.has(key) and Pix.Hero3D.on


static func warm(key: String) -> void:
	if KIND.has(key):
		Mob.warm(KIND[key])


# движение и кадр: [имя, кадр, по кругу]
static func pose(g, F: Dictionary, e) -> Array:
	var st: float = F["st"]
	var t: float = g.time
	if F["over"] != "" and st > 0.2:
		return ["lie", int(t * 4.0), true]
	match F["step"]:
		"cut":       # лапой, а второй удар подряд пастью; бьёт ровно на середине движения
			F["blow"] = "bite" if F.get("twice", false) else "swipe"
			var long: float = 0.42 if F.get("twice", false) else 0.55
			return [F["blow"], int(st / long * 4.0) if st < long else 5, false]
		"flash": return ["howl", int(st / 0.9 * 8.0), false]
		"aim": return ["aim", int(st * 16.0), true]
		"dash": return ["run", int(st * 22.0), true]
		"dizzy": return ["sniff" if F.get("sniffs", false) else "dizzy", int(st * (6.0 if F.get("sniffs", false) else 7.0)), true]
		"rest":
			if F.get("howls", false):
				return ["howl", 2 + int(st * 9.0) % 6, true]
			if F.get("blow", "") != "" and st < 0.3:
				return [F["blow"], 6 + int(st * 9.0), false]
	if e.moving:
		return ["walk", int(e.gait), true]
	return ["idle", int(t * 6.0), true]


static func draw(g, F: Dictionary, e) -> bool:
	if not on(F["key"]):
		return false
	var kind: String = KIND[F["key"]]
	var c: CanvasItem = g.world
	var p: Array = pose(g, F, e)
	var look := Vector2.from_angle(e.face)
	var side := absf(look.x)
	c.draw_set_transform(e.pos + Vector2(0, -4), 0.0, Vector2(1.0, lerpf(0.62, 0.42, side)))
	c.draw_circle(Vector2.ZERO, lerpf(40.0, 58.0, side), Color(0, 0, 0, 0.3))
	c.draw_circle(Vector2.ZERO, lerpf(30.0, 44.0, side), Color(0, 0, 0, 0.22))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var mod := Color(1.9, 1.5, 1.5) if e.flash > 0.0 else Color.WHITE
	if F["over"] == "":      # свет фонаря на полу
		var hot: float = 1.0 if p[0] == "howl" else 0.45
		var at: Vector2 = e.pos + look * Vector2(44, 26)
		c.draw_set_transform(at, 0.0, Vector2(1.0, 0.6))
		for k in 3:
			c.draw_circle(Vector2.ZERO, (70.0 - k * 20.0) * (0.8 + 0.5 * hot), Color(1.0, 0.72, 0.3, 0.07 * hot + 0.03))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return Mob.draw(c, kind, p[0], p[1], e.pos + Vector2(0, 4), look, mod, p[2], BIG[kind])
