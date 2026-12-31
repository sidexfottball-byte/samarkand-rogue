extends RefCounted
# Ловкость вора: всё на одном Пробеле.
#   Пробел — перекат (game._begin_dodge), бесплатный.
#   Пробел ещё раз на ходу — рывок: быстро и далеко, можно повернуть, но попасть по вору можно.
#   Пробел прямо во врага, бочку, стол — сальто через голову. Пробел прямо в стену — прыжок от неё назад, через погоню.
#   Спрыгнул с крыши — приземление: с Shift тихо.
# Рывок, сальто и прыжок тратят дыхание (hero.breath), оно возвращается за BREATH секунд. С Shift всё тише, рывок короче.
# Стены и двери закрыты по-прежнему: путь проверяется до прыжка, негде сесть — выйдет простой перекат.
# Движения сняты в Blender (tools/blender/moves.py, LEAPS), высоту полёта добавляем здесь.
const Pix := preload("res://pix.gd")
const Walls := preload("res://walls.gd")      # бег по стенам, правая кнопка
const TS := 48.0
const R := 13.0
const BREATH := 3.0
const TIME := {"rush": 0.24, "somersault": 0.52, "wallflip": 0.62, "landing": 0.5, "wallrun": 0.95, "wallup": 0.86, "walloff": 0.44, "plunge": 0.55, "slide": 0.56}
const SPIN := {"somersault": [0.16, 0.82, 1.0], "wallflip": [0.12, 0.84, -1.0], "wallup": [0.46, 0.88, -1.0]}      # как SPINS в moves.py
const DASH := 190.0
const REACH := 100.0           # с какого расстояния перелетает врага
const FOOLED := 6.0            # второй раз подряд того же врага не обмануть
const LOST := 0.8              # столько ищет вора, пока тот летит и садится
# через что можно перемахнуть; могилы, деревья, прилавки и двери — нет
const LOW := ["barrel", "hbarrel", "crate", "chest", "keychest", "table", "sack", "urn", "kumgan", "jug", "coinpile", "scrolls", "spice", "ivory", "plant", "tandir", "anvil", "bales", "hay", "well", "jinn_jug", "camel_load", "suzani", "candle"]


static func breathe(g, dt: float) -> void:
	var h = g.hero
	h.breath = minf(1.0, h.breath + dt / (BREATH * (0.8 if g._wearing("leather") else 1.0) * g.runes.roll(g) * (0.8 if h.fresh else 1.0) * (0.75 if g.Dishes.has("barak") else 1.0) / (1.0 + 0.15 * g._up("wind"))))


static func mine(h) -> bool:
	return h.roll_t > 0.0 and TIME.has(h.dodge)


static func ready(h) -> bool:
	return h.breath >= 1.0


static func tick(g, dt: float) -> void:
	var h = g.hero
	if not Walls.on(h):
		breathe(g, dt)
	h.eager = maxf(0.0, h.eager - dt)
	if h.roll_t > 0.0 and g.inp.get("throw", false):
		h.grip = true          # нажал заранее: зацепится, как только перекат кончится
	if h.roll_t > 0.0 and g.inp.get("left_click", false):
		h.eager = h.roll_t + 0.15      # щёлкнул на лету — ударит, как только встанет на ноги


