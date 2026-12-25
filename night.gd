extends RefCounted
# Ночь дэва. Каждый вечер он вылезает из-под земли у чьей-нибудь лавки, каждую ночь в другом месте города.
# Стража бежит к нему, и в остальных местах её вдвое меньше. Хочешь — грабь под шум, хочешь — спасай торговца.
# Обмануть можно вином, дырой, из которой он вылез, и камнем (fool.gd), а ещё он трижды бьётся лбом и сдаётся.
# Спас — торговец друг: скидка, краденое берёт без вопросов, прячет от погони, изредка держит редкий товар.
# Не спас — лавка разбита два дня, и цены в этом ряду выше.
# Пока дэв буянит, у вора со стражей этого места перемирие, а прогнали — ещё минута уйти.
# Тронул стражника или попался на краже — перемирию конец.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const Fool := preload("res://fool.gd")
const Foes := preload("res://deep_foes.gd")

# место: чья лавка, где она стоит, где вылезает дэв, где лежит кувшин вина. new — торговец, которого раньше не было
const PLAN := {
	"bazaar": {"name": "Зухра-опа", "stall": Vector2(45.0, 36.2), "hole": Vector2(39.5, 33.9), "wine": Vector2(38.0, 31.7)},
	"mahalla": {"new": {"name": "Шашлычник Гулям", "style": "cook", "goods": ["shashlik", "shurpa", "plov", "non"]}, "stall": Vector2(38.0, 25.0), "hole": Vector2(32.0, 25.0), "wine": Vector2(46.0, 22.5)},
	"registan": {"new": {"name": "Книжник Сабир", "style": "elder", "goods": ["mini", "lagan", "chai"]}, "stall": Vector2(38.5, 28.4), "hole": Vector2(33.0, 27.4), "wine": Vector2(26.0, 21.5)},
	"craft": {"new": {"name": "Гончар Мумин", "style": "smith", "goods": ["lagan", "kumgan", "pchak"]}, "stall": Vector2(27.0, 22.0), "hole": Vector2(22.0, 25.0), "wine": Vector2(19.0, 24.5)},
	"shahizinda": {"name": "Водонос Хуршида", "stall": Vector2(36.6, 39.8), "hole": Vector2(31.6, 36.8), "wine": Vector2(28.6, 42.3)},
	"rich": {"new": {"name": "Халвачи Навруз", "style": "merchant", "goods": ["spice", "grapes", "melon"]}, "stall": Vector2(34.5, 21.9), "hole": Vector2(29.0, 24.4), "wine": Vector2(26.5, 24.4)},
	"caravan": {"stall": Vector2(32.0, 18.4), "hole": Vector2(27.0, 15.4), "wine": Vector2(25.0, 22.9)},
}
const ORDER := ["bazaar", "mahalla", "registan", "craft", "shahizinda", "rich", "caravan"]
const FROM := 800.0            # раньше этого часа не выходит: первые сумерки спокойные
const TILL := 1060.0           # под утро уже не начинает
const DELAY := 18.0            # дать вору отойти от двери
const LONG := 170.0            # сколько секунд лавка держится, пока вора рядом нет
const POUND := 9.0             # один удар дубиной, из ста
const RUIN := 2                # дней без лавки
const DEARER := 1.3
const CHEAPER := 0.8
const PEACE := 60.0            # столько стража не трогает вора, когда дэва прогнали
const GRACE := 15.0            # а столько, если лавку не спасли
const RARE := ["r_iron", "r_plan", "r_script", "r_tumar"]
const CRY := ["Назад, шайтан!", "Копья держи!", "Зовите мираба!", "Ох и здоров!"]

# в сохранении
var wine := 0
var raids := 0
var done := 0                  # в какой день уже выходил
var friends := {}              # имя -> с какого дня
var wrecks := {}               # имя -> [день, место]

# только на эту вылазку
var on := false                # дэв на улице
var won := false
var place := ""
var spot := Vector2.ZERO
var left := 100.0
var seen := false
var calm := 0.0                # сколько ещё держится перемирие после драки
var broke := false             # вор его нарушил
var stall := {}
var hole := {}
var dev = null
var men: Array = []            # стража вокруг дэва
var away: Array = []           # стража, что ушла из других мест: [человек, где стоял]
var leaving: Array = []        # скрылись из виду, уберём после шага
var wait := DELAY
var rest := 0.0                # сколько ещё после ухода дэва не возвращается стража
var wares := 0
var force := ""                # проверки и снимки: место, где выйдет дэв


func data() -> Dictionary:
	var broke_now := wrecks
	if on and not won and not stall.is_empty():
		broke_now = wrecks.duplicate()      # игру закрыли посреди нападения: перезапуск лавку не спасает
		broke_now[stall["def"]["name"]] = [done, place]
	return {"wine": wine, "raids": raids, "done": done, "friends": friends, "wrecks": broke_now}


