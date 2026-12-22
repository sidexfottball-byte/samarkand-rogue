extends RefCounted
# Мелкий пиксель: плитка 32×32 точки арта (1,5 экранных пикселя), как у людей в thief.gd.
# Здесь полы, стены, фасады и предметы. Чего тут ещё нет, доводит refine(): старый спрайт
# без «лесенок», с мягким объёмом. Все рисунки детерминированы: одно место всегда одинаковое.

const T := 32
const NIGHT := Color(0.11, 0.06, 0.19)
const SUN := Color(1.0, 0.92, 0.70)
const INK := Color("241a2b")
const WOOD := Color("9a5c38")
const BEAM := Color("6a3b30")
const GOLD := Color("efbe75")
const IVORY := Color("ffe9b8")


static func h(x: int, y: int, s: int) -> float:
	var n := (x * 73856093) ^ (y * 19349663) ^ (s * 83492791)
	n = (n ^ (n >> 13)) * 1274126177
	return float((n >> 3) & 0xffff) / 65535.0


# светлее к солнцу, темнее к ночи: тени уходят в лиловый, а не в серый
static func tone(c: Color, k: float) -> Color:
	var o := c.lerp(NIGHT, minf(1.0, -k)) if k < 0.0 else c.lerp(SUN, minf(1.0, k))
	o.a = c.a
	return o


static func px(im: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, c)


static func box(im: Image, x: int, y: int, w: int, hh: int, c: Color) -> void:
	im.fill_rect(Rect2i(x, y, w, hh), c)


static func soft(im: Image, x: int, y: int, k: float) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		var c := im.get_pixel(x, y)
		if c.a > 0.5:
			im.set_pixel(x, y, tone(c, k))


static func ell(im: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(floori(cy - ry), ceili(cy + ry) + 1):
		var t := 1.0 - pow((y - cy) / ry, 2)
		if t < 0.0:
			continue
		var w := rx * sqrt(t)
		var x0 := roundi(cx - w)
		box(im, x0, y, roundi(cx + w) - x0 + 1, 1, c)


static func line(im: Image, a: Vector2, b: Vector2, w: int, c: Color) -> void:
	var n := maxi(1, ceili(maxf(absf(a.x - b.x), absf(a.y - b.y))))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n).round()
		box(im, int(p.x) - w / 2, int(p.y) - w / 2, w, w, c)


# ---------- полы ----------

# одна каменная плита с фаской, пятнами, сколами и иногда трещиной; шов справа и снизу
static func slab(im: Image, r: Rect2i, base: Color, grout: Color, rough := 1.0) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x - 1
	var hh := r.size.y - 1
	var q := h(x, y, 3)
	var c := tone(base, (q - 0.5) * 0.17)
	box(im, x, y, w + 1, hh + 1, grout)
	box(im, x, y, w, hh, c)
	# фаска: свет сверху и слева, тень снизу и справа, местами стёрта
	box(im, x + 1, y, w - 2, 1, tone(c, 0.24))
	box(im, x, y + 1, 1, hh - 2, tone(c, 0.13))
	box(im, x + 1, y + hh - 1, w - 1, 1, tone(c, -0.17))
	box(im, x + w - 1, y + 1, 1, hh - 1, tone(c, -0.12))
	for k in maxi(1, w / 9):
		var u := x + int(h(x + k, y, 11) * (w - 5))
		box(im, u, y, 3, 1, c)
		box(im, x + int(h(x, y + k, 12) * (w - 5)), y + hh - 1, 4, 1, tone(c, -0.05))
	# пятна камня: крупные едва заметны, мелкие чуть сильнее
	var area := w * hh
	for k in area / 120 + 1:
		var u := x + 2 + int(h(x + k * 7, y, 21) * maxi(1, w - 10))
		var v := y + 2 + int(h(x, y + k * 5, 22) * maxi(1, hh - 5))
		var ww := mini(4 + int(h(k, x + y, 23) * 7), x + w - 2 - u)
		var t := (h(u, v, 24) - 0.5) * 0.09
		box(im, u, v, ww, 2, tone(c, t))
		box(im, u + 1, v + 2, maxi(1, ww - 3), 1, tone(c, t))
	for k in int(area / 75.0 * rough):
		var u := x + 2 + int(h(x + k * 3, y + 1, 31) * maxi(1, w - 4))
		var v := y + 2 + int(h(x + 1, y + k * 3, 32) * maxi(1, hh - 4))
		var dark := h(u, v, 33) < 0.66
		box(im, u, v, 2 if h(v, u, 34) > 0.6 else 1, 1, tone(c, -0.15 if dark else 0.16))
	# скол в углу
	if h(x, y, 41) < 0.34 * rough:
		var cx := x if h(x, y, 42) < 0.5 else x + w - 1
		var cy := y if h(x, y, 43) < 0.5 else y + hh - 1
		var sx := 1 if cx == x else -1
		var sy := 1 if cy == y else -1
		for j in 3:
			for i in 3 - j:
				px(im, cx + sx * i, cy + sy * j, grout)
		px(im, cx + sx * 3, cy, tone(c, -0.2))
		px(im, cx + sx, cy + sy * 2, tone(c, 0.2))
	# трещина: тёмная ломаная со светлым краем
	if w > 13 and hh > 8 and h(x, y, 51) < 0.13 * rough:
		var u := x + 3 + int(h(x, y, 52) * (w - 6))
		var v := y
		var side := 1 if h(x, y, 53) < 0.5 else -1
		for j in int(hh * (0.5 + 0.5 * h(x, y, 54))):
			px(im, u, v, tone(grout, -0.12))
			if u + 1 < x + w:
				px(im, u + 1, v, tone(c, 0.13))
			v += 1
			if h(u, v, 55) < 0.55:
				u = clampi(u + side, x + 1, x + w - 2)
			if h(u, v, 56) < 0.08:
				side = -side


