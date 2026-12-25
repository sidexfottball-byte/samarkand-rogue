extends RefCounted
# Блюда с пользой: у каждого своя. В силе одно блюдо, последнее съеденное; значок и сколько осталось видны у монет.
# Купить: повара на Базаре и в махалле, чайхана. Сварить: казан и тандыр в логове (den.RECIPES). Рисунки здесь же.
# Новое блюдо: строка в MEALS, в GOODS (game.gd), рецепт в den.gd и рисунок в art().
const F := preload("res://fine.gd")
const MEALS := {
	"plov": {"t": 240.0, "use": "сытость долго не тает"},
	"shurpa": {"t": 0.0, "use": "лечит три сердца"},
	"lagman": {"t": 100.0, "use": "бегаешь быстрее"},
	"manty": {"t": 180.0, "use": "первый удар не ранит"},
	"shashlik": {"t": 100.0, "use": "бьёшь сильнее"},
	"baliq": {"t": 0.0, "use": "лечит два сердца"},
	"kompot": {"t": 0.0, "use": "утоляет жажду и лечит сердце"},
	"shirguruch": {"t": 0.0, "use": "лечит два сердца и сытит"},
	"barak": {"t": 150.0, "use": "дыхание возвращается быстрее"},
	"qsamsa": {"t": 120.0, "use": "шаги тише"},
}
const PACE := 1.14
const POT := ["plov", "shurpa", "lagman", "manty", "baliq", "kompot", "shirguruch", "barak"]       # варят в казане
const OVEN := ["samsa", "qsamsa", "shashlik"]                      # пекут в тандыре
const MENU := ["shurpa", "lagman", "manty", "shashlik", "plov"]
static var on := ""
static var left := 0.0
static var smell := 0.0


static func data() -> Dictionary:
	return {"on": on, "left": left}


static func restore(d) -> void:
	on = ""
	left = 0.0
	if d is Dictionary:
		if MEALS.has(str(d.get("on", ""))):
			on = str(d["on"])
			left = clampf(float(d.get("left", 0.0)), 0.0, float(MEALS[on]["t"]))


static func has(id: String) -> bool:
	return on == id and left > 0.0


static func tick(g, dt: float) -> void:
	if left <= 0.0:
		return
	left -= dt
	if left <= 0.0:
		g._float("%s: сила прошла" % g.GOODS[on]["name"], g.hero.pos + Vector2(-70, -96), Color("cfc4b0"))
		on = ""


# свежее блюдо съедено
static func eaten(g, id: String) -> void:
	if not MEALS.has(id):
		return
	if float(MEALS[id]["t"]) > 0.0:
		on = id
		left = MEALS[id]["t"]
	g._say("%s: %s." % [g.GOODS[id]["name"], MEALS[id]["use"]], 3.5)


# плов: сытость стоит на месте
static func thrift() -> float:
	return 0.15 if has("plov") else 1.0


static func pace() -> float:
	return PACE if has("lagman") else 1.0


# самса с тыквой: шаги тише
static func hush() -> float:
	return 0.7 if has("qsamsa") else 1.0


static func power() -> int:
	return 1 if has("shashlik") else 0


# манты: первый удар вскользь
static func guard(g, dmg: int) -> bool:
	if dmg <= 0 or not has("manty"):
		return false
	left = 0.0
	on = ""
	g._float("Манты спасли", g.hero.pos + Vector2(-50, -90), Color("ffe0b0"))
	g._sfx("block", null, -4.0)
	return true


# ---------- чайхана ----------

static func price(g, id: String) -> int:
	return int(g.GOODS[id]["price"]) + 1


static func order(g, _p = null) -> void:
	if not g._clock_is_day():
		g._say("Очаг остыл. Горячее подают днём.", 3.0)
		return
	if g.Scandal.banned(g) or g.Scandal.on():
		g._say("«Тебе? После того, что было? Приходи завтра.»" if g.Scandal.banned(g) else "Чайханщику сейчас не до заказов.", 3.0)
		return
	var cook = null
	for e in g.houses.folk:
		if e.job["role"] == "host" and not e.dead and e.job["step"] != "panic":
			cook = e
	if cook == null:
		return
	if cook.pos.distance_to(g.hero.pos) > 160.0:      # повар отошёл: возвращается к очагу
		g._float("Иду, иду!", cook.pos + Vector2(-34, -110), Color("ffe0b0"))
	var opts := []
	for id in MENU:
		opts.append({"t": "%s: %s" % [g.GOODS[id]["name"], MEALS[id]["use"]], "sub": "%d монет" % price(g, id), "act": func(): return where(g, id), "off": "" if g.hero.coins >= price(g, id) else "мало монет"})
	opts.append({"t": "Спасибо, пойду", "sub": "", "act": func(): return "", "off": ""})
	g.Talk.open(g, null, "Чайханщик", "cook", "Садись, гость! Всё с огня, горячее.", opts)


