extends RefCounted
# Четырёхрукий рыцарь, хозяин двенадцатого яруса, четвёртый слуга Нигоры (решение автора 29.12). Зовёт deep_foes.gd, картинки: tools/blender/knight.py.
# Спереди щит: удары в него не проходят. Горит у него спина, туда и бить. Разворачивается он не сразу, вот за спину и надо успеть.
#   сабли    серия с двух рук, один взмах обманный: сабля повисает и бьёт позже; последний удар двумя сразу, от него бежит огненная волна
#   било     раскрутил цепь и бросил далеко. Попал в столб — цепь намоталась: пару секунд он не может повернуться, но саблей машет
#   напор    бежит за щитом
#   отпор    седьмой удар в спину подряд не терпит: крутанулся всеми руками и отскочил
# С половины жизни зовёт скелетов и щитоносца (потом голема), бросает щит, как блюдце: пока щит летает, рыцарь открыт со всех сторон.
# И крутится по залу с четырьмя руками в стороны.
const Mob := preload("res://mob3d.gd")
const Pix := preload("res://pix.gd")
const Blaze := preload("res://blaze.gd")
const Spots := preload("res://knight_spots.gd")
const NAME := "Четырёхрукий рыцарь"
const FRONT := 1.75                  # настолько в стороны закрывает щит
const CUT := 0.52                    # замах саблей
const REACH := 158.0
const HALF := 1.05
const HANG := 0.42                   # сколько висит обманная сабля
const SLAM := 0.78                   # замах двумя саблями
const SPIN := 0.95                   # раскручивает било
const FLY := 1180.0
const LONG := 640.0
const TUG := 2.7
const BRACE := 0.6
const RUSH := 0.72
const COIL := 0.55
const MILL := 2.7
const MILL_R := 122.0
const DISC := 540.0
const RAGE := 1.7
const FALL := 1.35
const PATIENT := 7
const ORDER := ["cut", "whirl", "cross", "cut", "brace"]
const WILD := ["cut", "disc", "whirl", "coil", "cross", "brace"]
const EMBER := Color("ffb84a")


static func warm() -> void:
	Mob.warm("knight")


static func setup(e) -> void:
	e.job.merge({"knight": true, "loose": false, "left": 0, "fake": 0, "turn": 1.0, "bag": [], "took": 0, "more": false, "fx": false, "n": 0, "spot": e.pos, "to": e.pos, "disc": {}}, true)


static func _to(e, step: String) -> void:
	e.job["step"] = step
	e.job["t"] = 0.0
	e.job["hit"] = false
	e.job["fx"] = false


static func rage(e) -> bool: return e.job["called"]
static func wind(e) -> float: return CUT * (0.82 if rage(e) else 1.0)
static func slam(e) -> float: return SLAM * (0.85 if rage(e) else 1.0)


# сзади ли вор
static func behind(e, at: Vector2) -> bool:
	return absf(angle_difference(e.face, (at - e.pos).angle())) > FRONT


# можно ли его сейчас ранить
static func open(g, e) -> bool:
	if e.job["step"] in ["mill", "rage", "fall"]:
		return false
	return e.job["loose"] or behind(e, g.hero.pos)


