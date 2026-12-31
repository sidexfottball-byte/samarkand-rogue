extends RefCounted
# Новое оружие (26.12): Зульфикар, чакра, метательные ножи, огненный горшок, духовая трубка и боевые веера.
# Зульфикар и веера бьют как всё ближнее (combos.gd), здесь только их супер. Остальное летит само:
# чакра отскакивает от стен и возвращается в руку, горшок бьётся и горит на полу, дротик усыпляет.
# Повадки и урон здесь, цифры в WEAPONS (game.gd) и LIST (feats.gd). Проверка: tools/newarms_test.gd
const Pix := preload("res://pix.gd")
const Jinn := preload("res://jinn.gd")
const FAR := ["disc", "knives", "pot", "pipe"]      # что бросают и чем стреляют
const POSE := {"disc": "twin_r", "knives": "toss", "pot": "throw", "pipe": "fire"}
const SPR := {"disc": "chakra", "knives": "throwing", "pot": "fire_pot", "pipe": "blowpipe"}
const SKIN := Color("e6a16c")
const LIFT := 34.0
const DISC_FAST := 760.0
const DISC_FAR := 460.0
const POT_FAR := 340.0
const BURN := 4.5                 # столько горит пол
const POOL := 58.0
const NAP := 14.0                 # спит тот, кто не ждал
const DOZE := 5.0                 # и тот, кто уже дрался: сперва шатается
const CLOUD := 96.0

static var disc := {}             # своя чакра в полёте
static var shown: Array = []      # чужие чакры: их только видно
static var pots: Array = []       # горшки в воздухе: from, to, t, dur
static var fires: Array = []      # огонь на полу: pos, r, left, next
static var home = null            # на каком уровне всё это


static func clear() -> void:
	disc = {}
	shown = []
	pots = []
	fires = []


static func kind(g) -> String:
	return String(g._weapon_def()["kind"])


static func away(g) -> bool:
	return not disc.is_empty() and not g.net.swapped


# ---------- бросок и выстрел ----------

# true — оружие отсюда, удар сделан. big — супер
static func shoot(g, dmg: int, big := false) -> bool:
	var k := kind(g)
	if not k in FAR:
		return false
	var h = g.hero
	h.fired = true
	var dir: Vector2 = g._shot_dir()
	if dir.is_zero_approx():
		dir = Vector2.from_angle(h.face)
	g.Feats.Art.fire(g, dir, big)
	match k:
		"disc":
			disc = _disc(h, dir, dmg, big)
			g.Oils.load_shot(g, disc["runes"])
			g.net.acts.tell(g, "flung", "chakra", h.pos, dir.angle(), big)
		"knives":
			for n in ([-2, -1, 0, 1, 2] if big else [0]):
				_dart(g, dir.rotated(n * 0.15), "knife", 900.0, 0.62, dmg)
		"pipe":
			_dart(g, dir, "dart", 980.0, 0.7, dmg, big)
		"pot":
			var want: float = clampf(h.pos.distance_to(g.aim_at), 70.0, POT_FAR)
			var flat: Vector2 = h.pos.direction_to(g.aim_at)
			if flat.is_zero_approx():
				flat = Vector2.from_angle(h.face)
			var to: Vector2 = h.pos + flat * maxf(30.0, g.Feats._clear(g, flat, want))
			for n in ([-1, 0, 1] if big else [0]):
				var at: Vector2 = to + flat.orthogonal() * n * POOL * 1.5
				if n != 0 and not g.lvl.los(to, at):
					continue
				_lob(g, h.pos, at, dmg, false)
				g.net.acts.tell(g, "flung", "fire_pot", at)
	if not big:
		g._use_weapon()
	return true


static func _disc(h, dir: Vector2, dmg: int, big: bool) -> Dictionary:
	return {"who": h, "pos": h.pos + dir * 18.0, "vel": dir * DISC_FAST, "dir": dir, "left": DISC_FAR * (2.2 if big else 1.0), "hops": 6 if big else 2, "home": false, "hits": [], "dmg": dmg, "big": big, "t": 0.0, "puff": 0.0,
		"runes": h.runes.duplicate()}


