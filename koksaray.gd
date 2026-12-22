extends RefCounted
# Кок-Сарай, темница. Каждый день в трёх камерах сидят трое из пяти узников.
# Своя уловка места: выпусти узника, и он сам пойдёт и сделает своё дело.
# Ключи висят на поясе тюремщика: вытащи со спины, забери у поверженного или вскрой замок отмычкой.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")

# act — что делает на воле, to — где (клетки места)
const LIST := [
	{"who": "Кузнец", "style": "smith", "act": "chest", "say": "Собью замок казны!", "to": Vector2(10.5, 9.5)},
	{"who": "Борец", "style": "cook", "act": "fist", "say": "Уложу щитоносца у казны!", "to": Vector2(10.5, 12.5)},
	{"who": "Старик", "style": "elder", "act": "stash", "say": "Мой тайник в казарме, бери!", "to": Vector2(6.5, 36.5)},
	{"who": "Зодчий", "style": "citizen", "act": "way", "say": "Здесь есть ход в казну!", "to": Vector2(57.5, 20.5)},
	{"who": "Разбойник", "style": "bandit", "act": "lure", "say": "Уведу стражу за собой!", "to": Vector2(32.5, 34.5)},
]
const DOORS := [50.5, 54.5, 58.5]     # середины дверей, решётка стоит на y = BARS
const BARS := 10.0
const EXIT := Vector2(32.5, 44.5)
const PLATE := Vector2(58.4, 21.6)
const RUN := 165.0


# кто сидит сегодня: номера из LIST
static func today(day: int) -> Array:
	return [posmod(day, 5), posmod(day + 2, 5), posmod(day + 4, 5)]


static func board(g) -> String:
	var names := today(g.day_n).map(func(k): return String(LIST[k]["who"]).to_lower())
	return "Сегодня в темнице: %s." % ", ".join(names)


# ---------- расстановка ----------

static func fill(g) -> void:
	for x: float in [52.0, 56.0]:
		var cols := []
		for k in 9:
			cols.append([Vector2(0, -8 - k * 21), 11.0])
		g._prop("cell_wall", x, BARS, cols, true, "deco")
	for k in 12:
		if not (48.5 + k) in DOORS:
			g._prop("bars", 48.5 + k, BARS, [[Vector2(0, -6), 25.0]], false, "deco")
	var who := today(g.day_n)
	for k in 3:
		var d: Dictionary = LIST[who[k]]
		var e = g._civ("citizen", d["style"], (Vector2(DOORS[k] - 0.5, 8.4) + g.build_off) * TS)
		e.face = PI / 2.0
		e.state = "cell"
		e.robbed = true                  # карманы пусты, и торговать ему нечем
		e.offer = {"done": true}
		e.job = {"run": prisoner, "cell": k, "n": who[k], "step": "locked", "org": g.build_off, "wait": 0.0, "look": 0.0, "seen": [], "called": false}
		var p := Places._use(g, "cell_door", DOORS[k], BARS, [[Vector2(0, -6), 25.0]], "", _door)
		p["man"] = e
		p["open"] = false
		p["draw"] = func(c, q): _draw_door(g, c, q)
		_label(g, p)
		if d["act"] == "way":
			g._prop("stash", PLATE.x, PLATE.y, [], false, "deco", {"plate": true})
	# тюремщик ходит мимо камер, ключи на поясе
	var boss = g._enemy("guard", 50.5, 12.5, [Vector2(50.5, 12.5), Vector2(58.5, 12.5), Vector2(58.5, 19.5), Vector2(50.5, 19.5)])
	boss.style = "captain"
	boss.wid = "sabre"
	boss.job = {"keys": true}
	g._prop("table", 54.0, 16.4, [[Vector2(0, -8), 30.0]])
	g._prop("bones", 51.4, 7.4, [], false, "deco")
	g._prop("bones", 58.8, 7.2, [], false, "deco")
	Places._box(g, [Vector2(49.0, 22.6)], "barrel", 16.0)
	Places._hide(g, 50.4, 22.6)
	Places._loot(g, "scrolls", 59.0, 15.6, "Списки узников", 16, 1.0, 14.0)


