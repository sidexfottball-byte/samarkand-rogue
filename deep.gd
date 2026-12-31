extends RefCounted
# Подземелье под старым кладбищем. Спуск через колодец, каждый ярус собирается заново.
# Вошёл в комнату — решётки закрылись, победил — открылись. Каждый третий ярус стережёт дэв.
# За хозяином логова привал (halt.gd), с прочих ярусов лестница ведёт сразу ниже. Погиб внизу — теряешь только найденное после него: городская добыча цела, очнёшься у колодца.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const Tricks := preload("res://tricks.gd")
const Lvl := preload("res://level.gd")
const Foes := preload("res://deep_foes.gd")
const Fool := preload("res://fool.gd")
const Golem := preload("res://golem.gd")
const Parkour := preload("res://parkour.gd")
const DeepMap := preload("res://deep_map.gd")
const Unstick := preload("res://unstick.gd")
const Gorge := preload("res://gorge.gd")
const Glory := preload("res://glory.gd")
const Strata := preload("res://strata.gd")
const Halt := preload("res://halt.gd")
const WELL := Vector2(56.4, 23.0)
const SIZE := Vector2i(84, 55)      # клеток в ярусе
const MID := [Vector2i(14, 13), Vector2i(42, 13), Vector2i(70, 13), Vector2i(14, 40), Vector2i(42, 40), Vector2i(70, 40)]
const ROADS := [[0, 1, 2, 5, 4, 3], [3, 4, 5, 2, 1, 0], [2, 1, 0, 3, 4, 5], [5, 4, 3, 0, 1, 2], [0, 3, 4, 1, 2, 5], [3, 0, 1, 4, 5, 2], [2, 5, 4, 1, 0, 3], [5, 2, 1, 4, 3, 0]]
const BOSS := 6                     # большой зал дэва вместо двух нижних комнат
const HALL := Rect2i(35, 32, 42, 17)

static var plan := {}               # карта яруса для level.gd

var run := {}                       # что осталось наверху: город, место у колодца, добыча до спуска
var floor_n := 0
var rooms: Array = []               # {box, kind, bars, foes, waves, step, t}
var burns: Array = []               # огонь на полу от змея: {pos, t, full} (ajdaha.gd)
var fires: Array = []               # летящие искры джиннов: {pos, vel, t}
var made := 0
var blasts: Array = []              # огонь под ногами: {pos, t}, вспыхнет через FUSE
const FUSE := 0.95
static var RUNE := 0.25              # как часто руна падает с хозяина логова


# колодец на кладбище
func well(g) -> void:
	var p := Places._use(g, "well", WELL.x, WELL.y, g._circ(26), "Спуститься в подземелье", func(gm, _p): enter(gm))
	p["deep"] = true
	p["draw"] = func(c, q): _draw_well(g, c, q)
	p["glow"] = func(): return [p["pos"] + Vector2(0, -20), 150.0, 0.7 + 0.12 * sin(g.time * 3.0), Color(1.0, 0.42, 0.3)]
	# короткий спуск: появляется, когда одолел первого хозяина
	var w := Places._use(g, "rope", WELL.x + 1.7, WELL.y + 0.5, [], "", func(gm, _p): enter(gm, Halt.short_way(gm)))
	w["draw"] = func(c, q):
		var n: int = Halt.short_way(g)
		q["kind"] = "use" if n > 0 else "deco"
		if n > 0:
			q["label"] = "Спуститься сразу к привалу за ярусом %d" % n
			Pix.spr(c, "rope", q["pos"], 3)
	Places._use(g, "bones", WELL.x - 1.5, WELL.y + 0.5, [], "", func(_g, _p): pass)["kind"] = "deco"


# from: к какому привалу сразу, 0 — с первого яруса
func enter(g, from := 0) -> void:
	if g.town == null:
		return
	g.town.finish_work()
	g.Way.arrived()
	var h = g.hero
	run = {"town": g.town, "district": g.district, "pos": h.pos, "props": g.props, "enemies": g.enemies, "traps": g.traps, "lamps": g.lamps, "trophies": g.trophies, "parkour": g.parkour}
	_keep(g)
	Halt.begin(g)
	floor_n = maxi(1, from)
	if from > 0:
		rest(g, from / 3)
	else:
		_open(g)


# что уже не пропадёт, если погибнешь: взято из города или донесено до привала
func _keep(g) -> void:
	var h = g.hero
	for i in h.inv.size():
		h.inv[i]["took"] = i + 1
	run.merge({"eaten": [], "coins": h.coins, "bag": h.bag.duplicate(true), "inv": h.inv.duplicate(true), "weapon": h.weapon, "iron": g.smithy.bag, "ore": g.Yard.Ore.ALL.map(func(r): return int(g.Yard.bag.get(r, 0))), "runes": g.runes.copy()}, true)


