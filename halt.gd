extends RefCounted
# Привал между ярусами: безопасная контрольная точка. Врагов нет, найденное до неё уже не пропадёт.
# Слева Джура-уста: закалка, починка и полки за монеты. Посередине три камня черт: одна черта даром. Справа свитки: один навык даром.
# Между ними Бобо Собир: меняет очки талантов на то, что останется навсегда (stars.gd).
# Черты и навыки живут, пока вор внизу: поднялся или погиб — всё сначала. Навыков с собой не больше трёх.
# Одолел хозяина логова — у колодца появится короткий спуск сразу к привалу за ним.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const Strata := preload("res://strata.gd")
const Stars := preload("res://stars.gd")
const BOX := Rect2i(20, 26, 30, 11)
const NET := 100                 # общий ярус по сети: привал после пятого — сто пятый
const WEAR := 3                  # навыков разом
const TOP := 6                   # выше шестой ступени черта не растёт
const NAME := "Привал"

const TRAITS := {
	"zor": {"name": "Сила", "hue": Color("ff7a62"), "frame": 0, "tip": "удар крепче", "more": ["каждый второй удар сильнее на 1", "каждый удар сильнее на 1", "+1, а каждый второй на 2", "каждый удар сильнее на 2", "+2, а каждый второй на 3", "каждый удар сильнее на 3"]},
	"chaq": {"name": "Ловкость", "hue": Color("7ae0a0"), "frame": 1, "tip": "бег на 4% быстрее, перекат на 10% чаще", "more": []},
	"chid": {"name": "Стойкость", "hue": Color("7ab8f4"), "frame": 2, "tip": "+1 сердце и полное лечение", "more": []},
}
const SKILLS := {
	"echo": {"name": "Эхо клинка", "tip": "каждый пятый удар расходится кругом", "hue": Color("ffe08a")},
	"after": {"name": "Из переката", "tip": "первый удар после переката сильнее на 2", "hue": Color("8af0d0")},
	"trail": {"name": "Горячий след", "tip": "перекат оставляет огонь", "hue": Color("ff9a4a")},
	"skin": {"name": "Каменная кожа", "tip": "раз в 15 секунд удар не ранит", "hue": Color("c8d4e4")},
	"finish": {"name": "Последний удар", "tip": "враг, у кого меньше четверти сил, падает сразу", "hue": Color("ff6a7a")},
	"rage": {"name": "Кураж", "tip": "после победы 4 секунды бьёшь сильнее и бежишь быстрее", "hue": Color("ffb03a")},
	"breath": {"name": "Второе дыхание", "tip": "раз за ярус смертельный удар оставит два сердца", "hue": Color("ff9ad0")},
	"nose": {"name": "Чутьё", "tip": "видишь весь ярус на карте и узнаёшь сундук-оборотень", "hue": Color("b89af4")},
}
# знаки 9×9: в камне и на свитке
const SIGNS := {
	"zor": ["..##.##..", ".#######.", ".#######.", ".########", ".########", "..#######", "...#####.", "...####..", "...####.."],
	"chaq": ["..###....", "..###....", "..###....", "..####...", "..######.", "..#######", "..#######", "..##...##", "........."],
	"chid": [".##...##.", "####.####", "#########", "#########", "#########", ".#######.", "..#####..", "...###...", "....#...."],
	"echo": ["..#####..", ".#.....#.", "#..###..#", "#.#...#.#", "#.#.#.#.#", "#.#...#.#", "#..###..#", ".#.....#.", "..#####.."],
	"after": [".....##..", "...####..", "..##.##..", ".##......", ".##..#...", ".##.##...", "..#####..", "....##...", ".....#..."],
	"trail": ["....#....", "...##....", "...###...", "..####.#.", ".####.##.", ".###.###.", ".##...##.", ".##...##.", "..#####.."],
	"skin": ["#########", "#...#...#", "#...#...#", "#########", "#.#...#.#", "#.#...#.#", "#########", ".#..#..#.", "..#####.."],
	"finish": ["#.......#", ".#.....#.", "..#...#..", "...#.#...", "....#....", "...#.#...", ".##...##.", ".##...##.", "#.......#"],
	"rage": ["....#....", "...###...", "..#####..", ".###.###.", "###...###", "....#....", "...###...", "..#####..", ".###.###."],
	"breath": [".##...##.", "#..#.#..#", "#...#...#", "#.......#", "#..#.#..#", ".#..#..#.", "..#...#..", "...#.#...", "....#...."],
	"nose": [".........", "..#####..", ".#.....#.", "#..###..#", "#..###..#", "#..###..#", ".#.....#.", "..#####..", "........."],
}