static func _label(g, p: Dictionary) -> void:
	p["label"] = "%s: %s" % ["Выпустить" if g.hero.cellkeys else "Вскрыть замок", String(LIST[p["man"].job["n"]]["who"]).to_lower()]


static func _draw_door(g, c: CanvasItem, p: Dictionary) -> void:
	if not p["open"]:
		_label(g, p)
	Pix.spr(c, "cell_door", p["pos"], 3, 1 if p["open"] else 0)


# ---------- ключи и двери ----------

static func _door(g, p: Dictionary) -> void:
	if g.hero.cellkeys:
		unlock(g, p)
		return
	g.hero.pick = {"obj": p, "pins": 3, "cur": 0, "pos": 0.0, "dir": 1.0, "speed": 1.05, "zone": randf_range(0.3, 0.7), "fails": 0, "flash": 0.0}
	g.hero.face = -PI / 2.0


static func keys(g) -> void:
	g.hero.cellkeys = true
	g._sfx("click", null, -2.0)
	g._float("Ключи темницы!", g.hero.pos + Vector2(-60, -90), Color("f4d03f"))


# тюремщик упал: ключи лежат рядом
static func drop_keys(g, e) -> void:
	e.robbed = true
	var p := Places._use(g, "keyring", 0.0, 0.0, [], "Взять ключи темницы", func(gm, q):
		q["taken"] = true
		q["gone"] = true
		keys(gm))
	p["pos"] = e.pos + Vector2(-20, 10)
	p["draw"] = func(c, q):
		if not q["taken"]:
			c.draw_circle(q["pos"] + Vector2(0, -6), 18.0, Color(1, 0.9, 0.5, 0.12 + 0.08 * sin(g.time * 5.0)))
			Pix.spr(c, "keyring", q["pos"], 3)


static func unlock(g, p: Dictionary) -> void:
	p["open"] = true
	p["kind"] = "deco"
	p["cols"] = []
	var t: Vector2i = g.lvl.tile_of(p["pos"])
	for y in range(t.y - 2, t.y + 2):
		g.lvl.astar.set_point_solid(Vector2i(t.x, y), false)
	g._sfx("hatch", p["pos"], -4.0)
	g._noise(p["pos"], 1.5, true)
	var e = p["man"]
	if e.dead:
		return
	e.job["step"] = "go"
	e.jump = 0.45
	g.streets.rep = mini(10, g.streets.rep + 1)
	g._float(LIST[e.job["n"]]["say"], e.pos + Vector2(-90, -100), Color("cfe8ff"))


# ---------- узник ----------

