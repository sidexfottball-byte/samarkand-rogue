extends RefCounted
# Враги подземелья. У каждого своя повадка, и удар всегда виден заранее.
# bones — оживший воин: рассыпается и встаёт снова, если не добить кости.
# spark — малый джинн: держится вдали и бросает искры. thug — разбойник.
# shield — стражник с щитом: заблудился тут с обходом. marid — старший джинн: устав, прячется в кувшин отдохнуть.
# bat, beetle, ghoul, drummer, spider, ajina — см. depths.gd.
# golem — кирпичный голем: см. golem.gd.
# ajdaha — огненный змей без лап: см. ajdaha.gd.
# knight — четырёхрукий рыцарь: см. knight.gd.
# demon — Нигора, последняя: см. nigora.gd.
# calf и dev — дэвы: сильные, но глуповатые. Разбегаются по прямой, врезаются в стену и стоят со звёздами.
# Хозяин логова (grand, 29.12) злее того, что ходит по городу: дубина сериями и с обманкой, трещина по полу до вора,
# прыжок туда, куда вор бежит. С половины жизни звереет: зовёт мышей и телёнка, прыгает и разбегается по два раза, с потолка сыплются камни.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Smear := preload("res://smear.gd")
const Places := preload("res://places.gd")
const Mob := preload("res://mob3d.gd")
const Fool := preload("res://fool.gd")
const Golem := preload("res://golem.gd")
const Glory := preload("res://glory.gd")
const Depths := preload("res://depths.gd")
const Ajdaha := preload("res://ajdaha.gd")
const Knight := preload("res://knight.gd")
const Nigora := preload("res://nigora.gd")
static var huge := 1.0               # в ущелье дэв великан, и удары его шире (gorge.gd)


static func make(g, kind: String, at: Vector2, floor_n: int):
	if kind == "golem":
		return Golem.make(g, at, floor_n)
	if kind.begins_with("arm_"):
		return g.FoeArms.make(g, kind.trim_prefix("arm_"), at, floor_n)
	if kind == "thug":
		var t = Places.gang(g, at.x / TS, at.y / TS, [])
		if t == null:
			t = g.enemies[-1]
		t.state = "chase"
		t.alert = 1.0
		t.last_seen = g.hero.pos
		return t
	if kind == "shield":
		var t = g._enemy("shield", at.x / TS, at.y / TS, [])
		t.gang = true                # колокола внизу нет: подмогу не зовёт
		t.state = "chase"
		t.alert = 1.0
		t.last_seen = g.hero.pos
		return t
	var e = g._enemy("guard", at.x / TS, at.y / TS, [])
	e.armed = false
	e.gang = true
	e.robbed = true
	e.state = "chase"
	e.alert = 1.0
	Mob.warm(kind)
	var more := floor_n / 3
	e.hp = {"bones": 3 + more, "spark": 2 + more, "calf": 8 + 2 * more, "dev": mini(420, 130 + 40 * more), "marid": mini(420, 120 + 40 * more), "ajdaha": mini(480, 140 + 60 * more), "knight": mini(320, 100 + 20 * more), "demon": 240}.get(kind, Depths.HP.get(kind, 1) + (more if kind != "bat" else 0))
	e.job = {"kind": kind, "brain": think, "draw": draw, "low": low, "ward": ward, "end": end, "step": "walk", "t": randf() * 0.6, "full": e.hp, "lv": floor_n,
		"big": kind == "calf" or NAMES.has(kind), "boss": NAMES.has(kind), "casts": 0, "dir": Vector2.RIGHT, "raised": false, "called": false, "hit": false, "side": 1.0 if randf() < 0.5 else -1.0}
	if NAMES.has(kind):
		e.job["grand"] = true        # дэв в городе без этого: night.gd
	if kind in ["calf", "dev"]:
		e.job["fool"] = true         # глуп: см. fool.gd
	if Depths.mine(kind):
		Depths.setup(e, kind)
	if kind == "ajdaha":
		Ajdaha.setup(g, e)
	elif kind == "knight":
		Knight.setup(e)
	elif kind == "demon":
		Nigora.setup(g, e)
	return e


static func _to(e, step: String) -> void:
	e.job["step"] = step
	e.job["t"] = 0.0
	e.job["hit"] = false


# around: упёрся в столб или стену — обходит, а не толкается на месте
static func _walk(g, e, v: Vector2, dt: float, around := false) -> float:
	# не толпиться
	for o in g.enemies:
		if o != e and not o.dead:
			var d: Vector2 = e.pos - o.pos
			if d.length() < 40.0 and d.length() > 0.1:
				v += d.normalized() * 60.0
	v *= g.Oils.drag(e)
	var was: Vector2 = e.pos
	var j: Dictionary = e.job
	j["veer_t"] = float(j.get("veer_t", 0.0)) - dt
	if around and j["veer_t"] > 0.0:
		v = v.rotated(float(j["veer"]))
	var np: Vector2 = g._slide(e.pos, v * dt, 13.0)
	if around and np.distance_to(was) < v.length() * dt * 0.5:
		var way: float = -1.0 if float(j.get("veer", 1.0)) < 0.0 else 1.0
		for turn: float in [0.9 * way, -0.9 * way, 1.6 * way, -1.6 * way, 2.4 * way]:
			var q: Vector2 = g._slide(was, v.rotated(turn) * dt, 13.0)
			if q.distance_to(was) > v.length() * dt * 0.7:
				j["veer"] = turn
				j["veer_t"] = 0.55
				np = q
				break
	e.pos = np
	e.moving = true
	return e.pos.distance_to(was)


static func _bite(g, e, from: Vector2) -> void:
	if g._rolled_away() or g.hero.inv_t > 0.0 or e.job["hit"]:
		return
	e.job["hit"] = true
	if e.job.get("mercy", false) and g.hero.hp <= 1:
		g.hero.kb = (g.hero.pos - from).normalized() * 420.0      # в городе последнее сердце не отнимает
		g.hero.inv_t = 1.2
		g._float("Брысь, козявка!", e.pos + Vector2(-70, -200), Color("ffd08a"))
		return
	g._hurt_hero(harm(e), from)