static var on := false           # вор сейчас на привале
static var traits := {}          # черта -> ступень
static var skills: Array = []    # навыки, старший первым
static var gifts := 0             # сколько черт ещё можно взять здесь
static var scrolls := 0          # и сколько навыков
static var hearts := 0           # сердца от «Стойкости»
static var after := 0.0          # недавно был перекат
static var rage := 0.0
static var skin := 0.0           # сколько осталось ждать каменной коже
static var saved := false        # второе дыхание на этом ярусе уже было
static var beat := 0
static var trail: Array = []     # {pos, t, hit}


static func reset() -> void:
	on = false
	traits = {}
	skills = []
	gifts = 0
	scrolls = 0
	hearts = 0
	after = 0.0
	rage = 0.0
	skin = 0.0
	saved = false
	beat = 0
	trail = []
	Stars.sips = 0


# спуск начался: что вор уже умеет
static func begin(g) -> void:
	reset()
	Stars.refill(g)
	if Stars.lv(g, "start") > 0:
		traits["zor"] = 1
	if Stars.lv(g, "start") > 1:
		traits["chid"] = 1
		hearts = 1
		g.hero.max_hp += 1
		g.hero.hp += 1


static func wear(g) -> int:
	return WEAR + Stars.lv(g, "fourth")


# кончился спуск: черты остались внизу
static func forget(g) -> void:
	if hearts > 0:
		g.hero.max_hp -= hearts
		g.hero.hp = clampi(g.hero.hp, 1, g.hero.max_hp)
	reset()


# ---------- короткий спуск ----------

# привал за последним побеждённым хозяином: 3, 6, 9… или 0
static func short_way(g) -> int:
	return maxi(0, (g.Talents.deepest - 1) / 3 * 3)


# ---------- сборка ----------

static func draft(D) -> void:
	var r := {"id": 4, "box": BOX, "kind": "halt", "bars": [], "foes": [], "waves": 0, "step": "open", "t": 0.0}
	D.rooms = [r]
	var b := BOX
	D.plan = {"look": "deep", "strata": Strata, "layer": "halt", "solid": [], "ariks": [], "rooms": [[b.position.x, b.position.y, b.size.x, b.size.y, 5, "deep"]], "halls": [],
		"carpets": [[b.position.x + 12, b.position.y + 4, 6, 4, 1], [b.position.x + 21, b.position.y + 4, 7, 4, 1]], "gate": Vector2i(-9, -9), "start": Vector2(b.position) + Vector2(15.0, 8.6),
		"bell": Vector2(-9, -9), "brick": [], "pish": []}


static func furnish(g, r: Dictionary) -> void:
	var b: Rect2i = r["box"]
	var o := Vector2(b.position)
	for x: float in [0.9, 10.4, 19.6, b.size.x - 0.9]:
		g._prop("lampstand", o.x + x, o.y + 1.1, [[Vector2(0, -4), 10.0]], true)
	Strata.smith(g, {"box": Rect2i(b.position, Vector2i(10, b.size.y))})
	Strata.well(g, o.x + 12.2, o.y + 2.6)
	# три камня черт
	var ids := TRAITS.keys()
	for k in 3:
		_stele(g, o.x + 13.2 + k * 1.8, o.y + 5.6 - (0.5 if k == 1 else 0.0), ids[k])
	# три свитка
	var pool: Array = SKILLS.keys().filter(func(id): return not id in skills)
	pool.shuffle()
	var many := mini(3 + Stars.lv(g, "choice"), pool.size())
	for k in many:
		_scroll(g, o.x + 24.5 + (k - (many - 1) * 0.5) * (2.1 if many < 4 else 1.7), o.y + 5.8 - 0.4 * (k % 2), pool[k])
	Stars.sage(g, o.x + 19.4, o.y + 4.4)
	Places._use(g, "rope", o.x + 11.6, o.y + 8.4, [], "Подняться наверх с добычей", func(gm, _p): gm.deep.leave(gm))
	Places._use(g, "pit_stair", o.x + 19.5, o.y + 9.0, [], "Спуститься на ярус %d: %s" % [g.deep.floor_n + 1, Strata.at(g.deep.floor_n + 1)["name"]], func(gm, _p): gm.deep.down(gm))
	g._prop("hay", o.x + 27.9, o.y + 9.4, [], false, "deco")
	g._prop("sack", o.x + 1.4, o.y + 9.2, [], false, "deco")


