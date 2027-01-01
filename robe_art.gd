extends RefCounted
# Бельевая верёвка на двух жердях, чужой халат на палке и халат, брошенный на землю. Пиксель 1.5, как у вещей в fine.gd.
const F := preload("res://fine.gd")
const Pix := preload("res://pix.gd")
const K := 1.5
const W := 132
const H := 66
const FRAMES := 8
const TOP := 9                # на этой высоте верёвка у жердей
# халат: ткань, полоса, вторая полоса, кайма, подкладка. Те же краски, что на воре (tools/plain_dye.py)
const INKS := {
	"linered": [Color("a8323a"), Color("e8b850"), Color("5e1c34"), Color("e8b850"), Color("e6d6b0")],
	"lineblue": [Color("2f4f8f"), Color("7f9fd0"), Color("22386a"), Color("d8c89c"), Color("b8543c")],
	"linegold": [Color("c98a2e"), Color("f2d28a"), Color("7a3a30"), Color("7a3a30"), Color("3f7a6c")],
}
static var _tex := {}


# узор ткани вдоль халата: x от середины, y от плеч. Он же ложится на вора (dye)
static func weave(id: String, x: int, y: int, c: Color) -> Color:
	var q: Array = INKS[id]
	match id:
		"linered":      # бекасам: узкие полосы
			var k := posmod(x, 7)
			return c.lerp(q[1], 0.7) if k == 0 else (c.lerp(q[2], 0.6) if k in [3, 4] else c)
		"lineblue":     # стёганый: простёжка ромбами
			return c.lerp(q[1], 0.5) if posmod(x + y, 8) == 0 or posmod(x - y, 8) == 0 else c
		"linegold":     # адрас: размытые ромбы столбиками
			var d := absi(posmod(x, 12) - 6) + absi(posmod(y, 14) - 7)
			return c.lerp(q[2], 0.65) if d < 3 else (c.lerp(q[1], 0.6) if d < 5 else c)
	return c


# значок для инвентаря
static func icon(id: String) -> Texture2D:
	var key := "icon" + id
	if not _tex.has(key):
		var q: Array = INKS[id]
		_tex[key] = ImageTexture.create_from_image(F.rim(preload("res://things.gd")._robe(q[0], q[3], q[1], false)))
	return _tex[key]


static func _rope(x: float, slack: float) -> int:
	return TOP + int(round(slack * sin(clampf((x - 6.0) / (W - 12.0), 0.0, 1.0) * PI)))


static func _cloth(im: Image, x0: int, w: int, hh: int, c: Color, band: Color, f: int, slack: float, s: int) -> void:
	for dx in w:
		var y0 := _rope(x0 + dx, slack)
		for dy in hh:
			var a := f * TAU / FRAMES
			var sway := int(round(sin(a + s + dy * 0.09) * dy * 0.05))
			var fold := sin(dx * 0.85 + s + sin(a + dy * 0.12) * 0.6)
			var t := 0.10 if fold > 0.55 else (-0.16 if fold < -0.5 else 0.0)
			t -= dy / float(hh) * 0.10
			var ink := band if dy in [hh - 5, hh - 4, hh - 8] else c
			if dy == hh - 1 and (dx + s) % 3 == 0:
				continue
			F.px(im, x0 + dx + sway, y0 + dy, F.tone(ink, t))
		if dx in [1, 2, w - 3, w - 2]:
			F.box(im, x0 + dx, y0 - 2, 1, 4, Color("8a5a34"))


