extends RefCounted
# Проверка большого города: всё достижимо пешком (или лестницей и колодцем), добыча доносится домой,
# сюжет, сутки, разбойники, загадка, старые сохранения.
const TS := 48.0
static var g
static var bad := []


static func _say(name: String, ok: bool, more = "") -> void:
	if not ok:
		bad.append("%s %s" % [name, str(more)])


static func _tick(n := 1) -> void:
	for i in n:
		g.time += 0.02
		g._update_play(0.02)
		g.inp["interact"] = false


static func _still() -> void:
	g.inp["move"] = Vector2.ZERO
	g.inp["sneak"] = false
	g.inp["attack"] = false


static func _fresh(id := "home") -> void:
	g.city_on = true
	g.start_district = 0
	g.dest = id
	g._new_run()
	_still()


static func run(game) -> String:
	g = game
	bad = []
	var t0 := Time.get_ticks_msec()
	g.clock = g.NIGHT_START
	_fresh()
	var load_ms := Time.get_ticks_msec() - t0
	var town = g.town
	_say("place", town != null and g.lvl.key == "home" and town.cells.size() == 16)
	_reach(town)
	_walk(town)
	_steal()
	_ways()
	_riddle()
	_gang()
	_caravan()
	_lanes()
	_home()
	_day()
	_story()
	_saves()
	_fuzz()
	g.city_on = false
	g._new_run()
	return "city ok=%s bad=%s load=%dms" % [bad.is_empty(), str(bad), load_ms]


# разлив от двери дома: улицы, все места, лестницы и колодцы; потом — у каждой вещи есть клетка, с которой её берут
static func _reach(town) -> void:
	var seen := {}
	var line := [town.tile_of(g.hero.pos)]
	var jumps := []
	for p in town.props_all:
		if p.has("to"):
			jumps.append(p)
	seen[line[0]] = true
	# дверь обсерватории открывают загадкой: для разлива считаем её открытой
	for p in town.props_all:
		if p["name"] == "stone_door":
			town.free_tiles(p["pos"], 2)
	# к кладу за провалом бегут по стене: это проходит parkour_test, здесь остров считаем достижимым
	for p in town.props_all:
		if p.get("label", "") == "Ящик мастера секстанта":
			seen[town.tile_of(p["pos"])] = true
	while not line.is_empty():
		var t: Vector2i = line.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = t + d
			if not seen.has(q) and town.is_floor(q.x, q.y) and not town.astar.is_point_solid(q):
				seen[q] = true
				line.append(q)
		if line.is_empty():
			for p in jumps:
				var to: Vector2i = town.tile_of(p["to"])
				if not seen.has(to) and _by(seen, town, p["pos"], 80.0):
					seen[to] = true
					line.append(to)
	for c in town.cells:
		var miss := []
		for p in c["props"]:
			if p["kind"] != "deco" and not _by(seen, town, p["pos"], 88.0):
				miss.append(p.get("label", p["name"]))
		for e in c["people"]:
			for w in e.wps:
				if c["id"] != "palace" and not _by(seen, town, w, 40.0):
					miss.append("%s:%s" % [e.type, str(w / TS - c["org"])])
		var shut: bool = c["id"] == "palace" and not g._story_seen("palace")
		if shut:
			_say("shut", miss.size() > 10, miss.size())
		else:
			_say(c["id"], miss.is_empty(), miss)


static func _by(seen: Dictionary, town, p: Vector2, r: float) -> bool:
	var t: Vector2i = town.tile_of(p)
	for y in range(-2, 3):
		for x in range(-2, 3):
			var q := t + Vector2i(x, y)
			if seen.has(q) and town.center_of(q).distance_to(p) < r:
				return true
	return false


