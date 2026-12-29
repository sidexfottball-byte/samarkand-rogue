extends RefCounted
# Чистота вора. Считаются дни после бани: неделю всё хорошо, потом от него пахнет. Полоски нет: видно по мухам и по людям.
# Пахнет: прохожие морщатся и отходят, торговцы дороже, питомцы упираются, чудища злее и бьют больнее.
# Свежий после бани: торговцы уступают, к карману легче подойти. Чудищам чистота безразлична. Сама баня в bath.gd.
const RIPE := 7            # игровых дней до запаха
const RANK := 10           # и до тяжёлого запаха
const FRESH := 1           # столько дней вор свежий
const NEAR := 96.0         # с такого места чуют
const DEAR := 1.15
const CHEAP := 0.9
const FURY := 1.15         # чудища рядом с пахнущим вором живее
const BEASTS := ["bones", "spark", "calf", "dev", "marid", "golem", "bat", "beetle", "ghoul", "drummer", "spider", "ajina", "ajdaha", "knight"]
const PHEW := ["Фу!", "Ну и запах!", "Чем это пахнет?", "Отойди, а?", "В баню бы тебе!"]
const SNIFF := ["Плачу мухам за прилавок?", "Бери и иди, дышать нечем!", "Баня за углом, брат."]

static var last := 0           # день последнего мытья
static var soaped := false     # мылся хоть раз: свежесть бывает только после бани
static var told := 0           # о чём уже сказано: 1 пахнет, 2 сильно пахнет
static var word_t := 0.0
static var blows := 0


static func data() -> Dictionary:
	return {"last": last, "soaped": soaped, "told": told}


# старое сохранение: вор мылся на днях
static func restore(g, d) -> void:
	last = g.day_n - FRESH - 1
	soaped = false
	told = 0
	blows = 0
	word_t = 0.0
	if d is Dictionary and d.has("last"):
		last = mini(int(d["last"]), g.day_n + 4)
		soaped = bool(d.get("soaped", false))
		told = clampi(int(d.get("told", 0)), 0, 2)


static func age(g) -> int:
	return maxi(0, g.day_n - last)


# 0 — чисто, 1 — пахнет, 2 — сильно пахнет
static func smell(g) -> int:
	var n := age(g)
	return 0 if n < RIPE else (1 if n < RANK else 2)


static func fresh(g) -> bool:
	return soaped and age(g) <= FRESH


static func clean(g) -> void:
	last = g.day_n + (2 * g.Yard.Burrow.Grow.plus("bath") if g.mode == "lair" else 0)      # ванную улучшили
	soaped = true
	told = 0


static func price(g) -> float:
	return DEAR if smell(g) > 0 else (CHEAP if fresh(g) else 1.0)


# ширина удачной полоски у чужого кармана
static func pocket(g) -> float:
	return 0.8 if smell(g) > 0 else (1.2 if fresh(g) else 1.0)


# ---------- люди ----------

static func tick(g, dt: float) -> void:
	word_t = maxf(0.0, word_t - dt)
	var now := smell(g)
	if now == 0 or g.hero.dead or g.hero.hide != null:
		return
	if told < now and g.lvl.key != "school" and g.mode == "play" and not g.wanted:
		told = now
		g._say("Мухи так и вьются. Пора в баню: ищи дверь, откуда идёт пар." if now == 1 else "Запах на всю улицу: люди шарахаются. В баню!", 5.0)
	var h = g.hero
	for e in g.enemies:
		if e.dead or e.gone or not e.type in ["citizen", "merchant"] or e.state == "flee" or e.stun > 0.0:
			continue
		if h.pick != null and h.pick.get("who") == e:
			continue
		var from: Vector2 = e.pos - h.pos
		var d := from.length()
		if d > NEAR + 30.0 * (now - 1) or d < 1.0 or e.job.get("step", "stand") in ["sleep", "panic", "sneak"]:
			continue
		if g.time > e.job.get("phew", -99.0) + 14.0 and word_t <= 0.0 and g._los(e.pos, h.pos):
			e.job["phew"] = g.time
			word_t = 2.2
			var list := SNIFF if e.type == "merchant" else PHEW
			g._float(list[randi() % list.size()], e.pos + Vector2(-46, -112), Color("c8d88a"))
			e.jump = maxf(e.jump, 0.25)
		if e.type == "merchant" or e.job.has("seat") or e == g.bahshi:
			continue
		# отворачивается и отходит
		var away := from / d
		e.face = away.angle()
		var was: Vector2 = e.pos
		e.pos = g._slide(e.pos, away * (88.0 if now == 2 else 66.0) * dt, 13.0)
		if e.pos.distance_to(was) > 0.2:
			e.moving = true
			e.step_dir = away
			e.gait += e.pos.distance_to(was) / 8.0


