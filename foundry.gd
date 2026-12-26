extends RefCounted
# Железный двор машинного зала: толчея (пресс дробит руду), чан, вентилятор, плавильная печь и паровая машина. Ход считает gears.gd.
# Вентилятор дует на четыре клетки. Первое на пути решает, какой стала струя: за чаном она моет, за жаровней сушит, за горячей печью плавит.
# Обрабатывается всё, что едет по лентам дальше: лента сама придерживает узелок, пока он не готов. Еда едет на лягане, как и везде.
# Печь ест руду и топливо с ленты или со склада, а жар ей раздувает вал или вентилятор. Машина крутит валы на дровах, угле и воде.
const Ore := preload("res://ore.gd")
const REACH := 4
const TIME := {"wash": 4.0, "dry": 6.0, "melt": 6.0}      # секунд на узелок
const WORD := {"wash": "моет", "dry": "сушит", "melt": "плавит"}
const FULL := 40.0           # воды в чане: кусок руды — единица
const HOLD := 16             # кусков в печи и в толчее
const MELT := 12.0           # секунд на слиток, на угле вдвое быстрее
const GRIND := 8.0
const KEEP := 10             # последние поленья печь и машина не трогают
const BURN := {"wood": 75.0, "coal": 150.0}
const PUSH := {"wood": 16.0, "coal": 24.0}
const WET := 300.0           # на столько хватает полного котла
const DRINK := 30.0          # столько даёт единица воды из чана
const WOOD := Color("9a5c38")
const IRON := Color("6f7a8c")
const COPPER := Color("d07a3c")

static var wind := {}        # клетка ленты -> {how, src, k, ok}: что с ней делает струя
static var blown := {}       # печи, на которые дует вентилятор


static func G():
	return load("res://gears.gd")


static func U():
	return load("res://burrow.gd")


static func fresh() -> void:
	wind = {}
	blown = {}


# ---------- вода ----------

# чан у дальней стены наполняет ручей
static func spring(k: String) -> bool:
	return not U().open(G().cell(k) + Vector2i.UP)


static func water(k: String) -> float:
	return FULL if spring(k) else float(G().of(k).get("water", 0.0))


static func sip(k: String, n: float) -> bool:
	if spring(k):
		return true
	var q: Dictionary = G().of(k)
	if float(q.get("water", 0.0)) < n:
		return false
	q["water"] = float(q["water"]) - n
	return true


# ---------- струя ----------

# что стоит на пути струи: {how, src, cells}
static func stream(k: String) -> Dictionary:
	var gg = G()
	var d: Vector2i = gg.way(k)
	var out := {"how": "", "src": "", "cells": [], "far": 0}
	var c: Vector2i = gg.cell(k)
	for i in REACH:
		c += d
		if not U().open(c):
			break
		out["far"] = i + 1
		var n: String = gg.key(c)
		var b: Array = U().lot["blocks"].get(n, ["", 0])
		var id: String = b[0] if int(b[1]) > 0 else ""
		if id in ["vat", "brazier", "furnace"]:
			if out["how"] != "":
				break
			if id != "brazier" or not U().lot.get("off", {}).has(n):
				out["how"] = {"vat": "wash", "brazier": "dry", "furnace": "melt"}[id]
				out["src"] = n
		elif id == "belt":
			out["cells"].append(n)
		elif id != "" and load("res://blocks.gd").LIST[id].get("solid", false):
			break            # дальше не продувает
	return out


static func ready(how: String, src: String) -> bool:
	match how:
		"wash": return water(src) >= 1.0
		"melt": return float(G().of(src).get("fire", 0.0)) > 0.0
	return how != ""


static func blow() -> void:
	wind = {}
	blown = {}
	var gg = G()
	for n in gg.nets:
		if not n["run"]:
			continue
		for k in n["cells"]:
			if gg.kind(k) != "fan" or gg.of(k).get("off", false):
				continue
			var s := stream(k)
			gg.of(k)["busy"] = s["how"] != ""
			if s["how"] == "melt":
				blown[s["src"]] = maxi(int(blown.get(s["src"], 0)), int(n["speed"]))
			if s["how"] == "":
				continue
			var past := false
			var at: Vector2i = gg.cell(k)
			for c in s["cells"]:      # до чана струя сухая
				past = absi(gg.cell(c).x - at.x) + absi(gg.cell(c).y - at.y) > absi(gg.cell(s["src"]).x - at.x) + absi(gg.cell(s["src"]).y - at.y)
				if past:
					var was := float(wind[c]["k"]) if wind.has(c) and wind[c]["how"] == s["how"] else 0.0      # два вентилятора вдвое быстрее
					wind[c] = {"how": s["how"], "src": s["src"], "k": was + float(n["speed"]), "ok": ready(s["how"], s["src"])}


