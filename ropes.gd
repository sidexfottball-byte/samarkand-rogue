extends RefCounted
# Канаты между крышами. По лестнице вверх (E), по канату A и D, руки раскинуты: идёт ровно, а бегом (правая кнопка)
# раскачивается и может сорваться. Стража в погоне лезет следом. На том краю E: обрубить канат, и все, кто на нём,
# летят в сено или в арык: мокрые, злые, но живые. Канат натянут снова на другой день.
# h.rope — где вор на канате (у друга по сети её собирает net_show.gd), e.job["rope"] — где стражник.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const Rig := preload("res://rig.gd")

const HIGH := 114.0                # канат над мостовой
const LEDGE := 15.0                # столько за краем стены стоят на крыше
const WALK := 95.0
const RUN := 205.0
const CREEP := 60.0
const GUARD := 80.0
const SWING := 0.62                # бегом равновесие уходит за полторы секунды
const CUT := 0.55
const MOST := 3                    # столько стражи канат держит разом
const DAZED := 2.8                 # сколько стражник выбирается из сена или арыка
const HOP := 0.4
const SEEN := 0.55                 # наверх смотрят редко
const SLIDE := 0.95               # спуск по верёвке
enum Phase {CLIMB, WALK, CUT, KICK, DOWN, FALL}
# кусок города, клетки от стены до стены, строка. Последнее число: на этой клетке вместо левой стены столб
const LIST := [
	["craft", 76, 83, 12], ["shahizinda", 186, 194, 34], ["observatory", 238, 245, 39], ["koksaray", 42, 54, 97], ["bibi", 118, 125, 98], ["bibi", 143, 149, 118],
	["bazaar", 254, 265, 111], ["registan", 147, 159, 152], ["mahalla", 185, 202, 171], ["caravan", 279, 285, 175], ["gur", 5, 14, 231], ["rich", 173, 182, 231],
	["home", 256, 262, 234], ["slums", 298, 308, 203],
]
const POSTS := ["mahalla", "school"]         # с левого края не крыша, а столб с площадкой
# площадки на столбе без каната: с них прыгают на навесы Базара. Номера идут следом за канатами
const PERCH := [["bazaar", Vector2(212.8, 94.4)], ["bazaar", Vector2(236.9, 103.7)]]

static var by := {}                # номер каната -> он сам
static var wear := {}              # что порвано сегодня: "c номер" -> [день, край], "t место" -> [день, прыжков]
static var told := false           # подсказку про край вор уже читал


# ---------- расстановка ----------

static func fill(g, c: Dictionary) -> void:
	for i in LIST.size():
		var o: Array = LIST[i]
		if o[0] == c["id"]:
			_hang(g, c, i, o)
	for k in PERCH.size():
		if PERCH[k][0] == c["id"]:
			_perch(g, c, LIST.size() + k, PERCH[k][1] * TS)


# вор вышел из логова в тот же день: город собран заново, а порванное порвано
static func worn(g, key: String) -> int:
	var q = wear.get(key)
	return int(q[1]) if q != null and int(q[0]) == g.day_n and not g.foreign else -1


static func wears(g, key: String, day: int, n: int) -> void:
	if not g.foreign:
		wear[key] = [day, n]


static func data(g) -> Dictionary:
	var out := {}
	for k in wear:
		if int(wear[k][0]) >= g.day_n - 1:
			out[k] = wear[k]
	return out


static func restore(d) -> void:
	wear = {}
	if d is Dictionary:
		for k in d:
			if d[k] is Array and d[k].size() == 2 and (d[k][0] is float or d[k][0] is int) and (d[k][1] is float or d[k][1] is int):
				wear[str(k)] = [int(d[k][0]), clampi(int(d[k][1]), 0, 9)]


static func count() -> int:
	return LIST.size() + PERCH.size()


# в каком куске города
static func where(i: int) -> String:
	return LIST[i][0] if i < LIST.size() else PERCH[i - LIST.size()][0]


static func _perch(g, c: Dictionary, i: int, at: Vector2) -> void:
	var r := {"i": i, "a": at, "b": at, "len": 0.0, "cut": true, "perch": true, "side": 0, "nodes": [], "rest": 0.0, "soft": [], "props": [], "post": true, "ride": 0.0}
	by[i] = r
	var v: Vector2 = foot(r, 0) / TS - c["org"]
	var p := Places._use(g, "rope_ladder", v.x, v.y - 0.05, [], "Залезть на площадку", func(gm, _q): start(gm, r, 0))
	p["draw"] = func(cv, _q):
		_draw_stake(cv, r, 0)
		_draw_ladder(cv, r, 0)


static func _hang(g, c: Dictionary, i: int, o: Array) -> void:
	var y := _row(g, o)
	if y < 0:
		by.erase(i)
		return
	var ground := y * TS + 30.0
	var r := {"i": i, "a": Vector2(o[1] * TS, ground), "b": Vector2(o[2] * TS, ground), "len": (o[2] - o[1]) * TS, "cut": false, "side": 0, "nodes": [], "rest": 0.0, "soft": [], "props": [], "post": o[0] in POSTS,
		"ride": 0.0, "day": g.day_n}
	by[i] = r
	var org: Vector2 = c["org"]
	for side in 2:
		var at := foot(r, side) / TS - org
		var p := Places._use(g, "rope_ladder", at.x, at.y - 0.05, [], "Забраться на канат", func(gm, _q): start(gm, r, side))
		p["draw"] = func(cv, _q): _draw_ladder(cv, r, side)
		r["props"].append(p)
	# куда падать: арык или сено
	var wet := []
	for x in range(o[1], o[2]):
		if g.lvl.in_arik(Vector2(x + 0.5, y + 0.6) * TS):
			wet.append((x + 0.5) * TS)
	if not wet.is_empty():
		r["soft"].append([wet[wet.size() / 2], "arik"])
	var carts := [0.5] if r["len"] < 480.0 else ([0.3, 0.7] if wet.is_empty() else [0.2, 0.78])
	for k: float in carts:
		var x: float = r["a"].x + r["len"] * k
		if not wet.is_empty() and absf(x - r["soft"][0][0]) < 90.0:
			x = r["soft"][0][0] + 150.0
		var v := Vector2(x, ground + 8.0) / TS - org
		var q: Dictionary = g._prop("rope_hay", v.x, v.y, [[Vector2(-18, -8), 20.0], [Vector2(18, -8), 20.0]], false, "hide", {"hide": "barrel", "label": "Спрятаться в сене", "hide_say": "Зарылся в сено. E — вылезти."})
		q["draw"] = func(cv, p): _draw_cart(g, cv, p)
		r["soft"].append([x, "hay"])
	var side_cut := worn(g, "c%d" % i)
	if side_cut >= 0:
		r["cut"] = true
		r["side"] = mini(side_cut, 1)
		_loosen(g, r)
		for p in r["props"]:
			p["kind"] = "deco"
			p["label"] = ""
	# сам канат из трёх кусков: каждый рисуется, пока он на экране, а целиком — первый видимый
	var n := maxi(1, ceili(r["len"] / 260.0))
	for k in n:
		var v := Vector2(r["a"].x + r["len"] * (k + 0.5) / n, ground - 1.0) / TS - org
		var q: Dictionary = g._prop("rope_line", v.x, v.y, [], false, "deco")
		q["draw"] = func(cv, _p): _draw_part(g, cv, r, float(k) / n, float(k + 1) / n)


