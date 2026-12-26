extends RefCounted
# Как обмануть дэва: он силён, но глуповат. Работает и в подземелье, и в городе (night.gd).
# Вино: поставь кувшин — придёт, выпьет и уснёт. Яма: бежит на стук и не смотрит под ноги.
# Камень: кинь издалека — подумает на того, кто рядом, и полезет драться с ним, а не с тобой.
# Занятость дэва лежит в e.job["step"], как и остальные его движения (deep_foes.gd).
const TS := 48.0
const Pix := preload("res://pix.gd")
const Smear := preload("res://smear.gd")
const Mob := preload("res://mob3d.gd")
const Places := preload("res://places.gd")
const CALM := ["walk", "rest", "stall", "puff"]      # в эти минуты его можно отвлечь
const BUSY := ["sniff", "drink", "sleep", "heed", "run", "fall", "pit", "climb", "hunt", "club", "pant"]
const DOWN := ["sleep", "pit"]                       # лежит или застрял: бьют вдвое больнее
const SNIFF := 460.0
const EARS := 2.4                                    # уши большие: слышит дальше стражи
const SLEEP := 7.0
const STUCK := 4.5
const FIGHT := 9.0


static func _to(e, step: String) -> void:
	e.job["step"] = step
	e.job["t"] = 0.0
	e.job["hit"] = false


static func calm(e) -> bool:
	return not e.dead and e.job["step"] in CALM


# ---------- вино ----------

# кувшин стоит у стены: забери, потом поставь там, куда хочешь заманить
static func jug(g, x: float, y: float) -> Dictionary:
	var p := Places._use(g, "wine", x, y, [], "Взять кувшин вина", _take)
	p["draw"] = func(c, q): _draw_jug(g, c, q)
	return p


static func _take(g, p: Dictionary) -> void:
	if g.night.wine >= 2:
		g._float("Больше двух не унести", g.hero.pos + Vector2(-90, -100), Color("ffd08a"))
		return
	p["kind"] = "deco"
	p["gone"] = true
	g.props.erase(p)
	g.night.wine += 1
	g._sfx("click", null, -2.0)
	g._float("Кувшин вина", g.hero.pos + Vector2(-50, -100), Color("ffe08a"))


# рядом дэв, а в мешке вино: поставить кувшин под ноги
static func offer(g, near := 620.0) -> Dictionary:
	if g.night.wine <= 0:
		return {}
	for e in g.enemies:
		if e.job.has("fool") and not e.dead and not e.job["step"] in DOWN and e.pos.distance_to(g.hero.pos) < near:
			return {"type": "use", "obj": {"use": func(gm, _p): put(gm)}, "label": "Поставить кувшин вина"}
	return {}


static func put(g) -> void:
	g.night.wine -= 1
	var was: Vector2 = g.build_off
	g.build_off = Vector2.ZERO
	var at: Vector2 = g.hero.pos / TS + Vector2.from_angle(g.hero.face) * 0.4
	if g._blocked(at * TS, 10.0):
		at = g.hero.pos / TS
	var p: Dictionary = g._prop("wine", at.x, at.y, [], false, "deco", {"wine": true})
	g.build_off = was
	p["draw"] = func(c, q): _draw_jug(g, c, q)
	g._sfx("thud", null, -8.0)


static func _smell(g, e) -> Dictionary:
	for p in g.props:
		if p.has("wine") and not p.get("gone", false) and p["pos"].distance_to(e.pos) < SNIFF and g._los(e.pos, p["pos"]):
			return p
	return {}


# ---------- шум и камень ----------

# зовётся из game._noise: чужой стук он идёт проверять бегом
static func hear(g, e, at: Vector2, r: float, by_hero: bool) -> void:
	if by_hero or not calm(e) or e.job.get("deaf", 0.0) > 0.0:
		return
	var d: float = e.pos.distance_to(at)
	if d < 130.0 or d > r * EARS or at.distance_to(g.hero.pos) < 110.0:
		return
	e.job["to"] = at
	e.face = (at - e.pos).angle()
	_to(e, "heed")
	g._float("А? Кто там?!", e.pos + Vector2(-60, -200), Color("ffd08a"))


# камень вора попал в дэва. true — он поверил, что кинул кто-то другой
static func pelt(g, e) -> bool:
	if not calm(e) and e.job["step"] != "aim":
		return e.job["step"] in ["hunt", "club", "pant"]
	var best = null
	var least := 430.0
	for o in g.enemies:
		if o == e or o.dead or g._is_civ(o) or o.type == "hound" or o.job.has("fool") or o.stun > 1.0 or o.job.get("step", "") == "bones":
			continue
		var d: float = o.pos.distance_to(e.pos)
		if d < least:
			least = d
			best = o
	# вор под самым носом: тут уж не ошибёшься
	if best == null or g.hero.pos.distance_to(e.pos) < 110.0 and least > 90.0:
		return false
	e.job["foe"] = best
	e.job["mad"] = FIGHT
	_to(e, "hunt")
	e.flash = 0.12
	g._sfx("hit_blunt", e.pos, -3.0)
	g._float("Это ты кинул?!", e.pos + Vector2(-70, -200), Color("ff9a6a"))
	return true


