extends RefCounted
# Плавка руками. Горн: меха раздувают жар (E или щелчок), руда краснеет, желтеет и оседает расплавом, пока стрелка в светлой полосе.
# Потом тигель наклоняется сам: струя, искры и слитки в форме. Тем же горном плавят чужое оружие и пережигают дерево в уголь.
# Лоток: качаешь, муть уходит, остаётся чистая руда. Материал уходит только с готовым: отошёл или перегрел — ничего не пропало.
const Ore := preload("res://ore.gd")
const StArt := preload("res://stead_art.gd")
const Pix := preload("res://pix.gd")
const PUFF := 0.13           # жару с одного качка
const COOL := 0.17           # столько остывает в секунду
const HOT := Vector2(0.66, 0.92)       # полоса для металла
const SLOW := Vector2(0.34, 0.60)      # уголь томят, а не жгут
const MELT := 2.6            # секунд в полосе, на угле вдвое меньше. Большая плавка дольше, но не больше чем вдвое (longer)
const POUR := 2.2
const SHOWN := 6             # столько слитков в форме видно, остальные льются туда же
const WASH := 3.6
const FROM := {"pure": "чистой руды", "grit": "дроблёной", "ore": "сырой руды"}

static var job := {}         # {how: melt|gun|char|wash, what, n, fuel, metal, heat, k, puff, pour, at, side}


static func on() -> bool:
	return not job.is_empty()


static func have(g, r: String) -> int:
	return g.Yard.have(g, r)


# чем топить: уголь, если есть
static func fuel(g) -> String:
	return "coal" if have(g, "coal") > 0 else "wood"


# столько слитков выйдет из ore кусков руды и wood кусков топлива
static func yields(what: String, ore: int, f: String, wood: int) -> int:
	return mini(ore / int(Ore.NEED[what]), wood * (Ore.PER_COAL if f == "coal" else 1))


# на сколько слитков хватит всего, что есть
static func batch(g, what: String) -> int:
	var f := fuel(g)
	return yields(what, have(g, what), f, have(g, f))


static func longer(n: int) -> float:
	return 1.0 + clampf((n - 5) * 0.02, 0.0, 1.0)


# ---------- книга горна (bench.gd) ----------

static func recipes(g) -> Array:
	var out := []
	var f := fuel(g)
	for r: String in ["pure", "grit", "ore", "pure_cu", "grit_cu", "ore_cu"]:
		if have(g, r) <= 0 and r != "ore":
			continue
		var plan := ["", "", "", "", r, "", "", f, ""]
		if int(Ore.NEED[r]) > 1:
			plan[1] = r
		var n := batch(g, r)
		var left: String = "Клади сколько хочешь" if n <= 1 else "Всего хватит на %d" % n
		var tip: String = {1: "Чистая: кусок на слиток", 2: "Нужно два куска на слиток. Промой в лотке, хватит одного"}[int(Ore.NEED[r])]
		out.append({"key": "melt:" + r, "name": ("Медь из " if Ore.METAL[r] == "copper" else "Железо из ") + FROM[r.get_slice("_", 0)], "short": "Медь" if Ore.METAL[r] == "copper" else "Железо", "plan": plan, "n": 1, "tip": "%s. %s" % [tip, left], "icon": Ore.METAL[r], "smelt": r, "loose": true})
	out.append({"key": "coal", "name": "Древесный уголь", "plan": ["", "", "", "", "wood", "", "", "wood", ""], "n": 2, "tip": "Один уголь плавит три слитка, и вдвое быстрее, чем полено", "icon": "coal", "smelt": "wood", "loose": true})
	return out.filter(func(r): return have(g, r["smelt"]) > 0) + out.filter(func(r): return have(g, r["smelt"]) <= 0)


# ---------- начать ----------

