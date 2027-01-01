extends RefCounted
# Пятеро с улицы, и у каждого своё дело.
# Дервиш у Регистана за монету загадывает, где сегодня тайник. Обокрал его — до конца дня не везёт.
# Канатоходец собирает зевак: все смотрят вверх, в карман к ним лезть легче. Водонос проливает воду, на ней падает погоня.
# Старик на осле перекрывает узкую улочку, а пока он дремлет, осла можно увести.
# Дети со змеем за лепёшку свистят, когда рядом стража. Отобрал катушку — кричат на весь квартал.
# Все, кроме дервиша, на закате уходят домой.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Places := preload("res://places.gd")

const COIN := 1                    # сколько просит дервиш
const WET := 26.0                  # сколько секунд блестит лужа
const LANE := [Vector2(174.6, 200.0), Vector2(187.4, 200.0)]      # улочка старика на осле, клетки города
# тайник дня: место, клетка на его карте, загадка
const STASHES := [
	["craft", Vector2(11.5, 36.5), "Там, где камень трёт зерно, а мельник давно спит."],
	["oldgrave", Vector2(54.6, 24.2), "Где вода красная, а соседи молчат сто лет."],
	["village", Vector2(55.2, 30.0), "За городской стеной, где солнце уснуло в сене."],
	["rich", Vector2(34.5, 14.6), "У богатых вода поёт для красоты. Слушай рядом с ней."],
	["slums", Vector2(35.0, 21.0), "Где вода одна на сто бедных дворов."],
]

# что помнит город до конца дня; номера дней уходят в сохранение
static var told := 0               # дервиш уже загадал
static var found := 0              # тайник взят
static var curse := 0              # обокрал дервиша
static var pals := 0               # угостил детей
static var foes := 0               # отобрал у детей змея
static var trip := 20.0            # когда вор споткнётся
static var whistle := 0.0
static var spy = null              # о ком свистнули
static var spy_t := 0.0


static func data() -> Dictionary:
	return {"told": told, "found": found, "curse": curse, "pals": pals, "foes": foes}


static func restore(d: Dictionary) -> void:
	told = int(d.get("told", 0))
	found = int(d.get("found", 0))
	curse = int(d.get("curse", 0))
	pals = int(d.get("pals", 0))
	foes = int(d.get("foes", 0))
	spy = null


static func stash_of(day: int) -> Array:
	return STASHES[posmod(day * 7 + 3, STASHES.size())]


# ---------- расстановка: зовётся, когда заполняется кусок города ----------

static func fill(g, id: String) -> void:
	for s in STASHES:
		if s[0] == id:
			var p := Places._use(g, "day_stash", s[1].x, s[1].y, [], "Пошарить под камнем", _dig)
			p["place"] = id
			p["draw"] = func(c, q): _draw_stash(g, c, q)
	if id == "registan":
		_dervish(g, 30.2, 38.6)
	if not g._is_day():
		return
	match id:
		"registan":
			_rope(g, Vector2(27.6, 31.4), Vector2(36.4, 31.4))
			_saqqo(g, [Vector2(20.5, 24.4), Vector2(43.6, 24.4), Vector2(43.6, 32.0), Vector2(20.5, 33.6)])
		"mahalla":
			_saqqo(g, [Vector2(9.0, 24.4), Vector2(33.0, 24.0), Vector2(52.0, 24.4), Vector2(33.0, 23.0)])
			_kite(g, 19.0, 34.2)
		"home":
			_rider(g)


static func _man(g, style: String, x: float, y: float, run: Callable, extra := {}):
	var e = g._civ("citizen", style, (Vector2(x, y) + g.build_off) * TS)
	e.robbed = true
	e.offer = {"done": true}
	e.job = {"run": run, "t": randf() * 4.0, "step": "", "home": e.pos, "cry": 0.0, "day": true}
	e.job.merge(extra, true)
	return e


# солнце село: дела свёрнуты, человек идёт домой вместе со всеми
static func _night(g, e, things: Array) -> bool:
	if g._is_day():
		return false
	for p in things:
		p["gone"] = true
		p["cols"] = []
		p["kind"] = "deco"
	e.gone = true
	if e in g.enemies:
		g.folk._go_home(e, 62.0)
	return true


static func _pose(g, e, anim: String, frame: int, lift := 0.0, shadow := 22.0) -> void:
	Pix.shadow(g.world, e.pos + Vector2(0, -3), shadow, 0.5 if lift <= 0.0 else 0.28)
	g._spr_rig(e.style, e.face, anim, frame, e.pos - Vector2(0, lift), Color(1.7, 1.7, 1.7) if e.flash > 0.0 else Color.WHITE)


