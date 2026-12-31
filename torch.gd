extends RefCounted
# Факел в руке: всё на клавише R.
#   E у светильника в подземелье — взять. R — погасить и убрать за пояс, ещё раз — зажечь. Держать R — замах, отпустил — бросил в прицел.
# Факел в левой руке, правая с оружием. Двуручным не ударить, держа факел: он падает под ноги и горит там.
# Внизу темно (DARK). С факелом видно далеко, но и вора видно всем. Погасил и отошёл — чудища теряют его и ищут на ощупь (quarry).
# Брошенный светит, пока не догорит (LIE), манит чудищ и стражу и поджигает масло из кувшинов.
# Позы сняты в Blender (render.py --torch), пламя рисуем здесь: место фитиля в art/hero/tips.gd.
const Pix := preload("res://pix.gd")
const TS := 48.0
const DARK := 0.21              # сколько света внизу остаётся без огня: очертания видно всегда
const HAND := [450.0, 1.35]
const GROUND := [330.0, 1.0]
const BLIND := [170.0, 0.42]    # глаза привыкли: пятачок вокруг вора без огня
const FIRE := Color(1.0, 0.56, 0.38)
const HOLD := 0.28              # дольше — уже замах
const FAR := 340.0
const LIE := 40.0
const POOL := 58.0
const BURN := 6.0
const HEAVY := ["halberd", "warhammer", "spear", "bow", "crossbow", "gun", "scatter", "sling", "flail", "staff", "twin", "claws", "zulfikar", "war_fan", "blowpipe", "orlat", "gurz"]

var fly: Array = []             # летящие: {from, to, t, dur}
var pools: Array = []           # масло: {pos, r, burn, next}
var held := 0.0                 # сколько держат R
var home = null                 # чей это пол: сменился район — всё забыто
var told := false


static func lit(h) -> bool:
	return h.torch == 2


func clear() -> void:
	fly = []
	pools = []
	held = 0.0


# ---------- клавиша ----------

func update(g, dt: float) -> void:
	var h = g.hero
	if home != g.lvl:
		home = g.lvl
		clear()
	if g.lvl.key == "deep":
		_floor(g)
	_fly(g, dt)
	_burn(g, dt)
	var free: bool = not h.dead and h.hide == null and h.faint_t <= 0.0 and h.cover_t <= 0.0 and h.ride == null and h.trade == null
	if h.torch == 2:
		if h.hide != null or h.cover_t > 0.0:
			_out(g, "")
		elif h.wet_t > 0.0 or h.roll_t > 0.0 and g.lvl.in_arik(h.pos):
			_out(g, "Пшш…")
		elif h.dead or g.hero_drag != null or h.atk_t > 0.0 and h.kick_t <= 0.0 and not h.throwing and heavy(g):
			drop(g)
		elif g.fx.rng.randf() < dt * 5.0:
			g.fx.embers(tip(g) + Vector2(0, -8), 1, Color("ffb040"), 24.0, 0.6, 46.0)
	var down: bool = g.inp.get("torch", false) and free
	if down:
		held += dt
	elif held > 0.0:
		if free:
			if held < HOLD:
				_tap(g)
			elif h.torch == 2:
				throw(g, g.inp["aim"])
		held = 0.0


# двуручное или стрелковое: обеими руками
static func heavy(g) -> bool:
	var w: Dictionary = g._weapon_def()
	return String(w["spr"]) in HEAVY or String(w["kind"]) in HEAVY


func _tap(g) -> void:
	var h = g.hero
	match h.torch:
		0: g._float("Факела нет", h.pos + Vector2(-44, -104), Color("ffd08a"))
		1:
			h.torch = 2
			g._sfx("fire_hit", null, -10.0)
			g.fx.embers(h.pos + Vector2(0, -50), 6, Color("ffc860"), 60.0, 0.5, 40.0)
			g._noise(h.pos, 1.2, true)
		2: _out(g, "")


func _out(g, say: String) -> void:
	var h = g.hero
	if h.torch != 2:
		return
	g.fx.smoke(tip(g), 3, Color(0.7, 0.7, 0.74, 0.5), 8.0, 40.0)
	h.torch = 1
	g._sfx("hit_smoke", null, -8.0)
	if say != "":
		g._float(say, h.pos + Vector2(-20, -104), Color("cfe0f0"))


func take(g) -> void:
	g.hero.torch = 2
	g._sfx("fire_hit", null, -8.0)
	if not told:
		told = true
		g._say("{факел} — погасить или зажечь. Держать {факел} — бросить.", 4.5)


