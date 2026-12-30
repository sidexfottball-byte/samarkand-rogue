extends RefCounted
# Скотный двор: корова, коза, каракулевая овца и куры. Дома живут в хлеву (деталь «byre», постройка estate.gd), с утра их кормят,
# а на другой день доят, стригут и собирают яйца. Чужие куры, козы и корова ходят по кишлаку и махалле: курицу можно поймать, корову подоить.
# Зверей не режут и они не гибнут: голодные просто ничего не дают.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Places := preload("res://places.gd")
const Talk := preload("res://talk.gd")
const F := preload("res://fine.gd")
# give — что даёт, n — сколько, every — раз в сколько сытых дней
const KIND := {
	"hen": {"name": "Курица", "acc": "курицу", "price": 14, "give": "tuxum", "n": 2, "every": 1, "do": "собрать яйца", "say": "Ко-ко-ко!", "size": 9.0, "what": "два яйца в день"},
	"goat": {"name": "Коза", "acc": "козу", "price": 60, "give": "sut", "n": 1, "every": 1, "do": "подоить козу", "say": "Ме-е!", "size": 17.0, "what": "кувшин молока в день"},
	"sheep": {"name": "Овца", "acc": "овцу", "price": 55, "give": "jun", "n": 2, "every": 3, "do": "остричь овцу", "say": "Бе-е…", "size": 17.0, "what": "шерсть раз в три дня"},
	"cow": {"name": "Корова", "acc": "корову", "price": 130, "give": "sut", "n": 3, "every": 1, "do": "подоить корову", "say": "Му-у!", "size": 30.0, "what": "три кувшина молока в день"}}
const CAP := 8                       # больше в самом большом хлеву не встанет
const BACK := 5                      # пойманную курицу хозяева заводят снова через столько дней
const SHY := 86.0
# чужая живность: вид, клетка, сколько голов
const WILD := {"village": [["hen", 49.0, 11.6, 4], ["cock", 50.0, 12.4, 1], ["hen", 12.4, 12.6, 3], ["goat", 41.0, 34.0, 3], ["cow", 47.0, 37.0, 1], ["hen", 27.0, 20.6, 3]],
	"mahalla": [["hen", 24.0, 22.0, 4], ["cock", 25.0, 23.0, 1], ["goat", 34.0, 30.0, 1]], "slums": [["hen", 20.0, 24.0, 3]], "craft": [["hen", 26.0, 34.0, 3]]}
const STALL := Vector2(22.6, 43.5)

static var own: Array = []           # {kind, fed, n, ready}
static var took := {}                # чужое: «место:номер» → день
static var live := {}                # где кто стоит: номер → {pos, to, t, walk, way}
static var pats: Array = []


static func data() -> Dictionary:
	return {"own": own, "took": took}


static func restore(d) -> void:
	own = []
	took = {}
	live = {}
	if not d is Dictionary:
		return
	if d.get("own") is Array:
		for a in d["own"]:
			if a is Dictionary and KIND.has(String(a.get("kind", ""))) and own.size() < CAP:
				own.append({"kind": String(a["kind"]), "fed": int(a.get("fed", 0)), "n": clampi(int(a.get("n", 0)), 0, 9), "ready": bool(a.get("ready", false))})
	if d.get("took") is Dictionary:
		for k in d["took"]:
			took[String(k)] = int(d["took"][k])


# ---------- хлев ----------

static func byre(g) -> Array:      # [участок, клетка] или пусто
	for lot in g.Yard.own(g):
		for k in lot["blocks"]:
			if lot["blocks"][k][0] == "byre" and g.Yard.whole(lot, k):
				return [lot, k]
	return []


static func room(g) -> bool:
	return own.size() < cap(g) and not byre(g).is_empty()


static func hungry(g) -> Array:
	return own.filter(func(a): return int(a["fed"]) < g.day_n)


static func add(g, kind: String) -> void:
	own.append({"kind": kind, "fed": g.day_n, "n": 0, "ready": false})
	live = {}


