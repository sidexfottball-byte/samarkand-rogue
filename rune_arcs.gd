extends RefCounted
# Удар с рунами: дуга берёт цвет руны, а в её середине вспыхивает сам знак, той же толстой полосой, что и мах.
# Рун в оружии несколько — удары чередуют их по очереди; удар, на котором лёд или молния срабатывают, крупнее.
# Урон считает runes.gd, тут только вид. Друг по сети видит то же: руны его оружия едут в каждой позе (net.gd).
const Runes := preload("res://runes.gd")
const UNIT := 5.4             # точка знака на экране
const LIFE := 0.42
static var signs: Array = []


# какая руна рисует этот удар, или ""
static func which(g, turn: int) -> String:
	var ids: Array = Runes.ARMS.filter(func(id): return int(g.hero.runes.get(id, 0)) > 0)
	if ids.is_empty():
		return ""
	if not g.net.swapped and g.runes.hits % 3 == 2:
		var third: Array = ids.filter(func(id): return id in ["yashin", "muz"])
		if not third.is_empty():
			return third[g.runes.hits / 3 % third.size()]
	return ids[turn % ids.size()]


# краски дуги: край светлый, тело цвета руны, тень тёмная
static func tones(id: String, own: Array) -> Array:
	var hue: Color = Runes.LIST[id]["hue"]
	return [hue.lightened(0.62), Color(own[1]).lerp(hue, 0.72), hue.darkened(0.5).lerp(Color("2a1840"), 0.35), Color(own[3]).lerp(hue, 0.3)]


# знак впереди вора вспыхивает и рвётся вслед за дугой
static func sign(g, id: String, reach: float) -> void:
	var dir := Vector2.from_angle(g.hero.face)
	burst(g, id, g.hero.pos + Vector2(0, -36) + dir * clampf(reach * 0.9, 60.0, 130.0), dir)


static func burst(g, id: String, mid: Vector2, dir: Vector2) -> void:
	var big: bool = id in ["yashin", "muz"] and not g.net.swapped and g.runes.hits % 3 == 2
	signs.append({"id": id, "at": mid, "dir": dir, "t": 0.0, "k": UNIT * (1.5 if big else 1.0), "seed": randi() % 97})
	if signs.size() > 8:
		signs.pop_front()
	g.fx.embers(mid, 6 if big else 3, (Runes.LIST[id]["hue"] as Color).lightened(0.25), 34.0, 0.5, 20.0, dir * 40.0)


static func step(dt: float) -> void:
	for q in signs:
		q["t"] += dt
	signs = signs.filter(func(q): return q["t"] < LIFE)


# палочки знака толстой полосой по пикселю 1.5: тёмный край, цвет руны, белое нутро; к концу рвутся на куски
static func draw(c: CanvasItem) -> void:
	for q in signs:
		var u: float = q["t"] / LIFE
		var k: float = q["k"] * (1.0 + 0.35 * maxf(0.0, 1.0 - u / 0.16))
		var at: Vector2 = q["at"] + q["dir"] * 16.0 * u
		var hue: Color = Runes.LIST[q["id"]]["hue"]
		var gone := smoothstep(0.45, 1.0, u)
		for layer: Array in [[4.6, hue.darkened(0.62)], [3.0, hue], [1.1, hue.lightened(0.7)]]:
			var n := 0
			for l in Runes.LIST[q["id"]]["line"]:
				var a := Vector2(l[0] - 4, l[1] - 4.5) * k
				var b := Vector2(l[2] - 4, l[3] - 4.5) * k
				var many := maxi(2, int(a.distance_to(b) / 3.0))
				for i in many + 1:
					n += 1
					if fmod(sin(n * 12.9 + q["seed"]) * 437.5, 1.0) * 0.5 + 0.5 < gone:
						continue
					var w: float = layer[0] * (1.0 - 0.45 * gone) * (0.75 + 0.35 * sin(PI * i / float(many)))
					var p := ((at + a.lerp(b, i / float(many)) + Vector2(sin(n * 3.1), cos(n * 1.7)) * 7.0 * gone) / 1.5).round() * 1.5
					c.draw_rect(Rect2(p - Vector2(w, w), Vector2(w, w) * 2.0), layer[1])