# привал между ярусами: gifts — сколько черт и навыков он даёт
func rest(g, gifts := 1) -> void:
	Halt.on = true
	Halt.gifts = gifts
	Halt.scrolls = mini(Halt.wear(g), gifts)
	Halt.Stars.refill(g)
	_keep(g)
	_open(g)
	g._save()
	g._say("Привал. Всё, что донёс сюда, уже твоё.", 5.0)


# чем сейчас окружён: пласт яруса или привал
func theme() -> Dictionary:
	return Strata.LIST["halt"] if Halt.on else Strata.at(floor_n)


# ---------- сборка яруса ----------

func _draft() -> void:
	var boss := floor_n % 3 == 0
	var road: Array = [0, 1, 2, BOSS] if boss else ROADS[randi() % ROADS.size()]
	rooms = []
	# комната с провалом: на первом ярусе всегда третьей, глубже через раз
	var leap: int = -1 if boss else (3 if floor_n == 1 else ([3, 4][randi() % 2] if randf() < 0.6 else -1))
	for k in road.size():
		var id: int = road[k]
		var box := HALL
		if id != BOSS:
			var size := Vector2i(randi_range(18, 23), randi_range(13, 17))
			box = Rect2i(MID[id] - size / 2, size)
		var kind := "fight"
		if k == leap:
			kind = "leap"
			box = Rect2i(MID[id] - Vector2i(10, 8), Vector2i(20, 15))
		elif k == 0:
			kind = "start"
		elif id == BOSS:
			kind = "boss"
		elif k == (1 if boss else 2):
			kind = "rune" if boss else "calm"      # камень рун один на три яруса: перед хозяином логова
		elif k == road.size() - 1:
			kind = "end"
		elif not boss and k == 4 and randf() < 0.5:
			kind = "loot"
		rooms.append({"id": id, "box": box, "kind": kind, "bars": [], "foes": [], "waves": 0, "step": "wait", "t": 0.0})
	var list := []
	for r in rooms:
		list.append([r["box"].position.x, r["box"].position.y, r["box"].size.x, r["box"].size.y, 5, "deep"])
	for k in rooms.size() - 1:
		var a: Rect2i = rooms[k]["box"]
		var b: Rect2i = rooms[k + 1]["box"]
		var ca: Vector2i = MID[rooms[k]["id"]]
		var cb: Vector2i = MID[5] if rooms[k + 1]["id"] == BOSS else MID[rooms[k + 1]["id"]]
		if ca.y == cb.y:
			var l := a if ca.x < cb.x else b
			var r := b if ca.x < cb.x else a
			list.append([l.end.x, ca.y - 1, r.position.x - l.end.x, 3, 0, "deep"])
			for y in range(ca.y - 1, ca.y + 2):
				_gate(k, a, Vector2i(a.end.x if ca.x < cb.x else a.position.x - 1, y))
				_gate(k + 1, b, Vector2i(b.position.x - 1 if ca.x < cb.x else b.end.x, y))
		else:
			var u := a if ca.y < cb.y else b
			var d := b if ca.y < cb.y else a
			list.append([ca.x - 1, u.end.y, 3, d.position.y - u.end.y, 0, "deep"])
			for x in range(ca.x - 1, ca.x + 2):
				_gate(k, a, Vector2i(x, a.end.y if ca.y < cb.y else a.position.y - 1))
				_gate(k + 1, b, Vector2i(x, b.position.y - 1 if ca.y < cb.y else b.end.y))
	var first: Rect2i = rooms[0]["box"]
	var solid := []
	for r in rooms:
		solid.append_array(Strata.rocks(floor_n, r))
	plan = {"look": Strata.at(floor_n)["look"], "strata": Strata, "layer": Strata.id_of(floor_n), "solid": solid, "ariks": Strata.streams(floor_n, rooms), "rooms": list, "halls": [], "carpets": [], "gate": Vector2i(-9, -9), "start": Vector2(first.position) + Vector2(first.size) * 0.5 + Vector2(0, 1.4),
		"bell": Vector2(-9, -9), "brick": [], "pish": []}


func _gate(k: int, _box: Rect2i, t: Vector2i) -> void:
	rooms[k]["bars"].append(t)


