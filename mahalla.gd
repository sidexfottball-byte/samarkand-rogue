extends RefCounted
# Побочка «махалля»: ночью провести мать с двумя детьми домой. Дети в темноту не идут — идут от фонаря к фонарю.
#   вор с факелом идёт впереди и зажигает фонари по дороге (держать E); семья доходит до горящего огня
#   в темноте стоят чужие. R гасит факел: без огня вора почти не видно, сзади E — тихо убрать и оттащить за стог
#   фонарь рядом с чужим не зажечь: сначала убрать его. Заметили вора — дети пугаются, и всё с последнего огня
# Дома ждёт сосед Акмаль и идёт к вору в работники: за землёй или за скотом (morning, hand, chat).
# Сценка вокруг: stage.gd "mahalla". Кадры: tools/blender/moves.py (FAMILY, kindle). Проверка: tools/mahalla_test.gd
const TS := 48.0
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const Hush := preload("res://hush.gd")

# дорога семьи в плитках квартала: чайхана → арык → сад → проход → поле → дом. Первая точка позади начала
const PATH := [Vector2(56.0, 23.4), Vector2(52.6, 23.4), Vector2(50.2, 23.8), Vector2(49.5, 25.0), Vector2(49.5, 30.6), Vector2(47.8, 33.2),
	Vector2(43.5, 34.6), Vector2(39.0, 35.6), Vector2(34.8, 36.0), Vector2(30.5, 36.0), Vector2(26.5, 36.0), Vector2(22.0, 36.0), Vector2(18.0, 36.0),
	Vector2(15.4, 34.6), Vector2(13.5, 32.6), Vector2(13.5, 25.0), Vector2(11.0, 23.4), Vector2(8.0, 23.1)]
const STOPS := [1, 4, 6, 8, 10, 12, 14, 17]      # на каких точках дороги семья ждёт огня
# где стоят фонари (ноги столба) и где вор начинает заново, если дети испугались
const LAMPS := [Vector2(51.8, 22.3), Vector2(48.4, 31.6), Vector2(43.6, 33.3), Vector2(35.4, 34.9), Vector2(26.5, 34.8), Vector2(18.0, 34.8), Vector2(12.4, 32.6), Vector2(7.1, 22.2)]
const BACK := [Vector2(51.0, 23.2), Vector2(50.2, 31.8), Vector2(44.6, 34.2), Vector2(36.0, 35.8), Vector2(27.4, 35.6), Vector2(19.0, 35.6), Vector2(13.4, 33.4), Vector2(8.6, 23.4)]
# чужие: ходят между a и b; cover — стог, за который их оттаскивают
const MEN := {
	"m1": {"a": Vector2(40.0, 32.4), "b": Vector2(40.0, 37.2), "cover": Vector2(37.6, 32.2)},
	"m2": {"a": Vector2(24.0, 33.2), "b": Vector2(24.0, 38.6), "cover": Vector2(22.0, 32.6)},
	"m3": {"a": Vector2(14.6, 38.4), "b": Vector2(18.2, 38.4), "cover": Vector2(16.0, 40.8)},
	"m4": {"a": Vector2(10.6, 23.6), "b": Vector2(10.6, 23.6), "cover": Vector2(12.6, 22.2), "face": PI},
}
# где ходить вору: мостовая улицы, проходы, сад, поле; арык только по мосткам
const AREA := [Rect2(3.6, 21.7, 57.0, 4.1), Rect2(48.15, 25.0, 2.7, 6.8), Rect2(34.3, 31.35, 25.9, 6.45), Rect2(29.6, 35.2, 5.4, 1.65),
	Rect2(21.1, 31.35, 8.8, 10.4), Rect2(19.4, 35.2, 2.0, 1.65), Rect2(3.6, 31.35, 16.0, 10.4), Rect2(12.15, 25.0, 2.7, 6.8)]
const BARE := Rect2(2.0, 17.0, 60.0, 26.0)      # вещи города на время дела убраны
const HERO_AT := Vector2(52.4, 24.4)
const SPEED := 2.2              # шаг семьи, плиток в секунду
const GAP := 0.85               # дети идут вплотную: держатся за подол
const WALK_M := 1.15            # чужой ходит не спеша
const BLOCK := 6.6              # чужой ближе этого к фонарю: увидит свет
const LIGHT_T := 0.8            # сколько держать E, чтобы зажечь
const REACH := [6.0, 0.75]      # взгляд на факел
const DIM := [2.6, 0.6]         # без огня
const GLARE := 2.2              # факел так близко освещает самого чужого: заметит и спиной
const NEAR_TAKE := 1.2
# каждого своим приёмом: зажать рот, подсечь, захватом сзади, уволочь за стог живым и уложить там
const KIND := {"m1": "gag", "m2": "trip", "m3": "choke", "m4": "drag"}
const GRAB := 0.5              # уволочь: сколько берёт за ворот,
const LAY := 0.75              # сколько укладывает за стогом,
const DRAG := 62.0             # и с какой скоростью тащит, точек в секунду
const JOB := {"land": "за землёй", "herd": "за скотом"}

static var q := {}
static var demo_hold := false      # для проверки: E зажата
static var demo_torch := false     # для проверки: R нажата один раз
static var shade: ColorRect = null


static func reset() -> void:
	q = {}
	off_shade()


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func _tile(p: Vector2) -> Vector2:
	return p / TS - q["off"]


# ---------- когда доступно ----------

static func done(g) -> bool:
	return g.Tale.seen(g, "mahalla")


static func waiting(g) -> bool:
	return g.Tale.on(g) and not done(g) and g.Road.open(g, "mahalla")


static func near_family(g) -> bool:
	if g.town == null or g._is_day():
		return false
	return g.hero.pos.distance_to(spot(g)) < 8.0 * TS


static func spot(g) -> Vector2:
	return (g.town.cell_off("mahalla") + PATH[1]) * TS


# ---------- дорога ----------

