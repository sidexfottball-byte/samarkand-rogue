extends RefCounted
# Вещи сюжетных сценок (stage.gd): двери, карта звёзд, трон, занавес, крылья. Рисуются точками 1,5, как всё в городе.
# Величины v двигает сценарий шагом ["set", имя, сколько, секунд].
const TS := 48.0
const D := 1.5
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Portrait := preload("res://portrait.gd")
static var _tex := {}


static func dot(c: CanvasItem, p: Vector2, x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2((p + Vector2(x, y) * D).snapped(Vector2(D, D)), Vector2(w, h) * D), col)


# стрельчатая арка: насколько узка на высоте y от верха
static func arch(y: float, half: float, tall: float) -> float:
	return half if y >= tall else roundf(half * sqrt(maxf(0.0, 1.0 - pow(1.0 - y / tall, 1.7))))


static func draw(g, k: String, p: Vector2, v: Dictionary, t: float) -> void:
	var c: CanvasItem = g.world
	match k:
		"stardoor": _stardoor(c, p, v.get("gate", 0.0), t)
		"map": _map(g, c, p, v, t)
		"biggate": _biggate(c, p, v, t)
		"slab": _slab(c, p, v, t)
		"curtain": _curtain(c, p, v.get("curtain", 0.0), t)
		"irondoor": _irondoor(c, p, v, t)
		"sword": _sword(c, p, v, t)
		"beast": _beast(c, p, v, t)
		"motes": _motes(c, p, v, t)
		"shades": _shades(c, p, v, t)
		"teatable": _teatable(c, p, v, t)
		"bedroll": _bedroll(c, p)
		"feast1", "feast2": _feast(c, p, 0 if k == "feast1" else 1)


# ---------- обсерватория ----------

static func _stardoor(c: CanvasItem, p: Vector2, open: float, t: float) -> void:      # p — середина порога
	if open > 0.02:      # тёплый свет ложится на плиты
		for k in 5:
			var w := 27.0 + k * 9.0
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-25, 2), p + Vector2(25, 2), p + Vector2(w + 34, 58 + k * 26), p + Vector2(-w - 34, 58 + k * 26)]), Color(1.0, 0.76, 0.38, 0.055 * open))
	var H := 42
	for y in H + 3:
		var a := arch(y, 20, 18)
		dot(c, p, -a, y - H - 3, a * 2, 1, Color("1a1430"))
		if a > 2: dot(c, p, -a + 1, y - H - 3, a * 2 - 2, 1, Color("d8b04a") if y < 2 else Color("8a7ab8"))
	for y in H:
		var a := arch(y, 17, 16)
		if a < 1: continue
		var warm := Color("ffd27a").lerp(Color("c8743a"), y / float(H))
		dot(c, p, -a, y - H, a * 2, 1, Color("1a1430").lerp(warm, open))
		if open > 0.1 and y > 24:      # за дверью стол с приборами
			if y > 30: dot(c, p, -9, y - H, 15, 1, Color("5a3020"))
		var leaf := roundf(a * (1.0 - 0.82 * open))
		if leaf >= 1.0:
			for s in [-1, 1]:
				var x0 := -a if s < 0 else a - leaf
				dot(c, p, x0, y - H, leaf, 1, Color("4a4688"))
				dot(c, p, x0 if s < 0 else x0 + leaf - 1, y - H, 1, 1, Color("7a74c0"))
				if y % 11 == 9: dot(c, p, x0, y - H, leaf, 1, Color("2e2a5c"))
	if open < 0.5:
		var r := 11.0 * (1.0 - open * 2.0)
		if r > 2.0:
			for k in 24:
				var q := Vector2.from_angle(k * TAU / 24.0) * r
				dot(c, p, roundf(q.x) - 0.5, roundf(q.y) - 22, 1, 1, Color("d8b04a"))
			for k in 8:
				var q := Vector2.from_angle(k * TAU / 8.0 + 0.2) * r * 0.62
				dot(c, p, roundf(q.x) - 0.5, roundf(q.y) - 22, 1, 1, Color("bfe8f0") if int(t * 2.0 + k) % 5 else Color("ffffff"))
		dot(c, p, -0.5, -42 + 1, 1, 41, Color("1a1430"))


const STARS := [[6, 5], [11, 9], [17, 6], [22, 10], [29, 5], [33, 12], [26, 17], [15, 18], [8, 15]]

static func _sheet() -> Array:      # карта и шесть её клочков
	if _tex.has("map"):
		return _tex["map"]
	var W := 40; var H := 24
	var im := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var edge := x == 0 or y == 0 or x == W - 1 or y == H - 1
			im.set_pixel(x, y, Color("6a4a2a") if edge else (Color("f0dcae") if (x * 7 + y * 13) % 11 else Color("dcc48e")))
	for r in [4.0, 7.5, 10.5]:
		for k in 80:
			var q := Vector2(19.5, 11.5) + Vector2.from_angle(k * TAU / 80.0) * Vector2(r * 1.5, r)
			if q.y > 1 and q.y < H - 2: im.set_pixel(int(q.x), int(q.y), Color("3f6a8a"))
	for s in STARS:
		for o in [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]:
			im.set_pixel(clampi(s[0] + o[0] + 1, 1, W - 2), clampi(s[1] + o[1], 1, H - 2), Color("a8343a") if o == [0, 0] else Color("c9862e"))
	var out := []
	for n in 6:
		var q := Image.create(W, H, false, Image.FORMAT_RGBA8)
		for y in H:
			for x in W:
				var a := int((x + (1 if y / 2 % 2 else 0) + int(y / 5.0) % 2 * 2 + (3 if y > 11 else 0)) / 14.0)
				var b := 1 if y - (1 if x / 2 % 2 else 0) - int(x / 7.0) % 2 * 2 > 11 else 0
				if clampi(a, 0, 2) + b * 3 == n: q.set_pixel(x, y, im.get_pixel(x, y))
		out.append(ImageTexture.create_from_image(q))
	_tex["map"] = out
	return out


const FLUNG := [Vector2(-17, -12), Vector2(1, -21), Vector2(20, -10), Vector2(-24, 14), Vector2(3, 19), Vector2(29, 13)]

