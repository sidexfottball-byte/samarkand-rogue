extends RefCounted
# Как выглядят и движутся механизмы (gears.gd): точка 1.5, свет слева сверху. Крутящееся снято кадрами по PHASES на оборот шага.
# Лента, вал, провод и труба лежат в клетке плашмя и сами видят соседей, остальное стоит на полу.
const F := preload("res://fine.gd")
const StArt := preload("res://stead_art.gd")
const K := 1.5
const PHASES := 8
const IRON := Color("6f7a8c")
const COPPER := Color("d07a3c")
const WOOD := Color("9a5c38")
const STONE := Color("8a8078")
const BRICK := Color("a5613c")
const CLAY := Color("c9925f")
const RES := {"wood": Color("b87a48"), "stone": Color("a09a98"), "clay": Color("c88a5a"), "brick": Color("b8553c"), "iron": Color("9aa8bc"),
	"ore": Color("8a5a48"), "ore_cu": Color("4f8a74"), "grit": Color("9a6a52"), "grit_cu": Color("5f9a84"), "pure": Color("5c5668"), "pure_cu": Color("3f7f78"), "copper": Color("d07a3c"), "coal": Color("3a3640")}
static var _tex := {}


static func G():
	return load("res://gears.gd")


static func tex(key: String, make: Callable) -> Texture2D:
	if not _tex.has(key):
		_tex[key] = ImageTexture.create_from_image(make.call())
	return _tex[key]


# картинка по низу клетки
static func put(c: CanvasItem, t: Texture2D, at: Vector2, mod := Color.WHITE) -> void:
	var s := t.get_size() * K
	c.draw_texture_rect(t, Rect2((at - Vector2(s.x * 0.5, s.y)).round(), s), false, mod)


# плашмя в клетку
static func flat(c: CanvasItem, t: Texture2D, at: Vector2, mod := Color.WHITE) -> void:
	c.draw_texture_rect(t, Rect2(at - Vector2(24, 48), Vector2(48, 48)), false, mod)


static func mid(c: CanvasItem, t: Texture2D, p: Vector2, mod := Color.WHITE) -> void:
	var s := t.get_size() * K
	c.draw_texture_rect(t, Rect2((p - s * 0.5).round(), s), false, mod)


# ---------- детали ----------

# шестерня: зубья, обод, спицы, втулка
static func cog(r: float, teeth: int, n: int, col: Color) -> Image:
	var w := int(r * 2.0) + 6
	var im := F.blank(w, w)
	var m := w * 0.5 - 0.5
	var turn := TAU / teeth * n / PHASES
	for y in w:
		for x in w:
			var d := Vector2(x - m, y - m)
			var l := d.length()
			var a := d.angle() - turn
			var tooth: float = r + (2.0 if fposmod(a / TAU * teeth, 1.0) < 0.5 else 0.0)
			if l > tooth:
				continue
			var spoke := absf(fposmod(a / TAU * 4.0, 1.0) - 0.5) < 0.16 * r / maxf(l, 1.0) * 0.5
			if l < r - 3.0 and l > 3.2 and not spoke:
				continue
			var k := 0.28 - 0.5 * ((d.x + d.y) / (r * 2.0) + 0.5)
			im.set_pixel(x, y, F.INK if l > tooth - 1.0 else (F.tone(F.GOLD, -0.1) if l < 1.8 else F.tone(col, k)))
	return im


# пильный диск
static func blade(n: int) -> Image:
	var im := F.blank(27, 27)
	for y in 27:
		for x in 27:
			var d := Vector2(x - 13, y - 13)
			var a := fposmod((d.angle() - TAU / 14.0 * n / PHASES) / TAU * 14.0, 1.0)
			var edge := 9.6 + 3.2 * a
			if d.length() <= edge:
				var shine := absf(sin(d.angle() * 2.0 + 0.8))
				im.set_pixel(x, y, Color("3a4252") if d.length() > edge - 1.0 else (F.tone(Color("aab6c6"), 0.4 * shine - 0.15) if d.length() > 2.6 else Color("4a3428")))
	return im


# рукоятка: обод со спицами и ручкой
static func hand_wheel(n: int) -> Image:
	var im := F.blank(28, 28)
	var a := TAU * n / (PHASES * 2.0)
	F.ell(im, 13.5, 13.5, 12, 12, F.INK)
	F.ell(im, 13.5, 13.5, 11, 11, F.tone(WOOD, 0.15))
	for y in 28:
		for x in 28:
			if Vector2(x - 13.5, y - 13.5).length() < 8.0:
				im.set_pixel(x, y, Color(0, 0, 0, 0))
	for k in 4:
		var v := Vector2.from_angle(a + k * PI / 2.0) * 9.0
		F.line(im, Vector2(13.5, 13.5), Vector2(13.5, 13.5) + v, 2, F.tone(WOOD, -0.05))
	F.ell(im, 13.5, 13.5, 3, 3, IRON)
	var h := Vector2(13.5, 13.5) + Vector2.from_angle(a) * 10.0
	F.ell(im, h.x, h.y, 2.8, 2.8, F.GOLD)
	return im


# водяное колесо: лопасти, обод, спицы
static func paddle(n: int) -> Image:
	var im := F.blank(50, 50)
	var c := Vector2(24.5, 24.5)
	var turn := TAU / 10.0 * n / PHASES
	for k in 10:
		var v := Vector2.from_angle(turn + k * TAU / 10.0)
		F.line(im, c, c + v * 20.0, 2, F.tone(WOOD, -0.2))
		var t := v.orthogonal()
		for q in range(-5, 6):
			var p := c + v * 21.5 + t * q
			F.box(im, int(p.x) - 1, int(p.y) - 1, 3, 3, F.tone(Color("c08a54"), 0.25 if q < 1 else -0.05))
	for y in 50:
		for x in 50:
			var l := Vector2(x - 24.5, y - 24.5).length()
			if absf(l - 18.0) < 1.8 or absf(l - 9.0) < 1.0:
				im.set_pixel(x, y, F.tone(WOOD, 0.34 - 0.6 * (x + y) / 100.0) if absf(l - 18.0) < 1.1 or absf(l - 9.0) < 1.0 else F.INK)
	F.ell(im, 24.5, 24.5, 4.4, 4.4, F.INK)
	F.ell(im, 24.5, 24.5, 3.4, 3.4, IRON)
	F.ell(im, 24, 24, 1.6, 1.6, F.tone(IRON, 0.5))
	return im


# бур: сужающийся винт остриём вправо
static func bit(n: int) -> Image:
	var im := F.blank(26, 16)
	for x in 26:
		var w := 6.5 * (1.0 - x / 27.0) + 0.7
		for y in 16:
			var d := (y - 7.5) / w
			if absf(d) > 1.0:
				continue
			var band := fposmod(x * 0.16 - n / float(PHASES) + d * 0.22, 1.0)
			im.set_pixel(x, y, F.INK if absf(d) > 0.86 and w > 2.0 else (F.tone(IRON, 0.5 - d * 0.3) if band < 0.42 else F.tone(IRON, -0.28 - d * 0.15)))
	return im


# вал: sides — куда продолжается (право, низ, лево, верх)
static func shaft(sides: Array, n: int) -> Image:
	var im := F.blank(32, 32)
	var h: bool = sides[0] or sides[2]
	var v: bool = sides[1] or sides[3]
	if not h and not v:
		h = true
	for way in 2:
		if way == 0 and not h or way == 1 and not v:
			continue
		var a: int = (0 if sides[2] else 5) if way == 0 else (0 if sides[3] else 5)
		var b: int = (32 if sides[0] else 27) if way == 0 else (32 if sides[1] else 27)
		if h and v:      # угол: каждая половина только к своему соседу
			a = 0 if (sides[2] if way == 0 else sides[3]) else 13
			b = 32 if (sides[0] if way == 0 else sides[1]) else 19
		for q in range(a, b):
			for w in 7:
				var stripe := posmod(q + w * 2 - n * 8 / PHASES, 8) < 3
				var col := F.tone(WOOD, 0.34 - w * 0.1) if not stripe else F.tone(COPPER, 0.32 - w * 0.09)
				if w == 0 or w == 6:
					col = F.INK
				if way == 0:
					im.set_pixel(q, 13 + w, col)
				else:
					im.set_pixel(13 + w, q, col)
	if h and v:
		var g := cog(6.0, 8, n, IRON)
		im.blend_rect(g, Rect2i(0, 0, g.get_width(), g.get_height()), Vector2i(7, 7))
	else:      # подшипник
		for y in range(9, 24):
			for x in range(12, 21):
				if (y < 13 or y > 19) if h else (x < 13 or x > 19):
					im.set_pixel(x, y, F.tone(STONE, 0.2 - (x + y) * 0.012) if x > 12 and x < 20 and y > 9 and y < 23 else F.INK)
	return im