static func _len(i: int) -> float:      # длина дороги до точки i
	var s := 0.0
	for k in i:
		s += (PATH[k] as Vector2).distance_to(PATH[k + 1])
	return s


static func along(s: float) -> Vector2:
	s = maxf(0.0, s)
	for k in PATH.size() - 1:
		var d: float = (PATH[k] as Vector2).distance_to(PATH[k + 1])
		if s <= d:
			return (PATH[k] as Vector2).lerp(PATH[k + 1], s / d)
		s -= d
	return PATH[PATH.size() - 1]


static func _way(s: float) -> float:      # куда смотрит идущий по дороге
	var v := along(s + 0.3) - along(s - 0.3)
	return v.angle() if v.length() > 0.05 else PI


# ---------- начало ----------

static func begin(g, on: Dictionary) -> void:
	var men: Dictionary = on["men"]
	q = {"off": on["off"], "t": 0.0, "lit": 1, "glow": [1.0, 0, 0, 0, 0, 0, 0, 0], "s": _len(STOPS[0]), "torch": true, "kindle": 0.0, "hold": 0.0,
		"r_was": true, "e_was": true, "fear": 0.0, "scares": 0, "take": {}, "done": 0.0, "say": {}, "notice": 0.0, "who": "",
		"men": {}, "walk": false, "had": g.hero.torch, "told": false}
	for k in MEN:
		q["men"][k] = {"st": "walk", "to": "b", "wait": 0.6 * int(k.substr(1)), "scan": 0.0}
		var c: Vector2 = MEN[k]["cover"]
		on["props"]["cover_" + k] = c + Vector2(0, 0.45)
		_post(men[k], k)
		men[k].erase("gone")
	for i in LAMPS.size():
		on["props"]["lamp%d" % i] = LAMPS[i]
	Kit.put(men["hero"], _at(HERO_AT), PI, "breathe", 5.0)
	_family(on, 0.0)
	g.hero.torch = 0
	g.hero.pos = men["hero"]["pos"]
	on["free"] = true
	on["bare"] = Rect2(_at(BARE.position), BARE.size * TS)
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}
	on["at"] = men["hero"]["pos"]
	g.town.stream(g, 1.0)
	g.town.ready_now(g)
	_shout("mom", "Мы от огня не отойдём. Зажигайте фонари, а мы следом.", 5.0)


static func _post(m: Dictionary, k: String) -> void:
	var d: Dictionary = MEN[k]
	Kit.put(m, _at(d["a"]), d.get("face", PI / 2.0), "breathe", 5.0)


static func _shout(who: String, text: String, t := 2.6) -> void:
	q["say"] = {"who": who, "text": text, "t": t}


static func _count(k: int) -> float:      # до какой длины семье идти
	return _len(STOPS[k])


# стоит ли семья у последнего зажжённого огня
static func arrived() -> bool:
	return q["s"] >= _count(q["lit"] - 1) - 0.05


# кто из чужих увидит свет фонаря i
static func watcher(i: int) -> String:
	for k in MEN:
		if q["men"][k]["st"] in ["walk", "wait"] and (MEN[k]["a"] as Vector2).lerp(MEN[k]["b"], 0.5).distance_to(LAMPS[i]) < BLOCK:
			return k
	return ""


# фонарь, у которого стоит вор и который пора зажечь
static func lamp_at(p: Vector2) -> int:
	var i: int = q["lit"]
	return i if i < LAMPS.size() and p.distance_to(LAMPS[i] + Vector2(0, 0.3)) < 1.15 else -1


# кого можно тихо убрать: близко и спиной
static func victim(on: Dictionary) -> String:
	var h: Vector2 = on["men"]["hero"]["pos"]
	for k in MEN:
		var m: Dictionary = on["men"][k]
		if q["men"][k]["st"] in ["walk", "wait"] and h.distance_to(m["pos"]) < NEAR_TAKE * TS and absf(angle_difference(m["face"], (h - m["pos"]).angle())) > 1.6:
			return k
	return ""


static func _keys(g) -> Array:      # [E нажата сейчас, E держат, R нажата сейчас]
	var e: bool = demo_hold or g.Opt.down("interact") or g.inp.get("interact", false)
	var r: bool = demo_torch or g.Opt.down("torch") or g.inp.get("torch", false)
	var out := [e and not q["e_was"], e, r and not q["r_was"]]
	q["e_was"] = e
	q["r_was"] = r
	demo_torch = false
	return out


# ---------- ход ----------

static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	g.town.stream(g, dt)
	g.clock = g.NIGHT_START + 60.0
	g.hero.torch = 0
	if not q["say"].is_empty():
		q["say"]["t"] -= dt
		if q["say"]["t"] <= 0.0:
			q["say"] = {}
	for i in LAMPS.size():
		q["glow"][i] = move_toward(float(q["glow"][i]), 1.0 if i < q["lit"] else 0.0, dt * 2.0)
	var m: Dictionary = on["men"]["hero"]
	var key := _keys(g)
	if q["fear"] > 0.0:
		_scared(g, on, dt)
	elif not q["take"].is_empty():
		_take(g, on, dt)
	else:
		if key[2] and q["done"] == 0.0:
			q["torch"] = not q["torch"]
			q["kindle"] = 0.0
			g._sfx("fire_hit" if q["torch"] else "hit_smoke", null, -12.0)
		_act(g, on, key, dt)
		_watch(g, on, dt)
	_men(on, dt)
	_family(on, dt)
	if q["take"].is_empty() and not m["walk"] and not q["walk"]:      # оба стоят: на ходу никого не толкает и в проходе не запирает
		_room(on, m, dt)
	g.hero.pos = m["pos"]
	# камера держит вора и понемногу семью, чтобы было видно, как они идут
	var mom: Vector2 = on["men"]["mom"]["pos"]
	var lean: Vector2 = ((mom - m["pos"]) * 0.45).clamp(Vector2(-250, -110), Vector2(250, 110))
	on["at"] = (on["at"] as Vector2).lerp(m["pos"] + lean, 1.0 - exp(-dt * 3.4))
	if q["lit"] == LAMPS.size() and arrived():
		q["done"] += dt
		if q["done"] > 1.4:
			g.hero.torch = q["had"]
			return true
	return false