# строка улицы рядом с задуманной, где меньше мешают вещи
static func _row(g, o: Array) -> int:
	var best := -1
	var least := 1e9
	for k: int in [0, 1, -1, 2, -2, 3, -3]:
		var y: int = o[3] + k
		if not _free(g, o, y):
			continue
		var cost := absf(k) * 0.4
		for p in g.props:
			if p.get("gone", false) or p["kind"] == "deco" and p["cols"].is_empty() and not p.has("draw"):
				continue
			var d: Vector2 = p["pos"] - Vector2(0, y * TS + 30.0)
			if absf(d.y) > 74.0 or d.x < o[1] * TS - 20.0 or d.x > o[2] * TS + 20.0:
				continue
			cost += 3.0 if minf(d.x - o[1] * TS, o[2] * TS - d.x) < 70.0 else 1.0
		if cost < least:
			least = cost
			best = y
	return best


static func _free(g, o: Array, y: int) -> bool:
	var l = g.lvl
	for x in range(o[1], o[2]):
		for r in range(-1, 2):
			if not l.is_floor(x, y + r):
				return false
	for r in range(-2, 1):
		if l.is_floor(o[2], y + r) or l.is_floor(o[2] + 1, y + r):
			return false
		if not o[0] in POSTS and (l.is_floor(o[1] - 1, y + r) or l.is_floor(o[1] - 2, y + r)):
			return false
	return true


# подножие лестницы, место на краю крыши
static func foot(r: Dictionary, side: int) -> Vector2:
	return (r["a"] + Vector2(22, 4)) if side == 0 else (r["b"] + Vector2(-22, 4))


static func ledge(r: Dictionary, side: int) -> float:
	return -LEDGE if side == 0 else r["len"] + LEDGE


static func on_ledge(r: Dictionary, u: float) -> bool:
	return u < 1.0 or u > r["len"] - 1.0


static func side_of(r: Dictionary, u: float) -> int:
	return 0 if u < r["len"] * 0.5 else 1


# ноги на канате: под весом он провисает
static func height(r: Dictionary, u: float) -> float:
	var t := clampf(u / float(r["len"]), 0.0, 1.0)
	return HIGH - 40.0 * t * (1.0 - t)


# на одном ли они канате
static func same(o, i: int) -> bool:
	return o != null and o["r"] != null and o["r"]["i"] == i


static func aloft(h) -> bool:
	return h.rope != null and h.rope["up"] > 40.0


# ---------- вор ----------

static func start(g, r: Dictionary, side: int) -> void:
	if r["cut"] and not r.get("perch", false):
		return
	var h = g.hero
	var carry = h.carry
	var claim = h.claim
	g._leave_everything()
	h.carry = carry
	h.claim = claim      # торговец помнит и брошенное
	h.ride = {"how": "rope_walk"}
	h.rope = {"r": r, "u": ledge(r, side), "up": 0.0, "phase": Phase.CLIMB, "t": 0.0, "from": side, "w": 0.0, "step": 0.0, "out": 0.0, "fast": false}
	h.pos = foot(r, side)
	h.kb = Vector2.ZERO
	h.face = PI if side == 0 else 0.0
	h.sneaking = false
	g._sfx("ladder", null, -2.0)


# встал на край крыши: прилетел с навеса
static func stand(g, r: Dictionary, side: int) -> void:
	var h = g.hero
	h.ride = {"how": "rope_walk"}
	h.rope = {"r": r, "u": ledge(r, side), "up": HIGH, "phase": Phase.WALK, "t": 0.0, "from": side, "w": 0.0, "step": 0.0, "out": 0.0, "fast": false}
	h.pos = Vector2(r["a"].x + ledge(r, side), foot(r, 0).y)
	h.kb = Vector2.ZERO
	g._sfx("step_wood", null, 2.0)
	g.juice.dust(h.pos + Vector2(0, -HIGH), 5, Vector2.ZERO, 0.9, Color(0.93, 0.85, 0.66, 0.5))


# внутри улицы, не ближе far к стенам
static func inside(r: Dictionary, x: float, far: float) -> float:
	return clampf(x, r["a"].x + far, r["b"].x - far) if r["len"] > far * 2.0 else foot(r, 0).x


static func walk(g, dt: float) -> void:
	var h = g.hero
	var q: Dictionary = h.rope
	var r: Dictionary = q["r"]
	h.moving = false
	h.crowd = false
	h.sneaking = false
	h.step_dir = Vector2.ZERO
	h.kb = Vector2.ZERO
	h.atk_t = 0.0
	q["t"] += dt
	match q["phase"]:
		Phase.CLIMB: _climb(g, h, q, r)
		Phase.WALK: _steps(g, h, q, r, dt)
		Phase.CUT: _chop(g, h, q, r)
		Phase.KICK:
			if q["t"] - dt < 0.15 and q["t"] >= 0.15:
				_boot(g, h, r)
			if q["t"] >= 0.36:
				_to(q, Phase.WALK)
		Phase.DOWN:
			# скинул верёвку, обхватил и съехал; у земли пружинит
			var k: float = clampf(q["t"] / SLIDE, 0.0, 1.0)
			var out := (-1.0 if q["from"] == 0 else 1.0) * -10.0
			h.pos = Vector2(lerpf(r["a"].x + ledge(r, q["from"]), foot(r, q["from"]).x + out, smoothstep(0.0, 0.26, k)), foot(r, 0).y)
			var d := clampf((k - 0.2) / 0.62, 0.0, 1.0)
			q["up"] = HIGH * (1.0 - d * d * (2.2 - 1.2 * d))
			if d >= 1.0 and not q.get("hit", false):
				q["hit"] = true
				g._sfx("land", null, -2.0)
				g.juice.dust(h.pos, 7, Vector2.ZERO, 1.0)
			if k >= 1.0:
				_free_hero(h)
				g._sfx("step_dirt", null, 0.0)
		Phase.FALL: _drop(g, h, q, r, dt)


static func _to(q: Dictionary, phase: int) -> void:
	q["phase"] = phase
	q["t"] = 0.0


static func _free_hero(h) -> void:
	h.ride = null
	h.rope = null
	h.kb = Vector2.ZERO


static func _climb(g, h, q: Dictionary, r: Dictionary) -> void:
	var k := clampf(q["t"] / 0.85, 0.0, 1.0)
	q["up"] = HIGH * smoothstep(0.0, 0.82, k)
	h.pos = Vector2(lerpf(foot(r, q["from"]).x, r["a"].x + q["u"], smoothstep(0.72, 1.0, k)), foot(r, 0).y)
	if k < 1.0:
		return
	_to(q, Phase.WALK)
	h.face = 0.0 if q["from"] == 0 else PI
	if not told and not r.get("perch", false) and not g.tutor.tips.live(g) and not g.tutor.tips.known.has("ladder") and g.lvl.key != "school":
		told = true
		g.tutor.tips.learn("ladder")
		g._say("По канату: A и D. С правой кнопкой бегом, но можно сорваться. Пробел: спрыгнуть.", 5.0)


