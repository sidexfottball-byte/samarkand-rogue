extends RefCounted
# Кузница на своём участке: железо из руды — в свой клинок.
# Ковка руками: кольцо искр сжимается к заготовке, бей молотом, когда оно ляжет на светлый круг.
const Pix := preload("res://pix.gd")
const Yard := preload("res://yard.gd")
const Bench := preload("res://bench.gd")
const Kovka := preload("res://kovka.gd")      # ковка с мехами и бадьёй
const Unlock := preload("res://unlock.gd")
const HITS := 4
const RING := 26.0           # куда должно сжаться кольцо
const SLACK := 9.0
# что куём: сколько железа, что умеет. secret — нужен чертёж из Обсерватории
const LIST := [
	{"id": "my_pchak", "iron": 2, "wood": 1, "tip": "Второй укол следом, почти без шума"},
	{"id": "my_axe", "iron": 3, "wood": 3, "tip": "Сбивает щиты и отбрасывает"},
	{"id": "bulat", "iron": 5, "stone": 2, "tip": "Режет щиты", "secret": true},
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
# броня из железа (26.12): та же, что на стойке, но своими руками. Кожу, войлок и шкуру дэва не куют, их шьют
const ARMOR := [
	{"id": "lamellar", "iron": 5, "wood": 1},
	{"id": "mail", "iron": 6},
	{"id": "spike", "iron": 6, "stone": 2},
	{"id": "mirror", "iron": 7, "stone": 1},
	{"id": "heavy", "iron": 8, "wood": 1},
]
const TOP := 3               # ступеней у оружия: каждая +1 к удару и слот под руну (runes.gd)
const STEP_IRON := [2, 4, 6]
const STEP_COINS := [120, 280, 560]      # столько кузнец берёт в городе, дома железо и таланты

var iron := 0                # железо дома
var plan := false            # знает секрет булата
var bag := 0                 # железо, взятое на этом деле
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
	return int(temper.get(g.runes.held(g), 0)) + g._up("force")


# вернулся домой: железо и чертёж остаются, если вор не попался
func come_home(g, came: String) -> void:
	work = {}
	if came == "dead":
		bag = 0                  # иначе железо в сумке: положит в сундук сам


func learn(g) -> void:
	if not plan:
		plan = true
		g._say("Секрет булата! Теперь дома можно сковать булатную саблю.", 5.0)


# что можно сделать у наковальни: сковать новое или закалить своё
func todo(g) -> Array:
	var out: Array = g.Picks.todo(g) + g.Tiers.todo(g) + LIST.filter(func(r): return not (r["id"] in g.kits_own)).map(func(r): return r.merged({"tip": "%s. %s" % [g.Mettle.fresh(g, g.KITS[r["id"]]["wid"], true), r["tip"]]}, true))
	for r in ARMOR:
		if not r["id"] in g.clothes_own and not r["id"] in g.hero.new_clothes:
			var c: Dictionary = g.CLOTHES[r["id"]]
			out.append(r.merged({"suit": true, "name": c["name"], "tip": "%s. Прочность %d" % [c.get("short", "съедает 1 урон раз в 18 с"), g.Suits.LIFE[r["id"]]]}))
	var first := []      # то, что в руке и на плечах: есть очки — предлагаем сразу
	for id in own(g):
		var n := int(temper.get(id, 0))
		if n < TOP:
			var r := {"id": id, "iron": STEP_IRON[n], "tip": "ступень %d: удар +10 и слот под руну" % (n + 1), "temper": true, "stars": g.Talents.STEP[n]}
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


func anvil(g, spot: Vector2) -> Dictionary:
	return {"kind": "anvil", "pos": spot, "r": 62.0, "solid": Rect2(spot + Vector2(-28, -18), Vector2(56, 20)), "id": "", "verb": "ковать", "info": "оружие, закалка и броня",
		"act": func(): return Bench.open(g, "anvil", spot)}


func fire(g, spot: Vector2) -> Dictionary:
	return {"kind": "melt", "pos": spot, "r": 56.0, "solid": Rect2(spot + Vector2(-26, -20), Vector2(52, 22)), "verb": "плавить и чинить", "info": "железо: %d" % Yard.have(g, "iron"),
		"act": func(): return Bench.open(g, "horn", spot)}


# залатать броню или наточить оружие своим железом. "w:" — своё, "j:" — чужое из сумки или из руки, без метки — броня
func patch(g, id: String) -> bool:
	if id == "":
		return false
	if Yard.have(g, "iron") < 1 and Yard.Burrow.Grow.plus("plant") < 1:
		g._lair_say("Нужно железо: выплавь из руды или купи у кузнеца.")
		return false
	if Yard.Burrow.Grow.plus("plant") < 1:
		Yard.spend(g, {"iron": 1})
	var nm := ""
	if id.begins_with("w:"):
		g.Mettle.mend(id.substr(2))
		nm = g.WEAPONS[id.substr(2)]["name"]
	elif id.begins_with("j:"):
		var i := int(id.substr(2))
		var it: Dictionary = g.hero.weapon if i == -2 else g.hero.inv[i]
		it["dur"] = it["max"]
		nm = g.Svoe.name_of(g, it["id"], it)
	else:
		g.Suits.mend(g, id)
		nm = g.CLOTHES[id]["name"]
	g._sfx("anvil", null, 0.0)
	g._lair_say("%s: снова как новое." % nm if ":" in id else "%s: как новая." % nm)
	g._save()
	return true


func start(g, r: Dictionary, spot := Vector2.ZERO) -> bool:
	if Unlock.why(g, r) != "" or r.has("secret") and not plan or g.Talents.points < int(r.get("stars", 0)) or Yard.have(g, "iron") < int(r["iron"]) or ["wood", "stone", "copper"].any(func(q): return Yard.have(g, q) < int(r.get(q, 0))):
		return false
	# встать сбоку, чтобы заготовку было видно
	at = spot
	g.den.pos = at + Vector2(-48, 10)
	g.den.face = Vector2.RIGHT
	work = {"id": r["id"], "temper": r.has("temper"), "make": r.has("make"), "suit": r.has("suit"), "armor": r.has("armor"), "stars": int(r.get("stars", 0)), "iron": int(r["iron"]), "wood": int(r.get("wood", 0)), "stone": int(r.get("stone", 0)), "copper": int(r.get("copper", 0)), "look": String(r.get("look", "")), "card": String(r.get("card", "")), "ring": 90.0, "hit": 0, "miss": 0, "flash": 0.0}
	if Kovka.fits(g, r):
		Kovka.begin(g, r)
	return true


# мастерскую улучшили: попасть легче
func slack() -> float:
	return SLACK + 3.0 * Yard.Burrow.Grow.plus("workshop")


func update(g, dt: float) -> void:
	work["flash"] = maxf(0.0, float(work["flash"]) - dt)
	if work.has("hot"):
		Kovka.update(g, dt)
		return
	if g.inp["move"].length() > 0.1:
		work = {}            # отошёл: железо цело
		return
	work["ring"] -= dt * (62.0 + 14.0 * int(work["hit"]))
	var struck: bool = g.inp["interact"] or g.inp.get("left_click", false)
	if struck:
		if not work["temper"] and not work["armor"]:
			var off := absf(float(work["ring"]) - RING)
			g.Mettle.Made.strike(work["id"], g.Mettle.Made.exact(off, 2.0, slack()) if off < slack() else 0.0)
		strike(g, absf(float(work["ring"]) - RING) < slack())
	elif work["ring"] < RING - slack() - 6.0:
		if not work["temper"] and not work["armor"]:
			g.Mettle.Made.strike(work["id"], 0.0)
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
		# заготовка треснула: пропал один кусок материала
		var lost: String = ["copper", "iron", "stone", "wood"].filter(func(q): return int(work.get(q, 0)) > 0 or q == "wood")[0]
		Yard.spend(g, {lost: mini(1, Yard.have(g, lost))})
		g.Mettle.Made.marks.erase(work["id"])
		g.den.pop("Треснуло!", at + Vector2(0, -120))
		work = {}
		g._save()
	elif work["hit"] >= HITS:
		done(g)


# выковал: материал ушёл, вещь твоя
func done(g) -> void:
	if not work.is_empty():
		var id: String = work["id"]
		Yard.spend(g, {"iron": int(work["iron"]), "wood": int(work.get("wood", 0)), "stone": int(work.get("stone", 0)), "copper": int(work.get("copper", 0))})
		var again: bool = work["temper"]
		var own: bool = work.get("make", false)
		var plates: bool = work.get("armor", false)
		var suit: bool = work.get("suit", false)
		var look: String = work.get("look", "")      # своя сборка (svoe.gd)
		var card: String = work.get("card", "")      # свой рисунок и имя (svoe_card.gd)
		var fine := made(g)      # какой вышла работа (made.gd)
		var praise: String = g.Mettle.Made.words(g, id, fine, suit, look) if fine > 0 else ""
		if int(work.get("stars", 0)) > 0:
			g.Talents.pay(int(work["stars"]))
		work = {}
		g.Skills.add(g, g.Skills.FORGE)
		if plates:
			g.Talents.armor[id] = g.Talents.lv(id) + 1
			g._sfx("quench", null, 0.0)
			g.den.pop("Укрепил: ступень %d" % g.Talents.lv(id), at + Vector2(0, -120))
			g._save()
			return
		if again:
			temper[id] = int(temper.get(id, 0)) + 1
			g.Mettle.Made.adopt(g, id)
			g._sfx("quench", null, 0.0)
			g.den.pop("Закалил: ступень %d, слот под руну открыт" % int(temper[id]), at + Vector2(0, -120))
			g._save()
			return
		if suit:
			g.clothes_own.append(id)
			g.Suits.dents.erase(id)
			_keep(g.Mettle.Made.suits, id, fine)
			g._sfx("good", null, 0.0)
			g.den.pop("Сковал: %s!" % String(g.CLOTHES[id]["name"]).to_lower(), at + Vector2(0, -120))
			if g.worn["body"] == "":      # плечи свободны: сразу надел
				g._toggle_cloth(id)
			else:
				g._lair_say("%s готова. Надень у стойки с бронёй или в сумке." % g.CLOTHES[id]["name"] if String(g.CLOTHES[id]["name"]).ends_with("а") else "%s готов. Надень у стойки с бронёй или в сумке." % g.CLOTHES[id]["name"])
			g._save()
			return
		if own:
			g._sfx("good", null, 0.0)
			var word: String = g.Tiers.made(g, id, fine, look, card)
			g.den.pop("Сабля в руке!" if g.FirstArm.made(g, id) else word, at + Vector2(0, -120))
			if praise != "":
				g._lair_say(praise + ".")
			g._save()
			return
		g.kits_own.append(id)
		g.Mettle.mend(g.KITS[id]["wid"])
		_keep(g.Mettle.Made.arms, g.KITS[id]["wid"], fine)
		g.kit = id
		g._sfx("good", null, 0.0)
		g.den.pop("Сковал: %s!" % String(g.KITS[id]["name"]).to_lower(), at + Vector2(0, -120))
		if praise != "":
			g._lair_say(praise + ".")
		g._save()


# ступень работы: бросок один, ковка показывает его, пока вор любуется вещью (kovka.gd)
func made(g) -> int:
	if work["temper"] or work.get("armor", false) or String(work["id"]).begins_with("tool_") or String(work["id"]).begins_with("picks"):
		return 0
	if not work.has("fine"):
		work["fine"] = g.Mettle.Made.roll(work["id"])
	return work["fine"]


static func _keep(d: Dictionary, id: String, n: int) -> void:
	if n > 0:
		d[id] = n
	else:
		d.erase(id)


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
	if work.has("hot"):
		return
	# раскалённая заготовка остывает к моменту удара, кольцо сжимается
	var mid := p + Vector2(0, -34)
	var ring: float = work["ring"]
	c.draw_rect(Rect2(mid + Vector2(-24, -4), Vector2(48, 7)), Color("fff0b0").lerp(Color("ff6a20"), clampf(1.0 - ring / 90.0, 0.0, 1.0)))
	c.draw_circle(mid, 30.0, Color(1.0, 0.5, 0.15, 0.18))
	c.draw_arc(mid, RING, 0.0, TAU, 40, Color(1.0, 0.95, 0.75, 0.85), slack())
	var ok := absf(ring - RING) < slack()
	c.draw_arc(mid, maxf(4.0, ring), 0.0, TAU, 48, Color("7ef0a0") if ok else Color("ff9a3a"), 5.0)
	if work["flash"] > 0.0:
		for k in 10:
			var v := Vector2.from_angle(k * TAU / 10.0 + 0.3) * (50.0 - float(work["flash"]) * 180.0)
			c.draw_rect(Rect2(mid + v, Vector2(4, 4)), Color("ffe08a"))
	for k in HITS:
		c.draw_rect(Rect2(p + Vector2(-38 + k * 20, -112), Vector2(14, 8)), Color("f4d03f") if k < int(work["hit"]) else Color("3a3048"))
	for k in int(work["miss"]):
		c.draw_rect(Rect2(p + Vector2(-38 + k * 20, -100), Vector2(14, 5)), Color("e0453a"))
