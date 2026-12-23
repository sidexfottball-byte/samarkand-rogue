extends RefCounted
# Стены, порталы, ковры, арыки и ворота мелким пикселем (32 точки на плитку). Полы и фасады — fine.gd.
const F := preload("res://fine.gd")
const T := 32


# лицевая стена полосой высотой 64: карниз, пояс гириха, кирпич, ниши
static func wall_face(im: Image, p: Dictionary, w: int, torch_xs: Array, style: String) -> void:
	var c1: Color = p["wall1"]
	var c2: Color = p["wall2"]
	var mortar: Color = p["mortar"]
	F.box(im, 0, 0, w, 8, p["cornice"])
	F.box(im, 0, 0, w, 1, F.tone(p["cornice"], 0.55))
	F.box(im, 0, 1, w, 2, F.tone(p["cornice"], 0.22))
	F.box(im, 0, 6, w, 2, F.tone(p["cornice"], -0.34))
	for k in w / 8:
		# зубчики под карнизом
		F.box(im, k * 8 + 1, 5, 5, 3, F.tone(p["cornice"], 0.06))
		F.box(im, k * 8 + 1, 5, 5, 1, F.tone(p["cornice"], 0.34))
	F.box(im, 0, 8, w, 1, p["trim"])
	F.box(im, 0, 9, w, 1, F.tone(p["trim"], -0.35))
	if style == "check":
		for x in w / 12 + 1:
			for y in 2:
				var c: Color = p["band1"] if (x + y) % 2 == 0 else p["band2"]
				F.box(im, x * 12, 10 + y * 6, 12, 6, c)
				F.box(im, x * 12, 10 + y * 6, 12, 1, F.tone(c, 0.22))
				F.box(im, x * 12 + 11, 10 + y * 6, 1, 6, F.tone(c, -0.25))
				F.box(im, x * 12 + 4, 12 + y * 6, 4, 2, F.tone(c, -0.18))
	else:
		F.girih(im, Rect2i(0, 10, w, 12), 12, F.tone(p["band1"], -0.22), p["band2"], p["trim"])
	F.box(im, 0, 22, w, 1, F.tone(p["trim"], -0.12))
	F.box(im, 0, 23, w, 1, F.tone(p["trim"], -0.55))
	F.box(im, 0, 24, w, 40, mortar)
	for row in 5:
		for k in w / 16 + 1:
			var x := k * 16 - (row % 2) * 8
			var q := F.h(k, row, 201)
			var c := F.tone(c1.lerp(c2, q), (F.h(row, k, 202) - 0.5) * 0.20)
			var y := 24 + row * 7
			F.box(im, x, y, 15, 6, c)
			F.box(im, x, y, 15, 1, F.tone(c, 0.20))
			F.box(im, x, y + 5, 15, 1, F.tone(c, -0.18))
			F.box(im, x + 2 + int(q * 9), y + 2, 3, 1, F.tone(c, -0.13))
			if q > 0.93:
				F.box(im, x + 10, y, 5, 3, mortar)
	for x in w:
		F.soft(im, x, 24, -0.36)
		F.soft(im, x, 25, -0.18)
	F.box(im, 0, 59, w, 3, F.tone(c2, 0.05))
	F.box(im, 0, 59, w, 1, F.tone(c1, 0.30))
	F.box(im, 0, 62, w, 2, F.tone(c2, -0.55))
	if p["niche"]:
		var cx := 48
		var n := 0
		while cx < w - 24:
			var busy := false
			for tx in torch_xs:
				if absi(int(tx) * 2 - cx) < 23:
					busy = true
			if not busy:
				F.arch(im, cx, 28, 30, 11, F.tone(p["trim"], -0.25), 2 if n % 2 == 0 else 0, n)
			cx += 96
			n += 1


static func side_wall(im: Image, p: Dictionary, x: int, y: int, left: bool) -> void:
	var base := F.tone(p["wall2"], -0.30)
	F.box(im, x, y, T, T, F.tone(p["mortar"], -0.2))
	for row in 4:
		var c := F.tone(base, (F.h(x, y + row, 211) - 0.5) * 0.2)
		F.box(im, x, y + row * 8, T, 7, c)
		F.box(im, x, y + row * 8, T, 1, F.tone(c, 0.10))
		F.box(im, x + (12 if row % 2 else 24), y + row * 8, 1, 7, F.tone(p["mortar"], -0.2))
	var e := x + T - 4 if left else x
	F.box(im, e, y, 4, T, p["cornice"])
	F.box(im, e + (3 if left else 0), y, 1, T, F.tone(p["cornice"], 0.35))
	F.box(im, e + (0 if left else 3), y, 1, T, F.tone(p["cornice"], -0.45))
	for k in 4:
		F.box(im, e, y + k * 8 + 7, 4, 1, F.tone(p["cornice"], -0.25))