static func _dart(g, dir: Vector2, what: String, fast: float, life: float, dmg: int, big := false) -> void:
	g.projs.append({"pos": g.hero.pos + dir * 16.0, "vel": dir * fast, "dmg": dmg, "own": "hero", "kind": what, "life": life, "lift": g.SHOT_LIFT, "arm": what, "big": big, "runes": g.Oils.load_shot(g, g.hero.runes.duplicate())})


static func _lob(g, from: Vector2, to: Vector2, dmg: int, only_seen: bool) -> void:
	pots.append({"from": from, "to": to, "t": 0.0, "dur": 0.26 + from.distance_to(to) / 640.0, "dmg": dmg, "seen": only_seen})


# поджигатель кинул в вора: огонь жжёт его, а не стражу (foe_arms.gd)
static func lob_foe(g, from: Vector2, to: Vector2) -> void:
	_lob(g, from, to, 1, true)
	pots[-1]["foe"] = true
	g._sfx("throw", from, 0.0)


# чужой бросок по сети: летит так же, но никого не ранит
static func show(g, w: String, at: Vector2, a: float, big: bool) -> void:
	if w == "fire_pot":
		_lob(g, g.hero.pos, at, 0, true)
	else:
		shown.append(_disc(g.hero, Vector2.from_angle(a), 0, big))


# нож или дротик попал
static func hits(g, p: Dictionary, e) -> void:
	var dir: Vector2 = p["vel"].normalized()
	p["life"] = 0.0
	if p["arm"] == "dart":
		if p["big"]:
			_cloud(g, e.pos)
		else:
			prick(g, e, dir, int(p["dmg"]))
		return
	var calm: bool = e.state != "chase" and e.alert < 0.95 and not g._is_civ(e)
	var dmg: int = int(p["dmg"])
	if calm:
		dmg *= 3 if g._light_at(g.hero.pos) < 0.32 else 2
		g._float("Врасплох!", e.pos + Vector2(-36, -112), Color("9affc8"))
	g._hurt_enemy(e, dmg, dir, 0.0)


# дротик не долетел: облако супера раскрывается там, где он упал
static func ends(g, p: Dictionary) -> void:
	if p.get("arm", "") == "dart" and p.get("big", false) and not p.has("done"):
		p["done"] = true
		_cloud(g, p["pos"] - p["vel"].normalized() * 14.0)


static func _cloud(g, at: Vector2) -> void:
	g._sfx("web", at, -2.0)
	g.fx.smoke(at + Vector2(0, -24), 16, Color(0.55, 0.42, 0.85, 0.62), CLOUD * 0.7, 34.0)
	g.fx.ring(at + Vector2(0, -8), 14.0, CLOUD, Color("c8b0ff"), 0.4, 6.0)
	for e in g.enemies:
		if not e.dead and e.pos.distance_to(at) < CLOUD and g.lvl.los(at, e.pos):
			if not sleep(g, e, NAP * 0.7):
				g._hurt_enemy(e, 1, Vector2.ZERO, 0.4)


# ---------- сон ----------

static func tough(e) -> bool:
	return e.boss != "" or e.job.has("bossy") or e.job.has("brain") or e.job.get("big", false) or e.job.has("rope") or e.job.has("ward") or e.job.has("draw")


# укол: кто не ждал — засыпает сразу и молча, кто дерётся — сперва шатается
static func prick(g, e, dir: Vector2, dmg: int) -> void:
	if tough(e) or g._is_civ(e) and e.type != "citizen":
		g._hurt_enemy(e, dmg, dir, 0.0)
		return
	if g._shield_blocks(e, dir):
		g._hurt_enemy(e, dmg, dir, 0.0)
		return
	if e.state != "chase" and e.alert < 0.95:
		sleep(g, e, NAP)
		return
	g._hurt_enemy(e, dmg, Vector2.ZERO, 0.0)
	if not e.dead:
		e.job["dozy"] = 1.1
		g.fx.embers(e.pos + Vector2(0, -70), 6, Color("c8b0ff"), 40.0, 0.7, 20.0)