# лента: dir 0 вправо, 1 вниз, 2 влево, 3 вверх
static func belt(dir: int, n: int) -> Image:
	var im := F.blank(32, 32)
	for y in 32:
		for x in 32:
			var u: int = [x, y, 31 - x, 31 - y][dir]      # вдоль хода
			var w: int = [y, x, y, x][dir]                # поперёк
			var col := Color(0, 0, 0, 0)
			if w >= 4 and w < 28:
				var q := posmod(u - n * 8 / PHASES, 8)
				var chev := posmod(u - n * 16 / PHASES + absi(w - 16), 16) < 2 and absi(w - 16) < 6
				col = Color("4a3a34") if q > 0 else Color("2e2320")
				if q == 1:
					col = Color("65524a")
				if chev:
					col = Color("d8a860")
			if w in [3, 28]:
				col = F.INK
			elif w in [4, 5, 26, 27]:
				col = F.tone(WOOD, 0.22 if w in [4, 26] else -0.1)
				if posmod(u, 16) == 8:
					col = F.tone(IRON, 0.3)
			im.set_pixel(x, y, col)
	return im


static func wire(sides: Array) -> Image:
	var im := F.blank(32, 32)
	var any: bool = sides[0] or sides[1] or sides[2] or sides[3]
	for q in 4:
		if not sides[q] and any:
			continue
		for i in 17:
			var sag := int(1.6 * sin(PI * i / 16.0))
			var x: int = [16 + i, 16, 15 - i, 16][q]
			var y: int = [16 + sag, 16 + i, 16 + sag, 15 - i][q]
			F.box(im, x - (0 if q % 2 == 0 else 1), y - 1, 1 if q % 2 == 0 else 3, 3 if q % 2 == 0 else 1, F.INK)
			F.px(im, x, y, F.tone(COPPER, 0.35))
	F.ell(im, 15.5, 16, 4.4, 4.0, F.INK)
	F.ell(im, 15.5, 15.4, 3.4, 3.0, Color("ece0c8"))
	F.ell(im, 15.5, 15, 1.4, 1.2, COPPER)
	return im


static func pipe(sides: Array, hot: bool) -> Image:
	var im := F.blank(32, 32)
	var any: bool = sides[0] or sides[1] or sides[2] or sides[3]
	var base := CLAY.lerp(Color("f08a4a"), 0.45) if hot else CLAY
	for q in 4:
		if not sides[q] and any:
			continue
		for i in 17:
			for w in 11:
				var col := F.INK if w in [0, 10] else F.tone(base, 0.34 - w * 0.075)
				if i in [13, 14] and w > 0 and w < 10:
					col = F.tone(base, -0.25)
				var p: Vector2i = [Vector2i(16 + i, 11 + w), Vector2i(11 + w, 16 + i), Vector2i(15 - i, 11 + w), Vector2i(11 + w, 15 - i)][q]
				F.px(im, p.x, p.y, col)
	F.ell(im, 16, 16, 7, 7, F.INK)
	F.ell(im, 16, 16, 6, 6, F.tone(base, -0.06))
	F.ell(im, 15, 15, 3.6, 3.4, F.tone(base, 0.22))
	return im


# ---------- корпуса ----------