# ходит, пугается, падает как все; без дела стоит в своей позе
static func _draw_as(g, e, anim: String, frame: int) -> void:
	if e.dead or e.stun > 0.0 or e.moving or e.jump > 0.0 or e.stagger_t > 0.0:
		var hook = e.job["draw"]
		e.job.erase("draw")
		g._draw_enemy(e)
		e.job["draw"] = hook
		return
	_pose(g, e, anim, frame)


# ---------- дервиш и тайник дня ----------

static func _dervish(g, x: float, y: float) -> void:
	var e = _man(g, "dervish", x, y, _pray)
	e.job.erase("day")             # один он сидит и ночью
	e.robbed = false
	e.face = PI / 2.0
	e.job["draw"] = func(gm, q): _draw_as(gm, q, "sit", int(q.t * 1.6) % 8)
	e.job["on_rob"] = _jinx
	var p := Places._use(g, "bowl", x + 0.55, y + 0.35, [], "", _ask)
	p["m"] = e
	p["who"] = [e]
	p["draw"] = func(c, q): _draw_bowl(c, q)
	e.job["bowl"] = p


static func _pray(g, e, dt: float) -> void:
	e.state = "cell"
	e.alert = maxf(0.0, e.alert - dt * 0.3)
	e.face = PI / 2.0
	var h = g.hero
	var p: Dictionary = e.job["bowl"]
	var angry: bool = curse == g.day_n
	if not angry:
		e.robbed = false
	# со спины тянется рука к кошельку: миска не мешает
	var back: bool = not e.robbed and h.pos.distance_to(e.pos) < 72.0 and absf(angle_difference(e.face, (h.pos - e.pos).angle())) > 1.9
	p["kind"] = "deco" if back else "use"
	if angry:
		p["label"] = "Дервиш отвернулся от тебя"
	elif told == g.day_n:
		p["label"] = "Дервиш: ещё раз про тайник"
	else:
		p["label"] = "Дать монету дервишу (%d)" % COIN


static func _ask(g, p: Dictionary) -> void:
	var e = p["m"]
	var h = g.hero
	if e == null or e.dead or e.stun > 0.0:
		return
	if curse == g.day_n:
		g._float("...", e.pos + Vector2(-8, -84), Color("c9b9a0"))
		g._say("Дервиш молчит. До завтра.", 3.0)
		return
	if told != g.day_n:
		if g._means() < COIN:
			g._float("Ни монеты", h.pos + Vector2(-36, -100), Color("eabf86"))
			return
		g._pay(COIN)
		told = g.day_n
		g._sfx("coin", p["pos"], 0.0)
		g._fx_coins(p["pos"])
	if found == g.day_n:
		g._say("Дервиш: «Сегодняшний тайник уже пуст. Приходи завтра».", 5.0)
	else:
		g._say("Дервиш: «%s»" % stash_of(g.day_n)[2], 9.0)


# обокрал святого человека: до конца дня вор спотыкается, роняет монеты и шумит
static func _jinx(g, e) -> void:
	curse = g.day_n
	trip = 12.0
	e.jump = 0.45
	g._sfx("rune", e.pos, 0.0)
	g._float("Не будет тебе удачи!", e.pos + Vector2(-80, -96), Color("c8a8ff"))
	g._say("Тучка над головой до завтра: вор будет спотыкаться и ронять монеты.", 6.0)


static func _luck(g, dt: float) -> void:
	var h = g.hero
	if curse != g.day_n or h.dead or h.hide != null or h.ride != null:
		return
	if not h.moving or h.sneaking or h.roll_t > 0.0:
		return
	trip -= dt                     # крадучись под ноги смотришь: беда ждёт только на бегу
	if trip > 0.0:
		return
	trip = randf_range(24.0, 40.0)
	stumble(g)


static func stumble(g) -> void:
	var h = g.hero
	var lost: int = mini(h.coins, 1 + randi() % 3)
	g._pay(lost)
	h.hurt_t = 0.25
	h.kb = Vector2.from_angle(h.face) * 130.0
	g._sfx("body", null, -3.0)
	g.juice.dust(h.pos, 6, Vector2.ZERO, 1.0)
	g._noise(h.pos, 4.0, true)
	if lost > 0:
		g._fx_coins(h.pos)
	g._float("Споткнулся!" if lost == 0 else "Споткнулся! -%d" % lost, h.pos + Vector2(-50, -112), Color("c8a8ff"))


