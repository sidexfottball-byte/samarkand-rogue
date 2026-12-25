extends RefCounted
# Караван-сарай. Каждый день новый караван: свои товары, купцы, охрана и одна редкая вещь.
# Своя уловка места: спрятаться в тюке. Днём носильщик сам пронесёт вора мимо стражи.
# Носильщики живут здесь (porter), game.gd зовёт их из _update_citizen.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Places := preload("res://places.gd")

# goods — что лежит на трёх прилавках, в кельях и во вьюках; star — редкость из ларя
const LIST := [
	{"from": "Китая", "in": "Китай", "cloth": Color("b8343a"), "star": "star_vase", "wares": ["farfor", "chai", "atlas"],
		"men": [["Купец Ли", "merchant"], ["Чайный мастер Ван", "elder"], ["Шёлковая Мэй", "trader_w"]], "food": "samsa",
		"tip": "Вазу не урони: от удара и кувырка она бьётся.",
		"guards": [["shield", 24.0, 17.0, [Vector2(24, 17)], PI / 2.0], ["guard", 40.0, 17.0, [Vector2(40, 17), Vector2(24, 21)], 0.0]]},
	{"from": "Индии", "in": "Индия", "cloth": Color("e08a2a"), "star": "star_ruby", "wares": ["spice", "ivory", "kumgan"],
		"men": [["Купец Раджу", "merchant"], ["Резчик Викрам", "smith"], ["Пряная Лакшми", "trader_w"]], "food": "grapes",
		"tip": "Рубин Бадахшана лежит в ларе склада.",
		"guards": [["archer", 32.0, 15.4, [Vector2(32, 15.4)], PI / 2.0], ["guard", 43.0, 28.0, [Vector2(43, 28), Vector2(21, 28)], 0.0]]},
	{"from": "Бухары", "in": "Бухара", "cloth": Color("8a2432"), "star": "star_rug", "wares": ["gilam", "karakul", "suzani"],
		"men": [["Ковровщик Насреддин", "elder"], ["Купец Саид", "merchant"], ["Гульнора-опа", "trader_w"]], "food": "non",
		"tip": "Ковёр падишаха лежит в ларе склада.",
		"guards": [["guard", 21.0, 17.0, [Vector2(21, 17), Vector2(43, 17)], 0.0], ["guard", 43.0, 30.0, [Vector2(43, 30), Vector2(21, 30)], 0.0]]},
	{"from": "Персии", "in": "Персия", "cloth": Color("2a7f86"), "star": "star_dagger", "wares": ["firuza", "mini", "lagan"],
		"men": [["Купец Дариюш", "merchant"], ["Художник Камал", "elder"], ["Ювелир Ширин", "trader_w"]], "food": "melon",
		"tip": "Кинжал шаха лежит в ларе склада.",
		"guards": [["archer", 22.0, 16.0, [Vector2(22, 16)], PI / 2.0], ["archer", 42.0, 16.0, [Vector2(42, 16)], PI / 2.0]]},
	{"from": "Севера", "in": "Север", "cloth": Color("4a6a94"), "star": "star_fur", "wares": ["sobol", "yantar", "karakul"],
		"men": [["Купец Афанасий", "merchant"], ["Меховщик Гостята", "smith"], ["Янтарная Млада", "trader_w"]], "food": "non",
		"tip": "Псы чуют вора и в темноте. Угости их лепёшкой.",
		"guards": [["hound", 24.0, 20.0, [Vector2(24, 20), Vector2(24, 32)], 0.0], ["hound", 41.0, 20.0, [Vector2(41, 20), Vector2(41, 32)], 0.0]]},
	{"from": "Аравии", "in": "Аравия", "cloth": Color("5a3f86"), "star": "star_pearl", "wares": ["ladan", "pearl", "atlas"],
		"men": [["Купец Юсуф", "merchant"], ["Благовонщик Омар", "elder"], ["Жемчужная Зайнаб", "trader_w"]], "food": "grapes",
		"tip": "Жемчужина лежит в ларе склада.",
		"guards": [["watch", 21.0, 24.0, [Vector2(21, 24), Vector2(32, 17), Vector2(43, 24), Vector2(32, 31)], 0.0], ["guard", 43.0, 17.0, [Vector2(43, 17), Vector2(21, 17)], 0.0]]},
]