# сколько голов вмещает хлев: 4, 6 или 8, смотря как расширен
static func cap(g) -> int:
	var home := byre(g)
	return CAP if home.is_empty() else [4, 6, CAP][g.Yard.Wing.big(home[0], "byre") - 1]


# d прожит: кто был сыт, тот копит. Дехканин кормит сам, корм стоит монету
static func morning(g, d: int) -> void:
	var home := byre(g)
	if home.is_empty():
		return
	for a in own:
		if int(a["fed"]) < d and g.Yard.has(home[0], "cot") and g.bank > 0:
			g.bank -= 1
			a["fed"] = d
		if int(a["fed"]) < d or a["ready"]:
			continue
		a["n"] = int(a["n"]) + 1
		if int(a["n"]) >= int(KIND[a["kind"]]["every"]):
			a["n"] = 0
			a["ready"] = true


# сосед Акмаль: забирает готовое и кормит без платы
static func tend(g, d: int) -> int:
	if byre(g).is_empty():
		return 0
	var got := 0
	for a in own:
		if a["ready"]:
			a["ready"] = false
			var q: Dictionary = KIND[a["kind"]]
			for n in int(q["n"]):
				g.pantry.append({"id": q["give"], "day": d})
			got += int(q["n"])
		a["fed"] = maxi(int(a["fed"]), d)
	return got


# слова для строки под часами
static func line(g) -> Array:
	var out := []
	if byre(g).is_empty() or own.is_empty():
		return out
	if own.any(func(a): return a["ready"]):
		out.append("обойди хлев")
	if not hungry(g).is_empty():
		out.append("задай корма")
	return out


# ---------- что под рукой дома ----------

static func objects(g, lot: Dictionary, k: String, at: Vector2, out: Array) -> void:
	if not g.net.yard.mine(g, lot):
		return
	var h := hungry(g)
	var o := {"kind": "byre", "pos": at, "price": h.size(), "fail": "", "act": func(): return feed(g)}
	if own.is_empty():
		o["verb"] = "хлев пуст"
		o["info"] = "скотину продаёт чорвадор на Базаре"
		o["act"] = func(): return false
	elif h.is_empty():
		o["verb"] = "все сыты"
		o["info"] = "голов %d из %d" % [own.size(), cap(g)]
		o["act"] = func(): return false
	else:
		o["verb"] = "задать корма"
		o["info"] = "голодных %d, сытые завтра отдарятся" % h.size()
		o["done"] = "Едят"
	out.append(o)
	for i in own.size():
		out.append(_one(g, lot, k, i))


static func _one(g, lot: Dictionary, k: String, i: int) -> Dictionary:
	var a: Dictionary = own[i]
	var q: Dictionary = KIND[a["kind"]]
	var at: Vector2 = spot(g, lot, k, i)["pos"]
	var o := {"kind": "herd", "crop": q["give"], "pos": at, "price": 0, "fail": "", "beast": i, "r": 78.0 if a["ready"] else 50.0}
	if a["ready"]:
		o["verb"] = q["do"]
		o["info"] = "%s: %s +%d" % [q["name"], String(g.CROPS[q["give"]]["name"]).to_lower(), int(q["n"])]
		o["done"] = "%s +%d" % [g.CROPS[q["give"]]["name"], int(q["n"])]
		o["act"] = func(): return take(g, i)
	else:
		o["verb"] = "погладить " + String(q["acc"])
		o["info"] = "голодная: задай корма у кормушки" if int(a["fed"]) < g.day_n else ("даёт " + String(q["what"]))
		o["act"] = func():
			g.Petting.start(g, {"a": live[i], "kind": a["kind"], "name": q["name"]})
			return false
	return o


static func feed(g) -> bool:
	var h := hungry(g)
	if h.is_empty() or g.bank < h.size():
		return false
	g.bank -= h.size()
	for a in h:
		a["fed"] = g.day_n
	g._sfx("rustle", null, 0.0)
	g._save()
	return true


# доят и стригут сбоку сзади: голова от вора
static func _turn(g, a: Dictionary) -> void:
	a["way"] = Vector2.RIGHT if g.hero.pos.x <= a["pos"].x else Vector2.LEFT
	a["walk"] = false
	a["t"] = maxf(a["t"], 2.0)