static func body(id: String) -> Image:
	match id:
		"waterwheel":
			var i := F.blank(56, 52)
			F.box(i, 2, 38, 52, 12, F.INK)      # каменный жёлоб с водой
			for k in 7:
				F.box(i, 3 + k * 7, 39, 7, 10, F.tone(STONE, 0.14 - 0.16 * (k % 3)))
				F.box(i, 3 + k * 7, 39, 6, 1, F.tone(STONE, 0.42))
			for x in [2, 48]:
				F.box(i, x, 18, 6, 22, F.tone(WOOD, -0.18))
				F.box(i, x, 18, 1, 22, F.tone(WOOD, 0.2))
			return i
		"crank":
			var i := F.blank(30, 34)
			F.box(i, 12, 12, 6, 18, F.tone(WOOD, -0.14))
			F.box(i, 12, 12, 1, 18, F.tone(WOOD, 0.28))
			F.box(i, 5, 28, 20, 5, F.tone(STONE, -0.05))
			F.box(i, 5, 28, 20, 1, F.tone(STONE, 0.35))
			return i
		"windshaft":
			var i := F.blank(32, 66)
			F.box(i, 5, 60, 22, 5, F.tone(STONE, -0.05))
			F.box(i, 5, 60, 22, 1, F.tone(STONE, 0.35))
			for x in [4, 24]:
				F.box(i, x, 0, 4, 61, F.tone(WOOD, -0.2))
				F.box(i, x, 0, 1, 61, F.tone(WOOD, 0.2))
			for y in [8, 36]:
				F.box(i, 4, y, 24, 3, F.tone(WOOD, 0.05))
				F.box(i, 4, y, 24, 1, F.tone(WOOD, 0.35))
			return i
		"gearbox":
			var i := F.blank(36, 34)
			F.box(i, 1, 10, 34, 23, F.INK)
			F.box(i, 2, 11, 32, 21, F.tone(WOOD, -0.24))
			F.box(i, 2, 11, 32, 2, F.tone(WOOD, 0.3))
			for x in [2, 31]:
				F.box(i, x, 11, 3, 21, F.tone(IRON, 0.05))
			F.box(i, 2, 29, 32, 3, F.tone(WOOD, 0.02))
			return i
		"saw":
			var i := F.blank(44, 34)
			for x in [4, 36]:
				F.box(i, x, 18, 4, 15, F.tone(WOOD, -0.22))
				F.box(i, x, 18, 1, 15, F.tone(WOOD, 0.1))
			F.box(i, 0, 11, 44, 9, F.INK)
			F.box(i, 1, 12, 42, 5, F.tone(WOOD, 0.18))
			F.box(i, 1, 12, 42, 1, F.tone(WOOD, 0.45))
			F.box(i, 1, 17, 42, 2, F.tone(WOOD, -0.16))
			F.box(i, 12, 14, 20, 1, F.INK)
			F.box(i, 8, 26, 28, 2, F.tone(IRON, -0.1))
			return i
		"drill":
			var i := F.blank(32, 32)
			F.box(i, 3, 12, 26, 18, F.INK)
			F.box(i, 4, 13, 24, 16, F.tone(IRON, -0.1))
			F.box(i, 4, 13, 24, 3, F.tone(IRON, 0.38))
			F.box(i, 4, 26, 24, 3, F.tone(IRON, -0.35))
			for q in [[6, 18], [24, 18], [6, 24], [24, 24]]:
				F.box(i, q[0], q[1], 2, 2, F.GOLD)
			F.box(i, 2, 29, 28, 3, F.tone(WOOD, -0.1))
			return i
		"press":
			var i := F.blank(40, 48)
			for x in [3, 32]:
				F.box(i, x, 3, 5, 43, F.INK)
				F.box(i, x + 1, 4, 3, 41, F.tone(IRON, -0.05))
				F.box(i, x + 1, 4, 1, 41, F.tone(IRON, 0.4))
			F.box(i, 1, 1, 38, 6, F.INK)
			F.box(i, 2, 2, 36, 4, F.tone(IRON, 0.12))
			F.box(i, 2, 2, 36, 1, F.tone(IRON, 0.5))
			F.box(i, 1, 37, 38, 10, F.INK)
			F.box(i, 2, 38, 36, 8, F.tone(STONE, -0.02))
			F.box(i, 2, 38, 36, 1, F.tone(STONE, 0.4))
			return i
		"bunker":
			var i := F.blank(38, 32)
			F.box(i, 1, 9, 36, 22, F.INK)
			F.box(i, 2, 10, 34, 6, F.tone(WOOD, -0.45))
			F.box(i, 2, 16, 34, 14, F.tone(WOOD, 0.0))
			for x in range(2, 36, 6):
				F.box(i, x, 16, 1, 14, F.tone(WOOD, -0.25))
				F.box(i, x + 1, 16, 1, 14, F.tone(WOOD, 0.22))
			for y in [18, 27]:
				F.box(i, 2, y, 34, 2, F.tone(IRON, 0.05))
			F.box(i, 1, 9, 36, 1, F.tone(WOOD, 0.4))
			return i
		"loader", "unloader":      # тумба с поворотным кругом, рука рисуется кадром
			var i := F.blank(34, 28)
			F.box(i, 2, 10, 30, 17, F.INK)
			F.box(i, 3, 11, 28, 15, F.tone(WOOD, -0.08))
			F.box(i, 3, 11, 28, 2, F.tone(WOOD, 0.34))
			for x in [3, 28]:
				F.box(i, x, 11, 3, 15, F.tone(IRON, 0.05))
			var col := Color("4f9a5c") if id == "loader" else Color("3f8fa8")
			F.ell(i, 17, 10, 10, 5, F.INK)
			F.ell(i, 17, 9.4, 9, 4.2, F.tone(IRON, 0.12))
			F.box(i, 9, 17, 16, 6, F.INK)
			F.box(i, 10, 18, 14, 4, col)
			for x in 3:      # стрелка: загрузчик от сундука, выгрузчик в сундук
				F.box(i, 13 + x * 3, 19 + (0 if x % 2 else 1), 2, 2, Color("fff4d8"))
			return i
		"sorter":
			var i := F.blank(36, 30)
			F.box(i, 1, 6, 34, 23, F.INK)
			F.box(i, 2, 7, 32, 21, F.tone(WOOD, -0.14))
			F.box(i, 2, 7, 32, 14, F.tone(IRON, -0.15))
			F.box(i, 2, 7, 32, 1, F.tone(IRON, 0.4))
			for x in [2, 31]:
				F.box(i, x, 7, 3, 21, F.tone(COPPER, 0.05))
				F.box(i, x, 7, 1, 21, F.tone(COPPER, 0.45))
			return i
		"pump":      # бочка с водой, столб и труба наверх
			var i := F.blank(40, 66)
			F.box(i, 27, 0, 7, 62, F.INK)
			F.box(i, 28, 0, 5, 62, F.tone(CLAY, 0.0))
			F.box(i, 28, 0, 2, 62, F.tone(CLAY, 0.35))
			for y in [12, 34]:
				F.box(i, 26, y, 9, 3, F.tone(COPPER, 0.1))
			F.box(i, 3, 38, 24, 26, F.INK)
			for x in range(4, 26, 4):
				F.box(i, x, 39, 4, 24, F.tone(WOOD, 0.16 - x * 0.012))
				F.box(i, x, 39, 1, 24, F.tone(WOOD, -0.3))
			for y in [43, 57]:
				F.box(i, 3, y, 24, 2, F.tone(IRON, 0.1))
			F.box(i, 4, 38, 22, 3, Color("3f8fa8"))
			F.box(i, 5, 14, 3, 26, F.tone(WOOD, -0.2))
			return i
		"grindstone":
			var i := F.blank(40, 40)
			for x in [5, 30]:
				F.box(i, x, 14, 5, 24, F.INK)
				F.box(i, x + 1, 15, 3, 22, F.tone(WOOD, 0.0))
				F.box(i, x + 1, 15, 1, 22, F.tone(WOOD, 0.35))
			F.box(i, 3, 34, 34, 5, F.INK)
			F.box(i, 4, 35, 32, 3, F.tone(WOOD, -0.1))
			F.box(i, 9, 29, 22, 5, Color("3f8fa8"))      # корытце с водой
			F.box(i, 8, 29, 24, 1, F.tone(IRON, 0.2))
			return i
		"mill":      # нижний жёрнов на каменной тумбе и воронка
			var i := F.blank(48, 58)
			F.box(i, 5, 34, 38, 22, F.INK)
			for y in range(35, 55):
				for x in range(6, 42):
					var seam := (y - 35) % 7 == 6 or (x + (y - 35) / 7 % 2 * 6) % 12 == 11
					i.set_pixel(x, y, F.tone(STONE, -0.4) if seam else F.tone(STONE, 0.2 - (x - 6) * 0.01))
			F.ell(i, 24, 34, 20, 7, F.INK)
			F.ell(i, 24, 33, 19, 6, F.tone(STONE, 0.25))
			for x in [8, 38]:
				F.box(i, x, 6, 3, 26, F.tone(WOOD, -0.15))
			return i
		"feeder":      # ларь с кормом и лестница ковшей наверх
			var i := F.blank(40, 64)
			F.box(i, 24, 0, 13, 60, F.INK)
			F.box(i, 25, 0, 11, 60, F.tone(WOOD, -0.42))
			for x in [24, 36]:
				F.box(i, x, 0, 2, 60, F.tone(WOOD, 0.12))
			F.box(i, 2, 38, 26, 25, F.INK)
			F.box(i, 3, 39, 24, 23, F.tone(WOOD, 0.02))
			F.box(i, 3, 39, 24, 5, Color("d8b04a"))
			for x in range(4, 27, 3):
				F.px(i, x, 38 + x % 2, Color("f0d070"))
			for y in [46, 58]:
				F.box(i, 3, y, 24, 2, F.tone(IRON, 0.05))
			return i
		"lift":      # рама с блоком, площадка рисуется кадром
			var i := F.blank(42, 70)
			for x in [3, 34]:
				F.box(i, x, 0, 5, 67, F.INK)
				F.box(i, x + 1, 0, 3, 66, F.tone(WOOD, 0.02))
				F.box(i, x + 1, 0, 1, 66, F.tone(WOOD, 0.38))
			F.box(i, 2, 64, 38, 5, F.INK)
			F.box(i, 3, 65, 36, 3, F.tone(IRON, 0.05))
			return i
		"siren":
			var i := F.blank(30, 54)
			F.box(i, 5, 48, 20, 5, F.INK)
			F.box(i, 6, 49, 18, 3, F.tone(STONE, 0.1))
			F.box(i, 6, 2, 4, 47, F.INK)
			F.box(i, 7, 3, 2, 46, F.tone(WOOD, 0.1))
			F.box(i, 6, 2, 18, 4, F.INK)
			F.box(i, 7, 3, 16, 2, F.tone(WOOD, 0.25))
			F.box(i, 9, 34, 5, 4, F.tone(COPPER, 0.2))
			return i
		"boiler":
			var i := F.blank(46, 56)
			F.box(i, 29, 0, 8, 24, F.INK)      # труба
			F.box(i, 30, 0, 6, 24, F.tone(CLAY, -0.05))
			F.box(i, 30, 0, 2, 24, F.tone(CLAY, 0.3))
			F.box(i, 6, 18, 38, 37, F.INK)
			for y in range(19, 54):
				for x in range(7, 43):
					var row := (y - 19) / 4
					var seam := (y - 19) % 4 == 3 or (x + row % 2 * 4) % 8 == 7
					i.set_pixel(x, y, Color("4a2c20") if seam else F.tone(BRICK, 0.26 - (x - 7) * 0.012 + (F.h(x / 8, row, 71) - 0.5) * 0.2))
			F.box(i, 6, 18, 38, 3, F.tone(COPPER, 0.1))
			F.box(i, 6, 18, 38, 1, F.tone(COPPER, 0.5))
			F.ell(i, 26, 42, 9, 9, F.INK)
			F.ell(i, 26, 42, 7.6, 7.6, Color("2a1210"))
			F.box(i, 17, 44, 19, 8, Color("2a1210"))
			return i
		"dynamo":
			var i := F.blank(44, 36)
			F.box(i, 2, 28, 40, 7, F.INK)
			F.box(i, 3, 29, 38, 5, F.tone(WOOD, 0.0))
			F.box(i, 3, 29, 38, 1, F.tone(WOOD, 0.35))
			for x in range(4, 40):      # медная обмотка
				var h := 11.0 if x in range(9, 35) else 7.0
				for y in range(int(17 - h), int(17 + h)):
					var d := (y - 17.0) / h
					var col := F.tone(COPPER, 0.34 - d * 0.42 - (0.26 if x % 3 == 0 else 0.0)) if x in range(9, 35) else F.tone(IRON, 0.3 - d * 0.4)
					i.set_pixel(x, y, F.INK if absf(d) > 0.93 else col)
			return i
		"bulb":
			var i := F.blank(24, 48)
			F.ell(i, 12, 44, 8, 3, F.tone(IRON, -0.2))
			F.box(i, 11, 20, 3, 24, F.tone(COPPER, -0.1))
			F.box(i, 11, 20, 1, 24, F.tone(COPPER, 0.35))
			F.box(i, 8, 17, 9, 4, F.tone(COPPER, 0.1))
			F.ell(i, 12, 9.5, 8.4, 9, F.INK)
			F.ell(i, 12, 9.5, 7.4, 8, Color("8fa8a8"))
			F.ell(i, 9.6, 6.5, 2.4, 2.8, Color("dcefef"))
			F.line(i, Vector2(9, 16), Vector2(11, 9), 1, Color("5a3a28"))
			F.line(i, Vector2(15, 16), Vector2(13, 9), 1, Color("5a3a28"))
			return i
		"heater":
			var i := F.blank(38, 34)
			F.box(i, 1, 6, 36, 25, F.INK)
			F.box(i, 2, 7, 34, 23, F.tone(IRON, -0.12))
			F.box(i, 2, 7, 34, 3, F.tone(IRON, 0.35))
			F.box(i, 5, 12, 28, 15, Color("241414"))
			for x in [4, 31]:
				F.box(i, x, 31, 3, 3, F.tone(IRON, -0.3))
			return i
		"jar":
			var i := F.blank(32, 40)
			F.lathe(i, 16, 8, F.curve([[0, 5.0], [4, 7.0], [12, 13.0], [22, 12.0], [30, 7.0]]), CLAY, 0.6)
			F.box(i, 12, 4, 9, 5, F.tone(COPPER, 0.05))
			F.box(i, 12, 4, 9, 1, F.tone(COPPER, 0.5))
			F.box(i, 15, 0, 3, 5, F.tone(COPPER, 0.2))
			for x in range(6, 27, 4):
				F.px(i, x, 19, Color("2f6a78"))
				F.px(i, x + 1, 20, Color("2f6a78"))
				F.px(i, x + 2, 19, Color("2f6a78"))
			return i
		"spire":
			var i := F.blank(24, 70)
			F.box(i, 4, 63, 16, 6, F.tone(STONE, 0.0))
			F.box(i, 4, 63, 16, 1, F.tone(STONE, 0.4))
			F.box(i, 10, 0, 4, 64, F.INK)
			F.box(i, 11, 0, 2, 64, F.tone(COPPER, 0.16))
			F.box(i, 11, 0, 1, 64, F.tone(COPPER, 0.5))
			for y in [14, 34, 52]:
				F.ell(i, 12, y, 5, 3, F.INK)
				F.ell(i, 12, y - 0.6, 4, 2.2, Color("ece0c8"))
			return i
	return F.blank(8, 8)