func restore(d) -> void:
	if not d is Dictionary:
		d = {}
	wine = clampi(int(d.get("wine", 0)), 0, 2)
	raids = maxi(0, int(d.get("raids", 0)))
	done = int(d.get("done", 0))
	friends = {}
	wrecks = {}
	var fr = d.get("friends", {})
	if fr is Dictionary:
		for k in fr:
			friends[String(k)] = int(fr[k])
	var wr = d.get("wrecks", {})
	if wr is Dictionary:
		for k in wr:
			if wr[k] is Array and wr[k].size() == 2:
				wrecks[String(k)] = [int(wr[k][0]), String(wr[k][1])]
	_clean()


func _clean() -> void:
	on = false
	won = false
	stall = {}
	hole = {}
	dev = null
	men = []
	away = []
	leaving = []
	wait = DELAY
	rest = 0.0
	seen = false
	calm = 0.0
	broke = false


# новая вылазка. Ушёл домой посреди ночи, не вступившись, — лавку дэв разбил
func begin(g) -> void:
	if on and not won and not stall.is_empty():
		wrecks[stall["def"]["name"]] = [done, place]
	for k in wrecks.keys():
		if not broken(k, g.day_n):
			wrecks.erase(k)
	_clean()
	if g.runs >= 1 and g.live:
		preload("res://mob3d.gd").warm("dev")      # картинки дэва читаем, пока город и так грузится


# ---------- лавки ----------

func fill(g, id: String) -> void:
	if PLAN.has(id):
		var d: Dictionary = PLAN[id]
		if d.has("new"):
			var n: int = g.props.size()
			g._trade_stall(d["stall"].x, d["stall"].y, d["new"])
			if g.props[n]["kind"] == "trade":
				_seat(g, g.props[n])
		Fool.jug(g, d["wine"].x, d["wine"].y)
	for p in g.props:
		if p["kind"] == "trade" and p["m"] != null and is_friend(p["m"]):
			var r := rare(p["def"]["name"], g.day_n)
			if r != "" and not (r in p["goods"]) and not (r == "r_plan" and g.smithy.plan) and not (r == "r_script" and g.scripts.size() >= g.SCRIPTS.size()):
				p["goods"].append(r)


static func _seat(g, p: Dictionary) -> void:
	var d: Dictionary = p["def"]
	var m = g._civ("merchant", d["style"], p["pos"] + Vector2(60, 8))
	m.home = m.pos
	m.home_face = (p["pos"] + Vector2(0, 40) - m.pos).angle()
	m.face = m.home_face
	m.nm = d["name"]
	m.stall = p
	m.doze = not g._is_day()
	m.cyc = randf_range(1.0, 4.0)
	p["m"] = m


func is_friend(m) -> bool:
	return m != null and m.nm != "" and friends.has(m.nm)


# обокрал друга и попался — дружбе конец
func wronged(g, m) -> void:
	if is_friend(m):
		friends.erase(m.nm)
		g._float("А я тебя братом звал!", m.pos + Vector2(-80, -135), Color("ff8a6a"))


# у друга редкость лежит примерно раз в три дня
static func rare(name: String, day: int) -> String:
	var h := absi((name + str(day)).hash())
	return RARE[h / 7 % RARE.size()] if h % 3 == 0 else ""


func broken(name: String, day: int) -> bool:
	return wrecks.has(name) and day <= int(wrecks[name][0]) + RUIN


# вместо лавки груда досок
func wreck(g, x: float, y: float, d: Dictionary) -> void:
	var p: Dictionary = g._prop("stall_wreck", x, y, [], false, "deco", {"def": d, "taken": true})
	_ruin(p)


static func _ruin(p: Dictionary) -> void:
	p["name"] = "stall_wreck"
	p["kind"] = "deco"
	p["los"] = false
	p["cols"] = [[Vector2(-20, -10), 18.0], [Vector2(20, -10), 18.0]]
	p["draw"] = func(c, q):
		Pix.shadow(c, q["pos"] + Vector2(0, -3), 60.0, 0.4)
		Pix.spr(c, "stall_wreck", q["pos"], 3, int(q["pos"].x / TS) % 4)


# во сколько раз цена не такая, как всегда
func price(g, p: Dictionary) -> float:
	var k := 1.0
	var name: String = p.get("def", {}).get("name", "")
	if name == "":
		return k
	if friends.has(name):
		k *= CHEAPER
	if g.town != null and p.has("cell") and dear(g, g.town.cells[p["cell"]]["id"]):
		k *= DEARER
	return k


func dear(g, id: String) -> bool:
	for name in wrecks:
		if wrecks[name][1] == id and broken(name, g.day_n):
			return true
	return false


# редкий товар друга
func give(g, id: String) -> bool:
	match id:
		"r_iron":
			g.smithy.bag += 3
			g._float("+3 железа для кузницы", g.hero.pos + Vector2(-90, -100), Color("cfe0f0"))
		"r_plan":
			g.smithy.learn(g)
		"r_script":
			for k in g.SCRIPTS:
				if not (k in g.scripts):
					g.scripts.append(k)
					g._say("Теперь ты читаешь: %s. Клинки с ней откроются сами." % g.SCRIPTS[k], 5.0)
					break
		"r_tumar":
			g.hero.max_hp += 1
			g.hero.hp += 1
			g._float("Тумар: +1 сердце", g.hero.pos + Vector2(-60, -100), Color("ff9a9a"))
	g._save()
	return true