static func _steps(g, h, q: Dictionary, r: Dictionary, dt: float) -> void:
	if h.faint_t > 0.0:      # обморок: висит, где стоял
		return
	var x: float = signf(g.inp["move"].x)
	var edge := on_ledge(r, q["u"])
	if g.inp["attack"]:
		# стражник рядом на том же канате, хоть и за спиной: драка с ним, а не прыжок на того, кто внизу
		var busy: bool = riders(g, r).any(func(e): return not e.dead and absf(e.pos.x - h.pos.x) < 96.0)
		var prey = null if busy else g.Hush.below(g)
		if prey != null and g.Hush.go(g, prey, "drop", float(q["up"])):
			return
	if g.inp["roll"]:
		_leap(g, h, q, r)
		return
	if edge:
		q["w"] = 0.0
		var side := side_of(r, q["u"])
		if not q.has("start"):
			q["start"] = side
		elif q["start"] != side:       # перешёл улицу
			q["start"] = side
			g.Goals.Kin.count(g, "rope")
		if g.inp["interact"] and not r["cut"] and not r.get("firm", false):
			_to(q, Phase.CUT)
			q["from"] = side
			h.face = 0.0 if side == 0 else PI
			return
		# от каната прочь или вниз: по лестнице на улицу
		var away: bool = x != 0.0 and (x < 0.0) == (side == 0) and q["u"] == ledge(r, side)
		q["out"] = q["out"] + dt * (6.0 if g.inp["move"].y > 0.5 else 1.0) if away or g.inp["move"].y > 0.5 else 0.0
		if q["out"] > 0.7:
			q["from"] = side
			h.face = PI if side == 0 else 0.0
			_to(q, Phase.DOWN)
			q["hit"] = false
			g._sfx("rope", null, -2.0)
			return
		if r["cut"]:
			x = 0.0
	elif r["cut"]:
		_slip(g, h, q, "")
		return
	if g.inp.get("left_click", false):
		var foe = _ahead(g, h, r, 84.0)
		if foe == null:                    # враг за спиной: повернулся и пнул
			h.face = PI - h.face
			foe = _ahead(g, h, r, 84.0)
		if foe != null:
			_to(q, Phase.KICK)
			g._sfx("sw_kick", null)
			return
		h.face = PI - h.face
	var fast: bool = g.inp["wall"] and x != 0.0 and not edge
	var v := RUN if fast else (CREEP if g.inp["sneak"] else WALK)
	if x != 0.0:
		h.face = 0.0 if x > 0.0 else PI
		if fast != q["fast"] and fast:
			g._sfx("creak", null, -2.0, 0.1)
		var next: float = clampf(q["u"] + x * v * dt, ledge(r, 0), ledge(r, 1))
		var foe = _ahead(g, h, r, 40.0)
		if foe == null:
			q["step"] += absf(next - q["u"])
			h.moving = next != q["u"]
			q["u"] = next
			if q["step"] > (64.0 if fast else 46.0):
				q["step"] = 0.0
				g._sfx("creak" if randf() < 0.3 else "step_soft", null, -6.0 if not fast else -1.0, 0.12)
				g._noise(h.pos, (3.0 if fast else 0.8) * g._quiet_k(), true)
	q["fast"] = fast
	h.gait = fposmod(h.gait + (v * dt / (9.0 if fast else 6.5) if h.moving else 0.0), 12.0)
	h.pos = Vector2(r["a"].x + q["u"], foot(r, 0).y)
	q["up"] = height(r, q["u"])
	if not on_ledge(r, q["u"]):
		var calm := 0.75 if g.inp["sneak"] else 0.42
		q["w"] = clampf(q["w"] + (SWING * (1.0 - 0.2 * g._up("rope")) / (1.0 + 0.15 * g._up("wind")) if fast else -calm) * dt + _shaken(g, r) * dt, 0.0, 1.0)
		if q["w"] >= 1.0:
			_slip(g, h, q, "Сорвался!")


# чужие шаги качают канат
static func _shaken(g, r: Dictionary) -> float:
	return 0.05 * riders(g, r).size()


# кто из стражи на этом канате
static func riders(g, r: Dictionary) -> Array:
	return g.enemies.filter(func(e): return e.job.has("rope") and e.job["rope"]["i"] == r["i"] and e.job["rope"]["phase"] == Phase.WALK and not e.dead)


static func _ahead(g, h, r: Dictionary, far: float):
	var best = null
	var way := 1.0 if cos(h.face) >= 0.0 else -1.0
	for e in riders(g, r):
		var d: float = (e.pos.x - h.pos.x) * way
		if d > -6.0 and d < far:
			far = d
			best = e
	return best


# пинок на канате: стражник летит вниз
static func _boot(g, h, r: Dictionary) -> void:
	var e = _ahead(g, h, r, 96.0)
	h.rope["w"] = minf(0.95, h.rope["w"] + 0.18)
	if e == null:
		return
	g._sfx("sw_kick", e.pos)
	g._impact(0.05)
	g.juice.star(e.pos + Vector2(0, -HIGH - 34), 26.0)
	g.juice.bump(Vector2.from_angle(h.face), 5.0)
	shove(g, e)


# сам прыгает вниз: сальто с каната
static func _leap(g, h, q: Dictionary, r: Dictionary) -> void:
	var top: float = q["up"]
	var dir: Vector2 = g.inp["move"]
	var from := Vector2(inside(r, h.pos.x, 18.0), h.pos.y)
	_free_hero(h)
	h.pos = from
	if g.Tents.hop(g, from, top, dir):      # внизу навес: на него
		return
	dir = dir.normalized() if dir.length() > 0.1 else Vector2(0.4 * signf(cos(h.face)), 1.0).normalized()
	var to := from
	for a in [0.0, 0.5, -0.5, 1.0, -1.0, 1.7, -1.7, 2.4, -2.4, PI]:
		for n in [112.0, 84.0, 60.0, 40.0]:
			if to == from and g.Leaps._way(g, from, from + dir.rotated(a) * n):
				to = from + dir.rotated(a) * n
	g.Leaps._go(g, "somersault", from.direction_to(to) if to != from else dir, to, 40.0)
	h.leap["top"] = top
	h.breath = 1.0
	h.inv_t = maxf(h.inv_t, 0.5)


# сорвался, сбили или канат обрубили под ногами
static func _slip(g, h, q: Dictionary, word: String) -> void:
	var r: Dictionary = q["r"]
	_to(q, Phase.FALL)
	q["x0"] = inside(r, h.pos.x, 20.0)
	q["top"] = q["up"]
	var spot := _soft(r, q["x0"], 78.0)
	q["to"] = spot[0] if not spot.is_empty() else inside(r, q["x0"] + 26.0 * signf(cos(h.face)), 20.0)
	q["on"] = spot[1] if not spot.is_empty() else ""
	if word != "":
		g._float(word, h.pos + Vector2(-40, -HIGH - 90), Color("ff9a8a"))
	g._sfx("throw", null, 0.0)


# ближайшее мягкое место не дальше far
static func _soft(r: Dictionary, x: float, far: float) -> Array:
	var best := []
	for s in r["soft"]:
		if absf(s[0] - x) < far:
			far = absf(s[0] - x)
			best = s
	return best


# полёт: чуть вверх и вниз. Возвращает [высота, доля пути]
static func _arc(top: float, t: float) -> Array:
	return [top + 70.0 * t - 520.0 * t * t, clampf(t / 0.52, 0.0, 1.0)]


static func _drop(g, h, q: Dictionary, _r: Dictionary, _dt: float) -> void:
	var a := _arc(q["top"], q["t"])
	h.pos.x = lerpf(q["x0"], q["to"], a[1])
	q["up"] = maxf(0.0, a[0])
	if a[0] > 0.0:
		return
	var on: String = q["on"]
	_free_hero(h)
	_landed(g, h.pos, on)
	if on == "arik":
		h.wet_t = 5.0
		g.air.cool = g.air.COOL
		g.Frost.dip(g)
	h.pos = _open(g, h.pos)
	if on == "hay":
		# в сене его не видно: так там и остаётся, пока сам не вылезет
		for p in g.props:
			if p["name"] == "rope_hay" and p["pos"].distance_to(h.pos) < 90.0:
				g._enter_hide(p)
				h.hide["t"] = g.HIDE_IN - 0.02
				return
	if on == "":
		h.inv_t = 0.0
		g._hurt_hero(1, h.pos + Vector2(0, -20), false)
		h.kb = Vector2.ZERO
	g.Leaps.drop(g, true)
	h.leap["drop"] = 18.0


