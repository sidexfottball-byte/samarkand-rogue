extends RefCounted
# Бой с атаманом Кара-Бураном: он дерётся грязно и не стоит на месте.
#   Серия саблей: взмах, взмах обратно, рывок. Иногда с обманом: занёс саблю, а бьёт ногой (чудищем: замахнулся и бросился).
#   Издали горсть песка в глаза и сразу рывок. Промахнулся в стену: сабля застряла, выдирает её широким махом.
#   Бьёшь без разбора: уходит за спину и рубит оттуда.
#   Ниже половины жизни из него лезет чудище: когти, круговой мах и «буран»: пропадает в пыли и трижды проносится насквозь.
# Удары видны на полу теми же красными отметками. Вдвоём: у гостя всё рисуется по имени шага и его времени.

const Looks := preload("res://boss_looks.gd")
const Arcs := preload("res://boss_arcs.gd")

# замах (в эту секунду бьёт) и сколько держит позу после удара: [человек, чудище]
const WIND := {"kr_a": [0.60, 0.56], "kr_b": [0.50, 0.46], "kr_fake": [0.46, 0.40], "kr_kick": [0.32, 0.30], "kr_ring": [0.66, 0.60], "kr_sand": [0.56, 0.52], "kr_back": [0.46, 0.40], "kr_yank": [0.60, 0.56]}
const AFTER := {"kr_a": 0.14, "kr_b": 0.20, "kr_fake": 0.0, "kr_kick": 0.45, "kr_ring": 0.40, "kr_sand": 0.30, "kr_back": 0.34, "kr_yank": 0.36}
const STUCK := 0.75
const SLIDE := 0.24
const RUNS := 3
const RUN := 0.34


static func wind(F: Dictionary, step: String) -> float:
	return WIND[step][0 if F["phase"] == 1 else 1]


static func _beast(F: Dictionary) -> bool:
	return F.get("out", false) and Looks.on("slums")


# ---------- голова ----------

