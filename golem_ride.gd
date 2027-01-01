extends RefCounted
# Верхом на кирпичном големе. Кулаки увязли в полу — вор взбегает по ним на голову-башню.
# Голем качается и сбрасывает: жми в обратную сторону. Между рывками вгони клинок в голову (ЛКМ), и он твой.
# Дальше вор правит: WASD идти, ЛКМ бить, Пробел спрыгнуть. Клинок жжёт кладку изнутри: трещин всё больше, потом голем рассыпается.
# Спрыгнул сам — жаркий кирпич цел, доехал до конца — выгорел и кирпич, и вору достаётся.
# Вор: hero.ride = {"golem": враг, "step": mount, hold, stab, drive, "t"…}. Голем: job.rider, прирученный ещё и job.tame.
# Позы: tools/blender/moves.py (RIDE), tools/blender/golem.py (buck, ridle, rwalk, rslam и они же с 2 — трещин больше).
const Opt := preload("res://options.gd")
const TS := 48.0
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Smear := preload("res://smear.gd")
const Seats := preload("res://art/mobs/golem_top/seats.gd")
const TOP := Vector2(72, 56)
const HEAT := Color("ff9a3a")
const GRAB := 96.0                   # с какого расстояния хватается
const MOUNT := 0.6
const LULL := 0.62                   # затишье между рывками
const WARN := 0.42                   # отшатнулся: видно, куда рванёт
const PUSH := 0.55
const SLIP := 2.5                    # как быстро сносит, если не держаться
const STAB := 0.44
const LIFE := 28.0                   # столько голем служит
const TOLL := 1.0                    # столько стоит каждый удар
const LAST := 4.0                    # пора прыгать
const SPEED := 116.0
const REACH := 92.0
const BURST := 112.0
const SHARP := ["dagger", "pchak", "sword", "shamshir", "spear", "axe", "halberd", "sickle", "bl_pchak", "bl_sabre", "bl_star", "twin", "kard", "chekan", "claws", "zulfikar", "war_fan", "throwing", "chakra", "akinak", "orlat", "mahayra", "baktra"]
const BLUNT := ["mace", "warhammer", "shield", "flail", "kisten", "staff", "gurz"]


# у кого верховая езда своя: рыцарь и Нигора
static func own(e):
	return load("res://knight.gd") if e.job.has("knight") else (load("res://nigora.gd") if e.job.has("witch") else null)


static func on(h) -> bool:
	return h.ride != null and h.ride.has("golem")


# ---------- залезть ----------

# голем рядом увяз и на него можно влезть
static func near(g):
	var h = g.hero
	if h.ride != null or h.dead or h.carry != null or g.hero_drag != null or h.steal != null or h.atk_t > 0.0 or h.roll_t > 0.0 or g.lvl.key != "deep":
		return null
	for e in g.enemies:
		if e.job.get("kind", "") == "golem" and not e.dead and e.job["step"] == "stuck" and e.job["t"] < e.job["hold"] - 0.1 and _far(h, e) < GRAB:
			return e
	return null


static func _far(h, e) -> float:
	return minf(h.pos.distance_to(e.pos), h.pos.distance_to(e.job["spot"]))


# что предложить по E. Кирпич расшатан и вор за спиной — тогда E вынимает кирпич, а залезть можно Пробелом
static func offer(g) -> Dictionary:
	var e = near(g)
	if e == null:
		for who in [g.deep.Foes.Knight, g.deep.Foes.Nigora]:
			e = who.step_on(g)
			if e != null:
				return {"type": "climb", "obj": e, "label": who.label(e)}
		e = g.deep.Foes.Ajdaha.step_on(g)
		return {} if e == null else {"type": "climb", "obj": e, "label": "Запрыгнуть на змея"}
	if e.job["loose"] and g.hero.pos.distance_to(e.job["brick"]["pos"]) < 90.0:
		return {}
	return {"type": "climb", "obj": e, "label": "Залезть на голема"}


# Пробел прямо в увязшего голема
static func hop(g) -> bool:
	var e = near(g)
	if e == null:
		return false
	var way: Vector2 = g.inp["move"]
	if way.length() < 0.1:
		way = (g.inp["aim"] as Vector2) - g.hero.pos
	var to: Vector2 = e.pos - g.hero.pos
	if to.length() > 20.0 and way.normalized().dot(to.normalized()) < 0.6:
		return false
	mount(g, e)
	return true


