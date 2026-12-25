extends RefCounted
# Руны. Камни стоят только в подземелье, по одному на ярус: коснулся — выбираешь одну руну из трёх. Сильные враги тоже носят по одной.
# Руна живёт в слоте. Огонь, лёд, молния, железо, кровь ложатся в своё оружие, ветер, тень, камень, золото в самого вора.
# Украденное оружие — тоже своё: один слот у него открыт сразу, а с руной или закалкой оно больше не ломается.
# Слот оружия открывает закалка (smithy.gd): ступень — плюс один к удару и один слот, до трёх. На воре три слота
# и ещё по одному за ступень камня предков. Две одинаковые руны в слотах работают как руна второй ступени.
# Без свободного слота руна лежит в мешочке. Вставить и вынуть можно где угодно, даром: страница рун в сумке (rune_page.gd).
# Поймали — пропало то, что нашёл за эту вылазку; что было в слотах до выхода, остаётся.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
static var _arcs = null       # rune_arcs.gd сам берёт отсюда список, поэтому не preload
const TOP := 3               # сильнее третьей ступени руна не бывает
const COSTS := [80, 180, 320]
const HOME := Vector2(500, 668)
const BODY := 3              # слотов на воре, и ещё по одному за ступень камня предков
const MANY := 6              # больше стольких одинаковых рун камни не предлагают
const ARMS := ["ot", "muz", "yashin", "temir", "qon"]        # в оружие, остальные вору
# знаки — древнетюркское письмо; line — палочки знака в клетке 8×10
const LIST := {
	"ot": {"name": "Огонь", "tip": "удары поджигают", "more": ["враг горит: 1 сердце", "горит дольше: 2 сердца", "3 сердца за один поджог"], "hue": Color("ff7a2a"), "line": [[4, 0, 4, 9], [4, 3, 1, 0], [4, 3, 7, 0], [4, 9, 1, 6], [4, 9, 7, 6]]},
	"temir": {"name": "Железо", "tip": "удар сильнее на 1", "more": ["удар сильнее на 1", "удар сильнее на 2", "удар сильнее на 3"], "hue": Color("c8d4e4"), "line": [[4, 0, 4, 9], [1, 3, 4, 0], [7, 3, 4, 0]]},
	"qon": {"name": "Кровь", "tip": "победа лечит", "more": ["каждая третья победа лечит сердце", "каждая вторая победа", "каждая победа"], "hue": Color("f0405a"), "line": [[2, 0, 2, 9], [2, 0, 6, 4], [6, 4, 2, 9]]},
	"shamol": {"name": "Ветер", "tip": "бег и перекат быстрее", "more": ["бег быстрее на 8%, перекат чаще", "бег на 16%", "бег на 24%"], "hue": Color("8af0d0"), "line": [[1, 9, 4, 0], [4, 0, 7, 9], [2, 5, 6, 5]]},
	"soya": {"name": "Тень", "tip": "шаги тише", "more": ["шаги тише на 22%", "тише на 44%", "тише на 66%"], "hue": Color("a88af0"), "line": [[1, 0, 7, 9], [7, 0, 1, 9]]},
	"oltin": {"name": "Золото", "tip": "монет больше", "more": ["монет больше на четверть", "больше в полтора раза", "больше на три четверти"], "hue": Color("ffd24a"), "line": [[4, 0, 7, 4], [7, 4, 4, 9], [4, 9, 1, 4], [1, 4, 4, 0]]},
	"tosh": {"name": "Камень", "tip": "+1 сердце", "more": ["+1 сердце", "+2 сердца", "+3 сердца"], "hue": Color("d0a878"), "line": [[1, 1, 1, 9], [7, 1, 7, 9], [1, 1, 7, 1], [1, 5, 7, 5]]},
	"yashin": {"name": "Молния", "tip": "каждый третий удар бьёт всех рядом", "more": ["каждый третий удар бьёт ещё двоих рядом", "ещё троих", "ещё четверых"], "hue": Color("7ac8ff"), "line": [[6, 0, 2, 4], [2, 4, 6, 5], [6, 5, 2, 9]]},
	"muz": {"name": "Лёд", "tip": "каждый третий удар замораживает", "more": ["каждый третий удар морозит на 1,3 с", "на 1,8 с", "на 2,3 с"], "hue": Color("bff2ff"), "line": [[4, 0, 4, 9], [1, 2, 7, 7], [7, 2, 1, 7]]},
}

