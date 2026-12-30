extends RefCounted
# Побочка «пропавший мальчик»: --scn --district=city --only=zinda_test
const City := preload("res://tools/city_test.gd")
const T := preload("res://tools/mahalla_test.gd")
const TS := 48.0
static var g


static func _G():
	return g.Zinda


static func _man(k := "hero") -> Dictionary:
	return g.Stage.on["men"][k]


static func _at(k := "hero") -> Vector2:
	return _G()._tile(_man(k)["pos"])


# идти по улочкам: каждый шаг к соседней клетке ближе к цели
static func _go(to: Vector2, sneak := false, until := 0.3) -> bool:
	var G = _G()
	var field: Dictionary = G._field(to)
	var was := _at()
	var side := 0.0
	var turn := 1.0
	for n in 5000:
		var p := _at()
		if p.distance_to(to) < until or G.q["done"] > 0.0:
			break
		var c := Vector2i(p)
		var best := c
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if field.has(c + d) and int(field[c + d]) < int(field.get(best, 99999)):
				best = c + d
		var aim := Vector2(best) + Vector2(0.5, 0.5)
		if int(field.get(c, 99999)) <= 1 or p.distance_to(to) < 2.0:
			aim = to
		var mv := (aim - p).normalized()
		if n % 30 == 29:      # упёрся в фонарь или камень: обойти боком
			if p.distance_to(was) < 0.15:
				side = 0.35
				turn = -turn
			was = p
		if side > 0.0:
			side -= 1.0 / 60.0
			mv = mv.orthogonal() * turn
		g.inp["move"] = mv
		g.inp["sneak"] = sneak
		T._frame()
	g.inp["move"] = Vector2.ZERO
	g.inp["sneak"] = false
	T._frame()
	return _at().distance_to(to) < until + 0.3


static func _press() -> void:
	T._frame()
	_G().demo_hold = true
	T._frame()


static func _voice() -> Array:
	return _G().q["waves"].filter(func(w): return w["k"] == "voice")


