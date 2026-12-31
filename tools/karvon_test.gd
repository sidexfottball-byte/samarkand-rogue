extends RefCounted
# Побочка «караван-сарай»: --scn --district=city --only=karvon_test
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


static func _hero() -> Vector2:
	var K = g.Karvon
	return K._tile(g.Stage.on["men"]["hero"]["pos"])


static func _go(to: Vector2, sneak := false) -> bool:
	var d: Vector2 = to - _hero()
	g.inp["move"] = d.normalized() if d.length() > 0.12 else Vector2.ZERO
	g.inp["sneak"] = sneak
	return d.length() <= 0.25


static var way: Array = []
static var mind_spot := 0
const HIDE1 := Vector2(10.2, 46.35)
const HIDE2 := Vector2(6.8, 46.4)
static var nearest := 99.0      # как близко к вору оказался убегающий
static var off_road: Array = []      # кто и где залез на стену или фасад


# никто не на стене и не под самым фасадом; верблюд шириной с полплитки в каждую сторону от середины
static func clear_of_walls(gm) -> void:
	var K = gm.Karvon
	var on: Dictionary = gm.Stage.on
	if on.is_empty() or on["play"] == null or K.q.get("step", "final") == "final":
		return
	var who := [["вор", on["men"]["hero"]["pos"], 0.35]]
	if not on["men"]["thief"].has("gone"):
		who.append(["воришка", on["men"]["thief"]["pos"], 0.35])
	for i in 3:
		who.append(["верблюд %d" % (i + 1), K.q["camels"][i]["pos"], 0.55])
		if i > 0:      # и весь повод между верблюдами идёт по мостовой
			for k in 9:
				who.append(["повод %d" % (i + 1), (K.q["camels"][i]["pos"] as Vector2).lerp(K.q["camels"][i - 1]["pos"], k / 8.0), 0.0])
	for w in who:
		for d: Vector2 in [Vector2.ZERO, Vector2(0, -0.4), Vector2(-w[2], 0), Vector2(w[2], 0)]:
			var t: Vector2i = gm.lvl.tile_of((w[1] as Vector2) + d * TS)
			if not gm.lvl.is_floor(t.x, t.y):
				var say: String = "%s %s (%s)" % [w[0], K._tile(w[1]).snapped(Vector2(0.1, 0.1)), K.q["step"]]
				if off_road.size() < 6 and not off_road.any(func(o): return String(o).begins_with(w[0])):
					off_road.append(say)
static var mind := ""


# игрок-автомат: ведёт, идёт по следу, ждёт пока не смотрят, берёт тюк, возвращает, гладит верблюда
static func brain(gm) -> void:
	var K = gm.Karvon
	var q: Dictionary = K.q
	var step: String = q["step"]
	K.demo_hold = false
	if step != mind:
		mind = step
		match step:
			"lead":
				way = [Vector2(23.6, 43.0), Vector2(23.6, 51.2), Vector2(32.0, 51.2), Vector2(32.0, 35.2)] if not q["cut"] else [Vector2(32.0, 35.2)] if _hero().x > 29.0 else [Vector2(32.0, 51.2), Vector2(32.0, 35.2)]
				if q["cut"] and _hero().x < 25.0:      # сначала вниз по переулку, потом вправо
					way.push_front(Vector2(23.6, 51.2))
			"trail":
				way = [Vector2(22.45, 50.4), Vector2(22.45, 43.2), Vector2(12.0, 43.0), Vector2(10.9, 43.9), Vector2(10.9, 46.3)] if _hero().x > 12.0 else [Vector2(10.9, 46.3)]
				mind_spot = 0
			"back":
				way = [Vector2(10.9, 46.3), Vector2(10.9, 43.6), Vector2(12.0, 43.0), Vector2(22.45, 43.2)]
	match step:
		"lead":
			if not way.is_empty() and _go(way[0]):
				way.pop_front()
		"stub":
			var c0: Dictionary = q["camels"][0]
			var head: Vector2 = K._tile(c0["pos"] + c0["dir"] * 40.0)
			if _hero().distance_to(head) > 1.2:
				_go(head)
			else:
				gm.inp["move"] = Vector2.ZERO
				K.demo_hold = true
		"trail":
			var fresh: bool = q["watch"] == "away" and q["watch_t"] < 0.3
			var h := _hero()
			if not way.is_empty():
				if _go(way[0], h.x < 12.0):
					way.pop_front()
			elif not q["on_stand"]:
				gm.inp["move"] = Vector2.ZERO
			elif mind_spot == 0:          # за первым тюком
				if _go(HIDE1, true) and fresh:
					mind_spot = 1
			elif mind_spot == 1:          # перебежка ко второму
				if _go(HIDE2, true) and fresh:
					mind_spot = 2
			elif mind_spot == 2:
				if _go(Vector2(5.6, 46.35), true):
					mind_spot = 4
			else:
				_go(Vector2(3.6, 45.45), true)
				if h.distance_to(K.STAND) < 1.2:
					gm.inp["move"] = Vector2.ZERO
					K.demo_hold = true
		"take":
			gm.inp["move"] = Vector2.ZERO
			K.demo_hold = true
		"back":
			var c3: Vector2 = K._tile(q["camels"][2]["pos"])
			var fresh: bool = q["watch"] == "away" and q["watch_t"] < 1.2
			if mind_spot == 4:            # обратно за второй тюк сразу
				if _go(Vector2(5.6, 46.35), true):
					mind_spot = 5
			elif mind_spot == 5:
				if _go(HIDE2, true):
					mind_spot = 6
			elif mind_spot == 6:
				gm.inp["move"] = Vector2.ZERO
				if fresh:
					mind_spot = 7
			elif mind_spot == 7:
				if _go(HIDE1, true):
					mind_spot = 8
			elif not way.is_empty():
				if _go(way[0], _hero().x < 12.0):
					way.pop_front()
			else:
				_go(c3 + Vector2(-0.8, 0.0))
				if _hero().distance_to(c3) < 1.6:
					gm.inp["interact"] = true
		"rope":
			var c0: Dictionary = q["camels"][0]
			var head: Vector2 = K._tile(c0["pos"] + c0["dir"] * 40.0)
			# к морде первого идёт сбоку, а не сквозь караван
			_go(Vector2(22.45, head.y + 0.1) if _hero().y < head.y - 0.4 else head)
			if _hero().distance_to(head) < 1.0:
				gm.inp["interact"] = true
		_:
			gm.inp["move"] = Vector2.ZERO