# рядом с телегой, а не в ней
static func _open(g, p: Vector2) -> Vector2:
	if not g._blocked(p, 14.0) and g._prop_pen(p, 14.0) <= 0.0:
		return p
	for d in [34.0, 48.0, 62.0, 80.0]:
		for k: int in [0, 1, -1, 2, -2, 3, -3, 4]:
			var q: Vector2 = p + Vector2.from_angle(PI * 0.5 + k * PI * 0.25) * d
			if not g._blocked(q, 14.0) and g._prop_pen(q, 14.0) <= 0.0:
				return q
	return p


static func _landed(g, at: Vector2, on: String) -> void:
	match on:
		"arik":
			g._sfx("splash", at, 3.0)
			for k in 3:
				g.air.Motes.note("splash", at + Vector2(-16 + k * 16, -4 + (k % 2) * 8))
			g._fx_burst(at + Vector2(0, -8), 16, Color("9ad0ec"), 190.0, 0.5)
		"hay":
			g._sfx("rustle", at, 3.0)
			g._sfx("thud", at, -6.0)
			g.juice.chips(at + Vector2(0, 14), 5, [Color("e8c25a"), Color("c99a3a"), Color("f4dc8a")], Vector2.UP, 1.1, 5.0)
			g.juice.dust(at, 6, Vector2.ZERO, 1.2, Color(0.93, 0.80, 0.48, 0.6))
		_:
			g._sfx("thud", at, 2.0)
			g.fx.ring_dust(at, 8, 110.0)
	g._noise(at, 5.0, true)


# ---------- обрубить ----------

static func _chop(g, h, q: Dictionary, r: Dictionary) -> void:
	h.pos.x = r["a"].x + q["u"]
	if not q.get("done", false) and q["t"] > CUT * 0.5:
		q["done"] = true
		if not r["cut"]:
			g.net.ropes.cut(r["i"], q["from"])
			sever(g, r, q["from"])
			g._impact(0.05)
	if q["t"] > CUT:
		q.erase("done")
		_to(q, Phase.WALK)


# канат лопнул у края side: все, кто на нём, падают
static func sever(g, r: Dictionary, side: int) -> void:
	if r["cut"]:
		return
	r["cut"] = true
	r["side"] = side
	wears(g, "c%d" % r["i"], int(r.get("day", g.day_n)), side)
	var near: Vector2 = r["a"] if side == 0 else r["b"]
	g._sfx("whip", near, 2.0)
	g._sfx("rope", near, 0.0)
	g.fx.embers(near + Vector2(0, -HIGH), 8, Color("f0d8a0"), 150.0, 0.5, 60.0)
	_loosen(g, r)
	for p in r["props"]:
		p["kind"] = "deco"
		p["label"] = ""
	for e in riders(g, r):
		if not g.net.men.is_puppet(e) and not on_ledge(r, e.pos.x - r["a"].x):      # кто на твёрдой крыше, тот стоит
			shove(g, e)


# верёвка из узелков: висит на дальнем краю и падает сама
static func _loosen(g, r: Dictionary) -> void:
	var n := maxi(6, int(r["len"] / 22.0))
	r["nodes"] = []
	for k in n + 1:
		var u: float = r["len"] * (float(k) / n if r["side"] == 1 else 1.0 - float(k) / n)      # нулевой узел держится
		var v := Vector2(u, height(r, u))
		for e in riders(g, r):
			v.y -= maxf(0.0, 8.0 - absf(e.pos.x - r["a"].x - u) * 0.1)
		r["nodes"].append([v, v])
	r["rest"] = 3.5


static func _swing(r: Dictionary, dt: float) -> void:
	r["rest"] -= dt
	var list: Array = r["nodes"]
	var step: float = r["len"] / (list.size() - 1)
	for k in range(1, list.size()):
		var v: Vector2 = list[k][0]
		var u: Vector2 = (v - list[k][1]) * (0.992 if v.y > 1.0 else 0.6)
		list[k] = [v + u + Vector2(0, -1500.0) * dt * dt, v]
	for turn in 8:
		for k in range(1, list.size()):
			var a: Vector2 = list[k - 1][0]
			var b: Vector2 = list[k][0]
			var d := b - a
			var off := d * (1.0 - step / maxf(0.01, d.length()))
			if k == 1:
				b -= off
			else:
				a += off * 0.5
				b -= off * 0.5
				list[k - 1][0] = a
			b.y = maxf(b.y, 0.0)
			b.x = clampf(b.x, 2.0, r["len"] - 2.0)
			list[k][0] = b


static func update(_g, dt: float) -> void:
	for r in by.values():
		if r["rest"] > 0.0 and not r["nodes"].is_empty():
			_swing(r, minf(dt, 1.0 / 40.0))


# ---------- стража ----------

# стражник гонится, а вор наверху: лезть за ним или ждать внизу. true — остальной погоне делать нечего
static func hunt(g, e, dt: float) -> bool:
	var q = g.hero.rope
	if q == null or q["r"] == null or not aloft(g.hero) or q["phase"] == Phase.FALL or e.type == "archer" and e.armed:
		return false
	var r: Dictionary = q["r"]
	var h = g.hero
	if e.pos.distance_to(h.pos) > 900.0:
		return false
	e.windup = 0.0
	e.swing = maxf(0.0, e.swing - dt)
	e.last_seen = h.pos
	e.unseen = 0.0
	var side: int = side_of(r, q["u"]) if on_ledge(r, q["u"]) else int(q["from"])
	var busy: int = g.enemies.filter(func(o): return o != e and not o.dead and o.job.has("rope") and o.job["rope"]["i"] == r["i"]).size()
	if busy < MOST and e.type != "shield" and not e.job.has("fool"):
		var at := foot(r, side)
		if e.pos.distance_to(at) < 34.0:
			e.pos = at
			e.moving = false
			e.job["rope"] = {"i": r["i"], "phase": Phase.CLIMB, "t": 0.0, "side": side, "u": ledge(r, side), "up": 0.0, "w": 0.0, "hit": 0.6}
			e.face = PI if side == 0 else 0.0
			g._sfx("ladder", e.pos, -3.0)
			return true
		g._follow(e, at, 150.0, dt)
		return true
	# остальные ждут внизу и задирают головы
	var under := Vector2(inside(r, h.pos.x + (posmod(int(e.home.x), 5) - 2) * 34.0, 30.0), r["a"].y + 52.0 + posmod(int(e.home.y), 3) * 16.0)
	if e.pos.distance_to(under) > 40.0:
		g._follow(e, under, 118.0 if e.type == "shield" else 140.0, dt)
	else:
		e.face = lerp_angle(e.face, -PI / 2.0 + clampf((h.pos.x - e.pos.x) * 0.01, -0.7, 0.7), minf(1.0, dt * 8.0))
		if e.cd <= 0.0:
			e.cd = randf_range(2.6, 4.4)
			g._float(["Слезай!", "Спускайся, вор!", "Никуда не денешься!"][randi() % 3], e.pos + Vector2(-50, -100), Color("ffb08a"))
	return true