# куда ходят носильщики (клетки места): со стойла на склад и с улицы в среднюю келью.
# У каждого конца два места: на одно ставят тюк, с другого берут
const ROUTES := [
	[[Vector2(6.5, 26.5), Vector2(8.5, 26.5)], [Vector2(57.5, 17.5), Vector2(57.5, 20.5)]],
	[[Vector2(30.5, 42.5), Vector2(33.5, 42.5)], [Vector2(30.5, 7.5), Vector2(33.5, 7.5)]],
]
const HIDE := 90.0


static func cloth(i: int) -> Color:
	return LIST[i]["cloth"]


static func index(day: int) -> int:
	return posmod(day, LIST.size())


static func today(g) -> Dictionary:
	return LIST[index(g.day_n)]


static func news(g) -> void:
	if g.town != null and g.town.cells[g.town.now]["id"] == "caravan":      # вчерашний ещё стоит, новый придёт, когда вор уйдёт
		return
	g._say("Гонец: в караван-сарай пришёл караван из %s." % today(g)["from"], 5.0)


static var here := -1       # день, чей караван сейчас расставлен


static func board(g) -> String:
	var day: int = here if here >= 0 else g.day_n
	return "Сегодня: %s. Завтра: %s." % [LIST[index(day)]["in"], LIST[index(day + 1)]["in"]]


# ---------- расстановка ----------

static func fill(g) -> void:
	here = g.day_n
	var n := index(g.day_n)
	var d: Dictionary = LIST[n]
	var w: Array = d["wares"]
	Places._hatch(g, 5.4, 34.6)
	g._prop("fountain", 32.0, 25.0, [[Vector2(0, -22), 66.0]])
	Places._lamps(g, [Vector2(20.0, 16.0), Vector2(44.0, 16.0), Vector2(20.0, 34.0), Vector2(44.0, 34.0)])
	_board(g, n, 27.6, 36.6)

	# двор: шатры, прилавки, горы тюков, за которыми можно пройти
	for k in 3:
		var x: float = [24.0, 32.0, 40.0][k]
		_still(g, "tent", x, 17.6, n, [[Vector2(-72, -12), 10.0], [Vector2(72, -12), 10.0]], false)
		var goods := [w[k], w[(k + 1) % 3]]
		if k == 1:
			goods.append(d["food"])
		g._trade_stall(x, 18.4, {"name": d["men"][k][0], "style": d["men"][k][1], "goods": goods})
	for v: Vector2 in [Vector2(22.4, 23.6), Vector2(27.0, 30.6), Vector2(37.4, 30.6), Vector2(42.0, 23.6), Vector2(24.0, 27.6), Vector2(40.4, 27.6)]:
		_still(g, "bales", v.x, v.y, n, [[Vector2(-26, -14), 26.0], [Vector2(26, -14), 26.0]], true)
	Places._hide(g, 19.4, 30.8)
	Places._hide(g, 44.8, 21.6)

	# верблюды во вьюках: стойло и двор
	var load := 0
	for v: Vector2 in [Vector2(6.4, 16.8), Vector2(10.2, 18.6), Vector2(6.4, 21.0), Vector2(22.0, 34.2), Vector2(41.6, 34.2)]:
		_camel(g, v, n, w[load % 3])
		load += 1
	g._prop("hay", 11.2, 31.0, g._circ(26), false, "hide", {"hide": "barrel", "label": "Спрятаться в стоге", "hide_say": "Зарылся в стог. E — вылезти."})
	Places._snack(g, 5.4, 30.6, "Ужин погонщика", "Лепёшка", 14)

	# три кельи: товар на полу, днём сюда нельзя
	var spots := [[19.6, 6.4], [24.0, 6.2], [34.8, 5.6], [39.6, 6.2], [42.0, 8.4]]
	for k in spots.size():
		_ware(g, spots[k][0], spots[k][1], w[k % 3])
	Places._loot(g, "coinpile", 44.4, 9.2, "Кошель купца", 42, 0.9)
	Places._chest(g, 19.4, 9.2, "Сундук купца", 52, 3)

	# склад: самый ценный ларь каравана и товар россыпью
	var star := Places._chest(g, 55.4, 15.4, "Ларь каравана", 0, 4)
	star["good"] = d["star"]
	star["tip"] = d["tip"]
	_ware(g, 52.2, 15.6, w[0])
	_ware(g, 58.8, 15.6, w[1])
	_ware(g, 52.2, 21.8, w[2])
	_ware(g, 54.6, 22.0, w[0])

	# хозяин
	Places._chest(g, 58.6, 29.6, "Касса хозяина", 0, 4, true)
	g._prop("table", 55.4, 33.2, [[Vector2(0, -8), 30.0]])
	g._prop("cushion", 53.4, 33.6, [], false, "deco")
	g._prop("cushion", 57.4, 33.6, [], false, "deco")
	Places._loot(g, "scrolls", 55.4, 29.4, "Караванная книга", 30, 1.1, 22.0)
	# лаз под плитой: из стойла к хозяину
	Places._way(g, "stash", Vector2(11.6, 34.8), "Лаз под плитой", "stash", Vector2(52.4, 30.4), "Лаз под плитой")
	for p in g.props:
		if p["name"] == "stash" and p.has("to"):
			p["open"] = true

	# стража: свои люди двора и охрана каравана
	_post(g, "shield", 49.0, 19.2, PI)
	_post(g, "guard", 35.0, 34.6, PI / 2.0)
	g._enemy("watch", 50.0, 33.0, [Vector2(50, 33), Vector2(44, 33)])
	for e in d["guards"]:
		g._enemy(e[0], e[1], e[2], e[3], e[4])

	# тюки: по три на каждого носильщика. Ночью носильщики спят, а тюки стоят
	for r in ROUTES.size():
		var ends: Array = ROUTES[r]
		var set := []
		for at: Vector2 in [ends[0][0], ends[0][1], ends[1][0]]:
			set.append(_bale(g, at, n))
		if g._is_day():
			var e = g._civ("citizen", ["citizen", "citizen2"][r], (ends[0][1] + Vector2(1.0, 0.6) + g.build_off) * TS)
			e.state = "porter"
			var world := []
			for side in ends:
				world.append([(side[0] + g.build_off) * TS, (side[1] + g.build_off) * TS])
			e.job = {"ends": world, "side": 0, "bales": set, "hand": {}, "last": {}, "wait": 5.0 + r * 3.0, "asked": false}