static func take(g, i: int) -> bool:
	var a: Dictionary = own[i]
	if not a["ready"]:
		return false
	a["ready"] = false
	var q: Dictionary = KIND[a["kind"]]
	if live.has(i):
		_turn(g, live[i])
	for n in int(q["n"]):
		g.pantry.append({"id": q["give"], "day": g.day_n})
	g._float(q["say"], live.get(i, {"pos": g.hero.pos})["pos"] + Vector2(-20, -76), Color("fff0d0"))
	g._sfx("splash" if q["give"] == "sut" else "rustle", null, -6.0)
	g._save()
	return true


# ---------- ходят по загону ----------

static func _ok(g, lot: Dictionary, p: Vector2) -> bool:
	var c: Vector2i = Vector2i(((p + Vector2(0, -6)) / TS).floor()) - g.Yard.org(g)
	if not g.Yard.inside(lot, c) or "byre" in lot.get("land", []) and g.Yard.Wing.at(lot, c) != "byre":      # в лавку скотина не ходит
		return false
	var k: String = g.Yard.key(c)
	return not (g.Yard.whole(lot, k) and (g.Yard.B.LIST[lot["blocks"][k][0]].get("solid", false) or lot["blocks"][k][0] == "door"))


static func _way(g, lot: Dictionary, a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 16.0)
	for i in n + 1:
		if not _ok(g, lot, a.lerp(b, float(i) / maxf(1.0, n))):
			return false
	return true


static func spot(g, lot: Dictionary, k: String, i: int) -> Dictionary:
	if not live.has(i):
		var c: Vector2 = g.Yard.foot(g, g.Yard.cell(k))
		var p := c + Vector2(0, 40)
		for t in 30:
			var q := c + Vector2((F.h(i, t, 3) - 0.5) * 300.0, 30.0 + F.h(i, t, 7) * 150.0)
			if _way(g, lot, c + Vector2(0, 40), q) and not live.values().any(func(b): return b["pos"].distance_to(q) < 46.0):
				p = q
				break
		live[i] = {"kind": own[i]["kind"], "pos": p, "goal": p, "t": F.h(i, 1, 9) * 4.0, "walk": false, "way": Vector2.RIGHT if i % 2 else Vector2.LEFT, "base": c + Vector2(0, 40)}
	return live[i]


static func step(g, a: Dictionary, speed: float, dt: float, pick: Callable) -> void:
	if g.Petting.holds(g, a):
		return
	a["t"] -= dt
	if a["walk"]:
		var was: Vector2 = a["pos"]
		a["pos"] = was.move_toward(a["goal"], speed * dt)
		if a["goal"] != was:
			a["way"] = a["goal"] - was
		if a["pos"] == a["goal"]:
			a["walk"] = false
			a["t"] = randf_range(2.0, 7.0)
	elif a["t"] <= 0.0:
		a["goal"] = pick.call(a)
		a["walk"] = a["goal"] != a["pos"]
		a["t"] = 1.5


static func tick(g, dt: float) -> void:
	if g.net.swapped:
		return
	if g.houses.on:
		var lot: Dictionary = g.Stead.lot_here(g)
		var home := byre(g)
		if lot.is_empty() or home.is_empty() or home[0] != lot:
			live = {}
			return
		for i in own.size():
			var a := spot(g, lot, home[1], i)
			if g.hero.pos.distance_to(a["pos"]) < 60.0 and not a["walk"]:
				a["t"] = maxf(a["t"], 0.6)      # подошёл хозяин: стоит и ждёт
			step(g, a, 46.0 if own[i]["kind"] == "hen" else 34.0, dt, func(b):
				for n in 6:
					var q: Vector2 = b["base"] + Vector2(randf_range(-150, 150), randf_range(-10, 130))
					if _way(g, lot, b["pos"], q):
						return q
				return b["pos"])
		return
	live = {}
	for p in g.props:
		if p.has("farm") and p["pos"].distance_to(g.hero.pos) < 1000.0:
			_wild(g, p, dt)


