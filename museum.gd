extends RefCounted
# Коллекция дома: редкую добычу не продают сразу, а ставят на полки комнаты трофеев.
# Донёс редкость домой — она ждёт на своей полке: E выставить, ПКМ продать за полную цену.
# За каждую выставленную вещь гости каждое утро оставляют монеты. Пока комната трофеев закрыта, редкости уходят в деньги, как раньше.
const Pix := preload("res://pix.gd")

# вещь, имя, картинка, где искать. star_* лежат в ларе каравана, остальное — главная добыча места
const ITEMS := [
	["star_vase", "Императорская ваза", "star_vase", "ларь каравана из Китая"],
	["registan", "Астролябия Улугбека", "astro", "Регистан"],
	["star_ruby", "Рубин Бадахшана", "star_ruby", "ларь каравана из Индии"],
	["gur", "Нефритовая чаша", "cup", "Гур-Эмир"],
	["star_rug", "Ковёр падишаха", "star_rug", "ларь каравана из Бухары"],
	["observatory", "Чертежи Улугбека", "chertej", "Обсерватория"],
	["star_dagger", "Кинжал шаха", "star_dagger", "ларь каравана из Персии"],
	["bibi", "Шкатулка зодчего", "box", "Биби-Ханым"],
	["star_fur", "Горностаевая мантия", "star_fur", "ларь каравана с Севера"],
	["bazaar", "Золотой ключ менялы", "key", "Базар"],
	["star_pearl", "Жемчужина Бахрейна", "star_pearl", "ларь каравана из Аравии"],
	["palace", "Перстень Зулмат-бека", "ring", "Дворец эмира"],
]
const GUESTS := 5                  # монет за вещь каждое утро
const DAYS := 3                    # больше чем за столько дней не копится
enum {EMPTY, WAITS, SHOWN}
const LEFT := 1360.0
const STEP := 27.6

var state := {}                    # вещь -> WAITS или SHOWN
var paid_day := 0
var got: Array = []                # главная добыча, взятая своими руками в этот выход
var fresh: Array = []              # что принёс в этот раз: для итога
var worth := 0                     # и сколько оно стоит: награда за голову растёт и от этого


func data() -> Dictionary:
	return {"state": state, "day": paid_day}


func restore(d) -> void:
	state = {}
	paid_day = 0
	fresh = []
	worth = 0
	if not d is Dictionary:
		return
	paid_day = int(d.get("day", 0))
	var s = d.get("state", {})
	if s is Dictionary:
		for it in ITEMS:
			var v := int(s.get(it[0], EMPTY))
			if v in [WAITS, SHOWN]:
				state[it[0]] = v


func shown() -> int:
	return state.values().count(SHOWN)


static func price(g, id: String) -> int:
	return int(g.GOODS[id]["value"]) if g.GOODS.has(id) else int(g.GOAL_VALUE[id])


# перед сдачей добычи: редкости, которых ещё нет, откладываются на полку и в деньги не идут
func keep(g) -> void:
	fresh = []
	worth = 0
	if g.foreign or not ("trophy" in g.rooms_open or g.Stead.has(g, "trophy")):
		return
	for it in ITEMS:
		var id: String = it[0]
		if state.get(id, EMPTY) != EMPTY:
			continue
		if g.GOODS.has(id):
			for i in g.hero.bag.size():
				if g.hero.bag[i]["id"] == id:
					g.hero.bag.remove_at(i)
					_put(g, it)
					break
		elif id in got and g.trophies >= price(g, id):
			g.trophies -= price(g, id)
			got.erase(id)
			_put(g, it)


func _put(g, it: Array) -> void:
	state[it[0]] = WAITS
	fresh.append(it[1])
	worth += price(g, it[0])