# во что превратится узелок в такой струе. Пусто — ей он не по зубам
static func turns(how: String, p: Dictionary) -> String:
	var id := String(p["id"])
	var r := id.substr(4) if id.begins_with("mat:") else ""
	match how:
		"wash": return "mat:" + Ore.WASHED[r] if Ore.WASHED.has(r) else ""
		"melt": return "mat:" + Ore.METAL[r] if Ore.METAL.has(r) else ""
		"dry":
			if r in ["wood", "clay"]:
				return "mat:coal" if r == "wood" else "mat:brick"
			return "food:" + load("res://cellar.gd").DRY[id.substr(5)] if id.begins_with("herb:") and load("res://cellar.gd").DRY.has(id.substr(5)) else ""
	return ""


# узелки на ленте в струе. true — передний ещё не готов, лента его держит
static func air(g, k: String, ride: Array, dt: float) -> bool:
	if not wind.has(k):
		return false
	var w: Dictionary = wind[k]
	var hold := false
	for i in range(ride.size() - 1, -1, -1):
		var p: Dictionary = ride[i][0]
		if turns(w["how"], p) == "":
			continue
		w["ok"] = ready(w["how"], w["src"])
		if w["ok"]:
			p["air"] = float(p.get("air", 0.0)) + dt * float(w["k"]) / float(TIME[w["how"]])
			if p["air"] >= 1.0:
				_turn(g, k, w, p)
				if p["list"].is_empty():
					ride.remove_at(i)
					continue
		if turns(w["how"], p) != "" and i == 0 and float(ride[0][1]) >= 0.5:
			hold = true
	return hold


static func _turn(g, k: String, w: Dictionary, p: Dictionary) -> void:
	var to := turns(w["how"], p)
	p.erase("air")
	var n: int = p["list"].size()
	match w["how"]:
		"wash":
			if not sip(w["src"], minf(n, water(w["src"]))):
				return
		"melt":
			var q: Dictionary = G().of(k)
			var r := String(p["id"]).substr(4)
			if int(Ore.NEED[r]) == 2:      # половина слитка ждёт пару
				n += int(q.get("half_" + Ore.METAL[r], 0))
				q["half_" + Ore.METAL[r]] = n % 2
				n /= 2
			var fire: Dictionary = G().of(w["src"])
			fire["fire"] = maxf(0.0, float(fire.get("fire", 0.0)) - n)
			p["fresh"] = true
	var kin := to.get_slice(":", 0)
	p["k"] = "food" if kin == "food" else "pouch"
	p["id"] = to.get_slice(":", 1) if kin == "food" else to
	p["list"] = []
	for i in n:
		p["list"].append({"k": "food", "id": p["id"], "bad": false} if kin == "food" else {})
	if g.mode == "lair" and not G().out:
		g._sfx("quench" if w["how"] == "melt" else ("splash" if w["how"] == "wash" else "rustle"), null, -16.0)


# ---------- что берут печь и толчея ----------

# с ленты: узелок целиком или никак. Не своё — запомнит, чтобы сказать
static func accept(g, n: String, p: Dictionary) -> bool:
	var gg = G()
	var q: Dictionary = gg.of(n)
	var id := String(p["id"])
	var r := id.substr(4) if id.begins_with("mat:") else ""
	if not likes(gg.kind(n), q, r):
		q["no"] = gg.Depot.title(g, p)
		return false
	q.erase("no")
	var many: int = p["list"].size()
	if gg.kind(n) == "furnace" and r in ["wood", "coal"]:
		if float(q.get("fire", 0.0)) > 12.0:
			return false
		q["fire"] = float(q.get("fire", 0.0)) + many * (Ore.PER_COAL if r == "coal" else 1)
		q["coal"] = r == "coal"
		p["list"].clear()
		return true
	if not q.has("hold"):
		q["hold"] = []
	if q["hold"].size() + many > HOLD:
		return false
	for i in many:
		q["hold"].append(r)
	p["list"].clear()
	return true


static func likes(id: String, q: Dictionary, r: String) -> bool:
	if id == "furnace":
		return Ore.METAL.has(r) or r in ["wood", "coal"]
	return Ore.GROUND.has(r) if int(q.get("mode", 0)) == 1 else r == "clay"


# n одинаковых: сперва что привезли, потом со склада
static func _has(g, q: Dictionary, r: String, n: int) -> bool:
	return q.get("hold", []).count(r) + (0 if q.get("shut", false) else g.Yard.have(g, r)) >= n


static func _use(g, q: Dictionary, r: String, n: int) -> void:
	var hold: Array = q.get("hold", [])
	for i in n:
		if r in hold:
			hold.erase(r)
		else:
			g.Yard.spend(g, {r: 1})


# ---------- толчея ----------