# ---------- чужая живность на улице ----------

static func fill(g, cell: String) -> void:
	if cell == "bazaar":
		_stall(g)
	var n := 0
	for q in WILD.get(cell, []):
		for i in q[3]:
			var at: Vector2 = g.Works.Fest._free(g, q[1] + (i % 3) * 1.3, q[2] + (i / 3) * 1.1, 6.0)
			n += 1
			if at.x < 0.0:
				continue
			var p: Dictionary = g._prop("herd", at.x, at.y, [], false, "deco")
			p.merge({"farm": q[0], "fid": "%s:%d" % [cell, n], "home": p["pos"], "goal": p["pos"], "t": randf_range(0.5, 6.0), "walk": false, "way": Vector2.RIGHT if i % 2 else Vector2.LEFT}, true)
			p["draw"] = func(c, r): _draw(g, c, r["farm"], r) if not gone(g, r) else null


static func gone(g, p: Dictionary) -> bool:
	return p["farm"] == "hen" and took.has(p["fid"]) and g.day_n - int(took[p["fid"]]) < BACK and int(took[p["fid"]]) <= g.day_n


static func _floor(g, p: Vector2) -> bool:
	var t: Vector2i = g.lvl.tile_of(p)
	return g.lvl.is_floor(t.x, t.y) and not g._blocked(p, 8.0) and not g.lvl.in_arik(p)


static func _wild(g, p: Dictionary, dt: float) -> void:
	if gone(g, p):
		return
	var bird: bool = p["farm"] in ["hen", "cock"]
	var h = g.hero
	var d: float = p["pos"].distance_to(h.pos)
	# куры разлетаются от бегущего, к крадущемуся привыкают
	if bird and d < SHY and h.moving and not h.sneaking and p.get("scare", 0.0) <= 0.0:
		var away: Vector2 = h.pos.direction_to(p["pos"])
		for a in [0.0, 0.7, -0.7, 1.3, -1.3]:
			var q: Vector2 = p["pos"] + away.rotated(a) * randf_range(70.0, 120.0)
			if _floor(g, q) and _floor(g, p["pos"].lerp(q, 0.5)) and q.distance_to(p["home"]) < 330.0:
				p["goal"] = q
				p["walk"] = true
				p["scare"] = 0.8
				if randf() < 0.3:
					g._float("Ко-ко-ко!", p["pos"] + Vector2(-34, -46), Color("fff0d0"))
					g._noise(p["pos"], 2.0, true)
				break
	p["scare"] = maxf(0.0, p.get("scare", 0.0) - dt)
	step(g, p, 150.0 if p["scare"] > 0.0 else (40.0 if bird else 28.0), dt, func(b):
		for n in 5:
			var q: Vector2 = b["home"] + Vector2(randf_range(-90, 90), randf_range(-60, 60)) * (1.0 if bird else 0.8)
			if _floor(g, q) and _floor(g, b["pos"].lerp(q, 0.5)):
				return q
		return b["pos"])


# E на улице, когда рядом нет дел важнее
static func near(g) -> Dictionary:
	var h = g.hero
	if h.ride != null or g.wanted or g.houses.on or g.net.swapped or g.foreign or h.carry != null:
		return {}
	var best := {}
	var bd := 58.0
	for p in g.props:
		if p.has("farm") and p["farm"] != "cock" and not gone(g, p):
			var d: float = h.pos.distance_to(p["pos"])
			if d < (46.0 if p["farm"] == "hen" else bd):
				bd = d
				best = p
	if best.is_empty():
		return {}
	var what := "Поймать курицу"
	if best["farm"] == "hen":
		if not room(g):
			return {}
	elif milked(g, best):
		return {"type": "use", "label": "Погладить: " + String(KIND[best["farm"]]["name"]).to_lower(), "obj": {"use": func(gm, _q): gm.Petting.start(gm, {"a": best, "kind": best["farm"], "name": ""}), "pos": best["pos"]}}
	else:
		what = "Подоить чужую " + String(KIND[best["farm"]]["acc"]).replace("корову", "корову")
	return {"type": "use", "label": what, "obj": {"use": func(gm, _q): steal(gm, best), "pos": best["pos"]}}