# под ноги: руки заняты
func drop(g) -> void:
	var h = g.hero
	if h.torch != 2:
		return
	h.torch = 0
	_lie(g, h.pos + Vector2(-18.0 * signf(cos(h.face) + 0.01), 8), 1.4)


func throw(g, aim: Vector2) -> void:
	var h = g.hero
	h.torch = 0
	var to := landing(g, aim)
	var from := tip(g)
	fly.append({"from": from, "foot": h.pos, "to": to, "t": 0.0, "dur": 0.22 + h.pos.distance_to(to) / 760.0})
	h.face = (to - h.pos).angle()
	h.atk_t = 0.24
	h.atk_dur = 0.24
	h.atk_hit = true
	h.atk_cd = maxf(h.atk_cd, 0.28)
	h.spin = false
	h.throwing = true
	g._sfx("throw", null, 0.0)


# куда долетит: до прицела, но не дальше руки и не сквозь стену
func landing(g, aim: Vector2) -> Vector2:
	var from: Vector2 = g.hero.pos
	var way := (aim - from).limit_length(FAR)
	var n := maxi(1, ceili(way.length() / 10.0))
	var best := from
	for k in range(1, n + 1):
		var q := from + way * k / n
		if g._blocked(q, 9.0) or g._in_pillar(q):
			break
		best = q
	return best


# ---------- полёт, пол, масло ----------

func _fly(g, dt: float) -> void:
	for f in fly:
		f["t"] += dt
		var at := _foot(f)
		for e in g.enemies:
			if not e.dead and not g._is_civ(e) and e.pos.distance_to(at) < 26.0 and f["t"] < f["dur"]:
				g._hurt_enemy(e, 1, (f["to"] - f["foot"]).normalized(), 0.25)
				g.fx.fire_hit(e.pos + Vector2(0, -34), false)
				f["to"] = at
				f["t"] = f["dur"]
				break
		for p in g.props:
			if p["name"] == "oil_jar" and not p.get("broken", false) and p["pos"].distance_to(at) < 30.0:
				g._smash(p, (f["to"] - f["foot"]).normalized())
				f["to"] = at
				f["t"] = f["dur"]
				break
		if f["t"] >= f["dur"]:
			_lie(g, f["to"], 5.0)
	fly = fly.filter(func(f): return f["t"] < f["dur"])


static func _foot(f: Dictionary) -> Vector2:
	return (f["foot"] as Vector2).lerp(f["to"], minf(1.0, f["t"] / f["dur"]))


static func _air(f: Dictionary) -> Vector2:
	var u: float = minf(1.0, f["t"] / f["dur"])
	return (f["from"] as Vector2).lerp(f["to"] + Vector2(0, -6), u) + Vector2(0, -4.0 * u * (1.0 - u) * 46.0)


func _lie(g, at: Vector2, loud: float) -> void:
	if g.parkour.at(at):      # улетел в провал
		g._sfx("stick", at, -12.0)
		return
	g.fx.embers(at + Vector2(0, -8), 9, Color("ffb040"), 90.0, 0.6, 50.0)
	g._sfx("stick", at, -2.0)
	g._noise(at, loud)
	if g.lvl.in_arik(at):
		g.fx.smoke(at, 4, Color(0.75, 0.78, 0.8, 0.5), 10.0, 50.0)
		g._float("Пшш…", at + Vector2(-20, -40), Color("cfe0f0"))
		return
	_touch(at)
	var p: Dictionary = g._prop("torch_low", 0.0, 0.0, [], false, "use", {"label": "Поднять факел", "time": 0.0, "left": LIE})
	p["pos"] = at
	p["use"] = func(gm, q):
		if gm.hero.torch > 0:
			gm._float("Факел уже есть", gm.hero.pos + Vector2(-56, -104), Color("ffd08a"))
			return
		q["gone"] = true
		gm.props.erase(q)
		gm.hero.torch = 2
		gm._sfx("stick", null, -4.0)
	p["draw"] = func(c, q): _draw_low(g, c, q)
	p["glow"] = func(): return [p["pos"] + Vector2(0, -10), GROUND[0] * _fade(p), GROUND[1] * _fade(p) * (0.94 + 0.06 * sin(g.time * 13.0)), FIRE]


static func _fade(p: Dictionary) -> float:
	return clampf(float(p["left"]) / 6.0, 0.0, 1.0)


