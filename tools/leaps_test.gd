extends RefCounted
# Ловкость вора (leaps.gd): каждое движение нажимается как игроком, через inp.
const Leaps := preload("res://leaps.gd")
static var g
static var bad := []


static func _ok(name: String, good: bool, what = "") -> void:
	if not good:
		bad.append([name, what])


static func _tick(n := 1) -> void:
	for i in n:
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
		g.inp["roll"] = false
		g.inp["left_click"] = false


static func _press(move: Vector2, sneak := false) -> void:
	g.inp["move"] = move
	g.inp["sneak"] = sneak
	g.inp["aim"] = g.hero.pos + (move if move != Vector2.ZERO else Vector2.RIGHT) * 200.0
	g.inp["roll"] = true
	_tick()


static func _fresh(at: Vector2) -> void:
	var h = g.hero
	g.enemies.clear()
	g.inp["move"] = Vector2.ZERO
	g.inp["sneak"] = false
	g.inp["attack"] = false
	h.pos = at
	h.kb = Vector2.ZERO
	h.breath = 1.0
	h.roll_t = 0.0
	h.roll_cd = 0.0
	h.after_t = 0.0
	h.atk_t = 0.0
	h.atk_cd = 0.0
	h.inv_t = 0.0
	h.hp = h.max_hp
	h.eager = 0.0


static func _foe(kind: String, at: Vector2):
	var e = g.Enemy.new()
	e.type = kind
	e.pos = at
	e.hp = 5
	e.face = PI
	e.state = "chase"
	e.alert = 1.0
	e.wid = "spear"
	g.enemies.append(e)
	return e


# чистая площадка: место, вокруг которого пол и нет вещей
static func _yard(w := 6, hh := 3) -> Vector2:
	for y in range(hh, g.lvl.H - hh):
		for x in range(w, g.lvl.W - w):
			var good := true
			for dy in range(-hh, hh + 1):
				for dx in range(-w, w + 1):
					if not g.lvl.is_floor(x + dx, y + dy) or g.lvl.in_arik(g.lvl.center_of(Vector2i(x + dx, y + dy))):
						good = false
						break
				if not good: break
			if good: return g.lvl.center_of(Vector2i(x, y))
	return Vector2.ZERO