static func milked(g, p: Dictionary) -> bool:
	return int(took.get(p["fid"], -9)) == g.day_n


static func steal(g, p: Dictionary) -> void:
	var hen: bool = p["farm"] == "hen"
	took[p["fid"]] = g.day_n
	g.Garden.show(g, {}, "reap" if hen else "milk", p["pos"], "")
	if hen:
		add(g, "hen")
		g._float("Курица за пазухой, унесёшь в хлев", g.hero.pos + Vector2(-120, -108), Color("9fe08a"))
		g._sfx("rustle", null, 2.0)
	else:
		_turn(g, p)
		g.pantry.append({"id": "sut", "day": g.day_n})
		g._float("+1 молоко", g.hero.pos + Vector2(-40, -108), Color("9fe08a"))
	g._float(KIND[p["farm"]]["say"], p["pos"] + Vector2(-24, -70), Color("fff0d0"))
	g._noise(p["pos"], (3.5 if hen else 1.5) * g._quiet_k(), true)
	for e in g.enemies:
		if e.dead or e.gone or e.far or e.stun > 0.0 or e.pos.distance_to(g.hero.pos) > 300.0 or absf(angle_difference(e.face, (g.hero.pos - e.pos).angle())) > 1.2 or g._hero_hidden() or not g._los(e.pos, g.hero.pos):
			continue
		g._float("Э, это не твоя скотина! Стража!", e.pos + Vector2(-110, -110), Color("ff6a5a"))
		g._sfx("shout", e.pos, 0.0)
		g._alarm(g.hero.pos, 12.0, e)
		g.ever_chase = true
		break
	g._save()


# ---------- чорвадор ----------

static func _stall(g) -> void:
	var at: Vector2 = g.Works.Fest._free(g, STALL.x, STALL.y, 60.0)
	if at.x < 0.0:
		return
	var p := Places._use(g, "herd_stall", at.x, at.y, [[Vector2(0, -8), 15.0]], "Купить скотину: чорвадор Тоштемир", func(gm, q): shop(gm, q))
	p["draw"] = func(c, q):
		Pix.shadow(c, q["pos"] + Vector2(0, -3), 22.0, 0.45)
		g.streets.person(c, "elder", q["pos"], Vector2.DOWN, g.time, true)
	var i := 0
	for q in [["goat", -62, 8], ["hen", 48, 10], ["hen", 74, -4], ["cow", 96, -52], ["sheep", -84, -40]]:
		var t: Vector2 = at + Vector2(q[1], q[2]) / TS
		var b: Dictionary = g._prop("herd", t.x, t.y, [], false, "deco")
		b["way"] = Vector2(-signf(q[1]), 0.4)
		b["still"] = q[0]
		b["seed"] = i
		b["draw"] = func(c, r): _draw(g, c, r["still"], r)
		i += 1


static func shop(g, _p = null) -> void:
	var say := "Смотри в зубы, не смотри на цену! Корова поит семью, курица кормит утро. Кого берёшь?"
	if byre(g).is_empty():
		say = "Скотина здоровая, да держать тебе её негде. Пусть Уста Рахим поставит хлев у твоей лавки, тогда и приходи."
	Talk.open(g, null, "Чорвадор Тоштемир", "elder", say, goods(g))
	Talk.on["purse"] = func(): return g.Yard.have(g, "coins")


static func goods(g) -> Array:
	var out := []
	for id in KIND:
		var n := own.filter(func(a): return a["kind"] == id).size()
		out.append({"t": "%s: %s%s" % [KIND[id]["name"], KIND[id]["what"], ", есть %d" % n if n > 0 else ""], "sub": "%d" % int(KIND[id]["price"]), "act": func(): return buy(g, id), "off": "нужен хлев" if byre(g).is_empty() else ("хлев полон" if own.size() >= CAP else "")})
	out.append({"t": "Уйти", "act": func(): return ""})
	return out


