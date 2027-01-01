extends RefCounted
# Подсказки при первом открытии окна: что это, зачем и куда щёлкнуть. Рамка не уходит, пока это не сделано.
# Прилавок лавки, касса, верстак, наковальня, горн, навыки и приёмы. Сделанное помнит сохранение: g.story["guides"].
# Работают и в старых сохранениях. Проверка: tools/guides_test.gd
const Frame := preload("res://frame.gd")
const Bench := preload("res://bench.gd")
const Counter := preload("res://counter.gd")
const Coffer := preload("res://coffer.gd")
const Shop := preload("res://shop.gd")
const Station := preload("res://station.gd")
const Skills := preload("res://skills.gd")
const Moves := preload("res://moves.gd")

const GOLD := Color("ffcf4a")
const CRAFT := {
	"bench": "ВЕРСТАК. Из дерева и камня здесь делают оружие, мебель и вещи для дома.",
	"anvil": "НАКОВАЛЬНЯ. Здесь куют оружие и броню и закаляют своё.",
	"horn": "ГОРН. Руду плавят в слитки для наковальни, чинят и точат."}

static var force := false        # для проверки
static var t := 0.0
static var closing := false      # прилавок настроен, осталось закрыть окно


static func wanted(g) -> bool:
	return force or not g.scn and not g.autotest


static func done(g, key: String) -> bool:
	return g.story.get("guides") is Dictionary and g.story["guides"].get(key, false)


static func did(g, key: String) -> void:
	if not wanted(g) or done(g, key):
		return
	if not g.story.get("guides") is Dictionary:
		g.story["guides"] = {}
	g.story["guides"][key] = true
	g._save()


static func tick(g, dt: float) -> void:
	t += dt
	if closing and g.pause.open != "box":
		closing = false
		did(g, "shop")


# что сейчас подсказать в открытом окне: {text, rect?, at?, wide?} или пусто. at и wide — пустое место в этом окне
static func hint(g) -> Dictionary:
	if not wanted(g):
		return {}
	match g.pause.open:
		"craft":
			var h := _craft(g)
			if not h.is_empty():
				h.merge({"at": Vector2(500, 552), "wide": 660.0})
			return h
		"box":
			var h := _shop(g) if Coffer.shop else {}
			if h.has("rect"):
				var r: Rect2 = h["rect"]
				h.merge({"wide": 222.0, "at": Vector2(1026, 100) if r == Counter.CROSS else (Vector2(404, 150) if r.end.x < 420.0 else Vector2(1026, r.position.y - 20.0))})
			return h
		"tree":
			var h := _skills(g)
			if not h.is_empty():
				h.merge({"at": Vector2(190, 668), "wide": 900.0} if Station.tab == 0 else {"at": Vector2(280, 440), "wide": 430.0})
			return h
	return {}


static func _craft(g) -> Dictionary:
	var kind: String = Bench.kind
	var want: String = g.Lesson.want(g, kind)      # на уроке нужен один рецепт, хоть окно и знакомо
	if not CRAFT.has(kind) or want == "" and done(g, "craft:" + kind) or kind == "bench" and (g.Chapter.now(g) == "craft" or g.Chapter.Lair.now(g) == "craft"):
		return {}
	var why: String = CRAFT[kind] if want == "" else g.Lesson.words(g)
	var made: Dictionary = Bench.made(g)
	if not made.is_empty() and Bench.why(g, made) == "" and _wanted(want, made):
		var act: String = {"bench": "Щёлкни по готовой вещи — она твоя.", "anvil": "Щёлкни здесь — и за молот: мехи, удары в такт, вода.", "horn": "Щёлкни здесь — пойдёт плавка."}[kind]
		return {"text": why + "\n" + act, "rect": Bench.OUT}
	var list: Array = Bench.recipes(g)
	for i in list.size():
		if _wanted(want, list[i]) and Bench._enough(g, list[i]) and Bench.why(g, list[i]) == "":
			if i >= Bench.top and i < Bench.top + Bench.ROWS:
				return {"text": why + "\nЩёлкни рецепт с зелёной точкой: материал ляжет в клетки сам.", "rect": Bench.row_box(i - Bench.top)}
			return {"text": why + "\nКрути колесо: ищи рецепт с зелёной точкой.", "rect": Bench.BOOK}
	return {"text": why + "\nПока не из чего. Щёлкни по рецепту — увидишь, что принести."}


static func _wanted(want: String, r: Dictionary) -> bool:
	var key := String(r.get("key", ""))
	return want == "" or key == want or want == "+" and key.begins_with("+")


