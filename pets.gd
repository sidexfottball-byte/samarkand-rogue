extends RefCounted
# Питомцы в бою. Собака валит врага с ног, кошка прыгает и царапает. Сами выбирают, кого бить.
# Бьют только тех, кто уже гонится за вором: крадущегося вора питомец не выдаст.
# Упал — отлежится и встанет, рядом с вором быстрее. Насовсем питомец не погибает.
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Art := preload("res://pets_art.gd")
const TOP := 3
const TEAM := 2                   # столько идёт с вором
const COSTS := [80, 180]
const STATS := {
	"dog": {"hp": [5, 8, 12], "dmg": [1, 1, 2], "rest": [2.4, 2.0, 1.7], "run": 300.0, "names": ["Щенок", "Пёс", "Волкодав"], "learn": ["держать врага зубами", "оглушать лаем"]},
	"cat": {"hp": [3, 5, 7], "dmg": [1, 1, 1], "rest": [2.0, 1.6, 1.2], "run": 370.0, "names": ["Котёнок", "Кошка", "Царица кошек"], "learn": ["таскать монеты", "спасти от гибели"]},
}
const SEE := 330.0                # дальше от вора врага не ищет
const DOWN := 9.0


static func fighter(a: Dictionary) -> bool:
	return STATS.has(a["kind"])


static func lv(a: Dictionary) -> int:
	return clampi(int(a.get("lv", 1)), 1, TOP)


static func title(a: Dictionary) -> String:
	return STATS[a["kind"]]["names"][lv(a) - 1]


static func full(a: Dictionary) -> int:
	return STATS[a["kind"]]["hp"][lv(a) - 1]


static func _ready_pet(a: Dictionary) -> void:
	if a.has("st"):
		return
	a.merge({"st": "follow", "t": 0.0, "hp": full(a), "cd": 0.0, "safe": 0.0, "flash": 0.0, "foe": null, "from": Vector2.ZERO, "gait": 0.0, "still": 0.0, "bark": 0.0, "face": 1, "lift": 0.0})


static func _go(a: Dictionary, st: String) -> void:
	a["st"] = st
	a["t"] = 0.0


static func update(g, dt: float) -> void:
	var lead: Vector2 = g.hero.pos
	var fighting := 0      # дерутся не больше TEAM: уведённый сверх этого просто идёт следом
	for a in g.hero.pets:
		if fighter(a) and fighting < TEAM:
			fighting += 1
			_ready_pet(a)
			for k in ["cd", "safe", "flash", "bark"]:
				a[k] = maxf(0.0, a[k] - dt)
			a["t"] += dt
			if a["st"] == "down":
				_lie(g, a, dt)
				continue
			var was: Vector2 = a["pos"]
			if a["st"] == "follow":
				if a["cd"] <= 0.0:
					a["foe"] = _pick(g, a)
					if a["foe"] != null:
						_go(a, "hunt")
			if a["st"] != "follow":
				_fight(g, a, dt)
				_guard(g, a)
				a["walk"] = a["st"] in ["hunt", "order", "prowl"]
				a["gait"] += was.distance_to(a["pos"]) / 11.0
				a["still"] = 0.0
				continue
			_guard(g, a)
			_follow(g, a, lead, dt)
			a["gait"] += was.distance_to(a["pos"]) / (11.0 if was.distance_to(a["pos"]) > 190.0 * dt else 6.0)
			a["quick"] = was.distance_to(a["pos"]) > 190.0 * dt
			a["still"] = 0.0 if a["walk"] else a["still"] + dt
		else:
			_follow(g, a, lead, dt)
		lead = a["pos"]