static func _stele(g, x: float, y: float, id: String) -> void:
	var p := Places._use(g, "stele", x, y, [[Vector2(0, -6), 17.0]], "", _raise)
	p["own"] = true
	p["trait"] = id
	p["label"] = _words(id)
	var d: Dictionary = TRAITS[id]
	p["glow"] = func(): return [p["pos"] + Vector2(0, -30), 110.0, 0.6 + 0.06 * sin(g.time * 3.0 + x), d["hue"]] if _open(p) else []
	p["draw"] = func(c, q):
		Pix.shadow(c, q["pos"] + Vector2(0, -3), 24.0, 0.45)
		Pix.spr(c, "stele", q["pos"], 3, d["frame"] if _open(q) else 3)
		rune_sign(c, id, q["pos"] + Vector2(0, -35), 2.0, d["hue"] if _open(q) else Color("6c6878"))
		_motes(g, c, q, d["hue"], 62.0)
		for k in int(traits.get(id, 0)):
			c.draw_rect(Rect2(q["pos"] + Vector2(-17 + k * 6, 2), Vector2(4, 4)), d["hue"])


static func _open(p: Dictionary) -> bool:
	return gifts > 0 and int(traits.get(p["trait"], 0)) < TOP if p.has("trait") else scrolls > 0 and not p["taken"]


static func _words(id: String) -> String:
	var n := int(traits.get(id, 0))
	if n >= TOP:
		return "%s: выше некуда" % TRAITS[id]["name"]
	var more: Array = TRAITS[id]["more"]
	return "%s %d: %s" % [TRAITS[id]["name"], n + 1, more[n] if not more.is_empty() else TRAITS[id]["tip"]]


static func _motes(g, c: CanvasItem, p: Dictionary, hue: Color, up: float) -> void:
	if not _open(p):
		return
	for k in 4:
		var ph := fmod(g.time * 0.35 + k * 0.25 + p["pos"].x * 0.01, 1.0)
		c.draw_rect(Rect2(p["pos"] + Vector2(roundf(sin(ph * 6.0 + k * 1.9) * 20.0), -up * 0.4 - ph * up), Vector2(3, 3)), Color(hue, 1.0 - ph))


static func _raise(g, p: Dictionary) -> void:
	var id: String = p["trait"]
	if not _open(p):
		g._say("Камни погасли. Одна черта за привал." if gifts <= 0 else "Эта черта выше некуда.", 3.0)
		return
	gifts -= 1
	gain(g, id)
	for q in g.props:
		if q.has("trait"):
			q["label"] = _words(q["trait"]) if gifts > 0 else "Камень погас"


static func gain(g, id: String) -> void:
	var h = g.hero
	traits[id] = mini(TOP, int(traits.get(id, 0)) + 1)
	if id == "chid":
		hearts += 1
		h.max_hp += 1
		h.hp = h.max_hp
	g._sfx("rune", null, 0.0)
	g._fx_burst(h.pos + Vector2(0, -50), 26, TRAITS[id]["hue"], 200.0, 0.8)
	g._float("%s %d" % [TRAITS[id]["name"], traits[id]], h.pos + Vector2(-40, -112), TRAITS[id]["hue"])


static func _scroll(g, x: float, y: float, id: String) -> void:
	var d: Dictionary = SKILLS[id]
	var p := Places._use(g, "lavh", x, y, [[Vector2(0, -6), 15.0]], "", _learn)
	p["own"] = true
	p["skill"] = id
	p["label"] = _told(g, id)
	p["glow"] = func(): return [p["pos"] + Vector2(0, -36), 100.0, 0.6 + 0.06 * sin(g.time * 3.0 + x), d["hue"]] if _open(p) else []
	p["draw"] = func(c, q):
		Pix.shadow(c, q["pos"] + Vector2(0, -3), 22.0, 0.45)
		Pix.spr(c, "lavh", q["pos"], 3, 1 if q["taken"] else 0)
		if not q["taken"]:
			var at: Vector2 = q["pos"] + Vector2(0, -62.0 + roundf(2.0 * sin(g.time * 2.4 + x)))
			c.draw_circle(at, 19.0, Color(0.05, 0.04, 0.08, 0.72))
			c.draw_arc(at, 19.0, 0.0, TAU, 28, Color(d["hue"], 0.9 if _open(q) else 0.25), 2.0)
			rune_sign(c, id, at, 2.0, d["hue"] if _open(q) else Color("6c6878"))
		_motes(g, c, q, d["hue"], 70.0)


