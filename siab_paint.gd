extends RefCounted
# Ущелье Сиаб: пол, вода и скалы одной картинкой. Карта знаков в siab.gd
const F := preload("res://fine.gd")
const M := preload("res://masonry.gd")
const Siab := preload("res://siab.gd")
const N := 32
const STONE := Color("6e6058")


static func paint(plan) -> Image:
	var im := Image.create(plan.W * N, plan.H * N, false, Image.FORMAT_RGBA8)
	im.fill(Color("1d1a22"))
	var org: Vector2i = plan.vault_at
	var tops: Array = range(6).map(func(k): return _top(k))
	for y in plan.H:
		for x in plan.W:
			var v := Vector2i(x, y) - org
			var o := Vector2i(x, y) * N
			match Siab.sign_at(v.x, v.y):
				"#":
					if Siab.sign_at(v.x, v.y - 1) == "L" or Siab.sign_at(v.x, v.y - 2) == "L" or Siab.sign_at(v.x, v.y - 3) == "L":
						_gulf(im, x, y, Siab.sign_at(v.x, v.y - 1) == "L")      # под карнизом пусто
					elif Siab.sign_at(v.x, v.y + 1) != "#":
						_face(im, x, y, 1, false)
					elif Siab.sign_at(v.x, v.y + 2) != "#":
						_face(im, x, y, 0, false)
					else:
						var far := _far(v)
						if far < 7:
							im.blit_rect(tops[(x * 7 + y * 13) % 6], Rect2i(0, 0, N, N), o)
							if far > 2:
								im.blend_rect(_veil(far), Rect2i(0, 0, N, N), o)
				".": F.meadow(im, x, y)
				",": _sand(im, x, y)
				"C": _face(im, x, y, 2 if Siab.sign_at(v.x, v.y - 1) != "C" else 3, true)
				"L": _ledge(im, x, y)
				"o": _gulf(im, x, y, Siab.sign_at(v.x, v.y - 1) != "o")
				"B":
					_water(im, x, y, v)
					M.bridge(im, x, y)
				_: _water(im, x, y, v)
	_lips(im, plan, org)
	_growth(im, org)
	return im


# сколько клеток до ближайшего не-камня
static func _far(v: Vector2i) -> int:
	for r in range(1, 7):
		for k in range(-r, r + 1):
			for q in [Vector2i(k, -r), Vector2i(k, r), Vector2i(-r, k), Vector2i(r, k)]:
				if Siab.sign_at(v.x + q.x, v.y + q.y) != "#":
					return r
	return 7


static var _veils := {}
static func _veil(far: int) -> Image:
	if not _veils.has(far):
		var i := Image.create(N, N, false, Image.FORMAT_RGBA8)
		i.fill(Color(0.11, 0.10, 0.13, clampf((far - 2) * 0.22, 0.0, 1.0)))
		_veils[far] = i
	return _veils[far]


# верх скалы: крупные глыбы с трещинами
static func _top(k: int) -> Image:
	var i := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var gx := (x + int(F.h(y / 8, k, 301) * 9)) / 11
			var gy := (y + int(F.h(x / 10, k, 302) * 7)) / 9
			var c := F.tone(Color("574b46"), (F.h(gx, gy, 303 + k) - 0.5) * 0.24 + (F.h(x / 2, y / 2, 304 + k) - 0.5) * 0.07)
			if (x + int(F.h(y / 8, k, 301) * 9)) % 11 == 0 and F.h(gx, gy, 306) < 0.55 or (y + int(F.h(x / 10, k, 302) * 7)) % 9 == 0 and F.h(gx, gy, 307) < 0.55:
				c = F.tone(c, -0.3)
			i.set_pixel(x, y, c)
	if k % 2 == 0:
		F.tuft(i, 8 + k * 3, 20, k)
	return i


