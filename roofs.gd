extends RefCounted
# Город вокруг района: вместо черноты за стенами лежат крыши, купола и минареты.
# Всё это темнее и сизее улиц, чтобы было ясно, где ходят, а где только смотрят.
const F := preload("res://fine.gd")
const T := F.T
const GOLD := Color("e9b84a")
# крыша, стена дома, купол, рёбра купола
const LOOK := {
	"bazaar": [Color("a5714a"), Color("8a5638"), Color("2f8f92"), Color("d9a24e")],
	"registan": [Color("a99a82"), Color("8d7c62"), Color("2478b4"), Color("7fd2de")],
	"mahalla": [Color("9c7850"), Color("7d5c3c"), Color("b98a55"), Color("dcb27a")],
	"shahizinda": [Color("a39a80"), Color("7f7660"), Color("1f98a4"), Color("a8ece4")],
	"palace": [Color("94453a"), Color("6e2c2c"), Color("d9a233"), Color("fff0b0")],
}


static func paint(im: Image, lvl) -> void:
	var W: int = lvl.W
	var H: int = lvl.H
	var free := PackedByteArray()
	free.resize(W * H)
	for y in H:
		for x in W:
			free[y * W + x] = 0 if lvl.is_floor(x, y) or lvl.is_floor(x, y + 1) or lvl.is_floor(x, y + 2) or lvl.is_floor(x, y - 1) or lvl.is_floor(x - 1, y) or lvl.is_floor(x + 1, y) else 1
	var look: Array = LOOK.get(lvl.look, LOOK["bazaar"])
	var town: Array = LOOK["bazaar"]
	var domes := []
	var n := 0
	for y in H:
		for x in W:
			if free[y * W + x] == 0:
				continue
			var size := _fit(free, W, H, x, y)
			for j in size.y:
				for i in size.x:
					free[(y + j) * W + x + i] = 0
			n += 1
			var mid: bool = lvl.is_own(x + size.x / 2, y + size.y / 2)
			_house(im, Rect2i(x * T, y * T, size.x * T, size.y * T), look if mid else town, x * 31 + y * 17, lvl.season == 3)
			if mini(size.x, size.y) >= 2:
				domes.append([Rect2i(x * T, y * T, size.x * T, size.y * T), x * 13 + y * 7, look if mid else town])
	# купола и минареты поверх крыш, дальние раньше ближних
	domes.sort_custom(func(a, b): return a[0].end.y < b[0].end.y)
	for d in domes:
		var r: Rect2i = d[0]
		look = d[2]
		var c := Vector2i(r.position.x + r.size.x / 2, r.end.y - 18)
		var kind: int = d[1] % 5
		var luck := F.h(r.position.x, r.position.y, 521)
		c.x += int((F.h(r.position.y, r.position.x, 522) - 0.5) * (r.size.x - 60)) if r.size.x > 64 else 0
		if r.size.x >= 64 and r.size.y >= 64 and luck < (0.46 if lvl.look in ["shahizinda", "registan"] else 0.34):
			var wide := mini(mini(c.x - r.position.x, r.end.x - c.x) - 3, 12 + int(luck * 34.0))
			_seat(im, c, wide, r.end.x - 4)
			dome(im, c, wide, look[2], look[3], lvl.season == 3)
		elif luck > 0.90 and r.size.y >= 64 and _open_above(lvl, r.end.x - 16, r.end.y - 14):
			minaret(im, Vector2i(r.end.x - 16, r.end.y - 14), 70, look[0], look[2], lvl.season == 3)
	_haze(im, lvl)


# самый большой дом, что помещается от этого угла: ширина до 5, высота до 3 клеток
static func _fit(free: PackedByteArray, W: int, H: int, x: int, y: int) -> Vector2i:
	var want := 3 + int(F.h(x, y, 501) * 3.0)
	var w := 0
	while w < want and x + w < W and free[y * W + x + w] == 1:
		w += 1
	var tall := 2 + int(F.h(y, x, 502) * 2.0)
	var h := 1
	while h < tall and y + h < H:
		for i in w:
			if free[(y + h) * W + x + i] == 0:
				return Vector2i(w, h)
		h += 1
	return Vector2i(w, h)


