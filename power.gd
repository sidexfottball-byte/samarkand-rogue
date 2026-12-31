extends RefCounted
# Страница «Сила» на карте (R): всё, чем вор становится сильнее. Слева шесть путей, справа по шагам: что нужно, где взять, куда идти.
# Сделанный шаг отмечен. Когда на улучшение уже всего хватает, игра один раз скажет об этом под часами.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Way := preload("res://way.gd")
const Road := preload("res://road.gd")
const Masters := preload("res://masters.gd")
const Carry := preload("res://carry.gd")
const TAB := Rect2(230, 74, 152, 30)
const ROW := 62.0
const TOP := 152.0
const GO := Rect2(560, 512, 330, 36)
const IDS := ["blade", "rune_arm", "rune_body", "armor", "self", "bag"]
const NAME := {"blade": "Закалка оружия", "rune_arm": "Руны в оружие", "rune_body": "Руны на себя", "armor": "Крепкая броня", "self": "Навыки", "bag": "Места в сумке"}
const PIC := {"blade": "anvil", "rune_arm": "rune_ot", "rune_body": "rune_shamol", "armor": "armor", "self": "star", "bag": "sack"}
const GIVES := {
	"blade": "Каждая ступень: удар сильнее на 10 и новое место под руну.",
	"rune_arm": "Огонь поджигает, лёд морозит, молния бьёт всех рядом, железо усиливает удар, кровь лечит.",
	"rune_body": "Ветер: бег быстрее. Тень: шаги тише. Камень: +1 сердце. Золото: монет больше.",
	"armor": "Броня сама держит удар раз в несколько секунд. Каждая ступень: держит чаще.",
	"self": "Древо навыков: вор, боец, ловкач. Опыт идёт за кражи, бой и цели.",
	"bag": "Больше места в сумке: унесёшь больше добычи."}
# где это делают: место на карте и слова
const WHERE := {"blade": ["craft", "Кузнец Равшан, Квартал мастеров"], "rune_arm": ["oldgrave", "Подземелье, старое кладбище"], "rune_body": ["oldgrave", "Подземелье, старое кладбище"],
	"armor": ["home", "Твой дом, наковальня"], "self": ["home", "Твой дом, стол мастера"], "bag": ["bazaar", "Ходжа Салим, Базар"]}

static var on := false
static var sel := 0
static var told := {}             # о чём уже сказали: улучшение -> на какой ступени
static var _t := 0.0
static var _held := {}


static func data() -> Dictionary:
	return told


static func restore(d) -> void:
	told = {}
	on = false
	sel = 0
	if d is Dictionary:
		for k in d:
			if k in IDS and (d[k] is float or d[k] is int):
				told[k] = int(d[k])


# ---------- что есть и чего не хватает ----------

static func coins(g) -> int:
	return g.Yard.have(g, "coins")


static func arm(g) -> String:
	var w: String = g.runes.held(g)
	return w if w != "" else (g.smithy.own(g)[0] if not g.smithy.own(g).is_empty() else "")


static func _temper(g) -> Array:      # ступень, цена, железо
	var n := int(g.smithy.temper.get(arm(g), 0))
	if n >= g.smithy.TOP:
		return [n, 0, 0]
	if Road.treat(g):
		return [n, 0, 0]
	var pal: bool = g.Goals.Kin.perk("temirchi")
	return [n, g.smithy.STEP_COINS[n] * (3 if pal else 4) / 4, g.smithy.STEP_IRON[n] - int(pal)]


static func _runes(g, arms: bool) -> int:
	var n := 0
	for id in g.runes.bag:
		if (id in g.runes.ARMS) == arms:
			n += int(g.runes.bag[id])
	return n


# самое дешёвое умение, что ещё не взято: [цена, имя]
static func _skill(g) -> Array:
	var best := []
	for u in g.UPGRADES:
		var c: int = g._up_cost(u["id"])
		if c >= 0 and (best.is_empty() or c < best[0]):
			best = [c, u["name"]]
	return best