# зовут из _update_citizen каждый кадр, пока узник рядом
static func prisoner(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var d: Dictionary = LIST[j["n"]]
	e.state = "cell"
	match j["step"]:
		"locked":
			var near: bool = e.pos.distance_to(g.hero.pos) < 190.0 and not g._hero_hidden()
			e.face = lerp_angle(e.face, (g.hero.pos - e.pos).angle() if near else PI / 2.0, minf(1.0, dt * 5.0))
			if near and not j["called"]:
				j["called"] = true
				g._float("Выпусти!", e.pos + Vector2(-34, -100), Color("cfe8ff"))
		"go":
			_spotted(g, e, d["act"] == "lure")
			var foe = _foe(g) if d["act"] == "fist" else null
			var to: Vector2 = foe.pos if foe != null else (d["to"] + j["org"]) * TS
			if g._follow(e, to, RUN, dt) or foe != null and e.pos.distance_to(to) < 46.0:
				j["step"] = "do"
				j["wait"] = 0.35 if d["act"] in ["fist", "lure"] else 1.3
		"do":
			e.anim = "steal"
			j["wait"] -= dt
			if j["wait"] <= 0.0:
				_deed(g, e, d["act"])
				j["step"] = "leave"
				j["wait"] = 9.0 if d["act"] == "lure" else 0.0
		"leave":
			_spotted(g, e, d["act"] == "lure")
			if g._follow(e, (EXIT + j["org"]) * TS, RUN, dt):
				# разбойник ждёт у ворот, пока стража не подбежит
				j["wait"] -= dt
				if j["wait"] <= 0.0 or _close_guard(g, e):
					j["step"] = "gone"
					e.gone = true
					g.folk._go_home(e, 90.0)


static func _close_guard(g, e) -> bool:
	for o in g.enemies:
		if not o.dead and not g._is_civ(o) and o.pos.distance_to(e.pos) < 90.0:
			return true
	return false


# стража видит беглеца и бежит за ним, а не за вором. Разбойника слышно издалека
static func _spotted(g, e, loud: bool) -> void:
	var j: Dictionary = e.job
	j["look"] -= 1.0
	if j["look"] > 0.0:
		return
	j["look"] = 25.0
	for o in g.enemies:
		if o.dead or o.stun > 0.0 or o.gang or g._is_civ(o) or not o.state in ["patrol", "look", "investigate"]:
			continue
		if o.pos.distance_to(e.pos) > (620.0 if loud else 260.0) or not loud and not g._los(o.pos, e.pos):
			continue
		o.state = "investigate"
		o.noise_pos = e.pos
		o.look_t = 0.0
		o.alert = maxf(o.alert, 0.4)
		if not o in j["seen"]:
			j["seen"].append(o)
			g._float("Стой!", o.pos + Vector2(-24, -100), Color("ffb08a"))


# щитоносец казны
static func _foe(g):
	for o in g.town.cell_of("koksaray")["people"]:
		if o.job.has("vault") and not o.dead and not o.gone and o.stun <= 0.0:
			return o
	return null


static func _deed(g, e, act: String) -> void:
	var org: Vector2 = e.job["org"]
	match act:
		"chest":
			for p in g.town.cell_of("koksaray")["props"]:
				if p["kind"] == "keychest" and not p["taken"]:
					p["pins"] = 1
					p["speed"] = 0.8
					g._sfx("scrape", p["pos"], 0.0)
					g._fx_burst(p["pos"] + Vector2(0, -20), 10, Color("ffd27a"), 140.0, 0.4)
					g._float("Замок сбит!", p["pos"] + Vector2(-50, -80), Color("7ee0a0"))
		"fist":
			var foe = _foe(g)
			if foe != null and foe.pos.distance_to(e.pos) < 80.0:
				foe.stun = 25.0
				foe.windup = 0.0
				foe.state = "patrol"
				foe.alert = 0.0
				g._sfx("thud", foe.pos, 0.0)
				g._float("Бум!", foe.pos + Vector2(-20, -100), Color("ffe08a"))
		"stash":
			g.build_off = org
			Places._loot(g, "coinpile", 6.0, 37.6, "Тайник узника", 90, 0.8)
			g.build_off = Vector2.ZERO
			g._sfx("coin", e.pos, -4.0)
		"way":
			for p in g.town.cell_of("koksaray")["props"]:
				if p.has("plate"):
					p["gone"] = true
					p["taken"] = true
			g.build_off = org
			Places._way(g, "stash", PLATE, "Ход в казну", "stash", Vector2(14.4, 18.4), "Ход в темницу")
			g.build_off = Vector2.ZERO
			for p in g.props:
				if p["name"] == "stash" and p.has("to"):
					p["open"] = true
			g._sfx("hatch", e.pos, 0.0)


# для снимков: вор с ключами у камер, все трое выпущены столько-то секунд назад (0 — ещё сидят)
static func demo(g, sec: float) -> void:
	g.hero.pos = (g.town.cell_off("koksaray") + Vector2(54.5, 12.0)) * TS
	g.hero.face = -PI / 2.0
	g.town.tick = 0.0
	g.town.stream(g, 1.0)
	g.hero.cellkeys = sec > 0.0
	for e in g.enemies:
		if e.job.has("keys"):
			e.pos += Vector2(330, 300)
			e.face = 0.0
	if sec > 0.0:
		for p in g.props:
			if p["name"] == "cell_door":
				unlock(g, p)
		for i in int(sec * 30.0):
			for e in g.enemies:
				if e.job.has("cell"):
					prisoner(g, e, 1.0 / 30.0)
	g.title_t = 0.0