static func _post(g, type: String, x: float, y: float, face: float) -> void:
	var e = g._enemy(type, x, y, [Vector2(x, y)], face)
	e.job = {"post": true}


static func _still(g, name: String, x: float, y: float, frame: int, cols: Array, los: bool) -> Dictionary:
	return g._prop(name, x, y, cols, los, "deco", {"draw": func(c, p):
		if los:
			Pix.shadow(c, p["pos"] + Vector2(0, -4), 52.0, 0.4)
		var see: bool = g.hero.pos.y < p["pos"].y and g.hero.pos.y > p["pos"].y - 96.0 and absf(g.hero.pos.x - p["pos"].x) < 60.0
		Pix.spr(c, name, p["pos"], 3, frame, false, Color(1, 1, 1, 0.5 if see else 1.0))})


static func _board(g, n: int, x: float, y: float) -> void:
	var p := Places._use(g, "news_board", x, y, [[Vector2(0, -6), 16.0]], "Прочесть доску караванов", func(gm, _p):
		gm._say(board(gm), 5.0)
		gm._say(LIST[index(here if here >= 0 else gm.day_n)]["tip"], 5.0))
	p["draw"] = func(c, q):
		Pix.shadow(c, q["pos"] + Vector2(0, -3), 24.0, 0.4)
		Pix.spr(c, "news_board", q["pos"], 3, n)


# товар каравана: ложится в мешок и сдаётся дома или продаётся на ярмарке
static func _ware(g, x: float, y: float, id: String) -> void:
	var it: Dictionary = g.GOODS[id]
	var p := Places._loot(g, it["spr"], x, y, it["name"], int(it["value"]), 0.9)
	p["good"] = id