# Пробел на земле. true — вышло сальто или прыжок от стены, false — обычный перекат
static func press(g, move: Vector2, aim: Vector2) -> bool:
	var h = g.hero
	if g.Siab.press(g, move) or g.Acro.Hop.from_ground(g, move):
		return true
	if g.Skids.press(g, move.normalized() if move.length() >= 0.1 else Vector2.ZERO):
		return true
	if g.Vaults.gap(g, move.normalized() if move.length() >= 0.1 else Vector2.from_angle(h.face)):
		return true
	if not ready(h) or g.hero_drag != null:
		return false
	var dir: Vector2 = move.normalized() if move.length() >= 0.1 else h.pos.direction_to(aim)
	if dir.is_zero_approx():
		return false
	if g.Guild.gap(g, dir):
		return true
	var foe = _foe(g, dir)
	if foe != null:
		for far in [56.0, 46.0, 66.0, 36.0]:
			var to: Vector2 = foe.pos + dir * far
			if _way(g, h.pos, to):
				_go(g, "somersault", dir, to, 74.0)
				if foe.over_t <= 0.0:
					foe.over_t = FOOLED
				h.leap["foe"] = foe
				return true
		return false
	if move.length() < 0.1:
		return false
	if _hits_low(g, h.pos + dir * 26.0):
		for k in range(5, 15):
			var to: Vector2 = h.pos + dir * k * 10.0
			if _free(g, to):
				if _way(g, h.pos, to) and k > 5:
					_go(g, "somersault", dir, to, 50.0)
					return true
				return false
		return false
	var n := _wall(g, dir)
	if n != Vector2.ZERO:
		for far in [176.0, 146.0, 116.0, 86.0]:
			var to: Vector2 = h.pos + n * far
			if _way(g, h.pos, to):
				_go(g, "wallflip", -n, to, 44.0)
				return true
	return false


# Пробел второй раз, пока катится или только что встал: рывок, можно в новую сторону
static func again(g) -> bool:
	var h = g.hero
	if Walls.on(h):
		if g.inp["roll"]:
			Walls.off(g)
		return true
	if not g.inp["roll"] or not ready(h) or h.numb_t > 0.0 or h.atk_t > 0.0 or g.hero_drag != null:
		return false
	if h.roll_t > 0.0:
		if TIME.has(h.dodge) or h.dodge_duration - h.roll_t < 0.05:
			return false
	elif h.after_t <= 0.0:
		return false
	var move: Vector2 = g.inp["move"]
	var dir: Vector2 = move.normalized() if move.length() >= 0.1 else h.roll_dir
	if h.inv_t <= h.roll_t + 0.03:
		h.inv_t = minf(h.inv_t, 0.05)      # неуязвим только перекат: рывок быстрый, но не щит
	_go(g, "rush", dir, h.pos, 0.0)
	h.leap["far"] = DASH * (0.7 if h.sneaking else 1.0) * g.Suits.val(g, "dodge", 1.0)
	return true


# сверху на землю: с крыши
static func drop(g, quiet: bool) -> void:
	var breath: float = g.hero.breath
	_go(g, "landing", Vector2.DOWN, g.hero.pos, 0.0)
	g.hero.breath = breath
	g.hero.leap["quiet"] = quiet
	g.hero.inv_t = maxf(g.hero.inv_t, 0.3)


static func _go(g, what: String, dir: Vector2, to: Vector2, high: float) -> void:
	var h = g.hero
	h.dodge = what
	h.dodge_duration = TIME[what]
	h.dodge_distance = h.pos.distance_to(to)
	h.roll_t = h.dodge_duration
	h.roll_dir = dir
	h.face = dir.angle()
	h.step_dir = Vector2.ZERO
	h.breath = 0.0
	h.roll_cd = h.dodge_duration + 0.25
	h.after_t = 0.0
	h.leap = {"from": h.pos, "to": to, "high": high, "down": false, "tail": []}
	if what in ["walloff", "wallflip", "wallup"] and g.town != null and not g.houses.on:
		g.Tents.snap(h, h.pos.direction_to(to))      # по пути навес лавки: сесть на него
	if what in ["somersault", "wallflip", "wallup"]:
		h.inv_t = maxf(h.inv_t, h.dodge_duration * 0.78)
	if what == "landing":
		return
	g._noise(h.pos, {"rush": 4.0, "somersault": 3.4, "wallflip": 3.6, "wallup": 3.6, "walloff": 3.0}[what] * (0.5 if h.sneaking else 1.0) * g._quiet_k(), true)
	var hush := -6.0 if h.sneaking else 0.0
	if what == "walloff":
		g._sfx("wall_off", null, hush, 0.08)
	elif what == "somersault":
		g._sfx("roll", null, hush, 0.12)
	else:
		g._sfx("sw_light", null, hush, 0.12)
	if g.parkour.at(h.pos):      # прыгнул с перекладины или столба: пыли под ногами нет
		return
	g.juice.dust(h.pos, 5, -dir if not what.begins_with("wall") else dir, 1.1, g._dust_col(h.pos))
	g.fx.roll(g)


