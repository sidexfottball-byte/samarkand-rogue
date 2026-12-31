extends RefCounted
# Холст у наковальни (31.12): игрок сам рисует оружие по точкам. Открывается со страницы частей (svoe_page.gd) или для готовой вещи.
# Лист своего размера у каждого вида (svoe_card.gd, BOX), кружок показывает, где ладонь. Обводку ставит игра.
# Кисть, ластик, заливка, пипетка, толщина, отмена и возврат (Ctrl+Z, Ctrl+Y), чистый лист и вид из частей. ПКМ всегда стирает.
# Справа сразу видно, какой вещь будет в руке. Закрыл окно, не дорисовав: рисунок ждёт до конца игры.
const S := preload("res://svoe.gd")
const Card := preload("res://svoe_card.gd")
const Pix := preload("res://pix.gd")
const AREA := Rect2(112, 122, 832, 392)
const VIEW := Rect2(960, 306, 208, 226)
const CLEAN := Rect2(112, 600, 176, 44)
const PARTS := Rect2(298, 600, 176, 44)
const BACK := Rect2(960, 600, 92, 44)
const DONE := Rect2(1062, 600, 106, 44)
const TOOLS := {"pen": [Rect2(960, 122, 100, 38), "Кисть"], "rub": [Rect2(1068, 122, 100, 38), "Ластик"], "fill": [Rect2(960, 166, 100, 38), "Заливка"], "pick": [Rect2(1068, 166, 100, 38), "Пипетка"],
	"undo": [Rect2(960, 256, 100, 38), "Отмена"], "redo": [Rect2(1068, 256, 100, 38), "Вернуть"]}
const TIPS := {"pen": "Кисть: веди мышью. ПКМ стирает", "rub": "Ластик: убирает точки", "fill": "Заливка: красит всё одного цвета, что соприкасается", "pick": "Пипетка: берёт цвет с рисунка", "undo": "Отмена: шаг назад, Ctrl+Z", "redo": "Вернуть: шаг вперёд, Ctrl+Y"}
const STEPS := 60

static var on := false
static var base := "sword"           # чей лист
static var im: Image                 # рисунок без обводки
static var plain: Image              # вид из частей: с него начинают, он же бледно под чистым листом
static var tool := "pen"
static var wide := 1
static var ink := Color("c23a34")
static var past: Array = []
static var next: Array = []
static var _last := Vector2i(-1, -1)
static var _stroke := false
static var _tex: ImageTexture        # холст с обводкой
static var _ghost: ImageTexture
static var _show: Image              # вещь для примерки в руке
static var _turn := 0                # номер примерки: картинки поворотов запоминаются по нему


static func palette() -> Array:
	var out := []
	for h: String in S.DYES.slice(1):
		var c := Color(h)
		out.append_array([c.lerp(Color("1c1238"), 0.45), c, c.lerp(Color("fff6dc"), 0.45)])
	for q in [S.RAMP["copper"], S.RAMP[""], [S.GOLD[1], S.GOLD[2], S.GOLD[3]]]:
		out.append_array(q.map(func(h): return Color(h)))
	return out


static func swatch(i: int) -> Rect2:
	return Rect2(112 + (i % 26) * 32.0, 526 + i / 26 * 34.0, 28, 28)


static func size_box(i: int) -> Rect2:
	return Rect2(960 + i * 72.0, 210, 64, 36)


# from — с чего начать; parts — вид из частей
static func open(k: String, from: Image, parts: Image) -> void:
	on = true
	base = k
	plain = whole(parts)
	im = whole(from)
	past = []
	next = []
	_stroke = false
	_fresh(true)


# вещь на лист своего вида
static func whole(from: Image) -> Image:
	var b: Vector2i = Card.BOX[base]
	var out := Image.create(b.x, b.y, false, Image.FORMAT_RGBA8)
	out.blit_rect(from, Rect2i(Vector2i.ZERO, from.get_size()), Vector2i.ZERO)
	return out


static func _fresh(hand: bool) -> void:
	_tex = ImageTexture.create_from_image(S._ink(im))
	_ghost = ImageTexture.create_from_image(plain)
	if hand:
		_show = Card.trim(im) if im.get_used_rect().size.x > 0 else null
		_turn += 1


static func zoom() -> int:
	var b: Vector2i = Card.BOX[base]
	return int(minf(AREA.size.x / b.x, AREA.size.y / b.y))


static func sheet() -> Rect2:
	var sz := Vector2(Card.BOX[base]) * zoom()
	return Rect2((AREA.get_center() - sz * 0.5).round(), sz)


