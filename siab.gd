extends RefCounted
# Ущелье Сиаб: дикое место за городом, между Кишлаком и берегом мастеров. Туда ходят не воровать, а двигаться.
# Вниз по воде: из верхней заводи поток сам несёт мимо камней к водопаду и в озеро. Обратно по скале: стена с выступами,
# узкий карниз над пропастью, где порыв ветра надо переждать, и кольца для крюка с верёвкой.
# В заводи и в озере плавают. Пробел: нырнуть, под водой есть ход в грот. Сорвался — снова на последнем твёрдом месте, сердец не теряет.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const Art := preload("res://house_art.gd")
const W := 56
const H := 57
# карта слоями, поздний поверх раннего: знак, x, y, ширина, высота. Что не закрашено — скала
const LAY := [
	[".", 2, 3, 25, 9], [",", 11, 4, 3, 8], ["~", 14, 4, 13, 8], ["B", 10, 7, 6, 1],
	[".", 29, 3, 11, 7], ["B", 27, 5, 2, 2],
	["o", 40, 4, 4, 4], [".", 44, 3, 6, 6],
	["v", 18, 12, 5, 7], [">", 18, 19, 10, 5], ["v", 28, 19, 5, 12], ["<", 17, 31, 16, 5], ["v", 12, 31, 5, 9], ["W", 12, 40, 5, 3],
	["~", 10, 43, 25, 11], [",", 20, 48, 4, 3], ["^", 8, 47, 2, 3], [",", 2, 45, 6, 7],
	[",", 35, 43, 8, 11], [".", 43, 43, 10, 11],
	["C", 38, 33, 5, 10], [".", 36, 29, 14, 4], ["C", 45, 19, 4, 10], [".", 44, 16, 6, 3], ["L", 38, 17, 6, 1], [".", 33, 14, 5, 4], ["o", 33, 10, 5, 4]]
const FLOW := {"v": Vector2.DOWN, ">": Vector2.RIGHT, "<": Vector2.LEFT, "W": Vector2.DOWN}
const PULL := 250.0                 # так несёт поток
const FALL := 430.0
const AIR := 5.5                    # на столько хватает воздуха
const WIND := [3.4, 0.8, 1.3]       # тихо, шумит, дует
const ROCKS := [[19.6, 15.4], [22.0, 17.6], [24.2, 21.0], [30.0, 23.4], [31.8, 26.6], [29.4, 28.6], [26.0, 33.2], [21.6, 32.6], [15.4, 34.6], [13.4, 37.2]]
const COINS := [[20.8, 13.4], [18.9, 16.8], [20.6, 20.2], [26.4, 22.6], [31.2, 21.4], [29.0, 25.4], [31.0, 29.4], [28.6, 33.8], [24.0, 34.2], [19.4, 34.4], [14.2, 33.0], [15.6, 36.4]]
# кольца: само кольцо и две стороны
const RINGS := [[Vector2(35.5, 10.6), Vector2(35.5, 14.8), Vector2(35.5, 9.0)], [Vector2(42.0, 4.0), Vector2(39.0, 6.2), Vector2(45.2, 6.2)]]
const GATES := {"village": Vector2(3.2, 4.2), "craft": Vector2(51.0, 44.2)}
const FISHING := [Vector2(15.4, 7.5), Vector2(35.5, 48.4), Vector2(22.0, 50.6)]
const HOOK := Vector2(41.0, 30.6)
const CHESTS := {"cave": [Vector2(4.0, 47.0), 160, "Сундук в гроте"], "nest": [Vector2(47.4, 4.6), 120, "Сундук на утёсе"]}

static var hook := false             # крюк с верёвкой найден
static var got := {}                 # сундук -> день
static var S := {}
static var _map := []


static func data() -> Dictionary:
	return {"hook": hook, "got": got}


static func restore(d) -> void:
	hook = false
	got = {}
	S = {}
	if d is Dictionary:
		hook = d.get("hook", false) is bool and d.get("hook", false)
		if d.get("got") is Dictionary:
			for k in d["got"]:
				if CHESTS.has(k) and (d["got"][k] is float or d["got"][k] is int):
					got[k] = int(d["got"][k])


static func map() -> Array:
	if _map.is_empty():
		for y in H:
			_map.append("#".repeat(W))
		for q in LAY:
			for y in range(q[2], q[2] + q[4]):
				_map[y] = _map[y].substr(0, q[1]) + String(q[0]).repeat(q[3]) + _map[y].substr(q[1] + q[3])
		_rough()
	return _map


