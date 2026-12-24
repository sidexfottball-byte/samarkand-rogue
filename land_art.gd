extends RefCounted
# Рисунки земли: бурьян за межой, плетень и столбик, лоза на подпорках, хауз, топчан работника.
# Кисти те же, что у деталей двора (blocks.gd): точка 1.5, свет сверху справа.
const F := preload("res://fine.gd")
const Pix := preload("res://pix.gd")
const K := 1.5
static var _bank := {}


static func _t(name: String, make: Callable) -> ImageTexture:
	if not _bank.has(name):
		_bank[name] = ImageTexture.create_from_image(make.call())
	return _bank[name]


static func _put(c: CanvasItem, t: Texture2D, foot: Vector2, mod := Color.WHITE) -> void:
	var s := t.get_size() * K
	c.draw_texture_rect(t, Rect2((foot - Vector2(s.x * 0.5, s.y)).round(), s), false, mod)


# пустырь: сухая земля, бурьян пучками, камни, колючка
static func _wild(n: int) -> Image:
	var w := 320
	var h := 256
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + n
	for y in h:
		for x in w:
			var v := F.h(x / 5, y / 4, n) * 0.5 + F.h(x, y, n + 3) * 0.5
			im.set_pixel(x, y, F.tone(Color("7d5f3a"), (v - 0.5) * 0.22 - 0.10))
	for k in 34:
		var at := Vector2i(rng.randi_range(6, w - 12), rng.randi_range(8, h - 6))
		var s := rng.randi_range(3, 8)
		F.ell(im, at.x, at.y + s * 0.4, s + 1.0, s * 0.5, Color(0.12, 0.08, 0.05, 1.0).lerp(Color("5a4228"), 0.6))
		F.ell(im, at.x, at.y, s, s * 0.66, Color("8d8578"))
		F.ell(im, at.x + s * 0.2, at.y - s * 0.22, s * 0.6, s * 0.34, Color("b0a898"))
	var spots := []
	for k in 330:
		spots.append(Vector2i(rng.randi_range(3, w - 4), rng.randi_range(14, h - 2)))
	spots.sort_custom(func(a, b): return a.y < b.y)
	for at: Vector2i in spots:
		var tone: Color = [Color("5f7a3a"), Color("7a8a40"), Color("8f8a48"), Color("4d6a36"), Color("a39550")][rng.randi() % 5]
		F.ell(im, at.x, at.y, 5.0, 1.8, F.tone(Color("5a4228"), -0.12))
		for q in rng.randi_range(4, 8):
			var lean := rng.randf_range(-4.5, 4.5)
			var tall := rng.randf_range(5.0, 13.0)
			F.line(im, Vector2(at.x + lean * 0.3, at.y), Vector2(at.x + lean, at.y - tall), 1, F.tone(tone, rng.randf_range(-0.2, 0.16)))
			if rng.randf() < 0.2:
				F.px(im, int(at.x + lean), int(at.y - tall) - 1, Color("d8c070") if rng.randf() < 0.6 else Color("c86a8a"))
	return im


static func wild(c: CanvasItem, r: Rect2, n: int) -> void:
	c.draw_texture_rect(_t("wild%d" % n, func(): return _wild(n)), r, false, Color(0.84, 0.84, 0.88))


# старый плетень на меже
static func _edge(side: bool) -> Image:
	if side:
		var i := F.blank(8, 36)
		for y in range(4, 36):
			F.box(i, 2, y, 4, 1, F.tone(Color("7a5230"), 0.10 if y % 4 < 2 else -0.14))
			F.px(i, 5, y, F.tone(Color("7a5230"), 0.24 if y % 4 < 2 else 0.0))
		F.box(i, 1, 0, 5, 8, Color("5a3820"))
		F.box(i, 4, 0, 2, 8, Color("8a5c36"))
		F.box(i, 1, 0, 5, 1, Color("a8743e"))
		return F.rim(i)
	var i := F.blank(34, 22)
	for y in range(5, 19):
		for x in 34:
			var weave := ((x / 4) + (y / 3)) % 2 == 0
			F.px(i, x, y, F.tone(Color("7a5230"), (0.16 if weave else -0.12) + (F.h(x, y, 4) - 0.5) * 0.12))
	for x in [2, 13, 24]:
		F.box(i, x, 1, 4, 21, Color("5a3820"))
		F.box(i, x + 2, 1, 2, 21, Color("8a5c36"))
		F.box(i, x, 1, 4, 1, Color("a8743e"))
	return F.rim(i)


