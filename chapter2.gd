extends RefCounted
# Вторая глава: после менялы. Учит лавке (починить, забрать выручку, разложить товар, дождаться покупателя).
# Ковке учит урок меди (lesson.gd).
# Только тому, кто начинал с первой главы (chapter.gd). Окна внутри подсказывают guides.gd. Проверка: tools/guides_test.gd
const TS := 48.0
const Ch := preload("res://chapter.gd")
const Talk := preload("res://talk.gd")
const Shop := preload("res://shop.gd")

const DONE := 99
const GOLD := Color("ffcf4a")
const WAIT := 5.0            # первого покупателя не заставляем ждать
const STEPS := [["stall", "Своя лавка"], ["till", "Первая выручка"], ["goods", "Товар на витрину"], ["buyer", "Первый покупатель"]]
const ABOUT := "Вот и вся торговля. Запомни: E у кассы, когда она пуста, открывает «Книгу лавки» — что продано — и «Работников»: продавец торгует без тебя. Свежее краденое три дня могут узнать. Дёшево берут быстрее, дорого — выгоднее."

static var waiting := 0.0        # сколько покупатель ещё идёт
static var pending: Array = []   # что Салим скажет, когда освободимся, по очереди


static func step(g) -> int:
	return int(g.story.get("ch2", -1))


static func active(g) -> bool:
	var k := step(g)
	return k >= 0 and k < STEPS.size() and Ch.wanted(g) and not g.foreign and not g.net.swapped and not g.net.with_friend()


static func now(g) -> String:
	return STEPS[step(g)][0] if active(g) else ""


static func _go(g, k: int) -> void:
	g.story["ch2"] = k
	waiting = WAIT
	var id := now(g)
	if id == "goods" and not Shop.any(g).is_empty() and Shop.any(g)["shop"]["goods"].is_empty() and g.hero.bag.is_empty():
		g._to_bag("chai")
		g._to_bag("lagan")
	g._save()


static func _next(g, coins: int) -> void:
	Ch._pay(g, coins)
	g._sfx("good", null, 0.0)
	_go(g, step(g) + 1 if step(g) + 1 < STEPS.size() else DONE)


# взяли деньги из кассы (shop.gd cash)
static func took(g, _n: int) -> void:
	match now(g):
		"till":
			_next(g, 0)
		"buyer":
			pending.append(ABOUT)
			_next(g, 20)


static func tick(g, dt: float) -> void:
	if step(g) < 0 and int(g.story.get("ch1", -1)) == Ch.DONE and g.Bosses.beaten.has("bazaar") and Ch.wanted(g) and not g.foreign:
		_go(g, 0)
	# после последнего задания Салим ещё досказывает своё
	if not (active(g) or step(g) == DONE and not pending.is_empty()) or g.scene != null or not g.Stage.on.is_empty():
		return
	if not pending.is_empty() and Talk.on == null and g.pause.open == "" and g.mode in ["play", "lair"] and g.smithy.work.is_empty():
		Talk.open(g, null, "Ходжа Салим", "merchant", pending.pop_front(), [{"t": "Понял", "act": func(): return ""}])
	var lot: Dictionary = Shop.any(g)
	match now(g):
		"stall":
			if not lot.is_empty():
				_next(g, 20)
		"till":
			if not lot.is_empty() and int(lot["shop"]["till"]) <= 0 and g.pause.open == "":
				_next(g, 0)
		"goods":
			if g.Guides.done(g, "shop"):
				_next(g, 0)
		"buyer":
			if lot.is_empty() or g.mode != "play" or g.pause.open != "" or Talk.on != null or g.Yard.here(g) != lot:
				return
			if int(lot["shop"]["till"]) > 0 or Shop.shown(lot).is_empty():
				return
			waiting -= dt
			if waiting <= 0.0:
				waiting = WAIT
				buy(g, lot)


# первый покупатель: берёт вещь с витрины, деньги в кассу
static func buy(g, lot: Dictionary) -> void:
	var shown: Array = Shop.shown(lot)
	if shown.is_empty():
		return
	var i: int = lot["shop"]["goods"].find(shown[0])
	var sum: int = Shop.sell(g, lot, i)
	if sum > 0:
		g._sfx("coins", null, -4.0)
		g._float("Покупатель взял! В кассе +%d" % sum, g.hero.pos + Vector2(-90, -110), Color("f4d03f"))
		g._save()


# ---------- что писать и куда идти ----------