static func bottom_wall(im: Image, p: Dictionary, x: int, y: int) -> void:
	F.box(im, x, y, T, T, p["mortar"])
	F.box(im, x, y, T, 5, p["cornice"])
	F.box(im, x, y, T, 1, F.tone(p["cornice"], 0.55))
	F.box(im, x, y + 1, T, 1, F.tone(p["cornice"], 0.24))
	F.box(im, x, y + 4, T, 1, F.tone(p["cornice"], -0.4))
	for row in 3:
		for k in 3:
			var u := x + k * 16 - (row % 2) * 8
			var u0 := maxi(u, x)
			var u1 := mini(u + 15, x + T)
			if u1 <= u0:
				continue
			var c := F.tone(Color(p["wall1"]).lerp(p["wall2"], F.h(u, y + row, 221)), 0.10)
			F.box(im, u0, y + 6 + row * 9, u1 - u0, 8, c)
			F.box(im, u0, y + 6 + row * 9, u1 - u0, 1, F.tone(c, 0.2))
			F.box(im, u0, y + 13 + row * 9, u1 - u0, 1, F.tone(c, -0.2))


# верх толстой стены, куда не ступить
static func cap(im: Image, p: Dictionary, x: int, y: int) -> void:
	var c := F.tone(p["wall2"], -0.52)
	F.box(im, x, y, T, T, c)
	for k in 12:
		var u := x + int(F.h(x + k, y, 231) * 28)
		var v := y + int(F.h(x, y + k, 232) * 31)
		F.box(im, u, v, 3, 1, F.tone(c, (F.h(u, v, 233) - 0.5) * 0.25))


# ковёр ручной работы: бахрома, три каймы, поле с медальонами-гёль и угловые четверти
static func carpet(im: Image, p: Dictionary, r: Rect2i, quiet := false) -> void:
	var a: Color = p["carpet"]
	var b: Color = p["carpet2"]
	var g: Color = p["gold"]
	var ivory := Color("efdcb4")
	var blue := Color("254a6b") if a.r > a.b else Color("8a2f38")
	for y in range(r.position.y + 1, r.end.y - 1, 2):
		for k in 4:
			F.px(im, r.position.x - 1 - k, y + (k / 3), ivory if k < 3 else F.tone(ivory, -0.3))
			F.px(im, r.end.x + k, y + (k / 3), ivory if k < 3 else F.tone(ivory, -0.3))
	var mid := r.get_center()
	for y in r.size.y:
		for x in r.size.x:
			var e := mini(mini(x, r.size.x - 1 - x), mini(y, r.size.y - 1 - y))
			var along := x if mini(y, r.size.y - 1 - y) == e else y
			var c := a
			if e < 2:
				c = F.tone(a, -0.35)
			elif e < 3:
				c = ivory
			elif e < 6:
				c = blue if (along / 3) % 2 == 0 else b
			elif e == 6:
				c = g
			elif e < 14:
				# главная кайма: цветки в ромбах
				var u := posmod(along, 14) - 7
				var v := e - 10
				var m := absi(u) + absi(v)
				c = blue
				if m < 2:
					c = ivory
				elif m < 4:
					c = b
				elif m == 4:
					c = g
				elif absi(u) > 5 and absi(v) < 2:
					c = Color("4f8f86")
			elif e == 14:
				c = g
			elif e == 15:
				c = F.tone(a, -0.3)
			else:
				# поле спокойное, чтобы на нём читались люди и вещи: редкие гёли, у ковра логова один медальон
				var cw := 56
				var ch := 44
				var u := posmod(x - r.size.x / 2 + cw / 2, cw) - cw / 2
				var v := posmod(y - r.size.y / 2 + ch / 2, ch) - ch / 2
				var m := absf(u) / 14.0 + absf(v) / 11.0
				if quiet:
					u = x - r.size.x / 2
					v = y - r.size.y / 2
					m = absf(u) / (r.size.x * 0.30) + absf(v) / (r.size.y * 0.30)
				c = a
				var wave := 0.05 * sin((absf(u) - absf(v)) * 0.9)
				if m < 0.13:
					c = ivory
				elif m < 0.36 + wave:
					c = F.tone(blue, -0.1)
				elif m < 0.44 + wave:
					c = F.tone(g, -0.15)
				elif m < 0.84 + wave:
					c = F.tone(a, 0.10) if posmod(u + v, 6) and posmod(u - v, 6) else F.tone(b, 0.12)
				elif m < 0.93 + wave:
					c = F.tone(g, -0.28)
				elif m > 1.06:
					var i := posmod(x - r.size.x / 2, 14) - 7
					var j := posmod(y - r.size.y / 2, 14) - 7
					if absi(i) + absi(j) < 2:
						c = F.tone(a, 0.20)
					elif absi(i) + absi(j) == 7:
						c = F.tone(a, -0.12)
				if quiet and e < 40:
					# четверти медальона по углам
					var cu := minf(x, r.size.x - 1 - x) - 16.0
					var cv := minf(y, r.size.y - 1 - y) - 16.0
					var q := cu / 26.0 + cv / 20.0
					if q < 0.8:
						c = F.tone(blue, -0.1) if q < 0.62 else F.tone(g, -0.2)
			# узелки: каждая вторая строка чуть темнее
			if y % 2:
				c = F.tone(c, -0.05)
			if F.h(x / 3, y / 2, 241) < 0.10:
				c = F.tone(c, -0.10)
			im.set_pixel(r.position.x + x, r.position.y + y, c)
	# потёртая середина, где ходят
	for k in r.size.x * r.size.y / 160:
		var u := mid.x + int((F.h(k, 1, 242) - 0.5) * r.size.x * 0.8)
		var v := mid.y + int((F.h(k, 2, 242) - 0.5) * r.size.y * 0.6)
		for i in 3:
			F.soft(im, u + i, v, 0.10)


