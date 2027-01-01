extends RefCounted
# Окно прилавка. Слева сумка и запас лавки, справа места на витрине. Одно место — один вид товара, зато весь, что есть:
# щёлкнул по дереву, и на прилавок легли все 64. Под товаром большой ценник: − и + меняют цену сразу на весь.
# У маленькой лавки окно показывает один прилавок (тот, где нажали E), у большой — все сразу.
const P := preload("res://plates.gd")
const Shop := preload("res://shop.gd")
const Wares := preload("res://wares.gd")
const BOX := Rect2(24, 40, 1232, 640)
const LOW := Vector2(64, 158)          # сумка
const SIDE := 4
const ROWS := 5
const CELLS := SIDE * ROWS
const STEP := Vector2(78, 74)
const CELL := Vector2(70, 66)
const PAPER := Rect2(44, 66, 344, 594)
const TABS := [Rect2(60, 80, 150, 38), Rect2(216, 80, 156, 38)]
const TOP := Vector2(410, 122)         # витрины
const COLS := 4
const PAGE := 8                        # витрин на листе
const BOARD := Vector2(200, 240)
const GAPS := Vector2(9, 10)
const ALL := Rect2(64, 606, 304, 42)
const LESS := Rect2(64, 552, 54, 40)
const MORE := Rect2(314, 552, 54, 40)
const SPREAD := Rect2(752, 62, 220, 40)      # большая лавка: разложить запас самой
const CROSS := Rect2(1210, 50, 36, 36)
const PREV := Rect2(700, 626, 54, 40)
const NEXT := Rect2(890, 626, 54, 40)
const WAIT := 0.35                     # держишь кнопку дольше — цена бежит

static var here := ""                  # клетка, у которой нажали E; "" — видно всю лавку
static var tab := 0                    # 0 — сумка, 1 — запас
static var leaf := 0
static var grab := {}                  # что потащили из левой половины
static var from := Vector2.ZERO


static func open(g, lot: Dictionary, k: String) -> void:
	here = "" if Shop.all_at_once(lot) else k
	tab = 0
	leaf = 0
	grab = {}
	if left(g, lot, 0).is_empty() and not left(g, lot, 1).is_empty():
		tab = 1


# места, что видны в окне
static func seats(lot: Dictionary) -> Array:
	return Shop.places(lot).filter(func(k): return here == "" or String(k).begins_with(here + "#"))


# одно место рисуем крупно, полку поменьше
static func zoom(lot: Dictionary) -> float:
	if here == "":
		return 1.0
	return 1.9 if seats(lot).size() == 1 else 1.34


static func board(lot: Dictionary, i: int) -> Rect2:
	var z := zoom(lot)
	if z == 1.0:
		return Rect2(TOP + Vector2(i % COLS, i / COLS) * (BOARD + GAPS), BOARD)
	var n := seats(lot).size()
	var w := n * BOARD.x * z + (n - 1) * 12.0
	return Rect2(Vector2(825 - w / 2.0 + i * (BOARD.x * z + 12.0), 366 - BOARD.y * z / 2.0), BOARD * z)


static func cell_box(i: int) -> Rect2:
	return Rect2(LOW + Vector2(i % SIDE, i / SIDE) * STEP, CELL)


# на витрине i: 0 — дешевле, 1 — дороже, 2 — обычная цена, 3 — снять в сумку
static func key(lot: Dictionary, i: int, k: int) -> Rect2:
	var z := zoom(lot)
	var r: Rect2 = [Rect2(16, 136, 40, 42), Rect2(144, 136, 40, 42), Rect2(58, 176, 84, 20), Rect2(158, 10, 32, 30)][k]
	return Rect2(board(lot, i).position + r.position * z, r.size * z)


static func pages(lot: Dictionary) -> int:
	return maxi(1, ceili(seats(lot).size() / float(PAGE)))


# ---------- что слева ----------

