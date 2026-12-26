extends RefCounted
# Вид прилавка: слева сумка на листе бумаги, справа витрины. Под каждой вещью висит большой ценник: − и + меняют цену прямо на нём.
# Щелчок по вещи в сумке выкладывает её, уголок со стрелкой возвращает. Перетаскивание, колёсико и правила — в coffer.gd.
const P := preload("res://plates.gd")
const Shop := preload("res://shop.gd")
const BOX := Rect2(24, 40, 1232, 640)
const LOW := Vector2(64, 146)          # сумка
const SIDE := 4
const STEP := Vector2(78, 74)
const CELL := Vector2(70, 66)
const PAPER := Rect2(44, 66, 344, 594)
const TOP := Vector2(410, 122)         # витрины
const COLS := 4
const PAGE := 8                        # витрин на листе
const BOARD := Vector2(200, 240)
const GAPS := Vector2(9, 10)
const ALL := Rect2(64, 598, 304, 46)
const CROSS := Rect2(1210, 50, 36, 36)
const PREV := Rect2(700, 626, 54, 40)
const NEXT := Rect2(890, 626, 54, 40)
const WAIT := 0.35                     # держишь кнопку дольше — цена бежит


static func box_of(top: bool, i: int) -> Rect2:
	if top:
		return Rect2(TOP + Vector2(i % COLS, i / COLS) * (BOARD + GAPS), BOARD)
	return Rect2(LOW + Vector2(i % SIDE, i / SIDE) * STEP, CELL)


# на витрине i: 0 — дешевле, 1 — дороже, 2 — обычная цена, 3 — вернуть в сумку
static func key(i: int, k: int) -> Rect2:
	var o := box_of(true, i).position
	return [Rect2(o + Vector2(16, 136), Vector2(40, 42)), Rect2(o + Vector2(144, 136), Vector2(40, 42)), Rect2(o + Vector2(58, 176), Vector2(84, 20)), Rect2(o + Vector2(158, 10), Vector2(32, 30))][k]


static func pages(B) -> int:
	return maxi(1, ceili(maxi(Shop.slots(B.lot), B.goods().size()) / float(PAGE)))


# нажали: true — это была кнопка
static func press(B, g, mouse: Vector2, ten: bool) -> bool:
	for way in 2:
		if [PREV, NEXT][way].has_point(mouse) and pages(B) > 1:
			B.page = posmod(B.page + (1 if way == 1 else -1), pages(B))
			g._sfx("ui_move", null, -8.0)
			return true
	for i in PAGE:
		var n: int = i + B.page * PAGE
		if n >= B.goods().size():
			break
		for k in 4:
			if key(i, k).has_point(mouse):
				B.sel = n
				match k:
					0, 1:
						B.reprice(g, n, (1 if k == 1 else -1) * (10 if ten else 1))
						B.hold = [n, 1 if k == 1 else -1]
						B.hold_t = -WAIT
					2:
						B.goods()[n].erase("cost")
						g._sfx("ui_move", null, -8.0)
					3:
						B._quick(g, [true, n])
						B.sel = -1
				return true
	return false


# кнопку держат: сперва по одной монете, потом быстрее
static func run(B, g, dt: float) -> void:
	if B.hold.is_empty():
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or B.hold[0] >= B.goods().size():
		B.hold = []
		return
	B.hold_t += dt
	if B.hold_t > 0.07:
		B.hold_t = 0.0
		B.held_n += 1
		B.reprice(g, B.hold[0], B.hold[1] * (5 if B.held_n > 20 else 1))


# ---------- рисование ----------

