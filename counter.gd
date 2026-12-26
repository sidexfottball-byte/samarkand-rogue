extends RefCounted
# Вид прилавка: слева витрина, справа сумка, посередине вещь и её цена большими кнопками.
# Щелчок по вещи в сумке выкладывает её, щелчок по вещи на витрине показывает цену. Мышь и правила — в coffer.gd.
const P := preload("res://plates.gd")
const Shop := preload("res://shop.gd")
const BOX := Rect2(148, 56, 984, 608)
const TOP := Vector2(172, 170)
const LOW := Vector2(810, 170)
const SIDE := 4
const STEP := Vector2(76, 70)
const CELL := Vector2(70, 64)
const INFO := Rect2(490, 134, 300, 454)
const PLAIN := Rect2(510, 474, 260, 38)
const BACK := Rect2(510, 520, 260, 38)
const ALL := Rect2(490, 602, 300, 44)
const CROSS := Rect2(1086, 66, 36, 36)


static func box_of(top: bool, i: int) -> Rect2:
	return Rect2((TOP if top else LOW) + Vector2(i % SIDE, i / SIDE) * STEP, CELL)


static func key_box(i: int) -> Rect2:
	return Rect2(INFO.position + Vector2([12, 70, 174, 232][i], 236), Vector2(56, 52))


