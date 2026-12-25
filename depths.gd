extends RefCounted
# Новые жители подземелья. Каждого берут по-своему, и каждый учит одному приёму:
# bat — летучая мышь: боится горящего факела, но сама его гасит. beetle — жук-каменщик: панцирь не взять, катится шаром,
# отскакивает от стен и падает на спину. ghoul — гуль: ходит под землёй на звук шагов, крадущегося не слышит.
# drummer — костяной барабанщик: поднимает и торопит остальных, бить его первым. spider — паук: ловит в паутину и прыгает на пойманного,
# паутину жжёт факел и рвёт кувырок. ajina — аджина: пока на неё смотришь, она камень; отвернулся — уже рядом.
# mimic — сундук-оборотень: притворяется, потом скачет и кусает.
# Рисунки: tools/blender/depths.py. Общие шаги (идти, кусать, гибель) — в deep_foes.gd, он сюда и заходит.
const TS := 48.0
const Mob := preload("res://mob3d.gd")
const Pix := preload("res://pix.gd")
const KINDS := ["bat", "beetle", "ghoul", "drummer", "spider", "ajina", "mimic"]
const HP := {"bat": 1, "beetle": 5, "ghoul": 6, "drummer": 4, "spider": 6, "ajina": 5, "mimic": 8}
const PAY := {"bat": 1, "beetle": 6, "ghoul": 7, "drummer": 6, "spider": 8, "ajina": 10, "mimic": 8}
const TOP := {"bat": -78.0, "beetle": -74.0, "ghoul": -104.0, "drummer": -112.0, "spider": -84.0, "ajina": -122.0, "mimic": -86.0}
const LOOSE := ["flip", "rest", "lost"]     # тут чудище открыто: удар больнее
# с какого яруса кого ждать
const FROM := {"bat": 1, "beetle": 2, "ghoul": 4, "drummer": 4, "spider": 5, "ajina": 7}
const WEB := 64.0
const WEBS := 6

static var webs: Array = []                 # паутина на полу: {pos, t, burn}
static var told := {}                       # какие подсказки уже сказаны в этой вылазке


static func mine(kind: String) -> bool:
	return kind in KINDS


static func clear() -> void:
	webs = []


static func setup(e, kind: String) -> void:
	e.job["life"] = 0.0
	if kind == "ghoul":
		e.job["step"] = "under"
		e.job["spot"] = e.pos
	elif kind == "bat":
		e.job["turn"] = randf() * TAU
	e.job["left"] = 0


static func _hint(g, key: String, line: String) -> void:
	if not told.has(key):
		told[key] = true
		g._say(line, 4.0)


static func _hurt(g, e, r: float, at: Vector2) -> void:
	if g.hero.pos.distance_to(at) < r:
		g.deep.Foes._bite(g, e, at)


static func think(g, e, dt: float, to: Vector2) -> void:
	e.job["life"] = float(e.job.get("life", 0.0)) + dt
	match e.job["kind"]:
		"bat": _bat(g, e, dt, to)
		"beetle": _beetle(g, e, dt, to)
		"ghoul": _ghoul(g, e, dt, to)
		"drummer": _drummer(g, e, dt, to)
		"spider": _spider(g, e, dt, to)
		"ajina": _ajina(g, e, dt, to)
		"mimic": _mimic(g, e, dt, to)


# ---------- летучая мышь ----------

static func _bat(g, e, dt: float, to: Vector2) -> void:
	var F = g.deep.Foes
	var j: Dictionary = e.job
	var light: bool = g.torch.lit(g.hero)
	match j["step"]:
		"walk":
			j["turn"] = float(j["turn"]) + dt * 1.5 * float(j["side"])
			var goal: Vector2 = e.pos + to + Vector2.from_angle(j["turn"]) * (215.0 if light else 145.0)
			var v: Vector2 = (goal - e.pos).limit_length(1.0) * 165.0 + Vector2(sin(g.time * 9.0 + e.net + j["turn"]), cos(g.time * 7.0 + j["turn"])) * 60.0
			if F._walk(g, e, v, dt) < 0.4:
				j["side"] = -float(j["side"])
			if j["t"] > (3.0 if light else 1.7) and to.length() < 330.0 and g._los(e.pos, e.pos + to):
				j["dir"] = to.normalized()
				F._to(e, "wind")
		"wind":
			if j["t"] < 0.3:
				j["dir"] = to.normalized()
			e.face = (j["dir"] as Vector2).angle()
			if j["t"] > 0.5:
				F._to(e, "swoop")
				g._sfx("flap", e.pos, 2.0)
		"swoop":
			var was: Vector2 = e.pos
			e.pos = g._slide(e.pos, (j["dir"] as Vector2) * 500.0 * dt, 11.0)
			e.moving = true
			if not j["hit"] and e.pos.distance_to(g.hero.pos) < 30.0 and not g._rolled_away() and g.hero.inv_t <= 0.0:
				if light:
					j["hit"] = true
					g.hero.torch = 1          # огонь закрыл собой: погас факел, а не вор
					g._sfx("fire_hit", g.hero.pos, -4.0)
					g.fx.smoke(g.hero.pos + Vector2(0, -60), 5, Color(0.6, 0.6, 0.64, 0.6), 10.0, 60.0)
					g._float("Пых!", g.hero.pos + Vector2(-20, -112), Color("cfe0f0"))
				else:
					F._bite(g, e, was)
			if j["t"] > 0.62 or e.pos.distance_to(was) < 300.0 * dt:
				F._to(e, "walk")
				j["turn"] = (e.pos - g.hero.pos).angle()
				j["t"] = -randf() * 0.9
		_:
			F._to(e, "walk")