# n — сколько слитков, f — на чём; без них плавит всё, что есть
static func start(g, what: String, at: Vector2, n := -1, f := "") -> bool:
	if f == "" or have(g, f) <= 0:
		f = fuel(g)
	var most := yields(what, have(g, what), f, have(g, f)) if what != "wood" else have(g, "wood") / 2 * 2
	n = most if n < 0 else mini(n, most)
	if n <= 0:
		return false
	_begin(g, {"how": "char" if what == "wood" else "melt", "what": what, "n": n, "fuel": "wood" if what == "wood" else f, "metal": Ore.METAL.get(what, "coal")}, at)
	return true


# чужое оружие, хоть всё разом: топить нечем не надо, горн и так горит
static func gun(g, which: Array, at: Vector2) -> bool:
	_begin(g, {"how": "gun", "what": "", "which": which, "n": which.size(), "fuel": "", "metal": "iron"}, at)
	return true


static func _begin(g, d: Dictionary, at: Vector2) -> void:
	job = d.merged({"heat": 0.25, "k": 0.0, "puff": 0.0, "pour": -1.0, "at": at, "low": 0.0})
	g._sfx("fire_hit", null, -10.0)


static func band() -> Vector2:
	return SLOW if job.get("how", "") == "char" else HOT


# ---------- ход ----------

static func update(g, dt: float) -> void:
	if g.inp["move"].length() > 0.1 and float(job.get("pour", -1.0)) < 0.0:
		job = {}            # отошёл: всё цело
		return
	if job["how"] == "wash":
		_wash(g, dt)
		return
	if float(job["pour"]) >= 0.0:
		var was: float = job["pour"]
		job["pour"] = was + dt / POUR
		var n := shown()
		for i in n:      # слиток за слитком
			var m := 0.22 + 0.6 * (i + 1) / float(n)
			if was < m and job["pour"] >= m:
				g._sfx("quench", null, -8.0)
		if job["pour"] >= 1.0:
			_done(g)
		return
	job["puff"] = maxf(0.0, float(job["puff"]) - dt * 3.2)
	job["heat"] = maxf(0.0, float(job["heat"]) - COOL * dt)
	if g.inp["interact"] or g.inp.get("left_click", false):
		job["puff"] = 1.0
		job["heat"] = float(job["heat"]) + PUFF
		g._sfx("fire_hit", null, -14.0)
	var b := band()
	if job["heat"] > 1.0:
		job["heat"] = b.x - 0.1
		job["k"] = maxf(0.0, float(job["k"]) - 0.35)
		job["low"] = 1.0
		g._sfx("scrape", null, -2.0)
		g.den.pop("Перегрел! Качай реже", job["at"] + Vector2(0, -150))
	job["low"] = maxf(0.0, float(job["low"]) - dt)
	if job["heat"] >= b.x and job["heat"] <= b.y:
		job["k"] = float(job["k"]) + dt / (MELT * longer(job["n"]) * (0.5 if job["fuel"] == "coal" else 1.0))
		if job["k"] >= 1.0:
			if job["how"] == "char":      # уголь лить некуда
				_done(g)
				return
			job["pour"] = 0.0
			g._sfx("gear", null, -8.0)


# долить сразу (проверки)
static func finish(g) -> bool:
	if not on():
		return false
	_done(g)
	return true


static func _done(g) -> void:
	var d := job
	job = {}
	var at: Vector2 = d["at"] + Vector2(0, -130)
	match d["how"]:
		"gun":
			var was: int = g.smithy.iron
			var all: Array = d["which"].duplicate()
			all.sort()
			all.reverse()          # с конца: номера остальных не сдвинутся
			for i in all:
				g.smithy.melt(g, i)
			if g.smithy.iron > was:
				g.den.pop("+%d железо" % (g.smithy.iron - was), at)
			return
		"char":
			var w: int = mini(d["n"], have(g, "wood"))
			g.Yard.spend(g, {"wood": w})
			_gain(g, "coal", w)
			g.den.pop("+%d уголь" % w, at)
		_:
			var n: int = mini(d["n"], have(g, d["what"]) / int(Ore.NEED[d["what"]]))
			g.Yard.spend(g, {d["what"]: n * int(Ore.NEED[d["what"]])})
			g.Yard.spend(g, {d["fuel"]: mini(have(g, d["fuel"]), Ore.fuel(d["fuel"], n))})
			_gain(g, d["metal"], n)
			g.den.pop("+%d %s" % [n, g.Yard.B.RES[d["metal"]]], at)
			told["melt"] = true
	g._sfx("good", null, -4.0)
	g._save()