# ---------- питомцы ----------

static func gap(g) -> float:
	return 44.0 * smell(g)


# упирается: сел и не идёт. Чужой, которого уводят, может и вырваться. true — стоит
static func balk(g, a: Dictionary, dt: float) -> bool:
	if smell(g) == 0:
		a.erase("balk")
		return false
	if not a.has("balk"):
		a["balk"] = randf_range(9.0, 16.0)
		a["huff"] = 0
	a["balk"] -= dt
	if a["balk"] > 0.0:
		return false
	if a["balk"] + dt > 0.0:
		a["huff"] += 1
		if not a.get("own", false) and a["huff"] > 1 and randf() < 0.18 * (1 + smell(g)):
			a["bolt"] = true
			return true
		g._float("Упирается: не нравится запах", a["pos"] + Vector2(-90, -70), Color("c8d88a"))
	if a["balk"] < -3.0 + (1.0 if a.get("own", false) else 0.0):
		a["balk"] = randf_range(12.0, 20.0)
		return false
	return true


# вырвавшиеся ушли к хозяевам
static func bolted(g) -> void:
	for a in g.hero.pets.filter(func(q): return q.get("bolt", false)):
		g.hero.pets.erase(a)
		g._float("Вырвался!", a["pos"] + Vector2(-34, -70), Color("ff9a7a"))
		g._say("От запаха животное вырвалось и убежало к хозяину.", 4.0)
		g._sfx("rustle", a["pos"], 0.0)


# пёс и помощники слушаются через раз
static func deaf(g) -> bool:
	if smell(g) == 0 or g.hero.pets.is_empty() or randf() > 0.2 + 0.15 * smell(g):
		return false
	g._float("Нос воротит", g.hero.pets[0]["pos"] + Vector2(-40, -66), Color("c8d88a"))
	return true


# ---------- чудища ----------

static func beast(e) -> bool:
	return e != null and str(e.job.get("kind", "")) in BEASTS


static func fury(g, e) -> float:
	return FURY if smell(g) > 0 and beast(e) and e != g.night.dev else 1.0      # дэв-погромщик занят лавкой


# лишние чудища ночью
static func lure(g) -> int:
	return smell(g)


# каждый второй удар чудища тяжелее на одно сердце
static func harder(g, from: Vector2) -> int:
	if smell(g) == 0:
		return 0
	var near = null
	for e in g.enemies:
		if not e.dead and (near == null or e.pos.distance_to(from) < near.pos.distance_to(from)):
			near = e
	if not beast(near) or near.pos.distance_to(from) > 260.0:
		return 0
	blows += 1
	return 1 if blows % 2 == 0 else 0


# ---------- вид ----------

static func draw(g, c: CanvasItem) -> void:
	var h = g.hero
	var at: Vector2 = h.pos + Vector2(0, -52)
	var n: int = smell(g) if not g.net.swapped else int(h.show.get("smell", 0))
	var t: float = g.time
	if n == 0:
		return
	# душок: бледные завитки поднимаются от плеч
	for k in 2 + n:
		var ph: float = fmod(t * 0.42 + k * 0.29, 1.0)
		var q: Vector2 = h.pos + Vector2((k - 1.0) * 13.0 - 4.0, -58.0 - ph * 44.0)
		for m in 7:
			var u := m * 3.0
			var dot: Vector2 = (q + Vector2(sin(u * 0.32 + t * 2.6 + k) * 4.5, -u)) / 1.5
			c.draw_rect(Rect2(dot.round() * 1.5, Vector2(3, 3)), Color(0.72, 0.78, 0.32, 0.36 * sin(ph * PI)))
	for k in [0, 6, 10][n]:
		var a: float = t * (2.6 + k * 0.41) + k * 2.4
		var p: Vector2 = at + Vector2(cos(a) * (17.0 + k * 1.7) + sin(t * 5.3 + k) * 4.0, sin(a * 1.37 + k) * (19.0 + k * 1.2) - 6.0)
		p = (p / 1.5).round() * 1.5
		c.draw_rect(Rect2(p, Vector2(4.5, 3)), Color(0.05, 0.05, 0.08))
		c.draw_rect(Rect2(p + Vector2(1.5, -1.5), Vector2(3, 1.5)), Color(0.16, 0.30, 0.24))
		var up := 1.5 if int(t * 22.0 + k) % 2 else 0.0
		c.draw_rect(Rect2(p + Vector2(-3, -1.5 - up), Vector2(3, 1.5)), Color(0.9, 0.95, 1.0, 0.8))
		c.draw_rect(Rect2(p + Vector2(4.5, -1.5 - up), Vector2(3, 1.5)), Color(0.9, 0.95, 1.0, 0.8))