# ---------- жук-каменщик ----------

static func _beetle(g, e, dt: float, to: Vector2) -> void:
	var F = g.deep.Foes
	var j: Dictionary = e.job
	match j["step"]:
		"walk":
			F._walk(g, e, to.normalized() * 70.0, dt, true)
			if j["t"] > 1.3 and not j.get("blind", false) and to.length() < 520.0 and g._los(e.pos, e.pos + to):
				F._to(e, "curl")
				g._sfx("golem_stir", e.pos, -6.0)
		"curl":
			if j["t"] < 0.5:
				j["dir"] = to.normalized()
				e.face = to.angle()
			if j["t"] > 0.75:
				F._to(e, "roll")
				j["left"] = 3 + mini(3, int(j["lv"]) / 4)
				g._sfx("roll", e.pos, 4.0)
		"roll":
			var pace := minf(520.0, 400.0 + 12.0 * float(j["lv"]))
			var d: Vector2 = j["dir"]
			var step := d * pace * dt
			var was: Vector2 = e.pos
			e.pos = g._slide(e.pos, step, 15.0)
			e.moving = true
			var gone: Vector2 = e.pos - was
			var hit_x := absf(step.x) > 0.6 and absf(gone.x) < absf(step.x) * 0.45
			var hit_y := absf(step.y) > 0.6 and absf(gone.y) < absf(step.y) * 0.45
			if e.pos.distance_to(g.hero.pos) < 38.0:
				F._bite(g, e, was)
			if hit_x or hit_y or gone.length() < step.length() * 0.4:
				j["left"] = int(j["left"]) - 1
				j["dir"] = Vector2(-d.x if hit_x or not hit_y else d.x, -d.y if hit_y or not hit_x else d.y).normalized()
				if int(j["left"]) > 0 and to.length() < 520.0:
					j["dir"] = (j["dir"] as Vector2).slerp(to.normalized(), 0.25).normalized()      # отскочил и чуть довернул к вору
				j["hit"] = false
				e.face = (j["dir"] as Vector2).angle()
				g._sfx("golem_step", e.pos, 2.0)
				g.fx.ring_dust(e.pos, 5, 110.0, g.fx._dusty(g, e.pos))
				g.shake = maxf(g.shake, 0.15)
			if int(j["left"]) <= 0 or j["t"] > 5.0:
				F._to(e, "flip")
				g._sfx("crate", e.pos)
				g._float("Брык!", e.pos + Vector2(-24, -80), Color("ffe08a"))
		"flip":
			if j["t"] > 2.8:
				F._to(e, "walk")
		_:
			F._to(e, "walk")


# ---------- гуль ----------

static func _ghoul(g, e, dt: float, to: Vector2) -> void:
	var F = g.deep.Foes
	var h = g.hero
	var j: Dictionary = e.job
	match j["step"]:
		"under":
			# под землёй глаз нет: слышит только шаги, удары и кувырки
			var loud: bool = h.moving and not h.sneaking or h.atk_t > 0.0 or h.roll_t > 0.0
			if loud:
				j["spot"] = h.pos
				j["quiet"] = 0.0
			else:
				j["quiet"] = float(j.get("quiet", 0.0)) + dt
			var way: Vector2 = j["spot"] - e.pos
			if way.length() > 14.0:
				var was: Vector2 = e.pos
				e.pos = g._slide(e.pos, way.normalized() * minf(way.length(), (155.0 + 5.0 * float(j["lv"])) * dt), 12.0)
				e.moving = true
				if e.pos.distance_to(was) < 0.4:
					j["spot"] = e.pos       # упёрся: послушает отсюда
				if fmod(j["t"], 0.16) < dt:
					g.fx.puff(e.pos, Vector2.ZERO, 0.4, Color(g.fx._dusty(g, e.pos), 0.5), false)
				if fmod(j["t"], 0.5) < dt:
					g._sfx("dig", e.pos, 2.0)
			if j["t"] > 0.9 and e.pos.distance_to(h.pos) < 44.0 and float(j.get("quiet", 0.0)) < 1.0:
				F._to(e, "quake")
				j["spot"] = e.pos
				g._sfx("golem_stir", e.pos)
			elif float(j.get("quiet", 0.0)) > 2.4 and way.length() <= 14.0:
				# затих — и гуль вылез послушать: вот тут он открыт
				F._to(e, "lost")
				g._sfx("dig", e.pos, 4.0)
				g.fx.fall_in(g, e.pos)
				g._float("Где шаги?..", e.pos + Vector2(-50, -120), Color("d8f0a0"))
		"quake":
			if fmod(j["t"], 0.08) < dt:
				g.fx.puff(e.pos + Vector2(g.fx.r(-40, 40), g.fx.r(-22, 22)), Vector2(0, -20), 0.4, Color(g.fx._dusty(g, e.pos), 0.6), false)
			if j["t"] > 0.7:
				F._to(e, "rise")
				g._sfx("slam", e.pos, -6.0)
				g.fx.fall_in(g, e.pos)
				g.shake = maxf(g.shake, 0.3)
				_hurt(g, e, 66.0, e.pos)
				j["left"] = 2 + int(int(j["lv"]) >= 7)
		"rise":
			if j["t"] > 0.4:
				F._to(e, "walk")
		"walk":
			F._walk(g, e, to.normalized() * (125.0 if not j.get("blind", false) else 60.0), dt, true)
			if to.length() < 66.0 and not j.get("blind", false):
				j["dir"] = to.normalized()
				F._to(e, "wind")
			elif j["t"] > 5.0:
				_dive(g, e)
		"wind":
			if j["t"] > 0.42:
				F._to(e, "cut")
				g._sfx("claws", e.pos)
				g.fx.smear.swing(g, e, "bones", 82.0, (j["dir"] as Vector2).angle(), 2.0, 1.0 if j["dir"].x >= 0.0 else -1.0)
		"cut":
			if to.length() < 82.0 and absf(angle_difference(to.angle(), (j["dir"] as Vector2).angle())) < 1.0:
				F._bite(g, e, e.pos)
			if j["t"] > 0.14:
				j["left"] = int(j["left"]) - 1
				F._to(e, "rest")
		"rest":
			if j["t"] > 0.75:
				if int(j["left"]) <= 0:
					_dive(g, e)
				else:
					F._to(e, "walk")
		"lost":
			e.face += sin(g.time * 3.0) * dt * 2.0
			if j["t"] > 2.0:
				_dive(g, e)
		"sink":
			if j["t"] > 0.45:
				F._to(e, "under")
				j["spot"] = e.pos
				j["quiet"] = 0.0
		_:
			F._to(e, "walk")