# отвес: вертикальные сколы. step: 0 верх, 1 низ, 2 верх лазания, 3 середина
static func _face(im: Image, tx: int, ty: int, step: int, holds: bool) -> void:
	for j in N:
		for i in N:
			var x := tx * N + i
			var y := ty * N + j
			var wob := int(F.h(y / 6, tx / 3, 311) * 5.0)
			var col := (x + wob) / 7
			var c := F.tone(STONE if not holds else Color("85725f"), (F.h(col, y / 23, 312) - 0.5) * 0.3 + (F.h(x / 2, y / 3, 313) - 0.5) * 0.08)
			if (x + wob) % 7 == 0:
				c = F.tone(c, -0.22)
			if step == 0 and j < 4 or step == 2 and j < 3:
				c = F.tone(c, 0.3)
			if step == 1:
				c = F.tone(c, -0.008 * j)
			im.set_pixel(x, y, c)
	if not holds:
		return
	for k in 3:      # выступы под руку и под ногу
		var x := tx * N + 3 + int(F.h(tx * 3 + k, ty, 314) * 20)
		var y := ty * N + 4 + k * 10 + int(F.h(tx, ty * 3 + k, 315) * 4)
		var w := 6 + int(F.h(tx + k, ty, 316) * 5)
		F.box(im, x - 1, y - 1, w + 2, 6, Color("2b2228"))
		F.box(im, x, y, w, 3, Color("c9b090"))
		F.box(im, x, y, w, 1, Color("eddab4"))
		F.box(im, x, y + 3, w, 1, Color("7a6452"))


static func _sand(im: Image, tx: int, ty: int) -> void:
	for j in N:
		for i in N:
			var x := tx * N + i
			var y := ty * N + j
			var c := F.tone(Color("b8945f"), (F.h(x / 3, y / 2, 321) - 0.5) * 0.12 + 0.05 * sin((y + 3.0 * sin(x * 0.12)) * 0.55))
			im.set_pixel(x, y, c)
	for k in 3:
		F.pebble(im, tx * N + 3 + int(F.h(tx + k, ty, 322) * 26), ty * N + 4 + int(F.h(tx, ty + k, 323) * 24), [Color("8f8780"), Color("a89684"), Color("766c68")][k])


static func _ledge(im: Image, tx: int, ty: int) -> void:
	_face(im, tx, ty, 0, false)
	for i in N:
		var top := 8 + int(F.h((tx * N + i) / 5, ty, 331) * 3)
		for j in range(top, 28):
			var c := F.tone(Color("a08a72"), (F.h((tx * N + i) / 4, j / 3, 332) - 0.5) * 0.14)
			if j == top:
				c = F.tone(c, 0.3)
			elif j > 25:
				c = Color("2b2228") if j == 27 else F.tone(c, -0.35)
			im.set_pixel(tx * N + i, ty * N + j, c)


static func _gulf(im: Image, tx: int, ty: int, edge: bool) -> void:
	for j in N:
		for i in N:
			var x := tx * N + i
			var y := ty * N + j
			var c := Color("14131c").lerp(Color("23212f"), F.h(x / 5, y / 7, 341) * 0.5)
			if edge and j < 18:
				c = F.tone(STONE, (F.h((x + int(F.h(y / 6, tx, 311) * 5)) / 7, 0, 342) - 0.5) * 0.3 - 0.03 * j)
			im.set_pixel(x, y, c)


# вода темнеет от берега к середине; водопад светлый
static func _water(im: Image, tx: int, ty: int, v: Vector2i) -> void:
	var me := Siab.sign_at(v.x, v.y)
	var dry := {}
	for q in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		var s := Siab.sign_at(v.x + q.x, v.y + q.y)
		dry[q] = not Siab.wet(s) and s != "B"
	var above := Siab.sign_at(v.x, v.y - 1)
	var fast: bool = Siab.FLOW.has(me)
	for j in N:
		for i in N:
			var x := tx * N + i
			var y := ty * N + j
			var d := 40.0
			if dry[Vector2i(-1, 0)]:
				d = minf(d, i)
			if dry[Vector2i(1, 0)]:
				d = minf(d, 31 - i)
			if dry[Vector2i(0, -1)]:
				d = minf(d, j)
			if dry[Vector2i(0, 1)]:
				d = minf(d, 31 - j)
			for q in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
				if dry[q]:
					d = minf(d, Vector2(i if q.x < 0 else 31 - i, j if q.y < 0 else 31 - j).length())
			d -= 1.5 + 1.5 * sin(x * 0.21 + y * 0.13) + F.h(x / 3, y / 3, 351) * 2.0
			var c: Color
			if d < 0.0:
				c = F.tone(Color("7d5a38"), (F.h(x, y, 352) - 0.5) * 0.25)
			elif d < 1.6:
				c = Color("143844")
			elif d < 3.4:
				c = Color("9fd3da")
			else:
				c = Color("3b93a4").lerp(Color("1f5a70"), clampf((d - 3.0) / 26.0, 0.0, 1.0))
				var w := F.h((x + int(4.0 * sin(y * 0.3))) / 9, y / 2, 353)
				if w < 0.05:
					c = Color("5fa7b4")
				elif w > 0.94:
					c = F.tone(c, -0.14)
				if fast:
					c = c.lerp(Color("4fa9ba"), 0.35 * (j / 31.0 if above == "~" else 1.0))
			if me == "W":
				c = Color("a9dbe6").lerp(Color("4f9fb4"), F.h((x + int(F.h(y / 9, 0, 354) * 3)) / 3, 1, 355))
			elif me == "^":
				c = c.lerp(Color("081a22"), 0.72)
			im.set_pixel(x, y, c)


