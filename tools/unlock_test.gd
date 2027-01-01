extends RefCounted
# Открытие по шагам (unlock.gd), уроки меди и закалки (lesson.gd) и своё оружие без затупления.
#   godot --headless --fixed-fps 60 --path . -- --scn --district=city --only=unlock_test
const City := preload("res://tools/city_test.gd")
const Ch := preload("res://chapter.gd")
const L := preload("res://lesson.gd")
const U := preload("res://unlock.gd")
const G := preload("res://guides.gd")
const Bench := preload("res://bench.gd")
const Smelt := preload("res://smelt.gd")

static var g


static func _frame(n := 1) -> void:
	for k in n:
		g.time += 1.0 / 30.0
		if g.mode == "lair":
			g._update_lair(1.0 / 30.0, false)
		else:
			g._update_play(1.0 / 30.0)
		L.tick(g)
		g.inp["interact"] = false
		if g.Talk.on != null:
			g.Talk.close()


# книга рецептов: ключ -> подпись, почему закрыт ("" — открыт)
static func _book(kind: String) -> Dictionary:
	var was: String = Bench.kind
	Bench.kind = kind
	var out := {}
	for r in Bench.recipes(g):
		out[r["key"]] = String(r.get("off", ""))
	Bench.kind = was
	return out


static func _spot(kind: String) -> Dictionary:
	for o in g.den.objects(g):
		if o["kind"] == kind:
			return o
	return {}


