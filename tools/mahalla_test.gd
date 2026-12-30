extends RefCounted
# Побочка «махалля»: --scn --district=city --only=mahalla_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g
static var todo: Array = []      # ["go", куда] | ["lamp", номер] | ["take", кто] | ["torch", горит] | ["try", номер, сек] | ["spot", кто] | ["wait", сек]
static var held := 0.0
static var off_road: Array = []
static var seen_fear := 0

# дороги вора: от начала к каждому фонарю
const TO := [[], [Vector2(50.4, 24.0), Vector2(49.5, 25.4), Vector2(49.6, 30.6)], [Vector2(48.0, 33.0), Vector2(45.0, 34.0)], [Vector2(39.0, 35.8), Vector2(36.0, 35.8)],
	[Vector2(30.5, 36.0), Vector2(27.4, 35.6)], [Vector2(22.0, 36.0), Vector2(19.0, 35.8)], [Vector2(15.4, 34.8), Vector2(13.4, 33.4)],
	[Vector2(13.5, 30.0), Vector2(13.5, 25.0), Vector2(11.6, 22.8), Vector2(8.6, 22.8)]]


static func _M():
	return g.Mahalla


static func _playing() -> bool:
	return not g.Stage.on.is_empty() and g.Stage.on["play"] != null


static func _frame() -> void:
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


static func _man(k: String) -> Dictionary:
	return g.Stage.on["men"][k]


static func _hero() -> Vector2:
	return _M()._tile(_man("hero")["pos"])


static func _go(to: Vector2, near := 0.25) -> bool:
	var d: Vector2 = to - _hero()
	g.inp["move"] = d.normalized() if d.length() > near * 0.6 else Vector2.ZERO
	return d.length() <= near


static func brain() -> void:
	var M = _M()
	M.demo_hold = false
	g.inp["move"] = Vector2.ZERO
	if not todo.is_empty() and todo[0][0] == "spot" and M.q["scares"] > seen_fear:
		seen_fear = M.q["scares"]
		todo.pop_front()
		return
	if todo.is_empty() or M.q.is_empty() or M.q["fear"] > 0.0 or not M.q["take"].is_empty():
		return
	var job: Array = todo[0]
	match job[0]:
		"go":
			if _go(job[1]):
				todo.pop_front()
		"torch":
			if M.q["torch"] != job[1]:
				M.demo_torch = true
			else:
				todo.pop_front()
		"lamp":
			var i: int = job[1]
			if M.q["lit"] > i:
				if M.arrived():
					todo.pop_front()
			elif M.lamp_at(_hero()) != i:
				_go(M.LAMPS[i] + Vector2(0.55, 0.75), 0.2)
			elif M.arrived():
				M.demo_hold = true
		"try":      # держим E у фонаря, который зажечь нельзя
			if M.lamp_at(_hero()) != job[1]:
				_go(M.LAMPS[job[1]] + Vector2(0.55, 0.75), 0.2)
			else:
				M.demo_hold = true
				held += 1.0 / 30.0
				if held >= job[2]:
					held = 0.0
					todo.pop_front()
		"spot":      # с факелом прямо на глаза
			_go(M._tile(_man(job[1])["pos"]), 0.1)
		"take":
			var k: String = job[1]
			var st: String = M.q["men"][k]["st"]
			if st == "down":
				todo.pop_front()
				return
			var m := _man(k)
			var at: Vector2 = M._tile(m["pos"])
			var back: Vector2 = at - Vector2.from_angle(m["face"]) * 0.85
			if M.victim(g.Stage.on) == k:
				M.demo_hold = fmod(g.time, 0.2) < 0.1      # нажал и отпустил
			elif absf(angle_difference(m["face"], (_man("hero")["pos"] - m["pos"]).angle())) > 1.9 or _hero().distance_to(at) > 3.6:
				_go(back if _hero().distance_to(at) <= 3.6 else at - Vector2.from_angle(m["face"]) * 3.2, 0.15)
		"wait":
			held += 1.0 / 30.0
			if held >= job[1]:
				held = 0.0
				todo.pop_front()


