extends RefCounted
# Картинки сада, что рисует код: корзина фруктов, мешочек семян, топор, лопата и кирка в руках. Деревья сняты в Blender (tools/blender/orchard.py).
const F := preload("res://fine.gd")
const Pix := preload("res://pix.gd")
const HUE := {"olma": ["d8322c", "f0a03c"], "tut": ["5a2450", "8a4a86"], "orik": ["f39a2c", "f7c05a"], "gilos": ["a81430", "dc3050"], "shaftoli": ["f0935c", "ee7462"], "anor": ["c8342c", "e2604a"], "uzum": ["6a3a86", "9a62b0"],
	"pomidor": ["d83a2a", "ee6a48"], "tarvuz": ["2f7a3c", "6ab050"], "qovoq": ["e08a2a", "f2b050"],
	"sabzi": ["ee7a26", "ffa858"], "piyoz": ["a8507a", "c87aa0"], "qovun": ["e4bc3a", "f2d668"], "turp": ["9cc46a", "e8f0d4"], "bugdoy": ["d8a83c", "f0cc62"],
	"tuxum": ["f4e4cc", "e8c8a0"], "jun": ["efe6d2", "d8ccb4"], "sut": ["fffaf0", "ffffff"], "qimiz": ["a8683c", "c98a54"], "par": ["ffffff", "e8eef4"], "pat": ["c8742c", "e8b050"]}


# в things.gd: «b_яблоки» — корзина, «s_яблоки» — мешочек семян, «m_яблоки» — один плод
static func make(name: String) -> Image:
	var id := name.substr(2)
	if not HUE.has(id):
		return null
	if HUE.has(id) and id == "sut":
		return F.rim(_milk(name.left(2) == "b_"))
	if id == "qimiz":
		return F.rim(_skin(name.left(2) == "b_"))
	if id == "pat" and name.left(2) != "s_":
		return F.rim(_plume(name.left(2) == "b_"))
	match name.left(2):
		"b_": return F.rim(_basket(id))
		"s_": return F.rim(_pouch(id))
		"m_": return F.rim(_one(id))
	return null


# кумыс: кожаный бурдюк с деревянной пробкой и ремешком
static func _skin(big: bool) -> Image:
	var i := F.blank(24, 26) if big else F.blank(14, 16)
	var k := 1.7 if big else 1.0
	var c := Color("a8683c")
	F.ell(i, 6.4 * k, 10.2 * k, 5.0 * k, 4.4 * k, c)
	F.ell(i, 7.6 * k, 7.2 * k, 3.4 * k, 3.4 * k, c)
	F.ell(i, 5.0 * k, 9.2 * k, 2.4 * k, 2.4 * k, F.tone(c, 0.24))
	F.ell(i, 7.4 * k, 12.4 * k, 3.6 * k, 1.5 * k, F.tone(c, -0.24))
	F.line(i, Vector2(8.4, 5.0) * k, Vector2(9.6, 2.6) * k, roundi(2.0 * k), F.tone(c, -0.12))
	F.box(i, roundi(8.8 * k), roundi(1.0 * k), roundi(2.2 * k), roundi(1.6 * k), Color("e0c088"))
	F.line(i, Vector2(3.0, 7.4) * k, Vector2(10.4, 10.8) * k, 1, Color("6a2e24"))
	return i


# длинное полосатое перо, в корзине товара их пучок
static func _plume(big: bool) -> Image:
	var i := F.blank(24, 26) if big else F.blank(14, 16)
	var many := [[Vector2(9, 23), Vector2(3, 4)], [Vector2(12, 24), Vector2(12, 1)], [Vector2(14, 23), Vector2(20, 5)]] if big else [[Vector2(3, 14), Vector2(10, 2)]]
	for q in many:
		var a: Vector2 = q[0]
		var b: Vector2 = q[1]
		var n: Vector2 = (b - a).normalized().orthogonal()
		for t in 15:
			var u := t / 14.0
			var w := sin(PI * clampf(u * 0.9 + 0.12, 0.0, 1.0)) * (3.0 if big else 2.4)
			var p := a.lerp(b, u)
			F.line(i, p - n * w, p + n * w, 1, Color("4a2c1c") if t % 4 == 3 else Color("d88c3a").lerp(Color("f0c868"), u))
		F.line(i, a, b, 1, Color("fff0d0"))
	if big:
		F.box(i, 8, 19, 9, 2, Color("b8323a"))
	return i