static func draw(B, bag, g, c: CanvasItem) -> void:
	var f: Font = ThemeDB.fallback_font
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
	var q: Array = B.hit(mouse)
	var goods: Array = B.goods()
	var show: int = Shop.slots(B.lot)
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.015, 0.01, 0.62))
	P._plank(c, BOX)
	# лист с сумкой
	c.draw_rect(Rect2(PAPER.position + Vector2(5, 6), PAPER.size), Color(0, 0, 0, 0.4))
	c.draw_rect(PAPER, P.SAND)
	c.draw_rect(PAPER, P.INK, false, 2.0)
	c.draw_rect(PAPER.grow(-6.0), Color(P.COPPER, 0.6), false, 1.0)
	c.draw_string(f, Vector2(64, 108), "Твоя сумка", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, P.INK)
	c.draw_string(f, Vector2(64, 132), "щёлкни вещь, и она на витрине", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, P.PRICE)
	var list: Array = B.bag_list(g)
	var where: Dictionary = B.bag_at(g, list)
	var word := ""
	for i in B.PAGE:
		var n: int = i + B.low_page * B.PAGE
		var r := box_of(false, i)
		var hot := r.has_point(mouse)
		c.draw_rect(r, Color("e0c997"))
		c.draw_rect(r, Color("ffc93c") if hot and where.has(n) else Color("a98654"), false, 3.0 if hot and where.has(n) else 2.0)
		if not where.has(n):
			continue
		var e: Dictionary = list[where[n]]
		bag.Carry.icon(bag, g, c, e, r.get_center())
		if hot:
			word = e["name"]
		if e["k"] == "blade" or e["k"] == "kit" and g.kit == "sling":
			c.draw_rect(r.grow(-2), Color(0.86, 0.76, 0.56, 0.66))      # такое не продают
		bag.Carry.bar(g, c, e, r)
		B._count(bag, c, e.get("n", e.get("refs", [0]).size()), r)
	button(c, ALL, "Выложить всю добычу", mouse, not g.hero.bag.is_empty())
	# витрины
	c.draw_string(f, Vector2(412, 100), "Витрины: занято %d из %d" % [mini(show, goods.size()), show], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("ffd98a"))
	var till := "В кассе %d" % int(B.lot["shop"]["till"])
	var w := f.get_string_size(till, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 40.0
	var purse := Rect2(CROSS.position.x - w - 10, 56, w, 26)
	c.draw_rect(purse, Color("2a170e"))
	c.draw_rect(purse, P.COPPER, false, 1.0)
	P.coin(c, purse.position + Vector2(14, 13), 8.0)
	c.draw_string(f, purse.position + Vector2(28, 19), till, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffd34e"))
	cross(c, CROSS, mouse)
	for i in PAGE:
		_board(B, g, c, f, i, mouse, show)
	if pages(B) > 1:
		button(c, PREV, "<", mouse, true, 24)
		button(c, NEXT, ">", mouse, true, 24)
		c.draw_string(f, Vector2(754, 654), "%d из %d" % [B.page + 1, pages(B)], HORIZONTAL_ALIGNMENT_CENTER, 136, 19, P.SAND_LIT)
	elif B.note_t <= 0.0 and word == "":
		c.draw_string(f, Vector2(412, 652), "Держи + или −, и цена побежит. Колёсико над витриной тоже меняет цену.", HORIZONTAL_ALIGNMENT_CENTER, 826, 16, P.SAND_OFF)
	if B.note_t > 0.0 or word != "" and pages(B) == 1:
		_banner(c, f, Vector2(825, 646), B.note if B.note_t > 0.0 else word)
	if not B.held.is_empty():
		B.icon(g, c, B.held, mouse + Vector2(6, 8))
		B._count(bag, c, B.held["list"].size(), Rect2(mouse - Vector2(28, 26), CELL))


static func _banner(c: CanvasItem, f: Font, mid: Vector2, s: String) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 48.0
	var r := Rect2(mid - Vector2(w / 2.0, 17), Vector2(w, 34))
	c.draw_rect(r, P.SAND_LIT)
	c.draw_rect(r, P.INK, false, 2.0)
	c.draw_string(f, Vector2(r.position.x, mid.y + 7), s, HORIZONTAL_ALIGNMENT_CENTER, w, 18, P.INK)


static func _board(B, g, c: CanvasItem, f: Font, i: int, mouse: Vector2, show: int) -> void:
	var r := box_of(true, i)
	var o := r.position
	var n: int = i + B.page * PAGE
	var goods: Array = B.goods()
	var stand := n < show
	var full := n < goods.size()
	var dim := 1.0 if stand or full else 0.45
	# доска
	c.draw_rect(Rect2(o + Vector2(3, 5), r.size), Color(0, 0, 0, 0.4 * dim))
	c.draw_rect(r, Color("7d4726") if stand else Color("5a3826"))
	for k in 3:
		c.draw_rect(Rect2(o.x + 3, o.y + 60 + k * 60, r.size.x - 6, 1), Color(0, 0, 0, 0.25))
	c.draw_rect(Rect2(o, Vector2(r.size.x, 5)), Color(1, 0.8, 0.5, 0.18))
	var hot: bool = r.has_point(mouse) and (full or not B.held.is_empty())
	c.draw_rect(r, Color("ffc93c") if hot or full and n == B.sel else P.INK, false, 3.0 if hot or full and n == B.sel else 2.0)
	# ниша с вещью
	var well := Rect2(o + Vector2(62, 10), Vector2(76, 70))
	c.draw_rect(well, Color("26343a") if stand else Color("35251c"))
	c.draw_rect(well, P.INK, false, 2.0)
	c.draw_rect(well.grow(-3.0), Color(P.COPPER, 0.5), false, 1.0)
	if not stand and not full:
		c.draw_multiline_string(f, o + Vector2(14, 138), "Откроется, когда расширишь лавку", HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 28, 15, 3, Color(P.SAND, 0.7))
		return
	# ценник на верёвке
	var tag := Rect2(o + Vector2(10, 98), Vector2(180, 132))
	c.draw_line(o + Vector2(100, 80), o + Vector2(100, 104), Color("e6b84e"), 3.0)
	var paper := P.SAND_LIT if full else Color(P.SAND, 0.55)
	c.draw_rect(Rect2(tag.position + Vector2(2, 3), tag.size), Color(0, 0, 0, 0.35))
	c.draw_rect(tag, paper)
	c.draw_rect(tag, P.INK, false, 2.0)
	c.draw_circle(o + Vector2(100, 104), 4.0, P.INK)
	if not full:
		c.draw_string(f, tag.position + Vector2(0, 74), "Пусто", HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 20, Color(P.INK, 0.6))
		return
	var x: Dictionary = goods[n]
	var p: Dictionary = B.up(g, n)
	B.icon(g, c, p, well.get_center())
	if Shop.is_hot(g, x):
		c.draw_rect(Rect2(o + Vector2(8, 12), Vector2(50, 18)), P.RUST)
		c.draw_string(f, o + Vector2(8, 25), "краденое", HORIZONTAL_ALIGNMENT_CENTER, 50, 10, P.SAND_LIT)
	var name: String = B.name_of(g, p)
	c.draw_string(f, tag.position + Vector2(8, 28), name, HORIZONTAL_ALIGNMENT_CENTER, tag.size.x - 16, P._fit(name, tag.size.x - 18, 15, 1, 10), P.INK)
	var price := str(Shop.price(g, B.lot, x))
	var size := 32 if price.length() < 4 else 25
	var pw := f.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	c.draw_string(f, Vector2(o.x + 100 - pw / 2.0 + 9, o.y + 168), price, HORIZONTAL_ALIGNMENT_LEFT, -1, size, P.INK)
	P.coin(c, Vector2(o.x + 100 - pw / 2.0 - 3, o.y + 157), 8.0)
	button(c, key(i, 0), "−", mouse, true, 28)
	button(c, key(i, 1), "+", mouse, true, 28)
	var back := key(i, 2)
	var need := Shop.demand(B.lot, x["id"])
	var way := -1 if need < 0.9 else (1 if need > 1.05 else 0)      # спрос упал или вырос
	var line := ("обычная %d" % B.usual(g, x)) if int(x.get("cost", 0)) > 0 else ("" if way == 0 else ("надоело" if way < 0 else "ждут"))
	c.draw_string(f, Vector2(back.position.x - 20, back.position.y + 14), line, HORIZONTAL_ALIGNMENT_CENTER, back.size.x + 40, 13, P.RUST if back.has_point(mouse) and int(x.get("cost", 0)) > 0 else P.PRICE)
	if way != 0:
		var m := Vector2(o.x + 28, back.position.y + 10)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(-6, -4 * way * -1), m + Vector2(6, -4 * way * -1), m + Vector2(0, -6 * way)]), Color("2f7a4c") if way > 0 else P.RUST)
	if Shop.Guests.last.has(x["id"]):      # что подумал последний покупатель
		face(c, o + Vector2(33, 56), Shop.Guests.last[x["id"]], 0.72)
	if x.has("held"):
		c.draw_rect(Rect2(well.position + Vector2(2, 48), Vector2(72, 18)), Color(0.1, 0.07, 0.05, 0.85))
		c.draw_string(f, well.position + Vector2(2, 61), "в руках", HORIZONTAL_ALIGNMENT_CENTER, 72, 12, P.SAND_LIT)
	# полоса: как берут по такой цене
	var k := Shop.want(g, B.lot, x)
	var strip := Rect2(tag.position + Vector2(2, 100), Vector2(tag.size.x - 4, 30))
	c.draw_rect(strip, Color("2f7a4c") if k >= 0.7 else (Color("a8741c") if k >= 0.4 else Color("96321f")))
	face(c, strip.position + Vector2(17, 15), k, 0.72)
	var say := "Расхватают" if k >= 0.9 else ("Берут охотно" if k >= 0.7 else ("Торгуются" if k >= 0.4 else ("Берут редко" if k >= 0.12 else "Не возьмут")))
	c.draw_string(f, strip.position + Vector2(36, 21), say, HORIZONTAL_ALIGNMENT_LEFT, strip.size.x - 40, 16, P.SAND_LIT)
	# вернуть в сумку
	var u := key(i, 3)
	button(c, u, "", mouse)
	var m := u.get_center()
	c.draw_line(m + Vector2(8, 0), m + Vector2(-6, 0), P.SAND_LIT, 3.0)
	c.draw_colored_polygon(PackedVector2Array([m + Vector2(-10, 0), m + Vector2(-3, -6), m + Vector2(-3, 6)]), P.SAND_LIT)


# рожица покупателя: чем охотнее берут, тем шире улыбка
static func face(c: CanvasItem, at: Vector2, k: float, s := 1.0) -> void:
	var tint := Color("7cc46a") if k >= 0.7 else (Color("f0c040") if k >= 0.4 else Color("e0603c"))
	c.draw_circle(at, 18.0 * s, P.INK)
	c.draw_circle(at, 16.0 * s, tint)
	for e in [-1.0, 1.0]:
		c.draw_circle(at + Vector2(e * 5.5, -4) * s, 2.2 * s, P.INK)
	var bend := 7.0 if k >= 0.9 else (4.0 if k >= 0.7 else (0.0 if k >= 0.4 else -5.0))
	var line := PackedVector2Array()
	for i in 9:
		var u := i / 4.0 - 1.0
		line.append(at + Vector2(u * 8.0, 6.0 - minf(bend, 0.0) * 0.4 + bend * (0.5 - u * u * 0.8)) * s)
	c.draw_polyline(line, P.INK, 2.4 * s)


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
