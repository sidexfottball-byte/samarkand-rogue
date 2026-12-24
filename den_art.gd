extends RefCounted
# Что нарисовано в маленьком логове: земля вокруг подземной комнаты, кирпичная труба туннеля,
# половицы под отогнутым ковром и сундучок. Всё пикселями по 3, свет от правой верхней стороны.
const Pix := preload("res://pix.gd")
const P := 3.0
const BRICK := [Color("a5613c"), Color("8c4e33"), Color("b8744a"), Color("7a422c")]
const RING := 47.0            # радиус трубы снаружи
const HOLE := 34.0            # и внутри
static var _earth: Texture2D = null
static var _pipe: Texture2D = null
static var _boards: Texture2D = null


static func _px(im: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, c)


# земля вокруг: глина слоями, камешки, корни. Чем дальше от комнаты, тем темнее
static func earth(c: CanvasItem, from: Vector2, room: Rect2) -> void:
	if _earth == null:
		var w := 427
		var h := 240
		var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		var n := FastNoiseLite.new()
		n.seed = 5
		n.frequency = 0.03
		for y in h:
			for x in w:
				var v := n.get_noise_2d(x * 0.6, y * 1.9) * 0.5 + n.get_noise_2d(x * 4.0 + 900.0, y * 4.0) * 0.22
				var step := clampi(int((v + 0.4) * 5.0), 0, 3)
				im.set_pixel(x, y, [Color("1c120f"), Color("241712"), Color("2c1c15"), Color("352218")][step])
		for k in 150:
			var at := Vector2i(rng.randi_range(2, w - 8), rng.randi_range(2, h - 6))
			var s := rng.randi_range(2, 6)
			for y in s - 1:
				for x in s:
					if (x == 0 or x == s - 1) and (y == 0 or y == s - 2) and s > 2:
						continue
					_px(im, at.x + x, at.y + y, Color("4a342a") if y == 0 else (Color("3a2820") if y < s - 2 else Color("170e0c")))
		for k in 16:
			var at := Vector2(rng.randf_range(0, w), 0.0)
			for q in rng.randi_range(14, 60):
				at += Vector2(rng.randf_range(-1.2, 1.2), 1.0)
				_px(im, int(at.x), int(at.y), Color("55392a"))
				if q % 9 == 4:
					_px(im, int(at.x) + 1, int(at.y), Color("55392a"))
		_earth = ImageTexture.create_from_image(im)
	c.draw_texture_rect(_earth, Rect2(from, Vector2(1281, 720)), false)
	# темнота от краёв
	var far := Rect2(from, Vector2(1281, 720))
	for k in 6:
		var r := room.grow(64.0 + k * 44.0)
		var dark := Color(0.02, 0.01, 0.03, 0.2)
		c.draw_rect(Rect2(far.position, Vector2(far.size.x, maxf(0.0, r.position.y - far.position.y))), dark)
		c.draw_rect(Rect2(Vector2(far.position.x, r.end.y), Vector2(far.size.x, maxf(0.0, far.end.y - r.end.y))), dark)
		var y0 := maxf(far.position.y, r.position.y)
		var y1 := minf(far.end.y, r.end.y)
		c.draw_rect(Rect2(far.position.x, y0, maxf(0.0, r.position.x - far.position.x), y1 - y0), dark)
		c.draw_rect(Rect2(r.end.x, y0, maxf(0.0, far.end.x - r.end.x), y1 - y0), dark)