static func _map(g, c: CanvasItem, p: Vector2, v: Dictionary, t: float) -> void:
	var rip: float = v.get("rip", 0.0)
	if rip <= 0.0:
		return
	var mend: float = v.get("mend", 0.0)
	var glow: float = v.get("glow", 0.0)
	var from: Vector2 = p + Vector2(66, -108)      # из рук звездочёта
	if glow > 0.0:
		for q in 4:
			c.draw_set_transform(p, 0.0, Vector2(1.0, 0.55))
			c.draw_circle(Vector2.ZERO, 70.0 - q * 14.0, Color(0.55, 0.85, 1.0, 0.07 * glow))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var ls := _sheet()
	for n in 6:
		var u := clampf(rip * 1.5 - n * 0.09, 0.0, 1.0)
		if u <= 0.0: continue
		var land: Vector2 = p + FLUNG[n]
		var at := from.lerp(land, u) + Vector2(sin(t * 7.0 + n * 2.0) * 9.0 * sin(u * PI), -20.0 * sin(u * PI))
		var m := smoothstep(0.0, 1.0, clampf(mend * 1.6 - n * 0.1, 0.0, 1.0))
		at = at.lerp(p, m) - Vector2(0, 7.0 * sin(m * PI))
		if u > 0.96 and m <= 0.0:
			c.draw_rect(Rect2((at + Vector2(-9, 6)).snapped(Vector2(D, D)), Vector2(18, 3)), Color(0, 0, 0, 0.22))
		c.draw_texture_rect(ls[n], Rect2((at - Vector2(30, 18)).snapped(Vector2(D, D)), Vector2(60, 36)), false)
	if glow > 0.0:
		for k in STARS.size():
			var s: Array = STARS[k]
			var q := p + (Vector2(s[0] + 1, s[1]) - Vector2(20, 12)) * D
			var r := 1.0 + absf(sin(t * 3.0 + k))
			dot(c, q, -r, 0, r * 2 + 1, 1, Color(1, 1, 0.85, glow))
			dot(c, q, 0, -r, 1, r * 2 + 1, Color(1, 1, 0.85, glow))
			var up := fposmod(t * 0.5 + k * 0.37, 1.0)
			dot(c, q, 3.0 * sin(k + t), -26.0 * up, 1, 1, Color(0.7, 0.95, 1.0, glow * (1.0 - up)))


# небо над обсерваторией: круги и звёзды те же, что на карте
static func sky(c: CanvasItem, u: float, t: float) -> void:
	if u <= 0.0:
		return
	for k in 60:
		c.draw_rect(Rect2(0, k * 8, 1280, 8), Color(0.04, 0.05, 0.17, 0.93 * u * (1.0 - smoothstep(0.62, 1.0, k / 60.0))))
	for k in 130:
		var h := absi(hash(k * 7919))
		var p := Vector2(h % 1280, 46 + (h / 1280) % 360)
		var s := 4.0 if k % 9 == 0 else 2.0
		var a := (0.35 + 0.45 * absf(sin(t * (0.6 + k % 5 * 0.3) + k))) * u * (1.0 - p.y / 460.0)
		c.draw_rect(Rect2(p.snapped(Vector2(2, 2)), Vector2(s, s)), Color(0.85, 0.92, 1.0, a))
	var mid := Vector2(640, 232)
	for n in 3:
		var r: float = [54.0, 104.0, 152.0][n]
		var turn: float = t * [0.22, -0.13, 0.08][n]
		var grow := smoothstep(n * 0.18, 0.5 + n * 0.2, u)
		for k in int(r * 0.9 * grow):
			var q := mid + Vector2.from_angle(turn + k * TAU / (r * 0.9)) * r
			if k % 3: c.draw_rect(Rect2(q.snapped(Vector2(4, 4)), Vector2(4, 4)), Color(0.55, 0.82, 0.95, 0.75 * u))
		for k in 3 + n:
			var q: Vector2 = (mid + Vector2.from_angle(turn + k * TAU / (3 + n)) * r).snapped(Vector2(4, 4))
			var w := 8.0 + 4.0 * absf(sin(t * 2.0 + k + n))
			c.draw_rect(Rect2(q - Vector2(w, 0), Vector2(w * 2 + 4, 4)), Color(1.0, 0.92, 0.62, grow * u))
			c.draw_rect(Rect2(q - Vector2(0, w), Vector2(4, w * 2 + 4)), Color(1.0, 0.92, 0.62, grow * u))
			c.draw_rect(Rect2(q - Vector2(4, 4), Vector2(12, 12)), Color(1.0, 0.97, 0.85, grow * u))


# ---------- дворец ----------

static func _biggate(c: CanvasItem, p: Vector2, v: Dictionary, t: float) -> void:      # ворота во весь проход, p — середина порога
	if v.get("nogate", 0.0) > 0.0:
		return
	var open: float = v.get("big", 0.0)
	var hum: float = v.get("hum", 0.0)
	var H := 74
	if open > 0.0:      # из зала льётся свет
		for k in 6:
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-92 * open, 0), p + Vector2(92 * open, 0), p + Vector2(92 * open + 40 + k * 10, 60 + k * 24), p + Vector2(-92 * open - 40 - k * 10, 60 + k * 24)]), Color(1.0, 0.80, 0.42, 0.06 * open))
	var w := roundf(61.0 * (1.0 - 0.9 * open))
	var shake := roundf(sin(t * 50.0) * 0.6) * hum * (1.0 if open < 0.98 else 0.0)
	for s in [-1, 1]:
		var x0: float = (-61.0 if s < 0 else 61.0 - w) + shake
		dot(c, p, x0, -H, w, H, Color("241320"))
		dot(c, p, x0 + 1, -H + 1, w - 2, H - 2, Color("6e3a24"))
		for y in range(-H + 3, -2, 12):      # доски и бронзовые полосы
			dot(c, p, x0 + 1, y, w - 2, 1, Color("4a2418"))
			dot(c, p, x0 + 1, y + 1, w - 2, 1, Color("8a4e30"))
		for y in [-H + 8, -12]:
			dot(c, p, x0 + 1, y, w - 2, 4, Color("b8862e"))
			dot(c, p, x0 + 1, y, w - 2, 1, Color("f0c868"))
			for q in range(5, int(w) - 4, 8): dot(c, p, x0 + q, y + 1, 2, 2, Color("5a3414"))
		if w > 40:
			for r in [[14.0, "b8862e"], [12.0, "7a2030"], [9.0, "d8a03a"], [6.0, "1f6a6e"], [2.5, "f4d890"]]:      # круглые розетки
				for y in range(-14, 15):
					var a := floorf(sqrt(maxf(0.0, r[0] * r[0] - y * y)))
					if a > 0: dot(c, p, s * 31 + shake - a, y - 38, a * 2, 1, Color(r[1]))
			for k in 8:
				var q := (Vector2.from_angle(k * PI / 4.0) * 10.5).round()
				dot(c, p, s * 31 + shake + q.x - 1, q.y - 39, 2, 2, Color("f4d890"))
	for s in [-1, 1]:      # столбы по бокам
		dot(c, p, -64 if s < 0 else 58, -H - 6, 6, H + 7, Color("241320"))
		dot(c, p, -63 if s < 0 else 59, -H - 5, 4, H + 5, Color("d8a03a"))
		dot(c, p, -63 if s < 0 else 59, -H - 5, 1, H + 5, Color("ffe49a"))
	dot(c, p, -64, -H - 10, 128, 8, Color("241320"))
	dot(c, p, -63, -H - 9, 126, 6, Color("a8343a"))
	for x in range(-60, 60, 8):
		dot(c, p, x, -H - 8, 4, 4, Color("d8a03a"))
		dot(c, p, x + 1, -H - 7, 2, 2, Color("2fb9b0").lerp(Color("eaffff"), hum * absf(sin(t * 6.0 + x))))
	if hum > 0.0 and open < 0.5:      # свет бежит от плиты по дверям
		for k in 5:
			var r := fposmod(t * 26.0 + k * 13.0, 65.0)
			var a := hum * (1.0 - r / 65.0) * (1.0 - open * 2.0)
			for q in 28:
				var d := (Vector2.from_angle(q * TAU / 28.0) * r).round()
				if d.y > -34 and d.y < 37 and absf(d.x) < 57: dot(c, p, d.x, d.y - 38, 1, 1, Color(0.55, 1.0, 0.95, a))


