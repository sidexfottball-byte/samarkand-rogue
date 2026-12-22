extends RefCounted
# Проверка темницы Кок-Сарая: --scn --only=koksaray_test
# Ключи с пояса и с поверженного, отмычка, дело каждого из пяти узников, погоня за беглецом, закат.
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g


static func _day_with(n: int) -> int:
	for d in 5:
		if n in g.Koksaray.today(d):
			return d
	return -1


# вор стоит у нужной двери; стражи в темнице нет
static func _at_door(n: int, keys: bool) -> Dictionary:
	g.day_n = _day_with(n)
	City._fresh("koksaray")
	for e in g.town.cell_of("koksaray")["people"]:
		if e.job.has("keys"):
			e.gone = true
	for p in g.town.cell_of("koksaray")["props"]:
		if p.has("man") and p["man"].job["n"] == n:
			City._put(p["pos"] + Vector2(0, 50))
			g.hero.cellkeys = keys
			return p
	return {}


static func _wait_deed(e) -> int:
	for i in 3000:
		g.hero.inv_t = 1.0
		City._tick()
		if e.job["step"] in ["leave", "gone"]:
			return i
	return -1


static func _jailer():
	for e in g.enemies:
		if e.job.has("keys"):
			return e
	return null


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	var day0: int = g.day_n
	var K = g.Koksaray
	g.clock = g.NIGHT_START
	g.god = true

	# пять дней: каждый раз трое разных, за неделю сидят все пятеро
	var all := {}
	for d in 7:
		var who: Array = K.today(d)
		var set := {}
		for n in who:
			set[n] = true
			all[n] = true
		City._say("three", set.size() == 3, who)
	City._say("all_five", all.size() == 5, all.keys())

	# ключи с пояса тюремщика
	g.day_n = 0
	City._fresh("koksaray")
	City._put((g.town.cell_off("koksaray") + Vector2(54.5, 13.0)) * TS)
	var boss = _jailer()
	City._say("jailer", boss != null)
	boss.pos = g.hero.pos + Vector2(60, 0)
	boss.wps = [boss.pos]
	boss.face = 0.0
	boss.base_face = 0.0
	boss.state = "look"
	boss.wait = 99.0
	g.enemies = [boss]
	var tg: Dictionary = g._interact_target()
	City._say("pocket", tg.get("type", "") == "pickpocket" and tg["obj"] == boss, tg.get("label", ""))
	g._interact()
	g._crack_pocket()
	City._say("keys", g.hero.cellkeys and boss.robbed)

	# ключи с поверженного
	City._fresh("koksaray")
	City._put((g.town.cell_off("koksaray") + Vector2(54.5, 13.0)) * TS)
	boss = _jailer()
	boss.pos = g.hero.pos
	g._kill_enemy(boss, true)
	g.enemies = []
	var drop := {}
	for p in g.props:
		if p["name"] == "keyring":
			drop = p
	City._say("dropped", not drop.is_empty() and not g.hero.cellkeys)
	if not drop.is_empty():
		drop["use"].call(g, drop)
	City._say("picked_up", g.hero.cellkeys)

	# узники за решёткой — не толпа, в которой прячутся
	g.clock = 300.0
	_at_door(0, false)
	g.enemies = g.enemies.filter(func(e): return e.job.has("cell"))
	City._tick(3)
	City._say("no_crowd", g._is_day() and g.enemies.size() == 3 and not g.hero.crowd, [g._is_day(), g.enemies.size()])
	g.clock = g.NIGHT_START

	# отмычкой, без ключей: до этого дверь держит, потом через неё ходят
	var door := _at_door(0, false)
	tg = g._interact_target()
	City._say("door_target", tg.get("obj", {}) == door, tg.get("label", ""))
	var man = door["man"]
	City._say("held", g.town.path(man.pos, g.hero.pos).is_empty())
	g._interact()
	City._say("picking", g.hero.pick != null and not door["open"])
	for i in 3:
		g.hero.pick["pos"] = g.hero.pick["zone"]
		g.inp["interact"] = true
		g._update_pick(0.0)
	g.inp["interact"] = false
	City._say("picked", door["open"] and g.hero.pick == null and not g.town.path(man.pos, g.hero.pos).is_empty())

	# дело каждого
	var took := []
	for n in 5:
		door = _at_door(n, true)
		g._interact()
		man = door["man"]
		City._say("freed_%d" % n, door["open"] and man.job["step"] == "go", man.job["step"])
		var act: String = K.LIST[n]["act"]
		var chest := City._find("koksaray", "keychest", "kind")
		var foe = K._foe(g)
		var steps := _wait_deed(man)
		took.append(steps)
		City._say("deed_%s" % act, steps > 0, [man.job["step"], man.pos / TS - man.job["org"]])
		City._tick(15)
		match act:
			"chest":
				City._say("lock_broken", chest["pins"] == 1, chest["pins"])
			"fist":
				City._say("knocked", foe != null and foe.stun > 5.0, foe.stun if foe != null else 0)
			"stash":
				City._say("stash", City._find("koksaray", "Тайник узника", "label").get("value", 0) == 90)
			"way":
				var a := City._find("koksaray", "Ход в казну", "label")
				City._say("way", not a.is_empty())
				if not a.is_empty():
					City._put(a["pos"] + Vector2(0, 20))
					g._interact()
					var t: Vector2i = g.lvl.tile_of(g.hero.pos)
					City._say("in_treasury", g.lvl.room_name_at(t.x, t.y) == "ks_treasury" and not g._blocked(g.hero.pos, 13.0) and g._prop_pen(g.hero.pos, 13.0) <= 0.0, g.lvl.room_name_at(t.x, t.y))
			"lure":
				City._say("lured", man.job["seen"].size() >= 2, man.job["seen"].size())
		# и уходит из цитадели сам
		for i in 3500:
			if man.gone:
				break
			g.hero.inv_t = 1.0
			City._tick()
		City._say("left_%s" % act, man.gone, [man.job["step"], man.pos / TS - man.job["org"]])

	# закат: горожане уходят домой, а узники сидят
	g.day_n = 0
	g.clock = (g.DAY_END + g.DUSK_END) * 0.5 - 0.1
	City._fresh("koksaray")
	City._put((g.town.cell_off("koksaray") + Vector2(54.5, 13.0)) * TS)
	City._tick(30)
	var left := 0
	for e in g.town.people_all:
		left += int(e.job.has("cell") and not e.gone)
	City._say("still_there", left == 3 and not g._is_day(), left)

	g.god = false
	g.day_n = day0
	g.city_on = false
	g._new_run()
	return "koksaray ok=%s bad=%s steps=%s" % [City.bad.is_empty(), str(City.bad), str(took)]