static func _next_foe(g, e):
	var best = null
	var least := 430.0
	for o in g.enemies:
		if o == e or o.dead or o.stun > 1.0 or g._is_civ(o) or o.type == "hound" or o.job.has("fool") or o.job.get("step", "") == "bones":
			continue
		if o.pos.distance_to(e.pos) < least:
			least = o.pos.distance_to(e.pos)
			best = o
	return best


# ---------- яма ----------

# треснувшая плита: вора держит, дэва на бегу — нет. open — яма уже открыта (из неё он вылез)
static func trap(g, x: float, y: float, open := false) -> Dictionary:
	var p: Dictionary = g._prop("dev_pit", x, y, [[Vector2.ZERO, 38.0]] if open else [], false, "deco", {"trap": true, "open": open})
	p["draw"] = func(c, q): Pix.spr(c, "dev_pit", q["pos"] + Vector2(0, 46), 3, 1 if q["open"] else 0)
	return p


static func _over(g, e) -> Dictionary:
	for p in g.props:
		if p.has("trap"):
			var off: Vector2 = e.pos - p["pos"]
			if Vector2(off.x, off.y * 1.2).length() < (74.0 if p["open"] else 52.0):
				return p
	return {}


# обычным шагом яму обходит
static func shy(g, e) -> Vector2:
	var v := Vector2.ZERO
	for p in g.props:
		if p.has("trap"):
			var d: Vector2 = e.pos - p["pos"]
			if d.length() < 120.0 and d.length() > 0.1:
				v += d.normalized() * 95.0
	return v


static func tumble(g, e) -> bool:
	var p := _over(g, e)
	if p.is_empty():
		return false
	p["open"] = true
	e.job["trap"] = p
	e.kb = Vector2.ZERO
	_to(e, "fall")
	g.shake = 0.6
	g._sfx("smash", p["pos"], 0.0)
	g.fx.fall(g, p["pos"])
	g._float("А-а-а-а!", e.pos + Vector2(-40, -200), Color("ffe08a"))
	return true


# ---------- каждый кадр ----------