static func think(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var step: String = F["step"]
	match step:
		"walk": _walk(B, g, e, dt, to)
		"slash":
			var w: float = F.get("long", 0.56 if F["phase"] == 1 else 0.52)
			e.windup = maxf(0.0, w - F["st"])
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > w:
				F["hit"] = false
				g._sfx("sw_blade", e.pos, 0.0, 0.1)
				B._to("lunge")
				Arcs.rush(g, e, "slums", F["dir"], 0.36)
		"lunge":
			e.swing = 0.2
			var wall: bool = B._dash(g, e, F["dir"], 780.0, dt)
			if wall and F["st"] > 0.05:
				e.swing = 0.0
				B._to("kr_stuck")
				g.shake = 0.3
				g._sfx("crash", e.pos, -2.0)
				g._float("Когти застряли!" if _beast(F) else "Сабля застряла!", e.pos + Vector2(-60, -130), Color("ffe08a"))
				g.juice.dust(e.pos, 10, -F["dir"], 1.3)
			elif F["st"] > 0.34:
				F["left"] -= 1
				if F["left"] > 0:
					_start(B, g, e, "slash", to)
				else:
					_pause(B, 0.7 if F["phase"] == 1 else 0.45)
		"kr_stuck":      # дёргает клинок из стены: тут бить выгоднее, но недолго
			if F["st"] > STUCK:
				_start(B, g, e, "kr_yank", to)
		"kr_slide":
			var k := clampf(F["st"] / SLIDE, 0.0, 1.0)
			var at: Vector2 = (F["from"] as Vector2).lerp(F["to"], k)
			e.pos = g._slide(e.pos, at - e.pos, 14.0)
			e.moving = true
			e.face = to.angle()
			if k >= 1.0:
				B._puff(g, e, 6)
				_start(B, g, e, "kr_back", to)
		"kr_storm": _storm(B, g, e, dt)
		"smoke":      # исчез в дыму, потом встаёт за спиной
			if F["st"] > 0.7:
				e.pos = _behind(g, e, 62.0)
				B._puff(g, e, 10)
				var r := 96.0 if F["phase"] == 1 else 112.0
				B.mark(g, "circle", {"at": e.pos, "r": r, "max": 0.6, "cry": "whistle", "done": func(m): B._swing(g, e, (g.hero.pos - e.pos).normalized(), m)})
				B._to("behind")
		"behind":
			e.face = to.angle()
			e.windup = maxf(0.0, 0.6 - F["st"])
			if F["st"] > 0.65:
				_pause(B, 0.8 if F["phase"] == 1 else 0.5)
		"rest":      # переводит дух на ходу: кружит, не стоит столбом
			var side := to.orthogonal().normalized() * (1.0 if int(F["n"]) % 2 == 0 else -1.0)
			var away := -to.normalized() if to.length() < 120.0 else Vector2.ZERO
			B._go(g, e, e.pos + (side + away).normalized() * 40.0, 78.0, dt)
			e.face = to.angle()
			if F["st"] > F["rest"]:
				B._to("walk")
		_:
			if WIND.has(step):
				_blow(B, g, e, dt, to)
			else:
				B._to("walk")


static func _pause(B, t: float) -> void:
	B.F["rest"] = t
	B._to("rest")


# место за спиной вора, а нет его — перед ним или где стоял
static func _behind(g, e, far: float) -> Vector2:
	var d := Vector2.from_angle(g.hero.face)
	for v: Vector2 in [-d, d.orthogonal(), -d.orthogonal(), d]:
		var p: Vector2 = g.hero.pos + v * far
		if not g._blocked(p, 14.0) and g._prop_pen(p, 14.0) <= 0.0:
			return p
	return e.pos


static func _walk(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var far := to.length()
	var two: bool = F["phase"] > 1
	B._go(g, e, g.hero.pos + to.orthogonal().normalized() * (96.0 if _beast(F) else 58.0), 162.0 if two else 148.0, dt)
	e.face = to.angle()
	if F["st"] < (0.42 if two else 0.7):
		return
	if two and F["t"] >= F.get("big_at", 0.0):
		F["big_at"] = F["t"] + 9.0
		F["runs"] = 0
		F.erase("run")
		F.erase("aimed")
		B._to("kr_storm")
		B._dark(g, true)
		g._sfx("shout", e.pos, 0.0)
		g._float("Буран!", e.pos + Vector2(-30, -140), Color("ffc070"))
		return
	if not two and far > 70.0 and far < 320.0 and F["t"] >= F.get("sand_at", 4.0):      # горсть песка: раз в несколько секунд
		F["sand_at"] = F["t"] + 9.0
		F["queue"] = []
		_start(B, g, e, "kr_sand", to)
		return
	if far > 190.0:
		F["n"] += 1
		F["queue"] = []
		F["left"] = 1 if not two else 2
		_start(B, g, e, "slash", to)
		return
	if far < 150.0 or F["st"] > 1.6:
		F["n"] += 1
		if F["n"] % 4 == 0:
			B._puff(g, e, 16)
			g._sfx("hit_smoke", e.pos, 0.0)
			B._to("smoke")
		else:
			_combo(B, g, e, to)


# взмах, взмах обратно и концовка: рывок, обман или (чудищем) круг когтями
static func _combo(B, g, e, to: Vector2) -> void:
	var F: Dictionary = B.F
	var two: bool = F["phase"] > 1
	var last: Array
	if randf() < (0.45 if not two else 0.55):
		last = ["kr_fake", "slash"] if two else ["kr_fake", "kr_kick"]      # обман
	else:
		last = ["kr_ring"] if two else ["slash"]
	var queue: Array = ["kr_b"] + last
	if randf() < 0.22:
		queue = last.duplicate()
	F["queue"] = queue
	F["left"] = 1
	_start(B, g, e, "kr_a", to)


static func _start(B, g, e, step: String, to: Vector2) -> void:
	var F: Dictionary = B.F
	var d := to.normalized() if to.length() > 1.0 else Vector2.DOWN
	F["dir"] = d
	e.face = d.angle()
	B._to(step)
	if step == "slash":      # после песка рывок медленнее: вслепую тоже должно быть можно уйти
		var w0 := 0.56 if F["phase"] == 1 else 0.52
		if F.get("sanded", false):
			F.erase("sanded")
			F["long"] = 0.85
			w0 = 0.85
		else:
			F.erase("long")
		B.mark(g, "line", {"at": e.pos, "dir": d, "len": 280.0, "wide": 54.0, "max": w0, "dmg": 0})
		return
	var w := wind(F, step)
	var reach := 138.0 if _beast(F) else 118.0
	match step:
		"kr_a", "kr_b", "kr_back":
			B.mark(g, "cone", {"at": e.pos + d * 12.0, "dir": d, "len": reach, "half": 0.85, "max": w, "done": func(m): B._swing(g, e, d, m)})
			if step == "kr_back":
				g._sfx("whistle", e.pos, -6.0)
		"kr_fake":
			g._sfx("sw_heavy", e.pos, -8.0, 0.1)
		"kr_kick":
			B.mark(g, "line", {"at": e.pos, "dir": d, "len": 104.0, "wide": 50.0, "max": w, "done": func(m): _kick(g, e, m)})
		"kr_ring":
			B.mark(g, "circle", {"at": e.pos, "r": 140.0, "max": w, "cry": "sw_heavy", "done": func(m): B._swing(g, e, d, m)})
		"kr_yank":
			B.mark(g, "circle", {"at": e.pos, "r": 114.0, "max": w, "done": func(m): B._swing(g, e, d, m)})
		"kr_sand":
			B.mark(g, "cone", {"at": e.pos, "dir": d, "len": 310.0, "half": 0.34, "max": w, "dmg": 0, "cry": "sling", "caught": _blind.bind(g), "done": func(m): _sand(g, e, m)})


static func _blow(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var step: String = F["step"]
	var w := wind(F, step)
	var st: float = F["st"]
	var d: Vector2 = F["dir"]
	var blade: bool = step in ["kr_a", "kr_b", "kr_back", "kr_ring", "kr_yank", "kr_fake"]
	if blade and st < w:
		e.windup = w - st
	elif blade and step != "kr_fake" and st < w + 0.2:
		e.swing = 0.3 * (1.0 - (st - w) / 0.2)
	if st >= w and st < w + 0.12 and step in ["kr_a", "kr_b", "kr_back", "kr_kick"] and to.length() > 54.0:      # шагает в удар
		e.pos = g._slide(e.pos, d * 260.0 * dt, 14.0)
		e.moving = true
	if st < w + AFTER[step]:
		return
	e.windup = 0.0
	var queue: Array = F.get("queue", [])
	if step == "kr_sand":      # ослепил — и сразу рывок
		F["sanded"] = true
		F["queue"] = []
		F["left"] = 1
		_start(B, g, e, "slash", to)
	elif queue.is_empty():
		_pause(B, (0.75 if F["phase"] == 1 else 0.45) if step != "kr_ring" else 0.65)
	else:
		_start(B, g, e, queue.pop_front(), to)


static func _kick(g, e, m: Dictionary) -> void:
	var d: Vector2 = m["dir"]
	g._sfx("hit_smoke", e.pos, -2.0)
	g.juice.dust(e.pos + d * 60.0, 9, d, 1.3)
	g.shake = 0.2
	if preload("res://bosses.gd").inside(m, g.hero.pos):
		g.hero.kb = d * 520.0
		g._float("Пинок!", g.hero.pos + Vector2(-26, -112), Color("ffd0a0"))


static func _sand(g, e, m: Dictionary) -> void:
	var d: Vector2 = m["dir"]
	var v: Vector2 = g.hero.pos - e.pos      # увернулся, но рядом: пара песчинок всё же долетает
	if not preload("res://bosses.gd").inside(m, g.hero.pos) and v.length() < 360.0 and absf(angle_difference(d.angle(), v.angle())) < 1.1:
		g.Bosses.F["eye"] = {"at": g.time, "hit": false, "from": e.pos, "seed": randi()}
	for k in 5:
		g.fx.smoke(e.pos + d * (50.0 + 55.0 * k), 3 + k, Color(0.86, 0.68, 0.40, 0.8), 10.0 + 7.0 * k, 24.0)


static func _blind(g) -> void:
	g.hero.numb_t = 1.1
	g.Bosses.F["eye"] = {"at": g.time, "hit": true, "from": g.Bosses.F["e"].pos, "seed": randi()}
	g._float("Песок в глаза!", g.hero.pos + Vector2(-56, -112), Color("ffd890"))


# ---------- песок на экране (только у того, в кого попал) ----------

const FLY := 0.16
const STICK := 1.35
const GONE := 2.5
const TONES := [Color(0.84, 0.66, 0.40), Color(0.64, 0.47, 0.27), Color(0.95, 0.81, 0.54), Color(0.74, 0.56, 0.33)]


# летит от атамана, облепляет стекло и осыпается; красные отметки ударов сквозь него видно
static func screen(g, c: CanvasItem) -> void:
	var F: Dictionary = g.Bosses.F
	if F.is_empty() or not F.has("eye") or g.mode != "play":
		return
	var eye: Dictionary = F["eye"]
	var age: float = g.time - eye["at"]
	var hit: bool = eye["hit"]
	if age < 0.0 or age > (GONE if hit else 0.9):
		F.erase("eye")
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = eye["seed"]
	var from: Vector2 = ((eye["from"] as Vector2) + Vector2(0, -40) - g.cam_view) * float(g.zoom)
	var me: Vector2 = (g.hero.pos + Vector2(0, -30) - g.cam_view) * float(g.zoom)
	var u := clampf(age / FLY, 0.0, 1.0)
	var fall := maxf(0.0, age - (STICK if hit else 0.3))
	var fade := 1.0 - clampf(fall / (GONE - STICK if hit else 0.6), 0.0, 1.0)
	if hit:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.80, 0.62, 0.36, 0.30 * u * fade))
		for i in 44:      # комья мокрой пыли и песка на стекле, гуще всего перед вором
			var to := Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 720))
			if i % 2 == 0:
				to = me + Vector2.from_angle(rng.randf() * TAU) * Vector2(360, 230) * sqrt(rng.randf())
			var r := rng.randf_range(24.0, 74.0)
			var tone: Color = TONES[i % TONES.size()]
			var slide := fall * fall * rng.randf_range(120.0, 620.0)
			var at := from.lerp(to, u) + Vector2(0, slide)
			var a := (0.50 + rng.randf() * 0.22) * fade
			var lump := PackedVector2Array()
			for k in 13:      # рваный край, а не круг
				lump.append(at + Vector2.from_angle(TAU * k / 13.0) * r * rng.randf_range(0.62, 0.92) * (0.3 + 0.7 * u))
			c.draw_colored_polygon(lump, Color(tone, a))
			for k in 34:      # зерно внутри и вокруг
				var out := Vector2.from_angle(rng.randf() * TAU) * r * sqrt(rng.randf()) * 1.35 * (0.3 + 0.7 * u)
				var w := float(rng.randi_range(1, 3)) * 3.0
				c.draw_rect(Rect2((at + out - Vector2(w, w) * 0.5).floor(), Vector2(w, w)), Color(TONES[(i + k) % TONES.size()], minf(1.0, a * 1.5)))
			if slide > 6.0:      # потёк за комом
				for k in 14:
					var w := float(rng.randi_range(1, 3)) * 3.0
					c.draw_rect(Rect2(at + Vector2(rng.randf_range(-r, r) * 0.5, -rng.randf() * minf(slide, 110.0)), Vector2(w, w)), Color(tone, a))
	for i in (900 if hit else 60):
		var to := Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 720))
		if not hit:
			to = me + Vector2.from_angle(rng.randf() * TAU) * 260.0 * sqrt(rng.randf())
		var r := rng.randf_range(1.6, 5.0)
		var at := from.lerp(to, u) + Vector2(rng.randf_range(-8, 8), fall * fall * rng.randf_range(300.0, 900.0) + fall * 30.0)
		var tone: Color = TONES[(i + 1) % TONES.size()]
		c.draw_rect(Rect2(at - Vector2(r, r) * 0.7, Vector2(r, r) * 1.4), Color(tone, 0.95 * fade))
		if u < 1.0:      # пока летит, за каждой тянется след
			c.draw_line(at, at.lerp(from, 0.12), Color(tone, 0.5), r)
	if hit:      # куда бьют, видно и сквозь песок
		c.draw_set_transform(-g.cam_view * g.zoom, 0.0, Vector2.ONE * g.zoom)
		for m in F["marks"]:
			if m.get("dmg", 1) == 0 and m["kind"] != "line":
				continue
			var red := Color(1.0, 0.16, 0.10, 0.34 * fade + 0.14)
			var at: Vector2 = m["at"]
			match m["kind"]:
				"circle":
					c.draw_set_transform((at - g.cam_view) * g.zoom, 0.0, Vector2(g.zoom, g.zoom / 1.2))
					c.draw_circle(Vector2.ZERO, m["r"], Color(red, red.a * 0.4))
					c.draw_arc(Vector2.ZERO, m["r"], 0.0, TAU, 32, red, 3.0)
					c.draw_set_transform(-g.cam_view * g.zoom, 0.0, Vector2.ONE * g.zoom)
				"cone":
					var a: float = (m["dir"] as Vector2).angle()
					var pts := PackedVector2Array([at])
					for k in 11:
						pts.append(at + Vector2.from_angle(a - m["half"] + m["half"] * 0.2 * k) * m["len"])
					c.draw_colored_polygon(pts, Color(red, red.a * 0.4))
					pts.append(at)
					c.draw_polyline(pts, red, 3.0)
				_:
					var d: Vector2 = m["dir"]
					var side: Vector2 = d.orthogonal() * float(m["wide"]) * 0.5
					var pts := PackedVector2Array([at + side, at + side + d * m["len"], at - side + d * m["len"], at - side])
					c.draw_colored_polygon(pts, Color(red, red.a * 0.4))
					pts.append(at + side)
					c.draw_polyline(pts, red, 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------- буран: пропал в пыли, трижды проносится насквозь ----------

static func _storm(B, g, e, dt: float) -> void:
	var F: Dictionary = B.F
	var st: float = F["st"]
	var k: int = F.get("runs", 0)
	if F.has("run"):
		F["run"] += dt
		e.pos = (F["from"] as Vector2).lerp(F["to"], clampf(F["run"] / RUN, 0.0, 1.0))
		e.moving = true
		e.face = (F["dir"] as Vector2).angle()
		if F["run"] >= RUN:
			F.erase("run")
			F["runs"] = k + 1
			F["next"] = st + 0.45
		return
	e.moving = false
	if k >= RUNS:
		B._dark(g, false)
		B._puff(g, e, 12)
		_pause(B, 1.1)      # вынырнул и отдувается
		return
	if st >= F.get("next", 0.55) if F.has("aimed") else st >= 0.55:
		if F.get("aimed", -1) == k:
			return
		F["aimed"] = k
		var mid: Vector2 = g.hero.pos
		var d := Vector2.from_angle(randf() * TAU)
		var a := _clear(g, mid, -d, 250.0)
		var b := _clear(g, mid, d, 250.0)
		d = (b - a).normalized()
		F["dir"] = d
		B.mark(g, "line", {"at": a, "dir": d, "len": a.distance_to(b), "wide": 66.0, "max": 0.92 if k < 2 else 1.05, "cry": "sling", "done": func(_m):
			F["from"] = a
			F["to"] = b
			F["run"] = 0.0
			e.pos = a
			g._sfx("sw_heavy", a, 0.0, 0.1)
			Arcs.rush(g, e, "slums", d, RUN)})


# самая дальняя чистая точка от mid в сторону d, не дальше far
static func _clear(g, mid: Vector2, d: Vector2, far: float) -> Vector2:
	var p := mid
	var way := 20.0
	while way <= far and not g._blocked(mid + d * way, 12.0):
		p = mid + d * way
		way += 20.0
	return p


# ---------- бездумные клики ----------
# три удара подряд, пока он не бьёт (пять, пока бьёт саблей): этот мимо, а он уже за спиной
static func blocks(B, g, e) -> bool:
	var F: Dictionary = B.F
	if F.get("far", false) or F.get("howls", false) or not (F["step"] in ["walk", "rest", "kr_a", "kr_b", "kr_fake"]):
		return false
	var taps: Array = F.get("taps", []).filter(func(x): return F["t"] - x < 1.9)
	taps.append(F["t"])
	F["taps"] = taps
	if taps.size() < (3 if F["step"] in ["walk", "rest"] else 5) or F["t"] < F.get("guard_at", 0.0):
		return false
	F["taps"] = []
	F["guard_at"] = F["t"] + (3.6 if F["phase"] == 1 else 2.6)
	F["marks"] = []
	F["queue"] = []
	F["from"] = e.pos
	F["to"] = _behind(g, e, 74.0)
	B._to("kr_slide")
	B._puff(g, e, 8)
	g._sfx("roll", e.pos, 0.0)
	g._float("Мимо!", e.pos + Vector2(-30, -134), Color("cfe8ff"))
	return true


# ---------- рисунок ----------

# true — нарисовал сам; иначе человека и чудище рисуют как обычно
static func draw(B, g, e) -> bool:
	var F: Dictionary = B.F
	var c: CanvasItem = g.world
	var step: String = F["step"]
	var mod := Color(2.2, 2.0, 2.0) if e.flash > 0.0 else Color.WHITE
	if step == "kr_storm":
		_dust(g, F)
		if e.moving or F["st"] < 0.4:      # виден только когда проносится и пока уходит в пыль
			var look := Vector2.from_angle(e.face)
			if _beast(F):
				Looks.Mob.draw(c, "buran", "dash" if e.moving else "spin", int(F["st"] * 22.0), e.pos + Vector2(0, 4), look, mod, true, Looks.BIG["buran"])
			else:
				g.Pix.shadow(c, e.pos + Vector2(0, -3), 26.0, 0.5)
				g._spr_rig(e.style, e.face, "dash", int(F["st"] * 18.0), e.pos, mod)
		return true
	if _beast(F) or not step in ["kr_kick", "kr_sand"]:
		return false
	var w := wind(F, step)
	var st: float = F["st"]
	var anim := "kick" if step == "kr_kick" else "toss"
	var u := 0.3 * clampf(st / w, 0.0, 1.0) if st < w else 0.3 + 0.7 * clampf((st - w) / (0.34 if step == "kr_kick" else 0.22), 0.0, 1.0)
	if step == "kr_kick":      # нога выброшена в миг удара (кадры 3–4 из 13)
		u = 0.22 * clampf(st / (w * 0.8), 0.0, 1.0) if st < w * 0.8 else (0.22 + 0.3 * clampf((st - w * 0.8) / (w * 0.2), 0.0, 1.0) if st < w else (0.55 if st < w + 0.22 else 0.55 + 0.45 * clampf((st - w - 0.22) / 0.2, 0.0, 1.0)))
	var n := _frames(anim)
	var frame := clampi(int(u * (n - 1) + 0.5), 0, n - 1)
	if step == "kr_kick" and st >= w - 0.04 and st < w + 0.16:      # след ноги, чтобы пинок читался
		var d: Vector2 = F["dir"]
		var at: Vector2 = e.pos + d * 30.0 + Vector2(0, -26)
		var a := d.angle()
		c.draw_arc(at, 34.0, a - 1.0, a + 1.0, 14, Color(1.0, 0.92, 0.74, 0.55), 7.0)
		c.draw_arc(at, 46.0, a - 0.7, a + 0.7, 12, Color(1.0, 0.96, 0.86, 0.8), 3.0)
	g.Pix.shadow(c, e.pos + Vector2(0, -3), 26.0, 0.5)
	if step == "kr_sand" and st >= w:      # песок летит веером
		var u2 := clampf((st - w) / 0.28, 0.0, 1.0)
		for i in 60:
			var way := (F["dir"] as Vector2).rotated((fposmod(i * 0.618, 1.0) - 0.5) * 0.66)
			var at: Vector2 = e.pos + Vector2(0, -34) + way * (30.0 + 270.0 * u2 * (0.35 + 0.65 * fposmod(i * 0.377, 1.0))) + Vector2(0, 26.0 * u2 * u2)
			c.draw_circle(at, 1.8 + fposmod(i * 0.21, 1.0) * 2.4, Color(0.98, 0.80, 0.46, 0.95 * (1.0 - u2 * u2)))
	var behind: bool = sin(e.face) < -0.35
	if behind:
		g._draw_enemy_weapon(e, "bandit", anim, frame)
	g._spr_rig("bandit", e.face, anim, frame, e.pos, mod)
	if not behind:
		g._draw_enemy_weapon(e, "bandit", anim, frame)
	return true


static func _frames(anim: String) -> int:
	var hands: Dictionary = preload("res://art/people/grips.gd").HAND.get("bandit", {})
	return hands[anim].size() / 10 if hands.has(anim) else 1


# пыль несётся по залу
static func _dust(g, F: Dictionary) -> void:
	var c: CanvasItem = g.world
	var k: float = clampf(F["st"] / 0.5, 0.0, 1.0)
	var mid: Vector2 = g.hero.pos
	for i in 90:
		var u: float = fposmod(g.time * (0.55 + (i % 7) * 0.09) + i * 0.137, 1.0)
		var at := mid + Vector2(-620.0 + 1240.0 * u, -330.0 + fposmod(i * 97.0, 660.0) + 18.0 * sin(g.time * 3.0 + i))
		var long := 26.0 + (i % 5) * 9.0
		c.draw_line(at, at + Vector2(long, -4), Color(0.92, 0.70, 0.42, 0.28 * k), 3.0 + i % 3)
		if i % 6 == 0:
			c.draw_circle(at, 9.0 + i % 4 * 3.0, Color(0.80, 0.58, 0.34, 0.14 * k))
