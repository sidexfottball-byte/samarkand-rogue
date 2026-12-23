extends RefCounted
# Жизнь улочек между местами: бочки и деревья у стен, дозор, разбойники, арки, лазы и дворы в тупиках.
# Сам план (где какая улочка) лежит в lanes.gd. В каждом тупике что-то есть: тайник, сундук, сад или укрытие.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Lanes := preload("res://lanes.gd")
const Places := preload("res://places.gd")

# что в дворах по кругу. Рядом стоящие дворы получаются разными
const KINDS := ["cache", "home", "dog", "garden", "well", "craft", "den", "hay"]
const LOOT := [["suzani", "Сюзане", 24], ["kumgan", "Медный кумган", 20], ["lagan", "Риштанский ляган", 22], ["atlas", "Отрез атласа", 26]]


static func floor_of(nook: int) -> String:
	return "nook_green" if KINDS[nook % KINDS.size()] in ["garden", "hay"] else "nook"


# всё, чья середина попала в этот кусок города
static func fill(g, town, c: Dictionary) -> void:
	var box := Rect2i(c["base"], c["size"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + int(c["n"])
	var main := []
	var small := []
	var nook := 0
	for q in Lanes.LANES:
		var r := Rect2i(q[0], q[1], q[2], q[3])
		var mine := box.has_point(r.get_center())
		match q[4]:
			"main", "stub":
				if mine:
					main.append(r)
			"alley", "dead":
				if mine:
					small.append(r)
			"square":
				if mine:
					_square(g, c, r, rng)
			"nook":
				if mine:
					_nook(g, c, r, nook, rng)
				nook += 1
	for r in main:
		_dress(g, town, c, r, rng)
	for a in Lanes.ARCHES:
		if box.has_point(Vector2i(a[0], a[1])):
			_arch(g, c, a, rng)
	for h in Lanes.HOLES:
		if box.has_point(Vector2i(h[0], h[1])):
			_hole(g, c, h)
	_watch(g, town, c, main, small)
	if town.was_day:
		town.people(g, c, 6 if c["id"] in ["bazaar", "registan", "home", "craft"] else 4)


static func _at(c: Dictionary, x: float, y: float) -> Vector2:
	return Vector2(x, y) - Vector2(c["org"])      # build_off уже прибавлен


# ---------- вдоль стен ----------

static func _wall(town, x: int, y: int, step: Vector2i) -> bool:
	for k in range(-1, 2):
		if town.is_floor(x + step.x * k, y + step.y * k):
			return false
	return true


static func _dress(g, town, c: Dictionary, r: Rect2i, rng) -> void:
	var flat := r.size.x > r.size.y
	var n := maxi(r.size.x, r.size.y)
	if mini(r.size.x, r.size.y) < 3:
		return
	var k: int = 2 + rng.randi() % 3
	while k < n - 2:
		var far: bool = rng.randf() < 0.4
		var x := r.position.x + (k if flat else (r.size.x - 1 if far else 0))
		var y := r.position.y + ((r.size.y - 1 if far else 0) if flat else k)
		var out := Vector2i(0, 1 if far else -1) if flat else Vector2i(1 if far else -1, 0)
		var roll: int = rng.randi() % 12
		k += 5 + rng.randi() % 5
		if not town.is_floor(x, y) or not _wall(town, x + out.x, y + out.y, Vector2i(1, 0) if flat else Vector2i(0, 1)):
			k -= 3
			continue
		if Lanes.HOLES.any(func(h): return maxi(absi(h[2] - x), absi(h[3] - y)) < 2 or maxi(absi(h[0] - x), absi(h[1] - y)) < 2):
			continue
		var at := _at(c, x + 0.5, y + 0.5)
		match roll:
			0, 1: Places._hide(g, at.x, at.y)
			2, 3: g._prop("crate", at.x, at.y, g._circ(20))
			4, 5: g._prop("plant", at.x, at.y, g._circ(14))
			6, 7: g._prop("lampstand", at.x, at.y, [[Vector2(0, -4), 10.0]], true)
			8, 9: g._prop("tut", at.x, at.y + 0.1, [[Vector2(0, -8), 16.0]], true)
			10: Places._loot(g, "sack", at.x, at.y, "Мешок риса", 10, 0.9)
			11: g._prop("urn", at.x, at.y, g._circ(12))


# ---------- площадь на перекрёстке ----------

static func _square(g, c: Dictionary, r: Rect2i, rng) -> void:
	var o := _at(c, r.position.x, r.position.y)
	var mid := o + Vector2(r.size) * 0.5
	if rng.randi() % 2 == 0:
		g._prop("fountain", mid.x, mid.y + 0.4, [[Vector2(0, -22), 66.0]])
	else:
		g._prop("tut", mid.x, mid.y + 0.4, [[Vector2(0, -8), 16.0]], true)
		g._prop("table", mid.x + 1.8, mid.y + 0.4, [[Vector2(0, -8), 30.0]])
		g._prop("cushion", mid.x + 2.9, mid.y + 0.5, [], false, "deco")
	for x in [0.5, r.size.x - 0.5]:
		g._prop("lampstand", o.x + x, o.y + 0.7, [[Vector2(0, -4), 10.0]], true)


# ---------- двор в тупике ----------

static func _nook(g, c: Dictionary, r: Rect2i, i: int, rng) -> void:
	var o := _at(c, r.position.x, r.position.y)
	var e := o + Vector2(r.size)
	var mid := (o + e) * 0.5
	var thing: Array = LOOT[rng.randi() % LOOT.size()]
	match KINDS[i % KINDS.size()]:
		"cache":      # тайник под плитой: кто-то спрятал и ушёл
			Places._stash(g, mid.x + 0.6, o.y + 1.6, 25 + rng.randi() % 25)
			Places._hide(g, o.x + 0.5, o.y + 1.5)
			g._prop("crate", e.x - 0.5, o.y + 0.5, g._circ(20))
		"home":       # живут люди: бельё на верёвке, стол, хозяин дома
			g._prop("laundry", mid.x, o.y + 2.0, [], false, "deco", {"draw": _hang.bind(g, 3)})
			Places._loot(g, thing[0], e.x - 0.6, o.y + 0.7, thing[1], thing[2], 1.0)
			g._prop("table", mid.x, mid.y + 0.4, [[Vector2(0, -8), 30.0]])
			g._prop("cushion", mid.x - 1.2, mid.y + 0.5, [], false, "deco")
			Places._snack(g, o.x + 0.7, o.y + 0.8, "Лепёшки у очага", "Лепёшка", 14)
			if g._is_day():
				_tenant(g, mid + Vector2(1.6, 0.8), i)
		"dog":        # сундук сторожит пёс
			Places._chest(g, mid.x, o.y + 0.7, "Сундук соседа", 34 + rng.randi() % 20, 2)
			g._enemy("hound", mid.x, o.y + 2.2, [Vector2(mid.x, o.y + 2.2)], PI / 2.0)
			g._prop("plant", o.x + 0.5, o.y + 0.5, g._circ(14))
		"garden":     # сад: на тутовник можно залезть
			Places._trees(g, [Vector2(o.x + 1.2, o.y + 1.6), Vector2(e.x - 1.2, o.y + 1.6)])
			Places._snack(g, mid.x, o.y + 0.8, "Виноград со двора", "Виноград", 12)
			if i % 16 >= 8:
				Places._loot(g, thing[0], mid.x, e.y - 1.4, thing[1], thing[2], 1.0)
		"well":       # колодец и вода: перевести дух
			g._prop("well", mid.x, o.y + 2.0, [[Vector2(0, -14), 34.0]])
			g._prop("urn", e.x - 0.6, o.y + 0.7, [], false, "heart", {"label": "Прохладная вода", "time": 0.0})
			Places._hide(g, o.x + 0.5, o.y + 0.6)
			if g._is_day():
				_tenant(g, mid + Vector2(-1.4, 1.0), i)
		"craft":      # мастерская под открытым небом
			g._prop("loom" if i % 16 < 8 else "anvil", mid.x - 1.4, o.y + 1.4, [[Vector2(0, -8), 24.0]])
			Places._loot(g, thing[0], mid.x + 1.0, o.y + 0.7, thing[1], thing[2], 1.0)
			Places._knives(g, e.x - 0.6, o.y + 0.7, 2)
			if g._is_day():
				_tenant(g, mid + Vector2(0.4, 1.0), i)
		"den":        # разбойники делят добычу
			Places._chest(g, mid.x, o.y + 0.7, "Доля разбойников", 44 + rng.randi() % 20, 3)
			Places.gang(g, mid.x - 1.2, mid.y + 0.4, [Vector2(mid.x - 1.2, mid.y + 0.4)])
			g._prop("crate", o.x + 0.5, o.y + 0.5, g._circ(20))
			Places._hide(g, e.x - 0.5, o.y + 0.5)
		"hay":        # сеновал: спрятаться от погони
			g._prop("hay", o.x + 1.4, o.y + 1.4, g._circ(26), false, "hide", {"hide": "barrel", "label": "Спрятаться в стоге"})
			g._prop("cart", e.x - 1.6, o.y + 1.3, [[Vector2(-20, -8), 24.0], [Vector2(20, -8), 24.0]], true)
			Places._loot(g, "sack", mid.x, o.y + 0.7, "Мешок зерна", 14, 0.9)


static func _tenant(g, at: Vector2, i: int) -> void:
	var e = g._civ("citizen", ["citizen_w", "elder", "citizen", "citizen2"][i % 4], (at + g.build_off) * TS)
	e.cyc = 20.0 + i % 7 * 5.0
	e.face = PI / 2.0


# ---------- арки и бельё над головой ----------

static func _see_through(g, p: Dictionary, w: float, h: float) -> Color:
	var d: Vector2 = g.hero.pos - p["pos"]
	return Color(1, 1, 1, 0.45 if absf(d.x) < w and d.y < 6.0 and d.y > -h else 1.0)


static func _arch(g, c: Dictionary, a: Array, rng) -> void:
	var w := int(a[2])
	var at := _at(c, a[0] + w * 0.5, a[1] + 1.0)
	if rng.randi() % 5 < 2:
		g._prop("laundry", at.x, at.y, [], false, "deco", {"draw": _hang.bind(g, w)})
		return
	var look: int = rng.randi() % 4
	g._prop("arch", at.x, at.y, [], false, "deco", {"draw": func(cv, p):
		Pix.spr(cv, "arch%d" % w, p["pos"], 3, look, false, _see_through(g, p, w * 24.0 + 8.0, 150.0))})


static func _hang(cv: CanvasItem, p: Dictionary, g, w: int) -> void:
	Pix.spr(cv, "laundry%d" % w, p["pos"] + Vector2(0, -48), 3, int(g.time * (6.0 if Pix.Props.has("laundry2") else 1.6) + p["pos"].x) % Pix.Props.count("laundry2", 2), false, _see_through(g, p, w * 24.0, 90.0))


# лаз сквозь дом: вор пролезет, стража побежит кругом
static func _hole(g, c: Dictionary, h: Array) -> void:
	var a := _at(c, h[0] + 0.5, h[1] + 0.55)
	var b := _at(c, h[2] + 0.5, h[3] + 0.55)
	Places._way(g, "burrow", a, "Пролезть в лаз", "burrow", b, "Пролезть в лаз", 4.0)


# ---------- кто ходит ----------

static func _ends(c: Dictionary, r: Rect2i) -> Array:
	var half := mini(r.size.x, r.size.y) * 0.5
	var a := _at(c, r.position.x + half, r.position.y + half)
	var b := _at(c, r.end.x - half, r.end.y - half)
	return [a, b]


static func _watch(g, town, c: Dictionary, main: Array, small: Array) -> void:
	var n: int = c["n"]
	main.sort_custom(func(a, b): return maxi(a.size.x, a.size.y) > maxi(b.size.x, b.size.y))
	small.sort_custom(func(a, b): return maxi(a.size.x, a.size.y) > maxi(b.size.x, b.size.y))
	if c["id"] != "slums":
		# дозор ходит по самой длинной улице куска, ночью выходит второй
		for k in mini(main.size(), 1 if town.was_day else 2):
			var way := _ends(c, main[k])
			g._enemy("watch" if (n + k) % 3 == 0 else "guard", way[0].x, way[0].y, way)
	if small.size() > 0 and (c["id"] in ["slums", "oldgrave", "caravan"] or not town.was_day and n % 2 == 1):
		var way := _ends(c, small[0])
		Places.gang(g, way[0].x, way[0].y, way)