# вор и семья не стоят друг в друге: он сам отступает на полшага
static func _room(on: Dictionary, m: Dictionary, dt: float) -> void:
	for k in ["mom", "aziz", "girl"]:
		var d: Vector2 = m["pos"] - on["men"][k]["pos"]
		var near: float = 42.0 - Vector2(d.x, d.y * 0.65).length()      # фигурки высокие: по высоте нужно больше
		if near > 0.0:
			var to: Vector2 = m["pos"] + (d.normalized() if d.length() > 1.0 else Vector2.DOWN) * minf(near, 140.0 * dt)
			if Kit.inside(AREA, _tile(to)):
				m["pos"] = to


static func _act(g, on: Dictionary, key: Array, dt: float) -> void:
	var m: Dictionary = on["men"]["hero"]
	var p := _tile(m["pos"])
	var i := lamp_at(p) if q["done"] == 0.0 else -1
	var k := victim(on)
	if k != "" and key[0]:
		if q["torch"]:
			_shout("hero", "Сначала погасить факел.", 1.8)
		else:
			var man0: Dictionary = on["men"][k]
			q["take"] = {"k": k, "kind": KIND[k], "t": 0.0, "from": m["pos"], "at": man0["pos"], "side": _side(k, man0["pos"], m["pos"]), "phase": "act", "hit": false}
			q["who"] = ""
			q["notice"] = 0.0
			m["walk"] = false
			man0["walk"] = false
			q["men"][k]["st"] = "taken"
			g._sfx("rustle", null, 2.0)
			return
	var hold: bool = i >= 0 and key[1] and q["torch"] and arrived() and watcher(i) == ""
	if hold:
		q["hold"] += dt
		m["walk"] = false
		m["face"] = rotate_toward(m["face"], (_at(LAMPS[i]) - m["pos"]).angle(), 14.0 * dt)
		if m["anim"] != "kindle":
			Kit.act(m, "kindle", 9.0, true)
		if q["hold"] >= LIGHT_T:
			q["hold"] = 0.0
			q["lit"] = i + 1
			g._sfx("fire_hit", null, -8.0)
			g.fx.embers(_at(LAMPS[i]) + Vector2(0, -74), 6, Color("ffb040"), 30.0, 0.8, 40.0)
			if i == LAMPS.size() - 1:
				_shout("girl", "Наш дом! Мама, смотри, наш дом!", 3.0)
			elif i == 3:
				_shout("aziz", "Там темно… но огонь же горит.", 2.6)
		return
	q["hold"] = 0.0
	var mv: Vector2 = g.inp["move"] if q["done"] == 0.0 else Vector2.ZERO
	Kit.walk(g, m, mv, g.inp["sneak"], dt, q["off"], AREA, _hard(on), 158.0)


static func _hard(on: Dictionary) -> Array:
	var out := []
	for k in MEN:
		if q["men"][k]["st"] in ["walk", "wait", "alert"]:      # сквозь чужого не пройти
			var at := _tile(on["men"][k]["pos"])
			out.append([at.x, at.y, 18.0])
	for i in LAMPS.size():
		out.append([LAMPS[i].x, LAMPS[i].y - 0.1, 4.0])
	for k in MEN:
		var c: Vector2 = MEN[k]["cover"]
		out.append([c.x, c.y + 0.2, 26.0])
	return out


static func _walls() -> Array:      # стога загораживают взгляд
	var out := []
	for k in MEN:
		var c: Vector2 = MEN[k]["cover"]
		out.append(Rect2(c.x - 0.6, c.y - 0.3, 1.2, 0.7))
	return out


static func how(torch: bool) -> Array:
	return REACH if torch else DIM


# насколько виден вор чужому k: 0 нет, 1 в упор
static func sees(g, on: Dictionary, k: String) -> float:
	if not q["men"][k]["st"] in ["walk", "wait"]:
		return 0.0
	var m: Dictionary = on["men"][k]
	var h: Vector2 = on["men"]["hero"]["pos"]
	if q["torch"] and h.distance_to(m["pos"]) < GLARE * TS:
		return 1.0
	return Kit.seen(g, m["pos"], m["face"], how(q["torch"]), h, _walls(), q["off"])


static func _watch(g, on: Dictionary, dt: float) -> void:
	var best := 0.0
	var who := ""
	for k in MEN:
		var v := sees(g, on, k)
		if v > best:
			best = v
			who = k
	if best > 0.0:
		q["who"] = who
		var close: bool = q["torch"] and (on["men"]["hero"]["pos"] as Vector2).distance_to(on["men"][who]["pos"]) < GLARE * TS
		q["notice"] += best * dt * (3.0 if close else 1.7)
	else:
		q["notice"] = move_toward(q["notice"], 0.0, dt * 0.9)
	if q["notice"] >= 1.0:
		q["fear"] = 0.001
		q["scares"] += 1
		q["men"][q["who"]]["st"] = "alert"
		Kit.act(on["men"][q["who"]], "alert", 8.0, true)
		on["men"][q["who"]]["face"] = (on["men"]["hero"]["pos"] - on["men"][q["who"]]["pos"]).angle()
		_shout(q["who"], "Эй! Кто тут с огнём бродит?" if q["torch"] else "Эй! Кто тут крадётся?", 2.0)
		g._sfx("shout", null, -4.0)