static func press(g, k: String, q: Dictionary, dt: float) -> void:
	var gg = G()
	var what := ""
	if int(q.get("mode", 0)) == 1:
		for r in ["ore", "ore_cu"]:
			if what == "" and _has(g, q, r, 2):
				what = r
	elif _has(g, q, "clay", 1):
		what = "clay"
	q["busy"] = what != ""
	if what == "":
		q["t"] = 0.0
		return
	q["t"] = float(q.get("t", 0.0)) + dt
	if q["t"] < span(q):
		return
	q["t"] = 0.0
	_use(g, q, what, 1 if what == "clay" else 2)
	for i in 1 if what == "clay" else 3:
		gg._out(g, k, q, "brick" if what == "clay" else Ore.GROUND[what])


static func span(q: Dictionary) -> float:
	return GRIND if int(q.get("mode", 0)) == 1 else float(G().EVERY["press"])


# ---------- печь ----------

# что плавить дальше: чистая вперёд, у железа и меди поровну прав
static func next(g, q: Dictionary) -> String:
	for r in ["pure", "pure_cu", "grit", "grit_cu", "ore", "ore_cu"]:
		if _has(g, q, r, Ore.NEED[r]):
			return r
	return ""


static func _stoke(g, q: Dictionary) -> void:
	if float(q.get("fire", 0.0)) > 0.0 or q.get("shut", false):
		return
	if g.Yard.have(g, "coal") > 0:
		g.Yard.spend(g, {"coal": 1})
		q["fire"] = float(Ore.PER_COAL)
		q["coal"] = true
	elif g.Yard.have(g, "wood") > KEEP:
		g.Yard.spend(g, {"wood": 1})
		q["fire"] = 1.0
		q["coal"] = false


static func furnace(g, k: String, dt: float) -> void:
	var gg = G()
	var q: Dictionary = gg.of(k)
	gg._empty(g, k, q)
	var pace: int = maxi(gg.net_of(k)["speed"] if gg.runs(k) else 0, int(blown.get(k, 0)))
	var what := next(g, q)
	q["busy"] = false
	if q.get("off", false) or pace == 0 or gg.stuck(q):
		return
	if what != "" or wind.values().any(func(w): return w["src"] == k):
		_stoke(g, q)
	if what == "" or float(q.get("fire", 0.0)) <= 0.0:
		if what == "":
			q["t"] = 0.0
		return
	q["busy"] = true
	q["t"] = float(q.get("t", 0.0)) + dt * pace * (2.0 if q.get("coal", false) else 1.0)
	q["metal"] = int(Ore.METAL[what] == "copper")
	if q["t"] < MELT:
		return
	q["t"] = 0.0
	_use(g, q, what, Ore.NEED[what])
	q["fire"] = maxf(0.0, float(q["fire"]) - 1.0)
	q["pour"] = 1.0
	gg._out(g, k, q, Ore.METAL[what])
	if g.mode == "lair" and not gg.out:
		g._sfx("quench", null, -14.0)


# ---------- паровая машина ----------

static func push(q: Dictionary) -> float:
	return float(PUSH["coal" if q.get("coal", false) else "wood"]) if q.get("busy", false) else 0.0


static func _vats(k: String) -> Array:
	var gg = G()
	return gg.DIRS.map(func(d): return gg.key(gg.cell(k) + d)).filter(func(n): return gg.kind(n) == "vat")


# есть ли на валу кому крутиться: зря не топим
static func wanted(k: String) -> bool:
	return float(G().net_of(k).get("load", 0.0)) > 0.0


static func engine(g, k: String, dt: float) -> void:
	var q: Dictionary = G().of(k)
	if float(q.get("water", 0.0)) < WET - DRINK:      # пьёт из чана рядом
		for n in _vats(k):
			if sip(n, 1.0):
				q["water"] = float(q.get("water", 0.0)) + DRINK
				break
	if q.get("off", false) or not wanted(k):
		q["busy"] = false
		return
	if float(q.get("water", 0.0)) <= 0.0:
		q["busy"] = false
		return
	if float(q.get("fire", 0.0)) <= 0.0:
		if g.Yard.have(g, "coal") > 0:
			g.Yard.spend(g, {"coal": 1})
			q["fire"] = BURN["coal"]
			q["coal"] = true
		elif g.Yard.have(g, "wood") > KEEP:
			g.Yard.spend(g, {"wood": 1})
			q["fire"] = BURN["wood"]
			q["coal"] = false
		else:
			q["busy"] = false
			return
	var was: bool = q.get("busy", false)
	q["busy"] = true
	q["fire"] = float(q["fire"]) - dt
	q["water"] = maxf(0.0, float(q["water"]) - dt)
	if not was and g.mode == "lair" and not G().out:
		g._sfx("fire_hit", null, -10.0)