# съесть за столом или унести
static func where(g, id: String) -> Dictionary:
	var full: bool = g.hero.inv.size() >= g.pause.room(g)
	return {"line": "%s! Здесь поешь или с собой?" % g.GOODS[id]["name"], "opts": [
		{"t": "Сесть и съесть здесь", "sub": "%d монет" % price(g, id), "act": func(): return serve(g, id)},
		{"t": "Завернуть с собой", "sub": "%d монет" % price(g, id), "act": func(): return serve(g, id, true), "off": "Сумка у тебя полна, брат." if full else ""},
		{"t": "Передумал", "sub": "", "act": func(): return ""}]}


static func serve(g, id: String, wrap := false) -> String:
	if g.hero.coins < price(g, id):
		return "Монет не хватает, брат."
	g._pay(price(g, id))
	g._sfx("coin", null, 0.0)
	if wrap and g.pause.store_food(g, id, false):
		g._float("+ %s" % g.GOODS[id]["name"], g.hero.pos + Vector2(-40, -90), Color("7ee0a0"))
		g.Meals.fresh(g, g.hero.inv[-1])
		return ""
	var seats: Array = g.houses.plan.seats if g.houses.on else []
	g._eat(id, false, seats[1][0] * 48.0 if seats.size() > 1 else Vector2.INF, PI - 0.25)
	return ""


# ---------- вид ----------

static func draw(g, c: CanvasItem, at: Vector2) -> void:
	if left <= 0.0:
		return
	var Pix = g.Pix
	Pix.spr(c, on, at + Vector2(0, 11), 2)
	var k: float = clampf(left / float(MEALS[on]["t"]), 0.0, 1.0)
	c.draw_rect(Rect2(at + Vector2(-17, 13), Vector2(34, 5)), Color("1a1626"))
	if left > 8.0 or fmod(g.time, 0.6) < 0.4:
		c.draw_rect(Rect2(at + Vector2(-16, 14), Vector2(roundf(32.0 * k), 3)), Color("ffcf6a"))


static func art(name: String) -> Image:
	match name:
		"shurpa": return F.rim(_shurpa())
		"lagman": return F.rim(_lagman())
		"manty": return F.rim(_manty())
		"shashlik": return F.rim(_shashlik())
		"shirguruch": return F.rim(_shirguruch())
		"barak": return F.rim(_barak())
		"kompot": return F.rim(_kompot())
		"qsamsa": return F.rim(_qsamsa())
	return null


# глиняная коса с узором по краю, 30×18; food — рисует еду сверху
static func _bowl(rim: Color, clay: Color) -> Image:
	var i := F.blank(30, 19)
	for y in range(6, 18):
		var t := (y - 6) / 11.0
		var w := 13.5 * sqrt(maxf(0.0, 1.0 - t * t * 0.86))
		for x in range(roundi(14.5 - w), roundi(14.5 + w) + 1):
			F.px(i, x, y, F.tone(clay, 0.16 - 0.36 * absf((x - 10.0) / 15.0) - t * 0.16))
	for x in range(3, 27, 4):      # ромбы по боку
		F.px(i, x, 11, rim)
		F.box(i, x - 1, 12, 3, 1, rim)
		F.px(i, x, 13, rim)
	F.box(i, 9, 17, 12, 2, F.tone(clay, -0.34))
	F.ell(i, 14.5, 6, 13.6, 4.8, Color("f3ead6"))
	F.ell(i, 14.5, 6, 12.4, 4.0, rim)
	F.ell(i, 14.5, 6.3, 11.6, 3.5, Color("5a2c1c"))
	return i


static func _shurpa() -> Image:
	var i := _bowl(Color("2b62a0"), Color("e6ddc8"))
	F.ell(i, 14.5, 6.6, 11, 3.1, Color("d98a34"))
	F.ell(i, 12.5, 6, 7, 1.8, Color("eeb050"))
	F.box(i, 7, 5, 6, 3, Color("7e4630"))         # мясо на кости
	F.box(i, 7, 5, 5, 1, Color("b87850"))
	F.box(i, 12, 4, 4, 1, Color("f3ead6"))
	F.px(i, 16, 3, Color("f3ead6")); F.px(i, 16, 5, Color("f3ead6"))
	F.ell(i, 19.5, 6.4, 2.6, 1.6, Color("f2d48a"))  # картофель
	F.box(i, 18, 5, 2, 1, Color("ffeebc"))
	F.box(i, 15, 7, 3, 2, Color("e8702a"))          # морковь
	F.px(i, 15, 7, Color("ffa45a"))
	for q: Vector2i in [Vector2i(5, 7), Vector2i(10, 8), Vector2i(22, 7), Vector2i(17, 5), Vector2i(13, 8), Vector2i(23, 5)]:
		F.px(i, q.x, q.y, Color("4f9a3a"))
	return i


