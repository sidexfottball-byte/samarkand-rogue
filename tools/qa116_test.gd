extends RefCounted
# Отчёт из 116 пунктов (24.12): каждый исправленный баг повторяется здесь теми же шагами. Номер в начале строки — из отчёта.
static var bad := []
static var g


static func _ok(what: String, good: bool, more = "") -> void:
	if not good:
		bad.append("%s %s" % [what, str(more)])


static func _fresh() -> void:
	g.jail = null
	g.inspect = null
	g.scene = null
	g.city_on = true
	g.dest = "home"
	g._new_run()
	g.mode = "play"
	g.hero.hp = 9


static func run(game) -> String:
	bad = []
	g = game
	g.save_path = "user://qa116_test.json"
	_fresh()
	_things()
	_yard()
	_bosses()
	_alone()
	_save()
	return "qa116 ok=%s %s" % [bad.is_empty(), "; ".join(bad)]


static func _axe(dur: int, old := false) -> Dictionary:
	return {"id": "axe", "dur": dur, "max": 10, "src": "", "old": old}


static func _bagged(w: Dictionary) -> Dictionary:
	var it := w.duplicate(true)
	it["k"] = "weapon"
	return it


static func _things() -> void:
	var h = g.hero
	var J = g.Javelin
	# COM-02: метнул краденое копьё, взял топор, поднял копьё
	h.inv = []
	h.weapon = {"id": "spear", "dur": 9, "max": 12, "src": ""}
	h.holster = false
	J.out = {"id": "spear", "item": h.weapon, "own": false, "prop": null, "pos": h.pos, "dir": Vector2.RIGHT, "stuck": "ground", "t": 0.0, "e": null}
	h.weapon = _axe(8)
	J.take(g)
	_ok("COM-02 копьё в руке, топор один", h.weapon["id"] == "spear" and h.inv.size() == 1 and h.inv[0]["id"] == "axe", [h.weapon, h.inv])
	# INV-05: копьё летит, а вор берёт топор из сумки: кулак вещью не становится
	h.inv = [_bagged(_axe(8))]
	J.out = {"id": "spear", "item": {"id": "spear", "dur": 9, "max": 12, "src": ""}, "own": false, "prop": null, "pos": h.pos, "dir": Vector2.RIGHT, "stuck": "ground", "t": 0.0, "e": null}
	h.weapon = {"id": "fist", "dur": 999, "max": 999, "src": ""}
	g.pause.use(g, {"k": "weapon", "i": 0})
	_ok("INV-05 кулак не вещь", h.weapon["id"] == "axe" and h.inv.is_empty(), [h.weapon, h.inv])
	J.out = {}
	# INV-02: сумка полнее, чем вмещает, меняем оружие: ничего не пропало
	h.inv = []
	for i in 14:
		h.inv.append({"k": "food", "id": "non", "bad": false})
	h.inv.append(_bagged({"id": "mace", "dur": 5, "max": 10, "src": ""}))
	h.weapon = _axe(8)
	g.pause.use(g, {"k": "weapon", "i": 14})
	_ok("INV-02 прежнее цело", h.weapon["id"] == "mace" and h.inv.size() == 15 and h.inv[-1]["id"] == "axe")
	# INV-11: домашний топор расплавлен на вылазке: дома его тоже нет
	var axe := _bagged(_axe(4, true))
	h.weapon = null
	h.inv = [axe]
	g.stock_inv = [_bagged(_axe(4))]
	g.stock_hand = {}
	g.runes.arms.erase("axe")
	g.smithy.temper.erase("axe")
	var iron: int = g.smithy.iron
	_ok("INV-11 расплавил один раз", g.smithy.melt(g) and g.smithy.iron == iron + 1 and g.stock_inv.is_empty(), g.stock_inv)
	# INV-29: из двух топоров ушёл изношенный
	g.stock_inv = [_bagged(_axe(10)), _bagged(_axe(2))]
	g._unstock(_axe(2, true))
	_ok("INV-29 хороший остался", g.stock_inv.size() == 1 and g.stock_inv[0]["dur"] == 10, g.stock_inv)
	g.stock_hand = _axe(10)
	g.stock_inv = [_bagged(_axe(2))]
	g._unstock(_axe(2, true))
	_ok("INV-29 рука цела", g.stock_inv.is_empty() and not g.stock_hand.is_empty())
	g.stock_hand = {}
	h.inv = []