static func _dive(g, e) -> void:
	g.deep.Foes._to(e, "sink")
	g._sfx("dig", e.pos, 4.0)
	g.fx.ring_dust(e.pos, 7, 100.0, g.fx._dusty(g, e.pos))


# ---------- барабанщик ----------

static func _drummer(g, e, dt: float, to: Vector2) -> void:
	var F = g.deep.Foes
	var j: Dictionary = e.job
	match j["step"]:
		"walk":
			var v: Vector2 = to.normalized().orthogonal() * float(j["side"]) * 45.0
			if to.length() > 330.0:
				v += to.normalized() * 70.0
			elif to.length() < 240.0:
				v -= to.normalized() * 100.0
			if F._walk(g, e, v, dt, true) < 0.2:
				j["side"] = -float(j["side"])
			if j["t"] > 2.4:
				F._to(e, "beat")
		"beat":
			if not j["hit"] and j["t"] > 0.75:
				j["hit"] = true
				_drum(g, e)
			if j["t"] > 1.3:
				F._to(e, "walk")
		_:
			F._to(e, "walk")


static func _drum(g, e) -> void:
	g._sfx("drum", e.pos)
	g.fx.ring(e.pos + Vector2(0, -30), 14.0, 230.0, Color("ff9a6a"), 0.45, 6.0)
	g.shake = maxf(g.shake, 0.12)
	var woke := false
	for o in g.enemies:
		if o == e or o.dead or not o.job.has("brain") or o.job.get("tame", false) or not o.job.has("step"):
			continue
		if o.job["step"] == "bones":
			o.job["t"] = 99.0             # встаёт сейчас же (deep_foes.gd)
			woke = true
		o.job["haste"] = 2.6
	if woke:
		_hint(g, "drummer", "Барабан поднимает павших. Сначала бей барабанщика!")
	if e.pos.distance_to(g.hero.pos) < 92.0 and not g._rolled_away() and not g.hero.dead:
		g.hero.kb = (g.hero.pos - e.pos).normalized() * 460.0        # вплотную гул сбивает с ног, но не ранит


# ---------- паук ----------

static func _spider(g, e, dt: float, to: Vector2) -> void:
	var F = g.deep.Foes
	var j: Dictionary = e.job
	match j["step"]:
		"walk":
			if j.get("blind", false):
				F._walk(g, e, to.normalized() * 80.0, dt, true)
				return
			var v: Vector2 = to.normalized().orthogonal() * float(j["side"]) * 80.0
			if to.length() > 290.0:
				v += to.normalized() * 110.0
			elif to.length() < 200.0:
				v -= to.normalized() * 95.0
			if F._walk(g, e, v, dt) < 0.3:
				j["side"] = -float(j["side"])
			if j["t"] > 0.35 and caught(g.hero.pos) and to.length() < 430.0 and g._los(e.pos, e.pos + to):
				F._to(e, "aim")
				j["to"] = g.hero.pos
				g._sfx("bone_draw", e.pos, 3.0)
			elif to.length() < 74.0 and j["t"] > 0.5:
				j["dir"] = to.normalized()
				F._to(e, "wind")
			elif j["t"] > 1.8 and to.length() < 470.0 and g._los(e.pos, e.pos + to):
				# бросает туда, куда вор бежит
				var ahead: Vector2 = g.hero.pos + (g.hero.step_dir.normalized() * 70.0 if g.hero.moving else Vector2.ZERO)
				j["to"] = ahead if g._los(e.pos, ahead) and not g._blocked(ahead, 10.0) else g.hero.pos
				F._to(e, "spit")
		"spit":
			if j["t"] > 0.5:
				_throw(g, e)
				F._to(e, "walk")
				j["t"] = 0.0 if webs.filter(func(w): return not w.has("old")).size() < 3 else -1.2
		"aim":
			if j["t"] < 0.4:
				j["to"] = g.hero.pos
			e.face = (j["to"] - e.pos).angle()
			if j["t"] > 0.65:
				j["from"] = e.pos
				F._to(e, "pounce")
				g._sfx("leap", e.pos, -6.0)
		"pounce":
			var u := clampf(j["t"] / 0.34, 0.0, 1.0)
			var next: Vector2 = (j["from"] as Vector2).lerp(j["to"], u)
			e.pos = g._slide(e.pos, next - e.pos, 13.0)
			e.kb = Vector2.ZERO
			j["z"] = sin(u * PI) * 70.0
			if u >= 1.0:
				j["z"] = 0.0
				g.fx.ring_dust(e.pos, 7, 120.0, g.fx._dusty(g, e.pos))
				g._sfx("body", e.pos, 2.0)
				_hurt(g, e, 58.0, e.pos)
				_tear(g, e.pos)
				F._to(e, "rest")
		"wind":
			if j["t"] > 0.4:
				F._to(e, "cut")
				g._sfx("claws", e.pos)
		"cut":
			if to.length() < 80.0 and absf(angle_difference(to.angle(), (j["dir"] as Vector2).angle())) < 0.9:
				F._bite(g, e, e.pos)
			if j["t"] > 0.14:
				F._to(e, "rest")
		"rest":
			if j["t"] > 1.0:
				F._to(e, "walk")
		_:
			F._to(e, "walk")