static func u(h) -> float:
	return 1.0 - h.roll_t / h.dodge_duration


static func advance(g, dt: float) -> void:
	var h = g.hero
	if Walls.on(h):
		Walls.advance(g, dt)
		return
	var was := u(h)
	h.roll_t = maxf(0.0, h.roll_t - dt)
	var now := u(h)
	var l: Dictionary = h.leap
	match h.dodge:
		"rush":
			var step: float = l["far"] * (_burst(now) - _burst(was))
			var n := maxi(1, ceili(step / 8.0))
			for k in n:
				h.pos = g._slide(h.pos, h.roll_dir * (step / n), R)
			l["tail"].push_front(h.pos)
			if l["tail"].size() > 7:
				l["tail"].pop_back()
			if was < 0.84 and now >= 0.84:
				g.juice.dust(h.pos + h.roll_dir * 14.0, 4, h.roll_dir, 1.0, g._dust_col(h.pos))
		"slide": g.Skids.advance(g, was, now)
		"somersault":
			h.pos = l["from"].lerp(l["to"], _air(now, 0.14, 0.80))
		"landing":
			if l.has("v"):
				h.pos = g._slide(h.pos, l["v"] * dt * (1.0 - now), R)
		"walloff":
			h.pos = l["from"].lerp(l["to"], _air(now, 0.04, 0.80))
		"wallup":
			h.pos = l["from"].lerp(l["to"], _air(now, 0.46, 0.88))
			for k in [0.10, 0.22, 0.34, 0.46]:      # три шага по кладке и толчок
				if was < k and now >= k:
					g.juice.dust(h.pos + h.roll_dir * 14.0 + Vector2(0, -10 - lift(h)), 2, -h.roll_dir, 0.7, g._dust_col(h.pos))
					g._sfx("wall_off" if k > 0.4 else "wall_step", null, -2.0, 0.08)
		"wallflip":
			h.pos = l["from"].lerp(l["to"], _air(now, 0.30, 0.82))
			if was < 0.28 and now >= 0.28:      # толчок: пыль со стены
				g.juice.dust(h.pos + h.roll_dir * 16.0 + Vector2(0, -36), 4, -h.roll_dir, 0.9, g._dust_col(h.pos))
				g._sfx("step_stone", null, 0.0, 0.1)
	if l.has("tent") or l.has("off"):
		g.Tents.aim(g, now)
		if not is_same(l, h.leap):
			return
	var touch: float = {"somersault": 0.80, "wallflip": 0.82, "landing": 0.42, "wallup": 0.88, "walloff": 0.80}.get(h.dodge, 2.0)
	if not l["down"] and now >= touch:
		l["down"] = true
		if l.has("skin") or l.has("shelf"):
			g.Hides.land(g)
			return
		if l.has("tent") or l.has("roof"):
			g.Tents.land(g)
			return
		_touch(g)
		if l.has("stomp"):
			g.Tents.stomp(g)
	if h.roll_t <= 0.0 and h.dodge == "plunge":
		h.leap = {}
		g.parkour.out(g)
	elif h.roll_t <= 0.0:
		h.chain_t = 0.2 if h.dodge == "walloff" else 0.0
		h.leap = {}


static func _touch(g) -> void:
	var h = g.hero
	if h.dodge == "landing":
		var quiet: bool = h.leap.get("quiet", false)
		g._noise(h.pos, (0.8 if quiet else 6.0) * g._quiet_k(), true)
		if quiet:
			g._sfx("step_soft", null, 0.0, 0.1)
		else:
			g._sfx("thud", null, 0.0, 0.1)
		g.juice.dust(h.pos, 3 if quiet else 8, Vector2.ZERO, 0.8 if quiet else 1.4, g._dust_col(h.pos))
		if not quiet:
			g.fx.ring_dust(h.pos, 8, 110.0)
			g.juice.bump(Vector2.DOWN, 3.0)
		return
	g.ears.hero_step(g)
	g.juice.dust(h.pos, 4, Vector2.ZERO, 1.0, g._dust_col(h.pos))