# выложенная в мостовой большая звезда: три пояса гириха, лепестки и круг с лучами
static func medallion(im: Image, p: Dictionary, cx: int, cy: int, rad: int) -> void:
	var g: Color = p["gold"]
	var b1: Color = p["band1"]
	var b2: Color = p["band2"]
	var ivory := Color("e8dcc0")
	for y in range(-rad, rad + 1):
		for x in range(-rad, rad + 1):
			var d := sqrt(float(x * x + y * y))
			if d > rad:
				continue
			var a := atan2(float(y), float(x))
			var t := d / rad
			var petal := absf(cos(a * 4.0))
			var edge := 0.42 + 0.44 * pow(petal, 0.7)
			var c := F.tone(b1, -0.38)
			if t > 0.97:
				c = F.tone(g, -0.3)
			elif t > 0.94:
				c = g
			elif t > 0.89:
				c = ivory if posmod(int((a + PI) / TAU * 96.0), 2) == 0 else b1
			elif t > 0.87:
				c = g
			elif t < 0.10:
				c = g if t > 0.05 else ivory
			elif t < 0.24:
				c = b1 if posmod(int((a + PI) / TAU * 32.0), 2) == 0 else ivory
			elif t < 0.27:
				c = g
			elif t < edge:
				c = b2 if edge - t > 0.05 else g
				if edge - t > 0.09:
					c = F.tone(b2, -0.16) if petal > 0.985 else b2
				if edge - t > 0.15 and t > 0.30:
					c = F.tone(b1, 0.06)
					if absf(petal - 0.985) < 0.012:
						c = ivory
			elif (x + y) % 6 == 0 or (x - y) % 6 == 0:
				c = F.tone(b1, -0.12)
			# швы мозаики
			if F.h(x >> 2, y >> 2, 251) < 0.16:
				c = F.tone(c, -0.12)
			elif F.h(x >> 2, y >> 2, 252) < 0.10:
				c = F.tone(c, 0.12)
			F.px(im, cx + x, cy + y, c)


static func arik(im: Image, tx: int, ty: int, horiz: bool) -> void:
	for a in range(6, 26):
		var c: Color
		if a < 8 or a > 23:
			c = Color("7d5a38")
		elif a < 11 or a > 20:
			c = Color("4a3424")
		else:
			c = Color("1f5064").lerp(Color("2c7284"), (a - 11) / 9.0)
		for k in T:
			var x := tx * T + (k if horiz else a)
			var y := ty * T + (a if horiz else k)
			var o := c
			if a >= 11 and a <= 20:
				if F.h((x if horiz else y) / 5, a, 261) < 0.14:
					o = Color("5fa7b4")
				elif a == 11:
					o = Color("143844")
			elif F.h(x, y, 262) < 0.16:
				o = F.tone(c, 0.20 if a < 8 else -0.2)
			im.set_pixel(x, y, o)
	for k in 3:
		var s := int(F.h(tx + k, ty, 263) * 28)
		var side := 7 if k % 2 else 25
		if F.h(tx, ty + k, 264) < 0.5:
			F.tuft(im, tx * T + (s if horiz else side), ty * T + (side if horiz else s) + 2, tx + k)