static func _throw(g, e) -> void:
	web(g, e.job["to"])


# старая паутина: висит тут давно и сама не пропадёт
static func lay(at: Vector2) -> void:
	webs.append({"pos": at, "t": 9999.0, "burn": -1.0, "born": 1.0, "old": true})


static func web(g, at: Vector2) -> void:
	var fresh := webs.filter(func(w): return not w.has("old"))
	if fresh.size() >= WEBS:
		webs.erase(fresh[0])
	webs.append({"pos": at, "t": 11.0, "burn": -1.0, "born": 0.0})
	g._sfx("web", at)
	g.fx.ring_dust(at, 5, 90.0, Color(0.92, 0.92, 1.0, 0.6))


static func caught(at: Vector2) -> bool:
	for w in webs:
		if w["burn"] < 0.0 and _inside(w, at):
			return true
	return false


static func _inside(w: Dictionary, at: Vector2) -> bool:
	var d: Vector2 = at - w["pos"]
	return Vector2(d.x, d.y * 1.5).length() < WEB


static func _tear(g, at: Vector2) -> void:
	for w in webs:
		if w["burn"] < 0.0 and _inside(w, at):
			w["t"] = 0.0
			g.fx.ring_dust(w["pos"], 6, 100.0, Color(0.92, 0.92, 1.0, 0.55))


# паутина держит за ноги; кувырок рвёт её, огонь сжигает
static func pace(g) -> float:
	return 0.32 if g.lvl.key == "deep" and not webs.is_empty() and caught(g.hero.pos) else 1.0


static func update(g, dt: float) -> void:
	if webs.is_empty():
		return
	var h = g.hero
	var on := caught(h.pos)
	if on and h.roll_t > 0.0:
		_tear(g, h.pos)
		g._sfx("web", h.pos, -4.0)
	elif on:
		_hint(g, "web", "Паутина! Кувыркнись, чтобы вырваться, или сожги её факелом.")
	for w in webs:
		w["t"] -= dt
		w["born"] += dt
		if w["burn"] < 0.0:
			var fire: bool = g.torch.lit(h) and h.pos.distance_to(w["pos"]) < WEB + 14.0
			fire = fire or g.props.any(func(p): return p["name"] == "torch_low" and p["pos"].distance_to(w["pos"]) < WEB)
			fire = fire or g.deep.fires.any(func(f): return f["pos"].distance_to(w["pos"]) < WEB)
			if fire:
				w["burn"] = 0.5
				g._sfx("fire_hit", w["pos"], -4.0)
				g.fx.embers(w["pos"], 16, Color("ffb040"), 120.0, 0.7, 70.0)
		else:
			w["burn"] = maxf(0.0, w["burn"] - dt)
	webs = webs.filter(func(w): return w["t"] > 0.0 and w["burn"] != 0.0)


# ---------- аджина ----------

static func watched(g, e) -> bool:
	var h = g.hero
	var d: Vector2 = e.pos - h.pos
	return d.length() < 640.0 and absf(angle_difference(h.face, d.angle())) < 0.95 and g._los(h.pos, e.pos)


# огонь плавит камень: с факелом в руке её можно бить и в лицо
static func melts(g, e) -> bool:
	return g.torch.lit(g.hero) and e.pos.distance_to(g.hero.pos) < 150.0