# стражник на канате живёт по своим правилам
static func guard(g, e, dt: float) -> void:
	var q: Dictionary = e.job["rope"]
	var r = by.get(int(q["i"]))
	if r == null:
		e.job.erase("rope")
		return
	e.kb = Vector2.ZERO
	e.moving = false
	e.cd = maxf(0.0, e.cd - dt)
	q["t"] += dt
	match int(q["phase"]):
		Phase.CLIMB:
			var k := clampf(q["t"] / 1.0, 0.0, 1.0)
			q["up"] = HIGH * smoothstep(0.0, 0.82, k)
			e.pos = Vector2(lerpf(foot(r, q["side"]).x, r["a"].x + q["u"], smoothstep(0.72, 1.0, k)), foot(r, 0).y)
			if k >= 1.0:
				_to(q, Phase.WALK)
				q["hit"] = 0.5
		Phase.WALK: _stalk(g, e, q, r, dt)
		Phase.DOWN:
			var k := clampf(q["t"] / 0.75, 0.0, 1.0)
			e.pos = Vector2(lerpf(r["a"].x + ledge(r, q["side"]), foot(r, q["side"]).x, smoothstep(0.0, 0.3, k)), foot(r, 0).y)
			q["up"] = HIGH * (1.0 - smoothstep(0.12, 1.0, k))
			if k >= 1.0:
				e.job.erase("rope")
		Phase.FALL:
			var a := _arc(q["top"], q["t"])
			e.pos.x = lerpf(q["x0"], q["to"], a[1])
			e.pos.y = lerpf(foot(r, 0).y, r["a"].y + (10.0 if q["on"] == "hay" else 6.0), a[1])
			if q["on"] == "hay" and a[1] >= 1.0:
				a[0] -= 30.0            # сено высокое: долетел раньше
			q["up"] = maxf(0.0, a[0])
			if a[0] <= 0.0:
				splash(g, e)


static func _stalk(g, e, q: Dictionary, r: Dictionary, dt: float) -> void:
	var h = g.hero
	var prey: bool = same(h.rope, r["i"]) and not h.dead and h.rope["phase"] != Phase.FALL
	if r["cut"] and not on_ledge(r, q["u"]):
		shove(g, e)
		return
	if e.windup > 0.0:
		e.windup -= dt
		if e.windup <= 0.0:
			e.swing = 0.3
			g._sfx("sw_light", e.pos)
			if prey and absf(h.pos.x - e.pos.x) < 72.0 and h.rope["up"] > 60.0:
				g._hurt_hero(1, e.pos)
		return
	if e.swing > 0.0:
		e.swing -= dt
		return
	q["hit"] = maxf(0.0, q["hit"] - dt)
	var goal: float
	var out := -1
	if prey:
		goal = h.rope["u"]
		e.last_seen = h.pos
		e.unseen = 0.0
	else:
		# вор ушёл с каната: слезть на той стороне, что ближе к нему
		if e.pos.distance_to(h.pos) < 620.0 and not g._hero_hidden():
			e.last_seen = h.pos
			e.unseen = 0.0
		else:
			e.unseen += dt
		out = 0 if e.last_seen.x < r["a"].x + r["len"] * 0.5 else 1
		if r["cut"]:
			out = side_of(r, q["u"])
		goal = ledge(r, out)
	if out >= 0 and absf(goal - q["u"]) < 2.0:
		q["side"] = out
		e.face = PI if out == 0 else 0.0
		_to(q, Phase.DOWN)
		g._sfx("ladder", e.pos, -4.0)
		return
	var way := signf(goal - q["u"])
	if way != 0.0:
		e.face = 0.0 if way > 0.0 else PI
	if r["cut"] and prey and not r.get("perch", false) and side_of(r, q["u"]) != side_of(r, h.rope["u"]):
		return                                      # каната нет: только грозит с крыши
	if prey and absf(goal - q["u"]) < 56.0:
		if q["hit"] <= 0.0:
			e.windup = 0.42
			e.atk_dir = Vector2(way, 0.0)
			q["hit"] = 1.15
		return
	# раз в несколько шагов ловит равновесие
	q["w"] -= dt
	if q["w"] < -3.2 and not on_ledge(r, q["u"]):
		q["w"] = 0.8
		if randf() < 0.5:
			g._float(["Ой-ой!", "Держись...", "Высоко-то как!"][randi() % 3], e.pos + Vector2(-40, -HIGH - 92), Color("ffe9a0"))
	if q["w"] > 0.0:
		return
	for o in riders(g, r):
		if o != e and (o.pos.x - e.pos.x) * way > 0.0 and absf(o.pos.x - e.pos.x) < 46.0:
			return
	q["u"] = move_toward(q["u"], goal, GUARD * (1.15 if g.Prowl.fierce(e) else 1.0) * dt)
	e.pos = Vector2(r["a"].x + q["u"], foot(r, 0).y)
	q["up"] = height(r, q["u"])
	e.moving = true


# слетел с каната: дугой в сено или в арык
static func shove(g, e) -> void:
	if g.net.men.is_puppet(e):
		g.net.ropes.knock(e)
		return
	var q: Dictionary = e.job["rope"]
	var r = by.get(int(q["i"]))
	if r == null or q["phase"] == Phase.FALL:
		return
	_to(q, Phase.FALL)
	e.windup = 0.0
	e.swing = 0.0
	q["x0"] = inside(r, e.pos.x, 24.0)
	q["top"] = q["up"]
	var spot := _soft(r, q["x0"], 1e6)      # телеги стоят так, что до сена или воды не дальше четырёх шагов
	var crowd: int = g.enemies.filter(func(o): return o != e and o.job.has("rope") and o.job["rope"]["i"] == r["i"] and o.job["rope"]["phase"] == Phase.FALL).size()
	q["to"] = spot[0] + [0.0, -26.0, 26.0][crowd % 3] if not spot.is_empty() else q["x0"]
	q["on"] = spot[1] if not spot.is_empty() else ""
	g._sfx("shout", e.pos, 0.0, 0.2)
	g._float("А-а-а!", e.pos + Vector2(-20, -HIGH - 90), Color("ffd08a"))


# долетел. У куклы по сети то же самое, только оглушает её тот, кто ведёт
static func splash(g, e, puppet := false) -> void:
	var q: Dictionary = e.job["rope"]
	var r = by.get(int(q["i"]))
	var on := String(q.get("on", ""))
	if on == "" and r != null and not r["soft"].is_empty():
		on = _soft(r, e.pos.x, 1e6)[1]
	e.job.erase("rope")
	_landed(g, e.pos, on)
	e.job["soaked"] = [on, 9.0]
	g._float("Плюх!" if on == "arik" else "Шмяк!", e.pos + Vector2(-24, -84), Color("cfe8ff") if on == "arik" else Color("f4dc8a"))
	e.job["bogged"] = DAZED
	if puppet:
		return
	e.stun = DAZED
	e.alert = 1.0
	e.unseen = 0.0
	e.path_goal = Vector2i(-1, -1)