static func buy(g, id: String):
	if not room(g):
		return "Некуда вести."
	if not g.Yard._pay(g, int(KIND[id]["price"])):
		return "Не хватает монет: беру и из сумки, и из твоего тайника."
	add(g, id)
	g._save()
	return {"line": "По рукам! Сын отведёт %s к тебе в хлев. Корми каждый день." % KIND[id]["acc"], "opts": goods(g), "mood": "glad"}


static func seller(g) -> Vector2:
	for p in g.town.cell_of("bazaar").get("props", []):
		if p["name"] == "herd_stall":
			return p["pos"]
	return g.town.cell_of("bazaar")["start"] * TS


# ---------- вид ----------

static func _draw(g, c: CanvasItem, kind: String, a: Dictionary) -> void:
	var big: float = 9.0 if kind in ["hen", "cock"] else float(KIND[kind]["size"])
	var n := posmod(hash(a.get("fid", str(a.get("seed", 0)))), 7)
	Pix.shadow(c, a["pos"] + Vector2(0, -2), big, 0.4)
	var bird: bool = kind in ["hen", "cock"]
	var calm := "idle" if (int(g.time * 0.32 + n * 0.7)) % 3 == 0 or g.Petting.holds(g, a) else ("peck" if bird else "graze")
	var fast: bool = a.get("scare", 0.0) > 0.0
	var mod := Color.WHITE
	if kind == "hen":
		mod = [Color.WHITE, Color("e0a878"), Color("c8c0c8")][n % 3]
	elif kind == "goat":
		mod = Color(0.75, 0.72, 0.8) if n % 3 == 2 else Color.WHITE
		if n % 3 == 1:
			kind = "goatw"
	Mob.draw(c, kind, "walk" if a.get("walk", false) else calm, int(g.time * ((18.0 if fast else 11.0) if a.get("walk", false) else 5.0)) + n * 2, a["pos"], a.get("way", Vector2.RIGHT), mod)


# звери хлева среди людей: свои предметы, вор проходит и перед ними, и за ними
static func extras(g, lot: Dictionary) -> Array:
	var out := []
	var home := byre(g)
	if home.is_empty() or home[0] != lot or not g.net.yard.mine(g, lot):
		return out
	for i in CAP:
		out.append({"name": "block", "block": home[1], "id": "beast", "pos": g.Yard.foot(g, g.Yard.cell(home[1])) + Vector2(0, 40), "cols": [], "los": false, "kind": "deco", "taken": false, "t": 0.0, "label": "",
			"draw": func(cv, q): _draw_own(g, cv, lot, home[1], i, q)})
	return out


static func _draw_own(g, c: CanvasItem, lot: Dictionary, k: String, i: int, p: Dictionary) -> void:
	if i >= own.size():
		return
	var a := spot(g, lot, k, i)
	a["seed"] = i
	p["pos"] = a["pos"]
	_draw(g, c, own[i]["kind"], a)
	if own[i]["ready"]:      # готово: над спиной молоко, яйцо или клок шерсти
		var up: float = {"hen": 44.0, "goat": 74.0, "sheep": 62.0, "cow": 92.0}[own[i]["kind"]]
		var o: Vector2 = a["pos"] + Vector2(0, -up + sin(g.time * 3.0 + i) * 2.5)
		c.draw_circle(o, 16.0, Color("1a1420", 0.8))
		c.draw_arc(o, 16.0, 0, TAU, 20, Color("ffd36a"), 1.5)
		Pix.spr_center(c, "m_" + String(KIND[own[i]["kind"]]["give"]), o, 3)
	elif int(own[i]["fed"]) < g.day_n and fmod(g.time + i * 0.7, 3.0) < 2.0:
		var o: Vector2 = a["pos"] + Vector2(0, -float(KIND[own[i]["kind"]]["size"]) * 2.0 - 26.0)
		c.draw_circle(o, 9.0, Color("1a1420", 0.75))
		for x in 3:      # просит сена
			c.draw_line(o + Vector2(-3 + x * 3, 5), o + Vector2(-5 + x * 5, -5), Color("e8c45a"), 2.0)