func _open(g) -> void:
	g.net.deep.sow(g)          # вдвоём ярус у обоих один
	if Halt.on:
		Halt.draft(self)
	else:
		_draft()
	made += 1
	g.town = null
	g.district = g.DISTRICTS.find("deep")
	g.GOAL_VALUE["deep"] = 0
	g.AIR["deep"] = Color(1.42, 1.36, 1.26)
	var d: Dictionary = Places.text("home")
	d["name"] = Halt.NAME if Halt.on else "Ярус %d" % floor_n
	d["sub"] = theme()["name"]
	g.DTEXT["deep"] = d
	Lvl._tex_cache.erase("deep%d" % (made + 99))
	var lvl = Lvl.new()
	lvl.key = "deep"
	lvl.route_variant = made + 100
	lvl.season = 1
	lvl.W = SIZE.x
	lvl.H = SIZE.y
	lvl.build()
	Lvl._tex_cache.erase("deep%d" % (made + 100))
	g.lvl = lvl
	g._leave_everything()
	g.props = []
	g.enemies = []
	g.traps = []
	g.lamps = []
	_blank(g)
	fires = []
	burns = []
	Foes.Ajdaha.Blaze.clear()
	blasts = []
	Foes.Depths.clear()
	g.parkour = Parkour.new()
	g.build_off = Vector2.ZERO
	for r in rooms:
		_furnish(g, r)
		if r["kind"] in ["fight", "end", "start", "loot", "boss"]:
			Strata.trim(g, r, floor_n)
	Strata.tidy(g)
	g.net.deep.reap(g)
	_place_hero(g, lvl.start_pos * TS)
	g.air.setup(g)
	g.puddles.fill()
	g.streets.arrive(g)
	g.folk.clear(g)
	g._bake_light()
	g.title_t = 3.0
	g.was_day = g._is_day()
	g.blink = 1.0
	g._sfx("hatch", null, 0.0)
	if g.hero.torch == 0 and floor_n == 1 and not Halt.on:
		g._say("Темно. Сними факел со светильника: E.", 6.0)


func _blank(g) -> void:
	g.projs = []
	g.floaters = []
	g.msgs = []
	g.strikes = []
	g.chase_time = 0.0
	g.wanted = false
	g.runes.fires = []


func _place_hero(g, at: Vector2) -> void:
	var h = g.hero
	h.pos = at
	h.kb = Vector2.ZERO
	h.inv_t = 1.0
	for i in h.pets.size():
		h.pets[i]["pos"] = g.Pets.beside(g, at, i)
	if g.friend != null:
		g.friend["pos"] = at + Vector2(-50, 20)
	if g.p2 != null:
		g.p2["pos"] = at + Vector2(50, 10)
	g.cam_f = at - Vector2(640, 360)
	g.cam = g.cam_f.round()


func _furnish(g, r: Dictionary) -> void:
	var b: Rect2i = r["box"]
	var c := Vector2(b.position) + Vector2(b.size) * 0.5
	if r["kind"] == "leap":
		_leap(g, r)
		return
	if r["kind"] == "halt":
		Halt.furnish(g, r)
		return
	for x: float in [] if r["kind"] == "boss" and Strata.id_of(floor_n) != "dev" else [b.position.x + 0.9, b.end.x - 0.9]:
		g._prop("lampstand", x, b.position.y + 1.1, [[Vector2(0, -4), 10.0]], true)
	match r["kind"]:
		"start":
			Places._use(g, "rope", c.x - 2.2, c.y - 0.4, [], "Подняться наверх", func(gm, _p): leave(gm))
			g._prop("bones", b.position.x + 2.0, b.end.y - 1.4, [], false, "deco")
		"rune":
			g.runes.stone(g, Vector2(c.x, c.y - 0.6))
			_urn(g, Vector2(b.position.x + 2.0, b.position.y + 1.8))
			Strata.well(g, b.end.x - 2.5, b.position.y + 2.7)
			g._prop("bones", b.end.x - 2.4, b.end.y - 1.6, [], false, "deco")
		"calm":      # передышка: вода, кувшин и жилы
			_urn(g, Vector2(b.position.x + 2.0, b.position.y + 1.8))
			Strata.well(g, b.end.x - 2.5, b.position.y + 2.7)
		"loot":
			_treasure(g, c, 1, r)
			for k in 4:
				Tricks.fire(g, c.x - 3.0 + k * 2.0, c.y + 1.9, k * 0.65)
			if floor_n > 1 and randf() < 0.7:
				Golem.lay(g, c + Vector2(3.0, -0.9), floor_n, b)      # клад сторожит груда кирпича
				Golem.Ride.niche(g, Vector2(c.x - 4.0, b.position.y + 0.3), floor_n)      # а за слабой стеной ещё один: стену возьмёт только сам голем
		"boss":
			if Strata.id_of(floor_n) != "dev":
				Strata.Arenas.furnish(g, Strata.id_of(floor_n), b)
			else:
				# логово дэва: колонны и чем его обмануть
				for x: float in [-11.0, -4.0, 4.0, 11.0]:
					_pillar(g, c + Vector2(x, -2.4))
					_pillar(g, c + Vector2(x, 3.2))
				for x: float in [-7.5, 7.5]:
					Fool.trap(g, c.x + x, c.y + 0.6)
				Fool.jug(g, b.position.x + 3.0, b.end.y - 1.2)
				Fool.jug(g, b.end.x - 3.0, b.end.y - 1.2)
		_:
			if not Strata.shape(g, r, floor_n):
				_shape(g, b, c)
			if randf() < 0.45:
				g.torch.jar(g, b.position.x + 2.2, b.position.y + 2.4)
			if randf() < 0.3:
				_urn(g, Vector2(b.end.x - 2.0, b.position.y + 1.8))
	# руда ложится последней: туда, где ничего ещё не стоит
	if r["kind"] in ["fight", "rune", "calm", "loot"]:
		preload("res://works.gd").deep(g, b, floor_n, rooms.find(r))
	if r["kind"] in ["fight", "end", "boss"]:
		r["step"] = "ready"
		r["waves"] = 1 if r["kind"] == "boss" or floor_n == 1 else randi_range(1, 2)
	else:
		r["step"] = "open"


