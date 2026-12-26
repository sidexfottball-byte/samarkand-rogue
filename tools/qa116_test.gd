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
	_goods()
	_shop()
	_home()
	_fight()
	_ropes()
	_town()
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


static func _goods() -> void:
	var h = g.hero
	var Y = g.Yard
	# INV-04: железо занимает плечи, жила без места не тратится
	h.pets = []
	Y.bag = {"wood": Y.cap(g), "ore": Y.cap(g)}
	g.smithy.bag = Y.cap(g)
	_ok("INV-04 полон", Y.grab(g, "iron", 1) == 0 and Y.grab(g, "wood", 1) == 0 and g.smithy.bag == Y.cap(g))
	var ore := {"node": "ore", "hits": 1, "shake": 0.0, "pos": h.pos, "nid": "проба"}
	g.Works._dig(g, ore)
	_ok("INV-04 жила цела", ore["hits"] == 1 and not g.Works.taken.has("проба"))
	Y.bag = {}
	g.smithy.bag = 0
	# INV-08: куртка с карманами вмещает больше, и казан это знает
	g.worn["body"] = "pocket"
	g.larder = {"gosht": 1, "sabzi": 1, "piyoz": 1}
	h.inv = []
	for i in g.pause.CAP:
		h.inv.append({"k": "weapon", "id": "wood_axe", "dur": 5, "max": 5, "src": ""})
	g.den.start_cook(g, "shurpa")
	_ok("INV-08 варит", g.den.cook.get("rec", "") == "shurpa")
	g.den.cook = {}
	g.worn["body"] = ""
	# INV-16: украл самсу с полной сумкой: съел, руки пусты
	var was: bool = g.live
	g.live = true
	h.carry = null
	g._apply_good("samsa", true, null)
	_ok("INV-16 руки пусты", h.carry == null and h.claim != null and h.claim["id"] == "samsa", [h.carry, h.claim])
	g.live = was
	h.claim = null
	h.inv = []
	# INV-18: городской топор сломался в колодце
	g.deep.run = {"eaten": []}
	h.weapon = {"id": "axe", "dur": 1, "max": 7, "src": "", "took": 3}
	h.holster = false
	g.runes.arms.erase("axe")
	g._use_weapon()
	_ok("INV-18 записан сломанным", h.weapon == null and g.deep.run["eaten"] == [3], g.deep.run)
	g.deep.run = {}
	# INV-19: отнял бурдюк и одежду
	var man = g._enemy("guard", 1.0, 1.0, [])
	man.stall = {"goods": []}
	for id in ["skin", "d_trader"]:
		g.Needs.skin = false
		g.dress.bought = []
		g._apply_good(id, true, man)
		_ok("INV-19 взял " + id, g.Needs.skin or "trader" in g.dress.bought)
		g._merchant_reclaim(man)
		_ok("INV-19 вернул " + id, not g.Needs.skin and g.dress.bought.is_empty() and id in man.stall["goods"], man.stall)
	man.gone = true
	# INV-10: четвёртая такая же руна в тело не встаёт
	var body: Array = g.runes.body
	g.runes.body = ["soya", "soya", "soya"]
	_ok("INV-10 лишняя в мешочек", g.runes.fits(g, "soya") != "")
	g.runes.body = body
	# INV-09: кольчуга со стойки на участке даёт сердце и забирает его назад
	g.worn["body"] = ""
	if not "mail" in g.clothes_own:
		g.clothes_own.append("mail")
	g.Suits.dents = {}
	var hp: int = h.max_hp
	g._toggle_cloth("mail")
	_ok("INV-09 надел", h.max_hp == hp + 1, h.max_hp - hp)
	g._toggle_cloth("mail")
	_ok("INV-09 снял", h.max_hp == hp, h.max_hp - hp)