static func sleep(g, e, sec: float) -> bool:
	if tough(e) or g._is_civ(e) and e.type != "citizen":
		return false
	e.job.erase("dozy")
	e.job["dream"] = sec
	e.stun = maxf(e.stun, sec)
	e.windup = 0.0
	e.swing = 0.0
	e.alert = 0.0
	e.kb = Vector2.ZERO
	if e.state == "chase":
		e.state = "search"
	g._sfx("body", e.pos, -8.0)
	g.fx.puff(e.pos, Vector2(0, -14), 0.5, g.fx._dusty(g, e.pos), true)
	return true


static func asleep(e) -> bool:
	return e.job.has("dream") and not e.dead


static func _dreams(g, dt: float) -> void:
	for e in g.enemies:
		if e.job.is_empty():
			continue
		if e.job.has("dozy"):
			e.job["dozy"] -= dt
			if e.dead:
				e.job.erase("dozy")
			elif e.job["dozy"] <= 0.0:
				sleep(g, e, DOZE)
		if not e.job.has("dream"):
			continue
		e.job["dream"] -= dt
		if e.flash > 0.0 and e.job["dream"] > 0.0:      # спящего ударили: вскочил
			e.stun = minf(e.stun, 0.25)
		if e.dead or e.stun <= 0.0 or e.job["dream"] <= 0.0:
			e.job.erase("dream")
			if not e.dead:
				e.stun = 0.0
				if e.state != "chase" and not g._is_civ(e):
					e.state = "search"
					e.look_t = 0.0
					e.last_seen = e.pos
					e.alert = 0.4


# спящий лежит, над ним «z»
static func draw_asleep(g, e) -> bool:
	if not asleep(e):
		return false
	var c: CanvasItem = g.world
	var style: String = e.style if e.style != "" else e.type
	Pix.shadow(c, e.pos + Vector2(0, -3), 24.0, 0.45)
	g._spr_rig(style, e.face, "die", 2, e.pos + Vector2(0, 8), Color(0.9, 0.88, 1.0))
	for k in 3:
		var u: float = fmod(g.time * 0.45 + k / 3.0, 1.0)
		c.draw_string(ThemeDB.fallback_font, e.pos + Vector2(6 + u * 18 + sin(u * 6.0) * 4.0, -26 - u * 40), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 14 + int(u * 10), Color(0.86, 0.80, 1.0, sin(u * PI)))
	return true


# ---------- супер-удары ближнего ----------

# сколько врагов задето
static func super_strike(g, w: String, f: Dictionary, dmg: int) -> int:
	return _fork(g, w, f, dmg) if f["how"] == "fork" else _gale(g, w, f, dmg)


# Зульфикар: из двух остриёв расходятся две трещины
static func _fork(g, w: String, f: Dictionary, dmg: int) -> int:
	var h = g.hero
	var face: float = h.face
	var got := []
	for side in [-1.0, 1.0]:
		h.face = face + 0.26 * side
		for e in g.Feats._lane(g, float(f["far"]), float(f["wide"])):
			if e in got:
				continue
			got.append(e)
			if e.type == "shield":
				e.brk_t = 5.0
			g.Feats.land(g, e, dmg, Vector2.from_angle(h.face), f)
	h.face = face
	fork_look(g, w, f)
	g._smash_around(float(f["far"]) * 0.8, 0.9)
	g._noise(h.pos + Vector2.from_angle(face) * 100.0, 6.0, true)
	return got.size()


static func fork_look(g, w: String, f: Dictionary) -> void:
	g.net.acts.tell(g, "fork", w)
	var h = g.hero
	var fx = g.fx
	var from: Vector2 = h.pos
	fx.smear.swing(g, h, w, 132.0, h.face, 3.0, g.Feats.Art.way(h), 0.30)
	g._sfx("slam", null, -4.0)
	for side in [-1.0, 1.0]:
		var dir := Vector2.from_angle(h.face + 0.26 * side)
		var far: float = g.Feats._clear(g, dir, float(f["far"]))
		for i in range(1, int(far / 32.0) + 1):
			g.Feats.Art.later(0.022 * i, func():
				var at: Vector2 = from + dir * i * 32.0
				if i % 3 == 1: fx.mark(g, "crack", at, fx.ground(g, at), 14.0)
				fx.embers(at, 3, Color(f["tint"]), 70.0, 0.5, 70.0)
				fx.stones(at, 2, fx.ground(g, at).lightened(0.2), 0.8, dir * 0.4, 2.0)
				fx.lens(at + Vector2(0, -16), dir.angle(), 70.0, 12.0, Color(f["tint"]), 0.2, 160.0))
	g.shake = maxf(g.shake, 0.4)