# провал, следы на стене и клад на том берегу
func _leap(g, r: Dictionary) -> void:
	r["step"] = "open"
	var how: int = [0, 2][randi() % 2] if not g.net.deep.wall_wise(g) else randi() % 3      # 2 — канат
	var c: Vector2 = g.parkour.build(g, r, Parkour.free_side(r), randf() < 0.5, how)
	Strata.chest(g, c.x, c.y, "Сундук за провалом", 40 + 16 * floor_n, 2)
	if how == 1 or randf() < 0.5:
		Tricks.iron(g, c.x - 0.2, c.y + 0.6)


func _urn(g, at: Vector2) -> void:
	g._prop("urn", at.x, at.y, [], false, "heart", {"label": "Целебный кувшин", "time": 0.0})


func _pillar(g, at: Vector2) -> void:
	g._prop("pillar", at.x, at.y, [[Vector2(0, -6), 18.0]], true)


# чем занята боевая комната
func _shape(g, b: Rect2i, c: Vector2) -> void:
	match randi() % 5:
		0:
			for v: Vector2 in [Vector2(-3, -1.6), Vector2(3, -1.6), Vector2(-3, 2.2), Vector2(3, 2.2)]:
				_pillar(g, c + v)
		1:
			for k in 5:
				Tricks.fire(g, c.x - 4.0 + k * 2.0, c.y + 0.4, k * 0.5, 3.0)
		2:
			for v: Vector2 in [Vector2(-3.4, -1.4), Vector2(3.2, 1.8), Vector2(0.4, 2.6)]:
				Tricks.coals(g, c.x + v.x, c.y + v.y)
		3:
			Tricks.ball(g, Vector2(b.position.x + 1.4, c.y + 0.2), Vector2(b.end.x - 1.4, c.y + 0.2), 5.0)
			_pillar(g, c + Vector2(0, -2.4))
		4:
			g.torch.jar(g, c.x - 1.6, c.y + 1.4)
			g.torch.jar(g, c.x + 1.9, c.y - 0.6)
			Places._box(g, [Vector2(b.position.x + 1.6, b.end.y - 1.4), Vector2(b.position.x + 2.6, b.end.y - 1.3), Vector2(b.end.x - 1.8, b.end.y - 1.5)])
			_pillar(g, c)


func _treasure(g, c: Vector2, rich: int, r = null) -> void:
	Strata.chest(g, c.x, c.y - 2.2, "Сундук" if rich < 3 else {"marid": "Клад марида", "ajdaha": "Клад Аждахи", "knight": "Клад рыцаря", "demon": "Клад Нигоры"}.get(Strata.id_of(floor_n), "Клад дэва"), 26 + 12 * floor_n * rich, rich, r)
	Places._loot(g, "coinpile", c.x - 1.6, c.y - 1.8, "Старые динары", 12 + 5 * floor_n, 0.6)
	if randf() < 0.6 or rich > 2:
		Tricks.iron(g, c.x + 1.7, c.y - 1.7)
	if rich > 2:
		var id: String = ["star_ruby", "star_dagger", "star_pearl", "star_rug"][randi() % 4]
		g._prop("lagan", c.x + 3.0, c.y - 2.0, [], false, "loot", {"label": g.GOODS[id]["name"], "value": 0, "good": id, "time": 0.6, "vanish": true})["name"] = g.GOODS[id]["spr"]


# ---------- ход боя ----------