static func _gain(g, r: String, n: int) -> void:
	if g.mode == "lair":
		g.Yard.gain(g, r, n)
	else:
		g.Pouch.pick(g, r, n)


# ---------- лоток ----------

static func next(g) -> String:
	for r in ["grit", "ore", "grit_cu", "ore_cu"]:
		if have(g, r) > 0:
			return r
	return ""


static func pan(g, at: Vector2) -> Dictionary:
	var r := next(g)
	var info: String = "%s: %d. Мытой хватит кусок на слиток" % [String(g.Yard.B.RES[r]).left(1).to_upper() + String(g.Yard.B.RES[r]).substr(1), have(g, r)] if r != "" else "нет руды: бей жилы в подземелье"
	return {"kind": "lotok", "pos": at, "r": 72.0, "verb": "мыть руду", "info": info, "keep": true, "fail": "", "act": func():
		if r == "":
			g._lair_say(Ore.where("ore") + ".")
			return true
		return wash(g, at)}


static func wash(g, at: Vector2) -> bool:
	var r := next(g)
	if r == "":
		return false
	job = {"how": "wash", "what": r, "n": have(g, r), "k": 0.0, "at": at, "pour": -1.0, "puff": 0.0, "heat": 0.0}
	g._sfx("splash", null, -8.0)
	return true


static func _wash(g, dt: float) -> void:
	var was: float = job["k"]
	job["k"] = was + dt / (WASH * longer(job["n"]))
	if int(was * 4.0) != int(float(job["k"]) * 4.0):
		g._sfx("splash", null, -12.0)
	if job["k"] < 1.0:
		return
	var d := job
	job = {}
	var n: int = mini(d["n"], have(g, d["what"]))
	g.Yard.spend(g, {d["what"]: n})
	_gain(g, Ore.WASHED[d["what"]], n)
	g._sfx("good", null, -6.0)
	g.den.pop("+%d %s" % [n, g.Yard.B.RES[Ore.WASHED[d["what"]]]], d["at"] + Vector2(0, -100))
	g._save()


# ---------- подсказки ----------

static var told := {}        # что уже сказал


# первая руда на плечах: что с ней делать
static func hint(g, r: String) -> void:
	if told.get("ore", false) or not Ore.is_ore(r):
		return
	told["ore"] = true
	g._say("Это руда, а не железо. Неси домой, в горн: два куска и полено дадут слиток. Промоешь в лотке, хватит одного куска.", 7.0)


static func data() -> Dictionary:
	return told


static func restore(d) -> void:
	job = {}
	told = {}
	if d is Dictionary:
		for k in ["ore", "melt"]:
			if d.get(k, false) is bool and d.get(k, false):
				told[k] = true


# ---------- рисование ----------

# цвет металла по жару: тёмный, вишнёвый, оранжевый, жёлтый, белый
static func glow(k: float) -> Color:
	var stops := [Color("4a3a3c"), Color("8a2a20"), Color("e0521c"), Color("ffa030"), Color("ffe88a"), Color("fffbe6")]
	var u := clampf(k, 0.0, 0.999) * (stops.size() - 1)
	return stops[int(u)].lerp(stops[int(u) + 1], u - int(u))


# поза вора: качает меха или лоток
static func pose(g) -> Array:
	if job["how"] == "wash":
		return ["dig", [0, 1, 2, 1][int(g.time * 5.0) % 4]]
	if float(job["pour"]) >= 0.0:
		return ["hip", 5]
	return ["chop", int(lerpf(1.0, 4.0, float(job["puff"])))]