var level := 0               # ступень камня предков, хранится в сейве
var body: Array = []         # руны в самом воре
var arms := {}               # оружие -> его руны
var bag := {}                # руны в мешочке: имя -> сколько
var mark = null              # что было в слотах перед выходом: поймают — вернётся это
var old := false             # руны из прежнего сохранения ещё не разложены по оружию
var hearts := 0              # сколько сердец сейчас от «Камня»
var seen := ""               # чьи слоты лежат в hero.runes
var fires: Array = []        # горящие враги: {e, n, t}
var bolts: Array = []        # молнии на экране: {a, b, t}
var hits := 0
var deep := false            # удар от самой руны: не запускать руны ещё раз


# ---------- навык ----------

func data() -> Dictionary:
	return {"level": level, "body": body, "arms": arms, "bag": bag}


func restore(d) -> void:
	level = clampi(int(d.get("level", 0)), 0, COSTS.size()) if d is Dictionary else 0
	body = []
	arms = {}
	bag = {}
	mark = null
	seen = ""
	old = false
	if not d is Dictionary:
		return
	if d.get("body") is Array:
		body = d["body"].map(func(x): return str(x)).filter(func(x): return LIST.has(x) and not x in ARMS).slice(0, slots_max())
	if d.get("arms") is Dictionary:
		for w in d["arms"]:
			if d["arms"][w] is Array:
				arms[str(w)] = d["arms"][w].map(func(x): return str(x)).filter(func(x): return x in ARMS).slice(0, TOP)
	if d.get("bag") is Dictionary:
		for id in d["bag"]:
			if LIST.has(str(id)) and int(d["bag"][id]) > 0:
				bag[str(id)] = mini(99, int(d["bag"][id]))
	# прежние сохранения: руны были на воре все вместе. Ничего не пропало: что влезло, встало в слоты, прочее в мешочке
	if d.get("kept") is Dictionary:
		old = true
		for id in d["kept"]:
			if LIST.has(str(id)):
				for k in clampi(int(d["kept"][id]), 0, TOP):
					if str(id) in ARMS or body.size() >= slots_max():
						bag[str(id)] = int(bag.get(str(id), 0)) + 1
					else:
						body.append(str(id))


# вернулся домой: найденное его; попался — слоты такие, какими были перед выходом
func come_home(g, came: String) -> void:
	if came == "dead":
		roll_back(g)
	mark = null


func copy() -> Dictionary:
	return {"body": body.duplicate(), "arms": arms.duplicate(true), "bag": bag.duplicate()}


func put_back(g, was: Dictionary) -> void:
	body = was["body"].duplicate()
	arms = was["arms"].duplicate(true)
	bag = was["bag"].duplicate()
	sync(g, true)


func roll_back(g) -> void:
	if mark != null:
		var had := total()
		put_back(g, mark)
		if had > total():
			g._say("Руны, что нашёл за эту вылазку, пропали.", 5.0)
	mark = null


func total() -> int:
	var n := body.size() + sum(bag)
	for w in arms:
		n += arms[w].size()
	return n


func count(id: String) -> int:
	var n := body.count(id) + int(bag.get(id, 0))
	for w in arms:
		n += arms[w].count(id)
	return n


static func sum(d: Dictionary) -> int:
	var n := 0
	for id in d:
		n += int(d[id])
	return n


# новая вылазка. Камень предков не даёт выйти пустым: рун у вора не меньше его ступени
func fresh(g) -> void:
	fires = []
	bolts = []
	hits = 0
	hearts = 0
	seen = ""
	for k in maxi(0, level - total()):
		var ids := offer(g, 1)
		if not ids.is_empty():
			give(g, ids[0], true)
	if old:                      # прежние руны сами встают в уже закалённое оружие
		old = false
		for id in ARMS:
			while int(bag.get(id, 0)) > 0 and fits(g, id) == "":
				insert(g, id)
	_loose(g)
	mark = copy()
	sync(g, true)


