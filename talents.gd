extends RefCounted
# Очки талантов. Даются за выполненные новый уровень (skills.gd), цели, боссов и каждый новый ярус подземелья, при смерти не пропадают.
# Внизу, на привале, тратятся у Бобо Собира (stars.gd): купленное лежит в below.
# Тратятся дома: на себя у стола мастера (den.gd, UPGRADES), на оружие и броню у наковальни (smithy.gd, ещё и железо).
const Goals := preload("res://goals.gd")
const Bosses := preload("res://bosses.gd")
const GOAL := 1
const BOSS := 2
const FLOOR := 1
const TOP := 3                    # ступеней у брони
const STEP := [1, 1, 2]           # талантов за ступень оружия или брони
const BARE := [60.0, 42.0, 30.0]  # броня без пластин: раз во сколько секунд держит удар на своей ступени
const TINT := Color("7fe3e6")

static var points := 0
static var got := {}              # за что уже дали
static var deepest := 0           # самый глубокий ярус
static var armor := {}            # броня -> ступень
static var below := {}            # что куплено у Бобо Собира: имя -> ступень
static var spent := false         # хоть раз тратил: подсказка больше не нужна


static func data() -> Dictionary:
	return {"points": points, "got": got.keys(), "deepest": deepest, "armor": armor, "below": below, "spent": spent}


static func restore(d) -> void:
	points = 0
	got = {}
	deepest = 0
	armor = {}
	below = {}
	spent = false
	if not d is Dictionary:
		return
	points = clampi(_int(d.get("points", 0)), 0, 999)
	deepest = clampi(_int(d.get("deepest", 0)), 0, 999)
	spent = d.get("spent", false) is bool and d.get("spent", false)
	if d.get("got") is Array:
		for k in d["got"]:
			got[str(k)] = true
	if d.get("below") is Dictionary:
		for id in d["below"]:
			var k := clampi(_int(d["below"][id]), 0, TOP)
			if k > 0:
				below[str(id)] = k
	if d.get("armor") is Dictionary:
		for id in d["armor"]:
			var n := clampi(_int(d["armor"][id]), 0, TOP)
			if n > 0:
				armor[str(id)] = n


static func _int(v) -> int:
	return int(v) if v is float or v is int else 0


# старое сохранение: за уже сделанное очки сразу. Возвращает, сколько дали
static func settle(g) -> int:
	var n := 0
	for id in FEATS:
		if feat(g, id):
			n += _once("g:" + id, GOAL)
	for key in Bosses.beaten:
		n += _once("b:" + key, BOSS)
	if Goals.Way.been:
		deepest = maxi(deepest, 1)
		n += FLOOR
	points += n
	return n


# дела, за которые даётся талант: раньше это были цели под часами
const FEATS := ["deep", "rune", "dev", "vault:bazaar", "boss:bazaar", "vault:slums", "boss:slums", "sneak:feast", "vault:registan", "boss:registan", "vault:observatory", "boss:observatory", "vault:palace", "boss:palace", "farm:dig", "farm:land", "farm:garden", "farm:crop", "farm:sell", "farm:tree", "farm:fruit"]


static func feat(g, id: String) -> bool:
	if id in g.Goals.paid:      # старое сохранение: за эту цель уже платили
		return true
	var key := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"vault": return g.Vaults.got.has(key)
		"sneak": return g.Sneaks.got.has(key)
		"boss": return Bosses.beaten.has(key) or key == "palace" and String(g.story.get("ending", "")) != ""
		"farm":
			if key == "land":
				return not g.Yard.own(g).is_empty()
			return g.Supply.built(g, "garden") if key == "garden" else g.Supply.did.has(key)
	match id:
		"deep": return Goals.Way.been
		"rune": return not g.runes.body.is_empty() or g.runes.arms.values().any(func(a): return not a.is_empty())
		"dev": return Goals.dev
	return false


static func _once(key: String, n: int) -> int:
	if got.has(key):
		return 0
	got[key] = true
	return n


static func tick(g) -> void:
	if g.net.swapped or g.foreign or g.lvl.key == "school":
		return
	var n := 0
	for id in FEATS:
		if not got.has("g:" + id) and feat(g, id):
			n += _once("g:" + id, GOAL)
	for key in Bosses.beaten:
		n += _once("b:" + key, BOSS)
	if g.lvl.key == "deep" and g.deep.floor_n > deepest:
		n += (g.deep.floor_n - deepest) * FLOOR
		deepest = g.deep.floor_n
	if n > 0:
		points += n
		g._sfx("good", null, -3.0)
		g.Skills.add(g, n * g.Skills.TALENT)
		g._float("+%d %s" % [n, word(n)], g.hero.pos + Vector2(-44, -112), TINT)


static func word(n: int) -> String:
	if n % 10 == 1 and n % 100 != 11:
		return "талант"
	return "таланта" if n % 10 in [2, 3, 4] and not n % 100 in [12, 13, 14] else "талантов"


static func pay(n: int) -> bool:
	if points < n:
		return false
	points -= n
	spent = true
	return true


# ---------- броня ----------

static func lv(id: String) -> int:
	return int(armor.get(id, 0))


# раз во сколько секунд броня держит удар; 0 — не держит. Каждая ступень на 15% чаще
static func plate(id: String, base: float) -> float:
	var n := lv(id)
	if n == 0:
		return base
	return base * (1.0 - 0.15 * n) if base > 0.0 else BARE[n - 1]


# своя броня, которую можно укрепить: сперва надетая
static func suits(g) -> Array:
	var on: String = g.Suits.on(g)
	var out: Array = g.clothes_own.filter(func(id): return g.Suits.KINDS.has(id) and id != on)
	return ([on] if on in g.clothes_own else []) + out


# ---------- вид ----------

# восьмиконечная звезда, как в изразцах
static func star(c: CanvasItem, at: Vector2, r: float, tint := TINT) -> void:
	for grow in [2.0, 0.0]:
		var col := Color(0.05, 0.06, 0.1) if grow > 0.0 else tint
		for turn in [0.0, PI / 4.0]:
			var q := PackedVector2Array()
			for k in 4:
				q.append(at + Vector2.from_angle(turn + k * PI / 2.0) * (r + grow))
			c.draw_colored_polygon(q, col)
	c.draw_circle(at, r * 0.34, Color("fff3c8"))