# что в руке: рычаг мехов или клещи
static func tool(g, c: CanvasItem, hand: Vector2) -> void:
	var at: Vector2 = job["at"]
	if job["how"] == "wash":
		return
	if float(job["pour"]) >= 0.0:      # клещи держат тигель
		var p := _cup()
		for q in [[Color("241a2b"), 5.0], [Color("7a8496"), 2.5]]:
			c.draw_line(hand, p + Vector2(0, -4), q[0], q[1])
			c.draw_line(hand + Vector2(0, 5), p + Vector2(0, 6), q[0], q[1])
		return
	var s := signf(hand.x - at.x)
	var root := at + Vector2(s * 25.0, -8)
	c.draw_line(root, hand, Color("241a2b"), 6.0)
	c.draw_line(root, hand, Color("a8663c"), 3.0)


static func _cup() -> Vector2:
	var u := clampf(float(job["pour"]) / 0.18, 0.0, 1.0)
	return job["at"] + Vector2(0, -44).lerp(Vector2(34.0 * _side(), -50), smoothstep(0.0, 1.0, u))


# форма стоит с той стороны, где вора нет
static func _side() -> float:
	return float(job.get("side", 1.0))


static func draw(g, c: CanvasItem) -> void:
	if job["how"] == "wash":
		_draw_pan(g, c)
		return
	var at: Vector2 = job["at"] + Vector2(0, 14)
	var me: Vector2 = g.den.pos if g.mode == "lair" else g.hero.pos
	job["side"] = -1.0 if me.x > at.x else 1.0
	var s := _side()
	var heat: float = job["heat"]
	var t: float = g.time
	var pour: float = job["pour"]
	# пламя выше с каждым качком
	StArt.flame(c, at + Vector2(0, -34), t, 0.7 + heat * 0.9 + float(job["puff"]) * 0.35)
	c.draw_circle(at + Vector2(0, -44), 30.0 + 34.0 * heat, Color(1.0, 0.55, 0.2, 0.10 + 0.10 * heat))
	# меха со стороны вора дышат
	var b0 := at + Vector2(-s * 25.0, -14)
	var puff := 15.0 - 10.0 * float(job["puff"])
	c.draw_colored_polygon(PackedVector2Array([b0 + Vector2(s * 9, 0), b0 + Vector2(-s * 13, -puff - 2), b0 + Vector2(-s * 15, 6)]), Color("241a2b"))
	c.draw_colored_polygon(PackedVector2Array([b0 + Vector2(s * 6, 0), b0 + Vector2(-s * 11, -puff), b0 + Vector2(-s * 12, 3)]), Color("a8583a"))
	for y in 2:
		c.draw_line(b0 + Vector2(-s * (3 + y * 5), -puff * (0.35 + y * 0.35)), b0 + Vector2(-s * (3 + y * 5), 2), Color("5e2c20"), 2.0)
	if job["how"] == "char":
		_draw_logs(c, at, t)
	else:
		_draw_melt(c, at, t)


