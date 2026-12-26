extends RefCounted
# Красота не должна менять правила: проверяем границы новых слоёв картинки.
static func run(g) -> Array:
	var bad := []
	g.start_district = 0
	g.dest = "bazaar"
	g.clock = 390.0
	g.daytime = true
	g._new_run()
	# дети и чаёвники только видны
	if g.folk.kids.size() != 4 or g.folk.tea.size() < 2: bad.append("folk")
	for e in g.folk.kids + g.folk.tea:
		if e in g.enemies: bad.append("folk_in_enemies")
	var n: int = g.enemies.size()
	for k in 60: g.folk.step(0.05)
	if g.enemies.size() != n: bad.append("folk_changes_enemies")
	for e in g.folk.kids:
		var t: Vector2i = g.lvl.tile_of(e.pos)
		if not g.lvl.is_floor(t.x, t.y): bad.append("kid_in_wall")
	# от удара ящик исчезает вместе со столкновением, прилавок цел
	var box := {}
	for p in g.props:
		if g._fragile(p) and p["name"] == "crate" and g.lvl.room_name_at(int(p["pos"].x / 48), int(p["pos"].y / 48)) == "market":
			box = p
	if box.is_empty(): box = g.props.filter(func(p): return g._fragile(p))[0]
	g.hero.pos = box["pos"] + Vector2(0, 40)
	g.hero.face = -PI / 2.0
	if not g._smash_around(60.0, 2.0) or not box["cols"].is_empty() or g._fragile(box): bad.append("smash")
	for p in g.props:
		if p["name"] == "stall" and p.get("broken", false): bad.append("stall_broken")
	# закат: прохожие уходят, стража и торговцы остаются
	var stay: int = g.enemies.filter(func(e): return e.type != "citizen").size()
	g._civs_home()
	if g.enemies.size() != stay: bad.append("dusk")
	# рассвет в Регистане виден, но заметность вора считается по-прежнему как ночью
	g.start_district = 1
	g._new_run()
	g.clock = 990.0
	g.air.update(g, 0.0)
	var dark: float = g._light_at(g.hero.pos)
	g.clock = 390.0
	g.air.update(g, 0.0)
	if g.air.sun < 0.9 or absf(g._light_at(g.hero.pos) - dark) > 0.001: bad.append("registan_day")
	# деревья у стен не закрывают двери и лестницы
	for di in 5:
		g.start_district = di
		g._new_run()
		for at: Vector2 in g.air.fruit_trees:
			for e: Vector2 in g.streets.doors + g.streets.ladders:
				if absf(e.x - at.x) < 62.0 and absf(e.y - at.y) < 150.0: bad.append("tree_door_%d" % di)
		if g.lvl.floor_im != null: bad.append("carpet_%d" % di)
	# часы: время года не задевает солнце при любом районе и часе
	var font: Font = ThemeDB.fallback_font
	for season: String in preload("res://seasons.gd").NAMES:
		for dname in ["Базар  1/2", "Махалля", "Дворец эмира"]:
			var left: float = 1278.0 - g._clock_width(font, dname, season, "00:00") + font.get_string_size(season, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var sun: float = 1250.0 - font.get_string_size("00:00", HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x - 46.0
			if left + 4.0 > sun: bad.append("clock_" + season)
	# годы, портреты, камера
	var S = preload("res://seasons.gd")
	if [S.of_day(1), S.of_day(4), S.of_day(5), S.of_day(11), S.of_day(15), S.of_day(21)] != [0, 0, 1, 2, 3, 0]: bad.append("season")
	var P = preload("res://portrait.gd")
	for who in P.LOOK:
		if P.make(who, "calm").get_size() != Vector2i(150, 150): bad.append("portrait_" + who)
	g._update_cam(0.016)
	if g.zoom != 1.0 or g.cam_view != g.cam: bad.append("camera")
	return bad