# берега не по линейке: углы срезаны, края то выступают, то отступают. Возле стены, карниза, пропасти и потока не трогаем
static func _rough() -> void:
	var old := _map.duplicate()
	var see := func(x: int, y: int) -> String: return old[y][x] if x >= 0 and y >= 0 and x < W and y < H else "#"
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var me: String = old[y][x]
			var kinds := {}
			for j in range(-2, 3):
				for i in range(-2, 3):
					kinds[see.call(x + i, y + j)] = true
			var land := kinds.keys().filter(func(k): return k != "#")
			if land.size() != 1 or not land[0] in [".", ",", "~"]:
				continue
			var n := 0
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				n += 1 if see.call(x + d.x, y + d.y) == "#" else 0
			var to := me
			if me != "#" and n == 2:
				to = "#"
			elif me == "#" and n == 3 and (Pix._h(x, y / 3, 61) if see.call(x, y - 1) == "#" and see.call(x, y + 1) == "#" else Pix._h(x / 3, y, 62)) > 0.5:
				to = land[0]
			_map[y] = _map[y].substr(0, x) + to + _map[y].substr(x + 1)
	for y in range(1, H - 1):      # лужицы и пятачки, отрезанные от своих
		for x in range(1, W - 1):
			if _map[y][x] != "#" and _map[y][x - 1] == "#" and _map[y][x + 1] == "#" and _map[y - 1][x] == "#" and _map[y + 1][x] == "#":
				_map[y] = _map[y].substr(0, x) + "#" + _map[y].substr(x + 1)


# знак клетки в координатах карты
static func sign_at(x: int, y: int) -> String:
	return map()[y][x] if x >= 0 and y >= 0 and x < W and y < H else "#"


static func boxes() -> Array:
	var used := {}
	var out := []
	for y in H:
		for x in W:
			if sign_at(x, y) == "#" or used.has(Vector2i(x, y)):
				continue
			var ww := 1
			while sign_at(x + ww, y) != "#" and not used.has(Vector2i(x + ww, y)):
				ww += 1
			var hh := 1
			while range(ww).all(func(i): return sign_at(x + i, y + hh) != "#" and not used.has(Vector2i(x + i, y + hh))):
				hh += 1
			for j in hh:
				for i in ww:
					used[Vector2i(x + i, y + j)] = true
			out.append([x, y, ww, hh])
	return out


static func on(g) -> bool:
	return not S.is_empty() and g.houses.on


static func at(g, x: float, y: float) -> Vector2:
	return (Vector2(g.houses.plan.vault_at) + Vector2(x, y)) * TS


static func _u(g, v: Vector2) -> Vector2:
	return Vector2(g.houses.plan.vault_at) + v


# что под ногами
static func ch(g, p: Vector2) -> String:
	if not on(g):
		return ""
	var t := Vector2i((p / TS).floor()) - Vector2i(g.houses.plan.vault_at)
	return sign_at(t.x, t.y)


static func wet(c: String) -> bool:
	return c in ["~", "^", "v", ">", "<", "W"]


# ---------- вход ----------

const DOORS := {"village": Vector2(57.0, 34.0), "craft": Vector2(30.0, 40.6)}

static func fill(g, cell: String) -> void:
	if not DOORS.has(cell):
		return
	var spot := preload("res://fest.gd")._free(g, DOORS[cell].x, DOORS[cell].y, 26.0)
	if spot.x < 0.0:
		return
	var p := Places._use(g, "siab_path", spot.x, spot.y, [], "Тропа к ущелью Сиаб", func(gm, q): go(gm, cell, q["pos"] + Vector2(0, 24)))
	p["draw"] = func(c, q): _post(c, q["pos"])
	p["glow"] = func(): return [p["pos"] + Vector2(0, -30), 80.0, 0.4, Color(0.6, 0.85, 1.0)]


# столбик с синей волной: тропа к воде
static func _post(c: CanvasItem, o: Vector2) -> void:
	Pix.shadow(c, o + Vector2(0, -2), 14.0, 0.4)
	c.draw_rect(Rect2(o + Vector2(-5, -58), Vector2(10, 58)), Color("20192c"))
	c.draw_rect(Rect2(o + Vector2(-3, -56), Vector2(6, 54)), Color("8a5a34"))
	c.draw_rect(Rect2(o + Vector2(-27, -64), Vector2(54, 28)), Color("20192c"))
	c.draw_rect(Rect2(o + Vector2(-25, -62), Vector2(50, 24)), Color("b98a4c"))
	c.draw_rect(Rect2(o + Vector2(-25, -62), Vector2(50, 3)), Color("d8ac6a"))
	for k in 2:
		var pts := PackedVector2Array()
		for i in 9:
			pts.append(o + Vector2(-18 + i * 4.5, -54 + k * 9 + (2.5 if i % 2 == 0 else -2.5)))
		c.draw_polyline(pts, Color("2f6f8a"), 3.0)