# молоко: глиняный кувшин, полный до края
static func _milk(big: bool) -> Image:
	var i := F.blank(24, 26) if big else F.blank(14, 16)
	var k := 1.7 if big else 1.0
	var x := 11.5 if big else 6.5
	var clay := Color("c07a48")
	F.ell(i, x, 10.0 * k, 5.4 * k, 4.8 * k, F.tone(clay, -0.22))
	F.ell(i, x - 0.6, 9.5 * k, 4.6 * k, 4.2 * k, clay)
	F.ell(i, x - 2.2 * k, 8.4 * k, 1.3 * k, 1.8 * k, F.tone(clay, 0.34))
	F.box(i, roundi(x - 2.6 * k), roundi(3.0 * k), roundi(5.2 * k), roundi(3.2 * k), F.tone(clay, 0.04))
	F.ell(i, x, 2.9 * k, 3.4 * k, 1.5 * k, F.tone(clay, 0.2))
	F.ell(i, x, 2.8 * k, 2.6 * k, 1.0 * k, Color("fffdf6"))
	F.box(i, roundi(x - 4.4 * k), roundi(9.4 * k), roundi(8.8 * k), 1 if not big else 2, Color("f3e2c0"))
	return i


static func _ball(i: Image, x: float, y: float, r: float, c: Color, id: String) -> void:
	F.ell(i, x, y, r, r * 0.94, c)
	F.ell(i, x + r * 0.2, y + r * 0.35, r * 0.7, r * 0.5, F.tone(c, -0.14))
	F.ell(i, x - r * 0.25, y - r * 0.3, r * 0.45, r * 0.38, F.tone(c, 0.3))
	F.px(i, roundi(x - r * 0.4), roundi(y - r * 0.5), Color("fff4dc"))
	if id == "tarvuz":
		for k in 3:
			F.line(i, Vector2(x - r * 0.6 + k * r * 0.6, y - r * 0.7), Vector2(x - r * 0.7 + k * r * 0.7, y + r * 0.7), 1, Color("1c4a28"))
	elif id == "qovoq":
		for k in 3:
			F.line(i, Vector2(x - r * 0.5 + k * r * 0.5, y - r * 0.8), Vector2(x - r * 0.6 + k * r * 0.6, y + r * 0.8), 1, F.tone(c, -0.2))
	elif id == "anor":
		F.box(i, roundi(x) - 1, roundi(y - r) - 1, 3, 2, F.tone(c, -0.2))
	elif id in ["olma", "shaftoli", "orik"] and r > 2.4:
		F.box(i, roundi(x), roundi(y - r) - 1, 1, 2, F.BEAM)
		F.px(i, roundi(x) + 1, roundi(y - r) - 1, Color("6aa848"))


static func _basket(id: String) -> Image:
	var i := F.blank(26, 24)
	var hue: Array = HUE[id]
	var big := id in ["tarvuz", "qovoq", "qovun"]
	var list := [[8, 9, 4.6], [17, 8, 4.8], [12, 12, 4.4]] if big else ([] if id in ["tut", "gilos", "uzum"] else [[6, 10, 3], [12, 8, 3.2], [18, 9.4, 3], [9, 12.4, 3], [15.4, 12.6, 3]])
	if list.is_empty():
		for k in 26:
			list.append([4.5 + F.h(k, 3, 71) * 17.0, 7.0 + F.h(k, 5, 71) * 6.4, 1.5])
		list.sort_custom(func(a, b): return a[1] < b[1])
	F.ell(i, 13, 13, 11, 4.4, Color("4a2f1c"))
	for k in list.size():
		_ball(i, list[k][0], list[k][1], list[k][2], Color(hue[k % 2]), id)
	for x in [3, 21]:
		F.ell(i, x + 1, 8, 2.4, 1.6, Color("5f9a42"))
	# плетёный бок
	for y in range(13, 23):
		var w := 11.0 - (y - 13) * 0.32
		for x in range(int(13 - w), int(13 + w) + 1):
			var row := (y - 13) / 2
			F.px(i, x, y, F.tone(Color("b98448"), (0.16 if (x / 2 + row) % 2 == 0 else -0.14) - absf(x - 12.0) / w * 0.12))
	F.box(i, 1, 13, 24, 2, F.tone(Color("c8965a"), 0.14))
	F.box(i, 1, 14, 24, 1, F.tone(Color("a8713c"), -0.1))
	return i


static func _pouch(id: String) -> Image:
	var i := F.blank(16, 18)
	F.ell(i, 8, 11.6, 6.4, 5.6, Color("c9a878"))
	F.ell(i, 6.4, 10, 3.0, 2.8, Color("e2c89c"))
	F.box(i, 5, 4, 6, 3, Color("b8935f"))
	F.box(i, 4, 2, 8, 2, Color("d8b888"))
	F.box(i, 4, 6, 8, 1, Color("8a3a34"))
	_ball(i, 8, 12, 2.6, Color(HUE[id][0]), "")
	F.px(i, 9, 9, Color("6aa848"))
	return i