static func _shop() -> void:
	var Y = g.Yard
	var S = g.Shop
	Y.restore(null)
	var lot: Dictionary = Y.ready(Y.make("t", "bazaar"))
	Y.lots = [lot]
	var s: Dictionary = lot["shop"]
	# INV-03: склад не берёт больше, чем переживёт загрузку
	for i in 599:
		s["goods"].append(S.ware(g, "kumgan"))
	g.hero.bag = [{"id": "kumgan", "from": ""}, {"id": "atlas", "from": ""}]
	S.stow(g, lot)
	_ok("INV-03 лишнее в сумке", s["goods"].size() == 600 and g.hero.bag.size() == 1)
	# INV-17: своя вещь помнит, когда украдена
	s["goods"] = []
	g.hero.bag = [{"id": "kumgan", "from": "", "ware": {"id": "kumgan", "day": 1, "hot": true}}]
	S.stow(g, lot)
	_ok("INV-17 день тот же", int(s["goods"][0]["day"]) == 1, s["goods"])
	# INV-06: скидку сегодня уже просили
	s["begged"] = 5
	_ok("INV-06 после загрузки помнит", int(S.restore(JSON.parse_string(JSON.stringify(s)))["begged"]) == 5)
	# INV-14: заказ живёт до обещанного дня
	s["order"] = {"id": "kumgan", "who": "Бек", "pay": 100, "till": 5}
	S._day(g, lot, 4)
	_ok("INV-14 ждёт", s["order"].get("who", "") == "Бек")
	S._day(g, lot, 6)
	_ok("INV-14 ушёл", s["order"].is_empty())
	# INV-20: заказ в счёте недели
	s["order"] = {"id": "kumgan", "who": "Бек", "pay": 100, "till": 9}
	s["goods"] = [S.ware(g, "kumgan")]
	s["week"] = 7
	S._deliver(g, lot)
	_ok("INV-20 неделя", int(s["week"]) == 107)
	# INV-15: месяц за полцены кончается
	var day: int = g.day_n
	s["man"] = S._hand({"nm": "Али", "style": S.MEN[0][1], "wage": 12, "sly": 0.1, "lv": 1})
	S._judge(g, lot, "debt")
	g.Talk.close()
	_ok("INV-15 полцены", int(s["man"]["wage"]) == 6)
	s["man"] = S._hand(JSON.parse_string(JSON.stringify(s["man"])))
	g.day_n = day + 29
	S._wage(g, lot)
	_ok("INV-15 ещё полцены", int(s["man"]["wage"]) == 6)
	g.day_n = day + 30
	S._wage(g, lot)
	_ok("INV-15 месяц прошёл", int(s["man"]["wage"]) == 12)
	g.day_n = day
	Y.restore(null)


