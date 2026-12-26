extends RefCounted
# Верхом, звери у входа в лаз, бумага не теряется, «что дальше»: --scn --district=city --only=steed_test
const City := preload("res://tools/city_test.gd")
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func _tick(n := 1) -> void:
	for i in n:
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
		for k in ["roll", "throw", "interact", "left_click"]:
			g.inp[k] = false


static func _calm() -> void:
	g.god = true
	for e in g.enemies:
		e.straw = true
		e.stun = 99.0


static func _pet(kind: String) -> Dictionary:
	return {"kind": kind, "owner": "", "hid": -1, "own": true, "with": true, "lv": 1, "pos": g.hero.pos + Vector2(-46, 0)}


# куда свободнее бежать
static func _way() -> Vector2:
	var best := Vector2.RIGHT
	var far := 0.0
	for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var k := 0.0
		while k < 700.0 and not g._blocked(g.hero.pos + d * k, 20.0) and g._prop_pen(g.hero.pos + d * k, 20.0) <= 0.0:
			k += 12.0
		if k > far:
			far = k
			best = d
	return best


static func _ride() -> void:
	var h = g.hero
	var S = g.Steed
	var home: Vector2 = h.pos
	for kind in ["donkey", "horse", "camel"]:
		h.pos = home
		var a := _pet(kind)
		var dog := _pet("dog")
		h.pets = [a, dog]
		_tick(20)
		var o: Dictionary = S.near(g)
		_ok(kind + ": предлагает сесть", not o.is_empty() and o["label"].begins_with("Сесть верхом"), o.get("label", ""))
		if o.is_empty():
			continue
		S.mount(g, a)
		_ok(kind + ": в седле", S.on(h) and S.mounted(g, a) and not g._hero_hidden())
		_tick(20)
		var way := _way()
		var from: Vector2 = h.pos
		g.inp["move"] = way
		_tick(30)
		var gone: float = h.pos.distance_to(from)
		_ok(kind + ": быстрее бега", gone > 215.0 * 0.5 * 1.15 and a["pos"] == h.pos and h.moving, gone)
		_ok(kind + ": пёс не отстал", dog["pos"].distance_to(h.pos) < 400.0, dog["pos"].distance_to(h.pos))
		_tick(150)
		_ok(kind + ": не в стене", not g._blocked(h.pos, g.HERO_R), h.pos)
		g.inp["move"] = Vector2.ZERO
		g.inp["roll"] = true
		_tick()
		_ok(kind + ": слез Пробелом", h.ride == null and not g._blocked(h.pos, g.HERO_R) and h.roll_t <= 0.0)
		_tick(30)
		o = S.near(g)
		if not o.is_empty():
			o["obj"]["use"].call(g, null)
		_ok(kind + ": снова в седле", S.on(h), o)
		_tick(20)
		h.hp -= 1
		_tick()
		_ok(kind + ": удар ссадил", h.ride == null)
		h.hp = h.max_hp
	h.pos = home


static func _wait() -> void:
	var h = g.hero
	var a := _pet("horse")
	var cat := _pet("cat")
	h.pets = [a, cat]
	_tick(5)
	g.Steed.mount(g, a)
	var at: Vector2 = h.pos
	g.Vaults.go(g, "bazaar", at)
	_ok("в лаз пешком", h.ride == null and g.Vaults.on(g))
	var was: Vector2 = cat["pos"]
	h.pos += Vector2(150, 0)
	_tick(30)
	_ok("в лазе звери ждут у входа", g.Steed.out(g, a) and g.Steed.out(g, cat) and cat["pos"] == was and g.Steed.near(g).is_empty() and g.Petting.near(g).is_empty())
	_ok("зверь не пропал из сохранения", g._pen_with_walkers().size() >= 2)
	g.houses.leave(g)
	_tick(3)
	_ok("вышел: звери рядом", h.pets.size() == 2 and a["pos"].distance_to(h.pos) < 120.0 and cat["pos"].distance_to(h.pos) < 120.0 and not g.Steed.out(g, a))
	g.deep.enter(g)
	_tick(3)
	_ok("в подземелье кошка идёт, конь ждёт", g.Steed.out(g, a) and not g.Steed.out(g, cat))
	g.deep.leave(g)
	_tick(2)


static func _paper() -> void:
	var G = g.Goals
	var R = g.Road
	var spot: Vector2 = (R.Way.off("bazaar") + g.LETTER_SPOTS["bazaar"]) * 48.0
	var road: Array = g.town.path(g.town.cell_of("bazaar")["start"] * 48.0, spot)
	_ok("к бумаге есть дорога", road.size() > 3, road.size())
	g.story["letters"] = []
	g.hero.letters = []
	R.restore(g, {"free": false, "step": 1}, true)
	G.restore(null)
	G.tick(g)
	g.msgs = []
	g.hero.letters = ["bazaar"]
	_ok("неси домой", R.text(g, "letter:bazaar") == "Донеси находку до дома")
	_ok("в сохранении", "bazaar" in g._story_kept()["letters"] and g.story["letters"].is_empty())
	g._keep_letters()
	_ok("поймали: бумага дома", "bazaar" in g.story["letters"] and g.hero.letters.is_empty())
	G.tick(g)
	var said := str(g.msgs)
	_ok("говорит, что дальше", said.contains("Сделано. Дальше: "), said)
	g.msgs = []
	G.tick(g)
	_ok("один раз", g.msgs.is_empty(), g.msgs)
	g.story["letters"] = []
	R.restore(g, null)
	G.restore(null)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	City._fresh("registan")
	_calm()
	_ride()
	_wait()
	_paper()
	g.god = false
	g.hero.pets = []
	g.city_on = false
	g._new_run()
	return "steed ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]