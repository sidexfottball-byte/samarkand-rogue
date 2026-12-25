extends RefCounted
# Стены под ногами: всё на правой кнопке мыши, на бегу.
#   Бежишь вдоль стены и держишь ПКМ — бег по стене, над ямами и ловушками, пока есть дыхание или стена.
#   Бежишь прямо в стену и держишь ПКМ — взбегает на неё и сальто назад.
#   Пробел во время бега — прыжок со стены, на другую стену или в проход. ПКМ держишь дальше — побежит и по ней.
# Кнопку можно зажать заранее, ещё на подходе. Один раз зажал — один заход на стену; прыжок с неё заход продлевает.
# Перед курсором враг — та же кнопка поднимает блок (ward.gd), стена ждёт.
# На стене клинки стражи не достают, стрела и великан сбивают вниз.
const Pix := preload("res://pix.gd")
const R := 13.0
const SPEED := 330.0           # бег по земле 215
const LONG := 0.95             # полного дыхания хватает на столько секунд: чуть больше шести клеток
const LEAST := 0.3             # меньше дыхания — на стену не взбежать
const REST := 0.55             # прыжок со стены возвращает дыхание до стольких
const HIGH := {"wall": 46.0, "side": 34.0, "low": 20.0}


static func on(h) -> bool:
	return h.dodge == "wallrun" and h.roll_t > 0.0


# стена рядом: n — от стены, t — вдоль неё (ноль, если бежит прямо в неё)
static func near(g, move: Vector2) -> Dictionary:
	var h = g.hero
	var dir := move.normalized()
	var best := {}
	for n: Vector2 in [Vector2.DOWN, Vector2.RIGHT, Vector2.LEFT, Vector2.UP]:
		var into := -dir.dot(n)
		if into < -0.1:
			continue
		var up := into > 0.92
		var t := Vector2.ZERO if up else (dir + n * into).normalized()
		var touch: bool = _solid(g, h.pos, n, 12.0 if up else 22.0) and (up or _solid(g, h.pos + t * 24.0, n, 22.0) and not g._blocked(h.pos + t * 14.0, R))
		if touch and (up or best.is_empty()):
			best = {"n": n, "t": t}
	return best


static func _solid(g, p: Vector2, n: Vector2, deep: float) -> bool:
	return g._blocked(p - n * deep, R - 1.0) and not g._blocked(p, R - 1.0)


# каждый кадр на земле. true — вор ушёл на стену
static func tick(g, dt: float) -> bool:
	var h = g.hero
	h.chain_t = maxf(0.0, h.chain_t - dt)
	if h.roll_t <= 0.0 and h.ride == null and g.Acro.tick(g):      # рядом перекладина или столб: за них хватается раньше, чем побежит по стене
		return true
	if not g.inp.get("wall", false):
		h.grip = false
	if not h.grip or h.ward_on or h.roll_t > 0.0 or h.atk_t > 0.0 or h.numb_t > 0.0 or h.breath < LEAST or g.hero_drag != null or h.carry != null:
		return false
	var ways: Array = [g.inp["move"]]
	if h.chain_t > 0.0:      # сел после прыжка у другой стены: бежит дальше и без клавиш
		ways += [h.along, h.along - h.off * 0.5, h.along + h.off * 0.5]
	for m in ways:
		if m.length() < 0.1:
			continue
		var w := near(g, m)
		if not w.is_empty() and (h.chain_t <= 0.0 or w["t"] != Vector2.ZERO):
			return start(g, w)
	return false


static func start(g, w: Dictionary) -> bool:
	var h = g.hero
	if w["t"] == Vector2.ZERO:
		for far in _tries(200, h.pos, w["n"], g):
			var to: Vector2 = h.pos + w["n"] * far
			if g.Leaps._way(g, h.pos, to):
				g.Leaps._go(g, "wallup", -w["n"], to, 58.0)
				h.grip = false
				return true
		return false
	h.dodge = "wallrun"
	h.dodge_duration = LONG
	h.roll_t = LONG
	h.dodge_distance = 0.0
	h.roll_dir = w["t"]
	h.face = w["t"].angle()
	h.step_dir = Vector2.ZERO
	h.after_t = 0.0
	h.chain_t = 0.0
	h.along = w["t"]
	h.off = w["n"]
	h.leap = {"n": w["n"], "t": w["t"], "k": 0.0, "dist": 0.0, "step": 30.0, "down": false, "tail": []}
	g._sfx("wall_off", null, -4.0, 0.08)
	g.juice.dust(h.pos, 5, -w["t"], 1.0, g._dust_col(h.pos))
	return true


# ---------- бег ----------