static func go(g, side: String, back: Vector2) -> void:
	if g.wanted and g.enemies.any(func(e): return not e.dead and e.state == "chase" and e.pos.distance_to(g.hero.pos) < 600.0):
		g._say("Сначала оторвись от погони.", 3.0)
		return
	g.houses.enter(g, {"id": "siab", "cell": side, "seed": 6, "kind": "siab", "trade": side, "at": back, "site": [], "painted": false, "base": back})


static func enter(g) -> void:
	var side: String = g.houses.home["trade"]
	g.houses.run["parkour"] = g.parkour
	g.parkour = g.Parkour.new()
	g.parkour.home = g.lvl
	g.parkour.live = true
	S = {"side": side, "safe": Vector2.ZERO, "vel": Vector2.ZERO, "under": 0.0, "last": Vector2.ZERO, "hop": Vector2.ZERO, "hop_t": 0.0, "wind": 0.0, "stones": [], "next": 2.0, "coins": [], "numb": 0.0, "swing": {}, "t": 0.0, "c": "", "splash": [], "told": {}}
	for y in H:
		for x in W:
			if sign_at(x, y) == "o":
				g.parkour.tiles[Vector2i(g.houses.plan.vault_at) + Vector2i(x, y)] = true
	for q in ROCKS:
		var u := _u(g, Vector2(q[0], q[1]))
		var p: Dictionary = g._prop("siab_rock", u.x, u.y, [[Vector2(0, -8), 19.0]], false, "deco")
		p["draw"] = func(c, w): _draw_rock(g, c, w["pos"])
	for q in COINS:
		S["coins"].append(at(g, q[0], q[1]))
	for id in GATES:
		var u := _u(g, GATES[id])
		var p := Places._use(g, "siab_out", u.x, u.y, [], "Тропа: " + ("Кишлак" if id == "village" else "Квартал мастеров"), func(gm, _p): out(gm, id))
		p["draw"] = func(c, w): _post(c, w["pos"])
	for k in CHESTS:
		_chest(g, k)
	if not hook:
		var u := _u(g, HOOK)
		var p := Places._use(g, "siab_hook", u.x, u.y, [], "Взять крюк с верёвкой", func(gm, w): _take_hook(gm, w))
		p["draw"] = func(c, w): _draw_hook(c, w["pos"] + Vector2(0, -8), true)
		p["glow"] = func(): return [p["pos"], 90.0, 0.7, Color(1.0, 0.9, 0.6)] if p["kind"] == "use" else []
	for v in [Vector2(5.0, 9.6), Vector2(8.6, 5.0), Vector2(31.0, 4.6), Vector2(38.6, 4.4), Vector2(46.0, 51.6), Vector2(50.4, 49.0), Vector2(48.4, 30.6)]:
		var u := _u(g, v)
		g._prop("tut", u.x, u.y, [[Vector2(0, -8), 16.0]], true)
	for k in FISHING.size():
		g.Fishing.spot(g, _u(g, FISHING[k]), 1.3)
	g.houses._place(g, at(g, GATES[side].x, GATES[side].y) + Vector2(0, 40), PI / 2.0)
	S["safe"] = g.hero.pos
	S["last"] = g.hero.pos
	g._say("Ущелье Сиаб. В воде плывут, Пробел: нырнуть." if side == "craft" else "Ущелье Сиаб. Прыгай в заводь, поток сам понесёт к озеру.", 5.0)


# выйти можно с другой стороны: ущелье — короткая дорога через полгорода
static func out(g, id: String) -> void:
	if not g.Road.open(g, id):
		g._say("Там пока стоит стража. Возвращайся той же тропой.", 3.0)
		return
	var to := Vector2.INF
	if id != S["side"]:
		to = (g.Way.off(id) + DOORS[id]) * TS
		for p in g.houses.run["town"].cell_of(id).get("props", []):
			if p["name"] == "siab_path":
				to = p["pos"] + Vector2(0, 24)
	g.houses.leave(g, to, true)


static func _chest(g, k: String) -> void:
	var q: Array = CHESTS[k]
	var u := _u(g, q[0])
	var empty: bool = got.has(k) and g.day_n - int(got[k]) < 5
	var p := Places._use(g, "siab_chest", u.x, u.y, g._circ(18), q[2], func(gm, w): _open(gm, k, w))
	if empty:
		p["kind"] = "deco"
	p["draw"] = func(c, w):
		Pix.shadow(c, w["pos"] + Vector2(0, -3), 20.0, 0.4)
		Pix.spr(c, "chest", w["pos"], 3, 0, false, Color.WHITE if w["kind"] == "use" else Color(0.6, 0.6, 0.6))
		if w["kind"] == "use":
			g.houses._glint(g, c, w["pos"] + Vector2(0, -34))