# тигель: руда оседает, расплав поднимается
static func _draw_melt(c: CanvasItem, at: Vector2, t: float) -> void:
	var pour: float = job["pour"]
	var k: float = clampf(job["k"], 0.0, 1.0)
	var s := _side()
	var col := glow(maxf(0.15, float(job["heat"])) if pour < 0.0 else 0.95)
	if job["metal"] == "copper":
		col = col.lerp(Color("ff8a3c"), 0.25)
	var tilt := 0.0
	var cup := _cup() + Vector2(0, 14)
	if pour >= 0.0:
		_mould(c, at, t)
		tilt = s * 1.15 * smoothstep(0.14, 0.3, pour) * (1.0 - smoothstep(0.86, 1.0, pour))
	c.draw_set_transform(cup, tilt, Vector2.ONE)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-15, -14), Vector2(15, -14), Vector2(11, 8), Vector2(-11, 8)]), Color("241a2b"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-13, -12), Vector2(13, -12), Vector2(9, 6), Vector2(-9, 6)]), Color("8a5a44").lerp(col, 0.25))
	c.draw_rect(Rect2(-13, -12, 26, 3), Color("c08a68").lerp(col, 0.3))
	if pour < 0.0:
		if job["how"] == "gun":      # клинок торчит и оседает
			c.draw_rect(Rect2(-3, -40 + 26 * k, 6, 28 - 24 * k), Color("241a2b"))
			c.draw_rect(Rect2(-2, -39 + 26 * k, 4, 26 - 24 * k), glow(float(job["heat"]) * 0.9).lerp(Color("aab6c6"), 0.35 * (1.0 - float(job["heat"]))))
		else:
			for i in mini(6, int(job["n"]) + 1):
				var r := 5.0 * (1.0 - k * 0.8)
				var p := Vector2(-9 + (i % 3) * 9, -14 - (i / 3) * 6 * (1.0 - k) + 5.0 * k)
				c.draw_circle(p, r + 1.0, Color("241a2b"))
				c.draw_circle(p, r, glow(float(job["heat"]) * 0.85).lerp(Color("7a5a50"), 0.25 * (1.0 - k)))
		if k > 0.02:
			c.draw_rect(Rect2(-12, -11 + 4.0 * (1.0 - k), 24, 3 + 3.0 * k), col)
			for i in 2:      # пузыри
				var u := fposmod(t * 1.7 + i * 0.5, 1.0)
				c.draw_circle(Vector2(-6 + i * 11, -10 - 2.0 * u), 2.4 * (1.0 - u), Color("fff6cc"))
	else:
		c.draw_rect(Rect2(-12, -11, 24, 4), col)
	c.draw_set_transform(Vector2.ZERO)
	if pour > 0.24 and pour < 0.84:      # струя и искры
		var lip := cup + Vector2(s * 13, -2).rotated(tilt * 0.4) + Vector2(s * 5, 4)
		var to := _slot(at, clampi(int((pour - 0.22) / 0.6 * shown()), 0, shown() - 1))
		c.draw_polyline(PackedVector2Array([lip, lip.lerp(to, 0.4) + Vector2(s * 3, -5), to]), Color(1.0, 0.6, 0.2, 0.45), 9.0)
		c.draw_polyline(PackedVector2Array([lip, lip.lerp(to, 0.4) + Vector2(s * 3, -5), to]), Color("ffe9a0"), 4.0)
		for i in 9:
			var u := fposmod(t * 2.7 + i * 0.111, 1.0)
			var v := Vector2(sin(i * 2.4) * 22.0 * u, -26.0 * u + 44.0 * u * u)
			c.draw_rect(Rect2((to + v).round(), Vector2(3, 3)), Color(1.0, 0.85 - 0.4 * u, 0.35, 1.0 - u))


static func shown() -> int:
	return clampi(int(job["n"]), 1, SHOWN)


static func _slot(at: Vector2, i: int) -> Vector2:
	return at + Vector2(_side() * (42.0 + (i % 3) * 15.0), 3.0 + (i / 3) * 11.0)


# каменная форма: гнёзда наполняются и темнеют
static func _mould(c: CanvasItem, at: Vector2, _t: float) -> void:
	var n := shown()
	var a := _slot(at, 0)
	var b := _slot(at, mini(n - 1, 2)) + Vector2(0, 11 if n > 3 else 0)
	var box := Rect2(minf(a.x, b.x) - 10, a.y - 8, absf(a.x - b.x) + 20, b.y - a.y + 16)
	c.draw_rect(box.grow(2), Color("241a2b"))
	c.draw_rect(box, Color("7d7470"))
	c.draw_rect(Rect2(box.position, Vector2(box.size.x, 2)), Color("a8a09a"))
	for i in n:
		var p := _slot(at, i)
		c.draw_rect(Rect2(p - Vector2(6, 4), Vector2(12, 8)), Color("38303c"))
		var born := 0.22 + 0.6 * i / float(n)
		var u := clampf((float(job["pour"]) - born) / (0.6 / n), 0.0, 1.0)
		if u > 0.0:
			var cold := clampf((float(job["pour"]) - born - 0.6 / n) / 0.3, 0.0, 1.0)
			var metal := Color("9fb0c6") if job["metal"] == "iron" else Color("d07a3c")
			var col := glow(1.0 - 0.45 * cold).lerp(metal, smoothstep(0.35, 1.0, cold))
			c.draw_rect(Rect2(p + Vector2(-5, 3.0 - 6.0 * u), Vector2(10, 6.0 * u)), col)
			if cold > 0.4:
				c.draw_rect(Rect2(p + Vector2(-5, -3), Vector2(10, 1.5)), metal.lightened(0.45))


