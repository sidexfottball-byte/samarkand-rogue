extends RefCounted
# Бег по стене, взбег с сальто и прыжок со стены (walls.gd): всё нажимается как игроком, через inp.
const Walls := preload("res://walls.gd")
const TS := 48.0
static var g
static var bad := []


static func _ok(name: String, good: bool, what = "") -> void:
	if not good:
		bad.append([name, what])


static func _tick(n := 1) -> void:
	for i in n:
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
		for k in ["roll", "throw", "interact"]: g.inp[k] = false


static func _fresh(at: Vector2) -> void:
	var h = g.hero
	g.enemies.clear()
	g.projs.clear()
	for k in ["sneak", "attack", "wall"]: g.inp[k] = false
	g.inp["move"] = Vector2.ZERO
	h.grip = false
	h.roll_t = 0.0
	h.pos = at
	h.kb = Vector2.ZERO
	_tick(2)
	h.breath = 1.0
	h.inv_t = 0.0
	h.hp = h.max_hp


static func _hold(move: Vector2) -> void:
	g.inp["move"] = move
	g.inp["aim"] = g.hero.pos + move * 200.0
	g.inp["throw"] = true
	g.inp["wall"] = true


# бежит и держит кнопку, пока не встал на землю; возвращает путь по стене
static func _run(move: Vector2, most := 200) -> Dictionary:
	var h = g.hero
	var out := {"from": Vector2.INF, "to": h.pos, "anim": "", "high": 0.0, "on": false}
	_hold(move)
	for k in most:
		_tick()
		if Walls.on(h):
			if not out["on"]:
				out["on"] = true
				out["from"] = h.pos
			out["anim"] = Walls.anim(h)
			out["high"] = maxf(out["high"], Walls.height(h))
			out["to"] = h.pos
		elif out["on"]:
			break
	return out