# дети испугались: жмутся к матери, потом всё с последнего горящего огня
static func _scared(g, on: Dictionary, dt: float) -> void:
	var was: float = q["fear"]
	q["fear"] += dt
	var m: Dictionary = on["men"]["hero"]
	m["walk"] = false
	m["anim"] = "breathe"
	m["fps"] = 5.0
	q["hold"] = 0.0
	if was < 0.7 and q["fear"] >= 0.7:
		_shout("aziz", "Мама, мне страшно!", 1.6)
	if q["fear"] >= 2.4:
		q["fear"] = 0.0
		q["notice"] = 0.0
		var i: int = q["lit"] - 1
		m["pos"] = _at(BACK[i])
		m["face"] = PI
		q["torch"] = true
		on["at"] = m["pos"]
		for k in MEN:
			if q["men"][k]["st"] in ["walk", "wait", "alert"]:
				q["men"][k] = {"st": "walk", "to": "b", "wait": 1.0, "scan": 0.0}
				_post(on["men"][k], k)
		_shout("mom", "Тише, тише… Ничего. Пойдём заново от огня.", 3.0)


# с какой стороны брать: вор встаёт за спиной, где есть место. Уволочь — пятится к стогу
static func _side(k: String, at: Vector2, from: Vector2) -> float:
	var s: float = signf(at.x - from.x)
	if KIND[k] == "drag":
		s = signf(at.x - _at(MEN[k]["cover"]).x)
	if s == 0.0:
		s = 1.0
	if KIND[k] != "drag" and not Kit.inside(AREA, _tile(at - Vector2(s * 30.0, 0))):
		s = -s
	return s


static func _gap(rows: Array, t: float) -> float:
	var i := 0
	while i + 1 < rows.size() and t >= rows[i + 1][0]:
		i += 1
	if i + 1 >= rows.size():
		return rows[i][1]
	return lerpf(rows[i][1], rows[i + 1][1], clampf((t - rows[i][0]) / (rows[i + 1][0] - rows[i][0]), 0.0, 1.0))


# что сейчас делают вор и чужой в схватке: [вор, чужой], каждый — [движение, кадр, где ноги]
static func pose(t: Dictionary) -> Array:
	var s: float = t["side"]
	var at: Vector2 = t["at"]
	var now: float = t["t"]
	if t["kind"] != "drag":
		var act: Dictionary = Hush.ACT[t["kind"]]
		var h: Array = Hush._shot(act["h"], now, act["dur"])
		var v: Array = Hush._shot(act["v"], now, act["dur"])
		var hp: Vector2 = (t["from"] as Vector2).lerp(at - Vector2(s * _gap(act["gap"], now), 0), smoothstep(0.0, 0.16, now))
		var vp := at
		if v[0] == "smooth_hush_held":      # бьётся в руках
			vp.x += roundf(sin(now * 34.0) * 1.5)
		elif v[0] == "die":
			vp += Vector2(s * (Hush.LIE if v[1] == 2 else Hush.LIE * 0.5), 8)
		return [h + [hp], v + [vp]]
	var back: Vector2 = Vector2(-s * 18.0, 0)      # вор вплотную за спиной
	if t["phase"] == "act":
		var u := clampf(now / GRAB, 0.0, 1.0)
		return [["smooth_hush_lock", roundi(u * 14.0), (t["from"] as Vector2).lerp(at + back, smoothstep(0.0, 0.4, u))],
			["smooth_hush_held", roundi(u * 8.0), at]]
	if t["phase"] == "haul":
		var vp: Vector2 = at + Vector2(roundf(sin(now * 26.0) * 1.5), 0)
		return [["smooth_hush_lock", 14, at + back], ["smooth_hush_held", int(now * 14.0) % 16, vp]]
	var u := clampf(now / LAY, 0.0, 1.0)
	var v := ["smooth_hush_limp", roundi(u * 2.0 * 24.0), at] if u < 0.5 else ["die", 1 if u < 0.75 else 2, at + Vector2(s * (Hush.LIE * 0.5 if u < 0.75 else Hush.LIE), 8)]
	return [["smooth_hush_lay", roundi(u * 24.0), at + back], v]


# тихо убрал: сначала приём, потом чужой уже за стогом
static func _take(g, on: Dictionary, dt: float) -> void:
	var t: Dictionary = q["take"]
	t["t"] += dt
	var k: String = t["k"]
	var m: Dictionary = on["men"]["hero"]
	var man: Dictionary = on["men"][k]
	var cover := _at(MEN[k]["cover"])
	var face := Hush._face(t["side"])
	m["face"] = face
	man["face"] = face
	m["walk"] = false
	man["walk"] = false
	if t["kind"] == "drag":
		if t["phase"] == "act":
			m["pos"] = pose(t)[0][2]
			if t["t"] >= GRAB:
				t["phase"] = "haul"
				t["t"] = 0.0
				g._sfx("rustle", null, 0.0)
		elif t["phase"] == "haul":
			t["at"] = (t["at"] as Vector2).move_toward(cover + Vector2(0, -6), DRAG * dt)
			man["pos"] = t["at"]
			m["pos"] = pose(t)[0][2]
			if (t["at"] as Vector2).is_equal_approx(cover + Vector2(0, -6)):
				t["phase"] = "lay"
				t["t"] = 0.0
		else:
			m["pos"] = pose(t)[0][2]
			if not t["hit"] and t["t"] >= LAY * 0.5:
				t["hit"] = true
				g._sfx("thud", null, -4.0)
			if t["t"] >= LAY:
				man["pos"] = (t["at"] as Vector2) + Vector2(t["side"] * Hush.LIE, 8)
				_laid(g, on, k)
		return
	if t["phase"] == "act":
		var act: Dictionary = Hush.ACT[t["kind"]]
		m["pos"] = pose(t)[0][2]
		if not t["hit"] and t["t"] >= act["hit"]:
			t["hit"] = true
			g._sfx("thud", null, -3.0)
		if t["t"] < act["dur"]:
			return
		# лёг; теперь за ворот и за стог
		man["pos"] = pose(t)[1][2]
		Kit.act(man, "die", 9.0, true)
		man["t"] = 1.0
		t["phase"] = "body"
		t["t"] = 0.0
		t["from"] = man["pos"]
		t["end"] = cover + Vector2(0, -6)
		t["len"] = maxf(0.6, (t["from"] as Vector2).distance_to(t["end"]) / 110.0)
	var u: float = clampf(t["t"] / t["len"], 0.0, 1.0)
	var at: Vector2 = (t["from"] as Vector2).lerp(t["end"], u)
	var pull: Vector2 = ((t["end"] - t["from"]) as Vector2).normalized()
	man["pos"] = at
	m["pos"] = at + pull * 46.0 if u < 1.0 else m["pos"]
	m["face"] = (-pull).angle()
	m["walk"] = u < 1.0
	m["anim"] = "prowl" if u < 1.0 else "breathe"
	m["fps"] = 5.0
	m["once"] = false
	m["gait"] = fposmod(m["gait"] - 0.14, 12.0)
	if u >= 1.0:
		_laid(g, on, k)


