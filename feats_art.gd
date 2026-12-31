extends RefCounted
# Как выглядят приёмы (feats.gd): кнут живой верёвкой, цепи звеньями, гиря, вторая рука, замах с искрой на острие и сами супер-удары.
# На урон, шум и случайность игры ничего отсюда не влияет.
const Pix := preload("res://pix.gd")
const Feats := preload("res://feats.gd")
const Combos := preload("res://combos.gd")
const Holds := preload("res://holds.gd")
const PX := 1.5
const INK := Color("20192c")
const LEATHER := [Color("20141c"), Color("7a4326"), Color("c07a3e"), Color("f0b46c")]
const STEEL := [Color("191a28"), Color("56627e"), Color("a4b4c6"), Color("f2f8fc")]
const SKIN := Color("e6a16c")
# что держим в покое и под каким углом (для взгляда вправо)
const REST := {"whip": 0.55, "flail": 0.35, "kisten": 0.45, "twin": 0.62, "kard": 0.55, "staff": -1.32, "chekan": 0.7, "claws": 0.5, "zulfikar": 0.34, "war_fan": 0.5, "chakra": 0.7, "throwing": 0.5, "fire_pot": -1.2, "blowpipe": 0.62, "akinak": 0.5, "orlat": 0.42, "mahayra": 0.5, "gurz": 0.9, "baktra": 0.9}
const BOTH := ["twin", "claws", "war_fan"]          # в обеих руках
const LONG := {"kisten": 34.0, "flail": 13.0}

static var later_ := []                   # отложенные вспышки: [через сколько, что]
static var gleam := 0.0
# у вора: h.lash — кнут на супере {t, dur, to, coil}, h.tip — остриё в руке, там горит искра замаха


static func later(sec: float, what: Callable) -> void:
	later_.append([sec, what])


static func tick(g, dt: float) -> void:
	gleam += dt
	Holds.tick(g, dt)
	for q in later_:
		q[0] -= dt
	var now := later_.filter(func(q): return q[0] <= 0.0)
	later_ = later_.filter(func(q): return q[0] > 0.0)
	for q in now:
		q[1].call()
	alive(g, dt)


# живые части одного вора: кнут на супере, круги цепа и посоха, искры замаха. Для друга зовёт net_show.gd
static func alive(g, dt: float) -> void:
	var h = g.hero
	if not h.lash.is_empty():
		h.lash["t"] += dt
		if h.lash["t"] >= h.lash["dur"] or h.dead:
			h.lash = {}
	if not Feats.charging(g):
		return
	var w: String = Feats.id(g)
	var tint := Color(Feats.LIST[w]["tint"])
	if Feats.full(h):
		if w == "flail":
			_whirl(g, h, dt)
		elif w == "staff":
			h.lash_t -= dt
			if h.lash_t <= 0.0:
				h.lash_t = 0.075
				g.fx.smear.swing(g, h, "staff", 62.0, h.spun * 19.0, 2.5, 1.0, 0.13, 38.0)
				if int(h.spun / 0.075) % 4 == 0:
					g._sfx("sw_spear", null, -9.0, 0.1)
		elif g.fx.rng.randf() < dt * 12.0:
			g.fx.embers(h.tip, 1, tint, 26.0, 0.45, 34.0)
	elif g.fx.rng.randf() < dt * 26.0:
		# искры слетаются к острию
		var a: float = g.fx.rng.randf() * TAU
		var from: Vector2 = h.tip + Vector2.from_angle(a) * 26.0
		g.fx.embers(from, 1, tint, 4.0, 0.22, 0.0, -Vector2.from_angle(a) * 110.0)


static func _whirl(g, h, _dt: float) -> void:
	h.whirl_t -= _dt
	if h.whirl_t > 0.0:
		return
	h.whirl_t = 0.085
	var r: float = Feats.whirl_r(h)
	g.fx.smear.swing(g, h, "flail", r, spin_a(h), 2.7, 1.0, 0.16, 36.0)
	var d := Vector2.from_angle(spin_a(h))
	g.fx.puff(h.pos + d * r * 0.86, d.orthogonal() * 50.0 + Vector2(0, -8), 0.45, g.fx._dusty(g, h.pos), false)
	if r > 120.0:
		g.fx.embers(h.pos + Vector2(0, -34) + d * r * 0.9, 1, Color("ffb060"), 40.0, 0.4, 20.0, d.orthogonal() * 90.0)


static func spin_a(h) -> float:
	return h.spun * (11.0 + 3.0 * minf(1.0, h.spun / Feats.FLAIL_LONG))


# ---------- куски ----------

static func snap(v: Vector2) -> Vector2:
	return (v / PX).floor() * PX