# халат висит на палке: рукава в стороны, полы чуть разошлись
static func _robe(im: Image, id: String, cx: int, f: int, slack: float) -> void:
	var q: Array = INKS[id]
	var y0 := _rope(cx, slack) + 2
	var a := f * TAU / FRAMES
	F.box(im, cx - 23, y0, 46, 2, Color("6e4a2e"))
	F.box(im, cx - 23, y0, 46, 1, Color("a87a4c"))
	for dy in 40:
		var sway := int(round(sin(a + dy * 0.07) * dy * 0.055))
		var half := 9 + int(dy * 0.13)
		if dy < 12:                      # рукава, книзу сужаются
			half = 21 - (0 if dy < 8 else (dy - 7) * 3)
		for dx in range(-half, half + 1):
			var edge := absi(dx) == half
			var gap := maxi(0, int((dy - 5) * 0.10)) if dy > 5 else (3 - dy / 2 if dy < 5 else 0)
			var y := y0 + dy + (absi(dx) / 9 if dy < 12 else 0)
			var fold := sin(dx * 0.62 + sin(a + dy * 0.1) * 0.5)
			var t := 0.12 if fold > 0.6 else (-0.18 if fold < -0.55 else 0.0)
			t += 0.06 if dx > half * 0.4 else (-0.08 if dx < -half * 0.4 else 0.0)
			t -= 0.22 if dy > 11 and dy < 15 and absi(dx) > 6 else 0.0      # тень под рукавом
			var c := F.tone(weave(id, dx, dy, q[0]), t)
			if absi(dx) < gap:
				c = F.tone(q[4], -0.42 - dy * 0.004)
			elif absi(dx) <= gap + 1 and dy > 0 or dy > 37 or dy < 9 and half - absi(dx) < 2:
				c = F.tone(q[3], t * 0.6)
			elif edge:
				c = F.tone(c, -0.2)
			F.px(im, cx + dx + sway, y, c)


static func _pole(im: Image, x: int, s: int) -> void:
	for y in range(TOP - 5, H - 3):
		var lean := int(sin(y * 0.09 + s) * 1.2)
		for k in 4:
			F.px(im, x + k + lean, y, F.tone(Color("8a6040"), [0.22, 0.05, -0.15, -0.35][k] - (0.12 if (y * 7 + k * 5 + s) % 11 == 0 else 0.0)))
	for k in 5:                          # рогатина
		F.box(im, x - 1 - k / 2, TOP - 1 - k, 2, 1, Color("7a5236"))
		F.box(im, x + 3 + k / 2, TOP - 1 - k, 2, 1, Color("5e3e2a"))
	F.box(im, x - 1, TOP, 6, 2, Color("d8c49a"))
	for k in 6:                          # камни у подножия
		F.ell(im, x - 3 + k * 2, H - 4 + k % 2, 2.4, 1.8, F.tone(Color("a89478"), 0.1 - k * 0.07))


static func line(id: String, full: bool, f: int, slack: float) -> Texture2D:
	var key := "%s|%s|%d|%d" % [id, full, f, int(slack * 2.0)]
	if not _tex.has(key):
		var im: Image = F.blank(W, H)
		_pole(im, 4, 1)
		_pole(im, W - 9, 4)
		for x in range(6, W - 6):
			F.px(im, x, _rope(x, slack), Color("d8c49a") if x % 3 else Color("a08658"))
		_cloth(im, 13, 24, 34, Color("efe6d2"), Color("4f8f96"), f, slack, 0)
		_cloth(im, 97, 19, 25, Color("d8704a"), Color("f0d890"), f, slack, 3)
		if full:
			_robe(im, id, 67, f, slack)
		else:                              # пустая палка да прищепки
			var y := _rope(67, slack) + 2 + f % 2
			F.box(im, 46, y, 42, 2, Color("8a5f3a"))
			F.box(im, 46, y, 42, 1, Color("b88a58"))
		_tex[key] = ImageTexture.create_from_image(F.rim(im))
	return _tex[key]


# брошенный халат: ворох ткани
static func heap(id: String) -> Texture2D:
	var key := "heap" + id
	if not _tex.has(key):
		var q: Array = INKS[id]
		var im: Image = F.blank(44, 20)
		for y in 20:
			for x in 44:
				var d := Vector2((x - 22) / 20.0, (y - 12) / 7.0 + 0.25 * sin(x * 0.45))
				if d.length() > 1.0:
					continue
				var fold := sin(x * 0.5 + y * 0.8)
				var c := weave(id, x + y / 2, y * 2, q[0])
				if d.length() > 0.86:
					c = q[3]
				elif absf(x - 25.0 + y * 0.6) < 2.5:
					c = q[4]
				F.px(im, x, y, F.tone(c, 0.12 if fold > 0.5 else (-0.25 if fold < -0.4 else -0.03)))
		_tex[key] = ImageTexture.create_from_image(F.rim(im))
	return _tex[key]


static func put(c: CanvasItem, t: Texture2D, foot: Vector2, ink := Color.WHITE) -> void:
	c.draw_texture_rect(t, Rect2((foot - Vector2(t.get_width() * 0.5, t.get_height() - 3) * K).round(), t.get_size() * K), false, ink)