static func cell(p: Vector2) -> Vector2i:
	return Vector2i(((p - sheet().position) / zoom()).floor())


# край листа пуст: там встанет обводка
static func inside(c: Vector2i) -> bool:
	return c.x >= 1 and c.y >= 1 and c.x < im.get_width() - 1 and c.y < im.get_height() - 1


# ---------- рисование игрока ----------

static func _mark() -> void:
	past.append(im.duplicate())
	if past.size() > STEPS:
		past.pop_front()
	next = []


static func _dot(c: Vector2i, col: Color) -> void:
	for y in wide:
		for x in wide:
			var q := c + Vector2i(x - (wide - 1) / 2, y - (wide - 1) / 2)
			if inside(q):
				im.set_pixelv(q, col)


static func _line(a: Vector2i, b: Vector2i, col: Color) -> void:
	var n := maxi(absi(a.x - b.x), absi(a.y - b.y))
	for i in n + 1:
		_dot(Vector2i((Vector2(a).lerp(Vector2(b), float(i) / maxi(1, n))).round()), col)


static func _flood(c: Vector2i, col: Color) -> void:
	var was := im.get_pixelv(c)
	if was == col:
		return
	var todo := [c]
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back()
		if not inside(q) or im.get_pixelv(q) != was:
			continue
		im.set_pixelv(q, col)
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			todo.append(q + d)


static func step(back: bool) -> void:
	var a := past if back else next
	var b := next if back else past
	if a.is_empty() or _stroke:
		return
	b.append(im.duplicate())
	im = a.pop_back()
	_fresh(true)


# кадр. Вернёт "" — рисует дальше, "back" или "done"
static func frame(g, mouse: Vector2, ev: Dictionary) -> String:
	var c := cell(mouse)
	var rub: bool = ev.get("rhold", false) or ev.get("right", false)
	var down: bool = ev.get("hold", false) or ev.get("press", false) or rub
	if _stroke:
		if down:
			if c != _last:
				_line(_last, c, Color(0, 0, 0, 0) if rub or tool == "rub" else ink)
				_last = c
				_fresh(false)
		else:
			_stroke = false
			_fresh(true)
		return ""
	if not (ev.get("press", false) or ev.get("right", false)):
		return ""
	if sheet().has_point(mouse):
		if not rub and tool == "pick":
			if im.get_pixelv(c).a > 0.5:
				ink = im.get_pixelv(c)
				tool = "pen"
				g._sfx("ui_move", null, -8.0)
			return ""
		_mark()
		if not rub and tool == "fill":
			if inside(c):
				_flood(c, ink)
			_fresh(true)
			g._sfx("rustle", null, -10.0)
			return ""
		_stroke = true
		_last = c
		_dot(c, Color(0, 0, 0, 0) if rub or tool == "rub" else ink)
		_fresh(false)
		return ""
	if not ev.get("press", false):
		return ""
	var all := palette()
	for i in all.size():
		if swatch(i).grow(2).has_point(mouse):
			ink = all[i]
			if tool in ["rub", "pick"]:
				tool = "pen"
			g._sfx("ui_move", null, -12.0)
			return ""
	for t: String in TOOLS:
		if TOOLS[t][0].has_point(mouse):
			if t in ["undo", "redo"]:
				step(t == "undo")
			else:
				tool = t
			g._sfx("ui_move", null, -10.0)
	for i in 3:
		if size_box(i).has_point(mouse):
			wide = i + 1
			g._sfx("ui_move", null, -10.0)
	if CLEAN.has_point(mouse) or PARTS.has_point(mouse):
		_mark()
		if CLEAN.has_point(mouse):
			im.fill(Color(0, 0, 0, 0))
		else:
			im = plain.duplicate()
		_fresh(true)
		g._sfx("rustle", null, -6.0)
	if BACK.has_point(mouse):
		return "back"
	return "done" if DONE.has_point(mouse) else ""


# ---------- рисунок ----------