# глинобитная крыша с парапетом; спереди видна полоска стены с окошками
static func _house(im: Image, r: Rect2i, look: Array, n: int, snow: bool) -> void:
	var roof: Color = F.tone(look[0], -0.10 + 0.20 * F.h(n, 1, 503))
	var wall: Color = F.tone(look[1], -0.08 + 0.12 * F.h(n, 2, 503))
	var front := 13 if r.size.y > 32 else 7
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var top := r.size.y - front
	im.fill_rect(Rect2i(x, y, w, top), roof)
	# обмазка: пятна и трещины
	for k in w * top / 90:
		var u := x + int(F.h(n + k, 3, 504) * (w - 6))
		var v := y + int(F.h(n, k, 505) * (top - 3))
		F.box(im, u, v, 2 + k % 5, 1 + k % 2, F.tone(roof, (F.h(k, n, 506) - 0.5) * 0.22))
	if snow:
		for v in top:
			for u in w:
				var d := F.h(x + u, y + v, 511)
				F.px(im, x + u, y + v, Color("cfdaec") if d > 0.12 else Color("aebcd4"))
	# парапет
	var rail: Color = Color("eef4fc") if snow else F.tone(roof, 0.30)
	F.box(im, x, y, w, 2, rail)
	F.box(im, x, y, 2, top, rail)
	F.box(im, x + w - 3, y, 3, top, F.tone(roof, -0.30))
	F.box(im, x + 2, y + 2, w - 5, 2, F.tone(roof, -0.34))
	F.box(im, x + 2, y + 2, 2, top - 3, F.tone(roof, -0.24))
	F.box(im, x, y + top - 3, w, 3, rail)
	# стена под парапетом: балки и окна
	F.box(im, x, y + top, w, front, wall)
	F.box(im, x, y + top, w, 2, F.tone(wall, -0.45))
	F.box(im, x, y + r.size.y - 1, w, 1, F.tone(wall, -0.65))
	F.box(im, x + w - 2, y + top, 2, front, F.tone(wall, -0.35))
	for k in w / 8:
		F.box(im, x + 3 + k * 8, y + top + 2, 2, 2, F.tone(F.WOOD, -0.2))
	if front > 8:
		for k in w / 20:
			if F.h(n, k, 507) < 0.72:
				var u := x + 7 + k * 20
				var lit := F.h(k, n, 508) < 0.40
				F.box(im, u, y + top + 5, 5, 6, F.INK)
				F.box(im, u + 1, y + top + 6, 3, 5, Color("ffb851") if lit else F.tone(wall, -0.55))
				F.box(im, u + 2, y + top + 6, 1, 5, F.INK)
	if w < 40 or top < 34:
		return
	# что лежит на крыше
	match n % 7:
		0:
			# урюк сушится на циновке
			var o := Vector2i(x + 9, y + 9)
			F.box(im, o.x, o.y, 26, 15, F.tone(Color("c9a566"), -0.2))
			F.box(im, o.x + 1, o.y + 1, 24, 13, Color("c9a566"))
			for k in 40:
				F.box(im, o.x + 2 + int(F.h(k, n, 509) * 21), o.y + 2 + int(F.h(n, k, 510) * 10), 2, 1, Color("e8842a") if k % 3 else Color("f6b04a"))
		1, 4:
			# световой фонарь-тундук
			var o := Vector2i(x + w - 26, y + 10)
			F.box(im, o.x, o.y, 15, 14, F.tone(roof, -0.4))
			F.box(im, o.x, o.y, 15, 2, F.tone(roof, 0.35))
			F.box(im, o.x + 2, o.y + 3, 11, 9, Color("241a22"))
			for k in 3:
				F.box(im, o.x + 4 + k * 3, o.y + 3, 1, 9, F.tone(F.WOOD, 0.1))
			F.box(im, o.x + 3, o.y + 7, 9, 2, Color("e79a3c"))
		2:
			# ковёр проветривают
			var c: Color = [Color("a8323a"), Color("2f5f8f"), Color("6f3f7a")][n % 3]
			var o := Vector2i(x + 8, y + 8)
			F.box(im, o.x, o.y, 24, 16, c)
			F.box(im, o.x + 2, o.y + 2, 20, 12, F.tone(c, -0.3))
			F.box(im, o.x + 3, o.y + 3, 18, 10, c)
			for k in 3:
				F.ell(im, o.x + 6 + k * 6, o.y + 8, 2.4, 3, GOLD)
				F.ell(im, o.x + 6 + k * 6, o.y + 8, 1.2, 1.6, c)
			for k in 12:
				F.px(im, o.x + k * 2, o.y + 16, F.IVORY)
		3:
			# труба и поленница
			var o := Vector2i(x + w - 24, y + 5)
			F.box(im, o.x, o.y, 9, 13, F.tone(Color("a9593c"), -0.2))
			F.box(im, o.x, o.y, 6, 13, Color("a9593c"))
			F.box(im, o.x - 1, o.y - 2, 11, 3, F.tone(roof, 0.35))
			F.box(im, o.x + 2, o.y - 1, 5, 2, F.INK)
			for k in 8:
				F.box(im, x + 9 + k % 4 * 5, y + 9 + k / 4 * 4, 4, 3, F.tone(F.WOOD, 0.1 - 0.1 * (k % 2)))
				F.px(im, x + 10 + k % 4 * 5, y + 10 + k / 4 * 4, F.tone(F.WOOD, 0.5))