static func _burst(x: float) -> float:
	x = clampf((x - 0.08) / 0.84, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 2.0)


static func _air(x: float, a: float, b: float) -> float:
	return clampf((x - a) / (b - a), 0.0, 1.0)


# высота ног над землёй
static func lift(h) -> float:
	var y := _rise(h)
	if h.leap.has("land") and y >= 0.0:      # садится не на землю, а на навес или на крышу
		var a: Array = {"somersault": [0.14, 0.80], "walloff": [0.0, 0.80], "wallup": [0.46, 0.88], "wallflip": [0.30, 0.82]}.get(h.dodge, [0.0, 1.0])
		y += float(h.leap["land"]) * _air(u(h), a[0], a[1])
	return y


static func _rise(h) -> float:
	if not mine(h):
		return 0.0
	var now := u(h)
	match h.dodge:
		"wallrun":
			return Walls.height(h)
		"walloff":
			var x := _air(now, 0.0, 0.80)
			return float(h.leap.get("start", 0.0)) * (1.0 - x) + 4.0 * x * (1.0 - x) * float(h.leap["high"])
		"wallup":
			var x := _air(now, 0.46, 0.88)
			return 74.0 * smoothstep(0.02, 0.44, now) * (1.0 - x) + 4.0 * x * (1.0 - x) * float(h.leap["high"])
		"somersault":
			var x := _air(now, 0.14, 0.80)
			return 4.0 * x * (1.0 - x) * float(h.leap["high"]) + (1.0 - x * x) * float(h.leap.get("top", 0.0))      # top — прыгнул с головы голема
		"wallflip":
			var x := _air(now, 0.30, 0.82)
			return 36.0 * smoothstep(0.04, 0.26, now) * (1.0 - x) + 4.0 * x * (1.0 - x) * float(h.leap["high"])
		"landing":
			var x := minf(1.0, now / 0.42)
			return (1.0 - x * x) * float(h.leap.get("drop", 150.0))
	return 0.0


# сколько оборотов уже сделал
static func turned(h) -> float:
	var s: Array = SPIN.get(h.dodge, [])
	if s.is_empty():
		return 0.0
	var k := _air(u(h), s[0], s[1])
	return float(s[2]) * (0.65 * k + 0.35 * smoothstep(0.0, 1.0, k))


# ---------- куда можно ----------

static func _foe(g, dir: Vector2):
	var best = null
	var bd := REACH
	for e in g.enemies:
		if e.dead or e.straw or g._is_civ(e) or e.job.get("big", false) or e.type in ["dev", "golem"]:
			continue
		var to: Vector2 = e.pos - g.hero.pos
		var along := to.dot(dir)
		if along < 10.0 or along > bd or absf(to.cross(dir)) > 26.0:
			continue
		bd = along
		best = e
	return best


# вплотную стена, и вор жмёт прямо в неё: куда от неё прыгать
static func _wall(g, dir: Vector2) -> Vector2:
	for n in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if dir.dot(-n) > 0.92 and g._blocked(g.hero.pos - n * 10.0, R):
			return n
	return Vector2.ZERO


static func _free(g, p: Vector2) -> bool:
	return not g._blocked(p, R) and g._prop_pen(p, R) <= 0.0


static func _hits_low(g, p: Vector2) -> bool:
	for pr in g.props:
		if pr["name"] in LOW:
			for c in pr["cols"]:
				if p.distance_to(pr["pos"] + c[0]) < R + float(c[1]):
					return true
	return false


# по дороге ни стен, ни высоких вещей, а в конце есть куда сесть
static func _way(g, a: Vector2, b: Vector2) -> bool:
	if not _free(g, b):
		return false
	var n := maxi(1, ceili(a.distance_to(b) / 10.0))
	for k in range(1, n):
		var q := a.lerp(b, float(k) / n)
		if g._blocked(q, 8.0):
			return false
	for pr in g.props:
		if pr["name"] in LOW:
			continue
		for c in pr["cols"]:
			var cp: Vector2 = pr["pos"] + c[0]
			if Geometry2D.get_closest_point_to_segment(cp, a, b).distance_to(cp) < 8.0 + float(c[1]) and a.distance_to(cp) > R + float(c[1]):
				return false
	return true


