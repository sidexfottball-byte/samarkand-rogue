extends RefCounted
# Побочка «кишлак»: --scn --district=city --only=kishlak_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g
static var off_road: Array = []
static var todo: Array = []      # ["go", куда] | ["up", заслонка] | ["down", заслонка] | ["wait", сек]
static var held := 0.0
static var lost := false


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
	return g.Kishlak._tile(g.Stage.on["men"]["hero"]["pos"])


static func _go(to: Vector2) -> bool:
	var d: Vector2 = to - _hero()
	g.inp["move"] = d.normalized() if d.length() > 0.12 else Vector2.ZERO
	return d.length() <= 0.25


# дороги между заслонками
const FIELD := [Vector2(16.5, 28.65)]
const FIELD_TO_STREET := [Vector2(16.7, 28.6), Vector2(16.7, 20.5), Vector2(11.5, 20.0), Vector2(11.4, 18.65)]
const STREET_TO_HEAD := [Vector2(11.3, 18.6), Vector2(11.3, 12.0), Vector2(11.3, 6.65)]


static func brain(gm) -> void:
	var K = gm.Kishlak
	K.demo_hold = false
	gm.inp["move"] = Vector2.ZERO
	if todo.is_empty() or K.q.is_empty() or K.q["follow"] > 0.0 or K.q["look"] > 0.0:
		return
	var job: Array = todo[0]
	match job[0]:
		"go":
			if _go(job[1]):
				todo.pop_front()
		"up", "down":
			var i: int = job[1]
			var want: bool = job[0] == "up"
			if K.q["open"][i] == want:
				todo.pop_front()
			elif _hero().distance_to(K.GATES[i]) > 0.7:
				_go(K.GATES[i])
			else:
				K.demo_hold = true
		"wait":
			held += 1.0 / 30.0
			if held >= job[1]:
				held = 0.0
				todo.pop_front()


static func play(gm, secs: float) -> void:
	for n in int(secs * 30.0):
		if not _playing() or todo.is_empty():
			break
		brain(gm)
		# как с клавиатуры: только восемь сторон
		var mv: Vector2 = gm.inp["move"]
		gm.inp["move"] = Vector2(signf(mv.x) if absf(mv.x) > 0.38 else 0.0, signf(mv.y) if absf(mv.y) > 0.38 else 0.0).normalized()
		if n % 150 == 0:
			print("  . ", n / 30, " ", _hero().snapped(Vector2(0.1, 0.1)), " front ", snappedf(gm.Kishlak.q["front"], 0.1), " open ", gm.Kishlak.q["open"], " todo ", todo[0] if not todo.is_empty() else "")
		gm.time += 1.0 / 30.0
		gm.Stage.tick(gm, 1.0 / 30.0)
		gm.Tale.after(gm)
		check_feet(gm)
	gm.inp["move"] = Vector2.ZERO
	gm.Kishlak.demo_hold = false


# вор не на стене, не под фасадом и не в воде
static func check_feet(gm) -> void:
	if not _playing() or gm.Kishlak.q.is_empty():
		return
	var p := _hero()
	var K = gm.Kishlak
	if K.q["grab"] >= 0 and K.q["p"][K.q["grab"]] > 0.5 and (gm.Stage.on["at"] as Vector2).distance_to(gm.Stage.on["men"]["hero"]["pos"]) > 4.0 * TS:
		lost = true      # вор тянет заслонку, а камера смотрит мимо
	var bad := _bad_spot(gm, p)
	if bad != "" and off_road.size() < 6:
		off_road.append("%s %s" % [bad, p.snapped(Vector2(0.1, 0.1))])


static func _bad_spot(gm, p: Vector2) -> String:
	var K = gm.Kishlak
	var off: Vector2 = gm.Stage.on["off"]
	for d: Vector2 in [Vector2.ZERO, Vector2(0, -0.4), Vector2(-0.3, 0), Vector2(0.3, 0)]:
		var t: Vector2i = gm.lvl.tile_of((off + p + d) * TS)
		if not gm.lvl.is_floor(t.x, t.y):
			return "стена"
	var t := Vector2i(p.floor())
	if not K.net().has(t):
		return ""
	var plank: bool = K.GATES.any(func(w): return t == Vector2i(w.floor())) or t.y == 22 and t.x in [15, 16, 17]
	if plank:
		return ""
	var u := p - Vector2(t) - Vector2(0.5, 0.5)
	var mask: int = K._mask(t)
	for a in [[1, Vector2(0, -1)], [2, Vector2(1, 0)], [4, Vector2(0, 1)], [8, Vector2(-1, 0)]]:
		if mask & a[0] and maxf(absf(u.dot(Vector2(-a[1].y, a[1].x))), -u.dot(a[1])) < 0.2:
			return "в арыке"
	return ""