# тополь: кадка и дерево в четырёх возрастах
static func poplar(age: int) -> Image:
	var i := F.blank(32, 66)
	F.box(i, 7, 50, 18, 15, F.INK)
	F.box(i, 8, 51, 16, 13, F.tone(WOOD, -0.05))
	for x in range(8, 24, 4):
		F.box(i, x, 51, 1, 13, F.tone(WOOD, -0.3))
	F.box(i, 7, 54, 18, 2, F.tone(IRON, 0.1))
	F.box(i, 9, 50, 14, 2, Color("4a3020"))
	var tall: int = [5, 16, 30, 46][age]
	F.box(i, 15, 50 - tall, 2 if age < 3 else 3, tall, Color("cdbf9c") if age > 1 else Color("8a9a58"))
	for k in 6 + age * 60:
		var u := F.h(k, 1, 640 + age)
		var y := 50.0 - tall * (0.24 + 0.8 * u)
		var wide: float = [3.0, 5.0, 7.0, 9.5][age] * sin(PI * clampf(u * 0.9 + 0.1, 0.0, 1.0)) + 1.0
		var x := 15.5 + (F.h(k, 2, 641) * 2.0 - 1.0) * wide
		var c: Color = [Color("4f8a4a"), Color("6fae58"), Color("3a6a42"), Color("93c866")][k % 4]
		F.box(i, int(x), int(y), 2, 2, F.tone(c, 0.14 - (x - 15.0) * 0.02))
	return F.rim(i)


# значок для панели и верстака
static func icon(id: String) -> Image:
	var n := 1
	match id:
		"shaft": return shaft([true, false, true, false], 0)
		"belt": return belt(0, 0)
		"wire": return wire([true, false, true, false])
		"pipe": return pipe([true, false, true, false], false)
		"poplar": return poplar(3)
	if id in ["fan", "vat", "furnace", "engine"]:
		return load("res://foundry.gd").icon(id)
	if id in ["rail", "stop", "winch", "cart"]:
		return load("res://rails.gd").icon(id)
	if id in ["cauldron", "mixer"]:
		return load("res://mixer.gd").icon(id)
	var i := body(id)
	var add := func(p: Image, x: float, y: float) -> void:
		i.blend_rect(p, Rect2i(Vector2i.ZERO, p.get_size()), Vector2i(int(x - p.get_width() * 0.5), int(y - p.get_height() * 0.5)))
	match id:
		"waterwheel": add.call(paddle(n), 28, 25)
		"crank": add.call(hand_wheel(n), 15, 14)
		"windshaft": add.call(cog(9.0, 10, n, WOOD), 16, 48)
		"gearbox":
			add.call(cog(8.0, 10, n, IRON), 12, 20)
			add.call(cog(6.0, 8, n, COPPER), 26, 22)
		"loader", "unloader":
			F.line(i, Vector2(17, 9), Vector2(12, 1), 3, F.tone(COPPER, 0.1))
			F.line(i, Vector2(12, 1), Vector2(24, 3), 3, F.tone(COPPER, 0.3))
		"sorter": add.call(dial(1), 18, 13)
		"grindstone": add.call(wheel(0), 20, 19)
		"mill": add.call(top_stone(0), 24, 27)
		"lift": F.box(i, 8, 38, 26, 4, F.tone(WOOD, 0.3))
		"siren": add.call(bell(), 18, 14)
		"saw": add.call(blade(n), 22, 9)
		"drill": add.call(bit(n), 19, 8)
		"press": add.call(head(), 20, 20)
	return i


# точильный круг
static func wheel(n: int) -> Image:
	var i := F.blank(30, 30)
	for y in 30:
		for x in 30:
			var d := Vector2(x - 14.5, y - 14.5)
			if d.length() > 14.0:
				continue
			var a := fposmod(d.angle() / TAU * 6.0 - n / float(PHASES), 1.0)
			i.set_pixel(x, y, F.INK if d.length() > 13.0 else F.tone(STONE, 0.3 - (d.x + d.y) * 0.012 - (0.2 if a < 0.16 and d.length() > 4.0 else 0.0)))
	F.ell(i, 14.5, 14.5, 3, 3, F.tone(IRON, 0.1))
	return i