static func _open(g, k: String, p: Dictionary) -> void:
	var first := not got.has(k)
	got[k] = g.day_n
	p["kind"] = "deco"
	var pay: int = CHESTS[k][1] if first else 45
	g.hero.coins += pay
	g._fx_coins(g.hero.pos)
	g._sfx("chest", null, 0.0)
	g._float("+%d" % pay, g.hero.pos + Vector2(-16, -110), Color("f4d03f"))
	g._save()


static func _take_hook(g, p: Dictionary) -> void:
	hook = true
	p["kind"] = "deco"
	p["draw"] = func(_c, _w): pass
	g._sfx("good", null, 0.0)
	g._say("Крюк с верёвкой! Встань у обрыва под железным кольцом и жми E.", 7.0)
	g._save()


static func leave(g) -> void:
	if S.is_empty():
		return
	if g.houses.run.has("parkour"):
		g.parkour = g.houses.run["parkour"]
	if g.hero.ride != null and g.hero.ride.get("how", "") == "hook":
		g.hero.ride = null
	S = {}


# ---------- движение ----------

# во сколько раз медленнее. Зовёт _update_hero
static func pace(g) -> float:
	if S.is_empty() or not g.houses.on:
		return 1.0
	if S["numb"] > 0.0:
		return 0.2
	var c := ch(g, g.hero.pos)
	if S["under"] > 0.0:
		return 0.72
	return {"~": 0.62, "^": 0.62, "v": 0.55, ">": 0.55, "<": 0.55, "W": 0.0, "C": 0.5, "L": 0.5}.get(c, 1.0)


# Пробел: в воде нырок, на стене прыжок к другому выступу. true — перекат не нужен
static func press(g, move: Vector2) -> bool:
	if S.is_empty() or not g.houses.on:
		return false
	var h = g.hero
	var c := ch(g, h.pos)
	if c in ["~", "^"]:
		if S["under"] <= 0.0:
			S["under"] = 0.001
			_splash(h.pos)
			g._sfx("dive", null, -2.0)
		elif c != "^" and S["under"] > 0.25:
			_up(g)
		return true
	if c == "C":
		if S["hop_t"] <= 0.0 and move.length() > 0.1:
			S["hop"] = move.normalized()
			S["hop_t"] = 0.24
			g._sfx("scrape", null, -8.0)
		return true
	return wet(c) or c == "L"


static func _up(g) -> void:
	S["under"] = 0.0
	_splash(g.hero.pos)
	g._sfx("emerge", null, -4.0)


static func _splash(p: Vector2) -> void:
	S["splash"].append([p, 0.0])


static func update(g, dt: float) -> void:
	if not on(g):
		return
	var h = g.hero
	S["t"] += dt
	S["numb"] = maxf(0.0, S["numb"] - dt)
	for q in S["splash"]:
		q[1] += dt
	S["splash"] = S["splash"].filter(func(q): return q[1] < 0.6)
	if h.ride != null:
		S["vel"] = Vector2.ZERO
		return
	var c := ch(g, h.pos)
	var was: String = S["c"]
	if wet(c) or c in ["C", "L"]:
		h.atk_cd = maxf(h.atk_cd, 0.2)
		h.charge = 0.0
		h.roll_t = 0.0 if wet(c) else h.roll_t
	if wet(c) and not wet(was) and was != "":
		_splash(h.pos)
		g._sfx("dive", null, 0.0)
	S["c"] = c
	_tell(g, c)
	# арка в грот пускает только под водой
	if c == "^" and S["under"] <= 0.0 and ch(g, S["last"]) != "^":
		h.pos = S["last"]
		c = ch(g, h.pos)
	if S["under"] > 0.0:
		S["under"] += dt
		if not c in ["~", "^"]:
			_up(g)
		elif S["under"] > AIR:
			if c == "^":
				_fail(g, "Не хватило воздуха.")
				return
			_up(g)
	# поток несёт сам
	var want := Vector2.ZERO
	if FLOW.has(c):
		want = FLOW[c] * (FALL if c == "W" else PULL)
	elif c == "~" and ch(g, h.pos + Vector2(0, TS * 1.6)) == "v":
		want = Vector2.DOWN * 80.0      # у стока уже тянет
	S["vel"] = (S["vel"] as Vector2).lerp(want, minf(1.0, dt * (9.0 if c == "W" else 4.2)))
	if S["vel"].length() > 6.0 and wet(c):
		var from: Vector2 = h.pos
		h.pos = g._slide(h.pos, S["vel"] * dt, 13.0)
		h.moving = true
		if S["numb"] <= 0.0 and h.pos.distance_to(from) < S["vel"].length() * dt * 0.35 and S["vel"].length() > PULL * 0.6 and c != "W":
			_bump(g)
	for q in S["coins"].duplicate():
		if h.pos.distance_to(q) < 34.0:
			S["coins"].erase(q)
			h.coins += 2
			g._sfx("coin", null, -2.0)
			g._float("+2", q + Vector2(-8, -40), Color("f4d03f"))
	if c == "C":
		_climb(g, dt)
	else:
		S["stones"] = [] if c != "C" and S["stones"].is_empty() else S["stones"].filter(func(q): return q["t"] < 1.6)
		for q in S["stones"]:
			q["t"] += dt
	if c == "L":
		_ledge(g, dt)
	else:
		S["wind"] = 0.0
	if c in [".", ",", "B"]:
		S["safe"] = h.pos
		g.parkour.safe = h.pos
	S["last"] = h.pos