static func _ajina(g, e, dt: float, to: Vector2) -> void:
	var F = g.deep.Foes
	var j: Dictionary = e.job
	var to_hero: Vector2 = g.hero.pos - e.pos
	match j["step"]:
		"walk", "stand", "run":
			var seen := watched(g, e)
			if seen:
				if j["step"] != "stand":
					F._to(e, "stand")
					_hint(g, "ajina", "Аджина: пока смотришь на неё, она камень. Не поворачивайся спиной!")
				e.moving = false
				return
			if j["step"] != "run":
				F._to(e, "run")
				g._sfx("jinn_draw", e.pos, -6.0)
			e.face = to_hero.angle()
			F._walk(g, e, to_hero.normalized() * minf(330.0, 235.0 + 9.0 * float(j["lv"])), dt, true)
			if to_hero.length() < 62.0:
				j["dir"] = to_hero.normalized()
				F._to(e, "strike")
				g._sfx("jinn_draw", e.pos, 4.0)
		"strike":
			if j["t"] > 0.55 and not j.get("done", false):
				j["done"] = true
				g._sfx("claws", e.pos)
				g.fx.smear.swing(g, e, "bones", 88.0, (j["dir"] as Vector2).angle(), 1.9, 1.0)
			if j["t"] > 0.55 and to_hero.length() < 88.0 and absf(angle_difference(to_hero.angle(), (j["dir"] as Vector2).angle())) < 1.0:
				F._bite(g, e, e.pos)
			if j["t"] > 0.72:
				j["done"] = false
				F._to(e, "rest")
		"rest":
			if j["t"] > 1.3:
				_blink(g, e)
		_:
			F._to(e, "stand")


# отступила в темноту: встанет поодаль, лучше за спиной
static func _blink(g, e) -> void:
	g.fx.smoke(e.pos + Vector2(0, -40), 9, Color(0.62, 0.42, 0.86, 0.75), 18.0, 60.0)
	g._sfx("jug_in", e.pos, -6.0)
	var back: float = g.hero.face + PI
	for k in 12:
		var a := back + (k / 2 + k % 2) * (0.35 if k % 2 else -0.35)
		var at: Vector2 = g.hero.pos + Vector2.from_angle(a) * (270.0 - 10.0 * k)
		if not g._blocked(at, 14.0) and g._prop_pen(at, 14.0) <= 0.0 and g._los(g.hero.pos, at):
			e.pos = at
			break
	e.kb = Vector2.ZERO
	g.deep.Foes._to(e, "stand")
	g.fx.smoke(e.pos + Vector2(0, -40), 7, Color(0.62, 0.42, 0.86, 0.6), 14.0, 40.0)


# ---------- сундук-оборотень ----------

static func _mimic(g, e, dt: float, to: Vector2) -> void:
	var F = g.deep.Foes
	var j: Dictionary = e.job
	match j["step"]:
		"walk":
			# скачет: в воздухе движется, на полу приседает
			var u := fmod(j["t"], 0.62) / 0.62
			j["z"] = sin(clampf((u - 0.3) / 0.7, 0.0, 1.0) * PI) * 30.0
			if u > 0.3:
				F._walk(g, e, to.normalized() * 215.0, dt, true)
			elif u < 0.05 and j["t"] > 0.3:
				g._sfx("crate", e.pos, -8.0)
			if to.length() < 78.0 and u < 0.3 and j["t"] > 0.3:
				j["dir"] = to.normalized()
				j["z"] = 0.0
				F._to(e, "wind")
		"wind":
			if j["t"] > 0.55:
				F._to(e, "cut")
				g._sfx("claws", e.pos, 2.0)
				g._sfx("chest", e.pos, -4.0)
		"cut":
			if to.length() < 92.0 and absf(angle_difference(to.angle(), (j["dir"] as Vector2).angle())) < 1.0:
				F._bite(g, e, e.pos)
			if j["t"] > 0.16:
				F._to(e, "rest")
		"rest":
			if j["t"] > 0.9:
				F._to(e, "walk")
		_:
			F._to(e, "walk")


# ---------- удары по ним ----------

# вернёт «да», если удар не прошёл
static func ward(g, e) -> bool:
	var j: Dictionary = e.job
	match j["kind"]:
		"beetle":
			if j["step"] == "flip":
				e.hp -= 1
				return false
			if g.fx.by == "blunt" and j["step"] in ["walk", "curl"]:
				g.deep.Foes._to(e, "flip")          # молот и булава переворачивают
				g._sfx("golem_crack", e.pos)
				g._float("Брык!", e.pos + Vector2(-24, -80), Color("ffe08a"))
				return false
			_clang(g, e, "Панцирь!")
			_hint(g, "beetle", "Панцирь не взять. Дай жуку укатиться: он упадёт на спину.")
			return true
		"ghoul":
			if j["step"] in ["under", "quake", "sink"]:
				return true
			if j["step"] == "lost":
				e.hp -= 1
		"spider":
			if j["step"] == "pounce":
				return true
		"ajina":
			if j["step"] == "stand" and not melts(g, e):
				_clang(g, e, "Камень!")
				return true
	return false


static func _clang(g, e, word: String) -> void:
	e.flash = 0.08
	g._sfx("block", e.pos)
	g.juice.sparks(e.pos + Vector2(0, -36), randf() * TAU, 6, Color("cfe8ff"), 0.8)
	if float(e.job.get("clang", -9.0)) < g.time - 0.8:
		e.job["clang"] = g.time
		g._float(word, e.pos + Vector2(-34, TOP[e.job["kind"]]), Color("cfe8ff"))


static func open(g, e) -> bool:
	var step: String = e.job["step"]
	match e.job["kind"]:
		"bat": return step == "wind"
		"beetle": return step == "flip"
		"ghoul": return step in ["rest", "lost"]
		"drummer": return true
		"spider", "mimic": return step == "rest"
		"ajina": return step in ["strike", "rest"] or melts(g, e)
	return false