# верхний жёрнов сверху-сбоку: видно, как едут насечки
static func top_stone(n: int) -> Image:
	var i := F.blank(38, 20)
	F.ell(i, 18.5, 12, 18, 7, F.INK)
	F.box(i, 1, 7, 36, 5, F.INK)
	F.ell(i, 18.5, 11.4, 17, 6, F.tone(STONE, -0.12))
	F.box(i, 2, 7, 34, 4, F.tone(STONE, -0.05))
	F.ell(i, 18.5, 7, 18, 6.6, F.INK)
	F.ell(i, 18.5, 6.6, 17, 5.8, F.tone(STONE, 0.3))
	for k in 6:
		var v := Vector2.from_angle(TAU * (k + n / float(PHASES)) / 6.0)
		F.line(i, Vector2(18.5, 6.6) + v * Vector2(5, 1.8), Vector2(18.5, 6.6) + v * Vector2(15, 5.0), 1, F.tone(STONE, -0.2))
	F.ell(i, 18.5, 6.6, 3.4, 1.8, Color("d8b04a"))
	return i


static func bell() -> Image:
	var i := F.blank(18, 20)
	F.lathe(i, 9, 2, F.curve([[0, 2.0], [4, 5.0], [11, 6.0], [14, 8.0]]), F.GOLD, 0.6)
	F.ell(i, 9, 17, 2, 2, F.tone(IRON, -0.1))
	return i


# круг сортировщика со стрелкой: way 0 вправо, 1 вниз, 2 влево, 3 вверх
static func dial(way: int) -> Image:
	var i := F.blank(22, 22)
	F.ell(i, 10.5, 10.5, 10, 10, F.INK)
	F.ell(i, 10.5, 10.5, 9, 9, F.tone(COPPER, 0.1))
	F.ell(i, 10.5, 10.5, 7, 7, F.tone(IRON, 0.3))
	var v := Vector2.from_angle(way * PI / 2.0)
	var o := v.orthogonal()
	var m := Vector2(10.5, 10.5)
	F.line(i, m - v * 5.0, m + v * 5.0, 2, Color("8a2f28"))
	F.line(i, m + v * 6.0, m + v * 2.0 + o * 4.0, 2, Color("8a2f28"))
	F.line(i, m + v * 6.0, m + v * 2.0 - o * 4.0, 2, Color("8a2f28"))
	return i


# рука из двух колен с ухватом. a — угол, reach — вылет
static func _arm(c: CanvasItem, from: Vector2, to: Vector2) -> void:
	var elbow := (from + to) * 0.5 + Vector2(0, -20.0)
	for q in [[Color("241a2b"), 8.0], [COPPER, 5.0], [COPPER.lightened(0.35), 1.5]]:
		c.draw_polyline(PackedVector2Array([from, elbow, to]), q[0], q[1])
	c.draw_circle(elbow, 5.0, Color("241a2b"))
	c.draw_circle(elbow, 3.5, IRON.lightened(0.25))
	for x in [-1, 1]:
		c.draw_line(to, to + Vector2(x * 6, 5), Color("241a2b"), 4.0)
		c.draw_line(to, to + Vector2(x * 6, 5), IRON.lightened(0.2), 2.0)


static func head() -> Image:
	var i := F.blank(24, 14)
	F.box(i, 9, 0, 6, 6, F.tone(IRON, 0.2))
	F.box(i, 0, 5, 24, 9, F.INK)
	F.box(i, 1, 6, 22, 7, F.tone(IRON, 0.02))
	F.box(i, 1, 6, 22, 2, F.tone(IRON, 0.45))
	return i


# ---------- кадр ----------

static func _sides(k: String, list: Array) -> Array:
	var g = G()
	return g.DIRS.map(func(d): return g.kind(g.key(g.cell(k) + d)) in list)


static func _bits(a: Array) -> String:
	return "".join(a.map(func(b): return "1" if b else "0"))


static func _chunk(c: CanvasItem, p: Vector2, r: String) -> void:
	var col: Color = RES[r]
	var w := Vector2(15, 7) if r in ["wood", "brick", "iron", "copper"] else Vector2(11, 9)
	c.draw_rect(Rect2((p - w * 0.5).round() - Vector2(1.5, 1.5), w + Vector2(3, 3)), Color("241a2b"))
	c.draw_rect(Rect2((p - w * 0.5).round(), w), col)
	c.draw_rect(Rect2((p - w * 0.5).round(), Vector2(w.x, 2)), col.lightened(0.35))
	if r == "wood":
		c.draw_rect(Rect2((p - w * 0.5).round() + Vector2(w.x - 3, 0), Vector2(3, w.y)), Color("ecc890"))
	elif r in ["ore", "ore_cu", "grit", "grit_cu"]:      # жилка
		c.draw_rect(Rect2((p - w * 0.5).round() + Vector2(2, 3), Vector2(4, 2)), Color("ff9a58") if not r.ends_with("cu") else Color("8af0c0"))
		c.draw_rect(Rect2((p - w * 0.5).round() + Vector2(7, 5), Vector2(3, 2)), Color("ff9a58") if not r.ends_with("cu") else Color("8af0c0"))


# лежит плашмя: рисуется до людей и вещей
static func ground(g, c: CanvasItem, k: String, at: Vector2, id: String) -> void:
	var gg = G()
	var run: bool = gg.runs(k)
	var speed: int = gg.net_of(k).get("speed", 1)
	var n := int(g.time * 9.0 * speed) % PHASES if run else 0
	match id:
		"rail", "stop":
			gg.Rails.ground(g, c, k, at, id)
		"shaft":
			var s := _sides(k, gg.POWER + gg.LOAD.keys())
			flat(c, tex("shaft%s%d" % [_bits(s), n], func(): return shaft(s, n)), at)
		"belt":
			var q: Dictionary = gg.of(k)
			var d := int(q.get("dir", 0)) % 4
			flat(c, tex("belt%d%d" % [d, n], func(): return belt(d, n)), at)
			var v := Vector2(gg.DIRS[d])
			for it in q.get("ride", []):
				parcel(g, c, at - Vector2(0, 26) + v * (float(it[1]) - 0.5) * 48.0, it[0])
		"wire":
			var s := _sides(k, gg.VOLTS)
			flat(c, tex("wire" + _bits(s), func(): return wire(s)), at)
			var w: Dictionary = gg.wire_of(k)
			if not w.is_empty() and w["on"]:
				for d in 4:
					if s[d]:
						var u := fposmod(g.time * 2.2 + (hash(k) + d) % 7 * 0.14, 1.0)
						var p := at - Vector2(0, 24) + Vector2(gg.DIRS[d]) * u * 24.0
						c.draw_rect(Rect2(p.round() - Vector2(2, 2), Vector2(4, 4)), Color(0.75, 0.95, 1.0, 0.95))
						c.draw_circle(p, 6.0, Color(0.5, 0.85, 1.0, 0.22))
		"pipe":
			var s := _sides(k, ["pipe", "boiler"])
			var hot: bool = gg.pipes.any(func(p): return p["on"] and k in p["cells"])
			flat(c, tex("pipe%s%s" % [_bits(s), hot], func(): return pipe(s, hot)), at)
			if hot:
				c.draw_rect(Rect2(at - Vector2(24, 48), Vector2(48, 48)), Color(1.0, 0.5, 0.2, 0.07 + 0.04 * sin(g.time * 2.0 + hash(k) % 7)))


# в какой стороне сундук (или лента)
static func _toward(gg, k: String, chest: bool) -> Vector2:
	for d: Vector2i in gg.DIRS:
		var n: String = gg.key(gg.cell(k) + d)
		if chest and gg.U().lot["blocks"].get(n, [""])[0] in gg.U().Furnish.CHESTS or not chest and gg.kind(n) in ["belt", "sorter"]:
			return Vector2(d) * Vector2(1.0, 0.7)
	return Vector2(0.0, 0.3)