static func mount(g, e) -> void:
	if e.job.has("chain"):
		g.deep.Foes.Ajdaha.mount(g, e)
		return
	if own(e) != null:
		own(e).mount(g, e)
		return
	var h = g.hero
	var from: Vector2 = h.pos
	g._leave_everything()
	h.breath = 1.0
	h.kb = Vector2.ZERO
	var w := blade(g)
	h.ride = {"golem": e, "step": "mount", "t": 0.0, "from": from, "slip": 0.0, "lean": 0.0, "side": 0.0, "phase": "lull", "pt": 0.0, "n": 0, "last": 0.0,
		"need": maxi(1, (3 if w["own"] else 2) - (1 if e.job["loose"] else 0)), "left": LIFE, "gait": 0.0, "grip": 0.0, "torch": h.torch == 2}
	if h.torch == 2:
		h.torch = 1                      # руки заняты: факел за пояс, спрыгнет — зажжёт снова
	h.inv_t = maxf(h.inv_t, MOUNT + 0.2)
	e.job["rider"] = true
	e.job["step"] = "ridden"
	e.kb = Vector2.ZERO
	h.face = (e.pos - from).angle()
	Mob.warm("golem_top")
	g._sfx("golem_climb", e.pos)
	g.juice.dust(from, 5, from.direction_to(e.pos), 1.0, g._dust_col(from))


# чем бить: [рисунок, тупое, нож с пояса]
static func blade(g) -> Dictionary:
	var spr := String(g._weapon_def()["spr"])
	if spr in BLUNT:
		return {"spr": spr, "blunt": true, "own": false}
	return {"spr": spr, "blunt": false, "own": false} if spr in SHARP else {"spr": "dagger", "blunt": false, "own": true}


# ---------- ход ----------

static func _to(r: Dictionary, step: String) -> void:
	r["step"] = step
	r["t"] = 0.0


# голема ведёт вор: сам голем в это время только слушается
static func think(g, e) -> void:
	var h = g.hero
	e.moving = false
	e.kb = Vector2.ZERO
	e.alert = 1.0
	e.job["brick"]["kind"] = "deco"
	if on(h) and h.ride["golem"] == e and not h.dead:
		return
	# вора сняли с него как-то ещё: лестница, смерть, выход в меню
	e.job.erase("rider")
	if e.job.get("tame", false):
		_crumble(g, e)
	else:
		e.job["step"] = "jolt"
		e.job["t"] = 0.0


static func tick(g, dt: float) -> void:
	if g.hero.ride["golem"].job.has("chain"):
		g.deep.Foes.Ajdaha.ride(g, dt)
		return
	if own(g.hero.ride["golem"]) != null:
		own(g.hero.ride["golem"]).ride(g, dt)
		return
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
		_off(g, Vector2.from_angle(h.face), false)
		return
	match r["step"]:
		"mount":
			var k := clampf(r["t"] / MOUNT, 0.0, 1.0)
			h.pos = (r["from"] as Vector2).lerp(e.pos, k)
			if k >= 1.0:
				h.pos = e.pos
				h.face = e.face
				_to(r, "hold")
				r["pt"] = 0.0
				g._sfx("golem_stir", e.pos)
				g._say("Держись! Жми A или D против рывка, в затишье бей в голову (ЛКМ).", 4.0)
		"hold", "stab": _hold(g, r, e, dt)
		"drive": _drive(g, r, e, dt)
	if h.ride != null and r["step"] != "mount":
		h.pos = e.pos
		h.face = e.face