# идут за вором гуськом
static func _follow(g, a: Dictionary, lead: Vector2, dt: float) -> void:
	var gap := 46.0 if a["kind"] != "camel" else 70.0
	var to: Vector2 = lead - a["pos"]
	# запас, чтобы животное не дёргалось между «идёт» и «стоит»
	if to.length() > gap + (0.0 if a.get("walk", false) else 14.0):
		var step := minf(to.length() - gap, 320.0 * dt)
		var np: Vector2 = g._slide(a["pos"], to.normalized() * step, 10.0)
		# застрял за прилавком: животное протискивается напрямую
		if np.distance_to(a["pos"]) < step * 0.4:
			np = a["pos"] + to.normalized() * step
		a["pos"] = np
		a["walk"] = true
		a["dir"] = to.normalized()      # вверх и вниз у верблюда и осла свои картинки
	else:
		a["walk"] = false
	a["face"] = 1 if to.x >= 0.0 else -1


# ---------- бой ----------

static func _hostile(g, e) -> bool:
	if e.dead or e.gone or g._is_civ(e) or e.straw or e.state != "chase":
		return false
	return e.job.get("step", "") != "smoke"      # дым не укусишь


static func _pick(g, a: Dictionary):
	if g.hero.dead or g._hero_hidden():
		return null
	var best = null
	var near := 1e9
	for e in g.enemies:
		if not _hostile(g, e) or e.pos.distance_to(g.hero.pos) > SEE:
			continue
		var d: float = e.pos.distance_to(a["pos"])
		# двое не кусают одного, если есть другой
		for o in g.hero.pets:
			if o != a and o.get("foe") == e:
				d += 150.0
		if d < near and g._los(a["pos"], e.pos):
			near = d
			best = e
	return best


static func _fight(g, a: Dictionary, dt: float) -> void:
	var s: Dictionary = STATS[a["kind"]]
	var cat: bool = a["kind"] == "cat"
	if a["st"] == "order":
		var way: Vector2 = a["order"] - a["pos"]
		a["face"] = 1 if way.x >= 0.0 else -1
		var np: Vector2 = g._slide(a["pos"], way.limit_length(420.0 * dt), 10.0)
		var stuck := np.distance_to(a["pos"]) < 40.0 * dt
		a["pos"] = np
		if way.length() < 24.0 or stuck or a["t"] > 2.5:
			g._noise(a["pos"], 6.0)
			_bark(g, a, "Гав!")
			_go(a, "stay")
		return
	if a["st"] == "stay":
		if a["t"] > 1.4:
			_go(a, "follow")
		return
	var e = a["foe"]
	# враг мог исчезнуть вместе со своей частью города
	if e == null or not e in g.enemies or not _hostile(g, e) or a["pos"].distance_to(g.hero.pos) > SEE + 160.0:
		if a["st"] in ["hunt", "wind"]:
			a["foe"] = null
			a["lift"] = 0.0
			a["cd"] = 0.25
			_go(a, "follow")
			return
		e = null
	var to: Vector2 = (e.pos - a["pos"]) if e != null else Vector2.RIGHT
	if a["st"] in ["hunt", "wind"]:
		a["face"] = 1 if to.x >= 0.0 else -1
	match a["st"]:
		"hunt":
			if a["t"] > 3.0:
				a["foe"] = null
				a["cd"] = 0.6
				_go(a, "follow")
				return
			if a["kind"] == "dog" and lv(a) == 3 and a["bark"] <= 0.0 and to.length() < 110.0 and _crowd(g, a["pos"], 170.0).size() >= 2:
				_roar(g, a)
				return
			if to.length() < (120.0 if cat else 92.0):
				_go(a, "wind")
				return
			a["pos"] = g._slide(a["pos"], to.normalized() * float(s["run"]) * dt, 10.0)
		"wind":
			if a["t"] > (0.14 if cat else 0.2):
				a["from"] = a["pos"]
				a["to"] = e.pos - to.normalized() * 24.0
				_go(a, "leap")
		"leap":
			var k := minf(1.0, a["t"] / 0.2)
			a["lift"] = sin(k * PI) * (34.0 if cat else 18.0)
			a["pos"] = g._slide(a["pos"], (a["from"] as Vector2).lerp(a["to"], k) - a["pos"], 10.0)
			if k >= 1.0:
				a["lift"] = 0.0
				if e != null and not e.dead and to.length() < 62.0:
					_bite(g, a, e, to.normalized())
				else:
					a["cd"] = 0.4
					_go(a, "back")
		"bite":
			# пёс повис на враге и держит
			if a["t"] > (0.26 if cat or lv(a) < 2 else 0.6):
				_go(a, "back")
		"roar":
			if a["t"] > 0.5:
				_go(a, "hunt")
		"prowl":
			# кружит рядом, выжидая миг для прыжка
			if a["cd"] <= 0.0 or e == null or not _hostile(g, e):
				a["foe"] = null
				_go(a, "follow")
				return
			a["face"] = 1 if to.x >= 0.0 else -1
			var side := to.normalized().orthogonal() * (1.0 if int(a["gait"] * 0.1) % 2 == 0 else -1.0)
			a["pos"] = g._slide(a["pos"], (side * 85.0 + to.normalized() * clampf(to.length() - 92.0, -60.0, 90.0)) * dt, 10.0)
		"back":
			# кошка отскакивает, собака пятится
			a["pos"] = g._slide(a["pos"], -to.normalized() * (300.0 if cat else 120.0) * dt, 10.0)
			if a["t"] > 0.24:
				a["cd"] = float(s["rest"][lv(a) - 1])
				_go(a, "prowl")


