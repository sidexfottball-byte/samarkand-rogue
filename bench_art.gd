extends RefCounted
# Рисунки для верстака и кухни: то, что лежит в клетках. 24×24, рисуются вчетверо меньше экрана не бывают: только целым множителем.
const F := preload("res://fine.gd")
const Pix := preload("res://pix.gd")
static var kept := {}


static func icon(c: CanvasItem, id: String, mid: Vector2, s := 2, tint := Color.WHITE) -> void:
	if not kept.has(id):
		var i: Image = preload("res://fishing.gd").raw("fish_sazan") if id == "fish" else (preload("res://orchard_art.gd").heap(id) if id in ["meva", "qovoq", "sut", "tuxum"] else _make(id))
		kept[id] = ImageTexture.create_from_image(F.rim(i)) if i != null else null
	var t = kept[id]
	if t == null:
		return
	var sz: Vector2 = t.get_size() * s
	c.draw_texture_rect(t, Rect2((mid - sz / 2.0).round(), sz), false, tint)


static func _make(id: String) -> Image:
	var i := F.blank(26, 26)
	match id:
		"wood":
			for q: Vector2i in [Vector2i(3, 15), Vector2i(12, 16), Vector2i(8, 7)]:      # три чурбака торцом
				F.box(i, q.x, q.y - 3, 11, 8, Color("7a4c28"))
				F.box(i, q.x, q.y - 3, 11, 2, Color("a2703e"))
				F.box(i, q.x, q.y + 3, 11, 2, Color("5a3519"))
				F.ell(i, q.x + 1.5, q.y + 0.5, 3.4, 4.0, Color("e2b478"))
				F.ell(i, q.x + 1.5, q.y + 0.5, 2.0, 2.5, Color("c48f52"))
				F.px(i, q.x + 1, q.y, Color("7a4c28"))
		"clay":
			F.ell(i, 12.5, 16, 10, 6.4, Color("7a4530"))
			F.ell(i, 12, 14.6, 9, 6, Color("b06a48"))
			F.ell(i, 10, 10, 5.4, 3.8, Color("c98460"))
			F.ell(i, 9, 8.8, 2.8, 1.6, Color("e2a682"))
			F.line(i, Vector2(6, 15), Vector2(11, 18), 1, Color("8f5238"))
			F.line(i, Vector2(15, 13), Vector2(19, 16), 1, Color("8f5238"))
		"brick":
			for q: Vector2i in [Vector2i(2, 15), Vector2i(13, 15), Vector2i(7, 7)]:
				F.box(i, q.x, q.y, 10, 7, Color("8e4030"))
				F.box(i, q.x, q.y, 10, 5, Color("b85a40"))
				F.box(i, q.x, q.y, 10, 2, Color("dc8a66"))
				F.px(i, q.x + 3, q.y + 3, Color("8e4030")); F.px(i, q.x + 7, q.y + 4, Color("8e4030"))
		"stone":
			F.ell(i, 12.5, 15, 10, 7, Color("6d7684"))
			F.ell(i, 11.5, 13.6, 9, 5.8, Color("98a2b0"))
			F.ell(i, 9.5, 11.6, 5, 2.8, Color("c6ced8"))
			F.line(i, Vector2(15, 10), Vector2(18, 17), 1, Color("6d7684"))
			F.line(i, Vector2(18, 17), Vector2(14, 20), 1, Color("565e6c"))
			F.px(i, 6, 17, Color("6d7684")); F.px(i, 20, 13, Color("c6ced8"))
		"iron":
			for y in 9:      # слиток трапецией
				F.box(i, 5 - y / 3, 9 + y, 16 + (y / 3) * 2, 1, F.tone(Color("9fb0c6"), 0.1 - y * 0.05))
			F.box(i, 6, 7, 14, 3, Color("dfe9f6"))
			F.box(i, 7, 7, 8, 1, Color.WHITE)
			F.box(i, 9, 12, 8, 2, Color("76879d"))
		"jun":      # клок шерсти
			for q in [[8, 15, 6], [17, 15, 6], [12, 10, 6], [12, 17, 7]]:
				F.ell(i, q[0], q[1] + 1, q[2], q[2] * 0.8, Color("a89a88"))
			for q in [[8, 14, 5], [17, 14, 5], [12, 9, 5], [12, 16, 6]]:
				F.ell(i, q[0], q[1], q[2], q[2] * 0.78, Color("e6dccb"))
			for q in [[7, 12], [12, 7], [16, 12], [11, 14], [19, 15], [8, 17]]:
				F.box(i, q[0], q[1], 3, 1, Color("fffaf0"))
				F.px(i, q[0] + 3, q[1] + 1, Color("b8aa98"))
		"ris", "un":
			var cloth := Color("d8b27a") if id == "ris" else Color("e6dcc6")
			F.ell(i, 12.5, 16, 9.6, 7.6, F.tone(cloth, -0.22))      # мешок
			F.ell(i, 11.6, 15, 8.6, 6.8, cloth)
			F.box(i, 5, 7, 15, 4, F.tone(cloth, 0.12))
			F.box(i, 5, 11, 15, 1, F.tone(cloth, -0.35))
			F.ell(i, 12.5, 6.4, 7.6, 3.2, Color("fffdf4") if id == "un" else Color("f7ecd0"))
			if id == "ris":
				for q: Vector2i in [Vector2i(7, 6), Vector2i(10, 5), Vector2i(13, 7), Vector2i(16, 5), Vector2i(11, 7), Vector2i(18, 7)]:
					F.box(i, q.x, q.y, 2, 1, Color("cdb88a"))
				F.box(i, 10, 14, 5, 5, Color("a8442e")); F.box(i, 12, 13, 1, 7, Color("a8442e")); F.box(i, 9, 16, 7, 1, Color("a8442e"))
			else:
				F.line(i, Vector2(12, 20), Vector2(12, 13), 1, Color("c08a2e"))      # колос
				for k in 3:
					F.box(i, 9, 13 + k * 2, 2, 1, Color("c08a2e")); F.box(i, 14, 13 + k * 2, 2, 1, Color("c08a2e"))
		"gosht":
			F.ell(i, 13.5, 14.5, 9.6, 7.4, Color("7e2220"))
			F.ell(i, 13, 13.4, 9.2, 6.6, Color("c4443a"))
			F.ell(i, 12, 12, 6.4, 3.6, Color("e06a56"))
			F.line(i, Vector2(6, 15), Vector2(19, 18), 1, Color("f3d2c0"))
			F.line(i, Vector2(9, 10), Vector2(18, 12), 1, Color("f3d2c0"))
			F.ell(i, 5.6, 9.4, 3.2, 2.6, Color("f3ead6"))                       # косточка
			F.ell(i, 5.4, 9.2, 1.4, 1.1, Color("d8b89a"))
		"oil":
			F.ell(i, 12.5, 16, 7.4, 7.2, Color("8a4a26"))
			F.ell(i, 11.4, 15, 6.0, 6.0, Color("bb6d3a"))
			F.ell(i, 9.6, 13, 2.2, 3.0, Color("e09c62"))
			F.box(i, 10, 4, 5, 6, Color("a85e32"))
			F.box(i, 9, 3, 7, 2, Color("d08a52"))
			F.line(i, Vector2(16, 5), Vector2(19, 9), 1, Color("8a4a26")); F.line(i, Vector2(19, 9), Vector2(18, 13), 1, Color("8a4a26"))
			F.box(i, 7, 16, 11, 2, Color("e8b83a")); F.ell(i, 12.5, 21, 2, 2.4, Color("f2cc4e"))
		"sabzi":
			for k in 13:      # морковка вниз остриём
				var w := maxi(1, 8 - k / 2)
				F.box(i, 8 + k / 3, 9 + k, w, 1, Color("ec7a26"))
				F.box(i, 8 + k / 3, 9 + k, maxi(1, w / 3), 1, Color("ffa858"))
			F.box(i, 12, 13, 3, 1, Color("b9541a")); F.box(i, 10, 17, 3, 1, Color("b9541a"))
			for q: Vector2 in [Vector2(6, 2), Vector2(11, 0), Vector2(17, 2)]:
				F.line(i, Vector2(12, 9), q, 2, Color("4f9a3a"))
			F.line(i, Vector2(11, 8), Vector2(9, 3), 1, Color("86cc58"))
		"piyoz":
			F.ell(i, 12.5, 15.5, 8.6, 7.6, Color("8a3a5c"))
			F.ell(i, 11.8, 14.6, 7.6, 6.6, Color("bd6488"))
			F.ell(i, 9.6, 12.4, 2.6, 3.0, Color("eab0c6"))
			F.line(i, Vector2(12, 8), Vector2(16, 21), 1, Color("97456a"))
			F.line(i, Vector2(12, 8), Vector2(12, 2), 2, Color("c9a35e"))
			for x in [10, 12, 14]:
				F.box(i, x, 23, 1, 2, Color("d8c09a"))
		_:
			return preload("res://ore.gd").icon(id)
	return i