# выбирается: каждый кадр, пока оглушён в сене или в воде
static func tick(g, e, dt: float) -> void:
	var s: Array = e.job["soaked"]
	s[1] -= dt
	if e.job.has("bogged"):
		e.job["bogged"] -= dt
		if e.job["bogged"] < HOP and not e.dead and not g.net.men.is_puppet(e):      # выскакивает рядом
			if s.size() < 4:
				s.append_array([e.pos, _open(g, e.pos)])
			e.pos = (s[2] as Vector2).lerp(s[3], 1.0 - clampf(e.job["bogged"] / HOP, 0.0, 1.0))
		if e.job["bogged"] <= 0.0 or e.dead:
			e.job.erase("bogged")
			if not e.dead:
				g._float(["Ну, держись!", "Весь мокрый! Поймаю!", "Я тебе покажу!"][randi() % 3] if s[0] == "arik" else ["Полный рот сена!", "Ну, держись!", "Поймаю, вор!"][randi() % 3], e.pos + Vector2(-60, -100), Color("ff9a6a"))
				g._sfx("shout", e.pos, 0.0, 0.1)
	if s[1] <= 0.0 or e.dead:
		e.job.erase("soaked")
		e.job.erase("bogged")


# удар по тому, кто на канате: снизу клинком не достать, а стрела, камень и найза сбивают. true — дальше не считать
static func struck(g, e) -> bool:
	var q: Dictionary = e.job["rope"]
	if q["phase"] == Phase.FALL:
		return true
	if g.hero.rope != null or g.hero.throwing or String(g._weapon_def()["kind"]) in ["bow", "crossbow", "sling", "gun", "scatter", "disc", "knives", "pot", "pipe"] or q["up"] < 34.0:
		shove(g, e)
	return true


# достали вора на канате. На нём от толчка качает, на краю крыши сбивают вниз. true — удар разобран здесь
static func sway(g, from: Vector2) -> bool:
	var h = g.hero
	var q: Dictionary = h.rope
	if h.inv_t > 0.0 or q["phase"] in [Phase.FALL, Phase.DOWN, Phase.CLIMB]:
		return true
	var up_here: bool = riders(g, q["r"]).any(func(e): return absf(e.pos.x - h.pos.x) < 90.0)
	var shot: bool = g.projs.any(func(p): return p["own"] == "enemy" and p["pos"].distance_to(h.pos) < 90.0)
	if not up_here and not shot:
		return true                                 # снизу не достать
	h.inv_t = 0.5
	h.flash = 0.2
	h.face = 0.0 if from.x > h.pos.x else PI
	g._sfx("hurt", null, -2.0)
	g.juice.bump(Vector2(signf(h.pos.x - from.x), 0.0), 5.0)
	q["w"] += 0.55
	if on_ledge(q["r"], q["u"]) or q["w"] >= 1.0:
		_slip(g, h, q, "Сбили!")
	else:
		g._float("Качнуло!", h.pos + Vector2(-40, -HIGH - 90), Color("ffd08a"))
	return true


# ---------- рисунок ----------

static func pose(h) -> Array:
	var q: Dictionary = h.rope
	match int(q["phase"]):
		Phase.CLIMB: return ["climb", int(q["t"] * 7.0) % 2]
		Phase.DOWN:
			if q["t"] < SLIDE * 0.2:
				return ["dig", int(q["t"] * 20.0) % 4]
			return ["climb", 0] if q["t"] < SLIDE * 0.82 else ["crouch", 0]
		Phase.CUT: return ["smooth_chop", clampi(roundi(q["t"] / CUT * 24.0), 0, 24)]
		Phase.KICK: return ["smooth_kick", clampi(roundi(q["t"] / 0.36 * 24.0), 0, 24)]
		Phase.FALL: return ["teeter", int(q["t"] * 16.0) % 8]
	if q["r"] != null and on_ledge(q["r"], q["u"]):
		return ["stride", int(h.gait)] if h.moving else ["breathe", int(h.t * 5.0) % 16]
	if q["w"] > 0.55:
		return ["teeter", int(h.t * (9.0 + 9.0 * q["w"])) % 8]
	return ["tight", int(h.gait) if h.moving else int(h.t * 2.4) % 12]


# на канате повёрнут к нам вполоборота: видно, как раскинуты руки
# верёвка, по которой он съезжает
static func _draw_slide(g, c: CanvasItem, h, q: Dictionary) -> void:
	var r: Dictionary = q["r"]
	var k: float = clampf(q["t"] / SLIDE, 0.0, 1.0)
	var x: float = foot(r, q["from"]).x + (10.0 if q["from"] == 0 else -10.0)
	var y: float = foot(r, 0).y
	var top := Vector2(x + (8.0 if cos(h.face) >= 0.0 else -8.0), y - HIGH - 30.0)
	var low := lerpf(top.y, y, smoothstep(0.0, 0.2, k))
	var pts := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		pts.append(Vector2(top.x + sin(t * 5.0 + g.time * 14.0) * 3.0 * t * (1.0 - k * 0.6), lerpf(top.y, low, t)))
	c.draw_polyline(pts, Color("20192c"), 6.0)
	c.draw_polyline(pts, Color("d8c08a"), 3.0)
	if k > 0.2:
		c.draw_arc(Vector2(top.x, y - 1), 7.0, 0.0, TAU, 12, Color("20192c"), 6.0)
		c.draw_arc(Vector2(top.x, y - 1), 7.0, 0.0, TAU, 12, Color("d8c08a"), 3.0)


static func turned(face: float, anim: String) -> float:
	if not anim in ["tight", "teeter"]:
		return face
	return 0.62 if cos(face) >= 0.0 else PI - 0.62


static func draw_hero(g) -> void:
	var h = g.hero
	var q: Dictionary = h.rope
	var style: String = g._hero_style()
	var act: Array = g._hero_pose(style)
	var up := Vector2(0, -roundf(q["up"]))
	var mod := Color.WHITE
	if h.flash > 0.0:
		mod = Color(1.6, 0.6, 0.6)
	Pix.shadow(g.world, h.pos + Vector2(0, -3), 22.0 - q["up"] * 0.09, 0.5 - q["up"] * 0.002)
	g.hero_look = [style, act[0], act[1], h.face]
	if q["phase"] == Phase.DOWN:
		_draw_slide(g, g.world, h, q)
	var tilt := 0.0
	if q["phase"] == Phase.FALL:
		tilt = clampf((HIGH - q["up"]) / HIGH, 0.0, 1.0) * 1.1 * signf(cos(h.face))
	if tilt != 0.0:
		g.world.draw_set_transform(h.pos + up + Vector2(0, -34), tilt, Vector2.ONE)
		g._spr_rig(style, turned(h.face, act[0]), act[0], act[1], Vector2(0, 34), mod)
		g.world.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	g._spr_rig(style, turned(h.face, act[0]), act[0], act[1], h.pos + up, mod)
	if q["phase"] == Phase.CUT or act[0] == "smooth_chop":
		var k := clampf(float(act[1]) / 24.0, 0.0, 1.0)
		var way := 1.0 if cos(h.face) >= 0.0 else -1.0
		var ang := lerpf(-2.1, 0.9, smoothstep(0.30, 0.52, k)) if k < 0.7 else 0.9
		var w: Dictionary = g._weapon_def()
		var spr: String = String(w["spr"]) if String(w["spr"]) in ["dagger", "pchak", "sword", "shamshir", "axe", "bl_sabre", "bl_pchak", "bl_star", "kard"] else "dagger"
		Pix.held(g.world, spr, g._hand(style, act[0], act[1], h.face, h.pos + up), ang if way > 0.0 else PI - ang)