# одна подсказка на каждое новое дело
static func _tell(g, c: String) -> void:
	var k: String = {"~": "swim", "C": "climb", "L": "ledge"}.get(c, "")
	if k == "" or S["told"].has(k):
		return
	S["told"][k] = true
	g._say({"swim": "Пробел: нырнуть и вынырнуть.", "climb": "Лезь по выступам. Пробел: рывок вбок или вверх. Посыпалась пыль: уходи, сейчас упадёт камень.",
		"ledge": "Карниз узкий. Засвистел ветер: зажми Shift и замри, пока не стихнет."}[k], 5.0)


static func _bump(g) -> void:
	S["numb"] = 0.35
	# отбрасывает назад и вбок, туда, где камень кончается ближе
	var ahead: Vector2 = S["vel"].normalized()
	var side := ahead.orthogonal()
	var best := 90.0
	var turn := 1.0
	for q in ROCKS:
		var o: Vector2 = g.hero.pos - at(g, q[0], q[1])
		if o.length() < best:
			best = o.length()
			turn = 1.0 if o.dot(side) >= 0.0 else -1.0
	if g._blocked(g.hero.pos + side * turn * 34.0, 13.0):
		turn = -turn
	S["vel"] = -ahead * PULL * 0.5 + side * turn * PULL * 1.5
	g._sfx("thud", null, 0.0)
	g.juice.shake(4.0) if g.juice.has_method("shake") else null
	var n: int = mini(3, g.hero.coins)
	g.hero.coins -= n
	g._float("Камень!" + (" -%d" % n if n > 0 else ""), g.hero.pos + Vector2(-30, -90), Color("ffb07a"))


static func _climb(g, dt: float) -> void:
	var h = g.hero
	h.face = -PI / 2.0
	if S["hop_t"] > 0.0:
		S["hop_t"] -= dt
		var to: Vector2 = g._slide(h.pos, S["hop"] * 400.0 * dt, 13.0)
		if ch(g, to) in ["C", ".", ",", "L"]:
			h.pos = to
	S["next"] -= dt
	if S["next"] <= 0.0:
		S["next"] = randf_range(1.9, 2.8)
		S["stones"].append({"x": h.pos.x + randf_range(-14.0, 14.0), "y": h.pos.y - 330.0, "t": 0.0, "hit": false})
		g._sfx("scrape", h.pos + Vector2(0, -260), -6.0)
	for q in S["stones"]:
		q["t"] += dt
		var y := stone_y(q)
		if q["t"] > 0.9 and not q["hit"] and absf(q["x"] - h.pos.x) < 27.0 and absf(y - (h.pos.y - 26.0)) < 34.0:
			q["hit"] = true
			g._sfx("thud", null, 0.0)
			g._float("Ой!", h.pos + Vector2(-14, -96), Color("ffb07a"))
			S["numb"] = 0.5
			for k in 12:      # сползает, но не падает
				var to: Vector2 = h.pos + Vector2(0, 10)
				if ch(g, to) == "C" and not g._blocked(to, 13.0):
					h.pos = to
	S["stones"] = S["stones"].filter(func(q): return q["t"] < 1.9)


static func stone_y(q: Dictionary) -> float:
	var f: float = maxf(0.0, q["t"] - 0.9)
	return q["y"] + 420.0 * f + 420.0 * f * f


static func _ledge(g, dt: float) -> void:
	var h = g.hero
	S["wind"] += dt
	var t := fmod(S["wind"], WIND[0] + WIND[1] + WIND[2])
	var before := fmod(S["wind"] - dt, WIND[0] + WIND[1] + WIND[2])
	if t >= WIND[0] and before < WIND[0]:
		g._sfx("whistle", null, -8.0)
	if t > WIND[0] + WIND[1] + 0.12 and not (h.sneaking and not h.moving):
		_fail(g, "Сдуло с карниза. Свистит ветер: Shift и не двигайся.")