# лежит за стогом: вор отходит на свободное место рядом
static func _laid(g, on: Dictionary, k: String) -> void:
	var m: Dictionary = on["men"]["hero"]
	Kit.act(on["men"][k], "die", 9.0, true)
	on["men"][k]["t"] = 1.0
	Kit.act(m, "breathe", 5.0)
	for d: Vector2 in [Vector2(-1.3, 0.6), Vector2(1.3, 0.6), Vector2(0, 1.3), Vector2(0, -1.0)]:
		var to: Vector2 = MEN[k]["cover"] + d
		if Kit.inside(AREA, to):
			m["pos"] = _at(to)
			break
	q["men"][k]["st"] = "down"
	q["take"] = {}
	_shout("hero", "Отдохни здесь до утра.", 1.8)


# рисует обоих, пока идёт приём: вор, чужой и руки вора поверх
static func holding(k: String) -> bool:
	if q.is_empty() or q["take"].is_empty() or q["take"]["phase"] == "body":
		return false
	return k == "hero" or k == q["take"]["k"]


static func pair(g, on: Dictionary) -> void:
	var t: Dictionary = q["take"]
	var p := pose(t)
	var h: Array = p[0]
	var v: Array = p[1]
	var face := Hush._face(t["side"])
	var man: Dictionary = on["men"][t["k"]]
	var style: String = g._hero_dress()
	var hp: Vector2 = h[2]
	var vp: Vector2 = v[2]
	g.Pix.shadow(g.world, hp + Vector2(0, -3), 22.0, 0.5)
	if v[0] != "die":
		g.Pix.shadow(g.world, vp + Vector2(0, -3), 22.0, 0.5)
	if g.Pix.Hero3D.on and h[0] == "smooth_hush_gag":
		h = ["smooth_hush_gag_bare", h[1], h[2]]      # ладонь на рот — без ножа
	var haul: bool = t["kind"] == "drag" and t["phase"] == "haul"
	if haul:      # пятится: ноги шагают, верх держит
		g._spr_rig(style, face, "feet_stride", 11 - int(t["t"] * 11.0) % 12, hp)
		g._spr_rig_clip(style, face, h[0], h[1], hp, hp.y - 30.0)
	else:
		g._spr_rig(style, face, h[0], h[1], hp)
	g._spr_rig(man["style"], face, v[0], v[1], vp)
	if String(h[0]).begins_with("smooth_hush") and v[0] != "die":
		g._spr_rig(style, face, "arms_" + h[0], h[1], hp)


static func _men(on: Dictionary, dt: float) -> void:
	for k in MEN:
		var s: Dictionary = q["men"][k]
		var m: Dictionary = on["men"][k]
		if not s["st"] in ["walk", "wait"]:
			continue
		var d: Dictionary = MEN[k]
		if (d["a"] as Vector2).is_equal_approx(d["b"]):      # стоит и высматривает дом, изредка косится назад
			s["scan"] += dt
			var back: bool = fmod(s["scan"], 7.5) > 6.0
			m["face"] = rotate_toward(m["face"], float(d["face"]) + (1.25 if back else 0.0), 2.0 * dt)
			m["anim"] = "breathe"
			m["fps"] = 5.0
			m["walk"] = false
			continue
		if s["st"] == "wait":
			s["wait"] -= dt
			s["scan"] += dt
			var along_path: float = ((d["b"] if s["to"] == "a" else d["a"]) - (d["a"] if s["to"] == "a" else d["b"])).angle()
			m["face"] = rotate_toward(m["face"], along_path + sin(s["scan"] * 1.7) * 1.1, 3.0 * dt)
			m["walk"] = false
			m["anim"] = "breathe"
			m["fps"] = 5.0
			if s["wait"] <= 0.0:
				s["st"] = "walk"
			continue
		var to := _at(d[s["to"]])
		var was: Vector2 = m["pos"]
		m["face"] = rotate_toward(m["face"], (to - was).angle(), 6.0 * dt)
		if absf(angle_difference(m["face"], (to - was).angle())) > 0.5:
			m["walk"] = false
			m["anim"] = "breathe"
			continue
		m["pos"] = was.move_toward(to, WALK_M * TS * dt)
		m["walk"] = true
		m["anim"] = "stride"
		m["gait"] = fposmod(m["gait"] + (m["pos"] as Vector2).distance_to(was) / 5.0, 12.0)
		if (m["pos"] as Vector2).distance_to(to) < 1.0:
			s["st"] = "wait"
			s["wait"] = 2.4
			s["scan"] = 0.0
			s["to"] = "a" if s["to"] == "b" else "b"