# пешком через весь город: от дома до обсерватории по настоящим столкновениям
static func _walk(town) -> void:
	g.god = true
	var goal: Vector2 = town.cell_of("observatory")["start"] * TS
	var way: Array = town.path(g.hero.pos, goal)
	_say("path", way.size() > 100, way.size())
	var names := {}
	var slow := 0
	var peak := 0
	var steps := 0
	for i in 12000:
		g._bot_goto(goal)
		var t := Time.get_ticks_usec()
		_tick()
		var us := Time.get_ticks_usec() - t
		peak = maxi(peak, us)
		slow += us
		steps += 1
		names[g.lvl.key] = true
		if g.hero.pos.distance_to(goal) < 60.0 or g.mode != "play":
			break
	_still()
	_say("walked", g.hero.pos.distance_to(goal) < 60.0, "%s %s" % [g.mode, str(g.town.tile_of(g.hero.pos))])
	_say("crossed", names.size() >= 4, names.keys())
	_say("near_only", g.enemies.size() < 45 and g.props.size() < 200, [g.enemies.size(), g.props.size()])
	print("CITY_FRAME steps=%d " % steps, "people=%d props=%d walk=%.2fms/step peak=%.1fms" % [g.enemies.size(), g.props.size(), slow / float(steps) / 1000.0, peak / 1000.0])
	g.god = false


static func _put(at: Vector2) -> void:
	g._leave_everything()
	g.hero.pos = at
	g.hero.dead = false
	g.hero.hp = 5
	g.mode = "play"
	_still()
	g.town.tick = 0.0
	g.town.stream(g, 1.0)


static func _find(id: String, name: String, field := "name") -> Dictionary:
	for p in g.town.props_all:
		if p["cell"] == g.town.cell_of(id)["n"] and p.get(field, "") == name:
			return p
	return {}


# унести вещь: она исчезает и остаётся взятой, когда вор ушёл далеко и вернулся
static func _steal() -> void:
	_fresh()
	var p := _find("home", "Сюзане на верёвке", "label")
	_put(p["pos"] + Vector2(0, 30))
	for e in g.enemies:
		e.gone = true
	var tg: Dictionary = g._interact_target()
	_say("steal_target", tg.get("obj") == p, tg.get("label", ""))
	g._interact()
	_tick(100)
	_say("stolen", p["taken"] and g.hero.coins >= 24, g.hero.coins)
	_put(g.town.cell_of("village")["start"] * TS)
	_say("far", not g.props.has(p) and g.lvl.key == "village", g.lvl.key)
	_put(p["pos"] + Vector2(0, 30))
	_say("stays_taken", p["taken"] and g.lvl.key == "home")


static func _ways() -> void:
	var n := 0
	for p in g.town.props_all:
		if p.has("to"):
			_put(p["pos"] + Vector2(0, 4 if p["name"] == "burrow" else 20))
			var tg: Dictionary = g._interact_target()
			if tg.get("obj") == p:
				g._interact()
			if g.hero.pos.distance_to(p["to"]) < 2.0 and not g._blocked(g.hero.pos, 13.0):
				n += 1
			else:
				_say("way", false, [p["label"], g.lvl.key, tg.get("label", "")])
	_say("ways", n == 16 + 2 * g.Town.Lanes.HOLES.size(), n)


static func _riddle() -> void:
	var door := _find("observatory", "stone_door")
	var dial := _find("observatory", "dial")
	_put(dial["pos"] + Vector2(0, 40))
	_say("shut_door", not g.town.path(door["pos"] + Vector2(-140, -20), door["pos"] + Vector2(140, -20)).size() in range(1, 9))
	for d in dial["dials"]:
		for k in 4:
			if d["sign"] == d["want"]:
				break
			g.Places._turn(g, d)
	_say("riddle", door.get("open", false))
	var chest := _find("observatory", "keychest", "kind")
	_say("vault", not g.town.path(door["pos"] + Vector2(-140, -20), chest["pos"] + Vector2(0, 60)).is_empty())