static func words(g) -> Array:
	match now(g):
		"stall":
			if not g.Tale.seen(g, "lavka") and g.Lavka.locked(g):
				return ["Подойди к Салиму на Базаре и нажми E: он покажет твою будущую лавку.", ["E"]]
			if g.Yard.have(g, "wood") < g.Lavka.WOOD:
				return ["Сруби тополя у лавки: подойди, наведи мышь и бей. Дерево %d из %d." % [g.Yard.have(g, "wood"), g.Lavka.WOOD], ["ЛКМ"]]
			return ["Почини лавку: нажми E у обломков, потом держи E в светлом кругу.", ["E"]]
		"till":
			return ["Лавка твоя. В кассе лежат первые деньги: подойди и нажми E.", ["E"]]
		"goods":
			return ["Подойди к прилавку и нажми E: положи товар на витрину, назначь цену и закрой окно.", ["E", "ЛКМ"]]
		"buyer":
			var lot: Dictionary = Shop.any(g)
			if not lot.is_empty() and int(lot["shop"]["till"]) > 0:
				return ["Купили! Забери деньги из кассы.", ["E"]]
			if not lot.is_empty() and Shop.shown(lot).is_empty():
				return ["Витрина пустая: нажми E у прилавка и выложи товар.", ["E"]]
			return ["Постой в лавке: сейчас придёт покупатель.", []]
	return ["", []]


static func goal(g) -> Dictionary:
	return {"id": "ch2", "text": "Глава 2, задание %d из %d: %s" % [step(g) + 1, STEPS.size(), STEPS[step(g)][1]], "pay": 0}


static func _prop(g, lot: Dictionary, what: String) -> Variant:
	for p in g.props:
		var k: String = str(p.get("block", ""))
		if lot["blocks"].has(k) and lot["blocks"][k][0] == what:
			return p
	return null


static func spot(g) -> Vector2:
	var id := now(g)
	var lot: Dictionary = Shop.any(g) if id in ["till", "goods", "buyer"] else {}
	if not lot.is_empty() and g.Yard.here(g) == lot:      # внутри своей лавки g.town пуст
		var p = _prop(g, lot, "till" if id == "till" or int(lot["shop"]["till"]) > 0 else "counter")
		if p != null:
			return p["pos"]
	if g.town == null:
		return g.hero.pos
	if id == "stall":
		if g.Lavka.active(g):
			return g.Lavka.spot(g)
		return g.Lavka.salim_spot(g)
	if lot.is_empty():
		return g.hero.pos
	for d in g.houses.doors:
		if d["id"] == lot["id"]:
			return d["at"]
	return (g.town.cell_off(lot["cell"]) + g.Lavka.SALIM) * TS


static func lair_spot(g) -> Vector2:
	return g.den.MOUTH + Vector2(0, 20)


# ---------- вид ----------

static func mark(g, c: CanvasItem) -> void:
	if not active(g) or g.pause.open != "" or Talk.on != null:
		return
	var at := Vector2.INF
	var key := "E"
	if g.mode == "lair":
		at = lair_spot(g)
	elif g.mode == "play" and now(g) == "stall" and g.town != null and not g.houses.on:
		at = spot(g)
		if g.Lavka.active(g) and g.Yard.have(g, "wood") < g.Lavka.WOOD:
			key = "ЛКМ"
	elif g.mode == "play" and now(g) in ["goods", "buyer"] and not Shop.any(g).is_empty() and g.Yard.here(g) == Shop.any(g):
		var lot: Dictionary = Shop.any(g)
		var what := "counter" if now(g) == "goods" else ("till" if int(lot["shop"]["till"]) > 0 else "")
		var p = _prop(g, lot, what)
		if p != null:
			at = p["pos"]
	if at == Vector2.INF:
		return
	var beat := 0.5 + 0.5 * sin(Ch.t * 5.0)
	c.draw_set_transform(at + Vector2(0, -4), 0.0, Vector2(1.0, 0.55))
	c.draw_arc(Vector2.ZERO, 30.0 + 5.0 * beat, 0.0, TAU, 32, Color(0.07, 0.05, 0.05, 0.8), 7.0)
	c.draw_arc(Vector2.ZERO, 30.0 + 5.0 * beat, 0.0, TAU, 32, GOLD, 3.5)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Ch.Pointer.over(c, at, key, Ch.t)


static func draw(g, c: CanvasItem) -> void:
	if not active(g) or g.scene != null or g.jail != null or g.inspect != null or not g.Stage.on.is_empty():
		return
	if g.pause.open != "" or Talk.on != null or g.mode != "play" and g.mode != "lair":
		return
	var w := words(g)
	Ch.card(c, "Глава 2, задание %d из %d · %s" % [step(g) + 1, STEPS.size(), STEPS[step(g)][1]], w[0], w[1], Ch.low(g, lair_spot(g) if g.mode == "lair" else spot(g)))
	if g.mode == "lair" or g.town != null and not g.houses.on:
		Ch.Pointer.edge(g, c, lair_spot(g) if g.mode == "lair" else spot(g), Ch.t)
