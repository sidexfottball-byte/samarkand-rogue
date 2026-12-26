extends RefCounted
# Броня: --scn --district=city --only=suits_test. Каждая механика в игре: удары, шум, ход, шипы, солнце, огонь, карманы.
static var g
static var S
static var bad := []


static func _ok(what: String, good: bool, more = "") -> void:
	if not good:
		bad.append("%s %s" % [what, str(more)])


static func _wear(id: String) -> void:
	S.fit(g, String(g.worn["body"]), id)
	g.worn["body"] = id
	g.hero.armor_cd = 0.0
	g.hero.inv_t = 0.0
	g.hero.hp = g.hero.max_hp
	S.pricked = {}
	S.shine = 0.0


static func _foe(at: Vector2):
	var e = g._enemy("guard", at.x / 48.0, at.y / 48.0, [])
	e.hp = 6
	e.state = "chase"
	return e


# сколько прошёл за секунду бегом и сколько нашумел
static func _run_() -> Array:
	g.enemies.clear()
	var h = g.hero
	h.pos = home
	h.kb = Vector2.ZERO
	var loud := 0.0
	var from: Vector2 = h.pos
	for k in 40:
		g.inp["move"] = Vector2.RIGHT if k < 20 else Vector2.LEFT
		g.time += 1.0 / 60.0
		var was: Vector2 = h.pos
		g._update_hero(1.0 / 60.0)
		loud += h.pos.distance_to(was)
	g.inp["move"] = Vector2.ZERO
	return [loud, from]


static var home := Vector2.ZERO