static func _gang() -> void:
	var e = null
	for q in g.town.people_all:
		if q.gang and g.town.cells[g.town.cell_at(q.pos)]["id"] == "slums":
			e = q
			break
	_put(e.pos + Vector2(70, 0))
	g.enemies = [e]
	g.hero.coins = 40
	g.ever_chase = false
	g.wanted = false
	e.face = 0.0
	for i in 300:
		_tick()
		if e.loot > 0:
			break
	_say("robbed", e.loot > 0 and g.hero.coins < 40, [e.state, e.loot, g.hero.coins])
	_say("no_alarm", not g.ever_chase and not g.wanted)
	var n: int = g.props.size()
	g._kill_enemy(e, false)
	var back := 0
	for p in g.props:
		if p.get("label", "") == "Свои монеты":
			back = p["value"]
	_say("money_back", back > 0, n)


# караван-сарай: новый товар каждый день, поездка в тюке мимо часового, верблюд, хрупкая ваза
static func _caravan() -> void:
	var Car = g.Caravan
	var day0: int = g.day_n
	g.clock = 300.0
	var stars := {}
	for d in Car.LIST.size():
		g.day_n = d
		var it: Dictionary = Car.today(g)
		stars[it["star"]] = true
		for id in it["wares"] + [it["star"], it["food"]]:
			var good: Dictionary = g.GOODS[id]
			_say("ware", g.Pix._get_tex(good["spr"]) != null if g.Pix.has_method("_get_tex") else true, id)
	_say("six_caravans", stars.size() == 6, stars.keys())
	g.day_n = 6
	_fresh("caravan")
	var c: Dictionary = g.town.cell_of("caravan")
	var stalls := 0
	var bales := []
	for p in c["props"]:
		if p["kind"] == "trade":
			stalls += 1
			_say("stall_goods", p["goods"].has("farfor") or p["goods"].has("chai") or p["goods"].has("atlas"), p["goods"])
		if p.get("hide", "") == "bale":
			bales.append(p)
	_say("caravan_fair", stalls == 3 and bales.size() == 6, [stalls, bales.size()])
	# оба носильщика успевают сходить туда и обратно, тюков меньше не становится
	var trips := {}
	_put((c["org"] + Vector2(32, 29)) * TS)
	g.enemies = g.enemies.filter(func(e): return e.job.has("ends") or e.job.has("post"))
	for i in 4200:
		g.hero.inv_t = 1.0
		_tick()
		for e in g.enemies:
			if e.job.has("ends"):
				if e.job["hand"].is_empty() and e.job["wait"] > 2.9:
					var k := "%s%d" % [e.style, e.job["side"]]
					trips[k] = int(trips.get(k, 0)) + 1
	_say("trips", trips.size() == 4, trips)
	# в тюк и на склад: часовой спрашивает, но не видит
	_fresh("caravan")
	c = g.town.cell_of("caravan")
	var start: Vector2 = (c["org"] + Car.ROUTES[0][0][0]) * TS
	_put(start + Vector2(0, 24))
	var tg: Dictionary = g._interact_target()
	_say("bale_target", tg.get("type", "") == "hide" and tg["obj"]["hide"] == "bale", tg.get("label", ""))
	g._interact()
	var seen := false
	var asked := false
	var got := false
	for i in 3600:
		_tick()
		seen = seen or g.ever_chase or g.stat["hits"] > 0
		for e in g.enemies:
			asked = asked or e.job.get("asked", false)
		var t: Vector2i = g.lvl.tile_of(g.hero.pos)
		if g.hero.hide == null:
			break
		if g.lvl.room_name_at(t.x, t.y) == "cv_store" and float(g.hero.hide["p"]["lift"]) == 0.0:
			got = true
			break
	_say("rode", got and asked and not seen, [got, asked, seen, g.hero.pos / TS - c["org"]])
	g.inp["interact"] = true
	_tick(30)
	_say("out", g.hero.hide == null and not g._blocked(g.hero.pos, 13.0) and not g.ever_chase, g.hero.pos / TS - c["org"])
	# ларь: редкая вещь ложится в мешок, от кувырка ваза бьётся
	var star := _find("caravan", "Ларь каравана", "label")
	g._open_chest(star)
	_say("star", g.hero.bag.size() == 1 and g.hero.bag[0]["id"] == "star_vase" and g._bag_value() >= 150, g.hero.bag)
	g._begin_dodge(Vector2(1, 0), g.hero.pos + Vector2(50, 0))
	_say("broken", g.hero.bag.is_empty())
	# вылез на полпути: носильщик роняет тюк и кричит
	_fresh("caravan")
	c = g.town.cell_of("caravan")
	_put(start + Vector2(0, 24))
	g._interact()
	for i in 1200:
		_tick()
		if g.hero.hide != null and float(g.hero.hide["p"]["lift"]) > 0.0 and g.hero.pos.distance_to(start) > 200.0:
			break
	var man = null
	for e in g.enemies:
		if e.job.has("ends") and not e.job["hand"].is_empty() and g.hero.hide != null and e.job["hand"] == g.hero.hide["p"]:
			man = e
	g.inp["interact"] = true
	_tick(5)
	_say("scared", man != null and man.state == "flee" and man.job["hand"].is_empty())
	_tick(700)
	_say("back_to_work", man != null and man.state == "porter", man.state if man != null else "")
	# верблюд: крадучись можно, стоя в рост он ревёт
	_fresh("caravan")
	var camel := {}
	for p in g.town.cell_of("caravan")["props"]:
		if p.has("camel") and camel.is_empty():
			camel = p
	for quiet in [false, true]:
		_put(camel["pos"] + Vector2(0, 40))
		g.enemies = []
		g.inp["sneak"] = quiet
		_tick()
		g.inp["sneak"] = quiet
		g._interact()
		for i in 130:
			g.inp["sneak"] = quiet
			_tick()
		_say("camel_%s" % quiet, camel["taken"] == quiet and g.hero.bag.size() == int(quiet), [camel["taken"], g.hero.bag])
	# ночью носильщиков нет, на другое утро приходит другой караван
	g.clock = g.NIGHT_START
	_fresh("caravan")
	var men := 0
	for e in g.town.cell_of("caravan")["people"]:
		men += int(e.job.has("ends"))
	_say("night_sleep", men == 0, men)
	_put(g.town.cell_of("village")["start"] * TS)
	g.clock = g.CYCLE - 0.1
	_tick(5)
	g.clock = g.DAWN_END * 0.5 - 0.1
	_tick(300)
	_say("next_caravan", _find("caravan", "Ларь каравана", "label").get("good", "") == "star_ruby", [g.day_n, _find("caravan", "Ларь каравана", "label").get("good", "")])
	g.day_n = day0
	g.clock = g.NIGHT_START


