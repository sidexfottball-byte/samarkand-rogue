extends RefCounted
# Руны. В городе и в подземелье стоят камни: коснулся — выбираешь одну руну из трёх.
# Руны остаются с вором, пока его не поймали: донёс домой — завтра выйдет с ними же. Поймали — погасли все.
# Камень предков дома поднимает новые руны взамен погасших и помогает удержать больше сразу.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const TOP := 3               # сильнее третьей ступени руна не бывает
const COSTS := [80, 180, 320]
const HOME := Vector2(500, 668)
const HOLD := 6              # сколько ступеней рун держит вор, и по 2 сверху за каждую ступень камня
const PER_DAY := 6
# знаки — древнетюркское письмо; line — палочки знака в клетке 8×10
const LIST := {
	"ot": {"name": "Огонь", "tip": "удары поджигают", "hue": Color("ff7a2a"), "line": [[4, 0, 4, 9], [4, 3, 1, 0], [4, 3, 7, 0], [4, 9, 1, 6], [4, 9, 7, 6]]},
	"temir": {"name": "Железо", "tip": "удар сильнее на 1", "hue": Color("c8d4e4"), "line": [[4, 0, 4, 9], [1, 3, 4, 0], [7, 3, 4, 0]]},
	"qon": {"name": "Кровь", "tip": "победа лечит", "hue": Color("f0405a"), "line": [[2, 0, 2, 9], [2, 0, 6, 4], [6, 4, 2, 9]]},
	"shamol": {"name": "Ветер", "tip": "бег и перекат быстрее", "hue": Color("8af0d0"), "line": [[1, 9, 4, 0], [4, 0, 7, 9], [2, 5, 6, 5]]},
	"soya": {"name": "Тень", "tip": "шаги тише", "hue": Color("a88af0"), "line": [[1, 0, 7, 9], [7, 0, 1, 9]]},
	"oltin": {"name": "Золото", "tip": "монет больше", "hue": Color("ffd24a"), "line": [[4, 0, 7, 4], [7, 4, 4, 9], [4, 9, 1, 4], [1, 4, 4, 0]]},
	"tosh": {"name": "Камень", "tip": "+1 сердце", "hue": Color("d0a878"), "line": [[1, 1, 1, 9], [7, 1, 7, 9], [1, 1, 7, 1], [1, 5, 7, 5]]},
	"yashin": {"name": "Молния", "tip": "каждый третий удар бьёт всех рядом", "hue": Color("7ac8ff"), "line": [[6, 0, 2, 4], [2, 4, 6, 5], [6, 5, 2, 9]]},
	"muz": {"name": "Лёд", "tip": "каждый третий удар замораживает", "hue": Color("bff2ff"), "line": [[4, 0, 4, 9], [1, 2, 7, 7], [7, 2, 1, 7]]},
}

var level := 0               # ступень камня предков, хранится в сейве
var kept := {}               # руны, с которыми вор вернулся домой
var fires: Array = []        # горящие враги: {e, n, t}
var bolts: Array = []        # молнии на экране: {a, b, t}
var hits := 0
var deep := false            # удар от самой руны: не запускать руны ещё раз


# ---------- навык ----------

func data() -> Dictionary:
	return {"level": level, "kept": kept}


func restore(d) -> void:
	level = clampi(int(d.get("level", 0)), 0, COSTS.size()) if d is Dictionary else 0
	kept = {}
	if d is Dictionary and d.get("kept") is Dictionary:
		for id in d["kept"]:
			if LIST.has(String(id)) and int(d["kept"][id]) > 0:
				kept[String(id)] = mini(TOP, int(d["kept"][id]))


# вернулся домой: руны при нём; попался — погасли
func come_home(g, came: String) -> void:
	if came == "win":
		kept = g.hero.runes.duplicate()
	elif came == "dead":
		kept = {}


func room() -> int:
	return HOLD + 2 * level


static func sum(d: Dictionary) -> int:
	var n := 0
	for id in d:
		n += int(d[id])
	return n


# новая вылазка: руны, что донёс, снова с ним; не хватает до ступени камня предков — камень добавит
func fresh(g) -> void:
	fires = []
	bolts = []
	hits = 0
	for id in kept:
		for k in int(kept[id]):
			give(g, id, true)
	for k in maxi(0, level - sum(kept)):
		var ids := offer(g, 1)
		if not ids.is_empty():
			give(g, ids[0], true)