# номер товара для вещи из сумки; "" — такое не продают
static func good(g, e: Dictionary) -> String:
	var id := ""
	match e["k"]:
		"loot", "food":
			id = e["good"] if not bool(e["ref"].get("bad", false)) else ""
		"pouch":
			id = e["id"]
		"cloth":
			id = "cloth:" + String(e["id"])
		"weapon", "hand", "kit":
			if e["k"] != "kit" or g.kit != "sling":
				id = g.Peddle.good(g, e["wid"])
	return id if g.GOODS.has(id) and int(g.GOODS[id].get("price", 0)) > 0 else ""


# ячейки левой половины: по одной на вид товара. {id, n, e?}
static func left(g, lot: Dictionary, which: int) -> Array:
	var out := []
	if which == 1:
		var seen := Shop.kinds(lot)
		for x in lot["shop"]["goods"]:
			if not x["id"] in seen:
				seen.append(x["id"])
				out.append({"id": x["id"], "n": Shop.total(lot, x["id"])})
		return out
	for e in g.pause.entries(g):
		var id := good(g, e)
		if id == "":
			continue
		var n: int = e.get("n", e.get("refs", [0]).size())
		var same := out.filter(func(q): return q["id"] == id)
		if same.is_empty():
			out.append({"id": id, "n": n, "e": e})
		else:
			same[0]["n"] += n
	return out


static func leaves(g, lot: Dictionary) -> int:
	return maxi(1, ceili(left(g, lot, tab).size() / float(CELLS)))


# из сумки в лавку: весь такой товар или одна пачка. Вернёт, сколько штук ушло
static func bring(B, g, id: String, some := false) -> int:
	var lot: Dictionary = B.lot
	var n := 0
	while lot["shop"]["goods"].size() < Shop.FULL:
		var mine: Array = g.pause.entries(g).filter(func(e): return good(g, e) == id)
		if mine.is_empty():
			return n
		# своё оружие с руки уходит последним
		mine.sort_custom(func(a, b): return int(a["k"] in ["hand", "kit"]) < int(b["k"] in ["hand", "kit"]))
		if n > 0 and mine[0]["k"] in ["hand", "kit"]:
			return n
		var p: Dictionary = B._from_bag(g, mine[0], 1 if mine[0]["k"] != "pouch" else 999)
		if p.is_empty():
			return n
		var many: int = p["list"].size()
		var x: Dictionary = B._ware(g, p, p["list"].pop_back())
		if many > 1:
			x["n"] = many
		Shop.add(lot, x)
		n += many
		if some:
			return n
	B.say("Склад лавки полон")
	return n


# из лавки в сумку, сколько влезет
static func take(B, g, id: String) -> int:
	var lot: Dictionary = B.lot
	var n := 0
	while true:
		var x: Dictionary = Shop.first(lot, id)
		if x.is_empty():
			return n
		lot["shop"]["goods"].erase(x)
		var p: Dictionary = B._unware(g, x)
		var many: int = p["list"].size()
		p.erase("ware")
		B._to_bag(g, p)
		var rest: int = p["list"].size()
		n += many - rest
		if rest > 0:
			if Wares.count(x) > 1:
				x["n"] = rest
			lot["shop"]["goods"].push_front(x)
			return n
	return n


# куда ляжет товар, если просто щёлкнуть
static func target(B) -> int:
	var all := seats(B.lot)
	if B.sel >= 0 and B.sel < all.size() and (here != "" or Shop.on(B.lot, all[B.sel]) == ""):
		return B.sel
	for i in all.size():
		if Shop.on(B.lot, all[i]) == "":
			return i
	return 0 if here != "" else -1


