extends RefCounted
# Побочка «крюк у кузнеца»: --scn --district=city --only=kuznya_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g


static func _frame(n := 1) -> void:
	for k in n:
		g.time += 1.0 / 30.0
		if g.Stage.on.is_empty():
			g._update_play(1.0 / 30.0)
		else:
			g.Stage.tick(g, 1.0 / 30.0)
			g.Tale.after(g)
		g.inp["roll"] = false
		g.inp["interact"] = false


static func _until(what: Callable, secs: float) -> bool:
	for k in int(secs * 30.0):
		if what.call():
			return true
		_frame()
	return what.call()


static func _playing() -> bool:
	return not g.Stage.on.is_empty() and g.Stage.on["play"] != null


# игрок-автомат: держит мехи в зелёном, бьёт в такт, закаляет
static func brain(gm) -> void:
	var K = gm.Kuznya
	var q: Dictionary = K.q
	var k: int = q["step"]
	K.demo_hold = false
	if gm.Stage.on["men"]["hero"]["to"] != null or q["done"] > 0.0:
		return
	if k == 0 or k == 2:
		K.demo_hold = q["heat"] < (K.GREEN.x + 0.2 if fmod(q["t"], 0.6) < 0.4 else K.GREEN.x + 0.1)
	elif k == 4:
		K.demo_hold = true
	elif not q["used"] and K.off_beat() < 0.05:
		gm.inp["interact"] = true


static func play(gm, secs: float) -> bool:
	for n in int(secs * 30.0):
		if not _playing():
			break
		brain(gm)
		var e: bool = gm.inp["interact"]
		gm.time += 1.0 / 30.0
		gm.Stage.tick(gm, 1.0 / 30.0)
		gm.Tale.after(gm)
		if e:
			gm.inp["interact"] = false
	gm.Kuznya.demo_hold = false
	return not _playing()


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var T = g.Tale
	var K = g.Kuznya
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight", "belt", "shard", "lavka", "remont"], "beast": false}
	g.Bosses.restore(null)
	g.Yard.fresh()
	g.Siab.hook = false
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("craft")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant" or e.job.has("master") or e.job.has("kin"))
	var forge: Vector2 = (g.town.cell_off("craft") + K.FORGE) * TS
	g.hero.pos = forge + Vector2(0, 700)
	City._say("вдали от кузницы тихо", not _until(func(): return not g.Stage.on.is_empty(), 7.0), g.Stage.on.get("id", ""))
	City._say("у Салима металла больше нет", not g.Masters._wares(g)["opts"].any(func(o): return "слит" in o["t"]), "")
	City._say("у кузнеца пока тоже", not g.Masters.smith(g)["opts"].any(func(o): return o["t"] == "Медь и железо"), "")
	g.hero.pos = forge + Vector2(2.5 * TS, 2.5 * TS)
	City._say("подошёл: кузнец зовёт", _until(func(): return not g.Stage.on.is_empty(), 12.0) and g.Stage.on["id"] == "kuznya_hello", g.Stage.on.get("id", ""))
	City._say("знакомство доигрывает", _until(func(): return g.Stage.on.is_empty() and T.now.is_empty(), 60.0), g.Stage.on.get("i", -1))
	City._say("цель: крюк", K.active(g) and g.Goals.left(g).any(func(q): return q["id"] == "kuznya"), g.Goals.left(g))
	City._say("второй раз не зовёт", not _until(func(): return not g.Stage.on.is_empty(), 7.0), "")
	var opt: Array = g.Masters.smith(g)["opts"].filter(func(o): return o["t"] == "Ковать крюк с верёвкой")
	City._say("у кузнеца есть работа", opt.size() == 1, "")
	opt[0]["act"].call()
	City._say("ковка началась", g.Stage.on.get("id", "") == "kuznya" and _until(_playing, 40.0), g.Stage.on.get("i", -1))
	T.quit(g)
	City._say("вышел посреди ковки: крюка нет", not g.Siab.hook and K.active(g), "")
	K.start(g)
	_until(_playing, 40.0)
	g.inp["roll"] = true
	_frame(3)
	City._say("пробел не бросает ковку", _playing(), "")
	_until(func(): return g.Stage.on["men"]["hero"]["to"] == null, 6.0)
	# перекачал: прогрев не копится, жар падает
	K.demo_hold = true
	City._say("держать без конца нельзя", _until(func(): return K.q["over"] > 0, 8.0) and K.q["step"] == 0, K.q)
	K.demo_hold = false
	# мимо такта удар не идёт
	K.q["step"] = 1
	K.q["beat"] = 0.0
	K.q["used"] = false
	g.Stage.on["men"]["hero"]["to"] = null
	g.inp["interact"] = true
	g.Stage.tick(g, 1.0 / 30.0)
	City._say("удар мимо такта не считается", K.q["hits"] == 0 and K.q["miss"] == 1, [K.q["hits"], K.q["miss"]])
	K.q["step"] = 0
	City._say("куётся целиком", play(g, 120.0), [K.q.get("step", -1), K.q.get("hits", -1)])
	City._say("восемь ударов", K.q["hits"] == K.HITS * 2, K.q["hits"])
	print("KUZNYA секунд ", snappedf(K.q["t"], 0.1), " промахов ", K.q["miss"])
	City._say("сценка доиграла", _until(func(): return g.Stage.on.is_empty() and T.now.is_empty(), 60.0), g.Stage.on.get("i", -1))
	City._say("крюк есть", g.Siab.hook and K.done(g) and T.seen(g, "kuznya"), "")
	City._say("цель убрана", g.Goals.now(g).get("id", "") != "kuznya" and not K.active(g), g.Goals.now(g))
	var menu: Array = g.Masters.smith(g)["opts"]
	City._say("кузнец продаёт металл и не куёт второй крюк", menu.any(func(o): return o["t"] == "Медь и железо") and not menu.any(func(o): return o["t"] == "Ковать крюк с верёвкой"), menu.map(func(o): return o["t"]))
	g.hero.coins = 100
	var iron: int = g.Yard.have(g, "iron")
	var metal: Array = g.Masters._metal(g)["opts"]
	metal[0]["act"].call()
	City._say("железо куплено", g.Yard.have(g, "iron") == iron + 2 and g.hero.coins == 10, [g.Yard.have(g, "iron"), g.hero.coins])
	# старое сохранение с крюком из ущелья: ковать нечего, металл продаётся
	g.story["scenes"] = ["bazaar"]
	City._say("с крюком из старого сохранения не зовут", K.done(g) and not K.waiting(g) and K.sells(g), "")
	g.Siab.hook = false
	City._say("без крюка позовут", K.waiting(g), "")
	T.force = false
	City._say("в гостях и проверках металл как раньше", K.sells(g) and g.Masters._wares(g)["opts"].any(func(o): return "слит" in o["t"]), "")
	g.story = was
	return "kuznya ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
