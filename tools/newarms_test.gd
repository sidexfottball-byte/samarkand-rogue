extends RefCounted
# Новое оружие: чакра возвращается, ножи бьют врасплох, горшок жжёт, трубка усыпляет, веера отбивают стрелы. И подвал, где всё это пробуют.
# --scn --district=city --only=newarms_test
const A := preload("res://tools/arms_test.gd")
const City := preload("res://tools/city_test.gd")
static var g


static func _ok(what: String, good: bool, more = "") -> void:
	City._say(what, good, more)


static func _click(n: int) -> void:
	A._tick(2, true, true)
	A._tick(n)


static func run(game) -> String:
	g = game
	A.g = game
	A.F = g.Feats
	City.g = game
	City.bad = []
	A._room()
	var N = g.NewArms
	var h = g.hero
	# чакра: летит, ранит туда и обратно, рука пуста до возврата
	A._ready_with("chakra")
	var e = A._foe("guard", 150.0)
	_click(16)
	_ok("чакра летит", N.away(g), N.disc)
	A._tick(1, true, true)
	_ok("второй раз не бросить", h.atk_t <= 0.0 or h.atk_t < 0.34 * 0.9, h.atk_t)
	A._tick(170)
	_ok("чакра вернулась", N.disc.is_empty() and 60 - e.hp >= 4, [N.disc, e.hp])
	# отскок от стены: летит в стену рядом и не застревает
	A._ready_with("chakra")
	h.pos = A.mid
	while not g._blocked(h.pos + Vector2(20, 0), 6.0):
		h.pos.x += 8.0
	h.pos.x -= 60.0
	g.inp["aim"] = h.pos + Vector2(150, 0)
	A._tick(2, true, true)
	var turned := false
	for i in 200:
		A._tick(1)
		turned = turned or N.away(g) and not N.disc["home"] and N.disc["vel"].x < 0.0
	_ok("чакра отскочила", turned and N.disc.is_empty(), [turned, N.disc])
	# супер: двое рядом, кольцо задевает обоих
	A._ready_with("chakra")
	var two := [A._foe("guard", 150.0), A._foe("guard", 230.0, 110.0)]
	A._tick(100, true, true)
	A._tick(160)
	_ok("чакра: от врага к врагу", two.all(func(o): return o.hp < 60) and N.disc.is_empty(), A._hits(two))
	# ножи: врасплох больше
	A._ready_with("throwing")
	e = A._foe("guard", 150.0, 0.0, 60, false)
	e.stun = 3.0
	_click(30)
	_ok("нож врасплох", 60 - e.hp >= 2, e.hp)
	# горшок: пол горит, вору ничего, потом гаснет
	A._ready_with("fire_pot")
	e = A._foe("guard", 150.0)
	_click(70)
	_ok("пол горит", N.fires.size() == 1, N.fires.size())
	h.pos = N.fires[0]["pos"] if not N.fires.is_empty() else h.pos
	var hp: int = h.hp
	A._tick(130)
	_ok("жжёт врага, не вора", 60 - e.hp >= 3 and h.hp == hp, [e.hp, h.hp])
	A._tick(200)
	_ok("погас", N.fires.is_empty() and N.pots.is_empty())
	# трубка: кто не ждал — спит, тревоги нет; ударили — вскочил
	A._ready_with("blowpipe")
	e = A._foe("guard", 150.0, 0.0, 60, false)
	_click(50)
	_ok("уснул", N.asleep(e) and e.state != "chase" and e.hp == 60 and not g.wanted, [e.job, e.state, e.hp])
	A._tick(300)
	_ok("спит дальше", N.asleep(e))
	g._hurt_enemy(e, 1, Vector2.RIGHT, 0.0)
	A._tick(30)
	_ok("проснулся от удара", not N.asleep(e) and e.stun <= 0.0, [e.job, e.stun])
	A._ready_with("blowpipe")
	e = A._foe("guard", 150.0)
	e.job.erase("brain")
	e.stun = 1.2
	_click(40)
	A._tick(80)
	_ok("дравшийся уснул позже", N.asleep(e) and e.hp == 59, [e.job, e.hp])
	N.sleep(g, e, 1.0)
	e.stun = 1.0
	A._tick(75)
	_ok("сам проснулся", not N.asleep(e), e.job)
	var boss = A._foe("guard", 90.0)
	boss.job["bossy"] = true
	_ok("главного не усыпить", not N.sleep(g, boss, 5.0))
	# веера: удар отбивает стрелу, вихрь сдувает
	A._ready_with("war_fan")
	g.projs.append({"pos": A.mid + Vector2(120, 0), "vel": Vector2(-400, 0), "dmg": 1, "own": "enemy", "kind": "arrow", "life": 2.0})
	_click(12)
	_ok("веер отбил стрелу", h.hp == 5 and g.projs.all(func(p): return p["own"] == "hero"), [h.hp, g.projs])
	A._ready_with("war_fan")
	e = A._foe("guard", 90.0)
	A._tick(80, true, true)
	g.projs.append({"pos": A.mid + Vector2(-120, 0), "vel": Vector2(60, 0), "dmg": 1, "own": "enemy", "kind": "arrow", "life": 2.0})
	A._tick(26)
	_ok("вихрь", e.pos.x - A.mid.x > 130.0 and h.hp == 5 and g.projs.all(func(p): return p["own"] == "hero"), [e.pos.x - A.mid.x, h.hp])
	# Зульфикар: две дороги врозь
	A._ready_with("zulfikar")
	two = [A._foe("guard", 170.0, 45.0), A._foe("shield", 170.0, -45.0)]
	A._tick(110, true, true)
	A._tick(40)
	_ok("два языка", two.all(func(o): return o.hp <= 56), A._hits(two))
	# вещи: у всех цена, картинка, приём
	for w: String in preload("res://trial.gd").ARMS:
		_ok(w + ": вещь", g.GOODS.has(w) and g.GOODS[w]["wid"] == w and g.Pix.Hero3D.ICONS.has(w))
	_trial()
	return "newarms ok=%s %s" % [City.bad.is_empty(), " | ".join(City.bad)]