# ---------- друг прячет от погони ----------

func can_hide(g, p: Dictionary) -> bool:
	if not is_friend(p.get("m")) or p["m"].dead or p["m"].state in ["scared", "shout", "grab"]:
		return false
	for e in g.enemies:
		if not e.dead and not g._is_civ(e) and not e.gang and not e.job.has("brain") and e.state in ["chase", "search"] and e.pos.distance_to(g.hero.pos) < 900.0:
			return true
	return false


func shelter(g, p: Dictionary) -> void:
	p["hide"] = "barrel"
	p["hide_say"] = "%s прикрыл тебя собой. E — вылезти." % p["m"].nm
	g._enter_hide(p)
	g.hero.hide["left"] = 16.0
	var m = p["m"]
	m.jump = 0.45
	g._float("Он туда побежал!", m.pos + Vector2(-70, -110), Color("9fe4a0"))
	for e in g.enemies:
		if e.dead or g._is_civ(e) or e.job.has("brain") or not e.state in ["chase", "search"]:
			continue
		e.state = "investigate"
		e.alert = 0.4
		e.look_t = 0.0
		e.noise_pos = _aside(g, p["pos"], e.pos)
		e.path_goal = Vector2i(-1, -1)
	g.wanted = false


# куда торговец послал стражу: подальше, мимо лавки
static func _aside(g, at: Vector2, from: Vector2) -> Vector2:
	var a := (at - from).angle()
	for r: float in [620.0, 460.0, 320.0]:
		for k: float in [0.0, 0.5, -0.5, 1.1, -1.1, 1.7, -1.7]:
			var q := at + Vector2.from_angle(a + k) * r
			var t: Vector2i = g.lvl.tile_of(q)
			if g.lvl.is_floor(t.x, t.y) and not g.lvl.astar.is_point_solid(t):
				return g.lvl.center_of(t)
	return from


# ---------- ночь ----------

func update(g, dt: float) -> void:
	for it in leaving:
		_leave(g, it[0], it[1])
	leaving = []
	_keep(g, dt)
	if not on:
		if rest > 0.0:
			rest -= dt
		elif not away.is_empty():
			_back(g)
		wait -= dt
		if force != "" or wait <= 0.0 and not g.net.there and g.runs >= 1 and done != g.day_n and g.clock > FROM and g.clock < TILL and not g.hero.dead:
			_rise(g)
		return
	if dev == null or dev.gone:
		_close(g)
		return
	if not won:
		var m = stall["m"]
		m.refuse_t = 3.0          # не до торговли, а украсть под шум можно
		m.state = "scared"
		m.doze = false
		m.anim = "alert"
		if stall["goods"].size() < wares:
			seen = true
			stall["robbed"] = true
		if dev in g.enemies and dev.pos.distance_to(g.hero.pos) < 900.0:
			if not seen:
				seen = true
				left = maxf(left, 72.0)
				_scatter(g)
				_agree(g)
		if not seen or not dev in g.enemies:
			left -= 100.0 / LONG * dt
		if left <= 0.0:
			lose(g)
	if g._is_day():
		if not won:
			lose(g)
		if not g._in_view(dev.pos, 200.0):
			dev.gone = true
	# ушли далеко — дэв без вора сам долезет до дыры
	elif won and not dev in g.enemies:
		dev.gone = true


# кто из торговцев сегодня не спит спокойно
func _pick(g) -> Dictionary:
	for k in ORDER.size():
		var id: String = force if force != "" else ORDER[(raids + k) % ORDER.size()]
		if not g.Road.open(g, id):
			continue
		var c: Dictionary = g.town.cell_of(id)
		var want: Vector2 = (PLAN[id]["stall"] + c["org"]) * TS
		for p in c["props"]:
			if p["kind"] == "trade" and p["pos"].distance_to(want) < 40.0 and p["m"] != null and not p["m"].dead and not p["m"].gone:
				var h: Vector2 = (PLAN[id]["hole"] + c["org"]) * TS
				if h.distance_to(g.hero.pos) > 120.0:
					raids += k
					return {"id": id, "p": p, "hole": h}
	return {}