# широкая вода: берег только по внешнему краю, на глубине рябь
static func river(im: Image, r: Rect2i) -> void:
	var box := Rect2i(r.position * T, r.size * T)
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var up := y - box.position.y - 5 - int(3.0 * sin(x * 0.045) + 2.0 * sin(x * 0.13 + 1.0))
			var down := box.end.y - 1 - y - 5 - int(3.0 * sin(x * 0.05 + 2.0) + 2.0 * sin(x * 0.11))
			var d := mini(up, down)
			if d < -4:
				continue
			var c: Color
			if d < 0:
				c = F.tone(Color("7d5a38"), (F.h(x, y, 262) - 0.5) * 0.3 - (0.25 if d > -2 else 0.0))
			elif d < 3:
				c = Color("143844")
			else:
				c = Color("1f5064").lerp(Color("2f7f92"), clampf((d - 3) / 34.0, 0.0, 1.0))
				var w := F.h((x + int(4.0 * sin(y * 0.3))) / 9, y, 261)
				if w < 0.07:
					c = Color("5fa7b4")
				elif w > 0.94:
					c = F.tone(c, -0.2)
			im.set_pixel(x, y, c)
	for k in r.size.x:
		for s in 2:
			if F.h(r.position.x + k, s, 264) < 0.6:
				F.tuft(im, box.position.x + k * T + int(F.h(k, s, 263) * 28), (box.position.y + 5) if s == 0 else (box.end.y - 3), k)


static func bridge(im: Image, tx: int, ty: int) -> void:
	var x := tx * T
	var y := ty * T
	F.box(im, x, y + 3, T, 26, F.tone(F.BEAM, -0.45))
	for k in 5:
		var c := F.tone(F.WOOD, (F.h(tx * 5 + k, ty, 271) - 0.5) * 0.35)
		var w := 6
		F.box(im, x + k * 6 + (k + 1) / 2, y + 4, w, 23, c)
		F.box(im, x + k * 6 + (k + 1) / 2, y + 4, w, 1, F.tone(c, 0.35))
		F.box(im, x + k * 6 + (k + 1) / 2, y + 4, 1, 23, F.tone(c, 0.14))
		F.box(im, x + k * 6 + (k + 1) / 2 + 2, y + 9 + k * 2, 1, 7, F.tone(c, -0.22))
		for v in [7, 24]:
			F.px(im, x + k * 6 + (k + 1) / 2 + 3, y + v, F.INK)
	F.box(im, x, y + 27, T, 2, F.tone(F.BEAM, -0.1))


# ворота на выход: арка с двумя окованными створками и золотым замком
static func gate(im: Image, p: Dictionary, x: int, y: int) -> void:
	var g: Color = p["gold"]
	for j in range(4, 64):
		var w := F.keel(j - 4, 24, 28)
		F.box(im, x + 32 - w, y + j, w * 2, 1, F.tone(g, -0.12))
		F.px(im, x + 32 - w, y + j, F.tone(g, 0.5))
	for j in range(8, 64):
		var w := F.keel(j - 8, 22, 24)
		F.box(im, x + 32 - w, y + j, w * 2, 1, Color("2a1c34"))
	for j in range(12, 64):
		var w := F.keel(j - 12, 20, 22)
		for i in range(-w, w):
			var plank := posmod(i, 7)
			var c := F.tone(Color("54382f"), 0.04 * (posmod(i, 14) / 7))
			if plank == 0:
				c = Color("2a1a20")
			elif plank == 1:
				c = F.tone(c, 0.20)
			if j in [26, 27, 48, 49]:
				c = F.tone(Color("7c7484"), 0.2 if j % 2 == 0 else -0.2)
				if posmod(i, 7) == 3:
					c = g
			im.set_pixel(x + 32 + i, y + j, c)
		F.box(im, x + 31, y + j, 2, 1, F.INK)
	F.box(im, x + 27, y + 34, 10, 11, F.tone(g, -0.45))
	F.box(im, x + 28, y + 35, 8, 9, g)
	F.box(im, x + 28, y + 35, 8, 1, F.IVORY)
	F.box(im, x + 31, y + 38, 2, 4, F.INK)
	F.box(im, x + 29, y + 30, 6, 1, F.tone(g, 0.2))
	F.box(im, x + 28, y + 31, 1, 4, g)
	F.box(im, x + 35, y + 31, 1, 4, g)