static func _told(g, id: String) -> String:
	var t := "%s: %s" % [SKILLS[id]["name"], SKILLS[id]["tip"]]
	return t + (" (вместо «%s»)" % SKILLS[skills[0]]["name"] if skills.size() >= wear(g) else "")


static func _learn(g, p: Dictionary) -> void:
	if not _open(p):
		g._say("Один навык за привал. Дальше будут другие.", 3.0)
		return
	scrolls -= 1
	p["taken"] = true
	p["kind"] = "deco"
	study(g, p["skill"])
	for q in g.props:
		if q.has("skill") and not q["taken"]:
			q["label"] = _told(g, q["skill"])


static func study(g, id: String) -> void:
	if skills.size() >= wear(g):
		skills.pop_front()
	skills.append(id)
	skin = 0.0
	var h = g.hero
	g._sfx("rune", null, 0.0)
	g._fx_burst(h.pos + Vector2(0, -50), 26, SKILLS[id]["hue"], 200.0, 0.8)
	g._float(SKILLS[id]["name"], h.pos + Vector2(-50, -112), SKILLS[id]["hue"])
	g._say("Навык «%s»: %s." % [SKILLS[id]["name"], SKILLS[id]["tip"]], 5.0)


# ---------- черты и навыки в деле ----------

static func lv(g, id: String) -> int:
	return 0 if g.net.swapped else int(traits.get(id, 0))


static func has(g, id: String) -> bool:
	return not g.net.swapped and id in skills


static func speed(g) -> float:
	return (1.0 + 0.04 * lv(g, "chaq")) * (1.15 if rage > 0.0 and has(g, "rage") else 1.0)


# начался перекат: сколько ждать следующего
static func roll(g) -> float:
	if has(g, "after"):
		after = 1.4
	if has(g, "trail") and not g.foreign:
		for k in 3:
			trail.append({"pos": g.hero.pos, "t": 1.6, "wait": k * 0.09, "hit": []})
	return maxf(0.4, 1.0 - 0.1 * lv(g, "chaq"))


# прибавка к удару
static func power(g) -> int:
	if g.net.swapped or traits.is_empty() and skills.is_empty():
		return 0
	beat += 1
	var n := lv(g, "zor")
	var add := n / 2 + (1 if n % 2 == 1 and beat % 2 == 0 else 0)
	if after > 0.0:
		after = 0.0
		add += 2
		g._float("Из переката!", g.hero.pos + Vector2(-50, -112), SKILLS["after"]["hue"])
	if rage > 0.0 and has(g, "rage"):
		add += 1
	return add


# удар попал: e уже потерял здоровье
static func hit(g, e) -> void:
	if g.net.swapped or skills.is_empty() or not e.job.has("full"):
		return
	if has(g, "finish") and e.hp > 0 and not e.job.get("boss", false) and e.hp * 4 <= int(e.job["full"]):
		e.hp = 0
		g._float("Последний удар!", e.pos + Vector2(-60, -112), SKILLS["finish"]["hue"])
	if has(g, "echo") and beat % 5 == 0:
		g.runes.deep = true
		g.fx.whirl(g, e.pos, 130.0)
		g._sfx("sw_blade", e.pos)
		for o in g.enemies.duplicate():
			if o != e and not o.dead and not g._is_civ(o) and o.pos.distance_to(e.pos) < 130.0:
				g._hurt_enemy(o, 2, (o.pos - e.pos).normalized(), 0.0)
		g.runes.deep = false


static func slain(g, e) -> void:
	Stars.met(g, e)
	if has(g, "rage"):
		rage = 4.0