# улочки: в каждом дворе есть чем заняться, лаз отрывает от погони, стража ходит по улицам и не застревает
static func _lanes() -> void:
	g.clock = g.NIGHT_START
	_fresh()
	var town = g.town
	var Plan = g.Town.Lanes
	var nooks := 0
	for q in Plan.LANES:
		if q[4] != "nook":
			continue
		var box := Rect2(Vector2(q[0], q[1]) * TS, Vector2(q[2], q[3]) * TS)
		var n := 0
		for p in town.props_all:
			if p["kind"] != "deco" and box.has_point(p["pos"]):
				n += 1
		nooks += int(n > 0)
	_say("nooks", nooks >= 40, nooks)
	var far := 0
	for h in Plan.HOLES:
		far += int(town.path(town.center_of(Vector2i(h[0], h[1])), town.center_of(Vector2i(h[2], h[3]))).size() > 24)
	_say("holes_help", far == Plan.HOLES.size(), Plan.HOLES.map(func(h): return [h, town.path(town.center_of(Vector2i(h[0], h[1])), town.center_of(Vector2i(h[2], h[3]))).size()]))
	# погоня: вор ныряет в лаз, стражник остаётся за домом
	var hole := {}
	for p in town.props_all:
		if p["name"] == "burrow":
			hole = p
			break
	_put(hole["pos"] + Vector2(0, 4))
	g.enemies = []
	var cop = g._enemy("guard", hole["pos"].x / TS, hole["pos"].y / TS, [])
	g._set_chase(cop)
	g.god = true
	g._interact()
	_tick(10)
	_say("slipped", town.path(cop.pos, g.hero.pos).size() > 20, town.path(cop.pos, g.hero.pos).size())
	g.god = false
	# дозор: за двадцать секунд каждый уличный стражник сдвинулся с места
	var stuck := []
	for c in town.cells:
		for e in c["people"]:
			if e.wps.size() == 2 and not e.gang and town.room_name_at(int(e.pos.x / TS), int(e.pos.y / TS)) == "road":
				var from: Vector2 = e.pos
				var most := 0.0
				for i in 500:
					g._update_enemy(e, 0.04)
					most = maxf(most, from.distance_to(e.pos))
				if most < 60.0 and e.wps[0].distance_to(e.wps[1]) > 120.0:
					stuck.append([c["id"], e.wps[0] / TS - c["org"]])
	_say("patrols", stuck.is_empty(), stuck)