func update(g, dt: float) -> void:
	Tricks.update(g, dt)
	Foes.Depths.update(g, dt)
	Halt.update(g, dt)
	g.runes.update(g, dt)
	var h = g.hero
	var t: Vector2 = h.pos / TS
	DeepMap.step(g)
	for r in rooms:
		var b: Rect2i = r["box"]
		r["t"] += dt
		match r["step"]:
			"ready":
				if Rect2(b).grow(-1.1).has_point(t) and not h.dead:
					_shut(g, r)
			"spawn":
				if r["t"] > 0.8:
					r["step"] = "fight"
					for f in r["marks"]:
						var e = Foes.make(g, f[0], f[1], floor_n)
						r["foes"].append(e)
						if f[0] == "dev":
							Foes.drop(g, e)      # хозяин логова падает сверху
						else:
							g.fx.arrive(g, f[0], f[1])
					r["marks"] = []
			"fight":
				if not g.foreign:
					Unstick.room(g, r, dt)
				var left: Array = Unstick.left(r["foes"])
				# последние кости без хозяев рассыпаются
				if not left.is_empty() and left.all(func(e): return e.job.get("step", "") == "bones"):
					for e in left:
						Foes.crumble(g, e)
					left = []
				if left.is_empty():
					r["waves"] -= 1
					if r["waves"] > 0:
						_wave(g, r)
					else:
						g.net.deep.win(g, r)
	g.enemies = g.enemies.filter(func(e): return not e.gone)
	for e in g.enemies:
		if e.job.get("boss", false):
			Glory.meet(g, e, String(Foes.NAMES.get(e.job["kind"], "Дэв")).to_upper())
		if e.job.get("big", false):
			e.stun = minf(e.stun, 0.1)      # дэва камнем не оглушить: он сам врежется
	_sparks(g, dt)


func _shut(g, r: Dictionary) -> void:
	_bars(g, r)
	_wave(g, r)
	g.net.deep.shut(g, r)


func _bars(g, r: Dictionary) -> void:
	for v: Vector2i in r["bars"]:
		var p: Dictionary = g._prop("spikes", v.x + 0.5, v.y + 0.9, [[Vector2(0, -20), 25.0]], false, "deco", {"bar": r["id"]})
		p["draw"] = func(c, q): _draw_bar(g, c, q)
		p["up"] = 0.0
	g._sfx("bars", null, 0.0)
	g.shake = 0.3


func _wave(g, r: Dictionary) -> void:
	if Gorge.fits(g, r):
		g.gorge.start(g, r)
	r["step"] = "spawn"
	r["t"] = 0.0
	r["marks"] = []
	var b: Rect2i = r["box"]
	if r["kind"] == "boss":
		r["marks"] = [[Strata.id_of(floor_n), (Vector2(b.position) + Vector2(b.size) * 0.5) * TS]]
		return
	var crowd: Array = g.FoeArms.mix(Strata.crowd(floor_n, r["kind"] == "end" and r["waves"] == 1), floor_n)
	if r["kind"] == "end" and r["waves"] == 1:
		var big := "golem" if floor_n > 3 and randf() < 0.35 else "calf"
		crowd = crowd.filter(func(k): return not k in ["calf", "golem"])
		r["marks"].append([big, _clear(g, (Vector2(b.position) + Vector2(b.size) * 0.5) * TS)])
	var n: int = crowd.size() + r["marks"].size()
	for tries in 80:
		if r["marks"].size() >= n:
			break
		var at := Vector2(randf_range(b.position.x + 1.5, b.end.x - 1.5), randf_range(b.position.y + 1.8, b.end.y - 1.2)) * TS
		if g._blocked(at, 14.0):
			continue
		if at.distance_to(g.hero.pos) < 170.0 or g._prop_pen(at, 16.0) > 0.0 or r["marks"].any(func(m): return m[1].distance_to(at) < 70.0):
			continue
		var kind: String = crowd[r["marks"].size() - (n - crowd.size())]
		r["marks"].append([kind, at])


# большому зверю нужен простор: сдвигается от колонн
func _clear(g, mid: Vector2) -> Vector2:
	for r: float in [0.0, 48.0, 80.0, 112.0]:
		for k in 8:
			var at := mid + Vector2.from_angle(k * TAU / 8.0) * r
			if g._prop_pen(at, 40.0) <= 0.0 and not g._blocked(at, 30.0):
				return at
	return mid