# ---------- портал медресе (пештак) ----------

static func portal(im: Image, p: Dictionary, cx: int, top: int, w: int, motif: String, is_gate: bool, rise := 56) -> void:
	var x0 := cx - w / 2
	var yt := top - rise
	var yb := top + 61
	var b1: Color = p["band1"]
	var b2: Color = p["band2"]
	var g: Color = p["trim"]
	var ivory := Color("f3ead2")
	var sand := Color("d2ae78")
	# башенки-гулдаста со спиральным узором и бирюзовой головкой
	for side in [x0 - 11, x0 + w + 1]:
		for y in range(yt - 12, yb + 1):
			for k in 10:
				var m := posmod(y + k * (1 if side < cx else -1), 12)
				var c := b1 if m < 4 else (ivory if m < 6 else (b2 if m < 10 else ivory))
				if k < 2:
					c = F.tone(c, 0.18)
				elif k > 6:
					c = F.tone(c, -0.22 - 0.1 * (k - 7))
				F.px(im, side + k, y, c)
		F.box(im, side - 1, yt - 14, 12, 3, g)
		F.box(im, side - 1, yt - 14, 12, 1, ivory)
		for j in 13:
			var r := int(6.0 * sqrt(maxf(0.0, 1.0 - pow((j - 7) / 7.5, 2)))) if j > 2 else j / 2
			F.box(im, side + 5 - r, yt - 27 + j, r * 2, 1, F.tone(b2, -0.10))
			F.box(im, side + 5 - r, yt - 27 + j, maxi(1, r / 2), 1, F.tone(b2, 0.34))
		F.box(im, side + 4, yt - 31, 2, 5, g)
		F.box(im, side - 1, yb - 8, 12, 9, sand)
		F.box(im, side - 1, yb - 8, 12, 1, F.tone(sand, 0.4))
	# тело портала
	F.box(im, x0, yt, w, yb - yt + 1, F.tone(sand, -0.12))
	F.box(im, x0 - 2, yt - 4, w + 4, 5, sand)
	F.box(im, x0 - 2, yt - 4, w + 4, 1, F.tone(sand, 0.5))
	F.box(im, x0, yt + 1, w, 1, F.tone(sand, -0.5))
	# кайма гириха по трём сторонам
	F.girih(im, Rect2i(x0 + 2, yt + 2, w - 4, 14), 14, F.tone(b1, -0.24), b2, g)
	F.girih(im, Rect2i(x0 + 2, yt + 16, 14, yb - yt - 16), 14, F.tone(b1, -0.24), b2, g)
	F.girih(im, Rect2i(x0 + w - 16, yt + 16, 14, yb - yt - 16), 14, F.tone(b1, -0.24), b2, g)
	# лента с белой вязью по синему
	var ix := x0 + 17
	var iw := w - 34
	F.box(im, ix - 1, yt + 16, iw + 2, yb - yt - 15, g)
	F.box(im, ix, yt + 17, iw, 9, F.tone(b1, -0.32))
	for x in range(ix + 2, ix + iw - 2):
		var q := F.h(x / 2, motif.length(), 281)
		F.px(im, x, yt + 23, ivory)
		if q < 0.42:
			F.box(im, x, yt + 19 + int(q * 7), 1, 5 - int(q * 7), ivory)
		elif q > 0.90:
			F.px(im, x, yt + 25, ivory)
			F.px(im, x, yt + 19, Color("7fd6d0"))
	F.box(im, ix, yt + 26, iw, 1, g)
	# тимпан: поле с побегами
	var field := F.tone(b1, -0.10)
	if motif == "gold":
		field = Color("9a6a1c")
	F.box(im, ix, yt + 27, iw, yb - yt - 26, field)
	var hw := iw / 2 - 5
	var ya := yt + 34
	var spring := int(hw * 0.95)
	for y in range(yt + 27, ya + spring):
		for x in range(ix, ix + iw):
			var u := x - cx
			var v := y - yt
			var s := sin(u * 0.32 + sin(v * 0.36) * 1.8) + cos(v * 0.42 + sin(u * 0.21) * 1.6)
			if absf(s) < 0.16:
				im.set_pixel(x, y, F.tone(b2, -0.05) if motif != "gold" else Color("e8c25a"))
			elif s > 1.68:
				im.set_pixel(x, y, ivory)
			elif s < -1.72:
				im.set_pixel(x, y, g)
	# арка с мукарнами
	for j in range(-4, yb - ya + 1):
		var k := F.keel(j + 4, spring, hw + 3)
		F.box(im, cx - k, ya + j, k * 2 + 1, 1, g)
		k = F.keel(j + 3, spring, hw + 2)
		F.box(im, cx - k, ya + j, k * 2 + 1, 1, b2 if posmod(j, 8) < 5 else ivory)
	for j in yb - ya + 1:
		var k := F.keel(j, spring, hw)
		var depth := float(j) / (yb - ya)
		F.box(im, cx - k, ya + j, k * 2 + 1, 1, F.tone(b1, -0.66 + 0.22 * depth))
	var tiers := maxi(3, spring / 9)
	for t in tiers:
		var y := ya + 4 + t * 7
		var k := F.keel(4 + t * 7, spring, hw) - 1
		var cell := 9
		for x in range(-k, k + 1):
			var u := posmod(x + (t % 2) * 4 + 900, cell) - 4
			var drop := 6 - absi(u)
			for j in maxi(0, drop):
				var c := F.tone(sand, -0.10 - 0.07 * t - 0.05 * j)
				if j == drop - 1:
					c = F.tone(c, -0.45)
				elif u == -2 or j == 0:
					c = F.tone(c, 0.26)
				elif u > 1:
					c = F.tone(c, -0.18)
				F.px(im, cx + x, y + j, c)
	# задняя стена ниши с узором и дверь
	var back := ya + spring + 6
	for y in range(back, yb + 1):
		var k := F.keel(y - ya, spring, hw)
		for x in range(-k + 4, k - 3):
			if posmod(x + y, 8) == 0 or posmod(x - y, 8) == 0:
				F.soft(im, cx + x, y, 0.12)
		F.box(im, cx - k, y, 4, 1, F.tone(sand, -0.42))
		F.box(im, cx + k - 3, y, 4, 1, F.tone(sand, -0.22))
	if not is_gate:
		F.arch(im, cx, yb - 38, 37, 14, b2, 1, 3)
	# герб в тимпане
	match motif:
		"tiger":
			tiger(im, ix + 4, yt + 30, false)
			tiger(im, ix + iw - 37, yt + 30, true)
		"stars":
			for s: int in [-1, 1]:
				rosette(im, cx + s * (iw / 2 - 12), yt + 39, 9, g, b2, ivory)
		"gold":
			for s: int in [-1, 1]:
				rosette(im, cx + s * (iw / 2 - 12), yt + 39, 9, F.IVORY, b1, g)
	for y in range(yt, yb + 1):
		F.px(im, x0, y, F.tone(sand, 0.4))
		F.box(im, x0 + w - 2, y, 2, 1, F.tone(sand, -0.45))