static func perish(g, e) -> void:
	var at: Vector2 = e.pos
	match e.job["kind"]:
		"bat":
			g.fx.smoke(at + Vector2(0, -30), 4, Color(0.42, 0.30, 0.36, 0.8), 10.0, 30.0)
			g._sfx("squeak", at)
		"beetle":
			g.fx.stones(at, 9, Color(0.36, 0.86, 0.80), 0.8, Vector2.ZERO, 4.0)
			g._sfx("golem_crack", at)
		"ghoul":
			g.fx.fall_in(g, at)
			g.fx.smoke(at + Vector2(0, -30), 7, Color(0.44, 0.52, 0.34, 0.8), 18.0, 50.0)
			g._sfx("dev_hurt", at, -4.0)
		"drummer":
			g.fx.bones_fall(at, Vector2.ZERO, 11)
			g._sfx("bone_fall", at)
			for o in g.enemies:
				o.job.erase("haste")
		"spider":
			g.fx.smoke(at + Vector2(0, -24), 8, Color(0.44, 0.30, 0.38, 0.85), 24.0, 40.0)
			g.fx.embers(at + Vector2(0, -24), 10, Color("ffb03a"), 140.0, 0.6, 30.0)
			g._sfx("squeak", at, 4.0)
		"ajina":
			g.fx.smoke(at + Vector2(0, -50), 14, Color(0.62, 0.42, 0.86, 0.8), 22.0, 110.0)
			g.fx.embers(at + Vector2(0, -50), 18, Color("f07aff"), 200.0, 0.9, 60.0)
			g._sfx("jinn_gone", at)
		"mimic":
			g._sfx("smash", at)
			g.fx.stones(at, 8, Color(0.75, 0.48, 0.30), 0.8, Vector2.ZERO, 4.0)
			var box: Dictionary = g._prop("mimic", at.x / TS - g.build_off.x, at.y / TS - g.build_off.y, [], false, "deco")
			box["draw"] = func(c, q): Pix.spr(c, "mimic", q["pos"], 3, 5, false, Color(0.8, 0.78, 0.8))
			box["spill"] = 2
			box["sort"] = "mimic"
			g.Spoils.burst(g, box)


# у друга по сети: шаг сменился, а паутину бросил не его паук
static func echo(g, e, was: String, now: String) -> void:
	var kind: String = e.job["kind"]
	if kind == "spider" and was == "spit" and now == "walk" and e.job.has("to"):
		_throw(g, e)
	elif kind == "drummer" and now == "beat":
		g._sfx("drum", e.pos)
	elif kind == "ghoul" and now == "rise":
		g.fx.fall_in(g, e.pos)
		g._sfx("slam", e.pos, -6.0)


# ---------- рисование ----------