# у друга в гостях: хозяин шлёт только «работает», ход рисуем сами
static func ghost(dt: float) -> void:
	var gg = G()
	for k in gg.st:
		var q: Dictionary = gg.st[k]
		var id: String = gg.kind(k)
		if not id in ["furnace", "press"] or not q.get("busy", false):
			continue
		q["t"] = float(q.get("t", 0.0)) + dt * int(gg.net_of(k).get("speed", 1)) * (2.0 if q.get("coal", false) and id == "furnace" else 1.0)
		if q["t"] >= (MELT if id == "furnace" else span(q)):
			q["t"] = 0.0
			q["pour"] = 1.0


# ---------- тепло и свет ----------

static func heat(r: Rect2i) -> float:
	var out := 0.0
	for k in U().lot["blocks"]:
		if U().lot["blocks"][k][0] in ["furnace", "engine"] and r.has_point(G().cell(k)) and G().of(k).get("busy", false):
			out += 20.0
	return minf(out, 40.0)


static func lamps() -> Array:
	var out := []
	for k in U().lot["blocks"]:
		if U().lot["blocks"][k][0] in ["furnace", "engine"] and float(G().of(k).get("fire", 0.0)) > 0.0:
			var p: Vector2 = U().foot(G().cell(k))
			out.append(Vector4(p.x, p.y - 26.0, 250.0, 0.85))
	return out


# ---------- под рукой ----------

static func object(g, k: String, id: String, at: Vector2, o: Dictionary) -> void:
	var gg = G()
	var q: Dictionary = gg.of(k)
	var turn := func(key: String):
		q[key] = not q.get(key, false)
		g._sfx("ui_move", null, -6.0)
		g._save()
		return true
	match id:
		"fan":
			var s := stream(k)
			o["verb"] = "повернуть вентилятор"
			if gg.runs(k):
				var way: String = {"": "дует впустую: поставь на пути чан, жаровню или печь, за ними ленту", "wash": "моет руду", "dry": "сушит: дерево в уголь, глину в кирпич, фрукты и рыбу впрок", "melt": "плавит"}[s["how"]]
				if s["how"] != "" and not wind.values().any(func(w): return w["src"] == s["src"]):
					way = "раздувает печь" if s["how"] == "melt" else WORD[s["how"]] + ", но за ним на пути нет ленты"
				elif s["how"] != "" and not ready(s["how"], s["src"]):
					way = "в чане кончилась вода" if s["how"] == "wash" else "в печи нет огня: нужны уголь или дрова"
				o["info"] = way
			o["act"] = func():
				q["dir"] = (int(q.get("dir", 0)) + 1) % 4
				g._sfx("gear", null, -6.0)
				g._save()
				return true
		"vat":
			o["verb"] = "чан" if spring(k) else "налить воды"
			o["info"] = "ручей наполняет сам" if spring(k) else "воды %d из %d. У дальней стены нальётся сам" % [int(water(k)), int(FULL)]
			o["act"] = func():
				if not spring(k) and water(k) < FULL:
					q["water"] = FULL
					g._sfx("splash", null, -2.0)
					g._save()
				return true
		"furnace":
			o["verb"] = "печь: %s" % ("только с ленты" if q.get("shut", false) else "руда со склада и с ленты")
			o["act"] = func(): return turn.call("shut")
			o["alt"] = "разжечь" if q.get("off", false) else "погасить"
			o["alt_act"] = func(): return turn.call("off")
			o["info"] = _furnace_word(g, k, q)
			var tray: Array = q.get("tray", [])
			if not tray.is_empty():
				o["verb"] = "забрать: " + gg.counts(tray)
				o["act"] = func(): return gg.grab(g, k, at)
		"engine":
			var need := float(q.get("water", 0.0)) < WET - DRINK and _vats(k).is_empty()
			o["verb"] = "налить воды в котёл" if need else ("включить машину" if q.get("off", false) else "остановить машину")
			o["act"] = func():
				if need:
					q["water"] = WET
					g._sfx("splash", null, -2.0)
					g._save()
					return true
				return turn.call("off")
			o["info"] = _engine_word(g, k, q)


static func _furnace_word(g, k: String, q: Dictionary) -> String:
	var gg = G()
	if q.get("off", false):
		return "погашена"
	if q.has("no"):
		return "не берёт: %s. Поставь на ленте сортировщик" % q["no"]
	if gg.stuck(q):
		return "полна: забери слитки или поставь рядом ленту и ларь"
	if not gg.runs(k) and not blown.has(k):
		return "нужно дутьё: подведи вал или направь вентилятор"
	if q.get("busy", false):
		return "плавит: %d%%, топлива на %d" % [int(100.0 * float(q.get("t", 0.0)) / MELT), int(q.get("fire", 0.0))]
	if next(g, q) == "":
		return "ждёт руду"
	return "нечем топить: нужен уголь или больше %d поленьев" % KEEP


