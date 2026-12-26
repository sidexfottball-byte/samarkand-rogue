extends RefCounted
# Окна-плашки: ответы помещаются, не налезают, нажимаются мышью; крест закрывает. --scn --district=city --only=plates_test
const City := preload("res://tools/city_test.gd")
static var g
static var P


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	P = g.Talk.Plates
	City._fresh("craft")
	_sizes()
	_people()
	_keys()
	g.Talk.close()
	return "plates ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


# всё внутри окна, окно на экране, плашки не налезают друг на друга и на крест
static func _tidy(who: String, on: Dictionary) -> void:
	var L: Dictionary = P.layout(on)
	var box: Rect2 = L["box"]
	_ok("на экране: " + who, Rect2(0, 0, 1280, 720).encloses(box), box)
	var all: Array = L["cards"]
	for i in all.size():
		_ok("внутри: %s %d" % [who, i], box.encloses(all[i]) and not all[i].intersects(L["cross"]), all[i])
		for k in i:
			_ok("врозь: %s %d %d" % [who, i, k], not all[i].intersects(all[k]))


static func _sizes() -> void:
	for n in [1, 2, 3, 4, 5, 6, 7, 9, 12]:
		var opts := []
		for k in n:
			opts.append({"t": "Наточить: длинное имя оружия, прочность 12 из 34", "sub": "120 монет, железо 0/2"})
		opts.append({"t": "Назад"})
		opts.append({"t": "Уйти"})
		_tidy("ответов %d" % n, {"nm": "Равшан-уста", "style": "smith", "line": "Строка разговора подлиннее, чтобы заняла место. ".repeat(4), "opts": opts, "sel": 0})


static func _people() -> void:
	for id in g.Masters.LIST:
		City._fresh(g.Masters.LIST[id]["cell"])
		for e in g.town.people_all:
			if e.job.get("master", "") == id:
				g.hero.pos = e.pos + Vector2(0, 50)
				g.Masters._chat(g, e, id)
				_ok("новое окно: " + id, g.Talk.on != null and P.fits(g.Talk.on))
				_tidy(id, g.Talk.on)
				for i in g.Talk.on["opts"].size():
					_ok("%s строка %d там же, где плашка" % [id, i], g.Talk._row(i) == P.layout(g.Talk.on)["cards"][i])
				g.Talk.close()
				break
	_ok("скотовод и письма по-старому", not P.fits({"nm": "Чорвадор Тоштемир", "style": "elder"}) and not P.fits({"nm": "Письмо", "style": "dove"}))


# стрелки ходят по плашкам туда, куда показывают
static func _keys() -> void:
	var opts := []
	for k in 6:
		opts.append({"t": "Ответ %d" % k})
	opts.append({"t": "Уйти"})
	var on := {"nm": "Гид Аброр", "style": "citizen", "line": "Куда?", "opts": opts, "sel": 0}
	_ok("вправо", P.step(on, Vector2i.RIGHT) == 1)
	_ok("вниз", P.step(on, Vector2i.DOWN) == 3)
	_ok("влево упёрся", P.step(on, Vector2i.LEFT) == 0)
	on["sel"] = 5
	_ok("вниз к двери", P.step(on, Vector2i.DOWN) == 6)
	on["sel"] = 6
	_ok("вверх обратно", P.step(on, Vector2i.UP) == 5)
	# картинки из слов есть на самом деле
	for w in P.WORDS:
		_ok("картинка " + w[1], P._is(w[1]) or g.Pix.tex(w[1]) != null)