# крупные светлые и тёмные разводы по всему району: снимают ощущение одинаковой сетки
static func sweep(tx: float, ty: float, s: int) -> float:
	var x0 := floori(tx)
	var y0 := floori(ty)
	var fx := smoothstep(0.0, 1.0, tx - x0)
	var fy := smoothstep(0.0, 1.0, ty - y0)
	return lerpf(lerpf(h(x0, y0, s), h(x0 + 1, y0, s), fx), lerpf(h(x0, y0 + 1, s), h(x0 + 1, y0 + 1, s), fx), fy) - 0.5


static func floor_color(p: Dictionary, tx: int, ty: int) -> Color:
	var c := Color(p["floor1"]).lerp(p["floor2"], h(tx, ty, 61))
	return tone(c, 0.30 * sweep(tx / 3.7, ty / 3.1, 62) + 0.12 * sweep(tx / 1.3, ty / 1.3, 63))


# пучок травы в шве
static func tuft(im: Image, x: int, y: int, s: int) -> void:
	for k in 5:
		var d := k - 2
		var up := 3 + int(h(x + k, y, s) * 3) - absi(d) / 2
		var c := [Color("3f5b35"), Color("5e7c3c"), Color("88a04a")][(k + s) % 3] as Color
		for j in up:
			px(im, x + d + (signi(d) if j > up - 2 else 0), y - j, c if j < up - 1 else tone(c, 0.2))
	px(im, x - 2, y + 1, Color("33402f"))
	px(im, x + 1, y + 1, Color("33402f"))


static func pebble(im: Image, x: int, y: int, c: Color) -> void:
	box(im, x, y + 1, 3, 1, tone(c, -0.38))
	box(im, x, y, 2, 1, tone(c, 0.24))
	px(im, x + 2, y, c)


# песок, наметённый к стене: точки редеют от стены к середине
static func drift(im: Image, x: int, y: int, dir: Vector2i, c: Color, s: int) -> void:
	for k in 28:
		var a := int(h(x + k, y, s) * T)
		var d := int(pow(h(x, y + k, s + 1), 1.9) * 15.0)
		var u := x + (a if dir.y != 0 else (d if dir.x > 0 else T - 1 - d))
		var v := y + (a if dir.x != 0 else (d if dir.y > 0 else T - 1 - d))
		box(im, u, v, 2 if d < 6 else 1, 1, tone(c, 0.12 if k % 3 else -0.04))


static func flagstones(im: Image, p: Dictionary, tx: int, ty: int) -> void:
	var x := tx * T
	var y := ty * T
	var c := floor_color(p, tx, ty)
	var g := tone(p["grout"], -0.08)
	var q := h(tx, ty, 71)
	if q < 0.44:
		slab(im, Rect2i(x, y, T, T), c, g)
	elif q < 0.62:
		slab(im, Rect2i(x, y, T, 16), c, g)
		slab(im, Rect2i(x, y + 16, T, 16), tone(c, -0.05), g)
	elif q < 0.76:
		slab(im, Rect2i(x, y, 14, T), c, g)
		slab(im, Rect2i(x + 14, y, 18, T), tone(c, 0.05), g)
	elif q < 0.90:
		slab(im, Rect2i(x, y, 18, 16), c, g)
		slab(im, Rect2i(x + 18, y, 14, 16), tone(c, 0.06), g)
		slab(im, Rect2i(x, y + 16, 12, 16), tone(c, -0.06), g)
		slab(im, Rect2i(x + 12, y + 16, 20, 16), c, g)
	else:
		# редкая вставка: кирпич ёлочкой вокруг глазурованного ромба
		slab(im, Rect2i(x, y, T, T), c, g, 0.6)
		if h(tx, ty, 72) < 0.55:
			for j in range(-6, 7):
				var r := 6 - absi(j)
				box(im, x + 15 - r, y + 15 + j, r * 2 + 1, 1, g)
				if r > 0:
					box(im, x + 16 - r, y + 15 + j, r * 2 - 1, 1, Color("2f7c7d") if j % 2 else Color("3b9490"))
			ell(im, x + 15, y + 15, 2, 2, Color("dcae62"))
			px(im, x + 14, y + 14, IVORY)
	if h(tx, ty, 73) < 0.10:
		tuft(im, x + 5 + int(h(tx, ty, 74) * 20), y + T - 1, tx + ty)
	if h(tx, ty, 75) < 0.22:
		pebble(im, x + 3 + int(h(tx, ty, 76) * 24), y + 6 + int(h(tx, ty, 77) * 20), c)