static func _home() -> void:
	var Y = g.Yard
	Y.restore(null)
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	var lot: Dictionary = Y.ready(Y.make(d["id"], d["cell"]))
	lot["land"] = Y.Land.OLD.duplicate()
	Y.lots = [lot]
	g.hero.pos = d["at"] + Vector2(0, 20)
	g.houses.enter(g, d)
	# INV-07: разбитый хауз не поит
	lot["blocks"]["20,9"] = ["water", 0]
	lot["blocks"]["21,9"] = ["bed", 1]
	lot["beds"]["21,9"] = {"crop": "qovun", "grow": 0, "dry": 0, "watered": 0, "rot": false}
	Y.Land.morning(g, 5)
	_ok("INV-07 разбитый не поит", int(lot["beds"]["21,9"]["watered"]) == 0)
	lot["blocks"]["20,9"][1] = 9
	Y.Land.morning(g, 5)
	_ok("INV-07 целый поит", int(lot["beds"]["21,9"]["watered"]) == 5)
	# INV-12: разбитая пашня не в счёт
	lot["blocks"]["22,12"] = ["arable", 2]
	lot["blocks"]["23,12"] = ["arable", 0]
	_ok("INV-12 одна клетка", Y.Land.patch(lot, "22,12").size() == 1)
	# INV-13: сломанную мебель даром целой не переставить
	lot["blocks"]["24,12"] = ["tahta", 0]
	_ok("INV-13 сперва почини", not Y.take(g, lot, Vector2i(24, 12)) and lot["blocks"].has("24,12"))
	# INV-28: лишние монеты на руки, а не сверх тайника
	lot["blocks"]["25,12"] = ["divan", 2]
	g.bank = g._bank_cap()
	var coins: int = g.hero.coins
	Y.take(g, lot, Vector2i(25, 12))
	_ok("INV-28 тайник не лопнул", g.bank == g._bank_cap() and g.hero.coins == coins + 45, [g.bank, g.hero.coins - coins])
	# INV-26: казан разбили, пока варил
	lot["blocks"]["26,12"] = ["kazan", 3]
	g.Stead.spot = Y.foot(g, Vector2i(26, 12)) - Vector2(0, 14)
	_ok("INV-26 цел", g.Stead.standing(g, lot))
	lot["blocks"]["26,12"][1] = 0
	_ok("INV-26 разбит", not g.Stead.standing(g, lot))
	# INV-25, 27: музей
	var M = g.museum
	var id: String = M.ITEMS[0][0]
	M.state = {id: M.WAITS}
	g.bank = g._bank_cap() - 1
	# полный тайник не мешает: деньги ложатся в кассу лавки, а без прилавка вещь остаётся
	var shop: Dictionary = g.Shop.any(g)
	var till: int = int(shop["shop"]["till"]) if not shop.is_empty() else 0
	var sold: bool = M._sell(g, id)
	_ok("INV-25 вещь и деньги", g.bank == g._bank_cap() - 1 and (not sold and M.state.has(id) if shop.is_empty() else sold and not M.state.has(id) and int(shop["shop"]["till"]) > till), [sold, shop.is_empty()])
	M.state = {id: M.SHOWN}
	g.bank = 0
	M.paid_day = g.day_n - 2
	M.morning(g)
	_ok("INV-27 без полки не платят", g.bank == 0, g.bank)
	lot["blocks"]["27,12"] = ["trophy", 2]
	M.paid_day = g.day_n - 2
	M.morning(g)
	_ok("INV-27 с полкой платят", g.bank > 0)
	M.state = {}
	g.houses.leave(g, g.houses.home["at"], true)
	Y.restore(null)


const AR := preload("res://tools/arms_test.gd")
const J := preload("res://jinn.gd")

static func _foe(kind: String, off: Vector2, hp := 30):
	var e = g._enemy("guard", 1.0, 1.0, [])
	e.type = kind
	e.pos = g.hero.pos + off
	e.hp = hp
	e.face = off.angle()
	e.state = "chase"
	e.stun = 9.0
	return e


static func _alone_here() -> void:
	g.hero.pos = AR.mid
	g.enemies = []
	g.projs = []
	g.hero.hp = g.hero.max_hp
	g.hero.inv_t = 0.0


