extends RefCounted
# Советы в городе (tips.gd): всплывают по одному, у своего дела, один раз; Backspace, настройка, старая игра, гость.
const TS := 48.0
static var g
static var bad := []


static func _ok(id: String, yes: bool, got = "") -> void:
	if not yes: bad.append("%s %s" % [id, str(got)])


static func _run(secs: float) -> void:
	for k in int(secs / 0.05):
		g.time += 0.05
		g.tutor.update(g, 0.05)


# новый игрок, который знает всё, кроме одного
static func _only(id: String):
	var T = load("res://tips.gd").new()
	for k in T.LIST:
		if k != id: T.known[k] = true
	T.rest = 0.0
	g.tutor.tips = T
	return T


static func _calm() -> void:
	g.mode = "play"
	g.scene = null
	g.jail = null
	g.inspect = null
	g.title_t = 0.0
	g.enemies = g.enemies.filter(func(e): return g._is_civ(e))
	var h = g.hero
	h.hide = null
	h.rope = null
	h.trade = null
	h.sell = null
	h.steal = null
	h.pick = null
	h.roll_t = 0.0
	h.bag = []
	g.hunger = 90.0
	g.Needs.water = 90.0


static func _by(kind: String) -> bool:
	for p in g.props:
		if (p["name"] == kind or p["kind"] == kind) and not p["taken"] and p["kind"] != "deco":
			g.hero.pos = p["pos"] + Vector2(0, 40)
			return true
	return false


# встать у дела: совет вышел, стрелка на месте, а потом игрок сделал своё, и совет ушёл навсегда
static func _tip(id: String, ready: bool, does: Callable) -> void:
	if not ready:
		_ok(id + " нет места", false)
		return
	var T = _only(id)
	_run(0.6)
	_ok(id + " не всплыл", T.now == id, [T.now, g.hero.pos / TS])
	does.call()
	_run(0.3)
	_ok(id + " не ушёл", T.now == "" and T.known.has(id), [T.now])
	_calm()