func _rise(g) -> void:
	var pick := _pick(g)
	if pick.is_empty():
		wait = 5.0
		return
	force = ""
	_clean()
	raids += 1
	done = g.day_n
	on = true
	place = pick["id"]
	stall = pick["p"]
	spot = stall["pos"]
	left = 100.0
	wares = stall["goods"].size()
	var was: Vector2 = g.build_off
	g.build_off = Vector2.ZERO
	var at: Vector2 = pick["hole"]
	hole = Fool.trap(g, at.x / TS, at.y / TS, true)
	dev = Foes.make(g, "dev", at, 1)
	dev.hp = 16
	dev.face = PI / 2.0
	dev.state = "patrol"
	dev.job.merge({"brain": brain, "ward": ward, "end": beaten, "pitted": _gone_down, "fought": _tired, "full": 16, "called": true, "step": "rise", "t": 0.0,
		"mercy": g.difficulty != "shadow", "cool": 4.0, "bumps": 0, "fights": 0, "nap": 45.0, "deaf": 0.0}, true)
	for k in 3:
		var a := 0.6 + k * 1.1
		var q := _free(g, spot + Vector2(cos(a) * 190.0, 60.0 + sin(a) * 90.0))
		var e = g._enemy(["guard", "watch", "guard"][k], q.x / TS, q.y / TS, [])
		e.job = {"brain": ring, "a": a, "cry": randf_range(1.0, 6.0)}
		men.append(e)
	g.build_off = was
	_call(g)
	var far: float = at.distance_to(g.hero.pos)
	g.shake = maxf(g.shake, 0.7 if far < 900.0 else 0.35)
	g._sfx("roar", null, clampf(-far / 500.0, -9.0, 0.0), 0.05)
	var name: String = Places.NAMES[place][0] if Places.NAMES.has(place) else String(g.DTEXT[place]["name"])
	g._say("Рёв из-под земли! Дэв вылез: %s. Стража бежит туда. Карта — M." % name, 7.0)


static func _free(g, at: Vector2) -> Vector2:
	for r in 5:
		for k in 8:
			var q := at + Vector2.from_angle(k * TAU / 8.0) * r * 36.0
			if not g._blocked(q, 14.0) and g._prop_pen(q, 14.0) <= 0.0:
				return q
	return at


# прохожие врассыпную
func _scatter(g) -> void:
	for k in 3:
		var q := _free(g, spot + Vector2(-150.0 + 130.0 * k, 90.0))
		var e = g._new_man(["citizen", "citizen_w", "citizen2"][k], q)
		g._float(["Дэв!!!", "Бегите!", "Ой, мама!"][k], q + Vector2(-30, -100), Color("ffd08a"))
		g.folk._go_home(e, 130.0)


# половина стражи из других мест уходит к дэву. Боссов, ключников и дворец не трогаем: сюжет должен работать
func _call(g) -> void:
	var n := 0
	for e in g.town.people_all.duplicate():
		if e.dead or e.gone or e.gang or e.boss != "" or not e.type in ["guard", "archer", "watch"] or e.job.has("brain") or e.job.has("keys") or e.state == "chase":
			continue
		var id: String = g.town.cells[g.town.cell_at(e.pos)]["id"]
		if id == place or id in ["palace", "koksaray"]:
			continue
		n += 1
		if n % 2 == 0:
			continue
		if e in g.enemies and g._in_view(e.pos, 160.0):
			e.job["home_at"] = e.pos
			e.job["brain"] = march
			g._float("К дэву! Живо!", e.pos + Vector2(-50, -110), Color("ffd08a"))
		else:
			_leave(g, e, e.pos)


func _leave(g, e, at: Vector2) -> void:
	away.append([e, at])
	g.town.people_all.erase(e)
	g.town.known.erase(e)
	g.enemies.erase(e)


func march(g, e, dt: float) -> void:
	e.alert = 0.0
	if e.state == "chase":
		e.job.erase("brain")      # наткнулся на вора: дэв подождёт
		return
	g._follow(e, spot, 150.0, dt)
	if not g._in_view(e.pos, 120.0) or not on:
		var at: Vector2 = e.job["home_at"]
		e.job.erase("brain")
		leaving.append([e, at])


# дэв ушёл, стража возвращается на посты, но не на глазах у вора
func _back(g) -> void:
	for it in away.duplicate():
		var e = it[0]
		if g._in_view(it[1], 260.0):
			continue
		away.erase(it)
		if e.gone or e.dead:
			continue
		e.pos = it[1]
		e.state = "patrol"
		e.alert = 0.0
		g.town.people_all.append(e)
		g.town.known[e] = true


func _close(g) -> void:
	on = false
	dev = null
	rest = 40.0
	_fill_hole(g)
	for e in men:
		if e.job.get("brain") == ring:
			e.job["brain"] = go


# дэв ушёл, и земля за ним сомкнулась: ямы посреди улицы и у прилавка не остаётся
func _fill_hole(g) -> void:
	if hole.is_empty():
		return
	var at: Vector2 = hole["pos"]
	hole["gone"] = true
	hole["taken"] = true
	hole["cols"] = []
	g.props.erase(hole)
	g.town.props_all.erase(hole)
	var near: Array = g.town.props_all.filter(func(p): return p["pos"].distance_to(at) < 260.0 and not p.get("gone", false))
	var mid: Vector2i = g.lvl.tile_of(at)
	for y in range(-2, 3):
		for x in range(-2, 3):
			var t := mid + Vector2i(x, y)
			var c: Vector2 = g.lvl.center_of(t)
			if not g.lvl.is_floor(t.x, t.y) or c.distance_to(at) > 62.0:
				continue
			if not near.any(func(p): return p["cols"].any(func(q): return c.distance_to(p["pos"] + q[0]) < float(q[1]) + 24.0)):
				g.lvl.astar.set_point_solid(t, false)
	if g._in_view(at, 100.0):
		g.juice.dust(at, 18, Vector2.ZERO, 1.8)
		g._sfx("land", at, -4.0)
	hole = {}