# веера: вихрь сдувает врагов и поворачивает стрелы назад
static func _gale(g, w: String, f: Dictionary, dmg: int) -> int:
	var h = g.hero
	var n := 0
	for e in g.Feats._near(g, float(f["r"])):
		var dir: Vector2 = h.pos.direction_to(e.pos)
		g.Feats.land(g, e, dmg, dir, g.Feats.dict(f, {"over": true}))
		n += 1
	turn_back(g, float(f["r"]), TAU)
	gale_look(g, w, f)
	return n


static func gale_look(g, w: String, f: Dictionary) -> void:
	g.net.acts.tell(g, "gale", w)
	var h = g.hero
	var fx = g.fx
	var r := float(f["r"])
	g._sfx("flap", null, 3.0)
	g._sfx("sw_heavy", null, -2.0)
	for i in 3:
		g.Feats.Art.later(0.06 * i, func(): fx.smear.swing(g, h, w, r * (0.45 + 0.27 * i), h.face + i * 2.1, TAU * 0.86, 1.0, 0.30, 20.0 + 12.0 * i))
	fx.whirl(g, h.pos, r)
	fx.ring_dust(h.pos, 16, 260.0, fx._dusty(g, h.pos))
	fx.ring(h.pos + Vector2(0, -16), 24.0, r, Color(f["tint"]), 0.34, 8.0)


# стрелы, что летят в вора, летят обратно
static func turn_back(g, r: float, arc: float) -> void:
	var h = g.hero
	for p in g.projs:
		var to: Vector2 = p["pos"] - h.pos
		if p["own"] != "enemy" or to.length() > r or absf(angle_difference(h.face, to.angle())) > arc * 0.5:
			continue
		p["own"] = "hero"
		p["vel"] = -p["vel"] * 1.15
		p["dmg"] = 2
		p["life"] = 1.2
		p.erase("tail")
		g._clash(p["pos"] + Vector2(0, -26), h.face)
		g._float("Отбил!", h.pos + Vector2(-26, -112), Color("ffe6a0"))


# ---------- каждый кадр ----------

static func tick(g, dt: float) -> void:
	if not is_same(home, g.lvl):
		home = g.lvl
		clear()
	var h = g.hero
	if not disc.is_empty():
		if h.dead or not is_same(disc["who"], h):
			disc = {}
		else:
			if kind(g) == "disc":
				h.atk_cd = maxf(h.atk_cd, 0.06)      # рука пуста, пока кольцо не вернулось
			if not g.runes.by(g, disc["runes"], func(): return _fly(g, disc, dt, true)):
				disc = {}
				g._sfx("latch", null, -2.0)
				g.fx.embers(h.pos + Vector2(0, -36), 5, Color("bfeaff"), 60.0, 0.3)
	for q in shown:
		q["over"] = not _fly(g, q, dt, false)
	shown = shown.filter(func(q): return not q["over"])
	for q in pots:
		q["t"] += dt
		if q["t"] >= q["dur"]:
			_burst(g, q)
	pots = pots.filter(func(q): return q["t"] < q["dur"])
	for q in fires:
		_burning(g, q, dt)
	fires = fires.filter(func(q): return q["left"] > 0.0)
	_dreams(g, dt)


# кольцо летит. false — поймано
static func _fly(g, q: Dictionary, dt: float, real: bool) -> bool:
	var h = q["who"]
	q["t"] += dt
	q["puff"] -= dt
	if q["puff"] <= 0.0:
		q["puff"] = 0.10
		g.fx.smear.trail(g, q, "chakra", 96.0 if not q["big"] else 170.0, q["vel"].normalized(), 0.22, LIFT)
	var go := DISC_FAST * (1.25 if q["home"] or q["big"] else 1.0) * dt
	while go > 0.0:
		var s := minf(10.0, go)
		go -= s
		if q["home"]:
			var to: Vector2 = h.pos - q["pos"]
			if to.length() < 24.0:
				return false
			q["vel"] = to.normalized() * DISC_FAST
			q["pos"] += to.normalized() * s
		else:
			_step(g, q, s, real)
		if real:
			_cut(g, q)
	return q["t"] < 6.0