static func run(game) -> String:
	g = game
	bad = []
	g.start_district = 0
	g.city_on = true
	g.dest = "oldgrave"
	g._new_run()
	g.deep.enter(g)
	var h = g.hero
	var b: Rect2i = g.deep.rooms[0]["box"]
	g.props = []
	var lt := Vector2(b.position) * TS
	var rb := Vector2(b.end) * TS
	for y in range(b.position.y - 1, b.end.y + 1):      # двери закладываем: стены сплошные
		for x in range(b.position.x - 1, b.end.x + 1):
			if not b.has_point(Vector2i(x, y)):
				g.lvl.grid[y][x] = 0
	# вдоль каждой стены: север, юг, запад, восток; рука у стены та, что надо
	for q in [["north", Vector2(lt.x + 40, lt.y + 16), Vector2.RIGHT, "wallrun_l"], ["north_back", Vector2(rb.x - 40, lt.y + 16), Vector2.LEFT, "wallrun_l"], ["south", Vector2(lt.x + 40, rb.y - 16), Vector2.RIGHT, "wallrun_r"],
			["west", Vector2(lt.x + 16, rb.y - 40), Vector2.UP, "wallrun_l"], ["east", Vector2(rb.x - 16, lt.y + 40), Vector2.DOWN, "wallrun_l"]]:
		_fresh(q[1])
		var r := _run(q[2])
		var far: float = r["from"].distance_to(r["to"]) if r["on"] else 0.0
		_ok("run_" + q[0], r["on"] and far > 250.0 and far < 340.0, [r, far, h.breath])
		_ok("side_" + q[0], r["anim"] == q[3], r["anim"])
		_ok("feet_" + q[0], r["high"] > 15.0)
		_tick(30)
		_ok("down_" + q[0], h.roll_t <= 0.0 and not g._blocked(h.pos, 12.0) and g.Leaps.lift(h) == 0.0, [h.roll_t, h.pos])
		_ok("once_" + q[0], not Walls.on(h) and not h.grip)
	# кнопка зажата заранее, бежит наискось к стене
	_fresh(Vector2(lt.x + 60, lt.y + 90))
	var slant := _run(Vector2(0.8, -0.6))
	_ok("slant", slant["on"], slant)
	# отпустил — соскочил раньше
	_fresh(Vector2(lt.x + 40, lt.y + 16))
	_hold(Vector2.RIGHT)
	_tick(18)
	_ok("still_on", Walls.on(h))
	g.inp["wall"] = false
	_tick(2)
	_ok("let_go", not Walls.on(h) and h.breath > 0.5, h.breath)
	_tick(30)
	# выдохся: не взбежит; отдышался — взбежит
	_fresh(Vector2(lt.x + 40, lt.y + 16))
	h.breath = 0.0
	_hold(Vector2.RIGHT)
	_tick(10)
	_ok("tired", not Walls.on(h) and h.roll_t <= 0.0)
	# посреди комнаты и стоя — ничего
	_fresh((lt + rb) * 0.5)
	_hold(Vector2.RIGHT)
	_tick(20)
	_ok("open_floor", h.roll_t <= 0.0)
	_fresh(Vector2(lt.x + 100, lt.y + 16))
	_hold(Vector2.ZERO)
	_tick(20)
	_ok("standing", h.roll_t <= 0.0)
	# прямо в стену: взбежал, сальто назад, сел дальше
	_fresh(Vector2(lt.x + 200, lt.y + 60))
	_hold(Vector2.UP)
	var top := 0.0
	var seen := false
	for k in 90:
		_tick()
		seen = seen or h.dodge == "wallup" and h.roll_t > 0.0
		top = maxf(top, g.Leaps.lift(h))
	_ok("up", seen and top > 80.0, [seen, top])
	_ok("up_once", h.roll_t <= 0.0 and h.breath < 0.6, h.breath)
	_fresh(Vector2(lt.x + 200, lt.y + 20))
	_hold(Vector2.UP)
	_tick(3)
	var y0: float = h.pos.y
	for k in 80:
		if h.roll_t <= 0.0: break
		_tick()
	_ok("up_back", h.pos.y - y0 > 150.0, h.pos.y - y0)
	# Пробел на бегу: прочь от стены; дыхание частью вернулось
	_fresh(Vector2(lt.x + 40, lt.y + 16))
	_hold(Vector2.RIGHT)
	_tick(20)
	y0 = h.pos.y
	g.inp["wall"] = false
	g.inp["move"] = Vector2.ZERO
	g.inp["roll"] = true
	_tick()
	_ok("off", h.dodge == "walloff" and h.breath >= 0.5, [h.dodge, h.breath])
	_tick(40)
	_ok("off_far", h.pos.y - y0 > 100.0 and h.roll_t <= 0.0, h.pos.y - y0)
	# со стены на стену: в узком проходе кнопка зажата, по второй стене бежит сам
	var keep := []
	for x in range(b.position.x, b.end.x):
		keep.append(g.lvl.grid[b.position.y + 4][x])
		g.lvl.grid[b.position.y + 4][x] = 0
	_fresh(Vector2(lt.x + 40, lt.y + 16))
	_hold(Vector2.RIGHT)
	_tick(20)
	g.inp["roll"] = true
	var hop := false
	var walls := {}
	for k in 60:
		_tick()
		if Walls.on(h): walls[h.leap["n"]] = true
	_ok("chain", walls.has(Vector2.UP), [walls, h.pos - lt])
	for x in range(b.position.x, b.end.x):
		g.lvl.grid[b.position.y + 4][x] = keep[x - b.position.x]
	# сабля до стены не достаёт, стрела сбивает
	_fresh(Vector2(lt.x + 40, lt.y + 16))
	g.god = false
	_hold(Vector2.RIGHT)
	_tick(15)
	h.inv_t = 0.0
	g._hurt_hero(1, h.pos + Vector2(20, 50))
	_ok("blade_short", h.hp == h.max_hp and Walls.on(h), h.hp)
	g.projs.append({"pos": h.pos + Vector2(30, 40), "vel": Vector2(0, -440), "dmg": 1, "own": "enemy", "kind": "arrow", "life": 1.0})
	_tick(8)
	_ok("arrow", h.hp == h.max_hp - 1 and not Walls.on(h) and h.breath < 0.1, [h.hp, h.breath])
	_tick(40)
	# бочка у стены: поверху, и не застрял в ней; фонарный столб — соскочил
	_fresh(Vector2(lt.x + 40, lt.y + 16))
	g._prop("barrel", b.position.x + 4.0, b.position.y + 0.5, g._circ(16))
	var over := _run(Vector2.RIGHT)
	_ok("over_barrel", over["to"].x > lt.x + 5.0 * TS, over)
	g.props = []
	g._prop("lampstand", b.position.x + 4.0, b.position.y + 0.5, [[Vector2(0, -4), 10.0]])
	_fresh(Vector2(lt.x + 40, lt.y + 16))
	over = _run(Vector2.RIGHT)
	_ok("lamp_stops", over["on"] and over["to"].x < lt.x + 4.0 * TS, over)
	g.props = []
	# нарисуется в каждой одежде
	for st in ["hero", "hero_doppi", "hero_chapan_doppi", "hero_lamellar", "hero_doppi_leather", "hero_torch", "guard"]:
		for a in ["wallrun_l", "wallrun_r", "smooth_wallup", "smooth_walloff"]:
			for d in ["down", "se", "right", "ne", "up"]:
				if g.Pix.Hero3D.frame(st, d, a, 4).is_empty():
					_ok("art", false, [st, a, d])
	return "walls ok=%s %s" % [bad.is_empty(), bad]