static func _fight() -> void:
	AR.g = g
	AR.City.g = g
	AR._room()
	var h = g.hero
	var R = g.runes
	_alone_here()
	# COM-03: стрела помнит руны своего оружия
	var plain := {}
	for set_: Dictionary in [{}, {"temir": 2}]:
		_alone_here()
		var e = _foe("guard", Vector2(100, 0))
		h.runes = set_
		g.projs.append({"pos": h.pos, "vel": Vector2(800, 0), "dmg": 2, "own": "hero", "kind": "arrow", "life": 1.0, "lift": 34.0})
		g._update_projs(0.01)
		h.runes = {"temir": 3} if set_.is_empty() else {}
		for k in 20:
			g._update_projs(0.01)
		plain[set_.size()] = 30 - e.hp
	_ok("COM-03 стрела", plain == {0: 2, 1: 4}, plain)
	for set_: Dictionary in [{}, {"temir": 2}]:
		_alone_here()
		var e = _foe("guard", Vector2(150, 0))
		AR._arm("my_spear")
		h.runes = set_
		g.aim_at = e.pos + Vector2(0, -40)
		h.face = 0.0
		g.Javelin.cast(g, "my_spear", 4)
		h.runes = {}
		for k in 30:
			g.Javelin.tick(g, 0.016)
		plain[set_.size()] = 30 - e.hp
		g.Javelin.back(g)
	_ok("COM-03, COM-12 копьё в грудь", plain == {0: 4, 1: 6}, plain)
	# COM-05: колонна держит и копьё, и клинок
	_alone_here()
	var post: Dictionary = g._prop("pillar", 0.0, 0.0, [[Vector2(0, -6), 18.0]], true)
	post["pos"] = h.pos + Vector2(50, 6)
	var e = _foe("guard", Vector2(105, 0))
	_ok("COM-05 рукой не достать", not g.Feats._reach(g, e))
	AR._arm("my_spear")
	g.aim_at = e.pos + Vector2(0, -34)
	g.Javelin.cast(g, "my_spear", 4)
	for k in 30:
		g.Javelin.tick(g, 0.016)
	_ok("COM-05 копьё в камне", e.hp == 30 and g.Javelin.out["stuck"] == "wall", [e.hp, g.Javelin.out.get("stuck")])
	g.Javelin.back(g)
	g.props.erase(post)
	_ok("COM-05 без колонны достать", g.Feats._reach(g, e))
	# COM-04, 13: дым не ранить и копьё в нём не вязнет
	_alone_here()
	e = _foe("guard", Vector2(60, 0), 8)
	e.job = {"brain": J.brain, "ward": J.ward, "jug": {}, "step": "smoke", "t": 0.0}
	AR._arm("kard")
	h.face = 0.0
	h.feat = "kard"
	g.Feats.strike(g)
	h.feat = ""
	_ok("COM-04 дым не кровит", e.hp == 8 and not e.job.has("bleed"), e.job.keys())
	AR._arm("my_spear")
	g.aim_at = e.pos + Vector2(0, -34)
	g.Javelin.cast(g, "my_spear", 4)
	for k in 6:
		g.Javelin.tick(g, 0.016)
	_ok("COM-13 копьё насквозь", e.hp == 8 and g.Javelin.out["stuck"] != "foe")
	g.Javelin.back(g)
	# COM-06: закалённая праща бьёт сильнее
	var hits := []
	for lv in [0, 3]:
		_alone_here()
		AR._arm("sling")
		g.smithy.temper["sling"] = lv
		h.charge = 0.6
		h.face = 0.0
		g.aim_at = h.pos + Vector2(200, 0)
		h.feat = ""
		g._hero_strike()
		hits.append(int(g.projs[-1]["dmg"]))
	g.smithy.temper.erase("sling")
	_ok("COM-06 праща", hits == [2, 5], hits)
	# COM-14, 15: огонь на полу ничей и щит от него не спасает
	_alone_here()
	e = _foe("shield", Vector2(200, 0))
	e.face = PI
	h.runes = {"temir": 3, "ot": 2}
	R.fires = []
	g.torch.pools = [{"pos": e.pos + Vector2(-20, 0), "r": 60.0, "burn": 1.0, "next": 0.0, "seed": 0}]
	g.torch._burn(g, 0.016)
	_ok("COM-14, 15 огонь", e.hp == 29 and R.fires.is_empty(), [e.hp, R.fires])
	g.torch.pools = []
	h.runes = {}
	# COM-10: обезьянка обирает одного стражника один раз
	_alone_here()
	e = _foe("guard", Vector2(80, 0))
	var coins: int = h.coins
	for k in 4:
		g.Pets._ride(g, {"kind": "monkey", "lv": 2, "foe": e, "pos": e.pos, "lift": 0.0, "face": 1, "t": 1.5})
	_ok("COM-10 один карман", h.coins > coins and h.coins <= coins + 10 and not e.robbed, h.coins - coins)
	# COM-16: смена оружия сбрасывает замах
	h.charge = 0.9
	h.primed = true
	g.pause.use(g, {"k": "kit", "id": g.kit})
	_ok("COM-16 замах сброшен", h.charge == 0.0 and not h.primed)
	# COM-18: шкура дэва в огне не спасает от стрел
	_alone_here()
	g.worn["body"] = "dev"
	g.Suits.dents = {}
	h.armor_cd = 99.0
	_ok("COM-18 не жжёт", g.Suits.fireproof(g) and h.inv_t == 0.0)
	# COM-19, 21: шип ранит того, кто бил, и не помнит старых врагов
	g.worn["body"] = "spike"
	g.Suits.pricked = {}
	for k in 3:
		_alone_here()
		var by = _foe("guard", Vector2(61, 0))
		var near = _foe("guard", Vector2(34, 0))
		g.time += 30.0
		g.Suits.answer(g, by.pos)
		_ok("COM-19 тот самый", by.hp == 29 and near.hp == 30, [by.hp, near.hp])
	_ok("COM-21 чужих не держит", g.Suits.pricked.size() == 1, g.Suits.pricked.size())
	g.worn["body"] = ""
	_alone_here()
	g.deep.leave(g)