static func _camel(g, at: Vector2, n: int, id: String) -> void:
	var it: Dictionary = g.GOODS[id]
	var p: Dictionary = g._prop("camel_load", at.x, at.y, [[Vector2(-10, -8), 20.0], [Vector2(14, -8), 18.0]], false, "loot", {
		"label": "%s из вьюка (крадись)" % it["name"], "value": it["value"], "time": 1.7, "good": id, "camel": true, "cry": 0.0})
	p["draw"] = func(c, q):
		Pix.shadow(c, q["pos"] + Vector2(0, -4), 40.0, 0.4)
		var bob := Vector2(0, -3.0 if float(q["cry"]) > 0.0 and int(g.time * 12.0) % 2 == 0 else 0.0)
		if q["taken"]:
			if not Mob.draw(c, "camel", "idle", int(g.time * 5.0 + q["pos"].x), q["pos"] + bob, Vector2.RIGHT):
				Pix.spr(c, "a_camel", q["pos"] + bob, 3, int(g.time * 0.8 + q["pos"].x) % 2)
		elif not Mob.draw(c, "camel", "load%d" % (n % 6), int(g.time * 4.0 + q["pos"].x), q["pos"] + bob):
			Pix.spr(c, "camel_load", q["pos"] + bob, 3, n)


# ---------- тюки ----------

static func _bale(g, at: Vector2, n: int) -> Dictionary:
	var p: Dictionary = g._prop("bale", at.x, at.y, [], false, "hide", {"hide": "bale", "label": "Залезть в тюк", "lift": 0.0})
	p["draw"] = func(c, q): _draw_bale(g, c, q, n)
	return p


static func _draw_bale(g, c: CanvasItem, p: Dictionary, n: int) -> void:
	var hd = g.hero.hide
	var mine: bool = hd != null and hd["p"] == p
	var inside: bool = mine and hd["phase"] == "inside"
	var up := Vector2(0, -float(p["lift"]))
	if up.y == 0.0:
		Pix.shadow(c, p["pos"] + Vector2(0, -3), 32.0, 0.4)
	else:
		up.y += sin(g.time * 11.0) * 2.0
	var peek: bool = inside and fmod(float(hd["t"]), 3.0) > 1.4
	if inside and float(hd["left"]) < 6.0:
		up.x += roundf(sin(g.time * 40.0) * 2.0)
	Pix.spr(c, "bale", p["pos"] + up, 3, n + (6 if peek else 0))
	if mine and not inside:
		g._draw_hide_hero(p)


# вор залез, а тюк идёт: несёт его вместе с носильщиком
static func ride(g, p: Dictionary) -> void:
	var h = g.hero
	if h.hide == null or h.hide["p"] != p:
		return
	h.pos = p["pos"] + Vector2(0, 2)
	h.hide["from"] = h.pos
	h.hide["spot"] = p["pos"] + Vector2(0, -40.0 - float(p["lift"]))


# вор вылез: носильщик с тюком на спине такого не ждал
static func left(g, p: Dictionary) -> void:
	for e in g.enemies:
		if e.state == "porter" and e.job.get("hand", {}) == p:
			_drop(e)
			e.state = "flee"
			e.cyc = 5.0
			e.jump = 0.45
			g._float("Ай! Вор в тюке!", e.pos + Vector2(-70, -100), Color("ff6a5a"))
			g._alarm(h_pos(g), 9.0, e)


static func h_pos(g) -> Vector2:
	return g.hero.pos


static func _drop(e) -> void:
	var b: Dictionary = e.job["hand"]
	if not b.is_empty():
		b["lift"] = 0.0
		e.job["last"] = b
		e.job["hand"] = {}


# ---------- носильщик ----------