# поленья чернеют под дёрном, дымок
static func _draw_logs(c: CanvasItem, at: Vector2, t: float) -> void:
	var k: float = clampf(job["k"], 0.0, 1.0) if float(job["pour"]) < 0.0 else 1.0
	for i in 5:
		var p := at + Vector2(-16 + (i % 3) * 13 + (i / 3) * 6, -42 - (i / 3) * 8)
		var col := Color("a8703e").lerp(Color("2c2832"), clampf(k * 1.4 - i * 0.08, 0.0, 1.0))
		c.draw_rect(Rect2(p - Vector2(1, 1), Vector2(15, 9)), Color("241a2b"))
		c.draw_rect(Rect2(p, Vector2(13, 7)), col)
		c.draw_rect(Rect2(p, Vector2(13, 2)), col.lightened(0.25))
		if fposmod(t * 1.3 + i * 0.3, 1.0) < 0.5 and float(job["heat"]) > 0.3:
			c.draw_rect(Rect2(p + Vector2(4 + i % 3, 4), Vector2(3, 2)), Color("ff8a30"))
	for i in 5:
		var u := fposmod(t * 0.4 + i * 0.2, 1.0)
		c.draw_circle(at + Vector2(sin(u * 5.0 + i) * 9.0, -56 - u * 50.0), 5.0 + 8.0 * u, Color(0.4, 0.36, 0.4, 0.35 * (1.0 - u)))


# поверх темноты: столбик и слова видны всегда (yard.gd, draw_hud)
static func draw_hud(g, c: CanvasItem) -> void:
	if on() and job["how"] != "wash" and float(job["pour"]) < 0.0:
		_gauge(g, c, job["at"] + Vector2(0, 14) - g.den.cam(g))


# столбик жара сбоку: светлая полоса, стрелка и сколько уже расплавилось
static func _gauge(g, c: CanvasItem, at: Vector2) -> void:
	var o := at + Vector2(_side() * 58.0 - 8.0, -128)
	var h := 104.0
	var b := band()
	c.draw_rect(Rect2(o - Vector2(4, 4), Vector2(24, h + 8)), Color(0.05, 0.04, 0.07, 0.88))
	for y in 26:
		c.draw_rect(Rect2(o + Vector2(0, h - (y + 1) * 4), Vector2(16, 4)), glow((y + 0.5) / 26.0).darkened(0.35))
	var ok: bool = job["heat"] >= b.x and job["heat"] <= b.y
	c.draw_rect(Rect2(o + Vector2(-3, h * (1.0 - b.y)), Vector2(22, h * (b.y - b.x))), Color("7ef0a0") if ok else Color("fff2c0"), false, 3.0)
	var y := o.y + h * (1.0 - clampf(job["heat"], 0.0, 1.0))
	c.draw_colored_polygon(PackedVector2Array([Vector2(o.x - 14, y - 7), Vector2(o.x - 2, y), Vector2(o.x - 14, y + 7)]), Color.WHITE)
	c.draw_rect(Rect2(o.x, y - 1.5, 16, 3), Color.WHITE)
	var w := 96.0
	var p := at + Vector2(-w * 0.5, -152)
	c.draw_rect(Rect2(p - Vector2(3, 3), Vector2(w + 6, 14)), Color(0.05, 0.04, 0.07, 0.88))
	c.draw_rect(Rect2(p, Vector2(w, 8)), Color("3a3044"))
	c.draw_rect(Rect2(p, Vector2(w * clampf(job["k"], 0.0, 1.0), 8)), Color("ffd86a"))
	var word: String = g.Opt.say("E  качай меха")
	if job["low"] <= 0.0:
		word = g.Opt.say("E  качай меха") if job["heat"] < b.x else ("держи жар" if ok else "горячо, подожди")
	g.den._text(c, word, at + Vector2(0, -164), 16, Color("fff2cf"))


