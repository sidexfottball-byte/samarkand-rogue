extends RefCounted
# Мирная половина вдвоём (net_life.gd): хозяин ест за чужим столом, крадёт блюдо, на него нападают, бросает копьё, моется.
# Гость сидит рядом и каждый кадр записывает, что видит. Часть peace в tools/net_test.gd.
const Meals := preload("res://meals.gd")
var t                    # сам net_test.gd
var g


func _init(test) -> void:
	t = test
	g = test.g


func _into(kind: String, spot: Vector2) -> void:
	g.houses.demo(g, kind)
	g.hero.pos += spot


# ждём друга в том же доме
func _met(tag: String) -> void:
	t._ok("вместе " + tag, await t._until(func(): return g.net.seen_by(g), 20.0))


func host() -> void:
	var h = g.hero
	g.kits_own = ["sling", "my_spear"]
	g.kit = "my_spear"
	_into("tea", Vector2(0, -90))
	await _met("в чайхане")
	await t._wait(1.0)
	print("NET_FOLK ", _folk())
	var plate = null
	for p in g.props:
		if p.get("guests", false) and p.has("meal"):
			plate = p
			break
	t._ok("есть чужое блюдо", plate != null)
	g._eat("shurpa", false, h.pos + Vector2(0, -20), 0.4)
	await t._wait(2.0)
	Meals.stop(g)
	await t._wait(0.5)
	h.pos = plate["pos"] + Vector2(0, 44)
	await t._wait(0.3)
	plate["eat"] = true
	Meals.grab(g, plate)
	g.Scandal.now["seen"] = true
	await t._until(func(): return g.Scandal.now.get("phase", "") == "ask", 8.0)
	await t._wait(1.5)
	g.Scandal.now["t"] = 99.0
	await t._until(func(): return g.Scandal.now.get("phase", "") == "fight", 4.0)
	await t._wait(2.4)
	g.Scandal.finish(g)
	h.pos = plate["pos"] + Vector2(-60, 60)
	await t._wait(1.5)
	h.face = 0.0
	h.feat = "my_spear"
	h.atk_dur = 0.4
	h.atk_t = 0.3
	g.Javelin.cast(g, "my_spear", 5)
	await t._until(func(): return g.Javelin.out["stuck"] != "", 3.0)
	print("NET_SPEAR ", (g.Javelin.out["pos"] as Vector2).round(), " ", g.Javelin.out["stuck"])
	await t._wait(1.2)
	g.Javelin.take(g)
	await t._wait(0.6)
	g.houses.leave(g)
	await t._wait(0.5)
	g.Wash.last = g.day_n - 12
	_into("bath", Vector2(0, -20))
	g.Bath.on = true
	await _met("в бане")
	await t._wait(0.8)
	g.Bath.soak = 0.0
	g.Bath.grime = 2
	await t._wait(3.0)
	t._ok("мылся", g.Bath.soak > 2.0, g.Bath.soak)
	await t._wait(0.5)


func _folk() -> Array:
	return g.houses.folk.filter(func(e): return e.job["role"] in ["tea", "host"]).map(func(e): return [e.style, Meals.place(e).round(), Meals.dish_of(e)])