static func bad_ground(gm) -> Array:
	var bad: Array = []
	for r: Rect2 in gm.Kishlak.AREA:
		for i in int(r.size.x / 0.1) + 2:
			for j in int(r.size.y / 0.1) + 2:
				var p := Vector2(minf(r.position.x + i * 0.1, r.end.x - 0.01), minf(r.position.y + j * 0.1, r.end.y - 0.01))
				var say := _bad_spot(gm, p)
				if say != "" and bad.size() < 6:
					bad.append("%s %s" % [say, p.snapped(Vector2(0.1, 0.1))])
	return bad


const SPOTS := 162      # точки поля для счёта: 18 по ширине, 9 по высоте


static func _green(gm) -> int:
	var n := 0
	for i in 18:
		for j in 9:
			if gm.Kishlak.stage_at(gm, Vector2(4.5 + i * 1.5, 27.6 + j * 1.5)) > 0:
				n += 1
	return n


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	off_road = []
	lost = false
	var T = g.Tale
	var K = g.Kishlak
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight", "belt", "shard", "lavka", "remont"], "beast": false}
	g.Bosses.restore(null)
	g.Yard.fresh()
	g.Road.step = 6
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("village")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant" or e.job.has("master") or e.job.has("kin") or e.job.has("dweller"))
	g.clock = 200.0
	var off: Vector2 = g.town.cell_off("village")
	g.hero.pos = (off + Vector2(50, 20)) * TS
	City._say("далеко от Умида тихо", not _until(func(): return not g.Stage.on.is_empty(), 6.0), g.Stage.on.get("id", ""))
	City._say("поле сохнет", K.dry(g) and _green(g) == 0, _green(g))
	City._say("у Умида пока нет дела с водой", not g.Dwellers._menu(g, "umid").any(func(o): return o["t"] == "Пустить воду"), "")
	g.hero.pos = K.spot(g) + Vector2(40, 30)
	City._say("подошёл: Умид зовёт", _until(func(): return not g.Stage.on.is_empty(), 12.0) and g.Stage.on["id"] == "kishlak_hello", g.Stage.on.get("id", ""))
	City._say("знакомство доигрывает", _until(func(): return g.Stage.on.is_empty() and T.now.is_empty(), 60.0), g.Stage.on.get("i", -1))
	City._say("цель: кишлак", K.active(g) and g.Goals.left(g).any(func(q): return q["id"] == "kishlak"), g.Goals.left(g))
	# ---- Умида не убить (31.12): упал, встал и убежал, дело не стоит до утра
	var umid: Array = g.enemies.filter(func(e): return e.job.get("dweller", "") == "umid")
	City._say("Умид на улице", umid.size() == 1, umid.size())
	if umid.size() == 1:
		var u = umid[0]
		var stat: int = g.stat["kills"]
		for silent in [false, true]:
			g.hero.hp = 6      # побитого Умида видели люди: вора не должны свалить посреди проверки
			g.hero.inv_t = 99.0
			if silent:
				g._kill_enemy(u, true)
			else:
				g._hurt_enemy(u, 99, Vector2.RIGHT, 0.0)
			City._say("Умид упал", u.dead and u.job.has("faint") and g.stat["kills"] == stat, [u.dead, u.job.has("faint")])
			City._say("Умид встал", _until(func(): return not u.dead, g.FAINT + 3.0) and u.hp > 0 and not u.job.has("faint") and u.state == "flee", [u.dead, u.hp, u.state, u.job.get("faint"), u in g.enemies, u.gone, silent, g.mode, g.inspect != null, g.Talk.on != null, g.hero.dead, g.jail != null, g.wanted, g.Stage.on.get("id", ""), g.pause.open, g.scene != null])
		g.Witness.know.clear()
		g.Witness.runs.clear()
		g.Witness.cries.clear()
		g.wanted = false
		var x = g._civ("citizen", "citizen", g.hero.pos + Vector2(500, 0))
		g._kill_enemy(x, true)
		City._say("обычный прохожий падает насовсем", x.dead and not x.job.has("faint"))
		g.enemies.erase(x)
		u.state = "cell"
		u.pos = K.spot(g)
		g.hero.pos = u.pos + Vector2(40, 30)
	var opt: Array = g.Dwellers._menu(g, "umid").filter(func(o): return o["t"] == "Пустить воду")
	City._say("у Умида есть дело", opt.size() == 1, "")
	opt[0]["act"].call()
	City._say("задание началось", g.Stage.on.get("id", "") == "kishlak" and _until(_playing, 40.0), g.Stage.on.get("i", -1))
	T.quit(g)
	City._say("вышел посреди дела: всё заново", K.active(g) and g.Stage.on.is_empty(), "")
	K.start(g)
	_until(_playing, 40.0)
	g.inp["roll"] = true
	_frame(3)
	City._say("пробел ничего не ломает", _playing(), "")
	var bad := bad_ground(g)
	City._say("ходить можно только по земле и мосткам", bad.is_empty(), bad)
	# сперва среднюю: вода упрётся в закрытую нижнюю и выйдет из берегов
	todo = FIELD_TO_STREET.map(func(p): return ["go", p])
	todo.append_array([["up", 1], ["wait", 4.0]])
	play(g, 40.0)
	City._say("открыл не ту: у поля разлив", K.q["open"][1] and K.spill(K.q["open"], K.q["front"]) == 2 and K.q["puddle"][2] > 0.9 and K.q["spills"] == 1, [K.q["open"], K.q["front"], K.q["puddle"]])
	todo = [["down", 1], ["wait", 3.0]]
	play(g, 20.0)
	City._say("опустил обратно: лужа ушла", not K.q["open"][1] and K.q["puddle"][2] < 0.05 and K.spill(K.q["open"], K.q["front"]) < 0, [K.q["open"], K.q["puddle"]])
	# и верхнюю раньше средней: разлив на улице
	todo = STREET_TO_HEAD.map(func(p): return ["go", p])
	todo.append_array([["up", 0], ["wait", 3.0]])
	play(g, 30.0)
	City._say("верхнюю раньше: разлив на улице", K.spill(K.q["open"], K.q["front"]) == 1 and K.q["puddle"][1] > 0.9, [K.q["open"], K.q["puddle"]])
	todo = [["down", 0], ["wait", 2.0]]
	play(g, 20.0)
	City._say("опустил верхнюю", not K.q["open"][0] and K.q["puddle"][1] < 0.05, K.q["puddle"])
	# по порядку: у поля, на улице, у истока
	var back: Array = STREET_TO_HEAD.duplicate()
	back.reverse()
	var back2: Array = FIELD_TO_STREET.duplicate()
	back2.reverse()
	todo = (back + back2).map(func(p): return ["go", p])
	todo.append_array([["up", 2], ["wait", 1.0]])
	play(g, 60.0)
	City._say("нижняя открыта: пока сухо", K.q["open"][2] and K.q["front"] < K.gate_s(1) + 0.01, K.q["front"])
	todo = FIELD_TO_STREET.map(func(p): return ["go", p])
	todo.append_array([["up", 1], ["wait", 4.0]])
	play(g, 40.0)
	var some := _green(g)
	City._say("средняя: вода пошла, но мало", some > 8 and some < SPOTS * 2 / 3 and K.spill(K.q["open"], K.q["front"]) < 0, [some, SPOTS])
	todo = STREET_TO_HEAD.map(func(p): return ["go", p])
	todo.append_array([["up", 0], ["wait", 20.0]])
	play(g, 16.0)
	var wet := _green(g)
	City._say("всё поле зазеленело", wet == SPOTS, [wet, SPOTS])
	print("KISHLAK секунд ", snappedf(K.q.get("t", -1.0), 0.1), " разливов ", K.q.get("spills", -1))
	City._say("вор не ходил по стенам и по воде", off_road.is_empty(), off_road)
	City._say("камера идёт за вором", not lost, "")
	City._say("сценка доиграла", _until(func(): return g.Stage.on.is_empty() and T.now.is_empty(), 90.0), g.Stage.on.get("i", -1))
	City._say("задание сделано", K.done(g) and not K.active(g) and not K.dry(g) and g.Goals.now(g).get("id", "") != "kishlak", g.Goals.now(g))
	City._say("второй раз не предлагает", not g.Dwellers._menu(g, "umid").any(func(o): return o["t"] == "Пустить воду"), "")
	# награда: политая грядка за день растёт на два
	g.hero.coins = 5000
	var door: Dictionary = g.houses.doors.filter(func(d): return d["kind"] == "mine")[0]
	g.Yard._buy(g, door)
	var lot: Dictionary = g.Yard.lot_of(door["id"])
	lot["land"] = g.Yard.Land.OLD.duplicate()
	lot["blocks"]["2,5"] = ["bed", int(g.Yard.B.LIST["bed"]["hp"])]
	lot["beds"]["2,5"] = {"crop": "qovun", "grow": 0, "rot": false, "dry": 0, "watered": g.garden_day}
	g.day_n = g.garden_day + 1
	g._garden_sync()
	City._say("урожай вдвое быстрее", int(lot["beds"]["2,5"]["grow"]) == 2, lot["beds"]["2,5"])
	g.story["scenes"] = ["bazaar"]
	City._say("старое сохранение: позовёт, поле сохнет", K.waiting(g) and K.dry(g), "")
	T.force = false
	g.story = was
	return "kishlak ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