static func advance(g, dt: float) -> void:
	var h = g.hero
	var l: Dictionary = h.leap
	var n: Vector2 = l["n"]
	var t: Vector2 = l["t"]
	l["k"] += dt
	h.breath = maxf(0.0, h.breath - dt / LONG * (0.85 if g._wearing("leather") else 1.0))
	var step := SPEED * (0.8 if h.sneaking else 1.0) * smoothstep(-0.06, 0.1, l["k"]) * dt
	var parts := maxi(1, ceili(step / 6.0))
	for k in parts:
		var q: Vector2 = h.pos + t * (step / parts)
		if g._blocked(q, R) or _tall(g, q) or not g._blocked(q - n * 24.0, 8.0):
			finish(g, 0.5)
			return
		h.pos = q
		l["dist"] += step / parts
	if l["dist"] >= l["step"]:
		l["step"] += 44.0
		var at: Vector2 = h.pos + drawn(h)
		g._sfx("wall_step", null, -10.0 if h.sneaking else -3.0, 0.1)
		g._noise(h.pos, (1.1 if h.sneaking else 2.6) * g._quiet_k(), true)
		g.juice.dust(at - n * 8.0, 2, (n - t).normalized(), 0.7, g._dust_col(h.pos))
	for p in g.projs:      # стрела у стены ударила бы в кладку раньше, чем в вора: ловим её здесь
		if p["own"] != "hero" and p["life"] > 0.0 and p["pos"].distance_to(h.pos + Vector2(0, -12)) < 26.0:
			p["life"] = 0.0
			g._hurt_hero(int(p["dmg"]), p["pos"] - p["vel"])
			if not on(h):
				return
	if h.breath <= 0.0 or not g.inp.get("wall", false) and l["k"] > 0.14:
		finish(g, 1.0)


# лампа или столб на дороге; бочку и сундук перешагнёт поверху
static func _tall(g, p: Vector2) -> bool:
	for pr in g.props:
		if pr["name"] in g.Leaps.LOW:
			continue
		for c in pr["cols"]:
			if p.distance_to(pr["pos"] + c[0]) < R + float(c[1]) - 4.0:
				return true
	return false


# соскочил: короткий прыжок вперёд и на землю
static func finish(g, push: float) -> void:
	var h = g.hero
	var l: Dictionary = h.leap
	var high := height(h)
	var t: Vector2 = l["t"]
	if not g.Leaps._free(g, h.pos):
		for k in range(1, 8):       # внизу бочка: садится рядом с ней
			if g.Leaps._free(g, h.pos + l["n"] * k * 10.0):
				h.pos += l["n"] * k * 10.0
				break
	h.dodge = "landing"
	h.dodge_duration = 0.34
	h.roll_t = 0.34
	h.roll_cd = 0.1
	h.grip = false
	h.leap = {"from": h.pos, "to": h.pos, "high": 0.0, "drop": high, "v": (t + l["n"] * 0.25) * 190.0 * push, "down": false, "quiet": true, "tail": []}


# Пробел на бегу: в сторону клавиш, без них — от стены и вперёд
static func off(g) -> void:
	var h = g.hero
	var l: Dictionary = h.leap
	var n: Vector2 = l["n"]
	if g.Acro.Hop.press(g, n, l["t"]):      # напротив другая стена: на неё
		return
	var move: Vector2 = g.inp["move"].normalized()
	var dir: Vector2 = (n + l["t"] * 0.75).normalized()
	if move.dot(n) > 0.2:
		dir = move
	elif move.length() > 0.1 and move.dot(l["t"]) < -0.5:
		dir = (n - l["t"] * 0.75).normalized()
	var high := height(h)
	var left: float = h.breath
	var along: Vector2 = l["t"] if dir.dot(l["t"]) > -0.1 else -l["t"]
	for far in _tries(210, h.pos, dir, g):
		var to: Vector2 = h.pos + dir * far
		if g.Leaps._way(g, h.pos, to):
			g.Leaps._go(g, "walloff", dir, to, 30.0)
			h.leap["start"] = high
			h.breath = maxf(left, REST)
			h.along = along
			h.off = -n
			h.roll_cd = 0.1
			h.inv_t = maxf(h.inv_t, 0.25)
			return
	finish(g, 1.0)


# куда прыгать: сперва подальше, но на твёрдое; в провал — если другого места нет
static func _tries(most: int, from: Vector2, dir: Vector2, g) -> Array:
	var all := range(most, 50, -10)
	var firm: Array = all.filter(func(k): return not g.parkour.at(from + dir * k))
	return firm + all.filter(func(k): return not (k in firm))


# сбили стрелой или великан достал
static func knock(g) -> void:
	finish(g, 0.0)
	g.hero.breath = 0.0


# удар до вора на стене не дотянулся?
static func safe(g, from: Vector2) -> bool:
	var h = g.hero
	if not on(h):
		return false
	var shot := from.distance_to(h.pos) > 200.0
	for e in g.enemies:
		if not e.dead and e.job.get("big", false) and e.pos.distance_to(from) < 50.0:
			shot = true
	if shot and h.inv_t <= 0.0:
		knock(g)
	return not shot


# ---------- рисунок ----------

static func height(h) -> float:
	if not on(h):
		return 0.0
	var n: Vector2 = h.leap["n"]
	var top: float = HIGH["wall"] if n.y > 0.5 else (HIGH["low"] if n.y < -0.5 else HIGH["side"])
	return top * smoothstep(0.0, 0.14, h.leap["k"])


static func drawn(h) -> Vector2:
	return Vector2(0, -height(h))


static func anim(h) -> String:
	var t: Vector2 = h.leap["t"]
	var left: bool = (-h.leap["n"] as Vector2).dot(t.rotated(-PI / 2.0)) > 0.0
	if Pix.Thief.facing(t)[1]:
		left = not left
	return "wallrun_l" if left else "wallrun_r"


static func frame(h) -> int:
	return int(h.leap["dist"] / 7.0) % 12
