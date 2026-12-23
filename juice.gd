extends RefCounted
# Сочность: искры, пыль, осколки, росчерки клинков, толчок камеры.
# Только картинка. У частиц свои случайные числа, поэтому на игру и тесты они не влияют.
const CAP := 340
const Fx := preload("res://fx.gd")
const Opt := preload("res://options.gd")
var rng := RandomNumberGenerator.new()
var low: Array = []       # пыль и осколки: лежат в сцене, под светом
var high: Array = []      # искры и вспышки: светятся сами, поверх света
var kick := Vector2.ZERO  # толчок камеры по направлению удара
var puffs: Array[ImageTexture] = []


func _init() -> void:
	rng.seed = 11
	# клубок пыли: рваный край по решётке Байера, 5 стадий
	const B := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	for f in 5:
		var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				var v := Vector2(x - 7.5, (y - 7.5) * 1.15)
				var r := v.length() + sin(v.angle() * 3.0 + f * 1.7) * 1.1
				var k := 1.0 - r / (4.6 + f * 0.75) - f * 0.10
				if k > B[(y % 4) * 4 + x % 4] / 16.0 * (0.35 + 0.17 * f):
					im.set_pixel(x, y, Color.WHITE if v.y < -1.0 or k > 0.55 else Color(0.80, 0.76, 0.78))
		puffs.append(ImageTexture.create_from_image(im))


func clear() -> void:
	low.clear()
	high.clear()
	kick = Vector2.ZERO


func r(a: float, b: float) -> float:
	return rng.randf_range(a, b)


# камера подаётся вслед удару и мягко возвращается
func bump(dir: Vector2, power: float) -> void:
	kick = (kick + dir.normalized() * power).limit_length(9.0)


# сноп искр: летят от удара, тянут за собой хвост, падают дугой
func sparks(at: Vector2, angle: float, n: int, col := Color("ffd27a"), power := 1.0) -> void:
	for k in Opt.few(n):
		if high.size() > CAP:
			return
		var a := angle + r(-1.15, 1.15) + (PI if k % 4 == 0 else 0.0)
		var life := r(0.16, 0.42)
		high.append({"k": "spark", "p": at, "v": Vector2.from_angle(a) * r(140, 430) * power + Vector2(0, -70), "t": life, "life": life, "col": Color("fff6d8") if k % 3 == 0 else col, "g": 760.0, "drag": 2.6, "w": 3.0 if k % 3 else 4.5})


# звезда в точке удара
func star(at: Vector2, size: float, col := Color("fff3c8")) -> void:
	high.append({"k": "star", "p": at, "v": Vector2.ZERO, "t": 0.13, "life": 0.13, "col": Color(col, col.a * float(Opt.v["flash"])), "g": 0.0, "drag": 0.0, "w": size, "a": r(0, TAU)})


func dust(at: Vector2, n: int, dir := Vector2.ZERO, size := 1.0, col := Color(0.80, 0.69, 0.55, 0.62)) -> void:
	for k in Opt.few(n):
		if low.size() > CAP:
			return
		var life := r(0.38, 0.72) * (0.7 + 0.3 * size)
		low.append({"k": "dust", "p": at + Vector2(r(-7, 7), r(-3, 2)), "v": dir * r(20, 75) + Vector2(r(-26, 26), r(-30, -6)), "t": life, "life": life, "col": col, "g": -14.0, "drag": 2.8, "w": r(0.8, 1.25) * size, "z": 0.0, "vz": 0.0})


# осколки и щепки: подлетают, стукаются о землю и лежат
func chips(at: Vector2, n: int, cols: Array, dir := Vector2.ZERO, power := 1.0, stay := 6.0) -> void:
	for k in Opt.few(n):
		if low.size() > CAP:
			low.pop_front()
		var life := stay * r(0.7, 1.0)
		low.append({"k": "chip", "p": at + Vector2(r(-10, 10), r(-5, 5)), "v": (dir * r(40, 150) + Vector2(r(-110, 110), r(-55, 60))) * power, "t": life, "life": life, "col": cols[k % cols.size()], "g": 0.0, "drag": 1.6, "w": r(3.0, 7.5), "z": r(12, 44), "vz": r(60, 210) * power, "a": r(0, 3)})


# катится круглое: фрукты, монеты, горшки
func roll(at: Vector2, tex: Texture2D, dir: Vector2, stay := 9.0) -> void:
	low.append({"k": "roll", "p": at, "v": dir * r(60, 170) + Vector2(r(-60, 60), r(-30, 40)), "t": stay, "life": stay, "col": Color.WHITE, "g": 0.0, "drag": 1.3, "w": 1.0, "z": r(10, 34), "vz": r(40, 130), "tex": tex, "a": r(0, TAU)})


func step(dt: float, free: Callable) -> void:
	kick *= exp(-13.0 * dt)
	if kick.length_squared() < 0.05:
		kick = Vector2.ZERO
	for list in [low, high]:
		for i in range(list.size() - 1, -1, -1):
			var p: Dictionary = list[i]
			p["t"] -= dt
			if p["t"] <= 0.0:
				list.remove_at(i)
				continue
			p["v"] *= maxf(0.0, 1.0 - dt * float(p["drag"]))
			p["v"].y += float(p["g"]) * dt
			var to: Vector2 = p["p"] + p["v"] * dt
			if p["k"] in ["chip", "roll"]:
				if float(p["z"]) > 0.0 or float(p["vz"]) > 0.0:
					p["vz"] -= 620.0 * dt
					p["z"] += float(p["vz"]) * dt
					if p["z"] <= 0.0:
						p["z"] = 0.0
						p["vz"] = -float(p["vz"]) * 0.36 if float(p["vz"]) < -70.0 else 0.0
						p["v"] *= 0.62
				elif p["k"] == "chip":
					p["v"] *= maxf(0.0, 1.0 - dt * 9.0)
				# от стены отскакивает
				if p["v"].length_squared() > 16.0 and not free.call(to):
					p["v"] *= -0.4
					to = p["p"]
				p["a"] += p["v"].x * dt * 0.09
			p["p"] = to


