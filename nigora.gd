extends RefCounted
# Нигора в истинном облике, последняя хозяйка подземелья, пятнадцатый ярус. Решения автора 27.12 и 29.12: летающий демон, колдунья и кукловод, три части боя.
# Зовёт deep_foes.gd, картинки: tools/blender/demon.py, точки на них: nigora_spots.gd.
# Она всегда в воздухе и не замирает ни на миг. Сколько от неё осталось (wide):
#   4, 3   крылья. Пике, камни, алые иглы, хватка чар. Увернулся от пике — она проносится низко: E, схватить за хвост.
#          Летит с вором по залу: W — лезть, на вираже замри, от стены уводи A или D. Долез — режь крыло (ЛКМ три раза).
#   2      кукловод. Висит под сводом, по полу ходят тени побеждённых хозяев на алых нитях. Ударила тень — нить натянулась: режь её. Отдача бьёт по Нигоре.
#   1      тьма. Копии бьют по очереди, тень на полу есть только у настоящей. Копию рубить нельзя: разлетится иглами.
#          Потом сердце горит открыто: увернулся от пике, E — вцепиться, ЛКМ — бить.
const Mob := preload("res://mob3d.gd")
const Pix := preload("res://pix.gd")
const Spots := preload("res://nigora_spots.gd")
const Arenas := preload("res://arenas.gd")
const TS := 48.0
const NAME := "Нигора"
const FULL := 240
const FLOOR := {4: 190, 3: 140, 2: 80, 1: 0}      # ниже жизнь не опустится, пока часть боя не пройдена
const HEART := 40                    # с этой жизни сердце открыто
const COMBOS := {
	4: [["hurl"], ["dive", "dive", "skim"], ["cast", "gust"], ["claw", "sting"], ["clutch", "dive", "skim"], ["blink", "claw"], ["hurl", "dive", "skim"], ["sting", "cast"]],
	3: [["whirl"], ["dive", "blink", "dive", "skim"], ["cast", "cast"], ["hurl", "claw"], ["clutch", "dive", "skim"], ["sting", "gust"], ["blink", "sting", "dive", "skim"]],
	1: [["dive", "skim"], ["blink", "claw", "dive", "skim"], ["cast", "dive", "skim"], ["whirl", "dive", "skim"], ["clutch", "dive", "skim"]]}
const DIVE := [0.52, 0.46, 0.14]     # взвилась, летит, вышла
const RUSH := 1020.0
const SKIM := 1.9
const CLAW := 0.78
const STING := 0.62
const HURL := 1.05
const CAST := 0.86
const GUST := 0.84
const CLUTCH := 1.35
const BLINK := 0.42
const PACK := 4                      # настоящая и три копии
const RING := Vector2(276.0, 168.0)
const WHIRL := 1.9
const WHIRL_R := 124.0
const LOSE := 1.2
const FALL := 2.4
const GRAB := 112.0
const HOP := 0.66                    # прыгнул, поймал хвост, качнулся по ходу и повис
const LONG := 46.0
const CATCH := 0.24                  # тут пальцы сомкнулись
const HAUL := 0.44                   # с хвоста на спину
const CUTS := 3
const EYES := 4
const TOW := 11.0                    # столько носит на хвосте, потом стряхнёт
const HANG := 6.5
const CLIMB := 0.34                  # какую долю хвоста вор пролезает за секунду
const ROUNDS := [["dev"], ["marid", "knight"], ["ajdaha", "dev"]]
const RECOIL := 12                   # столько снимает оборванная нить
const TAUT := {"dev": 1.35, "marid": 1.25, "knight": 1.15, "ajdaha": 1.3}
const RED := Color("ff3d52")
const PALE := Color("ffc2c8")
const GOLD := Color("ffe08a")
const DUSK := Color(0.50, 0.20, 0.42, 0.94)      # чем залиты тени и копии
const SAY := {3: "Моё крыло! Воришка!", 2: "Крылья? Мне хватит и нитей!", 1: "Темнота моя. Ищи меня!"}


static func warm() -> void:
	Mob.warm("demon")


# wide — сколько от неё осталось; z — высота над полом; spot — куда метит; to — над чем висит, пока держит нити (имена общие с сетью)
static func setup(g, e) -> void:
	e.job.merge({"witch": true, "wide": 4, "z": 18.0, "bag": [], "queue": [], "fx": false, "n": 0, "spot": e.pos, "to": e.pos, "rocks": [], "darts": [], "shades": [], "folk": [], "sparks": [], "rags": [],
		"round": 0, "lean": 0.0, "side": 1.0, "home": e.pos, "beat": 0.0, "arm": 0, "eye": e.pos, "fits": 0}, true)
	e.hp = FULL
	e.job["full"] = FULL
	for r in g.deep.rooms:
		if Rect2(r["box"]).has_point(e.pos / TS):
			var b: Rect2i = r["box"]
			e.job["home"] = Vector2(b.position.x + b.size.x * 0.5, b.position.y + b.size.y * 0.5) * TS
	Arenas.dim = 1.0


static func _to(e, step: String) -> void:
	e.job["step"] = step
	e.job["t"] = 0.0
	e.job["hit"] = false
	e.job["fx"] = false
	e.job["n"] = 0


static func arms(e) -> int: return int(e.job["wide"])
static func rides(g, e) -> bool: return g.hero.ride != null and g.hero.ride.get("golem") == e
static func bare(e) -> bool: return arms(e) == 1 and e.hp <= HEART
static func fast(e) -> float: return 0.86 if bare(e) or arms(e) == 3 else 1.0


# достать можно, пока она внизу и летит мимо
static func open(_g, e) -> bool:
	return e.job["step"] in ["skim", "claw", "sting", "round"]