# ступень улучшения сейчас и сколько всего
static func level(g, id: String) -> Array:
	match id:
		"blade": return [int(g.smithy.temper.get(arm(g), 0)), g.smithy.TOP]
		"rune_arm": return [g.runes.inside(arm(g)).size(), g.runes.TOP]
		"rune_body": return [g.runes.body.size(), g.runes.slots_max()]
		"armor":
			var s: Array = g.Talents.suits(g)
			return [g.Talents.lv(s[0]) if not s.is_empty() else 0, g.Talents.TOP]
		"self":
			var a := 0
			var b := 0
			for u in g.UPGRADES:
				a += g._up(u["id"])
				b += u["costs"].size()
			return [a, b]
	return [Carry.up, Carry.PRICE.size()]


# шаги: [слова, сделано]. Последний шаг — само улучшение
static func steps(g, id: String) -> Array:
	match id:
		"blade":
			var q := _temper(g)
			if Road.treat(g):
				return [["Равшан закалит даром: за расписки махалли", true], ["Поговори с кузнецом и выбери «Закалить»", false]]
			var steel := Masters._steel(g)
			return [["Железо %d из %d: расплавь в горне руду из-под кладбища или чужое оружие, есть и у Салима" % [mini(steel, q[2]), q[2]], steel >= q[2]],
				["Монеты %d из %d: кради, продавай в лавке, выполняй цели" % [mini(coins(g), q[1]), q[1]], coins(g) >= q[1]],
				["Поговори с кузнецом и выбери «Закалить»", false]]
		"rune_arm":
			var room: int = g.runes.room(g, arm(g))
			var free: bool = room > g.runes.inside(arm(g)).size()
			return [["Место под руну: %s" % ("есть" if free else "закали оружие у кузнеца, каждая ступень даёт место"), free],
				["Руна огня, льда, молнии, железа или крови: коснись камня в подземелье", _runes(g, true) > 0],
				["Открой сумку (Tab), нажми R и перенеси руну в слот оружия", false]]
		"rune_body":
			var free: bool = g.runes.slots_max() > g.runes.body.size()
			var cost: int = g.runes.COSTS[g.runes.level] if g.runes.level < g.runes.COSTS.size() else 0
			return [["Место на себе: %s" % ("есть" if free else ("разбуди камень предков дома, %d монет из сундука" % cost if cost > 0 else "все места заняты")), free],
				["Руна ветра, тени, камня или золота: коснись камня в подземелье", _runes(g, false) > 0],
				["Открой сумку (Tab), нажми R и перенеси руну в свой слот", false]]
		"armor":
			var s: Array = g.Talents.suits(g)
			var n: int = level(g, id)[0]
			var iron: int = g.smithy.STEP_IRON[mini(n, 2)]
			var pay: int = g.Talents.STEP[mini(n, 2)]
			return [["Своя броня: купи у стойки рядом с Ходжой Салимом", not s.is_empty()],
				["Железо дома %d из %d" % [mini(g.Yard.have(g, "iron"), iron), iron], g.Yard.have(g, "iron") >= iron],
				["Таланты %d из %d: за новые уровни, цели и боссов" % [mini(g.Talents.points, pay), pay], g.Talents.points >= pay],
				["Дома у наковальни выбери броню и куй: бей, когда кольцо сойдётся", false]]
		"self":
			var q := _skill(g)
			var need: int = q[0] if not q.is_empty() else 0
			return [["Таланты %d из %d: за новые уровни, цели и боссов" % [mini(g.Talents.points, need), need], g.Talents.points >= need and not q.is_empty()],
				["Дома у стола мастера открой древо и изучи: %s" % String(q[1] if not q.is_empty() else "").to_lower(), false]]
	var price: int = Carry.PRICE[mini(Carry.up, Carry.PRICE.size() - 1)]
	return [["Монеты %d из %d" % [mini(coins(g), price), price], coins(g) >= price], ["Поговори с Ходжой Салимом: «Больше мест в сумке»", false]]


static func full(g, id: String) -> bool:
	var q := level(g, id)
	return q[0] >= q[1]


static func shut(g, id: String) -> bool:
	return not Road.open(g, goal(g, id)[0])


# всего хватает, осталось прийти и сделать
static func ready(g, id: String) -> bool:
	if full(g, id):
		return false
	var list := steps(g, id)
	if id == "self":
		return list[0][1]
	for k in list.size() - 1:
		if not list[k][1]:
			return false
	return id in ["rune_arm", "rune_body"] or not shut(g, id)


# руна и место уже есть: идти никуда не надо
static func in_bag(g, id: String) -> bool:
	return id in ["rune_arm", "rune_body"] and ready(g, id)


