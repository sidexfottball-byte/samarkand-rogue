extends RefCounted
# Кузница на своём участке: железо с дела и переплавленное чужое оружие — в свой клинок.
# Ковка руками: кольцо искр сжимается к заготовке, бей молотом, когда оно ляжет на светлый круг.
const Pix := preload("res://pix.gd")
const Yard := preload("res://yard.gd")
const HITS := 4
const RING := 26.0           # куда должно сжаться кольцо
const SLACK := 9.0
# что куём: сколько железа, что умеет. secret — нужен чертёж из Обсерватории
const LIST := [
	{"id": "my_pchak", "iron": 2, "wood": 1, "tip": "Второй укол следом, почти без шума"},
	{"id": "my_axe", "iron": 3, "wood": 3, "tip": "Сбивает щиты и отбрасывает"},
	{"id": "bulat", "iron": 5, "stone": 2, "tip": "Режет щиты, 3 урона", "secret": true},
	{"id": "my_mace", "iron": 3, "wood": 2, "stone": 1, "tip": "Дробит кости и доспех, оглушает"},
	{"id": "my_spear", "iron": 3, "wood": 4, "tip": "Достаёт дальше сабли и отталкивает"},
	# новое (24.12): сковать дома или купить на стойке, вещь одна и та же
	{"id": "kard", "iron": 3, "stone": 1, "tip": "Укол сквозь щит. Супер: рана, враг слабеет"},
	{"id": "twin", "iron": 4, "wood": 1, "tip": "Каждый удар быстрее. Супер: рывок сквозь врага"},
	{"id": "claws", "iron": 4, "stone": 1, "tip": "Без звука. Супер: прыжок на врага"},
	{"id": "kisten", "iron": 4, "wood": 1, "tip": "Из-за угла и за щит. Супер: гиря во всю цепь"},
	{"id": "chekan", "iron": 4, "wood": 2, "tip": "Срывает щит. Супер: страшный удар сверху"},
	{"id": "flail", "iron": 5, "wood": 4, "tip": "Поверх щита. Супер: раскрутка вокруг себя"},
]
const TOP := 3               # ступеней у оружия: каждая +1 к удару и слот под руну (runes.gd)
const STEP_IRON := [2, 4, 6]
const STEP_COINS := [120, 280, 560]      # столько кузнец берёт в городе, дома железо и таланты

var iron := 0                # железо дома
var plan := false            # знает секрет булата
var bag := 0                 # железо, взятое на этом деле
var pick := 0
var at := Vector2.ZERO       # у какой наковальни куём
var work := {}               # идёт ковка: {id, ring, hit, miss, flash, temper}
var temper := {}             # закалка своего железа: вид -> сколько раз


func data() -> Dictionary:
	return {"iron": iron, "plan": plan, "temper": temper}


func restore(d) -> void:
	iron = 0
	plan = false
	if d is Dictionary:
		iron = maxi(0, int(d.get("iron", 0)))
		plan = bool(d.get("plan", false))
	temper = {}
	if d is Dictionary and d.get("temper") is Dictionary:
		for id in d["temper"]:
			temper[String(id)] = clampi(int(d["temper"][id]), 0, TOP)


# прибавка к удару от закалки: только для своего железа в руке
func edge(g) -> int:
	return int(temper.get(g.runes.held(g), 0))


# вернулся домой: железо и чертёж остаются, если вор не попался
func come_home(g, came: String) -> void:
	work = {}
	if came == "win":
		iron += bag
	bag = 0


func learn(g) -> void:
	if not plan:
		plan = true
		g._say("Секрет булата! Теперь дома можно сковать булатную саблю.", 5.0)


# что можно сделать у наковальни: сковать новое или закалить своё
func todo(g) -> Array:
	var out: Array = LIST.filter(func(r): return not (r["id"] in g.kits_own))
	var first := []      # то, что в руке и на плечах: есть очки — предлагаем сразу
	for id in own(g):
		var n := int(temper.get(id, 0))
		if n < TOP:
			var r := {"id": id, "iron": STEP_IRON[n], "tip": "ступень %d: удар +1 и слот под руну" % (n + 1), "temper": true, "stars": g.Talents.STEP[n]}
			(first if id == g.runes.held(g) and g.Talents.points >= r["stars"] else out).append(r)
	for id in g.Talents.suits(g):
		var n: int = g.Talents.lv(id)
		if n < TOP:
			var r := {"id": id, "iron": STEP_IRON[n], "tip": "ступень %d: чаще держит удар" % (n + 1), "armor": true, "stars": g.Talents.STEP[n]}
			(first if id == g.Suits.on(g) and g.Talents.points >= r["stars"] else out).append(r)
	return first + out