static func think(F, g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	if j["step"] == "fall":
		_dying(F, g, e, dt)
		return
	_stones(g, e, dt)
	_needles(g, e, dt)
	_threads(g, e, dt)
	if j.has("rider"):
		if rides(g, e) and not h.dead:
			if j["step"] == "ridden":
				_buck(g, e, dt)
			elif j["step"] == "tow":
				_tow(g, e, dt)
			return
		j.erase("rider")
		_to(e, "walk")
	if h.dead:
		return
	var to: Vector2 = h.pos - e.pos
	match String(j["step"]):
		"walk": _hover(F, g, e, dt, to)
		"dive": _dive(F, g, e, dt, to)
		"skim": _skim(g, e, dt, to)
		"claw": _claw(F, g, e, dt, to)
		"sting": _sting(F, g, e, dt, to)
		"hurl": _hurl(g, e, dt, to)
		"cast": _cast(g, e, dt, to)
		"gust": _gust(F, g, e, dt, to)
		"clutch": _clutch(F, g, e, dt, to)
		"blink": _blink(g, e, to)
		"whirl": _whirl(F, g, e, dt, to)
		"lose": _lose(g, e, dt)
		"soar": _soar(g, e, dt)
		"pull": _pull(F, g, e, dt, to)
		"round": _round(F, g, e, dt)
		"melt": _melt(g, e)
		_: _to(e, "walk")


static func _turn(e, to: Vector2, rate: float, dt: float) -> void:
	e.face = rotate_toward(e.face, to.angle(), rate * dt)


static func _height(e, z: float, dt: float, rate := 5.0) -> void:
	e.job["z"] = lerpf(e.job["z"], z, 1.0 - exp(-rate * dt))


static func _next(e) -> void:
	var j: Dictionary = e.job
	_to(e, "walk" if j["queue"].is_empty() else String(j["queue"].pop_front()))


static func _fly(g, e, v: Vector2, dt: float) -> void:
	e.pos = g._slide(e.pos, v * dt, 13.0)
	e.moving = v.length() > 40.0


# кружит вокруг вора, ближе или дальше, и сразу выбирает следующее
static func _hover(F, g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	_turn(e, to, 7.0, dt)
	_height(e, 18.0 + 5.0 * sin(e.t * 2.4), dt)
	var side := to.normalized().orthogonal() * float(j["side"])
	var want := side * 130.0 + to.normalized() * clampf((to.length() - 215.0) * 1.6, -170.0, 260.0)
	var was: Vector2 = e.pos
	_fly(g, e, want, dt)
	if e.pos.distance_to(was) < 20.0 * dt:
		j["side"] = -float(j["side"])
	if arms(e) == 2:
		_to(e, "soar")
	elif arms(e) == 1 and not bare(e):
		_scatter(g, e)
	elif j["t"] > 0.42 * fast(e):
		_pick(F, g, e, to)


static func _pick(_F, _g, e, to: Vector2) -> void:
	var j: Dictionary = e.job
	for tries in 8:
		if j["bag"].is_empty():
			j["bag"] = COMBOS[arms(e)].duplicate()
			j["bag"].shuffle()
		var way: Array = j["bag"].pop_back()
		if way[-1] == "skim" and int(j["fits"]) < 2 and arms(e) > 1 and tries < 7:      # сначала покажет, как дерётся
			j["bag"].push_front(way)
			continue
		if way[0] in ["claw", "sting"] and to.length() > 270.0 or way[0] == "dive" and to.length() < 90.0:
			j["bag"].push_front(way)
			if tries < 6:
				continue
		j["fits"] = 0 if way[-1] == "skim" else int(j["fits"]) + 1
		j["queue"] = way.duplicate()
		_next(e)
		return


static func _bite(F, g, e, power := 0.0) -> bool:
	var was: int = g.hero.hp
	F._bite(g, e, e.pos)
	var got: bool = g.hero.hp < was or e.job["hit"]
	if got and power > 0.0:
		_push(g, e.pos, power)
	return got


static func _push(g, from: Vector2, speed: float) -> void:
	if g.hero.ride == null and not g.hero.dead:
		g.hero.kb = (g.hero.pos - from).normalized() * speed


# снаряд или тень задели вора
static func _sting_hero(g, at: Vector2, power := 200.0, low := true) -> bool:
	var h = g.hero
	if h.dead or h.ride != null or g._rolled_away() or h.inv_t > 0.0 or low and g.Leaps.lift(h) > 14.0:
		return false
	g._hurt_hero(1, at)
	_push(g, at, power)
	return true


# ---------- пике ----------

static func _dive(F, g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	var wind: float = DIVE[0] * fast(e)
	var t: float = j["t"]
	if t < wind:
		if t < wind * 0.72:
			_turn(e, to + (g.hero.step_dir as Vector2) * 60.0, 10.0, dt)
			j["dir"] = Vector2.from_angle(e.face)
		_height(e, 62.0, dt, 7.0)
		if to.length() < 260.0:
			_fly(g, e, -(j["dir"] as Vector2) * 210.0, dt)
		if t < dt * 1.5:
			g._sfx("roar", e.pos, -6.0, 0.2)
		return
	if t < wind + DIVE[1]:
		if not j["fx"]:
			j["fx"] = true
			g._sfx("whip_swing", e.pos, 3.0)
			g._sfx("sw_heavy", e.pos, 1.0)
			g.shake = maxf(g.shake, 0.2)
		_height(e, 2.0, dt, 16.0)
		var was: Vector2 = e.pos
		_fly(g, e, (j["dir"] as Vector2) * RUSH, dt)
		if fmod(t, 0.05) < dt:
			g.fx.embers(e.pos + Vector2(0, -46), 3, RED, 90.0, 0.5, 20.0)
			g.fx.puff(e.pos, -(j["dir"] as Vector2) * 40.0, 0.4, Color(g.fx._dusty(g, e.pos), 0.5), false)
		if not j["hit"] and Geometry2D.get_closest_point_to_segment(g.hero.pos, was, e.pos).distance_to(g.hero.pos) < 46.0 and g.Leaps.lift(g.hero) < 40.0:
			if _bite(F, g, e, 520.0):
				g.fx.smear.swing(g, e, "claws", 90.0, e.face, 1.8, 1.0, 0.18, 40.0)
		if e.pos.distance_to(was) < RUSH * dt * 0.35:      # когти в стену
			g._sfx("smash", e.pos, -3.0)
			g.fx.stones(e.pos + (j["dir"] as Vector2) * 30.0, 7, g.fx.ground(g, e.pos), 0.7, -(j["dir"] as Vector2), 3.0)
			j["t"] = wind + DIVE[1]
		return
	_height(e, 22.0, dt, 9.0)
	_fly(g, e, (j["dir"] as Vector2) * 260.0, dt)
	if t > wind + DIVE[1] + DIVE[2]:
		if j["hit"] and not j["queue"].is_empty() and j["queue"][0] == "skim":      # попала: низом не пойдёт
			j["queue"] = []
		_next(e)


# разворот у самого пола: хвост метёт рядом с вором
static func _skim(g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	_height(e, 0.0, dt, 9.0)
	if not j["fx"]:
		j["fx"] = true
		j["side"] = 1.0 if to.angle_to(Vector2.from_angle(e.face)) < 0.0 else -1.0
		if not g.story.get("nigora_tail", false):
			g._say("Проносится низко! E — схватить за хвост." if not bare(e) else "Сердце горит! E — вцепиться.", 3.0)
	var goal: Vector2 = g.hero.pos + (-to).normalized().rotated(0.75 * float(j["side"])) * 118.0
	if g._blocked(goal, 20.0):
		goal = g.hero.pos + (-to).normalized().rotated(-0.75 * float(j["side"])) * 118.0
	var way: Vector2 = goal - e.pos
	e.face = rotate_toward(e.face, way.angle(), 8.0 * dt)
	_fly(g, e, Vector2.from_angle(e.face) * clampf(way.length() * 4.0, 210.0, 520.0), dt)
	if fmod(j["t"], 0.12) < dt:
		g.fx.puff(e.pos, Vector2(0, -8), 0.4, Color(g.fx._dusty(g, e.pos), 0.4), false)
	if j["t"] > SKIM:
		_next(e)


# ---------- вблизи ----------

static func _claw(F, g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	var t: float = j["t"]
	_height(e, 6.0, dt, 9.0)
	if t < 0.56:
		_turn(e, to, 9.0, dt)
	if to.length() > 66.0 and t < 0.6:
		_fly(g, e, to.normalized() * (430.0 if t < 0.3 else 300.0), dt)
	for k in 2:
		var at: float = [0.33, 0.58][k]
		if t >= at and int(j["n"]) <= k:
			j["n"] = k + 1
			j["hit"] = false
			g._sfx("claws", e.pos, 1.0)
			g._sfx("sw_blade", e.pos, -3.0)
			g.fx.smear.swing(g, e, "claws", 126.0, e.face, 2.2, -1.0 if k == 0 else 1.0, 0.2, 48.0)
			if to.length() < 40.0 or to.length() < 126.0 and absf(angle_difference(e.face, to.angle())) < 1.15:
				_bite(F, g, e, 260.0 if k == 0 else 430.0)
	if t > CLAW:
		_next(e)


static func _sting(F, g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	var t: float = j["t"]
	_height(e, 10.0, dt, 9.0)
	if t < 0.24:
		_turn(e, to, 11.0, dt)
		if to.length() > 150.0:
			_fly(g, e, to.normalized() * 330.0, dt)
	if t > 0.32 and not j["fx"]:
		j["fx"] = true
		g._sfx("whip_swing", e.pos, 2.0)
		g.fx.smear.stab(g, e, "spear", 196.0, e.face, 0.2, 30.0)
		if to.length() < 196.0 and absf(angle_difference(e.face, to.angle())) < 0.26 or to.length() < 34.0:
			_bite(F, g, e, 460.0)
	if t > STING * fast(e):
		if int(j["arm"]) == 0:           # второй укол сразу
			j["arm"] = 1
			_to(e, "sting")
		else:
			j["arm"] = 0
			_next(e)


static func _whirl(F, g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	var t: float = j["t"]
	_height(e, 8.0, dt, 8.0)
	if t > 0.36:
		_fly(g, e, to.normalized() * 236.0, dt)
		if fmod(t, 0.2) < dt:
			g._sfx("whip_swing", e.pos, -2.0)
			_dart(g, e, e.pos + Vector2.from_angle(t * 11.0) * 60.0, Vector2.from_angle(t * 11.0) * 330.0)
			g.fx.ring_dust(e.pos, 3, 130.0, g.fx._dusty(g, e.pos))
		if to.length() < WHIRL_R and not j["hit"]:
			_bite(F, g, e, 540.0)
	if t > WHIRL:
		_turn(e, to, 99.0, 1.0)
		_next(e)


# хлопок крыльями: сдувает и швыряет иглы
static func _gust(F, g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	_height(e, 26.0 if j["t"] < 0.38 else 12.0, dt, 9.0)
	if j["t"] < 0.3:
		_turn(e, to, 8.0, dt)
	if j["t"] > 0.40 and not j["fx"]:
		j["fx"] = true
		g._sfx("whip_swing", e.pos, 4.0)
		g._sfx("slam", e.pos, -3.0)
		g.shake = maxf(g.shake, 0.35)
		var a: float = e.face
		for k in 12:
			var v := Vector2.from_angle(a + randf_range(-0.8, 0.8)) * randf_range(200.0, 520.0)
			g.fx.puff(e.pos + v * 0.1, v, 0.6, Color(g.fx._dusty(g, e.pos), 0.6), true)
		if to.length() < 300.0 and absf(angle_difference(a, to.angle())) < 0.9 and not g._rolled_away():
			if to.length() < 130.0:
				_bite(F, g, e)
			_push(g, e.pos, 900.0)
		for k in 5:
			_dart(g, e, e.pos + Vector2.from_angle(a) * 40.0, Vector2.from_angle(a - 0.6 + k * 0.3) * 470.0)
	if j["t"] > GUST:
		_next(e)


# ---------- чары ----------

static func _hurl(g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	_turn(e, to, 6.0, dt)
	_height(e, 40.0, dt)
	if not j["fx"]:
		j["fx"] = true
		g._sfx("jinn_draw", e.pos)
		g._sfx("golem_stir", e.pos, 2.0)
		var n := 6 if arms(e) == 4 else 7
		for k in n:
			var at: Vector2 = Vector2.ZERO
			for tries in 12:
				at = e.pos + Vector2.from_angle(randf() * TAU) * randf_range(70.0, 250.0) * Vector2(1.0, 0.7)
				if not g._blocked(at, 16.0):
					break
			j["rocks"].append({"pos": at, "from": at, "z": 0.0, "t": -0.05 * k, "st": "up", "go": 0.62 + 0.17 * k, "big": k == n - 1, "to": at, "a": randf() * TAU})
			g.fx.mark(g, "crack", at, g.fx.ground(g, at), 14.0)
			g.fx.stones(at, 4, g.fx.ground(g, at), 0.6, Vector2.UP, 2.0)
	if j["t"] > HURL:
		_next(e)


static func _stones(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	for r in j["rocks"]:
		r["t"] = float(r["t"]) + dt
		r["a"] = float(r["a"]) + dt * 5.0
		if r["st"] == "up":
			r["z"] = lerpf(r["z"], 92.0 + 10.0 * sin(float(r["t"]) * 7.0), 1.0 - exp(-7.0 * dt))
			if r["t"] > r["go"]:
				r["st"] = "fly"
				r["t"] = 0.0
				r["from"] = r["pos"]
				r["z0"] = r["z"]
				var lead: Vector2 = (g.hero.step_dir as Vector2) * (150.0 if randf() < 0.65 else 0.0)
				r["to"] = g._slide(g.hero.pos, lead * 0.5, 13.0) if g.hero.ride == null else g.hero.pos + Vector2.from_angle(randf() * TAU) * 90.0
				g._sfx("sw_heavy", r["pos"], -4.0, 0.12)
		elif r["st"] == "fly":
			var u := clampf(float(r["t"]) / 0.46, 0.0, 1.0)
			r["pos"] = (r["from"] as Vector2).lerp(r["to"], u)
			r["z"] = lerpf(r["z0"], 0.0, u * u)
			if u >= 1.0:
				r["st"] = "gone"
				var big: bool = r["big"]
				g._sfx("golem_slam" if big else "smash", r["to"], 0.0 if big else -5.0, 0.1)
				g.fx.stones(r["to"], 12 if big else 7, g.fx.ground(g, r["to"]), 0.9 if big else 0.7, Vector2.ZERO, 4.0)
				g.fx.ring_dust(r["to"], 9 if big else 5, 170.0 if big else 110.0, g.fx._dusty(g, r["to"]))
				g.shake = maxf(g.shake, 0.4 if big else 0.15)
				if g.hero.pos.distance_to(r["to"]) < (78.0 if big else 46.0):
					_sting_hero(g, r["to"], 340.0, false)
	j["rocks"] = j["rocks"].filter(func(r): return r["st"] != "gone")


static func _dart(_g, e, at: Vector2, v: Vector2) -> void:
	if e.job["darts"].size() < 90:
		e.job["darts"].append({"pos": at, "vel": v, "t": 0.0})


static func _needles(g, e, dt: float) -> void:
	for d in e.job["darts"]:
		d["t"] += dt
		d["pos"] += (d["vel"] as Vector2) * dt
		if d["t"] > 2.4 or g._blocked(d["pos"], 3.0):
			d["t"] = 9.0
			g.juice.sparks((d["pos"] as Vector2) + Vector2(0, -26), (-(d["vel"] as Vector2)).angle(), 3, RED)
		elif g.hero.pos.distance_to(d["pos"]) < 19.0 and _sting_hero(g, d["pos"], 160.0):
			d["t"] = 9.0
	e.job["darts"] = e.job["darts"].filter(func(d): return d["t"] < 9.0)


static func _fan(g, e, from: Vector2, a: float, n: int, wide: float, speed: float) -> void:
	for k in n:
		_dart(g, e, from, Vector2.from_angle(a + (k - (n - 1) * 0.5) * wide) * speed)
	g._sfx("jinn_cast", from, -2.0, 0.1)
	g._flash(from + Vector2(0, -60), 170.0, 0.8, 0.16, RED)


static func _cast(g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	_turn(e, to, 6.0, dt)
	_height(e, 20.0, dt)
	_fly(g, e, to.normalized().orthogonal() * float(j["side"]) * 120.0, dt)
	for k in 3:
		if j["t"] > 0.36 + 0.17 * k and int(j["n"]) <= k:
			j["n"] = k + 1
			_fan(g, e, e.pos + Vector2.from_angle(e.face) * 44.0, e.face + (0.0 if k % 2 == 0 else 0.11), 7 - k % 2, 0.22, 400.0 + 50.0 * k)
	if j["t"] > CAST:
		_next(e)


# алая ладонь под ногами: идёт за вором, застывает, сжимается
static func _clutch(F, g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	_turn(e, to, 6.0, dt)
	if arms(e) != 2:
		_height(e, 34.0, dt)
	if not j["fx"]:
		j["fx"] = true
		j["spot"] = g.hero.pos
		j["n"] = 0
		g._sfx("jinn_draw", e.pos, -1.0)
	if j["t"] < 0.68:
		j["spot"] = (j["spot"] as Vector2).move_toward(g.hero.pos, 330.0 * dt)
	elif j["t"] > 0.96 and int(j["n"]) == 0:
		j["n"] = 1
		var at: Vector2 = j["spot"]
		g._sfx("golem_slam", at, 1.0)
		g.shake = maxf(g.shake, 0.4)
		g.fx.stones(at, 9, g.fx.ground(g, at), 0.9, Vector2.UP, 3.0)
		g.fx.embers(at, 16, RED, 200.0, 0.7, 120.0)
		if g.hero.pos.distance_to(at) < 62.0 and _sting_hero(g, at, 0.0, false):
			g.hero.kb = (g.hero.pos - e.pos).normalized() * 760.0
	if j["t"] > CLUTCH:
		if arms(e) == 2:
			_to(e, "pull")
		else:
			_next(e)


# рассыпалась алым дымом и уже за спиной
static func _blink(g, e, to: Vector2) -> void:
	var j: Dictionary = e.job
	if not j["fx"]:
		j["fx"] = true
		_puff(g, e.pos)
		g._sfx("jinn_cast", e.pos)
		var back: Vector2 = e.pos
		for a: float in [0.0, 0.6, -0.6, 1.2, -1.2, 2.2, -2.2]:
			var at: Vector2 = g.hero.pos + to.normalized().rotated(a) * 124.0
			if not g._blocked(at, 20.0):
				back = at
				break
		j["spot"] = back
	if j["t"] > BLINK * 0.7 and int(j["n"]) == 0:
		j["n"] = 1
		e.pos = j["spot"]
		e.face = (g.hero.pos - e.pos).angle()
		_puff(g, e.pos)
	if j["t"] > BLINK:
		_next(e)


static func _puff(g, at: Vector2) -> void:
	g.fx.smoke(at + Vector2(0, -50), 14, Color(0.62, 0.10, 0.22, 0.8), 40.0, 60.0)
	g.fx.embers(at + Vector2(0, -60), 14, RED, 190.0, 0.6, 70.0)


# ---------- кукловод: тени на нитях ----------

static func _soar(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var home: Vector2 = j["home"]
	var goal := home + Vector2(0, -120)
	j["to"] = goal
	_height(e, 86.0, dt, 3.0)
	_turn(e, Vector2(0.0, 1.0), 6.0, dt)
	e.pos = e.pos.lerp(goal, 1.0 - exp(-3.4 * dt))
	e.moving = true
	if j["t"] > 0.9:
		_to(e, "pull")
		j["beat"] = 0.4


static func _pull(F, g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	_height(e, 86.0 + 7.0 * sin(e.t * 1.7), dt, 4.0)
	_turn(e, Vector2(to.x * 0.4, 260.0), 3.0, dt)
	e.pos = e.pos.lerp((j["to"] as Vector2) + Vector2(sin(e.t * 0.9) * 90.0, 0.0), 1.0 - exp(-2.0 * dt))
	j["beat"] = float(j["beat"]) - dt
	if j["shades"].is_empty() and j["sparks"].is_empty():
		j["beat"] = minf(j["beat"], 0.7)
		if int(j["round"]) >= ROUNDS.size():
			sever(g, e)
			return
		if j["beat"] <= 0.0:
			var kin: Array = ROUNDS[int(j["round"])]
			j["round"] = int(j["round"]) + 1
			for k in kin.size():
				_raise(g, e, kin[k], k)
			g._sfx("roar", e.pos, 1.0)
			g.shake = maxf(g.shake, 0.35)
			j["beat"] = 3.0
			if int(j["round"]) == 1:
				g._say("Тени на нитях! Тень ударила — нить натянулась. Режь её!", 4.0)
		return
	if j["beat"] <= 0.0:                     # сама тоже не ждёт
		j["beat"] = 2.6 if j["shades"].size() < 2 else 4.2
		if randf() < 0.5:
			_to(e, "clutch")
		else:
			var from: Vector2 = e.pos + Vector2(0, 20)
			_fan(g, e, from, (g.hero.pos - from).angle(), 7, 0.24, 330.0)


static func _raise(g, e, kin: String, k: int) -> void:
	var at: Vector2 = e.job["home"]
	var side := 1.0 if (g.hero.pos.x < at.x) == (k == 0) else -1.0
	at += Vector2(side * 230.0, 40.0)
	for n in 6:
		if not g._blocked(at, 30.0):
			break
		at = at.lerp(e.job["home"], 0.25)
	Mob.warm(kin)
	var s := {"kin": kin, "pos": at, "face": 0.0, "st": "born", "t": 0.0, "n": 0, "hit": false, "z": 0.0, "from": at, "to": at, "trail": [], "gone": false, "rings": []}
	s["prop"] = _stand(g, at, func(c): _draw_shade(g, c, e, s))
	e.job["shades"].append(s)
	g.fx.smoke(at, 16, Color(0.30, 0.06, 0.20, 0.85), 46.0, 50.0)
	g._sfx("jinn_draw", at, -2.0)


# тени и копии стоят среди вещей: рисуются по глубине, как все
static func _stand(g, at: Vector2, paint: Callable) -> Dictionary:
	var p: Dictionary = g._prop("lava", at.x / TS, at.y / TS, [], false, "deco", {"own": true, "witch": true})
	p["draw"] = func(c, _q): paint.call(c)
	return p


static func _sweep(g, all := false) -> void:
	g.props = g.props.filter(func(p): return not (p.get("witch", false) and (all or p.get("gone", false))))


static func _shade_to(s: Dictionary, st: String) -> void:
	s["st"] = st
	s["t"] = 0.0
	s["hit"] = false


static func _threads(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	for s in j["shades"]:
		s["t"] += dt
		_shade(g, e, s, dt)
		s["prop"]["pos"] = s["pos"]
	for q in j["sparks"]:                    # отдача бежит по обрывку нити к Нигоре
		q["t"] += dt
		if q["t"] > 0.34 and not q["done"]:
			q["done"] = true
			_wound(g, e, RECOIL)
			g.fx.embers(e.pos + Vector2(0, -170), 24, RED, 260.0, 0.8, 90.0)
			g._sfx("dev_hurt", e.pos, 3.0)
			g._sfx("fire_hit", e.pos, 2.0)
			g._flash(e.pos + Vector2(0, -170), 300.0, 1.0, 0.25, RED)
			g.shake = maxf(g.shake, 0.5)
	j["sparks"] = j["sparks"].filter(func(q): return not q["done"])
	if j["shades"].any(func(s): return s["gone"]):
		j["shades"] = j["shades"].filter(func(s): return not s["gone"])
		_sweep(g)


static func _shade(g, e, s: Dictionary, dt: float) -> void:
	var h = g.hero
	var to: Vector2 = h.pos - s["pos"]
	var t: float = s["t"]
	if s["st"] == "born":
		s["face"] = to.angle()
		if t > 0.7:
			_shade_to(s, "aim")
		return
	if s["st"] == "taut":
		if t > float(TAUT[s["kin"]]):
			s["n"] = 0
			_shade_to(s, "aim")
		return
	match String(s["kin"]):
		"dev":                               # прыгает дважды, второй раз туда, куда вор бежит
			if s["st"] == "aim":
				s["face"] = to.angle()
				s["to"] = (s["pos"] as Vector2) + to.limit_length(420.0) + ((h.step_dir as Vector2) * 90.0 if int(s["n"]) == 1 else Vector2.ZERO)
				if t > (0.62 if int(s["n"]) == 0 else 0.34):
					s["from"] = s["pos"]
					_shade_to(s, "act")
					g._sfx("leap", s["pos"])
			else:
				var u := clampf(t / 0.52, 0.0, 1.0)
				var at: Vector2 = (s["from"] as Vector2).lerp(s["to"], u)
				if not g._blocked(at, 24.0):
					s["pos"] = at
				s["z"] = 165.0 * sin(PI * u)
				if u >= 1.0:
					s["z"] = 0.0
					g._sfx("golem_slam", s["pos"])
					g.fx.slam(g, s["pos"], true, 10)
					g.shake = maxf(g.shake, 0.45)
					if h.pos.distance_to(s["pos"]) < 104.0:
						_sting_hero(g, s["pos"], 420.0)
					s["n"] = int(s["n"]) + 1
					_shade_to(s, "aim" if int(s["n"]) < 2 else "taut")
					if s["st"] == "taut":
						_tight(g, s)
		"marid":                             # два кольца огня, между ними уходит в сторону
			s["face"] = to.angle()
			if s["st"] == "aim" and t < 0.55:
				var v := to.normalized().orthogonal() * 150.0 + to.normalized() * clampf(to.length() - 240.0, -190.0, 190.0)
				s["pos"] = g._slide(s["pos"], v * dt, 13.0)
			elif s["st"] == "aim":
				_shade_to(s, "act")
				s["rings"] = []
			else:
				for k in 2:
					if t > 0.12 + 0.52 * k and (s["rings"] as Array).size() == k:
						s["rings"].append({"pos": s["pos"], "r": 20.0, "hit": false})
						g._sfx("fire_hit", s["pos"], 1.0)
						g._flash(s["pos"], 220.0, 0.9, 0.2, RED)
				if t > 0.9 and int(s["n"]) == 0:
					s["n"] = 1
					_tight(g, s)
				if t > 1.45:
					_shade_to(s, "taut")
			for r in s["rings"]:
				r["r"] = float(r["r"]) + 330.0 * dt
				var far: float = h.pos.distance_to(r["pos"])
				if not r["hit"] and float(r["r"]) < 330.0 and absf(far - float(r["r"])) < 17.0 and _sting_hero(g, r["pos"], 200.0):
					r["hit"] = true
			s["rings"] = (s["rings"] as Array).filter(func(r): return float(r["r"]) < 340.0) if s["st"] != "act" else s["rings"]
		"knight":                            # догоняет: сабля, сабля, рубит сверху
			var k: int = s["n"]
			var wind: float = [0.36, 0.24, 0.42][k]
			if s["st"] == "aim":
				if t < wind * 0.75:
					s["face"] = rotate_toward(s["face"], to.angle(), 12.0 * dt)
				if to.length() > 84.0:
					s["pos"] = g._slide(s["pos"], to.normalized() * (390.0 if k == 0 else 300.0) * dt, 13.0)
				elif k == 0 and to.length() < 60.0:
					s["pos"] = g._slide(s["pos"], -to.normalized() * 120.0 * dt, 13.0)
				if t > wind and (to.length() < 170.0 or t > 1.6):
					_shade_to(s, "act")
					g._sfx("sw_blade" if k < 2 else "sw_heavy", s["pos"], 1.0)
					var who := {"pos": s["pos"], "face": s["face"]}
					if k < 2:
						g.fx.smear.swing(g, who, "knight", 150.0, s["face"], 2.0, 1.0 if k == 1 else -1.0, 0.2, 46.0)
					else:
						g.fx.smear.chop(g, who, "knight", 150.0, s["face"], 0.8, 0.22, 46.0)
						g.shake = maxf(g.shake, 0.3)
					if to.length() < 150.0 and absf(angle_difference(s["face"], to.angle())) < (1.0 if k < 2 else 0.45):
						_sting_hero(g, s["pos"], 340.0, false)
			elif t > 0.16:
				s["n"] = k + 1
				if k >= 2:
					_shade_to(s, "taut")
					_tight(g, s)
				else:
					_shade_to(s, "aim")
		"ajdaha":                            # проносится через весь зал и возвращается
			if s["st"] == "aim":
				if t < 0.42:
					s["face"] = rotate_toward(s["face"], to.angle(), 9.0 * dt)
				if t > (0.72 if int(s["n"]) == 0 else 0.5):
					_shade_to(s, "act")
					g._sfx("roar", s["pos"], -1.0)
			else:
				var was: Vector2 = s["pos"]
				s["pos"] = g._slide(was, Vector2.from_angle(s["face"]) * 900.0 * dt, 20.0)
				if not s["hit"] and h.pos.distance_to(s["pos"]) < 50.0:
					s["hit"] = _sting_hero(g, s["pos"], 520.0)
				if t > 0.78 or (s["pos"] as Vector2).distance_to(was) < 300.0 * dt:
					s["n"] = int(s["n"]) + 1
					_shade_to(s, "aim" if int(s["n"]) < 2 else "taut")
					if s["st"] == "taut":
						_tight(g, s)
			var tr: Array = s["trail"]
			if tr.is_empty() or (tr[0] as Vector2).distance_to(s["pos"]) > 14.0:
				tr.push_front(s["pos"])
			if tr.size() > 34:
				tr.resize(34)


static func _tight(g, s: Dictionary) -> void:
	g._sfx("chain", s["pos"], -2.0)
	g._float("Нить!", (s["pos"] as Vector2) + Vector2(-26, -190), GOLD)


# где нить идёт над полом: от тени к месту под Нигорой
static func strand(e, s: Dictionary) -> Array:
	return [s["pos"], (s["pos"] as Vector2).lerp(e.pos + Vector2(0, 30), 0.82)]


# вор бьёт (зовёт game._hero_strike): нить тени, копия в темноте
static func bat(g) -> void:
	var h = g.hero
	var far: float = maxf(70.0, minf(118.0, float(g._weapon_def()["range"]) + 14.0))
	for e in g.enemies:
		if not e.job.has("witch") or e.dead:
			continue
		for s in e.job["shades"]:
			if s["gone"] or not (s["st"] == "taut" or s["kin"] == "marid" and s["st"] == "act" and int(s["n"]) == 1):
				continue
			var seg := strand(e, s)
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(h.pos, seg[0], seg[1])
			if near.distance_to(h.pos) > far or near.distance_to(h.pos) > 30.0 and absf(angle_difference(h.face, (near - h.pos).angle())) > 1.5:
				continue
			_snap(g, e, s, near)
			break
		if e.job["step"] == "round":
			for f in e.job["folk"]:
				var to: Vector2 = f["pos"] - h.pos
				if f["gone"] or f["real"] or to.length() > far + 12.0 or to.length() > 34.0 and absf(angle_difference(h.face, to.angle())) > 1.2:
					continue
				_shatter(g, e, f)


static func _snap(g, e, s: Dictionary, at: Vector2) -> void:
	s["gone"] = true
	s["prop"]["gone"] = true
	e.job["sparks"].append({"from": at, "t": 0.0, "done": false})
	g._impact(0.09)
	g.shake = maxf(g.shake, 0.4)
	g.juice.star(at + Vector2(0, -40), 60.0, PALE)
	g._sfx("whip", at, 3.0)
	g._sfx("jinn_gone", s["pos"], 0.0)
	g._float("Нить перерезана!", at + Vector2(-80, -110), GOLD)
	g.fx.smoke((s["pos"] as Vector2) + Vector2(0, -40), 26, Color(0.26, 0.06, 0.20, 0.9), 56.0, 80.0)
	g.fx.embers((s["pos"] as Vector2) + Vector2(0, -60), 26, RED, 230.0, 0.9, 90.0)


# ---------- тьма и копии ----------

static func _scatter(g, e) -> void:
	var j: Dictionary = e.job
	_clear_folk(g, e)
	var c: Vector2 = g.hero.pos.lerp(j["home"], 0.25)
	var turn := randf() * TAU
	var who := randi() % PACK
	j["eye"] = c
	for k in PACK:
		var a := TAU * k / PACK + turn
		var f := {"a": a, "pos": c + Vector2.from_angle(a) * RING, "real": k == who, "st": "wait", "t": 0.0, "gone": false, "face": a + PI, "dir": Vector2.RIGHT, "hit": false, "z": 16.0}
		if not f["real"]:
			f["prop"] = _stand(g, f["pos"], func(cv): _draw_copy(g, cv, e, f))
		j["folk"].append(f)
		_puff(g, f["pos"])
	g._sfx("jinn_cast", c, 1.0)
	_to(e, "round")
	j["beat"] = 0.75
	if not g.story.get("nigora_shadow", false):
		g.story["nigora_shadow"] = true
		g._say("Тень на полу есть только у настоящей!", 4.0)


static func _clear_folk(g, e) -> void:
	for f in e.job["folk"]:
		if f.has("prop"):
			f["prop"]["gone"] = true
	e.job["folk"] = []
	_sweep(g)


static func _round(F, g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	j["beat"] = float(j["beat"]) - dt
	var left: Array = j["folk"].filter(func(f): return not f["gone"])
	j["eye"] = (j["eye"] as Vector2).move_toward(h.pos, 62.0 * dt)      # круг ползёт за вором медленно: до любой можно добежать
	if j["beat"] <= 0.0:
		var idle: Array = left.filter(func(f): return f["st"] == "wait")
		if not idle.is_empty():
			var f: Dictionary = idle[randi() % idle.size()]
			f["st"] = "aim"
			f["t"] = 0.0
			g._sfx("roar", f["pos"], -9.0, 0.25)
		j["beat"] = 0.62 if left.size() > 2 else 0.8
	for f in left:
		f["t"] += dt
		f["a"] = float(f["a"]) + 0.55 * dt
		var to: Vector2 = h.pos - f["pos"]
		match String(f["st"]):
			"wait":
				var goal: Vector2 = (j["eye"] as Vector2) + Vector2.from_angle(f["a"]) * RING
				f["pos"] = g._slide(f["pos"], (goal - (f["pos"] as Vector2)).limit_length(1.0) * minf(430.0, goal.distance_to(f["pos"]) * 4.0) * dt, 13.0)
				f["face"] = to.angle()
				f["z"] = lerpf(f["z"], 16.0 + 6.0 * sin(e.t * 2.2 + float(f["a"])), 5.0 * dt)
			"aim":
				f["face"] = to.angle()
				f["z"] = lerpf(f["z"], 44.0, 7.0 * dt)
				if f["t"] > 0.44:
					f["st"] = "rush"
					f["t"] = 0.0
					f["dir"] = to.normalized()
					f["hit"] = false
					g._sfx("whip_swing", f["pos"], 1.0)
			"rush":
				f["z"] = lerpf(f["z"], 2.0, 16.0 * dt)
				f["pos"] = g._slide(f["pos"], (f["dir"] as Vector2) * 860.0 * dt, 13.0)
				if not f["hit"] and h.pos.distance_to(f["pos"]) < 44.0:
					f["hit"] = _sting_hero(g, f["pos"], 360.0)
				if f["t"] > 0.42:
					f["st"] = "wait"
		if f["real"]:
			e.pos = f["pos"]
			e.face = f["face"]
			j["z"] = f["z"]
		else:
			f["prop"]["pos"] = f["pos"]
	if left.size() <= 1 and j["t"] > 1.0:      # копий не осталось: собирает новые
		_to(e, "melt")


static func _shatter(g, e, f: Dictionary) -> void:
	f["gone"] = true
	f["prop"]["gone"] = true
	_sweep(g)
	var at: Vector2 = f["pos"]
	_puff(g, at)
	g._sfx("smash", at, -2.0)
	g._float("Копия!", at + Vector2(-32, -150), PALE)
	for k in 9:
		_dart(g, e, at, Vector2.from_angle(k * TAU / 9.0 + 0.2) * 250.0)


static func _melt(g, e) -> void:
	var j: Dictionary = e.job
	if not j["fx"]:
		j["fx"] = true
		for f in j["folk"]:
			if not f["gone"] and not f["real"]:
				_puff(g, f["pos"])
		_puff(g, e.pos)
		_clear_folk(g, e)
	if j["t"] > 0.55:
		if bare(e):
			_to(e, "walk")
			g._say("Её сердце горит! Увернись от пике и вцепись (E).", 4.0)
			g._sfx("roar", e.pos, 2.0)
		else:
			_scatter(g, e)


# ---------- раны ----------

static func _wound(g, e, dmg: int) -> void:
	var was: int = e.hp
	e.hp = maxi(e.hp - dmg, int(FLOOR[arms(e)]) + (1 if arms(e) > 1 else 0)) if arms(e) > 1 else e.hp - dmg
	e.flash = 0.2
	if was > e.hp:
		g._float("-%d" % (was - e.hp), e.pos + Vector2(-14, -150.0 - float(e.job["z"])), Color("ffd0d0"))
	if e.hp <= 0:
		end(null, g, e)


# часть боя пройдена: крыло оторвано или нити порваны
static func sever(g, e) -> void:
	var j: Dictionary = e.job
	var was := arms(e)
	if was < 2:
		return
	e.hp = int(FLOOR[was])
	j["wide"] = was - 1
	j["bag"] = []
	j["queue"] = []
	_to(e, "lose")
	torn(g, e, was)
	g._impact(0.12)
	g.shake = 0.9
	g.Weak.found(g, e, false)


static func torn(g, e, was: int) -> void:
	g._sfx("dev_hurt", e.pos, 4.0)
	g._sfx("roar", e.pos, 3.0)
	if was == 2:
		dusk(g, true)
		return
	var side: float = 1.0 if was == 4 else -1.0
	var out := Vector2.from_angle(e.face - side * PI * 0.5)
	var to: Vector2 = e.pos + out * 130.0 + Vector2(0, 20)
	for k in 6:
		if not g._blocked(to, 18.0):
			break
		to = to.lerp(e.pos, 0.3)
	e.job["rags"].append({"from": e.pos + out * 30.0, "to": to, "t": 0.0, "left": out.x < 0.0})
	g._sfx("whip", e.pos, 4.0)
	g.fx.embers(e.pos + Vector2(0, -130), 40, RED, 280.0, 1.1, 60.0)
	g._flash(e.pos + Vector2(0, -90), 300.0, 1.0, 0.3, RED)
	g._float("Крыла нет!" if was == 4 else "Второго крыла нет!", e.pos + Vector2(-70, -230), GOLD)


# во тьме гаснет всё, кроме неё и факела вора
static func dusk(_g, yes: bool) -> void:
	Arenas.dim = 0.10 if yes else 1.0


static func _lose(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	_height(e, 4.0 if j["t"] < LOSE * 0.6 else 34.0, dt, 7.0)
	if j["t"] < 0.2:
		_fly(g, e, -Vector2.from_angle(e.face) * 200.0, dt)
	if j["t"] > LOSE * 0.62 and not j["fx"]:
		j["fx"] = true
		g._sfx("roar", e.pos, 2.0)
		g.fx.roar(g, e.pos)
		g.shake = maxf(g.shake, 0.5)
		g._float(SAY[arms(e)], e.pos + Vector2(-120, -226), Color("ff9ab0"))
	if j["t"] > LOSE:
		_to(e, "walk")


# бьют с пола
static func ward(g, e) -> bool:
	var j: Dictionary = e.job
	var step: String = j["step"]
	if step in ["fall", "lose", "ridden", "tow", "melt", "blink"]:
		return true
	if step in ["pull", "soar"] or arms(e) == 2:
		if g.time > float(j.get("said", 0.0)):
			j["said"] = g.time + 0.9
			g._float("Не достать! Режь нити!", e.pos + Vector2(-90, -230), Color("ffc2d8"))
		return true
	if open(g, e) or step == "dive" and float(j["z"]) < 24.0:
		return false
	e.flash = 0.04                       # отлетела: клинок прошёл сквозь подол
	if g.time > float(j.get("said", 0.0)):
		j["said"] = g.time + 0.7
		g._float("Ускользнула!", e.pos + Vector2(-46, -210), Color("ffc2d8"))
		g._sfx("sw_light", e.pos)
		_fly(g, e, (e.pos - g.hero.pos).normalized() * 900.0, 0.05)
	return true


# сколько снимет обычный удар (weak.gd)
static func soften(g, e, dmg: int) -> int:
	if e.job["step"] == "round":
		dmg = clampi(dmg * 2, 8, 14)         # нашёл настоящую
		dmg = mini(dmg, maxi(1, e.hp - HEART))
		g._float("Настоящая!", e.pos + Vector2(-50, -190), GOLD)
		g._impact(0.08)
		_later(g, e)
		return dmg
	if arms(e) == 1:
		return clampi(dmg / 2, 1, maxi(1, e.hp - 1))
	return clampi(dmg, 0, maxi(0, e.hp - int(FLOOR[arms(e)]) - 1))


static func _later(g, e) -> void:
	g._sfx("dev_hurt", e.pos, 2.0)
	_to(e, "melt")


static func end(_F, g, e) -> void:
	e.hp = 1
	if e.job["step"] == "fall":
		return
	e.job.erase("rider")
	_to(e, "fall")
	e.job["rocks"] = []
	e.job["darts"] = []
	e.job["shades"] = []
	_clear_folk(g, e)
	_sweep(g, true)
	e.kb = Vector2.ZERO
	g._sfx("roar", e.pos, 4.0)
	g.shake = 0.8


# сила рвётся наружу, потом она оседает дымом
static func _dying(F, g, e, dt: float) -> void:
	var j: Dictionary = e.job
	_height(e, 26.0 if j["t"] < FALL * 0.5 else 0.0, dt, 3.0)
	if j["t"] < FALL * 0.6 and fmod(j["t"], 0.1) < dt:
		g.fx.embers(e.pos + Vector2(0, -110), 9, RED, 300.0, 1.0, 100.0)
		g._flash(e.pos + Vector2(0, -90), 300.0, 0.8, 0.12, RED)
		g.shake = maxf(g.shake, 0.25)
	if j["t"] > FALL * 0.6 and not j["fx"]:
		j["fx"] = true
		dusk(g, false)
		g._sfx("jinn_gone", e.pos, 3.0)
	if j["t"] > FALL:
		g.fx.smoke(e.pos + Vector2(0, -30), 34, Color(0.36, 0.16, 0.42, 0.8), 60.0, 90.0)
		g.fx.embers(e.pos + Vector2(0, -40), 40, Color("ff8aa8"), 220.0, 1.6, 120.0)
		g._flash(e.pos, 340.0, 1.0, 0.5, Color(1.0, 0.7, 0.8))
		g.story["nigora_down"] = true
		F.crumble(g, e)


# ---------- вор на ней (общий ход в golem_ride.gd) ----------

static func able(g) -> bool:
	var h = g.hero
	return h.ride == null and not h.dead and h.carry == null and g.hero_drag == null and h.steal == null and h.roll_t <= 0.0 and g.lvl.key == "deep"


static func way_up(e) -> bool:
	return not e.dead and not e.job.has("rider") and e.job["step"] == "skim" and e.job["t"] > 0.12 and (arms(e) > 2 or bare(e))


static func step_on(g):
	if not able(g):
		return null
	for e in g.enemies:
		if e.job.has("witch") and way_up(e) and g.hero.pos.distance_to(e.pos) < GRAB + (40.0 if bare(e) else 34.0):
			return e
	return null


static func label(e) -> String: return "Вцепиться в сердце" if bare(e) else "Схватить за хвост"


static func mount(g, e) -> void:
	var h = g.hero
	var from: Vector2 = h.pos
	g._leave_everything()
	h.breath = 1.0
	h.kb = Vector2.ZERO
	h.ride = {"golem": e, "step": "mount", "t": 0.0, "from": from, "slip": 0.0, "lean": 0.0, "side": 0.0, "phase": "lull", "pt": 0.0, "n": 0, "last": 0.0,
		"need": 0, "left": HANG if bare(e) else TOW, "gait": 0.0, "grip": 0.0, "torch": h.torch == 2, "act": "none", "at": 0.0, "goal": 0.0, "kin": "wall", "bump": 0}
	if h.torch == 2:
		h.torch = 1
	h.inv_t = maxf(h.inv_t, HOP + 0.3)
	e.job["rider"] = true
	_to(e, "ridden" if bare(e) else "tow")
	e.job["way"] = 1.0 if e.pos.x < (e.job["home"] as Vector2).x else -1.0
	g.story["nigora_tail"] = true
	g._sfx("leap", from)
	g._sfx("roar", e.pos, 1.0)
	g.juice.dust(from, 5, from.direction_to(e.pos), 1.0, g._dust_col(from))


# место вора на хвосте: 0 кончик, 1 лопатка у крыла
static func deck(e, u: float) -> Vector2:
	var tip := _spot(e, 0)
	var back := _spot(e, 2)
	var root := _spot(e, 4)
	tip += (tip - back).normalized() * LONG      # хвост длиннее подола: на конце вор висит в воздухе
	return tip.lerp(back, u / 0.7) if u < 0.7 else back.lerp(root, (u - 0.7) / 0.3)


static func ride(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	var e = r["golem"]
	h.kb = Vector2.ZERO
	h.moving = false
	h.sneaking = false
	h.crowd = false
	h.step_dir = Vector2.ZERO
	r["t"] += dt
	if e.dead or not e.job.has("rider"):
		g.GolemRide._off(g, Vector2.from_angle(h.face), false)
		return
	h.inv_t = maxf(h.inv_t, 0.2)
	match r["step"]:
		"mount":
			h.pos = (r["from"] as Vector2).lerp(e.pos, clampf(r["t"] / CATCH, 0.0, 1.0))
			if r["t"] >= CATCH and not r.get("got", false):      # поймал: рывок чувствуют оба
				r["got"] = true
				h.face = e.face
				var at := _spot(e, 6) if bare(e) else deck(e, 0.0)
				g._impact(0.09)
				g.shake = maxf(g.shake, 0.4)
				g.juice.bump(Vector2(signf(cos(e.face)), 0.4), 9.0)
				g.juice.star(at, 34.0, PALE)
				g.fx.embers(at, 12, RED, 200.0, 0.7, 70.0)
				g._sfx("golem_climb", e.pos)
				g._sfx("whip_swing", e.pos, 2.0)
			if r["t"] >= HOP:
				if bare(e):
					g.GolemRide._to(r, "hold")
					g._say("Бей в сердце (ЛКМ)! Рвёт когтями — жми A или D от них.", 3.0)
				else:
					g.GolemRide._to(r, "run")
					g._say("W — лезть вверх. Вираж — замри! Стена — уводи A или D.", 4.0)
		"run":
			_climb(g, r, e, dt)
		"haul":
			h.pos = e.pos
			h.face = e.face
			if r["t"] >= HAUL:
				g._sfx("land", e.pos, -4.0)
				g.juice.bump(Vector2.DOWN, 4.0)
				g.GolemRide._to(r, "hold")
		"hold", "stab":
			r["left"] = float(r["left"]) - dt
			g.GolemRide._hold(g, r, e, dt)
			if h.ride == null:
				return
			if r["left"] <= 0.0 or bare(e) and int(r["need"]) >= EYES and r["step"] == "hold":
				_flung(g, e, "Сорвала!")
				return
			h.pos = e.pos
			h.face = e.face if not bare(e) else e.face + PI


# лезет по хвосту на лету
static func _climb(g, r: Dictionary, e, dt: float) -> void:
	var h = g.hero
	h.pos = e.pos
	h.face = e.face
	r["pt"] = float(r["pt"]) + dt
	r["left"] = float(r["left"]) - dt
	var up: bool = g.inp["move"].y < -0.3
	var side: float = signf(g.inp["move"].x) if absf(g.inp["move"].x) > 0.3 else 0.0
	r["grip"] = side
	r["busy"] = up
	r["hug"] = float(r.get("hug", 0.0)) + dt if not up and r["kin"] == "spin" and r["phase"] != "lull" else 0.0
	if g.inp["roll"] and r["t"] > 0.2:
		_jump(g, e)
		return
	match String(r["phase"]):
		"lull":
			r["lean"] = move_toward(r["lean"], 0.18 * sin(float(r["t"]) * 6.0), 3.0 * dt)
			if up:
				r["gait"] = float(r["gait"]) + CLIMB * dt
				if fmod(r["t"], 0.24) < dt:
					g._sfx("rustle", e.pos, -6.0)
			if r["pt"] > 0.85:
				r["phase"] = "warn"
				r["pt"] = 0.0
				r["n"] = int(r["n"]) + 1
				r["kin"] = "spin" if r["kin"] == "wall" and randf() < 0.6 or int(r["n"]) == 2 else "wall"
				r["side"] = 1.0 if randf() < 0.5 else -1.0
				g._sfx("golem_stir", e.pos, -3.0)
		"warn":
			if up:
				r["gait"] = float(r["gait"]) + CLIMB * 0.8 * dt
			r["lean"] = move_toward(r["lean"], -0.4 * float(r["side"]), 3.0 * dt)
			if r["pt"] > 0.55:
				r["phase"] = "push"
				r["pt"] = 0.0
				g._sfx("whip_swing", e.pos, 3.0)
		"push":
			r["lean"] = move_toward(r["lean"], float(r["side"]), 6.0 * dt)
			if r["kin"] == "spin":
				if up:                       # полез на вираже: руки скользят
					r["slip"] = float(r["slip"]) + 2.6 * dt
					r["gait"] = maxf(0.0, float(r["gait"]) - 0.5 * dt)
					if r["slip"] >= 1.0:
						_flung(g, e, "Сорвался!", true)
						return
			elif r["pt"] > 0.30 and not r.get("knock", false):
				r["knock"] = true
				if side != -float(r["side"]):      # не увёл: об стену
					r["bump"] = int(r["bump"]) + 1
					r["gait"] = maxf(0.0, float(r["gait"]) - 0.25)
					g._sfx("smash", e.pos, 1.0)
					g.shake = maxf(g.shake, 0.6)
					var at := deck(e, clampf(r["gait"], 0.0, 1.0)) + Vector2(float(r["side"]) * 30.0, -30)
					g.fx.stones(at, 10, g.fx.ground(g, e.pos), 0.9, Vector2(-float(r["side"]), 0), 4.0)
					h.inv_t = 0.0
					g._hurt_hero(1, e.pos + Vector2(float(r["side"]) * 60.0, 0))
					h.kb = Vector2.ZERO
					if h.ride == null or h.dead:
						return
					if int(r["bump"]) >= 2:
						_flung(g, e, "Стряхнула!")
						return
				else:
					g._sfx("sw_light", e.pos)
			if r["pt"] > 0.55:
				r["phase"] = "lull"
				r["pt"] = 0.0
				r["knock"] = false
	if r["phase"] != "push":
		r["slip"] = move_toward(r["slip"], 0.0, 1.2 * dt)
	if float(r["gait"]) >= 1.0:
		r["gait"] = 1.0
		r["left"] = HANG
		r["slip"] = 0.0
		r["phase"] = "lull"
		r["pt"] = 0.0
		r["n"] = 0
		g.GolemRide._to(r, "haul")
		_to(e, "ridden")
		g._sfx("leap", e.pos, -4.0)
		g._say("Режь крыло (ЛКМ)! Мотает — жми A или D против рывка.", 3.0)
	elif r["left"] <= 0.0:
		_flung(g, e, "Стряхнула!")


static func _flung(g, e, word: String, hurt := false) -> void:
	g._float(word, e.pos + Vector2(-40, -230), Color("ff9a8a"))
	g._sfx("golem_heave", e.pos)
	g.shake = maxf(g.shake, 0.4)
	shrug(g, e)
	g.GolemRide._off(g, g.GolemRide._open_side(g, e.pos), true)
	g.hero.inv_t = maxf(g.hero.inv_t, 1.0)
	if hurt:
		g.hero.inv_t = 0.0
		g._hurt_hero(1, e.pos)
		g.hero.kb = Vector2.ZERO


static func _jump(g, e) -> void:
	var way: Vector2 = g.inp["move"]
	shrug(g, e)
	g.GolemRide._off(g, way if way.length() > 0.1 else Vector2.DOWN, false)


static func shrug(_g, e) -> void:
	e.job.erase("rider")
	if e.job["step"] == "fall" or e.dead:
		return
	e.job["queue"] = []
	_to(e, "walk")


# носится по залу широким кругом, вор болтается сзади
static func _tow(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var c: Vector2 = j["home"]
	var u: Vector2 = (e.pos - c) / Vector2(430.0, 150.0)
	var a: float = u.angle() + float(j["way"]) * 0.55
	var goal: Vector2 = c + Vector2.from_angle(a) * Vector2(430.0, 150.0)
	# разворачивается спиной к нам, а не лицом: вора на хвосте всегда видно
	var d: Vector2 = (goal - e.pos).normalized()
	var want: float = clampf(wrapf(d.angle() + PI * 0.5, -PI, PI), -PI * 0.54, PI * 0.54)
	e.face = wrapf(move_toward(wrapf(e.face + PI * 0.5, -PI, PI), want, 6.0 * dt) - PI * 0.5, -PI, PI)
	# вор повис: просела, забилась и рванула дальше
	var u2: float = j["t"]
	var speed := 0.5 if u2 < CATCH else lerpf(0.22, 1.0, smoothstep(CATCH + 0.08, HOP, u2))
	_height(e, 66.0 - (30.0 * sin(PI * clampf((u2 - CATCH) / 0.34, 0.0, 1.0)) if u2 > CATCH else 24.0), dt, 9.0 if u2 < HOP else 4.0)
	_fly(g, e, d * 460.0 * speed, dt)
	if fmod(j["t"], 0.09) < dt:
		g.fx.embers(e.pos + Vector2(0, -60.0 - float(j["z"])), 2, RED, 70.0, 0.6, 20.0)


# вор режет крыло или бьёт в сердце: мечется на месте и рывками
static func _buck(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	j["lean"] = g.hero.ride["lean"]
	var c: Vector2 = j["home"]
	_height(e, 52.0 + 16.0 * sin(j["t"] * 5.0), dt, 5.0)
	var goal: Vector2 = c + Vector2(sin(j["t"] * 1.3) * 330.0, cos(j["t"] * 1.9) * 90.0)
	var way: Vector2 = (goal - e.pos).limit_length(1.0) * 270.0
	_fly(g, e, way, dt)
	if bare(e):                              # вор у неё на груди: боком к нам, чтобы его видеть
		e.face = rotate_toward(e.face, Vector2(way.x, absf(way.y) + 60.0).angle(), 7.0 * dt)
	else:
		e.face = rotate_toward(e.face, Vector2(way.x, -absf(way.y) - 60.0).angle(), 7.0 * dt)
	if fmod(j["t"], 0.3) < dt:
		g._sfx("whip_swing", e.pos, -5.0)


static func pierce(g, r: Dictionary, e) -> void:
	var w: Dictionary = g.GolemRide.blade(g)
	var heart := bare(e)
	var at := _spot(e, 6 if heart else 4)
	r["need"] = int(r["need"]) + 1
	g._impact(0.07)
	g.shake = maxf(g.shake, 0.45)
	g.juice.bump(Vector2.DOWN, 6.0)
	g.juice.star(at, 36.0, PALE)
	g.fx.embers(at, 16, RED, 240.0, 0.8, 70.0)
	g._sfx("hit_blunt" if w["blunt"] else "golem_pierce", e.pos)
	g._sfx("dev_hurt", e.pos, 1.0)
	g.GolemRide._angry(r)
	e.flash = 0.16
	if heart:
		var dmg: int = 5 if w["own"] else clampi(3 + int(g._weapon_def()["dmg"]), 4, 7)
		e.hp -= dmg
		g._float("-%d" % dmg, at + Vector2(-14, -70), Color("ffd0d0"))
		g.Weak.found(g, e, false)
		if e.hp <= 0:
			e.job.erase("rider")
			g.GolemRide._off(g, g.GolemRide._open_side(g, e.pos), true)
			end(null, g, e)
		return
	if int(r["need"]) < CUTS and e.hp > int(FLOOR[arms(e)]) + 1:
		_wound(g, e, 10)
		g._float("Режь ещё!", at + Vector2(-40, -70), Color("ffc46a"))
		return
	e.job.erase("rider")
	sever(g, e)
	g.GolemRide._off(g, g.GolemRide._open_side(g, e.pos), true)
	g.hero.inv_t = maxf(g.hero.inv_t, 1.0)


# ---------- у друга по сети ----------

static func puppet(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var had: int = j.get("arms_was", arms(e))
	if arms(e) < had:
		torn(g, e, had)
	j["arms_was"] = arms(e)
	_stones(g, e, dt)
	_needles(g, e, dt)
	var was: String = j.get("was", "walk")
	if was != j["step"]:
		j["fx"] = false
		if j["step"] == "blink":
			_puff(g, e.pos)
	j["was"] = j["step"]
	if j["step"] == "hurl" and not j["fx"]:
		_hurl(g, e, 0.0, g.hero.pos - e.pos)


# ---------- камера ----------

static func close(g) -> Array:
	for e in g.enemies:
		if not e.job.has("witch") or e.dead or e.pos.distance_to(g.hero.pos) > 700.0:
			continue
		var up: float = e.job["z"]
		match String(e.job["step"]):
			"ridden": return [e.pos + Vector2(0, -150.0 - up), 1.22]
			"tow": return [e.pos + Vector2(0, -62.0 - 78.0 * (float(g.hero.ride["gait"]) if g.hero.ride != null and g.hero.ride.has("gait") else 0.0) - up), 1.22]
			"fall": return [e.pos + Vector2(0, -130.0 - up), 1.2]
			"lose":
				if e.job["t"] < LOSE - 0.25:
					return [e.pos + Vector2(0, -130.0 - up), 1.15]
	return []


# в кадре и вор, и она вместе с крыльями
static func eye(g, at: Vector2) -> Vector2:
	for e in g.enemies:
		if e.job.has("witch") and not e.dead and e.pos.distance_to(at) < 900.0:
			if not close(g).is_empty():
				return close(g)[0] + Vector2(0, 20)
			if e.job["step"] == "round":
				return at + Vector2(0, -40)
			var her: Vector2 = e.pos + Vector2(0, -120.0 - float(e.job["z"]) * 0.6)
			return at + (her - at).limit_length(560.0) * (0.52 if arms(e) == 2 else 0.40)
	return at


# ---------- рисование ----------

static func act(e, name: String) -> String:
	var tail := "" if arms(e) >= 4 else ("_3" if arms(e) == 3 else "_2")
	if Mob.strip("demon", name + tail) != null:
		return name + tail
	return name if Mob.strip("demon", name) != null else name + "_2"


static func _phase(t: float, wind: float, cut: float, all: float, a: int, b: int, n: int) -> int:
	if t < wind:
		return mini(a - 1, int(t / wind * a))
	if t < cut:
		return a + mini(b - a - 1, int((t - wind) / (cut - wind) * (b - a)))
	return b + mini(n - b - 1, int((t - cut) / maxf(0.01, all - cut) * (n - b)))


static func pose(e) -> Array:
	var j: Dictionary = e.job
	var t: float = j["t"]
	match String(j["step"]):
		"dive":
			var w: float = DIVE[0] * fast(e)
			if t < w:
				return [act(e, "dive"), mini(2, int(t / w * 3.5)), false]
			if t < w + DIVE[1]:
				return [act(e, "dive"), 4 + int(t * 20.0) % 2, false]
			return [act(e, "dive"), 6 + mini(2, int((t - w - DIVE[1]) / DIVE[2] * 3.0)), false]
		"skim": return [act(e, "fly"), int(t * 13.0), true]
		"claw": return [act(e, "claw"), int(t / CLAW * 8.99), false]
		"sting": return [act(e, "sting"), int(t / (STING * fast(e)) * 6.99), false]
		"hurl": return [act(e, "hurl"), int(t / HURL * 9.99), false]
		"cast": return [act(e, "cast"), _phase(t, 0.34, 0.74, CAST, 3, 6, 9), false]
		"clutch": return [act(e, "cast") if arms(e) != 2 else act(e, "pull"), _phase(t, 0.2, 1.05, CLUTCH, 3, 6, 9), false]
		"gust": return [act(e, "gust"), int(t / GUST * 7.99), false]
		"whirl": return [act(e, "whirl"), int(t * 20.0), true]
		"lose": return [act(e, "lose"), int(t / LOSE * 9.99), false]
		"pull": return [act(e, "pull"), int(e.t * 9.0), true]
		"tow": return [act(e, "tow"), int(t * 14.0), true]
		"fall": return ["fall_2", int(t / FALL * 11.99), false]
		"ridden":
			var flip: bool = Pix.Thief.facing(Vector2.from_angle(e.face))[1]
			return [act(e, "buck") if not bare(e) else "hug_2", clampi(roundi((float(j["lean"]) * (-1.0 if flip else 1.0) + 1.0) * 5.0), 0, 10), false]
		"soar": return [act(e, "fly"), int(t * 14.0), true]
		"round":
			for f in j["folk"]:
				if f["real"]:
					return _copy_pose(e, f)
	return [act(e, "fly" if e.moving and arms(e) != 2 and float(j["t"]) > 9.0 else "idle"), int(e.t * 10.0), true]


static func _copy_pose(e, f: Dictionary) -> Array:
	match String(f["st"]):
		"aim": return ["dive_2", mini(2, int(float(f["t"]) / 0.44 * 3.0)), false]
		"rush": return ["dive_2", 4 + int(float(f["t"]) * 20.0) % 2, false]
	return ["idle_2", int(e.t * 10.0 + float(f["a"]) * 3.0), true]


static func look(e) -> Vector2:
	return Vector2.DOWN if e.job["step"] == "whirl" else Vector2.from_angle(e.face)


# точка на картинке: 0 кончик хвоста, 2 его начало, 4 лопатка у крыла, 6 сердце, 8 и 10 кисти
static func _spot(e, k: int) -> Vector2:
	var p := pose(e)
	var up := Vector2(0, -float(e.job["z"]))
	if not Spots.AT.has(p[0]):
		return e.pos + up + Vector2(0, [-40, 0, -90, 0, -130, 0, -120, 0, -140, 0, -140][k])
	var side: Array = Pix.Thief.facing(look(e))
	var row: Array = Spots.AT[p[0]][side[0]]
	var q: Array = row[posmod(p[1], row.size()) if p[2] else clampi(p[1], 0, row.size() - 1)]
	var size: Array = Mob.SIZE["demon"]
	return e.pos + up + Vector2((float(q[k]) - size[0] * 0.5) * (-1.0 if side[1] else 1.0), float(q[k + 1]) - (size[1] - size[2] + 4)) * 1.5


# ступни вора, пока он режет крыло или висит на груди
static func seat(e) -> Vector2:
	return _spot(e, 6) + Vector2(0, 58) if bare(e) else _spot(e, 4) + Vector2(0, 20)


static func draw(g, e, at: Vector2, tint: Color) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	var step: String = j["step"]
	var z: float = j["z"]
	if step == "blink" and float(j["t"]) < BLINK * 0.7 or step == "melt":
		return
	Pix.shadow(c, e.pos + Vector2(0, -3), 62.0 if step == "round" else maxf(26.0, 58.0 - z * 0.22), 0.95 if step == "round" else 0.5)
	var off: Vector2 = g.hero.pos - e.pos
	var hid: bool = g.hero.ride == null and off.y < 2.0 and off.y > -170.0 and absf(off.x) < 70.0
	j["glass"] = move_toward(float(j.get("glass", 0.0)), 1.0 if hid else 0.0, 0.08)
	tint.a = 1.0 - 0.5 * float(j["glass"])
	if step == "fall" and float(j["t"]) > FALL * 0.7:
		tint.a = clampf((FALL - float(j["t"])) / (FALL * 0.3), 0.0, 1.0)
	if step == "round":                      # среди копий не выдать себя ничем, кроме тени
		tint = Color(0.96, 0.72, 0.90, tint.a) if e.flash <= 0.0 else tint
	var p := pose(e)
	var up: bool = rides(g, e) and j.has("rider")
	var behind: bool = up and (sin(e.face) < -0.25 if bare(e) else sin(e.face) > 0.6)
	if up and behind:
		_rider(g, g.hero.ride, e)
	Mob.draw(c, "demon", p[0], p[1], at - Vector2(0, z), look(e), tint, p[2])
	if arms(e) > 2 and step in ["skim", "tow"]:
		_tail(g, e, clampf(g.hero.ride["gait"], 0.0, 0.7) if up else 0.0, up)
	if up and not behind:
		_rider(g, g.hero.ride, e)


static func _draw_copy(g, c: CanvasItem, e, f: Dictionary) -> void:
	if f["gone"]:
		return
	var p := _copy_pose(e, f)
	var gap: Vector2 = g.hero.pos - f["pos"]
	Mob.draw(c, "demon", p[0], p[1], (f["pos"] as Vector2) - Vector2(0, f["z"]), Vector2.from_angle(f["face"]), Color(0.96, 0.72, 0.90, 0.5 if gap.y < 2.0 and gap.y > -170.0 and absf(gap.x) < 70.0 else 1.0), p[2])


static func _draw_shade(g, c: CanvasItem, e, s: Dictionary) -> void:
	if s["gone"]:
		return
	var at: Vector2 = s["pos"]
	var t: float = s["t"]
	var look_ := Vector2.from_angle(s["face"])
	var col := DUSK
	col.a *= clampf(t / 0.6, 0.0, 1.0) if s["st"] == "born" else 0.92 + 0.08 * sin(g.time * 13.0)
	var gap: Vector2 = g.hero.pos - at                 # вор за тенью: она просвечивает
	if gap.y < 4.0 and gap.y > -130.0 and absf(gap.x) < 60.0:
		col.a *= 0.5
	var hot := Color(3.0, 0.35, 0.6, 0.62 * col.a)
	var acts: Array = []
	var k := 1.0
	match String(s["kin"]):
		"dev":
			acts = ["dev", "lift", mini(3, int(t * 7.0)) if s["st"] == "aim" else (4 if s["st"] == "act" else 5), false] if s["st"] in ["aim", "act"] else ["dev", "idle", int(g.time * 8.0), true]
		"marid":
			acts = ["marid", "cast" if s["st"] == "act" else "idle", int(g.time * 9.0), true]
			k = 1.4
		"knight":
			var name: String = ["cutr", "cutl", "chopr"][mini(2, int(s["n"]))]
			if s["st"] == "aim":
				acts = ["knight", name, mini(2, int(t / 0.36 * 3.0)), false]
			elif s["st"] == "act":
				acts = ["knight", name, 3 + int(t / 0.16 * 2.0), false]
			else:
				acts = ["knight", "chopr" if s["st"] == "taut" else "idle", 6 + int(g.time * 9.0) % 4 if s["st"] == "taut" else int(g.time * 9.0), s["st"] != "taut"]
		"ajdaha":
			var tr: Array = s["trail"]
			for n in range(tr.size() - 1, 0, -2):
				var d: Vector2 = (tr[maxi(0, n - 2)] as Vector2) - (tr[mini(tr.size() - 1, n + 1)] as Vector2)
				var strip := Mob.strip("ajseg", "b%d" % clampi(5 - n / 8, 0, 6))
				if strip != null and d.length() > 0.1:
					var Aj = g.deep.Foes.Ajdaha
					var row := posmod(int(round((PI / 2.0 - d.angle()) / (TAU / 16.0))), 16)
					var seg: Vector2 = Aj.SEG
					c.draw_texture_rect_region(strip, Rect2(((tr[n] as Vector2) - Vector2(seg.x * 0.5, seg.y - float(Aj.FOOT) + 4.0) * float(Aj.K)).round(), seg * float(Aj.K)), Rect2(Vector2(0, row * seg.y), seg), col)
			acts = ["ajdaha", "lunge" if s["st"] == "act" else "idle", 4 if s["st"] == "act" else int(g.time * 9.0), s["st"] != "act"]
	at.y -= float(s["z"])
	for q: Vector2 in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3)]:      # алая кайма вокруг тёмной фигуры
		Mob.draw(c, acts[0], acts[1], acts[2], at + q, look_, hot, acts[3], k)
	Mob.draw(c, acts[0], acts[1], acts[2], at, look_, col, acts[3], k)


# ладонь вора в кадре: где от неё ступни
static func _under(g, face: float, name: String, f: int, f2 := -1) -> Vector2:
	var df: Array = Pix.Thief.facing(Vector2.from_angle(face))
	var a: Array = Pix.Hero3D.palm(df[0], name, f)
	var b: Array = Pix.Hero3D.palm(df[0], name, f2) if f2 >= 0 else a
	if a.is_empty() or b.is_empty():
		return Vector2(0, 58)
	var off := (Vector2(float(a[0]) + float(b[0]), float(a[1]) + float(b[1])) * 0.5 + Vector2(0.5, 0.5)) * 1.5 - Vector2(46.5, 90.0)
	return -Vector2(off.x * (-1.0 if df[1] else 1.0), off.y)


# хвост поверх подола: видно, за что хвататься и по чему лезет вор. Ниже рук он болтается свободно
static func _tail(g, e, from: float, hold := false) -> void:
	var c: CanvasItem = g.world
	var pts := PackedVector2Array()
	for k in 9:
		var u := lerpf(0.74, from, k / 8.0)
		var bow := 0.0 if hold else 15.0 * sin(float(e.t) * 7.0 - k * 0.7) * k / 8.0
		pts.append(deck(e, u) + Vector2(bow, bow * 0.5))
	var end: Vector2 = pts[8]
	var free := 34.0 + 70.0 * from if hold else 26.0
	var goal := Vector2(-cos(e.face) * free * 0.45, free)      # конец отстаёт от полёта
	var lash: Vector2 = e.job.get("lash", goal)
	if g.mode == "play":
		lash = lash.lerp(goal + Vector2(10.0 * sin(float(e.t) * 9.0), 0), 1.0 - exp(-7.0 * g.get_process_delta_time()))
	e.job["lash"] = lash
	for k in range(1, 5):
		var u := k / 4.0
		pts.append(end + Vector2(lash.x * u * u, lash.y * u))
	var n := pts.size()
	for part in 3:
		for k in n - 1:
			var w := lerpf(11.0, 5.0, float(k) / n)
			c.draw_line(pts[k] + (Vector2(-1.5, -1.5) if part == 2 else Vector2.ZERO), pts[k + 1] + (Vector2(-1.5, -1.5) if part == 2 else Vector2.ZERO), [Color("1a0d1e"), Color("6d4a70"), Color("c79ac0")][part], w + 4.0 if part == 0 else (w if part == 1 else 2.0))
			if part < 2:
				c.draw_circle(pts[k + 1], (w + 4.0 if part == 0 else w) * 0.5, [Color("1a0d1e"), Color("6d4a70")][part])
	var d := (pts[n - 1] - pts[n - 2]).normalized()      # жало
	var s := d.orthogonal()
	var at: Vector2 = pts[n - 1]
	c.draw_colored_polygon(PackedVector2Array([at - d * 6.0, at + s * 11.0, at + d * 24.0, at - s * 11.0]), Color("1a0d1e"))
	c.draw_colored_polygon(PackedVector2Array([at - d * 2.0, at + s * 7.0, at + d * 18.0, at - s * 7.0]), Color("ff5a70"))


# вор идёт за точкой мягко: при развороте и смене движения его не перебрасывает, а доносит
static func _glue(g, e, foot: Vector2, fast_ := 26.0) -> Vector2:
	var base: Vector2 = e.pos + Vector2(0, -float(e.job["z"]))
	var goal := foot - base
	var was: Vector2 = e.job.get("foot", goal)
	if was.distance_to(goal) > 190.0:
		was = goal
	if g.mode == "play":
		was = was.lerp(goal, 1.0 - exp(-fast_ * g.get_process_delta_time()))
	e.job["foot"] = was
	return (base + was).round()


static func _rider(g, r: Dictionary, e) -> void:
	var style: String = g._hero_style()
	var t: float = r["t"]
	var heart := bare(e)
	var face: float = e.face + PI if heart else e.face
	var at := _spot(e, 6) if heart else deck(e, clampf(r["gait"], 0.0, 1.0))
	match String(r["step"]):
		"mount":
			if t < CATCH:                    # присел, оттолкнулся, вытянулся в струну
				var f := mini(5, int(t / CATCH * 5.99))
				var k := clampf((t - 0.06) / (CATCH - 0.06), 0.0, 1.0)
				var from: Vector2 = r["from"]
				var goal := at + _under(g, face, "tailgrab", 6)
				var foot := from.lerp(goal, k * k * (2.0 - k)) + Vector2(0, -26.0 * sin(PI * k))
				e.job["foot"] = foot - (e.pos + Vector2(0, -float(e.job["z"])))
				g._spr_rig(style, (goal - from).angle() if k < 0.55 else face, "tailgrab", f, foot.round())
			else:                            # поймал: ноги уносит вперёд, назад, и он подтянулся
				var f := mini(13, 6 + int((t - CATCH) / (HOP - CATCH) * 7.99))
				g._spr_rig(style, face, "tailgrab", f, _glue(g, e, at + _under(g, face, "tailgrab", f), 40.0))
		"run":
			if float(r.get("hug", 0.0)) > 0.0:           # вираж: прижался всем телом
				var u := float(r["hug"])
				var f := int(u * 22.0) if u < 0.18 else 4 + int(u * 12.0) % 4
				g._spr_rig(style, face, "tailhug", f, _glue(g, e, at + _under(g, face, "tailhug", f)))
			elif r.get("phase", "lull") == "push" or r.get("phase", "lull") == "warn" and r.get("kin", "") == "wall":      # мотает: держится одной рукой
				var tilt: float = clampf(float(r["slip"]) * 0.8 + float(r["lean"]), -1.0, 1.0) * (1.0 if Pix.Thief.facing(Vector2.from_angle(face))[1] else -1.0)
				var f := clampi(roundi((tilt + 1.0) * 5.0), 0, 10)
				g._spr_rig(style, face, "dangle", f, _glue(g, e, at + _under(g, face, "dangle", f)))
			else:                            # перехватывает рука за рукой: сколько пролез, столько и перебрал
				var f := int(float(r["gait"]) * 62.0) % 12
				g._spr_rig(style, face, "tailclimb", f, _glue(g, e, at + _under(g, face, "tailclimb", 0, 6) + Vector2(0, 2.0 * sin(t * 5.0) if not r.get("busy", true) else 0.0)))
		"haul":                              # подтянулся, закинул ногу, встал на спину
			var k := clampf(t / HAUL, 0.0, 1.0)
			var goal := (deck(e, 1.0) + _under(g, face, "tailtop", 0)).lerp(seat(e) + Vector2(0, 8), smoothstep(0.1, 0.8, k)) + Vector2(0, -16.0 * sin(PI * k))
			g._spr_rig(style, face, "tailtop", mini(11, int(k * 11.99)), _glue(g, e, goal, 30.0))
		_:
			if heart:
				g.deep.Foes.Knight.dangle(g, r, face, at, r["step"] == "stab")
				return
			var f: int = clampi(roundi((clampf(float(r["slip"]) * 1.2 + float(r["lean"]) * 0.35, -1.0, 1.0) * (-1.0 if cos(e.face) < 0.0 else 1.0) + 1.0) * 5.0), 0, 10)
			var p := ["", 0, "plunge", mini(10, int(t / g.GolemRide.STAB * 11.0))] if r["step"] == "stab" else ["", 0, "cling", f]
			g.GolemRide._thief(g, r, p, _glue(g, e, seat(e) + Vector2(roundf(float(r["slip"]) * 15.0), 8.0), 34.0))


# на полу: куда ударит
static func low(g, e) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	var t: float = j["t"]
	var red := Color(1.0, 0.16, 0.26, 0.40)
	var rim := Color("ff6a80")
	for l in j["rags"]:                      # оторванное крыло падает и остаётся лежать
		l["t"] += g.get_process_delta_time() if g.mode == "play" else 0.0
		var u := clampf(float(l["t"]) / 0.7, 0.0, 1.0)
		var at: Vector2 = (l["from"] as Vector2).lerp(l["to"], u) + Vector2(0, -130.0 * (1.0 - u) - 40.0 * sin(PI * u))
		Mob.draw(c, "demon", "wing", 7 if u >= 1.0 else int(u * 13.0) % 7, at, Vector2.DOWN if not l["left"] else Vector2(0.7, 0.7), Color.WHITE)
	var lane := func(from: Vector2, d: Vector2, far: float, half: float, u: float) -> void:
		var n := d.orthogonal() * half
		var to := from + d * far
		c.draw_colored_polygon(PackedVector2Array([from + n, from - n, to - n, to + n]), Color(red, 0.18))
		var mid := from + d * far * clampf(u, 0.05, 1.0)
		c.draw_colored_polygon(PackedVector2Array([from + n, from - n, mid - n, mid + n]), red)
		c.draw_line(from + n, to + n, rim, 2.0)
		c.draw_line(from - n, to - n, rim, 2.0)
	var cone := func(from: Vector2, a: float, far: float, half: float, u: float) -> void:
		for part in 2:
			var pts := PackedVector2Array([from])
			for k in 13:
				pts.append(from + Vector2.from_angle(a - half + k * half * 2.0 / 12.0) * far * (1.0 if part == 0 else clampf(u, 0.12, 1.0)))
			c.draw_colored_polygon(pts, Color(red, 0.18) if part == 0 else red)
	match String(j["step"]):
		"dive":
			var w: float = DIVE[0] * fast(e)
			if t < w:
				lane.call(e.pos, Vector2.from_angle(e.face), RUSH * DIVE[1], 40.0, t / w)
		"claw":
			if t < 0.56:
				cone.call(e.pos, e.face, 126.0, 1.1, t / 0.33 if t < 0.33 else (t - 0.33) / 0.23)
		"sting":
			if t < 0.32:
				lane.call(e.pos, Vector2.from_angle(e.face), 196.0, 16.0, t / 0.32)
		"gust":
			if t < 0.40:
				cone.call(e.pos, e.face, 290.0, 0.9, t / 0.40)
		"whirl":
			c.draw_circle(e.pos, WHIRL_R, Color(red, 0.13 if t < 0.36 else 0.22))
			c.draw_arc(e.pos, WHIRL_R, 0.0, TAU, 40, Color(rim, 0.7), 3.0)
		"clutch":
			_hand(c, j["spot"], t)
		"blink":
			var at: Vector2 = j["spot"]
			c.draw_arc(at, 34.0 + 10.0 * sin(t * 30.0), 0.0, TAU, 28, rim, 3.0)
	for r in j["rocks"]:
		if r["st"] == "fly":
			var far := 78.0 if r["big"] else 46.0
			c.draw_circle(r["to"], far, Color(red, 0.16))
			c.draw_circle(r["to"], far * clampf(float(r["t"]) / 0.46, 0.0, 1.0), red)
			c.draw_arc(r["to"], far, 0.0, TAU, 32, rim, 2.0)
		Pix.shadow(c, r["pos"], 20.0 if r["big"] else 13.0, 0.4)
	for f in j["folk"]:
		if not f["gone"] and f["st"] == "aim":
			lane.call(f["pos"], (g.hero.pos - (f["pos"] as Vector2)).normalized(), 340.0, 26.0, float(f["t"]) / 0.44)
	for s in j["shades"]:
		var at: Vector2 = s["pos"]
		if s["st"] == "aim":
			match String(s["kin"]):
				"dev":
					c.draw_circle(s["to"], 104.0, Color(red, 0.2))
					c.draw_arc(s["to"], 104.0, 0.0, TAU, 40, rim, 3.0)
				"knight": cone.call(at, s["face"], 150.0, 1.0 if int(s["n"]) < 2 else 0.45, float(s["t"]) / 0.4)
				"ajdaha": lane.call(at, Vector2.from_angle(s["face"]), 700.0, 38.0, float(s["t"]) / 0.7)
		elif s["kin"] == "dev" and s["st"] == "act":
			c.draw_circle(s["to"], 104.0, Color(red, 0.32))
			c.draw_arc(s["to"], 104.0, 0.0, TAU, 40, rim, 3.0)
		for r in s["rings"]:
			if float(r["r"]) < 330.0:
				c.draw_arc(r["pos"], r["r"], 0.0, TAU, 64, Color(1.0, 0.2, 0.3, 0.5), 20.0)
				c.draw_arc(r["pos"], r["r"], 0.0, TAU, 64, PALE, 4.0)


# пять алых пальцев вокруг вора сжимаются
static func _hand(c: CanvasItem, at: Vector2, t: float) -> void:
	var shut := clampf((t - 0.82) / 0.14, 0.0, 1.0)
	var r := lerpf(62.0, 14.0, shut)
	c.draw_circle(at, 62.0, Color(1.0, 0.16, 0.26, 0.14 + 0.2 * clampf(t / 0.68, 0.0, 1.0)))
	c.draw_arc(at, 62.0, 0.0, TAU, 40, Color("ff6a80"), 3.0 if t < 0.68 else 5.0)
	if t > 1.2:
		return
	for k in 5:
		var a := -PI * 0.5 + (k - 2) * 0.75 + (PI if k == 0 else 0.0) * 0.0
		if k == 4:
			a = PI * 0.62
		var d := Vector2.from_angle(a) * Vector2(1.0, 0.62)
		var high := 26.0 + 52.0 * clampf(t / 0.5, 0.0, 1.0)
		var pts := PackedVector2Array([at + d * 66.0, at + d * 70.0 + Vector2(0, -high * 0.5), at + d * (52.0 * (1.0 - shut) + 12.0) + Vector2(0, -high), at + d * r + Vector2(0, -high * (0.86 - 0.4 * shut))])
		c.draw_polyline(pts, Color(1.0, 0.16, 0.28, 0.35), 15.0)
		c.draw_polyline(pts, Color("ff3d52"), 7.0)
		c.draw_polyline(pts, PALE, 2.0)


# поверх темноты: нити, иглы, камни в алом мареве, горящие глаза
static func high(g, c: CanvasItem) -> void:
	for e in g.enemies:
		if not e.job.has("witch") or e.dead:
			continue
		var j: Dictionary = e.job
		for r in j["rocks"]:
			if r["st"] == "gone":
				continue
			_boulder(c, (r["pos"] as Vector2) - Vector2(0, float(r["z"]) + 14.0), 21.0 if r["big"] else 13.0, r["a"], clampf(float(r["z"]) / 60.0, 0.2, 1.0))
		for d in j["darts"]:
			var v: Vector2 = (d["vel"] as Vector2).normalized()
			var at: Vector2 = (d["pos"] as Vector2) + Vector2(0, -26)
			c.draw_line(at - v * 17.0, at + v * 9.0, Color(1.0, 0.16, 0.28, 0.35), 9.0)
			c.draw_line(at - v * 13.0, at + v * 9.0, RED, 4.0)
			c.draw_line(at - v * 4.0, at + v * 10.0, Color("fff0f0"), 2.0)
		for s in j["shades"]:
			if not s["gone"]:
				_thread(g, c, e, s)
		for q in j["sparks"]:
			var u := clampf(float(q["t"]) / 0.34, 0.0, 1.0)
			var to := _spot(e, 6)
			var at: Vector2 = ((q["from"] as Vector2) + Vector2(0, -40)).lerp(to, u)
			c.draw_line((q["from"] as Vector2).lerp(to, maxf(0.0, u - 0.3)) + Vector2(0, -40.0 * (1.0 - u)), at, PALE, 4.0)
			c.draw_circle(at, 13.0, Color(1.0, 0.2, 0.3, 0.6))
			c.draw_circle(at, 7.0, Color("fff0f0"))
		if way_up(e) and g.hero.ride == null and g.hero.pos.distance_to(e.pos) < 420.0:
			var at := _spot(e, 6 if bare(e) else 0)
			var beat := 0.5 + 0.5 * sin(g.time * 12.0)
			c.draw_arc(at, 17.0 + 6.0 * beat, 0.0, TAU, 24, GOLD, 4.0)
		if rides(g, e) and g.hero.ride["step"] == "run":
			_prompt(g, c, g.hero.ride, e)


static func _thread(g, c: CanvasItem, e, s: Dictionary) -> void:
	var tight: bool = s["st"] == "taut" or s["kin"] == "marid" and s["st"] == "act" and int(s["n"]) == 1
	var seg := strand(e, s)
	var hand := _spot(e, 8 if (s["pos"] as Vector2).x < e.pos.x else 10)
	var low_: Vector2 = seg[0] + Vector2(0, -30.0 - float(s["z"]))
	var far: Vector2 = seg[1] + Vector2(0, -34)
	var pts := PackedVector2Array()
	if tight:                                # нить легла низко через зал, её видно всю
		for k in 13:
			pts.append(low_.lerp(far, k / 12.0) + Vector2(0, sin(g.time * 60.0 + k * 2.0) * 1.6))
		pts.append(hand)
		var beat := 0.5 + 0.5 * sin(g.time * 18.0)
		c.draw_polyline(pts, Color(1.0, 0.18, 0.3, 0.30 + 0.2 * beat), 15.0)
		c.draw_polyline(pts, RED, 5.0)
		c.draw_polyline(pts, Color("fff0f0"), 2.0)
		var left: float = 1.0 - clampf(float(s["t"]) / float(TAUT[s["kin"]]), 0.0, 1.0) if s["st"] == "taut" else 1.0
		for k in 3:                          # золотые метки: режь здесь. Гаснут вместе с нитью
			var at := low_.lerp(far, 0.22 + 0.28 * k)
			c.draw_arc(at, 10.0 + 4.0 * beat, 0.0, TAU * left, 20, GOLD, 4.0)
		return
	var top: Vector2 = seg[0] + Vector2(0, -150.0 - float(s["z"]))
	for part in 3:
		pts = PackedVector2Array()
		var a := top + Vector2((part - 1) * 26.0, 30.0 * absf(part - 1.0))
		for k in 11:
			var u := k / 10.0
			pts.append(a.lerp(hand, u) + Vector2(sin(u * 7.0 + g.time * 3.0 + part) * 7.0 * sin(PI * u), sin(PI * u) * (26.0 + 8.0 * part)))
		c.draw_polyline(pts, Color(1.0, 0.18, 0.3, 0.16), 6.0)
		c.draw_polyline(pts, Color(1.0, 0.24, 0.34, 0.62), 1.6)


static func _boulder(c: CanvasItem, at: Vector2, r: float, a: float, hot: float) -> void:
	c.draw_circle(at, r * 1.7, Color(1.0, 0.14, 0.26, 0.20 * hot))
	var pts := PackedVector2Array()
	for k in 8:
		pts.append(at + Vector2.from_angle(a + k * TAU / 8.0) * r * [1.0, 0.82, 1.08, 0.9, 1.05, 0.8, 1.0, 0.88][k])
	c.draw_colored_polygon(pts, Color("2a2030"))
	var inn := PackedVector2Array()
	for q in pts:
		inn.append(at + (q - at) * 0.84)
	c.draw_colored_polygon(inn, Color("6e6478"))
	c.draw_colored_polygon(PackedVector2Array([at, at + (pts[5] - at) * 0.84, at + (pts[6] - at) * 0.84, at + (pts[7] - at) * 0.84]), Color("948a9c"))
	c.draw_polyline(PackedVector2Array([at + (pts[1] - at) * 0.8, at, at + (pts[4] - at) * 0.7]), Color(1.0, 0.24, 0.36, hot), 2.5)


static func _prompt(g, c: CanvasItem, r: Dictionary, e) -> void:
	var at := deck(e, clampf(r["gait"], 0.0, 1.0)) + Vector2(0, -10)
	var bar := Rect2(at + Vector2(-46, 78), Vector2(92, 9))      # сколько осталось лезть
	c.draw_rect(bar.grow(2.0), Color(0.08, 0.05, 0.07, 0.9))
	c.draw_rect(Rect2(bar.position, Vector2(92.0 * clampf(r["gait"], 0.0, 1.0), 9)), GOLD)
	if r["phase"] == "lull":
		g.GolemRide._key(c, at + Vector2(62, -16), "W", GOLD, g.inp["move"].y < -0.3)
		return
	if r["kin"] == "spin":
		g.GolemRide._key(c, at + Vector2(0, -84), "Замри!", Color("ff8a8a") if g.inp["move"].y < -0.3 else Color("8ff0c8"), false)
		return
	var s := -float(r["side"])
	g.GolemRide._key(c, at + Vector2(s * 62.0, -16), "D" if s > 0.0 else "A", Color("8ff0c8") if float(r["grip"]) == s else GOLD, float(r["grip"]) == s)
	var tip := at + Vector2(s * 96.0 + s * 5.0 * sin(g.time * 14.0), -16)
	c.draw_colored_polygon(PackedVector2Array([tip + Vector2(-s * 10.0, -11), tip + Vector2(s * 7.0, 0), tip + Vector2(-s * 10.0, 11)]), GOLD)
	var wall := at + Vector2(-s * 74.0, -16)      # с этой стороны стена
	for k in 3:
		c.draw_rect(Rect2(wall + Vector2(-7, -34 + k * 24), Vector2(14, 20)), Color("8a7a90"))
		c.draw_rect(Rect2(wall + Vector2(-7, -34 + k * 24), Vector2(14, 20)), Color("ff6a80"), false, 2.0)


static func lights(g, e, out: Array) -> void:
	var j: Dictionary = e.job
	if j["step"] == "melt":
		return
	var add := func(p: Vector2, r: float, k: float, col: Color) -> void:
		var at: Vector2 = p - g.cam_view
		out.append([Vector4(at.x, at.y, r, k), Color(col, 0.0)])
	var her: Vector2 = e.pos + Vector2(0, -110.0 - float(j["z"]))
	if j["step"] == "round":                 # у всех пятерых свет один: выдаёт только тень на полу
		for f in j["folk"]:
			if not f["gone"]:
				add.call((f["pos"] as Vector2) + Vector2(0, -70), 250.0, 1.0, Color(1.0, 0.52, 0.60))
				add.call((f["pos"] as Vector2) + Vector2(0, 4), 130.0, 0.85, Color(1.0, 0.48, 0.56))
		return
	add.call(her + Vector2(0, -60), 380.0, 1.15, Color(1.0, 0.60, 0.66))
	add.call(e.pos + Vector2(0, -10), 190.0, 0.5, Color(1.0, 0.45, 0.55))
	if rides(g, e):                          # вор без факела: светит ему она сама
		add.call(her + Vector2(0, -60) if not j.has("foot") else e.pos + Vector2(0, -float(j["z"]) - 40.0) + (j["foot"] as Vector2), 150.0, 1.0, Color(1.0, 0.78, 0.74))
	for s in j["shades"]:
		add.call((s["pos"] as Vector2) + Vector2(0, -60), 210.0, 0.7, Color(1.0, 0.36, 0.48))