static func _one(id: String) -> Image:
	var i := F.blank(12, 12)
	if id == "sabzi":
		for k in 7:
			F.box(i, 7 - k / 2 - (3 - k / 2), 3 + k, maxi(1, 6 - k / 2 * 1), 1, Color(HUE[id][k % 2]))
		F.line(i, Vector2(6, 3), Vector2(9, 0), 1, Color("5a9a3c"))
	elif id == "bugdoy":
		F.line(i, Vector2(5, 11), Vector2(5, 3), 1, Color("b88a2c"))
		for k in 4:
			F.box(i, 3 + k % 2 * 3, 2 + k * 2, 2, 2, Color(HUE[id][k % 2]))
	elif id == "tuxum":
		F.ell(i, 5.5, 6.4, 3.3, 4.3, Color(HUE[id][1]))
		F.ell(i, 5.1, 6.0, 2.7, 3.6, Color("fbf0de"))
		F.px(i, 4, 4, Color.WHITE)
	elif id in ["jun", "par"]:
		for q in [[3.6, 7.0, 2.6], [7.4, 7.2, 2.6], [5.4, 4.8, 2.8], [5.6, 7.8, 2.4]]:
			F.ell(i, q[0], q[1], q[2], q[2] * 0.9, Color(HUE[id][1]))
			F.ell(i, q[0] - 0.5, q[1] - 0.5, q[2] * 0.7, q[2] * 0.6, Color("fffaf0"))
	elif id in ["tut", "gilos", "uzum"]:
		for q in [[4, 5], [7.4, 5.4], [5.6, 7.8]]:
			_ball(i, q[0], q[1], 2.0, Color(HUE[id][0]), id)
		F.line(i, Vector2(4, 3), Vector2(6, 1), 1, Color("6a8a3c"))
	else:
		_ball(i, 5.5, 6.4, 4.2, Color(HUE[id][0]), id)
	return i


# кучка для клеток кухни: фрукты вперемешку или целая тыква
static func heap(id: String) -> Image:
	var i := F.blank(26, 26)
	if id == "sut":
		return _milk(true)
	if id == "tuxum":
		for q in [[8, 10], [16, 9.4], [12, 14.6], [20, 15], [6, 17], [14, 20]]:
			F.ell(i, q[0], q[1] + 0.6, 3.7, 4.5, Color("c89a70"))
			F.ell(i, q[0], q[1], 3.5, 4.3, Color("eed6b4"))
			F.ell(i, q[0] - 0.8, q[1] - 1.0, 2.0, 2.4, Color("fff6e6"))
		return i
	if id == "qovoq":
		preload("res://garden.gd")._melon(i, "qovoq", Vector2(12.5, 15), 9.0)
		return i
	for q in [["anor", 8, 11, 5.0], ["olma", 18, 11, 5.2], ["orik", 6, 18, 4.4], ["shaftoli", 19, 18.4, 4.8], ["olma", 12.6, 17, 5.2]]:
		_ball(i, q[1], q[2], q[3], Color(HUE[q[0]][0]), q[0])
	for k in 4:
		F.ell(i, 9 + k * 2.4, 22 + k % 2, 1.6, 1.6, Color("8a1838"))
	return i


# ---------- инструмент в руках ----------

# ang — куда смотрит конец черенка, side — в какую сторону стоит вор
static func tool(c: CanvasItem, kind: String, hand: Vector2, ang: float, side: float, copper := false) -> void:
	c.draw_set_transform(hand, 0.0, Vector2(side, 1.0))
	var v := Vector2.from_angle(ang)
	var n := v.orthogonal()
	var top := v * 34.0
	c.draw_line(-v * 10.0, top, Color("2a1c1a"), 6.0)
	c.draw_line(-v * 9.0, top, Color("9a6238"), 3.0)
	c.draw_line(-v * 9.0 - n, top - n, Color("c08a54"), 1.0)
	var shape := []
	match kind:
		"axe": shape = [[-4, -4], [-15, -8], [-18, 0], [-15, 9], [-4, 5], [5, 4], [5, -3]]
		"hoe": shape = [[-3, -5], [-18, -2], [-21, 4], [-17, 9], [-3, 5], [4, 3], [4, -4]]
		"spade": shape = [[-8, -3], [-8, 8], [-4, 15], [0, 18], [4, 15], [8, 8], [8, -3]]
		_: shape = [[-20, 6], [-12, -2], [0, -5], [12, -2], [20, 6], [11, 3], [0, 1], [-11, 3]]
	for q in [[1.18, Color("20202c")], [1.0, Color("c8682f") if copper else Color("7a8698")]]:
		c.draw_colored_polygon(PackedVector2Array(shape.map(func(p): return top + n * p[0] * q[0] + v * p[1] * q[0])), q[1])
	if kind == "axe":
		c.draw_line(top - n * 15.0 - v * 7.0, top - n * 15.0 + v * 8.0, Color("ffdcae") if copper else Color("e6eef8"), 2.5)
	elif kind == "spade":
		c.draw_line(top - n * 5.0, top - n * 5.0 + v * 8.0, Color("ffc48a") if copper else Color("c4ceda"), 2.0)
	else:
		c.draw_line(top - n * 10.0 - v, top + n * 10.0 - v, Color("ffc48a") if copper else Color("c4ceda"), 2.0)
	c.draw_set_transform(Vector2.ZERO)
	Pix.fist(c, hand, Color("e6a16c"))