# удар пришёлся в вора: кожа удержала?
static func holds(g) -> bool:
	if not has(g, "skin") or skin > 0.0:
		return false
	skin = 15.0
	g.hero.inv_t = 0.7
	g._sfx("block", null)
	g.fx.block(g.hero.pos + Vector2.UP * 38, g.hero.face)
	g._float("Каменная кожа!", g.hero.pos + Vector2(-60, -110), SKILLS["skin"]["hue"])
	return true


static func saves(g) -> bool:
	if not has(g, "breath") or saved or g.lvl.key != "deep":
		return false
	saved = true
	g.hero.hp = 2
	g.hero.inv_t = 2.0
	g.shake = 0.6
	g._sfx("rune", null, 0.0)
	g._fx_burst(g.hero.pos + Vector2(0, -50), 34, SKILLS["breath"]["hue"], 260.0, 0.9)
	g._float("Второе дыхание!", g.hero.pos + Vector2(-66, -112), SKILLS["breath"]["hue"])
	for e in g.enemies:
		if not e.dead and e.pos.distance_to(g.hero.pos) < 170.0:
			e.kb = (e.pos - g.hero.pos).normalized() * 420.0
	return true


static func update(g, dt: float) -> void:
	Stars.sip(g)
	after = maxf(0.0, after - dt)
	rage = maxf(0.0, rage - dt)
	skin = maxf(0.0, skin - dt)
	for f in trail:
		if f["wait"] > 0.0:
			f["wait"] -= dt
			f["pos"] = g.hero.pos
			continue
		f["t"] -= dt
		for e in g.enemies:
			if not e.dead and not e in f["hit"] and e.pos.distance_to(f["pos"]) < 34.0:
				f["hit"].append(e)
				g.runes.deep = true
				g._hurt_enemy(e, 1, Vector2.ZERO, 0.0)
				g.runes.deep = false
	trail = trail.filter(func(f): return f["t"] > 0.0)


# ---------- рисование ----------

static func rune_sign(c: CanvasItem, id: String, mid: Vector2, s: float, col: Color) -> void:
	var rows: Array = SIGNS[id]
	var o := (mid - Vector2(4.5, 4.5) * s).round()
	for pass_ in 2:
		for y in 9:
			for x in 9:
				if rows[y][x] == "#":
					c.draw_rect(Rect2(o + Vector2(x, y) * s + (Vector2(1, 1) * s * 0.5 if pass_ == 0 else Vector2.ZERO), Vector2(s, s)), Color(0.04, 0.03, 0.06, 0.6) if pass_ == 0 else (col if y > 1 else col.lightened(0.3)))


static func draw_trail(g, c: CanvasItem) -> void:
	for f in trail:
		if f["wait"] <= 0.0:
			Pix.spr(c, "flame", f["pos"], 4, int(g.time * 14.0 + f["pos"].x) % 8, false, Color(1, 1, 1, clampf(f["t"] * 2.0, 0.0, 1.0)))


# под рунами: черты с числом и навыки
static func draw_hud(g, c: CanvasItem, y: float) -> void:
	if traits.is_empty() and skills.is_empty() and Stars.sips <= 0:
		return
	var x := 34.0
	if Stars.sips > 0:
		Pix.spr(c, "kumgan", Vector2(x, y + 14), 2)
		c.draw_string(ThemeDB.fallback_font, Vector2(x + 10, y + 15), str(Stars.sips), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("fff3d8"))
		x += 36.0
	for id in TRAITS:
		if int(traits.get(id, 0)) > 0:
			_badge(c, id, Vector2(x, y), TRAITS[id]["hue"], 1.0)
			c.draw_string(ThemeDB.fallback_font, Vector2(x + 10, y + 15), str(traits[id]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("fff3d8"))
			x += 36.0
	for id: String in skills:
		var k := 1.0
		if id == "skin" and skin > 0.0 or id == "breath" and saved:
			k = 0.35
		_badge(c, id, Vector2(x, y), SKILLS[id]["hue"], k)
		x += 36.0


static func _badge(c: CanvasItem, id: String, at: Vector2, hue: Color, k: float) -> void:
	c.draw_rect(Rect2(at - Vector2(14, 14), Vector2(28, 28)), Color(0.07, 0.06, 0.11, 0.86))
	c.draw_rect(Rect2(at - Vector2(14, 14), Vector2(28, 28)), Color(hue, 0.65 * k), false, 2.0)
	rune_sign(c, id, at, 2.0, Color(hue, k))