static func draw(page, bag, g, c: CanvasItem, mouse: Vector2) -> void:
	var b := sheet()
	var z := zoom()
	bag._inv_bevel(c, b.grow(6), 5, bag.INSET, bag.STROKE)
	# клетка в шахматку: видно, где пусто
	c.draw_rect(b, Color("22343a"))
	for y in im.get_height():
		for x in range(y % 2, im.get_width(), 2):
			c.draw_rect(Rect2(b.position + Vector2(x, y) * z, Vector2(z, z)), Color("1c2c32"))
	c.draw_texture_rect(_ghost, b, false, Color(1, 1, 1, 0.13))
	c.draw_texture_rect(_tex, b, false)
	var hand := b.position + (Vector2(S.hold(base), S._axis(im.get_height())) + Vector2(0.5, 0.5)) * z
	c.draw_arc(hand, z * 2.6, 0, TAU, 32, Color("20150f"), 4.0)
	c.draw_arc(hand, z * 2.6, 0, TAU, 32, Color("ffe6a0"), 2.0)
	bag._inv_label(c, hand + Vector2(-40, z * 2.6 + 17), "ладонь", 13, Color("ffe6a0"), 80.0, HORIZONTAL_ALIGNMENT_CENTER)
	if b.has_point(mouse):
		var at := cell(mouse) - Vector2i.ONE * ((wide - 1) / 2)
		var n := wide if tool in ["pen", "rub"] else 1
		if tool == "fill" or tool == "pick":
			at = cell(mouse)
		c.draw_rect(Rect2(b.position + Vector2(at) * z, Vector2(n, n) * z), Color.BLACK, false, 3.0)
		c.draw_rect(Rect2(b.position + Vector2(at) * z, Vector2(n, n) * z), Color.WHITE if tool != "pen" else ink.lightened(0.3), false, 1.5)
	# краски
	var all := palette()
	for i in all.size():
		var s := swatch(i)
		if s.has_point(mouse) or all[i].is_equal_approx(ink):
			c.draw_rect(s.grow(3), bag.IVORY if all[i].is_equal_approx(ink) else bag.STROKE, false, 2.0)
		c.draw_rect(s, all[i])
	# инструменты
	var tip := ""
	for t: String in TOOLS:
		var r: Rect2 = TOOLS[t][0]
		var dead: bool = t == "undo" and past.is_empty() or t == "redo" and next.is_empty()
		_tile(bag, c, r, TOOLS[t][1], tool == t, r.has_point(mouse), dead)
		if r.has_point(mouse):
			tip = TIPS[t]
	for i in 3:
		var r := size_box(i)
		_tile(bag, c, r, "", wide == i + 1, r.has_point(mouse), false)
		var k := 5.0 + i * 5.0
		c.draw_rect(Rect2(r.get_center() - Vector2(k, k) * 0.5, Vector2(k, k)), ink)
	# примерка крупнее, чем в игре: в руке и на замахе
	bag._inv_bevel(c, VIEW, 6, bag.INSET, bag.STROKE)
	bag._inv_label(c, VIEW.position + Vector2(0, 20), "В руке", 14, bag.MUTED, VIEW.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	const BIG := 1.5
	c.draw_set_transform(VIEW.position, 0.0, Vector2(BIG, BIG))
	var foot := Vector2(38, 138)
	Pix.shadow(c, foot, 24.0, 0.7)
	var style: String = g._hero_style()
	g._spr_rig_on(c, style, 0.0, "idle", 0, foot)
	if _show != null:
		var id := "try:%d:" % _turn
		var palm: Vector2 = g._hand(style, "idle", 0, 0.0, foot)
		S.turned_im(c, _show, id, base, palm, 0.12)
		Pix.fist(c, palm, Color("e6a16c"))
		S.turned_im(c, _show, id, base, Vector2(100, 82), -1.25)
	c.draw_set_transform(Vector2.ZERO)
	var b2 = page.B()
	var line: String = b2.note if b2.note_t > 0.0 else (tip if tip != "" else "ЛКМ рисует, ПКМ стирает. Удар от рисунка не меняется.")
	bag._inv_label(c, Vector2(490, 628), line, 15, bag.GLAZE, 455.0)
	page._button(bag, c, CLEAN, "Чистый лист", mouse)
	page._button(bag, c, PARTS, "Вид из частей", mouse)
	page._button(bag, c, BACK, "Назад", mouse)
	page._button(bag, c, DONE, "Готово", mouse, true)


static func _tile(bag, c: CanvasItem, r: Rect2, text: String, chosen: bool, over: bool, dead: bool) -> void:
	bag._inv_bevel(c, r, 5, Color("2f5250") if chosen else (Color("243e42") if over and not dead else bag.SLOT), bag.SAND if chosen else (bag.GLAZE if over and not dead else bag.STROKE))
	if text != "":
		bag._inv_label(c, r.position + Vector2(0, 25), text, 15, Color(bag.MUTED, 0.45) if dead else (bag.IVORY if chosen or over else bag.MUTED), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
