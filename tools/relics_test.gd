extends RefCounted
# Древнее оружие: где лежит, что даётся один раз, чем бьёт и чего не может: --scn --district=city --only=relics_test
const City := preload("res://tools/city_test.gd")
const Arms := preload("res://tools/arms_test.gd")
const SiabT := preload("res://tools/siab_test.gd")
static var g
static var R


static func _ok(what: String, good: bool, more = "") -> void:
	City._say(what, good, more)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	Arms.g = g
	Arms.F = g.Feats
	R = g.Relics
	R.restore(null)
	_numbers()
	_blows()
	_supers()
	_finds()
	R.restore(null)
	return "relics ok=%s %s" % [City.bad.is_empty(), " | ".join(City.bad)]


# сила в пределах своей ступени: ковка дома остаётся нужной
static func _numbers() -> void:
	var A: Dictionary = g.Mettle.ATK
	var W: Dictionary = g.WEAPONS
	for id: String in R.LIST:
		_ok(id + ": булат сильнее", W[id]["cd"] > 0.0 and A[id] / float(W[id]["cd"]) < A["bulat"] / float(W["bulat"]["cd"]), [A[id], W[id]["cd"]])
		_ok(id + ": не продать", not g.GOODS.has(id) and g.Peddle.good(g, id) == "")
		_ok(id + ": у врагов не бывает", W[id]["max"] < 0)
		_ok(id + ": на стойке по слову", g.KITS[id]["wid"] == id and id in g.KIT_ORDER)
		var row: Array = g.Combos.LIST[id].map(func(q): return q["m"])
		for m: String in row + [g.Combos.SUPER[id]["m"]]:
			_ok("нет кадров " + m, ResourceLoader.exists("res://art/hero/%s.png" % m) and g.Combos.PATH.has(m))
	for id: String in R.LIST:
		_ok(id + ": в кузне не сковать", not g.smithy.LIST.any(func(r): return r["id"] == id))


static func _foe(type: String, dx: float, dy := 0.0):
	var e = Arms._foe(type, dx, dy)
	e.job.erase("brain")
	return e


# удар серии номер n
static func _blow(w: String, n: int) -> void:
	var h = g.hero
	h.move_w = w
	h.move_i = n
	h.move = g.Combos.LIST[w][n]["m"]


static func _blows() -> void:
	Arms._room()
	var h = g.hero
	var dir := Vector2.RIGHT
	for w: String in R.LIST:
		Arms._ready_with(w)
		_ok("в руке " + w, g.Feats.id(g) == w, g.Feats.id(g))
	Arms._ready_with("akinak")
	var e = _foe("shield", 60.0)
	_blow("akinak", 0)
	_ok("первый укол щит держит", not g.Feats.touch(g, e, 1, dir * 60.0) and g._shield_blocks(e, dir))
	_blow("akinak", 2)
	_ok("третий сквозь щит", g.Feats.touch(g, e, 1, dir * 60.0) and e.hp < 60, e.hp)
	Arms._ready_with("mahayra")
	e = _foe("guard", 70.0)
	e.windup = 0.3
	_blow("mahayra", 2)
	g.Feats.touch(g, e, 2, dir * 70.0)
	_ok("махайра выбивает на замахе", not e.armed and e.hp < 60, [e.armed, e.hp])
	e = _foe("guard", 70.0)
	e.job["bossy"] = true
	e.windup = 0.3
	g.Feats.touch(g, e, 2, dir * 70.0)
	_ok("у босса не выбить", e.armed)
	Arms._ready_with("gurz")
	e = _foe("guard", 70.0)
	_blow("gurz", 2)
	g.Feats.touch(g, e, 3, dir * 70.0)
	_ok("рога подбрасывают", e.job.has("toss") and e.job.has("felled"), e.job)
	e.job.erase("brain")
	var top := 0.0
	for i in 60:
		R.soar(g, e, 1.0 / 60.0)
		top = maxf(top, R.lift(e))
	_ok("взлетел и упал", top > 60.0 and not e.job.has("toss"), top)
	e.stun = 0.0
	g.Feats.touch(g, e, 3, dir * 70.0)
	_ok("второй раз подряд не подбросить", not e.job.has("toss"))
	e = _foe("guard", 70.0)
	e.job["bossy"] = true
	g.Feats.touch(g, e, 3, dir * 70.0)
	_ok("босса не подбросить", not e.job.has("toss") and e.stun <= 0.1 and e.hp < 60, [e.stun, e.hp])
	Arms._ready_with("baktra")
	e = _foe("shield", 70.0)
	_blow("baktra", 1)
	g.Feats.touch(g, e, 3, dir * 70.0)
	_ok("обух срывает щит", e.brk_t > 5.0 and e.hp < 60 and not g._shield_blocks(e, dir), [e.brk_t, e.hp])
	h.move = ""