static func _tablets() -> Array:      # скрижаль из четырёх кусков; вместо письма узор
	if _tex.has("slab"):
		return _tex["slab"]
	var W := 26; var H := 32
	var im := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			if (x < 2 or x > W - 3) and (y < 2 or y > H - 3): continue
			var edge := x < 1 or y < 1 or x > W - 2 or y > H - 2 or (x < 3 or x > W - 4) and (y < 3 or y > H - 4)
			im.set_pixel(x, y, Color("2a1c2c") if edge else (Color("9a8e86") if x + y < 14 else Color("847a78") if (x * 5 + y * 3) % 9 else Color("6c6266")))
	var mid := Vector2(12.5, 15.5)
	for k in 120:
		var a := k * TAU / 120.0
		for r in [7.0 + 2.6 * cos(a * 4.0), 7.0 - 2.6 * cos(a * 4.0)]:
			var q: Vector2 = mid + Vector2.from_angle(a) * Vector2(r, r * 1.2)
			im.set_pixel(int(q.x), int(q.y), Color("4fe0d0"))
	for o in [[0, 0], [1, 0], [0, 1], [-1, 0], [0, -1]]: im.set_pixel(12 + o[0], 15 + o[1], Color("fff0b0"))
	var out := []
	for n in 4:
		var q := Image.create(W, H, false, Image.FORMAT_RGBA8)
		for y in H:
			for x in W:
				var a := 1 if x + [0, 1, 2, 1, 0, -1, -2, -1][y % 8] > 12 else 0
				var b := 1 if y + [0, 1, 1, 2, 1, 0, -1, 0][x % 8] > 15 else 0
				if a + b * 2 == n: q.set_pixel(x, y, im.get_pixel(x, y))
		out.append(ImageTexture.create_from_image(q))
	_tex["slab"] = out
	return out


static func _slab(c: CanvasItem, p: Vector2, v: Dictionary, t: float) -> void:      # p — где стоит вор; куски летят к воротам
	var four: float = v.get("four", 0.0)
	var join: float = v.get("join", 0.0)
	var open: float = v.get("big", 0.0)
	if four <= 0.0 or open >= 0.6:
		return
	var goal := p + Vector2(0, -174.0)
	for n in 4:
		var u := smoothstep(0.0, 1.0, clampf(four * 1.6 - n * 0.2, 0.0, 1.0))
		if u <= 0.0: continue
		var a := t * 1.1 + n * TAU / 4.0
		var ring := goal + Vector2(cos(a) * 66.0, sin(a) * 34.0)
		var at := (p + Vector2(0, -34)).lerp(ring, u) + Vector2(0, -18.0 * sin(u * PI))
		at = at.lerp(goal, smoothstep(0.0, 1.0, join))
		for q in 3:
			c.draw_circle(at, 26.0 - q * 7.0, Color(0.4, 1.0, 0.92, 0.09 * u))
		c.draw_texture_rect(_tablets()[n], Rect2((at - Vector2(19.5, 24)).snapped(Vector2(D, D)), Vector2(39, 48)), false, Color(1, 1, 1, u * (1.0 - open / 0.6)))
	if join > 0.92:
		var f: float = (join - 0.92) / 0.08 * (1.0 - v.get("flash", 0.0))
		for q in 5:
			c.draw_circle(goal, 90.0 - q * 16.0, Color(0.75, 1.0, 0.96, 0.16 * f))


static func _feast(c: CanvasItem, p: Vector2, n: int) -> void:      # длинный низкий стол с угощением
	Pix.shadow(c, p + Vector2(0, -2), 84.0, 0.4)
	dot(c, p, -58, -21, 116, 21, Color("241320"))
	dot(c, p, -57, -20, 114, 9, Color("f4e8cc"))
	dot(c, p, -57, -20, 114, 1, Color("fffaf0"))
	for x in range(-56, 56, 6): dot(c, p, x, -13, 3, 1, Color("c0504a"))
	dot(c, p, -57, -11, 114, 10, Color("8f2436"))
	for x in range(-54, 54, 9):
		dot(c, p, x, -9, 1, 6, Color("6a1828"))
		dot(c, p, x + 4, -7, 2, 2, Color("f0c868"))
	dot(c, p, -57, -2, 114, 1, Color("e0a83c"))
	for k in 7:
		var x := -52 + k * 16
		match (k + n * 3) % 7:
			0:      # лепёшки
				for q in 2: dot(c, p, x + q, -20 - q * 2, 12, 3, Color("8a4a20")); dot(c, p, x + 1 + q, -20 - q * 2, 10, 2, Color("e8b05a")); dot(c, p, x + 4 + q, -20 - q * 2, 4, 1, Color("c8803a"))
			1:      # плов горкой
				dot(c, p, x, -18, 14, 3, Color("2f6fae")); dot(c, p, x + 1, -21, 12, 3, Color("f0c050")); dot(c, p, x + 3, -24, 8, 3, Color("f4d070")); dot(c, p, x + 5, -25, 3, 2, Color("8a4028")); dot(c, p, x + 2, -20, 2, 1, Color("e07030")); dot(c, p, x + 9, -22, 2, 1, Color("e07030"))
			2:      # чайник и пиала
				dot(c, p, x + 1, -23, 7, 7, Color("1f4a86")); dot(c, p, x + 2, -22, 5, 5, Color("3f7fc0")); dot(c, p, x + 3, -25, 3, 2, Color("f0c868")); dot(c, p, x + 8, -21, 2, 1, Color("1f4a86")); dot(c, p, x + 11, -19, 4, 3, Color("eef2ec"))
			3:      # фрукты
				dot(c, p, x, -18, 13, 3, Color("d8a03a"))
				for q in 6: dot(c, p, x + 1 + q % 4 * 3 - q / 4, -21 - q / 4 * 3, 3, 3, [Color("c0303a"), Color("e8a030"), Color("7aa040")][q % 3])
			4: dot(c, p, x + 2, -19, 5, 3, Color("eef2ec")); dot(c, p, x + 3, -19, 3, 1, Color("a8562a"))
			5:      # дыня
				dot(c, p, x, -20, 12, 4, Color("e8c04a")); dot(c, p, x + 1, -21, 10, 1, Color("f4dc80")); dot(c, p, x + 3, -20, 1, 4, Color("b8862e")); dot(c, p, x + 7, -20, 1, 4, Color("b8862e"))
			6: dot(c, p, x + 1, -26, 5, 10, Color("b8862e")); dot(c, p, x + 2, -25, 2, 8, Color("ffe49a")); dot(c, p, x + 2, -28, 3, 2, Color("b8862e")); dot(c, p, x + 9, -19, 4, 3, Color("eef2ec"))