static func _engine_word(g, k: String, q: Dictionary) -> String:
	var gg = G()
	if q.get("off", false):
		return "остановлена"
	if float(q.get("water", 0.0)) <= 0.0:
		return "нет воды: налей или поставь рядом чан"
	if q.get("busy", false):
		return "даёт %d · огня на %d с, воды на %d с · %s" % [int(push(q)), int(q.get("fire", 0.0)), int(q["water"]), gg.state(g, k)]
	if not wanted(k):
		return "ждёт: подведи вал к механизмам"
	return "нечем топить: нужен уголь или больше %d поленьев" % KEEP


# ---------- рисунки ----------

const F := preload("res://fine.gd")
const StArt := preload("res://stead_art.gd")


static func A():
	return load("res://gears_art.gd")


static func body(id: String) -> Image:
	match id:
		"fan": return _fan_box()
		"vat": return _vat()
		"furnace": return _furnace()
		"engine": return _engine()
	return null


static func icon(id: String) -> Image:
	var i := body(id)
	var add := func(p: Image, x: float, y: float) -> void:
		i.blend_rect(p, Rect2i(Vector2i.ZERO, p.get_size()), Vector2i(int(x - p.get_width() * 0.5), int(y - p.get_height() * 0.5)))
	match id:
		"fan": add.call(vanes(1), 19, 17)
		"engine": add.call(flywheel(1), 50, 40)
	return i


static func _fan_box() -> Image:
	var i := F.blank(38, 38)
	F.box(i, 1, 0, 36, 34, F.INK)
	F.box(i, 2, 1, 34, 32, F.tone(WOOD, 0.02))
	F.box(i, 2, 1, 34, 2, F.tone(WOOD, 0.42))
	F.box(i, 2, 1, 2, 32, F.tone(WOOD, 0.22))
	F.box(i, 34, 1, 2, 32, F.tone(WOOD, -0.3))
	F.ell(i, 18.5, 17, 15, 14.4, F.INK)
	F.ell(i, 18.5, 17, 13.6, 13, Color("2c2430"))
	for q in [[4, 3], [32, 3], [4, 29], [32, 29]]:
		F.box(i, q[0], q[1], 2, 2, F.GOLD)
	for x in [4, 28]:
		F.box(i, x, 34, 6, 4, F.INK)
		F.box(i, x + 1, 34, 4, 3, F.tone(WOOD, -0.2))
	return i


# лопасти: четыре медных лепестка
static func vanes(n: int) -> Image:
	var i := F.blank(27, 27)
	for y in 27:
		for x in 27:
			var d := Vector2(x - 13, y - 13)
			var l := d.length()
			if l > 12.4:
				continue
			var a := fposmod((d.angle() - TAU / 4.0 * n / 8.0 + l * 0.05) / TAU * 4.0, 1.0)
			if l < 3.0:
				i.set_pixel(x, y, F.tone(IRON, 0.4) if l < 1.6 else F.INK)
			elif a < 0.55:
				i.set_pixel(x, y, F.INK if a > 0.49 or l > 11.6 else F.tone(COPPER, 0.42 - a * 1.1))
	return i


static func _vat() -> Image:
	var i := F.blank(38, 32)
	for y in range(6, 30):
		var w := 16.0 + 1.6 * sin((y - 6) / 24.0 * PI)
		for x in range(int(19 - w), int(19 + w)):
			var u := (x - 19) / w
			var c := F.tone(WOOD, 0.24 - absf(u + 0.3) * 0.5 - (0.2 if (x + 40) % 5 == 0 else 0.0))
			if y in [10, 11, 24, 25]:
				c = F.tone(IRON, 0.32 - absf(u + 0.3) * 0.6)
			i.set_pixel(x, y, F.INK if absf(u) > 0.94 or y == 29 else c)
	F.ell(i, 18.5, 6.5, 17, 5.6, F.INK)
	F.ell(i, 18.5, 6.2, 16, 4.8, F.tone(WOOD, 0.36))
	F.ell(i, 18.5, 6.6, 14, 3.8, Color("1f4a5c"))
	return i