func _win(g, r: Dictionary) -> void:
	if r.get("cursed", false):
		r["cursed"] = false
		Halt.Stars.cursed(g)
	r["step"] = "open"
	for p in g.props:
		if p.get("bar", -1) == r["id"]:
			p["cols"] = []
			p["gone"] = true
			g.juice.dust(p["pos"], 3, Vector2.ZERO)
	g.props = g.props.filter(func(p): return not (p.has("bar") and p.get("gone", false)))
	# решётка ушла: проход снова открыт и для поиска пути
	for v: Vector2i in r["bars"]:
		for y in range(v.y - 2, v.y + 3):
			for x in range(v.x - 2, v.x + 3):
				if g.lvl.is_floor(x, y) and g._prop_pen(g.lvl.center_of(Vector2i(x, y)), 14.0) <= 0.0:
					g.lvl.astar.set_point_solid(Vector2i(x, y), false)
	g._sfx("slab", null, 0.0)
	var b: Rect2i = r["box"]
	var c := Vector2(b.position) + Vector2(b.size) * 0.5
	var boss: bool = r["kind"] == "boss"
	if g.hero.hp < g.hero.max_hp and not g.hero.dead:
		g.hero.hp += 1               # передышка: за чистую комнату одно сердце
		g._float("+1", g.hero.pos + Vector2(-8, -110), Color("ff9a9a"))
	if not boss and randf() < 0.35:      # кто-то нёс с собой еду
		g.Spoils.food(g, (c + Vector2(1.4, -1.6)) * TS, ["non", "samsa", "grapes", "melon"][randi() % 4])
	if boss:
		g.Goals.dev = true
		_treasure(g, c, 3)
		g.Relics.won(g, Strata.id_of(floor_n), c)
		if randf() < RUNE:
			g.runes.drop(g, (c + Vector2(-3.0, -1.2)) * TS)
		Places._use(g, "rope", c.x + 5.8, c.y - 1.0, [], "Подняться наверх", func(gm, _p): leave(gm))
		_urn(g, c + Vector2(0, 1.6))
	else:
		_coins(g, c * TS, 6 + 3 * floor_n)
	if boss:
		Places._use(g, "pit_stair", c.x, c.y + 3.4, [], "Спуститься к привалу", func(gm, _p): rest(gm))
	elif r["kind"] == "end":
		Places._use(g, "pit_stair", c.x + 1.6, c.y + 1.4, [], "Спуститься на ярус %d" % (floor_n + 1), func(gm, _p): down(gm))


func _coins(g, at: Vector2, n: int) -> void:
	n = g.runes.coins(g, n)
	g.hero.coins += n
	g._fx_coins(at)
	g._sfx("coin", null, -4.0)
	g._float("+%d" % n, at + Vector2(-10, -60), Color("f4d03f"))


func down(g) -> void:
	if Halt.on:
		_keep(g)      # купленное на привале тоже уже своё
	Halt.on = false
	Halt.saved = false
	floor_n += 1
	_open(g)
	var charm: int = 2 if g.Goals.Kin.perk("ali") else (1 if g.Bosses.beaten.has("observatory") else 0)      # амулет Али
	if charm > 0 and g.hero.hp < g.hero.max_hp:
		g.hero.hp = mini(g.hero.max_hp, g.hero.hp + charm)
		g._float("Амулет Али", g.hero.pos + Vector2(-46, -116), Color("9fd8ff"))


# искры джиннов летят медленно: их можно обойти или перекатиться сквозь
func _sparks(g, dt: float) -> void:
	var h = g.hero
	for f in fires:
		f["pos"] += f["vel"] * dt
		f["t"] -= dt
		var t: Vector2i = g.lvl.tile_of(f["pos"])
		if not g.lvl.is_floor(t.x, t.y) or g._prop_pen(f["pos"], 4.0) > 0.0 and not f.get("back", false):
			f["t"] = 0.0
			g.fx.fire_hit(f["pos"] + Vector2(0, -20), f.get("blue", false))
			g._sfx("fire_hit", f["pos"])
		elif not f.get("back", false) and not h.dead and f["pos"].distance_to(h.pos) < (30.0 if f.get("big", false) else 22.0) and not g._rolled_away() and h.inv_t <= 0.0:
			f["t"] = 0.0
			g.fx.fire_hit(f["pos"] + Vector2(0, -20), f.get("blue", false))
			if not g.Suits.fireproof(g):
				g._hurt_hero(1, f["pos"])
	fires = fires.filter(func(f): return f["t"] > 0.0)
	Foes.Ajdaha.burns(g, dt)
	for b in blasts:
		b["t"] += dt
		if b["t"] >= FUSE and b.get("earth", false):      # трещина дэва: шкура от неё не спасает
			g.fx.slam(g, b["pos"], false, 5)
			g._sfx("slam", b["pos"], -7.0)
			if g.gorge.on:
				g.gorge.ring(b["pos"], 1.4)
				g.gorge.burst(Gorge.at3(b["pos"], 0.2), 7, Color("c98a5a"), 4.5)
			g.shake = maxf(g.shake, 0.18)
			if b["pos"].distance_to(h.pos) < 60.0 and not g._rolled_away() and h.inv_t <= 0.0 and not h.dead:
				g._hurt_hero(1, b["pos"])
		elif b["t"] >= FUSE and b.get("lump", false):      # огненный ком змея: упал и горит на месте
			Foes.Ajdaha.Blaze.burst(b["pos"], 9, 190.0, 1.0)
			Foes.Ajdaha.Blaze.column(b["pos"], 6)
			g.fx.mark(g, "scorch", b["pos"], Color.WHITE, 30.0)
			g._flash(b["pos"], 200.0, 0.8, 0.4, Color(1.0, 0.66, 0.34))
			g._sfx("fire_hit", b["pos"], 3.0)
			if b["pos"].distance_to(h.pos) < 60.0 and not g._rolled_away() and h.inv_t <= 0.0 and not h.dead and not g.Suits.fireproof(g):
				g._hurt_hero(1, b["pos"])
			Foes.Ajdaha.burn(g, b["pos"], 4.5)
		elif b["t"] >= FUSE:
			g.fx.pillar_fire(g, b["pos"], true)
			g._flash(b["pos"], 200.0, 0.8, 0.45, Color(0.5, 0.8, 1.0))
			g._sfx("blast", b["pos"], 0.0)
			if b["pos"].distance_to(h.pos) < 60.0 and not g._rolled_away() and h.inv_t <= 0.0 and not h.dead:
				if not g.Suits.fireproof(g):
					g._hurt_hero(1, b["pos"])
	blasts = blasts.filter(func(b): return b["t"] < FUSE)