static func run(game) -> String:
	g = game
	S = g.Suits
	bad = []
	g.save_path = "user://suits_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 6
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g.god = false
	g.houses.reset()
	g.clothes_own = []
	g.worn = {"body": "", "head": ""}
	g._new_run()
	g.mode = "play"
	seed(7)
	var h = g.hero
	h.pets = []
	h.weapon = null
	home = h.pos
	var plain: int = h.max_hp
	# вид: каждый кадр каждой брони рисуется и отличается от базовой
	for id: String in S.KINDS:
		for dir in ["down", "right", "up"]:
			var fr: Array = g.Pix.Hero3D.frame("hero_" + id, dir, "dash", 3)
			_ok("вид " + id, fr.size() == 3)
			if fr.size() == 3 and S.base(id) != id:
				_ok("краски " + id, fr[0].get_data() != g.Pix.Hero3D.frame("hero_" + S.base(id), dir, "dash", 3)[0].get_data())
		_ok("факел " + id, g.Pix.Hero3D.frame("hero_" + id + "_torch", "down", "stride", 2).size() == 3)
		_ok("иконка " + id, g.Pix.tex("c_" + id, 0).get_width() > 10)
		_ok("прежний вид " + id, g.Dress.plain("hero@night_%s_wrap" % id) == "hero_" + S.base(id), g.Dress.plain("hero@night_%s_wrap" % id))
	for id: String in S.NEW:
		_ok("сеть " + id, id in g.net.WORN and g.net.WORN.size() <= 16)
		_ok("слова " + id, g.CLOTHES.has(id) and g.CLOTHES[id]["price"] == S.KINDS[id]["price"])
	# сердца
	for id: String in S.KINDS:
		_wear(id)
		_ok("сердца " + id, h.max_hp == plain + int(S.KINDS[id].get("heart", 0)), h.max_hp)
	# пластины съедают удар, второй сразу проходит
	for id: String in ["lamellar", "heavy", "black", "spike", "mirror", "dev", "felt"]:
		_wear(id)
		g.enemies.clear()
		var hp: int = h.hp
		g._hurt_hero(1, h.pos + Vector2(400, 0))
		_ok("держит " + id, h.hp == hp and is_equal_approx(h.armor_cd, S.KINDS[id]["plate"]), [h.hp, h.armor_cd])
		h.inv_t = 0.0
		g._hurt_hero(1, h.pos + Vector2(400, 0))
		_ok("второй проходит " + id, h.hp == hp - 1, h.hp)
	_wear("pocket")
	var hp0: int = h.hp
	g._hurt_hero(1, h.pos + Vector2(400, 0))
	_ok("карманы не держат", h.hp == hp0 - 1)
	# ход и рывок
	_wear("")
	var free: float = _run_()[0]
	g._begin_dodge(Vector2.RIGHT, h.pos + Vector2(200, 0))
	var jump: float = h.dodge_distance
	h.roll_t = 0.0
	_wear("heavy")
	var slow: float = _run_()[0]
	_ok("тяжёлая медленнее", slow < free * 0.9 and slow > free * 0.7, [free, slow])
	g._begin_dodge(Vector2.RIGHT, h.pos + Vector2(200, 0))
	_ok("тяжёлая прыгает ближе", h.dodge_distance < jump * 0.7, [jump, h.dodge_distance])
	h.roll_t = 0.0
	_wear("leather")
	_ok("в коже быстрее", _run_()[0] > free * 1.02)
	# шум шагов: кольчуга громче, чёрная тише
	_ok("шум", S.KINDS["mail"]["noise"] > 1.3 and S.KINDS["black"]["noise"] < 0.4)
	# шипы
	h.pos = home
	_wear("spike")
	h.armor_cd = 9.0
	g.enemies.clear()
	var e = _foe(h.pos + Vector2(60, 0))
	g._hurt_hero(1, e.pos)
	_ok("шипы колют", e.hp == 5 and e.stun > 0.0, [e.hp, e.stun])
	h.inv_t = 0.0
	g._hurt_hero(1, e.pos)
	_ok("не чаще", e.hp == 5, e.hp)
	var far = _foe(h.pos + Vector2(300, 0))
	h.inv_t = 0.0
	S.pricked = {}
	g._hurt_hero(1, h.pos + Vector2(300, 0))
	_ok("стрела не колется", far.hp == 6)
	# зеркало: днём слепит, ночью нет
	_wear("mirror")
	g.enemies.clear()
	e = _foe(h.pos + Vector2(70, 0))
	e.windup = 0.4
	var sun: float = g.air.sun
	g.air.sun = 1.0
	g.air.strength = 0.0
	if g.air.outside(g, h.pos):
		S.tick(g, 0.016)
		_ok("ослеп", e.stun > 1.0 and e.windup == 0.0 and S.shine > 8.0, [e.stun, S.shine])
		e.stun = 0.0
		e.windup = 0.4
		S.tick(g, 0.016)
		_ok("не подряд", e.stun == 0.0)
	else:
		_ok("вышел на улицу", false)
	S.shine = 0.0
	g.air.sun = 0.0
	S.tick(g, 0.016)
	_ok("ночью обычная", e.stun == 0.0)
	g.air.sun = sun
	g.enemies.clear()
	# огонь
	_wear("dev")
	_ok("шкура не горит", S.fireproof(g))
	_wear("lamellar")
	_ok("пластины горят", not S.fireproof(g))
	# карманы
	_wear("pocket")
	h.inv = []
	for k in 20:
		g.pause.store_weapon(g, {"k": "weapon", "id": "wood_axe", "dur": 5, "max": 5, "src": ""})
	_ok("карманы", h.inv.size() == 15, h.inv.size())
	_wear("")
	h.inv = []
	for k in 20:
		g.pause.store_weapon(g, {"k": "weapon", "id": "wood_axe", "dur": 5, "max": 5, "src": ""})
	_ok("без карманов", h.inv.size() == 10, h.inv.size())
	h.inv = []
	# с прилавка: сразу на плечи, продавец может вырвать, дома становится своей
	_ok("взял", g._apply_good("a_heavy", true, null) and g.worn["body"] == "heavy" and h.max_hp == plain + 1 and "heavy" in h.new_clothes)
	_ok("второй раз не взять", not g._apply_good("a_heavy", true, null))
	_ok("вырвали", S.give_back(g, "heavy") and g.worn["body"] == "" and h.max_hp == plain)
	_ok("кольчуга", g._apply_good("armor", false, null) and g.worn["body"] == "mail" and h.max_hp == plain + 1)
	# бронники стоят у мастеров
	var shops := []
	for p in g.town.props_all:
		if p["kind"] == "trade" and String(p["label"]) in ["Бронник Саид", "Кожевник Юнус"]:
			shops.append(p["label"])
	_ok("бронники", shops.size() == 2, shops)
	# стойка в логове
	g.worn = {"body": "", "head": ""}
	g.clothes_own = []
	g.bank = 1000
	S.pick = "mail"
	_ok("купил", S.wear(g) and g.worn["body"] == "mail" and g.bank == 780, g.bank)
	_ok("снял", S.wear(g) and g.worn["body"] == "")
	S.pick = "dev"
	S.hides = 0
	_ok("без шкуры нет", not S.wear(g) and g.bank == 780)
	S.skin(g, h.pos)
	_ok("сшил", S.wear(g) and S.hides == 0 and g.worn["body"] == "dev", [S.hides, g.bank])
	for k in S.NEW.size():
		var o: Dictionary = S.object(g)
		_ok("стойка " + S.pick, String(o["verb"]) != "" and String(o["info"]) != "")
		S.turn(g)
	_ok("круг", S.pick == "dev")
	# сохранение, старое и испорченное
	S.hides = 3
	S.restore(JSON.parse_string(JSON.stringify(S.data())))
	_ok("сохранение", S.hides == 3 and S.pick == "dev")
	S.restore({"hides": "много", "pick": 7})
	_ok("мусор", S.pick == "mail")
	S.restore(null)
	_ok("старое", S.hides == 0 and S.pick == "mail")
	g.worn = {"body": "", "head": ""}
	g.clothes_own = []
	return "suits ok=%s %s" % [str(bad.is_empty()), " | ".join(bad)]