static func _step(g, q: Dictionary, s: float, real: bool) -> void:
	var dir: Vector2 = q["vel"].normalized()
	var next: Vector2 = q["pos"] + dir * s
	q["left"] -= s
	if _wall(g, next):
		# отскок: какая сторона упёрлась, та и меняет знак
		var flip := Vector2(-1.0 if _wall(g, q["pos"] + Vector2(dir.x * s * 1.5, 0)) else 1.0, -1.0 if _wall(g, q["pos"] + Vector2(0, dir.y * s * 1.5)) else 1.0)
		if flip == Vector2.ONE:
			flip = -Vector2.ONE
		q["vel"] *= flip
		q["hops"] -= 1
		q["hits"] = []
		g._sfx("clash", q["pos"], -3.0, 0.1)
		g.juice.sparks(q["pos"] + Vector2(0, -LIFT), q["vel"].angle(), 9, Color("ffe6a8"), 0.9)
		if real:
			g._noise(q["pos"], 2.5)
	else:
		q["pos"] = next
	if real:
		for p in g.props:
			if g._fragile(p) and p["pos"].distance_to(q["pos"]) < 22.0:
				g._smash(p, dir)
	if q["left"] <= 0.0 or q["hops"] < 0:
		q["home"] = true
		q["hits"] = []


static func _wall(g, at: Vector2) -> bool:
	var t: Vector2i = g.lvl.tile_of(at)
	return not g.lvl.is_floor(t.x, t.y) or g._in_pillar(at)


static func _cut(g, q: Dictionary) -> void:
	for e in g.enemies:
		if e.dead or e in q["hits"] or g._is_civ(e) or not g.Javelin._meets(g, e, q["pos"]) or Jinn.misty(g, e) or g.night.on and g.night.spares(g, e, 100.0):
			continue
		q["hits"].append(e)
		var dir: Vector2 = q["vel"].normalized()
		var held: bool = g._shield_blocks(e, dir)
		g.fx.by = "cut"
		g._hurt_enemy(e, int(q["dmg"]), dir, 0.0)
		g.fx.by = ""
		g._impact(0.025)
		if q["home"]:
			continue
		if held:
			q["home"] = true      # звякнуло о щит и ушло назад
			return
		if q["big"]:
			# супер: от врага к врагу
			var next = null
			for o in g.enemies:
				if o != e and not o.dead and not g._is_civ(o) and not o in q["hits"] and o.pos.distance_to(q["pos"]) < 300.0 and g.lvl.los(q["pos"], o.pos) and (next == null or o.pos.distance_to(q["pos"]) < next.pos.distance_to(q["pos"])):
					next = o
			if next == null:
				q["home"] = q["hits"].size() > 1
				q["hits"] = [] if q["home"] else q["hits"]
			else:
				q["vel"] = q["pos"].direction_to(next.pos) * DISC_FAST
				q["left"] = maxf(q["left"], 320.0)
			return


static func _burst(g, q: Dictionary) -> void:
	var at: Vector2 = q["to"]
	g._sfx("pot", at, 1.0)
	g._sfx("fire_hit", at, 0.0)
	g.juice.chips(at + Vector2(0, -8), 10, [Color("b8623a"), Color("8a4428"), Color("e8c88a")], Vector2.ZERO, 1.0, 8.0)
	g.fx.embers(at + Vector2(0, -10), 26, Color("ffb04a"), 190.0, 0.8, 70.0)
	g.fx.ring(at, 10.0, POOL * 1.3, Color("ffd890"), 0.24, 8.0)
	g._flash(at, 300.0, 1.4, 0.25, Color(1.0, 0.62, 0.30))
	fires.append({"pos": at, "r": POOL, "left": BURN, "next": 0.0, "glow": 0.0, "seen": q["seen"], "foe": q.get("foe", false), "dmg": q["dmg"]})
	if not q["seen"]:
		g._noise(at, 5.0)
		for p in g.props:
			if g._fragile(p) and p["pos"].distance_to(at) < POOL:
				g._smash(p, at.direction_to(p["pos"]))