# кирпичная шахта: окно, лётка и медный пояс
static func _furnace() -> Image:
	var i := F.blank(44, 66)
	for y in range(4, 62):
		var w := 11.0 + 9.0 * smoothstep(4.0, 34.0, y)
		for x in range(int(22 - w), int(22 + w)):
			var row := y / 4
			var seam := y % 4 == 3 or (x + row % 2 * 4) % 8 == 7
			var u := (x - 22) / w
			var c := Color("4a2c20") if seam else F.tone(Color("a5613c"), 0.24 - (u + 0.6) * 0.26 + (F.h(x / 8, row, 91) - 0.5) * 0.2)
			i.set_pixel(x, y, F.INK if absf(u) > 0.93 else c)
	F.box(i, 9, 1, 26, 5, F.INK)
	F.box(i, 10, 2, 24, 3, F.tone(Color("8a8078"), 0.2))
	F.box(i, 5, 30, 34, 3, F.tone(COPPER, 0.05))
	F.box(i, 5, 30, 34, 1, F.tone(COPPER, 0.5))
	F.ell(i, 22, 21, 6.6, 6.6, F.INK)            # смотровое окно
	F.ell(i, 22, 21, 5.2, 5.2, Color("2a1210"))
	F.box(i, 15, 44, 14, 13, F.INK)              # лётка
	F.box(i, 16, 45, 12, 12, Color("2a1210"))
	F.box(i, 1, 61, 42, 4, F.INK)
	F.box(i, 2, 61, 40, 3, F.tone(Color("8a8078"), -0.05))
	return i


# топка с медным котлом, труба и станина под маховик
static func _engine() -> Image:
	var i := F.blank(68, 62)
	F.box(i, 2, 56, 64, 5, F.INK)
	F.box(i, 3, 57, 62, 3, F.tone(Color("8a8078"), 0.05))
	F.box(i, 6, 0, 8, 22, F.INK)
	F.box(i, 7, 0, 6, 22, F.tone(IRON, -0.15))
	F.box(i, 7, 0, 2, 22, F.tone(IRON, 0.3))
	F.box(i, 5, 0, 10, 3, F.tone(IRON, 0.1))
	F.box(i, 3, 36, 34, 21, F.INK)               # топка
	for y in range(37, 56):
		for x in range(4, 36):
			var row := y / 4
			i.set_pixel(x, y, Color("4a2c20") if y % 4 == 3 or (x + row % 2 * 4) % 8 == 7 else F.tone(Color("a5613c"), 0.2 - x * 0.01))
	F.box(i, 13, 43, 14, 13, F.INK)
	F.box(i, 14, 44, 12, 12, Color("2a1210"))
	for y in range(16, 38):                      # котёл
		for x in range(2, 38):
			var d := (y - 27.0) / 11.0
			var e := absf(x - 20) / 18.0
			if absf(d) > sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, e - 0.7) / 0.3, 2))):
				continue
			var c := F.tone(COPPER, 0.4 - (d + 1.0) * 0.36 - (0.18 if x % 11 == 5 else 0.0))
			i.set_pixel(x, y, F.INK if absf(d) > 0.93 or e > 0.97 else c)
	for x in range(6, 36, 6):
		F.px(i, x, 20, F.tone(COPPER, 0.7))
	F.box(i, 36, 20, 10, 9, F.INK)               # цилиндр
	F.box(i, 37, 21, 9, 7, F.tone(IRON, 0.1))
	F.box(i, 37, 21, 9, 2, F.tone(IRON, 0.5))
	F.box(i, 46, 40, 8, 17, F.INK)
	F.box(i, 47, 41, 6, 16, F.tone(IRON, -0.15))
	return i


static func flywheel(n: int) -> Image:
	var i := F.blank(36, 36)
	var a := TAU / 5.0 * n / 8.0
	for y in 36:
		for x in 36:
			var d := Vector2(x - 17.5, y - 17.5)
			var l := d.length()
			var spoke := absf(fposmod((d.angle() - a) / TAU * 5.0, 1.0) - 0.5) < 1.7 / maxf(l, 1.0)
			if l > 17.2 or l < 13.0 and l > 3.8 and not spoke:
				continue
			i.set_pixel(x, y, F.INK if l > 16.2 or absf(l - 13.0) < 0.6 else F.tone(IRON, 0.34 - (x + y) * 0.014))
	F.ell(i, 17.5, 17.5, 3, 3, F.GOLD)
	return i


# ---------- кадр ----------

static func stand(g, c: CanvasItem, k: String, at: Vector2, id: String, n: int) -> void:
	var gg = G()
	var art = A()
	var q: Dictionary = gg.of(k)
	var t: float = g.time
	var b: Texture2D = art.tex("body_" + id, func(): return body(id))
	match id:
		"fan": _draw_fan(g, c, k, at, b, n)
		"vat":
			art.put(c, b, at)
			var u := water(k) / FULL
			if u > 0.0:
				var y := at.y - 39.0 + 3.0 * (1.0 - u)
				c.draw_set_transform(Vector2(at.x - 0.5, y), 0.0, Vector2(1.0, 0.27))
				c.draw_circle(Vector2.ZERO, 20.0 - 2.0 * (1.0 - u), Color("3f9ab4"))
				c.draw_arc(Vector2.ZERO, 7.0 + 11.0 * fposmod(t * 0.4 + hash(k) % 5 * 0.2, 1.0), 0.0, TAU, 20, Color(0.85, 0.97, 1.0, 0.5 * (1.0 - fposmod(t * 0.4 + hash(k) % 5 * 0.2, 1.0))), 2.0)
				c.draw_set_transform(Vector2.ZERO)
			if spring(k):      # струйка из стены
				for x in 4:
					var w := fposmod(t * 2.2 + x * 0.25, 1.0)
					c.draw_rect(Rect2((at + Vector2(-10 + x % 2 * 3, -72 + w * 32)).round(), Vector2(2.5, 8)), Color(0.75, 0.94, 1.0, 0.85))
		"furnace": _draw_furnace(g, c, k, at, b, q)
		"engine": _draw_engine(g, c, k, at, b, q)