static func _shop(g) -> Dictionary:
	var lot: Dictionary = Coffer.lot
	if done(g, "shop") or lot.is_empty() or not lot in g.Yard.own(g):
		return {}
	if Shop.shown(lot).is_empty():
		var head := "ЛАВКА. Только здесь добыча превращается в монеты.\n"
		if not Counter.left(g, lot, Counter.tab).is_empty():
			return {"text": head + "Щёлкни по товару слева: он ляжет на витрину.", "rect": Counter.cell_box(0)}
		if not Counter.left(g, lot, 1 - Counter.tab).is_empty():
			return {"text": head + "Товар лежит на этой вкладке — открой её.", "rect": Counter.TABS[1 - Counter.tab]}
		return {"text": head + "Выставить пока нечего: принеси добычу в сумке и открой прилавок снова."}
	if not done(g, "price"):
		var seats: Array = Counter.seats(lot)
		for i in seats.size():
			if Shop.on(lot, seats[i]) != "":
				var k: int = i % Counter.PAGE
				return {"text": "Это цена. Нажми − или +.\nДёшево — берут быстро. Дорого — реже, зато больше монет.", "rect": Counter.key(lot, k, 0).merge(Counter.key(lot, k, 1))}
	closing = true
	return {"text": "Готово! Закрой окно крестиком. Пока ты в лавке, придут покупатели, а деньги лягут в кассу.", "rect": Counter.CROSS}


static func _skills(g) -> Dictionary:
	if Station.tab == 0 and not done(g, "skill"):
		for u in Skills.LIST:
			if Skills.why(g, u["id"]) == "":
				return {"text": "НАВЫКИ остаются навсегда: вор, боец, ловкач.\nЩёлкни по этому, чтобы выучить.", "rect": Skills.box(u)}
		return {"text": "НАВЫКИ остаются навсегда. Очки дают за новый уровень: кради, дерись, выполняй задания."}
	if Station.tab == 2 and not done(g, "move"):
		return {"text": "ПРИЁМЫ даются за уровни, покупать не надо.\nЩёлкни любой: покажут, какие кнопки жать."}
	return {}


# касса своей лавки, в которой впервые лежат деньги: её вещь на земле или null
static func till(g) -> Variant:
	if not wanted(g) or done(g, "till") or g.mode != "play":      # внутри своей лавки g.town пуст: это нормально
		return null
	var lot: Dictionary = g.Yard.here(g)
	if lot.is_empty() or not lot in g.Yard.own(g) or int(lot["shop"]["till"]) <= 0:
		return null
	for p in g.props:
		var k: String = str(p.get("block", ""))
		if lot["blocks"].has(k) and lot["blocks"][k][0] == "till":
			return p
	return null


# ---------- вид ----------

# кольцо у кассы (в мире)
static func mark(g, c: CanvasItem) -> void:
	var p = till(g)
	if p == null or g.pause.open != "" or g.Talk.on != null:
		return
	var at: Vector2 = p["pos"]
	var beat := 0.5 + 0.5 * sin(t * 5.0)
	c.draw_set_transform(at + Vector2(0, -6), 0.0, Vector2(1.0, 0.55))
	c.draw_arc(Vector2.ZERO, 30.0 + 5.0 * beat, 0.0, TAU, 32, Color(0.07, 0.05, 0.05, 0.8), 7.0)
	c.draw_arc(Vector2.ZERO, 30.0 + 5.0 * beat, 0.0, TAU, 32, GOLD, 3.5)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var f := ThemeDB.fallback_font
	var words := "КАССА: забери деньги, E"
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 18.0
	var r := Rect2(at.x - w / 2.0, at.y - 104.0 - 5.0 * beat, w, 26)
	c.draw_rect(r.grow(3), Color(0.07, 0.05, 0.05, 0.9))
	c.draw_rect(r, Color("f4ead0"))
	c.draw_string(f, Vector2(r.position.x, r.position.y + 18), words, HORIZONTAL_ALIGNMENT_CENTER, w, 15, Color("20192c"))


static func draw(g, c: CanvasItem) -> void:
	var h := hint(g)
	if h.is_empty():
		return
	var f := ThemeDB.fallback_font
	var wide: float = h.get("wide", 430.0)
	var size := f.get_multiline_string_size(h["text"], HORIZONTAL_ALIGNMENT_CENTER, wide - 28.0, 16, 6)
	var box := Rect2(640 - wide / 2.0, 6, wide, size.y + 20)
	if h.has("rect"):
		var r: Rect2 = h["rect"]
		var beat := 0.5 + 0.5 * sin(t * 5.0)
		c.draw_rect(r.grow(4.0 + 4.0 * beat), Color(0.07, 0.05, 0.05, 0.85), false, 7.0)
		c.draw_rect(r.grow(4.0 + 4.0 * beat), GOLD, false, 4.0)
	if h.has("at"):
		box.position = h["at"]
		box.position.y = minf(box.position.y, 716.0 - box.size.y)
	Frame.panel(c, box, 1.0, false)
	c.draw_multiline_string(f, Vector2(box.position.x + 14, box.position.y + 10 + f.get_ascent(16)), h["text"], HORIZONTAL_ALIGNMENT_CENTER, wide - 28.0, 16, 6, Color("fff1cf"))