# true — работает; false — испугался или уснул, дальше живёт как обычный прохожий
static func porter(g, e, dt: float) -> bool:
	var j: Dictionary = e.job
	if not g._is_day():
		_drop(e)      # стемнело: тюк на землю, самому спать
		return false
	if e.state != "porter":
		_drop(e)
		if e.state != "flee":
			e.state = "porter"       # отдышался и вернулся к работе
			j["wait"] = 2.0
		return false
	j["wait"] = maxf(0.0, float(j["wait"]) - dt)
	var hand: Dictionary = j["hand"]
	if float(j["wait"]) > 0.0:
		_carry(g, e)
		return true
	var side: int = j["side"]
	if hand.is_empty():
		# взять у этого конца тот тюк, что стоит дольше
		var pick := {}
		for b in j["bales"]:
			if b != j["last"] and _end(j, b) == side and (pick.is_empty() or g.hero.hide != null and g.hero.hide["p"] == b):
				pick = b
		if pick.is_empty():
			for b in j["bales"]:
				if pick.is_empty() or b != j["last"]:
					pick = b
		if g._follow(e, pick["pos"], 105.0, dt):
			j["hand"] = pick
			j["side"] = 1 - _end(j, pick)
			j["asked"] = false
			j["wait"] = 0.5
			pick["lift"] = 44.0
			pick["pos"] = e.pos + Vector2(0, 1)
			if g.hero.hide != null and g.hero.hide["p"] == pick:
				g._float("Ух, тяжёлый…", e.pos + Vector2(-50, -130), Color("cfe8ff"))
				g._say("Тебя несут на склад." if e.job["ends"][1][0].x > e.job["ends"][0][0].x + 900.0 and side == 0 else "Тебя несут.", 3.0)
		return true
	var free: Vector2 = j["ends"][side][0]
	for b in j["bales"]:
		if b != hand and b["pos"].distance_to(free) < 30.0:
			free = j["ends"][side][1]
	if g._follow(e, free, 92.0, dt):
		hand["pos"] = free
		_drop(e)
		if g.hero.hide != null and g.hero.hide["p"] == hand:
			ride(g, hand)
			g._say("Поставили. E — вылезти.", 3.0)
		j["wait"] = 3.0
		return true
	_carry(g, e)
	# часовой у входа спрашивает, что в тюке
	if not j["asked"]:
		for o in g.enemies:
			if o.job.has("post") and not o.dead and o.stun <= 0.0 and o.state in ["patrol", "look"] and o.pos.distance_to(e.pos) < 86.0:
				j["asked"] = true
				j["wait"] = 1.8
				g._float("Что несёшь?", o.pos + Vector2(-50, -110), Color("ffe08a"))
				g._float("%s, почтенный" % g.GOODS[today(g)["wares"][0]]["name"], e.pos + Vector2(-60, -140), Color("cfe8ff"))
	return true


static func _carry(g, e) -> void:
	var hand: Dictionary = e.job["hand"]
	if hand.is_empty():
		return
	hand["pos"] = e.pos + Vector2(0, 1)
	ride(g, hand)


static func _end(j: Dictionary, b: Dictionary) -> int:
	return 0 if b["pos"].distance_to(j["ends"][0][0]) < b["pos"].distance_to(j["ends"][1][0]) else 1


# ---------- каждый кадр ----------

static func update(g, dt: float) -> void:
	for p in g.props:
		if p.has("camel"):
			p["cry"] = maxf(0.0, float(p["cry"]) - dt)
	for e in g.enemies:
		# носильщика оглушили: тюк падает, где стоял
		if e.job.has("hand") and (e.dead or e.stun > 0.0) and not e.job["hand"].is_empty():
			_drop(e)
	var h = g.hero
	if h.steal != null and h.steal.get("obj", {}) is Dictionary and h.steal["obj"].has("camel") and not h.sneaking:
		var p: Dictionary = h.steal["obj"]
		h.steal = null
		p["cry"] = 1.2
		g._noise(p["pos"], 7.0, true)
		g._sfx("camel", p["pos"], 0.0)
		g._float("Бу-у-у!", p["pos"] + Vector2(-30, -120), Color("ffd08a"))
		g._say("Верблюд заревел. Режь вьюк, держа Shift: так он не проснётся.", 4.0)


# для снимков: вор уже сидит в тюке, и его несут столько-то секунд
static func demo(g, sec: float) -> void:
	for p in g.town.cell_of("caravan")["props"]:
		if p.get("hide", "") == "bale":
			g.hero.pos = p["pos"] + Vector2(0, 24)
			g.town.tick = 0.0
			g.town.stream(g, 1.0)
			g._enter_hide(p)
			break
	var t0: float = g.time
	for i in int(sec * 12.0):
		g.time += 1.0 / 12.0
		g._update_play(1.0 / 12.0)
	g.title_t = 0.0
	g.time = t0


# редкая ваза хрупкая: удар или кувырок, и её нет
static func shaken(g) -> void:
	var bag: Array = g.hero.bag
	for i in range(bag.size() - 1, -1, -1):
		if g.GOODS[bag[i]["id"]].get("fragile", false):
			var it: Dictionary = g.GOODS[bag[i]["id"]]
			bag.remove_at(i)
			g._sfx("smash", null, 0.0)
			g._fx_burst(g.hero.pos + Vector2(0, -30), 12, Color("eef2f4"), 160.0, 0.5)
			g._float("Дзынь!", g.hero.pos + Vector2(-20, -110), Color("ff9a7a"))
			g._say("%s: одни черепки." % it["name"], 3.5)