func _burn(g, dt: float) -> void:
	var gone := []
	for p in g.props:
		if p["name"] == "torch_low":
			p["left"] -= dt
			if p["left"] <= 0.0:
				gone.append(p)
	for p in gone:
		p["gone"] = true
		g.props.erase(p)
		g.fx.smoke(p["pos"], 4, Color(0.6, 0.6, 0.64, 0.5), 8.0, 50.0)
	var h = g.hero
	for q in pools:
		if q["burn"] <= 0.0:
			for f in g.deep.fires:
				if f["pos"].distance_to(q["pos"]) < q["r"]:
					_touch(q["pos"])
			continue
		q["burn"] -= dt
		if q["burn"] <= 0.0:
			q["burn"] = -1.0      # выгорела: ровный ноль снова загорелся бы
		q["next"] -= dt
		if g.fx.rng.randf() < dt * 16.0:
			g.fx.embers(q["pos"] + Vector2(g.fx.r(-40, 40), g.fx.r(-22, 14)), 1, Color("ffa030"), 40.0, 0.7, 80.0)
		if q["next"] <= 0.0:
			q["next"] = 0.6
			for e in g.enemies:
				if not e.dead and not g._is_civ(e) and _inside(q, e.pos):
					g.runes.strange(func(): g._hurt_enemy(e, 1, Vector2.ZERO, 0.0))      # пламя снизу: щит не закроет
			# загорелось соседнее
			for o in pools:
				if o["burn"] == 0.0 and o["pos"].distance_to(q["pos"]) < o["r"] + q["r"]:
					_touch(o["pos"])
			for p in g.props:
				if p["name"] == "oil_jar" and not p.get("broken", false) and _inside(q, p["pos"]):
					g._smash(p, Vector2.DOWN)
		if _inside(q, h.pos) and h.roll_t <= 0.0 and h.inv_t <= 0.0 and not h.dead and not g.Suits.fireproof(g):
			g._hurt_hero(1, q["pos"], false)      # стоит в огне: щит под ногами не спасает
			h.inv_t = maxf(h.inv_t, 0.9)
			g._float("Горячо!", h.pos + Vector2(-36, -100), Color("ff9a5a"))
	pools = pools.filter(func(q): return q["burn"] >= 0.0)


static func _inside(q: Dictionary, at: Vector2) -> bool:
	var d: Vector2 = at - q["pos"]
	return Vector2(d.x, d.y * 1.6).length() < float(q["r"])


func _touch(at: Vector2) -> void:
	for q in pools:
		if q["burn"] == 0.0 and _inside(q, at):
			q["burn"] = BURN
			q["next"] = 0.0


func spill(g, at: Vector2) -> void:
	pools.append({"pos": at + Vector2(0, 4), "r": POOL, "burn": 0.0, "next": 0.0})
	for p in g.props:
		if p["name"] == "torch_low":
			_touch(p["pos"])
	if lit(g.hero) and _inside(pools[-1], g.hero.pos):
		g._float("Масло!", at + Vector2(-26, -70), Color("ffd08a"))


# ---------- подземелье ----------

# светильник отдаёт факел тому, у кого его нет
func _floor(g) -> void:
	for p in g.props:
		if p["name"] == "lampstand":
			p["kind"] = "use" if g.hero.torch == 0 else "deco"
			if not p.has("use"):
				p["label"] = "Взять факел"
				p["time"] = 0.0
				p["use"] = func(gm, _p): take(gm)


func jar(g, x: float, y: float) -> void:
	var p: Dictionary = g._prop("oil_jar", x, y, g._circ(12))
	p["draw"] = func(c, q):
		c.draw_set_transform(q["pos"] + Vector2(0, 2), 0.0, Vector2(1.0, 0.5))
		c.draw_circle(Vector2.ZERO, 24.0, Color(0.10, 0.05, 0.02, 0.5))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Pix.spr(c, "urn", q["pos"], 3, 0, false, Color(1.0, 0.74, 0.42))
		c.draw_rect(Rect2(q["pos"] + Vector2(-9, -40), Vector2(18, 5)), Color("2a160c"))
		c.draw_rect(Rect2(q["pos"] + Vector2(5, -36), Vector2(4, 16)), Color("e8a838"))


