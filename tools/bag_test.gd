extends RefCounted
# Проверка сумки: --scn --only=bag_test. Перетаскивание, рюкзак, прочность брони, починка, обучение, сохранение.
const City := preload("res://tools/city_test.gd")
static var g
static var B
static var C


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _drag(from: Vector2, to: Vector2) -> void:
	C.frame(B, g, from, {"press": true})
	C.frame(B, g, to, {"release": true})


static func _cell(n: int) -> Vector2:
	return B._inventory_slot(n).get_center()


static func _layout() -> Dictionary:
	return B._inventory_layout(B.entries(g))


static func _at(n: int) -> Dictionary:
	var l := _layout()
	return B.entries(g)[l["at"][n]] if l["at"].has(n) else {}


static func _find(k: String, id := "") -> int:
	var l := _layout()
	var list: Array = B.entries(g)
	for n in l["at"]:
		var e: Dictionary = list[l["at"][n]]
		if e["k"] == k and (id == "" or e.get("good", e.get("id", e.get("ref", {}).get("id", ""))) == id):
			return n
	return -1


static func _things() -> int:
	return g.hero.inv.size() + g.hero.bag.size() + (0 if g.hero.weapon == null else 1)


static func run(game) -> String:
	g = game
	B = g.pause
	C = B.Carry
	City.g = game
	City.bad = []
	City._fresh("home")
	g.god = false
	var h = g.hero
	C.restore(null)
	g.kits_own = ["sling"]
	g.kit = "sling"
	h.blades = []
	h.blade_on = ""
	h.weapon = {"id": "sabre", "dur": 20, "max": 30, "src": ""}
	h.holster = false
	h.inv = [{"k": "weapon", "id": "axe", "dur": 9, "max": 25, "src": ""}, {"k": "food", "id": "samsa", "bad": false}, {"k": "food", "id": "non", "bad": false}]
	h.bag = [{"id": "atlas", "from": "Лавка"}]
	g.clothes_own = ["mail", "leather", "doppi"]
	g.worn = {"body": "mail", "head": "doppi"}
	g.runes.restore({})
	B.runes_on = false
	B.open = "inv"
	var total := _things()
	# из клетки в пустую клетку и обмен двух вещей
	var food := _find("food", "samsa")
	_drag(_cell(food), _cell(20))
	_ok("в пустую", _find("food", "samsa") == 20 and _find("food", "non") != food)
	var non := _find("food", "non")
	_drag(_cell(20), _cell(non))
	_ok("обмен", _find("food", "samsa") == non and _find("food", "non") == 20)
	# щёлкнул, перенёс, щёлкнул
	C.frame(B, g, _cell(20), {"press": true})
	C.frame(B, g, _cell(20), {"release": true})
	_ok("на курсоре", not C.held.is_empty() and C.held["sticky"])
	C.frame(B, g, _cell(23), {"press": true})
	C.frame(B, g, _cell(23), {"release": true})
	_ok("щелчками", _find("food", "non") == 23 and C.held.is_empty())
	# отпустил мимо: вещь осталась где была
	_drag(_cell(23), Vector2(520, 300))
	_ok("мимо", _find("food", "non") == 23 and C.held.is_empty())
	# оружие в руку перетаскиванием, прежнее встаёт на его место
	var axe := _find("weapon", "axe")
	_drag(_cell(axe), C.ARM.get_center())
	_ok("топор в руке", h.weapon["id"] == "axe" and h.weapon["dur"] == 9 and not h.holster and _at(axe).get("ref", {}).get("id", "") == "sabre", [h.weapon, _at(axe)])
	# из руки в клетку: в руке остаётся своё
	_drag(C.ARM.get_center(), _cell(15))
	_ok("убрал в сумку", h.holster and _at(15).get("k", "") == "hand", [h.holster, _at(15).get("k", "")])
	_drag(C.ARM.get_center(), _cell(16))
	_ok("своё не снять", h.holster and C.told != "")
	_drag(_cell(15), C.ARM.get_center())
	_ok("вернул в руку", not h.holster and _find("kit") == 15, _find("kit"))
	_drag(_cell(axe), C.HEAD.get_center())
	_ok("сабля не шапка", g.worn["head"] == "doppi" and _find("weapon", "sabre") == axe)
	_ok("ничего не пропало", _things() == total, [_things(), total])
	# сумка полна: оружие всё равно меняется без потерь
	while h.inv.size() < B.room(g):
		B.store_weapon(g, {"k": "weapon", "id": "wood_axe", "dur": 5, "max": 5, "src": ""})
	total = _things()
	for k in 3:
		_drag(_cell(_find("weapon")), C.ARM.get_center())
	_ok("полная сумка", _things() == total and h.inv.size() == B.room(g), [_things(), total])
	h.inv = h.inv.slice(0, 4)
	# одежда
	h.max_hp = 6
	h.hp = 3
	h.armor_cd = 0.0
	_drag(C.BODY.get_center(), _cell(21))
	_ok("снял кольчугу", g.worn["body"] == "" and h.max_hp == 5 and h.hp == 3 and _at(21).get("id", "") == "mail", [g.worn, h.max_hp, h.hp])
	_drag(_cell(21), C.BODY.get_center())
	_ok("надел, не вылечился", g.worn["body"] == "mail" and h.max_hp == 6 and h.hp == 3, [g.worn, h.max_hp, h.hp])
	C.packed = ["leather"]
	_drag(_cell(_find("cloth", "leather")), C.BODY.get_center())
	_ok("сменил броню", g.worn["body"] == "leather" and _find("cloth", "mail") >= 0 and _find("cloth", "leather") < 0)
	C.frame(B, g, C.HEAD.get_center(), {"use": true})
	_ok("снял шапку", g.worn["head"] == "" and _find("cloth", "doppi") >= 0)
	# форма поверх брони: снял форму, броня на месте
	h.new_clothes = ["uniform"]
	_drag(_cell(_find("cloth", "uniform")), C.BODY.get_center())
	_ok("форма", g.worn["body"] == "uniform" and _find("cloth", "leather") < 0)
	var coat: String = g.dress.coat
	g.dress.coat = "merchant"
	_ok("чужой халат зовётся своим именем", C.cloth_name(g, "uniform") == "Халат купца" and C.cloth_spr(g, "uniform") == "cl_merchant")
	g.dress.coat = coat
	_ok("на воре та же картинка, что в клетке", C.cloth_spr(g, "uniform") == "cl_" + g.dress.coat and C.cloth_spr(g, "leather") == "c_leather")
	C.frame(B, g, C.BODY.get_center(), {"use": true})
	_ok("под формой кожа", g.worn["body"] == "leather" and _find("cloth", "uniform") >= 0, g.worn)
	h.new_clothes = []
	# взял и сразу положил обратно: еда цела (раньше быстрый второй щелчок её съедал)
	h.inv = [{"k": "food", "id": "non", "bad": false}, {"k": "food", "id": "non", "bad": false}, {"k": "food", "id": "samsa", "bad": false}, {"k": "food", "id": "non", "bad": false}]
	var pile := _find("food", "non")
	for k in 2:
		C.frame(B, g, _cell(pile), {"press": true})
		C.frame(B, g, _cell(pile), {"release": true})
	_ok("второй щелчок не ест", h.inv.size() == 4 and C.held.is_empty())
	# стопка: три лепёшки в одной клетке, ходят вместе, Q бросает одну, за край — все
	_ok("стопка", _at(pile)["refs"].size() == 3 and _layout()["at"].values().filter(func(i): return B.entries(g)[i]["k"] == "food").size() == 2)
	_drag(_cell(pile), _cell(22))
	_ok("стопка целиком", _find("food", "non") == 22 and _at(22)["refs"].size() == 3 and h.inv.size() == 4)
	_drag(_cell(22), C.MEAL.get_center())
	_ok("стопка на J", _find("food", "non") < 0 and h.inv.filter(func(it): return it.get("pin", false)).size() == 3)
	h.inv.append({"k": "food", "id": "non", "bad": false})
	_drag(C.MEAL.get_center(), _cell(19))
	_ok("легла к своим", _find("food", "non") == 19 and _at(19)["refs"].size() == 4 and not h.inv.any(func(it): return it.get("pin", false)))
	C.frame(B, g, _cell(19), {"drop": true})
	_ok("Q: одну", h.inv.size() == 4, h.inv.size())
	_drag(_cell(19), Vector2(60, 400))
	_ok("за край: все", h.inv.size() == 1 and h.inv[0]["id"] == "samsa", h.inv)
	# еда: ячейка J и на вора
	h.inv = [{"k": "food", "id": "non", "bad": false}, {"k": "food", "id": "samsa", "bad": false}]
	_drag(_cell(_find("food", "non")), C.MEAL.get_center())
	_ok("еда на J", h.inv[0].get("pin", false) and _find("food", "non") < 0)
	B.open = ""
	h.atk_t = 0.0
	g.Meals.quick = {}
	_ok("J ест её", g.Meals.bite(g) and h.inv.size() == 1 and h.inv[0]["id"] == "samsa", h.inv)
	g.Meals.stop(g)
	B.open = "inv"
	_drag(_cell(_find("food", "samsa")), C.THIEF.get_center())
	_ok("на вора", h.inv.is_empty())
	g.Meals.stop(g)
	# за край: на землю
	h.inv = [{"k": "food", "id": "non", "bad": false}]
	_drag(_cell(_find("food", "non")), Vector2(60, 400))
	_ok("выбросил", h.inv.is_empty() and g.props.any(func(p): return p.get("bag_kind", "") == "food"), C.told)
	_drag(_cell(_find("loot")), Vector2(60, 400))
	_ok("добычу тоже", h.bag.is_empty())
	# рюкзак
	g.bank = 0
	h.coins = 100
	_ok("дорого", not C.grow(g) and B.room(g) == 10)
	h.coins = 250
	_ok("больше", C.grow(g) and B.room(g) == 14 and h.coins + g.bank == 50, [B.room(g), h.coins, g.bank])
	_ok("у Салима", g.Masters._salim(g)["opts"].any(func(o): return String(o["t"]).begins_with("Больше мест")))
	# прочность
	var S = g.Suits
	S.restore(null)
	g.worn = {"body": "mail", "head": ""}
	h.max_hp = 6
	h.hp = 6
	h.inv_t = 0.0
	g._hurt_hero(1, h.pos + Vector2(400, 0))
	_ok("удар портит", S.left("mail") == S.LIFE["mail"] - 1 and h.hp == 5, [S.left("mail"), h.hp])
	S.dents["mail"] = S.LIFE["mail"] - 1
	h.inv_t = 0.0
	g._hurt_hero(1, h.pos + Vector2(400, 0))
	_ok("порвалась", S.broken("mail") and S.on(g) == "" and h.max_hp == 5 and g.worn["body"] == "mail", [S.left("mail"), h.max_hp])
	S.fit(g, "mail", "")
	_ok("сердце не снять дважды", h.max_hp == 5)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(S.data()))
	S.restore(kept)
	_ok("износ записан", S.broken("mail"))
	g.bank = 0
	h.coins = 500
	var talk: Dictionary = g.Masters.smith(g)
	var fix: Array = talk["opts"].filter(func(o): return String(o["t"]).begins_with("Починить"))
	_ok("кузнец чинит", fix.size() == 1)
	if fix.size() == 1:
		fix[0]["act"].call()
	_ok("починил", not S.broken("mail") and h.max_hp == 6 and h.coins + g.bank == 500 - int(fix[0]["sub"]), [h.max_hp, h.coins, g.bank])
	h.weapon = {"id": "sabre", "dur": 3, "max": 30, "src": ""}
	h.holster = false
	for o in g.Masters.smith(g)["opts"]:
		if String(o["t"]).begins_with("Наточить"):
			o["act"].call()
	_ok("наточил", h.weapon["dur"] == 30)
	S.dents["mail"] = 10
	g.smithy.iron = 1
	var Be = g.pause.Bench
	Be.open(g, "horn", Vector2.ZERO)
	_ok("горн чинит", Be.lay(g, "fix:mail") and Be.take(g) and S.life("mail") == 1.0 and g.smithy.iron == 0)
	# запись
	C.cells["kit"] = 7
	C.packed = ["leather"]
	C.Lesson.did(g, "move")
	kept = JSON.parse_string(JSON.stringify(C.data()))
	C.restore(kept)
	_ok("запись", C.up == 1 and int(C.cells["kit"]) == 7 and C.packed == ["leather"] and C.Lesson.done.has("move"))
	C.restore({"cells": 5, "packed": [3], "up": "x", "lesson": null})
	_ok("битая запись", C.up == 0 and C.packed.is_empty())
	# руны мышью
	g.runes.bag = {"ot": 1}
	g.kit = "sabre" if g.KITS.has("sabre") else "sling"
	h.weapon = null
	g.smithy.temper = {String(g.runes.held(g)): 1}
	var P = B.Runes
	B.runes_on = true
	P.grab(g, P._cell(g.runes.LIST.keys().find("ot")).get_center())
	P.let_go(g, P._slot(1, 0).get_center())
	_ok("руна не туда", g.runes.bag.get("ot", 0) == 1)
	P.grab(g, P._cell(g.runes.LIST.keys().find("ot")).get_center())
	P.let_go(g, P._slot(0, 0).get_center())
	_ok("руна в оружие", g.runes.inside(g.runes.held(g)) == ["ot"], [g.runes.held(g), P.told])
	P.grab(g, P._slot(0, 0).get_center())
	P.let_go(g, P._cell(0).get_center())
	_ok("руна обратно", g.runes.bag.get("ot", 0) == 1 and g.runes.inside(g.runes.held(g)).is_empty())
	B.runes_on = false
	B.open = ""
	C.restore(null)
	S.restore(null)
	return "bag ok=%s bad=%s" % [str(City.bad.is_empty()), str(City.bad)]