static func _ropes() -> void:
	var R = g.Ropes
	AR.City._fresh("bibi")
	g.god = false
	var h = g.hero
	var r: Dictionary = R.by.values().filter(func(q): return R.where(q["i"]) == "bibi" and not q.get("perch", false))[0]
	# MOV-01: в обмороке по канату не ходят и не прыгают
	R.stand(g, r, 0)
	h.rope["u"] = 100.0
	h.pos.x = r["a"].x + 100.0
	h.faint_t = 2.0
	g.inp["move"] = Vector2.RIGHT
	g.inp["roll"] = true
	for k in 20:
		R.walk(g, 0.016)
	_ok("MOV-01 висит", h.rope != null and h.rope["u"] == 100.0, h.rope)
	h.faint_t = 0.0
	g.inp["roll"] = false
	# MOV-07: Shift на канате — тихий шаг
	g.inp["sneak"] = true
	R.walk(g, 0.016)
	_ok("MOV-07 тихо", h.moving and not g._hurries())
	g.inp["sneak"] = false
	R.walk(g, 0.016)
	_ok("MOV-07 обычно", h.moving and g._hurries())
	g.inp["move"] = Vector2.ZERO
	# MOV-06: раненый пёс внизу отлёживается
	h.pets = [{"kind": "dog", "pos": h.pos + Vector2(80, 0)}]
	g.Pets._ready_pet(h.pets[0])
	h.pets[0]["hp"] = 0
	g.Pets._go(h.pets[0], "down")
	for k in 600:
		g.Pets.heal(g, 1.0 / 60.0)
	_ok("MOV-06 встал", h.pets[0]["st"] == "follow" and h.pets[0]["hp"] > 0, h.pets[0]["st"])
	h.pets = []
	# MOV-14: стражник на твёрдой крыше не падает, на канате падает
	R.stand(g, r, 0)
	var men := []
	for u in [R.ledge(r, 0), 120.0]:
		var e = _foe("guard", Vector2.ZERO)
		e.pos = Vector2(r["a"].x + u, h.pos.y)
		e.job["rope"] = {"i": r["i"], "phase": R.Phase.WALK, "t": 0.0, "side": 0, "u": u, "up": R.HIGH, "w": -1.0, "hit": 0.0}
		men.append(e)
	R.sever(g, r, 0)
	_ok("MOV-14 на крыше стоит", men[0].job["rope"]["phase"] == R.Phase.WALK and men[1].job["rope"]["phase"] == R.Phase.FALL)
	# MOV-02: в тот же день канат обрублен и в новом городе, завтра цел
	var c: Dictionary = g.town.cell_of("bibi")
	R._free_hero(h)
	g.town._refill(g, c)
	_ok("MOV-02 обрублен", R.by[r["i"]]["cut"] and R.by[r["i"]]["props"][0]["kind"] == "deco")
	R.restore(JSON.parse_string(JSON.stringify(R.data(g))))
	_ok("MOV-02 в записи", R.worn(g, "c%d" % r["i"]) == 0, R.wear)
	g.day_n += 1
	g.town._refill(g, c)
	_ok("MOV-02 завтра цел", not R.by[r["i"]]["cut"])
	# MOV-13: на площадке без каната стражник достаёт вора
	AR.City._fresh("bazaar")
	h = g.hero
	var perch: Dictionary = R.by.values().filter(func(q): return q.get("perch", false))[0]
	R.stand(g, perch, 0)
	var e = _foe("guard", Vector2.ZERO)
	e.stun = 0.0
	e.pos = Vector2(perch["a"].x + R.ledge(perch, 1), h.pos.y)
	e.job["rope"] = {"i": perch["i"], "phase": R.Phase.WALK, "t": 0.0, "side": 1, "u": R.ledge(perch, 1), "up": R.HIGH, "w": -1.0, "hit": 0.0}
	for k in 10:
		R.guard(g, e, 0.016)
	_ok("MOV-13 замах", e.windup > 0.0 or e.swing > 0.0)
	# MOV-15, 16: с крыши торговец не вырвет, а брошенное помнит
	h.claim = {"id": "samsa", "m": null, "tag": 0}
	R._free_hero(h)
	R.start(g, perch, 0)
	_ok("MOV-16 помнит", h.claim != null)
	h.claim = null
	R._free_hero(h)
	# навес держит счёт и после логова
	var t: Dictionary = g.Tents.list.filter(func(q): return q["cell"] == g.town.now)[0]
	t["n"] = 3
	R.wears(g, t["key"], int(t["day"]), 3)
	g.town._refill(g, g.town.cells[g.town.now])
	var same: Array = g.Tents.list.filter(func(q): return q["key"] == t["key"])
	_ok("MOV-02 навес", same.size() == 1 and int(same[0]["n"]) == 3, same.size())
	# MOV-08, 10: звери рядом, но не в стене и не друг на друге
	var bad := 0
	var homes: Array = g.houses.doors.filter(func(q): return q["kind"] in ["poor", "upper"]).slice(0, 6)
	for d in homes:
		h.pets = [{"kind": "dog"}, {"kind": "cat"}, {"kind": "camel"}]
		g.houses.enter(g, d)
		for a in h.pets:
			bad += int(g._blocked(a["pos"], 8.0))
		bad += int(h.pets[0]["pos"].distance_to(h.pets[1]["pos"]) < 20.0)
		g.houses.leave(g, d["at"], true)
	_ok("MOV-08, 10 не в стене", homes.size() > 0 and bad == 0, [homes.size(), bad])
	h.pets = []