# и всё место, куда вообще можно зайти (не только путь автомата), лежит на мостовой с тем же запасом
static func bad_ground(gm) -> Array:
	var K = gm.Karvon
	var off: Vector2 = gm.Stage.on["off"]
	var bad: Array = []
	for pair in [[K.TRACK, 0.55], [K.ROAD, 0.35], [K.YARD, 0.35]]:
		for r: Rect2 in pair[0]:
			for i in int(r.size.x / 0.1) + 2:
				for j in int(r.size.y / 0.1) + 2:
					var p := Vector2(minf(r.position.x + i * 0.1, r.end.x - 0.01), minf(r.position.y + j * 0.1, r.end.y - 0.01))
					for d: Vector2 in [Vector2.ZERO, Vector2(0, -0.4), Vector2(-pair[1], 0), Vector2(pair[1], 0)]:
						var t: Vector2i = gm.lvl.tile_of((off + p + d) * TS)
						if not gm.lvl.is_floor(t.x, t.y) and bad.size() < 4:
							bad.append((p + d).snapped(Vector2(0.1, 0.1)))
	return bad


static func play(gm, secs: float, until := "") -> bool:
	for n in int(secs * 30.0):
		if not _playing() or until != "" and gm.Karvon.q["step"] == until:
			break
		brain(gm)
		# как с клавиатуры: только восемь сторон, чтобы тест застревал там же, где застрял бы игрок
		var mv: Vector2 = gm.inp["move"]
		gm.inp["move"] = Vector2(signf(mv.x) if absf(mv.x) > 0.38 else 0.0, signf(mv.y) if absf(mv.y) > 0.38 else 0.0).normalized()
		if n % 150 == 0:
			var q: Dictionary = gm.Karvon.q
			print("  . ", n / 30, " ", q["step"], " ", gm.Karvon._tile(gm.Stage.on["men"]["hero"]["pos"]), " ", q["watch"], " ", snappedf(q["watch_t"], 0.1), " way ", way, " stand ", q["on_stand"])
		var e: bool = gm.inp["interact"]
		gm.time += 1.0 / 30.0
		gm.Stage.tick(gm, 1.0 / 30.0)
		gm.Tale.after(gm)
		clear_of_walls(gm)
		if gm.Karvon.q.get("step", "") in ["cut", "trail"] and gm.Karvon.q.get("watch", "") == "run":
			nearest = minf(nearest, gm.Karvon._tile(gm.Stage.on["men"]["thief"]["pos"]).distance_to(_hero()))
		if e:
			gm.inp["interact"] = false
	gm.inp["move"] = Vector2.ZERO
	gm.inp["sneak"] = false
	gm.Karvon.demo_hold = false
	return not _playing() if until == "" else gm.Karvon.q.get("step", "") == until


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	mind = ""
	off_road = []
	var T = g.Tale
	var K = g.Karvon
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight", "belt", "shard", "lavka", "remont"], "beast": false}
	g.Bosses.restore(null)
	g.Yard.fresh()
	g.Road.step = 6
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("caravan")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant" or e.job.has("master") or e.job.has("kin") or e.job.has("dweller"))
	g.clock = 200.0
	var off: Vector2 = g.town.cell_off("caravan")
	g.hero.pos = (off + Vector2(22, 34)) * TS + Vector2(0, 460)
	City._say("далеко от Сардора тихо", not _until(func(): return not g.Stage.on.is_empty(), 6.0), g.Stage.on.get("id", ""))
	City._say("у Сардора пока нет каравана", not g.Dwellers._menu(g, "sardor").any(func(o): return o["t"] == "Вести караван"), "")
	g.hero.pos = (off + Vector2(32, 28.5)) * TS
	City._say("подошёл: Сардор зовёт", _until(func(): return not g.Stage.on.is_empty(), 12.0) and g.Stage.on["id"] == "karvon_hello", g.Stage.on.get("id", ""))
	City._say("знакомство доигрывает", _until(func(): return g.Stage.on.is_empty() and T.now.is_empty(), 60.0), g.Stage.on.get("i", -1))
	City._say("цель: караван", K.active(g) and g.Goals.left(g).any(func(q): return q["id"] == "karvon"), g.Goals.left(g))
	var opt: Array = g.Dwellers._menu(g, "sardor").filter(func(o): return o["t"] == "Вести караван")
	City._say("у Сардора есть дело", opt.size() == 1, "")
	opt[0]["act"].call()
	City._say("караван вышел", g.Stage.on.get("id", "") == "karvon" and _until(_playing, 40.0), g.Stage.on.get("i", -1))
	T.quit(g)
	City._say("вышел посреди пути: всё заново", K.active(g) and g.Stage.on.is_empty(), "")
	K.start(g)
	_until(_playing, 40.0)
	g.inp["roll"] = true
	_frame(3)
	City._say("пробел не бросает караван", _playing(), "")
	var bad := bad_ground(g)
	City._say("ходить можно только по мостовой, с запасом от стен и фасадов", bad.is_empty(), bad)
	mind = ""
	City._say("до переулка тюк срезают", play(g, 60.0, "cut"), [K.q["step"], _hero(), K._tile(K.q["camels"][2]["pos"])])
	var cut_at := _hero()
	nearest = 99.0
	City._say("бежит с тюком, сыплются специи", play(g, 30.0, "trail") and K.q["watch"] == "run", K.q["step"])
	var th: Dictionary = g.Stage.on["men"]["thief"]
	City._say("убегает назад, прочь от вора, а не мимо", nearest > 4.0 and K._tile(th["pos"]).x < cut_at.x - 8.0, [nearest, K._tile(th["pos"]), cut_at])
	City._say("тюк на подставке", _until(func(): return K.q["on_stand"], 20.0) and K.q["clue"].size() > 20 and K.q["torn"], [K.q["put"], K.q["clue"].size()])
	# на глазах у него: заметит
	var m: Dictionary = g.Stage.on["men"]["hero"]
	K.q["watch"] = "look"
	K.q["watch_t"] = 0.0
	m["pos"] = K._at(K.STAND + Vector2(1.2, 0.1))
	City._say("заметил и прогнал", _until(func(): return K.q["fails"] == 1, 3.0), [K.q["seen"], K.q["watch"]])
	City._say("снова у входа, тюк на месте", _until(func(): return K.q["caught"] == 0.0, 4.0) and _hero().distance_to(K.ENTRY) < 0.6 and K.q["on_stand"], _hero())
	mind = ""
	City._say("караван доходит", play(g, 200.0), [K.q.get("step", ""), _hero(), K.q.get("fails", 0)])
	print("KARVON секунд ", snappedf(K.q["t"], 0.1), " замечен ", K.q["fails"], " раз, гладил ", K.q["stub"])
	City._say("по дороге гладил верблюда", K.q["stub"] == "gone", K.q["stub"])
	City._say("никто не шагал по стенам и фасадам", off_road.is_empty(), off_road)
	City._say("сценка доиграла", _until(func(): return g.Stage.on.is_empty() and T.now.is_empty(), 80.0), g.Stage.on.get("i", -1))
	City._say("задание сделано", K.done(g) and not K.active(g) and g.Goals.now(g).get("id", "") != "karvon", g.Goals.now(g))
	City._say("второй раз не предлагает", not g.Dwellers._menu(g, "sardor").any(func(o): return o["t"] == "Вести караван"), "")
	var lot := {"shop": g.Shop.fresh()}
	City._say("в нужный день привозит редкое", K.bring(g, lot, 5) != "" and lot["shop"]["goods"].size() == 1 and g.GOODS[lot["shop"]["goods"][0]["id"]]["price"] >= 40, lot["shop"]["goods"])
	City._say("в другой день не везёт", K.bring(g, lot, 6) == "", "")
	g.story["scenes"] = ["bazaar"]
	City._say("старое сохранение: позовёт, ничего не везёт", K.waiting(g) and K.bring(g, lot, 5) == "", "")
	T.force = false
	g.story = was
	return "karvon ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