static func _fail(g, line: String) -> void:
	var h = g.hero
	S["under"] = 0.0
	S["vel"] = Vector2.ZERO
	S["c"] = ""
	S["wind"] = 0.0
	S["stones"] = []
	g._leave_everything()
	h.pos = S["safe"]
	h.kb = Vector2.ZERO
	S["last"] = h.pos
	g._update_cam(1.0)
	g.cam_f = g.cam
	g.blink = 1.0
	g._sfx("body", null, 0.0)
	g._say(line, 4.0)


# ---------- крюк ----------

static func _ring(g) -> Array:
	if not on(g):
		return []
	for r in RINGS:
		var a := at(g, r[1].x, r[1].y)
		var b := at(g, r[2].x, r[2].y)
		for q in [[a, b], [b, a]]:
			if g.hero.pos.distance_to(q[0]) < 74.0:
				return [at(g, r[0].x, r[0].y), q[0], q[1]]
	return []


static func near(g) -> Dictionary:
	if not on(g) or g.hero.ride != null:
		return {}
	var r := _ring(g)
	if r.is_empty():
		return {}
	return {"type": "use", "label": "Забросить крюк" if hook else "Кольцо. Нужен крюк с верёвкой", "obj": {"use": func(gm, _q): throw(gm), "pos": g.hero.pos}}


static func throw(g) -> void:
	var r := _ring(g)
	if r.is_empty():
		return
	if not hook:
		g._say("Кольцо крепкое. Был бы крюк с верёвкой! Говорят, скалолазы оставили один на уступе, над озером.", 5.0)
		return
	g._leave_everything()
	g.hero.ride = {"how": "hook", "ring": r[0], "from": g.hero.pos, "to": r[2], "t": 0.0}
	g.hero.face = (r[2] - g.hero.pos).angle()
	g._sfx("throw", null, 0.0)


const THROW := 0.34
const FLY := 0.95

static func swing(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	var was: float = r["t"]
	r["t"] += dt
	h.moving = false
	h.sneaking = false
	h.roll_t = 0.0
	if was < THROW and r["t"] >= THROW:
		g._sfx("chain", null, -2.0)
	if r["t"] < THROW:
		return
	var u := clampf((r["t"] - THROW) / FLY, 0.0, 1.0)
	h.pos = (r["from"] as Vector2).lerp(r["to"], 0.5 - 0.5 * cos(u * PI))
	if u >= 1.0:
		h.ride = null
		h.kb = Vector2.ZERO
		g._sfx("land", null, -2.0)
		g.juice.dust(h.pos, 6, Vector2.ZERO, 1.0)


# ---------- вид ----------

static func _draw_hook(c: CanvasItem, o: Vector2, rope: bool) -> void:
	if rope:
		for k in 3:
			c.draw_arc(o + Vector2(0, 2 - k * 3), 13.0, 0.0, TAU, 20, Color("20192c"), 6.0)
		for k in 3:
			c.draw_arc(o + Vector2(0, 2 - k * 3), 13.0, 0.0, TAU, 20, Color("d8c08a"), 3.0)
	for w in [6.0, 3.0]:
		var col := Color("20192c") if w > 4.0 else Color("aab4c4")
		c.draw_line(o + Vector2(0, -26), o + Vector2(0, -8), col, w)
		for s in [-1.0, 1.0]:
			c.draw_arc(o + Vector2(s * 6, -12), 6.0, 0.0 if s < 0 else 0.0, PI, 8, col, w)


static func _draw_rock(g, c: CanvasItem, o: Vector2) -> void:
	var pts := PackedVector2Array([o + Vector2(-22, 2), o + Vector2(-17, -18), o + Vector2(-4, -29), o + Vector2(11, -25), o + Vector2(21, -10), o + Vector2(22, 3), o + Vector2(0, 9)])
	c.draw_colored_polygon(pts, Color("20242f"))
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(-19, 0), o + Vector2(-15, -16), o + Vector2(-4, -26), o + Vector2(9, -22), o + Vector2(18, -9), o + Vector2(19, 1), o + Vector2(0, 6)]), Color("6f6a70"))
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(-15, -14), o + Vector2(-4, -25), o + Vector2(9, -21), o + Vector2(3, -13), o + Vector2(-8, -9)]), Color("9b9698"))
	# пена там, где бьёт поток
	for k in 5:
		var ph := fmod(g.time * 1.3 + k * 0.2, 1.0)
		var s := -1.0 if k % 2 == 0 else 1.0
		c.draw_circle(o + Vector2(s * (20.0 + ph * 14.0), -4.0 + ph * 16.0), 5.0 * (1.0 - ph) + 1.0, Color(0.92, 0.98, 1.0, 0.7 * (1.0 - ph)))