static func run(game) -> String:
	g = game
	T.g = game
	City.g = game
	City.bad = []
	var G = _G()
	g.Tale.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight", "belt", "shard", "lavka", "remont", "kuznya_hello", "kuznya"], "beast": false}
	g.Bosses.restore(null)
	g.Yard.fresh()
	g.Road.step = 6
	City._fresh("shahizinda")
	g.tutor.finish(g)
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant" or e.job.has("dweller"))
	g.clock = 200.0
	g.hero.pos = G.spot(g) + Vector2(0, 60)
	City._say("днём отец не зовёт", not T._until(func(): return not g.Stage.on.is_empty(), 6.0), g.Stage.on.get("id", ""))
	City._say("в целях есть мальчик", g.Goals.left(g).any(func(o): return o["id"] == "zinda"), "")
	g.clock = 700.0
	g.hero.pos = G.spot(g) + Vector2(0, 60)
	City._say("вечером отец зовёт", T._until(func(): return not g.Stage.on.is_empty(), 12.0) and g.Stage.on["id"] == "zinda", g.Stage.on.get("id", ""))
	City._say("задание началось", T._until(T._playing, 60.0), g.Stage.on.get("i", -1))
	var off: Vector2 = g.town.cell_off("shahizinda")
	var wall := []
	for r: Rect2 in G.AREA:
		for i in int(r.size.x / 0.4) + 2:
			for j in int(r.size.y / 0.4) + 2:
				var p := Vector2(minf(r.position.x + i * 0.4, r.end.x - 0.01), minf(r.position.y + j * 0.4, r.end.y - 0.01))
				var t: Vector2i = g.lvl.tile_of((p + off) * TS)
				if not g.lvl.is_floor(t.x, t.y) and wall.size() < 6:
					wall.append(p.snapped(Vector2(0.1, 0.1)))
	City._say("ходить можно только по полу", wall.is_empty(), wall)
	var spots: Array = G.SPOTS + [G.FLEE, G.HERO_AT]
	var field: Dictionary = G._field(G.HERO_AT)
	City._say("до всех мест есть дорога", spots.all(func(v): return field.has(Vector2i(v))), spots.map(func(v): return field.get(Vector2i(v), -1)))
	City._say("могилу матери не задели", not field.has(Vector2i(21, 7)), field.get(Vector2i(21, 7), -1))
	_press()
	var v := _voice()
	City._say("позвал: пришёл голос и эхо", v.size() == 1 and G.q["waves"].any(func(w): return w["k"] == "echo"), G.q["waves"])
	City._say("волна ведёт по улочке, а не сквозь стену", v.size() == 1 and v[0]["dir"].y < -0.9, v[0]["dir"] if not v.is_empty() else "")
	City._say("эхо с другой стороны", G.q["waves"].any(func(w): return w["k"] == "echo" and absf(w["dir"].angle_to(v[0]["dir"])) > 1.2), "")
	# первое место: убегает и оставляет лошадку
	City._say("дошёл к гробнице", _go(G.SPOTS[0], false, 4.0), _at())
	City._say("мальчик выбежал", G.q["ran"], G.q)
	City._say("лошадка на месте", _go(G.SPOTS[0], false, 0.9) and G.q["toy"] and G.q["stage"] == 1, [_at(), G.q["stage"]])
	T._until(func(): return G.q["run"].is_empty(), 10.0)
	City._say("убежал из виду", _man("kid").has("gone"), _at("kid"))
	City._say("дошёл на западное кладбище", _go(G.SPOTS[1], false, 0.9) and G.q["cap"] and G.q["stage"] == 2, [_at(), G.q["stage"]])
	City._say("дошёл на восточное кладбище", _go(G.SPOTS[2] + Vector2(-5.0, 0.0), false, 0.6), _at())
	_go(G.SPOTS[2], false, 2.0)
	City._say("бегом — пугается", G.q["scared"] == 1, [G.q["scared"], _at(), _at("kid")])
	T._until(func(): return G.q["run"].is_empty(), 6.0)
	var far := _at("kid")
	City._say("отбежал", far.distance_to(G.FLEE) < 0.2, far)
	_go(G.FLEE + Vector2(0.9, 0.0), true, 0.3)
	City._say("подкрался тихо", G.q["scared"] == 1 and _at().distance_to(_at("kid")) < G.SOFT, [G.q["scared"], _at().distance_to(_at("kid"))])
	_press()
	City._say("позвал вполголоса", G.q["done"] > 0.0, G.q["done"])
	City._say("сценка кончилась", T._until(func(): return g.Stage.on.is_empty(), 90.0), g.Stage.on.get("i", -1))
	City._say("задание сделано", G.done(g) and not G.waiting(g), "")
	City._say("пчак получен, но не читается", g.blades_own.has("blade_zinda") and "blade_zinda" in g.hero.blades and not g._blade_known("blade_zinda"), g.blades_own)
	City._say("писец его не берёт", g._scribe_blade() != "blade_zinda", g._scribe_blade())
	City._say("в целях мастер", g.Goals.left(g).any(func(o): return o["id"] == "pchak") and G.reading(g), "")
	City._fresh("craft")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant" or e.job.has("dweller"))
	g.clock = 200.0
	g.hero.pos = G.master_spot(g) + Vector2(60, 80)
	City._say("мастер зовёт", T._until(func(): return not g.Stage.on.is_empty(), 12.0) and g.Stage.on["id"] == "pchak", g.Stage.on.get("id", ""))
	City._say("сценка мастера кончилась", T._until(func(): return g.Stage.on.is_empty(), 90.0), g.Stage.on.get("i", -1))
	City._say("надпись прочитана, пчак в руке", g._blade_known("blade_zinda") and g.hero.blade_on == "blade_zinda" and not G.reading(g), [g.hero.blade_on, g.blades_own])
	City._say("бьёт тихо и оглушает", float(g.WEAPONS["blade_zinda"]["stun"]) >= 1.0, "")
	g._save()
	g.blades_own = {}
	g._load_save()
	City._say("пчак переживает перезапуск", g.blades_own.get("blade_zinda", {}).get("read", false), g.blades_own)
	g.story["scenes"].erase("zinda")
	City._say("старое сохранение: предложат", G.waiting(g), "")
	return "ONLY zinda ok=%s bad=%s" % [str(City.bad.is_empty()), ", ".join(City.bad)]