func objects(g, out: Array) -> void:
	var full := level >= COSTS.size()
	out.append({"kind": "elder_stone", "pos": HOME, "r": 58.0, "solid": Rect2(HOME + Vector2(-20, -16), Vector2(40, 18)), "verb": "камень предков", "price": 0 if full else COSTS[level],
		"info": "рун поднимет: %d · удержишь: %d" % [level, room()], "act": func(): return grow(g), "done": "Камень проснулся", "fail": "Не хватает монет" if not full else "Сильнее некуда"})


func grow(g) -> bool:
	if level >= COSTS.size() or g.bank < COSTS[level]:
		return false
	g.bank -= COSTS[level]
	level += 1
	g._sfx("rune", null, 0.0)
	g._save()
	return true


# ---------- руны вора ----------

func lv(g, id: String) -> int:
	return int(g.hero.runes.get(id, 0))


func offer(g, n: int) -> Array:
	var ids: Array = LIST.keys().filter(func(id): return lv(g, id) < TOP)
	ids.shuffle()
	return ids.slice(0, n)


func give(g, id: String, quiet := false) -> void:
	var h = g.hero
	var had := lv(g, id)
	h.runes[id] = mini(TOP, had + 1)
	if id == "tosh" and int(h.runes[id]) > had:
		h.max_hp += 1
		h.hp += 1
	if quiet:
		return
	# больше, чем удержать, нельзя: гаснет самая слабая из старых
	if sum(h.runes) > room():
		var out := ""
		for k in h.runes:
			if k != id and int(h.runes[k]) > 0 and (out == "" or int(h.runes[k]) < int(h.runes[out])):
				out = k
		if out != "":
			h.runes[out] = int(h.runes[out]) - 1
			if h.runes[out] <= 0:
				h.runes.erase(out)
			if out == "tosh":
				h.max_hp -= 1
				h.hp = mini(h.hp, h.max_hp)
			g._say("Больше рун не удержать: погасла «%s»." % LIST[out]["name"], 4.0)
	g._sfx("rune", null, 0.0)
	g._fx_burst(h.pos + Vector2(0, -50), 26, LIST[id]["hue"], 200.0, 0.8)
	g._float("%s: %s" % [LIST[id]["name"], LIST[id]["tip"]], h.pos + Vector2(-90, -110), LIST[id]["hue"])


func speed(g) -> float:
	return 1.0 + 0.08 * lv(g, "shamol")


func roll(g) -> float:
	return 1.0 - 0.2 * lv(g, "shamol")


func hush(g) -> float:
	return 1.0 - 0.22 * lv(g, "soya")


func coins(g, n: int) -> int:
	return int(round(n * (1.0 + 0.25 * lv(g, "oltin"))))


func power(g) -> int:
	return 0 if deep else lv(g, "temir")


# удар попал: e уже потерял здоровье
func hit(g, e) -> void:
	if deep or g._is_civ(e):
		return
	hits += 1
	if lv(g, "ot") > 0 and e.hp > 0:
		for f in fires:
			if f["e"] == e:
				fires.erase(f)
				break
		fires.append({"e": e, "n": lv(g, "ot"), "t": 0.8})
	if lv(g, "muz") > 0 and hits % 3 == 0 and e.hp > 0:
		e.stun = maxf(e.stun, 0.8 + 0.5 * lv(g, "muz"))
		e.windup = 0.0
		g._float("Лёд!", e.pos + Vector2(-20, -110), LIST["muz"]["hue"])
	if lv(g, "yashin") > 0 and hits % 3 == 0:
		var left := 1 + lv(g, "yashin")
		deep = true
		for o in g.enemies.duplicate():
			if left > 0 and o != e and not o.dead and not g._is_civ(o) and o.state == "chase" and o.pos.distance_to(e.pos) < 190.0:
				left -= 1
				bolts.append({"a": e.pos + Vector2(0, -44), "b": o.pos + Vector2(0, -44), "t": 0.22})
				g._hurt_enemy(o, 1, (o.pos - e.pos).normalized(), 0.0)
		deep = false