static func _canopy(c: CanvasItem, p: Vector2) -> void:      # постель Зулмат-бека: резные столбы, полог, подушки
	Pix.shadow(c, p + Vector2(0, -4), 66.0, 0.45)
	dot(c, p, -39, -78, 78, 40, Color("241320"))      # изголовье
	dot(c, p, -37, -76, 74, 38, Color("5a1026"))
	for x in range(-35, 36, 7):
		dot(c, p, x, -74, 3, 34, Color("7a1c34"))
	for x in [-18, 0, 18]:
		for k in 5: dot(c, p, x - k, -62 + k, k * 2 + 1, 1, Color("e0a83c")); dot(c, p, x - 4 + k, -57 + k, (4 - k) * 2 + 1, 1, Color("e0a83c"))
	dot(c, p, -37, -40, 74, 40, Color("241320"))
	dot(c, p, -36, -39, 72, 14, Color("f4e8cc"))
	for x in [-31, 4]:      # подушки
		dot(c, p, x, -44, 27, 12, Color("241320"))
		dot(c, p, x + 1, -43, 25, 10, Color("e8c86a"))
		dot(c, p, x + 2, -42, 23, 2, Color("fff0b8"))
		dot(c, p, x + 1, -35, 25, 2, Color("b8862e"))
	dot(c, p, -36, -28, 72, 22, Color("1f5a66"))      # одеяло
	dot(c, p, -36, -28, 72, 3, Color("f0c868"))
	for k in 6:
		var x := -30 + k * 12
		for n in 4: dot(c, p, x - n, -19 + n, n * 2 + 1, 1, Color("d8a03a")); dot(c, p, x - 3 + n, -15 + n, (3 - n) * 2 + 1, 1, Color("d8a03a"))
	dot(c, p, -36, -7, 72, 6, Color("8a5a2c"))
	dot(c, p, -36, -7, 72, 1, Color("c08a48"))
	for s in [-1, 1]:      # столбы и подобранные занавеси
		var x := -40 if s < 0 else 35
		dot(c, p, x, -84, 5, 85, Color("241320"))
		dot(c, p, x + 1, -83, 3, 83, Color("c08a48"))
		dot(c, p, x + 1, -83, 1, 83, Color("eebc70"))
		for y in 46:
			var w := 11 - int(7.0 * sin(y / 46.0 * PI * 0.55))
			dot(c, p, x + 4 if s < 0 else x + 1 - w, -76 + y, w, 1, Color("a82840") if y % 9 > 2 else Color("8a1c34"))
		dot(c, p, x + 3 if s < 0 else x - 4, -33, 6, 3, Color("f0c868"))
	dot(c, p, -42, -89, 84, 13, Color("241320"))
	dot(c, p, -41, -88, 82, 9, Color("a82840"))
	dot(c, p, -41, -88, 82, 2, Color("f0c868"))
	for x in range(-40, 40, 8):
		dot(c, p, x, -79, 6, 3, Color("a82840"))
		dot(c, p, x + 2, -76, 2, 2, Color("f0c868"))


static func _lowtea(c: CanvasItem, p: Vector2) -> void:      # столик с чайником
	Pix.shadow(c, p + Vector2(0, -2), 30.0, 0.4)
	dot(c, p, -20, -16, 40, 8, Color("241320"))
	dot(c, p, -19, -15, 38, 5, Color("a8683a"))
	dot(c, p, -19, -15, 38, 1, Color("d99a58"))
	for x in [-18, 14]:
		dot(c, p, x, -9, 4, 9, Color("241320"))
		dot(c, p, x + 1, -9, 2, 8, Color("7a4428"))
	dot(c, p, -10, -26, 11, 12, Color("241320"))
	dot(c, p, -9, -25, 9, 10, Color("3f7fc0"))
	dot(c, p, -7, -23, 3, 3, Color("a8d0f0"))
	dot(c, p, -6, -28, 3, 3, Color("f0c868"))
	dot(c, p, 0, -23, 4, 2, Color("3f7fc0"))
	dot(c, p, 7, -19, 6, 4, Color("241320"))
	dot(c, p, 8, -19, 4, 3, Color("eef2ec"))


# ---------- Нигора и отец ----------

static func _curtain(c: CanvasItem, p: Vector2, stir: float, t: float) -> void:      # занавес у стены; stir — кто-то за ним
	var H := 70
	dot(c, p, -31, -H - 5, 62, 5, Color("241320"))
	dot(c, p, -30, -H - 4, 60, 3, Color("d8a03a"))
	dot(c, p, -30, -H - 4, 60, 1, Color("ffe49a"))
	for y in H:
		var u := y / float(H)
		for x in 28:
			var fold := sin(x * 1.05 + 0.5 * sin(u * 3.0 + t * 1.3) + stir * 1.6 * sin(t * 5.0 + u * 4.0) * u)
			var col := Color("8a1c34").lerp(Color("c23a52"), 0.5 + 0.5 * fold) if fold > -0.55 else Color("5a1026")
			if y > H - 9: col = Color("d8a03a") if (y == H - 9 or y == H - 3) else col.darkened(0.15)
			var push := roundf(stir * 5.0 * sin(t * 4.2) * u * u)
			dot(c, p, -28 + x * 2 + push, y - H, 2, 1, col)
	for k in 14: dot(c, p, -27 + k * 4 + roundf(stir * 5.0 * sin(t * 4.2)), 0, 2, 2, Color("f0c868"))