# лоток в руках: вода ходит, муть светлеет, зёрна блестят
static func _draw_pan(g, c: CanvasItem) -> void:
	var at: Vector2 = job["at"] + Vector2(0, 14)
	var k: float = clampf(job["k"], 0.0, 1.0)
	var sway := sin(g.time * 7.0)
	var p := at + Vector2(sway * 4.0, -29)
	var water := Color("8a6448").lerp(Color("5fb8cc"), smoothstep(0.1, 0.9, k))
	c.draw_set_transform(p, sway * 0.07, Vector2.ONE)
	c.draw_rect(Rect2(-23, -8, 46, 14), Color("241a2b"))
	c.draw_rect(Rect2(-21, -6, 42, 10), Color("8a5434"))
	c.draw_rect(Rect2(-19, -5, 38, 8), water)
	for i in 3:
		var u := fposmod(g.time * 1.4 + i * 0.33, 1.0)
		c.draw_rect(Rect2(-18 + u * 32.0, -4 + i * 2, 6, 1.5), Color(1, 1, 1, 0.55 * sin(u * PI)))
	for i in mini(5, job["n"]):
		var col: Color = g.Yard.B.TINT[job["what"]].lerp(g.Yard.B.TINT[Ore.WASHED[job["what"]]], k)
		c.draw_rect(Rect2(-15 + i * 7, -3 + (i % 2) * 3, 5, 4), col.darkened(0.35))
		c.draw_rect(Rect2(-15 + i * 7, -3 + (i % 2) * 3, 4, 2), col.lightened(0.2 + 0.4 * k))
	c.draw_set_transform(Vector2.ZERO)
	for i in 5:      # мутные капли через край
		var u := fposmod(g.time * 1.9 + i * 0.2, 1.0)
		var s := -1.0 if i % 2 else 1.0
		c.draw_rect(Rect2((p + Vector2(s * (22 + u * 9), -4 - 10.0 * u + 34.0 * u * u)).round(), Vector2(3, 3)), Color(water, 1.0 - u))
	c.draw_rect(Rect2(at.x - 31, at.y - 92, 62, 8), Color(0, 0, 0, 0.7))
	c.draw_rect(Rect2(at.x - 29, at.y - 90, 58 * k, 4), Color("bfe8f0"))


# картинка лотка на козлах (furn_art.gd)
static func trestle() -> Image:
	var F := preload("res://fine.gd")
	var i := F.blank(36, 30)
	for x in [5, 27]:
		F.line(i, Vector2(x + 2, 14), Vector2(x - 1, 28), 3, F.tone(F.WOOD, -0.25))
		F.line(i, Vector2(x + 2, 14), Vector2(x + 5, 28), 3, F.tone(F.WOOD, -0.05))
	F.box(i, 2, 7, 32, 11, F.INK)
	F.box(i, 3, 8, 30, 9, F.tone(F.WOOD, 0.1))
	F.box(i, 3, 8, 30, 2, F.tone(F.WOOD, 0.42))
	F.box(i, 5, 10, 26, 5, Color("3f8296"))
	F.box(i, 5, 10, 26, 1, Color("2b5a6c"))
	for x in [9, 16, 23]:      # планки держат зёрна
		F.box(i, x, 10, 1, 5, F.tone(F.WOOD, -0.2))
		F.box(i, x + 2, 13, 3, 1, Color("bfe8f0"))
	return i