# выложить вид товара на место i (−1 — выбрать самому)
static func put(B, g, id: String, i := -1, some := false) -> bool:
	var lot: Dictionary = B.lot
	var all := seats(lot)
	var was := Shop.slot_of(lot, id)
	if i < 0 and was != "":      # уже лежит: подложить к нему
		if tab == 0:
			bring(B, g, id, some)
		B.sel = all.find(was)
		if B.sel < 0:
			B.say("Этот товар лежит на другом прилавке, подложил туда")
	else:
		if i < 0:
			i = target(B)
		if i < 0 or i >= all.size():
			B.say("Все места заняты: сними что-нибудь или расширь лавку")
			g._sfx("ui_back", null, -8.0)
			return false
		if tab == 0 and bring(B, g, id, some) == 0:
			g._sfx("ui_back", null, -8.0)
			return false
		Shop.show(lot, all[i], id)
		B.sel = i
	if here == "" and B.sel >= 0:
		B.page = B.sel / PAGE
	g._sfx("gear", null, -8.0)
	return true


# ---------- мышь ----------

static func frame(B, g, mouse: Vector2, ev: Dictionary, dt: float) -> bool:
	var lot: Dictionary = B.lot
	run(B, g, dt)
	B.page = clampi(B.page, 0, pages(lot) - 1)
	leaf = clampi(leaf, 0, leaves(g, lot) - 1)
	var list := left(g, lot, tab)
	var all := seats(lot)
	var over := -1      # над каким местом мышь
	for i in PAGE:
		if i + B.page * PAGE < all.size() and board(lot, i).has_point(mouse):
			over = i + B.page * PAGE
	var cell := -1
	for i in CELLS:
		if i + leaf * CELLS < list.size() and cell_box(i).has_point(mouse):
			cell = i + leaf * CELLS
	if B.wheel != 0:
		var way: int = B.wheel
		B.wheel = 0
		if over >= 0 and Shop.on(lot, all[over]) != "":
			B.sel = over
			cost(B, g, over, -way * (10 if ev.get("shift", false) else 1))
		elif PAPER.has_point(mouse):
			leaf = clampi(leaf + way, 0, leaves(g, lot) - 1)
		else:
			B.page = clampi(B.page + way, 0, pages(lot) - 1)
	if ev.get("press", false):
		B.held_n = 0
		if CROSS.has_point(mouse):
			return false
		for i in 2:
			if TABS[i].has_point(mouse) and tab != i:
				tab = i
				leaf = 0
				g._sfx("ui_move", null, -8.0)
				return true
		for q in [[LESS, -1], [MORE, 1]]:
			if q[0].has_point(mouse) and leaves(g, lot) > 1:
				leaf = posmod(leaf + q[1], leaves(g, lot))
				g._sfx("ui_move", null, -8.0)
				return true
		for q in [[PREV, -1], [NEXT, 1]]:
			if q[0].has_point(mouse) and pages(lot) > 1:
				B.page = posmod(B.page + q[1], pages(lot))
				g._sfx("ui_move", null, -8.0)
				return true
		if ALL.has_point(mouse):
			everything(B, g)
			return true
		if here == "" and SPREAD.has_point(mouse):
			var n := Shop.fill(lot)
			B.say("Разложил товаров: %d" % n if n > 0 else "Раскладывать нечего")
			g._sfx("rustle", null, -4.0)
			return true
		if cell >= 0:
			grab = {"id": list[cell]["id"], "n": list[cell]["n"], "cell": cell}
			from = mouse
			return true
		if over >= 0:
			if press(B, g, over, mouse, ev.get("shift", false)):
				return true
			B.sel = over
			g._sfx("ui_move", null, -10.0)
			return true
		return BOX.has_point(mouse)
	if ev.get("right", false) and cell >= 0:
		if tab == 0:
			put(B, g, list[cell]["id"], -1, true)      # одна пачка, остальное себе
		else:
			B.say("В сумку: %d" % take(B, g, list[cell]["id"]))
			g._sfx("rustle", null, -8.0)
	elif ev.get("release", false) and not grab.is_empty():
		var id: String = grab["id"]
		if over >= 0:
			put(B, g, id, over)
		elif cell == grab["cell"]:
			put(B, g, id)
		grab = {}
	return true