func slain(g, e) -> void:
	var h = g.hero
	if lv(g, "qon") > 0 and not g._is_civ(e):
		h.blood += lv(g, "qon")
		if h.blood >= 3 and h.hp < h.max_hp:
			h.blood = 0
			h.hp += 1
			g._float("+1", h.pos + Vector2(-8, -100), Color("ff8a9a"))
	# сильный враг иногда носит руну
	if g.town != null and e.type in ["shield", "watch"] and randf() < 0.3:
		drop(g, e.pos + Vector2(-24, 10))


func drop(g, at: Vector2) -> void:
	var ids := offer(g, 1)
	if ids.is_empty():
		return
	var p := Places._use(g, "rune_" + String(ids[0]), 0.0, 0.0, [], "Руна: %s, %s" % [LIST[ids[0]]["name"], LIST[ids[0]]["tip"]], take)
	p["pos"] = at
	p["rune"] = ids[0]
	p["draw"] = func(c, q): _draw_rune(g, c, q)
	p["glow"] = _shine(p)


func _shine(p: Dictionary) -> Callable:
	return func(): return [] if p.get("taken", false) else [p["pos"] + Vector2(0, -16), 90.0, 0.9, (LIST[p["rune"]]["hue"] as Color).lerp(Color.WHITE, 0.3)]


func take(g, p: Dictionary) -> void:
	p["taken"] = true
	p["gone"] = true
	p["kind"] = "deco"
	give(g, p["rune"])
	if p.has("stone"):
		var s: Dictionary = p["stone"]
		for q in s["lay"]:
			q["taken"] = true
			q["gone"] = true
			q["kind"] = "deco"
		s["lay"] = []
		s["done"] = true


# ---------- камни в городе ----------