static func rosette(im: Image, cx: int, cy: int, r: int, a: Color, b: Color, c: Color) -> void:
	for j in range(-r, r + 1):
		for i in range(-r, r + 1):
			var k := F.star(i, j) / r
			if k < 1.12:
				F.px(im, cx + i, cy + j, a if k > 0.92 or k < 0.22 else (b if k > 0.55 else (c if k > 0.40 else F.tone(b, -0.3))))


# лев-тигр Шердора с солнцем на спине
static func tiger(im: Image, x: int, y: int, flip: bool) -> void:
	var rows := [
		"..............YY..................",
		"..........Y..YYYY..Y..............",
		"...........YYYYYYYY......OO..OO...",
		"OO........YYYkYYkYYY....OOOOOOOO..",
		".OO.......YYYYYYYYYY...OOOOOOOOOO.",
		"..OO.......YYYkkYYY...OOkOOOkOOOO.",
		"...OO...OOOOYYYYOOOOOOOOOOOOOOOOw.",
		"...OOOOOOOOOOOOOOOOOOOOOOOOOOkkww.",
		"....OOOsOOOsOOOsOOOsOOOsOOOOOOww..",
		"....OOssOOssOOssOOssOOssOOOOww....",
		"....OOsOOOsOOOsOOOsOOOsOOOO.......",
		"....OOOOOOOOOOOOOOOOOOOOOOO.......",
		"...OOOOOO.....wwww....OOOOOO......",
		"...OOO.OOO...........OOO..OOO.....",
		"..OOO...OOO.........OOO....OOO....",
		"..ww.....ww.........ww......ww....",
	]
	var pal := {"O": Color("ec8f34"), "s": Color("6b2f18"), "k": Color("2a1620"), "w": Color("fbeccb"), "Y": Color("f7cf55")}
	for ry in rows.size():
		for rx in 34:
			var ch: String = rows[ry][rx]
			if pal.has(ch):
				var c: Color = pal[ch]
				if ry < 6 and ch == "O":
					c = F.tone(c, 0.14)
				elif ry > 10 and ch == "O":
					c = F.tone(c, -0.16)
				F.px(im, x + (33 - rx if flip else rx), y + ry, c)