static func press(B, g, i: int, mouse: Vector2, ten: bool) -> bool:
	var lot: Dictionary = B.lot
	var id := Shop.on(lot, seats(lot)[i])
	if id == "":
		return false
	for k in 4:
		if key(lot, i % PAGE, k).has_point(mouse):
			B.sel = i
			match k:
				0, 1:
					cost(B, g, i, (1 if k == 1 else -1) * (10 if ten else 1))
					B.hold = [i, 1 if k == 1 else -1]
					B.hold_t = -WAIT
				2:
					Shop.reprice(lot, id, 0)
					g.Guides.did(g, "price")
					g._sfx("ui_move", null, -8.0)
				3:
					var n := take(B, g, id)
					Shop.hide(lot, seats(lot)[i])
					if not Shop.first(lot, id).is_empty():
						B.say("В сумку влезло %d, остальное в запасе лавки" % n)
					g._sfx("rustle", null, -8.0)
			return true
	return false


# вся добыча из сумки — в запас лавки
static func everything(B, g) -> void:
	var n := 0
	while not g.hero.bag.is_empty() and B.lot["shop"]["goods"].size() < Shop.FULL:
		var it: Dictionary = g.hero.bag.pop_front()
		g._carry_release(it)
		Shop.add(B.lot, Shop.from_bag(g, it))
		n += 1
	if n > 0:
		tab = 1
		leaf = 0
	B.say("Складывать нечего" if n == 0 else "В запас лавки: %d. Теперь выбери, что на прилавок" % n)
	g._sfx("rustle", null, -4.0)


static func cost(B, g, i: int, by: int) -> void:
	var id := Shop.on(B.lot, seats(B.lot)[i])
	if id == "":
		return
	var x := Shop.first(B.lot, id)
	Shop.reprice(B.lot, id, clampi(Shop.price(g, B.lot, x) + by, 1, maxi(2, Shop.usual(g, B.lot, x) * B.DEAREST)))
	g.Guides.did(g, "price")
	g._sfx("ui_move", null, -12.0)


# кнопку держат: сперва по одной монете, потом быстрее
static func run(B, g, dt: float) -> void:
	if B.hold.is_empty():
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or B.hold[0] >= seats(B.lot).size():
		B.hold = []
		return
	B.hold_t += dt
	if B.hold_t > 0.07:
		B.hold_t = 0.0
		B.held_n += 1
		cost(B, g, B.hold[0], B.hold[1] * (5 if B.held_n > 20 else 1))


# ---------- рисование ----------