# качается: затишье, отшатнулся, рывок
static func _hold(g, r: Dictionary, e, dt: float) -> void:
	var h = g.hero
	r["pt"] += dt
	var goal := 0.10 * sin(r["pt"] * 9.0)
	var press: float = signf(g.inp["move"].x) if r["step"] == "hold" else 0.0      # с занесённым клинком держаться нечем
	r["grip"] = press
	match r["phase"]:
		"lull":
			r["slip"] = move_toward(r["slip"], 0.0, 1.5 * dt)
			if r["pt"] > LULL and r["step"] == "hold" or r["pt"] > LULL + 0.25:
				r["phase"] = "warn"
				r["pt"] = 0.0
				var side := 1.0 if g.fx.rng.randf() < 0.5 else -1.0
				if side == r["last"] and g.fx.rng.randf() < 0.6:
					side = -side
				r["last"] = side
				r["side"] = side
				g._sfx("golem_stir", e.pos, -4.0)
		"warn":
			goal = -0.42 * float(r["side"])
			if r["pt"] > WARN:
				r["phase"] = "push"
				r["pt"] = 0.0
				r["n"] += 1
				g._sfx("golem_heave", e.pos)
				g.shake = maxf(g.shake, 0.3)
				g.fx.stones(e.pos + Vector2(0, -8), 3, Color(1.12, 0.80, 0.54), 0.5, Vector2(-r["side"], 0) * 0.5, 2.0, "rock", 34.0)
		"push":
			goal = float(r["side"])
			var hard := 1.0 + 0.12 * maxf(0.0, float(r["n"]) - 3.0)       # чем дольше медлит, тем злее
			var v := float(r["side"]) * SLIP * hard
			if press == -float(r["side"]):
				v *= 0.12 + 0.25 * (hard - 1.0)                                # держится
			elif press != 0.0:
				v *= 1.5                                                       # сам себя столкнул
			r["slip"] += v * dt
			if r["pt"] > PUSH:
				r["phase"] = "lull"
				r["pt"] = 0.0
	r["lean"] = move_toward(r["lean"], goal, dt * (7.0 if r["phase"] == "push" else 3.2))
	if absf(r["slip"]) >= 1.0:
		_thrown(g, r, e)
		return
	if r["step"] == "hold":
		if g.inp["roll"] and r["t"] > 0.2:
			var way: Vector2 = g.inp["move"]
			if e.job.has("chain"):
				g.deep.Foes.Ajdaha._jump(g, e)
				return
			if own(e) != null:
				own(e)._jump(g, e)
				return
			_free(e)
			_off(g, way if way.length() > 0.1 else Vector2.DOWN, false)      # передумал
		elif g.inp.get("left_click", false) or g.inp["attack"] and r["t"] > 0.35:
			_to(r, "stab")
			r["hit"] = false
			g._sfx("sw_light", e.pos)
	else:
		if not r["hit"] and r["t"] > STAB * 0.55:
			r["hit"] = true
			_pierce(g, r, e)
		if h.ride != null and r["t"] > STAB and r["step"] == "stab":
			_to(r, "hold")


# клинок в голову
static func _pierce(g, r: Dictionary, e) -> void:
	if e.job.has("chain"):
		g.deep.Foes.Ajdaha.pierce(g, r, e)
		return
	if own(e) != null:
		own(e).pierce(g, r, e)
		return
	var w := blade(g)
	var at := Vector2(e.pos.x, e.pos.y - 1.0)
	var top: Vector2 = crown(e, r) - e.pos
	r["need"] -= 1
	g._impact(0.07)
	g.shake = maxf(g.shake, 0.45)
	g.juice.bump(Vector2.DOWN, 6.0)
	g.fx.embers(at + top, 14, HEAT, 210.0, 0.7, 70.0)
	g.juice.star(at + top + Vector2(0, -4), 30.0, Color("ffd890"))
	g.fx.stones(e.pos, 5, Color(1.12, 0.80, 0.54), 0.6, Vector2.ZERO, 3.0, "rock", 26.0)
	g._sfx("golem_pierce", e.pos)
	if w["blunt"]:
		# тупым башню не проткнуть, но разбить можно
		e.hp -= 7
		e.flash = 0.18
		g._float("-7", e.pos + top + Vector2(0, -60), Color("ffd0d0"))
		if e.hp <= 0:
			_free(e)
			load("res://golem.gd")._fall(g, e)
			_off(g, _open_side(g, e.pos), true)
			return
		_angry(r)
		return
	if r["need"] > 0:
		e.flash = 0.12
		g._float("Глубже!", e.pos + top + Vector2(-40, -70), Color("ffc46a"))
		_angry(r)
		return
	# готово: голем слушается клинка
	_to(r, "drive")
	r["act"] = "none"
	r["at"] = 0.0
	r["slip"] = 0.0
	r["lean"] = 0.0
	r["calm"] = 0.5
	e.job["tame"] = true
	e.state = "patrol"
	g._sfx("golem_yield", e.pos)
	g._flash(e.pos + Vector2(0, -120), 260.0, 1.1, 0.35, Color(1.0, 0.74, 0.40))
	g.fx.embers(at + top, 34, HEAT, 300.0, 1.0, 90.0)
	g.fx.ring_dust(e.pos, 14, 190.0, Color(0.93, 0.78, 0.60, 0.72))
	g._float("Голем твой!", e.pos + top + Vector2(-56, -72), Color("ffe08a"))
	g._say("WASD — идти, ЛКМ — бить кулаками, Пробел — спрыгнуть. Трещины светятся ярче — скоро рассыплется.", 5.0)