func draw_low(c: CanvasItem, seen: Callable) -> void:
	for p in low:
		var at: Vector2 = p["p"]
		if not seen.call(at, 40.0):
			continue
		var left: float = float(p["t"]) / float(p["life"])
		var col: Color = p["col"]
		match p["k"]:
			"dust":
				var f := clampi(int((1.0 - left) * 5.0), 0, 4)
				if Fx.sheet("puff") == null:
					var s: float = roundf(24.0 * float(p["w"]) * (0.75 + 0.6 * (1.0 - left)) / 1.5) * 1.5
					c.draw_texture_rect(puffs[f], Rect2((at / 1.5).round() * 1.5 - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(col, col.a * minf(1.0, left * 1.8)))
				else:
					var w := 40 if float(p["w"]) > 1.35 else 22
					c.draw_texture_rect_region(Fx.sheet("puff" if w == 40 else "puff_s"), Rect2(((at - Vector2(w, w) * 0.75) / 1.5).round() * 1.5, Vector2(w, w) * 1.5), Rect2(clampi(int((1.0 - left) * 8.0), 0, 7) * w, int(float(p["w"]) * 97.0) % 3 * w, w, w), Color(col, minf(1.0, col.a * 1.15)))
			"chip":
				var z: float = p["z"]
				var fade := minf(1.0, float(p["t"]) * 1.2)
				var w: float = p["w"]
				var h := w * (0.55 + 0.3 * absf(sin(float(p["a"]) * 3.0)))
				if z > 1.0:
					c.draw_rect(Rect2(at.x - w * 0.5, at.y - 1.5, w, 3), Color(0.05, 0.02, 0.08, 0.35 * fade))
				var q := ((at - Vector2(w * 0.5, z + h)) / 1.5).round() * 1.5
				c.draw_rect(Rect2(q - Vector2(1.5, 1.5), Vector2(w + 3, h + 3)), Color(0.10, 0.05, 0.10, 0.55 * fade))
				c.draw_rect(Rect2(q, Vector2(w, h)), Color(col, fade))
				c.draw_rect(Rect2(q, Vector2(w, 1.5)), Color(col.lightened(0.35), fade))
			"roll":
				var z: float = p["z"]
				var t: Texture2D = p["tex"]
				var half := t.get_size() * 0.75
				var fade := minf(1.0, float(p["t"]) * 1.2)
				c.draw_rect(Rect2(at.x - half.x * 0.8, at.y - 2, half.x * 1.6, 3), Color(0.05, 0.02, 0.08, 0.4 * fade))
				c.draw_set_transform(at - Vector2(0, z + half.y), roundf(float(p["a"]) / 0.5) * 0.5, Vector2.ONE)
				c.draw_texture_rect(t, Rect2(-half, half * 2.0), false, Color(1, 1, 1, fade))
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_high(c: CanvasItem) -> void:
	for p in high:
		var left: float = float(p["t"]) / float(p["life"])
		var col: Color = p["col"]
		var at: Vector2 = p["p"]
		if p["k"] == "spark":
			var v: Vector2 = p["v"]
			var tail := v * 0.045 * (0.4 + left)
			c.draw_line(at - tail, at, Color(col.lerp(Color("e0521e"), 1.0 - left), minf(1.0, left * 2.0)), float(p["w"]) * (0.45 + 0.55 * left))
			c.draw_rect(Rect2((at / 1.5).round() * 1.5 - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1, 0.97, 0.86, left))
		else:
			var s: float = float(p["w"]) * (1.35 - 0.35 * left)
			for k in 4:
				var d := Vector2.from_angle(float(p["a"]) + k * PI * 0.5)
				var n := d.orthogonal() * s * 0.12 * left
				var far := s if k % 2 == 0 else s * 0.6
				var hue := Color(col, left)
				c.draw_primitive(PackedVector2Array([at - n, at + d * far, at + n]), PackedColorArray([hue, hue, hue]), PackedVector2Array())
			c.draw_circle(at, s * 0.22 * left, Color(1, 1, 1, left))


# росчерк клинка: серп, острый с обоих концов, хвост тает
func slash(c: CanvasItem, p: Vector2, rad: float, from: float, to: float, wide: float, col: Color) -> void:
	var n := maxi(4, int(absf(to - from) * 9.0))
	var outer := PackedVector2Array()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for k in n + 1:
		var u := float(k) / n
		var d := Vector2.from_angle(lerpf(from, to, u)) * Vector2(1.0, 0.86)
		outer.append(p + d * rad)
		pts.append(p + d * rad)
		cols.append(Color(col, col.a * pow(u, 0.7)))
	for k in range(n - 1, 0, -1):
		var u := float(k) / n
		var d := Vector2.from_angle(lerpf(from, to, u)) * Vector2(1.0, 0.86)
		pts.append(p + d * (rad - wide * sin(pow(u, 1.5) * PI)))
		cols.append(Color(col, col.a * 0.16 * u))
	if absf(to - from) > 0.05 and wide > 0.5:
		c.draw_polygon(pts, cols)
	c.draw_polyline_colors(outer, cols.slice(0, n + 1), 3.0)