# где чудище ищет вора. Видит на свету, вплотную и по шуму боя; в темноте теряет через миг и бредёт к последнему месту или на чужой огонь
func quarry(g, e, dt: float) -> Vector2:
	var j: Dictionary = e.job
	var h = g.hero
	if j.get("big", false) or g.lvl.key != "deep":
		return h.pos
	var d: float = e.pos.distance_to(h.pos)
	var sees: bool = d < 105.0 and not (h.sneaking and absf(angle_difference(e.face, (h.pos - e.pos).angle())) > 1.9)
	sees = sees or (lit(h) or g._light_at(h.pos) > 0.34) and g._los(e.pos, h.pos)
	sees = sees or h.ride != null          # верхом на раскалённом големе не спрячешься
	sees = sees or d < 260.0 and (h.atk_t > 0.0 or h.moving and not h.sneaking or h.roll_t > 0.0) or e.flash > 0.0
	if sees or not j.has("seen"):
		j["seen"] = h.pos
		j["lost"] = 0.0
	else:
		j["lost"] += dt
	j["blind"] = j["lost"] > 0.9
	if not j["blind"]:
		return h.pos if j["lost"] < 0.25 else j["seen"]
	e.state = "search"
	e.alert = 0.5
	for p in g.props:
		if p["name"] == "torch_low" and p["pos"].distance_to(e.pos) < 460.0 and p["pos"].distance_to(e.pos) > 50.0 and g._los(e.pos, p["pos"]):
			j["seen"] = p["pos"]
			return p["pos"]
	if e.pos.distance_to(j["seen"]) < 44.0 or j["lost"] > 4.0:
		j["lost"] = 1.0
		for k in 6:
			var q: Vector2 = e.pos + Vector2.from_angle(randf() * TAU) * randf_range(90.0, 210.0)
			if g._los(e.pos, q) and not g._blocked(q, 14.0):
				j["seen"] = q
				break
	return j["seen"]


# ---------- свет ----------

# огни, что ходят и лежат: для заметности вора
func light_at(g, p: Vector2) -> float:
	var l := 0.0
	if lit(g.hero):
		l += _pool(p, g.hero.pos, HAND[0], HAND[1])
	for f in fly:
		l += _pool(p, _foot(f), 260.0, 0.9)
	for q in pools:
		if q["burn"] > 0.0:
			l += _pool(p, q["pos"], 300.0, 1.1)
	for q in g.props:
		if q["name"] == "torch_low":
			l += _pool(p, q["pos"], GROUND[0], GROUND[1] * _fade(q))
	return l


static func _pool(p: Vector2, at: Vector2, r: float, k: float) -> float:
	var t := clampf(1.0 - ((p - at) * Vector2(1.0, 1.3)).length() / r, 0.0, 1.0)
	return t * t * k


func lights(g, list: Array) -> void:
	var h = g.hero
	var cam: Vector2 = g.cam_view
	if lit(h):
		var at: Vector2 = h.pos.lerp(tip(g) + Vector2(0, 40), 0.6) - cam + Vector2(0, -14)
		if g.Leaps.lift(h) > 0.0:
			at = h.pos - cam + Vector2(0, 6)      # на стене огонь внутри кладки сам себя заслонил бы
		var beat: float = 0.95 + 0.05 * sin(g.time * 12.0) + 0.03 * sin(g.time * 29.0)
		list.append([Vector4(at.x, at.y, HAND[0], HAND[1] * beat), Color(FIRE, 1.0)])
	elif g.lvl.key == "deep":
		list.append([Vector4(h.pos.x - cam.x, h.pos.y - cam.y - 24.0, BLIND[0], BLIND[1]), Color(0.72, 0.86, 0.96, 0.0)])
	for f in fly:
		var q := _air(f) - cam
		list.append([Vector4(q.x, q.y, 260.0, 0.95), Color(FIRE, 0.0)])
	for q in pools:
		if q["burn"] > 0.0:
			var k: float = clampf(q["burn"], 0.0, 1.0) * (1.1 + 0.1 * sin(g.time * 17.0))
			list.append([Vector4(q["pos"].x - cam.x, q["pos"].y - cam.y - 20.0, 320.0, k), Color(1.0, 0.56, 0.24, 1.0)])


# ---------- рисунок ----------

# фитиль на экране: из снятых поз, а нет такой — рядом с плечом
func tip(g) -> Vector2:
	var h = g.hero
	var up := Vector2(0, -g.Leaps.lift(h))
	var look: Array = g.hero_look
	var df: Array = Pix.Thief.facing(Vector2.from_angle(look[3]))
	var t = Pix.Hero3D.tip(String(look[0]), df[0], String(look[1]), int(look[2]))
	if t == null:
		return h.pos + up + Vector2(-20.0 if df[1] else 20.0, -66)
	var off: Vector2 = (t + Vector2(0.5, 0.5)) * 1.5 - Vector2(46.5, 90.0)
	if df[1]:
		off.x = -off.x
	return h.pos + up + off