# укололи — рвёт сразу
static func _angry(r: Dictionary) -> void:
	if r["phase"] == "lull":                 # начатый рывок укол не отменяет
		r["pt"] = maxf(r["pt"], LULL - 0.12)


static func _drive(g, r: Dictionary, e, dt: float) -> void:
	var j: Dictionary = e.job
	r["left"] -= dt
	r["calm"] = maxf(0.0, r["calm"] - dt)
	r["at"] += dt
	var burnt: float = 1.0 - float(r["left"]) / LIFE
	if g.fx.rng.randf() < dt * (3.0 + 26.0 * burnt * burnt):
		g.fx.embers(e.pos + Vector2(g.fx.r(-34, 34), g.fx.r(-120, -30)), 1, HEAT, 40.0, 0.8, 60.0)
	if float(r["left"]) < LAST:
		if fmod(r["left"], 0.34) < dt:
			g.fx.stones(e.pos, 1, Color(1.12, 0.80, 0.54), 0.5, Vector2.ZERO, 2.0, "rock", 40.0)
			g._sfx("brick", e.pos, 0.0, 0.1)
		if not r.has("told"):
			r["told"] = true
			g._sfx("golem_crack", e.pos)
			g._float("Рассыпается! Прыгай!", e.pos + Vector2(-110, -260), Color("ff9a6a"))
	if float(r["left"]) <= 0.0:
		# досидел до конца: кирпич выгорел, вора засыпало
		j["brick"]["taken"] = true
		_free(e)
		_crumble(g, e)
		_off(g, _open_side(g, e.pos), true)
		g.hero.inv_t = 0.0
		g._hurt_hero(1, e.pos)
		g.hero.kb = Vector2.ZERO
		return
	if g.inp["roll"]:
		var way: Vector2 = g.inp["move"]
		_free(e)
		_crumble(g, e)
		_off(g, way if way.length() > 0.1 else _open_side(g, e.pos), true)
		return
	match r["act"]:
		"none":
			var mv: Vector2 = g.inp["move"]
			if r["calm"] > 0.0:
				return
			if mv.length() > 0.1:
				var want := mv.normalized()
				e.face = rotate_toward(e.face, want.angle(), 6.0 * dt)
				var was: Vector2 = e.pos
				e.pos = g._slide(e.pos, want * SPEED * clampf(0.3 + want.dot(Vector2.from_angle(e.face)), 0.2, 1.0) * dt, 13.0)
				var went: float = e.pos.distance_to(was)
				e.moving = went > 0.1
				var beat := int(float(r["gait"]) / 6.0)
				r["gait"] = fposmod(float(r["gait"]) + went / 7.0, 12.0)       # кадр от пройденного пути: ноги не скользят
				if int(float(r["gait"]) / 6.0) != beat:
					g._sfx("golem_step", e.pos, 2.0)
					g.shake = maxf(g.shake, 0.12)
					g.fx.puff(e.pos + Vector2(g.fx.r(-22, 22), 0), Vector2(0, -10), 0.5, Color(0.93, 0.78, 0.60, 0.6), false)
				_shove(g, e)
			else:
				e.moving = false
			if g.inp["attack"]:
				var to: Vector2 = (g.inp["aim"] as Vector2) - e.pos
				r["goal"] = to.angle() if to.length() > 10.0 else e.face
				r["act"] = "wind"
				r["at"] = 0.0
				e.moving = false
				g._sfx("golem_draw", e.pos, -3.0)
		"wind":
			e.face = rotate_toward(e.face, r["goal"], 9.0 * dt)
			if r["at"] > 0.36:
				e.face = r["goal"]
				r["act"] = "cut"
				r["at"] = 0.0
				g._sfx("club", e.pos)
		"cut":
			if r["at"] > 0.08:
				r["act"] = "stuck"
				r["at"] = 0.0
				r["left"] -= TOLL
				slam(g, e, e.pos + Vector2.from_angle(e.face) * 68.0, REACH, 16 + int(j["lv"]))
		"stuck":
			if r["at"] > 0.32:
				r["act"] = "up"
				r["at"] = 0.0
		"up":
			if r["at"] > 0.24:
				r["act"] = "none"
				r["at"] = 0.0


# великан идёт напролом: мелких раздвигает
static func _shove(g, e) -> void:
	for o in g.enemies:
		if o != e and not o.dead and not o.job.get("big", false):
			var d: Vector2 = o.pos - e.pos
			if d.length() < 44.0:
				o.pos = g._slide(o.pos, (d.normalized() if d.length() > 0.5 else Vector2.RIGHT) * 5.0, 13.0)