static func _town() -> void:
	AR.City._fresh("registan")
	g.god = false
	var h = g.hero
	var D = preload("res://dwellers.gd")
	var W = g.Works
	var day: int = g.day_n
	# W01: стрелка не закрывает разговор и после отпускания
	g.Talk.open(g, null, "Проба", "smith", "?", [{"t": "а", "act": func(): return ""}, {"t": "б", "act": func(): return ""}])
	g.Talk.on["t"] = 1.0
	g.Talk.on["nav"] = 0.3
	g.inp["move"] = Vector2.DOWN
	_ok("W01 стрелка листает", not g.Talk._walks(g))
	g.Talk.on["nav"] = 0.0
	_ok("W01 шаг уводит", g.Talk._walks(g))
	g.inp["move"] = Vector2.ZERO
	# W10: клавиши дел за разговором молчат
	for k in ["sochki", "sip", "mask"]:
		g.inp[k] = true
	g.Talk.update(g, 0.016)
	_ok("W10 молчат", g.Talk.on != null and not g.inp["sochki"] and not g.inp["sip"] and not g.inp["mask"])
	g.Talk.close()
	# W02: укрытие раз в день и после загрузки
	var id: String = D.LIST.keys()[0]
	D.hid_day[id] = day
	D.restore(JSON.parse_string(JSON.stringify(D.data())))
	_ok("W02 помнит", D.hid_day.get(id, 0) == day)
	# W03: у бандита чужого не ищут; W27: еда годится; W17: старая находка не в счёт
	D.task = {"k": "guard", "from": id, "to": id, "item": "весы", "has": false, "cell": g.lvl.key}
	var e = _foe("guard", Vector2(60, 0))
	e.gang = true
	D.pocketed(g, e)
	_ok("W03 бандит не в счёт", not D.task["has"])
	e.gang = false
	D.pocketed(g, e)
	_ok("W03 стражник", D.task["has"])
	D.task = {"k": "want", "from": id, "to": id, "item": "дыня", "good": "melon", "has": false, "cell": g.lvl.key}
	h.inv = [{"k": "food", "id": "melon", "bad": false}]
	_ok("W27 дыня из сумки", D._ready(g, id))
	D._finish(g, id)
	_ok("W27 отдал", h.inv.is_empty() and D.task == null)
	D.task = {"k": "find", "from": id, "to": id, "item": "дудочка", "has": false, "cell": g.lvl.key, "at": h.pos}
	D._pick(g, {"pos": h.pos, "sign": "другая"})
	_ok("W17 чужая потеря", not D.task["has"])
	D._pick(g, {"pos": h.pos, "sign": D._sign()})
	_ok("W17 своя", D.task["has"])
	# W04: и ночью потеря на месте
	D.task["has"] = false
	var clock: float = g.clock
	g.clock = 1000.0
	g.props = g.props.filter(func(p): return p["name"] != "lost")
	D.fill(g, g.lvl.key)
	_ok("W04 ночью лежит", g.props.any(func(p): return p["name"] == "lost"))
	D._sweep(g)
	D.task = null
	g.clock = clock
	# W06: та же верёвка сегодня пуста, завтра с халатом
	var r := {"wear": "r1 1", "day": day, "taken": false, "ink": "linered", "name": "line"}
	g.worn["body"] = ""
	g.Robe.take(g, r)
	_ok("W06 сегодня пусто", g.Ropes.worn(g, "r1 1") == 1)
	g.day_n += 1
	_ok("W06 завтра новый", g.Ropes.worn(g, "r1 1") == -1)
	g.day_n = day
	# W07: ушедший хозяин не узнаёт
	var host = g._civ("citizen", "citizen", h.pos + Vector2(80, 0))
	host.face = PI
	host.gone = true
	g.Robe.owner = host
	g.Robe._host(g, 5.0)
	_ok("W07 хозяина нет", g.Robe.on != "")
	# W21: форма снимает халат
	g.Robe.shed(g)
	_ok("W21 одна личина", g.Robe.on == "")
	# W09: полная сумка — честные слова
	h.pets = []
	g.Yard.bag = {"wood": g.Yard.cap(g), "brick": g.Yard.cap(g)}
	g.msgs = []
	W._paid(g)
	_ok("W09 нести некуда", str(g.msgs).contains("некуда"), g.msgs)
	g.Yard.bag = {}
	# W08, 13, 20: стройка помнит кражи, спешку и налёт
	W.lifted = {"дом": [day, 3]}
	W.hurried = {"дом": day}
	W.night_n = day
	W.raid = {"d": {"id": "цель"}, "foes": [], "t": 0.0}
	W.restore(JSON.parse_string(JSON.stringify(W.data())))
	_ok("W08, 13, 20 запись", W.lifted["дом"] == [day, 3] and W.hurried["дом"] == day and W.ruins.get("цель", 0) == day and W.raid.is_empty(), W.data())
	# W16: через три дня дом цел и без нового выхода
	var home: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "poor")[0]
	W._ruin(g, home)
	g.day_n += 3
	W._healed(g)
	_ok("W16 починили", home["kind"] == "poor" and not W.ruins.has(home["id"]))
	g.day_n = day
	# W24: вор оторвался — разбойники снова за дело
	e = _foe("guard", Vector2(300, 0))
	e.state = "patrol"
	e.stun = 0.0
	W.raid = {"d": home, "foes": [e], "t": 0.0}
	W._raid(g, 0.016)
	_ok("W24 вернулись", e.job.has("brain"))
	W.raid = {}
	W.restore(null)
	# W12: отказ не перекладывает монеты
	h.coins = 0
	h.purse_left = 0
	g.bank = 100
	g.Stead.paid(g, 25, func(): return false)
	_ok("W12 монеты на месте", h.coins == 0 and g.bank == 100, [h.coins, g.bank])
	# W28: трата из домашнего кошелька добычу не съедает
	h.coins = 60
	h.purse_left = 60
	g._pay(20)
	h.coins += 6
	_ok("W28 добыча видна", h.coins > h.purse_left)
	# W29: награды нет — плакатов нет
	g.bounty.gold = 1
	var q: Dictionary = g._prop("poster", 1.0, 1.0, [], false, "poster", {"key": "проба"})
	var q2: Dictionary = g._prop("poster", 1.0, 2.0, [], false, "poster", {"key": "проба2"})
	g.bounty.rip(g, q)
	_ok("W29 последний и правда последний", g.bounty.gold == 0 and q2["gone"])
	# W19: урок бурдюк не тратит
	g.Needs.skin = true
	g.Needs.sips = 2
	g.Needs.water = 15.0
	var kept: Dictionary = g.Needs.data()
	g.Needs.sip(g)
	g.Needs.restore(kept)
	_ok("W19 бурдюк цел", g.Needs.sips == 2 and g.Needs.water == 15.0)
	# W25: после праздника казан пуст
	g.Fest.force = ""
	g.hunger = 10.0
	if g.Fest.today(g) != "navruz":
		g.Fest._taste(g, {"pos": h.pos})
		_ok("W25 казан пуст", g.hunger == 10.0)
	# W26: обещанные минуты и на часах
	var C = preload("res://convoy.gd")
	for c: float in [300.0, 700.0, 900.0, 40.0]:
		g.clock = c
		var from: float = g._clock_hours()
		g.clock = fposmod(c + C.seconds(g, 80), g.CYCLE)
		var went: float = fposmod(g._clock_hours() - from, 24.0) * 60.0
		_ok("W26 80 минут с %d" % int(c), absf(went - 80.0) < 2.0, went)
	g.clock = clock
	# W31: глоток воды не считается едой
	g.tutor.tips._food = g.hunger
	h.eat_t = 0.8
	_ok("W31 вода не еда", not g.tutor.tips.did(g, "food"))
	h.eat_t = 0.0
	# W14: титры не долистал — начнутся снова
	g.story["open"] = "end_road"
	_ok("W14 в записи", JSON.parse_string(JSON.stringify(g.story)).get("open", "") == "end_road")
	g.story.erase("open")


