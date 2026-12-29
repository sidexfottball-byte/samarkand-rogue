extends RefCounted
# Четырёхрукий рыцарь, хозяин двенадцатого яруса, четвёртый слуга Нигоры. Переделан по слову автора 29.12. Зовёт deep_foes.gd, картинки: tools/blender/knight.py.
# Один на один: ни огня, ни подмоги, ни столбов. Дерётся быстро, связками: сабли, выпад, щит, нога, кулак, шлем.
# Латы удар не берут. Ранить его можно, только пока он увяз, и каждая рука отдельная задача:
#   4 руки, 3 руки   рубанул сверху и промазал — сабля застряла в полу. E: взбежать по клинку на плечо и перерезать ремни (ЛКМ три раза). Рука падает.
#   2 руки           щит летает бумерангом. Отбил его вовремя два раза — щит срезает руку хозяину.
#   1 рука           цепь. Попала — тянет вора под удар. Промахнулась — застряла где угодно. E: пробежать по цепи до шлема и бить в щель для глаз.
# Пока он дёргает застрявшее, можно и просто бить: жизнь убывает, но рука держится до конца своей доли.
const Mob := preload("res://mob3d.gd")
const Pix := preload("res://pix.gd")
const Spots := preload("res://knight_spots.gd")
const NAME := "Четырёхрукий рыцарь"
const FULL := 200
const FLOOR := {4: 160, 3: 120, 2: 80, 1: 0}      # ниже этого жизнь не опустится, пока цела рука
# замах, сколько бьёт, выход; докуда, полуугол, рывок вперёд, отброс
const MOVES := {
	"cutr": [0.33, 0.10, 0.20, 152.0, 1.0, 330.0, 240.0], "cutl": [0.33, 0.10, 0.20, 152.0, 1.0, 330.0, 240.0],
	"stabr": [0.40, 0.16, 0.24, 176.0, 0.34, 560.0, 380.0], "stabl": [0.40, 0.16, 0.24, 176.0, 0.34, 560.0, 380.0],
	"chopr": [0.52, 0.10, 0.0, 150.0, 0.42, 260.0, 300.0], "chopl": [0.52, 0.10, 0.0, 150.0, 0.42, 260.0, 300.0],
	"punch": [0.32, 0.10, 0.20, 112.0, 0.8, 380.0, 560.0], "kick": [0.30, 0.10, 0.24, 118.0, 0.55, 300.0, 700.0],
	"fist": [0.28, 0.10, 0.18, 118.0, 0.65, 400.0, 380.0], "head": [0.42, 0.12, 0.30, 116.0, 0.7, 470.0, 620.0]}
const COMBOS := {
	4: [["cutr", "cutl", "kick"], ["cutl", "cutr", "chopr"], ["stabr", "punch"], ["toss"], ["kick", "stabr", "chopr"], ["whirl"], ["punch", "cutl", "chopr"]],
	3: [["cutl", "punch", "kick"], ["punch", "cutl", "chopl"], ["stabl", "kick"], ["toss"], ["kick", "chopl"], ["whirl"], ["stabl", "punch", "chopl"]],
	2: [["toss"], ["punch", "fist", "kick"], ["kick", "head"], ["toss"], ["whirl"], ["fist", "punch", "head"], ["spin"]],
	1: [["fist", "kick", "head"], ["whirl"], ["kick", "fist"], ["spin"], ["whirl"], ["head", "fist"]]}
const STUCK := 3.0                   # столько вытаскивает саблю
const JAB := 0.95                    # и всё это время бьёт щитом
const RIP := 0.32
const TOSS := 0.74
const SPIN := 0.72                   # раскручивает било
const FLY := 1250.0
const LONG := 600.0
const TUG := {4: 1.7, 3: 1.7, 2: 1.9, 1: 3.6}
const MILL := 1.5
const MILL_R := 126.0
const DISC := 650.0
const LOSE := 1.15
const FALL := 1.35
const GRAB := 104.0
const HOP := 0.26
const CUTS := 3                      # столько раз резать ремни
const EYES := 4                      # столько ударов в щель за один раз
const TIME := 6.5
const GOLD := Color("ffe08a")
const SAY := {3: "Руку? У меня их ещё три!", 2: "Щита хватит и на тебя!", 1: "Одной хватит… с цепью!"}


static func warm() -> void:
	Mob.warm("knight")


# wide — сколько рук цело (имя общее с сетью); spot — где застрял клинок или било; to — где щит в полёте
static func setup(e) -> void:
	e.job.merge({"knight": true, "wide": 4, "loose": false, "bag": [], "queue": [], "fx": false, "n": 0, "spot": e.pos, "to": e.pos, "disc": {}, "limbs": [], "dent": 0, "lean": 0.0, "stop": 0.0}, true)
	e.hp = FULL
	e.job["full"] = FULL


static func _to(e, step: String) -> void:
	e.job["step"] = step
	e.job["t"] = 0.0
	e.job["hit"] = false
	e.job["fx"] = false


static func arms(e) -> int: return int(e.job["wide"])
static func fast(e) -> float: return 1.0 - 0.05 * (4 - arms(e))      # чем меньше рук, тем злее
static func rides(g, e) -> bool: return g.hero.ride != null and g.hero.ride.get("golem") == e


# увяз: в эти секунды его можно ранить
static func open(_g, e) -> bool:
	return e.job["step"] in ["stuck", "tug"]