static func _hint_row(name: String, key: String) -> void:
	var h := G.hint(g)
	var list: Array = Bench.recipes(g)
	var at := -1
	for i in list.size():
		if list[i]["key"] == key or key == "+" and list[i]["key"].begins_with("+") and at < 0:
			at = i
	City._say(name, at >= 0 and h.get("rect") == Bench.row_box(at - Bench.top), [key, at, h.get("rect"), h.get("text", "нет подсказки")])


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var was: Dictionary = g.story.duplicate(true)
	g.save_path = "user://unlock_test.json"
	g.story = {"seen": ["prologue"], "ending": "", "ch1": Ch.DONE, "ch2": Ch.DONE}
	g.Bosses.restore(null)
	g.Yard.fresh()
	g.smithy.restore(null)
	g.Talents.restore(null)
	var Nest = g.Yard.Burrow.Nest
	Nest.force = true
	g.runs = 0
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("bazaar")
	g._enter_lair()
	g.scene = null
	g.den.crawl = 0.0
	Nest.done = []
	Ch.force = true
	G.force = true
	g.Talk.close()

	# начало: только дерево, камень серым, дальнего не видно
	var book := _book("anvil")
	City._say("дерево открыто", book.get("wood_dagger", "?") == "", book)
	City._say("камень серым", book.get("stone_dagger", "?") == U.OFF["stone"], book.get("stone_dagger"))
	City._say("меди, железа и закалки не видно", not book.has("copper_dagger") and not book.has("my_pchak") and not book.has("dagger") and not book.keys().any(func(k): return k.begins_with("+")), book.keys())
	var bench := _book("bench")
	City._say("на верстаке камень тоже закрыт", bench.get("wood_dagger", "?") == "" and bench.get("stone_dagger", "?") == U.OFF["stone"], [bench.get("wood_dagger"), bench.get("stone_dagger")])
	g.Yard.gain(g, "stone", 9)
	g.Yard.gain(g, "wood", 9)
	var stone := {}
	for r in g.smithy.todo(g):
		if r["id"] == "stone_dagger":
			stone = r
	City._say("закрытое не сковать", not stone.is_empty() and not g.smithy.start(g, stone), stone)

	# побит меняла: камень открыт и об этом сказано
	g.Bosses.beaten["bazaar"] = "sly"
	L.tick(g)
	City._say("камень открылся окошком", g.story["lesson"].has("stone") and g.Talk.on != null, g.story.get("lesson"))
	g.Talk.close()
	book = _book("anvil")
	City._say("камень открыт, дальше медь серым", book.get("stone_dagger", "?") == "" and book.get("copper_dagger", "?") == U.OFF["copper"] and not book.has("my_pchak"), book)

	# мастерская открылась: урок меди
	Nest.done = ["bench", "workshop"]
	if _spot("melt").is_empty():
		Nest.open(g, "workshop")
	g.Talk.close()
	g.Stage.on = {}
	_frame(3)
	City._say("урок: горн", L.now(g) == "horn" and g.Yard.have(g, "ore_cu") >= 2 and g.Yard.have(g, "wood") >= 2, [L.now(g), g.Yard.have(g, "ore_cu"), g.story.get("lesson")])
	City._say("цель — урок", g.Goals.left(g)[0]["id"] == "lesson", g.Goals.left(g).map(func(q): return q["id"]))
	City._say("на карточке что делать", L.words(g) != "", L.words(g))
	var horn := _spot("melt")
	City._say("горн есть и на него кольцо", not horn.is_empty() and L.lair_spot(g) == horn.get("pos"), [horn.get("pos"), L.lair_spot(g)])
	horn["act"].call()
	City._say("открылся горн", g.pause.open == "craft" and Bench.kind == "horn", [g.pause.open, Bench.kind])
	_hint_row("подсвечена медная руда", "melt:ore_cu")
	Bench.lay(g, "melt:ore_cu")
	City._say("пошла плавка", Bench.take(g) and Smelt.on(), Bench.note)
	Smelt.finish(g)
	g.pause.open = ""
	_frame(3)
	City._say("слиток есть, урок: нож", L.now(g) == "knife" and g.Yard.have(g, "copper") >= 1, [L.now(g), g.Yard.have(g, "copper")])
	var anvil := _spot("anvil")
	City._say("кольцо на наковальне", L.lair_spot(g) == anvil.get("pos"), L.lair_spot(g))
	anvil["act"].call()
	_hint_row("подсвечен медный нож", L.KNIFE)
	Bench.lay(g, L.KNIFE)
	City._say("подсвечена ковка", G.hint(g).get("rect") == Bench.OUT, G.hint(g))
	City._say("взяли и куём", Bench.take(g), Bench.note)
	var coins: int = g.hero.coins
	g.smithy.done(g)
	g.pause.open = ""
	g.smithy.work = {}
	_frame(3)
	City._say("урок меди пройден", int(g.story["lesson"]["copper"]) == L.DONE and L.now(g) == "" and g.hero.coins >= coins + 40, [g.story.get("lesson"), coins, g.hero.coins])

	# своё не тупится и не ломается
	var at := -1
	for i in g.hero.inv.size():
		if g.hero.inv[i].get("id", "") == L.KNIFE:
			at = i
	City._say("нож в сумке", at >= 0, g.hero.inv)
	if at >= 0:
		var knife: Dictionary = g.hero.inv.pop_at(at)
		var had = g.hero.weapon
		g.hero.weapon = knife
		g.hero.blade_on = ""
		var dur: int = knife["dur"]
		for k in dur + 20:
			g._use_weapon()
		City._say("скованное не ломается", g.hero.weapon == knife and knife["dur"] == dur and not g.Mettle.dull(g) and g.Mettle.part(g) == 1.0, [knife, g.hero.weapon])
		City._say("про прочность не пишет", not "прочность" in g.Mettle.about(g, L.KNIFE, knife), g.Mettle.about(g, L.KNIFE, knife))
		var stolen := {"id": "sabre", "dur": 2, "max": 2}
		g.hero.weapon = stolen
		g._use_weapon()
		g._use_weapon()
		City._say("украденное ломается", g.hero.weapon == null, g.hero.weapon)
		g.hero.weapon = had
	g.hero.weapon = null
	g.Mettle.restore({"sling": 500})
	City._say("затупленное из старого сохранения снова острое", g.Mettle.left("sling") == g.Mettle.life("sling"), g.Mettle.worn)

	# побит Регистан: урок закалки
	g.Talents.points = 0
	g.Bosses.beaten["registan"] = "sly"
	_frame(3)
	City._say("урок: закалка", L.now(g) == "temper" and g.Talents.points >= 1 and g.Yard.have(g, "iron") >= 2, [L.now(g), g.Talents.points, g.Yard.have(g, "iron")])
	anvil = _spot("anvil")
	anvil["act"].call()
	_hint_row("подсвечена закалка", "+")
	var key := ""
	for r in Bench.recipes(g):
		if r["key"].begins_with("+") and key == "":
			key = r["key"]
	Bench.lay(g, key)
	City._say("закаляем", Bench.take(g), [key, Bench.note])
	g.smithy.done(g)
	g.pause.open = ""
	g.smithy.work = {}
	_frame(3)
	City._say("урок закалки пройден", int(g.story["lesson"]["temper"]) == L.DONE and L.now(g) == "", g.story.get("lesson"))
	book = _book("anvil")
	City._say("железо ещё закрыто, но видно", book.get("my_pchak", "?") == U.OFF["iron"], book.get("my_pchak"))

	# после отца: железо
	g.story["ending"] = "road"
	_frame(2)
	book = _book("anvil")
	City._say("железо открыто", book.get("my_pchak", "?") == "" and book.get("dagger", "?") == "" and g.story["lesson"].has("iron"), [book.get("my_pchak"), book.get("dagger")])

	# старое сохранение: открыто всё сразу
	g.story = {"seen": ["prologue"], "ending": ""}
	g.Bosses.restore(null)
	Nest.done = Nest.all()
	book = _book("anvil")
	City._say("в старой игре ничего не закрыто", book.get("my_pchak", "?") == "" and book.get("stone_dagger", "?") == "" and book.get("copper_dagger", "?") == "" and not book.values().any(func(v): return v in U.OFF.values()), book)
	L.tick(g)
	City._say("и уроков нет", not g.story.has("lesson") and L.now(g) == "", g.story.get("lesson"))

	Ch.force = false
	G.force = false
	Nest.force = false
	Nest.fresh()
	g.story = was
	return "unlock ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