# панджара на глухой стене второго этажа
static func lattice(im: Image, x: int, y: int, glaze: Color, n: int) -> void:
	F.arch(im, x, y, 38, 12, glaze, 0, n)
	F.box(im, x - 15, y + 40, 31, 3, F.tone(F.WOOD, -0.25))
	F.box(im, x - 15, y + 40, 31, 1, F.GOLD)


# доски логова: сучки, гвозди, щели
static func planks(im: Image, r: Rect2i, seed: int) -> void:
	for row in ceili(r.size.y / 14.0):
		var y := r.position.y + row * 14
		var x := r.position.x - int(F.h(row, seed, 291) * 60)
		while x < r.end.x:
			var w := 54 + int(F.h(x, row, 292) * 44)
			var c := F.tone(Color("b8794a"), -0.05 - F.h(x + row, seed, 293) * 0.24)
			for j in mini(14, r.end.y - y):
				var a := maxi(x, r.position.x)
				var b := mini(x + w, r.end.x)
				if b <= a:
					continue
				var k := c
				if j == 13:
					k = Color("4d2c2c")
				elif j == 0:
					k = F.tone(c, 0.26)
				elif j == 12:
					k = F.tone(c, -0.2)
				F.box(im, a, y + j, b - a, 1, k)
			for g in 7:
				var u := x + 3 + int(F.h(x + g, row, 294) * (w - 18))
				var v := y + 2 + int(F.h(x, row + g, 295) * 9)
				var ww := 6 + int(F.h(u, v, 296) * 16)
				if u >= r.position.x and u + ww < r.end.x and v < r.end.y:
					F.box(im, u, v, ww, 1, F.tone(c, -0.14 if g % 3 else 0.12))
			if F.h(x, row, 297) < 0.35:
				var u := x + 12 + int(F.h(row, x, 298) * (w - 26))
				if u - 4 > r.position.x and u + 5 < r.end.x and y + 10 < r.end.y:
					F.ell(im, u, y + 6, 4, 3, F.tone(c, -0.18))
					F.ell(im, u, y + 6, 2, 1, F.tone(c, -0.42))
			if x > r.position.x and x < r.end.x:
				F.box(im, x, y, 1, mini(14, r.end.y - y), Color("4d2c2c"))
			for v in [3, 9]:
				for u in [x + 3, x + w - 4]:
					if u >= r.position.x and u < r.end.x and y + v < r.end.y:
						im.set_pixel(u, y + v, Color("5a3434"))
			x += w


# мягкое пятно света, запечённое в стену и пол; ступеньки под пиксель-арт
static func glow(rad: int, c: Color, k: float) -> Image:
	var im := Image.create(rad * 2, int(rad * 1.42), false, Image.FORMAT_RGBA8)
	var cy := im.get_height() / 2.0
	for y in im.get_height():
		for x in rad * 2:
			var d := sqrt(pow(x + 0.5 - rad, 2) + pow(y + 0.5 - cy, 2) * 2.0) / rad
			if d < 1.0:
				var a := pow(1.0 - d, 2) * k
				a = floorf(a * 22.0 + [0.0, 0.5, 0.75, 0.25][(x & 1) + (y & 1) * 2]) / 22.0
				im.set_pixel(x, y, Color(c, a))
	return im


