extends RefCounted
# Обезьянка и сокол, ковка и закалка, руны навсегда, потеря при поимке: --scn --district=city --only=forge_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var Pets = g.Pets
	g.save_path = "user://forge_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 5
	g.daytime = true
	g.clock = g.DUSK_END + 20.0
	g.pen = []
	g._new_run()
	# звери стоят на своих местах и до них можно дойти
	for id in [["monkey", "caravan"], ["falcon", "rich"]]:
		var got := []
		for p in g.town.props_all:
			if p["kind"] == "animal" and p["animal"] == id[0]:
				got.append(p)
		ok.call("зверь %s" % id[0], got.size() == 1, got.size())
		if got.size() == 1:
			var t: Vector2i = g.town.tile_of(got[0]["pos"])
			ok.call("пол под %s" % id[0], g.town.is_floor(t.x, t.y) and g.town.path(got[0]["pos"] + Vector2(0, 30), g.town.start_pos * 48.0).size() > 1, t - Vector2i(g.town.cell_of(id[1])["base"]))
			ok.call("место %s" % id[0], g.town.cells[g.town.cell_at(got[0]["pos"])]["id"] == id[1])
	var h = g.hero
	h.pos = g.town.cell_of("registan")["start"] * 48.0
	g.town.last_at = Vector2(-1e6, -1e6)
	g.town.stream(g, 0.5)
	h.pos += Vector2(0, -300)
	g.props = []
	h.runes = {}
	g.build_off = Vector2.ZERO
	var guard := func(dx: float, type := "guard"):
		var e = g._enemy(type, (h.pos.x + dx) / 48.0, h.pos.y / 48.0, [])
		e.hp = 9
		return e
	var tick := func(secs: float) -> void:
		for k in int(secs * 60.0):
			g.time += 1.0 / 60.0
			for e in g.enemies:
				Pets.busy(g, e, 1.0 / 60.0)
			Pets.update(g, 1.0 / 60.0)
	# обезьянка: на голову, карманы, оружие; потом стражник не помнит вора
	h.pets = [{"kind": "monkey", "owner": "", "hid": -1, "lv": 3, "pos": h.pos + Vector2(-30, 0)}]
	g.enemies = []
	var e = guard.call(150.0)
	h.coins = 0
	ok.call("послал", Pets.order(g, e.pos))
	tick.call(1.2)
	ok.call("на голове", h.pets[0]["st"] == "busy" and e.job.get("rider", 0.0) > g.time, h.pets[0]["st"])
	h.sneaking = false
	ok.call("не видит", g._vision(e) == 0.0 and Pets.busy(g, e, 0.02))
	tick.call(1.6)
	ok.call("обчистила и отняла", h.coins > 0 and not e.armed, h.coins)
	tick.call(5.0)
	ok.call("слезла", h.pets[0]["st"] == "follow" and h.pets[0]["cd"] > 0.0 and e.state == "patrol", [h.pets[0]["st"], e.state])
	ok.call("отдыхает", not Pets.order(g, e.pos))
	# сокол: простая стража смотрит вверх, третья ступень снимает погоню, лучник без лука
	h.pets = [{"kind": "falcon", "owner": "", "hid": -1, "lv": 3, "pos": h.pos + Vector2(-30, 0)}]
	g.enemies = []
	e = guard.call(160.0)
	var a = guard.call(220.0, "archer")
	a.state = "chase"
	ok.call("сокол послан", Pets.order(g, e.pos))
	tick.call(1.0)
	ok.call("смотрят вверх", e.job.get("bird", 0.0) > g.time and Pets.busy(g, e, 0.02))
	ok.call("погоня снята", a.state == "search" and not a.armed, [a.state, a.armed])
	tick.call(9.0)
	ok.call("сокол вернулся", h.pets[0]["st"] == "follow" and h.pets[0]["lift"] < 60.0 and not Pets.busy(g, e, 0.02))
	for k in ["monkey", "falcon"]:
		for an in Pets.Art.FRAMES:
			for lv in 3:
				for f in int(Pets.Art.FRAMES[an]):
					var im: Image = Pets.Art.make("pet:%s:%d:%s" % [k, lv + 1, an], f)
					ok.call("кадр %s %s" % [k, an], im.get_used_rect().size.x > 12 and im.get_used_rect().size.y > 8)
	# ковка: все свои вещи и закалка
	var S = g.smithy
	g.Talents.points = 20      # закалка дома стоит ещё и талантов
	S.restore({"iron": 120, "plan": true})
	var need := 0
	for r in S.LIST:
		need += int(r["iron"])
	g.kits_own = ["sling"]
	g.kit = "sling"
	h.weapon = null
	h.blade_on = ""
	var forge := func(id: String, again: bool) -> void:
		for r in S.todo(g):
			if r["id"] == id and r.has("temper") == again:
				g.Yard.res = {"wood": 20, "clay": 0, "brick": 0, "stone": 20}
				S.start(g, r)
				for k in S.HITS:
					S.strike(g, true)
				return
	for r in S.LIST:
		forge.call(r["id"], false)
	ok.call("всё сковано", g.kits_own.size() == 1 + S.LIST.size() and S.iron == 120 - need, [g.kits_own, S.iron])
	ok.call("в руке новое", g.kit == S.LIST[-1]["id"], g.kit)
	g.kit = "my_spear"
	ok.call("копьё длинное", g._weapon_def()["range"] > 140.0)
	forge.call("my_spear", true)
	forge.call("my_spear", true)
	forge.call("my_spear", true)
	ok.call("закалка", S.edge(g) == 3 and S.iron == 120 - need - 12 and not S.todo(g).any(func(r): return r["id"] == "my_spear"), [S.edge(g), S.iron])
	S.restore(JSON.parse_string(JSON.stringify(S.data())))
	ok.call("закалка в сохранении", S.edge(g) == 3)
	# руны: в слоты копья, лишняя в мешочек; донёс домой — завтра те же
	var R = g.runes
	R.restore({"level": 0})
	R.sync(g, true)
	for k in 3:
		R.give(g, "ot")
	R.give(g, "muz")
	ok.call("три слота", R.inside("my_spear") == ["ot", "ot", "ot"] and R.lv(g, "ot") == 3 and R.bag == {"muz": 1}, R.data())
	R.come_home(g, "win")
	R.restore(JSON.parse_string(JSON.stringify(R.data())))
	g.mode = "play"
	g._new_run()
	h = g.hero
	ok.call("руны с собой завтра", R.total() == 4 and R.lv(g, "ot") == 3, [R.data(), h.runes])
	R.give(g, "tosh")
	# поймали: своё из рук пропало, дома цело; сбежал — вернул
	g.kit = "my_spear"
	h.weapon = null
	h.blade_on = ""
	g.mode = "play"
	g._arrest("Поймали.")
	ok.call("отобрали", not "my_spear" in g.kits_own and "bulat" in g.kits_own and g.kit == "sling" and S.edge(g) == 0, g.kits_own)
	g._enter_lair()
	ok.call("найденное пропало, мешочек цел", R.total() == 1 and R.bag == {"muz": 1}, R.data())
	ok.call("сидит", g.jail != null)
	g._jail_free("Сбежал.", true)
	ok.call("вернул своё", "my_spear" in g.kits_own and g.kit == "my_spear" and S.edge(g) == 3 and R.inside("my_spear").size() == 3, [g.kits_own, g.kit, R.data()])
	g.mode = "play"
	g._arrest("Поймали.")
	g._jail_free("Отсидел.", false)
	ok.call("отсидел: пропало", not "my_spear" in g.kits_own and g.seized.is_empty())
	return "forge ok=%s %s" % [str(bad.is_empty()), " | ".join(bad)]