# ---------- дэв в городе ----------

func brain(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	j["t"] += dt
	j["cool"] -= dt
	e.state = "patrol"            # это не погоня за вором: ни музыки, ни колокола
	e.alert = 1.0
	e.kb = Vector2.ZERO
	if j["step"] == "rise":
		if j["t"] < 0.6 and fmod(j["t"], 0.2) < dt:
			g.fx.fall(g, e.pos)
		if j["t"] > 1.8:
			e.pos = Fool._brink(g, hole["pos"], spot - hole["pos"])
			j["deaf"] = 1.5
			Fool._to(e, "walk")
		return
	if Fool.step(g, e, dt):
		if j["step"] == "sleep" and not won:
			win(g, "Дэв уснул, лавка цела!")
		return
	var to: Vector2 = h.pos - e.pos
	match j["step"]:
		"lift", "aim", "dash", "dizzy", "crouch", "leap", "land":
			var was: String = j["step"]
			Foes._dev(g, e, dt, to)
			if j["step"] == "dizzy" and was != "dizzy":
				j["bumps"] += 1
				if j["bumps"] == 3 and not won:
					win(g, "Третья шишка! Дэв уползает домой.")
		"rest":
			if j["t"] > 0.9:
				Fool._to(e, "walk")
		"stall":
			e.face = (spot - e.pos).angle()
			if j["t"] > 0.75:
				_smash(g, e)
				Fool._to(e, "puff")
		"puff":
			if j["t"] > 1.7:
				Fool._to(e, "walk")
		_:
			if won or left <= 0.0:
				_home(g, e, dt)
				return
			var d := to.length()
			if j["cool"] <= 0.0 and d < 190.0 and not h.dead and not g._hero_hidden() and g._los(e.pos, h.pos):
				# вор под носом: отмахнётся или разбежится, но далеко за ним не пойдёт
				j["cool"] = 6.0
				j["dir"] = to.normalized()
				j["turn"] = int(j.get("turn", 0)) + 1
				if d >= 95.0 and j["turn"] % 2 == 1 and Foes.hop(g, e):
					return                # через раз прыгает, а не бежит
				Fool._to(e, "lift" if d < 95.0 else "aim")
				g._sfx("dev_draw", e.pos)
				return
			var front := spot + Vector2(-24.0, 62.0)
			if e.pos.distance_to(front) < 34.0:
				Fool._to(e, "stall")
			else:
				# после разбега его могло занести к столбу, откуда дороги по клеткам нет
				j["held"] = maxf(0.0, float(j.get("held", 0.0)) - dt)
				if j["held"] > 1.0:
					_steer(g, e, front, 92.0, dt)
				else:
					g._follow(e, front, 92.0, dt)
					if not e.moving:
						j["held"] += dt * 3.0
						if j["held"] > 0.4:
							j["held"] = 3.0


# прямо к цели, а если упёрся в столб или бочку, то боком вокруг неё
static func _steer(g, e, to: Vector2, speed: float, dt: float) -> void:
	var j: Dictionary = e.job
	j["side_t"] = float(j.get("side_t", 0.0)) - dt
	var turns: Array = [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4] if j["side_t"] <= 0.0 else [j["side"], 0.0]
	for a: float in turns:
		var np: Vector2 = g._slide(e.pos, (to - e.pos).normalized().rotated(a) * speed * dt, 13.0)
		if np.distance_to(e.pos) > speed * dt * 0.7:
			if a != 0.0 and j["side_t"] <= 0.0:
				j["side"] = a
				j["side_t"] = 0.35
			e.face = (np - e.pos).angle()
			e.pos = np
			e.moving = true
			return


# к дыре: клетки вокруг неё заняты, поэтому сперва к ближайшей свободной, а последние шаги прямо
func _home(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h: Vector2 = hole["pos"]
	var d: float = e.pos.distance_to(h)
	# край дыры овальный: решает только сама яма, а он идёт к ней, пока не упал
	if d < 90.0 and Fool.tumble(g, e):
		return
	if not j.has("door"):
		var c: Vector2i = g.lvl.tile_of(h)
		var least := INF
		for y in range(-4, 5):
			for x in range(-4, 5):
				var t := c + Vector2i(x, y)
				if g.lvl.is_floor(t.x, t.y) and not g.lvl.astar.is_point_solid(t) and g.lvl.center_of(t).distance_to(h) < least and not g.lvl.path(e.pos, g.lvl.center_of(t)).is_empty():
					least = g.lvl.center_of(t).distance_to(h)
					j["door"] = g.lvl.center_of(t)
	if not j.has("door") or e.pos.distance_to(j["door"]) < 30.0 or d < 110.0:
		j["near"] = true
	if j.get("near", false):
		_steer(g, e, h, 120.0, dt)
		if d > 150.0 and j["side_t"] <= 0.0:
			j.erase("near")          # выбрался: дальше снова по дороге
			j.erase("door")
	else:
		g._follow(e, j["door"], 120.0, dt)
	if j["t"] > 10.0:
		# зацепился: пока вор не видит, исчезнет, а на глазах перешагнёт помеху
		if not g._in_view(e.pos, 120.0):
			e.gone = true
		else:
			e.pos = e.pos.move_toward(h, 60.0 * dt)


func _smash(g, e) -> void:
	if seen:
		left -= POUND
	g.shake = maxf(g.shake, 0.25)
	g._sfx("stall", spot, -2.0)
	g.juice.chips(spot + Vector2(0, -40), 9, [Color("bd8344"), Color("f6cf8c"), Color("b8443a")], Vector2.ZERO, 1.0, 3.0)
	g.juice.dust(spot, 5, Vector2.ZERO, 1.2)
	if g.hero.pos.distance_to(e.pos + (spot - e.pos).normalized() * 50.0) < 62.0:
		Foes._bite(g, e, e.pos)


func ward(g, e) -> bool:
	if e.job["step"] in ["stall", "puff"]:
		# увлёкся лавкой: спина открыта. Обиделся — бросит прилавок и повернётся к вору
		e.job["cool"] = minf(e.job["cool"], 0.5)
		return false
	if not e.job["step"] in ["dizzy", "sleep", "pit"]:
		g._float("Как по скале!", e.pos + Vector2(-50, -210), Color("d8c8b0"))
		return true
	return Foes.ward(g, e)


# сбили, пока видел звёзды или спал
func beaten(g, e) -> void:
	e.hp = 1
	if not won:
		g.deep._coins(g, e.pos, 40)
		win(g, "Дэв бежит домой, под землю!")
		g.Suits.skin(g, e.pos)
	Fool._to(e, "walk")


# подрался со стражей: раз отвлёкся, на второй раз выдохся
func _tired(g, e) -> void:
	e.job["fights"] += 1
	if e.job["fights"] >= 2 and not won:
		win(g, "Дэв намахался и уходит. Вся стража лежит!")
	elif not won:
		g._float("Уф… где моя лавка?", e.pos + Vector2(-80, -200), Color("ffd08a"))


func _gone_down(g, e) -> void:
	e.gone = true
	e.dead = true
	g.shake = 0.7
	g._sfx("land", e.pos, -2.0)
	g.juice.dust(e.pos, 16, Vector2.ZERO, 1.8)
	if not won and left > 0.0:
		win(g, "Дэв улетел туда, откуда вылез!")


func win(g, line: String) -> void:
	won = true
	calm = PEACE
	if truce(g):
		_shout(g, "Минута твоя, вор. Уходи!")
		g._sfx("karnay", spot)
	g._sfx("good", null, 0.0)
	var m = stall["m"]
	m.refuse_t = 0.0
	m.state = "watch"
	m.cyc = 3.0
	if stall.get("robbed", false):
		g._say(line + " Но %s видел, кто тащил его товар." % m.nm, 6.0)
		return
	var fresh := not friends.has(m.nm)
	friends[m.nm] = g.day_n
	m.mood = 1.0
	m.jump = 0.45
	g._float("Брат, ты спас меня!", m.pos + Vector2(-80, -120), Color("9fe4a0"))
	g._say(line + (" %s теперь твой друг: скидка, скупка краденого, укрытие." % m.nm if fresh else " %s у тебя в долгу." % m.nm), 7.0)
	g._save()


func lose(g) -> void:
	var m = stall["m"]
	left = 0.0
	won = true
	calm = GRACE
	wrecks[m.nm] = [g.day_n, place]
	_ruin(stall)
	stall["goods"] = []
	stall["m"] = null
	if g._in_view(m.pos, 200.0):
		g.folk._go_home(m, 130.0)
	m.gone = true
	g.enemies.erase(m)
	g.shake = maxf(g.shake, 0.4)
	g._sfx("stall", spot, 0.0)
	g.juice.dust(spot, 20, Vector2.ZERO, 2.0)
	g._say("Дэв разбил лавку: %s. Два дня её не будет, и цены рядом вырастут." % m.nm, 6.0)
	g._save()


# ---------- перемирие ----------

# действует только там, где дэв: в соседних местах стража вора ловит, как всегда
func truce(g) -> bool:
	return seen and not broke and (on and not won or calm > 0.0) and g.town != null and not g.houses.on \
		and g.town.cells[g.town.cell_at(g.hero.pos)]["id"] == place


# этот стражник сейчас вора не трогает. Разбойникам закон не писан
func pact(g, e) -> bool:
	return truce(g) and not g._is_civ(e) and not e.gang and not e.job.has("fool")


# дэв под клинком: удар достаётся ему, а не стражнику рядом
func spares(g, e, reach: float) -> bool:
	return on and dev != null and dev in g.enemies and dev.pos.distance_to(g.hero.pos) < reach + 14.0 and pact(g, e)


# надпись вверху экрана
func sign_text(g) -> String:
	if not truce(g):
		return ""
	return "Перемирие со стражей" if on and not won else "Перемирие: ещё %d с" % ceili(calm)


func _shout(g, line: String) -> void:
	var best = null
	for e in g.enemies:
		if not e.dead and e.stun <= 0.0 and e.type != "hound" and pact(g, e) and (best == null or e.pos.distance_to(g.hero.pos) < best.pos.distance_to(g.hero.pos)):
			best = e
	if best != null and g._in_view(best.pos, 0.0):
		g._float(line, best.pos + Vector2(-90, -130), Color("9fe4a0"))


# дэв страшнее вора: кто гнался, бросает погоню
func _agree(g) -> void:
	if not truce(g):
		return
	for e in g.enemies:
		if not e.dead and pact(g, e) and e.state in ["chase", "search", "suspicious"]:
			e.state = "patrol"
			e.alert = 0.0
			e.windup = 0.0
	_shout(g, "Вор? Потом! Сначала дэв!")
	g._say("Страже не до тебя: пока дэв здесь, перемирие. Не тронь их и не попадись на краже.", 5.0)


func _keep(g, dt: float) -> void:
	if not seen or broke:
		return
	if truce(g):
		for e in g.enemies:
			if e.pos.distance_to(g.hero.pos) < 800.0 and pact(g, e) and (e.state == "chase" or e.dead and e.dead_t < 0.2):
				broke = true
				g._say("Перемирию конец: стража снова ловит тебя!", 4.0)
				return
	if calm > 0.0:
		var was := truce(g)
		calm -= dt
		if calm <= 0.0 and was:
			g._say("Минута вышла: за кражу стража снова схватит." if left > 0.0 else "Перемирие кончилось: за кражу стража снова схватит.", 4.0)


# драка кончилась, глаза свободны: кражу заметит
static func _spot(g, e, dt: float) -> bool:
	var see: float = g._vision(e) if g._crime_now() else 0.0
	e.alert = e.alert + see * dt * 4.75 if see > 0.0 else maxf(0.0, e.alert - dt)
	if e.alert < 1.0:
		return false
	e.job.erase("brain")
	g._set_chase(e)
	return true


# ---------- стража вокруг дэва ----------

func ring(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	if e.state == "chase":
		j.erase("brain")          # вора увидели на краже или он сам полез
		return
	if not won:
		e.alert = 0.0             # дерётся и по сторонам не смотрит
	e.state = "patrol"
	e.swing = maxf(0.0, e.swing - dt)
	if dev == null or dev.gone or won and dev.job["step"] != "sleep":
		j["brain"] = go
		return
	if won and _spot(g, e, dt):
		return
	var to: Vector2 = dev.pos - e.pos
	if e.windup > 0.0:
		e.windup -= dt
		if e.windup <= 0.0:
			e.swing = 0.3
			if to.length() < 190.0:
				g.juice.sparks(dev.pos - to.normalized() * 34.0 + Vector2(0, -60), to.angle() + PI, 5)
				g._sfx("hit_pierce", e.pos, 0.0)
		return
	j["cry"] -= dt
	if j["cry"] <= 0.0:
		j["cry"] = randf_range(5.0, 11.0)
		g._float(CRY[randi() % CRY.size()], e.pos + Vector2(-50, -110), Color("ffe0b0"))
	var seat: Vector2 = dev.pos + Vector2(cos(j["a"]) * 165.0, sin(j["a"]) * 105.0)
	if e.pos.distance_to(seat) > 60.0:
		g._follow(e, seat, 120.0, dt)
	else:
		e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 8.0))
		if e.cd <= 0.0 and dev.job["step"] != "sleep":
			e.windup = 0.5
			e.atk_dir = to.normalized()
			e.cd = randf_range(1.6, 3.0)


# всё кончилось: расходятся, вора не трогают, пока не вышла минута
func go(g, e, dt: float) -> void:
	if e.state == "chase":
		e.job.erase("brain")
		return
	e.state = "patrol"
	if _spot(g, e, dt):
		return
	if seen and not truce(g) and g._in_view(e.pos, 0.0):
		e.job.erase("brain")      # снова обычный стражник
		e.wps = [e.pos]
		g.Stroll.beat(g, e)       # и ходит, а не стоит столбом
		e.base_face = e.face
		return
	var out: Vector2 = g.town.cell_of(place)["bell"] * TS if place != "" else e.pos
	if g._follow(e, out, 95.0, dt) or not g._in_view(e.pos, 200.0):
		if not g._in_view(e.pos, 60.0):
			e.gone = true
			men.erase(e)


# ---------- рисование ----------

func draw_low(g, c: CanvasItem) -> void:
	if on and dev != null and dev in g.enemies and dev.job["step"] != "rise":
		Foes.low(g, dev)


# сколько держится лавка и кто здесь друг
func draw_over(g, c: CanvasItem) -> void:
	if g.mode != "play" or g.town == null:
		return
	if on and not won and g._in_view(spot, 60.0):
		var at := spot + Vector2(-36, -128)
		c.draw_rect(Rect2(at - Vector2(2, 2), Vector2(76, 12)), Color(0, 0, 0, 0.7))
		c.draw_rect(Rect2(at, Vector2(72.0 * clampf(left / 100.0, 0.0, 1.0), 8)), Color("7ee0a0") if left > 45.0 else (Color("f0b84a") if left > 20.0 else Color("e0453a")))
		c.draw_string(ThemeDB.fallback_font, at + Vector2(0, -6), "лавка", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))
	for p in g.props:
		if p["kind"] == "trade" and is_friend(p["m"]) and not p["m"].dead and p["pos"].distance_to(g.hero.pos) < 260.0:
			var w := ThemeDB.fallback_font.get_string_size("друг", HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			c.draw_string(ThemeDB.fallback_font, p["m"].pos + Vector2(-w * 0.5, 22), "друг", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("9fe4a0"))


# рогатая морда на карте города
func draw_map(g, c: CanvasItem, at: Vector2) -> void:
	if not on or won:
		return
	var k := 0.5 + 0.5 * sin(g.time * 6.0)
	c.draw_circle(at, 17.0 + 5.0 * k, Color(0.85, 0.15, 0.1, 0.28))
	for s: float in [-1.0, 1.0]:
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(3 * s, -6), at + Vector2(9 * s, -4), at + Vector2(13 * s, -15)]), Color("f4ead0"))
	c.draw_circle(at, 9.0, Color("3a1010"))
	c.draw_circle(at, 7.5, Color("c8402e"))
	for s: float in [-1.0, 1.0]:
		c.draw_circle(at + Vector2(3 * s, -1), 1.6, Color("ffe08a"))
	c.draw_rect(Rect2(at + Vector2(-3, 3), Vector2(6, 2)), Color("3a1010"))
	c.draw_string(ThemeDB.fallback_font, at + Vector2(-60, 24), "ДЭВ", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color("7a1a12"))