# кирпич 16×8 плетёнкой, каждый со своим оттенком; по большой клетке идёт глазурованная линия
static func bricks(im: Image, p: Dictionary, tx: int, ty: int, inlay: Color, every: int) -> void:
	var g := tone(p["grout"], -0.05)
	for by in 2:
		for bx in 2:
			var x := tx * T + bx * 16
			var y := ty * T + by * 16
			for k in 2:
				var r := Rect2i(x, y + k * 8, 16, 8) if (bx + by) % 2 == 0 else Rect2i(x + k * 8, y, 8, 16)
				var c := floor_color(p, tx, ty)
				var q := h(r.position.x, r.position.y, 81)
				if q > 0.90:
					c = tone(c, 0.13)
				elif q < 0.09:
					c = tone(c, -0.17)
				if every > 0 and ((tx % every == 0 and bx == 0) or (ty % every == 0 and by == 0)):
					c = c.lerp(inlay, 0.62)
				slab(im, r, c, g, 0.5)
	if h(tx, ty, 82) < 0.07:
		tuft(im, tx * T + 4 + int(h(tx, ty, 83) * 22), ty * T + T - 1, tx * 3 + ty)


# полированный мрамор: большие плиты 2×2 клетки, прожилки, на стыках восьмиконечные звёзды
static func marble(im: Image, p: Dictionary, tx: int, ty: int) -> void:
	var x := tx * T
	var y := ty * T
	var gx := tx >> 1
	var gy := ty >> 1
	var c := tone(Color("d6c8b0") if (gx + gy) % 2 == 0 else Color("c2a994"), 0.16 * sweep(tx / 2.9, ty / 2.7, 64))
	box(im, x, y, T, T, c)
	# прожилки считаются от большой плиты, поэтому переходят через клетку без шва
	for k in 3:
		var u := gx * 64.0 + h(gx, gy + k, 91) * 64.0
		var v := gy * 64.0
		var way := (h(gx + k, gy, 92) - 0.5) * 2.2
		for j in 64:
			u += way + (h(int(u), int(v), 93) - 0.5) * 2.4
			v += 1.0
			var q := Vector2i(int(u), int(v))
			if q.x >= x and q.y >= y and q.x < x + T and q.y < y + T:
				im.set_pixel(q.x, q.y, tone(c, -0.13 if k else 0.22))
				if q.x + 1 < x + T and j % 5 < 3:
					im.set_pixel(q.x + 1, q.y, tone(c, -0.06 if k else 0.12))
	var line_c := Color("8d4a4c")
	if tx % 2 == 0:
		box(im, x, y, 3, T, line_c)
		box(im, x, y, 1, T, Color("d9a84e"))
		box(im, x + 3, y, 1, T, tone(c, 0.30))
	if ty % 2 == 0:
		box(im, x, y, T, 3, line_c)
		box(im, x, y, T, 1, Color("d9a84e"))
		box(im, x + (4 if tx % 2 == 0 else 0), y + 3, T, 1, tone(c, 0.30))
	if tx % 2 == 1:
		box(im, x + T - 1, y, 1, T, tone(c, -0.18))
	if ty % 2 == 1:
		box(im, x, y + T - 1, T, 1, tone(c, -0.18))
	# звезда по углам большой плиты (четверть в каждой клетке)
	var cx := (gx + (tx % 2)) * 64
	var cy := (gy + (ty % 2)) * 64
	for j in range(maxi(y, cy - 11), mini(y + T, cy + 12)):
		for i in range(maxi(x, cx - 11), mini(x + T, cx + 12)):
			var k := star(i - cx, j - cy)
			if k > 11.0:
				continue
			var col := Color("d9a84e") if k > 9.6 else (Color("25526e") if k > 5.6 else (Color("d9a84e") if k > 4.4 else Color("3f8a95")))
			im.set_pixel(i, j, col)
	# блик полировки
	if h(gx, gy, 94) < 0.7:
		for j in 9:
			var u := gx * 64 + 14 + int(h(gx, gy, 95) * 20) + (9 - j)
			var v := gy * 64 + 12 + j
			if u >= x and u + 4 < x + T and v >= y and v < y + T:
				box(im, u, v, 4, 1, tone(c, 0.20))


# «радиус» восьмиконечной звезды: объединение двух квадратов
static func star(dx: int, dy: int) -> float:
	var a := absf(dx)
	var b := absf(dy)
	return minf(maxf(a, b), (a + b) * 0.7071) * 1.32


# утоптанная глина махалли: колеи, камешки, солома
static func clay(im: Image, p: Dictionary, tx: int, ty: int) -> void:
	var x := tx * T
	var y := ty * T
	for j in 8:
		for i in 4:
			var c := tone(floor_color(p, tx, ty), 0.22 * sweep((tx * 4 + i) / 5.0, (ty * 8 + j) / 5.0, 65) + 0.05 * (h(tx * 4 + i, ty * 8 + j, 66) - 0.5))
			box(im, x + i * 8, y + j * 4, 8, 4, c)
	var b := floor_color(p, tx, ty)
	for k in 20:
		var u := x + int(h(x + k, y, 67) * 28)
		var v := y + int(h(x, y + k, 68) * 31)
		box(im, u, v, 2 + int(h(u, v, 69) * 5), 1, tone(b, (h(v, u, 70) - 0.55) * 0.22))
	for k in 3:
		if h(tx + k, ty, 71) < 0.45:
			pebble(im, x + 2 + int(h(tx, ty + k, 72) * 26), y + 2 + int(h(tx + k, ty, 73) * 27), tone(b, 0.1))
	if h(tx, ty, 74) < 0.30:
		var u := x + 6 + int(h(tx, ty, 75) * 16)
		var v := y + 8 + int(h(tx, ty, 76) * 16)
		line(im, Vector2(u, v), Vector2(u + 7, v + 3 - int(h(tx, ty, 77) * 7)), 1, Color("d2ae62"))
	if h(tx, ty, 78) < 0.10:
		tuft(im, x + 8 + int(h(tx, ty, 79) * 16), y + 22, tx + ty)