# куда вести: к первому, чего не хватает
static func goal(g, id: String) -> Array:
	var list := steps(g, id)
	if id == "rune_arm" and not list[0][1]:
		return WHERE["blade"]
	if id == "rune_body" and not list[0][1]:
		return WHERE["self"]
	if id == "armor" and not list[0][1]:
		return WHERE["bag"]
	return WHERE[id]


static func spot(g, id: String) -> Vector2:
	var where: Array = goal(g, id)
	match where[0]:
		"home": return Road.home(g)
		"oldgrave": return Way._exact(g, Way.sights()[0])
		"craft": return (Way.off("craft") + Masters.LIST["temirchi"]["at"]) * TS
	return (Way.off("bazaar") + Masters.LIST["salim"]["at"]) * TS


# ---------- напоминание ----------

static func tick(g, dt: float) -> void:
	_t += dt
	if _t < 3.0 or g.town == null or g.houses.on or g.foreign or g.net.swapped or g.wanted or g.lvl.key == "school" or g.tutor.current(g) != "" or not g.msgs.is_empty():
		return
	_t = 0.0
	if g.enemies.any(func(e): return e.state == "chase" and not e.dead and not e.far):
		return
	for id in ["blade", "self", "rune_arm", "rune_body", "armor", "bag"]:
		var n: int = level(g, id)[0]
		if int(told.get(id, -1)) >= n or not ready(g, id):
			continue
		told[id] = n
		g._sfx("good", null, -6.0)
		g._say({"blade": "Хватает на закалку оружия!", "self": "Есть таланты на новое умение!", "rune_arm": "Руна ждёт места в оружии!", "rune_body": "Руна ждёт места на тебе!", "armor": "Хватает, чтобы укрепить броню!", "bag": "Хватает на новые места в сумке!"}[id] + " Как и где: карта (M), страница R «Сила».", 7.0)
		return


# ---------- страница ----------

static func row_at(i: int) -> Rect2:
	return Rect2(234, TOP + i * ROW, 300, ROW - 5.0)


static func _key(k: int) -> bool:
	var down := Input.is_key_pressed(k)
	var was: bool = _held.get(k, true)
	_held[k] = down
	return down and not was


static func input(g, mouse: Vector2, click: bool) -> String:
	if _key(KEY_R) or click and TAB.has_point(mouse):
		on = not on
		g.Supply.on = false
		g._sfx("ui_move", null, 0.0)
		return "stay"
	if not on:
		return ""
	var up := _key(KEY_W) or _key(KEY_UP)
	var down := _key(KEY_S) or _key(KEY_DOWN)
	if up != down:
		sel = posmod(sel + (1 if down else -1), IDS.size())
		g._sfx("ui_move", null, 0.0)
	if g.inp.get("switch", false):      # Q: на страницу добычи
		on = false
		return ""
	if click:
		for i in IDS.size():
			if row_at(i).has_point(mouse) and i != sel:
				sel = i
				g._sfx("ui_move", null, 0.0)
				return "stay"
	if g.inp.get("interact", false) or click and GO.has_point(mouse):
		var id: String = IDS[sel]
		if full(g, id) or in_bag(g, id) or shut(g, id):
			g._sfx("latch", null, -4.0)
			return "stay"
		Way.used = true
		g.town.mark = ""
		Way.pin = {"key": "own:" + id, "name": NAME[id], "at": spot(g, id)}
		g._sfx("ui_ok", null, 0.0)
		on = false
		return "go"
	return "stay"