static func _irondoor(c: CanvasItem, p: Vector2, v: Dictionary, t: float) -> void:
	var jerk := v.get("rattle", 0.0) as float
	var open: float = v.get("iron", 0.0)
	var red: float = v.get("red", 0.0)
	var H := 58
	var sh := roundf(sin(t * 46.0) * 1.4) * jerk
	if red > 0.0 or open > 0.0:
		for k in 5:
			var w := 30.0 + k * 9.0
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-30, 0), p + Vector2(30, 0), p + Vector2(w + 50, 70 + k * 34), p + Vector2(-w - 50, 70 + k * 34)]), Color(1.0, 0.16, 0.22, 0.07 * red))
	for y in H + 4:
		var a := arch(y, 28, 20)
		dot(c, p, -a, y - H - 4, a * 2, 1, Color("1a1018"))
		if a > 3: dot(c, p, -a + 1, y - H - 4, a * 2 - 2, 1, Color("6a5a5e") if y % 9 else Color("4a3e44"))
	for y in H:
		var a := arch(y, 24, 18)
		if a < 1: continue
		dot(c, p, -a, y - H, a * 2, 1, Color("0c0710").lerp(Color("c01a34").lerp(Color("ff6a4a"), y / float(H)), red * (0.75 + 0.15 * sin(t * 4.0 + y * 0.2))))
		var leaf := roundf(a * (1.0 - 0.85 * open))
		for s in [-1, 1]:
			var x0 := (-a if s < 0 else a - leaf) + sh * (1 if s < 0 else -1)
			dot(c, p, x0, y - H, leaf, 1, Color("3a3a48") if y % 13 > 2 else Color("5c5c70"))
			dot(c, p, x0, y - H, 1, 1, Color("6c6c84"))
			if y % 13 == 1:
				for q in range(3, int(leaf) - 1, 6): dot(c, p, x0 + q, y - H, 2, 2, Color("9a9ab0"))
	if open < 0.3:      # цепи крест-накрест и замок
		for s in [-1, 1]:
			for k in 17:
				var q := Vector2(-22 + k * 2.75, -H + 12 + (k if s > 0 else 16 - k) * 2.35 + sin(k / 16.0 * PI) * 3.0) + Vector2(sh, absf(sh) * (k % 2))
				dot(c, p, q.x, q.y, 3, 2, Color("1a1018"))
				dot(c, p, q.x, q.y, 2 if k % 2 else 3, 1, Color("c8b06a"))
		dot(c, p, -5 + sh, -32, 10, 9, Color("1a1018"))
		dot(c, p, -4 + sh, -31, 8, 7, Color("b8862e"))
		dot(c, p, -4 + sh, -31, 8, 1, Color("f0c868"))
		dot(c, p, -1 + sh, -29, 2, 4, Color("241320"))


static func _sword(c: CanvasItem, p: Vector2, v: Dictionary, t: float) -> void:      # выронил саблю
	var u: float = v.get("sword", 0.0)
	if u <= 0.0:
		return
	var hop := absf(sin(u * PI * 1.8)) * (1.0 - u) * 14.0
	var at := p + Vector2(10.0 * u, -34.0 * (1.0 - u) * (1.0 - u) - hop)
	var a := 0.25 + (1.0 - u) * 5.0
	for k in 22:
		var q := at + Vector2.from_angle(a - k * 0.016) * (k - 6) * D * 1.25
		c.draw_rect(Rect2((q - Vector2(D, D)).snapped(Vector2(D, D)), Vector2(D * 4, D * 4)), Color("241320"))
	for k in 22:
		var q := at + Vector2.from_angle(a - k * 0.016) * (k - 6) * D * 1.25
		c.draw_rect(Rect2(q.snapped(Vector2(D, D)), Vector2(D * 2, D * 2)), Color("8a5a2e") if k < 5 else (Color("f0c868") if k < 7 else Color("dfe6f0")))
	if u >= 1.0 and fposmod(t, 2.4) < 0.2: dot(c, at, 12, 1, 2, 2, Color(1, 1, 1, 0.9))


# зверь: v.beast 0 — стоит и шатается, 1 — упал; v.ash — облик осыпается пеплом
static func _beast(c: CanvasItem, p: Vector2, v: Dictionary, t: float) -> void:
	var ash: float = v.get("ash", 0.0)
	if ash >= 1.0:
		return
	var down: bool = v.get("beast", 0.0) > 0.5
	Pix.shadow(c, p + Vector2(0, -3), 70.0 * (1.0 - ash), 0.5)
	var fell: float = v.get("fell", 0.0)      # тот же зверь, с которым только что был бой
	Mob.draw(c, "captive", "fallx" if down else "dizzyx", int(fell * 11.0) if down else int(t * 7.0), p + Vector2(0, 4), Vector2(0.7, 0.7), Color(1.0 - 0.6 * ash, 1.0 - 0.7 * ash, 1.0 - 0.6 * ash, 1.0 - ash))
	if ash > 0.0:
		for k in 90:
			var h := absi(hash(k * 5171))
			var born := (h % 100) / 140.0
			var u := (ash - born) / 0.4
			if u <= 0.0 or u >= 1.0: continue
			var q := p + Vector2((h / 100) % 230 - 115, -(h / 23000) % 120 - 4)
			q += Vector2(26.0 * u + 8.0 * sin(t * 3.0 + k), -70.0 * u)
			c.draw_rect(Rect2(q.snapped(Vector2(D, D)), Vector2(D * 2, D * 2)), Color(Color("2a2030") if k % 4 else Color("ff9a5a"), 1.0 - u))


static func _motes(c: CanvasItem, p: Vector2, v: Dictionary, t: float) -> void:      # тёплый свет над отцом и сыном
	var u: float = v.get("motes", 0.0)
	if u <= 0.0:
		return
	c.draw_set_transform(p, 0.0, Vector2(1.0, 0.5))
	for q in 5:
		c.draw_circle(Vector2.ZERO, 120.0 - q * 20.0, Color(1.0, 0.82, 0.5, 0.055 * u))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k in 22:
		var w := fposmod(t * 0.16 + k * 0.137, 1.0)
		var q := p + Vector2(sin(k * 2.4) * 74.0 + 7.0 * sin(t + k), 14.0 - 130.0 * w)
		c.draw_rect(Rect2(q.snapped(Vector2(D, D)), Vector2(D, D) * (2 if k % 3 == 0 else 1)), Color(1.0, 0.88, 0.6, u * sin(w * PI)))