static func _hold(w: String, foes: Array) -> void:
	for q in foes:
		q.job["brain"] = func(_g, _e, _dt): pass
	Arms._tick(110, true, true)
	Arms._tick(1)


static func _supers() -> void:
	var h = g.hero
	for w: String in R.LIST:
		Arms._ready_with(w)
		var e = _foe("shield", 70.0)
		var f = _foe("shield", 125.0, 6.0)
		h.move = ""
		h.face = 0.0
		if w == "orlat":
			g.Feats.release(g, h.pos + Vector2(200, 0))
			_ok("выпад: свой рывок", h.roll_t > 0.3 and h.dodge == "rush", [h.roll_t, h.dodge])
			for i in 40:
				g.enemies.map(func(q): q.windup = 0.0)
				Arms._tick(1)
			_ok("выпад сквозь строй", e.hp < 60 and f.hp < 60 and h.pos.x > Arms.mid.x + 110.0, [e.hp, f.hp, h.pos.x - Arms.mid.x])
			continue
		g.Feats.release(g, h.pos + Vector2(200, 0))
		_ok(w + ": супер своим движением", g.Combos.on(g) and h.move == g.Combos.SUPER[w]["m"], h.move)
		var pal = g.Hero.new()
		g.Combos.decode(g, pal, w, g.Combos.code(h))
		_ok(w + ": друг видит супер", pal.move == h.move)
		var up := false
		for i in 60:
			Arms._tick(1)
			up = up or e.job.has("toss")
		if w == "mahayra":
			_ok("щит супер махайры держит", e.hp == 60 and e.armed, e.hp)
		else:
			_ok(w + ": супер достал", e.hp < 57, e.hp)
		if w == "gurz": _ok("супер подбросил", up)
		if w == "baktra": _ok("супер сорвал щит", e.brk_t > 5.0, e.brk_t)
		_ok(w + ": серия потом сначала", h.move_t <= 0.0)
	Arms._ready_with("mahayra")
	var e = _foe("guard", 70.0)
	h.face = 0.0
	g.Feats.release(g, h.pos + Vector2(200, 0))
	Arms._tick(60)
	_ok("супер махайры выбил сразу", not e.armed and g.props.any(func(p): return p["name"] == "weapon_drop"))


