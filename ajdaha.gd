extends RefCounted
# Аждаха, хозяин девятого яруса: огненный змей без лап. Картинки: tools/blender/ajdaha.py.
# Голова на поднятой шее рисуется как все чудища, а тело это цепочка кусков на полу: каждый тянется за передним,
# поэтому змей сам изгибается, как ползёт. Куски лежат в g.props, чтобы вор заходил и перед ними, и за ними.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const K := 1.5                       # точка картинки в точках пола, как у mob3d.gd
const NECK := 34.0 * 1.75 * K        # от места головы до первого куска
const GIRTH := [11.0, 10.4, 9.4, 8.0, 6.4, 4.8, 3.4]      # те же толщины, что в ajdaha.py
const LINKS := 22
const SEG := Vector2(76, 72)
const FOOT := 20.0


# какая толщина у куска: у шеи толстый, к хвосту тоньше
static func girth(i: int) -> int:
	var u := float(i) / (LINKS - 1)
	return clampi(int(pow(u, 1.5) * GIRTH.size()), 0, GIRTH.size() - 1)


static func gap(i: int) -> float:
	return GIRTH[girth(i)] * 1.75 * K * 1.05


static func setup(g, e) -> void:
	Mob.warm("ajdaha")
	Mob.warm("ajseg")
	var j: Dictionary = e.job
	var back := Vector2.from_angle(e.face + PI)
	var at: Vector2 = root(e)
	j["chain"] = []
	for i in LINKS + 1:
		j["chain"].append(at)
		at += back * gap(mini(i, LINKS - 1))
	j["parts"] = []
	for i in LINKS + 1:
		var p: Dictionary = g._prop("ajseg", 0.0, 0.0, [], false, "deco", {"seg": i})
		p["pos"] = j["chain"][i]
		p["draw"] = func(c, q): _draw_part(g, c, e, q)
		j["parts"].append(p)


static func clear(g, e) -> void:
	for p in e.job.get("parts", []):
		g.props.erase(p)
	e.job["parts"] = []


# где кончается шея: картинка снята с пяти сторон, и тело крепится к той, что видна
static func root(e) -> Vector2:
	var a: float = snappedf(e.face, PI / 4.0)
	return e.pos - Vector2(cos(a), sin(a) * 0.42) * NECK


# тело тянется за головой, как верёвка
static func follow(e, dt: float) -> void:
	var chain: Array = e.job["chain"]
	chain[0] = (chain[0] as Vector2).lerp(root(e), 1.0 - exp(-14.0 * dt))
	for i in range(1, chain.size()):
		var lead: Vector2 = chain[i - 1]
		var d: Vector2 = chain[i] - lead
		var far := gap(i - 1)
		if d.length() < 0.01:
			d = Vector2(0, 1)
		# не складывается пополам: слишком острый угол распрямляется
		if i > 1:
			var was: Vector2 = lead - (chain[i - 2] as Vector2)
			var bend := angle_difference(was.angle(), d.angle())
			if absf(bend) > 0.6:
				d = Vector2.from_angle(was.angle() + clampf(bend, -0.6, 0.6)) * far
		chain[i] = lead + d.normalized() * far
	for i in e.job["parts"].size():
		e.job["parts"][i]["pos"] = chain[i]


static func _draw_part(g, c: CanvasItem, e, p: Dictionary) -> void:
	var i: int = p["seg"]
	var chain: Array = e.job["chain"]
	var at: Vector2 = chain[i]
	var fore: Vector2 = chain[i - 1] if i > 0 else root(e) + Vector2.from_angle(e.face) * 20.0
	var aft: Vector2 = chain[mini(i + 1, chain.size() - 1)]
	var d := fore - aft
	var tail: bool = i == chain.size() - 1
	var t: Texture2D = Mob.strip("ajseg", "tip" if tail else "b%d" % girth(i))
	if t == null:
		return
	# в полосе поворот считается от «лицом к нам» против часовой, как у людей
	var row := posmod(int(round((PI / 2.0 - d.angle()) / (TAU / 16.0))), 16)
	var wide: float = (6.0 if tail else GIRTH[girth(i)]) * 1.75 * K
	Pix.shadow(c, at + Vector2(0, -2), wide * 1.05, 0.38)
	var tint := Color(1.7, 1.5, 1.5) if e.flash > 0.0 else Color.WHITE
	var r := Rect2((at - Vector2(SEG.x * 0.5, SEG.y - FOOT + 4.0) * K).round(), SEG * K)
	c.draw_texture_rect_region(t, r, Rect2(Vector2(0 if tail else (i % 2) * SEG.x, row * SEG.y), SEG), tint)


static func draw(g, e, act: String, n: int, loop := true) -> void:
	var c: CanvasItem = g.world
	Pix.shadow(c, e.pos + Vector2(0, -2), 40.0, 0.4)
	Mob.draw(c, "ajdaha", act, n, e.pos, Vector2.from_angle(e.face), Color(1.7, 1.5, 1.5) if e.flash > 0.0 else Color.WHITE, loop)


# огонь под чешуёй: у головы ярче, вдоль тела тлеет
static func lights(g, e, out: Array) -> void:
	var beat: float = 1.0 + 0.08 * sin(g.time * 7.0)
	var hot: float = e.job.get("heat", 0.0)
	var at: Vector2 = e.pos - g.cam_view
	out.append([Vector4(at.x, at.y - 80.0, 260.0 + 120.0 * hot, (0.95 + 0.6 * hot) * beat), Color(1.0, 0.66, 0.34, 0.0)])
	var chain: Array = e.job["chain"]
	for i in range(2, chain.size(), 5):
		var p: Vector2 = chain[i] - g.cam_view
		out.append([Vector4(p.x, p.y - 16.0, 130.0, 0.55 * beat), Color(1.0, 0.6, 0.3, 0.0)])