static func edge(c: CanvasItem, at: Vector2, side: bool) -> void:
	_put(c, _t("edge%s" % side, func(): return _edge(side)), at)


# столбик маклера с дощечкой и монетой: землю можно купить
static func _post() -> Image:
	var i := F.blank(30, 34)
	F.box(i, 13, 8, 4, 26, Color("5a3820"))
	F.box(i, 15, 8, 2, 26, Color("8a5c36"))
	F.box(i, 2, 4, 26, 14, Color("6a4326"))
	F.box(i, 3, 5, 24, 12, Color("d9b06a"))
	F.box(i, 3, 5, 24, 1, Color("f0d090"))
	F.box(i, 3, 16, 24, 1, Color("a87a40"))
	for k in 3:
		F.box(i, 6, 8 + k * 3, [8, 6, 7][k], 1, Color("6a4326"))
	F.ell(i, 21.5, 10.5, 3.6, 3.6, Color("8a5a18"))
	F.ell(i, 21.5, 10.2, 2.9, 2.9, Color("f2c94c"))
	F.box(i, 20, 9, 2, 1, Color("fff0b0"))
	return F.rim(i)


static func post(c: CanvasItem, at: Vector2, t: float) -> void:
	Pix.shadow(c, at + Vector2(0, -2), 12.0, 0.4)
	_put(c, _t("post", func(): return _post()), at)
	var glint := fposmod(t * 0.5 + at.x * 0.01, 3.0)
	if glint < 0.35:
		c.draw_rect(Rect2(at + Vector2(9, -38), Vector2(3, 3)), Color(1, 1, 0.85, 1.0 - glint / 0.35))


# лоза на деревянных подпорках: stage 0 голая, 1 листья, 2 зелёные гроздья, 3 спелые
static func _vine(stage: int) -> Image:
	var i := F.blank(34, 48)
	var wood := Color("7a5230")
	for x in [3, 28]:
		F.box(i, x, 8, 3, 39, wood)
		F.box(i, x + 2, 8, 1, 39, F.tone(wood, 0.24))
	for y in [9, 18]:
		F.box(i, 1, y, 32, 2, F.tone(wood, -0.05))
		F.box(i, 1, y, 32, 1, F.tone(wood, 0.24))
	# ствол вьётся вверх
	var p := Vector2(16, 47)
	for k in 36:
		p += Vector2(sin(k * 0.45) * 0.8, -1.0)
		F.box(i, int(p.x), int(p.y), 2, 1, F.tone(Color("5a4230"), 0.12 if k % 3 == 0 else -0.05))
	for k in [6, 14, 26][mini(stage, 2)]:
		var at := Vector2(2 + F.h(k, 1, 8) * 29, 5 + F.h(k, 2, 8) * 17)
		var leaf := F.tone(Color("5f9a42"), (F.h(k, 3, 8) - 0.6) * 0.3 + (0.12 if at.x > 17 else 0.0))
		F.ell(i, at.x, at.y, 3.0, 2.3, leaf)
		F.px(i, int(at.x) + 1, int(at.y) - 1, F.tone(leaf, 0.26))
	if stage >= 2:
		for k in 5:
			var at := Vector2(5 + k * 6, 20 + (k % 2) * 4)
			for q in 7:
				var b := at + Vector2([-1.6, 1.6, 0, -1.2, 1.2, 0, 0][q], [0, 0, 1.5, 3, 3, 4.6, 6.4][q])
				var tone := Color("7a3a86") if stage == 3 else Color("88b04a")
				F.ell(i, b.x, b.y, 1.5, 1.5, F.tone(tone, -0.08 if q % 2 == 0 else 0.06))
				F.px(i, int(b.x) + 1, int(b.y) - 1, F.tone(tone, 0.4))
	return F.rim(i)


static func vine(c: CanvasItem, at: Vector2, stage: int, t: float) -> void:
	_put(c, _t("vine%d" % stage, func(): return _vine(stage)), at + Vector2(sin(t * 1.1 + at.x) * 0.5, 0))