static func run(game) -> String:
	g = game
	bad = []
	g.start_district = 0
	g.dest = "bazaar"
	g._new_run()
	g.traps.clear()
	var h = g.hero
	h.weapon = null
	g.props = g.props.filter(func(p): return p["cols"].is_empty())
	var mid := _yard()
	_ok("yard", mid != Vector2.ZERO)
	# шаг: ноги идут всегда, когда вор сдвинулся, с любой скоростью; на пинке стоит
	for sneak in [false, true]:
		for dir in [Vector2.RIGHT, Vector2.UP, Vector2(-1, 1), Vector2(1, -1)]:
			_fresh(mid)
			g.inp["move"] = dir
			g.inp["sneak"] = sneak
			for k in 20:
				var was: Vector2 = h.pos
				var gait: float = h.gait
				_tick()
				if h.pos != was and (h.gait == gait or not h.moving or h.step_dir.is_zero_approx()):
					_ok("glide", false, [dir, sneak, k])
	_fresh(mid)
	g.inp["move"] = Vector2.RIGHT
	g.inp["kick"] = true
	_tick()
	g.inp["kick"] = false
	var at: Vector2 = h.pos
	_tick(16)
	_ok("kick_stands", h.pos.distance_to(at) < 20.0, h.pos - at)
	_tick(30)
	# перекат бесплатный
	_fresh(mid)
	_press(Vector2.RIGHT)
	_ok("roll", h.dodge == "tumble" and h.roll_t > 0.0 and h.breath == 1.0, [h.dodge, h.breath])
	_tick(6)
	# рывок: второй Пробел, с поворотом; неуязвимость кончается, дыхание потрачено
	at = h.pos
	_press(Vector2.UP)
	_ok("dash", h.dodge == "rush" and h.breath < 0.1 and h.inv_t < 0.06, [h.dodge, h.breath, h.inv_t])
	_tick(16)
	_ok("dash_far", at.y - h.pos.y > 150.0 and absf(at.x - h.pos.x) < 4.0, h.pos - at)
	# без дыхания — снова только перекат, второй раз не рвануть
	_tick(24)
	_press(Vector2.LEFT)
	_tick(6)
	_press(Vector2.LEFT)
	_ok("tired", h.dodge == "tumble", h.dodge)
	_tick(200)
	_ok("rested", h.breath >= 1.0, h.breath)
	# тихий рывок короче
	_fresh(mid)
	_press(Vector2.RIGHT, true)
	_tick(6)
	at = h.pos
	_press(Vector2.RIGHT, true)
	_tick(16)
	_ok("dash_soft", h.pos.x - at.x < 145.0 and h.pos.x - at.x > 90.0, h.pos - at)
	# рывок в стену: за неё не попасть
	var wall := _wall_spot()
	_fresh(wall)
	h.roll_dir = Vector2.UP
	h.after_t = 0.1
	_press(Vector2.UP)
	_tick(16)
	_ok("dash_wall", h.dodge == "rush" and h.pos.y > wall.y - 30.0 and not g._blocked(h.pos, 13.0), h.pos - wall)
	# сальто: через стражника, за спину, он не сразу находит вора; потом знает
	_fresh(mid)
	var e = _foe("shield", mid + Vector2(70, 0))
	_press(Vector2.RIGHT)
	_ok("flip", h.dodge == "somersault" and h.breath < 0.1, h.dodge)
	var top := 0.0
	for k in 32:
		_tick()
		top = maxf(top, Leaps.lift(h))
	_ok("flip_over", h.pos.x > e.pos.x + 30.0 and top > 60.0 and h.hp == h.max_hp, [h.pos - e.pos, top])
	_ok("flip_lost", absf(angle_difference(e.face, PI)) < 0.3, e.face)
	_ok("flip_behind", not g._shield_blocks(e, Vector2.LEFT))
	_tick(50)
	_ok("finds_again", absf(angle_difference(e.face, (h.pos - e.pos).angle())) < 1.2, e.face)
	h.breath = 1.0
	h.roll_cd = 0.0
	h.atk_t = 0.0
	h.hp = h.max_hp
	e.pos = h.pos + Vector2(-70, 0)
	e.face = 0.0
	_press(Vector2.LEFT)
	_ok("flip_twice", h.dodge == "somersault" and e.over_t < Leaps.FOOLED - Leaps.LOST, e.over_t)
	_tick(40)
	# великана не перепрыгнуть, мирного тоже
	_fresh(mid)
	e = _foe("guard", mid + Vector2(70, 0))
	e.job["big"] = true
	_press(Vector2.RIGHT)
	_ok("big", h.dodge != "somersault", h.dodge)
	_fresh(mid)
	e = _foe("citizen", mid + Vector2(70, 0))
	_press(Vector2.RIGHT)
	_ok("citizen", h.dodge != "somersault", h.dodge)
	# враг у стены: сесть негде, выходит перекат
	_fresh(wall + Vector2(0, 60))
	e = _foe("guard", wall + Vector2(0, 2))
	_press(Vector2.UP)
	_ok("no_room", h.dodge == "tumble", h.dodge)
	_tick(30)
	# через ящик можно, через столб и дверь нельзя
	for q in [["crate", true], ["pillar", false], ["door", false]]:
		_fresh(mid)
		var p: Dictionary = g._prop(q[0], mid.x / 48.0 - g.build_off.x + 0.9, mid.y / 48.0 - g.build_off.y, g._circ(20))
		_press(Vector2.RIGHT)
		_ok("over_" + q[0], (h.dodge == "somersault") == q[1], h.dodge)
		_tick(36)
		_ok("side_" + q[0], (h.pos.x > p["pos"].x + 20.0) == q[1], h.pos - p["pos"])
		g.props.erase(p)
	# прыжок от стены: назад, через преследователя
	_fresh(wall)
	e = _foe("guard", wall + Vector2(0, 80))
	_press(Vector2.UP)
	_ok("wall", h.dodge == "wallflip", h.dodge)
	_tick(40)
	_ok("wall_far", h.pos.y > e.pos.y + 20.0 or h.pos.y > wall.y + 140.0, h.pos - wall)
	# вдоль стены — обычный перекат
	_fresh(wall)
	_press(Vector2(1, -1).normalized())
	_ok("along", h.dodge == "tumble", h.dodge)
	_tick(30)
	# стрела попадает в рывок, но не в перекат и сальто
	for q in ["tumble", "rush", "somersault"]:
		_fresh(mid)
		if q == "somersault": _foe("guard", mid + Vector2(70, 0))
		_press(Vector2.RIGHT)
		if q == "rush":
			_tick(6)
			_press(Vector2.RIGHT)
		_tick(4)
		g.projs = [{"pos": h.pos + Vector2(0, -22), "vel": Vector2(1, 0), "dmg": 1, "own": "foe", "kind": "arrow", "life": 1.0}]
		g._update_projs(0.001)
		_ok("arrow_" + q, (h.hp < h.max_hp) == (q == "rush"), [h.dodge, h.hp])
		g.projs = []
		_tick(40)
	# щелчок на лету бьёт после посадки
	_fresh(mid)
	g.kit = "sabre"
	g.kits_own = ["sabre"]
	_foe("guard", mid + Vector2(70, 0))
	_press(Vector2.RIGHT)
	_tick(20)
	g.inp["left_click"] = true
	_tick()
	var swung := false
	for k in 24:
		_tick()
		swung = swung or h.atk_t > 0.0
	_ok("eager", swung)
	# с крыши: громко и тихо
	for quiet in [false, true]:
		_fresh(mid)
		Leaps.drop(g, quiet)
		_ok("drop_high", Leaps.lift(h) > 100.0 and h.breath == 1.0)
		_tick(34)
		_ok("drop_down", h.roll_t <= 0.0 and Leaps.lift(h) == 0.0)
	# все кадры на месте, одежда и форма стражника тоже
	for style in ["hero", "hero_chapan_doppi", "guard"]:
		for m in ["tumble", "rush", "somersault", "wallflip", "landing"]:
			for d in ["down", "se", "right", "ne", "up"]:
				if g.Pix.Hero3D.frame(style, d, "smooth_" + m, 12).is_empty():
					_ok("art", false, [style, m, d])
	return "leaps ok=%s %s" % [bad.is_empty(), bad]


# пол, над которым стена, а ниже свободно
static func _wall_spot() -> Vector2:
	for y in range(2, g.lvl.H - 8):
		for x in range(3, g.lvl.W - 3):
			var good := true
			for dx in range(-2, 3):
				if g.lvl.is_floor(x + dx, y - 1): good = false
				for dy in range(0, 7):
					if not g.lvl.is_floor(x + dx, y + dy): good = false
			if good:
				return g.lvl.center_of(Vector2i(x, y)) + Vector2(0, -8)
	return Vector2.ZERO