# кулаки в пол: враги, ящики, колонны и слабая стена
static func slam(g, e, at: Vector2, wide: float, dmg: int) -> void:
	g.shake = maxf(g.shake, 0.8)
	g._sfx("golem_slam", at)
	g._impact(0.06)
	g.juice.bump(Vector2.DOWN, 8.0)
	g.fx.slam(g, at, true, 14)
	hit_all(g, e, at, wide, dmg)


static func hit_all(g, e, at: Vector2, wide: float, dmg: int) -> void:
	for o in g.enemies.duplicate():
		if o == e or o.dead or o.straw or g._is_civ(o) or o.pos.distance_to(at) > wide + (18.0 if o.job.get("big", false) else 6.0):
			continue
		var dir: Vector2 = e.pos.direction_to(o.pos)
		if o.type == "shield":
			o.brk_t = 2.5                       # такой удар щитом не держат
		g._hurt_enemy(o, dmg, dir, 0.7)
		if not o.dead:
			o.kb = dir * 420.0
			if o.job.get("step", "") == "bones":
				load("res://deep_foes.gd").crumble(g, o)               # в крошку: уже не встанет
	for p in g.props:
		if p["pos"].distance_to(at) > wide + 14.0:
			continue
		if g._fragile(p):
			g._smash(p, at.direction_to(p["pos"]))
		elif p["name"] == "pillar":
			p["cols"] = []
			p["gone"] = true
			p["los"] = false
			g.fx.pillar(g, p["pos"])
			g._sfx("crash", p["pos"], -3.0)
		elif p.has("weak") and not p["open"]:
			_breach(g, p)
	g.props = g.props.filter(func(p): return not (p["name"] == "pillar" and p.get("gone", false)))


# ---------- слезть ----------

static func _free(e) -> void:
	e.job.erase("rider")
	if not e.job.get("tame", false):
		e.job["step"] = "jolt"
		e.job["t"] = 0.0


static func _crumble(g, e) -> void:
	e.job["burst"] = true
	e.job.erase("rider")
	load("res://golem.gd")._fall(g, e)


# в какую сторону прыгать, если вор сам не выбрал: где свободнее
static func _open_side(g, at: Vector2) -> Vector2:
	var best := Vector2.DOWN
	var far := -1.0
	for k in 8:
		var d := Vector2.from_angle(k * PI * 0.25 + PI * 0.5)
		var n := 0.0
		while n < 130.0 and not g._blocked(at + d * (n + 10.0), 13.0):
			n += 10.0
		if n > far:
			far = n
			best = d
	return best


# спрыгнул или слетел: сальто с высоты головы. Сесть негде — просто слезет рядом
static func _off(g, dir: Vector2, far: bool) -> void:
	var h = g.hero
	var top: float = maxf(0.0, h.pos.y - crown(h.ride["golem"], h.ride).y) if h.ride["step"] != "caught" else 0.0
	if h.ride["torch"] and h.torch == 1:
		h.torch = 2
	h.ride = null
	dir = dir.normalized() if dir.length() > 0.01 else Vector2.DOWN
	var to: Vector2 = h.pos
	for a in [0.0, 0.5, -0.5, 1.0, -1.0, 1.7, -1.7, 2.4, -2.4, PI]:
		for n in ([150.0, 120.0, 90.0, 60.0] if far else [96.0, 70.0, 50.0]):
			var q: Vector2 = h.pos + dir.rotated(a) * n
			if g.Leaps._way(g, h.pos, q):
				to = q
				break
		if to != h.pos:
			break
	g.Leaps._go(g, "somersault", h.pos.direction_to(to) if to != h.pos else dir, to, 46.0)
	h.leap["top"] = top
	h.breath = 1.0
	h.inv_t = maxf(h.inv_t, 0.6)


# не удержался
static func _thrown(g, r: Dictionary, e) -> void:
	var side := signf(r["slip"])
	if e.job.has("chain"):
		g.deep.Foes.Ajdaha.shrug(g, e)
	elif own(e) != null:
		own(e).shrug(g, e)
	else:
		_free(e)
	_off(g, Vector2(side, 0.25), false)
	g.hero.inv_t = 0.0
	g._hurt_hero(1, e.pos)
	g.hero.kb = Vector2.ZERO
	g._float("Сбросил!", e.pos + Vector2(-40, -200), Color("ff9a8a"))