# хлопковое поле: борозды и кусты с раскрытыми коробочками
static func cotton(im: Image, tx: int, ty: int) -> void:
	var x := tx * T
	var y := ty * T
	for j in T:
		var row := posmod(y + j, 16)
		var c := Color("6b4a30") if row < 9 else Color("4d3323")
		if row == 0:
			c = Color("84603d")
		elif row > 13:
			c = Color("40291f")
		box(im, x, y + j, T, 1, c)
	for k in 26:
		var u := x + int(h(x + k, y, 101) * 30)
		var v := y + int(h(x, y + k, 102) * 31)
		box(im, u, v, 2, 1, tone(im.get_pixel(u, v), (h(u, v, 103) - 0.5) * 0.35))


static func meadow(im: Image, tx: int, ty: int) -> void:
	var x := tx * T
	var y := ty * T
	for j in 8:
		for i in 8:
			var m := sweep((tx * 8 + i) / 9.0, (ty * 8 + j) / 7.0, 111)
			var c := Color("46612f").lerp(Color("6d5a35"), smoothstep(0.02, 0.22, m))
			box(im, x + i * 4, y + j * 4, 4, 4, tone(c, (h(tx * 8 + i, ty * 8 + j, 112) - 0.5) * 0.10))
	for k in 30:
		var u := x + 1 + int(h(x + k, y, 113) * 29)
		var v := y + 3 + int(h(x, y + k, 114) * 28)
		var c := [Color("58783a"), Color("6f8f42"), Color("3b5230"), Color("8aa04c")][k % 4] as Color
		box(im, u, v - 2, 1, 3, c)
		if k % 3 == 0:
			px(im, u + 1, v - 3, tone(c, 0.2))
			px(im, u - 1, v - 1, tone(c, -0.2))
	if h(tx, ty, 115) < 0.24:
		var u := x + 5 + int(h(tx, ty, 116) * 20)
		var v := y + 8 + int(h(tx, ty, 117) * 18)
		var f := [Color("e8674e"), Color("f2d46a"), Color("d8b4e0")][(tx + ty) % 3] as Color
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			px(im, u + d.x, v + d.y, f)
		px(im, u, v, Color("fff2b0"))
		px(im, u, v + 2, Color("39502e"))


static func steps(im: Image, p: Dictionary, tx: int, ty: int) -> void:
	var x := tx * T
	var y := ty * T
	for k in 2:
		var c := floor_color(p, tx, ty * 2 + k)
		slab(im, Rect2i(x, y + k * 16, T, 11), tone(c, 0.08), tone(p["grout"], -0.1), 0.7)
		box(im, x, y + k * 16 + 11, T, 5, tone(c, -0.38))
		box(im, x, y + k * 16 + 11, T, 1, tone(c, -0.60))
		box(im, x, y + k * 16, T, 1, tone(c, 0.40))


# глазурованная кайма вдоль северной стены
static func skirt(im: Image, tx: int, ty: int, glaze: Color) -> void:
	var x := tx * T
	var y := ty * T
	box(im, x, y, T, 8, tone(glaze, -0.30))
	box(im, x, y + 7, T, 1, tone(GOLD, -0.35))
	for k in 4:
		var cx := x + k * 8 + 4
		for j in 6:
			var r := 3 - absi(j - 3)
			if r > 0:
				box(im, cx - r, y + j, r * 2, 1, tone(GOLD, -0.18) if r < 3 else tone(glaze, 0.12))
		px(im, cx - 1, y + 3, IVORY)


# ---------- фасады ----------

# узор гирих: ряд восьмиконечных звёзд с крестами между ними
static func girih(im: Image, r: Rect2i, cell: int, ground: Color, body: Color, cord: Color) -> void:
	var half := cell / 2
	for j in r.size.y:
		for i in r.size.x:
			var dx := posmod(i, cell) - half
			var dy := posmod(j - r.size.y / 2 + half, cell) - half
			var k := star(dx, dy) / half
			var c := ground
			if k < 0.34:
				c = cord
			elif k < 0.86:
				c = body if (dx + dy) % 2 else tone(body, 0.10)
			elif k < 1.12:
				c = cord
			elif absi(absi(dx) - half) + absi(absi(dy) - half) < 3:
				c = tone(cord, -0.25)
			im.set_pixel(r.position.x + i, r.position.y + j, c)


# ширина стрельчатой арки на высоте j от вершины
static func keel(j: int, rise: int, hw: int) -> int:
	if j >= rise:
		return hw
	return maxi(0, int(hw * pow(float(j + 0.6) / rise, 0.62)))