# домой: главная добыча, монеты и тайник
static func _home() -> void:
	_fresh()
	g.bank = 0
	g.furn_stock = {}
	var chest := _find("village", "keychest", "kind")
	_put(chest["pos"] + Vector2(0, 40))
	g._open_chest(chest)
	_say("trophy", g.trophies == g.GOAL_VALUE["village"] and not g.hero.key and g.town.gone.has("village"), g.trophies)
	g.hero.coins = 50
	var door := _find("home", "Домой", "label")
	_put(door["pos"] + Vector2(0, 60))
	for e in g.enemies:
		e.gone = true
	g.enemies = []
	g.ever_chase = true
	g._interact()
	_say("home", g.mode == "win" and g.bank == 50 + g.GOAL_VALUE["village"], [g.mode, g.bank])
	# погоню к своей двери не водят
	_fresh()
	_put(_find("home", "Домой", "label")["pos"] + Vector2(0, 60))
	var cop = g._enemy("guard", g.hero.pos.x / TS + 3.0, g.hero.pos.y / TS, [])
	cop.state = "chase"
	g.go_home()
	_say("chased_home", g.mode == "play")
	# пустым зайти можно, но это не выход
	cop.gone = true
	g.enemies = []
	var runs: int = g.runs
	g.hero.coins = g.hero.purse0
	g.go_home()
	_say("empty_home", g.mode == "lair" and g.runs == runs, [g.mode, g.runs, runs])
	# люк в чужом районе
	_fresh("bazaar")
	_say("start_there", g.lvl.key == "bazaar")
	g.hero.coins += 30
	var hatch := _find("bazaar", "hatch", "kind")
	_put(hatch["pos"] + Vector2(0, 30))
	g._interact()
	_say("hatch", g.mode == "win", g._interact_target().get("label", ""))


# днём улица пускает, а в чужой дом нет; закат и утро проходят прямо в городе
static func _day() -> void:
	g.clock = 300.0
	_fresh()
	var civ := 0
	var stalls := 0
	for e in g.town.people_all:
		if e.type == "citizen":
			civ += 1
	for p in g.town.props_all:
		if p["kind"] == "trade":
			stalls += 1
	_say("people", civ > 40 and stalls >= 9, [civ, stalls])
	var cop = null
	for e in g.town.people_all:
		if e.type == "guard" and not e.gang and g.town.cells[g.town.cell_at(e.pos)]["id"] == "koksaray" and g.town.closed.has(g.lvl.room_name_at(int(e.pos.x / TS), int(e.pos.y / TS))):
			cop = e
	var spot: Vector2 = cop.pos + Vector2(110, 0)
	if g.lvl.is_floor(int(spot.x / TS), int(spot.y / TS)):
		_put(spot)
		_say("closed", g._trespass())
		cop.face = 0.0
		g.enemies = [cop]
		for i in 200:
			cop.face = (g.hero.pos - cop.pos).angle()
			_tick()
			if cop.state == "chase":
				break
		_say("chased_inside", cop.state == "suspicious" and cop.pos.distance_to(g.hero.pos) < 160.0 and not g.wanted, cop.state)      # чужого прогоняют, но не бьют (witness.gd)
	_fresh()
	_put(g.town.cell_of("home")["start"] * TS)
	_say("street_free", not g._trespass() and g._is_day())
	g.clock = (g.DAY_END + g.DUSK_END) * 0.5 - 0.1
	_tick(30)
	var left := 0
	for e in g.town.people_all:
		if e.type == "citizen" and not e.gone and not e in g.enemies and not e.job.has("run"):      # узники сидят и ночью
			left += 1
	_say("night_empty", left == 0 and not g._is_day(), left)
	# наутро дальние места расставлены заново: украденное вчера снова на месте
	var melon := _find("village", "keychest", "kind")
	melon["taken"] = true
	g.clock = g.DAWN_END * 0.5 - 0.1
	_tick(300)
	var now := _find("village", "keychest", "kind")
	_say("morning", not now["taken"] and g._is_day(), now.get("uid", 0))
	var here := {}
	for p in g.town.props_all:
		_say("uid", not here.has(p["uid"]), p["name"])
		here[p["uid"]] = true