# чем глубже, тем больнее: тяжёлый удар с четвёртого яруса отнимает два сердца, с десятого любой
const HEAVY := ["lift", "dash", "leap", "land", "rise", "quake", "roll", "pounce"]
static func harm(e) -> int:
	var lv := int(e.job.get("lv", 1))
	if e.job.has("knight"):
		return 2 if String(e.job["step"]).begins_with("chop") else 1
	if e.job.has("witch"):
		return 2 if e.job["step"] == "dive" else 1
	if e.job.get("grand", false) and e.job["step"] in ["leap", "land", "dash", "lunge", "sweep", "burst"]:
		return 2
	return 2 if lv >= 10 or lv >= 4 and e.job["step"] in HEAVY else 1


static func think(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	if j.has("haste"):
		j["haste"] = float(j["haste"]) - dt      # барабан торопит
		dt *= 1.45
		if j["haste"] <= 0.0:
			j.erase("haste")
	j["t"] += dt
	e.state = "chase"
	e.alert = 1.0
	if j.has("chain"):
		Ajdaha.think(g, e, dt)
		return
	if j.has("knight"):
		Knight.think(load("res://deep_foes.gd"), g, e, dt)
		return
	if j.has("witch"):
		Nigora.think(load("res://deep_foes.gd"), g, e, dt)
		return
	if g.gorge.calm() and not j["step"] in ["leap", "land"]:      # камера летит вниз: стоит и смотрит на вора
		if j["step"] != "rest":
			_to(e, "rest")
		j["t"] = minf(j["t"], 0.2)
		e.face = lerp_angle(e.face, e.pos.angle_to_point(h.pos), minf(1.0, dt * 6.0))
		return
	if j.has("fool") and Fool.step(g, e, dt):
		return
	if h.dead:
		return
	var to: Vector2 = g.torch.quarry(g, e, dt) - e.pos      # в темноте ищет там, где видел (torch.gd)
	if j["step"] in ["walk", "rest"]:
		e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 8.0))
	if Depths.mine(j["kind"]):
		Depths.think(g, e, dt, to)
		return
	match j["kind"]:
		"bones": _bones(g, e, dt, to)
		"spark": _spark(g, e, dt, to)
		"marid": _marid(g, e, dt, to)
		_: _dev(g, e, dt, to)


# ---------- повадки ----------