# мать идёт к огню, дети следом по её следам
static func _family(on: Dictionary, dt: float) -> void:
	var want := _count(q["lit"] - 1)
	var was: float = q["s"]
	if q["fear"] <= 0.0:
		q["s"] = move_toward(was, want, SPEED * dt)
	q["walk"] = q["s"] != was
	var mom: Dictionary = on["men"]["mom"]
	var h: Vector2 = on["men"]["hero"]["pos"]
	for n in 3:
		var k: String = ["mom", "aziz", "girl"][n]
		var m: Dictionary = on["men"][k]
		var s: float = q["s"] - n * GAP
		var before: Vector2 = m["pos"]
		var to := _at(along(s))
		if q["fear"] > 0.0 and n > 0:      # дети жмутся к матери с боков
			to = _at(along(q["s"])) + Vector2(-21.0 if n == 1 else 21.0, 4.0)
		m["pos"] = to if dt == 0.0 or before.distance_to(to) > 140.0 else before.move_toward(to, 200.0 * dt)
		var moved: float = before.distance_to(m["pos"])
		m["walk"] = q["walk"]
		if q["fear"] > 0.0:
			m["walk"] = false
			m["anim"] = "flinch" if n == 0 else "quake"
			m["fps"] = 9.0
			m["once"] = n == 0
			if n > 0:
				m["face"] = (mom["pos"] - m["pos"]).angle()
		elif q["walk"]:
			m["anim"] = "stride" if n == 0 else "tag"
			m["once"] = false
			m["face"] = rotate_toward(m["face"], _way(s), 10.0 * maxf(dt, 0.001))
			m["gait"] = fposmod(m["gait"] + moved / 5.0, 12.0)
		else:
			m["anim"] = "breathe" if n == 0 else "hold"
			m["fps"] = 5.0 if n == 0 else 4.0
			m["once"] = false
			var look: float = (h - m["pos"]).angle() if n == 0 else (on["men"][["mom", "aziz"][n - 1]]["pos"] - m["pos"]).angle()
			m["face"] = rotate_toward(m["face"], look, 4.0 * maxf(dt, 0.001))


# ---------- свет ----------

const CODE := "shader_type canvas_item;
uniform vec3 spot[16];
uniform float power[16];
uniform float dark = 0.66;
void fragment() {
	vec2 p = floor(UV * vec2(1280.0, 720.0) / 4.0) * 4.0;
	float lit = 0.0;
	for (int k = 0; k < 16; k++) {
		vec2 v = (p - spot[k].xy) * vec2(1.0, 1.18);
		lit = max(lit, power[k] * (1.0 - smoothstep(spot[k].z * 0.5, spot[k].z, length(v))));
	}
	float grain = mod(p.x / 4.0 + p.y / 4.0, 2.0) * 0.05;
	lit = floor(clamp(lit + grain, 0.0, 1.0) * 8.0) / 8.0;
	COLOR = mix(vec4(0.02, 0.03, 0.14, dark), vec4(1.0, 0.56, 0.16, 0.14), lit);
}"


static func gloom(g, on: Dictionary) -> void:
	if shade == null or not is_instance_valid(shade):
		shade = ColorRect.new()
		shade.size = Vector2(1280, 720)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.z_index = 57      # мир и его верх под темнотой, окна над ней
		var sh := Shader.new()
		sh.code = CODE
		var mat := ShaderMaterial.new()
		mat.shader = sh
		shade.material = mat
		g.add_child.call_deferred(shade)
	shade.visible = true
	var spots: Array[Vector3] = []
	var power: Array[float] = []
	var put := func(p: Vector2, r: float, u: float):
		var v: Vector2 = (p - g.cam_view) * g.zoom
		spots.append(Vector3(v.x, v.y, r * TS * g.zoom))
		power.append(u)
	var off: Vector2 = on["off"]
	var after: bool = not q.is_empty() and q["done"] > 0.0
	for i in LAMPS.size():
		var lit: float = 1.0 if after else (float(q["glow"][i]) if not q.is_empty() else (1.0 if i == 0 else 0.0))
		put.call((LAMPS[i] + off) * TS + Vector2(0, -20), 4.4 + 0.08 * sin(on["t"] * 7.0 + i), lit)
	var h: Dictionary = on["men"]["hero"]
	var fire: bool = q.is_empty() or q["torch"]
	put.call(h["pos"] + Vector2(0, -30), 3.6 + 0.1 * sin(on["t"] * 11.0) if fire else 1.3, 0.0 if h.has("gone") else (0.9 if fire else 0.45))
	if on["men"].has("mom"):
		put.call(on["men"]["aziz"]["pos"] + Vector2(0, -26), 1.9, 0.0 if on["men"]["mom"].has("gone") else 0.45)
	for k in MEN:
		var m: Dictionary = on["men"].get(k, {})
		var up: bool = not m.is_empty() and not m.has("gone") and (q.is_empty() or q["men"][k]["st"] != "down")
		put.call(m.get("pos", Vector2.ZERO) + Vector2(0, -34), 1.55, 0.58 if up else 0.0)
	while spots.size() < 16:
		spots.append(Vector3.ZERO)
		power.append(0.0)
	shade.material.set_shader_parameter("spot", spots)
	shade.material.set_shader_parameter("power", power)


static func off_shade() -> void:
	if shade != null and is_instance_valid(shade):
		shade.visible = false


# ---------- факел ----------

static func _style(g, m: Dictionary) -> String:
	var base: String = g._hero_dress()
	return base + "_torch" if (q.is_empty() or q["torch"]) and g.Pix.Hero3D.on and g.worn.get("body", "") != "uniform" else base


# фитиль в этом кадре: из снятых поз, а нет такой (чужая форма) — у плеча
static func tip(g, style: String, m: Dictionary, f: int, foot: Vector2) -> Vector2:
	var df: Array = Pix.Thief.facing(Vector2.from_angle(m["face"]))
	var t = Pix.Hero3D.tip(style, df[0], String(m["anim"]), f)
	if t == null:
		return foot + Vector2(-20.0 if df[1] else 20.0, -66)
	var at: Vector2 = (t + Vector2(0.5, 0.5)) * 1.5 - Vector2(46.5, 90.0)
	if df[1]:
		at.x = -at.x
	return foot + at