static func _dig(g, p: Dictionary) -> void:
	if found == g.day_n or stash_of(g.day_n)[0] != p["place"]:
		return
	found = g.day_n
	var sum: int = g.runes.coins(g, 45 + randi() % 26)
	g.hero.coins += sum
	g.stat["loot"] += 1
	g._sfx("dig", p["pos"])
	g._sfx("coins", null, 0.0)
	g._fx_coins(p["pos"])
	g._float("Тайник дня: +%d" % sum, p["pos"] + Vector2(-60, -70), Color("f4d03f"))


static func _draw_stash(g, c: CanvasItem, p: Dictionary) -> void:
	if p["kind"] != "use":
		return
	var at: Vector2 = p["pos"]
	c.draw_rect(Rect2(at.x - 15, at.y - 12, 30, 15), Color("20192c"))
	c.draw_rect(Rect2(at.x - 13.5, at.y - 10.5, 27, 7.5), Color("a89a86"))
	c.draw_rect(Rect2(at.x - 13.5, at.y - 3, 27, 4.5), Color("776a60"))
	if fmod(g.time, 2.6) < 0.35:
		c.draw_rect(Rect2(at.x + 6, at.y - 15, 3, 9), Color("ffe08a"))
		c.draw_rect(Rect2(at.x + 3, at.y - 12, 9, 3), Color("ffe08a"))