# стоит на полу
static func stand(g, c: CanvasItem, k: String, at: Vector2, id: String) -> void:
	var gg = G()
	var q: Dictionary = gg.of(k)
	var run: bool = gg.runs(k)
	var speed: int = gg.net_of(k).get("speed", 1)
	var t: float = g.time
	var n := int(t * 9.0 * speed) % PHASES if run else 0
	var back := (PHASES - n) % PHASES
	if id == "poplar":
		var grow := float(q.get("grow", 0.0))
		var age := clampi(int(grow), 0, 3)
		var s := tex("poplar%d" % age, func(): return poplar(age))
		put(c, s, at)
		return
	if id in ["fan", "vat", "furnace", "engine"]:
		gg.Foundry.stand(g, c, k, at, id, n)
		return
	if id == "winch":
		gg.Rails.stand(g, c, k, at)
		return
	if id in ["cauldron", "mixer"]:
		gg.Mixer.stand(g, c, k, at, id)
		return
	var b := tex("body_" + id, func(): return body(id))
	match id:
		"waterwheel":
			var p := at + Vector2(0, -41)
			mid(c, tex("paddle%d" % (n if run else 0), func(): return paddle(n if run else 0)), p)
			put(c, b, at)
			for x in 9:      # вода бежит по жёлобу всегда
				var u := fposmod(t * 1.6 + x * 0.37, 1.0)
				c.draw_rect(Rect2((at + Vector2(-37 + x * 8.4 + u * 6.0, -20 + (x % 2) * 2)).round(), Vector2(7, 3)), Color("8fdcf0") if x % 3 else Color("e4fbff"))
			c.draw_rect(Rect2(at + Vector2(-38, -17), Vector2(76, 3)), Color(0.18, 0.5, 0.68, 0.9))
			for x in 6:      # струя сверху и брызги
				var u := fposmod(t * 2.4 + x * 0.17, 1.0)
				c.draw_rect(Rect2((at + Vector2(-34 + (x % 3) * 3, -90 + u * 66)).round(), Vector2(2.5, 9)), Color(0.75, 0.94, 1.0, 0.85))
				c.draw_rect(Rect2((at + Vector2(-32 + (x - 2) * 5 * u, -22 - 16.0 * u * (1.0 - u) * 4.0)).round(), Vector2(3, 3)), Color(0.85, 0.97, 1.0, 0.9 * (1.0 - u)))
		"crank":
			put(c, b, at)
			var a := n if float(q.get("wound", 0.0)) > 0.0 else 0
			var full := int(t * 10.0) % (PHASES * 2) if float(q.get("wound", 0.0)) > 0.0 else a
			mid(c, tex("hand%d" % full, func(): return hand_wheel(full)), at + Vector2(0, -34))
		"windshaft":
			put(c, b, at)
			for y in 16:      # вертикальный вал с винтовой лентой
				var w := posmod(y * 4 - n * 2, 16) < 6
				c.draw_rect(Rect2(at + Vector2(-6, -98 + y * 5), Vector2(12, 5)), Color("d07a3c") if w else Color("9a5c38"))
				c.draw_rect(Rect2(at + Vector2(-6, -98 + y * 5), Vector2(3, 5)), Color("ecb074") if w else Color("bc7c50"))
			mid(c, tex("cogw%d" % n, func(): return cog(9.0, 10, n, WOOD)), at + Vector2(0, -26))
			if run:
				for x in 3:
					var u := fposmod(t * 1.4 + x * 0.33, 1.0)
					c.draw_rect(Rect2((at + Vector2(-30 + u * 60, -84 + x * 9)).round(), Vector2(12, 1.5)), Color(0.9, 0.95, 1.0, 0.4 * sin(u * PI)))
		"gearbox":
			put(c, b, at)
			mid(c, tex("cog8%d" % n, func(): return cog(8.0, 10, n, IRON)), at + Vector2(-9, -22))
			mid(c, tex("cog6%d" % back, func(): return cog(6.0, 8, back, COPPER)), at + Vector2(13, -19))
			for x in 3:
				c.draw_rect(Rect2(at + Vector2(-10 + x * 8, -46), Vector2(5, 5)), Color("241a2b"))
				c.draw_rect(Rect2(at + Vector2(-9 + x * 8, -45), Vector2(3, 3)), Color("ffd86a") if x < int(q.get("speed", 1)) else Color("4a4456"))
		"saw":
			mid(c, tex("blade%d" % n, func(): return blade(n)), at + Vector2(0, -34))
			put(c, b, at)
			if run and q.get("busy", false):
				var u: float = clampf(float(q.get("t", 0.0)) / gg.EVERY["saw"], 0.0, 1.0)
				var p := at + Vector2(lerpf(-26, 26, u), -34)
				c.draw_rect(Rect2(p + Vector2(-20, -7), Vector2(40, 12)), Color("241a2b"))
				c.draw_rect(Rect2(p + Vector2(-18, -5), Vector2(36, 8)), Color("d8c8a0"))
				c.draw_rect(Rect2(p + Vector2(-18, -5), Vector2(36, 2)), Color("f4e8c8"))
				for x in 7:      # опилки веером
					var w := fposmod(t * 3.0 + x * 0.143, 1.0)
					c.draw_rect(Rect2((at + Vector2(8 + w * (12 + x * 4), -34 - 26.0 * w + 50.0 * w * w)).round(), Vector2(3, 3)), Color(0.95, 0.8, 0.5, 1.0 - w))
			_tray(c, q, at)
		"drill":
			var d: Vector2i = gg.face(k)
			var v := Vector2(d) if d != Vector2i.ZERO else Vector2.UP
			var work: bool = run and q.get("busy", false)
			var push := (3.0 * sin(t * 14.0) if work else 0.0)
			var tb := tex("bit%d" % n, func(): return bit(n))
			if v.y < 0.0:
				_bit(c, tb, at + Vector2(0, -34) + v * (14.0 + push), v)
				put(c, b, at)
			else:
				put(c, b, at)
				_bit(c, tb, at + Vector2(0, -22) + v * (22.0 + push), v)
			if work:
				var tip := at + Vector2(0, -30) + v * 38.0
				for x in 8:      # крошка и искры
					var w := fposmod(t * 2.6 + x * 0.125, 1.0)
					var o := Vector2(sin(x * 2.4) * 24.0 * w, -18.0 * w + 40.0 * w * w) - v * 8.0 * w
					c.draw_rect(Rect2((tip + o).round(), Vector2(4, 4) if x % 3 else Vector2(2, 2)), Color(Color("a09a98") if x % 3 else Color("ffd060"), 1.0 - w))
			_tray(c, q, at)
		"press":
			put(c, b, at)
			var u := 0.0
			if run and q.get("busy", false):
				u = fposmod(float(q.get("t", 0.0)) / gg.Foundry.span(q) * 5.0, 1.0)
			var down: float = 20.0 * (smoothstep(0.0, 0.7, u) if u < 0.7 else 1.0 - smoothstep(0.78, 1.0, u))
			if run and q.get("busy", false):
				var col: Color = (RES["ore"] if int(q.get("mode", 0)) == 1 else RES["clay"]).lerp(RES["grit"] if int(q.get("mode", 0)) == 1 else RES["brick"], float(q.get("t", 0.0)) / gg.Foundry.span(q))
				var high: float = 11.0 - 5.0 * float(q.get("t", 0.0)) / gg.Foundry.span(q)
				c.draw_rect(Rect2(at + Vector2(-13, -16 - high), Vector2(26, high)), col.darkened(0.3))
				c.draw_rect(Rect2(at + Vector2(-13, -16 - high), Vector2(26, 3)), col.lightened(0.25))
			mid(c, tex("head", func(): return head()), at + Vector2(0, -52 + down))
			if u > 0.68 and u < 0.86:
				for x in [-1, 1]:
					StArt.steam(c, at + Vector2(x * 20, -18), t * 2.0, 0.8)
			_tray(c, q, at)
		"bunker":
			put(c, b, at)
			for x in 6:
				_chunk(c, at + Vector2(-19 + x * 7.6, -32 - (x % 2) * 3), ["stone", "wood", "brick", "iron", "clay", "wood"][x])
			c.draw_rect(Rect2(at + Vector2(-26, -29), Vector2(52, 4)), Color("b87a48"))
			for p in gg.pops:
				if p["k"] == k:
					if p.has("p"):
						parcel(g, c, at + Vector2(0, -44 - 30.0 * (1.0 - float(p["t"]))), p["p"])
					else:
						_chunk(c, at + Vector2(0, -44 - 30.0 * (1.0 - float(p["t"]))), p["r"])
		"pump":
			put(c, b, at)
			var go: bool = run and q.get("busy", false)
			var u := 0.5 + 0.5 * sin(t * 5.0 * speed) if run else 0.0
			c.draw_line(at + Vector2(-19, -78), at + Vector2(-8, -72 + 14.0 * u), Color("241a2b"), 6.0)      # коромысло и поршень
			c.draw_line(at + Vector2(-19, -78), at + Vector2(-8, -72 + 14.0 * u), WOOD.lightened(0.2), 3.0)
			c.draw_line(at + Vector2(-8, -72 + 14.0 * u), at + Vector2(-8, -38), IRON.lightened(0.2), 3.0)
			for x in 4:
				var w := fposmod(t * 0.9 + x * 0.25, 1.0) if run else x * 0.25
				c.draw_rect(Rect2((at + Vector2(-22 + x * 8, -41 + sin(t * 4.0 + x) * (1.0 if run else 0.0))).round(), Vector2(6, 2)), Color("bfeefa"))
				if go:      # вода бежит по трубе вверх
					c.draw_rect(Rect2((at + Vector2(13, -8 - w * 88.0)).round(), Vector2(4, 9)), Color(0.6, 0.9, 1.0, 0.85))
		"grindstone":
			mid(c, tex("wheel%d" % n, func(): return wheel(n)), at + Vector2(0, -34))
			put(c, b, at)
			if run and q.get("busy", false):
				var p := at + Vector2(-15, -50)
				var w := sin(t * 2.0) * 5.0
				c.draw_line(p + Vector2(-20 + w, -10), p + Vector2(8 + w, 2), Color("241a2b"), 6.0)      # клинок ходит по кругу
				c.draw_line(p + Vector2(-20 + w, -10), p + Vector2(8 + w, 2), Color("d8e2ee"), 3.0)
				c.draw_line(p + Vector2(-28 + w, -13), p + Vector2(-20 + w, -10), Color("7a4a2c"), 6.0)
				for x in 9:
					var v := fposmod(t * 3.2 + x * 0.111, 1.0)
					c.draw_rect(Rect2((p + Vector2(6 - v * (14 + x * 3), 2 + 34.0 * v * v - 14.0 * v)).round(), Vector2(3, 3)), Color(1.0, 0.86 - 0.3 * v, 0.4, 1.0 - v))
		"mill":
			put(c, b, at)
			mid(c, tex("stone%d" % n, func(): return top_stone(n)), at + Vector2(0, -44))
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-17, -84), at + Vector2(17, -84), at + Vector2(5, -58), at + Vector2(-5, -58)]), Color("241a2b"))
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-14, -82), at + Vector2(14, -82), at + Vector2(3, -60), at + Vector2(-3, -60)]), WOOD.lightened(0.12))
			if gg.Chores.grain > 0:
				c.draw_rect(Rect2(at + Vector2(-13, -85), Vector2(26, 4)), Color("e4bc54"))
			if run and q.get("busy", false):
				for x in 6:
					var w := fposmod(t * 2.0 + x * 0.17, 1.0)
					c.draw_rect(Rect2((at + Vector2(sin(x * 3.0) * 2.0, -60 + w * 12.0)).round(), Vector2(2, 3)), Color("f0d070"))
					c.draw_rect(Rect2((at + Vector2(-9 + x * 3.6, -38 + w * 11.0)).round(), Vector2(3, 3)), Color(1, 0.98, 0.9, 1.0 - w * 0.6))
			var box := at + Vector2(0, -24)      # лоток с мукой на тумбе, не на полу
			c.draw_rect(Rect2(box + Vector2(-17, -5), Vector2(34, 14)), Color("241a2b"))
			c.draw_rect(Rect2(box + Vector2(-15, 0), Vector2(30, 7)), WOOD.lightened(0.15))
			c.draw_rect(Rect2(box + Vector2(-15, -3), Vector2(30, 4)), Color("f6efde"))
		"feeder":
			put(c, b, at)
			for x in 5:      # ковши ползут вверх с кормом
				var w := fposmod(x * 0.2 + (t * 0.35 * speed if run else 0.0), 1.0)
				var p := at + Vector2(15, -6 - w * 84.0)
				c.draw_rect(Rect2((p + Vector2(-7, -6)).round(), Vector2(14, 8)), Color("241a2b"))
				c.draw_rect(Rect2((p + Vector2(-6, -5)).round(), Vector2(12, 6)), IRON.lightened(0.1))
				c.draw_rect(Rect2((p + Vector2(-5, -8)).round(), Vector2(10, 3)), Color("e4bc54"))
			mid(c, tex("cogf%d" % n, func(): return cog(5.0, 8, n, IRON)), at + Vector2(-14, -16))
		"lift":
			var go: bool = run and q.get("busy", false)
			var u := clampf(float(q.get("t", 0.0)) / gg.Chores.EVERY["lift"], 0.0, 1.0) if go else 0.0
			var y := -8.0 - 74.0 * smoothstep(0.15, 1.0, u)
			for x in [-1, 1]:
				c.draw_line(at + Vector2(x * 8, -100), at + Vector2(x * 8, y), Color("cdb58a"), 2.0)
			c.draw_rect(Rect2(at + Vector2(-20, y), Vector2(40, 7)), Color("241a2b"))
			c.draw_rect(Rect2(at + Vector2(-18, y + 1), Vector2(36, 4)), WOOD.lightened(0.25))
			if q.has("load"):
				parcel(g, c, at + Vector2(0, y - 6), q["load"][0])
			elif go:
				mid(c, tex("crate_front", func(): return crate(false)), at + Vector2(0, y - 10))
			put(c, b, at)
			mid(c, tex("cogl%d" % n, func(): return cog(7.0, 10, n, COPPER)), at + Vector2(0, -98))
		"siren":
			put(c, b, at)
			var loud: bool = gg.Chores.ring > 0.0
			var swing := sin(t * (26.0 if loud else 1.6)) * (0.5 if loud else 0.05)
			c.draw_set_transform(at + Vector2(6, -74), swing, Vector2.ONE * K)
			c.draw_texture(tex("bell", func(): return bell()), Vector2(-9, 0))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var ready: bool = not q.get("off", false) and gg.Chores.alert(g, gg.Chores.ZAP, false)
			c.draw_circle(at + Vector2(-5, -30), 3.5, Color("241a2b"))
			c.draw_circle(at + Vector2(-5, -30), 2.5, Color("8fe8a0") if ready else Color("d06050"))
			if loud:
				for x in 3:
					c.draw_arc(at + Vector2(6, -60), 20.0 + 10.0 * x + fposmod(t * 30.0, 10.0), -0.8, 0.8, 10, Color(1.0, 0.86, 0.5, 0.7 - 0.2 * x), 2.0)
					c.draw_arc(at + Vector2(6, -60), 20.0 + 10.0 * x + fposmod(t * 30.0, 10.0), PI - 0.8, PI + 0.8, 10, Color(1.0, 0.86, 0.5, 0.7 - 0.2 * x), 2.0)
		"sorter":
			put(c, b, at)
			var way := int(q.get("way", 0)) % 4
			if q.has("load"):      # крутится, пока решает
				way = int(t * 10.0) % 4 if run and float(q["load"][1]) < 1.0 else way
			mid(c, tex("dial%d" % way, func(): return dial(way)), at + Vector2(0, -26))
			if q.has("load"):
				parcel(g, c, at + Vector2(0, -34), q["load"][0])
		"loader":
			put(c, b, at)
			var u := clampf(float(q.get("t", 0.0)) / gg.Depot.ARM, 0.0, 1.0)
			var work: bool = run and q.get("busy", false)
			var a := _toward(gg, k, true) if not work or u < 0.55 else _toward(gg, k, false)
			var o := _toward(gg, k, true).lerp(_toward(gg, k, false), smoothstep(0.5, 0.95, u)) if work else a
			_arm(c, at + Vector2(0, -30), at + Vector2(0, -34) + o * 30.0)
		"unloader":
			put(c, b, at)
			var u := float(q["load"][1]) if q.has("load") else 0.0
			var o := _toward(gg, k, false).lerp(_toward(gg, k, true), smoothstep(0.1, 0.9, u))
			if q.has("load"):
				parcel(g, c, at + Vector2(0, -24) + o * 30.0, q["load"][0])
			_arm(c, at + Vector2(0, -30), at + Vector2(0, -34) + o * 30.0)
		"boiler":
			put(c, b, at)
			var on: bool = q.get("busy", false)
			var pump := 0.5 + 0.5 * sin(t * 5.0) if on else 0.2      # мехи дышат
			var x0 := at + Vector2(-34, -8)
			c.draw_colored_polygon(PackedVector2Array([x0 + Vector2(20, -8), x0 + Vector2(-6, -14 - 12.0 * pump), x0 + Vector2(-10, -4), x0 + Vector2(-6, 4)]), Color("241a2b"))
			c.draw_colored_polygon(PackedVector2Array([x0 + Vector2(17, -8), x0 + Vector2(-4, -11 - 11.0 * pump), x0 + Vector2(-7, -4), x0 + Vector2(-4, 1)]), Color("a8583a"))
			for y in 3:
				c.draw_line(x0 + Vector2(-4 + y * 6, -11 - 11.0 * pump * (1.0 - y * 0.3) + y), x0 + Vector2(-4 + y * 6, 0 - y * 2), Color("5e2c20"), 1.5)
			if on:
				StArt.flame(c, at + Vector2(5, -7), t, 0.95)
				for x in 5:
					var w := fposmod(t * 0.35 + x * 0.2, 1.0)
					c.draw_circle(at + Vector2(15 + sin(w * 5.0 + x) * 6.0, -84 - w * 40.0), 4.0 + 8.0 * w, Color(0.62, 0.58, 0.6, 0.34 * (1.0 - w)))
			else:
				c.draw_rect(Rect2(at + Vector2(-6, -10), Vector2(24, 4)), Color("5a4038"))
		"dynamo":
			put(c, b, at)
			for x in 5:      # ротор мелькает между обмоток
				var u := fposmod(x * 0.2 + (n / 40.0 if run else 0.0), 1.0)
				c.draw_rect(Rect2(at + Vector2(-19 + u * 38.0, -45), Vector2(3, 34)), Color(1.0, 0.86, 0.6, 0.34))
			mid(c, tex("cog5%d" % n, func(): return cog(5.0, 8, n, IRON)), at + Vector2(-28, -27))
			if run:
				for x in 3:
					if fposmod(t * 3.1 + x * 0.37, 1.0) < 0.3:
						_spark(c, at + Vector2(16 + x * 3, -46), at + Vector2(27, -30 + x * 5), t + x)
		"bulb":
			var on: bool = gg.lit(k)
			put(c, b, at)
			if on:
				var beat := 0.9 + 0.1 * sin(t * 40.0) * sin(t * 7.0)
				var p := at + Vector2(0, -58)
				c.draw_circle(p, 34.0, Color(1.0, 0.86, 0.5, 0.10 * beat))
				c.draw_circle(p, 20.0, Color(1.0, 0.9, 0.6, 0.20 * beat))
				c.draw_circle(p, 9.5, Color(1.0, 0.93, 0.66, 0.92 * beat))
				c.draw_circle(p, 5.0, Color(1, 1, 0.94))
		"heater":
			var on: bool = gg.lit(k)
			put(c, b, at)
			for y in 3:
				var col := Color("ff7a2c").lerp(Color("ffd070"), 0.5 + 0.5 * sin(t * 6.0 + y)) if on else Color("5a4a4a")
				var pts := PackedVector2Array()
				for x in 11:
					pts.append(at + Vector2(-18 + x * 3.6, -29 + y * 7 + (2 if x % 2 else -2)))
				c.draw_polyline(pts, col, 2.5)
			if on:
				c.draw_circle(at + Vector2(0, -22), 32.0, Color(1.0, 0.5, 0.2, 0.12))
				StArt.steam(c, at + Vector2(0, -46), t, 0.3)
		"jar":
			put(c, b, at)
			var u := clampf(float(q.get("charge", 0.0)) / gg.JAR, 0.0, 1.0)
			for x in 5:
				c.draw_rect(Rect2(at + Vector2(-12 + x * 5, -24), Vector2(4, 6)), Color("241a2b"))
				c.draw_rect(Rect2(at + Vector2(-11 + x * 5, -23), Vector2(2.5, 4)), Color("8fe8ff") if u * 5.0 > x + 0.05 else Color("4a4048"))
			if u > 0.05 and fposmod(t * 1.3 + hash(k) % 10 * 0.1, 1.0) < 0.2 + 0.2 * u:
				_spark(c, at + Vector2(0, -58), at + Vector2(9 * sin(t * 9.0), -46), t)
		"spire":
			put(c, b, at)
			if gg.bolt > 0.0:
				for x in 3:
					_spark(c, at + Vector2(sin(x * 9.0 + t * 30.0) * 16.0, -190), at + Vector2(0, -60), t * 3.0 + x, 3.0)
				c.draw_circle(at + Vector2(0, -60), 60.0 * gg.bolt, Color(0.7, 0.92, 1.0, 0.4 * gg.bolt))