# true — дэв занят своей глупостью, обычная повадка ждёт
static func step(g, e, dt: float) -> bool:
	var j: Dictionary = e.job
	j["deaf"] = maxf(0.0, float(j.get("deaf", 0.0)) - dt)
	if j["step"] in CALM:
		var w := _smell(g, e)
		if not w.is_empty():
			j["jug"] = w
			_to(e, "sniff")
			g._float("О! Вино!", e.pos + Vector2(-46, -200), Color("ffe08a"))
	if j["step"] == "dash" and tumble(g, e):
		return true
	if not j["step"] in BUSY:
		return false
	match j["step"]:
		"sniff":
			var p: Dictionary = j["jug"]
			if p.get("gone", false) or j["t"] > 9.0:
				_to(e, "walk")
			elif e.pos.distance_to(p["pos"]) < 46.0:
				p["gone"] = true
				g.props.erase(p)
				_to(e, "drink")
				g._sfx("eat", e.pos, -2.0)
			else:
				g._follow(e, p["pos"], 105.0, dt)
		"drink":
			if j["t"] > 1.7:
				_to(e, "sleep")
				j["woke"] = 0
				g.shake = 0.25
				g._sfx("thud", e.pos, 0.0)
				g.juice.dust(e.pos, 12, Vector2.ZERO, 1.5)
		"sleep":
			if fmod(j["t"], 2.2) < dt:
				g._float("Хр-р-р…", e.pos + Vector2(-20, -110), Color("bfe0ff"))
			if j["t"] > float(j.get("nap", SLEEP)):
				_to(e, "walk")
				g._float("Кто пил моё вино?!", e.pos + Vector2(-90, -200), Color("ff9a6a"))
		"heed":
			if j["t"] > 0.45:
				_to(e, "run")
		"run":
			var to: Vector2 = (j["to"] as Vector2) - e.pos
			var was: Vector2 = e.pos
			e.pos = g._slide(e.pos, to.normalized() * minf(to.length(), 345.0 * dt), 13.0)
			e.moving = true
			e.face = to.angle()
			if fmod(j["t"], 0.13) < dt:
				g.fx.stomp(g, e.pos, to.normalized(), false)
			if tumble(g, e):
				return true
			if to.length() < 46.0 or j["t"] > 2.6 or j["t"] > 0.2 and e.pos.distance_to(was) < 345.0 * dt * 0.3:
				j["deaf"] = 3.5
				_to(e, "rest")
				g._float("Никого…", e.pos + Vector2(-36, -200), Color("d8c8b0"))
		"fall", "climb" when not j.has("trap"):
			_to(e, "rest")          # вёл его друг, и яма осталась у друга
		"fall":
			e.pos = e.pos.move_toward(j["trap"]["pos"], 260.0 * dt)
			if j["t"] > 0.55:
				_to(e, "pit")
				j["woke"] = 0
				if j.has("pitted"):
					j["pitted"].call(g, e)      # город: провалился — и нет его
					return true
				e.hp = maxi(1, e.hp - 5)
				g.shake = 0.5
				g._sfx("thud", e.pos, 2.0)
				g._float("-5", e.pos + Vector2(0, -80), Color("ffd0d0"))
		"pit":
			if fmod(j["t"], 1.5) < dt:
				g.juice.dust(e.pos, 5, Vector2.ZERO, 1.0)
			if j["t"] > STUCK:
				_to(e, "climb")
		"climb":
			if j["t"] > 0.7:
				var p: Dictionary = j["trap"]
				e.pos = _brink(g, p["pos"])
				p["cols"] = [[Vector2.ZERO, 38.0]]
				if g.hero.pos.distance_to(p["pos"]) < 51.0:
					g.hero.pos = _brink(g, p["pos"], g.hero.pos - p["pos"])
				j["deaf"] = 2.0
				_to(e, "rest")
		"hunt":
			j["mad"] -= dt
			var o = j["foe"]
			if o.dead or o.gone or o.stun > 1.0:
				o = _next_foe(g, e)
				j["foe"] = o
			if o == null or j["mad"] <= 0.0:
				_cool(g, e)
			elif o.pos.distance_to(e.pos) < 92.0:
				e.face = (o.pos - e.pos).angle()
				_to(e, "club")
			else:
				g._follow(e, o.pos, 176.0, dt)      # зал большой: иначе стражник успевает уйти
		"club":
			j["mad"] -= dt
			var o = j["foe"]
			if o != null and j["t"] < 0.5 and o.pos.distance_to(e.pos) > 60.0:
				e.pos = g._slide(e.pos, (o.pos - e.pos).normalized() * 230.0 * dt, 13.0)    # тянется за ним
				e.face = (o.pos - e.pos).angle()
			if j["t"] > 0.6:
				_maul(g, e)
				_to(e, "pant")
		"pant":
			j["mad"] -= dt
			if j["t"] > 0.75:
				_to(e, "hunt")
	return true


static func _cool(g, e) -> void:
	e.job["foe"] = null
	_to(e, "rest")
	if e.job.has("fought"):
		e.job["fought"].call(g, e)


# дубина не разбирает, кто под неё попал
static func _maul(g, e) -> void:
	g.shake = 0.45
	g._sfx("smash", e.pos, -1.0)
	g.fx.slam(g, e.pos + Vector2.from_angle(e.face) * 46.0, true, 12)
	var n := 0
	for o in g.enemies:
		if o == e or o.dead or g._is_civ(o) or o.job.has("fool") or o.pos.distance_to(e.pos) > 125.0:
			continue
		var dir: Vector2 = (o.pos - e.pos).normalized()
		if e.job.has("fought"):
			o.stun = 14.0                # город: стражник лежит и считает звёзды
			o.windup = 0.0
			o.swing = 0.0
		else:
			o.brk_t = 2.4                # щит дубину не держит
			g.runes.strange(func(): g._hurt_enemy(o, 3, dir, 0.8))
		o.kb = dir * 430.0
		n += 1
	if n > 0 and not e.job.has("fought"):
		# и ему достаётся
		e.hp = maxi(1, e.hp - 2)
		e.flash = 0.18
		g._float("-2", e.pos + Vector2(0, -170), Color("ffd0d0"))
	if g.hero.pos.distance_to(e.pos) < 105.0 and g.hero.roll_t <= 0.0:
		preload("res://deep_foes.gd")._bite(g, e, e.pos)


static func _brink(g, at: Vector2, side := Vector2(0, 1)) -> Vector2:
	var a := side.angle() if side.length() > 0.1 else PI / 2.0
	for k in 12:
		var q := at + Vector2.from_angle(a + (k + 1) / 2 * (1 if k % 2 else -1) * TAU / 12.0) * 60.0
		if not g._blocked(q, 13.0) and g._prop_pen(q, 13.0) <= 0.0:
			return q
	return at