static func _finds() -> void:
	R.restore(null)
	g.kits_own = ["sling", "knife"]
	g.kit = "knife"
	# победа над дэвом и рыцарем
	var D = g.deep
	for q in [["dev", "gurz"], ["knight", "baktra"]]:
		g.props = g.props.filter(func(p): return p["name"] != "relic")
		R.won(g, q[0], g.hero.pos / 48.0)
		var p: Array = g.props.filter(func(x): return x["name"] == "relic")
		_ok("лежит после " + q[0], p.size() == 1)
		p[0]["use"].call(g, p[0])
		_ok("взял " + q[1], R.found.has(q[1]) and q[1] in g.kits_own and g.kit == q[1])
		g.props = g.props.filter(func(x): return x["name"] != "relic")
		R.won(g, q[0], g.hero.pos / 48.0)
		_ok("второй раз не лежит: " + q[0], not g.props.any(func(x): return x["name"] == "relic"))
	R.won(g, "marid", g.hero.pos / 48.0)
	_ok("за других ничего", not g.props.any(func(x): return x["name"] == "relic"))
	_ok("дважды не взять", not R.take(g, "gurz") and g.kits_own.count("gurz") == 1)
	# отобрали: находка не возвращается, вещь ждёт выкупа
	g.kits_own.erase("gurz")
	_ok("отобранное не лежит снова", not R.take(g, "gurz"))
	# сохранение
	var d = JSON.parse_string(JSON.stringify(R.data()))
	R.restore(d)
	_ok("сохранение", R.found.size() == 2 and R.found.has("baktra"), R.found)
	R.restore({"x": 1})
	_ok("мусор и старое сохранение", R.found.is_empty())
	R.restore(["gurz", 5, "nope"])
	_ok("чужие имена не берём", R.found.keys() == ["gurz"])
	# по сети: своего оружия больше тридцати двух
	var m: int = g.net.den._mask(g.KIT_ORDER, ["sling", "akinak", "baktra"])
	var s := StreamPeerBuffer.new()
	s.put_64(m)
	s.seek(0)
	_ok("маска оружия", g.net.den._pick(g.KIT_ORDER, s.get_64()) == ["sling", "akinak", "baktra"])
	_ok("друг принёс", R.brought(g, 0) and R.found.has("akinak") and "akinak" in g.kits_own and not R.brought(g, 99))
	# сундук в лазе
	R.restore(null)
	var U = g.Under
	U.chest = {}
	_ok("акинак ждёт в одном лазе", R.waits(g, "slums") and not R.waits(g, "caravan"))
	for old in [false, true]:
		R.restore(null)
		U.chest = {"slums": true} if old else {}
		var box := {"kind": "use", "t0": 0.0}
		var coins: int = g.hero.coins
		U._open(g, "slums", box)
		_ok("сундук отдал акинак", R.found.has("akinak") and box["kind"] == "deco", old)
		_ok("монеты второй раз не дают", (g.hero.coins == coins) == old, [g.hero.coins, coins])
	U.chest = {}
	# ущелье
	var S = g.Siab
	City._fresh("village")
	g.Road.whole = true
	R.restore(null)
	SiabT.g = g
	SiabT.S = S
	S.restore(null)
	var post: Array = SiabT._posts("village")
	if post.is_empty():
		_ok("тропа в ущелье", false)
		return
	g.hero.pos = post[0]["pos"] + Vector2(0, 26)
	Arms._tick(4)
	g.inp["interact"] = true
	Arms._tick(1)
	g.inp["interact"] = false
	Arms._tick(6)
	_ok("в ущелье", S.on(g))
	if not S.on(g):
		return
	var sw: Array = g.props.filter(func(p): return p["name"] == "relic")
	_ok("меч на утёсе", sw.size() == 1 and S.ch(g, sw[0]["pos"]) == ".", sw.size())
	_ok("на утёс только крюком", _island(sw[0]["pos"]))
	_ok("махайра под водой", S.ch(g, R.lake(g)) == "~", S.ch(g, R.lake(g)))
	g.hero.pos = R.lake(g) + Vector2(20, 0)
	S.S["last"] = g.hero.pos
	Arms._tick(10)
	_ok("с поверхности не взять", not R.found.has("mahayra"))
	g.inp["roll"] = true
	Arms._tick(1)
	g.inp["roll"] = false
	Arms._tick(20)
	_ok("нырнул и взял", R.found.has("mahayra") and g.kit == "mahayra", S.S["under"])
	sw[0]["use"].call(g, sw[0])
	_ok("меч взят", R.found.has("orlat"))
	S.leave(g)


# пешком, вплавь и по стене до места не дойти: вокруг скала и пропасть
static func _island(p: Vector2) -> bool:
	var S = g.Siab
	var from := Vector2i((p / 48.0).floor())
	var seen := {from: true}
	var todo := [from]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			var k: String = S.ch(g, (Vector2(n) + Vector2(0.5, 0.5)) * 48.0)
			if not seen.has(n) and not k in ["#", "o", ""]:
				seen[n] = true
				todo.append(n)
		if seen.size() > 120:
			return false
	return true