# кирпичи летят во все стороны: достаётся тем, кто рядом
static func burst(g, e) -> void:
	e.job["burst"] = false
	g.fx.ring_dust(e.pos, 18, 320.0, Color(0.93, 0.78, 0.60, 0.72))
	g.fx.stones(e.pos, 14, Color(1.12, 0.80, 0.54), 1.0, Vector2.ZERO, 5.0, "rock", 30.0)
	g.shake = maxf(g.shake, 0.6)
	hit_all(g, e, e.pos, BURST, 11)


# удар по вору, пока он наверху, достаётся голему
static func shield(g, dmg: int, from: Vector2) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	h.inv_t = 0.35
	if r["golem"].job.has("chain") or own(r["golem"]) != null:
		return
	if r["step"] == "drive":
		r["left"] -= 0.8 * dmg
	g._sfx("hit_brick", r["golem"].pos)
	g.fx.stones(r["golem"].pos, 3, Color(1.12, 0.80, 0.54), 0.6, from.direction_to(h.pos) * 0.5, 2.0, "rock", 26.0)


# ---------- слабая стена ----------

# заложенная ниша в северной стене: треснутая кладка, в щелях свет. Кулаком вора её не взять, големом можно
static func niche(g, at: Vector2, floor_n: int) -> Dictionary:
	var p: Dictionary = g._prop("weak_wall", at.x, at.y, [], false, "deco", {"weak": floor_n, "open": false, "wide": 60.0})
	p["draw"] = func(c, q): _wall(g, c, q)
	return p


static func _breach(g, p: Dictionary) -> void:
	p["open"] = true
	p["bare"] = true
	var n: int = p["weak"]
	var at: Vector2 = p["pos"] / TS
	g._sfx("crash", p["pos"])
	g.fx.stones(p["pos"] + Vector2(0, -10), 16, Color(0.86, 0.80, 0.86), 0.9, Vector2.DOWN * 0.6, 6.0, "rock", 34.0)
	g.fx.ring_dust(p["pos"], 10, 150.0)
	g._float("Тайник!", p["pos"] + Vector2(-34, -110), Color("ffe08a"))
	g._prop("coinpile", at.x - 0.6, at.y + 0.55, [], false, "loot", {"label": "Тайник", "value": 30 + 10 * n, "time": 0.5, "vanish": true})
	var id: String = ["star_ruby", "star_dagger", "star_pearl", "star_rug"][int(p["net"]) % 4 if p.has("net") else randi() % 4]
	g._prop("lagan", at.x + 0.7, at.y + 0.6, [], false, "loot", {"label": g.GOODS[id]["name"], "value": 0, "good": id, "time": 0.5, "vanish": true})["name"] = g.GOODS[id]["spr"]


# ---------- рисование ----------

# [полоса голема, кадр, движение вора, кадр]
static func pose(e, r: Dictionary) -> Array:
	var t: float = r["t"]
	var flip: bool = Pix.Thief.facing(Vector2.from_angle(e.face))[1]
	match r["step"]:
		"mount":
			var k := clampf(t / MOUNT, 0.0, 1.0)
			return ["slam", 10 + int(k * 4.9), "mount", int(k * 8.9)]
		"hold", "stab":
			var f := _lean(r["lean"], flip)
			if r["step"] == "stab":
				return ["buck", f, "plunge", mini(10, int(t / STAB * 11.0))]
			return ["buck", f, "cling", _lean(clampf(float(r["slip"]) * 1.2 + float(r["lean"]) * 0.35 - 0.35 * float(r["grip"]), -1.0, 1.0), flip)]
	var deep := "2" if float(r["left"]) < LIFE * 0.45 else ""
	var a: float = r["at"]
	match r["act"]:
		"wind": return ["rslam" + deep, mini(7, int(a / 0.30 * 8.0)), "spur", mini(3, int(a / 0.30 * 4.0))]
		"cut": return ["rslam" + deep, 8, "spur", 4]
		"stuck": return ["rslam" + deep, 9 if a < 0.2 else 10, "spur", 5]
		"up": return ["rslam" + deep, 11 + int(a / 0.24 * 3.9), "spur", 6 + int(a / 0.24 * 1.9)]
	if e.moving:
		return ["rwalk" + deep, int(r["gait"]), "drive", int(float(r["gait"]) / 12.0 * 16.0) % 8]
	return ["ridle" + deep, int(e.t * 7.0) % 8, "drive", int(e.t * 7.0) % 8]