static func draw(B, bag, g, c: CanvasItem) -> void:
	var f: Font = ThemeDB.fallback_font
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
	var q: Array = B.hit(mouse)
	var lot: Dictionary = B.lot
	var goods: Array = B.goods()
	var show: int = Shop.slots(lot)
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.015, 0.01, 0.6))
	P._plank(c, BOX)
	c.draw_string(f, Vector2(172, 106), "Витрина и цены", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("ffd98a"))
	var till := "В кассе %d" % int(lot["shop"]["till"])
	var w := f.get_string_size(till, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 40.0
	var purse := Rect2(CROSS.position.x - w - 10, 72, w, 26)
	c.draw_rect(purse, Color("2a170e"))
	c.draw_rect(purse, P.COPPER, false, 1.0)
	P.coin(c, purse.position + Vector2(14, 13), 8.0)
	c.draw_string(f, purse.position + Vector2(28, 19), till, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffd34e"))
	cross(c, CROSS, mouse)
	c.draw_string(f, Vector2(172, 156), "На витрине %d из %d" % [mini(show, goods.size()), show], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, P.SAND_LIT)
	if goods.size() > show:
		c.draw_string(f, Vector2(172, 156), "на складе %d" % (goods.size() - show), HORIZONTAL_ALIGNMENT_RIGHT, 298, 15, P.SAND_OFF)
	c.draw_string(f, Vector2(810, 156), "Твоя сумка", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, P.SAND_LIT)
	for i in B.PAGE:
		var n: int = i + B.page * B.PAGE
		var r := box_of(true, i)
		var p: Dictionary = B.up(g, n)
		_cell(c, r, n < show, r.has_point(mouse), n == B.sel and not p.is_empty())
		if p.is_empty():
			continue
		B.icon(g, c, p, r.get_center() - Vector2(0, 8))
		var x: Dictionary = goods[n]
		c.draw_rect(Rect2(r.position.x + 3, r.end.y - 19, r.size.x - 6, 16), Color("2a170e"))
		c.draw_string(f, Vector2(r.position.x, r.end.y - 6), str(Shop.price(g, lot, x)), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color("ffd34e"))
		if Shop.is_hot(g, x):
			P.Frame.star(c, r.position + Vector2(60, 10), 5.0, P.INK, Color("e0452c"))
	var list: Array = B.bag_list(g)
	var where: Dictionary = B.bag_at(g, list)
	for i in B.PAGE:
		var n: int = i + B.low_page * B.PAGE
		var r := box_of(false, i)
		_cell(c, r, true, r.has_point(mouse), false)
		if not where.has(n):
			continue
		var e: Dictionary = list[where[n]]
		bag.Carry.icon(bag, g, c, e, r.get_center())
		if not e["k"] in ["food", "loot", "weapon"] and not (e["k"] == "cloth" and e["id"] == "uniform"):
			c.draw_rect(r.grow(-2), Color(0.22, 0.16, 0.1, 0.62))      # такое не продают
		bag.Carry.bar(g, c, e, r)
		B._count(bag, c, e.get("n", e.get("refs", [0]).size()), r)
	_middle(B, g, c, f, mouse, q, list, where)
	button(c, ALL, "Выложить всю добычу", mouse, not g.hero.bag.is_empty())
	if not B.held.is_empty():
		B.icon(g, c, B.held, mouse + Vector2(6, 8))
		B._count(bag, c, B.held["list"].size(), Rect2(mouse - Vector2(28, 26), CELL))


static func _middle(B, g, c: CanvasItem, f: Font, mouse: Vector2, q: Array, list: Array, where: Dictionary) -> void:
	c.draw_rect(INFO, P.SAND)
	c.draw_rect(INFO, P.INK, false, 3.0)
	c.draw_rect(INFO.grow(-5.0), Color(P.COPPER, 0.6), false, 1.0)
	var x0 := INFO.position.x + 14.0
	var y := INFO.position.y
	var wide := INFO.size.x - 28.0
	var goods: Array = B.goods()
	if B.note_t > 0.0:
		c.draw_multiline_string(f, Vector2(x0, INFO.end.y - 14), B.note, HORIZONTAL_ALIGNMENT_CENTER, wide, 15, 1, P.RUST)
	if B.sel >= 0 and B.sel < goods.size():
		var x: Dictionary = goods[B.sel]
		var p: Dictionary = B.up(g, B.sel)
		c.draw_multiline_string(f, Vector2(x0, y + 30), B.name_of(g, p), HORIZONTAL_ALIGNMENT_CENTER, wide, P._fit(B.name_of(g, p), wide, 21, 1), 1, P.INK)
		var well := Rect2(INFO.get_center().x - 50, y + 46, 100, 92)
		c.draw_rect(well, Color("2b3b3c"))
		c.draw_rect(well, P.WOOD, false, 3.0)
		B.icon(g, c, p, well.get_center())
		var price := str(Shop.price(g, B.lot, x))
		var pw := f.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		P.coin(c, Vector2(INFO.get_center().x - pw / 2.0 - 8, y + 184), 13.0)
		c.draw_string(f, Vector2(INFO.get_center().x - pw / 2.0 + 14, y + 200), price, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, P.PRICE)
		for k in B.KEYS.size():
			button(c, key_box(k), B.KEYS[k][0], mouse, true, 21)
		var m: Array = B.mood(g, x)
		var good := Shop.want(g, B.lot, x)
		face(c, Vector2(INFO.position.x + 46, y + 315), good)
		c.draw_multiline_string(f, Vector2(INFO.position.x + 74, y + (320 if String(m[0]).length() < 22 else 311)), String(m[0]).left(1).to_upper() + String(m[0]).substr(1), HORIZONTAL_ALIGNMENT_LEFT, wide - 58, 16, 2, P.INK)
		button(c, PLAIN, "Обычная цена: %d" % B.usual(g, x), mouse, int(x.get("cost", 0)) > 0, 17)
		button(c, BACK, "Вернуть в сумку", mouse, true, 17)
		if Shop.is_hot(g, x) and B.note_t <= 0.0:
			c.draw_string(f, Vector2(x0, INFO.end.y - 12), "Краденое: пару дней могут узнать", HORIZONTAL_ALIGNMENT_CENTER, wide, 13, P.RUST)
		return
	var word := ""
	if not q.is_empty() and not q[0] and where.has(q[1]):
		word = list[where[q[1]]]["name"]
	if word != "":
		c.draw_multiline_string(f, Vector2(x0, y + 60), word, HORIZONTAL_ALIGNMENT_CENTER, wide, 22, 2, P.INK)
	var tips := ["Щёлкни вещь в сумке, и она ляжет на витрину.", "Щёлкни вещь на витрине и поставь цену."]
	for k in 2:
		var at := Vector2(INFO.position.x + 38, y + 176 + k * 96)
		c.draw_circle(at, 17.0, P.WOOD_LIT)
		c.draw_string(f, at + Vector2(-17, 7), str(k + 1), HORIZONTAL_ALIGNMENT_CENTER, 34, 20, P.SAND_LIT)
		c.draw_multiline_string(f, at + Vector2(28, -8), tips[k], HORIZONTAL_ALIGNMENT_LEFT, wide - 62, 18, 3, P.INK)


# рожица покупателя: чем охотнее берут, тем шире улыбка
static func face(c: CanvasItem, at: Vector2, k: float) -> void:
	var tint := Color("7cc46a") if k >= 0.7 else (Color("f0c040") if k >= 0.4 else Color("e0603c"))
	c.draw_circle(at, 18.0, P.INK)
	c.draw_circle(at, 16.0, tint)
	for s in [-1.0, 1.0]:
		c.draw_circle(at + Vector2(s * 5.5, -4), 2.2, P.INK)
	var bend := 7.0 if k >= 0.9 else (4.0 if k >= 0.7 else (0.0 if k >= 0.4 else -5.0))
	var line := PackedVector2Array()
	for i in 9:
		var u := i / 4.0 - 1.0
		line.append(at + Vector2(u * 8.0, 6.0 - minf(bend, 0.0) * 0.4 + bend * (0.5 - u * u * 0.8)))
	c.draw_polyline(line, P.INK, 2.4)


static func _cell(c: CanvasItem, r: Rect2, stand: bool, hot: bool, lit: bool) -> void:
	c.draw_rect(r, Color("2b3b3c") if stand else Color("3a251a"))
	c.draw_rect(r, P.INK, false, 2.0)
	c.draw_rect(r.grow(-2.0), Color(P.COPPER, 0.75 if stand else 0.3), false, 1.0)
	if lit or hot:
		c.draw_rect(r.grow(1.0), Color("ffc93c") if lit else P.SAND, false, 3.0 if lit else 2.0)


static func cross(c: CanvasItem, r: Rect2, mouse: Vector2) -> void:
	c.draw_rect(r, Color("c8452c") if r.has_point(mouse) else Color("93301f"))
	c.draw_rect(r, P.INK, false, 2.0)
	for q in [Vector2(8, 8), Vector2(8, -8)]:
		c.draw_line(r.get_center() - q, r.get_center() + q, P.SAND_LIT, 4.0)


static func button(c: CanvasItem, r: Rect2, s: String, mouse: Vector2, can := true, size := 19) -> void:
	var hot := can and r.has_point(mouse)
	c.draw_rect(Rect2(r.position + Vector2(0, 3), r.size), Color(0, 0, 0, 0.35))
	c.draw_rect(r, P.WOOD_LIT.lightened(0.18) if hot else (P.WOOD_LIT if can else Color("8d7c68")))
	c.draw_rect(r, Color("ffd34e") if hot else P.COPPER, false, 2.0)
	c.draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.get_center().y + size * 0.36), s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, Color(P.SAND_LIT, 1.0 if can else 0.6))