static func _yard() -> void:
	var Y = g.Yard
	Y.restore(null)
	# INV-01: пшеница и лоза после загрузки растут дальше
	var lot: Dictionary = Y.ready(Y.make("t", "bazaar"))
	lot["land"] = Y.Land.OLD.duplicate()
	for q in [["20,9", "arable", "bugdoy"], ["21,9", "vine", "uzum"], ["22,9", "bed", "sabzi"]]:
		lot["blocks"][q[0]] = [q[1], 2]
		lot["beds"][q[0]] = {"crop": q[2], "grow": 1, "dry": 0, "watered": 3, "rot": false}
	var back: Dictionary = Y.clean(JSON.parse_string(JSON.stringify(lot)))
	for k in ["20,9", "21,9", "22,9"]:
		_ok("INV-01 рост цел " + k, back["beds"].get(k, {}).get("grow", 0) == 1 and back["beds"][k]["crop"] == lot["beds"][k]["crop"], back["beds"].get(k))
	# INV-24: переехал с выученным псом, загон мал: пёс вернулся домой
	Y.lots = [lot]
	lot["blocks"]["24,9"] = ["trough", 3]
	g.pen = [{"kind": "cat", "owner": "", "hid": -1, "lv": 1, "own": true, "with": false}, {"kind": "camel", "owner": "", "hid": -1, "lv": 1, "own": true, "with": false}]
	g.hero.pets = [{"kind": "dog", "owner": "", "hid": -1, "lv": 3, "own": true, "mine": true, "with": true, "pos": Vector2.ZERO}]
	g.bank = 3000
	Y._move(g, {"id": "t2", "cell": "mahalla"}, lot)
	_ok("INV-24 кормушка едет с собой", int(Y.crates.get("trough", 0)) == 1 and Y.lots[0]["id"] == "t2")
	g._bank_loot(0)
	_ok("INV-24 пёс дома", g.pen.size() == 3 and g.pen[-1]["kind"] == "dog" and int(g.pen[-1]["lv"]) == 3, g.pen)
	g.pen = []
	# MP-12: выручку, что уже выдали, запоздалое письмо не вернёт
	var a := {"shop": {"till": 37, "paid": 0}}
	var b := {"shop": {"till": 37, "paid": 0}}
	_ok("MP-12 выдал", g.Shop.empty_till(b) == 37)
	g.net.yard._settle(a, b)
	_ok("MP-12 второй раз пусто", int(a["shop"]["till"]) == 0 and int(a["shop"]["paid"]) == 37)
	Y.restore(null)


static func _bosses() -> void:
	var B = g.Bosses
	# COM-07: сдавшийся босс платит один раз и хитрость не переписывается на силу
	for key: String in ["bazaar", "slums"]:
		_fresh()
		B.restore(null)
		B.go(g, key, g.hero.pos)
		B._win(g, "trick")
		B.F["st"] = 2.0
		B._after(g, B.F["e"], 0.02)
		var coins: int = g.hero.coins
		for k in 3:
			g._kill_enemy(B.F["e"], true)
			B.F["st"] = 2.0
			B._after(g, B.F["e"], 0.02)
		_ok("COM-07 один раз " + key, g.hero.coins == coins and B.beaten[key] == "trick", [coins, g.hero.coins, B.beaten])
	# COM-01: победил, но не взял награду — в записи победы ещё нет
	for key: String in ["registan", "palace"]:
		_fresh()
		B.restore(null)
		g.story["ending"] = ""
		B.go(g, key, g.hero.pos)
		B._win(g, "force")
		_ok("COM-01 без награды " + key, not B.data()["beaten"].has(key) and B.beaten.has(key))
		if key == "palace":
			B.ring(g)
			_ok("COM-01 с перстнем", B.data()["beaten"].has(key) and g.story["ending"] == "road")
		else:
			B.F["st"] = 2.0
			B._after(g, B.F["e"], 0.02)
			_ok("COM-01 с ключами", B.data()["beaten"].has(key) and g.story["keys"])
	# старая испорченная запись чинится
	g.houses.leave(g, g.houses.home["at"], true)
	g.homeward = false
	g.pending_ending = ""
	g.story["ending"] = ""
	g.story["keys"] = false
	B.beaten = {"palace": "force", "registan": "force", "slums": "force"}
	B.Father.mend(g)
	_ok("COM-01 старая запись", B.beaten.keys() == ["slums"], B.beaten)
	B.restore(null)


# друг вёл бой и вышел из игры
static func _alone() -> void:
	_fresh()
	var B = g.Bosses
	B.go(g, "palace", g.hero.pos)
	B.F["far"] = true
	g.net.role = g.net.GUEST
	g.net.joined = true
	g.net.there = false
	g.net.tick(g, 0.01)
	_ok("MP-06 босса веду я", not B.F.get("far", false))
	g.net.role = g.net.OFF
	g.net.joined = false
	g.houses.leave(g, g.houses.home["at"], true)
	B.restore(null)


# PERSIST-05: другая копия игры начала новую игру, эта её не затирает
static func _save() -> void:
	g._save()
	var was: bool = g.live
	g.live = true
	var f := FileAccess.open(g.save_path, FileAccess.WRITE)
	f.store_string("{\"hero\": \"Новый\"}")
	f.close()
	g._save()
	_ok("PERSIST-05 чужая запись цела", FileAccess.get_file_as_string(g.save_path) == "{\"hero\": \"Новый\"}")
	g.live = was
	DirAccess.remove_absolute(g.save_path)