# ---------- наверх ----------

func leave(g) -> void:
	if run.is_empty():
		return
	var at: Vector2 = run["pos"]
	g.town = run["town"]
	g.lvl = run["town"]
	g.district = run["district"]
	g.props = run["props"]
	g.enemies = run["enemies"]
	g.traps = run["traps"]
	g.lamps = run["lamps"]
	var city = run["parkour"]
	run = {}
	Halt.forget(g)
	g.net.deep.left(g)
	rooms = []
	fires = []
	burns = []
	Foes.Ajdaha.Blaze.clear()
	blasts = []
	Foes.Depths.clear()
	g.parkour = city
	floor_n = 0
	_blank(g)
	g._leave_everything()
	_place_hero(g, at)
	var town = g.town
	town.torches = town.torches_all
	town.city.fronts.assign(town.fronts_all)
	g.streets.settle(g)
	g.air.setup(g)
	g.puddles.fill()
	town.watch("trees", g.air, "fruit_trees", func(t, q): return town._close(t, q, 1.2))
	town.watch("shade", g.air, "shade", func(r, q): return town._close(r.position, q, 1.2))
	town.watch("birds", g.air, "birds", func(b, q): return town._close(b.p, q, 1.2))
	g.folk.clear(g)
	for c in town.cells:
		c["lit"] = false
	g._bake_light()
	town.tick = 0.0
	town.still_t = 0
	town.stream(g, 1.0)
	town.ready_now(g)
	g.was_day = g._is_day()
	g.blink = 1.0
	g._sfx("hatch", null, -2.0)


# погиб внизу: найденное после привала пропало, прочее цело
func fail(g) -> void:
	var h = g.hero
	h.coins = mini(h.coins, int(run["coins"]) + Halt.Stars.kept(g, h.coins - int(run["coins"])))
	h.bag = run["bag"]
	var eaten: Array = run["eaten"]
	h.inv = run["inv"].filter(func(it): return not int(it.get("took", 0)) in eaten)
	h.weapon = run["weapon"]
	if h.weapon != null and int(h.weapon["dur"]) <= 0 and not g.Svoe.mine(g, h.weapon):
		h.weapon = null      # сломалось об чудище: сломанным и осталось
	g.smithy.bag = run["iron"]
	for i in g.Yard.Ore.ALL.size():
		g.Pouch._carry(g, g.Yard.Ore.ALL[i], int(run["ore"][i]))
	g.runes.put_back(g, run["runes"])
	var from: int = floor_n - 1
	leave(g)
	h.hp = 2
	h.inv_t = 3.0
	g._say("Очнулся у колодца. Найденное внизу осталось там." if from < 1 else "Очнулся у колодца. Найденное после привала осталось внизу.", 5.0)


# снимок: все чудища в логове дэва, никто не дерётся
func demo(g, n := 3) -> void:
	floor_n = n
	_open(g)
	var b: Rect2i = rooms[-1]["box"]
	rooms[-1]["step"] = "open"
	var mid := (Vector2(b.position) + Vector2(b.size) * 0.5) * TS
	g.hero.pos = mid + Vector2(20, 70)
	g.hero.face = -PI / 2.0
	g.god = true
	for q in [["dev", -330, 60, "lift", 0.6, 0.6], ["dev", 330, 80, "walk", 0.0, 2.6], ["calf", -110, 20, "dash", 0.1, 0.0], ["calf", 130, 10, "dizzy", 0.2, 1.2], ["bones", -190, 230, "cut", 0.05, 0.0], ["bones", -90, 220, "bones", 1.0, 1.6],
			["bones", 170, 220, "walk", 0.0, 2.2], ["spark", 60, 210, "wind", 0.4, 1.5], ["spark", 330, 230, "walk", 0.0, 2.4], ["marid", 180, -120, "wind", 0.3, 1.6], ["marid", -200, -120, "walk", 0.0, 0.8], ["marid", -340, 250, "jug", 0.5, 1.6]]:
		var e = Foes.make(g, q[0], mid + Vector2(q[1], q[2]), 1)
		e.job["step"] = q[3]
		e.job["t"] = q[4]
		e.job["dir"] = Vector2.from_angle(q[5])
		e.face = q[5]
		e.moving = q[3] in ["walk", "dash"]
		e.job["brain"] = func(_g, x, _dt): x.moving = q[3] in ["walk", "dash"]
		e.job.erase("low")