static func draw_tab(g, c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var lit := TAB.has_point(g.get_viewport().get_mouse_position())
	c.draw_rect(TAB, Color("315d56") if not lit else Color("3f7a70"))
	c.draw_rect(TAB, Color("d9b56a"), false, 2.0)
	c.draw_string(f, TAB.position + Vector2(0, 21), "R  Карта" if on else "R  Сила", HORIZONTAL_ALIGNMENT_CENTER, TAB.size.x, 17, Color("fff2cf"))
	if not on and IDS.any(func(id): return ready(g, id)):
		var o := Vector2(TAB.end.x - 14, TAB.position.y + 15)
		c.draw_circle(o, 7.0, Color("20192c"))
		c.draw_circle(o, 5.0, Color("7ef0a0"))


static func _pic(g, c: CanvasItem, id: String, o: Vector2) -> void:
	if PIC[id] == "star":
		g.Talents.star(c, o, 13.0)
	elif PIC[id].begins_with("rune_"):
		Pix.spr_center(c, PIC[id], o, 2)
	else:
		Pix.spr_center(c, PIC[id], o, 2)


static func draw(g, c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var ink := Color("3b3028")
	var dim := Color("8a5a34")
	var red := Color("5a2a20")
	var green := Color("2f6a4a")
	for i in IDS.size():
		var id: String = IDS[i]
		var r := row_at(i)
		var q := level(g, id)
		c.draw_rect(r, Color(0.35, 0.2, 0.1, 0.24 if i == sel else 0.08))
		if i == sel:
			c.draw_rect(Rect2(r.position, Vector2(4, r.size.y)), Color("2f6a78"))
		_pic(g, c, id, r.position + Vector2(32, 28))
		c.draw_string(f, r.position + Vector2(62, 24), NAME[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, red)
		var word := "лучше некуда" if full(g, id) else ("можно сейчас!" if ready(g, id) else "%d из %d" % q)
		c.draw_string(f, r.position + Vector2(62, 45), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, green if full(g, id) or ready(g, id) else dim)
	var id: String = IDS[sel]
	var x := 560.0
	c.draw_line(Vector2(546, 150), Vector2(546, 552), Color(0.35, 0.2, 0.1, 0.35), 2.0)
	c.draw_string(f, Vector2(x, 172), NAME[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, red)
	var q := level(g, id)
	var what := "%s: ступень %d из %d" % [g.runes.title(g, arm(g)), q[0], q[1]] if id == "blade" and arm(g) != "" else "Сейчас: %d из %d" % q
	c.draw_string(f, Vector2(x, 196), what, HORIZONTAL_ALIGNMENT_LEFT, 470.0, 16, dim)
	var y := 224.0
	y += _wrap(c, f, Vector2(x, y), "Что даёт: " + GIVES[id], 470.0, 16, ink) + 14.0
	if full(g, id):
		c.draw_string(f, Vector2(x, y), "Лучше уже не сделать.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, green)
		return
	c.draw_string(f, Vector2(x, y), "Как сделать", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, red)
	y += 28.0
	var next := true
	for k in steps(g, id).size():
		var s: Array = steps(g, id)[k]
		var o := Vector2(x + 11, y - 5)
		var now: bool = next and not s[1]
		c.draw_circle(o, 12.0, green if s[1] else (Color("2f6a78") if now else Color("a58a68")))
		if s[1]:
			c.draw_polyline(PackedVector2Array([o + Vector2(-5, 0), o + Vector2(-1, 5), o + Vector2(6, -5)]), Color("fff2cf"), 3.0)
		else:
			c.draw_string(f, o + Vector2(-10, 5), str(k + 1), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 15, Color("fff2cf"))
		y += _wrap(c, f, Vector2(x + 32, y), g.Opt.say(s[0]), 440.0, 16, green if s[1] else ink) + 12.0
		if now:
			next = false
	if in_bag(g, id):
		c.draw_string(f, Vector2(x, GO.position.y + 10), g.Opt.say("Идти никуда не надо: Tab, потом R."), HORIZONTAL_ALIGNMENT_LEFT, 480.0, 18, green)
		return
	var where: Array = goal(g, id)
	c.draw_string(f, Vector2(x, GO.position.y - 12), "Куда: " + where[1], HORIZONTAL_ALIGNMENT_LEFT, 480.0, 16, dim)
	var lock := shut(g, id)
	c.draw_rect(GO, Color("8a7a66") if lock else Color("315d56"))
	c.draw_rect(GO, Color("d9b56a"), false, 2.0)
	c.draw_string(f, GO.position + Vector2(0, 24), ("Откроется, когда найдёшь отца" if where[0] == "oldgrave" else "Место ещё закрыто стражей: шаг %d" % Road.step_of(where[0])) if lock else g.Opt.say("E  Показать дорогу"), HORIZONTAL_ALIGNMENT_CENTER, GO.size.x, 17, Color("fff2cf"))


static func _wrap(c: CanvasItem, f: Font, at: Vector2, s: String, w: float, size: int, col: Color) -> float:
	c.draw_multiline_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, w, size, -1, col)
	return f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w, size).y


static func hint(_g) -> String:
	return "W S  выбрать      " + load("res://options.gd").say("E  показать дорогу") + "      R  карта"