static func _bite(g, a: Dictionary, e, dir: Vector2) -> void:
	_go(a, "bite")
	if g._shield_blocks(e, dir):
		e.flash = 0.08
		g._float("Щит!", e.pos + Vector2(-20, -100), Color("cfe8ff"))
		_go(a, "back")
		return
	var n := lv(a)
	g.runes.deep = true               # руны вора питомцу не помогают
	g._hurt_enemy(e, int(STATS[a["kind"]]["dmg"][n - 1]), dir * 0.4, 0.0)
	g.runes.deep = false
	if a["kind"] == "dog":
		if n >= 2 and not e.dead:
			e.stun = maxf(e.stun, 0.8)
			e.windup = 0.0
			e.kb = Vector2.ZERO
	else:
		g.juice.sparks(e.pos + Vector2(0, -50), dir.angle(), 6, Color("fff4d0"), 0.8)
		a["claw"] = {"at": e.pos + Vector2(0, -48), "t": g.time}
		if n >= 2 and randf() < 0.5:
			var c := 1 + randi() % 3
			g.hero.coins += c
			g._fx_coins(e.pos)
			g._float("+%d" % c, e.pos + Vector2(-10, -110), Color("f4d03f"))


static func _crowd(g, at: Vector2, r: float) -> Array:
	return g.enemies.filter(func(e): return _hostile(g, e) and e.pos.distance_to(at) < r)


static func _roar(g, a: Dictionary) -> void:
	a["bark"] = 8.0
	a["ring"] = g.time
	_bark(g, a, "ГАВ!!!")
	g.shake = maxf(g.shake, 0.25)
	for e in _crowd(g, a["pos"], 170.0):
		e.stun = maxf(e.stun, 1.2)
		e.windup = 0.0
	_go(a, "roar")


static func _bark(g, a: Dictionary, text: String) -> void:
	g._sfx("bark" if a["kind"] == "dog" else "meow", a["pos"], 0.0)
	g._float(text, a["pos"] + Vector2(-24, -64), Color("ffe08a"))


# удар врага рядом достаётся и питомцу
static func _guard(g, a: Dictionary) -> void:
	if a["safe"] > 0.0 or a["st"] == "leap" or g.lvl.key == "school":
		return
	for e in g.enemies:
		if e.dead or g._is_civ(e) or e.stun > 0.0:
			continue
		var to: Vector2 = a["pos"] - e.pos
		var step: String = e.job.get("step", "")
		if e.swing > 0.0 and to.length() < 66.0 and absf(angle_difference(e.face, to.angle())) < 1.0 or step == "cut" and to.length() < 74.0 or step == "dash" and to.length() < 50.0:
			hurt(g, a, to)
			return
	for f in g.deep.fires:
		if f["pos"].distance_to(a["pos"]) < 20.0:
			f["t"] = 0.0
			hurt(g, a, f["vel"])
			return


