extends RefCounted
# Другие звери в комнате животных: место, корм и польза, выход верхом, дикие на воле, старое сохранение, глаза друга.
# --scn --district=city --only=zoo_test
const City := preload("res://tools/city_test.gd")
const NEW := ["donkey", "horse", "camel", "goose", "pheasant", "rabbit"]
const DT := 1.0 / 60.0
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func _tick(n := 1) -> void:
	for i in n:
		g.time += DT
		g._update_play(DT)
		for k in ["roll", "throw", "interact"]:
			g.inp[k] = false


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	_all()
	return "zoo ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _quiet() -> void:
	g.enemies = []
	g.Talk.on = null
	g.scene = null
	g.inspect = null


static func _night() -> void:
	g.day_n += 1
	g._garden_sync()


static func _all() -> void:
	var H = g.Herd
	var Z = H.Zoo
	g.city_on = true
	g.jail = null
	g.save_path = "user://zoo_test.json"
	# рисунки: у каждого все стороны и все движения
	for id in NEW:
		var pic: String = id + "_f" if id in Z.RIDE else id
		var all: Array = Z.CALM[id].map(func(q): return q[0]) + ["walk"] + (["lie", "kneel"] if id == "camel" else [])
		_ok("нарисован " + id, all.all(func(a): return g.Pix != null and H.Mob.strip(pic, a) != null and H.Mob.strip(pic, a).get_height() == int(H.Mob.SIZE[pic][1]) * 5), all)
		_ok("разовые движения успевают до конца " + id, Z.CALM[id].all(func(q): return H.Mob.frames(pic, q[0]) / float(q[1]) <= Z.TURN))
		_ok("знает голос и рост " + id, g.Petting.SAY.has(id) and Z.TALL.has(id))
	for id in ["qimiz", "par", "pat"]:
		_ok("товар " + id, g.GOODS.has(g.Supply.GOOD[id]) and g.Pix.tex(g.GOODS[g.Supply.GOOD[id]]["spr"]) != null and g.Pix.tex("m_" + id) != null and g.GOODS.has("herb:" + id))
	# старое сохранение: прежние звери на месте, а чужих видов в списке нет
	H.restore({"own": [{"kind": "cow", "fed": 3, "n": 0, "ready": true}, {"kind": "hen", "fed": 3, "n": 0, "ready": false}, {"kind": "dragon", "fed": 1}], "took": {}})
	_ok("старое сохранение открылось", H.own.size() == 2 and H.own[0]["ready"] and H.own[1]["kind"] == "hen", H.own)
	H.restore({"own": range(8).map(func(_i): return {"kind": "cow", "fed": 3, "n": 0, "ready": false})})
	_ok("полный старый хлев цел", H.own.size() == 8, H.own.size())
	H.restore(null)
	# лавка с комнатой
	g.hero.coins = 9000
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	g.Yard._buy(g, d)
	var lot: Dictionary = g.Yard.lot_of(d["id"])
	var E = g.Yard.Estate
	for id in ["garden", "byre"]:
		E._ground(lot, id)
		E.set_up(g, lot, id)
	g.houses.enter(g, d)
	_tick(20)
	g.day_n = 20
	g.garden_day = 20
	g.pantry = []
	# место: большим нужно по два
	_ok("четыре места", H.cap(g) == 4)
	_ok("верблюд и лошадь", H.buy(g, "camel") is Dictionary and H.buy(g, "horse") is Dictionary and Z.full(H.own) == 4)
	_ok("полно", H.buy(g, "rabbit") is String and H.own.size() == 2)
	lot["big"]["byre"] = 2
	_ok("расширил: восемь", H.cap(g) == 8)
	for id in ["donkey", "goose", "pheasant"]:
		_ok("купил " + id, H.buy(g, id) is Dictionary)
	_ok("одно место: лошадь не войдёт, кролик войдёт", H.refuse(g, "horse") != "" and H.refuse(g, "rabbit") == "" and H.buy(g, "rabbit") is Dictionary)
	lot["big"]["byre"] = 3
	E.set_up(g, lot, "byre3")
	g.houses.enter(g, d)
	_ok("двенадцать", H.cap(g) == 12)
	for n in 5:
		H.add(g, "goat")
	H.own.resize(6)
	for n in 6:
		H.own.append({"kind": "rabbit", "fed": 0, "n": 0, "ready": false})
	_ok("кроликов больше шести не держат", H.refuse(g, "rabbit") != "" and "хватит" in H.refuse(g, "rabbit"), H.refuse(g, "rabbit"))
	H.own.resize(6)
	H.live = {}
	_ok("все шестеро", H.own.map(func(a): return a["kind"]) == ["camel", "horse", "donkey", "goose", "pheasant", "rabbit"], H.own)
	# ходят, не выходя и не налезая друг на друга
	var worst := 9.9
	var walked := {}
	for t in 1500:
		g.time += DT
		H.tick(g, DT)
		for i in H.live:
			var a: Dictionary = H.live[i]
			if a["walk"]:
				walked[i] = true
			for j in H.live:
				if int(j) > int(i):
					var b: Dictionary = H.live[j]
					var v: Vector2 = a["pos"] - b["pos"]
					worst = minf(worst, Vector2(v.x, v.y * 1.6).length() / (float(H.KIND[a["kind"]]["size"]) + float(H.KIND[b["kind"]]["size"])))
	_ok("все прошлись", walked.size() == 6, walked)
	_ok("не налезают", worst > 0.7, worst)
	_ok("в загоне", H.live.values().all(func(a): return H._ok(g, lot, a["pos"])), H.live)
	# верблюд ложится, встаёт и только потом идёт
	var c: Dictionary = H.live[0]
	c.merge({"walk": false, "nap": 3.0, "t": 0.5, "down": 0.0}, true)
	var top := 0.0
	var slid := false
	for t in 420:
		var was: Vector2 = c["pos"]
		H.tick(g, DT)
		top = maxf(top, c.get("down", 0.0))
		slid = slid or c.get("down", 0.0) > 0.0 and c["pos"] != was
	_ok("верблюд лёг и встал, лёжа не едет", top >= 1.0 and c["down"] == 0.0 and not slid, [top, c["down"], slid])
	# осёл поит грядки, остальные отдариваются
	var beds: Array = lot["beds"].keys()
	for k in beds:
		lot["beds"][k].merge({"crop": "sabzi", "grow": 0, "dry": 0, "watered": 0, "rot": false}, true)
	_night()
	_ok("осёл напоил", beds.filter(func(k): return int(lot["beds"][k]["watered"]) == 20).size() == mini(beds.size(), Z.BEDS), [beds.size(), lot["beds"]])
	_ok("кумыс с утра", H.own[1]["ready"] and not H.own[2]["ready"], H.own)
	for n in 2:
		for a in H.own:
			a["fed"] = g.day_n
		_night()
	_ok("на третье утро все, кроме осла", H.own.map(func(a): return a["ready"]) == [true, true, false, true, true, true], H.own)
	_tick(2)
	for q in [[0, "jun", 3], [1, "qimiz", 1], [3, "par", 1], [4, "pat", 1], [5, "par", 2]]:
		_ok("взял %s: %s" % [H.own[q[0]]["kind"], q[1]], H.take(g, q[0]) and g.den.have(g, q[1]) == q[2], g.pantry)
	g.hunger = 20.0
	g.pantry = g.pantry.filter(func(it): return it["id"] != "qimiz")
	_ok("пух и перья не едят", not g._eat_pantry())
	g.pantry = [{"id": "qimiz", "day": g.day_n}]
	_ok("кумыс пьют", g._eat_pantry() and g.hunger > 20.0, g.hunger)
	# верхом
	for a in H.own:
		a["fed"] = g.day_n
	var pen: int = g.pen.size()
	_ok("вывел лошадь", Z.lead(g, H.own[1]) and Z.away(g, H.own[1]) and g.hero.pets.size() == 1)
	_ok("вторую сразу не вывести", not Z.lead(g, H.own[2]))
	_ok("в сохранении она в хлеву, а не в загоне логова", g._pen_with_walkers().size() == pen and H.data()["own"].size() == 6 and not JSON.stringify(H.data()).contains("pet"))
	g.houses.leave(g)
	_tick(5)
	_quiet()
	var p: Dictionary = g.hero.pets[0]
	_ok("ждёт рядом на улице", p["pos"].distance_to(g.hero.pos) < 120.0, p["pos"].distance_to(g.hero.pos))
	_ok("груза влезает больше", g.Yard.cap(g) == g.Yard.CARRY + 34, g.Yard.cap(g))
	var t: Dictionary = g.Steed.near(g)
	_ok("можно сесть", "верхом" in String(t.get("label", "")), t)
	g.Steed.mount(g, p)
	_tick(3)
	_ok("едет", g.Steed.on(g.hero))
	g.Steed.dismount(g)
	g.houses.enter(g, d)
	_tick(5)
	_ok("завёл обратно", Z.home(g) and g.hero.pets.is_empty() and not Z.away(g, H.own[1]))
	Z.lead(g, H.own[0])
	g._pets_home()
	_ok("поймали вора: верблюд сам дома", not Z.out(g) and g.pen.size() == pen and H.own.size() == 6)
	# что видит друг
	var b: Array = Z.brief(H.own, g.day_n)
	lot["herd"] = b
	var over: Dictionary = g.Yard.clean(JSON.parse_string(JSON.stringify(lot)))
	_ok("друг получает тех же зверей", over["herd"] == b and b.size() == 6, over.get("herd"))
	over["own"] = "Друг"
	_ok("и видит их в чужой лавке", H.here(g, over).size() == 6 and H.pen_of(g, over) != "" and H.here(g, over)[4]["kind"] == "pheasant")
	lot["herd"] = [["dragon", 1], ["hen", 77], "x", ["goose"]]
	_ok("мусор по сети не проходит", g.Yard.clean(lot)["herd"] == [["hen", 2]], g.Yard.clean(lot)["herd"])
	lot.erase("herd")
	# дикие: спугнул бегом, поймал крадучись
	g.houses.leave(g)
	_tick(3)
	_quiet()
	for kind in ["rabbit", "pheasant", "goose"]:
		var list: Array = g.town.props_all.filter(func(q): return q.get("farm", "") == kind)
		_ok("на воле есть " + kind, not list.is_empty())
		if list.is_empty():
			continue
		var w: Dictionary = list[0]
		_ok("стоит на земле " + kind, g.lvl.is_floor(floori(w["pos"].x / 48.0), floori((w["pos"].y - 4.0) / 48.0)), w["pos"] / 48.0)
		print("ДИКИЕ ", kind, " ", list.map(func(q): return q["pos"] / 48.0), " ", g.town.cell_of("village").get("at", ""), " ", g.town.cell_of("village").keys())
		g.hero.pos = w["pos"] + Vector2(-60, 0)
		g.hero.moving = true
		g.hero.sneaking = false
		H._wild(g, w, DT)
		_ok("заметил бегущего " + kind, w.get("scare", 0.0) > 0.0 and w["walk"] == (kind != "goose"), w)
		w["scare"] = 0.0
		w["walk"] = false
		w["t"] = 9.0
		g.hero.sneaking = true
		H._wild(g, w, DT)
		_ok("крадущегося не боится " + kind, w["scare"] == 0.0)
		g.hero.sneaking = false
		g.hero.moving = false
		_quiet()
		g.wanted = false
		g.hero.pos = w["pos"] + Vector2(-26, 4)
		H.own.resize(5)
		_tick(2)
		_quiet()
		g.hero.ride = null
		g.wanted = false
		w.merge({"walk": false, "t": 9.0, "scare": 0.0}, true)
		g.hero.pos = w["pos"] + Vector2(-26, 4)
		var near: Dictionary = H.near(g)
		_ok("подсказка " + kind, String(near.get("label", "")).begins_with("Поймать"), [near, H.refuse(g, kind), g.hero.ride, g.hero.dead, g.wanted, g.houses.on, w in g.props, H.gone(g, w), g.foreign, g.hero.carry, g.hero.pos.distance_to(w["pos"])])
		if not near.is_empty():
			near["obj"]["use"].call(g, null)
			_ok("поймал " + kind, H.own.size() == 6 and H.own[5]["kind"] == kind and H.gone(g, w), H.own)
	# гусь и воришки
	for a in H.own:
		a["fed"] = g.day_n
	_ok("гусь сторожит, фазан на виду", Z.has(g, "goose") and Z.has(g, "pheasant"))
	H.restore(null)
	_ok("без них никого", not Z.has(g, "goose") and not Z.out(g))
