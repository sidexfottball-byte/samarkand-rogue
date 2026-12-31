extends RefCounted
# Другие звери для комнаты животных: осёл, лошадь, верблюд, гусь, фазан и кролик. Цены, корм и удой: herd.gd (KIND), вид: tools/blender/yard_beasts.py.
# Осёл поит грядки, на осле, лошади и верблюде можно уехать (led), при гусе воришки заходят реже, на фазана ходят смотреть богатые.
const Mob := preload("res://mob3d.gd")
const PLACES := {"horse": 2, "camel": 2}       # крупным нужно место двоих
const SAME := 6                                # одного вида больше не держат
const RIDE := ["donkey", "horse", "camel"]
const CATCH := ["hen", "goose", "pheasant", "rabbit"]      # этих на улице ловят, больших доят
const BEDS := 6                                # столько грядок осёл поит за утро
# шаг: быстрота и кадров в секунду, чтобы ноги не скользили
const PACE := {"hen": [46.0, 11.0], "goose": [27.0, 11.0], "pheasant": [31.0, 14.0], "rabbit": [52.0, 12.0], "donkey": [42.0, 11.0], "horse": [44.0, 11.0], "camel": [42.0, 9.0]}
# что делает стоя: [движение, кадров в секунду, как часто]
const CALM := {
	"goose": [["idle", 5.0, 5], ["peck", 5.0, 5], ["hiss", 8.0, 1]],
	"pheasant": [["idle", 5.0, 5], ["peck", 6.0, 5], ["flap", 9.0, 1]],
	"rabbit": [["idle", 5.0, 3], ["eat", 7.0, 4], ["up", 4.0, 2], ["wash", 7.0, 2]],
	"donkey": [["idle", 5.0, 5], ["graze", 5.0, 5], ["bray", 7.0, 1]],
	"horse": [["idle", 5.0, 5], ["graze", 5.0, 5], ["paw", 8.0, 2]],
	"camel": [["idle", 4.0, 5], ["graze", 4.0, 4]],
}
const TALL := {"hen": 44.0, "goat": 74.0, "sheep": 62.0, "cow": 92.0, "goose": 58.0, "pheasant": 54.0, "rabbit": 46.0, "donkey": 96.0, "horse": 98.0, "camel": 108.0}
const LIE := 1.3                               # столько верблюд ложится и встаёт
const TURN := 2.8                              # на столько секунд хватает одного занятия

static var led := {}                           # кто из своих вышел с вором: {"own": зверь из herd.own, "pet": он же среди h.pets}


static func bulk(kind: String) -> int:
	return int(PLACES.get(kind, 1))


static func full(list: Array) -> int:
	return list.reduce(func(n, a): return n + bulk(a["kind"]), 0)


static func pace(kind: String) -> float:
	return PACE[kind][0] if PACE.has(kind) else 34.0


# ---------- вид ----------

# кто новый, того рисует эта сторона. false: рисует herd.gd по-старому
static func draw(g, c: CanvasItem, kind: String, a: Dictionary, n: int) -> bool:
	if not CALM.has(kind):
		return false
	var pic := kind + "_f" if kind in RIDE else kind
	var look: Vector2 = a.get("way", Vector2.RIGHT)
	var at: Vector2 = a["pos"]
	if a.get("walk", false):
		var k := 1.7 if a.get("scare", 0.0) > 0.0 else 1.0
		return Mob.draw(c, pic, "walk", int(g.time * PACE[kind][1] * k) + n * 3, at, look)
	if a.get("scare", 0.0) > 0.0 and kind in ["goose", "pheasant"]:
		return Mob.draw(c, pic, "hiss" if kind == "goose" else "flap", int(g.time * 10.0), at, look)
	if a.get("down", 0.0) > 0.0:
		if a["down"] >= 1.0:
			return Mob.draw(c, pic, "lie", int(g.time * 3.0), at, look)
		return Mob.draw(c, pic, "kneel", int(a["down"] * 7.99), at, look, Color.WHITE, false)
	if g.Petting.holds(g, a):
		return Mob.draw(c, pic, "idle", int(g.time * 5.0) + n, at, look)
	var x: float = g.time / TURN + n * 0.37
	var q: Array = _calm(kind, int(x), n)
	# разовое движение начинается с первого кадра и не обрывается посередине
	return Mob.draw(c, pic, q[0], int((x - floorf(x)) * TURN * q[1]), at, look)