# ---------- рисунок ----------

static func draw(g, style: String, frame: int, mod: Color) -> void:
	var h = g.hero
	var up := Vector2(0, -roundf(lift(h)))
	if g.Relics.lunge(g, style, frame, mod):
		return
	var move: String = Walls.anim(h) if h.dodge == "wallrun" else "smooth_" + h.dodge
	if h.dodge == "rush":
		# след: вор двоится, как от быстрой кисти
		var tail: Array = h.leap.get("tail", [])
		for k in [6, 4, 2]:
			if k < tail.size() and tail[k].distance_to(h.pos) > 10.0:
				g._spr_rig(style, h.face, "smooth_rush", maxi(6, frame - k), tail[k], Color(0.55, 1.15, 1.2, 0.44 - 0.055 * k))
	var back: bool = String(Pix.Thief.facing(Vector2.from_angle(h.face))[0]) in ["up", "ne"]
	if back:
		_arm(g, style, move, frame, up)
	if h.dodge == "plunge":      # проваливается: тонет в темноте
		var k := u(h)
		g._spr_rig(style, h.face, "smooth_landing", 3, h.pos + Vector2(0, 46.0 * k * k), Color(1.0 - k, 1.0 - k, 1.0 - k, 1.0 - smoothstep(0.35, 0.9, k)))
		return
	g._spr_rig(style, h.face, move, frame, h.pos + up, mod)
	if not back:
		_arm(g, style, move, frame, up)


# оружие остаётся в руке и крутится вместе с вором
static func _arm(g, style: String, move: String, frame: int, up: Vector2) -> void:
	var h = g.hero
	if h.carry != null or g.houses.bare():
		return
	var w: Dictionary = g._weapon_def()
	var spr := String(w["spr"])
	var rest: float = {"scatter": 0.5, "crossbow": 0.32, "matchlock": 0.48, "shamshir": 0.28, "sword": 0.28, "sickle": 0.28, "warhammer": 0.28, "halberd": 0.28, "whip": 0.4, "flail": 0.35, "kisten": 0.45, "twin": 0.4, "kard": 0.3, "staff": 0.2, "chekan": 0.5, "claws": 0.3, "zulfikar": 0.3, "war_fan": 0.4, "throwing": 0.4, "blowpipe": 0.5}.get(spr, -9.0)
	if rest < -8.0:
		if not (g._blade_active() or g._stolen_active() and h.weapon["id"] != "bow"):
			return
		rest = {"spear": -1.45, "mace": 0.9, "axe": 0.9}.get(spr, 0.75)
	if h.dodge == "rush" and spr != "spear":
		rest = lerpf(rest, 2.7, smoothstep(0.1, 0.3, u(h)) - smoothstep(0.75, 0.95, u(h)))      # клинок отведён назад
	var spin := turned(h) * TAU
	var ang := rest
	if String(Pix.Thief.facing(Vector2.from_angle(h.face))[0]) in ["up", "down"]:
		if cos(spin) < 0.0:
			ang = -rest
	else:
		ang += spin
	var hand: Vector2 = g._hand(style, move, frame, h.face, h.pos + up)
	Pix.held(g.world, spr, hand, g._side_ang(h.face, ang), Color("e6a16c"), 6.0 if spr == "spear" else -1.0)


# дыхание: видно, только пока возвращается
static func draw_breath(g, c: CanvasItem) -> void:
	var h = g.hero
	if h.breath >= 1.0 or h.dead or h.hide != null:
		return
	var at: Vector2 = (h.pos + Vector2(-15, 9)).round()
	c.draw_rect(Rect2(at - Vector2(1.5, 1.5), Vector2(33, 6)), Color(0.08, 0.06, 0.12, 0.7))
	c.draw_rect(Rect2(at, Vector2(30.0 * h.breath, 3)), Color("5fe0d0") if h.breath < 0.97 else Color("d8fff8"))
