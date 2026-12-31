extends RefCounted
# Крюк вдвоём (grapple.gd, rooftops.gd). Часть hook в tools/net_test.gd.
# Хозяин бросает крюк, лезет на край крыши, лезет в лаз на соседнюю. Гость стоит рядом и видит всё это: верёвку, шаги по стене, высоту.
var t                    # сам net_test.gd
var g


func _init(test) -> void:
	t = test
	g = test.g


func _at(p: Vector2) -> void:
	g.hero.pos = p
	g.hero.hp = 5
	g.cam_f = p - Vector2(640, 380)


func host() -> void:
	g.god = true
	g.Siab.hook = true
	var R = g.Rooftops
	_at(R.foot(0, R.ring_x(0)) + Vector2(-60, 90))
	t._ok("друг рядом", await t._until(func(): return g.net.with_friend() and g.net.ghost.pos.distance_to(g.hero.pos) < 500.0, 20.0))
	await t._wait(1.5)
	var p: Dictionary = g.Grapple.pick(g, false)
	t._ok("кольцо рядом", not p.is_empty() and p["grip"]["kind"] == "roof")
	if p.is_empty(): return
	g.Grapple.start(g, p, false)
	t._ok("на крыше", await t._until(func(): return R.on(g.hero), 8.0), g.hero.ride)
	await t._wait(1.0)
	if R.on(g.hero):
		g.hero.ride["x"] = R.far_x(0, R.HATCH)
		await t._wait(0.3)
		await t._key(KEY_E)
		t._ok("пролез на другую крышу", await t._until(func(): return R.on(g.hero) and g.hero.ride["i"] == R.pair(0) and not g.hero.ride.has("hatch"), 8.0), g.hero.ride)
	if R.on(g.hero): R._jump(g, g.hero.ride)
	await t._wait(3.0)


func guest() -> void:
	var R = g.Rooftops
	_at(R.foot(0, R.ring_x(0)) + Vector2(70, 100))
	var saw := {}
	var top := [0.0, 0.0, 999.0, 0.0, false]      # выше всего, узлов в верёвке, где в конце, длина верёвки, лез ли в лаз
	await t._until(func():
		var o = g.net.ghost
		if o == null: return false
		saw[o.show.get("move", "")] = true
		top[0] = maxf(top[0], g.Grapple.mate_z)
		top[2] = g.Grapple.mate_z
		top[4] = top[4] or not R.mate.is_empty()
		if not g.Grapple.mate.is_empty():
			top[1] = maxf(top[1], g.Grapple.mate["rope"].size())
			top[3] = maxf(top[3], g.Grapple.mate["len"])
		return saw.has("ropewalk") and top[4] and R.mate.is_empty(), 26.0)
	var did: Dictionary = g.net.acts.played
	print("NET_HOOK ", saw.keys(), " ", did, " ", top)
	t._ok("видел бросок", did.has("hook") and saw.has("hookthrow") and saw.has("hookspin"), [saw.keys(), did])
	t._ok("видел верёвку", top[1] >= 10 and top[3] > 60.0, top)
	t._ok("видел, как лезет", saw.has("ropewalk"), saw.keys())
	t._ok("видел наверху", top[0] > R.HIGH - 3.0, top)
	t._ok("видел, как полез в лаз", top[4], top)