# утро: гости заходили смотреть
func morning(g) -> void:
	if g.foreign:
		return
	var n := shown()
	if paid_day == 0 or n == 0:
		paid_day = g.day_n
		return
	var days := mini(DAYS, g.day_n - paid_day)
	if days <= 0:
		return
	paid_day = g.day_n
	var sum := mini(n * GUESTS * days, maxi(0, g._bank_cap() - g.bank))
	if sum > 0:
		g.bank += sum
		g._lair_say("Гости смотрели твою коллекцию и оставили %d." % sum)
		g._save()


# ---------- полки ----------

static func at(k: int) -> Vector2:
	return Vector2(LEFT + k * STEP, 116.0)


func objects(g, out: Array) -> void:
	if not "trophy" in g.rooms_open:
		return
	for k in ITEMS.size():
		var o := item(g, ITEMS[k], at(k))
		o["k"] = k
		out.append(o)


# одна вещь на полке: в логове или на своём участке
func item(g, it: Array, spot: Vector2) -> Dictionary:
	var id: String = it[0]
	var st: int = state.get(id, EMPTY)
	var o := {"kind": "exhibit", "id": id, "pos": spot, "r": 44.0, "st": st}
	if st == EMPTY:
		o["verb"] = "полка: " + String(it[1])
		o["info"] = "ищи здесь: " + String(it[3])
		o["act"] = func(): return true
	elif st == WAITS:
		o["verb"] = "выставить: " + String(it[1])
		o["info"] = "гости будут платить %d каждое утро" % GUESTS
		o["act"] = func(): return _show(g, id)
		o["done"] = "Коллекция: %d из %d" % [shown() + 1, ITEMS.size()]
		o["alt"] = "продать за %d" % price(g, id)
		o["alt_act"] = func(): return _sell(g, id)
	else:
		o["verb"] = "снять с полки: " + String(it[1])
		o["info"] = "в коллекции %d из %d, гости платят %d в день" % [shown(), ITEMS.size(), shown() * GUESTS]
		o["act"] = func():
			state[id] = WAITS
			g._save()
			return true
	return o


func _show(g, id: String) -> bool:
	if shown() == 0:
		paid_day = g.day_n
	state[id] = SHOWN
	g._sfx("good" if shown() == ITEMS.size() else "ui_ok", null, 0.0)
	if shown() == ITEMS.size():
		g._lair_say("Коллекция собрана целиком! Такой нет и у эмира.")
	g._save()
	return true


func _sell(g, id: String) -> bool:
	state.erase(id)
	var sum := price(g, id)
	g.bank += mini(sum, maxi(0, g._bank_cap() - g.bank))
	g._sfx("coins", null, 0.0)
	g.den.pop("+%d" % sum, g.den.pos + Vector2(0, -110))
	g._save()
	return true


# полки в два яруса на северной стене: вещи стоят через одну, верхняя и нижняя
func draw(_g, c: CanvasItem) -> void:
	# шкаф: тёмная задняя стенка, рама и резной верх
	c.draw_rect(Rect2(1340, 2, 344, 98), Color("20130c"))
	c.draw_rect(Rect2(1344, 5, 336, 92), Color("4a2c1c"))
	for x in range(1344, 1680, 24):
		c.draw_rect(Rect2(x, 5, 1.5, 92), Color("3a2115"))
	c.draw_rect(Rect2(1340, 2, 344, 4), Color("c98a4c"))
	for x in [1340.0, 1680.0]:
		c.draw_rect(Rect2(x, 2, 4, 98), Color("9a6236"))
	for y in [44.0, 88.0]:
		c.draw_rect(Rect2(1346, y, 332, 9), Color("20130c"))
		c.draw_rect(Rect2(1348, y, 328, 5), Color("a9713f"))
		c.draw_rect(Rect2(1348, y, 328, 1.5), Color("e0b070"))
		for x in [1356.0, 1510.0, 1664.0]:
			c.draw_rect(Rect2(x, y + 6, 5, 9), Color("5a3418"))


func draw_item(g, c: CanvasItem, o: Dictionary, near: bool) -> void:
	var k: int = o["k"]
	var foot := Vector2(at(k).x, 44.0 if k % 2 == 0 else 88.0)
	if near:
		c.draw_rect(Rect2(foot.x - 21, foot.y + 6, 42, 3), Color("ffe08a"))
	draw_piece(g, c, ITEMS[k][2], foot, o["st"], 1.0, k)