static func think(F, g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	F._watch(g, j, dt)
	if j["step"] == "fall":
		if j["t"] > FALL:
			_burst(g, e)
			F.crumble(g, e)
		return
	_fly(g, e, dt)
	if h.dead:
		return
	var to: Vector2 = h.pos - e.pos
	var mad := rage(e)
	var turn := func(rate: float) -> void:
		e.face = rotate_toward(e.face, to.angle(), rate * dt)
	if not mad and e.hp * 2 < int(j["full"]) and j["step"] in ["walk", "rest", "cut"]:
		_roar(g, e)
	match j["step"]:
		"rage":
			turn.call(3.0)
			if not j["fx"] and j["t"] > RAGE * 0.55:
				j["fx"] = true
				_crowd(F, g, e, ["bones", "bones", "shield"])
			if j["t"] > RAGE:
				_to(e, "walk")
		"walk", "rest":
			turn.call((3.1 if mad else 2.5) if j["step"] == "walk" else 1.15)
			if mad and not j["more"] and e.hp * 4 < int(j["full"]):
				j["more"] = true
				_crowd(F, g, e, ["golem"])
			if to.length() > 86.0:
				F._walk(g, e, to.normalized() * ((150.0 if mad else 118.0) if j["step"] == "walk" else 46.0), dt, true)
			if j["step"] == "rest":
				if j["t"] > (0.85 if mad else 1.15):
					_to(e, "walk")
			elif j["t"] > (0.3 if mad else 0.5):
				_pick(g, e, to)
		"cut":
			var w := wind(e)
			if j["t"] < w * 0.7:
				turn.call(4.2)
				if to.length() > 92.0:
					e.pos = g._slide(e.pos, Vector2.from_angle(e.face) * 235.0 * dt, 13.0)
			if int(j["fake"]) > 0 and int(j["left"]) == int(j["fake"]) and j["t"] > w * 0.62:      # обманка: сабля висит и ведёт вора
				j["held"] = float(j.get("held", 0.0)) + dt
				j["t"] = w * 0.62
				if j["held"] > HANG:
					j["held"] = 0.0
					j["fake"] = 0
			if j["t"] > w and not j["fx"]:
				j["fx"] = true
				swish(g, e)
				_own(g, e, REACH, HALF)
			if j["t"] > w and j["t"] < w + 0.12:
				_cone(F, g, e, to, REACH, HALF)
			if j["t"] > w + 0.2:
				j["left"] = int(j["left"]) - 1
				j["turn"] = -float(j["turn"])
				if int(j["left"]) > 0:
					_to(e, "cut")
				elif to.length() < 330.0 and not behind(e, h.pos):
					_to(e, "cross")
				else:
					_to(e, "rest")
		"cross":
			var w := slam(e)
			if j["t"] < w * 0.6:
				turn.call(3.4)
			if j["t"] > w and not j["fx"]:
				j["fx"] = true
				wave(g, e)
				var at: Vector2 = e.pos + Vector2.from_angle(e.face) * 74.0
				if at.distance_to(h.pos) < 92.0:
					F._bite(g, e, e.pos)
			if j["t"] > w + 0.55:
				_to(e, "rest")
		"whirl":
			if j["t"] < SPIN * 0.74:
				turn.call(5.0)
				j["dir"] = Vector2.from_angle(e.face)
				_away(g, e, to, 210.0, dt)
			if fmod(j["t"], 0.24) < dt:
				g._sfx("whip", e.pos, -6.0)
			if j["t"] > SPIN:
				_to(e, "throw")
				j["spot"] = e.pos + (j["dir"] as Vector2) * 46.0
				g._sfx("chain", e.pos, 2.0)
				g._sfx("whip", e.pos, 2.0)
		"throw":
			_ball(F, g, e, dt)
		"reel":
			j["spot"] = (j["spot"] as Vector2).move_toward(e.pos + Vector2.from_angle(e.face) * 30.0, FLY * 1.1 * dt)
			if (j["spot"] as Vector2).distance_to(e.pos) < 48.0 or j["t"] > 1.2:
				_to(e, "rest" if not j.get("ripped", false) else "walk")
				j["ripped"] = false
		"tug":
			turn.call(0.22)
			_tug(F, g, e, to)
		"brace":
			if j["t"] < BRACE * 0.7:
				turn.call(5.0)
				j["dir"] = Vector2.from_angle(e.face)
				_away(g, e, to, 240.0, dt)
			if j["t"] > BRACE:
				_to(e, "bash")
				g._sfx("roll", e.pos, 3.0)
				g.fx.smear.trail(g, e, "dev_rush", 250.0, j["dir"], RUSH, 50.0)
		"bash":
			var was: Vector2 = e.pos
			var way := 690.0 * dt
			e.pos = g._slide(e.pos, (j["dir"] as Vector2) * way, 13.0)
			e.moving = true
			if fmod(j["t"], 0.09) < dt:
				g.fx.stomp(g, e.pos, j["dir"], true)
			if to.length() < 62.0 and not behind(e, h.pos):
				F._bite(g, e, e.pos)
			if fmod(j["t"], 0.2) < dt:
				_own(g, e, 66.0, PI)
			if j["t"] > RUSH or (e.pos - was).length() < way * 0.35:
				_to(e, "rest")
		"coil":
			turn.call(1.0)
			if j["t"] > float(j.get("coil", COIL)):
				_to(e, "mill")
				g._sfx("sw_heavy", e.pos, 3.0)
		"mill":
			var long: float = j["long"]
			if long < 1.0:
				_away(g, e, to, 440.0, dt)
			else:
				F._walk(g, e, to.normalized() * 168.0, dt, true)
			e.face = wrapf(e.face + 13.0 * dt, -PI, PI)
			_sparks(g, e, dt)
			if fmod(j["t"], 0.24) < dt:
				g._sfx("sw_blade", e.pos, -2.0)
			if fmod(j["t"], 0.7) < dt:
				j["hit"] = false
				_own(g, e, MILL_R, PI)
			if to.length() < MILL_R:
				F._bite(g, e, e.pos)
			if j["t"] > long:
				e.face = to.angle() + (PI * 0.75 if long > 1.0 else 0.0)      # раскрутился, встал боком
				_to(e, "rest")
		"disc":
			turn.call(5.0 if j["t"] < 0.32 else 1.0)
			if j["t"] > 0.42 and not j["loose"]:
				j["loose"] = true
				j["disc"] = {"vel": to.normalized() * DISC, "t": 0.0, "n": 0}
				j["to"] = e.pos + to.normalized() * 44.0
				g._sfx("whip", e.pos, 3.0)
				g._sfx("block", e.pos)
			if j["t"] > 0.7:
				_to(e, "walk")
		_:
			_to(e, "walk")


static func _pick(g, e, to: Vector2) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	var mad := rage(e)
	var see: bool = g._los(e.pos, h.pos)
	for tries in 8:
		if j["bag"].is_empty():
			j["bag"] = (WILD if mad else ORDER).duplicate()
			j["bag"].shuffle()
		var way: String = j["bag"].pop_back()
		if j["loose"] and not way in ["cut", "cross"]:      # щита нет: только сабли
			way = "cut"
		match way:
			"cut":
				if to.length() > 250.0:
					j["bag"].push_front("cut")
					if j["loose"]:
						return
					continue
				j["left"] = 3 if mad else 2
				j["fake"] = randi_range(1, int(j["left"]) - 1) if randf() < 0.55 else 0      # первый взмах всегда честный
				j["turn"] = 1.0 if randf() < 0.5 else -1.0
			"cross":
				if to.length() < 70.0 or to.length() > 420.0 or behind(e, h.pos):
					continue
			"whirl":
				if to.length() < 50.0 or not see:
					continue
				g._sfx("chain", e.pos)
			"brace":
				if to.length() < 50.0 or not see:
					continue
				g._sfx("dev_draw", e.pos)
			"coil":
				if to.length() > 420.0:
					continue
				j["long"] = MILL
				j["coil"] = COIL
			"disc":
				if to.length() < 40.0 or not see:
					continue
		_to(e, way)
		return


# пятится, чтобы было где размахнуться
static func _away(g, e, to: Vector2, speed: float, dt: float) -> void:
	if to.length() < 260.0:
		e.pos = g._slide(e.pos, -to.normalized() * speed * dt, 13.0)
		e.moving = true


# своих не жалеет: кто попал под руку, тому тоже досталось. Этим можно пользоваться
static func _own(g, e, far: float, half: float) -> void:
	for x in g.enemies.duplicate():
		var d: Vector2 = x.pos - e.pos
		if x == e or x.dead or x.gone or d.length() > far or absf(angle_difference(e.face, d.angle())) > half:
			continue
		x.kb = d.normalized() * 420.0
		x.flash = 0.18
		if x.job.get("kind", "") in ["golem", "mimic"] or x.job.get("step", "") == "bones":
			continue
		x.hp -= 3
		g._sfx("bone_fall" if x.job.get("kind", "") == "bones" else "block", x.pos, -4.0)
		if x.hp <= 0:
			g._kill_enemy(x, false)


static func _cone(F, g, e, to: Vector2, far: float, half: float) -> void:
	if to.length() < 34.0 or to.length() < far and absf(angle_difference(e.face, to.angle())) < half:
		F._bite(g, e, e.pos)


static func swish(g, e) -> void:
	g._sfx("sw_blade", e.pos, 1.0)
	g._sfx("fire_hit", e.pos, -8.0)
	var s: float = float(e.job["turn"])
	g.fx.smear.swing(g, e, "knight", REACH, e.face, HALF * 2.0, s, 0.24, 46.0)
	for k in 9:
		var a: float = e.face + s * lerpf(-HALF, HALF, k / 8.0)
		Blaze.add(e.pos + Vector2.from_angle(a) * randf_range(96.0, 142.0), 34.0, Vector2.from_angle(a + s * 1.2) * 90.0, 0.4, 0.5, 50.0)


# обе сабли в пол: огненная волна бежит вперёд, во второй половине боя их три
static func wave(g, e) -> void:
	var at: Vector2 = e.pos + Vector2.from_angle(e.face) * 74.0
	g._sfx("slam", e.pos, 1.0)
	g._sfx("blast", e.pos)
	g.fx.slam(g, at, true, 12)
	g.fx.mark(g, "scorch", at, Color.WHITE, 34.0)
	g._flash(at, 260.0, 1.0, 0.35, Color(1.0, 0.7, 0.36))
	g.shake = maxf(g.shake, 0.55)
	Blaze.burst(at, 12, 190.0, 1.1)
	for turn: float in ([-0.85, 0.0, 0.85] if rage(e) else [0.0]):
		for k in 15:
			var d := Vector2.from_angle(e.face + turn + lerpf(-0.36, 0.36, k / 14.0))
			for deep in 2:
				Blaze.add(e.pos + d * (92.0 - 22.0 * deep), 7.0, d * ((470.0 - 34.0 * deep) * randf_range(0.9, 1.06)), randf_range(1.3, 1.9), randf_range(0.95, 1.3) * (1.0 if deep == 0 else 0.8), 12.0, true)


# било летит: задело вора — дёрнуло к рыцарю; нашло столб — намоталось
static func _ball(F, g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var d: Vector2 = j["dir"]
	for part in 2:
		var at: Vector2 = j["spot"] + d * FLY * dt * 0.5
		j["spot"] = at
		for p in g.props:
			if p["name"] == "pillar" and not p.get("gone", false) and (p["pos"] + Vector2(0, -6)).distance_to(at) < 52.0 and p["pos"].distance_to(e.pos) > 105.0:
				j["spot"] = p["pos"] + Vector2(0, 2)
				j["n"] = 0
				_to(e, "tug")
				wrapped(g, e)
				return
		if not j["hit"] and at.distance_to(g.hero.pos) < 34.0 and not g._rolled_away() and g.hero.inv_t <= 0.0:
			F._bite(g, e, at)
			g.hero.kb = (e.pos - g.hero.pos).normalized() * 620.0
			_to(e, "reel")
			return
		if g._blocked(at, 6.0) or at.distance_to(e.pos) > LONG:
			if g._blocked(at, 6.0):
				g._sfx("clash", at, 0.0)
				g.fx.stones(at, 6, g.fx.ground(g, at), 0.7, -d, 4.0)
				g.shake = maxf(g.shake, 0.3)
			_to(e, "reel")
			return


static func wrapped(g, e) -> void:
	var at: Vector2 = e.job["spot"]
	g._sfx("chain", at, 4.0)
	g._sfx("clash", at, 2.0)
	g.fx.stones(at + Vector2(0, -30), 10, Color("d8c8a0"), 0.9, Vector2.ZERO, 5.0)
	g.juice.star(at + Vector2(0, -34), 44.0, Color("cfe0f4"))
	g.shake = maxf(g.shake, 0.45)
	g._float("Цепь намоталась!", at + Vector2(-70, -110), Color("ffe08a"))


# привязан: повернуться не может, но свободной саблей рубит перед собой. Потом рвёт — и столба нет
static func _tug(F, g, e, to: Vector2) -> void:
	var j: Dictionary = e.job
	var beat := fmod(j["t"], 0.9)
	if int(j["t"] / 0.9) != int(j["n"]):
		j["n"] = int(j["t"] / 0.9)
		j["hit"] = false
		j["fx"] = false
	if beat > 0.5 and not j["fx"] and j["t"] < TUG - 0.3:
		j["fx"] = true
		j["turn"] = 1.0
		swish(g, e)
	if beat > 0.5 and beat < 0.62:
		_cone(F, g, e, to, REACH, HALF)
	if j["t"] > TUG:
		rip(g, e)
		j["ripped"] = true
		_to(e, "reel")


static func rip(g, e) -> void:
	var at: Vector2 = e.job["spot"]
	for p in g.props:
		if p["name"] == "pillar" and p["pos"].distance_to(at) < 30.0:
			p["cols"] = []
			p["gone"] = true
			p["los"] = false
			g.fx.pillar(g, p["pos"])
	g.props = g.props.filter(func(p): return not (p["name"] == "pillar" and p.get("gone", false)))
	g._sfx("crash", at)
	g._sfx("chain", at, 3.0)
	g.shake = maxf(g.shake, 0.6)


# щит летает по залу, отскакивает от стен и столбов и возвращается в руку
static func _fly(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	if not j["loose"] or j["disc"].is_empty():
		return
	var d: Dictionary = j["disc"]
	d["t"] += dt
	var at: Vector2 = j["to"]
	var home: bool = d["t"] > 4.4 or int(d["n"]) >= 7
	if home:
		d["vel"] = (e.pos - at).normalized() * DISC * 1.15
		at += d["vel"] * dt
		if at.distance_to(e.pos) < 40.0:
			j["loose"] = false
			j["disc"] = {}
			g._sfx("block", e.pos, 2.0)
			return
	else:
		var v: Vector2 = d["vel"]
		var next: Vector2 = at + v * dt
		if g._blocked(next, 14.0) or g._prop_pen(next, 14.0) > 0.0:
			var x: bool = g._blocked(at + Vector2(v.x * dt, 0), 14.0) or g._prop_pen(at + Vector2(v.x * dt, 0), 14.0) > 0.0
			var y: bool = g._blocked(at + Vector2(0, v.y * dt), 14.0) or g._prop_pen(at + Vector2(0, v.y * dt), 14.0) > 0.0
			v = Vector2(-v.x if x or not y else v.x, -v.y if y or not x else v.y)
			var on: Vector2 = (g.hero.pos - at).normalized() * DISC
			if on.dot(v) > 0.0:                    # отскочил и чуть довернул на вора
				v = v.slerp(on, 0.35)
			d["vel"] = v
			d["n"] = int(d["n"]) + 1
			g._sfx("clash", at)
			g.juice.sparks(at + Vector2(0, -16), v.angle(), 8, Color("ffd9a0"))
			g.shake = maxf(g.shake, 0.18)
		else:
			at = next
	j["to"] = at
	if fmod(float(d["t"]), 0.04) < dt:
		Blaze.add(at, 14.0, -(d["vel"] as Vector2) * 0.1, 0.35, 0.4, 20.0)
	if at.distance_to(g.hero.pos) < 32.0 and not g._rolled_away() and g.hero.inv_t <= 0.0 and not g.hero.dead and g.Leaps.lift(g.hero) < 14.0:
		g._hurt_hero(1, at)


static func _sparks(g, e, dt: float) -> void:
	if fmod(e.job["t"], 0.035) < dt:
		for s: float in [1.0, -1.0]:
			var a: float = -float(e.job["t"]) * TAU * 2.0
			var d := Vector2(cos(a), sin(a) * 0.7) * s
			Blaze.add(e.pos + d * 104.0, 44.0, d.orthogonal() * 130.0, 0.36, 0.55, 26.0)
		if fmod(e.job["t"], 0.21) < dt:
			g.fx.puff(e.pos + Vector2(g.fx.r(-40, 40), g.fx.r(-10, 20)), Vector2(0, -20), 0.5, Color(g.fx._dusty(g, e.pos), 0.6), false)


static func _roar(g, e) -> void:
	e.job["called"] = true
	e.job["bag"] = []
	_to(e, "rage")
	g._sfx("roar", e.pos, 2.0)
	g._float("Пал один. Встаньте все!", e.pos + Vector2(-100, -210), Color("ff9a6a"))
	g.fx.roar(g, e.pos)
	g.shake = 0.8
	Blaze.burst(e.pos, 18, 230.0, 1.2)


static func _crowd(F, g, e, who: Array) -> void:
	g._sfx("golem_slam", e.pos)
	g.shake = maxf(g.shake, 0.5)
	Blaze.column(e.pos, 14)
	for r in g.deep.rooms:
		if r["kind"] == "boss":
			for k in who.size():
				var at: Vector2 = e.pos + [Vector2(-150, 40), Vector2(150, 40), Vector2(0, 150)][k]
				if g._blocked(at, 20.0) or g._prop_pen(at, 18.0) > 0.0 or not g.lvl.los(e.pos, at):
					at = e.pos + Vector2(0, 30)
				if g._blocked(at, 16.0):
					at = e.pos
				var x = F.make(g, who[k], at, int(e.job["lv"]))
				x.job["called"] = true
				r["foes"].append(x)
				g.fx.arrive(g, who[k], at)


# ---------- его бьют ----------

static func ward(g, e) -> bool:
	var j: Dictionary = e.job
	if j["step"] in ["rage", "fall"]:
		return true
	if not open(g, e):
		var a: float = (g.hero.pos - e.pos).angle()
		e.flash = 0.06
		g._sfx("block", e.pos)
		g._clash(e.pos + Vector2.from_angle(a) * 34.0 + Vector2(0, -52), a)
		if g.time > float(j.get("said", 0.0)):
			j["said"] = g.time + 0.8
			g._float("Щит!" if j["step"] != "mill" else "Не подойти!", e.pos + Vector2(-20, -190), Color("cfe8ff"))
		if e.pos.distance_to(g.hero.pos) < 170.0:
			g.hero.kb = Vector2.from_angle(a) * 190.0
		return true
	if behind(e, g.hero.pos):
		Blaze.add(e.pos, 62.0, Vector2.from_angle(e.face + PI) * 90.0, 0.4, 0.8, 60.0)
	if g.time > float(j.get("took_at", 0.0)) + 2.2:
		j["took"] = 0
	j["took_at"] = g.time
	j["took"] = int(j["took"]) + 1
	if int(j["took"]) >= PATIENT and j["step"] in ["walk", "rest"] and not g.net.there:      # надоело: крутанулся
		j["took"] = 0
		j["long"] = 0.42
		j["coil"] = 0.4
		_to(e, "coil")
		g._sfx("dev_draw", e.pos)
	return false


static func end(_F, g, e) -> void:
	e.hp = 1
	if e.job["step"] == "fall":
		return
	_to(e, "fall")
	e.job["loose"] = false
	e.job["disc"] = {}
	e.kb = Vector2.ZERO
	g._sfx("golem_fall", e.pos)
	g._sfx("chain", e.pos, 2.0)
	g.shake = 0.7


# латы рассыпались, жар вышел
static func _burst(g, e) -> void:
	Blaze.burst(e.pos, 30, 320.0, 1.5)
	Blaze.column(e.pos, 24)
	g.fx.stones(e.pos + Vector2(0, -40), 20, Color("8a94ac"), 1.1, Vector2.ZERO, 6.0)
	g._flash(e.pos, 360.0, 1.2, 0.6, Color(1.0, 0.72, 0.4))
	g._sfx("blast", e.pos, 2.0)
	for x in g.enemies:                  # кого поднял он, те рассыпаются вместе с ним
		if x.job.get("kind", "") == "bones" and not x.dead:
			x.hp = 0
			g.deep.Foes.crumble(g, x)


# у друга по сети: думает не он, но огонь и дуги видны и обжигают
static func puppet(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	if j.get("was", "") != j["step"] or float(j["t"]) < float(j.get("was_t", 0.0)) - 0.2:
		j["fx"] = false
		if j["step"] == "tug" and j.get("was", "") == "throw":
			wrapped(g, e)
		if j["step"] == "reel" and j.get("was", "") == "tug":
			rip(g, e)
	j["was"] = j["step"]
	j["was_t"] = j["t"]
	match j["step"]:
		"cut":
			if j["t"] > wind(e) and not j["fx"]:
				j["fx"] = true
				swish(g, e)
		"cross":
			if j["t"] > slam(e) and not j["fx"]:
				j["fx"] = true
				wave(g, e)
		"mill": _sparks(g, e, dt)


static func close(g) -> Array:
	for e in g.enemies:
		if e.job.has("knight") and not e.dead and (e.job["step"] == "rage" and e.job["t"] < RAGE - 0.2 or e.job["step"] == "fall") and e.pos.distance_to(g.hero.pos) < 620.0:
			return [e.pos + Vector2(0, -76), 1.4]
	return []


# ---------- рисование ----------

static func pose(e) -> Array:
	var j: Dictionary = e.job
	var t: float = j["t"]
	var o := "o" if j["loose"] else ""
	match j["step"]:
		"rage": return ["roar", int(t / RAGE * 11.9), false]
		"fall": return ["fall", int(t / FALL * 10.5), false]
		"cut":
			var w := wind(e)
			var arm := ("cutr" if float(j["turn"]) > 0.0 else "cutl") + o
			return [arm, mini(3, int(t / w * 5.0)) if t < w else 4 + int((t - w) / 0.2 * 2.9), false]
		"cross":
			var w := slam(e)
			return ["cross" + o, mini(4, int(t / w * 5.0)) if t < w else 5 + int((t - w) / 0.55 * 4.9), false]
		"whirl": return ["whirl", int(t * (12.0 + 14.0 * t)), true]
		"throw", "reel": return ["throw", int(t * 14.0) if j["step"] == "throw" else 2, false]
		"tug":
			var beat := fmod(t, 0.9)
			if beat < 0.12 or t > TUG - 0.3:
				return ["tug", int(t * 14.0), true]
			return ["tugcut", mini(3, int((beat - 0.12) / 0.38 * 5.0)) if beat < 0.5 else 4 + int((beat - 0.5) / 0.4 * 3.9), false]
		"brace": return ["bash", int(t * 7.0), true]
		"bash": return ["bash", int(t * 18.0), true]
		"coil": return ["whirl" if o == "" else "cutr" + o, int(t * 20.0) if o == "" else 3, o == ""]
		"mill": return ["mill", int(t * 26.0), true]
		"disc": return ["disc", int(t / 0.6 * 5.9), false]
	if e.moving:
		return ["walk" + o, int(e.t * 12.0), true]
	return ["idle" if o == "" else "walk" + o, int(e.t * 9.0) if o == "" else 0, true]


static func look(e) -> Vector2:
	return Vector2.DOWN if e.job["step"] == "mill" else Vector2.from_angle(e.face)


static func grip(e) -> Vector2:
	var p := pose(e)
	if not Spots.AT.has(p[0]):
		return e.pos + Vector2(0, -60)
	var side: Array = Pix.Thief.facing(look(e))
	var row: Array = Spots.AT[p[0]][side[0]]
	var q: Array = row[posmod(p[1], row.size()) if p[2] else clampi(p[1], 0, row.size() - 1)]
	var size: Array = Mob.SIZE["knight"]
	return e.pos + Vector2((float(q[0]) - size[0] * 0.5) * (-1.0 if side[1] else 1.0), float(q[1]) - (size[1] - size[2] + 4))


static func draw(g, e, at: Vector2, tint: Color) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	if rage(e) and e.flash <= 0.0 and j["step"] != "fall":
		var hot: float = 0.08 * sin(g.time * 9.0)
		tint = Color(1.20 + hot, 1.0, 0.92)
	if j["step"] in ["brace", "rage"]:
		at.x += roundf(sin(g.time * 50.0) * 1.5)
	Pix.shadow(c, e.pos + Vector2(0, -3), 44.0, 0.5)
	# вор у него за спиной и ниже ростом: рыцарь просвечивает, иначе вора не видно
	var off: Vector2 = g.hero.pos - e.pos
	var hid: bool = off.y < 4.0 and off.y > -120.0 and absf(off.x) < 62.0
	j["glass"] = move_toward(float(j.get("glass", 0.0)), 1.0 if hid else 0.0, 0.08)
	tint.a = 1.0 - 0.52 * float(j["glass"])
	var p := pose(e)
	var out: bool = j["step"] in ["throw", "reel", "tug"]
	var far: bool = out and (j["spot"] as Vector2).y < e.pos.y
	if far:
		_chain(g, c, e)
	Mob.draw(c, "knight", p[0], p[1], at, look(e), tint, p[2])
	if out and not far:
		_chain(g, c, e)
	if j["loose"] and j["step"] != "fall":
		Pix.shadow(c, (j["to"] as Vector2) + Vector2(0, 6), 20.0, 0.4)
		Mob.draw(c, "knight", "plate", int(g.time * 24.0), (j["to"] as Vector2) + Vector2(0, -8), Vector2.DOWN, Color.WHITE)


# звенья от кисти до била: в полёте прямо, при возврате провисают
static func _chain(g, c: CanvasItem, e) -> void:
	var j: Dictionary = e.job
	var from := grip(e)
	var spot: Vector2 = j["spot"]
	var tug: bool = j["step"] == "tug"
	var to := spot + Vector2(0, -26.0 if tug else -20.0)
	if tug:
		to.x += sin(g.time * 40.0) * 1.0
	var n := maxi(2, int(from.distance_to(to) / 11.0))
	var sag := 26.0 if j["step"] == "reel" else (0.0 if tug else 7.0)
	for k in n:
		var u := (k + 0.5) / n
		var q := (from.lerp(to, u) + Vector2(0, sin(PI * u) * sag)).round()
		var dir := (to - from).angle()
		c.draw_set_transform(q, dir, Vector2.ONE)
		if k % 2 == 0:
			c.draw_rect(Rect2(-7, -4, 14, 8), Color("171a28"))
			c.draw_rect(Rect2(-5, -2, 10, 4), Color("8b96b0"))
			c.draw_rect(Rect2(-2, -1, 4, 2), Color("171a28"))
		else:
			c.draw_rect(Rect2(-6, -2, 12, 5), Color("171a28"))
			c.draw_rect(Rect2(-5, -1, 10, 2), Color("c4cee0"))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if tug:                              # два витка вокруг столба
		for k in 2:
			for s in 5:
				var x := -20.0 + s * 10.0
				var q := spot + Vector2(x, -24.0 - 11.0 * k + 5.0 * cos(x / 20.0 * 1.4))
				c.draw_rect(Rect2(q - Vector2(6, 4), Vector2(12, 8)), Color("171a28"))
				c.draw_rect(Rect2(q - Vector2(4, 2), Vector2(8, 4)), Color("8b96b0") if (s + k) % 2 else Color("c4cee0"))
		Mob.draw(c, "knight", "bola", int(g.time * 3.0) % 2, spot + Vector2(22, -6), Vector2.DOWN, Color.WHITE)
		return
	Pix.shadow(c, spot, 12.0, 0.35)
	Mob.draw(c, "knight", "bola", int(g.time * 22.0), spot + Vector2(0, -6), Vector2.DOWN, Color.WHITE)


static func low(g, e) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	var red := Color(1.0, 0.22, 0.12, 0.40)
	var pale := Color(1.0, 0.24, 0.14, 0.20)
	var rim := Color("ff8a5a")
	var t: float = j["t"]
	var cone := func(u: float) -> void:
		for part in 2:
			var pts := PackedVector2Array([e.pos])
			for k in 13:
				pts.append(e.pos + Vector2.from_angle(e.face - HALF + k * HALF * 2.0 / 12.0) * REACH * (1.0 if part == 0 else clampf(u, 0.12, 1.0)))
			c.draw_colored_polygon(pts, pale if part == 0 else red)
	var line := func(long: float, half: float, u: float) -> void:
		var d: Vector2 = j["dir"]
		var n := d.orthogonal() * half
		var far: Vector2 = e.pos + d * long * clampf(u, 0.15, 1.0)
		c.draw_colored_polygon(PackedVector2Array([e.pos + n, e.pos - n, far - n, far + n]), red)
		c.draw_line(e.pos + n, far + n, rim, 3.0)
		c.draw_line(e.pos - n, far - n, rim, 3.0)
	match j["step"]:
		"cut":
			if t < wind(e) and not (int(j["fake"]) > 0 and int(j["left"]) == int(j["fake"])):
				cone.call(t / wind(e))
		"tug":
			var beat := fmod(t, 0.9)
			if beat < 0.5 and t < TUG - 0.3:
				cone.call(beat / 0.5)
		"cross":
			if t < slam(e):
				var at: Vector2 = e.pos + Vector2.from_angle(e.face) * 74.0
				c.draw_circle(at, 86.0, pale)
				c.draw_circle(at, 86.0 * t / slam(e), red)
				c.draw_arc(at, 86.0, 0.0, TAU, 36, rim, 3.0)
				for turn: float in ([-0.85, 0.0, 0.85] if rage(e) else [0.0]):
					for k in 3:                  # куда побежит огонь
						var d := Vector2.from_angle(e.face + turn)
						var q: Vector2 = e.pos + d * (190.0 + 34.0 * k)
						var w := d.orthogonal() * 16.0
						c.draw_polyline(PackedVector2Array([q - w - d * 12.0, q, q + w - d * 12.0]), Color(1.0, 0.6, 0.25, clampf(t / slam(e) * 1.6 - k * 0.3, 0.0, 0.85)), 5.0)
		"whirl": line.call(LONG, 24.0, t / SPIN * 1.4)
		"brace": line.call(500.0, 42.0, t / BRACE * 1.3)
		"coil":
			c.draw_circle(e.pos, MILL_R, pale)
			c.draw_circle(e.pos, MILL_R * clampf(t / float(j.get("coil", COIL)), 0.0, 1.0), red)
			c.draw_arc(e.pos, MILL_R, 0.0, TAU, 40, rim, 3.0)
		"mill":
			c.draw_circle(e.pos, MILL_R, Color(1.0, 0.3, 0.12, 0.16))
			c.draw_arc(e.pos, MILL_R, 0.0, TAU, 40, Color(rim, 0.6), 3.0)
	if j["loose"]:
		c.draw_arc(j["to"], 26.0, 0.0, TAU, 24, Color(rim, 0.55), 3.0)


static func lights(g, e, out: Array) -> void:
	var at: Vector2 = e.pos - g.cam_view
	var k: float = 0.0 if e.job["step"] == "fall" and e.job["t"] > 0.9 else 1.0 + 0.07 * sin(g.time * 11.0)
	out.append([Vector4(at.x, at.y - 70.0, 300.0 if rage(e) else 250.0, 0.95 * k), Color(1.0, 0.66, 0.34, 0.0)])