static func draw_webs(g, c: CanvasItem) -> void:
	for w in webs:
		var k := clampf(float(w["born"]) / 0.22, 0.1, 1.0)
		var a := clampf(float(w["t"]) / 1.5, 0.0, 1.0) * 0.85
		var col := Color(0.93, 0.93, 1.0, a) if w["burn"] < 0.0 else Color(1.0, 0.62, 0.22, float(w["burn"]) * 2.0)
		c.draw_set_transform(w["pos"], 0.0, Vector2(k, k * 0.67))
		c.draw_circle(Vector2.ZERO, WEB, Color(col, a * 0.14))
		var seed: float = w["pos"].x
		for i in 9:
			c.draw_line(Vector2.ZERO, _knot(i, 1.0, seed), Color(col, col.a * 0.9), 2.0)
		for q: float in [0.28, 0.52, 0.76, 0.97]:
			for i in 9:
				var p := _knot(i, q, seed)
				var n := _knot(i + 1, q, seed)
				var mid := (p + n) * 0.5 * 0.86
				c.draw_line(p, mid, col, 2.0)
				c.draw_line(mid, n, col, 2.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _knot(i: int, q: float, seed: float) -> Vector2:
	i = i % 9
	return Vector2.from_angle(i * TAU / 9.0 + 0.16 * sin(i * 5.0 + seed)) * WEB * q * (0.9 + 0.12 * sin(i * 3.0 + seed * 1.7))


static func low(g, e) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	var red := Color(1.0, 0.22, 0.12, 0.42)
	match j["kind"]:
		"bat":
			if j["step"] == "wind":
				_lane(c, e.pos, j["dir"], 15.0, 270.0 * clampf(j["t"] / 0.4, 0.2, 1.0))
		"beetle":
			if j["step"] == "curl":
				_lane(c, e.pos, j["dir"], 24.0, 430.0 * clampf(j["t"] / 0.6, 0.15, 1.0))
		"ghoul":
			if j["step"] == "quake":
				c.draw_circle(e.pos, 66.0, Color(1.0, 0.24, 0.14, 0.26))
				c.draw_circle(e.pos, 66.0 * clampf(j["t"] / 0.7, 0.0, 1.0), red)
				c.draw_arc(e.pos, 66.0, 0.0, TAU, 36, Color("ff8a5a"), 4.0)
			elif j["step"] == "wind":
				_fan(c, e.pos, j["dir"], 82.0, j["t"] / 0.38)
		"spider":
			if j["step"] == "aim" or j["step"] == "pounce":
				c.draw_circle(j["to"], 58.0, red)
				c.draw_arc(j["to"], 58.0, 0.0, TAU, 32, Color("ff8a5a"), 4.0)
			elif j["step"] == "spit":
				c.draw_circle(j["to"], WEB * clampf(j["t"] / 0.5, 0.1, 1.0), Color(0.9, 0.9, 1.0, 0.20))
				c.draw_arc(j["to"], WEB, 0.0, TAU, 32, Color(0.95, 0.95, 1.0, 0.7), 3.0)
			elif j["step"] == "wind":
				_fan(c, e.pos, j["dir"], 80.0, j["t"] / 0.36)
		"ajina":
			if j["step"] == "strike" and j["t"] < 0.55:
				_fan(c, e.pos, j["dir"], 88.0, j["t"] / 0.5)
		"mimic":
			if j["step"] == "wind":
				_fan(c, e.pos, j["dir"], 92.0, j["t"] / 0.5)


static func _fan(c: CanvasItem, at: Vector2, d: Vector2, r: float, k: float) -> void:
	var pts := PackedVector2Array([at])
	for q in 9:
		pts.append(at + Vector2.from_angle(d.angle() - 0.95 + q * 1.9 / 8.0) * r * clampf(k, 0.3, 1.0))
	c.draw_colored_polygon(pts, Color(1.0, 0.22, 0.12, 0.42))


static func _lane(c: CanvasItem, at: Vector2, d: Vector2, w: float, far: float) -> void:
	var n := d.orthogonal() * w
	var end := at + d * far
	c.draw_colored_polygon(PackedVector2Array([at + n, at - n, end - n, end + n]), Color(1.0, 0.22, 0.12, 0.34))
	c.draw_line(at + n, end + n, Color("ff8a5a"), 3.0)
	c.draw_line(at - n, end - n, Color("ff8a5a"), 3.0)


static func draw(g, e, at: Vector2, tint: Color) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	var step: String = j["step"]
	var look := Vector2.from_angle(e.face)
	var run := int(e.t * 12.0)
	match j["kind"]:
		"bat":
			Pix.shadow(c, e.pos + Vector2(0, -2), 12.0, 0.32)
			# сбоку крылья сливаются в черту: сбоку же показываем вполоборота
			if absf(look.x) > 0.85:
				look = Vector2(signf(look.x), 0.75 if look.y >= -0.2 else -0.75)
			var bob := Vector2(0, sin(g.time * 6.0 + e.t) * 5.0)
			if step == "wind":
				bob = Vector2(roundf(sin(g.time * 60.0) * 2.0), -10.0)
			elif step == "swoop":
				bob = Vector2(0, 14.0 * sin(clampf(j["t"] / 0.6, 0.0, 1.0) * PI))
			Mob.draw(c, "bat", "swoop" if step == "swoop" else "fly", int(e.t * (16.0 if step != "wind" else 24.0)), at + bob, look, tint)
		"beetle":
			Pix.shadow(c, e.pos + Vector2(0, -3), 24.0, 0.45)
			match step:
				"curl": Mob.draw(c, "beetle", "curl", int(j["t"] / 0.16), at + Vector2(roundf(sin(g.time * 50.0) * 1.5) if j["t"] > 0.4 else 0.0, 0), look, tint, false)
				"roll": Mob.draw(c, "beetle", "roll", int(j["t"] * 22.0), at + Vector2(0, -absf(sin(j["t"] * 14.0)) * 5.0), look, tint)
				"flip": Mob.draw(c, "beetle", "flip", int(j["t"] * 11.0), at + Vector2(roundf(sin(g.time * 40.0) * 2.0) if j["t"] > 2.2 else 0.0, 0), look, tint)
				_: Mob.draw(c, "beetle", "walk", run if e.moving else 0, at, look, tint)
		"ghoul":
			if step in ["under", "quake"]:
				_mound(g, c, e)
			elif step == "sink" or step == "rise":
				var n := int(j["t"] / 0.4 * 6.0) if step == "rise" else 6 - int(j["t"] / 0.45 * 6.99)
				Mob.draw(c, "ghoul", "rise", n, at, look, tint, false)
			else:
				Pix.shadow(c, e.pos + Vector2(0, -2), 20.0, 0.42)
				if step == "wind": Mob.draw(c, "ghoul", "claw", int(j["t"] / 0.42 * 3.99), at, look, tint, false)
				elif step == "cut": Mob.draw(c, "ghoul", "claw", 4 + int(j["t"] / 0.07), at, look, tint, false)
				elif step == "rest" and j["t"] < 0.3: Mob.draw(c, "ghoul", "claw", 6 + int(j["t"] / 0.15), at, look, tint, false)
				else: Mob.draw(c, "ghoul", "walk" if e.moving else "idle", run if e.moving else int(e.t * 7.0), at, look, tint)
		"drummer":
			Pix.shadow(c, e.pos + Vector2(0, -2), 18.0, 0.4)
			if step == "beat": Mob.draw(c, "drummer", "beat", int(j["t"] / 1.3 * 16.0), at, look, tint)
			else: Mob.draw(c, "drummer", "walk" if e.moving else "idle", int(e.t * (15.0 if e.moving else 8.0)), at, look, tint)
		"spider":
			var z: float = float(j.get("z", 0.0)) if step == "pounce" else 0.0
			var fall := maxf(0.0, 0.42 - float(j.get("life", 1.0))) * 1100.0       # спускается с потолка на нити
			Pix.shadow(c, e.pos + Vector2(0, -3), 34.0 * (1.0 - minf(z + fall, 300.0) / 500.0), 0.45)
			if fall > 0.0:
				c.draw_line(at + Vector2(0, -fall - 400.0), at + Vector2(0, -fall - 40.0), Color(0.95, 0.95, 1.0, 0.7), 2.0)
			at.y -= z + fall
			match step:
				"spit": Mob.draw(c, "spider", "spit", int(j["t"] / 0.5 * 4.99), at, look, tint, false)
				"aim": Mob.draw(c, "spider", "leap", 0, at + Vector2(roundf(sin(g.time * 50.0) * 2.0), 4), look, tint, false)
				"pounce": Mob.draw(c, "spider", "leap", 1 + int(j["t"] * 12.0), at, look, tint, false)
				"wind": Mob.draw(c, "spider", "spit", 1 + int(j["t"] / 0.4 * 1.99), at - look * 6.0, look, tint, false)
				"cut": Mob.draw(c, "spider", "leap", 2, at + look * 14.0, look, tint, false)
				_: Mob.draw(c, "spider", "walk" if e.moving and step == "walk" else "idle", int(e.t * (16.0 if step == "walk" and e.moving else 6.0)), at, look, tint)
		"ajina":
			Pix.shadow(c, e.pos + Vector2(0, -2), 18.0, 0.4)
			var dim := tint
			if step in ["stand", "walk"]:
				if melts(g, e):
					Mob.draw(c, "ajina", "melt", int(e.t * 9.0), at + Vector2(roundf(sin(g.time * 40.0)), 0), look, tint * Color(1.25, 1.0, 1.05))
					return
				var v := 1.0 if e.flash > 0.0 else 0.72
				dim = Color(v * 0.94, v, v * 0.98)            # окаменела: краски ушли
				Mob.draw(c, "ajina", "stand", 0, at, look, dim)
			elif step == "strike": Mob.draw(c, "ajina", "strike", int(j["t"] / 0.72 * 7.99), at, look, tint, false)
			elif step == "rest": Mob.draw(c, "ajina", "melt", int(e.t * 7.0), at, look, tint)
			else: Mob.draw(c, "ajina", "run", int(e.t * 14.0), at, look, tint)


		"mimic":
			var up: float = float(j.get("z", 0.0)) if step == "walk" else 0.0
			Pix.shadow(c, e.pos + Vector2(0, -3), 26.0 * (1.0 - up / 90.0), 0.45)
			var f := 4 if step in ["wind", "walk"] and up > 12.0 else (3 if step == "wind" and int(j["t"] * 12.0) % 2 else 2)
			if step == "wind" and j["t"] > 0.3: f = 4
			elif step == "cut": f = 2
			elif step == "rest": f = 2 + int(j["t"] * 5.0) % 2
			var lean: Vector2 = (j["dir"] as Vector2) * (18.0 if step == "cut" else (-7.0 if step == "wind" else 0.0))
			Pix.spr(c, "mimic", at + lean + Vector2(roundf(sin(g.time * 50.0) * 2.0) if step == "wind" else 0.0, -up), 3, f, false, tint)


# бугор, что ползёт под полом
static func _mound(g, c: CanvasItem, e) -> void:
	var col: Color = g.fx._dusty(g, e.pos)
	var hop: float = sin(g.time * 14.0) * 2.0 if e.moving or e.job["step"] == "quake" else 0.0
	c.draw_set_transform(e.pos + Vector2(0, -2), 0.0, Vector2(1.0, 0.55))
	c.draw_circle(Vector2.ZERO, 32.0, Color(0.05, 0.03, 0.08, 0.45))
	c.draw_circle(Vector2(0, -9 - hop), 25.0, Color(col.darkened(0.42), 1.0))
	c.draw_circle(Vector2(-5, -17 - hop), 17.0, Color(col.darkened(0.24), 1.0))
	c.draw_circle(Vector2(-7, -23 - hop), 9.0, Color(col.darkened(0.08), 1.0))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k in 6:
		var a := k * TAU / 6.0 + 0.4
		c.draw_rect(Rect2(e.pos + Vector2(cos(a) * 27.0, sin(a) * 13.0 - 6.0 - (hop if k % 2 else -hop)), Vector2(9, 7)), Color(col.darkened(0.3 - 0.06 * k), 1.0))


# свой отсвет: глаза в темноте видно раньше, чем самого
static func light(e) -> Array:
	match e.job["kind"]:
		"bat": return [e.pos + Vector2(0, -34), 46.0, 0.5, Color(1.0, 0.8, 0.4)]
		"ghoul": return [e.pos + Vector2(0, -44), 80.0, 0.75, Color(0.82, 1.0, 0.5)] if not e.job["step"] in ["under", "quake"] else [e.pos, 60.0, 0.4, Color(0.9, 0.9, 0.8)]
		"drummer": return [e.pos + Vector2(0, -36), 90.0, 0.85, Color(0.5, 0.95, 0.9)]
		"spider": return [e.pos + Vector2(0, -24), 84.0, 0.7, Color(1.0, 0.76, 0.42)]
		"ajina": return [e.pos + Vector2(0, -44), 90.0, 0.7, Color(0.86, 0.62, 1.0)]
		"mimic": return [e.pos + Vector2(0, -30), 90.0, 0.7, Color(1.0, 0.86, 0.5)]
	return [e.pos + Vector2(0, -20), 70.0, 0.6, Color(0.6, 0.95, 0.9)]