static func arch(im: Image, cx: int, y: int, hgt: int, hw: int, tile: Color, kind: int, seed: int) -> void:
	var rise := int(hw * 1.15)
	for j in range(-3, hgt):
		var w := keel(j + 3, rise + 2, hw + 3)
		# кайма из чередующихся изразцов
		box(im, cx - w, y + j, w * 2 + 1, 1, tile if posmod(j, 6) < 4 else tone(tile, 0.30))
		px(im, cx - w, y + j, tone(tile, -0.35))
		px(im, cx + w, y + j, tone(tile, -0.45))
	for j in range(-1, hgt):
		var w := keel(j + 1, rise + 1, hw + 1)
		box(im, cx - w, y + j, w * 2 + 1, 1, GOLD if j < rise else tone(GOLD, -0.15))
	for j in hgt:
		var w := keel(j, rise, hw)
		var deep := tone(INK, 0.05 + 0.10 * float(j) / hgt)
		if kind == 1:
			deep = tone(BEAM, -0.12 + 0.12 * float(j) / hgt)
		box(im, cx - w, y + j, w * 2 + 1, 1, deep)
		if j < 6 or w > 1:
			box(im, cx - w, y + j, 2, 1, tone(deep, -0.4))
	var body := rise * 2 / 3
	if kind == 0:
		# панджара: деревянная решётка со звёздами
		for j in range(4, hgt - 1):
			var w := keel(j, rise, hw) - 2
			for i in range(-w, w + 1):
				var a := posmod(i + j, 8)
				var b := posmod(i - j, 8)
				if a == 0 or b == 0:
					px(im, cx + i, y + j, tone(WOOD, 0.12) if a == 0 else WOOD)
				elif posmod(i, 8) == 4 and posmod(j, 8) == 4:
					px(im, cx + i, y + j, tone(GOLD, -0.2))
		box(im, cx, y + 3, 1, hgt - 4, tone(WOOD, 0.24))
	elif kind == 1:
		# резная дверь о двух створках
		for j in range(body, hgt):
			var w := keel(j, rise, hw) - 1
			box(im, cx - w, y + j, w * 2 + 1, 1, tone(WOOD, -0.10))
			box(im, cx - w, y + j, 1, 1, tone(WOOD, 0.24))
			px(im, cx, y + j, INK)
			px(im, cx + 1, y + j, tone(WOOD, 0.2))
			for s: int in [-1, 1]:
				var u := cx + s * (w / 2 + 1)
				var jj := posmod(j - body, 11)
				if jj in [1, 9]:
					box(im, u - 3, y + j, 7, 1, tone(WOOD, -0.42))
				elif jj < 10 and jj > 1:
					px(im, u - 3, y + j, tone(WOOD, -0.42))
					px(im, u + 3, y + j, tone(WOOD, 0.22))
					if absi(jj - 5) < 3:
						px(im, u - 2 + absi(jj - 5), y + j, GOLD)
						px(im, u + 2 - absi(jj - 5), y + j, tone(GOLD, -0.25))
		for s: int in [-1, 1]:
			box(im, cx + s * 2 - (1 if s < 0 else 0), y + hgt - 13, 2, 3, GOLD)
			px(im, cx + s * 2, y + hgt - 11, INK)
	else:
		# открытая ниша с кувшином и тканью
		for j in range(body, hgt - 8, 1):
			var w := keel(j, rise, hw) - 1
			if j == hgt - 14:
				box(im, cx - w, y + j, w * 2 + 1, 2, tone(WOOD, 0.1))
		var pot := [Color("b65b37"), Color("2e8a8a"), Color("4569a4")][seed % 3] as Color
		for j in 8:
			var ww: int = [2, 1, 2, 4, 5, 5, 4, 3][j]
			box(im, cx - 4 - ww / 2, y + hgt - 9 + j, ww + 1, 1, pot)
			px(im, cx - 4 - ww / 2, y + hgt - 9 + j, tone(pot, 0.32))
		box(im, cx + 1, y + hgt - 7, 6, 6, tone(Color("a03a3f"), -0.1))
		box(im, cx + 1, y + hgt - 7, 6, 1, Color("d9786a"))
		box(im, cx + 1, y + hgt - 4, 6, 1, GOLD)
	# тень свода и подоконник
	for j in 5:
		var w := keel(j, rise, hw)
		for i in range(-w, w + 1):
			soft(im, cx + i, y + j, -0.30)
	box(im, cx - hw - 4, y + hgt, hw * 2 + 9, 2, GOLD)
	box(im, cx - hw - 4, y + hgt + 1, hw * 2 + 9, 1, tone(GOLD, -0.42))