# пламя за вором, когда рука с факелом с дальней стороны
func behind(g) -> bool:
	return Pix.Thief.facing(Vector2.from_angle(g.hero_look[3]))[0] in ["ne", "right"]


func draw_hand(g) -> void:
	if not lit(g.hero):
		return
	var at := tip(g)
	var c: CanvasItem = g.world
	var known = Pix.Hero3D.tip(String(g.hero_look[0]), "se", String(g.hero_look[1]), 0)
	if known == null:
		# в чужой форме и у прежнего вора (F2) палку рисуем сами
		c.draw_line(at + Vector2(0, 2), at + Vector2(-2, 26), Color("20192c"), 7.0)
		c.draw_line(at + Vector2(0, 2), at + Vector2(-2, 25), Color("7a4a2a"), 4.0)
	_flame(g, c, at + Vector2(0, 5), 0.85)


static func _flame(g, c: CanvasItem, at: Vector2, k: float) -> void:
	var t: Texture2D = Pix.tex("flame", int(g.time * 13.0 + at.x * 0.02) % 8)
	var s := t.get_size() * 1.5 * k
	c.draw_circle(at + Vector2(0, -12.0 * k), 20.0 * k, Color(1.0, 0.6, 0.2, 0.16))
	c.draw_texture_rect(t, Rect2((at - Vector2(s.x * 0.5, s.y)).round(), s), false)


func _draw_low(g, c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	c.draw_line(at + Vector2(-20, 5), at + Vector2(5, -2), Color("20192c"), 8.0)
	c.draw_line(at + Vector2(-19, 5), at + Vector2(4, -2), Color("7a4a2a"), 5.0)
	c.draw_line(at + Vector2(0, -1), at + Vector2(8, -3), Color("3a2226"), 8.0)
	_flame(g, c, at + Vector2(7, 3), 0.45 + 0.55 * _fade(p))


# масло и круг прицела — на полу
func draw_floor(g, c: CanvasItem) -> void:
	for q in pools:
		var k: float = minf(1.0, absf(q["burn"])) if q["burn"] > 0.0 else 1.0
		c.draw_set_transform(q["pos"], 0.0, Vector2(1.0, 0.6))
		c.draw_circle(Vector2.ZERO, q["r"], Color(0.10, 0.05, 0.03, 0.62 * k))
		c.draw_circle(Vector2(18, 10), q["r"] * 0.62, Color(0.20, 0.10, 0.04, 0.5 * k))
		c.draw_arc(Vector2(-6, -8), q["r"] * 0.6, 3.6, 5.4, 12, Color(1.0, 0.82, 0.5, 0.35 * k), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_top(g, c: CanvasItem) -> void:
	if held >= HOLD and lit(g.hero):
		var to := landing(g, g.inp["aim"])
		var from := tip(g)
		for k in range(1, 10):
			var u := k / 10.0
			c.draw_rect(Rect2(from.lerp(to, u) + Vector2(-2, -2 - 4.0 * u * (1.0 - u) * 46.0), Vector2(4, 4)), Color(1.0, 0.85, 0.5, 0.75))
		c.draw_set_transform(to, 0.0, Vector2(1.0, 0.55))
		c.draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 20, Color(1.0, 0.8, 0.4, 0.9), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# в сцене: летящий факел и горящее масло
func draw_world(g, c: CanvasItem) -> void:
	for f in fly:
		var at := _air(f)
		var a: float = f["t"] * 17.0
		var d := Vector2.from_angle(a) * 13.0
		c.draw_line(at - d, at + d, Color("20192c"), 7.0)
		c.draw_line(at - d, at + d, Color("7a4a2a"), 4.0)
		_flame(g, c, at + d + Vector2(0, 8), 0.8)
	for q in pools:
		if q["burn"] > 0.0:
			var k: float = clampf(q["burn"], 0.2, 1.0) * minf(1.0, (BURN - q["burn"]) * 4.0 + 0.3)
			for i in 9:
				var a := i * 2.4
				var at: Vector2 = q["pos"] + Vector2(cos(a), sin(a) * 0.55) * float(q["r"]) * (0.25 + 0.65 * fposmod(i * 0.37, 1.0))
				_flame(g, c, at + Vector2(0, 6), k * (0.9 + 0.35 * sin(g.time * 7.0 + i * 1.9)))