static func run(game) -> String:
	g = game
	bad = []
	var was_opt: int = g.Opt.v["tips"]
	var was_tips = g.tutor.tips
	var was_done: bool = g.tutor.done
	g.tutor.enabled = true
	g.tutor.done = true
	g.Opt.v["tips"] = 1
	g.bounty.on = true
	var h = g.hero
	_calm()
	for id in g.tutor.tips.LIST:
		var q: Array = g.tutor.tips.LIST[id]
		_ok(id + " длинный", String(q[2]).length() <= 80, String(q[2]).length())
	# у вещей в городе
	for c in ["bazaar", "craft", "home"]:
		pass
	_tip("robe", _by("robe"), func(): g.Robe.on = "linered")
	g.Robe.on = ""
	_tip("ladder", _by("rope_ladder"), func(): h.rope = {"r": g.Ropes.by.values()[0], "u": 0.0, "phase": 0, "w": 0.0, "fast": false})
	if _by("rune_stone") or true:
		var stone: Dictionary = g.Places._use(g, "rune_stone", h.pos.x / TS - g.build_off.x + 1.0, h.pos.y / TS - g.build_off.y, [], "Коснуться камня", Callable())
		_tip("stone", true, func(): g.runes.bag = {"ot": 1})
		g.props.erase(stone)
	_tip("seat", true, func(): g.runes.body = ["shamol"])
	g.runes.body = []
	g.runes.bag = {}
	g.bounty.gold = 150
	var paper: Dictionary = g._prop("poster", h.pos.x / TS - g.build_off.x + 1.0, h.pos.y / TS - g.build_off.y, [], false, "poster", {"label": "Плакат", "time": 0.8, "key": "x:1"})
	_tip("poster", true, func(): g.bounty.torn["x:1"] = g.day_n)
	g.bounty.torn = {}
	g.props.erase(paper)
	var clock: float = g.clock
	g.clock = 0.0
	while g._clock_is_day() and g.clock < g.CYCLE:
		g.clock += 20.0
	_tip("mask", true, func(): g.Mask.on = true)
	g.Mask.on = false
	g.clock = clock
	g.bounty.gold = 0
	g.hunger = 30.0
	_tip("food", true, func(): g.hunger = 45.0)
	h.eat_t = 0.0
	g.Needs.water = 30.0
	_tip("water", true, func(): g.Needs.water = 80.0)
	var mark: String = g.GOODS.keys().filter(func(k): return g.GOODS[k].has("mark"))[0]
	h.bag = [{"id": mark, "from": ""}]
	_tip("sack", true, func(): h.bag = [])
	var node: Dictionary = g.Works.node(g, "poplar", h.pos.x / TS - g.build_off.x + 1.0, h.pos.y / TS - g.build_off.y)
	_tip("node", true, func(): g.Yard.bag = {"wood": 4})
	g.props.erase(node)
	g.Yard.bag = {"wood": 4}
	_tip("haul", true, func(): g.Yard.bag = {})
	var had: Array = g.Yard.lots
	g.Yard.lots = []
	var door := {}
	for d in g.houses.doors:
		if d["kind"] == "mine":
			door = d
			break
	if not door.is_empty():
		h.pos = door["at"]
	_tip("lot", not door.is_empty(), func(): g.Yard.lots = [g.Yard.make(door["id"], door["cell"], g.net.yard.me())])
	g.Yard.lots = had
	# погоня: спокойные молчат, горсть монет ждёт толпы и врага
	h.coins = 50
	var T = _only("food")
	g.hunger = 20.0
	var e = g._enemy("guard", 10, 10, [], 0.0)
	e.pos = h.pos + Vector2(200, 0)
	e.state = "chase"
	_run(1.0)
	_ok("в погоне молчит", T.now == "", T.now)
	g.enemies.erase(e)
	_run(1.0)
	_ok("после погони", T.now == "food", T.now)
	# прочёл и отошёл: зачтено; мелькнул: покажем ещё раз
	g.hunger = 90.0
	T._food = 90.0
	_run(1.2)
	_ok("мелькнул", T.now == "" and not T.known.has("food"), [T.now, T.read])
	T.rest = 0.0
	g.hunger = 20.0
	_run(5.0)
	g.hunger = 90.0
	_run(1.5)
	_ok("прочёл", T.known.has("food"), T.read)
	# по одному и с передышкой
	T = load("res://tips.gd").new()
	T.known = {"wall": true, "ladder": true, "robe": true, "node": true, "lot": true, "poster": true, "stone": true, "smith": true, "mask": true, "hatch": true, "perch": true}
	T.rest = 0.0
	g.tutor.tips = T
	g.hunger = 20.0
	g.Needs.water = 20.0
	_run(0.5)
	_ok("сначала еда", T.now == "food", T.now)
	_run(17.0)
	_ok("передышка", T.now == "" and T.known.has("food") and T.rest > 0.0, [T.now, T.rest])
	_run(T.REST + 0.5)
	_ok("потом вода", T.now == "water", T.now)
	# запись, настройка, старая игра, гость
	var kept: Dictionary = JSON.parse_string(JSON.stringify(g.tutor.data()))
	var U = load("res://tutor.gd").new()
	U.enabled = true
	U.restore(kept)
	_ok("запись", U.tips.known.has("food") and not U.tips.known.has("water") and not U.tips.old, U.tips.known)
	U.restore({"done": true, "step": 6, "school": true})
	g.tutor = U
	_ok("старая игра", U.tips.old and not U.tips.live(g))
	g.Opt.v["tips"] = 2
	_ok("всем", U.tips.live(g))
	g.Opt.v["tips"] = 0
	_ok("нет", not U.tips.live(g))
	g.Opt.v["tips"] = 1
	U.restore({"done": false, "step": 0, "school": false, "tips": {"known": ["robe", "вздор"], "old": false, "quiet": true}})
	_ok("убрал", U.tips.known.size() == 1 and not U.tips.live(g), U.tips.known)
	U.restore(kept)
	var V = load("res://tips.gd").new()
	V.visit()
	_ok("гость знает своё", V.known.has("food") and V.known.size() == U.tips.known.size(), V.known.size())
	V.away["water"] = true
	U.restore(kept)
	_ok("гость принёс домой", U.tips.known.has("water"))
	V.begin(true)
	_ok("новая игра", V.away.is_empty())
	g.tutor.tips = was_tips
	g.tutor.done = was_done
	g.tutor.enabled = false
	g.Opt.v["tips"] = was_opt
	_calm()
	return "tips ok=%s %s" % [bad.is_empty(), bad]