# ---------- рисование ----------

# этот колодец не спутать с другими: из него красный свет и искры
func _draw_well(g, c: CanvasItem, p: Dictionary) -> void:
	Pix.spr(c, "well", p["pos"], 3)
	var hole: Vector2 = p["pos"] + Vector2(0, -20)
	c.draw_circle(hole, 40.0, Color(1.0, 0.25, 0.12, 0.13 + 0.05 * sin(g.time * 3.0)))
	c.draw_circle(hole, 22.0, Color(1.0, 0.4, 0.15, 0.22))
	for k in 6:
		var ph := fmod(g.time * 0.5 + k / 6.0, 1.0)
		c.draw_rect(Rect2(hole + Vector2(sin(ph * 7.0 + k * 1.7) * 16.0, -ph * 90.0), Vector2(5, 5) * (1.0 - ph * 0.5)), Color(1.0, 0.55, 0.2, 1.0 - ph))


func _draw_bar(_g, c: CanvasItem, p: Dictionary) -> void:
	p["up"] = minf(1.0, float(p["up"]) + 0.12)
	for k in 3:
		Pix.spr(c, "spikes", p["pos"] + Vector2(-16 + k * 16, 26.0 * (1.0 - float(p["up"]))), 3)


func draw_low(g, c: CanvasItem) -> void:
	if g.gorge.above():
		Glory.mist(g, c)
	Foes.Depths.draw_webs(g, c)
	Foes.Ajdaha.draw_burns(g, c)
	for b in blasts:
		c.draw_circle(b["pos"], 60.0, Color(1.0, 0.24, 0.14, 0.26))
		c.draw_circle(b["pos"], 60.0 * b["t"] / FUSE, Color(1.0, 0.3, 0.12, 0.42))
		c.draw_arc(b["pos"], 60.0, 0.0, TAU, 32, Color("ff8a5a"), 4.0)
	for r in rooms:
		if r["step"] == "spawn":
			for m in r["marks"]:
				var k := clampf(r["t"] / 0.8, 0.0, 1.0)
				var big := 64.0 if Foes.NAMES.has(m[0]) else 28.0
				c.draw_circle(m[1], big, Color(0.9, 0.2, 0.2, 0.18))
				c.draw_circle(m[1], big * k, Color(1.0, 0.35, 0.2, 0.35))
				c.draw_arc(m[1], big, 0.0, TAU, 28, Color("ff7a4a"), 2.0)
	for e in g.enemies:
		if e.job.has("low") and not e.dead:
			e.job["low"].call(g, e)


# летящие искры: поверх темноты, чтобы их было видно всегда
func draw_high(g, c: CanvasItem) -> void:
	Foes.Ajdaha.draw_high(g, c)
	for f in fires:
		if f.get("big", false):
			continue
		if g.fx.orb(g, c, f["pos"] + Vector2(0, -20), f.get("blue", false)):
			continue
		c.draw_circle(f["pos"] + Vector2(0, -20), 13.0 + 2.0 * sin(g.time * 20.0), Color(0.2, 0.6, 1.0, 0.45) if f.get("blue", false) else Color(1.0, 0.45, 0.1, 0.45))
		c.draw_circle(f["pos"] + Vector2(0, -20), 8.0, Color("7ad8ff") if f.get("blue", false) else Color("ffb83a"))
		c.draw_circle(f["pos"] + Vector2(0, -20), 4.0, Color("fff6c8"))


func draw_hud(g, c: CanvasItem) -> void:
	for e in g.enemies:
		if e.job.get("boss", false) and not e.dead:
			var r := Rect2(390, 34, 500, 14)
			c.draw_rect(r.grow(4.0), Color("140c14"))
			c.draw_rect(r, Color("3a1a24"))
			c.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(float(e.hp) / float(e.job["full"]), 0.0, 1.0), r.size.y)), Color("d83a3a"))
			c.draw_string(ThemeDB.fallback_font, Vector2(0, 72), Foes.NAMES.get(e.job["kind"], "Дэв"), HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 20, Color("ffd8a0"))