# крылья Нигоры: перья от плеч, open 0..1; at — где ступни, рисуются до неё
static func wings(c: CanvasItem, at: Vector2, open: float, t: float) -> void:
	if open <= 0.0:
		return
	var beat := sin(t * 3.4) * 0.13 * open
	for q in 5:
		c.draw_circle(at + Vector2(0, -44), (104.0 - q * 18.0) * open, Color(1.0, 0.12, 0.28, 0.05))
	for s in [-1.0, 1.0]:
		var root := at + Vector2(6.0 * s, -46.0)
		for layer in 2:
			for k in 8:
				var a := lerpf(1.25, lerpf(-0.95, 0.95, k / 7.0) - beat, smoothstep(0.0, 1.0, clampf(open * 1.5 - k * 0.06, 0.0, 1.0)))
				var long := (74.0 - absf(k - 2.0) * 6.0) * (0.35 + 0.65 * open) * (1.0 if layer == 0 else 0.6)
				var dir := Vector2(cos(a) * s, sin(a))
				var side := Vector2(-dir.y, dir.x)
				var n := int(long / D)
				for m in n:
					var w := m / float(n)
					var wide := roundf((2.0 + 3.6 * sin(minf(1.0, w * 1.25) * PI * 0.8)) * (1.0 - smoothstep(0.86, 1.0, w) * 0.8))
					var q := root + dir * m * D + Vector2(0, 10.0 * w * w)
					var col := (Color("4a0a24").lerp(Color("c01c3c"), w) if layer == 0 else Color("7a1230").lerp(Color("ff7a4a"), w))
					if m == n - 1 or m % 7 == 6 and layer == 0: col = col.lightened(0.18)
					for z in range(-int(wide), int(wide) + 1):
						var e := absi(z) == int(wide)
						c.draw_rect(Rect2((q + side * z * D).snapped(Vector2(D, D)), Vector2(D, D)), Color("1c0814") if e else col)


# четыре тени за спиной: дэв, марид, змей Аждаха и четырёрукий рыцарь
static func _shades(c: CanvasItem, p: Vector2, v: Dictionary, t: float) -> void:
	var u: float = v.get("shades", 0.0)
	if u <= 0.0:
		return
	var dark := Color(0.10, 0.02, 0.07, 0.94 * u)
	var rise := (1.0 - u) * 46.0
	for k in 4:
		var at := p + Vector2([-250.0, -128.0, 128.0, 250.0][k], [44.0, 6.0, 6.0, 44.0][k]) + Vector2(0, rise)
		c.draw_set_transform(at, 0.0, Vector2(1.0, 0.4))
		for q in 4: c.draw_circle(Vector2.ZERO, 66.0 - q * 12.0, Color(0.7, 0.04, 0.14, 0.10 * u))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var eye := Color(1.0, 0.25, 0.16, u * (0.7 + 0.3 * sin(t * 5.0 + k)))
		match k:
			0:
				Mob.draw(c, "dev", "idle", int(t * 5.0), at, Vector2.DOWN, dark)
				dot(c, at, -8, -70, 4, 2, eye); dot(c, at, 5, -70, 4, 2, eye)
			1:
				Mob.draw(c, "marid", "idle", int(t * 6.0), at, Vector2.DOWN, dark)
				dot(c, at, -7, -102, 3, 2, eye); dot(c, at, 4, -102, 3, 2, eye)
			2:      # змей: кольца и поднятая шея
				for m in 34:
					var w := m / 33.0
					var q := Vector2(26.0 * sin(w * 7.0 + 0.4 * sin(t * 1.6)) * (1.0 - 0.6 * w), -4.0 - 84.0 * w * w - 8.0 * w)
					var r := lerpf(13.0, 7.0, w)
					for y in range(-int(r), int(r) + 1):
						var a := floorf(sqrt(r * r - y * y))
						dot(c, at, q.x - a, q.y + y * 0.8, a * 2, 1, dark)
				var hx := 26.0 * sin(7.0 + 0.4 * sin(t * 1.6)) * 0.4
				for y in 13: dot(c, at, hx - 11 + absf(y - 5) * 0.6, -106 + y, 22 - absf(y - 5) * 1.2, 1, dark)
				for y in 8:
					dot(c, at, hx - 10 - y * 0.6, -106 - y, 3, 1, dark); dot(c, at, hx + 7 + y * 0.6, -106 - y, 3, 1, dark)
				dot(c, at, hx - 6, -101, 3, 2, eye); dot(c, at, hx + 3, -101, 3, 2, eye)
				for q in 5:
					var w := fposmod(t * 1.3 + q * 0.2, 1.0)
					dot(c, at, hx - 1 + 5.0 * sin(q * 3.0 + t * 4.0), -93 + 16.0 * w, 2, 2, Color(1.0, 0.5 - 0.3 * w, 0.1, u * (1.0 - w)))
			3:      # рыцарь: две верхние руки с огненными мечами, в нижних щит и цепь
				dot(c, at, -11, -26, 9, 26, dark); dot(c, at, 2, -26, 9, 26, dark)
				for y in 40: dot(c, at, -13 - y * 0.16, -26 - y, 26 + y * 0.32, 1, dark)
				dot(c, at, -8, -82, 16, 17, dark); dot(c, at, -3, -90, 6, 9, dark); dot(c, at, -25, -68, 50, 7, dark)
				for s in [-1, 1]:
					for m in 16: dot(c, at, s * (22 + m * 0.7) - 3, -66 - m, 6, 2, dark)
					for m in 12: dot(c, at, s * (17 + m) - 3, -46 + m * 0.7, 6, 5, dark)
					for m in 34:      # клинок горит
						var x: float = s * (33.0 + m * 0.28)
						dot(c, at, x - 2, -82 - m, 5, 1, Color(0.9, 0.18, 0.08, u * 0.8))
						dot(c, at, x - 1 + roundf(sin(t * 9.0 + m * 0.6)), -82 - m, 2, 1, Color(1.0, 0.72, 0.25, u))
				for y in range(-9, 10):
					var a := floorf(sqrt(100.0 - y * y))
					dot(c, at, -30 - a, -36 + y, a * 2, 1, Color(0.18, 0.04, 0.10, u))
				for m in 9: dot(c, at, 28 + (m % 2), -36 + m * 4, 3, 3, Color(0.4, 0.12, 0.16, u))
				dot(c, at, -5, -75, 3, 2, eye); dot(c, at, 2, -75, 3, 2, eye)