# стена из сырцового кирпича под штукатуркой, местами кладка открыта
static func plaster(im: Image, r: Rect2i, c: Color, seed: int) -> void:
	im.fill_rect(r, c)
	var x := r.position.x
	var y := r.position.y
	for k in r.size.x * r.size.y / 80:
		var u := x + int(h(seed + k, 1, 121) * (r.size.x - 9))
		var v := y + int(h(seed + k, 2, 122) * (r.size.y - 2))
		box(im, u, v, 3 + int(h(k, seed, 123) * 6), 1 + k % 2, tone(c, (h(seed, k, 124) - 0.52) * 0.15))
	for k in 3:
		var u := x + 5 + int(h(seed, k, 125) * maxi(1, r.size.x - 26))
		var v := y + 4 + int(h(seed, k, 126) * maxi(1, r.size.y - 16))
		if h(seed, k, 127) > 0.62:
			continue
		for row in 3:
			for b in 3:
				var bx := u + b * 7 + (row % 2) * 3
				if (row != 1 and b == 2) or bx + 6 > r.end.x or v + row * 4 + 3 > r.end.y:
					continue
				var bc := tone(Color("a9593c"), (h(bx, v + row, 128) - 0.5) * 0.3)
				box(im, bx, v + row * 4, 6, 3, bc)
				box(im, bx, v + row * 4, 6, 1, tone(bc, 0.2))
				box(im, bx, v + row * 4 + 3, 6, 1, tone(c, -0.35))
	# потёки под карнизом
	for k in 7:
		var u := x + 2 + int(h(seed, k, 129) * (r.size.x - 4))
		for j in 4 + int(h(seed, k, 130) * 14):
			if j < r.size.y:
				soft(im, u, y + j, -0.13 * (1.0 - j / 18.0))


static func column(im: Image, x: int, y0: int, y1: int) -> void:
	# колонна айвана: сталактитовая капитель, резной ствол, «луковица» у основания
	for y in range(y0, y1):
		var t := y - y0
		var up := y1 - y
		var w := 2
		if t < 6:
			w = 5 - t / 2
		elif up < 5:
			w = 4
		elif up < 13:
			w = 2 + int(2.2 * sin((up - 5) / 8.0 * PI))
		var c := tone(WOOD, -0.08)
		box(im, x - w, y, w * 2 + 1, 1, c)
		box(im, x - w, y, maxi(1, w / 2), 1, tone(c, 0.28))
		box(im, x + w - maxi(0, w / 2 - 1), y, maxi(1, w / 2), 1, tone(c, -0.42))
		if t >= 8 and up > 14 and t % 5 == 0:
			px(im, x, y, tone(c, 0.42))
			px(im, x - 1, y + 1, tone(c, -0.3))
			px(im, x + 1, y + 1, tone(c, -0.3))
	box(im, x - 5, y0, 11, 1, GOLD)
	box(im, x - 5, y1 - 5, 11, 1, tone(Color("c9b08a"), 0.2))
	box(im, x - 5, y1 - 4, 11, 4, tone(Color("c9b08a"), -0.18))


static func leaves(im: Image, x: int, y: int, n: int, seed: int) -> void:
	var g := [Color("234a3b"), Color("37693f"), Color("5c8c43"), Color("93ae50")]
	for j in n:
		var u := x + roundi(sin(seed + j * 0.27) * 4)
		px(im, u, y + j, Color("5b4334"))
		if j % 3 == 0:
			var d := 1 if (j / 3) % 2 else -1
			var c: Color = g[1 + (j + seed) % 3]
			box(im, u + d * 2 - 1, y + j, 3, 2, g[0])
			box(im, u + d * 3 - 1, y + j - 1, 3, 2, c)
			px(im, u + d * 4 - 1, y + j - 2, tone(c, 0.22))
		if (j + seed) % 13 == 0:
			var f := Color("d487a8")
			box(im, u - 1, y + j, 3, 1, f)
			box(im, u, y + j - 1, 1, 3, f)
			px(im, u, y + j, Color("ffe8b0"))


# полотнище сюзане на балконе
static func hanging(im: Image, x: int, y: int, w: int, hgt: int, silk: Color) -> void:
	box(im, x - 1, y - 2, w + 2, 2, tone(WOOD, 0.1))
	for j in hgt:
		var sag := 1 if j > hgt - 4 else 0
		box(im, x + sag, y + j, w - sag * 2, 1, silk)
		px(im, x + sag, y + j, tone(silk, 0.25))
		box(im, x + w - 2 - sag, y + j, 2, 1, tone(silk, -0.35))
		if j % 4 < 2:
			px(im, x + 2, y + j, GOLD)
			px(im, x + w - 4, y + j, GOLD)
	var cx := x + w / 2 - 1
	var cy := y + hgt / 2
	for j in range(-7, 8):
		for i in range(-7, 8):
			var k := star(i, j)
			if k < 9.0:
				px(im, cx + i, cy + j, GOLD if k > 7.4 else (tone(silk, -0.25) if k > 4.0 else (IVORY if k > 2.6 else Color("2f8f8c"))))
	for i in w / 2:
		box(im, x + i * 2, y + hgt, 1, 3 if i % 2 else 2, GOLD)


