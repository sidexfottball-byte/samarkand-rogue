extends RefCounted
# Банное полотенце вора: наряд "bath" (hero3d.gd) красит одежду в кожу, здесь поверх ложится сама ткань.
const CLOTH := [Color("fbf6ea"), Color("ece3d0"), Color("cfc4b2"), Color("a89c90")]
const EDGE := [Color("d9573f"), Color("b8402f")]
const DEEP := 9


# art — кадр без одежды, raw — исходный кадр: по красному кушаку видно пояс
static func paint(art: Image, raw: Image, x0: int, y0: int, dir: String, part := 0) -> void:
	var w := art.get_width()
	var h := art.get_height()
	var sum := Vector2.ZERO
	var n := 0
	for y in range(int(h * 0.45), h):
		for x in w:
			var c := raw.get_pixel(x0 + x, y0 + y)
			if c.a > 0.5 and (c.h < 0.035 or c.h > 0.95) and c.s > 0.62 and c.v > 0.42:
				sum += Vector2(x, y)
				n += 1
	if n < 4 and part == 1:         # на ходу верх и ноги рисуются порознь: пояс у ног
		return
	var at := sum / maxi(1, n)
	if n < 4:                       # кушак закрыт рукой: пояс там, где кончается туловище
		var all := Vector2.ZERO
		var m := 0
		var low := 0
		for y in h:
			for x in w:
				if art.get_pixel(x, y).a > 0.5:
					all += Vector2(x, y)
					m += 1
					low = y
		if m < 40:
			return
		at = all / m
		at.y = lerpf(at.y, low, 0.34)
	var top := int(at.y) - 1
	var last := Vector2i(int(at.x) - 5, int(at.x) + 5)
	for k in DEEP:
		var y := top + k
		if y >= h - 3:
			break
		var a := 99
		var b := -1
		for x in range(maxi(0, int(at.x) - 9), mini(w, int(at.x) + 10)):
			if art.get_pixel(x, y).a > 0.5 and not _arm(raw.get_pixel(x0 + x, y0 + y)):
				a = mini(a, x)
				b = maxi(b, x)
		if b < 0:
			a = last.x
			b = last.y
		a = clampi(a, last.x - 1, last.x + 2)
		b = clampi(b, last.y - 2, last.y + 1)
		last = Vector2i(a, b)
		for x in range(a, b + 1):
			var u := float(x - a) / maxf(1.0, b - a)
			var tone := 0 if u > 0.25 and u < 0.6 else (1 if u < 0.8 else 2)
			if k > 1 and posmod(x - a, 4) == 3:
				tone += 1             # складки
			if k == 1:
				tone += 1             # под подвёрнутым краем
			if x == a or x == b:
				tone = 3
			var c: Color = CLOTH[mini(tone, 3)]
			if k == DEEP - 2:
				c = EDGE[0 if tone < 2 else 1]
			if k == DEEP - 1:
				c = CLOTH[mini(tone + 1, 3)]
			art.set_pixel(x, y, c)
	# узел сбоку
	if dir in ["down", "se", "right"]:
		var q := Vector2i(last.x + 3, top)
		art.set_pixelv(q, CLOTH[0])
		art.set_pixelv(q + Vector2i(0, 1), CLOTH[1])
		art.set_pixelv(q + Vector2i(1, 2), CLOTH[1])
		art.set_pixelv(q + Vector2i(1, 3), CLOTH[2])


# голая рука поверх пояса: полотенце её не накрывает
static func _arm(c: Color) -> bool:
	return c.h > 0.04 and c.h < 0.09 and c.s > 0.35 and c.s < 0.62 and c.v > 0.7