# своё оружие, которое можно закалить: сперва то, что в руке
static func own(g) -> Array:
	var out: Array = g.kits_own + g.blades_own.keys()
	for it in g.hero.inv + [g.hero.weapon]:      # и украденное, что при себе
		if it is Dictionary and it["id"] != "fist" and g.WEAPONS.has(it["id"]) and not it["id"] in out:
			out.append(it["id"])
	var w: String = g.runes.held(g)
	if w in out:
		out.erase(w)
		out.push_front(w)
	return out


# чужое оружие в сумке или в руке, которое можно переплавить; с рунами и закалённое не трогаем
func scrap(g) -> int:
	for i in g.hero.inv.size():
		if g.hero.inv[i].get("k", "") == "weapon" and not g.runes.mine(g, g.hero.inv[i]["id"]):
			return i
	return -2 if g.hero.weapon != null and not g.runes.mine(g, g.hero.weapon["id"]) else -1


func melt(g) -> bool:
	var i := scrap(g)
	if i == -1:
		return false
	if i == -2:
		g.hero.weapon = null
	else:
		g.hero.inv.remove_at(i)
	iron += 1
	g._sfx("scrape", null, 0.0)
	g._save()
	return true


func anvil(g, spot: Vector2) -> Dictionary:
	var left := todo(g)
	if not left.is_empty():
		var r: Dictionary = left[pick % left.size()]
		var known: bool = plan or not r.has("secret")
		return {"kind": "anvil", "pos": spot, "r": 62.0, "solid": Rect2(spot + Vector2(-28, -18), Vector2(56, 20)), "id": r["id"],
			"verb": "укрепить: " + String(g.CLOTHES[r["id"]]["name"]).to_lower() if r.has("armor") else ("закалить: " if r.has("temper") else "ковать: ") + g.runes.title(g, r["id"]).to_lower(), "stars": int(r.get("stars", 0)),
			"info": "%s · %s" % [_need(r), r["tip"]] if known else "нужен чертёж из Обсерватории",
			"act": func(): return start(g, r, spot), "fail": "Нет чертежа" if not known else ("Мало талантов" if g.Talents.points < int(r.get("stars", 0)) else "Не хватает материала"),
			"alt": "другое" if left.size() > 1 else "", "alt_act": func(): pick += 1}
	return {"kind": "anvil", "pos": spot, "r": 62.0, "solid": Rect2(spot + Vector2(-28, -18), Vector2(56, 20)), "id": "", "verb": "наковальня", "info": "всё сковано, закалено и укреплено", "act": func(): return true}


func fire(g, spot: Vector2) -> Dictionary:
	var i := scrap(g)
	var name := ""
	if i != -1:
		name = String(g.WEAPONS[g.hero.weapon["id"] if i == -2 else g.hero.inv[i]["id"]]["name"]).to_lower()
	var torn: String = g.Suits.torn(g)
	return {"kind": "melt", "pos": spot, "r": 56.0, "solid": Rect2(spot + Vector2(-26, -20), Vector2(52, 22)),
		"alt": "починить: %s, 1 железо" % String(g.CLOTHES[torn]["name"]).to_lower() if torn != "" else "", "alt_act": func(): return patch(g, torn),
		"verb": "переплавить: " + name if name != "" else "горн", "info": "железо: %d" % iron,
		"act": func(): return melt(g), "done": "+1 железо", "fail": "Нужно чужое оружие"}


# залатать броню своим железом
func patch(g, id: String) -> bool:
	if id == "":
		return false
	if iron < 1:
		g._lair_say("Нужно железо: переплавь чужое оружие.")
		return false
	iron -= 1
	g.Suits.mend(g, id)
	g._sfx("anvil", null, 0.0)
	g._lair_say("%s: как новая." % g.CLOTHES[id]["name"])
	g._save()
	return true


# дерево на рукоять и камень на точило: со склада двора и логова
func _need(r: Dictionary) -> String:
	var out := ["железо %d/%d" % [iron, r["iron"]]]
	for q in [["wood", "дерево"], ["stone", "камень"]]:
		if r.has(q[0]):
			out.append("%s %d/%d" % [q[1], int(Yard.res[q[0]]), int(r[q[0]])])
	return ", ".join(out)


func start(g, r: Dictionary, spot := Vector2.ZERO) -> bool:
	if r.has("secret") and not plan or g.Talents.points < int(r.get("stars", 0)) or iron < int(r["iron"]) or ["wood", "stone"].any(func(q): return int(Yard.res[q]) < int(r.get(q, 0))):
		return false
	# встать сбоку, чтобы заготовку было видно
	at = spot
	g.den.pos = at + Vector2(-48, 10)
	g.den.face = Vector2.RIGHT
	work = {"id": r["id"], "temper": r.has("temper"), "armor": r.has("armor"), "stars": int(r.get("stars", 0)), "iron": int(r["iron"]), "wood": int(r.get("wood", 0)), "stone": int(r.get("stone", 0)), "ring": 90.0, "hit": 0, "miss": 0, "flash": 0.0}
	return true