func guest() -> void:
	var L = g.net.life
	await t._wait(1.0)
	_into("tea", Vector2(70, -60))
	await _met("в чайхане")
	var saw := {"seat": 0, "cast": 0, "most": 0, "hidden": 0, "pin": 0, "anims": {}, "words": {}, "fly": 0, "stuck": {}, "at": Vector2.ZERO, "swing": 0, "back": false, "jump": 0.0}
	var last := {}
	await t._wait(0.5)
	print("NET_FOLK ", _folk())
	var end := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < end and g.net.with_friend() and g.net.ghost_at["place"] == g.net.Place.HOUSE:
		await t.process_frame
		if g.net.ghost.show.get("seated", false) and g.net.ghost.show["thing"] == "shurpa":
			saw["seat"] += 1
		if not L.cast.is_empty():
			saw["cast"] += 1
			saw["most"] = maxi(saw["most"], L.cast.size())
			saw["hidden"] = maxi(saw["hidden"], g.houses.folk.filter(func(e): return L.twin(g, e)).size())
			for q in L.cast:
				saw["anims"][q["anim"]] = true
				if q["pin"]: saw["pin"] += 1
				var key: String = "%s%s" % [q["style"], q["home"]]
				if last.has(key): saw["jump"] = maxf(saw["jump"], last[key].distance_to(L.at(q)))
				last[key] = L.at(q)
		for f in g.floaters:
			saw["words"][f["text"]] = true
		if L.swing: saw["swing"] += 1
		if not L.spear.is_empty():
			if L.spear["stuck"] == "":
				saw["fly"] += 1
			else:
				saw["stuck"][L.spear["stuck"]] = true
				saw["at"] = L.spear["pos"].round()
		elif saw["fly"] > 0:
			saw["back"] = true
	print("NET_PEACE ", saw)
	print("NET_SPEAR ", saw["at"], " ", ",".join(saw["stuck"].keys()))
	t._ok("сидит и ест", saw["seat"] > 20, saw)
	t._ok("люди напали", saw["most"] >= 3 and saw["pin"] > 0 and saw["anims"].has("dash") and (saw["anims"].has("smooth_stab") or saw["anims"].has("steal")))
	t._ok("свои такие же спрятаны", saw["hidden"] == saw["most"], saw)
	t._ok("без рывков", saw["jump"] < 60.0, saw["jump"])
	t._ok("слова слышно", saw["words"].size() >= 3)
	t._ok("копьё летит и торчит", saw["fly"] > 2 and saw["stuck"].size() == 1 and saw["swing"] > 0)
	t._ok("копьё снова в руке", saw["back"])
	t._ok("люди вернулись", L.cast.is_empty() and L.spear.is_empty())
	g.houses.leave(g)
	await t._wait(0.3)
	_into("bath", Vector2(60, -30))
	await _met("в бане")
	var water := []
	t._ok("друг в воде", await t._until(func(): return g.net.ghost.show.get("water", false), 10.0))
	for k in 40:
		await t.process_frame
		if g.net.ghost.show.get("water", false): water.append(g.net.ghost.show["part"])
	t._ok("моется", water.size() > 20 and water[-1] > water[0] and g.net.ghost.show["smell"] == 2 and g.net.ghost_at["dress"] == "bath", [water.size(), g.net.ghost.show, g.net.ghost_at])
	t._ok("порченые письма", junk())
	await t._wait(0.3)


# испорченные письма о людях: ни одно не роняет игру
func junk() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var L = g.net.life
	var p = g.net.Pen.new(g.net.Msg.LIFE)
	p.s.put_u8(0)
	p.s.put_u8(2)
	for e in 2:
		p.s.put_u8(3)
		for k in 4: p.s.put_float(100.0 + k)
		p.s.put_half(0.5)
		for k in 3: p.s.put_u8(1)
		for k in 2: p.s.put_half(1.0)
		p.s.put_u8(4)
		p.s.put_half(2.0)
		p.s.put_half(-1.0)
	var good: PackedByteArray = p.s.data_array
	var took := 0
	for k in 3000:
		var b := good.duplicate()
		for n in rng.randi_range(0, 3):
			b[rng.randi_range(1, b.size() - 1)] = rng.randi() & 255
		if k % 7 == 0:
			b.resize(rng.randi_range(2, b.size()))
		var l = g.net.Letter.new(b)
		l.u8()
		if L.on_life(g, l):
			took += 1
	L.cast = []
	print("NET_JUNK люди: принято %d из 3000" % took)
	return took > 100 and took < 2900


# ---------- съёмка двух экранов: --part=film --pics=ПАПКА, дальше всё клавишами ----------

var rec := false
var aim := Vector2(200, 0)


func _roll() -> void:
	rec = true
	g.title_t = 0.0
	Engine.time_scale = float(OS.get_environment("SLOW")) if OS.get_environment("SLOW") != "" else 0.5
	while rec and is_instance_valid(g):
		t.root.warp_mouse(g.hero.pos + aim - g.cam)
		await RenderingServer.frame_post_draw
		if t.pics != "":
			t.root.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [t.pics, t.who, int(Time.get_unix_time_from_system() * 1000)], 0.92)
		await t.process_frame