static func _draw_fan(g, c: CanvasItem, k: String, at: Vector2, b: Texture2D, n: int) -> void:
	var gg = G()
	var art = A()
	var run: bool = gg.runs(k)
	var t: float = g.time
	var v := Vector2(gg.way(k))
	art.put(c, b, at)
	var mid := at + Vector2(0, -31.5)
	art.mid(c, art.tex("vanes%d" % n, func(): return vanes(n)), mid)
	# стрелка: куда дует
	var tip := mid + v * 27.0
	c.draw_colored_polygon(PackedVector2Array([tip + v * 7.0, tip + v.orthogonal() * 6.0 - v * 2.0, tip - v.orthogonal() * 6.0 - v * 2.0]), Color("241a2b"))
	c.draw_colored_polygon(PackedVector2Array([tip + v * 4.5, tip + v.orthogonal() * 3.5 - v, tip - v.orthogonal() * 3.5 - v]), Color("ffd86a"))
	if not run:
		return
	var s := stream(k)
	var far: float = float(s["far"]) * 48.0
	var turn := 1e6
	if s["how"] != "":
		turn = (Vector2(gg.cell(s["src"]) - gg.cell(k))).length() * 48.0
	var o := at + Vector2(0, -24)
	for x in 20:
		var u := fposmod(t * 0.9 + x * 0.05, 1.0)
		var d := 22.0 + u * maxf(0.0, far - 4.0)
		var p := o + v * d + v.orthogonal() * (sin(x * 2.3 + u * 5.0) * 13.0)
		var a := sin(u * PI)
		if d < turn + 12.0 or s["how"] == "":
			var l := v * 11.0
			c.draw_line(p, p + l, Color(0.92, 0.96, 1.0, 0.6 * a), 2.5)
		elif s["how"] == "wash":
			c.draw_rect(Rect2(p.round() - Vector2(3, 3), Vector2(6, 6)), Color(0.45, 0.82, 1.0, a))
			c.draw_rect(Rect2(p.round() - Vector2(3, 3), Vector2(3, 3)), Color(0.95, 1.0, 1.0, a))
		elif s["how"] == "dry":
			c.draw_line(p, p + v * 9.0, Color(1.0, 0.72, 0.36, 0.55 * a), 3.0)
		else:
			c.draw_rect(Rect2(p.round() - Vector2(2, 2), Vector2(5, 3)), Color(1.0, 0.55 + 0.35 * fposmod(x * 0.37, 1.0), 0.2, 0.95 * a))
			c.draw_circle(p, 7.0, Color(1.0, 0.5, 0.15, 0.14 * a))


