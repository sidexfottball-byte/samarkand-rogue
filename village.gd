extends RefCounted
# Кишлак. Фишка: отара ходит с выпаса по улице во двор старосты. Пригнись среди овец — и ты овца.
# Ловушка: грабли в траве.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Tricks := preload("res://tricks.gd")
# кольцо: выпас, улица, двор старосты, улица, двор чабана, улица, выпас
const RING := [Vector2(47.5, 34.0), Vector2(47.5, 25.0), Vector2(47.5, 20.0), Vector2(53.0, 19.6), Vector2(53.0, 15.0), Vector2(53.0, 10.4), Vector2(49.0, 9.0), Vector2(53.0, 10.4), Vector2(53.0, 15.0), Vector2(53.0, 19.6),
	Vector2(32.0, 20.0), Vector2(11.5, 20.0), Vector2(11.5, 15.0), Vector2(11.5, 9.6), Vector2(11.5, 15.0), Vector2(11.5, 20.0), Vector2(47.5, 20.0), Vector2(47.5, 25.0), Vector2(47.5, 34.0), Vector2(43.0, 36.0), Vector2(52.0, 36.4)]
const PACE := 52.0
const SHEEP := 8
const GAP := 27.0


static func add(g) -> void:
	Tricks.wonder(g, "chinor", 31.5, 5.0)
	var pts := []
	for v: Vector2 in RING:
		pts.append((v + g.build_off) * TS)
	var long := 0.0
	for k in pts.size():
		long += pts[k].distance_to(pts[(k + 1) % pts.size()])
	var head := {"pts": pts, "long": long, "at": 0.0}
	for k in SHEEP:
		var p: Dictionary = g._prop("sheep", 48.0, 34.0, [], false, "deco", {"head": head, "n": k, "walk": false, "flip": false})
		p["pos"] = spot(head, k)
		p["draw"] = func(c, q): _draw_sheep(g, c, q)
	for v: Vector2 in [Vector2(50.0, 6.6), Vector2(27.0, 11.2), Vector2(38.6, 34.4), Vector2(20.4, 31.6), Vector2(14.0, 11.4)]:
		Tricks.rake(g, v.x, v.y)


static func along(head: Dictionary, d: float) -> Vector2:
	var pts: Array = head["pts"]
	d = fposmod(d, head["long"])
	for k in pts.size():
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[(k + 1) % pts.size()]
		var n := a.distance_to(b)
		if d <= n:
			return a.lerp(b, d / maxf(n, 0.01))
		d -= n
	return pts[0]


static func spot(head: Dictionary, n: int) -> Vector2:
	return along(head, float(head["at"]) - n * GAP) + Vector2([-17, 15, -4, 19, -20, 6, -10, 16][n % 8], [4, -7, 9, 0, -5, 8, -9, 3][n % 8])


static func flock(g) -> Array:
	return g.props.filter(func(p): return p["name"] == "sheep" and p.has("head"))


# вор пригнулся между овцами: рядом хотя бы две
static func covered(g) -> bool:
	if not g.hero.sneaking:
		return false
	var n := 0
	for p in flock(g):
		if p["pos"].distance_to(g.hero.pos) < 62.0:
			n += 1
	return n >= 2


static func update(g, dt: float) -> void:
	var sheep := flock(g)
	if sheep.is_empty():
		return
	var head: Dictionary = sheep[0]["head"]
	# идут и останавливаются пощипать траву
	var go := fposmod(g.time, 11.0) < 8.0
	if go:
		head["at"] = fposmod(float(head["at"]) + PACE * dt, head["long"])
	for p in sheep:
		if g.Petting.holds(g, p):
			continue
		var to := spot(head, p["n"])
		var was: Vector2 = p["pos"]
		p["pos"] = was.move_toward(to, PACE * 1.7 * dt)
		p["walk"] = was.distance_to(p["pos"]) > 0.1
		if p["walk"]:
			p["way"] = to - was
		if absf(to.x - was.x) > 3.0:
			p["flip"] = to.x < was.x
	if randf() < dt * 0.25 and g.Stage.on.is_empty():
		var p: Dictionary = sheep[randi() % sheep.size()]
		if p["pos"].distance_to(g.hero.pos) < 600.0:
			g._float("Бе-е", p["pos"] + Vector2(-14, -60), Color("efe6d0"))


static func _draw_sheep(g, c: CanvasItem, p: Dictionary) -> void:
	Pix.shadow(c, p["pos"] + Vector2(0, -2), 18.0, 0.4)
	var bob := roundf(absf(sin(g.time * 8.0 + p["n"])) * 3.0) if p["walk"] else 0.0
	var calm := "graze" if int(g.time * 0.3 + p["n"] * 0.7) % 3 else "idle"
	if Mob.draw(c, "sheep", "walk" if p["walk"] else calm, int(g.time * (11.0 if p["walk"] else 4.0)) + int(p["n"]) * 3, p["pos"], p.get("way", Vector2.RIGHT)):
		return
	Pix.spr(c, "sheep", p["pos"] - Vector2(0, bob), 3, 0 if p["walk"] else int(g.time * 0.7 + p["n"]) % 2, p["flip"])