# узелок в пути: материал кучкой, еда на лягане, остальное в ящике. Голой еды на ленте не бывает
static func parcel(g, c: CanvasItem, p: Vector2, load: Dictionary) -> void:
	var id := String(load["id"])
	var n: int = load["list"].size()
	if id.begins_with("mat:"):
		var r := id.substr(4)
		if n > 1:
			_chunk(c, p + Vector2(-5, 1), r)
			_chunk(c, p + Vector2(5, 1), r)
			_chunk(c, p + Vector2(0, -6), r)
		else:
			_chunk(c, p, r)
		return
	var food: bool = load["k"] == "food" or id.begins_with("herb:") and id != "herb:jun"
	if food:
		mid(c, tex("lagan", func(): return lagan()), p + Vector2(0, 2))
	else:
		mid(c, tex("crate_back", func(): return crate(true)), p)
	var k := 0.5
	c.draw_set_transform(p + Vector2(0, -7 if food else -8), 0.0, Vector2(k, k))
	G().Depot.Coffer.icon(g, c, load, Vector2.ZERO)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not food:
		mid(c, tex("crate_front", func(): return crate(false)), p)


static func lagan() -> Image:
	var i := F.blank(24, 12)
	F.ell(i, 12, 6.4, 11, 5, F.INK)
	F.ell(i, 12, 5.8, 10, 4.2, Color("e8e2d0"))
	F.ell(i, 12, 5.8, 8, 3, Color("3f8fa8"))
	F.ell(i, 12, 5.8, 6.4, 2.2, Color("f4efe0"))
	return i