static func hurt(g, a: Dictionary, push: Vector2) -> void:
	a["hp"] -= 1
	a["safe"] = 1.1
	a["flash"] = 0.2
	a["lift"] = 0.0
	a["pos"] = g._slide(a["pos"], push.normalized() * 14.0, 10.0)
	g._fx_burst(a["pos"] + Vector2(0, -20), 6, Color("ff8a7a"), 120.0, 0.3)
	if a["hp"] <= 0:
		a["foe"] = null
		_go(a, "down")
		g._sfx("whine" if a["kind"] == "dog" else "meow", a["pos"], 0.0)
		g._float("Тяв…" if a["kind"] == "dog" else "Мяу…", a["pos"] + Vector2(-24, -56), Color("ffb0a0"))


static func _lie(g, a: Dictionary, dt: float) -> void:
	a["walk"] = false
	var near: bool = g.hero.pos.distance_to(a["pos"]) < 70.0
	if near:
		a["t"] += dt * 2.0
	# вор ушёл далеко: догонит сам
	if a["t"] > DOWN or g.hero.pos.distance_to(a["pos"]) > 900.0:
		a["hp"] = full(a)
		a["safe"] = 1.0
		_go(a, "follow")
		g._float("♥", a["pos"] + Vector2(-6, -60), Color("ff8a9a"))


# свист: пёс бежит к прицелу и лает, стража идёт на лай
static func order(g, at: Vector2) -> bool:
	for a in g.hero.pets:
		if a["kind"] == "dog":
			_ready_pet(a)
			if a["st"] == "down":
				continue
			a["order"] = at
			a["foe"] = null
			a["lift"] = 0.0
			_go(a, "order")
			return true
	return false


# девять жизней: раз за вылазку кошка третьей ступени спасает вора
static func save_life(g) -> bool:
	for a in g.hero.pets:
		if a["kind"] == "cat" and lv(a) == TOP and not a.get("spent", false) and a.get("st", "follow") != "down":
			a["spent"] = true
			var h = g.hero
			h.hp = 2
			h.inv_t = 2.2
			_ready_pet(a)
			a["pos"] = h.pos + Vector2(26, 8)
			for e in _crowd(g, h.pos, 190.0):
				e.stun = maxf(e.stun, 1.6)
				e.windup = 0.0
			g._fx_burst(h.pos + Vector2(0, -40), 30, Color("ffd76a"), 230.0, 0.8)
			g._sfx("meow", h.pos, 2.0)
			g._float("Кошка спасла тебя!", h.pos + Vector2(-90, -120), Color("ffe08a"))
			return true
	return false


# ---------- учёба дома ----------

static func cost(a: Dictionary) -> int:
	return 0 if lv(a) >= TOP else COSTS[lv(a) - 1]


static func teach(g, a: Dictionary) -> bool:
	if lv(a) >= TOP or g.bank < cost(a):
		return false
	g.bank -= cost(a)
	a["lv"] = lv(a) + 1
	g._sfx("good", null, 0.0)
	g._save()
	return true


# ---------- рисование ----------

static func sprite(c: CanvasItem, kind: String, n: int, anim: String, frame: int, at: Vector2, s: int, left: bool, mod := Color.WHITE) -> void:
	Pix.spr(c, "pet:%s:%d:%s" % [kind, n, anim], at, s, frame % int(Art.FRAMES[anim]), left, mod)