# верёвка по точкам: контур, тело, свет сверху; к концу тоньше
static func rope(c: CanvasItem, pts: PackedVector2Array, w0: float, w1: float, cols: Array) -> void:
	var n := pts.size()
	for layer in 3:
		var before := Vector2.INF
		for i in n:
			var w := maxf(PX, snappedf(lerpf(w0, w1, float(i) / maxi(1, n - 1)), PX))
			var p := snap(pts[i] - Vector2(w, w) * 0.5)
			if p == before:
				continue
			before = p
			match layer:
				0: c.draw_rect(Rect2(p - Vector2(PX, PX), Vector2(w + 2 * PX, w + 2 * PX)), cols[0])
				1: c.draw_rect(Rect2(p, Vector2(w, w)), cols[2] if (i / 4) % 2 == 0 else cols[1])
				2:
					if w > PX and i % 3 == 0:
						c.draw_rect(Rect2(p, Vector2(PX, PX)), cols[3])


# кривая из опорных точек, по точке на каждую точку экрана
static func curve(at: Callable, far: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := clampi(int(far / 1.6), 10, 170)
	for i in n + 1:
		out.append(at.call(float(i) / n))
	return out


# цепь: звенья то плашмя, то ребром. sag — провис
static func chain(c: CanvasItem, a: Vector2, b: Vector2, sag: float) -> void:
	var far := a.distance_to(b)
	var n := maxi(2, roundi(far / 6.0))
	for layer in 2:
		for i in range(0, n + 1):
			var u := float(i) / n
			var p := a.lerp(b, u) + Vector2(0, sin(u * PI) * sag)
			var flat := i % 2 == 0
			var s := Vector2(4.5, 4.5) if flat else Vector2(3.0, 3.0)
			var q := snap(p - s * 0.5)
			if layer == 0:
				c.draw_rect(Rect2(q - Vector2(PX, PX), s + Vector2(PX, PX) * 2.0), STEEL[0])
			elif flat:
				c.draw_rect(Rect2(q, s), STEEL[2])
				c.draw_rect(Rect2(q + Vector2(PX, PX), Vector2(PX, PX)), STEEL[0])
				c.draw_rect(Rect2(q, Vector2(PX, PX)), STEEL[3])
			else:
				c.draw_rect(Rect2(q, s), STEEL[1])


static func way(h) -> float:
	return 1.0 if cos(h.face) >= -0.01 else -1.0


# куда свисает груз: качается от шага
static func hang(h, long: float) -> Vector2:
	var sway: float = sin(float(h.gait) / 12.0 * TAU) * 0.32 if h.moving else sin(h.t * 1.7) * 0.07
	var drift := clampf(-h.step_dir.x * 0.12, -0.5, 0.5)
	return Vector2.from_angle(PI / 2.0 + sway - drift) * long


# под каким углом держит парное: сбоку правый клинок вниз, левый наготове, с остальных сторон — врозь, чтобы видно было оба
static func pair(g, second: bool) -> float:
	var h = g.hero
	var df: Array = Pix.Thief.facing(Vector2.from_angle(h.face))
	var out := -1.0 if df[1] else 1.0
	if df[0] == "right":
		return Vector2(cos(-0.42 if second else 0.98) * out, sin(-0.42 if second else 0.98)).angle()
	var a := 0.62 if df[0] in ["down", "se"] else 0.30
	return Vector2(cos(a) * out * (-1.0 if second else 1.0), sin(a)).angle()


# вторая ладонь: по другую сторону тела
static func other(g, hand: Vector2) -> Vector2:
	var h = g.hero
	var palm: Array = Combos.left(g)
	if not palm.is_empty():
		return palm[0]
	var side := String(Pix.Thief.facing(Vector2.from_angle(h.face))[0])
	if side in ["down", "up"]:
		return Vector2(2.0 * h.pos.x - hand.x, hand.y)
	return hand + Vector2(-15.0 * way(h), 3.0 if side == "se" else -2.0)


# ---------- в руке ----------

# гибкое и парное рисуем сами. prog — доля удара; true — нарисовано
static func swing(g, hand: Vector2, prog: float) -> bool:
	var h = g.hero
	var c: CanvasItem = g.world
	var w: String = Feats.id(g)
	var def: Dictionary = g._weapon_def()
	var arc := float(def["arc"])
	var side := way(h)
	if g.NewArms.swing(g, hand, prog):
		return true
	var u := smoothstep(0.08, 0.78, prog)
	var a: float = h.face + side * lerpf(-1.0, 1.0, u) * maxf(0.9, arc * 0.5) * (-1.0 if h.reverse_cut else 1.0)
	if h.spin:
		a = g.hero_look[3]
	match w:
		"whip":
			var far := float(def["range"])
			var crack := smoothstep(0.24, 0.50, prog) * (1.0 - smoothstep(0.60, 0.98, prog))
			Pix.held(c, "whip", hand, lerp_angle(g._side_ang(h.face, -2.3), h.face, smoothstep(0.1, 0.42, prog)))
			if h.lash.is_empty():
				_whip(c, h, hand, h.pos + Vector2(0, -28) + Vector2.from_angle(h.face) * far, crack, prog)
			else:
				_lasso(c, h, hand)
			return true
		"flail", "kisten":
			var long: float = LONG[w]
			Pix.held(c, w, hand, a)
			var end_ := hand + Vector2.from_angle(a) * (27.0 if w == "flail" else 13.0)
			# груз отстаёт на замахе и обгоняет руку на ударе
			var lag := lerpf(1.7, -0.35, smoothstep(0.2, 0.62, prog)) * side * (-1.0 if h.reverse_cut else 1.0)
			var b := a - lag
			var end := end_ + Vector2.from_angle(b) * long * lerpf(0.8, 1.25 if w == "kisten" else 1.0, u)
			if h.hurl.is_empty():
				chain(c, end_, end, 0.0)
				_head(c, w, end, b)
				h.tip = end
			return true
		"twin", "claws", "war_fan":
			var first: bool = not h.reverse_cut
			var off := other(g, hand)
			var strike_ := lerp_angle(g._side_ang(h.face, 0.6), a, smoothstep(0.0, 0.2, prog) - smoothstep(0.85, 1.0, prog))
			var wait: float = h.face - side * 0.9
			var spr := String(def["spr"])
			Pix.held(c, spr, off, wait if first else strike_)
			Pix.held(c, spr, hand, strike_ if first else wait)
			h.tip = Pix.tip
			return true
		"kard":
			var out := sin(clampf(prog, 0.0, 1.0) * PI)
			Pix.held(c, "kard", hand + Vector2.from_angle(h.face) * out * 9.0, h.face, SKIN)
			h.tip = Pix.tip
			return true
		"staff":
			Pix.held(c, "staff", hand, a, SKIN, 15.0)
			h.tip = Pix.tip
			Pix.fist(c, hand + Vector2.from_angle(a) * 13.0, SKIN)
			return true
	return false


# голова цепа или гиря
static func _head(c: CanvasItem, w: String, at: Vector2, a: float) -> void:
	if w == "flail":
		Pix.piece(c, "flail_bar", at, a)
	else:
		Pix.piece(c, "kisten_ball", at + Vector2.from_angle(a) * 5.0, a)


# спокойно держит или копит
static func hold(g, hand: Vector2) -> bool:
	var h = g.hero
	var w: String = Feats.id(g)
	if not REST.has(w):
		return false
	if g.NewArms.hold(g, hand):
		return true
	var c: CanvasItem = g.world
	var spr := String(g._weapon_def()["spr"])
	var a: float = g._side_ang(h.face, REST[w])
	match w:
		"whip":
			Pix.held(c, "whip", hand, a)
			_coil(c, hand + Vector2.from_angle(a) * 10.0, h)
		"flail", "kisten":
			Pix.held(c, w, hand, a)
			var end_ := hand + Vector2.from_angle(a) * (27.0 if w == "flail" else 13.0)
			if h.hurl.is_empty():
				var end := end_ + hang(h, LONG[w] * (0.62 if w == "kisten" else 0.9))
				chain(c, end_, end, 0.0)
				_head(c, w, end, (end - end_).angle())
		"twin", "claws", "war_fan":
			if Combos.left(g).is_empty() and h.torch != 2:
				Pix.held(c, spr, other(g, hand), a)
			Pix.held(c, spr, hand, pair(g, false))
		"staff":
			Pix.held(c, "staff", hand, a, SKIN, 12.0)
		_:
			Pix.held(c, spr, hand, a)
	return true


# левый клинок или коготь в покое и на ходу: свой слой, потому что левая рука бывает за телом, когда правая перед ним
static func hold_left(g, front: bool) -> void:
	var h = g.hero
	var w: String = Feats.id(g)
	if not w in BOTH or h.torch == 2 or h.dead or h.atk_t > 0.0 or h.steal != null or h.pick != null or h.carry != null or g.houses.bare() or Feats.charging(g) or g.Ward.shown(g):
		return
	var palm: Array = Combos.left(g)
	if palm.is_empty() or palm[1] != front:
		return
	Pix.held(g.world, String(g._weapon_def()["spr"]), palm[0], pair(g, true))


# полный замах цепа и посоха: они крутятся
static func turning(g, hand: Vector2) -> bool:
	var h = g.hero
	var w: String = Feats.id(g)
	var c: CanvasItem = g.world
	if not Feats.full(h):
		return false
	if w == "flail":
		var a := spin_a(h)
		var r: float = Feats.whirl_r(h) * 0.72
		var up := hand + Vector2(0, -16)
		var end := up + Vector2(cos(a) * r, sin(a) * r * 0.62 + 8.0)
		Pix.held(c, "flail", hand, -PI / 2.0 + cos(a) * 0.45)
		chain(c, up + Vector2(cos(a) * 9.0, -9.0), end, 3.0)
		_head(c, "flail", end, (end - up).angle())
		return true
	if w == "staff":
		var a: float = h.spun * 19.0
		var mid: Vector2 = h.pos + Vector2(way(h) * 6.0, -40)
		Pix.piece(c, "staff", mid + Vector2.from_angle(a) * -6.0, a)
		Pix.fist(c, mid, SKIN)
		return true
	return false


# кнут в покое: три петли свисают из ладони, хвостик болтается
static func _coil(c: CanvasItem, at: Vector2, h) -> void:
	var side := way(h)
	var sway := hang(h, 1.0).x
	for q in [[15.0, 9.0, -0.5], [12.0, 6.5, 0.6]]:
		rope(c, curve(func(u: float) -> Vector2:
			var a := -PI / 2.0 + u * TAU
			var y: float = (sin(a) + 1.0) * 0.5
			return at + Vector2((cos(a) * float(q[1]) * (0.35 + 0.65 * y) + float(q[2]) * 3.0) * side + sway * 9.0 * y, y * float(q[0]) * 2.0 - 2.0), 90.0), 3.0, 3.0, LEATHER)
	rope(c, curve(func(u: float) -> Vector2:
		return at + Vector2((5.0 + sin(u * 4.0) * 4.0) * side + sway * 14.0 * u, u * 25.0), 26.0), 3.0, 1.5, LEATHER)


# мах кнута: сперва за спиной, потом волна бежит от рукояти к концу
static func _whip(c: CanvasItem, h, hand: Vector2, to: Vector2, k: float, prog: float) -> void:
	var side := way(h)
	var dir := hand.direction_to(to)
	var far := hand.distance_to(to)
	var norm := dir.orthogonal() * side
	var back := hand - dir * 30.0 + Vector2(0, -34)
	var pts := curve(func(u: float) -> Vector2:
		# где была бы точка, пока кнут занесён
		var a := -0.5 + u * 5.2 + prog * 3.0
		var loop := back + Vector2(cos(a) * side, sin(a) * 0.8) * lerpf(16.0, 30.0, u)
		loop = hand.lerp(loop, smoothstep(0.0, 0.28, u))
		var wave := sin(u * 9.0 - k * 7.5) * 26.0 * (1.0 - k) * u + sin(u * PI) * -10.0 * (1.0 - k * 0.6)
		var out := hand + dir * far * u + norm * wave
		return loop.lerp(out, clampf(k * 1.9 - u * 0.9, 0.0, 1.0)), maxf(110.0, far))
	rope(c, pts, 4.5, 1.5, LEATHER)
	h.tip = pts[-1]


# супер кнута и рывок за товаром: петля на цели
static func _lasso(c: CanvasItem, h, hand: Vector2) -> void:
	var q: Dictionary = h.lash
	var u0: float = q["t"] / q["dur"]
	var k := smoothstep(0.0, 0.24, u0)
	var to: Vector2 = q["to"].pos if q["to"] is Object else q["to"]
	if q["back"]:
		to = to.lerp(hand, smoothstep(0.35, 1.0, u0))
	var foot := to + Vector2(0, -9)
	var dir := hand.direction_to(foot)
	var far := hand.distance_to(foot)
	var norm := dir.orthogonal()
	rope(c, curve(func(u: float) -> Vector2:
		return hand + dir * far * u * k + norm * (sin(u * 7.0 - u0 * 16.0) * 16.0 * (1.0 - k) + sin(u * PI) * 9.0 * sin(u0 * 12.0) * (1.0 - u0)), far), 4.5, 3.0, LEATHER)
	if k > 0.9 and q["coil"]:
		rope(c, curve(func(u: float) -> Vector2:
			var a := u * TAU * 2.5 + u0 * 5.0
			return foot + Vector2(cos(a) * 15.0, sin(a) * 5.0 - u * 11.0 + 5.0), 90.0), 3.0, 3.0, LEATHER)


# гиря в полёте: поверх людей
static func over(g) -> void:
	var h = g.hero
	if h.hurl.is_empty() or h.dead:
		return
	var hand: Vector2 = g._hand(g.hero_look[0], g.hero_look[1], g.hero_look[2], g.hero_look[3], h.pos)
	var end: Vector2 = Feats.hurl_at(h) + Vector2(0, -28)
	var from: Vector2 = hand + h.hurl["dir"] * 12.0
	chain(g.world, from, end, 7.0 * sin(clampf(h.hurl["t"] / h.hurl["dur"], 0.0, 1.0) * PI))
	_head(g.world, "kisten", end, (end - from).angle())


# ---------- замах ----------

# на какой доле удара застыл вор, пока копит
static func wind(g) -> float:
	var h = g.hero
	var base: float = {"crossbow": 0.4, "gun": 0.4, "scatter": 0.4, "bow": 0.42}.get(g._weapon_def()["kind"], 0.21)
	return base * clampf(h.charge / 0.12, 0.3, 1.0) + (sin(h.t * 55.0) * 0.006 if Feats.full(h) else 0.0)


static func ready(g, w: String) -> void:
	var tint := Color(Feats.LIST[w]["tint"])
	var tip: Vector2 = g.hero.tip
	g.net.acts.tell(g, "ready", w)
	g.juice.star(tip, 40.0, tint)
	g.fx.ring(tip, 4.0, 26.0, tint, 0.2, 4.0)
	g.fx.embers(tip, 9, tint, 120.0, 0.45, 10.0)


# кольцо точек у ног наполняется, на острие горит звезда
static func marks(g, c: CanvasItem) -> void:
	var h = g.hero
	var stone: bool = Holds.whirling(g)
	if not Feats.charging(g) and not stone or h.dead:
		return
	var w: String = Feats.id(g)
	var tint := Color(Feats.LIST[w]["tint"]) if not stone else Color("f0e6d0")
	var k := clampf(h.charge / Feats.FULL, 0.0, 1.0)
	var done: bool = Feats.full(h)
	var pulse := 0.5 + 0.5 * sin(gleam * 14.0)
	for i in 20:
		var a := -PI / 2.0 + TAU * i / 20.0
		var p := snap(h.pos + Vector2(cos(a) * 31.0, sin(a) * 13.0 - 2.0))
		var lit := float(i) / 20.0 < k
		c.draw_rect(Rect2(p - Vector2(PX, PX), Vector2(6, 6)), Color(0.06, 0.04, 0.10, 0.65 if lit else 0.35))
		if lit:
			c.draw_rect(Rect2(p, Vector2(3, 3)), tint.lerp(Color.WHITE, 0.55 * pulse) if done else tint)
	if done and not w in ["flail", "staff", "sling"]:
		spark(c, h.tip, tint, 1.0 + pulse)


# четырёхлучевая звёздочка из точек
static func spark(c: CanvasItem, at: Vector2, tint: Color, k: float) -> void:
	var p := snap(at)
	var n := roundi(4.0 + 3.0 * k)
	for i in range(1, n):
		var q := Color(tint, 1.0 - float(i) / n)
		for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			c.draw_rect(Rect2(p + d * i * PX, Vector2(PX, PX)), q)
	c.draw_rect(Rect2(p - Vector2(PX, PX), Vector2(4.5, 4.5)), Color(tint.lightened(0.3), 0.8))
	c.draw_rect(Rect2(p, Vector2(PX, PX)), Color.WHITE)


# ---------- супер-удары ----------

static func ring(g, w: String, r: float, f: Dictionary) -> void:
	g.net.acts.tell(g, "ring", w, Vector2.ZERO, r)
	var h = g.hero
	var tint := Color(f["tint"])
	var fx = g.fx
	fx.smear.swing(g, h, w, r, h.face + PI, TAU, 1.0, 0.30)
	later(0.09, func(): fx.smear.swing(g, h, w, r * 0.80, h.face, TAU, 1.0, 0.24, 34.0))
	fx.whirl(g, h.pos, r)
	fx.ring(h.pos + Vector2(0, -22), r * 0.35, r * 1.05, tint, 0.30, 9.0, 0.03)
	for i in 14:
		var d := Vector2.from_angle(TAU * i / 14.0 + fx.r(-0.2, 0.2))
		fx.embers(h.pos + Vector2(0, -28) + d * r * fx.r(0.7, 1.0), 1, tint, 30.0, 0.55, 22.0, d.orthogonal() * 130.0)
	if f.has("glow"):
		var col := Color(f["glow"])
		g._flash(h.pos + Vector2(0, -30), r * 2.2, 1.1, 0.3, col)
		for i in 30:
			var d := Vector2.from_angle(fx.r(0, TAU))
			fx.embers(h.pos + d * r * fx.r(0.2, 1.0), 1, col, 14.0, fx.r(0.6, 1.2), 90.0)
	g.juice.bump(Vector2.from_angle(h.face), 5.0)


static func star(g, at: Vector2) -> void:
	g.net.acts.tell(g, "star", "", at)
	var tint := Color("d8ccff")
	var fx = g.fx
	fx.lens(at + Vector2(26, -150), 1.75, 190.0, 13.0, tint, 0.24, 260.0)
	later(0.08, func():
		g.juice.star(at + Vector2(0, -34), 62.0, tint)
		fx.ring(at + Vector2(0, -12), 6.0, 58.0, tint, 0.28, 6.0)
		fx.embers(at + Vector2(0, -20), 16, Color("fff6c0"), 170.0, 0.8, 50.0)
		g._flash(at, 190.0, 1.0, 0.2, Color("9a8cff")))


static func quake(g, at: Vector2, r: float) -> void:
	g.net.acts.tell(g, "quake", "", at, r)
	var h = g.hero
	var fx = g.fx
	fx.smear.chop(g, h, Feats.id(g), float(g._weapon_def()["range"]), h.face, 2.4, 0.28)
	fx.slam(g, at, true, 9)
	var dust: Color = fx._dusty(g, at)
	fx.ring(at, 16.0, r, Color(dust.lightened(0.3), 1.0), 0.34, 14.0)
	fx.ring(at, 10.0, r * 0.72, Color("ffe2a8"), 0.30, 7.0, 0.05)
	for i in 6:
		var d := Vector2.from_angle(TAU * i / 6.0 + fx.r(-0.3, 0.3))
		d.y *= 0.7
		later(0.05 + 0.02 * i, func():
			if i % 2 == 0: fx.mark(g, "crack", at + d * r * 0.58, fx.ground(g, at), 20.0)
			fx.stones(at + d * r * 0.6, 2, fx.ground(g, at).lightened(0.25), 0.8, d, 2.0)
			fx.puff(at + d * r * 0.7, d * 90.0 + Vector2(0, -20), 0.7, dust, true))
	g.shake = maxf(g.shake, 0.55)
	g._sfx("slam", at, -4.0)


static func line(g, w: String, f: Dictionary, far: float) -> void:
	g.net.acts.tell(g, "line", w, Vector2.ZERO, far)
	var h = g.hero
	var fx = g.fx
	var tint := Color(f["tint"])
	var dir := Vector2.from_angle(h.face)
	if f["how"] == "rift":
		fx.smear.chop(g, h, w, float(g._weapon_def()["range"]), h.face, 1.6, 0.28)
		g._sfx("slam", null, -3.0)
		var n := int(far / 40.0)
		for i in range(1, n + 1):
			later(0.028 * i, func():
				var at: Vector2 = h.pos + dir * i * 40.0 + dir.orthogonal() * fx.r(-9, 9)
				fx.mark(g, "crack", at, fx.ground(g, at), 40.0)
				fx.stones(at, 3, fx.ground(g, at).lightened(0.2), 1.0, dir * 0.4, 2.0)
				fx.puff(at, Vector2(fx.r(-40, 40), -50), 0.7, fx._dusty(g, at), true)
				fx.embers(at, 3, Color("ffb060"), 60.0, 0.5, 90.0)
				fx.lens(at + Vector2(0, -14), -PI / 2.0 + fx.r(-0.3, 0.3), 58.0, 13.0, Color("ffd9a0"), 0.18, 60.0))
		g.shake = maxf(g.shake, 0.5)
		return
	if f.has("crack"):
		# булат: два серпа летят вперёд один за другим
		fx.smear.swing(g, h, w, far * 0.78, h.face, 1.5, way(h), 0.26)
		later(0.05, func(): fx.smear.swing(g, h, w, far, h.face, 1.0, -way(h), 0.26, 32.0))
	fx.smear.stab(g, h, w, far, h.face, 0.26)
	later(0.04, func(): fx.smear.stab(g, h, w, far * 0.86, h.face, 0.22, 36.0))
	fx.lens(h.pos + Vector2(0, -30) + dir * far * 0.55, h.face, far * 1.1, 12.0, tint, 0.22, 240.0)
	for i in 8:
		fx.embers(h.pos + Vector2(0, -30) + dir * far * fx.r(0.3, 1.0), 1, tint, 24.0, 0.5, 14.0, dir * 160.0)
	fx.puff(h.pos - dir * 14.0, -dir * 90.0 + Vector2(0, -10), 0.5, fx._dusty(g, h.pos), true)
	g.juice.bump(dir, 7.0)


static func one(g, w: String, f: Dictionary, e) -> void:
	g.net.acts.tell(g, "one", w, e.pos if e != null else Vector2.ZERO, 0.0, e != null)
	var h = g.hero
	var fx = g.fx
	var tint := Color(f["tint"])
	var dir := Vector2.from_angle(h.face)
	var at: Vector2 = (e.pos if e != null else h.pos + dir * 60.0)
	var a := dir.angle()
	if g.Relics.one_look(g, w, f, at, e):
		return
	if f["how"] == "hush":
		fx.smear.swing(g, h, w, float(f["far"]), h.face, 1.7, way(h), 0.20)
		fx.lens(at + Vector2(0, -42), a - 0.55, 104.0, 9.0, tint, 0.22, 60.0)
		fx.lens(at + Vector2(0, -42), a + 0.55, 86.0, 6.0, Color("e8fbff"), 0.18, 60.0, 0.06)
		fx.smoke(at + Vector2(0, -20), 5, Color(0.10, 0.09, 0.20, 0.55), 20.0, 26.0)
		return
	if w == "kard":
		fx.smear.stab(g, h, "kard", float(f["far"]), h.face, 0.24)
		if e != null:
			fx.lens(at + Vector2(0, -40) + dir * 20.0, a, 120.0, 12.0, Color("ffd8c8"), 0.18, 260.0)
			fx.embers(at + Vector2(0, -40), 14, Color("e0453a"), 150.0, 0.6, 20.0, dir * 150.0)
		g.juice.bump(dir, 6.0)
		return
	# раскол и пролом: колесом через голову, земля под ударом лопается
	fx.smear.chop(g, h, w, float(f["far"]), h.face, 1.5, 0.30)
	later(0.03, func():
		fx.slam(g, h.pos + dir * float(f["far"]) * 0.72, true, 12)
		fx.lens(at + Vector2(0, -44), -PI / 2.0 + 0.15, 128.0, 15.0, tint, 0.22)
		fx.lens(at + Vector2(0, -44), a + 0.4, 84.0, 9.0, Color("fff4d0"), 0.18, 0.0, 0.03)
		g.juice.star(at + Vector2(0, -40), 58.0, tint))
	g.shake = maxf(g.shake, 0.4)


static func reap(g, f: Dictionary) -> void:
	g.net.acts.tell(g, "reap", "sickle")
	var h = g.hero
	var fx = g.fx
	var far := float(f["far"])
	var tint := Color(f["tint"])
	fx.smear.swing(g, h, "sickle", far, h.face, float(f["arc"]), -way(h), 0.28)
	later(0.07, func(): fx.smear.swing(g, h, "sickle", far * 0.7, h.face, float(f["arc"]), way(h), 0.22, 32.0))
	for i in 9:
		var d := Vector2.from_angle(h.face + (i - 4) * 0.27)
		fx.lens(h.pos + Vector2(0, -30) + d * far * 0.66, d.angle() + PI, 64.0, 6.0, tint, 0.24, 330.0, 0.04 + 0.01 * (i % 3))
	fx.whirl(g, h.pos, far * 0.7)


static func lasso(g, f: Dictionary, e) -> void:
	g.net.acts.tell(g, "lasso", "whip", e.pos if e != null else Vector2.ZERO, 0.0, e != null)
	var h = g.hero
	var dir := Vector2.from_angle(h.face)
	var far: float = Feats._clear(g, dir, float(f["far"]))
	h.lash = {"t": 0.0, "dur": 0.46, "to": (e if e is Object else e.pos) if e != null else h.pos + dir * far, "coil": e != null, "back": e == null}
	h.atk_t = maxf(h.atk_t, 0.40)      # пока тянет, рука впереди
	var at: Vector2 = e.pos if e != null else h.pos + dir * far
	g.fx.smear.stab(g, h, "whip", maxf(60.0, at.distance_to(h.pos) + 14.0), h.pos.angle_to_point(at), 0.22, 14.0)
	g.fx.smear.swing(g, h, "whip", 74.0, h.face - way(h) * 0.5, 2.4, way(h), 0.20, 34.0)
	g.fx.ring(at + Vector2(0, -8), 6.0, 34.0, Color("ffe0a0"), 0.2, 5.0, 0.08)
	g.fx.ring_dust(at, 8, 130.0, g.fx._dusty(g, at))


# стянул вещь: кнут возвращается с ней
static func tug(g, at: Vector2) -> void:
	var h = g.hero
	g.net.acts.tell(g, "tug", "", at)
	h.lash = {"t": 0.10, "dur": 0.42, "to": at, "coil": false, "back": true}
	h.atk_t = maxf(h.atk_t, 0.32)
	g.juice.star(at + Vector2(0, -24), 34.0, Color("ffe0a0"))
	g.fx.embers(at + Vector2(0, -20), 7, Color("ffd070"), 90.0, 0.5, 30.0)


static func dash(g, w: String, f: Dictionary, dir: Vector2) -> void:
	g.net.acts.tell(g, "dash", w, Vector2.ZERO, dir.angle())
	var h = g.hero
	var fx = g.fx
	var tint := Color(f["tint"])
	var far := float(f["far"])
	fx.puff(h.pos, -dir * 80.0 + Vector2(0, -12), 0.6, fx._dusty(g, h.pos), true)
	var reach := float(g._weapon_def()["range"])
	fx.smear.stab(g, h, w, reach + 16.0, dir.angle(), 0.24)
	for i in 3:
		later(0.05 + 0.03 * i, func(): fx.lens(h.pos + Vector2(0, -32 + (i - 1) * 9.0) - dir * 40.0, dir.angle(), far * 0.7, 7.0 + (4.0 if i == 1 else 0.0), tint if i != 1 else tint.lightened(0.5), 0.22, 60.0))
	if f.get("ram", false):
		for i in 4:
			later(0.05 * i, func():
				fx.ring(h.pos + dir * 26.0 + Vector2(0, -34), 10.0, 36.0, tint, 0.16, 5.0)
				fx.puff(h.pos, -dir * 70.0 + Vector2(0, -14), 0.5, fx._dusty(g, h.pos), true))
	elif w != "orlat":
		later(0.17, func(): fx.smear.swing(g, h, w, reach, dir.angle(), 2.2, way(h), 0.22))


static func cut(g, w: String, at: Vector2, dir: Vector2) -> void:
	g.net.acts.tell(g, "cut", w, at, dir.angle())
	var tint := Color(Feats.LIST[w]["tint"])
	var a := dir.angle()
	g.fx.lens(at + Vector2(0, -42), a - 0.35, 118.0, 12.0, tint, 0.20, 120.0)
	g.fx.lens(at + Vector2(0, -42), a + 0.5, 70.0, 6.0, Color("fffbe8"), 0.16, 60.0, 0.04)
	g.juice.sparks(at + Vector2(0, -42), a, 9, tint, 1.2)


static func claw_land(g) -> void:
	g.net.acts.tell(g, "claws")
	var h = g.hero
	var fx = g.fx
	var a: float = h.face
	var n := Vector2.from_angle(a).orthogonal()
	var at: Vector2 = h.pos + Vector2(0, -38) + Vector2.from_angle(a) * 24.0
	for i in 4:
		fx.lens(at + n * (i - 1.5) * 11.0, a + 0.75, 78.0 - absf(i - 1.5) * 10.0, 8.0, Color("9affc8") if i % 2 else Color("e8fff4"), 0.22, 90.0, 0.012 * i)
	fx.smear.swing(g, h, "claws", 74.0, a, 2.3, way(h), 0.22)
	fx.ring_dust(h.pos, 9, 150.0, fx._dusty(g, h.pos))
	g._sfx("sw_light", null, 0.0, 0.1)


# щелчок на конце кнута
static func crack(g) -> void:
	g.net.acts.tell(g, "crack")
	var h = g.hero
	var dir := Vector2.from_angle(h.face)
	var at: Vector2 = h.pos + Vector2(0, -28) + dir * minf(float(g._weapon_def()["range"]), Feats._clear(g, dir, 200.0))
	g.juice.star(at, 30.0, Color("fff0c8"))
	g.fx.ring(at, 3.0, 20.0, Color("ffe6b0"), 0.14, 3.0)
	g.juice.sparks(at, h.face, 6, Color("ffe0a0"), 0.8)


# гиря ушла во всю цепь: широкий мах от плеча и толстый след за ней
static func hurl(g, q: Dictionary) -> void:
	g.net.acts.tell(g, "hurl", "kisten", Vector2.ZERO, q["far"])
	var h = g.hero
	var fx = g.fx
	fx.smear.swing(g, h, "kisten", 78.0, h.face - way(h) * 0.7, 2.2, way(h), 0.20, 32.0)
	later(0.05, func(): fx.smear.stab(g, h, "kisten", float(q["far"]), h.face, 0.26, 28.0))
	fx.puff(h.pos - q["dir"] * 12.0, -q["dir"] * 80.0 + Vector2(0, -10), 0.5, fx._dusty(g, h.pos), true)


# выстрел: дым и вспышка у дула, дрожь тетивы, взмах пращи, звук. big — супер
static func fire(g, dir: Vector2, big: bool) -> void:
	var h = g.hero
	var fx = g.fx
	var kind := String(g._weapon_def()["kind"])
	g.net.acts.tell(g, "fire", "", Vector2.ZERO, dir.angle(), big)
	match kind:
		"disc", "knives", "pot", "pipe": g.NewArms.muzzle(g, kind, dir, big)
		"bow", "crossbow":
			fx.twang(h.pos + Vector2(0, -g.SHOT_LIFT) + dir * (24.0 if kind == "bow" else 34.0), dir.angle())
			g._sfx("crossbow" if kind == "crossbow" else "bow", null, 0.0)
			if kind == "crossbow":
				g.juice.bump(dir, -5.0 if big else -2.5)
		"gun", "scatter":
			var wide := kind == "scatter"
			var move := ("blast" if wide else "fire") if big else String(g._atk_anim())
			var muzzle: Vector2 = g._hand(g._hero_style(), "smooth_" + move, 12, h.face, h.pos)
			muzzle = Holds.muzzle(g, muzzle, dir) if Holds.id(g) != "" else muzzle + dir * (40 if wide else 63) * Pix.ARM
			g.juice.sparks(muzzle, dir.angle(), 30 if big else 16, Color("ffb747"), 1.4 if big else 1.0)
			g.juice.star(muzzle, 64.0 if big else 40.0)
			fx.muzzle(muzzle, dir.angle(), wide)
			if big:
				fx.muzzle(muzzle + dir * 14.0, dir.angle(), wide)
				fx.smoke(muzzle, 7, Color(0.75, 0.70, 0.66, 0.6), 18.0, 40.0)
			g._flash(muzzle, 380.0 if big else 280.0, 1.6 if big else 1.3, 0.18 if big else 0.14, Color(1.0, 0.74, 0.40))
			g._sfx("gun", null, 2.0 if big else 0.0)
			g.juice.bump(dir, -12.0 if big else -7.0)
		"sling":
			# сверху камень идёт через голову, снизу из-под колена
			var low: bool = h.move == "lob"
			if absf(cos(h.face)) > 0.4: fx.smear._start(g, h, "sling", 7 if low else 3, 58.0, h.face, 2.4, signf(cos(h.face)), 0.22, 34.0, 0.0)
			else: fx.smear.swing(g, h, "sling", 46.0, h.face - 0.6, 3.2 if low else 5.0, 1.0, 0.2, 26.0 if low else 52.0)
