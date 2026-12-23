extends RefCounted
# Факел в руке (torch.gd) и темнота в подземелье.
const Torch := preload("res://torch.gd")
const Foes := preload("res://deep_foes.gd")
static var g
static var bad := []


static func _ok(name: String, good: bool, what = "") -> void:
	if not good:
		bad.append([name, what])


static func _tick(n := 1) -> void:
	for i in n:
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
		g.inp["interact"] = false


static func _r(secs: float) -> void:
	g.inp["torch"] = true
	_tick(maxi(1, int(secs * 60.0)))
	g.inp["torch"] = false
	_tick()


static func _low() -> Array:
	return g.props.filter(func(p): return p["name"] == "torch_low")


static func run(game) -> String:
	g = game
	bad = []
	g.start_district = 0
	g.city_on = true
	g.dest = "oldgrave"
	g._new_run()
	g.hero.torch = 0
	g.deep.enter(g)
	var h = g.hero
	var room: Dictionary = g.deep.rooms[0]
	var b: Rect2i = room["box"]
	var mid := (Vector2(b.position) + Vector2(b.size) * 0.5) * 48.0
	h.inv_t = 0.0
	# светильник: E даёт факел, второй раз не предлагает
	var lamp: Dictionary = g.props.filter(func(p): return p["name"] == "lampstand")[0]
	h.pos = lamp["pos"] + Vector2(0, 40)
	_tick()
	_ok("offer", String(g._interact_target(true).get("label", "")) == "Взять факел", g._interact_target(true).get("label"))
	g.inp["interact"] = true
	_tick()
	_ok("take", h.torch == 2)
	_tick()
	_ok("one_only", String(g._interact_target(true).get("label", "")) != "Взять факел")
	# темно без огня, светло с огнём
	h.pos = mid
	var bright: float = g._light_at(mid)
	_r(0.05)
	_ok("out", h.torch == 1 and g._light_at(mid) < bright - 0.5, [h.torch, bright, g._light_at(mid)])
	_ok("dark", g._sky_light().get_luminance() < 0.4 and g._sky_light().get_luminance() > 0.1, g._sky_light())
	_r(0.05)
	_ok("relight", h.torch == 2)
	# бросок: летит в прицел, не дальше руки, лежит, светит, поднимается
	g.inp["aim"] = mid + Vector2(150, 10)
	_r(0.5)
	_ok("throw", h.torch == 0 and g.torch.fly.size() == 1)
	_tick(60)
	_ok("lies", _low().size() == 1 and _low()[0]["pos"].distance_to(mid + Vector2(150, 10)) < 12.0, _low().size())
	_ok("ground_light", g._light_at(mid + Vector2(150, 40)) > 0.6, g._light_at(mid + Vector2(150, 40)))
	_ok("hand_dark", g._light_at(mid - Vector2(190, 0)) < 0.4, g._light_at(mid - Vector2(190, 0)))
	h.pos = mid + Vector2(150, 20)
	_tick()
	g.inp["interact"] = true
	_tick()
	_ok("pick", h.torch == 2 and _low().is_empty(), [h.torch, g._interact_target(true).get("label")])
	# сквозь стену не бросить
	var up := Vector2((b.position.x + 2.6) * 48.0, b.position.y * 48.0 + 70.0)
	h.pos = up
	_ok("wall", not g._blocked(g.torch.landing(g, up + Vector2(0, -400)), 9.0) and g.torch.landing(g, up + Vector2(0, -400)).y > b.position.y * 48.0)
	# двуручным: факел падает, одноручным — остаётся
	h.pos = mid
	for q in [["dagger", 2], ["halberd", 0]]:
		h.torch = 2
		h.weapon = {"id": q[0], "dur": 9, "max": 9, "src": "t"}
		h.atk_cd = 0.0
		g._start_attack(mid + Vector2(100, 0))
		_tick(2)
		_ok("hands_" + q[0], h.torch == q[1], h.torch)
		_tick(60)
	_ok("dropped", _low().size() == 1)
	h.weapon = null
	# догорел
	_low()[0]["left"] = 0.05
	_tick(6)
	_ok("burnt", _low().is_empty())
	# масло: разбил кувшин, бросил факел — горит, жжёт чудище, потом гаснет
	g.torch.jar(g, (mid.x + 150.0) / 48.0, mid.y / 48.0)
	var jar: Dictionary = g.props[-1]
	h.torch = 2
	h.pos = mid
	g.inp["aim"] = jar["pos"]
	g.torch.throw(g, jar["pos"])
	var foe = Foes.make(g, "calf", jar["pos"] + Vector2(24, 4), 3)
	foe.job["brain"] = func(_g, _e, _dt): pass
	var hp0: int = foe.hp
	_tick(90)
	_ok("jar", jar.get("broken", false) and g.torch.pools.size() == 1 and g.torch.pools[0]["burn"] > 0.0, g.torch.pools)
	_ok("oil_burns", foe.hp < hp0, [hp0, foe.hp])
	h.inv_t = 0.0
	h.hp = h.max_hp
	h.pos = jar["pos"]
	_tick(3)
	_ok("oil_hurts", h.hp < h.max_hp)
	h.pos = mid - Vector2(150, 0)
	_tick(420)
	_ok("oil_out", g.torch.pools.is_empty())
	g.enemies.clear()
	for p in _low(): g.props.erase(p)
	# чудище: с факелом идёт на вора, в темноте тихого теряет, брошенный огонь манит
	for lit in [true, false]:
		g.enemies.clear()
		h.torch = 2 if lit else 0
		h.pos = mid + Vector2(-190, 40)
		h.hp = h.max_hp
		h.inv_t = 99.0
		h.breath = 1.0
		var e = Foes.make(g, "bones", mid + Vector2(140, 0), 1)
		_tick(10)
		h.pos = mid + Vector2(-190, -110)      # перешёл в другой угол
		g.inp["sneak"] = true
		_tick(80)
		_ok("hunts_%s" % lit, e.job.get("blind", false) != lit, [e.job.get("blind"), e.job.get("lost"), g._light_at(h.pos)])
		_ok("state_%s" % lit, (e.state == "chase") == lit, e.state)
		if not lit:
			g.torch._lie(g, mid + Vector2(150, 60), 1.0)
			_tick(20)
			_ok("lure", e.job["seen"].distance_to(mid + Vector2(150, 60)) < 2.0 or e.pos.distance_to(mid + Vector2(150, 60)) < 60.0, [e.job["seen"], e.pos])
	g.inp["sneak"] = false
	# дэв вора чует всегда
	var dev = Foes.make(g, "dev", mid, 3)
	h.torch = 0
	_ok("dev_knows", g.torch.quarry(g, dev, 0.1) == h.pos)
	g.enemies.clear()
	# прятаться с огнём нельзя
	h.torch = 2
	h.cover_t = 1.0
	_tick()
	_ok("cover_out", h.torch == 1)
	h.cover_t = 0.0
	# наверх: факел с вором, ночью его видно дальше
	g.deep.leave(g)
	_ok("keeps", h.torch == 1 and g.torch.pools.is_empty())
	# кадры и фитиль на месте в каждой одежде
	for st in ["hero", "hero_chapan_doppi", "hero_lamellar", "hero_doppi_leather"]:
		for a in ["breathe", "upper_stride", "upper_prowl", "crouch", "smooth_slash", "smooth_stab", "smooth_rush", "smooth_somersault"]:
			for d in ["down", "se", "right", "ne", "up"]:
				var bare: Array = g.Pix.Hero3D.frame(st, d, a, 4)
				var arm: Array = g.Pix.Hero3D.frame(st + "_torch", d, a, 4)
				if arm.is_empty() or arm[0].get_data() == bare[0].get_data() or g.Pix.Hero3D.tip(st + "_torch", d, a, 4) == null:
					_ok("art", false, [st, a, d])
	return "brand ok=%s %s" % [bad.is_empty(), bad]