# вор в сценке с факелом: пламя за спиной или перед ним, смотря куда повёрнут
static func hero(g, m: Dictionary, f: int, foot: Vector2) -> void:
	var style := _style(g, m)
	var n: int = maxi(1, g.Stage.count(style, m["anim"]))
	var fire: bool = q.is_empty() or q["torch"]
	var c: CanvasItem = g.world
	var at := tip(g, style, m, f % n, foot)
	# рука с факелом с дальней стороны или прямо перед лицом: пламя за головой, лица не закрывает
	var back: bool = Pix.Thief.facing(Vector2.from_angle(m["face"]))[0] in ["ne", "right", "up"] or absf(at.x - foot.x) < 12.0
	if fire and back:
		g.Torch._flame(g, c, at + Vector2(0, 5), 0.85)
	g._spr_rig(style, m["face"], m["anim"], f % n, foot)
	if fire and not back:
		if not style.ends_with("_torch"):      # в чужой форме палку рисуем сами
			c.draw_line(at + Vector2(0, 2), at + Vector2(-2, 26), Color("20192c"), 7.0)
			c.draw_line(at + Vector2(0, 2), at + Vector2(-2, 25), Color("7a4a2a"), 4.0)
		g.Torch._flame(g, c, at + Vector2(0, 5), 0.85)


# ---------- рисунок ----------

static func draw_low(_g, _on: Dictionary, _c: CanvasItem) -> void:
	pass


static func draw_thing(g, k: String, p: Vector2) -> void:
	var c: CanvasItem = g.world
	if k.begins_with("cover_"):
		var t: Texture2D = Pix.tex("hay", 0)
		var s := t.get_size() * 1.5
		Pix.shadow(c, p + Vector2(0, -4), 30.0, 0.5)
		c.draw_texture_rect(t, Rect2(p - Vector2(s.x / 2.0, s.y - 6.0), s), false)
		return
	var i := int(k.substr(4))
	var u: float = 1.0 if i == 0 else 0.0
	if not q.is_empty():
		u = 1.0 if q["done"] > 0.0 else float(q["glow"][i])
	lantern(g, c, p, u, float(g.Stage.on["t"]) + i)