# тень у основания: купол стоит на крыше, а не висит над ней
static func _seat(im: Image, at: Vector2i, r: int, edge: int) -> void:
	var drum := maxi(6, r / 2)
	for y in range(at.y - drum + 2, at.y + 2):
		for x in range(at.x - r - 1, mini(at.x + r + 7, edge)):
			if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
				im.set_pixel(x, y, F.tone(im.get_pixel(x, y), -0.5))


# ребристый купол на барабане с поясом изразцов, блик и золотой полумесяц
static func dome(im: Image, at: Vector2i, r: int, c: Color, rib: Color, snow := false) -> void:
	var drum := maxi(6, r / 2)
	var hgt := int(r * 1.25)
	F.box(im, at.x - r, at.y - drum, r * 2 + 1, drum, F.tone(Color("c8a878"), -0.1))
	for x in range(-r, r + 1):
		var k := 0.18 - 0.55 * maxf(0.0, float(x) / r)
		for j in drum:
			var q := Color("c8a878")
			if j > 1 and j < drum - 1:
				q = c if posmod(x + j, 6) < 3 else F.IVORY
				if posmod(x, 6) == 0: q = GOLD
			F.px(im, at.x + x, at.y - drum + j, F.tone(q, k))
	F.box(im, at.x - r - 1, at.y - drum - 1, r * 2 + 3, 2, F.tone(Color("e6cfa0"), 0.1))
	for j in hgt + 1:
		var t := float(j) / hgt            # 0 внизу, 1 на макушке
		var half := r * 1.08 * sqrt(maxf(0.0, 1.0 - pow(t, 2.4))) * (1.0 + 0.10 * sin(t * PI * 0.8)) * (0.93 if j < 2 else 1.0)
		var y := at.y - drum - 2 - j
		for x in range(-int(half), int(half) + 1):
			var u := x / maxf(1.0, half)
			# рёбра сходятся к макушке
			var seg := absf(fposmod(asin(clampf(u, -1, 1)) / PI * 11.0, 1.0) - 0.5) * 2.0
			var q := c.lerp(rib, 0.55) if seg < 0.20 else c
			var k := 0.10 - 0.55 * maxf(0.0, u) - 0.20 * maxf(0.0, -u - 0.6) + (0.10 - 0.22 * seg) - 0.12 * (1.0 - t)
			# блик слева сверху
			var g := Vector2((u + 0.42) * 2.6, (t - 0.60) * 3.0).length()
			if g < 0.55: k += 0.42 * (1.0 - g / 0.55) + 0.12
			if snow and t > 0.45 + 0.10 * sin(x * 0.9): q = Color("edf3fc"); k = -0.30 * maxf(0.0, u)
			F.px(im, at.x + x, y, F.tone(q, k))
		F.px(im, at.x - int(half) - 1, y, F.tone(c, -0.62))
		F.px(im, at.x + int(half) + 1, y, F.tone(c, -0.72))
	var tip := at.y - drum - hgt - 3
	F.box(im, at.x, tip - 7, 1, 8, GOLD)
	F.ell(im, at.x, tip - 1, 1.6, 1.4, GOLD)
	F.ell(im, at.x, tip - 4, 1.2, 1.0, F.tone(GOLD, 0.3))
	F.box(im, at.x - 1, tip - 9, 3, 1, GOLD)
	F.px(im, at.x - 2, tip - 10, GOLD)
	F.px(im, at.x + 2, tip - 10, GOLD)