# снимки: --district=city:bazaar --demo=night:N --wait=сек. 0 — вылезает, 1 — бьёт лавку, 2 — разбита, 3 — друг и редкий товар
func demo(g, n: int) -> void:
	g.hero.coins = 200
	g.god = true
	place = g.lvl.key
	force = place
	_rise(g)
	if not on:
		return
	won = false
	g.hero.pos = _free(g, spot + (Vector2(190, 40) if n != 4 else Vector2(-60, 130)))
	g.town.tick = 0.0
	g.town.stream(g, 1.0)
	match n:
		1:
			dev.pos = spot + Vector2(-24, 62)
			Fool._to(dev, "stall")
			dev.job["cool"] = 99.0
			left = 60.0
			for k in 3:
				men[k].pos = dev.pos + Vector2(cos(men[k].job["a"]) * 165.0, sin(men[k].job["a"]) * 105.0)
		2:
			dev.pos = spot + Vector2(-24, 62)
			Fool._to(dev, "stall")
			dev.job["cool"] = 99.0
			seen = true
			left = 1.0
		3:
			friends[stall["m"].nm] = g.day_n
			var m = stall["m"]
			dev.gone = true
			won = true
			for e in men:
				e.gone = true
			hole["gone"] = true
			m.state = "watch"
			m.refuse_t = 0.0
			stall["goods"] = stall["goods"].slice(0, 2) + ["r_tumar", "r_iron"]
			g.hero.pos = spot + Vector2(-10, 62)
			g._open_trade(stall)
		4:
			dev.pos = spot + Vector2(-60, 62)
			Fool._to(dev, "puff")
			var h: Vector2 = hole["pos"]
			g._noise(h + (h - dev.pos).normalized() * 70.0, 9.0)
		6, 7:
			# перемирие: пока дерутся и в последнюю минуту
			dev.pos = spot + Vector2(-60, 62)
			Fool._to(dev, "puff" if n == 6 else "sleep")
			dev.job["cool"] = 99.0
			for k in 3:
				men[k].pos = dev.pos + Vector2(cos(men[k].job["a"]) * 165.0, sin(men[k].job["a"]) * 105.0)
			if n == 7:
				seen = true
				win(g, "Дэв уснул, лавка цела!")
		5:
			g.places_seen = PLAN.keys() + ["home", "slums", "village"]
			g.pause.open_map(g)
			g.pause._map_reveal = 1.0
	g.cam_f = g.hero.pos - Vector2(640, 360)
	g.cam = g.cam_f.round()