# проба: стойки дают оружие, чучело терпит и встаёт снова, домой — со своими вещами
static func _trial() -> void:
	const T := preload("res://trial.gd")
	g.enemies.clear()
	g.projs.clear()
	g._enter_lair()
	g.scene = null
	g.kits_own = ["sling", "whip"]
	g.kit = "whip"
	g.bank = 777
	g.school.start(g, true)
	var h = g.hero
	_ok("проба открылась", g.school.active and g.school.trial and g.mode == "play", g.mode)
	for i in T.ARMS.size():
		h.pos = T.spot(i) * 48.0 + Vector2(0, 26)
		A._tick(3)
		_ok("стойка " + T.ARMS[i], g._weapon_def() == g.WEAPONS[T.ARMS[i]], g.kit)
	var d = g.enemies.filter(func(e): return e.straw)[0]
	_ok("чучело крепкое", d.hp == T.HP)
	g._hurt_enemy(d, 99, Vector2.RIGHT, 0.0)
	A._tick(120)
	_ok("чучело встало", g.enemies.filter(func(e): return e.straw and not e.dead).size() == 3)
	T.take(g, "war_fan")
	h.pos = T.DUMMIES[1] * 48.0 + Vector2(-60, 0)
	var shots := 0
	for i in 400:
		A._tick(1)
		if g.projs.any(func(p): return p["own"] == "enemy"):
			shots += 1
	_ok("Карим стреляет", shots > 0 and h.hp == h.max_hp and not h.dead, [shots, h.hp])
	h.pos = T.DOOR * 48.0
	A._tick(3)
	_ok("домой со своим", g.mode == "lair" and not g.school.active and not g.school.trial and g.kit == "whip" and g.kits_own == ["sling", "whip"] and g.bank == 777, [g.mode, g.kit, g.kits_own, g.bank])