static func _burning(g, q: Dictionary, dt: float) -> void:
	q["left"] -= dt
	q["next"] -= dt
	q["glow"] -= dt
	var at: Vector2 = q["pos"]
	if q["glow"] <= 0.0:
		q["glow"] = 0.16
		g._flash(at + Vector2(0, -16), 230.0, 0.75 * minf(1.0, q["left"]), 0.32, Color(1.0, 0.58, 0.26))
	if g.fx.rng.randf() < dt * 24.0:
		g.fx.embers(at + Vector2(g.fx.r(-1, 1) * q["r"] * 0.7, g.fx.r(-1, 1) * q["r"] * 0.4), 1, Color("ffb04a"), 20.0, 0.9, 80.0)
	if q["foe"]:
		var h = g.hero
		if q["left"] < BURN - 0.2 and q["left"] > 0.3 and h.roll_t <= 0.0 and in_fire(q, h.pos):
			g._hurt_hero(int(q["dmg"]), h.pos, false)
		return
	if q["seen"] or q["next"] > 0.0:
		return
	q["next"] = 0.55
	for e in g.enemies:
		if e.dead or g._is_civ(e) or not in_fire(q, e.pos) or Jinn.misty(g, e) or g.night.on and g.night.spares(g, e, 100.0):
			continue
		g._hurt_enemy(e, int(q["dmg"]), Vector2.ZERO, 0.0)
		g.fx.embers(e.pos + Vector2(0, -34), 6, Color("ff8a3a"), 60.0, 0.5, 60.0)


static func in_fire(q: Dictionary, at: Vector2) -> bool:
	return Vector2(at.x - q["pos"].x, (at.y - q["pos"].y) * 1.5).length() < q["r"] + 8.0


# ---------- рисунок ----------

# звук и вспышка у руки, свои и друга
static func muzzle(g, k: String, dir: Vector2, big: bool) -> void:
	var h = g.hero
	var at: Vector2 = h.pos + Vector2(0, -LIFT) + dir * 24.0
	match k:
		"disc":
			g._sfx("sw_blade", null, 0.0, 0.06)
			g._sfx("throw", null, -2.0)
			g.fx.lens(at + dir * 30.0, dir.angle(), 110.0, 10.0, Color("bfeaff"), 0.16, 260.0)
		"knives":
			g._sfx("throw", null, 0.0 if big else -4.0, 0.08)
			g._sfx("sw_light", null, -4.0, 0.08)
		"pot":
			g._sfx("throw", null, 0.0)
			g.fx.embers(at, 6, Color("ffb04a"), 60.0, 0.4)
		"pipe":
			g._sfx("sw_kick", null, -13.0, 0.1)
			g.fx.puff(h.pos + Vector2(0, -50) + dir * 58.0, dir * 70.0, 0.35, Color(0.93, 0.94, 1.0, 0.7), false)
	if k != "pipe":
		g.juice.bump(dir, 6.0 if big else 2.5)


static func _pipe(g, c: CanvasItem, aim: float) -> void:
	var dir := Vector2.from_angle(aim)
	var mouth: Vector2 = g.hero.pos + Vector2(6.0 * dir.x, -49.0 + 4.0 * dir.y)
	Pix.piece(c, "blowpipe", mouth + dir * 7.5, aim)
	Pix.fist(c, mouth + dir * 13.0, SKIN)
	Pix.fist(c, mouth + dir * 31.0, SKIN)


# в ударе и на замахе. true — нарисовано
static func swing(g, hand: Vector2, prog: float) -> bool:
	var k := kind(g)
	if not k in FAR:
		return false
	var h = g.hero
	var c: CanvasItem = g.world
	if k == "pipe":
		var aim: Vector2 = g._shot_dir()
		_pipe(g, c, h.face if aim.is_zero_approx() else aim.angle())
		h.tip = Pix.tip
		return true
	if prog > 0.5 or k == "disc" and away(g):
		return true                                # уже улетело
	var side: float = g.Feats.Art.way(h)
	var a: float = lerp_angle(h.face - side * 2.3, h.face, smoothstep(0.16, 0.5, prog))
	if k == "disc":
		a += g.time * 9.0 if g.Feats.full(h) else 0.0
	Pix.held(c, SPR[k], hand, a)
	h.tip = Pix.tip
	return true