# лицо во весь экран: [кто, настроение 1, сек, настроение 2, …]
static func face(c: CanvasItem, f: Dictionary) -> void:
	var t: float = f["t"]
	var on: float = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(f["len"] - 0.45, f["len"], t))
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.02, 0.05, 0.86 * on))
	var left := t
	var mood := "calm"
	var from := 0.0
	for m in f["moods"]:
		mood = m[0]
		if left < m[1]: break
		left -= m[1]
	var s: float = 600.0 + 34.0 * t / f["len"]
	var r := Rect2(Vector2(640 - s * 0.5, 372 - s * 0.5), Vector2(s, s))
	c.draw_texture_rect(Portrait.tex(f["who"], mood), r, false, Color(1, 1, 1, on))
	if mood == "sad":      # слеза катится по щеке
		for k in 2:
			var w := fposmod(t * 0.55 + k * 0.5, 1.0)
			var q := r.position + Vector2(s * (0.405 if k else 0.60), s * (0.53 + 0.20 * w))
			c.draw_rect(Rect2(q.snapped(Vector2(4, 4)), Vector2(8, 12)), Color(0.72, 0.92, 1.0, on * (1.0 - w * 0.6)))
			c.draw_rect(Rect2(q.snapped(Vector2(4, 4)), Vector2(4, 4)), Color(1, 1, 1, on))


# падает в подземелье: кладка летит вверх
static func shaft(g, c: CanvasItem, u: float, t: float, style: String) -> void:
	if u <= 0.0:
		return
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.01, 0.03, u))
	for side in 2:
		for y in 14:
			for x in 5:
				var yy := fposmod(y * 60.0 - t * 1150.0 + x % 2 * 30.0, 840.0) - 60.0
				var dim := 1.0 - x / 5.0
				var xx := x * 72.0 if side == 0 else 1280.0 - (x + 1) * 72.0
				var tone := Color("3a2a48").darkened(0.12 * ((x * 7 + y * 3) % 4))
				c.draw_rect(Rect2(xx + 2, yy + 2, 68, 56), Color(tone, u * dim))
				c.draw_rect(Rect2(xx + 2, yy + 2, 68, 4), Color(tone.lightened(0.18), u * dim))
	for k in 16:
		var yy := fposmod(k * 97.0 - t * 1500.0, 900.0) - 90.0
		c.draw_rect(Rect2(420 + (k * 211) % 440, yy, 2, 70), Color(0.9, 0.6, 0.7, 0.16 * u))
	for q in 5:
		c.draw_circle(Vector2(640, -40), 300.0 - q * 50.0, Color(1.0, 0.1, 0.2, 0.05 * u))
	var tex := Pix.detailed("rig:%s:%s:%s" % [style, "right", "hurt"], 1)
	var sz := tex.get_size() * 3.0
	c.draw_set_transform(Vector2(640 + 24.0 * sin(t * 2.0), 340 + 26.0 * sin(t * 1.4)), t * 1.9, Vector2.ONE)
	c.draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, Color(1, 1, 1, u))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------- пустое логово и дорога ----------

static func _teatable(c: CanvasItem, p: Vector2, v: Dictionary, t: float) -> void:      # чай ещё тёплый, под пиалой записка
	for q in 5:      # свеча на столе ещё горит
		c.draw_circle(p + Vector2(0, -24), 118.0 - q * 22.0, Color(1.0, 0.66, 0.30, 0.055 + 0.006 * sin(t * 7.0 + q)))
	Pix.shadow(c, p + Vector2(0, -2), 34.0, 0.45)
	dot(c, p, -22, -14, 44, 5, Color("241320"))
	dot(c, p, -21, -13, 42, 3, Color("a8683a"))
	dot(c, p, -21, -13, 42, 1, Color("d99a58"))
	for x in [-19, 15]:
		dot(c, p, x, -9, 4, 9, Color("241320"))
		dot(c, p, x + 1, -9, 2, 8, Color("7a4428"))
	dot(c, p, -17, -22, 10, 9, Color("1a2a4a"))      # чайник
	dot(c, p, -16, -21, 8, 7, Color("3f7fc0"))
	dot(c, p, -15, -20, 2, 3, Color("9fd0f0"))
	dot(c, p, -14, -24, 4, 2, Color("f0c868"))
	dot(c, p, -7, -20, 3, 2, Color("1a2a4a"))
	if v.get("taken", 0.0) < 0.5:
		dot(c, p, 1, -16, 14, 4, Color("241320"))
		dot(c, p, 2, -15, 12, 3, Color("f2e8cc"))
		dot(c, p, 4, -14, 7, 1, Color("8a7a6a"))
	dot(c, p, 7, -19, 8, 5, Color("241320"))      # пиала
	dot(c, p, 8, -18, 6, 3, Color("eef2ec"))
	dot(c, p, 8, -18, 6, 1, Color("a8562a"))
	dot(c, p, -1, -19, 3, 6, Color("f0e4c4"))
	dot(c, p, -1, -22, 3, 3, Color("ff9a3a")); dot(c, p, 0, -23 - int(t * 6.0) % 2, 1, 3, Color("ffe49a"))
	for k in 12:      # пар
		var u := fposmod(t * 0.42 + k / 12.0, 1.0)
		var q := p + Vector2(11 * D + sin(u * 7.0 + t * 1.2 + k % 2 * 2.0) * (2.0 + 5.0 * u), -19 * D - 42.0 * u)
		c.draw_rect(Rect2(q.snapped(Vector2(D, D)), Vector2(D * 2, D * 2)), Color(1, 0.97, 0.92, 0.55 * sin(u * PI)))


static func _bedroll(c: CanvasItem, p: Vector2) -> void:      # постель наставника скатана и перевязана
	Pix.shadow(c, p + Vector2(0, -2), 36.0, 0.4)
	for y in 15:
		var a := 21.0 - (2.0 if y < 2 or y > 12 else 0.0)
		dot(c, p, -a, -16 + y, a * 2, 1, Color("241320"))
		if y > 0 and y < 14: dot(c, p, -a + 1, -16 + y, a * 2 - 2, 1, Color("5c7a8a").lerp(Color("3a4e66"), y / 14.0))
	for x in range(-18, 18, 6): dot(c, p, x, -13, 2, 9, Color("8aa8b0"))
	for x in [-11, 9]:
		dot(c, p, x, -16, 3, 15, Color("6a2a24")); dot(c, p, x, -16, 1, 15, Color("b8503a"))
	for y in range(-5, 6):
		var a := floorf(sqrt(36.0 - y * y))
		dot(c, p, 17 - a * 0.5, -8.5 + y, a, 1, Color("d8c8a4") if absi(y) % 3 else Color("8a7a62"))
	dot(c, p, -34, -7, 11, 7, Color("241320")); dot(c, p, -33, -6, 9, 5, Color("b8503a")); dot(c, p, -33, -6, 9, 1, Color("e08a6a"))