static func _bosses() -> void:
	var B = g.Bosses
	# COM-20: сильный удар не перескакивает через повадки Зулмата
	_fresh()
	B.restore(null)
	B.go(g, "palace", g.hero.pos)
	var z = B.F["e"]
	var seen := []
	for k in 3:
		seen.append([B.F["phase"], z.hp])
		z.hp = 0
		B.end(g, z)
		if B.F["over"] == "":
			B.F["step"] = "walk"
			B._think(g, z, 0.01)
	_ok("COM-20 все повадки", seen.size() == 3 and seen[1][0] == 2 and seen[2][0] == 3 and B.F["over"] == "force", [seen, B.F["over"]])
	# COM-11: развеянная тень уже не бьёт
	B.F["over"] = ""
	var shade = g._enemy("guard", 1.0, 1.0, [])
	shade.pos = g.hero.pos + Vector2(-30, 0)
	shade.gone = true
	g.hero.inv_t = 0.0
	var hp: int = g.hero.hp
	B.F["marks"] = []
	B.mark(g, "cone", {"at": shade.pos, "dir": Vector2.RIGHT, "len": 100.0, "half": 0.7, "max": 0.1, "who": shade})
	B._marks(g, 0.2)
	_ok("COM-11 тень не бьёт", g.hero.hp == hp)
	# COM-08: последний удар по вору: зал закрыт без следов
	g.god = false
	g.hero.hp = 1
	g.hero.inv_t = 0.0
	g.worn["body"] = ""
	B.mark(g, "circle", {"at": g.hero.pos, "r": 60.0, "max": 0.1})
	B.update(g, 0.2)
	for k in 200:
		if B.F.is_empty():
			break
		g._process(0.016)
	_ok("COM-08 зал закрыт", B.F.is_empty() or not g.houses.on, B.F.keys())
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