func today(g) -> Array:
	var ids := []
	for c in g.town.cells:
		if c["id"] != "home":
			ids.append(c["id"])
	var r := RandomNumberGenerator.new()
	r.seed = 7919 * (g.day_n + 1)
	for i in range(ids.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var x = ids[i]
		ids[i] = ids[j]
		ids[j] = x
	return ids.slice(0, PER_DAY)


# место ищем сами: ровный пол, вокруг пусто, не закрытая комната
func add(g, id: String) -> void:
	if not id in today(g):
		return
	var spots := []
	for r in g.town.cell_of(id)["sub"].rooms:
		if String(r[5]) in ["road", "nook", "nook_green"] or g.town.closed.has(r[5]) or String(r[5]).begins_with("nook"):
			continue
		for y in range(r[1] + 2, r[1] + r[3] - 3):
			for x in range(r[0] + 3, r[0] + r[2] - 3):
				spots.append(Vector2i(x, y) + Vector2i(g.town.cell_of(id)["base"]))
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 104729 * (g.day_n + 1) + hash(id)
	for k in 400:
		if spots.is_empty():
			return
		var t: Vector2i = spots[rnd.randi_range(0, spots.size() - 1)]
		if _clear(g, t):
			stone(g, Vector2(t) + Vector2(0.5, 0.5) - g.build_off)
			return


func _clear(g, t: Vector2i) -> bool:
	for y in range(-2, 4):
		for x in range(-3, 4):
			if not g.lvl.is_floor(t.x + x, t.y + y) or g.lvl.astar.is_point_solid(t + Vector2i(x, y)):
				return false
	for p in g.props:
		if p["pos"].distance_to((Vector2(t) + Vector2(0.5, 1.2)) * TS) < 120.0:
			return false
	return true


func stone(g, at: Vector2) -> Dictionary:
	var p := Places._use(g, "rune_stone", at.x, at.y, g._circ(18), "Коснуться камня", touch)
	p["lay"] = []
	p["done"] = false
	p["draw"] = func(c, q): _draw_stone(g, c, q)
	p["glow"] = func(): return [] if p["done"] else [p["pos"] + Vector2(0, -40), 170.0, 0.65 + 0.1 * sin(g.time * 2.4), Color(0.5, 1.0, 0.85)]
	return p


func touch(g, p: Dictionary) -> void:
	p["kind"] = "deco"
	g._sfx("slab", p["pos"])
	g.shake = 0.2
	var was: Vector2 = g.build_off
	g.build_off = Vector2.ZERO
	var ids := offer(g, 3)
	for k in ids.size():
		var at: Vector2 = p["pos"] / TS + Vector2((k - (ids.size() - 1) * 0.5) * 1.7, 1.7)
		var q := Places._use(g, "rune_" + String(ids[k]), at.x, at.y, [], "%s: %s" % [LIST[ids[k]]["name"], LIST[ids[k]]["tip"]], take)
		q["rune"] = ids[k]
		q["stone"] = p
		q["draw"] = func(c, r): _draw_rune(g, c, r)
		q["glow"] = _shine(q)
		p["lay"].append(q)
	g.build_off = was
	if ids.is_empty():
		p["done"] = true


func update(g, dt: float) -> void:
	for b in bolts:
		b["t"] -= dt
	bolts = bolts.filter(func(b): return b["t"] > 0.0)
	for f in fires:
		var e = f["e"]
		if not e in g.enemies:
			continue
		f["t"] -= dt
		if f["t"] <= 0.0 and not e.dead:
			f["t"] = 0.8
			f["n"] -= 1
			deep = true
			g._hurt_enemy(e, 1, Vector2.ZERO, 0.0)
			deep = false
	fires = fires.filter(func(f): return f["n"] > 0 and not f["e"].dead)


# ---------- рисование ----------

func _draw_rune(g, c: CanvasItem, p: Dictionary) -> void:
	var hue: Color = LIST[p["rune"]]["hue"]
	var at: Vector2 = p["pos"] + Vector2(0, sin(g.time * 3.0 + p["pos"].x) * 4.0)
	Pix.shadow(c, p["pos"], 14.0, 0.4)
	c.draw_circle(p["pos"] + Vector2(0, -20), 30.0, Color(hue, 0.16 + 0.05 * sin(g.time * 4.0)))
	Pix.spr(c, p["name"], at + Vector2(0, -4), 5)
	for k in lv(g, p["rune"]):
		c.draw_circle(p["pos"] + Vector2(-8 + k * 8, 8), 3.0, hue)


func _draw_stone(g, c: CanvasItem, p: Dictionary) -> void:
	Pix.shadow(c, p["pos"] + Vector2(0, -3), 26.0, 0.45)
	Pix.spr(c, "rune_stone", p["pos"], 3, 1 if p["done"] else 0)
	if not p["done"]:
		for k in 4:
			var ph := fmod(g.time * 0.4 + k * 0.25, 1.0)
			c.draw_rect(Rect2(p["pos"] + Vector2(sin(ph * 6.0 + k * 1.9) * 24.0, -20.0 - ph * 70.0), Vector2(4, 4)), Color(0.5, 1.0, 0.85, 1.0 - ph))


# поверх врагов: огонь и молнии
func draw_over(g, c: CanvasItem) -> void:
	for f in fires:
		Pix.spr(c, "flame", f["e"].pos + Vector2(0, -8), 5, int(g.time * 14.0) % 8)
	for b in bolts:
		var pts := PackedVector2Array()
		for k in 7:
			var q: Vector2 = (b["a"] as Vector2).lerp(b["b"], k / 6.0)
			pts.append(q + (Vector2(randf_range(-9, 9), randf_range(-9, 9)) if k > 0 and k < 6 else Vector2.ZERO))
		c.draw_polyline(pts, Color(0.5, 0.8, 1.0, 0.5), 8.0)
		c.draw_polyline(pts, Color("f0faff"), 3.0)


# значки под здоровьем
func draw_hud(g, c: CanvasItem, y: float) -> void:
	var k := 0
	for id in g.hero.runes:
		var at := Vector2(40 + k % 6 * 36, y + 36 + k / 6 * 48)
		Pix.spr(c, "rune_" + String(id), at, 3)
		for n in lv(g, id):
			c.draw_rect(Rect2(at + Vector2(-9 + n * 7, 3), Vector2(5, 4)), LIST[id]["hue"])
		k += 1


func draw_home(g, c, p: Vector2) -> void:
	Pix.shadow(c, p + Vector2(0, -3), 26.0, 0.45)
	Pix.spr(c, "rune_stone", p, 3, 0 if level > 0 else 1)
	if level > 0:
		c.draw_circle(p + Vector2(0, -34), 40.0, Color(0.5, 1.0, 0.85, 0.07 + 0.03 * sin(g.time * 2.4)))