# фонарь на резном столбе: тёмное стекло, а зажжённый — жёлтое, с язычком внутри
static func lantern(g, c: CanvasItem, p: Vector2, u: float, t: float) -> void:
	Pix.shadow(c, p + Vector2(0, -2), 12.0, 0.5)
	var box := func(x: float, y: float, w: float, h: float, col: String):
		c.draw_rect(Rect2(p + Vector2(x, y) * 3.0, Vector2(w, h) * 3.0), Color(col))
	box.call(-3.0, -2.0, 6.0, 2.0, "20151c")
	box.call(-2.0, -2.0, 4.0, 1.0, "8a5a34")
	box.call(-1.5, -20.0, 3.0, 18.0, "20151c")
	box.call(-0.5, -20.0, 1.0, 18.0, "7a4a2a")
	box.call(-1.5, -12.0, 3.0, 1.0, "c9973e")
	# клетка с огнём
	box.call(-4.0, -30.0, 8.0, 10.0, "20151c")
	box.call(-3.0, -29.0, 6.0, 8.0, "31404a")
	if u > 0.0:
		c.draw_circle(p + Vector2(0, -75), 30.0 + 3.0 * sin(t * 9.0), Color(1.0, 0.66, 0.22, 0.22 * u))
		c.draw_rect(Rect2(p + Vector2(-9, -87), Vector2(18, 24)), Color(1.0, 0.76, 0.28, u))
		var h: float = 10.0 + 2.5 * sin(t * 13.0)
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -66), p + Vector2(0, -68 - h), p + Vector2(5, -66)]), Color(1.0, 0.95, 0.7, u))
	box.call(-0.5, -29.0, 1.0, 8.0, "20151c")
	box.call(-5.0, -32.0, 10.0, 2.0, "20151c")
	box.call(-4.0, -31.0, 8.0, 1.0, "c9973e")
	box.call(-2.0, -34.0, 4.0, 2.0, "20151c")
	box.call(-4.0, -20.0, 8.0, 1.0, "c9973e")


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty() or q["done"] > 0.0:
		return
	for k in MEN:
		if q["men"][k]["st"] == "down":      # спит за стогом
			var p: Vector2 = on["men"][k]["pos"] + Vector2(14, -58 - 6.0 * sin(q["t"] * 2.0))
			g._ink(c, ThemeDB.fallback_font, p, "z z", HORIZONTAL_ALIGNMENT_LEFT, 60.0, 19, Color("e4f0ff"))


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty() or q["done"] > 0.0:
		return
	var t: float = q["t"]
	var h: Vector2 = on["men"]["hero"]["pos"]
	c.draw_set_transform(-g.cam_view * g.zoom, 0.0, Vector2(g.zoom, g.zoom))      # поверх темноты
	for k in MEN:
		if q["men"][k]["st"] in ["walk", "wait", "alert"]:
			var m: Dictionary = on["men"][k]
			Kit.cone(g, c, m["pos"], m["face"], how(q["torch"]), q["notice"] if q["who"] == k else 0.0, _walls(), q["off"])
			if q["who"] == k and q["notice"] > 0.04:
				Kit.eye(g, c, m["pos"] + Vector2(0, -92), minf(1.0, q["notice"]))
	var i: int = q["lit"]
	if i < LAMPS.size() and arrived() and q["take"].is_empty() and q["fear"] <= 0.0:
		Kit.arrow(c, _at(LAMPS[i]) + Vector2(0, -116), t)
		if q["hold"] > 0.0:
			Kit.bar(c, h + Vector2(0, -104), q["hold"] / LIGHT_T)
	if not q["say"].is_empty():
		var who: String = q["say"]["who"]
		var at: Vector2 = on["men"][who]["pos"] + Vector2(0, -96 if who != "aziz" and who != "girl" else -80)
		var dye := "fff3d8" if who in ["mom", "aziz", "girl"] else ("9fe8ff" if who == "hero" else "ff9a7a")
		var f := ThemeDB.fallback_font
		var w := f.get_string_size(q["say"]["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 18.0
		var mid: float = clampf(at.x, g.cam_view.x + w / 2.0 + 8.0, g.cam_view.x + 1280.0 / g.zoom - w / 2.0 - 8.0)
		var y: float = maxf(at.y, g.cam_view.y + 108.0 / g.zoom)
		c.draw_rect(Rect2(mid - w / 2.0, y - 16.0, w, 22.0), Color(0.07, 0.05, 0.05, 0.85))
		c.draw_string(f, Vector2(mid - w / 2.0 + 9.0, y), q["say"]["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(dye))
	c.draw_set_transform(Vector2.ZERO)
	Kit.goal(c, "Дети испугались!" if q["fear"] > 0.0 else "Проведи семью домой: зажигай фонари по дороге", t)
	Kit.tip(c, hint(on))


static func hint(on: Dictionary) -> String:
	if q["fear"] > 0.0 or not q["take"].is_empty():
		return ""
	var k := victim(on)
	if k != "":
		return "R: погасить факел" if q["torch"] else "E: тихо убрать"
	var i: int = q["lit"]
	if i >= LAMPS.size():
		return ""
	var near := lamp_at(_tile(on["men"]["hero"]["pos"]))
	if near >= 0:
		if not arrived():
			return "Подожди, пока семья дойдёт"
		if watcher(near) != "":
			return "Чужой увидит свет. Сначала убери его: R гасит факел, зайди со спины, E"
		return "Держи E: зажечь фонарь" if q["torch"] else "R: зажечь факел"
	if watcher(i) != "" and arrived():
		return "Впереди чужой: R гасит факел, крадись ему за спину"
	return "Зажги фонарь впереди (стрелка)" if arrived() else ""


# ---------- после задания: сосед Акмаль ----------

# днём на участке: у грядок или у хлева, как велели
static func hand(g, lot: Dictionary) -> void:
	if job(g) == "" or not g._is_day() or g.enemies.any(func(e): return e.job.has("akmal") and not e.gone):
		return
	var spots := []
	if job(g) == "land":
		for k in lot.get("beds", {}):
			spots.append(g.Yard.foot(g, g.Yard.Land._part(k)) + Vector2(34, -10))
	else:
		for k in lot["blocks"]:
			if lot["blocks"][k][0] == "byre":
				spots.append(g.Yard.foot(g, g.Yard.Land._part(k)) + Vector2(-40, 30))
	if spots.is_empty():
		return
	var at: Vector2 = spots[0]
	var e = g.Strangers._man(g, "citizen", at.x / TS, at.y / TS, _work, {"akmal": true, "spots": spots, "to": at})
	e.nm = "Сосед Акмаль"


static func _work(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	j["t"] -= dt
	if j["t"] <= 0.0:
		j["t"] = randf_range(5.0, 9.0)
		j["to"] = j["spots"][randi() % j["spots"].size()]
	var talk: bool = g.Talk.on != null and g.Talk.on["e"] == e
	e.moving = false
	if not talk and e.pos.distance_to(j["to"]) > 16.0:
		e.moving = not g._follow(e, j["to"], 60.0, dt)
		if e.moving:
			return
	e.face = (g.hero.pos - e.pos).angle() if talk or e.pos.distance_to(g.hero.pos) < 130.0 else PI / 2.0


static func near(g) -> Dictionary:
	var h = g.hero
	if h.bag == null or g.Talk.on != null:
		return {}
	for e in g.enemies:
		if e.job.has("akmal") and not e.dead and not e.gone and e.pos.distance_to(h.pos) < 78.0:
			return {"type": "use", "label": "Поговорить: Сосед Акмаль", "obj": {"use": func(p): ask_again(g, p["m"]), "m": e, "pos": e.pos}}
	return {}


static func ask_again(g, e) -> void:
	g.Talk.open(g, e, "Сосед Акмаль", "citizen", "Сейчас я смотрю %s. Поменять?" % JOB[job(g)], [
		{"t": "Смотри за землёй", "sub": "грядки", "act": func(): return _hire(g, "land")},
		{"t": "Смотри за скотом", "sub": "хлев", "act": func(): return _hire(g, "herd")},
		{"t": "Оставайся как есть"}], "calm")


static func job(g) -> String:
	return String(g.story.get("akmal", ""))


static func finish(g) -> void:
	g._sfx("good", null, 0.0)
	ask(g)


static func ask(g) -> void:
	g.Talk.open(g, null, "Сосед Акмаль", "citizen", "Я теперь твой работник, платить не надо: ты моих соседей домой привёл. Чем мне заняться?", [
		{"t": "Смотри за землёй", "sub": "грядки", "act": func(): return _hire(g, "land")},
		{"t": "Смотри за скотом", "sub": "хлев", "act": func(): return _hire(g, "herd")}], "glad")


static func _hire(g, what: String) -> Dictionary:
	g.story["akmal"] = what
	g._save()
	var line := "Хорошо. Грядки каждое утро полью, спелое соберу и посажу снова." if what == "land" else "Хорошо. Скотину каждое утро покормлю, молоко, шерсть и яйца соберу."
	g._say("Сосед Акмаль смотрит %s." % JOB[what], 6.0)
	return {"line": line, "opts": [{"t": "Спасибо"}], "mood": "glad"}


# d прожит: сосед делает своё дело (денег не берёт)
static func morning(g, d: int) -> Array:
	var news := []
	match job(g):
		"land":
			var got := 0
			for lot in g.Yard.own(g):
				got += g.Yard.Land.tend(g, lot, d)
			for b in g.Stead.beds(g):
				b["watered"] = maxi(int(b["watered"]), d)
			if got > 0:
				news.append("Акмаль собрал урожай: %d" % got)
		"herd":
			var got: int = g.Herd.tend(g, d)
			if got > 0:
				news.append("Акмаль собрал из хлева: %d" % got)
	return news