# стражник на канате и в воздухе
static func draw_guard(g, e) -> void:
	var q: Dictionary = e.job["rope"]
	var c: CanvasItem = g.world
	var style: String = e.style if e.style != "" else e.type
	var up := Vector2(0, -roundf(q["up"]))
	var at: Vector2 = e.pos + up
	var mod := Color(1.7, 1.7, 1.7) if e.flash > 0.0 else Color.WHITE
	Pix.shadow(c, e.pos + Vector2(0, -3), 22.0 - q["up"] * 0.09, 0.5 - q["up"] * 0.002)
	var phase := int(q["phase"])
	if phase == Phase.FALL:
		var turn := clampf(q["t"] / 0.5, 0.0, 1.0) * 1.35 * (1.0 if cos(e.face) >= 0.0 else -1.0)
		c.draw_set_transform(at + Vector2(0, -34), turn, Vector2.ONE)
		g._spr_rig(style, turned(e.face, "teeter"), "teeter", int(e.t * 16.0) % 8, Vector2(0, 34), mod)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if phase in [Phase.CLIMB, Phase.DOWN]:
		g._spr_rig(style, e.face, "climb", int(e.t * 7.0) % 2, at, mod)
		return
	if e.windup > 0.0 or e.swing > 0.0:
		var f := roundi(5.0 * smoothstep(0.0, 0.42, 0.42 - e.windup)) if e.windup > 0.0 else roundi(lerpf(5.0, 24.0, clampf(1.0 - e.swing / 0.3, 0.0, 1.0)))
		g._spr_rig(style, e.face, "smooth_stab", f, at, mod)
		_tool(g, e, style, "smooth_stab", f, at, true)
		return
	var wob: bool = q["w"] > 0.0
	var anim := "teeter" if wob else "tight"
	var f := int(e.t * 13.0) % 8 if wob else (int(e.gait) if e.moving else int(e.t * 2.4) % 12)
	g._spr_rig(style, turned(e.face, anim), anim, f, at, mod)
	_tool(g, e, style, anim, f, at, false)


# копьё служит шестом, сабля и нож отведены в руке
static func _tool(g, e, style: String, anim: String, f: int, at: Vector2, hits: bool) -> void:
	if not e.armed:
		return
	var c: CanvasItem = g.world
	var skin: Color = Rig.STYLES[g.Dress.plain(style)]["skin"]
	var hand: Vector2 = g._hand(style, anim, f, turned(e.face, anim), at)
	var way := 1.0 if cos(e.face) >= 0.0 else -1.0
	if not g.FoeArms.of(e).is_empty():
		Pix.held(c, String(g.WEAPONS[e.wid]["spr"]), hand, g._side_ang(e.face, 0.1 if hits else 0.75), skin)
		return
	if e.type == "guard" and not e.gang and e.wid != "sabre":
		if hits:
			Pix.held(c, "spear", hand, e.face, skin, maxf(0.0, 11.0 - (sin((1.0 - e.swing / 0.3) * PI) * 12.0 if e.swing > 0.0 else -4.0)))
		else:
			Pix.held(c, "spear", hand, e.face + (0.10 + sin(e.t * 2.6) * 0.06) * way, skin, 16.0)
		return
	var name := "sword" if e.type == "watch" or e.wid == "sabre" else String({"dagger": "dagger", "mace": "mace"}.get(e.wid, "shamshir" if e.gang else "sword"))
	Pix.held(c, name, hand, g._side_ang(e.face, 0.1 if hits else 0.75), skin)


# где канат на доле t пути: под ногами провисает углом, пустой качается сам
static func _line(g, r: Dictionary, loads: Array, u: float) -> float:
	var t: float = clampf(u / float(r["len"]), 0.0, 1.0)
	var free := 5.0 + 9.0 * 4.0 * t * (1.0 - t) * 0.6 + sin(g.time * 1.3 + r["i"]) * 1.2 * sin(t * PI)
	if loads.is_empty():
		return HIGH - free
	var a := [0.0, HIGH]
	for v: Array in loads + [[r["len"], HIGH]]:
		if u <= v[0]:
			return lerpf(a[1], v[1], (u - a[0]) / maxf(1.0, v[0] - a[0]))
		a = v
	return HIGH


static func loads(g, r: Dictionary) -> Array:
	var out := []
	for h in [g.hero, g.net.ghost]:
		if h != null and same(h.rope, r["i"]) and h.rope["phase"] in [Phase.WALK, Phase.KICK] and not on_ledge(r, h.pos.x - r["a"].x):
			out.append([h.pos.x - r["a"].x, h.rope["up"]])
	for e in riders(g, r):
		if not on_ledge(r, e.pos.x - r["a"].x):
			out.append([e.pos.x - r["a"].x, e.job["rope"]["up"]])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


static func _draw_part(g, c: CanvasItem, r: Dictionary, t0: float, t1: float) -> void:
	if r["cut"]:
		_draw_loose(c, r, t0, t1)
		return
	var list := loads(g, r)
	var pts := PackedVector2Array()
	var us := [t0 * r["len"], t1 * r["len"]]
	for k in range(1, 9):
		us.append(lerpf(us[0], us[1], k / 9.0))
	for v in list:
		if v[0] > us[0] and v[0] < us[1]:
			us.append(v[0])
	us.sort()
	for u: float in us:
		pts.append(Vector2(r["a"].x + u, r["a"].y - _line(g, r, list, u)))
	Pix.shadow(c, Vector2(r["a"].x + (t0 + t1) * 0.5 * r["len"], r["a"].y), (t1 - t0) * r["len"] * 0.42, 0.10)
	_cord(c, pts)
	if t0 == 0.0:
		_draw_stake(c, r, 0)
	if t1 == 1.0:
		_draw_stake(c, r, 1)


static func _cord(c: CanvasItem, pts: PackedVector2Array) -> void:
	if pts.size() < 2:
		return
	c.draw_polyline(pts, Color("20192c"), 6.0)
	c.draw_polyline(pts, Color("e0c890"), 3.0)
	# витки
	var run := 0.0
	for k in pts.size() - 1:
		var d := pts[k].distance_to(pts[k + 1])
		while run < d:
			var p := pts[k].lerp(pts[k + 1], run / maxf(0.01, d))
			c.draw_rect(Rect2(roundf(p.x), roundf(p.y - 1.0), 2, 2), Color("a8874e"))
			run += 9.0
		run -= d


static func _draw_loose(c: CanvasItem, r: Dictionary, t0: float, t1: float) -> void:
	var list: Array = r["nodes"]
	var pts := PackedVector2Array()
	if not list.is_empty() and t0 == 0.0:          # упавший рисует первый кусок: узлы ушли далеко от своих мест
		for v in list:
			pts.append(Vector2(r["a"].x + v[0].x, r["a"].y - v[0].y - 2.0))
		_cord(c, pts)
	elif not list.is_empty() and t1 == 1.0 and t0 > 0.0:
		for v in list:
			if v[0].x > r["len"] * t0 - 30.0:
				pts.append(Vector2(r["a"].x + v[0].x, r["a"].y - v[0].y - 2.0))
			else:
				if pts.size() > 1:
					_cord(c, pts)
				pts = PackedVector2Array()
		_cord(c, pts)
	if t0 == 0.0:
		_draw_stake(c, r, 0)
	if t1 == 1.0:
		_draw_stake(c, r, 1)