static func _bones(g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	match j["step"]:
		"walk":
			_walk(g, e, to.normalized() * (96.0 if not j.get("blind", false) else 58.0), dt, true)
			if to.length() < 66.0 and not j.get("blind", false):
				j["dir"] = to.normalized()
				_to(e, "wind")
		"wind":
			if j["t"] > (0.5 if not j.get("twice", false) else 0.32):
				_to(e, "cut")
				g._sfx("sw_blade", e.pos)
				g.fx.smear.swing(g, e, "bones", 88.0, (j["dir"] as Vector2).angle(), 1.9, 1.0 if j["dir"].x >= 0.0 else -1.0)
		"cut":
			if to.length() < 88.0 and absf(angle_difference(to.angle(), (j["dir"] as Vector2).angle())) < 0.95:
				_bite(g, e, e.pos)
			if j["t"] > 0.14:
				if int(j["lv"]) >= 4 and not j.get("twice", false) and to.length() < 130.0:
					j["twice"] = true            # с четвёртого яруса рубит дважды, второй раз быстрее
					j["dir"] = to.normalized()
					_to(e, "wind")
				else:
					j["twice"] = false
					_to(e, "rest")
		"rest":
			if j["t"] > 0.7:
				_to(e, "walk")
		"bones":
			if j["t"] > 4.5:
				e.hp = 2
				j["raised"] = true
				_to(e, "rest")
				g._sfx("bone_rise", e.pos)
				g.fx.bones_rise(e.pos)
				g._float("Встал!", e.pos + Vector2(-26, -90), Color("bff2ff"))


static func _spark(g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	match j["step"]:
		"walk":
			if j.get("blind", false):
				_walk(g, e, to.normalized() * 70.0, dt, true)
				return
			var v: Vector2 = to.normalized().orthogonal() * float(j["side"]) * 60.0
			if to.length() > 270.0:
				v += to.normalized() * 90.0
			elif to.length() < 180.0:
				v -= to.normalized() * 105.0
			if _walk(g, e, v, dt) < 0.2:
				j["side"] = -j["side"]
			if j["t"] > 1.9 and not j.get("blind", false) and g._los(e.pos, g.hero.pos):
				_to(e, "wind")
		"wind":
			g.fx.gather(e.pos + Vector2(0, -42), dt, false)
			if j["t"] > 0.6:
				g.fx.cast(e.pos + Vector2(0, -42), false)
				var n := 1 if j["lv"] < 3 else (3 if j["lv"] < 7 else 5)
				for k in n:
					var a := to.angle() + (k - (n - 1) * 0.5) * 0.35
					g.deep.fires.append({"pos": e.pos, "vel": Vector2.from_angle(a) * 215.0, "t": 3.0})
				g._sfx("jinn_cast", e.pos, -2.0)
				_to(e, "walk")
		_:
			_to(e, "walk")


# марид колдует по кругу: два кольца искр со сдвинутым проходом, огонь по следам, хлопок рядом с вором, живая спираль.
# С половины жизни зовёт малых джиннов и барабанщика, спираль в три рукава, хлопает дважды и гонит по залу стену огня с одним проходом.
# Отколдовал всё — прячется в кувшин, и вот тут его и бить.
const SPELLS := ["ring", "trail", "clap", "spiral"]
const WILD := ["ring", "clap", "wall", "trail", "spiral"]


static func _marid(g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	var mad := rage(e)
	var book: Array = WILD if mad else SPELLS
	_watch(g, j, dt)
	_quakes(g, j, dt)
	if mad and j["step"] in ["walk", "wind"]:
		j["t"] += dt * 0.35
	match j["step"]:
		"walk":
			if mad and not j["called"]:
				j["called"] = true
				_call(g, e)
			var v := to.normalized().orthogonal() * float(j["side"]) * (120.0 if mad else 95.0)
			if to.length() > 290.0:
				v += to.normalized() * 130.0
			elif to.length() < 190.0:
				v -= to.normalized() * 120.0
			if _walk(g, e, v, dt) < 0.2:
				j["side"] = -j["side"]
			if j["t"] > 0.9:
				if j["casts"] >= book.size():
					_to(e, "jug")
					g._sfx("jug_in", e.pos)
					g.fx.jug_in(e.pos)
					g._float("Уф, устал…", e.pos + Vector2(-50, -120), Color("bfe8ff"))
				else:
					j["spell"] = book[int(j["casts"]) % book.size()]
					_to(e, "wind")
		"wind":
			g.fx.gather(e.pos + Vector2(0, -92), dt, true)
			if j["t"] > 0.65:
				g.fx.cast(e.pos + Vector2(0, -92), true)
				g._sfx("jinn_cast", e.pos)
				j["casts"] += 1
				j["next"] = 0.0
				j["left"] = {"ring": 3 if mad else 2, "trail": 7 if mad else 5, "clap": 2 if mad else 1, "spiral": 26, "wall": 4}[j["spell"]]
				j["turn"] = to.angle() + 0.6
				if j["spell"] == "clap":
					_clap(g, e)
				else:
					_to(e, "burn")
		"burn":
			if j["t"] >= float(j["next"]):
				j["left"] -= 1
				_spell(g, e, to, mad)
				if j["left"] <= 0:
					_to(e, "walk")
		"lift":
			if j["t"] > 0.75:
				g.shake = 0.5
				g.fx.pillar_fire(g, e.pos, true)
				g._flash(e.pos, 260.0, 0.9, 0.45, Color(0.5, 0.8, 1.0))
				g._sfx("blast", e.pos, 2.0)
				if to.length() < 125.0 * huge:
					_bite(g, e, e.pos)
				j["left"] -= 1
				if j["left"] > 0:
					_clap(g, e)
				else:
					_to(e, "rest")
		"rest":
			if j["t"] > 0.8:
				_to(e, "walk")
		"jug":
			if j["t"] > 3.0:
				j["casts"] = 0
				_to(e, "walk")
				g.fx.jug_out(g, e.pos)
				g._sfx("jug_out", e.pos)
		_:
			_to(e, "walk")


# один вздох заклинания
static func _spell(g, e, to: Vector2, mad: bool) -> void:
	var j: Dictionary = e.job
	match j["spell"]:
		"ring":
			# три прохода; в следующем кольце они в другом месте
			var turn: float = to.angle() + int(j["left"]) * 0.7
			for k in 15:
				if not k in [0, 5, 10]:
					_shoot(g, e, turn + TAU * k / 15.0, 200.0)
			g._sfx("jinn_cast", e.pos, -3.0)
			j["next"] = j["t"] + 0.75
		"trail":
			g.deep.blasts.append({"pos": _mark(g, e), "t": 0.1})
			j["next"] = j["t"] + (0.3 if mad else 0.38)
		"spiral":
			var arms := 3 if mad else 2
			for k in arms:
				_shoot(g, e, float(j["turn"]) + TAU * k / arms, 175.0)
			j["turn"] = float(j["turn"]) + 0.27 * float(j["side"])
			j["next"] = j["t"] + 0.11
			if int(j["left"]) % 6 == 0:
				g._sfx("jinn_cast", e.pos, -8.0)
		"wall":
			# ряды огня идут от марида на вора, в каждом один проход, у соседних он рядом
			var row: int = 3 - int(j["left"])
			if row == 0:
				j["dir"] = to.normalized()
				j["gate"] = randi_range(-1, 1)
				j["from"] = e.pos
			else:
				j["gate"] = clampi(int(j["gate"]) + (1 if randf() < 0.5 else -1), -2, 2)
			var d: Vector2 = j["dir"]
			for k in range(-4, 5):
				var at: Vector2 = (j["from"] as Vector2) + d * (130.0 + 125.0 * row) + d.orthogonal() * 112.0 * k
				if k != j["gate"] and not g._blocked(at, 6.0):
					g.deep.blasts.append({"pos": at, "t": 0.0})
			j["next"] = j["t"] + 0.5


static func _shoot(g, e, a: float, speed: float) -> void:
	g.deep.fires.append({"pos": e.pos, "vel": Vector2.from_angle(a) * speed, "t": 4.0, "blue": true})


# растаял и встал рядом с вором: круг на полу, потом хлопок
static func _clap(g, e) -> void:
	var on: Vector2 = _mark(g, e)
	var best: Vector2 = e.pos
	var a := randf() * TAU
	for k in 8:
		var at: Vector2 = on + Vector2.from_angle(a + k * TAU / 8.0) * 74.0
		if not g._blocked(at, 20.0) and g._prop_pen(at, 16.0) <= 0.0 and g.lvl.los(g.hero.pos, at):
			best = at
			break
	g.fx.smoke(e.pos, 14, Color(0.4, 0.62, 0.9, 0.8), 36.0, 55.0)
	e.pos = best
	e.kb = Vector2.ZERO
	e.face = (g.hero.pos - best).angle()
	g.fx.smoke(e.pos, 10, Color(0.4, 0.62, 0.9, 0.8), 30.0, 40.0)
	_to(e, "lift")


const CALLS := {"dev": ["bat", "bat", "calf"], "marid": ["spark", "spark", "drummer"], "ajdaha": ["spider", "spider", "beetle"]}
const NAMES := {"dev": "Дэв", "marid": "Марид", "ajdaha": "Аждаха", "knight": Knight.NAME, "demon": Nigora.NAME}      # хозяева логова
const HANG := 0.45                   # сколько дубина висит при обманке
static func rage(e) -> bool: return e.job.get("grand", false) and e.hp * 2 < int(e.job["full"])


static func _dev(g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	var boss: bool = j["boss"]
	var grand: bool = j.get("grand", false)
	var mad := rage(e)
	var reach := 125.0 * huge if boss else 84.0
	j["hop"] = float(j.get("hop", 3.0)) - dt
	if grand:
		_watch(g, j, dt)
		_quakes(g, j, dt)
		if mad and j["step"] != "dizzy":
			j["t"] += dt * 0.15          # всё чуть быстрее, кроме звёзд перед глазами
	match j["step"]:
		"crouch", "leap", "land": _leap(g, e, dt, to)
		"walk":
			_walk(g, e, to.normalized() * ((140.0 if mad else 104.0) if grand else (74.0 if boss else 88.0)) + Fool.shy(g, e), dt)
			if boss and not j["called"] and e.hp * 2 < int(j["full"]):
				j["called"] = true
				_call(g, e)
			# вблизи бьёт дубиной, но не два раза подряд
			if j["t"] > (0.3 if grand else 0.5) and to.length() < reach * 0.8 and not j.get("slammed", false):
				j["slammed"] = true
				if grand:
					j["left"] = 3 if mad else 2
					j["fake"] = randi_range(1, int(j["left"]) - 1) if mad or randf() < 0.4 else 0      # какой по счёту с конца обманный; первый всегда честный
				_to(e, "lift")
			elif grand and j["t"] > 0.6 and to.length() > 210.0 and to.length() < 620.0 and g.time > float(j.get("crack_at", 0.0)) and g._los(e.pos, g.hero.pos):
				j["crack_at"] = g.time + (5.0 if mad else 7.0)
				j["crack"] = true
				j["left"] = 1
				j["fake"] = 0
				j["slammed"] = true
				_to(e, "lift")
			elif j["t"] > (0.7 if grand else 1.0) and j["hop"] <= 0.0 and to.length() > 120.0 and to.length() < 560.0 and hop(g, e):
				j["more"] = 1 if mad else 0
			elif j["t"] > (0.9 if grand else 1.2):
				j["slammed"] = false
				j["dir"] = to.normalized()
				j["more"] = 1 if mad else 0
				_to(e, "aim")
				g._sfx("dev_draw", e.pos)
		"lift":
			if grand and not j.get("crack", false):
				if j["t"] < 0.45 and to.length() > 60.0:
					e.pos = g._slide(e.pos, to.normalized() * 210.0 * dt, 13.0)      # тянется за вором, пока дубина вверху
					e.face = to.angle()
				if int(j.get("fake", 0)) > 0 and j["left"] == j["fake"] and j["t"] > 0.55:
					j["held"] = float(j.get("held", 0.0)) + dt
					j["t"] = 0.55
					if j["held"] > HANG:
						j["held"] = 0.0
						j["fake"] = 0
						j["t"] = 0.4
			if j["t"] > 0.75:
				g.shake = 0.5
				g._sfx("slam", e.pos)
				g.fx.slam(g, e.pos + Vector2.from_angle(e.face) * (52.0 if boss else 30.0), boss, 14 if boss else 7)
				if to.length() < reach:
					_bite(g, e, e.pos)
				if j.get("crack", false):
					j["crack"] = false
					for a: float in ([-0.42, 0.0, 0.42] if mad else [0.0]):
						_crack(g, e, to.angle() + a)
				j["left"] = int(j.get("left", 1)) - 1
				if grand and j["left"] > 0:
					_to(e, "lift")
					j["t"] = 0.26            # следующий замах короче
				else:
					_to(e, "rest")
				j["aim"] = e.face
		"aim":
			# сначала целится за вором, потом направление уже не меняет
			if j["t"] < 0.45:
				j["dir"] = (j["dir"] as Vector2).slerp(to.normalized(), minf(1.0, dt * 9.0))
				e.face = (j["dir"] as Vector2).angle()
			if j["t"] > 0.85:
				_to(e, "dash")
		"dash":
			if j["t"] <= dt:
				g.fx.smear.trail(g, e, "dev_rush", 330.0 if boss else 210.0, j["dir"], 1.3, 60.0 if boss else 34.0)
			var again: bool = not boss and int(j["lv"]) >= 4 and not j.get("again", false)
			var was: Vector2 = e.pos
			var way := (700.0 if grand else 610.0) * dt
			e.pos = g._slide(e.pos, (j["dir"] as Vector2) * way, 13.0)
			e.moving = true
			if fmod(j["t"], 0.09) < dt:
				g.fx.stomp(g, e.pos, j["dir"], boss)
			if to.length() < (56.0 * huge if boss else 42.0):
				_bite(g, e, e.pos)
			if (e.pos - was).dot(j["dir"]) < way * 0.72:
				_crash(g, e)
			elif grand and int(j.get("more", 0)) > 0 and j["t"] > 0.8:
				j["more"] = 0                # разъярённый разворачивается и бежит ещё раз
				j["dir"] = to.normalized()
				_to(e, "aim")
				g._sfx("dev_draw", e.pos)
			elif j["t"] > (1.3 if not again else 0.75):
				if again:
					j["again"] = true            # с четвёртого яруса телёнок разворачивается и бежит ещё раз
					j["dir"] = to.normalized()
					_to(e, "aim")
				else:
					j["again"] = false
					_to(e, "rest")
		"dizzy":
			if j["t"] > ((2.0 if mad else 2.6) if boss else 2.2):
				_to(e, "walk")
		_:
			if j.get("slammed", false) and j["t"] < 0.5:
				e.face = j.get("aim", e.face)      # дубина ещё на полу: головой не вертит
			if j["t"] > 0.9:
				_to(e, "walk")


# куда вор бежит: прыгает не на него, а перед ним
static func _watch(g, j: Dictionary, dt: float) -> void:
	var was: Vector2 = j.get("saw", g.hero.pos)
	j["saw"] = g.hero.pos
	if was.distance_to(g.hero.pos) < 20.0:
		j["runs"] = (j.get("runs", Vector2.ZERO) as Vector2).lerp((g.hero.pos - was) / maxf(dt, 0.001), minf(1.0, dt * 8.0))


static func _mark(g, e) -> Vector2:
	if e.job.get("grand", false):
		var on: Vector2 = g.hero.pos + (e.job.get("runs", Vector2.ZERO) as Vector2).limit_length(260.0) * 0.55
		if _spot(g, e, on):
			return on
	return g.hero.pos


# трещина бежит от дубины к вору. Каждый кусок виден на полу заранее, рвутся по очереди
static func _crack(g, e, a: float) -> void:
	for k in 9:
		var at: Vector2 = e.pos + Vector2.from_angle(a) * (110.0 + 74.0 * k)
		if g._blocked(at, 6.0):
			break
		_quake(g, e.job, at, 0.07 * k)


static func _quake(_g, j: Dictionary, at: Vector2, wait: float) -> void:
	if not j.has("quakes"):
		j["quakes"] = []
	j["quakes"].append({"pos": at, "wait": wait})


static func _quakes(g, j: Dictionary, dt: float) -> void:
	var rest: Array = []
	for q in j.get("quakes", []):
		q["wait"] -= dt
		if q["wait"] <= 0.0:
			g.deep.blasts.append({"pos": q["pos"], "t": 0.2, "earth": true, "vel": Vector2(1, 0)})      # vel: другу по сети, что это земля, а не огонь
		else:
			rest.append(q)
	j["quakes"] = rest


# осталась половина: рёв, подмога и камни с потолка
static func _call(g, e) -> void:
	var j: Dictionary = e.job
	var crowd: Array = CALLS[j["kind"]]
	g._float("Ну всё, разозлил! Ко мне!" if j["kind"] == "dev" else "Джинны мои, ко мне!", e.pos + Vector2(-110, -190), Color("ff9a6a") if j["kind"] == "dev" else Color("bfe8ff"))
	g.fx.roar(g, e.pos)
	g._sfx("roar", e.pos, 0.0)
	g.shake = 0.8
	for r in g.deep.rooms:
		if r["kind"] == "boss":
			for k in crowd.size():
				var at: Vector2 = e.pos + Vector2([-130, 130, 0][k], [40, 40, 130][k])
				if g._blocked(at, 16.0) or g._prop_pen(at, 14.0) > 0.0 or not g.lvl.los(e.pos, at):
					at = e.pos
				r["foes"].append(make(g, crowd[k], at, j["lv"]))
	if j.get("grand", false) and j["kind"] == "dev":
		for k in 7:
			var at: Vector2 = g.hero.pos + Vector2.from_angle(randf() * TAU) * randf_range(0.0 if k == 0 else 80.0, 0.0 if k == 0 else 260.0)
			if not g._blocked(at, 6.0):
				_quake(g, j, at, 0.3 + 0.22 * k)


# прыжок: присел, взмыл, рухнул. Куда упадёт, видно на полу: круг и тень. Пока присел — целится, потом место уже не меняет.
const SQUAT := 0.65
const AIM := 0.45                    # с этой секунды место падения не меняется: у вора ещё 0,95 с, чтобы уйти
const AIR := 0.75
const WAIT := 1.1                    # после падения приходит в себя
static func wide(e) -> float: return 112.0 * huge if e.job["boss"] else 76.0


# сюда можно упасть: свободный пол, и стены на пути нет
static func _spot(g, e, at: Vector2) -> bool:
	return not g._blocked(at, 13.0) and g._los(e.pos, at)


# прыгнуть некуда — вернёт «нет», и дэв побежит
static func hop(g, e) -> bool:
	if not _spot(g, e, g.hero.pos):
		return false
	e.job["slammed"] = false
	e.job["to"] = _mark(g, e)
	e.job["z"] = 0.0
	_to(e, "crouch")
	g._sfx("dev_draw", e.pos)
	return true


# появляется прыжком с потолка: сам никого не бьёт, но пол уже проломлен
static func drop(g, e) -> void:
	e.job["from"] = e.pos
	e.job["to"] = e.pos
	e.job["drop"] = true
	_to(e, "leap")
	e.job["t"] = AIR * 0.25
	g._sfx("leap", e.pos)


static func _leap(g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	var boss: bool = j["boss"]
	match j["step"]:
		"crouch":
			if j["t"] < AIM and _spot(g, e, g.hero.pos):
				j["to"] = _mark(g, e)
				e.face = to.angle()
			if fmod(j["t"], 0.07) < dt:
				g.fx.crouch(g, e.pos)
			if j["t"] > SQUAT:
				j["from"] = e.pos
				_to(e, "leap")
				g._sfx("leap", e.pos)
				g.fx.leap(g, e.pos, boss)
		"leap":
			var u := clampf(j["t"] / AIR, 0.0, 1.0)
			e.pos = (j["from"] as Vector2).lerp(j["to"], u)
			e.kb = Vector2.ZERO
			j["z"] = sin(u * PI) * (175.0 if boss else 130.0) if not j.has("drop") else (1.0 - u * u) * 520.0
			if u >= 1.0:
				j["z"] = 0.0
				j["hop"] = (4.0 if j.get("grand", false) else 6.0) if boss else 7.5
				var quiet: bool = j.has("drop")
				j.erase("drop")
				if g._blocked(e.pos, 13.0):
					e.pos = g.night._free(g, e.pos)
				_to(e, "land")
				g._sfx("land", e.pos)
				g.fx.land(g, e.pos, boss)
				if not quiet and to.length() < wide(e):
					_bite(g, e, e.pos)
				if not quiet and rage(e):
					for k in 7:                # пол вокруг места падения лопается: отбежать мало, надо выбрать, куда
						var at: Vector2 = e.pos + Vector2.from_angle(to.angle() + TAU * (k + 0.5) / 7.0) * (wide(e) + 78.0)
						if not g._blocked(at, 6.0):
							_quake(g, j, at, 0.0)
				Fool.tumble(g, e)        # допрыгался: прямо в яму
		"land":
			if int(j.get("more", 0)) > 0 and j["t"] > 0.5 and rage(e):
				j["more"] = 0
				if hop(g, e):
					return
			if j["t"] > WAIT:
				_to(e, "walk")


# врезался лбом: колонна рушится, дэв видит звёзды
static func _crash(g, e) -> void:
	_to(e, "dizzy")
	g.shake = 0.6
	g._sfx("crash", e.pos)
	g._float("БАМ!", e.pos + Vector2(-24, -150), Color("ffe08a"))
	g.fx.crash(g, e.pos, e.job["dir"])
	for p in g.props:
		if p["name"] in ["pillar", "crate"] and p["pos"].distance_to(e.pos + (e.job["dir"] as Vector2) * 40.0) < 52.0:
			p["cols"] = []
			p["gone"] = true
			p["los"] = false
			g.fx.pillar(g, p["pos"])
	g.props = g.props.filter(func(p): return not (p["name"] in ["pillar", "crate"] and p.get("gone", false)))


# ---------- удары по врагу ----------

static func ward(g, e) -> bool:
	if Depths.mine(e.job["kind"]):
		return Depths.ward(g, e)
	if e.job.has("chain"):
		return Ajdaha.ward(g, e)
	if e.job.has("knight"):
		return Knight.ward(g, e)
	if e.job.has("witch"):
		return Nigora.ward(g, e)
	if e.job["step"] == "leap":
		return true              # он в воздухе
	if e.job["step"] == "bones":
		crumble(g, e)
		return true
	if e.job["boss"] and _slips(g, e):
		return true
	if e.job["step"] in ["dizzy", "jug", "sleep", "pit"] and not g.runes.deep:
		e.hp -= 1                # пока видит звёзды, спит, застрял или сидит в кувшине, бить выгоднее
		Fool.poke(g, e)
	return false


# большие не стоят под ударами (27.12): марид тает и встаёт в стороне, дэв после третьего удара отвечает дубиной или прыжком.
# Оглушён, спит, застрял или в кувшине — бей сколько хочешь
static func _slips(g, e) -> bool:
	var j: Dictionary = e.job
	if g.net.there or not j["step"] in ["walk", "rest"] or g.time < float(j.get("slip_at", 0.0)):
		return false
	j["took"] = int(j.get("took", 0)) + 1
	if j["took"] < 3:
		return false
	j["took"] = 0
	j["slip_at"] = g.time + (2.4 if j.get("grand", false) else 3.5)
	if j["kind"] == "dev":
		if not hop(g, e):
			j["slammed"] = true
			j["left"] = 1
			j["fake"] = 0
			_to(e, "lift")
		return false
	var away: Vector2 = (e.pos - g.hero.pos).normalized()
	for a: float in [1.2, -1.2, 0.5, -0.5, 2.4, -2.4]:
		var at: Vector2 = e.pos + away.rotated(a) * 170.0
		if not g._blocked(at, 20.0) and g._prop_pen(at, 16.0) <= 0.0 and g.lvl.los(e.pos, at):
			g.fx.smoke(e.pos, 12, Color(0.4, 0.62, 0.9, 0.8), 34.0, 50.0)
			e.pos = at
			g.fx.smoke(e.pos, 8, Color(0.4, 0.62, 0.9, 0.8), 30.0, 40.0)
			g._float("Мимо!", at + Vector2(-24, -150), Color("bfe8ff"))
			g._sfx("jinn_cast", at, -6.0)
			return true
	return false


static func end(g, e) -> void:
	if e.job["kind"] == "bones" and not e.job["raised"]:
		e.hp = 1
		e.kb = Vector2.ZERO
		_to(e, "bones")
		g._sfx("bone_fall", e.pos)
		g.fx.bones_fall(e.pos)
		return
	if e.job.has("chain"):
		Ajdaha.end(g, e)
		return
	if e.job.has("knight"):
		Knight.end(null, g, e)
		return
	if e.job.has("witch"):
		Nigora.end(null, g, e)
		return
	crumble(g, e)


static func crumble(g, e) -> void:
	if e.dead:
		return
	e.dead = true
	e.gone = true
	e.state = "dead"
	g.stat["kills"] += 1
	g.runes.slain(g, e)
	if Depths.mine(e.job["kind"]):
		Depths.perish(g, e)
		g.deep._coins(g, e.pos, Depths.PAY[e.job["kind"]])
		return
	g.fx.perish(g, e.job["kind"], e.pos)
	g._sfx({"bones": "bone_fall", "spark": "fire_hit", "marid": "jinn_gone", "calf": "dev_hurt"}.get(e.job["kind"], "dev_fall"), e.pos)
	var pay: int = {"bones": 2, "spark": 3, "calf": 9, "dev": 60, "marid": 80, "ajdaha": 110, "knight": 140, "demon": 220}[e.job["kind"]]
	g.deep._coins(g, e.pos, pay)
	if e.job["kind"] == "dev":
		g.Suits.skin(g, e.pos)
	if e.job["boss"]:
		g.shake = 1.0
		Glory.fall(g, e.pos)
		g._float({"marid": "Марид побеждён!", "ajdaha": "Аждаха повержен!", "knight": "Рыцарь пал!", "demon": "Нигора повержена!"}.get(e.job["kind"], "Дэв повержен!"), e.pos + Vector2(-80, -200), Color("ffe08a"))


# ---------- рисование ----------

# что лежит на полу под ногами: куда придётся удар
static func low(g, e) -> void:
	if Depths.mine(e.job["kind"]):
		Depths.low(g, e)
		return
	if e.job.has("chain"):
		Ajdaha.low(g, e)
		return
	if e.job.has("knight"):
		Knight.low(g, e)
		return
	if e.job.has("witch"):
		Nigora.low(g, e)
		return
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	var red := Color(1.0, 0.22, 0.12, 0.42)
	match "lift" if j["step"] == "club" else j["step"]:
		"wind":
			if j["kind"] == "bones":
				var a: float = (j["dir"] as Vector2).angle()
				var pts := PackedVector2Array([e.pos])
				for k in 9:
					pts.append(e.pos + Vector2.from_angle(a - 0.95 + k * 1.9 / 8.0) * 88.0 * clampf(j["t"] / 0.45, 0.3, 1.0))
				c.draw_colored_polygon(pts, red)
		"crouch", "leap":
			if j.has("drop"):
				return
			var r := wide(e)
			var at: Vector2 = j["to"]
			var u: float = (j["t"] + (SQUAT if j["step"] == "leap" else 0.0)) / (SQUAT + AIR)
			c.draw_circle(at, r, Color(1.0, 0.24, 0.14, 0.26))
			c.draw_circle(at, r * clampf(u, 0.0, 1.0), red)
			c.draw_arc(at, r, 0.0, TAU, 40, Color("ff8a5a"), 4.0)
			if j["step"] == "leap":
				c.draw_circle(at, r * (0.25 + 0.35 * clampf(j["t"] / AIR, 0.0, 1.0)), Color(0.05, 0.02, 0.08, 0.45))
		"lift":
			var r := 125.0 * huge if j["boss"] else 84.0
			c.draw_circle(e.pos, r, Color(1.0, 0.24, 0.14, 0.26))
			c.draw_circle(e.pos, r * clampf(j["t"] / 0.75, 0.0, 1.0), red)
			c.draw_arc(e.pos, r, 0.0, TAU, 40, Color("ff8a5a"), 4.0)
		"aim":
			var d: Vector2 = j["dir"]
			var n := d.orthogonal() * (44.0 * huge if j["boss"] else 30.0)
			var far: Vector2 = e.pos + d * 620.0 * clampf(j["t"] / 0.6, 0.15, 1.0)
			c.draw_colored_polygon(PackedVector2Array([e.pos + n, e.pos - n, far - n, far + n]), red)
			c.draw_line(e.pos + n, far + n, Color("ff8a5a"), 4.0)
			c.draw_line(e.pos - n, far - n, Color("ff8a5a"), 4.0)


static func draw(g, e) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	var at: Vector2 = e.pos + (Vector2(sin(g.time * 50.0) * 3.0, 0) if e.flash > 0.0 else Vector2.ZERO)
	var left := cos(e.face) < 0.0
	var tint := Color(1.7, 1.5, 1.5) if e.flash > 0.0 else Color.WHITE
	if rage(e) and e.flash <= 0.0 and not j.has("knight") and not j.has("witch"):
		var hot: float = 0.12 * sin(g.time * 9.0)
		tint = Color(1.28 + hot, 0.86, 0.8) if j["kind"] == "dev" else Color(1.2 + hot, 0.8, 1.25 + hot)      # налился кровью; марид лиловеет
	var look := Vector2.from_angle(e.face)
	if j.has("chain"):
		if g.net.deep.friend_rides(e):
			g.net.as_ghost(g, func(): Ajdaha.draw(g, e))
		else:
			Ajdaha.draw(g, e)
		return
	if j.has("knight"):
		if g.net.deep.friend_rides(e):
			g.net.as_ghost(g, func(): Knight.draw(g, e, at, tint))
		else:
			Knight.draw(g, e, at, tint)
		return
	if j.has("witch"):
		if g.net.deep.friend_rides(e):
			g.net.as_ghost(g, func(): Nigora.draw(g, e, at, tint))
		else:
			Nigora.draw(g, e, at, tint)
		return
	if Depths.mine(j["kind"]):
		Depths.draw(g, e, at, tint)
		_bar(c, e, Depths.TOP[j["kind"]])
		_hurry(g, c, e)
		return
	match j["kind"]:
		"bones":
			Pix.shadow(c, e.pos + Vector2(0, -2), 18.0, 0.4)
			if j["step"] == "bones":
				if j["t"] > 3.4:
					at.x += roundf(sin(g.time * 60.0) * 2.0)
				if j["t"] < 0.35 and Mob.draw(c, "bones", "rise", 5 - int(j["t"] / 0.06), at, look, tint, false):
					return
				if not Mob.draw(c, "bones", "heap", int(g.time * 24.0) if j["t"] > 3.4 else 0, at, Vector2.DOWN, tint):
					Pix.spr(c, "undead", at, 4, 4, left)
				return
			var f := int(e.t * 7.0) % 2 if e.moving else 0
			if j["step"] == "wind": f = 2
			elif j["step"] == "cut": f = 3
			var act := "walk" if e.moving else "idle"
			var n := int(e.t * (17.0 if e.moving else 9.0))
			if j["step"] == "wind": act = "slash"; n = int(j["t"] / 0.5 * 3.99)
			elif j["step"] == "cut": act = "slash"; n = 4 + int(j["t"] / 0.14 * 2.0)
			elif j["step"] == "rest" and j["raised"] and not j.get("stood", false):
				act = "rise"; n = int(j["t"] / 0.4 * 5.0)
				j["stood"] = j["t"] > 0.45
			elif j["step"] == "rest" and j["t"] < 0.3: act = "slash"; n = 7 + int(j["t"] / 0.15)
			if not Mob.draw(c, "bones", act, n, at, look, tint, act in ["walk", "idle"]):
				Pix.spr(c, "undead", at, 4, f, left, tint)
		"spark":
			Pix.shadow(c, e.pos + Vector2(0, -2), 14.0, 0.35)
			var up := Vector2(0, -8.0 + sin(g.time * 4.0 + e.t) * 5.0)
			if j["step"] == "wind":
				c.draw_circle(at + up + Vector2(0, -34), 20.0 + 16.0 * j["t"], Color(1.0, 0.55, 0.15, 0.35))
			var puff: bool = j["step"] == "wind"
			if not Mob.draw(c, "spark", "cast" if puff else "idle", int(j["t"] / 0.6 * 4.0) if puff else int(e.t * 10.0), at + up, look, tint, not puff):
				Pix.spr(c, "imp", at + up, 3, 1 if puff else 0, left, tint)
		"marid":
			if j["step"] == "jug":
				if j["t"] > 2.2:
					at.x += roundf(sin(g.time * 55.0) * 3.0)
				Pix.shadow(c, e.pos + Vector2(0, -3), 34.0, 0.5)
				if not Mob.draw(c, "marid", "jug", int(g.time * 6.0), at, Vector2.DOWN, tint):
					Pix.spr(c, "marid", at, 4, 2, left, tint)
			else:
				Pix.shadow(c, e.pos + Vector2(0, -3), 30.0, 0.4)
				var hang := Vector2(0, -10.0 + sin(g.time * 3.0) * 7.0)
				var cast: bool = j["step"] in ["wind", "burn", "lift"]
				if cast:
					c.draw_circle(at + hang + Vector2(0, -100), 60.0 + 10.0 * sin(g.time * 18.0), Color(0.4, 0.8, 1.0, 0.18))
				if not Mob.draw(c, "marid", "cast" if cast else "idle", int(g.time * 9.0), at + hang, look, tint, true, 1.4):      # старший джинн во весь зал
					Pix.spr(c, "marid", at + hang, 4, 1 if cast else 0, left, tint)
		_:
			var boss: bool = j["boss"]
			var k := 5 if boss else 3
			if Fool.draw_sunk(g, c, e, "dev" if boss else "calf", tint):
				return
			var high: float = j.get("z", 0.0) if j["step"] == "leap" else 0.0
			Pix.shadow(c, e.pos + Vector2(0, -3), (44.0 if boss else 28.0) * (1.0 - minf(high, 300.0) / 600.0), 0.5)
			at.y -= high
			var f := int(e.t * (12.0 if j["step"] == "dash" else 5.0)) % 2 if e.moving else 0
			if j["step"] == "lift": f = 2
			elif j["step"] == "dizzy": f = 3
			elif j["step"] in ["aim", "crouch"]:
				at.x += roundf(sin(g.time * 45.0) * 2.0)
			elif j["step"] == "leap": f = 2
			var kin := "dev" if boss else "calf"
			var act := "walk" if e.moving else "idle"
			var n := int(e.t * ((7.5 if boss else 14.0) if e.moving else 5.0))
			match j["step"]:
				"lift": act = "lift"; n = Smear.raise(j["t"], 0.75)
				"rest":
					if j.get("slammed", false) and j["t"] < 0.4: act = "lift"; n = 6 + int(j["t"] / 0.15)
				"aim": act = "aim"; n = int(j["t"] * 9.0)
				"crouch": act = "aim"; n = int(j["t"] * 14.0)
				"leap":
					# взмыл с дубиной над головой, у самой земли опускает
					act = "lift"; n = 5 if j["t"] > AIR - 0.07 else (4 if j["t"] > AIR * 0.8 else (3 if j["t"] > 0.16 else 2))
				"land":
					act = "lift" if j["t"] < 0.75 else "idle"; n = mini(8, 6 + int(j["t"] / 0.16)) if act == "lift" else n
				"dash": act = "dash"; n = int(j["t"] * (17.0 if boss else 26.0))
				"dizzy": act = "dizzy"; n = int(j["t"] * 7.0)
			var silly := Fool.pose(e)
			if act == "lift" and n == 3 and high == 0.0 or not silly.is_empty() and silly[0] == "lift" and silly[1] == 3:
				at.x += roundf(sin(g.time * 55.0)) * 1.5        # держит дубину над головой, руки дрожат
			var fell: float = j["t"] if j["step"] in ["land", "pant", "puff"] or j["step"] == "rest" and j.get("slammed", false) else -1.0
			if not silly.is_empty() and Mob.draw(c, kin, silly[0], silly[1], at, look, tint, silly[2]):
				Smear.baked(c, kin, "lift", fell, at, look)
				return
			if not Mob.draw(c, kin, act, n, at, look, tint, act != "lift"):
				Pix.spr(c, "dev", at, k, f, left, tint)
			else:
				Smear.baked(c, kin, "lift", fell, at, look)
			if j["step"] == "dizzy":
				for q in 4:
					var a: float = g.time * 5.0 + q * TAU / 4.0
					c.draw_circle(e.pos + Vector2(cos(a) * 34.0, (-226.0 if boss else -138.0) + sin(a) * 9.0), 5.0, Color("ffe08a"))
	_hurry(g, c, e)
	if not j["boss"]:
		_bar(c, e, -158.0 if j["big"] else -108.0)


static func _bar(c: CanvasItem, e, top: float) -> void:
	if e.hp >= int(e.job["full"]) or e.hp <= 0:
		return
	var w := 40.0
	c.draw_rect(Rect2(e.pos + Vector2(-w * 0.5 - 1, top - 1), Vector2(w + 2, 7)), Color("140c14"))
	c.draw_rect(Rect2(e.pos + Vector2(-w * 0.5, top), Vector2(w * float(e.hp) / float(e.job["full"]), 5)), Color("e0503a"))


# под барабан чудище быстрее: видно по красным искрам у ног
static func _hurry(g, c: CanvasItem, e) -> void:
	if not e.job.has("haste"):
		return
	for k in 5:
		var ph := fmod(g.time * 1.6 + k * 0.2, 1.0)
		c.draw_rect(Rect2(e.pos + Vector2(sin(k * 2.3 + e.net) * 20.0, -6.0 - ph * 46.0), Vector2(4, 4)), Color(1.0, 0.45, 0.3, 1.0 - ph))
