extends RefCounted
# Своя комната: в стройке (B, раздел «Комнаты») вор растягивает мышью прямоугольник в глине, и его вырывают.
# Монет уходит меньше, чем за готовую комнату, зато нужны дерево на подпорки и глина на стены. Пол и вещи выбирает сам.
# Зажал, растянул и отпустил — или щёлкнул один угол, потом другой. ПКМ отменяет.
const TS := 48.0
const ID := "annex"
const LEAST := 4                # меньше четырёх клеток — это уже кирка
const WIDE := 12
const COINS := 2                # за клетку

static var from := Vector2i(999, 999)
static var queue: Array = []
static var beat := 0.0
static var paint := false       # вырыли: дальше выбирают пол


static func U():
	return load("res://burrow.gd")


static func on() -> bool:
	return from.x != 999


static func reset() -> void:
	from = Vector2i(999, 999)


# от угла до мыши, но не шире двенадцати
static func rect(to: Vector2i) -> Rect2i:
	var a := from if on() else to
	var by := (to - a).clamp(Vector2i.ONE * (1 - WIDE), Vector2i.ONE * (WIDE - 1))
	var b := a + by
	return Rect2i(Vector2i(mini(a.x, b.x), mini(a.y, b.y)), by.abs() + Vector2i.ONE)


static func cells(r: Rect2i) -> Array:
	var u = U()
	var out := []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if not u.open(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out


static func price(n: int) -> Dictionary:
	return {"coins": n * COINS, "wood": ceili(n / 3.0), "clay": ceili(n / 4.0)}


# "" — можно рыть, иначе почему нет
static func why(g, r: Rect2i) -> String:
	var u = U()
	var list := cells(r)
	if list.size() < LEAST:
		return "Растяни побольше"
	for c: Vector2i in list:
		if not u.RANGE.has_point(c):
			return "Дальше скала"
		if u.PIPE.has_point(c):
			return "Туннель обвалится"
	if not list.any(func(c): return u.can_dig(c)):
		return "Начни от своей стены"
	var need := price(list.size())
	return "" if g.Yard.can(g, need) else "Не хватает: " + g.Yard.lack(g, need)


# кадр стройки, когда выбрана комната
static func input(g, to: Vector2i) -> void:
	if g.inp.get("throw", false):
		if on():
			g._sfx("ui_back", null, -6.0)
		reset()
		return
	if g.inp.get("left_click", false):
		if not on():
			from = to
			g._sfx("ui_move", null, -8.0)
		else:
			build(g, rect(to))
	elif on() and not g.inp.get("attack", false) and to != from:
		if not paint:             # отпустил кнопку на другом углу
			build(g, rect(to))
	paint = on() and not g.inp.get("attack", false)      # щёлкнул и отпустил: второй угол ждёт щелчка


static func build(g, r: Rect2i) -> bool:
	reset()
	var no := why(g, r)
	if no != "":
		g._float(no, U().foot(r.get_center()) + Vector2(-60, -40), Color("ffb07a"))
		g._sfx("ui_back", null, -4.0)
		return false
	var list := cells(r)
	U().Grow.mine(r)
	g.Yard.spend(g, price(list.size()))
	# роют от своей стены вглубь
	var u = U()
	var todo := list.filter(func(c): return u.can_dig(c))
	var seen := {}
	for c in todo:
		seen[c] = true
	while not todo.is_empty():
		var c: Vector2i = todo.pop_front()
		queue.append(c)
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if c + d in list and not seen.has(c + d):
				seen[c + d] = true
				todo.append(c + d)
	g._sfx("crash", null, -6.0)
	return true


static func tick(g, dt: float) -> void:
	if queue.is_empty():
		return
	beat -= dt
	if beat > 0.0:
		return
	beat = 0.05
	var u = U()
	for i in mini(2, queue.size()):
		_cut(g, queue.pop_front())
		if i == 0:
			g._sfx("stone_hit", null, -12.0)
	u.rebuild()
	if queue.is_empty():
		for i in g.Yard.tabs().size():
			if g.Yard.tabs()[i][0] == "Полы" and g.Yard.building:
				g.Yard.tab = i          # комната готова: сразу выбираем пол
				g.Yard.pick = 0
		g._sfx("good", null, -4.0)
		g._save()


static func _cut(g, c: Vector2i) -> void:
	var u = U()
	u.cracks.erase(u.key(c))
	if g != null:
		u.unhang(g, u.key(c))
	u.lot["dug"][u.key(c)] = true
	u._spray(u.box(c).get_center(), 5)


# запись посреди работы: заплачено — значит, вырыто
static func flush() -> void:
	if queue.is_empty():
		return
	for c in queue:
		U().lot["dug"][U().key(c)] = true
	queue = []
	U().rebuild()


static func words(g) -> String:
	var n := cells(rect(g.Yard.hot)).size() if on() else 0
	if n < LEAST:
		return "Новая комната: растяни мышью от своей стены"
	return "Комната на %d: %s" % [n, ", ".join(price(n).keys().map(func(r): return "%s %d" % [g.Yard.B.RES[r], price(n)[r]]))]


static func draw(g, c: CanvasItem, to: Vector2i) -> void:
	var u = U()
	var r := rect(to)
	var ok := not on() or why(g, r) == ""
	var col := Color("9fe08a") if ok else Color("ff8a70")
	for q: Vector2i in cells(r):
		c.draw_rect(u.box(q).grow(-1.0), Color(col, 0.28))
		c.draw_rect(u.box(q).grow(-1.0), Color(col, 0.5), false, 1.0)
	var all := Rect2(u.box(r.position).position, Vector2(r.size) * TS)
	c.draw_rect(all, col, false, 3.0)
	if on():
		var s: String = "%d × %d" % [r.size.x, r.size.y] if ok else why(g, r)
		g.den._text(c, s, all.get_center() + Vector2(1, 7), 18, Color(0, 0, 0, 0.8))
		g.den._text(c, s, all.get_center() + Vector2(0, 6), 18, Color("fff4d8"))