static func play(secs: float) -> void:
	for n in int(secs * 30.0):
		if not _playing() or todo.is_empty():
			break
		if todo[0][0] == "spot" and _M().q["fear"] > 0.0:
			brain()
			break
		brain()
		var mv: Vector2 = g.inp["move"]      # как с клавиатуры: восемь сторон
		g.inp["move"] = Vector2(signf(mv.x) if absf(mv.x) > 0.38 else 0.0, signf(mv.y) if absf(mv.y) > 0.38 else 0.0).normalized()
		if n % 150 == 0:
			print("  . ", n / 30, " ", _hero().snapped(Vector2(0.1, 0.1)), " s ", snappedf(_M().q["s"], 0.1), " lit ", _M().q["lit"], " torch ", _M().q["torch"], " todo ", todo[0])
		_frame()
		check()
	g.inp["move"] = Vector2.ZERO
	_M().demo_hold = false


static func _bad(p: Vector2) -> String:
	var off: Vector2 = g.Stage.on["off"]
	var t: Vector2i = g.lvl.tile_of((off + p) * TS)
	if not g.lvl.is_floor(t.x, t.y):
		return "стена"
	return "в арыке" if g.lvl.in_arik((off + p) * TS) else ""


# никто не на стене и не в воде; семья не дальше огня и держится вместе
static func check() -> void:
	if not _playing() or _M().q.is_empty():
		return
	var M = _M()
	for k in ["hero", "mom", "aziz", "girl", "m1", "m2", "m3", "m4"]:
		var p: Vector2 = M._tile(_man(k)["pos"])
		var bad := _bad(p)
		if bad != "" and off_road.size() < 8:
			off_road.append("%s %s %s" % [k, bad, p.snapped(Vector2(0.1, 0.1))])
	if M.q["s"] > M._len(M.STOPS[M.q["lit"] - 1]) + 0.01 and off_road.size() < 8:
		off_road.append("семья ушла дальше огня")
	if M.q["fear"] <= 0.0:
		for k in ["aziz", "girl"]:
			if _man(k)["pos"].distance_to(_man("mom")["pos"]) > 2.2 * TS and off_road.size() < 8:
				off_road.append("%s отстал" % k)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	off_road = []
	seen_fear = 0
	held = 0.0
	var T = g.Tale
	var M = g.Mahalla
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight", "belt", "shard", "lavka", "remont"], "beast": false}
	g.Bosses.restore(null)
	g.Yard.fresh()
	g.Road.step = 6
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("mahalla")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant" or e.job.has("dweller"))
	var off: Vector2 = g.town.cell_off("mahalla")
	g.clock = 200.0
	g.hero.pos = M.spot(g) + Vector2(60, 40)
	City._say("днём семьи нет", not _until(func(): return not g.Stage.on.is_empty(), 6.0), g.Stage.on.get("id", ""))
	City._say("в целях есть махалля", g.Goals.left(g).any(func(o): return o["id"] == "mahalla"), "")
	g.clock = g.NIGHT_START + 30.0
	g.hero.pos = M.spot(g) + Vector2(60, 40)
	City._say("ночью мать зовёт", _until(func(): return not g.Stage.on.is_empty(), 12.0) and g.Stage.on["id"] == "mahalla", g.Stage.on.get("id", ""))
	City._say("задание началось", _until(_playing, 60.0), g.Stage.on.get("i", -1))
	T.quit(g)
	City._say("вышел посреди дела: всё заново", M.waiting(g) and g.Stage.on.is_empty() and M.job(g) == "", "")
	g.clock = g.NIGHT_START + 30.0
	T.play(g, "mahalla", g.hero.pos)
	_until(_playing, 60.0)
	g.inp["roll"] = true
	_frame()
	City._say("пробел ничего не ломает", _playing(), "")
	# дорога семьи и все проходы вора: только по мостовой, не по стенам и не по воде
	var bad: Array = []
	for k in int(M._len(M.PATH.size() - 1) * 10.0):
		var p: Vector2 = M.along(k / 10.0)
		var say := _bad(p)
		if say != "" and bad.size() < 6:
			bad.append("%s %s" % [say, p.snapped(Vector2(0.1, 0.1))])
	City._say("дорога семьи чистая", bad.is_empty(), bad)
	bad = []
	for r: Rect2 in M.AREA:
		for i in int(r.size.x / 0.2) + 2:
			for j in int(r.size.y / 0.2) + 2:
				var p := Vector2(minf(r.position.x + i * 0.2, r.end.x - 0.01), minf(r.position.y + j * 0.2, r.end.y - 0.01))
				var say := _bad(p)
				if say != "" and bad.size() < 8:
					bad.append("%s %s" % [say, p.snapped(Vector2(0.1, 0.1))])
	City._say("вору можно только по земле", bad.is_empty(), bad)
	# первый фонарь: семья идёт за огнём
	todo = TO[1].map(func(p): return ["go", p])
	todo.append(["lamp", 1])
	play(40.0)
	City._say("первый фонарь зажжён, семья дошла", M.q["lit"] == 2 and M.arrived() and M._tile(_man("mom")["pos"]).distance_to(M.PATH[M.STOPS[1]]) < 0.2, [M.q["lit"], M.q["s"], todo])
	# рядом чужой: фонарь не зажечь
	todo = TO[2].map(func(p): return ["go", p])
	todo.append(["try", 2, 2.0])
	play(30.0)
	City._say("при чужом фонарь не горит", M.q["lit"] == 2 and M.watcher(2) == "m1", [M.q["lit"], M.watcher(2)])
	# с факелом на глаза: дети испугались, всё с последнего огня
	todo = [["spot", "m1"]]
	play(30.0)
	City._say("заметили с факелом: дети испугались", M.q["scares"] == 1 and M.q["fear"] > 0.0 and M.q["lit"] == 2, [M.q["scares"], M.q["fear"]])
	_until(func(): return M.q["fear"] <= 0.0, 6.0)
	City._say("потом всё с последнего огня", _hero().distance_to(M.BACK[1]) < 0.3 and M.q["torch"] and M.q["lit"] == 2 and M.q["notice"] == 0.0, [_hero(), M.q["lit"]])
	# гасим, заходим со спины, убираем
	todo = [["torch", false], ["take", "m1"]]
	play(45.0)
	City._say("первого убрал тихо", M.q["men"]["m1"]["st"] == "down" and M.q["scares"] == 1, [M.q["men"]["m1"], M.q["scares"]])
	City._say("оттащил за стог", M._tile(_man("m1")["pos"]).distance_to(M.MEN["m1"]["cover"]) < 0.3, M._tile(_man("m1")["pos"]))
	todo = [["torch", true], ["go", Vector2(45.0, 34.4)], ["lamp", 2]]
	play(30.0)
	todo = TO[3].map(func(p): return ["go", p])
	todo.append(["lamp", 3])
	play(30.0)
	City._say("два фонаря в саду", M.q["lit"] == 4 and M.arrived(), [M.q["lit"], todo])
	todo = [["torch", false], ["go", Vector2(30.5, 36.0)], ["take", "m2"], ["torch", true], ["go", Vector2(27.4, 35.8)], ["lamp", 4]]
	play(60.0)
	City._say("второй убран, фонарь в поле горит", M.q["men"]["m2"]["st"] == "down" and M.q["lit"] == 5, [M.q["men"]["m2"]["st"], M.q["lit"], todo])
	todo = [["torch", false], ["go", Vector2(22.0, 36.0)], ["go", Vector2(19.0, 36.0)], ["take", "m3"], ["torch", true], ["go", Vector2(18.6, 36.0)], ["lamp", 5]]
	play(60.0)
	City._say("третий убран", M.q["men"]["m3"]["st"] == "down" and M.q["lit"] == 6, [M.q["men"]["m3"]["st"], M.q["lit"], todo])
	todo = TO[6].map(func(p): return ["go", p])
	todo.append(["lamp", 6])
	play(30.0)
	todo = [["torch", false], ["go", Vector2(13.5, 30.0)], ["go", Vector2(13.5, 24.4)], ["take", "m4"], ["torch", true]]
	play(60.0)
	City._say("четвёртый убран", M.q["men"]["m4"]["st"] == "down" and M.q["lit"] == 7, [M.q["men"]["m4"]["st"], M.q["lit"], todo])
	todo = [["lamp", 7], ["wait", 10.0]]
	play(40.0)
	print("MAHALLA секунд ", snappedf(M.q.get("t", -1.0), 0.1), " испугов ", M.q.get("scares", -1))
	City._say("никто не ходил по стенам и по воде, семья вместе", off_road.is_empty(), off_road)
	City._say("сценка доиграла", _until(func(): return g.Stage.on.is_empty() and T.now.is_empty(), 90.0), g.Stage.on.get("i", -1))
	City._say("задание сделано", M.done(g) and not M.waiting(g) and not g.Goals.left(g).any(func(o): return o["id"] == "mahalla"), "")
	City._say("Акмаль спрашивает, чем заняться", g.Talk.on != null and g.Talk.on["opts"].size() == 2, g.Talk.on)
	if g.Talk.on != null:
		g.Talk.on["opts"][0]["act"].call()
	g.Talk.close()
	City._say("выбрал землю", M.job(g) == "land", M.job(g))
	# награда: участок без нанятого дехканина, а полит и собран
	g.hero.coins = 5000
	var door: Dictionary = g.houses.doors.filter(func(d): return d["kind"] == "mine")[0]
	g.Yard._buy(g, door)
	var lot: Dictionary = g.Yard.lot_of(door["id"])
	lot["land"] = g.Yard.Land.OLD.duplicate()
	lot["blocks"]["2,5"] = ["bed", int(g.Yard.B.LIST["bed"]["hp"])]
	lot["beds"]["2,5"] = {"crop": "qovun", "grow": int(g.CROPS["qovun"]["days"]), "rot": false, "dry": 0, "watered": 0}
	var bank: int = g.bank
	var had: int = g.pantry.size()
	g.day_n = g.garden_day + 1
	g._garden_sync()
	City._say("сосед собрал и посадил снова", g.pantry.size() == had + 1 and lot["beds"]["2,5"]["crop"] == "qovun" and int(lot["beds"]["2,5"]["watered"]) > 0 and g.bank <= bank, [g.pantry.size() - had, lot["beds"]["2,5"], bank, g.bank])
	# скот: кормит без платы и забирает готовое
	g.story["akmal"] = "herd"
	lot["blocks"]["4,5"] = ["byre", int(g.Yard.B.LIST["byre"]["hp"])]
	g.Herd.own.clear()
	g.Herd.own.append({"kind": "hen", "name": "Хохлатка", "fed": 0, "n": 0, "ready": true})
	had = g.pantry.size()
	bank = g.bank
	g.day_n = g.garden_day + 1
	g._garden_sync()
	City._say("сосед кормит и забирает", g.pantry.size() > had and int(g.Herd.own[0]["fed"]) >= g.garden_day - 1 and g.bank == bank, [g.pantry.size() - had, g.Herd.own[0], bank, g.bank])
	g.story["scenes"] = ["bazaar"]
	g.story.erase("akmal")
	City._say("старое сохранение: позовёт ночью", M.waiting(g), "")
	T.force = false
	g.story = was
	return "mahalla ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