static func _draw_bowl(c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	Pix.shadow(c, at, 10.0, 0.4)
	c.draw_rect(Rect2(at.x - 9, at.y - 9, 18, 9), Color("20192c"))
	c.draw_rect(Rect2(at.x - 7.5, at.y - 7.5, 15, 6), Color("8a5a32"))
	c.draw_rect(Rect2(at.x - 6, at.y - 9, 12, 3), Color("3a2416"))
	c.draw_rect(Rect2(at.x - 3, at.y - 9, 3, 3), Color("f4d03f"))


# ---------- канатоходец ----------

const HIGH := 96.0                 # высота каната над мостовой

static func _rope(g, a: Vector2, b: Vector2) -> void:
	var things := []
	for v: Vector2 in [a, b]:
		var p: Dictionary = g._prop("post", v.x, v.y, [[Vector2(0, -4), 10.0]], false, "deco")
		p["draw"] = func(c, q): _draw_post(c, q)
		things.append(p)
	var ends := [things[0]["pos"], things[1]["pos"]]
	var e = _man(g, "dorboz", (a.x + b.x) * 0.5, a.y, _balance, {"ends": ends, "dir": 1.0, "things": things, "sway": 0.0})
	e.job["draw"] = func(gm, q): _draw_dorboz(gm, q)
	var styles := ["citizen", "citizen_w", "elder", "citizen2", "citizen_w", "citizen", "citizen2"]
	for k in styles.size():
		var x := lerpf(a.x + 0.9, b.x - 0.9, (k % 4 + (0.5 if k > 3 else 0.0)) / 3.0)
		var m = _man(g, styles[k], x, a.y + (1.5 if k < 4 else 2.3), _gaze, {"gaze": true, "star": e, "k": k})
		m.robbed = false
		m.job["draw"] = func(gm, q): _draw_as(gm, q, "look", int(q.t * 2.0 + q.job["k"]) % 4)


static func _balance(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	if _night(g, e, j["things"]):
		return
	e.state = "cell"
	j["t"] -= dt
	j["sway"] = maxf(0.0, j["sway"] - dt)
	var a: Vector2 = j["ends"][0]
	var b: Vector2 = j["ends"][1]
	e.face = 0.0 if j["dir"] > 0.0 else PI
	if j["t"] > 0.0:
		return                     # замер посреди каната
	e.pos.x += j["dir"] * 34.0 * dt
	if e.pos.x > b.x - 34.0:
		j["dir"] = -1.0
		j["t"] = 1.2
	elif e.pos.x < a.x + 34.0:
		j["dir"] = 1.0
		j["t"] = 1.2
	elif randf() < dt * 0.09:
		j["t"] = 1.8
		j["sway"] = 1.8            # покачнулся, толпа ахает
		if g._in_view(e.pos):
			g._float("Ах!", e.pos + Vector2(randf_range(-120, 90), 0.0), Color("ffe9a0"))


# зеваки задрали головы: ни кражи, ни чужой руки не видят
static func _gaze(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	if not g._is_day() or j["star"].gone or j["star"].dead:
		if g._is_day():
			e.job.erase("run")
			e.job.erase("gaze")
			e.job.erase("draw")
			e.state = "idle"
		else:
			_night(g, e, [])
		return
	e.state = "cell"
	e.alert = maxf(0.0, e.alert - dt * 0.2)
	if e.pos.distance_to(j["home"]) > 10.0:
		g._follow(e, j["home"], 58.0, dt)
		if e.pos.distance_to(j["home"]) < 24.0:
			e.pos = e.pos.move_toward(j["home"], 58.0 * dt)
		return
	var up: Vector2 = j["star"].pos - Vector2(0, HIGH) - e.pos
	e.face = lerp_angle(e.face, up.angle(), minf(1.0, dt * 4.0))


static func _draw_post(c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	Pix.shadow(c, at + Vector2(0, -2), 14.0, 0.45)
	c.draw_rect(Rect2(at.x - 6, at.y - HIGH - 9, 12, HIGH + 9), Color("20192c"))
	c.draw_rect(Rect2(at.x - 4.5, at.y - HIGH - 7.5, 9, HIGH + 6), Color("9a6a3c"))
	c.draw_rect(Rect2(at.x + 1.5, at.y - HIGH - 7.5, 3, HIGH + 6), Color("6e4528"))
	for k in 3:
		c.draw_rect(Rect2(at.x - 6, at.y - 24 - k * 33, 12, 6), [Color("d04434"), Color("f4efe2"), Color("2a8a8a")][k])


static func _draw_dorboz(g, e) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	if e.dead or e.stun > 0.0:
		_draw_as(g, e, "breathe", 0)
		return
	var up := Vector2(0, -HIGH)
	var foot: Vector2 = e.pos + up + Vector2(0, 7.0)
	for part in [[j["ends"][0] + up, foot], [foot, j["ends"][1] + up]]:
		c.draw_line(part[0], part[1], Color("20192c"), 6.0)
		c.draw_line(part[0], part[1], Color("e0c890"), 3.0)
	var f := int(e.t * (2.0 if j["t"] > 0.0 else 6.0)) % 12
	_pose(g, e, "balance", f, HIGH - 12.0, 15.0)
	# шест через обе ладони
	var hand: Vector2 = g._hand("dorboz", "balance", f, e.face, e.pos - Vector2(0, HIGH - 12.0))
	var mid := Vector2(e.pos.x, hand.y)
	var tilt: float = sin(e.t * 2.2) * 0.07 + (sin(e.t * 13.0) * 0.22 if j["sway"] > 0.0 else 0.0)
	var way := Vector2.from_angle(tilt) * 84.0
	c.draw_line(mid - way, mid + way, Color("20192c"), 6.0)
	c.draw_line(mid - way, mid + way, Color("d04434"), 3.0)
	for s in [-1.0, 1.0]:
		c.draw_line(mid + way * s * 0.8, mid + way * s, Color("f2c230"), 3.0)


# ---------- водонос ----------

static func _saqqo(g, way: Array) -> void:
	var pts := []
	for v: Vector2 in way:
		pts.append((v + g.build_off) * TS)
	var e = _man(g, "saqqo", way[0].x, way[0].y, _carry, {"way": pts, "i": 1, "next": randf_range(3.0, 7.0), "pools": [], "n": 0})
	for k in 3:
		var w: Dictionary = g._prop("spill", way[0].x, way[0].y, [], false, "deco", {"wet": 0.0, "wide": 1.0, "slid": {}})
		w["draw"] = func(c, q): pass
		e.job["pools"].append(w)
	var p := Places._use(g, "saqqo_spot", way[0].x, way[0].y, [], "Толкнуть водоноса", _push)
	p["m"] = e
	p["draw"] = func(_c, _q): pass
	e.job["spot"] = p
	e.job["draw"] = func(gm, q): _draw_as(gm, q, "pour" if q.job["step"] == "pour" else "breathe", int((1.6 - q.job["t"]) * 5.0) % 8 if q.job["step"] == "pour" else int(q.t * 5.0) % 16)


static func _carry(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	if _night(g, e, j["pools"] + [j["spot"]]):
		return
	e.state = "cell"
	j["cry"] = maxf(0.0, j["cry"] - dt)
	var p: Dictionary = j["spot"]
	p["pos"] = e.pos + Vector2(0, 2)
	p["kind"] = "use" if j["cry"] <= 0.0 else "deco"
	if j["step"] == "pour":
		j["t"] -= dt
		if j["t"] < 0.8 and not j.get("out", false):
			j["out"] = true
			spill(g, e, e.pos + Vector2.from_angle(e.face) * 34.0, 1.0)
		if j["t"] <= 0.0:
			j["step"] = ""
		return
	j["next"] -= dt
	if j["next"] <= 0.0:
		# прибить пыль: плеснул под ноги и пошёл дальше
		j["next"] = randf_range(8.0, 13.0)
		j["step"] = "pour"
		j["t"] = 1.6
		j["out"] = false
		return
	if g._follow(e, j["way"][j["i"]], 50.0, dt):
		j["i"] = (j["i"] + 1) % j["way"].size()


# лужа: у водоноса их три, старая высыхает первой
static func spill(g, e, at: Vector2, big: float) -> Dictionary:
	var j: Dictionary = e.job
	var w: Dictionary = j["pools"][j["n"] % 3]
	j["n"] += 1
	w["pos"] = at
	w["wet"] = WET
	w["wide"] = big
	w["slid"] = {}
	g._sfx("splash", at, -4.0 if big < 1.5 else 3.0)
	return w


static func _push(g, p: Dictionary) -> void:
	var e = p["m"]
	if e.dead or e.stun > 0.0:
		return
	e.job["cry"] = 14.0
	e.job["step"] = ""
	e.jump = 0.45
	spill(g, e, e.pos + (e.pos - g.hero.pos).normalized() * 26.0, 1.7)
	g._float("Эй! Моя вода!", e.pos + Vector2(-56, -106), Color("9fd8f0"))
	g._fx_burst(e.pos + Vector2(0, -20), 14, Color("7fc8ea"), 170.0, 0.5)
	g._noise(e.pos, 3.0, true)


static func _pools(g, dt: float) -> void:
	for p in g.props:
		if not p.has("wet") or p["wet"] <= 0.0:
			continue
		p["wet"] -= dt
		for e in g.enemies:
			# бежит за вором, под ноги не смотрит
			if e.dead or e.stun > 0.0 or e.state != "chase" or g._is_civ(e) or e.job.has("brain") or p["slid"].has(e):
				continue
			var off: Vector2 = e.pos - p["pos"]
			if Vector2(off.x, off.y * 1.6).length() < 40.0 * p["wide"]:
				p["slid"][e] = true
				e.stun = 2.0
				e.windup = 0.0
				e.kb = Vector2.from_angle(e.face) * 170.0
				g._sfx("body", e.pos)
				g._sfx("splash", e.pos)
				g._fx_burst(e.pos, 8, Color("7fc8ea"), 130.0, 0.4)
				g._float("Шлёп!", e.pos + Vector2(-26, -110), Color("9fd8f0"))


static func _draw_spill(g, c: CanvasItem, p: Dictionary) -> void:
	if p["wet"] <= 0.0:
		return
	var a := clampf(p["wet"] / 6.0, 0.0, 1.0) * clampf((WET - p["wet"]) * 5.0, 0.2, 1.0)
	var k: float = p["wide"] * 1.0
	var at: Vector2 = p["pos"]
	for q in [[0.0, 0.0, 40.0, 0.55], [26.0, 8.0, 20.0, 0.55], [-28.0, -5.0, 17.0, 0.55]]:
		c.draw_set_transform(at + Vector2(q[0], q[1]) * k, 0.0, Vector2(1.0, 0.5))
		c.draw_circle(Vector2.ZERO, q[2] * k, Color(0.16, 0.30, 0.42, q[3] * a))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for q in 3:
		var x: float = (-20.0 + q * 18.0) * k
		var gl: float = 0.35 + 0.3 * sin(g.time * 2.0 + q * 2.1)
		c.draw_rect(Rect2(roundf(at.x + x), roundf(at.y - 6.0 + (q % 2) * 7.0), 12.0 * k, 3.0), Color(0.8, 0.95, 1.0, gl * a))


# ---------- старик на осле ----------

static func _rider(g) -> void:
	var at: Vector2 = LANE[0] - Vector2(g.build_off)
	var ends := [LANE[0] * TS, LANE[1] * TS]
	var p: Dictionary = g._prop("donkey", at.x, at.y, [], false, "deco", {"animal": "donkey", "owner": "Старик Бобо-Карим", "label": "осла, пока старик дремлет", "time": 1.6, "way": 1.0, "ride": true})
	var e = _man(g, "elder", at.x, at.y, _ride, {"ends": ends, "ass": p, "step": "ride", "i": 1, "wait": 0.0, "yield": false})
	p["m"] = e
	p["use"] = _beg
	p["draw"] = func(c, q): _draw_ass(g, c, q)
	e.job["draw"] = func(gm, q):
		if q.job["step"] in ["nap", "lost"]:
			_draw_as(gm, q, "doze" if q.job["step"] == "nap" else "breathe", int(q.t * 0.8) % 2 if q.job["step"] == "nap" else int(q.t * 5.0) % 16)


static func _ride(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var p: Dictionary = j["ass"]
	if _night(g, e, [p]):
		return
	e.state = "cell"
	j["cry"] = maxf(0.0, j["cry"] - dt)
	var h = g.hero
	match j["step"]:
		"ride":
			p["ride"] = true
			p["cols"] = [[Vector2(0, -4), 30.0]]
			p["kind"] = "use"
			p["label"] = "Попросить старика дать дорогу"
			var to: Vector2 = j["ends"][j["i"]]
			var way: Vector2 = to - p["pos"]
			var gap: Vector2 = h.pos - p["pos"]
			j["wait"] = maxf(0.0, j["wait"] - dt)
			# вор прямо перед мордой: осёл встал и ни с места
			var shut: bool = not h.dead and gap.length() < 78.0 and gap.dot(way) > 0.0
			p["go"] = not shut and j["wait"] <= 0.0
			if shut and j["cry"] <= 0.0 and h.moving:
				j["cry"] = 7.0
				g._float("Куда спешишь, сынок?", e.pos + Vector2(-86, -120), Color("eadfc4"))
			if p["go"]:
				p["way"] = signf(way.x)
				p["pos"] = p["pos"].move_toward(to, (92.0 if j["yield"] else 40.0) * dt)
			e.pos = p["pos"] + Vector2(0, -1)
			if p["pos"].distance_to(to) < 2.0:
				j["i"] = 1 - j["i"]
				j["yield"] = false
				j["step"] = "nap"
				j["t"] = 16.0
				e.pos = p["pos"] + Vector2(-p["way"] * 42.0, 14.0)
				e.face = PI / 2.0
		"nap":
			# слез размять спину и задремал: осёл сам по себе
			p["ride"] = false
			p["go"] = false
			p["cols"] = []
			p["kind"] = "animal"
			p["label"] = "осла, пока старик дремлет"
			j["t"] -= dt
			if p["taken"]:
				j["step"] = "lost"
				j["t"] = 4.0
			elif j["t"] <= 0.0 and h.steal == null:
				j["step"] = "ride"
		"lost":
			j["t"] -= dt
			if j["t"] <= 0.0 and not j.get("told", false):
				j["told"] = true
				e.jump = 0.45
				g._float("Мой осёл! Где мой осёл?!", e.pos + Vector2(-90, -112), Color("ff9a7a"))
				if h.pos.distance_to(e.pos) < 420.0 and not g._hero_hidden():
					g._sfx("thief", e.pos, 0.0)
					g._alarm(h.pos, 9.0, e)


static func _beg(g, p: Dictionary) -> void:
	var j: Dictionary = p["m"].job
	if j["step"] != "ride" or p["m"].dead:
		return
	# разворачивается туда, где вора нет, и освобождает улочку
	j["i"] = 0 if g.hero.pos.x > p["pos"].x else 1
	j["yield"] = true
	j["wait"] = 0.6
	j["cry"] = 6.0
	g._float("Иду, иду... Но, мой хороший!", p["pos"] + Vector2(-110, -120), Color("eadfc4"))
	g._sfx("donkey", p["pos"], -4.0)


static func _draw_ass(g, c: CanvasItem, p: Dictionary) -> void:
	if p["taken"]:
		return
	Pix.shadow(c, p["pos"] + Vector2(0, -2), 34.0, 0.45)
	var anim := "idle"
	if p["ride"]:
		anim = "ride" if p.get("go", false) else "wait"
	ass(c, anim, int(g.time * (7.0 if anim == "ride" else 4.0)), p["pos"], Vector2(p["way"], 0.0))


# без лент (F2) осёл рисуется кодом
static func ass(c: CanvasItem, anim: String, f: int, at: Vector2, look: Vector2) -> void:
	if Mob.draw(c, "donkey", anim, f, at, look):
		return
	var s := -1.0 if look.x < 0.0 else 1.0
	var step := 3.0 if anim in ["walk", "ride"] and f % 2 == 0 else 0.0
	var fur := Color("8d8078")
	for q in [[-24, -48, 48, 24, fur], [18, -72, 21, 24, fur], [33, -63, 12, 12, Color("d8cdbf")], [21, -90, 6, 18, fur], [30, -87, 6, 15, fur], [-21 + step, -24, 9, 24, fur.darkened(0.2)], [12 - step, -24, 9, 24, fur.darkened(0.2)], [-9, -51, 21, 12, Color("a8324a")]]:
		c.draw_rect(Rect2(at.x + (q[0] if s > 0.0 else -q[0] - q[2]), at.y + q[1], q[2], q[3]), q[4])


# ---------- дети со змеем ----------

static var kids: Array = []


static func _kite(g, x: float, y: float) -> void:
	var boy = _man(g, "boy", x, y, _fly)
	var girl = _man(g, "girl", x + 1.6, y + 0.4, _fly)
	var p := Places._use(g, "kids_spot", x + 0.8, y + 0.3, [], "", _treat)
	p["m"] = boy
	p["who"] = [boy, girl]
	kids = [boy, girl]
	p["draw"] = func(_c, _q): pass
	var reel: Dictionary = g._prop("reel", x - 1.5, y + 0.7, [], false, "loot", {"label": "Запасного змея", "value": 9, "time": 0.8})
	reel["draw"] = func(c, q): _draw_reel(c, q)
	for e in [boy, girl]:
		e.job["pair"] = [boy, girl]
		e.job["spot"] = p
		e.job["reel"] = reel
	boy.job["draw"] = func(gm, q): _draw_boy(gm, q)
	girl.job["draw"] = func(gm, q): _draw_as(gm, q, "look" if foes != gm.day_n else "point", int(q.t * 2.0) % 4)


static func _fly(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var boy: bool = e == j["pair"][0]
	if _night(g, e, [j["spot"], j["reel"]] if boy else []):
		return
	e.state = "cell"
	j["cry"] = maxf(0.0, j["cry"] - dt)
	var h = g.hero
	var see: bool = not h.dead and e.pos.distance_to(h.pos) < 330.0 and not g._hero_hidden()
	e.face = lerp_angle(e.face, (h.pos - e.pos).angle() if foes == g.day_n and see else -0.55, minf(1.0, dt * 5.0))
	if not boy:
		return
	var p: Dictionary = j["spot"]
	if foes == g.day_n:
		p["kind"] = "deco"
		if see and j["cry"] <= 0.0:
			j["cry"] = 9.0
			e.jump = 0.45
			j["pair"][1].jump = 0.45
			g._sfx("thief", e.pos, 0.0)
			g._float("Вор! Вон он, вор!", e.pos + Vector2(-70, -100), Color("ff6a5a"))
			g._alarm(h.pos, 12.0, e)
		return
	if j["reel"]["taken"]:
		foes = g.day_n
		pals = 0
		j["cry"] = 1.2
		g._float("Отдай змея!", e.pos + Vector2(-50, -100), Color("ff9a7a"))
		return
	p["kind"] = "use"
	if pals == g.day_n:
		p["label"] = "Дети: мы смотрим за стражей!"
	elif h.treats > 0:
		p["label"] = "Угостить детей лепёшкой (%d)" % h.treats
	else:
		p["label"] = "Дети запускают змея. Любят лепёшки"


static func _treat(g, p: Dictionary) -> void:
	var h = g.hero
	var e = p["m"]
	if pals == g.day_n:
		g._float("Свистнем, если что!", e.pos + Vector2(-76, -100), Color("ffe9a0"))
		return
	if h.treats <= 0:
		g._float("А лепёшка есть?", e.pos + Vector2(-60, -100), Color("ffe9a0"))
		return
	h.treats -= 1
	pals = g.day_n
	whistle = 0.0
	g._sfx("eat", null, 0.0)
	g._float("Спасибо! Мы посторожим!", e.pos + Vector2(-90, -100), Color("7ee0a0"))
	g._say("Дети со змеем до вечера свистят, когда к тебе идёт стража махалли.", 5.0)


# свист: ближний стражник, которого вор может не видеть, получает над головой метку
static func _watch(g, dt: float) -> void:
	whistle = maxf(0.0, whistle - dt)
	spy_t = maxf(0.0, spy_t - dt)
	if pals != g.day_n or g.town == null or not g._is_day() or g.lvl.key != "mahalla" or g.hero.dead or whistle > 0.0:
		return
	if not kids.is_empty() and kids.all(func(e): return e.dead or e.stun > 0.0):
		return      # свистеть некому
	var best = null
	var bd := 560.0
	for e in g.enemies:
		if e.dead or e.gang or g._is_civ(e) or e.stun > 0.0 or e.state == "chase":
			continue
		var d: float = e.pos.distance_to(g.hero.pos)
		if d < bd and d > 90.0:
			bd = d
			best = e
	if best == null:
		return
	whistle = 9.0
	spy = best
	spy_t = 5.0
	var off: Vector2 = best.pos - g.hero.pos
	var side := ("справа" if off.x > 0.0 else "слева") if absf(off.x) > absf(off.y) else ("снизу" if off.y > 0.0 else "сверху")
	g._sfx("whistle", null, 0.0)
	g._float("Фью-ю! Стража %s!" % side, g.hero.pos + Vector2(-70, -124), Color("ffe9a0"))


static func _draw_boy(g, e) -> void:
	if e.dead or e.stun > 0.0 or e.jump > 0.0 or foes == g.day_n:
		_draw_as(g, e, "point", int(e.t * 3.0) % 2)
		return
	var f := int(e.t * 5.0) % 8
	_pose(g, e, "fly", f)
	var c: CanvasItem = g.world
	var hand: Vector2 = g._hand("boy", "fly", f, e.face, e.pos)
	var at: Vector2 = e.pos + Vector2(120.0 + sin(e.t * 0.9) * 26.0, -250.0 + sin(e.t * 1.7) * 14.0)
	var was := hand
	for k in range(1, 9):
		var t := k / 8.0
		var q := hand.lerp(at, t) + Vector2(0.0, 26.0 * sin(t * PI))
		c.draw_line(was, q, Color(0.96, 0.92, 0.82, 0.75), 1.5)
		was = q
	if not Mob.draw(c, "kite", "soar", int(e.t * 6.0), at + Vector2(0, 40), Vector2.DOWN):
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -30), at + Vector2(21, 0), at + Vector2(0, 33), at + Vector2(-21, 0)]), Color("d04434"))
		c.draw_line(at + Vector2(0, -30), at + Vector2(0, 33), Color("f2c230"), 3.0)


static func _draw_reel(c: CanvasItem, p: Dictionary) -> void:
	if p["taken"]:
		return
	var at: Vector2 = p["pos"]
	Pix.shadow(c, at + Vector2(0, -2), 18.0, 0.4)
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-24, -9), at + Vector2(0, -24), at + Vector2(27, -9), at + Vector2(0, 3)]), Color("20192c"))
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-20, -9), at + Vector2(0, -21), at + Vector2(23, -9), at + Vector2(0, 0)]), Color("2a8a8a"))
	c.draw_line(at + Vector2(-20, -9), at + Vector2(23, -9), Color("f2c230"), 3.0)
	c.draw_line(at + Vector2(23, -9), at + Vector2(34, -3), Color("d04434"), 3.0)