static func facade(im: Image, f: Dictionary, tiles: Array, plasters: Array) -> void:
	var x: int = f["p"].x * 2
	var y: int = f["p"].y * 2
	var n: int = f["seed"]
	var tile: Color = tiles[f["style"]]
	var wall: Color = plasters[(n / 5) % 4]
	var tall: bool = f["high"]
	var top := y - (102 if tall else 82)
	plaster(im, Rect2i(x, top, 128, y - top), wall, n)
	# угол дома в тени
	for j in y - top:
		box(im, x + 124, top + j, 4, 1, tone(wall, -0.30))
		px(im, x, top + j, tone(wall, 0.22))
	# зубцы парапета
	for k in 8:
		var u := x + k * 16
		box(im, u + 1, top - 9, 12, 10, tone(wall, -0.22))
		box(im, u + 2, top - 10, 10, 10, wall)
		box(im, u + 3, top - 11, 8, 1, IVORY)
		box(im, u + 2, top - 10, 10, 1, tone(wall, 0.3))
		box(im, u + 10, top - 9, 2, 9, tone(wall, -0.18))
		box(im, u + 6, top - 6, 2, 4, tone(wall, -0.55))
	if n % 3 == 1:
		# труба с шапкой
		box(im, x + 20, top - 21, 14, 22, tone(Color("a9593c"), -0.18))
		box(im, x + 21, top - 21, 9, 22, Color("a9593c"))
		for j in 5:
			box(im, x + 21 + (j % 2) * 3, top - 18 + j * 4, 9, 1, tone(Color("a9593c"), -0.3))
		box(im, x + 18, top - 23, 18, 3, tone(GOLD, -0.2))
		box(im, x + 18, top - 23, 18, 1, IVORY)
		box(im, x + 23, top - 21, 7, 2, INK)
	# пояс гириха
	box(im, x, top, 128, 17, tone(tile, -0.45))
	box(im, x, top, 128, 1, IVORY)
	box(im, x, top + 1, 128, 1, tone(GOLD, -0.2))
	girih(im, Rect2i(x, top + 2, 128, 13), 13, tone(tile, -0.18), tone(tile, 0.10), GOLD)
	box(im, x, top + 15, 128, 1, GOLD)
	box(im, x, top + 16, 128, 1, tone(BEAM, -0.4))
	for u in 128:
		soft(im, x + u, top + 17, -0.34)
		soft(im, x + u, top + 18, -0.18)
	var other: Color = tiles[(int(f["style"]) + 2) % 5]
	for j in 3:
		arch(im, x + 24 + j * 40, top + 22, 28, 11, tile, 0, n + j)
		if (n + j) % 3 == 0:
			# ставни
			for d: int in [-1, 1]:
				var u := x + 24 + j * 40 + d * 17
				box(im, u - 3, top + 28, 7, 22, tone(tile, -0.12))
				box(im, u - 3, top + 28, 7, 1, tone(tile, 0.35))
				for k in 6:
					box(im, u - 2, top + 30 + k * 3, 5, 1, tone(tile, 0.18))
					box(im, u - 2, top + 31 + k * 3, 5, 1, tone(tile, -0.38))
		if j < 2:
			var u := x + 44 + j * 40
			for jj in range(-4, 5):
				for i in range(-4, 5):
					var k := star(i, jj)
					if k < 5.4:
						px(im, u + i, top + 32 + jj, GOLD if k > 3.9 else (other if k > 1.5 else IVORY))
	var deck := top + 54
	# балкон: балясины, перила, концы балок и тень под ними
	for u in 128:
		for jj in 12:
			soft(im, x + u, deck - 12 + jj, -0.14)
	for k in 21:
		var u := x + 2 + k * 6
		box(im, u, deck - 10, 2, 10, tone(WOOD, -0.05))
		box(im, u - 1, deck - 7, 4, 3, tone(WOOD, 0.08))
		px(im, u, deck - 7, tone(WOOD, 0.4))
		px(im, u + 1, deck - 9, tone(WOOD, -0.4))
	box(im, x, deck - 12, 128, 3, WOOD)
	box(im, x, deck - 12, 128, 1, GOLD)
	box(im, x, deck, 128, 7, BEAM)
	box(im, x, deck, 128, 1, GOLD)
	box(im, x, deck + 1, 128, 2, tone(WOOD, 0.05))
	box(im, x, deck + 7, 128, y - deck - 7, tone(wall, -0.40))
	plaster(im, Rect2i(x + 6, deck + 12, 116, maxi(1, y - deck - 12)), tone(wall, -0.34), n + 9)
	for k in 16:
		box(im, x + 2 + k * 8, deck + 6, 4, 4, tone(WOOD, 0.02))
		box(im, x + 2 + k * 8, deck + 6, 4, 1, tone(WOOD, 0.32))
		box(im, x + 2 + k * 8, deck + 10, 4, 1, INK)
	if tall:
		for k in 3:
			arch(im, x + 25 + k * 38, deck + 15, 30, 11, tone(tile, -0.12), [1, 2, 0][(k + n) % 3], n + k)
	else:
		for k in 3:
			var u := x + 14 + k * 38
			box(im, u, deck + 12, 24, 14, tone(BEAM, -0.25))
			for j in 4:
				box(im, u + 1, deck + 13 + j * 3, 22, 2, tone(WOOD, -0.12 + 0.05 * (j % 2)))
				box(im, u + 1, deck + 13 + j * 3, 22, 1, tone(WOOD, 0.14))
			box(im, u + 11, deck + 12, 2, 14, INK)
			box(im, u + 9, deck + 18, 1, 3, GOLD)
			box(im, u + 14, deck + 18, 1, 3, GOLD)
	# тень от балкона
	for u in 116:
		for jj in 5:
			soft(im, x + 6 + u, deck + 11 + jj, -0.34 + jj * 0.06)
	for k in [6, 44, 82, 120]:
		column(im, x + k, deck + 7, y)
	if n % 3 != 2:
		hanging(im, x + 10 + (n % 3) * 40, deck - 11, 28, 30, tiles[(int(f["style"]) + 2) % 5])
	for k in 3:
		leaves(im, x + 14 + (k * 42 + n * 2) % 100, top + 12, 14 + (n * 2 + k * 14) % 26, n + k)