# поверх нарисованной воды: рябь, струи, водопад, тень ныряльщика
static func draw_low(g, c: CanvasItem) -> void:
	if not on(g):
		return
	var org := Vector2i(g.houses.plan.vault_at)
	var a := Vector2i((g.cam_view / TS).floor()) - org - Vector2i(1, 1)
	var b := a + Vector2i(int(1280.0 / g.zoom / TS) + 3, int(720.0 / g.zoom / TS) + 3)
	for y in range(maxi(0, a.y), mini(H, b.y + 1)):
		for x in range(maxi(0, a.x), mini(W, b.x + 1)):
			var k := sign_at(x, y)
			if not wet(k):
				continue
			var o := Vector2(org + Vector2i(x, y)) * TS
			var n := Pix._h(x, y, 5)
			if FLOW.has(k):
				var v: Vector2 = FLOW[k]
				var side := v.orthogonal()
				var quick := 2.6 if k == "W" else 1.5
				for i in (4 if k == "W" else 2):
					var ph := fmod(g.time * quick + n + i * 0.37, 1.0)
					var p: Vector2 = o + Vector2(24, 24) + side * (Pix._h(x + i, y, 9) - 0.5) * 42.0 + v * (ph - 0.5) * TS
					var long := 20.0 if k == "W" else 13.0
					c.draw_line(p - v * long * 0.5, p + v * long * 0.5, Color(0.86, 0.96, 1.0, (0.75 if k == "W" else 0.42) * sin(ph * PI)), 3.0)
				if k == "W" and sign_at(x, y + 1) == "~":
					for i in 4:
						var ph := fmod(g.time * 1.6 + n + i * 0.25, 1.0)
						c.draw_circle(o + Vector2(6 + i * 12, 46 + ph * 12.0), 8.0 * (1.0 - ph) + 3.0, Color(0.93, 0.98, 1.0, 0.6 * (1.0 - ph)))
			elif n > 0.55:
				var ph := fmod(g.time * 0.25 + n * 7.0, 1.0)
				var p := o + Vector2(8 + n * 20.0 + ph * 8.0, 10 + Pix._h(x, y, 7) * 28.0)
				c.draw_line(p, p + Vector2(14, 0), Color(0.78, 0.93, 0.97, 0.34 * sin(ph * PI)), 3.0)
	for q in S["coins"]:
		if g._in_view(q, 60):
			var bob := sin(g.time * 3.0 + q.x) * 2.5
			c.draw_circle(q + Vector2(0, bob), 8.0, Color(0.07, 0.05, 0.05, 0.6))
			c.draw_circle(q + Vector2(0, bob), 6.0, Color("f4d03f"))
			c.draw_circle(q + Vector2(-2, bob - 2), 2.0, Color("fff3c0"))
	for q in S["splash"]:
		var k: float = q[1] / 0.6
		c.draw_set_transform(q[0], 0.0, Vector2(1.0, 0.45))
		c.draw_arc(Vector2.ZERO, 12.0 + 42.0 * k, 0.0, TAU, 26, Color(0.9, 0.98, 1.0, 0.8 * (1.0 - k)), 4.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_high(g, c: CanvasItem) -> void:
	if not on(g):
		return
	for r in RINGS:
		var o := at(g, r[0].x, r[0].y) + Vector2(0, -30)
		if g._in_view(o, 80):
			# скоба в скале и кольцо
			c.draw_line(o + Vector2(-9, -8), o + Vector2(9, -8), Color("20192c"), 10.0)
			c.draw_line(o + Vector2(-8, -8), o + Vector2(8, -8), Color("6c7484"), 6.0)
			c.draw_arc(o + Vector2(0, 2), 10.0, 0.0, TAU, 20, Color("20192c"), 8.0)
			c.draw_arc(o + Vector2(0, 2), 10.0, 0.0, TAU, 20, Color("e0b64a"), 4.0)
	for q in S["stones"]:
		if q["t"] < 0.9:
			for k in 5:
				var ph := fmod(q["t"] * 2.2 + k * 0.2, 1.0)
				c.draw_circle(Vector2(q["x"] + (k - 2) * 8.0, q["y"] + 60.0 + ph * 200.0), 3.0, Color(0.85, 0.76, 0.62, 0.8 * (1.0 - ph)))
		else:
			var o := Vector2(q["x"], stone_y(q))
			c.draw_circle(o, 15.0, Color("20192c"))
			c.draw_circle(o, 12.0, Color("7d7472"))
			c.draw_circle(o + Vector2(-4, -4), 5.0, Color("a49a94"))
	if S["c"] == "L":
		var t := fmod(S["wind"], WIND[0] + WIND[1] + WIND[2])
		if t > WIND[0]:
			var hard := t > WIND[0] + WIND[1]
			for k in 14:
				var ph := fmod(g.time * (2.4 if hard else 1.2) + k * 0.137, 1.0)
				var o: Vector2 = g.hero.pos + Vector2(-420.0 + ph * 840.0, -190.0 + k * 26.0 + sin(ph * 9.0 + k) * 8.0)
				c.draw_line(o, o + Vector2(66 if hard else 30, 5), Color(0.95, 0.96, 1.0, 0.55 if hard else 0.3), 3.0)
	if S["under"] > 0.0:
		var o: Vector2 = g.hero.pos + Vector2(-26, -64)
		c.draw_rect(Rect2(o, Vector2(52, 9)), Color(0.07, 0.05, 0.05, 0.85))
		c.draw_rect(Rect2(o + Vector2(2, 2), Vector2(48.0 * (1.0 - S["under"] / AIR), 5)), Color("7fd8f0") if S["under"] < AIR - 1.6 else Color("ff8a5a"))
	if g.hero.ride != null and g.hero.ride.get("how", "") == "hook":
		var r: Dictionary = g.hero.ride
		var ring: Vector2 = r["ring"] + Vector2(0, -28)
		var hand := _hang(r)
		var tip := ring if r["t"] > THROW else hand.lerp(ring, r["t"] / THROW)
		c.draw_line(hand, tip, Color("2a1c18"), 6.0)
		c.draw_line(hand, tip, Color("d8c08a"), 3.0)
		_draw_hook(c, tip + Vector2(0, 14), false)


static func _hang(r: Dictionary) -> Vector2:
	var u := clampf((r["t"] - THROW) / FLY, 0.0, 1.0)
	return (r["from"] as Vector2).lerp(r["to"], 0.5 - 0.5 * cos(u * PI)) + Vector2(0, -52.0 - 34.0 * sin(u * PI))


# вор в воде, на стене и на верёвке. true — нарисовали сами
static func draw_hero(g) -> bool:
	if not on(g):
		return false
	var h = g.hero
	var c: CanvasItem = g.world
	var style: String = g._hero_style()
	if h.dead:
		return false
	if h.ride != null and h.ride.get("how", "") == "hook":
		var r: Dictionary = h.ride
		if r["t"] < THROW:
			return false
		Pix.shadow(c, h.pos + Vector2(0, 4), 12.0, 0.25)
		g._spr_rig(style, h.face, "climb", 0, _hang(r) + Vector2(0, 62))
		return true
	if h.ride != null:
		return false
	var k := ch(g, h.pos)
	if k == "C":
		var step := int(h.t * 7.0) % 2 if h.moving or S["hop_t"] > 0.0 else 0
		g._spr_rig(style, -PI / 2.0, "climb", step, h.pos + Vector2(randf_range(-2.0, 2.0) if S["numb"] > 0.0 else 0.0, 0))
		return true
	if not wet(k):
		return false
	if S["under"] > 0.0:
		# под водой: тёмный силуэт и пузыри
		g._spr_rig(style, h.face, "prowl", int(h.t * 8.0) % 12, h.pos + Vector2(0, 8), Color(0.10, 0.28, 0.38, 0.62))
		for i in 3:
			var ph := fmod(g.time * 0.9 + i * 0.33, 1.0)
			c.draw_arc(h.pos + Vector2(sin(i * 4.0 + ph * 5.0) * 9.0, -22.0 - ph * 34.0), 3.0 + ph * 2.0, 0.0, TAU, 10, Color(0.85, 0.97, 1.0, 0.7 * (1.0 - ph)), 1.5)
		return true
	# видно голову и плечи
	var bob := 34.0 + 2.5 * sin(g.time * (5.0 if h.moving else 2.0))
	var line: float = h.pos.y + 2.0
	c.draw_set_transform(h.pos + Vector2(0, 2), 0.0, Vector2(1.0, 0.36))
	c.draw_circle(Vector2.ZERO, 25.0, Color(0.06, 0.2, 0.27, 0.45))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	g._spr_rig_clip(style, h.face, "stride" if h.moving else "breathe", int(h.t * 10.0) % 12, h.pos + Vector2(0, bob), line)
	c.draw_set_transform(h.pos + Vector2(0, 2), 0.0, Vector2(1.0, 0.36))
	for i in 2:
		var ph := fmod(g.time * 1.1 + i * 0.5, 1.0)
		c.draw_arc(Vector2.ZERO, 20.0 + ph * 22.0, 0.0, TAU, 24, Color(0.88, 0.98, 1.0, 0.6 * (1.0 - ph)), 3.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true