# комната логова: размер в плитках пола, картинка (tw+2) на (th+3) плиток; торчат факелы на северной стене
static func bake_room(p: Dictionary, key: String, tw: int, th: int, glow_k: float, torch: Image) -> Dictionary:
	var w := (tw + 2) * T
	var hh := (th + 3) * T
	var im := Image.create(w, hh, false, Image.FORMAT_RGBA8)
	im.fill(p["void"])
	var fr := Rect2i(T, 2 * T, tw * T, th * T)
	if key == "lair":
		planks(im, fr, 3)
	else:
		for y in range(2, th + 2):
			for x in range(1, tw + 1):
				match key:
					"mahalla": F.meadow(im, x, y)
					"caravan": F.clay(im, p, x, y)
					"palace": F.marble(im, p, x, y)
					_: F.flagstones(im, p, x, y)
	if (key == "lair" and tw < 10) or key == "palace":
		var mx := (4 if tw >= 10 else 2) if key == "lair" else 1
		carpet(im, p, Rect2i(T + mx * T, 3 * T, (tw - 2 * mx) * T, (th - 2) * T), true)
	var xs := []
	var tx := 64
	while tx < w / 2 - 40:
		xs.append(tx)
		tx += 96
	if tw < 10:
		xs = [56, w / 2 - 56]
	var strip := Image.create(w, 64, false, Image.FORMAT_RGBA8)
	wall_face(strip, p, w, xs, "girih")
	im.blit_rect(strip, Rect2i(0, 0, w, 64), Vector2i.ZERO)
	for y in range(2, th + 3):
		side_wall(im, p, 0, y * T, true)
		side_wall(im, p, w - T, y * T, false)
	for x in tw + 2:
		bottom_wall(im, p, x * T, (th + 2) * T)
	for x in range(1, tw + 1):
		im.blend_rect(fade(T, 24, 0.62, Vector2i(0, 1)), Rect2i(0, 0, T, 24), Vector2i(x * T, 2 * T))
		im.blend_rect(fade(T, 10, 0.3, Vector2i(0, -1)), Rect2i(0, 0, T, 10), Vector2i(x * T, (th + 2) * T - 10))
	for y in range(2, th + 2):
		im.blend_rect(fade(18, T, 0.5, Vector2i(1, 0)), Rect2i(0, 0, 18, T), Vector2i(T, y * T))
		im.blend_rect(fade(18, T, 0.5, Vector2i(-1, 0)), Rect2i(0, 0, 18, T), Vector2i(w - T - 18, y * T))
	var torches := []
	var g := glow(104, p["glow"], glow_k)
	for t: int in xs:
		im.blend_rect(g, Rect2i(Vector2i.ZERO, g.get_size()), Vector2i(t * 2 - 104, 44 - g.get_height() / 2))
		im.blend_rect(torch, Rect2i(Vector2i.ZERO, torch.get_size()), Vector2i(t * 2 - 4, 24))
		torches.append(Vector2(t, 12))
	return {"im": im, "torches": torches}


# тени стен на пол: готовые градиенты накладываются полосами
static var _fades := {}
static func fade(w: int, hh: int, power: float, dir: Vector2i) -> Image:
	var id := "%d:%d:%s" % [w, hh, dir]
	if not _fades.has(id):
		var im := Image.create(w, hh, false, Image.FORMAT_RGBA8)
		for y in hh:
			for x in w:
				var t := float(y) / hh
				if dir.y < 0:
					t = 1.0 - (y + 1.0) / hh
				elif dir.x > 0:
					t = float(x) / w
				elif dir.x < 0:
					t = 1.0 - (x + 1.0) / w
				var a := power * pow(1.0 - t, 1.4)
				a = floorf(a * 14.0 + [0.0, 0.5, 0.75, 0.25][(x & 1) + (y & 1) * 2]) / 14.0
				im.set_pixel(x, y, Color(0.05, 0.02, 0.10, a))
		_fades[id] = im
	return _fades[id]


static var _rugs := {}
static func rug(c: CanvasItem, at: Vector2, size: Vector2, tone: Color) -> void:
	var id := "%s:%s" % [size, tone]
	if not _rugs.has(id):
		var w := int(size.x / 1.5)
		var hh := int(size.y / 1.5)
		var im := Image.create(w + 8, hh, false, Image.FORMAT_RGBA8)
		carpet(im, {"carpet": tone, "carpet2": F.tone(tone, 0.2), "gold": F.GOLD}, Rect2i(4, 0, w, hh), true)
		_rugs[id] = ImageTexture.create_from_image(im)
	var t: ImageTexture = _rugs[id]
	c.draw_texture_rect(t, Rect2((at - t.get_size() * 0.75).round(), t.get_size() * 1.5), false)