# ---------- старые спрайты в мелком пикселе ----------

# Удвоение без лесенок (Scale2x), тонкий контур и мягкий объём сверху-слева
static func refine(src: Image) -> Image:
	var w := src.get_width()
	var hh := src.get_height()
	var out := Image.create(w * 2, hh * 2, false, Image.FORMAT_RGBA8)
	var clear := Color(0, 0, 0, 0)
	for y in hh:
		for x in w:
			var p := src.get_pixel(x, y)
			var a := src.get_pixel(x, y - 1) if y > 0 else clear
			var b := src.get_pixel(x + 1, y) if x < w - 1 else clear
			var c := src.get_pixel(x - 1, y) if x > 0 else clear
			var d := src.get_pixel(x, y + 1) if y < hh - 1 else clear
			var e0 := p
			var e1 := p
			var e2 := p
			var e3 := p
			if c == a and c != d and a != b:
				e0 = a
			if a == b and a != c and b != d:
				e1 = b
			if d == c and d != b and c != a:
				e2 = c
			if b == d and b != a and d != c:
				e3 = d
			out.set_pixel(x * 2, y * 2, e0)
			out.set_pixel(x * 2 + 1, y * 2, e1)
			out.set_pixel(x * 2, y * 2 + 1, e2)
			out.set_pixel(x * 2 + 1, y * 2 + 1, e3)
	return out


# тонкий контур: тёмный оттенок соседнего цвета, а не один чёрный на всё
static func rim(im: Image) -> Image:
	var w := im.get_width() + 2
	var hh := im.get_height() + 2
	var src := Image.create(w, hh, false, Image.FORMAT_RGBA8)
	src.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(1, 1))
	var out := src.duplicate() as Image
	for y in hh:
		for x in w:
			if src.get_pixel(x, y).a > 0.5:
				continue
			var n := clear_px
			for d: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				var q := Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < hh and src.get_pixelv(q).a > 0.5:
					n = src.get_pixelv(q)
					break
			if n.a > 0.5:
				var k := tone(n, -0.72)
				k.a = 1.0
				out.set_pixel(x, y, k)
	return out
const clear_px := Color(0, 0, 0, 0)


# тело вращения: кувшин, колонна, бочка. prof — половина ширины по строкам
static func lathe(im: Image, cx: float, y0: int, prof: Array, c: Color, shine := 0.5) -> void:
	for j in prof.size():
		var r := float(prof[j])
		var x0 := roundi(cx - r)
		var n := roundi(cx + r) - x0
		for i in n:
			var u := (i + 0.5) / maxf(1.0, n) * 2.0 - 1.0
			# свет слева: ярче на трети ширины, справа уходит в тень, у края отражённый свет
			var k := 0.30 - absf(u + 0.42) * 0.62
			if u > 0.84:
				k += 0.14
			k = roundf((k + ([0.0, 0.05][(i + j) & 1])) * 9.0) / 9.0
			if absf(u + 0.42) < 0.09:
				k += shine * 0.45
			px(im, x0 + i, y0 + j, tone(c, clampf(k, -0.6, 0.7)))


# ряд значений профиля по опорным точкам [строка, половина ширины]
static func curve(pts: Array) -> Array:
	var out := []
	for k in pts.size() - 1:
		var a: Array = pts[k]
		var b: Array = pts[k + 1]
		for y in range(int(a[0]), int(b[0])):
			var t: float = (float(y) - a[0]) / (float(b[0]) - a[0])
			out.append(lerpf(a[1], b[1], t * t * (3.0 - 2.0 * t)))
	return out


static func plank(im: Image, r: Rect2i, c: Color, across := false) -> void:
	im.fill_rect(r, c)
	var x := r.position.x
	var y := r.position.y
	if across:
		box(im, x, y, r.size.x, 1, tone(c, 0.28))
		box(im, x, r.end.y - 1, r.size.x, 1, tone(c, -0.34))
	else:
		box(im, x, y, 1, r.size.y, tone(c, 0.24))
		box(im, r.end.x - 1, y, 1, r.size.y, tone(c, -0.34))
	for k in r.size.x * r.size.y / 26:
		var u := x + 1 + int(h(x + k, y, 311) * maxi(1, r.size.x - 3))
		var v := y + 1 + int(h(x, y + k, 312) * maxi(1, r.size.y - 3))
		var l := 2 + int(h(u, v, 313) * 5)
		if across:
			box(im, u, v, mini(l, r.end.x - 1 - u), 1, tone(c, -0.16))
		else:
			box(im, u, v, 1, mini(l, r.end.y - 1 - v), tone(c, -0.16))


static func blank(w: int, hh: int) -> Image:
	return Image.create(w, hh, false, Image.FORMAT_RGBA8)