static func _lean(x: float, flip: bool) -> int:
	return clampi(roundi(((-x if flip else x) + 1.0) * 5.0), 0, 10)


# где на экране пол башни
static func crown(e, r: Dictionary) -> Vector2:
	if e.job.has("chain"):
		var Aj = load("res://ajdaha.gd")
		return Aj.seat(e) if r["step"] in ["hold", "stab"] else (Aj.deck(e, r["gait"]) if r["step"] == "run" else e.job["spot"])
	if own(e) != null:
		var Kn = own(e)
		return Kn.seat(e) if r["step"] in ["hold", "stab"] else (Kn.deck(e, clampf(r["gait"], 0.0, 1.0)) if r["step"] == "run" else e.pos)
	var p := pose(e, r)
	var side: Array = Pix.Thief.facing(Vector2.from_angle(e.face))
	var row: Array = Seats.AT[p[0] if Seats.AT.has(p[0]) else "buck"][side[0]]
	var q: Array = row[clampi(p[1] if Seats.AT.has(p[0]) else 5, 0, row.size() - 1)]
	var size: Array = Mob.SIZE["golem"]
	return e.pos + Vector2((float(q[0]) - size[0] * 0.5) * (-1.5 if side[1] else 1.5), (float(q[1]) - (size[1] - size[2] + 4)) * 1.5)


static func draw(g, e) -> void:
	var c: CanvasItem = g.world
	var r: Dictionary = g.hero.ride
	var p := pose(e, r)
	var look := Vector2.from_angle(e.face)
	var at: Vector2 = e.pos
	var tint := Color(1.6, 1.45, 1.4) if e.flash > 0.0 else Color.WHITE
	if r["step"] == "drive" and float(r["left"]) < LAST:
		at.x += roundf(sin(g.time * 46.0) * 1.5)
		tint = Color.WHITE.lerp(Color(1.45, 1.12, 0.85), 0.5 + 0.5 * sin(g.time * 14.0))
	Pix.shadow(c, e.pos + Vector2(0, -3), 46.0, 0.5)
	if not Mob.draw(c, "golem", p[0], p[1], at, look, tint, false):
		c.draw_rect(Rect2(at + Vector2(-44, -120), Vector2(88, 120)), Color("b07a4a"))
		c.draw_rect(Rect2(at + Vector2(-9, -72), Vector2(18, 12)), HEAT)
		g._spr_rig(g._hero_style(), g.hero.face, "idle", 0, at + Vector2(0, -116))
		return
	if String(p[0]).begins_with("rslam") and r["act"] in ["cut", "stuck"]:
		Smear.baked(c, "golem", "slam", float(r["at"]) + (0.08 if r["act"] == "stuck" else 0.0), at, look)
	var seat: Vector2 = crown(e, r) + (at - e.pos)
	var foot: Vector2 = seat + Vector2(roundf(float(r["slip"]) * 15.0), 7.5)
	if r["step"] == "mount":
		var k := clampf(r["t"] / MOUNT, 0.0, 1.0)
		foot = (r["from"] as Vector2).lerp(foot, smoothstep(0.0, 1.0, k)) + Vector2(0, -26.0 * sin(PI * k))
	_thief(g, r, p, foot)
	if r["step"] == "mount":
		return
	var t := Mob.strip("golem_top", p[0])
	if t != null:
		var side: Array = Pix.Thief.facing(look)
		var box := Rect2((seat - TOP * 0.75).round(), TOP * 1.5)
		if side[1]:
			box.size.x = -box.size.x
		c.draw_texture_rect_region(t, box, Rect2(p[1] * TOP.x, Mob.DIRS.find(side[0]) * TOP.y, TOP.x, TOP.y), tint)


static func _thief(g, r: Dictionary, p: Array, foot: Vector2) -> void:
	var h = g.hero
	var style: String = g._hero_style()
	var arm: bool = r["step"] in ["hold", "stab"]
	var w := blade(g)
	var back: bool = Pix.Thief.facing(Vector2.from_angle(h.face))[0] in ["up", "ne"]
	var hand: Vector2 = g._hand(style, p[2], p[3], h.face, foot)
	Pix.mat = g._arm_mat()
	var ang := PI * 0.5                                       # клинок остриём вниз
	if w["blunt"]:
		ang = g._side_ang(h.face, lerpf(-1.9, 0.9, smoothstep(0.35, 0.56, float(r["t"]) / STAB)) if r["step"] == "stab" else -1.1)
	elif r["step"] == "hold":
		ang = g._side_ang(h.face, 0.9)
	if arm and back:
		Pix.held(g.world, w["spr"], hand, ang)
	g._spr_rig(style, h.face, p[2], p[3], foot)
	if arm and not back:
		Pix.held(g.world, w["spr"], hand, ang)
	Pix.mat = ""