# лежачего бьют: три удара, и он проснулся
static func poke(g, e) -> void:
	if e.job["step"] == "sleep":
		e.job["woke"] += 1
		if e.job["woke"] >= 3:
			_to(e, "walk")
			g._float("Ай! Кто тут?!", e.pos + Vector2(-60, -200), Color("ff9a6a"))


# ---------- рисование ----------

static func _draw_jug(_g, c: CanvasItem, p: Dictionary) -> void:
	Pix.shadow(c, p["pos"] + Vector2(0, -2), 13.0, 0.45)
	Pix.spr(c, "wine_jug", p["pos"], 3)


# движение и кадр для deep_foes.draw: [имя, номер, по кругу ли]
static func pose(e) -> Array:
	var j: Dictionary = e.job
	match j["step"]:
		"drink": return ["drink", int(j["t"] / 0.32), false]
		"sleep": return ["sleep", int(j["t"] * 4.0), true]
		"run": return ["dash", int(j["t"] * 15.0), true]
		"club": return ["lift", Smear.raise(j["t"], 0.6), false]
		"pant": return ["lift", 6 + int(j["t"] / 0.2), false] if j["t"] < 0.6 else ["idle", int(e.t * 5.0), true]
		"heed": return ["idle", int(e.t * 12.0), true]
		"stall": return ["lift", Smear.raise(j["t"], 0.75), false]
		"puff": return ["lift", 6 + int(j["t"] / 0.2), false] if j["t"] < 0.6 else ["idle", int(e.t * 5.0), true]
	return []


# в яме: видно только то, что торчит над краем
static func draw_sunk(g, c: CanvasItem, e, kind: String, tint: Color) -> bool:
	var j: Dictionary = e.job
	if not j["step"] in ["fall", "pit", "climb", "rise"]:
		return false
	var k := 0.40                       # насколько ушёл под землю
	match j["step"]:
		"fall": k = lerpf(0.0, float(j.get("deep", 0.4)), clampf(j["t"] / 0.5, 0.0, 1.0))
		"pit": k = 0.40 + 0.03 * sin(j["t"] * 9.0)
		"climb": k = lerpf(0.40, 0.0, clampf(j["t"] / 0.7, 0.0, 1.0))
		"rise": k = lerpf(1.0, 0.0, clampf((j["t"] - 0.6) / 1.1, 0.0, 1.0))
	if k >= 0.99:
		return true
	var at: Vector2 = e.pos + Vector2(0, 14)
	var t := Mob.strip(kind, "fall") if Pix.Hero3D.on else null
	if t == null:
		Pix.spr_center(c, "dev", at + Vector2(0, -60), 5 if j["boss"] else 3)
		return true
	var w: int = Mob.SIZE[kind][0]
	var h: int = Mob.SIZE[kind][1]
	var tall: int = h - int(Mob.SIZE[kind][2]) + 4
	var cut := int(tall * (1.0 - k))
	var n := int(g.time * 11.0) % (t.get_width() / w)
	c.draw_texture_rect_region(t, Rect2(roundf(at.x - w * 0.75), roundf(at.y - cut * 1.5), w * 1.5, cut * 1.5), Rect2(n * w, 0, w, cut), tint)
	# ближний край ямы поверх него
	c.draw_set_transform(at + Vector2(0, 2), 0.0, Vector2(1.0, 0.42))
	c.draw_arc(Vector2.ZERO, 58.0 if j["boss"] else 40.0, 0.15, PI - 0.15, 24, Color("5a4030"), 13.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


# снимки: --district=city:oldgrave --demo=fool:1..3 --wait=сек (вино, яма, драка)
static func demo(g, n: int) -> void:
	var Foes = load("res://deep_foes.gd")
	g.hero.coins = 0
	g.clock = 900.0
	g.deep.enter(g)
	g.deep.floor_n = 3
	g.deep._open(g)
	g.deep.rooms[-1]["step"] = "open"
	g.god = true
	var b: Rect2i = g.deep.rooms[-1]["box"]
	var mid := (Vector2(b.position) + Vector2(b.size) * 0.5) * TS
	g.hero.pos = mid + Vector2(-250, 60)
	g.hero.face = 0.0
	var e = Foes.make(g, "dev", mid + Vector2(150, 40), 1)
	match n:
		1:
			g.night.wine = 1
			g.hero.pos = mid + Vector2(-110, 50)
			put(g)
			g.hero.pos = mid + Vector2(-250, 70)
		2:
			g.hero.pos = mid + Vector2(130, 130)
			e.pos = mid + Vector2(100, 28)
			g._noise(mid + Vector2(600, 32), 6.0)
		3:
			for k in 3:
				Foes.make(g, ["shield", "bones", "bones"][k], mid + Vector2(230 + 60 * k, -20 + 60 * k), 1)
			pelt(g, e)
	g.cam_f = g.hero.pos - Vector2(640, 360)
	g.cam = g.cam_f.round()