# минарет: ствол с кирпичным узором, балкон, головка
static func minaret(im: Image, at: Vector2i, hgt: int, brick: Color, tile: Color, snow := false) -> void:
	for j in hgt:
		var half := 7.0 - 2.4 * j / hgt
		var y := at.y - j
		if y < 0:
			return
		for x in range(-int(half), int(half) + 1):
			var u := x / half
			var c := brick
			var band := j % 22
			if band > 14:
				c = tile if posmod(x + j, 4) < 2 else F.IVORY
			elif posmod(x * 2 + j, 6) == 0 or posmod(x * 2 - j, 6) == 0:
				c = F.tone(brick, -0.28)
			F.px(im, at.x + x, y, F.tone(c, 0.22 - 0.5 * maxf(0.0, u + 0.1)))
		F.px(im, at.x - int(half) - 1, y, F.tone(brick, -0.6))
		F.px(im, at.x + int(half) + 1, y, F.tone(brick, -0.7))
	var y := at.y - hgt
	for j in 5:
		F.box(im, at.x - 6 - j / 2, y - j, 13 + j / 2 * 2, 1, F.tone(brick, 0.25 - 0.12 * (j % 2)))
	for k in 5:
		F.box(im, at.x - 6 + k * 3, y - 12, 1, 7, F.IVORY)
	F.box(im, at.x - 7, y - 14, 15, 2, F.tone(brick, 0.2))
	for j in 9:
		var half := int(6.5 * sqrt(maxf(0.0, 1.0 - pow(j / 9.0, 2))))
		F.box(im, at.x - half, y - 15 - j, half * 2 + 1, 1, Color("edf3fc") if snow and j > 3 else tile)
		F.box(im, at.x - half + 1, y - 15 - j, maxi(1, half / 2), 1, F.tone(tile, 0.35))
	F.box(im, at.x, y - 28, 1, 5, GOLD)


# дымка: чем дальше от улиц, тем сизее и темнее
static func _haze(im: Image, lvl) -> void:
	var W: int = lvl.W
	var H: int = lvl.H
	var tint: Color = {"bazaar": Color("2a1a26"), "registan": Color("161c33"), "mahalla": Color("241a20"), "shahizinda": Color("10252e"), "palace": Color("2a0f1c")}.get(lvl.look, Color("1a1420"))
	if not lvl.own.is_empty():
		tint = Color("241a20")      # в большом городе даль везде одного цвета
	var veil := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var a := 0.0
			if not (lvl.is_floor(x, y) or lvl.is_floor(x, y + 1) or lvl.is_floor(x, y + 2) or lvl.is_floor(x, y - 1) or lvl.is_floor(x - 1, y) or lvl.is_floor(x + 1, y)):
				var d := 6
				for k in range(2, 7):
					if lvl.is_floor(x + k, y) or lvl.is_floor(x - k, y) or lvl.is_floor(x, y + k + 1) or lvl.is_floor(x, y - k) or lvl.is_floor(x + k - 1, y + k - 1) or lvl.is_floor(x - k + 1, y + k - 1) or lvl.is_floor(x + k - 1, y - k + 1) or lvl.is_floor(x - k + 1, y - k + 1):
						d = k
						break
				a = 0.30 + 0.085 * d
			veil.set_pixel(x, y, Color(tint, a))
	veil.resize(W * T, H * T, Image.INTERPOLATE_BILINEAR)
	im.blend_rect(veil, Rect2i(0, 0, W * T, H * T), Vector2i.ZERO)


# минарет не должен заслонить улицу: над ним на всю высоту только крыши
static func _open_above(lvl, x: int, y: int) -> bool:
	for j in range(0, 5):
		if y / T - j < 0 or lvl.is_floor(x / T, y / T - j) or lvl.is_floor(x / T, y / T - j + 1):
			return false
	return true
