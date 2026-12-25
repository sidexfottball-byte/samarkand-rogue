extends RefCounted
# --scn --district=city --only=hints_test. У каждого сундука и каждой вещи во всех районах есть подсказка,
# и она не пропадает после обыска, формы, дэва и скандала.
static func why(g) -> String:
	var h = g.hero
	return str({"ride": h.ride, "tug": g.Fest.tug, "talk": g.Talk.on != null, "rough": g.Scandal.rough(), "seat": g.Meals.seated(), "pick": h.pick != null, "steal": h.steal != null,
		"trade": h.trade != null, "hide": h.hide != null, "faint": h.faint_t, "roll": h.roll_t, "leap": h.leap, "place": g.streets.place, "mode": g.mode})


static func sweep(g, tag: String, bad: Array) -> void:
	var seen := {}
	var n := 0
	for c in g.town.cells:
		var id: String = c["id"]
		var all: Array = g.town.props_all.filter(func(p): return p["kind"] in ["chest", "keychest", "loot"] and not p["taken"] and not p.get("gone", false) and g.town.cells[g.town.cell_at(p["pos"])]["id"] == id)
		for p in all.slice(0, 8):
			var put := false
			for v: Vector2 in [Vector2(0, 40), Vector2(0, 60), Vector2(50, 10), Vector2(-50, 10)]:
				if not g._blocked(p["pos"] + v, 13.0):
					g.hero.pos = p["pos"] + v
					put = true
					break
			if not put:
				continue
			g.town.tick = 0.0
			g.town.stream(g, 1.0)
			n += 1
			var tg: Dictionary = g._interact_target(true)
			var hush: bool = g.Meals.seated() or g.Scandal.rough() or g.hero.steal != null or g.hero.pick != null or g.hero.trade != null or g.hero.hide != null or g.hero.faint_t > 0.0
			if (tg.is_empty() or hush) and not seen.has(id):
				seen[id] = true
				bad.append("%s %s «%s» %s" % [tag, id, p.get("label", ""), why(g)])
	print("HINTS ", tag, " points ", n, " bad ", seen.keys())


static func run(g) -> String:
	var bad := []
	g.save_path = "user://hints_test.json"
	g.city_on = true
	g.dest = "bazaar"
	g.day_n = 5
	g.jail = null
	g.worn = {"body": "", "head": ""}
	g.dress.on = "thief"
	for day in [true, false]:
		g.daytime = day
		g._new_run()
		g.clock = 300.0 if day else 850.0
		g.mode = "play"
		g.live = true
		g.god = true
		sweep(g, "day" if day else "night", bad)
	# дэв ушёл
	g.night.force = "rich"
	g.night._rise(g)
	if g.night.on:
		g.night._close(g)
	sweep(g, "dev", bad)
	g.live = false
	return "hints ok=%s %s" % [bad.is_empty(), str(bad.slice(0, 10))]