static func hold(g, hand: Vector2) -> bool:
	var k := kind(g)
	if not k in FAR:
		return false
	var h = g.hero
	if k == "disc" and away(g) or k == "pot" and h.fired and h.atk_cd > 0.5:
		return true
	Pix.held(g.world, SPR[k], hand, g._side_ang(h.face, {"disc": 0.7, "knives": 0.5, "pot": -1.2, "pipe": 0.62}[k]))
	return true


# огонь на полу: под ногами у людей
static func draw_floor(g, c: CanvasItem) -> void:
	for q in fires:
		if not g._in_view(q["pos"], 120.0):
			continue
		var k := clampf(q["left"] / 0.7, 0.0, 1.0) * clampf((BURN - q["left"]) / 0.15, 0.2, 1.0)
		c.draw_set_transform(q["pos"], 0.0, Vector2(1.0, 0.62))
		c.draw_circle(Vector2.ZERO, q["r"] * k, Color(0.12, 0.05, 0.05, 0.55))
		c.draw_circle(Vector2.ZERO, q["r"] * k * 0.88, Color(0.86, 0.27, 0.10, 0.55))
		c.draw_circle(Vector2.ZERO, q["r"] * k * 0.6, Color(1.0, 0.62, 0.18, 0.5))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for n in 11:
			var a := n * 2.39996
			var d: float = sqrt((n + 0.5) / 11.0) * q["r"] * 0.86 * k
			var tall: float = (15.0 + 9.0 * sin(g.time * 11.0 + n * 1.9)) * k * (1.25 - d / q["r"] * 0.6)
			var at: Vector2 = (q["pos"] + Vector2(cos(a) * d, sin(a) * d * 0.62)).round()
			for j in 3:
				var w := 12.0 - j * 4.0
				var hh := tall * (1.0 - j * 0.27)
				c.draw_rect(Rect2(at.x - w * 0.5, at.y - hh, w, hh), [Color("c8401c"), Color("ff9a2c"), Color("ffeaa0")][j])


# то, что в воздухе: поверх людей
static func draw_air(g, c: CanvasItem) -> void:
	for q in shown + ([disc] if not disc.is_empty() else []):
		var at: Vector2 = q["pos"] + Vector2(0, -LIFT)
		Pix.shadow(c, q["pos"], 12.0, 0.35)
		Pix.piece(c, "chakra", at - Vector2.from_angle(g.time * 26.0) * 12.9, g.time * 26.0)
		c.draw_arc(at, 17.0, g.time * 26.0, g.time * 26.0 + 2.4, 9, Color(0.8, 0.95, 1.0, 0.75), 3.0)
	for q in pots:
		var u := clampf(q["t"] / q["dur"], 0.0, 1.0)
		var on: Vector2 = q["from"].lerp(q["to"], u)
		var at := on + Vector2(0, -LIFT * (1.0 - u) - sin(u * PI) * 78.0)
		Pix.shadow(c, on, 12.0, 0.35)
		var ring := Vector2(1.0, 0.62)
		c.draw_set_transform(q["to"], 0.0, ring)
		c.draw_arc(Vector2.ZERO, POOL, 0.0, TAU, 26, Color(1.0, 0.66, 0.3, 0.55), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Pix.piece(c, "fire_pot", at, u * 9.0)


static func draw_proj(c: CanvasItem, p: Dictionary, at: Vector2, dir: Vector2) -> void:
	if p["kind"] == "knife":
		c.draw_line(at - dir * 34.0, at - dir * 8.0, Color(0.85, 0.94, 1.0, 0.45), 3.0)
		Pix.piece(c, "throwing", at, dir.angle())
	else:
		c.draw_line(at - dir * 16.0, at + dir * 8.0, Color("20192c"), 4.0)
		c.draw_line(at - dir * 14.0, at + dir * 7.0, Color("e8dcc0"), 2.0)
		c.draw_rect(Rect2((at - dir * 15.0 - Vector2(3, 3)).round(), Vector2(6, 6)), Color("b088ff") if p.get("big", false) else Color("d8434a"))