# сама вещь; k меньше единицы — уменьшена для полки на участке
func draw_piece(g, c: CanvasItem, spr: String, foot: Vector2, st: int, big := 1.0, k := 0) -> void:
	if big != 1.0:
		c.draw_set_transform(foot, 0.0, Vector2(big, big))
		foot = Vector2.ZERO
	_piece(g, c, spr, foot, st, k)
	if big != 1.0:
		c.draw_set_transform(Vector2.ZERO)


func _piece(g, c: CanvasItem, spr: String, foot: Vector2, st: int, k: int) -> void:
	var tone := Color.WHITE
	if st == EMPTY:
		tone = Color(0.05, 0.03, 0.08, 0.5)
	elif st == WAITS:
		tone = Color(1, 1, 1, 0.45 + 0.15 * sin(g.time * 4.0))
	else:
		c.draw_circle(foot + Vector2(0, -16), 21.0, Color(1, 0.85, 0.45, 0.10 + 0.04 * sin(g.time * 2.0 + k)))
	match spr:
		"astro":
			var a := foot + Vector2(0, -17)
			c.draw_circle(a, 15.0, Color(Color("7a4a14") * tone, tone.a))
			c.draw_circle(a, 13.0, Color(Color("eab83c") * tone, tone.a))
			c.draw_arc(a, 9.0, 0.0, TAU, 20, Color(Color("8a5a1c") * tone, tone.a), 2.0)
			c.draw_line(a + Vector2(-9, 7), a + Vector2(9, -7), Color(Color("fff0b0") * tone, tone.a), 2.0)
			c.draw_circle(a, 2.5, Color(Color("7a4a14") * tone, tone.a))
		"cup":
			var pts := PackedVector2Array([foot + Vector2(-15, -26), foot + Vector2(15, -26), foot + Vector2(10, -11), foot + Vector2(4, -7), foot + Vector2(8, 0), foot + Vector2(-8, 0), foot + Vector2(-4, -7), foot + Vector2(-10, -11)])
			c.draw_colored_polygon(pts, Color(Color("2f7a52") * tone, tone.a))
			c.draw_rect(Rect2(foot + Vector2(-15, -28), Vector2(30, 4)), Color(Color("9fe0b4") * tone, tone.a))
			c.draw_line(foot + Vector2(-10, -21), foot + Vector2(-7, -12), Color(Color("7ed0a0") * tone, tone.a), 2.0)
		"box":
			c.draw_rect(Rect2(foot + Vector2(-17, -22), Vector2(34, 22)), Color(Color("3a2014") * tone, tone.a))
			c.draw_rect(Rect2(foot + Vector2(-15, -20), Vector2(30, 7)), Color(Color("b8743a") * tone, tone.a))
			c.draw_rect(Rect2(foot + Vector2(-15, -11), Vector2(30, 9)), Color(Color("8a4e26") * tone, tone.a))
			for x in [-12, -4, 4]:
				c.draw_rect(Rect2(foot + Vector2(x, -9), Vector2(7, 4)), Color(Color("2fb0a8") * tone, tone.a))
			c.draw_rect(Rect2(foot + Vector2(-3, -14), Vector2(6, 6)), Color(Color("f2c84a") * tone, tone.a))
		"key":
			var a := foot + Vector2(-8, -16)
			c.draw_arc(a, 7.0, 0.0, TAU, 16, Color(Color("f4d03f") * tone, tone.a), 4.0)
			c.draw_rect(Rect2(a + Vector2(7, -2), Vector2(18, 4)), Color(Color("f4d03f") * tone, tone.a))
			for x in [17, 22]:
				c.draw_rect(Rect2(a + Vector2(x, 2), Vector2(3, 6)), Color(Color("d8a52c") * tone, tone.a))
		_:
			Pix.spr(c, spr, foot, 2, 0, false, tone)