static func think(F, g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	for l in j["limbs"]:
		l["t"] += dt
	F._watch(g, j, dt)
	if j["step"] == "fall":
		if j["t"] > FALL:
			_burst(g, e)
			F.crumble(g, e)
		return
	_fly(g, e, dt)
	if j.has("rider"):
		if rides(g, e) and not h.dead:
			if j["step"] == "ridden":
				_buck(g, e, dt)
			else:
				j["t"] = minf(j["t"], 0.3)       # вор ещё бежит по клинку или цепи: рыцарь не успел опомниться
			return
		j.erase("rider")
		_to(e, "walk")
	if h.dead:
		return
	var to: Vector2 = h.pos - e.pos
	var turn := func(rate: float) -> void:
		e.face = rotate_toward(e.face, to.angle(), rate * dt)
	var step: String = j["step"]
	if MOVES.has(step):
		_move(F, g, e, dt, to)
		return
	match step:
		"walk":
			turn.call(7.0)
			if to.length() > 96.0:
				F._walk(g, e, to.normalized() * (168.0 + 14.0 * (4 - arms(e))), dt, true)
			if j["t"] > (0.34 if to.length() < 220.0 else 0.6) * fast(e):
				_pick(g, e, to)
		"stuck":
			_stuck(F, g, e, to)
		"rip":
			if j["t"] > RIP:
				_next(e)
		"toss":
			turn.call(6.0 if j["t"] < TOSS * 0.7 else 1.0)
			if j["t"] > TOSS * (0.6 if arms(e) > 2 else 0.5) and not j["fx"]:
				j["fx"] = true
				_send(g, e, to)
			if j["t"] > TOSS:
				_next(e)
		"whirl":
			if j["t"] < SPIN * 0.72:
				turn.call(8.0)
				j["dir"] = Vector2.from_angle(e.face)
				if to.length() < 230.0:
					e.pos = g._slide(e.pos, -to.normalized() * 230.0 * dt, 13.0)
			if fmod(j["t"], 0.2) < dt:
				g._sfx("whip", e.pos, -6.0)
			if j["t"] > SPIN:
				_to(e, "throw")
				j["spot"] = e.pos + (j["dir"] as Vector2) * 46.0
				g._sfx("whip", e.pos, 3.0)
				g._sfx("chain", e.pos, 2.0)
		"throw":
			_ball(F, g, e, dt)
		"yank":
			_yank(g, e, dt, to)
		"tug":
			if fmod(j["t"], 0.42) < dt:
				g._sfx("chain", e.pos, -3.0)
				g.fx.stones(j["spot"], 2, g.fx.ground(g, j["spot"]), 0.5, Vector2.ZERO, 3.0)
			if arms(e) > 1 or j["t"] < 0.3 or to.length() > 104.0 or absf(angle_difference(e.face, to.angle())) > 0.8:
				j["stop"] = 0.0
			else:
				j["stop"] = float(j["stop"]) + dt           # стал прямо перед ним: получит ногой, цепь ноге не мешает
				if j["stop"] > 0.7:
					j["stop"] = 0.0
					_thump(g, e, 118.0)
					j["hit"] = false
					if to.length() < 118.0:
						F._bite(g, e, e.pos)
						_push(g, e, 600.0)
			if j["t"] > float(TUG[arms(e)]):
				g._sfx("chain", e.pos, 3.0)
				g.fx.stones(j["spot"], 8, g.fx.ground(g, j["spot"]), 0.8, Vector2.ZERO, 4.0)
				_to(e, "reel")
		"reel":
			j["spot"] = (j["spot"] as Vector2).move_toward(e.pos + Vector2.from_angle(e.face) * 30.0, FLY * 1.2 * dt)
			if (j["spot"] as Vector2).distance_to(e.pos) < 48.0 or j["t"] > 0.9:
				_next(e)
		"spin":
			F._walk(g, e, to.normalized() * 205.0, dt, true)
			e.face = wrapf(e.face + 14.0 * dt, -PI, PI)
			if fmod(j["t"], 0.22) < dt:
				g._sfx("whip", e.pos, -1.0)
				g.fx.puff(e.pos + Vector2(g.fx.r(-60, 60), g.fx.r(-20, 30)), Vector2(0, -20), 0.5, Color(g.fx._dusty(g, e.pos), 0.6), false)
			if j["t"] > 0.4 and to.length() < MILL_R and not j["hit"]:
				F._bite(g, e, e.pos)
				_push(g, e, 420.0)
			if j["t"] > MILL + 0.4:
				e.face = to.angle()
				_next(e)
		"lose":
			if j["t"] > 0.5 and not j["fx"]:
				j["fx"] = true
				g._sfx("roar", e.pos, 1.0)
				g.fx.roar(g, e.pos)
				g.shake = maxf(g.shake, 0.5)
				g._float(SAY[arms(e)], e.pos + Vector2(-110, -206), Color("ff9a6a"))
			if j["t"] > LOSE:
				_to(e, "walk")
		_:
			_to(e, "walk")


# следующий удар связки, сразу
static func _next(e) -> void:
	var j: Dictionary = e.job
	_to(e, "walk" if j["queue"].is_empty() else String(j["queue"].pop_front()))


static func _pick(g, e, to: Vector2) -> void:
	var j: Dictionary = e.job
	var far := to.length()
	if j["loose"]:                           # щит в полёте: бьёт тем, что в руках
		if far < 210.0:
			j["queue"] = ["kick"] if arms(e) == 3 else (["cutl", "kick"] if arms(e) == 4 else ["fist", "kick"])
			_next(e)
		return
	for tries in 8:
		if j["bag"].is_empty():
			j["bag"] = COMBOS[arms(e)].duplicate()
			j["bag"].shuffle()
			if arms(e) > 2:                  # сначала покажет, как дерётся, и только потом рубанёт в пол: иначе рука падает на пятой секунде
				j["bag"].sort_custom(func(a, b): return String(a[-1]).begins_with("chop") and not String(b[-1]).begins_with("chop"))
				j["bag"].insert(randi_range(2, 3), j["bag"].pop_front())
		var way: Array = j["bag"].pop_back()
		var first: String = way[0]
		if first in ["toss", "whirl"]:
			if not g._los(e.pos, g.hero.pos) or far > 620.0:
				continue
			g._sfx("chain" if first == "whirl" else "dev_draw", e.pos)
		elif far > (330.0 if first.begins_with("stab") else 215.0):
			j["bag"].push_front(way)
			if tries > 2:
				return
			continue
		j["queue"] = way.duplicate()
		_next(e)
		return


static func _move(F, g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	var step: String = j["step"]
	var m: Array = MOVES[step]
	var w: float = m[0] * fast(e)
	var t: float = j["t"]
	if t < w * 0.75:
		e.face = rotate_toward(e.face, to.angle(), 9.0 * dt)
	var run: bool = t > w * 0.45 and t < w + float(m[1])
	if run and to.length() > 78.0:
		e.pos = g._slide(e.pos, Vector2.from_angle(e.face) * float(m[5]) * dt, 13.0)
		e.moving = true
	if t > w and not j["fx"]:
		j["fx"] = true
		swish(g, e)
	if t > w and t < w + float(m[1]) and not j["hit"]:
		if to.length() < 36.0 or to.length() < float(m[3]) and absf(angle_difference(e.face, to.angle())) < float(m[4]):
			var was: int = g.hero.hp
			F._bite(g, e, e.pos)
			if g.hero.hp < was or j["hit"]:
				_push(g, e, m[6])
	if t > w + float(m[1]) + float(m[2]) * fast(e):
		if step.begins_with("chop"):
			if j["hit"]:
				_to(e, "rip")
			else:                                # мимо: клинок в полу
				_to(e, "stuck")
				j["queue"] = []
				j["n"] = 0
				jam(g, e)
			return
		_next(e)


static func _push(g, e, speed: float) -> void:
	if g.hero.ride == null and not g.hero.dead:
		g.hero.kb = (g.hero.pos - e.pos).normalized() * speed


static func tip(e) -> Vector2: return e.pos + Vector2.from_angle(e.face) * 92.0


# сабля в полу
static func jam(g, e) -> void:
	e.job["spot"] = tip(e)
	g._sfx("golem_pierce", e.pos, 2.0)
	g.fx.stones(tip(e), 9, g.fx.ground(g, tip(e)), 0.9, Vector2.ZERO, 5.0)
	g.fx.mark(g, "crack", tip(e), g.fx.ground(g, tip(e)), 26.0)
	g.shake = maxf(g.shake, 0.35)
	g._float("Застряла!", tip(e) + Vector2(-40, -60), GOLD)


static func _stuck(F, g, e, to: Vector2) -> void:
	var j: Dictionary = e.job
	if j["t"] > STUCK:
		g._sfx("golem_heave", e.pos)
		g.fx.stones(j["spot"], 6, g.fx.ground(g, j["spot"]), 0.7, Vector2.UP, 4.0)
		_to(e, "rip")
		return
	var beat := fmod(j["t"], JAB)
	if int(j["t"] / JAB) != int(j["n"]):
		j["n"] = int(j["t"] / JAB)
		j["hit"] = false
		j["fx"] = false
	if j["t"] > 0.6 and beat > 0.52 and beat < 0.64:
		if not j["fx"]:
			j["fx"] = true
			_thump(g, e, 104.0)
		if to.length() < 104.0 and absf(angle_difference(e.face, to.angle())) < 0.9 and not j["hit"]:
			F._bite(g, e, e.pos)
			if j["hit"]:
				_push(g, e, 420.0)


# дуги и звук у каждого удара свои
static func swish(g, e) -> void:
	var step: String = e.job["step"]
	var a: float = e.face
	match step:
		"cutr", "cutl":
			g._sfx("sw_blade", e.pos, 1.0)
			g.fx.smear.swing(g, e, "knight", 152.0, a, 2.0, 1.0 if step == "cutl" else -1.0, 0.2, 46.0)
		"stabr", "stabl":
			g._sfx("sw_heavy", e.pos, 1.0)
			g.fx.smear.stab(g, e, "knight", 186.0, a, 0.2, 44.0)
			g.fx.ring_dust(e.pos, 5, 90.0, g.fx._dusty(g, e.pos))
		"chopr", "chopl":
			g._sfx("sw_heavy", e.pos, 2.0)
			g._sfx("slam", e.pos, -4.0)
			g.fx.smear.chop(g, e, "knight", 150.0, a, 0.8, 0.22, 46.0)
			g.shake = maxf(g.shake, 0.3)
		_:
			_thump(g, e, float(MOVES[step][3]))


static func _thump(g, e, far: float) -> void:
	g._sfx("sw_heavy", e.pos)
	g._sfx("golem_step", e.pos, 1.0)
	g.fx.smear.stab(g, e, "boot", far, e.face, 0.16, 40.0)
	g.fx.ring_dust(e.pos + Vector2.from_angle(e.face) * 40.0, 4, 80.0, g.fx._dusty(g, e.pos))
	g.shake = maxf(g.shake, 0.14)


# ---------- цепь ----------

static func _ball(F, g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var d: Vector2 = j["dir"]
	for part in 2:
		var at: Vector2 = j["spot"] + d * FLY * dt * 0.5
		if g._blocked(at, 6.0) or at.distance_to(e.pos) > LONG:
			_to(e, "tug")
			j["stop"] = 0.0
			bite_stone(g, e)
			return
		j["spot"] = at
		if at.distance_to(g.hero.pos) < 36.0 and not g._rolled_away() and g.hero.inv_t <= 0.0 and g.hero.ride == null:
			F._bite(g, e, at)
			_to(e, "yank")
			g._sfx("chain", at, 4.0)
			g._float("Поймал!", at + Vector2(-34, -100), Color("ff9a8a"))
			return


# било ушло в пол или в стену
static func bite_stone(g, e) -> void:
	var at: Vector2 = e.job["spot"]
	g._sfx("smash", at, 1.0)
	g._sfx("chain", at, 4.0)
	g.fx.stones(at, 12, g.fx.ground(g, at), 0.9, -(e.job["dir"] as Vector2), 5.0)
	g.fx.mark(g, "crack", at, g.fx.ground(g, at), 30.0)
	g.shake = maxf(g.shake, 0.45)
	g._float("Цепь застряла!", at + Vector2(-60, -74), GOLD)


# тянет пойманного к себе и сразу бьёт
static func _yank(g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	h.kb = Vector2.ZERO
	if to.length() > 88.0:
		h.pos = g._slide(h.pos, -to.normalized() * minf(720.0 * dt, to.length() - 86.0), 13.0)
	j["spot"] = h.pos
	e.face = to.angle()
	if to.length() <= 92.0 or j["t"] > 0.75:
		j["queue"] = ["head"] if arms(e) == 1 else ["kick"]
		_next(e)


# ---------- щит-бумеранг ----------

static func _send(g, e, to: Vector2) -> void:
	var j: Dictionary = e.job
	j["loose"] = true
	j["to"] = e.pos + to.normalized() * 50.0
	j["disc"] = {"vel": to.normalized() * DISC, "t": 0.0, "n": 0, "aim": _past(g, e.pos), "back": false}
	g._sfx("clash", e.pos, 3.0)
	g._sfx("block", e.pos, 2.0)
	g.juice.star(e.pos + to.normalized() * 50.0 + Vector2(0, -60), 40.0, Color("e8f2ff"))
	g.shake = maxf(g.shake, 0.3)


# куда лететь: сквозь вора и ещё дальше
static func _past(g, from: Vector2) -> Vector2:
	var d: Vector2 = (g.hero.pos - from).normalized()
	for far: float in [190.0, 130.0, 70.0]:
		var at: Vector2 = g.hero.pos + d * far
		if not g._blocked(at, 14.0):
			return at
	return g.hero.pos


static func passes(e) -> int: return 3 if arms(e) == 4 else 4


static func _fly(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	if not j["loose"] or j["disc"].is_empty():
		return
	var d: Dictionary = j["disc"]
	d["t"] += dt
	var at: Vector2 = j["to"]
	var home: bool = d["back"] or int(d["n"]) >= passes(e) or d["t"] > 6.0
	var goal: Vector2 = e.pos if home else d["aim"]
	var speed: float = 860.0 if d["back"] else DISC * (1.0 + 0.06 * int(d["n"]))
	var v: Vector2 = d["vel"]
	v = Vector2.from_angle(rotate_toward(v.angle(), (goal - at).angle(), (14.0 if home else 6.5) * dt)) * speed
	var next := at + v * dt
	if g._blocked(next, 12.0) and not home:
		v = (g.hero.pos - at).normalized() * speed      # о стену и снова в вора
		d["n"] = int(d["n"]) + 1
		d["aim"] = _past(g, at)
		g._sfx("clash", at)
		g.juice.sparks(at + Vector2(0, -16), v.angle(), 8, Color("ffd9a0"))
	elif g._blocked(next, 12.0):
		at = g._slide(at, (e.pos - at).normalized() * speed * dt, 12.0)      # домой вдоль стены
	else:
		at = next
	d["vel"] = v
	j["to"] = at
	if not home and at.distance_to(goal) < 46.0:
		d["n"] = int(d["n"]) + 1
		d["aim"] = _past(g, at)
		g._sfx("whip", at, -4.0)
	if at.distance_to(e.pos) < 46.0 and home:
		j["disc"] = {}
		j["loose"] = false
		if d["back"]:
			_returned(g, e)
		else:
			g._sfx("block", e.pos, 1.0)
		return
	if not d["back"] and at.distance_to(g.hero.pos) < 32.0 and not g._rolled_away() and g.hero.inv_t <= 0.0 and not g.hero.dead and g.hero.ride == null and g.Leaps.lift(g.hero) < 14.0:
		g._hurt_hero(1, at)


# вор отбил щит (зовёт game._hero_strike)
static func bat(g) -> void:
	var h = g.hero
	for e in g.enemies:
		if not e.job.has("knight") or e.dead or not e.job["loose"] or e.job["disc"].is_empty() or e.job["disc"]["back"]:
			continue
		var to: Vector2 = e.job["to"] - h.pos
		if to.length() > maxf(96.0, minf(124.0, float(g._weapon_def()["range"]) + 20.0)) or to.length() > 34.0 and absf(angle_difference(h.face, to.angle())) > 1.4:
			continue
		e.job["disc"]["back"] = true
		e.job["disc"]["vel"] = (e.pos - e.job["to"]).normalized() * 860.0
		h.inv_t = maxf(h.inv_t, 0.35)
		g._impact(0.09)
		g.shake = maxf(g.shake, 0.4)
		g.juice.star(e.job["to"] + Vector2(0, -20), 54.0, Color("fff0a8"))
		g._sfx("clash", h.pos, 3.0)
		g._sfx("block", h.pos, 2.0)
		g._float("Отбил!", h.pos + Vector2(-32, -120), GOLD)


static func _returned(g, e) -> void:
	var j: Dictionary = e.job
	g._impact(0.06)
	g._sfx("smash", e.pos, 2.0)
	g.juice.star(e.pos + Vector2(0, -70), 56.0, Color("fff0a8"))
	g.fx.stones(e.pos + Vector2(0, -50), 8, Color("8a94ac"), 0.9, Vector2.ZERO, 5.0)
	g.shake = maxf(g.shake, 0.5)
	if arms(e) > 2:
		_wound(g, e, 8)
		if not j["step"] in ["stuck", "tug", "lose", "fall"]:
			_to(e, "walk")
		return
	j["dent"] = int(j["dent"]) + 1
	if int(j["dent"]) >= 2:
		sever(g, e)
	else:
		_wound(g, e, 14)
		g._float("Щит треснул! Ещё раз!", e.pos + Vector2(-90, -190), GOLD)
		_to(e, "walk")


# ---------- раны ----------

static func _wound(g, e, dmg: int) -> void:
	var least: int = int(FLOOR[arms(e)]) + (1 if arms(e) > 1 else 0)
	var was: int = e.hp
	e.hp = maxi(e.hp - dmg, least) if arms(e) > 1 else e.hp - dmg
	e.flash = 0.18
	if was > e.hp:
		g._float("-%d" % (was - e.hp), e.pos + Vector2(-14, -170), Color("ffd0d0"))
	if e.hp <= 0:
		end(null, g, e)


# рука долой
static func sever(g, e) -> void:
	var j: Dictionary = e.job
	var was := arms(e)
	if was < 2:
		return
	e.hp = int(FLOOR[was])
	j["wide"] = was - 1
	j["bag"] = []
	j["queue"] = []
	j["loose"] = false
	j["disc"] = {}
	limb(g, e, was)
	_to(e, "lose")
	g._impact(0.12)
	g.shake = 0.9
	g.Weak.found(g, e, false)


static func limb(g, e, was: int) -> void:
	var side: float = 1.0 if was == 3 else -1.0
	var out := Vector2.from_angle(e.face - side * PI * 0.5)
	var from: Vector2 = e.pos + out * 24.0
	var to: Vector2 = e.pos + out * 120.0 + Vector2(0, 24)
	for k in 6:
		if not g._blocked(to, 16.0):
			break
		to = to.lerp(e.pos, 0.3)
	e.job["limbs"].append({"kin": "arms" if was == 2 else "armr", "from": from, "to": to, "t": 0.0, "left": out.x < 0.0})
	g._sfx("smash", e.pos, 3.0)
	g._sfx("clash", e.pos, 2.0)
	g._sfx("dev_hurt", e.pos, 2.0)
	g.fx.stones(e.pos + Vector2(0, -90), 14, Color("8a94ac"), 1.0, out, 6.0)
	g.juice.sparks(e.pos + Vector2(0, -100), out.angle(), 18, Color("ffd9a0"))
	g._flash(e.pos, 260.0, 1.0, 0.3, Color(1.0, 0.86, 0.62))
	g._float({4: "Одной руки нет!", 3: "Второй руки нет!", 2: "Щит с рукой долой!"}[was], e.pos + Vector2(-70, -230), GOLD)


# бьют с пола: латы держат. Увяз — можно ранить
static func ward(g, e) -> bool:
	var j: Dictionary = e.job
	if j["step"] in ["fall", "lose", "ridden"]:
		return true
	if not open(g, e):
		var a: float = (g.hero.pos - e.pos).angle()
		e.flash = 0.05
		g._sfx("block", e.pos)
		g._clash(e.pos + Vector2.from_angle(a) * 34.0 + Vector2(0, -52), a)
		if g.time > float(j.get("said", 0.0)):
			j["said"] = g.time + 0.9
			g._float("Латы!", e.pos + Vector2(-24, -190), Color("cfe8ff"))
		return true
	return false


# сколько снимет обычный удар по увязшему (weak.gd)
static func soften(e, dmg: int) -> int:
	if arms(e) == 1:
		return maxi(1, dmg / 3)              # последнюю долю жизни берут через щель шлема
	return clampi(dmg, 0, maxi(0, e.hp - int(FLOOR[arms(e)]) - 1))


static func end(_F, g, e) -> void:
	e.hp = 1
	if e.job["step"] == "fall":
		return
	e.job.erase("rider")
	_to(e, "fall")
	e.job["loose"] = false
	e.job["disc"] = {}
	e.kb = Vector2.ZERO
	g._sfx("golem_fall", e.pos)
	g._sfx("chain", e.pos, 2.0)
	g.shake = 0.7


# латы рассыпались: внутри никого
static func _burst(g, e) -> void:
	g.fx.stones(e.pos + Vector2(0, -40), 26, Color("8a94ac"), 1.1, Vector2.ZERO, 6.0)
	g.fx.ring_dust(e.pos, 16, 240.0, g.fx._dusty(g, e.pos))
	g.fx.embers(e.pos + Vector2(0, -60), 26, Color("ffb84a"), 240.0, 1.1, 90.0)
	g._flash(e.pos, 320.0, 1.0, 0.5, Color(1.0, 0.8, 0.5))
	g._sfx("smash", e.pos, 3.0)


# ---------- вор на рыцаре (общий ход в golem_ride.gd) ----------

static func able(g) -> bool:
	var h = g.hero
	return h.ride == null and not h.dead and h.carry == null and g.hero_drag == null and h.steal == null and h.roll_t <= 0.0 and g.lvl.key == "deep"


# на него сейчас можно влезть: по клинку или по цепи
static func way_up(e) -> bool:
	return not e.dead and not e.job.has("rider") and (e.job["step"] == "stuck" and arms(e) > 2 or e.job["step"] == "tug" and arms(e) == 1)


static func step_on(g):
	if not able(g):
		return null
	for e in g.enemies:
		if e.job.has("knight") and way_up(e):
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(g.hero.pos, e.pos, e.job["spot"])
			if near.distance_to(g.hero.pos) < GRAB:
				return e
	return null


static func label(e) -> String: return "Взбежать по клинку" if arms(e) > 2 else "Взбежать по цепи"


static func mount(g, e) -> void:
	var h = g.hero
	var from: Vector2 = h.pos
	g._leave_everything()
	h.breath = 1.0
	h.kb = Vector2.ZERO
	var spot: Vector2 = e.job["spot"]
	var near: Vector2 = Geometry2D.get_closest_point_to_segment(from, e.pos, spot)
	var u: float = clampf(1.0 - near.distance_to(e.pos) / maxf(1.0, spot.distance_to(e.pos)), 0.0, 0.8)
	h.ride = {"golem": e, "step": "mount", "t": 0.0, "from": from, "slip": 0.0, "lean": 0.0, "side": 0.0, "phase": "lull", "pt": 0.0, "n": 0, "last": 0.0,
		"need": 0, "left": TIME, "gait": u, "grip": 0.0, "torch": h.torch == 2, "act": "none", "at": 0.0, "goal": 0.0}
	if h.torch == 2:
		h.torch = 1
	h.inv_t = maxf(h.inv_t, HOP + 0.3)
	e.job["rider"] = true
	g._sfx("leap", from)
	g.juice.dust(from, 5, from.direction_to(e.pos), 1.0, g._dust_col(from))


# место на пути вверх: клинок или цепь, потом рука, потом плечо или шлем
static func deck(e, u: float) -> Vector2:
	if arms(e) > 1:                          # от острия по клинку прямо к плечу
		return grip(e).lerp(seat(e), u)
	var low: Vector2 = (e.job["spot"] as Vector2) + Vector2(0, -8)
	var mid := grip(e) + Vector2(0, -4)
	var k := 0.72
	return low.lerp(mid, u / k) if u < k else mid.lerp(seat(e), (u - k) / (1.0 - k))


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
			var k := clampf(r["t"] / HOP, 0.0, 1.0)
			h.pos = (r["from"] as Vector2).lerp((e.job["spot"] as Vector2).lerp(e.pos, r["gait"]), k)
			h.face = (e.pos - h.pos).angle()
			if k >= 1.0:
				g.GolemRide._to(r, "run")
				g._sfx("land", h.pos, -6.0)
		"run":
			var long: float = maxf(120.0, (e.job["spot"] as Vector2).distance_to(e.pos))
			r["gait"] = float(r["gait"]) + dt * 520.0 / long
			h.pos = (e.job["spot"] as Vector2).lerp(e.pos, clampf(r["gait"], 0.0, 1.0))
			if g.inp["roll"] and r["t"] > 0.15:
				_jump(g, e)
				return
			if fmod(r["t"], 0.13) < dt:
				g._sfx("chain" if arms(e) == 1 else "golem_step", h.pos, -8.0)
			if r["gait"] >= 1.0:
				r["left"] = TIME
				g.GolemRide._to(r, "hold")
				r["phase"] = "lull"
				r["pt"] = 0.0
				_to(e, "ridden")
				g._sfx("golem_climb", e.pos)
				g._say("Режь ремни (ЛКМ)! Мотает — жми A или D против рывка." if arms(e) > 1 else "Бей в щель шлема (ЛКМ)! Мотает — жми A или D против рывка.", 3.0)
		"hold", "stab":
			r["left"] = float(r["left"]) - dt
			g.GolemRide._hold(g, r, e, dt)
			if h.ride == null:
				return
			if r["left"] <= 0.0 or arms(e) == 1 and int(r["need"]) >= EYES and r["step"] == "hold":
				g._float("Скинул!", e.pos + Vector2(-34, -210), Color("ff9a8a"))
				g._sfx("golem_heave", e.pos)
				g.shake = maxf(g.shake, 0.4)
				shrug(g, e)
				g.GolemRide._off(g, g.GolemRide._open_side(g, e.pos), true)
				h.inv_t = maxf(h.inv_t, 1.0)
				return
			h.pos = e.pos
			h.face = e.face if arms(e) > 1 else e.face + PI      # висит лицом к шлему


static func _jump(g, e) -> void:
	var way: Vector2 = g.inp["move"]
	shrug(g, e)
	g.GolemRide._off(g, way if way.length() > 0.1 else Vector2.DOWN, false)


static func shrug(_g, e) -> void:
	e.job.erase("rider")
	if e.job["step"] == "fall" or e.dead:
		return
	e.job["queue"] = []
	_to(e, "rip" if arms(e) > 2 else "walk")


# мечется по залу, пока вор сидит на нём
static func _buck(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	j["lean"] = g.hero.ride["lean"]
	var goal: Vector2 = j.get("to", e.pos)
	if e.pos.distance_to(goal) < 60.0 or fmod(j["t"], 1.3) < dt:
		for k in 10:
			var at: Vector2 = e.pos + Vector2.from_angle(randf() * TAU) * randf_range(160.0, 420.0)
			if not g._blocked(at, 50.0) and g.lvl.los(e.pos, at):
				goal = at
				break
		j["to"] = goal
	var speed := 215.0 if arms(e) == 1 else 130.0
	var way: Vector2 = (goal - e.pos).normalized()
	# вор висит у него на лице: боком и к нам, а вверх по экрану пятится, иначе вора не видно
	e.face = rotate_toward(e.face, (Vector2(way.x, absf(way.y) + 0.35) if arms(e) == 1 else way).angle(), (13.0 if arms(e) == 1 and sin(e.face) < 0.0 else 4.0) * dt)
	e.pos = g._slide(e.pos, way * speed * dt, 13.0)
	if fmod(j["t"], 0.34) < dt:
		g._sfx("golem_step", e.pos, -1.0)
		g.fx.puff(e.pos + Vector2(g.fx.r(-22, 22), 0), Vector2(0, -10), 0.5, Color(g.fx._dusty(g, e.pos), 0.6), false)


# клинок в ремни или в щель. Любым оружием
static func pierce(g, r: Dictionary, e) -> void:
	var w: Dictionary = g.GolemRide.blade(g)
	var at := _spot(e, 2) if arms(e) == 1 else seat(e) + Vector2(0, 10)      # куда вошёл клинок
	r["need"] = int(r["need"]) + 1
	g._impact(0.07)
	g.shake = maxf(g.shake, 0.45)
	g.juice.bump(Vector2.DOWN, 6.0)
	g.juice.sparks(at, -PI * 0.5, 12, Color("ffd9a0"))
	g.juice.star(at + Vector2(0, -4), 32.0, Color("ffd890"))
	g._sfx("hit_blunt" if w["blunt"] else "golem_pierce", e.pos)
	g.GolemRide._angry(r)
	e.flash = 0.16
	if arms(e) > 1:
		var due: bool = int(r["need"]) >= CUTS or e.hp <= int(FLOOR[arms(e)]) + 1      # жизнь этой руки уже выбита: хватит одного раза
		if not due:
			_wound(g, e, 8)
			g._float("Режь ещё!", at + Vector2(-40, -120), Color("ffc46a"))
			return
		e.job.erase("rider")
		sever(g, e)
		g.GolemRide._off(g, g.GolemRide._open_side(g, e.pos), true)
		g.hero.inv_t = maxf(g.hero.inv_t, 1.0)
		return
	g._sfx("dev_hurt", e.pos, 1.0)
	g.fx.embers(at, 14, Color("ffb84a"), 220.0, 0.7, 70.0)
	var dmg: int = 5 if w["own"] else clampi(3 + int(g._weapon_def()["dmg"]), 4, 7)
	e.hp -= dmg
	g._float("-%d" % dmg, at + Vector2(-14, -70), Color("ffd0d0"))
	g.Weak.found(g, e, false)
	if e.hp <= 0:
		e.job.erase("rider")
		g.GolemRide._off(g, g.GolemRide._open_side(g, e.pos), true)
		end(null, g, e)


# ---------- у друга по сети ----------

static func puppet(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	for l in j["limbs"]:
		l["t"] += dt
	var was: String = j.get("was", "walk")
	var arms_was: int = j.get("arms_was", arms(e))
	if arms(e) < arms_was:
		limb(g, e, arms_was)
	j["arms_was"] = arms(e)
	if was != j["step"]:
		j["fx"] = false
		if j["step"] == "tug":
			bite_stone(g, e)
		elif j["step"] == "stuck":
			jam(g, e)
	j["was"] = j["step"]
	if MOVES.has(j["step"]) and j["t"] > float(MOVES[j["step"]][0]) * fast(e) and not j["fx"]:
		j["fx"] = true
		swish(g, e)


# крупный план: рука падает, вор на шлеме, конец
static func close(g) -> Array:
	for e in g.enemies:
		if not e.job.has("knight") or e.dead or e.pos.distance_to(g.hero.pos) > 640.0:
			continue
		if e.job["step"] == "ridden":
			return [e.pos + Vector2(0, -150), 1.42]
		if e.job.has("rider"):                   # бежит вверх: видно и вора, и куда он бежит
			return [e.pos.lerp(g.hero.pos, 0.35) + Vector2(0, -110), 1.15]
		if e.job["step"] == "lose" and e.job["t"] < LOSE - 0.25 or e.job["step"] == "fall":
			return [e.pos + Vector2(0, -76), 1.35]
	return []


# ---------- рисование ----------

static func act(e, name: String) -> String:
	var tail := "" if arms(e) == 4 else "_%d" % arms(e)
	if e.job["loose"] and Mob.strip("knight", name + "o" + tail) != null:
		return name + "o" + tail
	return name + tail


# у мягких рук имя движения без стороны
static func pose(e) -> Array:
	var j: Dictionary = e.job
	var t: float = j["t"]
	var step: String = j["step"]
	var right: String = "r" if arms(e) == 4 else "l"
	if MOVES.has(step):
		var m: Array = MOVES[step]
		var w: float = m[0] * fast(e)
		if step.begins_with("chop"):
			return [act(e, step), mini(3, int(t / w * 4.0)) if t < w else 4 + int((t - w) * 12.0) % 2, false]
		return [act(e, step), mini(2, int(t / w * 3.0)) if t < w else 3 + int((t - w) / (float(m[1]) + float(m[2])) * 4.9), false]
	match step:
		"fall": return ["fall_1", int(t / FALL * 10.5), false]
		"stuck":
			var beat := fmod(t, JAB)
			if t > 0.6 and beat > 0.24 and beat < 0.86:
				return [act(e, "jab" + right), mini(2, int((beat - 0.24) / 0.28 * 3.0)) if beat < 0.52 else 3 + int((beat - 0.52) / 0.34 * 4.9), false]
			return [act(e, "chop" + right), 6 + int(t * 9.0) % 4, false]
		"rip": return [act(e, "chop" + right) if arms(e) > 2 else act(e, "walk"), 3 - int(t / RIP * 3.9) if arms(e) > 2 else 0, false]
		"toss": return [act(e, "toss" + right), int(t / TOSS * 9.9), false] if arms(e) > 2 else ["disc_2", int(t / TOSS * 5.9), false]
		"whirl": return [act(e, "whirl"), int(t * 24.0), true]
		"throw": return [act(e, "throw"), int(t * 14.0), false]
		"reel": return [act(e, "throw"), 2, false]
		"yank": return [act(e, "tug"), int(t * 12.0), true]
		"tug": return [act(e, "tug"), int(t * 9.0), true]
		"spin": return [act(e, "spin"), int(t * 24.0), true]
		"lose": return [act(e, "lose"), int(t / LOSE * 7.9), false]
		"ridden":
			var flip: bool = Pix.Thief.facing(Vector2.from_angle(e.face))[1]
			return [act(e, "buck"), clampi(roundi((float(j["lean"]) * (-1.0 if flip else 1.0) + 1.0) * 5.0), 0, 10), false]
	if e.moving:
		return [act(e, "walk"), int(e.t * 14.0), true]
	return [act(e, "idle") if not j["loose"] else act(e, "walk"), int(e.t * 9.0) if not j["loose"] else 0, true]


static func look(e) -> Vector2:
	return Vector2.DOWN if e.job["step"] == "spin" else Vector2.from_angle(e.face)


# точка на картинке: 0 кисть с цепью или клинком, 2 щель шлема, 4 правое плечо, 6 левое
static func _spot(e, k: int) -> Vector2:
	var p := pose(e)
	if not Spots.AT.has(p[0]):
		return e.pos + Vector2(0, -60 if k == 0 else -140)
	var side: Array = Pix.Thief.facing(look(e))
	var row: Array = Spots.AT[p[0]][side[0]]
	var q: Array = row[posmod(p[1], row.size()) if p[2] else clampi(p[1], 0, row.size() - 1)]
	var size: Array = Mob.SIZE["knight"]
	return e.pos + Vector2((float(q[k]) - size[0] * 0.5) * (-1.0 if side[1] else 1.0), float(q[k + 1]) - (size[1] - size[2] + 4)) * 1.5


static func grip(e) -> Vector2: return _spot(e, 0)
static func seat(e) -> Vector2:
	if arms(e) == 1:
		return _spot(e, 2) + Vector2(0, 58)       # ступни, когда висит на щели
	return _spot(e, 4 if arms(e) == 4 else 6) + Vector2(0, 16)


static func draw(g, e, at: Vector2, tint: Color) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	Pix.shadow(c, e.pos + Vector2(0, -3), 44.0, 0.5)
	# вор у него за спиной и ниже ростом: рыцарь просвечивает, иначе вора не видно
	var off: Vector2 = g.hero.pos - e.pos
	var hid: bool = g.hero.ride == null and off.y < 4.0 and off.y > -120.0 and absf(off.x) < 62.0
	j["glass"] = move_toward(float(j.get("glass", 0.0)), 1.0 if hid else 0.0, 0.08)
	tint.a = 1.0 - 0.52 * float(j["glass"])
	if j["step"] == "tug" and not j.has("rider"):
		at.x += roundf(sin(g.time * 34.0) * 1.2)
	var p := pose(e)
	var out: bool = j["step"] in ["throw", "reel", "tug", "yank"]
	var far: bool = out and (j["spot"] as Vector2).y < e.pos.y
	if far:
		_chain(g, c, e)
	var up: bool = rides(g, e) and j.has("rider")
	var back: bool = up and arms(e) == 1 and j["step"] == "ridden" and sin(e.face) < -0.25      # лицом от нас: вор с той стороны
	if back:
		_rider(g, g.hero.ride, e)
	Mob.draw(c, "knight", p[0], p[1], at, look(e), tint, p[2])
	if out and not far:
		_chain(g, c, e)
	if up and not back:
		_rider(g, g.hero.ride, e)
	if j["loose"] and j["step"] != "fall":
		var q: Vector2 = j["to"]
		Pix.shadow(c, q + Vector2(0, 8), 20.0, 0.45)
		Mob.draw(c, "knight", "plate", int(g.time * 26.0), q + Vector2(0, -8), Vector2.DOWN, Color.WHITE)
		var near: float = q.distance_to(g.hero.pos)
		if not j["disc"].is_empty() and not j["disc"]["back"] and near < 170.0:      # пора бить: кольцо сжимается
			c.draw_arc(q + Vector2(0, -24), 32.0 + maxf(0.0, near - 96.0) * 0.7, 0.0, TAU, 32, GOLD if near < 104.0 else Color(GOLD, 0.45), 4.0)


static func _rider(g, r: Dictionary, e) -> void:
	var h = g.hero
	var style: String = g._hero_style()
	if r["step"] == "mount":
		var k := clampf(r["t"] / HOP, 0.0, 1.0)
		g._spr_rig(style, (e.pos - h.pos).angle(), "mount", int(k * 8.9), (r["from"] as Vector2).lerp(deck(e, r["gait"]), k) + Vector2(0, -30.0 * sin(PI * k)))
	elif r["step"] == "run":
		g._spr_rig(style, h.face, "stride", int(float(r["t"]) * 18.0), deck(e, clampf(r["gait"], 0.0, 1.0)))
	elif arms(e) == 1:
		_dangle(g, r, e)
	else:
		var f: int = clampi(roundi((clampf(float(r["slip"]) * 1.2 + float(r["lean"]) * 0.35, -1.0, 1.0) * (-1.0 if cos(e.face) < 0.0 else 1.0) + 1.0) * 5.0), 0, 10)
		var p := ["", 0, "plunge", mini(10, int(float(r["t"]) / g.GolemRide.STAB * 11.0))] if r["step"] == "stab" else ["", 0, "cling", f]
		g.GolemRide._thief(g, r, p, seat(e) + Vector2(roundf(float(r["slip"]) * 15.0), 8.0))


# висит на щели на одной руке и бьёт другой. Ладонь стоит на месте, тело ходит вокруг неё
static func _dangle(g, r: Dictionary, e) -> void:
	dangle(g, r, e.face + PI, _spot(e, 2), r["step"] == "stab")


# face — куда смотрит вор, slit — за что держится (так же висит на Нигоре: nigora.gd)
static func dangle(g, r: Dictionary, face: float, slit: Vector2, stab: bool) -> void:
	var style: String = g._hero_style()
	var df: Array = Pix.Thief.facing(Vector2.from_angle(face))
	var turn: float = -1.0 if df[1] else 1.0
	var tilt: float = clampf(float(r["slip"]) * 0.8 + float(r["lean"]) * 0.7, -1.0, 1.0) * -turn      # ноги уносит в сторону рывка
	var name := "gouge" if stab else "dangle"
	var f: int = mini(10, int(float(r["t"]) / g.GolemRide.STAB * 11.0)) if stab else clampi(roundi((tilt + 1.0) * 5.0), 0, 10)
	var hold := slit + Vector2(-11.0 * turn if df[0] in ["up", "ne"] else 0.0, 3.0)
	var q: Array = Pix.Hero3D.palm(df[0], name, f)
	var off := Vector2(0, -70)
	if not q.is_empty():
		off = (Vector2(q[0], q[1]) + Vector2(0.5, 0.5)) * 1.5 - Vector2(46.5, 90.0)
		off.x *= turn
	var foot := hold - off + Vector2(roundf(float(r["slip"]) * 6.0), 0.0)
	var w: Dictionary = g.GolemRide.blade(g)
	var hand: Vector2 = g._hand(style, name, f, face, foot)
	var deep: bool = stab and f >= 5 and f <= 8 and not w["blunt"]
	var ang: float = g._side_ang(face, 1.05)
	if stab:
		ang = lerp_angle(ang, (slit + Vector2(5.0 * turn, 0.0) - hand).angle(), smoothstep(0.0, 0.3, float(f) / 10.0) * (1.0 - smoothstep(0.85, 1.0, float(f) / 10.0)))
	g._spr_rig(style, face, name, f, foot)
	Pix.mat = g._arm_mat()
	if deep:                             # по рукоять в щели: клинка не видно
		var d := (slit - hand).normalized()
		g.world.draw_line(hand - d * 7.0, hand + d * 6.0, Color("3a2418"), 6.0)
		g.world.draw_line(hand - d * 7.0, hand + d * 6.0, Color("c08a4a"), 3.0)
		Pix.fist(g.world, hand, Color("e6a16c"))
	else:
		Pix.held(g.world, w["spr"], hand, ang)
	Pix.mat = ""


# поверх темноты: уголки бегут вверх по клинку или цепи
static func hint(g, c: CanvasItem) -> void:
	for e in g.enemies:
		if not e.job.has("knight") or not way_up(e) or g.hero.pos.distance_to(e.pos) > 700.0:
			continue
		var n := 5 if arms(e) == 1 else 4
		for k in n:
			var u := fmod(g.time * 0.9 + float(k) / n, 1.0)
			var q := deck(e, u) + Vector2(0, -12)
			var up := (deck(e, minf(1.0, u + 0.04)) - deck(e, maxf(0.0, u - 0.04))).normalized()
			var s := Vector2(-up.y, up.x)
			var col := Color(1.0, 0.92, 0.5, sin(PI * u))
			var pts := PackedVector2Array([q - up * 7.0 + s * 9.0, q + up * 4.0, q - up * 7.0 - s * 9.0])
			c.draw_polyline(pts, Color(0.1, 0.05, 0.05, col.a * 0.7), 7.0)
			c.draw_polyline(pts, col, 3.5)


# звенья от кисти до била: в полёте прямо, при возврате провисают
static func _chain(g, c: CanvasItem, e) -> void:
	var j: Dictionary = e.job
	var from := grip(e)
	var spot: Vector2 = j["spot"]
	var tug: bool = j["step"] == "tug"
	var to := spot + Vector2(0, -14.0 if tug else -20.0)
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
	if tug:                              # било ушло в камень: видна половина и трещины
		for k in 5:
			var a := k * TAU / 5.0 + 0.3
			c.draw_polyline(PackedVector2Array([spot + Vector2(0, -8), spot + Vector2(cos(a) * 16.0, -8.0 + sin(a) * 9.0), spot + Vector2(cos(a + 0.3) * 30.0, -8.0 + sin(a + 0.3) * 17.0)]), Color("171a28"), 3.0)
	Pix.shadow(c, spot, 12.0, 0.35)
	Mob.draw(c, "knight", "bola", 0 if tug else int(g.time * 22.0), spot + Vector2(0, 2 if tug else -6), Vector2.DOWN, Color.WHITE)


static func low(g, e) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	for l in j["limbs"]:                     # срубленные руки лежат, где упали
		var u := clampf(float(l["t"]) / 0.55, 0.0, 1.0)
		var at: Vector2 = (l["from"] as Vector2).lerp(l["to"], u) + Vector2(0, -120.0 * (1.0 - u) - 70.0 * sin(PI * u))
		if u >= 1.0:
			Pix.shadow(c, (l["to"] as Vector2) + Vector2(0, 2), 26.0, 0.35)
		Mob.draw(c, "knight", l["kin"], 7 if u >= 1.0 else int(u * 13.0) % 7, at, Vector2.DOWN if not l["left"] else Vector2(0.7, 0.7), Color.WHITE)
	var red := Color(1.0, 0.22, 0.12, 0.40)
	var pale := Color(1.0, 0.24, 0.14, 0.18)
	var rim := Color("ff8a5a")
	var t: float = j["t"]
	var step: String = j["step"]
	var cone := func(far: float, half: float, u: float) -> void:
		for part in 2:
			var pts := PackedVector2Array([e.pos])
			for k in 13:
				pts.append(e.pos + Vector2.from_angle(e.face - half + k * half * 2.0 / 12.0) * far * (1.0 if part == 0 else clampf(u, 0.12, 1.0)))
			c.draw_colored_polygon(pts, pale if part == 0 else red)
	if MOVES.has(step):
		var w: float = float(MOVES[step][0]) * fast(e)
		if t < w:
			cone.call(float(MOVES[step][3]) + (70.0 if step.begins_with("stab") else 16.0), MOVES[step][4], t / w)
	match step:
		"stuck":
			var beat := fmod(t, JAB)
			if t > 0.6 and beat > 0.2 and beat < 0.52 and not j.has("rider"):
				cone.call(104.0, 0.9, (beat - 0.2) / 0.32)
		"whirl":
			var d: Vector2 = j["dir"]
			var n := d.orthogonal() * 24.0
			var far: Vector2 = e.pos + d * LONG * clampf(t / SPIN * 1.4, 0.15, 1.0)
			c.draw_colored_polygon(PackedVector2Array([e.pos + n, e.pos - n, far - n, far + n]), red)
			c.draw_line(e.pos + n, far + n, rim, 3.0)
			c.draw_line(e.pos - n, far - n, rim, 3.0)
		"spin":
			c.draw_circle(e.pos, MILL_R, Color(1.0, 0.3, 0.12, 0.12 if t < 0.4 else 0.2))
			c.draw_arc(e.pos, MILL_R, 0.0, TAU, 40, Color(rim, 0.7), 3.0)
	if j["loose"]:
		c.draw_arc(j["to"], 26.0, 0.0, TAU, 24, Color(rim, 0.55), 3.0)


static func lights(g, e, out: Array) -> void:
	var at: Vector2 = e.pos - g.cam_view
	out.append([Vector4(at.x, at.y - 80.0, 230.0, 0.75), Color(1.0, 0.86, 0.68, 0.0)])