func objects(g, out: Array) -> void:
	var full := level >= COSTS.size()
	out.append({"kind": "elder_stone", "pos": HOME, "r": 58.0, "solid": Rect2(HOME + Vector2(-20, -16), Vector2(40, 18)), "verb": "камень предков", "price": 0 if full else COSTS[level],
		"info": "слотов на воре: %d · рун в мешочке: %d" % [slots_max(), sum(bag)], "act": func(): return grow(g), "done": "Ещё один слот под руну", "fail": "Не хватает монет" if not full else "Камень уже проснулся"})


func grow(g) -> bool:
	if level >= COSTS.size() or g.bank < COSTS[level]:
		return false
	g.bank -= COSTS[level]
	level += 1
	g._sfx("rune", null, 0.0)
	g._save()
	return true


# ---------- слоты ----------

func slots_max() -> int:
	return BODY + level


# оружие в руке, украденное тоже
func held(g) -> String:
	if g._stolen_active():
		return "" if g.Javelin.bare(g.hero) else String(g.hero.weapon["id"])
	return String(g.hero.blade_on) if g._blade_active() else String(g.kit)


func room(g, w: String) -> int:
	return 0 if w == "" else mini(TOP, int(g.smithy.temper.get(w, 0)) + int(wild(g, w)))


# добыто, а не сковано и не куплено
func wild(g, w: String) -> bool:
	return g.WEAPONS.has(w) and not w in g.kits_own and not g.blades_own.has(w) and not g.BLADES.has(w)


# вложил руну или закалил: не ломается
func mine(g, w: String) -> bool:
	return not inside(w).is_empty() or int(g.smithy.temper.get(w, 0)) > 0


# украденное оружие потерял или продал: его руны возвращаются в мешочек
func _loose(g) -> void:
	var have: Array = g.hero.inv + g.stock_inv + [g.hero.weapon, g.stock_hand]
	for w in arms.keys():
		if wild(g, w) and not have.any(func(it): return it is Dictionary and it.get("id", "") == w):
			for id in arms[w]:
				bag[id] = int(bag.get(id, 0)) + 1
			arms.erase(w)


func inside(w: String) -> Array:
	return arms.get(w, [])


# руны, что сейчас работают: слоты вора и того оружия, что в руке
func sync(g, now := false) -> void:
	if g.net.swapped:
		return
	var w := held(g)
	if not now and w == seen:
		return
	seen = w
	var out := {}
	for id in body + inside(w):
		out[id] = mini(TOP, int(out.get(id, 0)) + 1)
	g.hero.runes = out
	var h := int(out.get("tosh", 0))
	if h != hearts:
		g.hero.max_hp += h - hearts
		g.hero.hp = clampi(g.hero.hp + maxi(0, h - hearts), 0, g.hero.max_hp)
		hearts = h


# из мешочка в первый свободный слот. Говорит, почему не вышло, или ""
func insert(g, id: String) -> String:
	if int(bag.get(id, 0)) <= 0:
		return "Такой руны в мешочке нет."
	var why := fits(g, id)
	if why != "":
		return why
	bag[id] = int(bag[id]) - 1
	if bag[id] <= 0:
		bag.erase(id)
	_seat(g, id)
	return ""


func fits(g, id: String) -> String:
	if id in ARMS:
		var w := held(g)
		if w == "":
			return "Возьми оружие в руку, и руна встанет в него."
		if inside(w).size() >= room(g, w):
			return "Свободного слота нет. Закали оружие у Равшана или у себя."
	elif body.count(id) >= TOP:
		return "Сильнее третьей ступени она не станет."
	elif body.size() >= slots_max():
		return "На тебе все слоты заняты. Ещё один даст камень предков."
	return ""


func _seat(g, id: String) -> void:
	if id in ARMS:
		var w := held(g)
		if not arms.has(w):
			arms[w] = []
		arms[w].append(id)
	else:
		body.append(id)
	sync(g, true)


# вынул: руна цела и снова в мешочке. w == "" — из самого вора
func pull(g, w: String, i: int) -> String:
	var from: Array = body if w == "" else inside(w)
	if i < 0 or i >= from.size():
		return ""
	var id: String = from[i]
	from.remove_at(i)
	bag[id] = int(bag.get(id, 0)) + 1
	sync(g, true)
	return id