# круглая труба в северной стене: кирпичное кольцо, внутри темнота и ступеньки скоб
static func pipe(c: CanvasItem, foot: Vector2, time: float) -> void:
	if _pipe == null:
		var s := int(RING * 2.0 / P) + 2
		var im := Image.create(s, s, false, Image.FORMAT_RGBA8)
		var mid := Vector2(s, s) * 0.5 - Vector2(0.5, 0.5)
		for y in s:
			for x in s:
				var d := (Vector2(x, y) - mid) * P
				var r := d.length()
				if r > RING:
					continue
				if r > HOLE:
					# клинья кирпича по кругу, свет сверху справа
					var a := fposmod(d.angle(), TAU) / TAU * 18.0
					var i := int(a)
					var tone: Color = BRICK[(i * 7 + 3) % 4]
					if a - i < 0.16 or r > RING - 2.5:
						tone = Color("3d2219")
					elif r < HOLE + 3.5:
						tone = tone.darkened(0.45)
					else:
						tone = tone.lightened(clampf(d.normalized().dot(Vector2(0.6, -0.8)) * 0.16, 0.0, 0.16)).darkened(clampf(d.normalized().dot(Vector2(-0.6, 0.8)) * 0.3, 0.0, 0.3))
					im.set_pixel(x, y, tone)
				else:
					# вглубь темнее; дальние кольца кладки чуть видны
					var deep := 1.0 - r / HOLE
					var ring := int(r / 6.0) % 2 == 0
					im.set_pixel(x, y, Color("2b1a18").lerp(Color("070509"), smoothstep(0.0, 0.75, deep)).lightened(0.05 if ring and deep < 0.6 else 0.0))
		_pipe = ImageTexture.create_from_image(im)
	var at := foot + Vector2(0, -RING + 1.0)
	c.draw_texture_rect(_pipe, Rect2((at - _pipe.get_size() * P * 0.5).round(), _pipe.get_size() * P), false)
	# свет далёкого выхода дрожит в глубине
	c.draw_circle(at + Vector2(0, -5), 5.0, Color(1.0, 0.78, 0.45, 0.10 + 0.03 * sin(time * 1.7)))
	# две доски вместо порога и верёвка с крюком сбоку
	c.draw_rect(Rect2(foot + Vector2(-30, -3), Vector2(60, 9)), Color("20130c"))
	c.draw_rect(Rect2(foot + Vector2(-28, -2), Vector2(56, 3)), Color("a8713f"))
	c.draw_rect(Rect2(foot + Vector2(-28, 2), Vector2(56, 3)), Color("7a4c2a"))


# вор в глубине трубы: темнота накрывает его поверх рисунка
static func pipe_dark(c: CanvasItem, foot: Vector2, k: float) -> void:
	if k > 0.0:
		c.draw_circle(foot + Vector2(0, -RING + 1.0), HOLE - 1.0, Color(0.03, 0.02, 0.04, k))


# угол ковра отогнут: под ним половицы, щель тайника и монеты
static func under_rug(c: CanvasItem, at: Vector2, size: Vector2, lift: float, coins: int, things: int) -> void:
	if lift <= 0.02:
		return
	var u := smoothstep(0.0, 1.0, lift)
	var corner := (at + size * 0.5).round()
	var w := roundf(66.0 * u / P) * P
	var h := roundf(54.0 * u / P) * P
	# открытый пол: треугольник ступеньками
	var rows := int(h / P)
	for i in rows:
		var len := roundf(w * (i + 1) / rows / P) * P
		var y := corner.y - h + i * P
		c.draw_rect(Rect2(corner.x - len, y, len, P), Color("6b4128") if i % 6 != 5 else Color("341d14"))
	if u > 0.7:
		var pit := corner + Vector2(-39, -21)
		c.draw_rect(Rect2(pit, Vector2(33, 18)), Color("1a0e0c"))
		c.draw_rect(Rect2(pit, Vector2(33, 3)), Color("0c0708"))
		for k in mini(ceili(coins / 25.0), 8):
			var q := pit + Vector2(3 + k % 4 * 6, 12 - k / 4 * 5)
			c.draw_rect(Rect2(q, Vector2(6, 3)), Color("f2c94c"))
			c.draw_rect(Rect2(q + Vector2(0, 3), Vector2(6, 2)), Color("a8742a"))
		if things > 0:
			c.draw_rect(Rect2(pit + Vector2(27, 3), Vector2(3, 13)), Color("cfd8e0"))
			c.draw_rect(Rect2(pit + Vector2(25, 11), Vector2(7, 2)), Color("d9a441"))
	# сам отогнутый угол: изнанка ковра
	for i in rows:
		var len := roundf(w * (rows - i) / rows / P) * P * 0.62
		var y := corner.y - h + i * P
		var x := corner.x - w * (i + 1) / rows
		c.draw_rect(Rect2(roundf(x - len * 0.5), y, len, P), Color("b98b62") if i % 3 else Color("a2764f"))
		c.draw_rect(Rect2(roundf(x - len * 0.5), y, P, P), Color("5c2430"))


# сундучок вора: кованые полосы, крышка приоткрыта, когда вор рядом; сверху монеты из тайника
static func trunk(c: CanvasItem, g, at: Vector2, open: bool) -> void:
	Pix.shadow(c, at + Vector2(0, -3), 30.0, 0.45)
	Pix.spr(c, "chest", at, 3)
	var tier: int = g._coin_tier()
	if tier >= 0:
		Pix.spr(c, "coinpile", at + Vector2(-54, 12), 3, tier)
	if open:
		c.draw_circle(at + Vector2(0, -26), 30.0, Color(1.0, 0.8, 0.4, 0.10))
	# оружие, с которым пойдёт на дело, прислонено рядом
	Pix.weapon(c, String(g.WEAPONS[g.KITS[g.kit]["wid"]]["spr"]), at + Vector2(46, -4), -PI / 2.0 + 0.14, 2)