# записка во весь экран, буквы по одной
static func letter(c: CanvasItem, q: Dictionary) -> void:
	var t: float = q["t"]
	var on: float = smoothstep(0.0, 0.45, t) * (1.0 - smoothstep(q["len"] - 0.45, q["len"], t))
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.02, 0.05, 0.72 * on))
	var r := Rect2(330, 206 + 30.0 * (1.0 - on), 620, 308)
	c.draw_rect(r.grow(6), Color(0.14, 0.07, 0.12, on))
	c.draw_rect(r, Color(Color("f0e2bc"), on))
	for k in 90:
		var h := absi(hash(k * 3301))
		c.draw_rect(Rect2(r.position + Vector2(h % 612, (h / 612) % 300).snapped(Vector2(4, 4)), Vector2(8 if k % 3 else 16, 4)), Color(0.72, 0.58, 0.36, 0.16 * on))
	for x in [206.0, 413.0]: c.draw_rect(Rect2(r.position + Vector2(x, 0), Vector2(4, 308)), Color(0.6, 0.46, 0.28, 0.28 * on))
	c.draw_rect(Rect2(r.position + Vector2(0, 152), Vector2(620, 4)), Color(0.6, 0.46, 0.28, 0.28 * on))
	var f := ThemeDB.fallback_font
	var left := int((t - 0.6) * 17.0)
	var y := 288.0
	for line: String in q["lines"]:
		if left <= 0: break
		var full := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		c.draw_string(f, Vector2(640 - full * 0.5, y + 40.0), line.left(left), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.22, 0.10, 0.12, on))
		left -= line.length()
		y += 66.0


static func _hills(c: CanvasItem, base: float, tall: float, seed_: float, move: float, dye: Color, rim: Color) -> void:
	for k in 160:
		var x := k * 8.0
		var u := (x + move) / 1280.0
		var h := tall * (0.55 + 0.30 * sin(u * 6.1 + seed_) + 0.17 * sin(u * 15.3 + seed_ * 2.3) + 0.08 * sin(u * 37.0 + seed_ * 5.1))
		h = snappedf(h, 4.0)
		c.draw_rect(Rect2(x, base - h, 8, h + 4), dye)
		c.draw_rect(Rect2(x, base - h, 8, 4), rim)


# вор стоит спиной и смотрит на дорогу, что уходит за горы
static func road(g, c: CanvasItem, u: float, t: float, style: String, title: float) -> void:
	if u <= 0.0:
		return
	var sky := [Color("2a2450"), Color("5a3a74"), Color("a8527a"), Color("e8805e"), Color("ffc878")]
	for k in 60:
		var w := k / 59.0 * 4.0
		c.draw_rect(Rect2(0, k * 8, 1280, 8), Color((sky[mini(int(w), 3)] as Color).lerp(sky[mini(int(w) + 1, 4)], w - int(w)), u))
	for k in 60:
		var h := absi(hash(k * 991))
		c.draw_rect(Rect2(Vector2(h % 1280, (h / 1280) % 200).snapped(Vector2(4, 4)), Vector2(4, 4)), Color(1, 0.95, 0.85, u * (0.25 + 0.4 * absf(sin(t + k))) * (1.0 - (h / 1280) % 200 / 220.0)))
	for q in 6: c.draw_circle(Vector2(640, 418), 210.0 - q * 28.0, Color(1.0, 0.86, 0.56, 0.07 * u))
	c.draw_circle(Vector2(640, 418), 52.0, Color(1.0, 0.95, 0.78, u))
	for k in 7:      # облака
		var x := fposmod(k * 233.0 + t * (5.0 + k), 1500.0) - 160.0
		var y := 120.0 + (k * 67) % 190
		for z in 3: c.draw_rect(Rect2(Vector2(x + z * 26, y + z * 8).snapped(Vector2(4, 4)), Vector2(150 - z * 22, 8)), Color(1.0, 0.72, 0.62, (0.42 - z * 0.08) * u))
	_hills(c, 470, 150, 1.3, t * 1.5, Color(Color("6a4a7c"), u), Color(Color("c8808a"), u))
	_hills(c, 476, 84, 4.1, t * 3.0, Color(Color("4a3462"), u), Color(Color("a8627a"), u))
	c.draw_rect(Rect2(0, 470, 1280, 250), Color(Color("5a3a4a"), u))
	for y in 62:      # дорога петляет к солнцу
		var w := y / 61.0
		var mid := 640.0 + 150.0 * sin((1.0 - w) * 5.2) * (1.0 - w) * w * 2.6
		var half := lerpf(5.0, 330.0, pow(w, 1.7))
		var yy := 472.0 + y * 4.0
		c.draw_rect(Rect2(0, yy, 1280, 4), Color(Color("6a4450").lerp(Color("33203a"), w), u))
		c.draw_rect(Rect2(snappedf(mid - half - 8, 4), yy, half * 2 + 16, 4), Color(Color("8a5a50").lerp(Color("4a2e40"), w), u))
		c.draw_rect(Rect2(snappedf(mid - half, 4), yy, half * 2, 4), Color(Color("f0a870").lerp(Color("8a5a58"), w), u))
		if y % 5 == 2: c.draw_rect(Rect2(snappedf(mid - half * 0.55, 4), yy, half * 0.3, 4), Color(1.0, 0.86, 0.6, 0.20 * u))
	for k in 46:      # трава на ветру
		var h := absi(hash(k * 577))
		var y := 500.0 + h % 200
		var x := float((h / 200) % 1280)
		if absf(x - 640.0) < 90.0 + (y - 480.0) * 1.4: continue
		for z in 3: c.draw_rect(Rect2(Vector2(x + z * 8 + 4.0 * sin(t * 1.8 + k), y - 12 - z % 2 * 8).snapped(Vector2(4, 4)), Vector2(4, 16 + z % 2 * 8)), Color(Color("7a5a58") if k % 2 else Color("4a3448"), u))
	var tex := Pix.detailed("rig:%s:%s:%s" % [style, "up", "breathe"], int(t * 4.0) % 16)
	var sz := tex.get_size() * 4.0
	c.draw_set_transform(Vector2(640, 664), 0.0, Vector2(1.0, 0.22))
	c.draw_circle(Vector2.ZERO, 66.0, Color(0.1, 0.03, 0.1, 0.5 * u))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	c.draw_texture_rect(tex, Rect2(Vector2(640 - sz.x * 0.5, 672 - sz.y).round(), sz), false, Color(0.92, 0.78, 0.82, u))
	if title > 0.0:
		var f := ThemeDB.fallback_font
		for row in [["Конец первой главы", 46, 250.0], ["Тень Самарканда", 24, 296.0]]:
			var wide := f.get_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, row[1]).x
			c.draw_string_outline(f, Vector2(640 - wide * 0.5, row[2]), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, row[1], 10, Color(0.14, 0.05, 0.14, title))
			c.draw_string(f, Vector2(640 - wide * 0.5, row[2]), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, row[1], Color(1.0, 0.92, 0.74, title))
