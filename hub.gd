extends RefCounted
# Одно окно на Tab: сверху ряд вкладок, под ним страницы. Сами страницы рисуют bag.gd (инвентарь, карта),
# station.gd (навыки, руны, приёмы) и menu.gd (настройки). Здесь только вкладки и переходы между ними.
const NAMES := ["Инвентарь", "Карта", "Навыки", "Руны", "Приёмы", "Настройки"]
const INV := 0
const MAP := 1
const TREE := 2        # навыки, руны и приёмы идут подряд
const SET := 5
const W := 146.0
const GAP := 6.0

static var back := -1     # настройки открыты из окна: куда вернуться; -1 — не из окна


static func box(i: int) -> Rect2:
	var x := 640.0 - (NAMES.size() * (W + GAP) - GAP) * 0.5
	return Rect2(x + i * (W + GAP), 4.0, W, 34.0)


# какая вкладка открыта; -1 — окна нет или это другое окно (сундук, верстак, пауза)
static func current(g) -> int:
	match g.pause.open:
		"inv": return INV
		"map": return MAP if g.convoy.here == "" else -1      # выбор, куда ехать с обозом, — отдельное дело
		"tree": return TREE + load("res://station.gd").tab
		"pause": return SET if back >= 0 and g.menu.page == "set" else -1
	return -1


# отсюда карта что-то делает: ставит метку, ведёт на дело; иначе на неё только смотрят
static func map_live(g) -> bool:
	if g.mode == "lair":
		return g.Stead.near.get("kind", "") == "exit"
	var h = g.hero
	return g.mode == "play" and h.pick == null and not h.dead and (load("res://deep_map.gd").here(g) or g.Under.on(g) or g.town != null and g.streets.place == "street")


static func go(g, to: int) -> void:
	var bag = g.pause
	var now := current(g)
	if to == now:
		return
	if now == SET:
		g.menu.closed = Callable()
		g.menu.close()
	back = -1
	bag._pause_level = 0.0
	bag.Carry.held = {}
	bag.open = ""
	match to:
		INV:
			bag.toggle("inv")
		MAP:
			var live := map_live(g)
			bag.open_map(g)
			bag.map_look = not live
		SET:
			back = now if now >= 0 else INV
			bag.open = "pause"
			bag._pause_level = 1.0
			bag.sel = 1
			g.menu.settings()
		_:
			var Station = load("res://station.gd")
			Station.show(g, to - TREE)


# вкладки мышью, цифрами и M; true — этот кадр ушёл на переход
static func input(g, click: bool, mouse: Vector2) -> bool:
	var now := current(g)
	if now < 0 or now == SET and g.menu.catch != "":
		return false
	var to := -1
	var num: int = g.inp.get("num", 0)
	if num >= 1 and num <= NAMES.size():
		to = num - 1
		g.inp["num"] = 0
	elif now != MAP and now != SET and g.inp.get("map", false):
		to = MAP
	elif click:
		for i in NAMES.size():
			if box(i).has_point(mouse):
				to = i
	if to < 0:
		return false
	if to != now:
		go(g, to)
		g._sfx("ui_move", null, -8.0)
	return true


static func draw(bag, g, c) -> void:
	var now := current(g)
	if now < 0:
		return
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
	c.draw_rect(Rect2(0, 0, 1280, 41), Color(bag.INSET, 0.98))      # подписи игры не просвечивают между вкладками
	c.draw_line(Vector2(0, 41), Vector2(1280, 41), bag.COPPER, 1.0)
	for i in NAMES.size():
		var r := box(i)
		var on := i == now
		var hot := r.has_point(mouse)
		bag._inv_bevel(c, r, 9, Color("243e42") if on or hot else bag.PANEL, bag.SAND if on else (bag.GLAZE if hot else bag.STROKE))
		bag._inv_label(c, r.position + Vector2(9, 22), str(i + 1), 12, bag.SAND if on else Color("5d7576"))
		bag._inv_label(c, r.position + Vector2(0, 23), NAMES[i], 18, bag.IVORY if on else bag.MUTED, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		if on:
			bag._inv_diamond(c, Vector2(r.get_center().x, 41), 4.0, bag.SAND)
