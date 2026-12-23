extends RefCounted
# Рисунки ночи дэва: кувшин вина, треснувшая плита и дыра под ней, разбитая лавка.
const F := preload("res://fine.gd")
const TIMBER := Color("a5703f")


static func make(name: String, frame: int) -> Image:
	match name:
		"wine_jug": return F.rim(_jug())
		"dev_pit": return _hole(frame)
		"stall_wreck": return F.rim(_wreck(frame))
	return F.blank(4, 4)


# тот же кувшин, что дэв потом держит в лапах: рыжая глина, бирюзовое горло
static func _jug() -> Image:
	var i := F.blank(26, 34)
	F.lathe(i, 12.5, 9, F.curve([[0, 3.5], [5, 5.0], [13, 10.0], [20, 7.5], [23, 6.0]]), Color("dc8a34"), 0.6)
	F.lathe(i, 12.5, 2, F.curve([[0, 5.0], [2, 3.4], [8, 3.6]]), Color("2a98a0"), 0.6)
	F.box(i, 8, 1, 9, 2, Color("8a2a34"))
	F.box(i, 4, 20, 17, 1, Color("8a4a1c"))
	for k in 4:
		F.box(i, 5 + k * 4, 22, 2, 2, Color("f6d884"))
	for y in range(6, 15):
		F.px(i, 19 + (1 if y in [8, 9, 10, 11, 12] else 0), y, Color("8a4a1c"))
	return i


# 0 — плита в трещинах, под ней пусто; 1 — провал
static func _hole(frame: int) -> Image:
	var i := F.blank(96, 62)
	var c := Vector2(48, 31)
	var stone := Color("7a6450")
	if frame == 0:
		F.ell(i, c.x, c.y + 1, 41, 25, F.tone(stone, -0.35))
		F.ell(i, c.x, c.y, 40, 24, stone)
		F.ell(i, c.x, c.y + 1, 33, 18, F.tone(stone, -0.12))
		for k in 13:
			var a := k * TAU / 13.0 + 0.3
			var v := Vector2(cos(a), sin(a) * 0.6)
			var mid := c + v * (15.0 + F.h(k, 1, 71) * 8.0) + Vector2(F.h(k, 2, 71) * 6.0 - 3.0, 0)
			F.line(i, c, mid, 3 if k % 3 == 0 else 2, Color("120a10"))
			F.line(i, mid, c + v * 38.0, 2 if k % 2 else 1, Color("1e1218"))
			F.line(i, mid + Vector2(0, 2), c + v * 37.0 + Vector2(0, 2), 1, F.tone(stone, 0.22))
		F.ell(i, c.x, c.y, 7, 4, Color("0a060a"))
		return i
	F.ell(i, c.x, c.y, 45, 28, F.tone(stone, -0.3))
	F.ell(i, c.x, c.y, 41, 24, Color("3a2820"))
	F.ell(i, c.x, c.y + 3, 38, 20, Color("120a10"))
	F.ell(i, c.x, c.y + 7, 31, 14, Color("060308"))
	for k in 17:
		var a := k * TAU / 17.0 + F.h(k, 3, 71) * 0.3
		var at := c + Vector2(cos(a) * 42.0, sin(a) * 25.0)
		var w := 7 + int(F.h(k, 4, 71) * 7)
		F.slab(i, Rect2i(int(at.x) - w / 2, int(at.y) - 3, w, 6), F.tone(stone, 0.25 - 0.5 * F.h(k, 5, 71)), Color("2a1c18"))
	return i


# прилавок, по которому прошлись дубиной. frame — цвет навеса
static func _wreck(frame: int) -> Image:
	var i := F.blank(98, 52)
	var silk: Color = [Color("b8443a"), Color("2f7f8c"), Color("c89a34"), Color("7a4a8a")][frame % 4]
	F.ell(i, 48, 44, 44, 7, Color(0.08, 0.04, 0.08, 0.45))
	# поваленный навес
	for x in 62:
		var top := 20 + int(sin(x * 0.17) * 3.0) + x / 7
		for y in range(top, 40 - absi(x - 30) / 6):
			var stripe := (x / 7) % 2 == 0
			F.px(i, 20 + x, y, F.tone(silk if stripe else Color("eadcc0"), 0.12 - (y - top) * 0.03 - (0.2 if x % 9 == 0 else 0.0)))
	# стойки торчат вкривь, доски врассыпную
	for q in [[8, 46, 26, 6], [88, 44, 74, 10], [2, 40, 40, 47], [54, 48, 95, 39], [30, 30, 58, 45], [14, 34, 34, 42]]:
		F.line(i, Vector2(q[0], q[1]), Vector2(q[2], q[3]), 5, F.tone(TIMBER, -0.35))
		F.line(i, Vector2(q[0], q[1] - 1), Vector2(q[2], q[3] - 1), 3, TIMBER)
		F.line(i, Vector2(q[0], q[1] - 2), Vector2(q[2], q[3] - 2), 1, F.tone(TIMBER, 0.3))
	for k in 12:
		F.box(i, 8 + int(F.h(k, 6, 71) * 80), 40 + int(F.h(k, 7, 71) * 9), 4 + k % 3, 2, F.tone(TIMBER, 0.2 - F.h(k, 8, 71) * 0.5))
	for k in 7:
		F.box(i, 16 + int(F.h(k, 9, 71) * 66), 43 + int(F.h(k, 10, 71) * 6), 3, 3, [Color("e8a83a"), Color("c0403a"), Color("5a9a4a")][k % 3])
	return i