# ---------- руны вора ----------

var alien := false             # бьёт не вор: огонь на полу, сторож, дэв. Его руны и еда ни при чём


# удар снаряда считается по рунам того оружия, что его выпустило
func by(g, set_: Dictionary, what: Callable):
	var was: Dictionary = g.hero.runes
	g.hero.runes = set_
	var out = what.call()
	if is_same(g.hero.runes, set_):
		g.hero.runes = was
	return out


func strange(what: Callable) -> void:
	alien = true
	what.call()
	alien = false


func lv(g, id: String) -> int:
	return int(g.hero.runes.get(id, 0))


func offer(_g, n: int) -> Array:
	var ids: Array = LIST.keys().filter(func(id): return count(id) < MANY)
	ids.shuffle()
	return ids.slice(0, n)


# нашёл: в свободный слот, а нет его — в мешочек
func give(g, id: String, quiet := false) -> void:
	var h = g.hero
	var why := fits(g, id)
	if why == "":
		_seat(g, id)
	else:
		bag[id] = int(bag.get(id, 0)) + 1
	if quiet:
		return
	g._sfx("rune", null, 0.0)
	g._fx_burst(h.pos + Vector2(0, -50), 26, LIST[id]["hue"], 200.0, 0.8)
	g._float("%s: %s" % [LIST[id]["name"], LIST[id]["tip"]], h.pos + Vector2(-90, -110), LIST[id]["hue"])
	if why == "":
		g._say("Руна «%s» встала %s." % [LIST[id]["name"], "в оружие: " + title(g, held(g)).to_lower() + ". Переставить: Tab, R" if id in ARMS else "в тебя"], 4.0)
	else:
		g._say("Руна «%s» в мешочке. %s" % [LIST[id]["name"], why], 6.0)


static func title(g, w: String) -> String:
	return String(g.KITS[w]["name"]) if g.KITS.has(w) else (String(g.BLADES[w]["name"]) if g.BLADES.has(w) else (String(g.WEAPONS[w]["name"]) if g.WEAPONS.has(w) else "оружие"))


func speed(g) -> float:
	return (1.0 + 0.08 * lv(g, "shamol")) * g.deep.Halt.speed(g)


func roll(g) -> float:
	return (1.0 - 0.2 * lv(g, "shamol")) * g.deep.Halt.roll(g)


func hush(g) -> float:
	return 1.0 - 0.22 * lv(g, "soya")


func coins(g, n: int) -> int:
	return int(round(n * (1.0 + 0.25 * lv(g, "oltin"))))


func power(g) -> int:
	return 0 if deep or alien else lv(g, "temir") + g.deep.Halt.power(g)


# удар попал: e уже потерял здоровье
func hit(g, e) -> void:
	if deep or alien or g._is_civ(e):
		return
	var far: bool = g._weapon_def().get("kind", "") != "melee"
	if far:      # снаряд с руной: знак вспыхивает на враге
		var id: String = arcs().which(g, hits)
		if id != "":
			arcs().burst(g, id, e.pos + Vector2(0, -40), Vector2.ZERO)
	hits += 1
	g.deep.Halt.hit(g, e)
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
	g.deep.Halt.slain(g, e)
	if lv(g, "qon") > 0 and not alien and not g._is_civ(e):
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


# ---------- камни в подземелье: ставит deep.gd, по одному на ярус ----------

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
	sync(g)
	arcs().step(dt)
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
static func arcs():
	if _arcs == null:
		_arcs = load("res://rune_arcs.gd")
	return _arcs


func draw_over(g, c: CanvasItem) -> void:
	arcs().draw(c)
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
	g.deep.Halt.draw_hud(g, c, y + 22.0 + ceilf(k / 6.0) * 48.0)


func draw_home(g, c, p: Vector2) -> void:
	Pix.shadow(c, p + Vector2(0, -3), 26.0, 0.45)
	Pix.spr(c, "rune_stone", p, 3, 0 if level > 0 else 1)
	if level > 0:
		c.draw_circle(p + Vector2(0, -34), 40.0, Color(0.5, 1.0, 0.85, 0.07 + 0.03 * sin(g.time * 2.4)))