# клетка хауза: вода с бликами, по краю каменный борт там, где вода кончается. sides — где тоже вода: верх, право, низ, лево
static func water(c: CanvasItem, at: Vector2, sides: Array, t: float, cell: Vector2i) -> void:
	var r := Rect2(at - Vector2(24, 48), Vector2(48, 48))
	c.draw_rect(r, Color("1f6f86"))
	for k in 4:
		var y := r.position.y + 6 + k * 12
		var x := fposmod(sin(t * 0.5 + k * 1.9 + cell.x * 2.3 + cell.y) * 14.0 + k * 17.0 + cell.x * 13.0, 34.0)
		c.draw_rect(Rect2(r.position.x + snappedf(x, 1.5), y, 12, 1.5), Color("4fb0bf", 0.7))
		c.draw_rect(Rect2(r.position.x + snappedf(fposmod(x + 19.0, 40.0), 1.5), y + 6, 7.5, 1.5), Color("2f8ca0", 0.9))
	if posmod(cell.x * 5 + cell.y * 3, 7) == 2:
		# лист кувшинки с цветком
		var q := r.position + Vector2(24, 26 + sin(t * 0.8) * 1.5)
		c.draw_rect(Rect2(q + Vector2(-9, -3), Vector2(18, 7.5)), Color("3f8a4a"))
		c.draw_rect(Rect2(q + Vector2(-6, -4.5), Vector2(12, 1.5)), Color("66b060"))
		c.draw_rect(Rect2(q + Vector2(-3, -7.5), Vector2(6, 4.5)), Color("f2c8d8"))
	var stone := Color("b7a58c")
	if not sides[0]:
		c.draw_rect(Rect2(r.position, Vector2(48, 13.5)), F.tone(stone, -0.3))
		c.draw_rect(Rect2(r.position, Vector2(48, 7.5)), stone)
		c.draw_rect(Rect2(r.position, Vector2(48, 1.5)), F.tone(stone, 0.24))
		c.draw_rect(Rect2(r.position + Vector2(23, 1.5), Vector2(1.5, 6)), F.tone(stone, -0.24))
	if not sides[2]:
		c.draw_rect(Rect2(r.position + Vector2(0, 39), Vector2(48, 9)), stone)
		c.draw_rect(Rect2(r.position + Vector2(0, 39), Vector2(48, 1.5)), F.tone(stone, 0.24))
		c.draw_rect(Rect2(r.position + Vector2(0, 46.5), Vector2(48, 1.5)), F.tone(stone, -0.34))
		c.draw_rect(Rect2(r.position + Vector2(30, 40.5), Vector2(1.5, 6)), F.tone(stone, -0.24))
	if not sides[1]:
		c.draw_rect(Rect2(r.position + Vector2(40.5, 0), Vector2(7.5, 48)), F.tone(stone, 0.08))
		c.draw_rect(Rect2(r.position + Vector2(40.5, 0), Vector2(1.5, 48)), F.tone(stone, -0.3))
	if not sides[3]:
		c.draw_rect(Rect2(r.position, Vector2(7.5, 48)), F.tone(stone, -0.06))
		c.draw_rect(Rect2(r.position + Vector2(6, 0), Vector2(1.5, 48)), F.tone(stone, 0.2))


# хауз для значка в стройке
static func pool() -> Image:
	var i := F.blank(32, 32)
	F.box(i, 0, 0, 32, 32, Color("b7a58c"))
	F.box(i, 0, 0, 32, 1, Color("e0d0b4"))
	F.box(i, 4, 6, 24, 21, Color("1f6f86"))
	for k in 4:
		F.box(i, 7 + k * 5 % 12, 9 + k * 5, 8, 1, Color("4fb0bf"))
	return i


# топчан работника: постель, кетмень и соломенная корзина
static func _cot() -> Image:
	var i := F.blank(40, 34)
	F.box(i, 3, 14, 32, 14, Color("7a5230"))
	F.box(i, 3, 27, 32, 3, Color("4f331e"))
	for x in [4, 31]:
		F.box(i, x, 28, 3, 6, Color("5a3820"))
	F.box(i, 4, 12, 30, 13, Color("3f6f8a"))
	F.box(i, 4, 12, 30, 2, Color("6fa0b4"))
	for x in range(6, 33, 6):
		F.box(i, x, 15, 2, 9, Color("d8b25a"))
	F.box(i, 5, 9, 9, 6, Color("e8dcc0"))
	F.box(i, 5, 9, 9, 1, Color("fff8e4"))
	F.line(i, Vector2(37, 33), Vector2(36, 5), 1, Color("a8743e"))
	F.box(i, 31, 3, 7, 4, Color("8b949e"))
	F.box(i, 31, 3, 7, 1, Color("d0d8e0"))
	return F.rim(i)


static func cot(c: CanvasItem, at: Vector2) -> void:
	_put(c, _t("cot", func(): return _cot()), at)