static func _story() -> void:
	var keep: Dictionary = g.story.duplicate(true)
	g.story = keep.duplicate(true)
	g.story["seen"] = ["seal", "maid", "palace"]
	g.story["ending"] = ""
	g.clock = g.NIGHT_START
	_fresh("palace")
	_say("palace_open", _find("palace", "palace_door").is_empty() and not g.town.path(g.hero.pos, g.town.cell_of("home")["start"] * TS).is_empty())
	_say("letters", _find("bazaar", "letter", "kind").size() > 0 and _find("registan", "letter", "kind").size() > 0)
	g._ring_taken()
	g.enemies = []
	g.go_home()
	_say("ending", g.story["ending"] == "road" and g.mode == "win", g.story["ending"])
	g.story = keep
	g.story["seen"] = []
	_say("letter_waits", not g._story_cond("letter_shahizinda"))


static func _saves() -> void:
	var path: String = g.save_path
	g.save_path = "user://city_save.json"
	var f := FileAccess.open(g.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"bank": 77, "runs": 4, "dest": "shahizinda", "name": "Тимур"}))
	f.close()
	g.places_seen = ["home"]
	g._load_save()
	_say("old_save", g.bank == 77 and g.dest == "shahizinda" and "bazaar" in g.places_seen, g.places_seen)
	g.places_seen.append("gur")
	g._save()
	g.places_seen = ["home"]
	g._load_save()
	_say("seen_kept", "gur" in g.places_seen)
	DirAccess.remove_absolute(g.save_path)
	g.save_path = path


# случайная игра в каждом месте, днём и ночью: ошибок быть не должно, вор не застревает в стене
static func _fuzz() -> void:
	seed(11)
	g.god = true
	for night in 2:
		g.clock = 300.0 if night == 0 else g.NIGHT_START
		_fresh()
		for c in g.town.cells:
			_put(c["start"] * TS)
			var dir := Vector2.RIGHT
			for i in 260:
				if g.mode != "play":
					break
				if i % 25 == 0:
					dir = Vector2.from_angle(randf() * TAU)
				g.inp["move"] = dir
				g.inp["sneak"] = i % 90 < 30
				g.inp["interact"] = i % 13 == 0
				g.inp["attack"] = i % 37 == 0
				g.inp["roll"] = i % 71 == 0
				g.inp["steal2"] = i % 53 == 0
				_tick()
			if g.streets.place != "street":
				g.streets.leave(g)
			if g.houses.on:
				_say("fuzz_house", not g._blocked(g.hero.pos, 6.0), [c["id"], g.hero.pos / TS])
				g.houses.leave(g, Vector2.INF, true)      # случайные клавиши завели в дом
			g.inp["interact"] = false
			for i in 400:
				if g.hero.ride == null or g.mode != "play":
					break
				_tick()          # дать добежать по крыше или доехать по канату
			_say("fuzz_wall", not g._blocked(g.hero.pos, 6.0), [c["id"], g.hero.pos / TS])
			if g.mode != "play":
				_fresh()
	_still()
	g.god = false