# ширгуруч: молочный рис в косе, посередине лужица масла
static func _shirguruch() -> Image:
	var i := _bowl(Color("2f98a8"), Color("efe6d2"))
	F.ell(i, 14.5, 6.2, 11, 3.2, Color("f6ecd4"))
	F.ell(i, 13.6, 5.4, 8.6, 2.2, Color("fffbf0"))
	F.ell(i, 14.5, 5.6, 3.4, 1.2, Color("f2c14a"))
	F.box(i, 13, 5, 2, 1, Color("ffe694"))
	for q: Vector2i in [Vector2i(6, 6), Vector2i(9, 4), Vector2i(10, 7), Vector2i(19, 7), Vector2i(21, 5), Vector2i(23, 6), Vector2i(17, 4)]:
		F.box(i, q.x, q.y, 2, 1, Color("e2d2ac"))
	return i


# тухум-барак: плоские квадраты теста с яйцом, политые маслом
static func _barak() -> Image:
	var i := _plate()
	for q: Vector2i in [Vector2i(4, 9), Vector2i(20, 9), Vector2i(12, 11), Vector2i(8, 5), Vector2i(16, 5)]:
		F.box(i, q.x, q.y, 9, 6, Color("c8a468"))
		F.box(i, q.x, q.y, 9, 5, Color("f4e2b8"))
		F.box(i, q.x, q.y, 9, 1, Color("fff6dc"))
		F.box(i, q.x + 2, q.y + 1, 5, 3, Color("f6c94c"))
		F.box(i, q.x + 2, q.y + 1, 3, 1, Color("ffe28a"))
	for q: Vector2i in [Vector2i(7, 13), Vector2i(22, 13), Vector2i(14, 8), Vector2i(18, 12)]:
		F.px(i, q.x, q.y, Color("4f9a3a"))
	return i


# компот: расписной кувшинчик и пиала с ягодами
static func _kompot() -> Image:
	var i := F.blank(30, 24)
	F.ell(i, 9.5, 14.5, 7.6, 7.6, Color("1f6f86"))
	F.ell(i, 8.8, 13.6, 6.6, 6.4, Color("2f98a8"))
	F.ell(i, 6.8, 11.2, 2.0, 2.4, Color("9fe0e4"))
	F.box(i, 6, 3, 7, 6, Color("2a8496"))
	F.box(i, 5, 2, 9, 2, Color("6cc4cc"))
	F.box(i, 2, 14, 15, 2, Color("f0e6cc"))
	for x in range(3, 17, 3):
		F.px(i, x, 14, Color("c8482e"))
	F.line(i, Vector2(14, 5), Vector2(17, 9), 1, Color("1f6f86")); F.line(i, Vector2(17, 9), Vector2(15, 13), 1, Color("1f6f86"))
	for y in range(15, 23):
		var w := 7.0 - (y - 15) * 0.5
		for x in range(roundi(22 - w), roundi(22 + w) + 1):
			F.px(i, x, y, F.tone(Color("efe6d2"), 0.1 - 0.3 * absf(x - 20.0) / 8.0))
	F.box(i, 17, 18, 10, 1, Color("2b62a0"))
	F.ell(i, 22, 15, 7.0, 2.6, Color("fffaf0"))
	F.ell(i, 22, 15.2, 6.0, 1.9, Color("b8283c"))
	F.ell(i, 20.4, 14.8, 2.6, 0.9, Color("e0526a"))
	F.ell(i, 24, 14.6, 1.5, 1.2, Color("f0a03c"))
	F.ell(i, 19.4, 15.6, 1.2, 1.0, Color("7a1428"))
	return i


# самса с тыквой: два румяных пирожка, один надломлен
static func _qsamsa() -> Image:
	var i := _plate()
	for q: Vector2 in [Vector2(10, 8), Vector2(22, 9)]:
		for y in 11:
			var w := 1.0 + y * 0.72
			for x in range(roundi(q.x - w), roundi(q.x + w) + 1):
				F.px(i, x, int(q.y) - 6 + y, F.tone(Color("d8923c"), 0.2 - y * 0.035 - absf(x - q.x + 2.0) * 0.02))
		for k: Vector2 in [Vector2(-2, -1), Vector2(2, 0), Vector2(0, 2), Vector2(-4, 3), Vector2(4, 3)]:
			F.px(i, int(q.x + k.x), int(q.y + k.y), Color("fff0c0"))
		F.box(i, int(q.x) - 1, int(q.y) - 6, 3, 1, Color("a85a22"))
	F.box(i, 23, 9, 6, 5, Color("f08a24"))
	F.box(i, 24, 9, 4, 2, Color("ffc060"))
	F.box(i, 23, 13, 6, 1, Color("c05e14"))
	return i