static func crate(back: bool) -> Image:
	var i := F.blank(24, 20)
	if back:
		F.box(i, 1, 4, 22, 14, F.INK)
		F.box(i, 2, 5, 20, 12, F.tone(WOOD, -0.45))
		return i
	F.box(i, 1, 11, 22, 8, F.INK)
	for y in 2:
		F.box(i, 2, 12 + y * 3, 20, 2, F.tone(WOOD, 0.2 - y * 0.12))
	for x in [2, 20]:
		F.box(i, x, 11, 2, 7, F.tone(WOOD, 0.38))
	return i


static func _tray(c: CanvasItem, q: Dictionary, at: Vector2) -> void:
	var tray: Array = q.get("tray", [])
	for x in mini(4, tray.size()):
		_chunk(c, at + Vector2(-16 + x * 11, -5 - (x % 2) * 3), tray[x])


static func _bit(c: CanvasItem, t: Texture2D, p: Vector2, v: Vector2) -> void:
	c.draw_set_transform(p, v.angle(), Vector2.ONE * K)
	c.draw_texture(t, -t.get_size() * 0.5)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _spark(c: CanvasItem, a: Vector2, b: Vector2, t: float, w := 1.5) -> void:
	var pts := PackedVector2Array([a])
	var side := (b - a).orthogonal().normalized()
	for x in range(1, 5):
		pts.append(a.lerp(b, x / 5.0) + side * sin(t * 50.0 + x * 2.7) * 5.0 * w / 1.5)
	pts.append(b)
	c.draw_polyline(pts, Color(0.55, 0.85, 1.0, 0.5), w * 2.5)
	c.draw_polyline(pts, Color(0.92, 0.99, 1.0), w)
