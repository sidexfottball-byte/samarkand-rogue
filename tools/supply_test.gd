extends RefCounted
# Добыча и огород: страница, где что взять, грядки, урожай на прилавок, цели. --scn --district=city --only=supply_test
const City := preload("res://tools/city_test.gd")
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	City._fresh("village")
	var S = g.Supply
	var G = g.Goals
	for m in [S, G, G.Kin, g.Yard, g.Works, g.Way]:
		m.restore(null)
	for id in G.Kin.LIST:
		G.Kin.st[id] = {"met": true, "step": 3, "n": 0}
	g.pantry = []
	g.larder = {}
	G.tick(g)
	_ok("первая цель", G.now(g).get("id", "") == "farm:dig", G.now(g))
	# у каждой строки есть имя, место, смысл и куда идти
	for id in S.ids():
		_ok("строка " + id, S.title(id) != "" and S.PLACE.has(id) and S.WHY.has(id) and S.have(g, id) == 0, S.have(g, id))
		var t: Dictionary = S.target(g, id)
		_ok("идти " + id, t.get("name", "") != "" and Rect2(Vector2.ZERO, Vector2(g.town.W, g.town.H) * 48.0).has_point(t["at"]) and not g.town.path(g.town.start_pos * 48.0, t["at"] + Vector2(0, 34)).is_empty(), t)
	# срубленное место ждёт и называет день, стрелка ведёт к живому
	var tree: Dictionary = g.town.props_all.filter(func(p): return p.get("node", "") == "poplar")[0]
	g.hero.pos = tree["pos"] + Vector2(0, 30)
	S._near = {}
	_ok("ближнее дерево", S.nearest(g, "wood") == tree["pos"])
	g.price_tags = []
	g.hero.pos += Vector2(90, 0)
	S.plate(g, tree)
	_ok("табличка", g.price_tags.size() == 1 and "+4" in g.price_tags[0][1], g.price_tags)
	g.hero.pos -= Vector2(90, 0)
	for k in 3:
		g.Works._dig(g, tree)
	S._near = {}
	_ok("другое дерево", tree["bare"] and S.nearest(g, "wood") != tree["pos"] and S.have(g, "wood") == 4)
	g.price_tags = []
	S.plate(g, tree)
	_ok("ждать", S.wait(g, tree) == 2 and "2 дня" in g.price_tags[0][1], g.price_tags)
	g.price_tags = []
	var c: int = g.hero.coins
	G.tick(g)
	_ok("плата за дерево", g.hero.coins == c + 20 and G.now(g)["id"] == "farm:land", [g.hero.coins - c, G.now(g)])
	# страница на карте
	g.mode = "play"
	g.pause.open_map(g)
	g.inp["switch"] = true
	_ok("Q", S.input(g, Vector2.ZERO, false) == "stay" and S.on)
	g.inp["switch"] = false
	_ok("пусто мимо", S.input(g, Vector2(5, 5), true) == "stay" and g.Way.pin.is_empty())
	_ok("щелчок", S.input(g, S.row_at(3).get_center(), true) == "go" and g.Way.pin["key"] == "res:stone" and not S.on, g.Way.pin)
	g.pause.open = ""
	_ok("карта", S.sights(g).size() == 4 and S.sights(g).all(func(s): return s["small"]))
	# свой огород
	var lot: Dictionary = g._plot(["bed", "bed", "bed", "bed"])
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	lot["id"] = d["id"]
	lot["cell"] = d["cell"]
	var keys: Array = lot["blocks"].keys()
	for k in 4:
		lot["beds"][keys[k]] = [{"crop": "sabzi", "grow": 1, "dry": 1, "watered": g.day_n - 1, "rot": false}, {"crop": "qovun", "grow": 4, "dry": 0, "watered": 0, "rot": false}, {"crop": "piyoz", "grow": 0, "dry": 2, "watered": 0, "rot": true}, g.Stead.blank()][k]
	_ok("есть огород", S.built(g, "garden") and S.home(g) == d["at"] and not S.helped(g))
	var n: Dictionary = S.beds(g)
	_ok("счёт грядок", n == {"dry": 1, "ripe": 1, "rot": 1, "free": 1}, n)
	_ok("строка под часами", S.line(g) == "Огород: собери урожай 1, полей 1, выкопай гниль 1", S.line(g))
	for k in 4:
		var b: Dictionary = lot["beds"][keys[k]]
		_ok("подпись %d" % k, S.bed_info(g, b, g._bed_state(b)) != "", "")
	_ok("завтра сгниёт", "сгниёт" in S.bed_info(g, lot["beds"][keys[0]], "grow"))
	G.tick(g)
	_ok("цель: урожай", G.now(g)["id"] == "farm:crop", G.now(g))
	g._bed_act(lot["beds"][keys[1]])      # Умид уже научил: две с грядки
	G.tick(g)
	_ok("цель: продать", G.now(g)["id"] == "farm:sell" and S.crates(g) == 2, G.now(g))
	# на прилавок: своё, не краденое; мука и испорченное тут ни при чём
	_ok("выложил", S.sell(g, lot) == 2 and g.pantry.is_empty() and lot["shop"]["goods"][-1]["id"] == "h_qovun" and not g.Shop.is_hot(g, lot["shop"]["goods"][-1]))
	_ok("продал", g.Shop.sell(g, lot, lot["shop"]["goods"].size() - 1) > int(g.CROPS["qovun"]["seed"]))
	G.tick(g)
	_ok("цель: дерево", G.now(g)["id"] == "farm:tree" and S.spot(g, "farm:tree") == g.Orchard.seller(g), G.now(g))
	S.did["tree"] = true
	G.tick(g)
	S.did["fruit"] = true
	G.tick(g)
	_ok("цели огорода закрыты", S.goals(g).is_empty() and G.now(g)["id"] == "deep", G.now(g))
	var kept = JSON.parse_string(JSON.stringify(S.data()))
	S.restore(kept)
	_ok("сохранилось", S.did.has("dig") and S.did.has("crop") and S.did.has("sell"))
	for m in [S, G, G.Kin, g.Yard, g.Works, g.Way]:
		m.restore(null)
	g.pantry = []
	g.city_on = false
	g._new_run()
	return "supply ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]