static func draw(B, bag, g, c: CanvasItem) -> void:
	var f: Font = ThemeDB.fallback_font
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
	var lot: Dictionary = B.lot
	var all := seats(lot)
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.015, 0.01, 0.62))
	P._plank(c, BOX)
	# лист с сумкой и запасом
	c.draw_rect(Rect2(PAPER.position + Vector2(5, 6), PAPER.size), Color(0, 0, 0, 0.4))
	c.draw_rect(PAPER, P.SAND)
	c.draw_rect(PAPER, P.INK, false, 2.0)
	c.draw_rect(PAPER.grow(-6.0), Color(P.COPPER, 0.6), false, 1.0)
	for i in 2:
		var r: Rect2 = TABS[i]
		var on: bool = tab == i
		c.draw_rect(r, P.SAND_LIT if on else (Color("cdb07c") if r.has_point(mouse) else Color("b99a68")))
		c.draw_rect(r, P.INK if on else Color(P.INK, 0.5), false, 2.0)
		if on:
			c.draw_rect(Rect2(r.position + Vector2(2, r.size.y - 5), Vector2(r.size.x - 4, 4)), P.COPPER)
		var stock := left(g, lot, 1).size() if i == 1 else 0
		c.draw_string(f, Vector2(r.position.x, r.position.y + 26), ["Сумка", "Запас лавки" + (" %d" % stock if stock > 0 else "")][i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color(P.INK, 1.0 if on else 0.75))
	c.draw_string(f, Vector2(64, 142), ["щёлкни: на прилавок ляжет всё, что есть", "правая кнопка вернёт в сумку"][tab], HORIZONTAL_ALIGNMENT_LEFT, 306, 14, P.PRICE)
	var list := left(g, lot, tab)
	var word := ""
	for i in CELLS:
		var n: int = i + leaf * CELLS
		var r := cell_box(i)
		var full := n < list.size()
		var hot := full and r.has_point(mouse)
		c.draw_rect(r, Color("e0c997"))
		c.draw_rect(r, Color("ffc93c") if hot else Color("a98654"), false, 3.0 if hot else 2.0)
		if not full:
			continue
		var q: Dictionary = list[n]
		picture(B, g, c, q["id"], r.get_center(), 1.0, q["e"].get("ref") if q.has("e") else null)
		if hot:
			word = String(g.GOODS[q["id"]]["name"]) + (" ×%d" % q["n"] if q["n"] > 1 else "")
		if q.has("e"):
			bag.Carry.bar(g, c, q["e"], r)
		B._count(bag, c, q["n"], r)
	if list.is_empty():
		c.draw_multiline_string(f, Vector2(74, 330), ["В сумке нет ничего на продажу", "Запас пуст: сюда ложится добыча, которой не нашлось места"][tab], HORIZONTAL_ALIGNMENT_CENTER, 284, 18, 4, Color(P.INK, 0.8))
	if leaves(g, lot) > 1:
		button(c, LESS, "<", mouse, true, 24)
		button(c, MORE, ">", mouse, true, 24)
		c.draw_string(f, Vector2(118, 580), "%d из %d" % [leaf + 1, leaves(g, lot)], HORIZONTAL_ALIGNMENT_CENTER, 196, 18, P.INK)
	button(c, ALL, "Всю добычу в запас", mouse, not g.hero.bag.is_empty())
	# правая половина
	var busy := all.filter(func(k): return Shop.on(lot, k) != "").size()
	var title := "Места: занято %d из %d" % [busy, all.size()]
	if here != "":
		title = "Прилавок" if all.size() == 1 else "Шкаф"
	c.draw_string(f, Vector2(412, 88 if here != "" else 96), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("ffd98a"))
	if here != "":
		c.draw_string(f, Vector2(412, 112), "Одно место: один товар, зато весь запас", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, P.SAND_OFF)
	else:
		button(c, SPREAD, "Разложить запас", mouse, not left(g, lot, 1).is_empty())
	var till := "В кассе %d" % int(lot["shop"]["till"])
	var w := f.get_string_size(till, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 40.0
	var purse := Rect2(CROSS.position.x - w - 10, 56, w, 26)
	c.draw_rect(purse, Color("2a170e"))
	c.draw_rect(purse, P.COPPER, false, 1.0)
	P.coin(c, purse.position + Vector2(14, 13), 8.0)
	c.draw_string(f, purse.position + Vector2(28, 19), till, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffd34e"))
	cross(c, CROSS, mouse)
	for i in PAGE:
		if i + B.page * PAGE < all.size():
			_board(B, g, c, f, i, mouse)
	if pages(lot) > 1:
		button(c, PREV, "<", mouse, true, 24)
		button(c, NEXT, ">", mouse, true, 24)
		c.draw_string(f, Vector2(754, 654), "%d из %d" % [B.page + 1, pages(lot)], HORIZONTAL_ALIGNMENT_CENTER, 136, 19, P.SAND_LIT)
	elif B.note_t <= 0.0 and word == "":
		c.draw_string(f, Vector2(412, 652), "Держи + или −, и цена побежит. Правой кнопкой из сумки ляжет только часть." if tab == 0 else "Держи + или −, и цена побежит. Колёсико над товаром тоже меняет цену.", HORIZONTAL_ALIGNMENT_CENTER, 826, 16, P.SAND_OFF)
	if B.note_t > 0.0 or word != "":
		_banner(c, f, Vector2(825, 646 if pages(lot) == 1 else 608), B.note if B.note_t > 0.0 else word)
	if not grab.is_empty() and mouse.distance_to(from) > 8.0:
		picture(B, g, c, grab["id"], mouse + Vector2(6, 8))
		B._count(bag, c, grab["n"], Rect2(mouse - Vector2(28, 26), CELL))


static func picture(B, g, c: CanvasItem, id: String, mid: Vector2, z := 1.0, it = null) -> void:
	var d: Dictionary = g.GOODS[id]
	if d["kind"] == "weapon":
		var long := 62.0 * minf(z, 1.6)
		g.pause._inv_item_weapon(c, {"spr": g.Tiers.spr(g, d["wid"], it)}, mid + Vector2(-16, 15) * minf(z, 1.6), -PI / 4.0, long)
	else:
		Wares.draw(g, c, id, mid, z)


static func _banner(c: CanvasItem, f: Font, mid: Vector2, s: String) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 48.0
	var r := Rect2(mid - Vector2(w / 2.0, 17), Vector2(w, 34))
	c.draw_rect(r, P.SAND_LIT)
	c.draw_rect(r, P.INK, false, 2.0)
	c.draw_string(f, Vector2(r.position.x, mid.y + 7), s, HORIZONTAL_ALIGNMENT_CENTER, w, 18, P.INK)


static func _board(B, g, c: CanvasItem, f: Font, i: int, mouse: Vector2) -> void:
	var lot: Dictionary = B.lot
	var z := zoom(lot)
	var r := board(lot, i)
	var o := r.position
	var n: int = i + B.page * PAGE
	var id := Shop.on(lot, seats(lot)[n])
	var full := id != ""
	var at := func(x: float, y: float, w: float, h: float) -> Rect2: return Rect2(o + Vector2(x, y) * z, Vector2(w, h) * z)
	var text := func(s: String, x: float, y: float, w: float, size: int, col: Color) -> void:
		c.draw_string(f, o + Vector2(x, y) * z, s, HORIZONTAL_ALIGNMENT_CENTER, w * z, int(size * z), col)
	# доска
	c.draw_rect(Rect2(o + Vector2(3, 5), r.size), Color(0, 0, 0, 0.4))
	c.draw_rect(r, Color("7d4726"))
	for k in 3:
		c.draw_rect(Rect2(o.x + 3, o.y + (60 + k * 60) * z, r.size.x - 6, 1), Color(0, 0, 0, 0.25))
	c.draw_rect(Rect2(o, Vector2(r.size.x, 5)), Color(1, 0.8, 0.5, 0.18))
	var hot: bool = r.has_point(mouse) or n == B.sel
	c.draw_rect(r, Color("ffc93c") if hot else P.INK, false, 3.0 if hot else 2.0)
	# ниша с товаром
	var well: Rect2 = at.call(54, 10, 92, 74)
	c.draw_rect(well, Color("26343a"))
	c.draw_rect(well, P.INK, false, 2.0)
	c.draw_rect(well.grow(-3.0), Color(P.COPPER, 0.5), false, 1.0)
	# ценник на верёвке
	var tag: Rect2 = at.call(10, 98, 180, 132)
	c.draw_line(o + Vector2(100, 84) * z, o + Vector2(100, 104) * z, Color("e6b84e"), 3.0)
	c.draw_rect(Rect2(tag.position + Vector2(2, 3), tag.size), Color(0, 0, 0, 0.35))
	c.draw_rect(tag, P.SAND_LIT if full else Color(P.SAND, 0.55))
	c.draw_rect(tag, P.INK, false, 2.0)
	c.draw_circle(o + Vector2(100, 104) * z, 4.0, P.INK)
	if not full:
		text.call("Пусто", 10, 160, 180, 20, Color(P.INK, 0.7))
		text.call("выбери товар слева", 10, 182, 180, 13, Color(P.INK, 0.6))
		return
	var x := Shop.first(lot, id)
	var many := Shop.total(lot, id)
	picture(B, g, c, id, well.get_center(), z, {"id": g.GOODS[id]["wid"], "src": x["w"].get("src", "")} if x.has("w") and g.GOODS[id].has("wid") else null)
	if many > 1:      # сколько его тут всего
		var s := "×%d" % many
		var size := int(20 * z)
		var to := Vector2(well.end.x - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x - 5.0, well.end.y - 6.0)
		c.draw_string_outline(f, to, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color("140d08"))
		c.draw_string(f, to, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("ffe08a"))
	if Shop.is_hot(g, x):
		c.draw_rect(at.call(3, 12, 49, 18), P.RUST)
		text.call("краденое", 3, 25, 49, 10, P.SAND_LIT)
	var name := String(g.GOODS[id]["name"])
	text.call(name, 18, 126, 164, int(P._fit(name, 162, 15, 1, 10)), P.INK)
	var unit := Wares.count(x)
	var price := str(Shop.price(g, lot, x))
	var big := int((32 if price.length() < 4 else 25) * z)
	var pw := f.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	c.draw_string(f, Vector2(o.x + 100 * z - pw / 2.0 + 9 * z, o.y + 164 * z), price, HORIZONTAL_ALIGNMENT_LEFT, -1, big, P.INK)
	P.coin(c, Vector2(o.x + 100 * z - pw / 2.0 - 3 * z, o.y + 153 * z), 8.0 * z)
	button(c, key(lot, i, 0), "−", mouse, true, int(28 * z))
	button(c, key(lot, i, 1), "+", mouse, true, int(28 * z))
	var back := key(lot, i, 2)
	var need := Shop.demand(lot, id)
	var way := -1 if need < 0.9 else (1 if need > 1.05 else 0)      # спрос упал или вырос
	var own := int(x.get("cost", 0)) > 0
	var line := ("за %d шт." % unit if unit > 1 else "") + (" " if unit > 1 and (own or way != 0) else "")
	line += "обычная %d" % Shop.usual(g, lot, x) if own else ("" if way == 0 else ("надоело" if way < 0 else "ждут"))
	text.call(line, 30, 190, 140, 12, P.RUST if back.has_point(mouse) and own else P.PRICE)
	if Shop.Guests.last.has(id):      # что подумал последний покупатель
		face(c, o + Vector2(28, 56) * z, Shop.Guests.last[id], 0.72 * z)
	if x.has("held"):
		c.draw_rect(at.call(54, 12, 60, 16), Color(0.1, 0.07, 0.05, 0.85))
		text.call("в руках", 54, 24, 60, 11, P.SAND_LIT)
	# полоса: как берут по такой цене
	var k := Shop.want(g, lot, x)
	var strip: Rect2 = at.call(12, 198, 176, 30)
	c.draw_rect(strip, Color("2f7a4c") if k >= 0.7 else (Color("a8741c") if k >= 0.4 else Color("96321f")))
	face(c, strip.position + Vector2(17, 15) * z, k, 0.72 * z)
	var say := "Расхватают" if k >= 0.9 else ("Берут охотно" if k >= 0.7 else ("Торгуются" if k >= 0.4 else ("Берут редко" if k >= 0.12 else "Не возьмут")))
	c.draw_string(f, strip.position + Vector2(36, 21) * z, say, HORIZONTAL_ALIGNMENT_LEFT, strip.size.x - 40 * z, int(16 * z), P.SAND_LIT)
	# снять в сумку
	var u := key(lot, i, 3)
	button(c, u, "", mouse)
	var m := u.get_center()
	c.draw_line(m + Vector2(8, 0) * z, m + Vector2(-6, 0) * z, P.SAND_LIT, 3.0 * z)
	c.draw_colored_polygon(PackedVector2Array([m + Vector2(-10, 0) * z, m + Vector2(-3, -6) * z, m + Vector2(-3, 6) * z]), P.SAND_LIT)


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