# на полу под големом: куда ударит (золотой круг — свой)
static func low(g, e) -> void:
	var r = g.hero.ride
	if r == null or r["step"] != "drive" or not r["act"] in ["wind", "cut"]:
		return
	var at: Vector2 = e.pos + Vector2.from_angle(r["goal"]) * 68.0
	g.world.draw_circle(at, REACH, Color(1.0, 0.80, 0.30, 0.16))
	g.world.draw_arc(at, REACH, 0.0, TAU, 40, Color("ffd87a"), 3.0)


# поверх темноты: можно лезть; куда жать; когда бить
static func draw_over(g, c: CanvasItem) -> void:
	if g.mode != "play" or g.lvl.key != "deep":
		return
	var h = g.hero
	if not on(h):
		g.deep.Foes.Knight.hint(g, c)
		g.deep.Foes.Nigora.high(g, c)
		for e in g.enemies:
			if e.job.get("kind", "") == "golem" and not e.dead and e.job["step"] == "stuck" and _far(h, e) < 260.0:
				# бегущие вверх уголки от увязших кулаков к голове
				var a: Vector2 = (e.job["spot"] as Vector2) if e.job["wide"] < 90.0 else e.pos + Vector2.from_angle(e.face) * 50.0
				var b: Vector2 = e.pos + Vector2(0, -124)
				for k in 4:
					var u := fmod(g.time * 1.3 + k * 0.25, 1.0)
					var q := a.lerp(b, u) + Vector2(0, -34.0 * sin(PI * u))
					var col := Color(1.0, 0.92, 0.5, sin(PI * u))
					var up := (b - a).normalized()
					var s := Vector2(-up.y, up.x)
					c.draw_polyline(PackedVector2Array([q - up * 7.0 + s * 9.0, q + up * 4.0, q - up * 7.0 - s * 9.0]), Color(0.1, 0.05, 0.05, col.a * 0.7), 7.0)
					c.draw_polyline(PackedVector2Array([q - up * 7.0 + s * 9.0, q + up * 4.0, q - up * 7.0 - s * 9.0]), col, 3.5)
		return
	g.deep.Foes.Nigora.high(g, c)
	var r: Dictionary = h.ride
	if not r["step"] in ["hold", "stab"]:
		return
	var at: Vector2 = crown(r["golem"], r) + Vector2(0, -20)
	if r["phase"] == "lull":
		if r["step"] == "hold":
			_key(c, at + Vector2(0, -88), "ЛКМ", Color("ffe08a"), false)
	else:
		var s := -float(r["side"])                               # жать против рывка
		_key(c, at + Vector2(s * 58.0, -22), "D" if s > 0.0 else "A", Color("8ff0c8") if float(r["grip"]) == s else Color("ffe08a"), float(r["grip"]) == s)
		var tip := at + Vector2(s * 92.0 + s * 5.0 * sin(g.time * 14.0), -22)
		c.draw_colored_polygon(PackedVector2Array([tip + Vector2(-s * 10.0, -11), tip + Vector2(s * 7.0, 0), tip + Vector2(-s * 10.0, 11)]), Color("ffe08a"))


static func _key(c: CanvasItem, at: Vector2, text: String, col: Color, down: bool) -> void:
	text = Opt.say(text)
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 18.0
	var box := Rect2(at + Vector2(-w * 0.5, -15 + (2 if down else 0)), Vector2(w, 28))
	c.draw_rect(box.grow(2.0), Color(0.08, 0.05, 0.07, 0.9))
	c.draw_rect(box, Color(0.20, 0.14, 0.16, 0.95))
	c.draw_rect(box, col, false, 2.0)
	c.draw_string(f, box.position + Vector2(9, 20), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)


# северная стена: место удара и ниша
static func _wall(g, c: CanvasItem, p: Dictionary) -> void:
	Pix.spr(c, "weak_wall", p["pos"], 3, 1 if p["open"] else 0)
	if not p["open"]:
		return
	c.draw_circle(p["pos"] + Vector2(0, -26), 20.0, Color(1.0, 0.7, 0.3, 0.10 + 0.04 * sin(g.time * 3.0)))