static func draw(g, a: Dictionary) -> void:
	var c: CanvasItem = g.world
	var at: Vector2 = a["pos"]
	if not fighter(a):
		var bob := Vector2(0, -absf(sin(g.time * 12.0)) * 3.0) if a.get("walk", false) else Vector2.ZERO
		Pix.shadow(c, at + Vector2(0, -3), 34.0, 0.4)
		if a["kind"] in ["camel", "donkey"] and Mob.draw(c, a["kind"], "walk" if a.get("walk", false) else "idle", int(g.time * (11.0 if a.get("walk", false) else 5.0)), at, a.get("dir", Vector2(a.get("face", 1), 0.0))):
			return
		if a["kind"] == "donkey":
			load("res://strangers.gd").ass(c, "walk" if a.get("walk", false) else "idle", int(g.time * 11.0), at, Vector2(a.get("face", 1), 0.0))
			return
		Pix.spr(c, "a_" + String(a["kind"]), at + bob, 3, int(g.time * 8.0) % 2 if a.get("walk", false) else 0, int(a.get("face", 1)) < 0)
		return
	_ready_pet(a)
	var anim := "idle"
	var f := int(g.time * 7.0)
	match a["st"]:
		"down": anim = "down"; f = int(g.time * 2.0)
		"hunt", "order": anim = "run"; f = int(a["gait"])
		"prowl": anim = "walk"; f = int(a["gait"] * 1.8)
		"wind": anim = "wind"; f = int(a["t"] * 16.0)
		"leap": anim = "leap"; f = clampi(int(a["t"] / 0.2 * 3.0), 0, 2)
		"bite": anim = "bite"; f = int(a["t"] * 15.0)
		"roar", "stay": anim = "bark"; f = int(a["t"] * 9.0)
		"back": anim = "wind"; f = 0
		_:
			if a.get("walk", false):
				anim = "run" if a.get("quick", false) else "walk"
				f = int(a["gait"])
			elif a["still"] > 2.2:
				anim = "sit"
				f = int(g.time * 5.0)
	var up := Vector2(0, -float(a["lift"]))
	Pix.shadow(c, at + Vector2(0, -3), (20.0 if a["kind"] == "dog" else 15.0) * (0.85 + 0.1 * lv(a)), 0.4 if up.y == 0.0 else 0.25)
	if a.has("ring") and g.time - a["ring"] < 0.4:
		var k: float = (g.time - a["ring"]) / 0.4
		c.draw_arc(at + Vector2(0, -14), 170.0 * k, 0.0, TAU, 40, Color(1.0, 0.88, 0.5, 0.8 * (1.0 - k)), 5.0)
	sprite(c, a["kind"], lv(a), anim, f, at + up, 3, int(a["face"]) < 0, Color(1.8, 1.6, 1.6) if a["flash"] > 0.0 else Color.WHITE)
	# следы когтей
	if a.has("claw") and g.time - a["claw"]["t"] < 0.18:
		for n in 3:
			var q: Vector2 = a["claw"]["at"] + Vector2(-14 + n * 11, -16)
			c.draw_line(q, q + Vector2(-9, 32), Color(1, 1, 1, 0.9), 3.0)
	if a["st"] == "down":
		# сколько ещё лежать
		c.draw_arc(at + Vector2(0, -42), 9.0, -PI / 2.0, -PI / 2.0 + TAU * minf(1.0, a["t"] / DOWN), 20, Color("ff8a9a"), 4.0)
	elif a["hp"] < full(a):
		var w := 34.0
		c.draw_rect(Rect2(at + Vector2(-w * 0.5 - 1, -65), Vector2(w + 2, 6)), Color("140c14"))
		c.draw_rect(Rect2(at + Vector2(-w * 0.5, -64), Vector2(w * float(a["hp"]) / full(a), 4)), Color("7ee07a"))


# сторожевые псы стражи — та же порода, в тёмной масти
static func hound(g, e, mod: Color, up: float) -> void:
	var anim := "idle"
	var f := int(e.t * 7.0)
	if e.dead: anim = "down"; f = 1
	elif e.fed_t > 0.0: anim = "sit"
	elif e.windup > 0.0: anim = "wind"
	elif e.swing > 0.0: anim = "leap"; f = 1
	elif e.moving: anim = "run" if e.state == "chase" else "walk"; f = int(e.t * 14.0)
	elif e.state == "chase": anim = "bark"
	sprite(g.world, "dog", 2, anim, f, e.pos + Vector2(0, up), 3, cos(e.face) < 0.0, mod)
