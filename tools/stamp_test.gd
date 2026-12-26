extends RefCounted
# Людная площадь без тормозов: --scn --district=city --only=stamp_test
# Взгляд через короткий список считает то же, что полный перебор; за краем экрана прохожий проходит тот же путь; рисунки складываются один раз.
const City := preload("res://tools/city_test.gd")
const Stamp := preload("res://stamp.gd")


static func run(g) -> String:
	City.g = g
	City.bad = []
	var ok := City._say
	g.save_path = "user://stamp_test.json"
	City._fresh("bazaar")
	g.clock = 700.0
	g.hero.hide = null

	# взгляд: быстрый и полный согласны
	var differ := 0
	var shut := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 400:
		var a: Vector2 = g.props[rng.randi() % g.props.size()]["pos"] + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(30.0, 160.0)
		var b: Vector2 = a + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 420.0)
		g.Sight.on = false
		var slow: bool = g._los(a, b)
		g.Sight.begin(g)
		var quick: bool = g._los(a, b)
		g.Sight.end()
		differ += int(slow != quick)
		shut += int(not slow)
	ok.call("взгляд тот же", differ == 0 and shut > 20 and shut < 380, [differ, shut])

	# один и тот же прохожий у экрана и далеко за ним
	var man = null
	for e in g.enemies:
		if e.type == "citizen" and not e.dead and e.job.is_empty() and e.kb == Vector2.ZERO:
			man = e
			break
	ok.call("прохожий нашёлся", man != null)
	var from: Vector2 = man.pos
	var goal: Vector2 = g.lvl.center_of(g.lvl.tile_of(g._civ_spot(from)))
	g.god = true
	g.live = true
	g.enemies = [man]
	var went := []
	for far in [false, true]:
		man.pos = from
		man.target = goal
		man.state = "walk"
		man.shop = null
		man.cyc = 99.0
		man.owed = 0.0
		man.jam_t = 0.0
		man.path_goal = Vector2i(-1, -1)
		var way := 0.0
		var slept := 0
		for i in 60:
			g.cam = from + (Vector2(4000, 0) if far else Vector2(-640, -360))
			slept += int(g._drowsy(man))
			var was: Vector2 = man.pos
			# тот же порядок, что в _update_play, только кадры считаем сами
			if g._drowsy(man):
				man.owed += 1.0 / 60.0
				if i % 4 != 3:
					continue
			g._update_enemy(man, maxf(1.0 / 60.0, man.owed))
			man.owed = 0.0
			way += was.distance_to(man.pos)
		went.append([way, slept])
	ok.call("на виду не дремлет", went[0][1] == 0, went)
	ok.call("за краем дремлет", went[1][1] > 50, went)
	ok.call("путь тот же", went[0][0] > 20.0 and absf(went[0][0] - went[1][0]) < 8.0, went)

	# погоня, оглушение и розыск будят
	g.cam = from + Vector2(4000, 0)
	man.state = "flee"
	ok.call("беглец не дремлет", not g._drowsy(man))
	man.state = "walk"
	g.wanted = true
	ok.call("в розыске не дремлет никто", not g._drowsy(man))
	g.wanted = false

	# рисунок складывается один раз
	var calls := [0]
	var how := func(s):
		calls[0] += 1
		s.draw_circle(Vector2.ZERO, 6.0, Color.RED)
		s.draw_line(Vector2.ZERO, Vector2(10, 0), Color.BLUE, 2.0)
	var pic := Stamp.new()
	how.call(pic)
	var box: AABB = pic.mesh().get_aabb()
	ok.call("рисунок того же размера", absf(box.position.x + 6.0) < 0.3 and absf(box.end.x - 10.0) < 0.1, box)
	calls[0] = 0
	Stamp.slow.erase("проба")
	for i in 5:
		Stamp.tend("проба", 4, how)
	ok.call("в одном кадре складывается раз", calls[0] == 1, calls)
	Stamp.slow.erase("проба")
	return "stamp ok=%s bad=%s" % [City.bad.is_empty(), City.bad]