# край обрыва и тень от скал на землю
static func _lips(im: Image, plan, org: Vector2i) -> void:
	for y in Siab.H:
		for x in Siab.W:
			var s := Siab.sign_at(x, y)
			if s == "#":
				continue
			var o := (Vector2i(x, y) + org) * N
			if Siab.sign_at(x, y - 1) == "#" and not Siab.wet(s) and s != "C":
				for j in 7:
					for i in N:
						im.set_pixel(o.x + i, o.y + j, im.get_pixel(o.x + i, o.y + j).lerp(Color("1a1622"), 0.45 - j * 0.06))
			if s in [".", ","] and Siab.sign_at(x, y + 1) in ["o", "C", "#"]:
				for i in N:
					F.box(im, o.x + i, o.y + 29, 1, 3, Color("3a2f30") if (o.x + i) % 7 == 0 else Color("7a6656"))


# камыш по берегу, валуны и цветы на траве
static func _growth(im: Image, org: Vector2i) -> void:
	for y in Siab.H:
		for x in Siab.W:
			var s := Siab.sign_at(x, y)
			var o := (Vector2i(x, y) + org) * N
			var n := F.h(x, y, 371)
			if s in [".", ","]:
				if (Siab.sign_at(x + 1, y) == "~" or Siab.sign_at(x - 1, y) == "~" or Siab.sign_at(x, y + 1) == "~") and n < 0.5:
					_reeds(im, o + Vector2i(22 if Siab.sign_at(x + 1, y) == "~" else 6, 26), n)
				elif n > 0.88:
					_boulder(im, o + Vector2i(8 + int(n * 60) % 14, 18), 5 + int(n * 100) % 4)
				elif s == "." and n > 0.72:
					for k in 5:
						var q := o + Vector2i(4 + int(F.h(x, y, 372 + k) * 24), 5 + int(F.h(x, y, 380 + k) * 22))
						F.box(im, q.x, q.y, 2, 2, [Color("e8c84a"), Color("e06a5a"), Color("f0ead8")][(x + y) % 3])
						F.box(im, q.x, q.y + 2, 1, 2, Color("3a5a2c"))
			elif s == "~" and Siab.sign_at(x, y - 1) == "#" and n < 0.45:
				_reeds(im, o + Vector2i(10, 16), n)
			elif s == "#" and n > 0.965 and _far(Vector2i(x, y)) < 4 and Siab.sign_at(x, y + 1) == "#" and Siab.sign_at(x, y + 2) == "#":
				_boulder(im, o + Vector2i(14, 20), 9)


static func _reeds(im: Image, o: Vector2i, n: float) -> void:
	for k in 8:
		var x := o.x - 8 + k * 2 + int(F.h(o.x + k, o.y, 391) * 2)
		var tall := 9 + int(F.h(o.x, o.y + k, 392) * 11)
		F.line(im, Vector2(x, o.y + k % 3), Vector2(x + (k % 3 - 1) * 2, o.y - tall), 1, [Color("4f7a3a"), Color("6d9a48"), Color("3a5c30")][k % 3])
		if k % 3 == 1:
			F.box(im, x - 1, o.y - tall - 2, 2, 5, Color("7a4a26"))


static func _boulder(im: Image, o: Vector2i, r: int) -> void:
	F.ell(im, o.x, o.y + 3, r + 2, r * 0.55, Color("26222a"))
	F.ell(im, o.x, o.y, r + 1, r * 0.8 + 1, Color("2e2830"))
	F.ell(im, o.x, o.y, r, r * 0.8, Color("7d736e"))
	F.ell(im, o.x - 1, o.y - 2, r - 2, r * 0.45, Color("a89d94"))