static func _draw_furnace(g, c: CanvasItem, _k: String, at: Vector2, b: Texture2D, q: Dictionary) -> void:
	var art = A()
	var t: float = g.time
	art.put(c, b, at)
	var hot: bool = float(q.get("fire", 0.0)) > 0.0 and not q.get("off", false)
	var on: bool = q.get("busy", false)
	var u := clampf(float(q.get("t", 0.0)) / MELT, 0.0, 1.0)
	q["pour"] = maxf(0.0, float(q.get("pour", 0.0)) - 0.012) if q.has("pour") else 0.0
	var metal := Color("ffb060") if int(q.get("metal", 0)) == 1 else Color("ffe08a")
	if hot:
		c.draw_circle(at + Vector2(0, -67), 8.0, Color("ff7a28") if not on else metal)
		if on:      # расплав поднимается в окне
			for y in 6:
				if y / 6.0 < u + 0.1:
					c.draw_rect(Rect2(at + Vector2(-7 + absf(y - 2.5) * 0.8, -61 - y * 2.4), Vector2(14 - absf(y - 2.5) * 1.6, 2.6)), Color("fff6cc"))
		c.draw_circle(at + Vector2(0, -67), 20.0 + 2.0 * sin(t * 8.0), Color(1.0, 0.6, 0.2, 0.16))
		StArt.flame(c, at + Vector2(0, -95), t, 0.5 if on else 0.25)
		for x in 6:
			var w := fposmod(t * 0.45 + x * 0.166, 1.0)
			c.draw_circle(at + Vector2(sin(w * 5.0 + x) * 8.0, -104 - w * 46.0), 4.0 + 9.0 * w, Color(0.5, 0.46, 0.5, 0.36 * (1.0 - w)))
	# форма под лёткой: полная после каждого слитка
	var m := at + Vector2(0, -3)
	c.draw_rect(Rect2(m + Vector2(-15, -6), Vector2(30, 10)), Color("241a2b"))
	c.draw_rect(Rect2(m + Vector2(-13, -5), Vector2(26, 8)), Color("7d7470"))
	c.draw_rect(Rect2(m + Vector2(-10, -3), Vector2(20, 5)), Color("38303c"))
	var pour: float = q["pour"]
	if pour > 0.35:
		c.draw_rect(Rect2(at + Vector2(-2.5, -26), Vector2(5, 24)), Color("fff0b0"))
		c.draw_rect(Rect2(at + Vector2(-5, -26), Vector2(10, 24)), Color(1.0, 0.6, 0.2, 0.4))
		for x in 7:
			var w := fposmod(t * 2.6 + x * 0.143, 1.0)
			c.draw_rect(Rect2((m + Vector2(sin(x * 2.4) * 24.0 * w, -20.0 * w + 34.0 * w * w)).round(), Vector2(3, 3)), Color(1.0, 0.8, 0.35, 1.0 - w))
	if pour > 0.0:
		var fill := clampf((1.0 - pour) / 0.6, 0.0, 1.0)
		var cold := Color("d07a3c") if int(q.get("metal", 0)) == 1 else Color("9fb0c6")
		c.draw_rect(Rect2(m + Vector2(-9, 1.0 - 4.0 * fill), Vector2(18, 4.0 * fill)), metal.lerp(cold, smoothstep(0.35, 0.0, pour)))
	art._tray(c, q, at + Vector2(0, 6))


static func _draw_engine(g, c: CanvasItem, k: String, at: Vector2, b: Texture2D, q: Dictionary) -> void:
	var art = A()
	var t: float = g.time
	var on: bool = q.get("busy", false)
	var speed: int = G().net_of(k).get("speed", 1)
	art.put(c, b, at)
	var base := at + Vector2(-51, -93)      # левый верх картинки
	var hub := base + Vector2(50, 40) * 1.5
	var n := int(t * 10.0 * speed) % 8 if on else 0
	var turn := t * 10.0 * speed / 8.0 * TAU / 5.0 if on else 0.6
	art.mid(c, art.tex("fly%d" % n, func(): return flywheel(n)), hub)
	# шатун от поршня к пальцу маховика
	var pin := hub + Vector2.from_angle(turn) * 13.0
	var rod := base + Vector2(46.0 * 1.5 + 5.0 + 5.0 * cos(turn), 24.5 * 1.5)
	c.draw_line(base + Vector2(45, 24.5) * 1.5, rod, Color("c0cad8"), 4.0)
	c.draw_line(rod, pin, Color("241a2b"), 6.0)
	c.draw_line(rod, pin, Color("aab6c6"), 3.0)
	c.draw_circle(pin, 4.0, Color("241a2b"))
	c.draw_circle(pin, 2.5, Color("efbe75"))
	if float(q.get("fire", 0.0)) > 0.0 and not q.get("off", false):
		StArt.flame(c, base + Vector2(20, 55) * 1.5, t, 0.7 if on else 0.3)
	if on:
		for x in 7:      # пар из трубы клубами в такт
			var w := fposmod(t * 0.6 + x * 0.143, 1.0)
			c.draw_circle(base + Vector2(15 + sin(w * 4.0 + x) * 8.0, -2.0 - w * 56.0), 5.0 + 12.0 * w, Color(0.95, 0.95, 1.0, 0.45 * (1.0 - w)))
		if sin(turn) > 0.6:
			StArt.steam(c, base + Vector2(43, 19) * 1.5, t * 2.0, 0.7)
	# две шкалы: огонь и вода
	for x in 2:
		var u := clampf(float(q.get("fire", 0.0)) / BURN["coal" if q.get("coal", false) else "wood"], 0.0, 1.0) if x == 0 else clampf(float(q.get("water", 0.0)) / WET, 0.0, 1.0)
		var o := base + Vector2(10 + x * 21, 32)
		c.draw_circle(o + Vector2(8, 8), 9.0, Color("241a2b"))
		c.draw_circle(o + Vector2(8, 8), 7.5, Color("fff4d8"))
		c.draw_arc(o + Vector2(8, 8), 5.5, PI * 0.8, PI * 2.2, 12, Color("e0602c") if x == 0 else Color("3f9ab4"), 2.5)
		c.draw_line(o + Vector2(8, 8), o + Vector2(8, 8) + Vector2.from_angle(lerpf(PI * 0.8, PI * 2.2, u)) * 6.0, Color("241a2b"), 2.0)