static func _lagman() -> Image:
	var i := _bowl(Color("b23a35"), Color("d9b48a"))
	F.ell(i, 14.5, 6.4, 11, 3.2, Color("a8381f"))
	for k in 6:                                     # тянутая лапша петлями
		for x in range(4, 26):
			var y := 5.8 + sin(x * 0.55 + k * 1.7) * 1.6 + (k - 2.5) * 0.7
			if pow((x - 14.5) / 11.0, 2) + pow((y - 6.0) / 3.6, 2) < 1.0:
				F.px(i, x, roundi(y), Color("fbe6a8") if (x + k) % 3 else Color("e0b868"))
	F.box(i, 11, 2, 6, 3, Color("7e4630"))
	F.box(i, 11, 2, 5, 1, Color("b87850"))
	F.box(i, 17, 4, 3, 2, Color("d8301f"))           # перец
	F.px(i, 17, 4, Color("ff7a52"))
	F.box(i, 8, 4, 3, 1, Color("5aa83c"))
	F.px(i, 20, 6, Color("5aa83c")); F.px(i, 13, 7, Color("5aa83c")); F.px(i, 22, 5, Color("d8301f"))
	return i


static func _plate() -> Image:
	var i := F.blank(32, 19)
	F.ell(i, 15.5, 13.4, 15.4, 4.8, Color("1c4676"))
	F.ell(i, 15.5, 12.6, 15.4, 4.8, Color("efe9d8"))
	F.ell(i, 15.5, 12.6, 13.6, 3.9, Color("23929a"))
	F.ell(i, 15.5, 12.6, 12.2, 3.2, Color("efe9d8"))
	return i


static func _manty() -> Image:
	var i := _plate()
	for q: Vector2 in [Vector2(15.5, 5), Vector2(8, 7.5), Vector2(23, 7.5), Vector2(15.5, 10.5)]:      # сзади наперёд
		F.ell(i, q.x, q.y + 1.2, 5.4, 3.6, Color("8a5a3c"))
		F.ell(i, q.x, q.y + 0.6, 4.8, 3.2, Color("d9b283"))
		F.ell(i, q.x, q.y, 4.6, 2.8, Color("f6e2bc"))
		F.ell(i, q.x - 1.4, q.y - 0.8, 2.0, 1.1, Color("fffaea"))
		for k: int in [-2, 0, 2]:                              # защип розочкой
			F.box(i, int(q.x) + k, int(q.y) - 3 + absi(k) / 2, 1, 2, Color("b98a5c"))
		F.box(i, int(q.x) - 1, int(q.y) - 4, 3, 1, Color("f6e2bc"))
	F.ell(i, 26, 14, 2.6, 1.3, Color("fffaf0"))               # сметана и зелень
	for q: Vector2i in [Vector2i(6, 13), Vector2i(9, 14), Vector2i(26, 13), Vector2i(21, 14), Vector2i(4, 11)]:
		F.px(i, q.x, q.y, Color("4f9a3a"))
	return i


static func _shashlik() -> Image:
	var i := _plate()
	for k in 2:
		var a := Vector2(1 + k * 3, 4 + k * 6)
		var b := Vector2(27 + k * 3, 4 + k * 6)
		F.line(i, a, b, 1, Color("8d93a4"))
		F.box(i, int(a.x) - 1, int(a.y) - 1, 2, 3, Color("dfe4ec"))
		for n in 5:
			var x := int(a.x) + 4 + n * 4
			var y := int(a.y) - 2
			if n % 2:                                          # курдюк и лук между кусками
				F.box(i, x, y + 1, 3, 3, Color("f0c890"))
				F.box(i, x, y + 1, 3, 1, Color("fff0cc"))
				F.px(i, x + 2, y + 3, Color("b9783e"))
			else:
				F.box(i, x, y, 4, 5, Color("6a3020"))
				F.box(i, x, y, 4, 1, Color("dc8648"))
				F.box(i, x, y + 1, 2, 1, Color("a9552e"))
				F.box(i, x + 1, y + 4, 3, 1, Color("3a1a16"))
	for k in 5:                                                # лук кольцами
		F.box(i, 6 + k * 4, 14 + k % 2, 3, 1, Color("f6e6f0") if k % 2 else Color("c87aa0"))
	F.px(i, 26, 14, Color("4f9a3a")); F.px(i, 11, 14, Color("4f9a3a")); F.px(i, 19, 15, Color("4f9a3a"))
	return i