func update(g, dt: float) -> void:
	work["flash"] = maxf(0.0, float(work["flash"]) - dt)
	if g.inp["move"].length() > 0.1:
		work = {}            # отошёл: железо цело
		return
	work["ring"] -= dt * (62.0 + 14.0 * int(work["hit"]))
	var struck: bool = g.inp["interact"] or g.inp.get("left_click", false)
	if struck:
		strike(g, absf(float(work["ring"]) - RING) < SLACK)
	elif work["ring"] < RING - SLACK - 6.0:
		strike(g, false)


func strike(g, good: bool) -> void:
	work["ring"] = 90.0
	work["flash"] = 0.16
	if good:
		work["hit"] += 1
		g._sfx("anvil", null, 0.0)
	else:
		work["miss"] += 1
		g._sfx("scrape", null, 0.0)
	if work["miss"] >= 3:
		# заготовка треснула: пропал один кусок железа
		iron = maxi(0, iron - 1)
		g.den.pop("Треснуло!", at + Vector2(0, -120))
		work = {}
		g._save()
	elif work["hit"] >= HITS:
		var id: String = work["id"]
		iron -= int(work["iron"])
		for q in ["wood", "stone"]:
			Yard.res[q] = int(Yard.res[q]) - int(work.get(q, 0))
		var again: bool = work["temper"]
		var plates: bool = work.get("armor", false)
		if int(work.get("stars", 0)) > 0:
			g.Talents.pay(int(work["stars"]))
		work = {}
		if plates:
			g.Talents.armor[id] = g.Talents.lv(id) + 1
			g._sfx("quench", null, 0.0)
			g.den.pop("Укрепил: ступень %d" % g.Talents.lv(id), at + Vector2(0, -120))
			g._save()
			return
		if again:
			temper[id] = int(temper.get(id, 0)) + 1
			g._sfx("quench", null, 0.0)
			g.den.pop("Закалил: ступень %d, слот под руну открыт" % int(temper[id]), at + Vector2(0, -120))
			g._save()
			return
		g.kits_own.append(id)
		g.kit = id
		g._sfx("good", null, 0.0)
		g.den.pop("Сковал: %s!" % String(g.KITS[id]["name"]).to_lower(), at + Vector2(0, -120))
		g._save()


# ---------- рисование ----------

func draw(g, c, o: Dictionary) -> void:
	var p: Vector2 = o["pos"]
	Pix.shadow(c, p + Vector2(0, -3), 30.0, 0.45)
	if o["kind"] == "melt":
		Pix.spr(c, "horn", p, 3)
		c.draw_circle(p + Vector2(0, -20), 9.0 + sin(g.time * 7.0) * 2.0, Color(1.0, 0.62, 0.2, 0.55))
		for k in 4:
			var ph := fmod(g.time * 0.7 + k * 0.25, 1.0)
			c.draw_rect(Rect2(p + Vector2(sin(ph * 8.0 + k) * 9.0, -40.0 - ph * 40.0), Vector2(3, 3)), Color(1.0, 0.7, 0.3, 1.0 - ph))
		for k in mini(iron, 6):
			Pix.spr(c, "ingot", p + Vector2(40 + (k % 2) * 16, 4 - (k / 2) * 9), 3)
		return
	Pix.spr(c, "anvil", p, 3)
	if not work.is_empty():
		draw_work(g, c, p)


func draw_work(_g, c, p: Vector2) -> void:
	# раскалённая заготовка остывает к моменту удара, кольцо сжимается
	var mid := p + Vector2(0, -34)
	var ring: float = work["ring"]
	c.draw_rect(Rect2(mid + Vector2(-24, -4), Vector2(48, 7)), Color("fff0b0").lerp(Color("ff6a20"), clampf(1.0 - ring / 90.0, 0.0, 1.0)))
	c.draw_circle(mid, 30.0, Color(1.0, 0.5, 0.15, 0.18))
	c.draw_arc(mid, RING, 0.0, TAU, 40, Color(1.0, 0.95, 0.75, 0.85), SLACK)
	var ok := absf(ring - RING) < SLACK
	c.draw_arc(mid, maxf(4.0, ring), 0.0, TAU, 48, Color("7ef0a0") if ok else Color("ff9a3a"), 5.0)
	if work["flash"] > 0.0:
		for k in 10:
			var v := Vector2.from_angle(k * TAU / 10.0 + 0.3) * (50.0 - float(work["flash"]) * 180.0)
			c.draw_rect(Rect2(mid + v, Vector2(4, 4)), Color("ffe08a"))
	for k in HITS:
		c.draw_rect(Rect2(p + Vector2(-38 + k * 20, -112), Vector2(14, 8)), Color("f4d03f") if k < int(work["hit"]) else Color("3a3048"))
	for k in int(work["miss"]):
		c.draw_rect(Rect2(p + Vector2(-38 + k * 20, -100), Vector2(14, 5)), Color("e0453a"))