func _mouse(down: bool) -> void:
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = down
	m.position = g.hero.pos + aim - g.cam
	Input.parse_input_event(m)


func film_host() -> void:
	var h = g.hero
	g.kits_own = ["sling", "my_spear"]
	g.kit = "my_spear"
	_into("tea", Vector2(0, -110))
	await _met("в чайхане")
	g.pause.store_food(g, "shurpa", false)
	Meals.fresh(g, h.inv[-1])
	await t._wait(1.0)
	aim = Vector2(140, 30)
	_roll()
	await t._wait(0.6)
	print("NET_CUT eat ", int(Time.get_unix_time_from_system() * 1000))
	await t._key(KEY_J)
	await t._wait(4.2)
	print("NET_CUT rob ", int(Time.get_unix_time_from_system() * 1000))
	_reach_plate(h)
	aim = Vector2(0, -80)
	await t._until(func(): return not Meals.away(g, g.houses.plan.seats[0][0] * 48.0), 20.0)
	await t._until(func(): return Meals.away(g, g.houses.plan.seats[0][0] * 48.0), 20.0)
	await t._hold([KEY_J], 1.4)
	await t._until(func(): return g.Scandal.now.get("phase", "") == "ask", 10.0)
	print("NET_CUT ask ", int(Time.get_unix_time_from_system() * 1000))
	aim = Vector2(120, 40)
	await t._wait(3.0)
	await t._hold([KEY_S], 0.4)
	await t._until(func(): return not g.houses.on, 14.0)
	await t._wait(2.0)
	rec = false
	await t._wait(0.2)


func film_guest() -> void:
	await t._wait(0.5)
	_into("tea", Vector2(90, -100))
	await _met("в чайхане")
	aim = Vector2(-140, 0)
	_roll()
	await t._until(func(): return not is_instance_valid(g) or not g.net.with_friend() or g.net.ghost_at["place"] != g.net.Place.HOUSE, 120.0)
	await t._wait(2.0)
	rec = false
	await t._wait(0.2)


func spear_host() -> void:
	var h = g.hero
	g.kits_own = ["sling", "my_spear"]
	g.kit = "my_spear"
	_into("tea", Vector2(0, -110))
	await _met("в чайхане")
	aim = Vector2(300, -6)
	_roll()
	await t._wait(0.8)
	print("NET_CUT cast ", int(Time.get_unix_time_from_system() * 1000))
	_mouse(true)
	await t._wait(0.9)
	_mouse(false)
	await t._wait(2.0)
	await t._hold([KEY_W], 0.22)
	t._press(KEY_D, true)
	await t._until(func(): return g.Javelin.out.is_empty() or h.pos.distance_to(g.Javelin.out["pos"]) < 42.0, 12.0)
	t._press(KEY_D, false)
	await t._wait(0.1)
	await t._key(KEY_E)
	await t._wait(1.2)
	rec = false
	await t._wait(0.2)


func spear_guest() -> void:
	await t._wait(0.5)
	_into("tea", Vector2(60, -40))
	await _met("в чайхане")
	aim = Vector2(100, -60)
	_roll()
	await t._until(func(): return not is_instance_valid(g) or not g.net.with_friend(), 60.0)
	rec = false
	await t._wait(0.2)


# встать туда, откуда рука тянется к блюду, а не к разговору рядом
func _reach_plate(h) -> void:
	for p in g.props:
		if not p.get("guests", false) or not p.has("meal"):
			continue
		for d: Vector2 in [Vector2(0, 40), Vector2(24, 40), Vector2(-24, 40), Vector2(0, 30), Vector2(0, 52), Vector2(40, 34), Vector2(-40, 34)]:
			h.pos = p["pos"] + d
			var got: Dictionary = g._interact_target(true)
			if not g._blocked(h.pos, 13.0) and got.get("type", "") == "prop" and is_same(got["obj"], p):
				print("NET_PLATE ", d)
				return