static func _calm(kind: String, turn: int, n: int) -> Array:
	var list: Array = CALM[kind]
	var sum: int = list.reduce(func(s, q): return s + int(q[2]), 0)
	var k := posmod(hash([turn, n, kind]), sum)
	for q in list:
		k -= int(q[2])
		if k < 0:
			return q
	return list[0]


# верблюд, постояв, ложится и жуёт лёжа. true: лежит, никуда не идёт
static func rest(a: Dictionary, dt: float) -> bool:
	if a["kind"] != "camel":
		return false
	if a.get("nap", 0.0) > 0.0 and not a["walk"]:
		a["nap"] -= dt
		a["down"] = minf(1.0, a.get("down", 0.0) + dt / LIE)
	elif a.get("down", 0.0) > 0.0:
		a["down"] = maxf(0.0, a["down"] - dt / LIE)
	if a.get("down", 0.0) > 0.0:
		a["t"] = maxf(a["t"], 1.0)
		return true
	return false


static func stopped(a: Dictionary) -> void:
	if a.get("kind", "") == "camel" and randf() < 0.45:
		a["nap"] = randf_range(9.0, 18.0)


# ---------- польза ----------

static func has(g, kind: String, day := -1) -> bool:
	return g.Herd.own.any(func(a): return a["kind"] == kind and int(a["fed"]) >= (g.day_n - 1 if day < 0 else day))


# накормленный осёл таскает воду: поит до BEDS своих грядок
static func water(g, d: int) -> int:
	var n := 0
	for a in g.Herd.own:
		if a["kind"] == "donkey" and int(a["fed"]) >= d:
			n += BEDS
	var did := 0
	if n > 0:
		for lot in g.Yard.own(g):
			var beds: Dictionary = lot.get("beds", {})
			for k in beds:
				if n > did and beds[k]["crop"] != "" and not beds[k]["rot"] and int(beds[k]["watered"]) < d:
					beds[k]["watered"] = d
					did += 1
	return did


# воришка вошёл, а во дворе гусь
static func honk(g) -> void:
	g._sfx("bell", null, -9.0)
	g._say("Гусь загоготал: в лавке воришка!", 4.0)


# ---------- верхом ----------

static func out(g) -> bool:
	if led.is_empty():
		return false
	if g.hero == null or not g.hero.pets.any(func(a): return is_same(a, led["pet"])) or not g.Herd.own.any(func(a): return is_same(a, led["own"])):
		led = {}      # увели, ушёл сам или новый день: он уже в загоне
		return false
	return true


static func away(g, a: Dictionary) -> bool:
	return out(g) and is_same(led["own"], a)


static func lead(g, a: Dictionary) -> bool:
	if out(g) or int(a["fed"]) < g.day_n - 1:
		return false
	var p := {"kind": a["kind"], "owner": "", "hid": -1, "lv": 1, "own": true, "mine": true, "with": true, "herd": true, "pic": a["kind"] + "_s", "pos": g.hero.pos}
	g.hero.pets.append(p)
	led = {"own": a, "pet": p}
	g._sfx("rustle", null, 0.0)
	g._say("%s ждёт на улице у дверей. E рядом: сесть верхом." % String(g.Herd.KIND[a["kind"]]["name"]), 4.0)
	return true


static func home(g) -> bool:
	if not out(g):
		return false
	var p: Dictionary = led["pet"]
	if g.hero.ride != null and g.hero.ride.get("how", "") == "steed" and is_same(g.hero.ride["a"], p):
		g.Steed.dismount(g)
	g.hero.pets = g.hero.pets.filter(func(a): return not is_same(a, p))
	led = {}
	return true


# ---------- вдвоём ----------

# что друг видит в чужой комнате: виды и кто готов. Едет вместе со двором
static func brief(own: Array, day: int) -> Array:
	return own.map(func(a): return [a["kind"], 2 if a["ready"] else (1 if int(a["fed"]) < day else 0)])


static func clean(kinds: Dictionary, list, most: int) -> Array:
	var res := []
	if list is Array:
		for q in list.slice(0, most):
			if q is Array and q.size() == 2 and kinds.has(String(q[0])):
				res.append([String(q[0]), clampi(int(q[1]), 0, 2)])
	return res