# ---------- каждый кадр ----------

static func update(g, dt: float) -> void:
	for p in g.props:
		if p["name"] == "day_stash":
			p["kind"] = "use" if found != g.day_n and stash_of(g.day_n)[0] == p["place"] else "deco"
	_pools(g, dt)
	if not g.Chapter.calm(g):
		_luck(g, dt)
		_watch(g, dt)


# лужи лежат на земле, под ногами у всех
static func draw_low(g, c: CanvasItem) -> void:
	for p in g.props:
		if p.has("wet"):
			_draw_spill(g, c, p)


static func draw_over(g, c: CanvasItem) -> void:
	if spy_t > 0.0 and spy != null and not spy.dead and not spy.gone:
		var at: Vector2 = spy.pos + Vector2(0, -126 + sin(g.time * 6.0) * 4.0)
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -18), at + Vector2(13, 0), at + Vector2(0, 20), at + Vector2(-13, 0)]), Color("20192c"))
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -14), at + Vector2(9, 0), at + Vector2(0, 15), at + Vector2(-9, 0)]), Color("ff7a4a"))
	if curse == g.day_n and not g.hero.dead and g.hero.hide == null:
		var o: Vector2 = g.hero.pos + Vector2(sin(g.time * 1.3) * 5.0, -112.0)
		for q in [[-16, -6, 32, 12], [-10, -12, 15, 9], [2, -10, 12, 9]]:
			c.draw_rect(Rect2(o + Vector2(q[0] - 1.5, q[1] - 1.5), Vector2(q[2] + 3, q[3] + 3)), Color("20192c"))
		for q in [[-16, -6, 32, 12], [-10, -12, 15, 9], [2, -10, 12, 9]]:
			c.draw_rect(Rect2(o + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color("5a4c7a"))
		for k in 3:
			var y := fmod(g.time * 40.0 + k * 9.0, 24.0)
			c.draw_rect(Rect2(o.x - 10.0 + k * 9.0, o.y + 8.0 + y, 1.5, 6.0), Color(0.62, 0.62, 0.95, 1.0 - y / 24.0))