# колышек на краю крыши, к нему привязан канат. У столба с площадкой он высокий
static func _draw_stake(c: CanvasItem, r: Dictionary, side: int) -> void:
	var at: Vector2 = r["a"] if side == 0 else r["b"]
	var way := -1.0 if side == 0 else 1.0
	if side == 0 and r["post"]:
		var x := at.x - (24.0 if r["len"] > 0.0 else 26.0)
		for k in 2:
			var px := x - 10.0 + k * 24.0
			c.draw_rect(Rect2(px - 4, at.y - HIGH, 8, HIGH), Color("20192c"))
			c.draw_rect(Rect2(px - 2.5, at.y - HIGH, 5, HIGH - 1.5), Color("8a5a34"))
		c.draw_line(Vector2(x - 8, at.y - 14), Vector2(x + 12, at.y - HIGH + 18), Color("6e4528"), 3.0)
		c.draw_rect(Rect2(x - 20, at.y - HIGH - 1, 46, 8), Color("20192c"))
		c.draw_rect(Rect2(x - 18.5, at.y - HIGH + 0.5, 43, 5), Color("b07c48"))
	var p := Vector2(at.x + way * 3.0, at.y - HIGH)
	c.draw_rect(Rect2(p.x - 4.5, p.y - 12, 9, 17), Color("20192c"))
	c.draw_rect(Rect2(p.x - 3, p.y - 10.5, 6, 14), Color("9a6a3c"))
	c.draw_rect(Rect2(p.x - 4.5, p.y - 4.5, 9, 6), Color("20192c"))
	c.draw_rect(Rect2(p.x - 3, p.y - 3, 6, 3), Color("e0c890"))


static func _draw_ladder(c: CanvasItem, r: Dictionary, side: int) -> void:
	var at := foot(r, side)
	var way := -1.0 if side == 0 else 1.0
	var top := Vector2(way * 15.0, -HIGH - 8.0)
	Pix.shadow(c, at + Vector2(0, -2), 15.0, 0.4)
	var rail := Vector2(9, 0)
	for k in 7:
		var p := at + top * ((k + 0.6) / 7.4)
		c.draw_rect(Rect2(roundf(p.x - 9), roundf(p.y - 3), 18, 6), Color("20192c"))
		c.draw_rect(Rect2(roundf(p.x - 9), roundf(p.y - 1.5), 18, 3), Color("c48a4e"))
	for s in [-1.0, 1.0]:
		c.draw_line(at + rail * s, at + rail * s + top, Color("20192c"), 6.0)
		c.draw_line(at + rail * s, at + rail * s + top, Color("a8743e") if s > 0.0 else Color("c48a4e"), 3.0)


# арба с сеном: в неё и падают
static func _draw_cart(g, c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	Pix.shadow(c, at + Vector2(0, -3), 40.0, 0.45)
	Pix.spr(c, "cart", at, 3)
	Pix.spr(c, "hay", at + Vector2(0, -13), 3)
	if g.hero.hide != null and g.hero.hide["p"] == p:
		g._draw_hide_hero(p)


# сидит в сене или в воде: по пояс, а с мокрого капает
static func draw_bogged(g, e) -> bool:
	if not e.job.has("bogged"):
		return false
	var c: CanvasItem = g.world
	var style: String = e.style if e.style != "" else e.type
	var hay: bool = e.job["soaked"][0] == "hay"
	if e.job["bogged"] < HOP:
		var k: float = 1.0 - e.job["bogged"] / HOP
		var high: float = (44.0 if hay else 4.0) * (1.0 - k) + 80.0 * k * (1.0 - k)
		Pix.shadow(c, e.pos + Vector2(0, -3), 20.0, 0.4)
		g._spr_rig(style, PI * 0.5, "dash", int(k * 6.0), e.pos - Vector2(0, high))
		return true
	var at: Vector2 = e.pos + Vector2(roundf(sin(e.t * 14.0) * 1.5), -44.0 if hay else 14.0)
	g._spr_rig_clip(style, PI * 0.5 + sin(e.t * 3.0) * 0.5, "teeter", int(e.t * 7.0) % 8, at + Vector2(0, 14), at.y - (10.0 if hay else 12.0))
	if hay:
		for k in 7:
			var x: float = e.pos.x - 24.0 + k * 8.0
			var y: float = at.y - 8.0 - (k * 5 % 3) * 3.0
			c.draw_line(Vector2(x, y + 9.0), Vector2(x + (k % 3 - 1) * 5.0, y - 3.0), Color("a8792c"), 4.0)
			c.draw_line(Vector2(x, y + 9.0), Vector2(x + (k % 3 - 1) * 5.0, y - 3.0), Color("e8c25a"), 2.0)
	else:
		c.draw_set_transform(Vector2(e.pos.x, at.y - 10.0), 0.0, Vector2(1.0, 0.4))
		var w := 22.0 + fmod(e.t * 14.0, 12.0)
		c.draw_arc(Vector2.ZERO, w, 0.0, TAU, 20, Color(0.75, 0.93, 1.0, 0.6 - (w - 22.0) / 24.0), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k in 3:
		var sa: float = g.time * 5.0 + k * TAU / 3.0
		c.draw_rect(Rect2(e.pos.x + cos(sa) * 16.0 - 2.0, at.y - 84.0 + sin(sa) * 5.0, 4, 4), Color("ffe08a"))
	return true


static func draw_over(g, c: CanvasItem) -> void:
	for e in g.enemies:
		if not e.job.has("soaked") or e.dead or not g._in_view(e.pos):
			continue
		var s: Array = e.job["soaked"]
		var a := clampf(s[1] / 3.0, 0.0, 1.0)
		for k in 4:
			var ph := fmod(e.t * 1.5 + k * 0.27, 1.0)
			var at := Vector2(e.pos.x - 14.0 + k * 9.0, e.pos.y - 58.0 + ph * 54.0)
			if s[0] == "arik":
				c.draw_rect(Rect2(at, Vector2(3, 4)), Color(0.55, 0.85, 1.0, (1.0 - ph) * a))
			elif k < 2:
				c.draw_line(at, at + Vector2(6, 2 + k * 2), Color(0.95, 0.80, 0.40, (1.0 - ph) * a), 2.0)
	var h = g.hero
	if h.rope == null or h.rope["phase"] == Phase.FALL:
		return
	var q: Dictionary = h.rope
	var r: Dictionary = q["r"]
	if q["phase"] == Phase.WALK and on_ledge(r, q["u"]):
		var txt := "S  Вниз" if r["cut"] else "E  Обрубить канат    S  Вниз"
		if g.Tents.find(Vector2(inside(r, h.pos.x, 18.0), h.pos.y), Vector2.ZERO, g.Tents.REACH) != null:
			txt += "    Пробел  На навес"
		txt = g.Opt.say(txt)
		var f := ThemeDB.fallback_font
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		g._ink(c, f, h.pos + Vector2(-w * 0.5, -HIGH - 92.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color("ffe9a0"))
	elif q["w"] > 0.02:
		# равновесие: дужка с бусиной над головой, краснеет к краю
		var at: Vector2 = h.pos + Vector2(0, -q["up"] - 84.0)
		var hot := Color("7ee0a0").lerp(Color("ff5a4a"), smoothstep(0.3, 0.95, q["w"]))
		var lean: float = sin(h.t * (3.0 + 5.0 * q["w"])) * q["w"]
		c.draw_arc(at + Vector2(0, 26), 34.0, -PI * 0.5 - 0.75, -PI * 0.5 + 0.75, 16, Color("20192c"), 8.0)
		c.draw_arc(at + Vector2(0, 26), 34.0, -PI * 0.5 - 0.7, -PI * 0.5 + 0.7, 16, Color(hot, 0.85), 4.0)
		c.draw_circle(at + Vector2(0, 26) + Vector2.from_angle(-PI * 0.5 + lean * 0.7) * 34.0, 7.0, Color("20192c"))
		c.draw_circle(at + Vector2(0, 26) + Vector2.from_angle(-PI * 0.5 + lean * 0.7) * 34.0, 5.0, Color("fff3c8"))
