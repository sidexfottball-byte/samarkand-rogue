extends RefCounted
# Путь по городу (02.01, одобрено хозяином игры): к боссу пускают только со своей, сделанной руками экипировкой.
#   Меняла: деревянное оружие. Атаман: каменное и войлочный доспех. Пёс: медное и пластинчатый. Звездочёт: закалённое и шлем.
#   Эмир: ещё и тяжёлый панцирь. Железо и булат, как было, после отца.
# Каждую часть делают у своего мастера в своём квартале: Махалля ремесленников, караван-сарай, Биби-Ханым, Гур-Эмир.
# У мастера один короткий урок: жми E, когда кольцо легло на жёлтый круг, четыре удара.
# Только новой игре (как unlock.gd): старые сохранения пускают как раньше. Проверка: tools/gear_path_test.gd
const Talk := preload("res://talk.gd")
const Unlock := preload("res://unlock.gd")
const Places := preload("res://places.gd")
const Pix := preload("res://pix.gd")
const Pointer := preload("res://pointer.gd")
const TS := 48.0
const HITS := 4
const BEAT := 1.1               # за столько кольцо сжимается
const GOLD := Color("ffcf4a")

# оружие: 1 дерево, 2 камень, 3 медь, 4 закалённое, 5 железо
const NEED := {
	"bazaar": {"arm": 1, "armor": "", "helm": false, "who": "менялой"},
	"slums": {"arm": 2, "armor": "felt", "helm": false, "who": "атаманом"},
	"registan": {"arm": 3, "armor": "lamellar", "helm": false, "who": "зверем"},
	"observatory": {"arm": 4, "armor": "lamellar", "helm": true, "who": "звездочётом"},
	"palace": {"arm": 4, "armor": "heavy", "helm": true, "who": "эмиром"},
}
const ARMORS := ["felt", "lamellar", "heavy"]      # по возрастанию: лучшее заменяет худшее
const PIECES := {
	"felt": {"name": "войлочный доспех", "cell": "craft", "who": "Войлочник Наби", "style": "elder", "near": Vector2(3, 1),
		"cost": {"wood": 3, "coins": 60}, "words": "Атаман бьёт больно, голым не ходи. Войлок съедает удар раз в 24 секунды."},
	"lamellar": {"name": "пластинчатый доспех", "cell": "caravan", "who": "Шорник Фарид", "style": "smith", "near": Vector2(-3, 1),
		"cost": {"wood": 3, "stone": 2, "coins": 120}, "words": "Войлок зверю на один зуб. Нашьём пластины: держат удар раз в 18 секунд."},
	"helm": {"name": "шлем", "cell": "bibi", "who": "Медник Мирзо", "style": "elder", "near": Vector2(3, -1),
		"cost": {"wood": 2, "stone": 2, "coins": 150}, "words": "Звездочёт роняет небо на голову. Шлем берёт на себя один удар раз в 30 секунд."},
	"heavy": {"name": "тяжёлый панцирь", "cell": "gur", "who": "Оружейник Хасан", "style": "smith", "near": Vector2(-3, -1),
		"cost": {"wood": 4, "stone": 4, "coins": 250}, "words": "Эмир рубит насмерть. Панцирь даёт лишнее сердце и держит удар раз в 7 секунд. Бежать в нём тяжелее."},
}
const ARM_TEXT := {
	1: "деревянное оружие (наковальня в логове)",
	2: "каменное оружие (наковальня в логове)",
	3: "медное оружие (мастерская в логове: горн и наковальня)",
	4: "закалённое оружие (наковальня в логове)",
}
const RES := {"wood": "дерево", "stone": "камень", "coins": "монеты"}

static var force := false         # для проверки
static var work := {}             # идёт ковка у мастера: {id, hits, at}
static var helm_at := 0.0
static var told := -99.0


static func on(g) -> bool:
	return (force or Unlock.gated(g)) and not g.foreign and not g.net.swapped and not g.net.with_friend()


static func made(g, id: String) -> bool:
	var d = g.story.get("gear")
	return d is Dictionary and bool(d.get(id, false))


static func _mark(g, id: String) -> void:
	if not g.story.get("gear") is Dictionary:
		g.story["gear"] = {}
	g.story["gear"][id] = true


# из чего вещь: 1 дерево, 2 камень, 3 медь, 5 железо
static func _tier(g, it: Dictionary) -> int:
	var id := String(it.get("id", ""))
	if id.begins_with("tool_") or id.begins_with("picks") or not g.WEAPONS.has(id):
		return 0
	var m: String = g.Svoe.mat(g, id, it) if g.Svoe.mine(g, it) else g.Tiers.mat(id)
	return int({"wood": 1, "stone": 2, "copper": 3}.get(m, 5))


# лучшее своё оружие, что сейчас при себе
static func rank(g) -> int:
	var best := 0
	for it in g.hero.inv + [g.hero.weapon]:
		if not it is Dictionary or not g.Mettle.forged(it):
			continue
		best = maxi(best, _tier(g, it))
	for k in g.kits_own:
		if g.KITS[k].get("forged", false) and not g.KITS[k].get("relic", false):
			best = 5
	for id in g.smithy.own(g):
		if int(g.smithy.temper.get(id, 0)) > 0:
			best = maxi(best, 4)
	if best > int(g.story.get("arm_best", 0)):
		g.story["arm_best"] = best
	return best


# медь и закалку второй раз не достать: кто однажды сделал и потерял, тому хватит любого своего
static func _armed(g, need: int) -> bool:
	var now := rank(g)
	return now >= need or need >= 3 and now >= 1 and int(g.story.get("arm_best", 0)) >= need


static func _armored(g, need: String) -> bool:
	if need == "":
		return true
	return ARMORS.slice(ARMORS.find(need)).any(func(id): return made(g, id))


# чего не хватает: "arm" и/или части доспеха, по порядку
static func lacks(g, key: String) -> Array:
	if not on(g) or not NEED.has(key) or g.Bosses.beaten.has(key):
		return []
	var n: Dictionary = NEED[key]
	var out := []
	if not _armed(g, n["arm"]):
		out.append("arm")
	if not _armored(g, n["armor"]):
		out.append(n["armor"])
	if n["helm"] and not made(g, "helm"):
		out.append("helm")
	return out


static func words(g, key: String, what: String) -> String:
	if what == "arm":
		var chest: bool = g.stock_inv.any(func(it): return it is Dictionary and g.Mettle.forged(it) and _tier(g, it) >= NEED[key]["arm"])
		return "своё оружие из сундука в логове (возьми с собой)" if chest else ARM_TEXT[NEED[key]["arm"]]
	var p: Dictionary = PIECES[what]
	return "%s (%s, квартал «%s»)" % [p["name"], p["who"], g.DTEXT[p["cell"]]["name"]]


# строка цели: первое, чего не хватает; "" — всё готово
static func goal(g, key: String) -> String:
	var l := lacks(g, key)
	return "" if l.is_empty() else "Перед %s сделай: %s" % [NEED[key]["who"], words(g, key, l[0])]


# куда вести стрелку; INF — всё готово
static func spot(g, key: String) -> Vector2:
	var l := lacks(g, key)
	if l.is_empty() or g.town == null:
		return Vector2.INF
	if l[0] == "arm":
		return g.Road.home(g)
	var p: Dictionary = PIECES[l[0]]
	var c: Dictionary = g.town.cell_of(p["cell"])
	for q in c.get("props", []):
		if q["name"] == "gear_master":
			return q["pos"]
	return c["start"] * TS


# у входа в зал: true — не пущу, и сказано почему. again — спросил сам, повторить сразу
static func stop(g, key: String, again := false) -> bool:
	var l := lacks(g, key)
	if l.is_empty():
		return false
	if again or g.time - told > 25.0 or g.time < told:
		told = g.time
		var list := "; ".join(l.map(func(w): return words(g, key, w)))
		Talk.open(g, null, "С пустыми руками не ходи", "smith", "Перед %s сделай сам: %s." % [NEED[key]["who"], list], [{"t": "Понял", "act": func(): return ""}])
	return true


# вошёл в зал: лучшее из своего надевается само
static func dress(g) -> void:
	if not on(g):
		return
	var worn: String = g.Suits.on(g)
	for k in range(ARMORS.size() - 1, -1, -1):
		var id: String = ARMORS[k]
		if made(g, id) and not g.Suits.broken(id):
			if worn == "" or worn in ARMORS and ARMORS.find(worn) < k:
				g.Suits.take(g, id)
			return


# шлем берёт на себя удар раз в 30 секунд
static func helm(g) -> bool:
	if not made(g, "helm") or g.time < helm_at and helm_at - g.time <= 30.0:
		return false
	helm_at = g.time + 30.0
	g._clash(g.hero.pos + Vector2.UP * 60.0, -PI / 2.0)
	g._float("Шлем", g.hero.pos + Vector2(-24, -110), Color("ffd45a"))
	return true


# ---------- мастера ----------

static func fill(g, cell: String) -> void:
	for id in PIECES:
		var p: Dictionary = PIECES[id]
		if p["cell"] != cell:
			continue
		var at := _free(g, g.town.cell_of(cell)["start"] - g.build_off + p["near"])
		var q: Dictionary = Places._use(g, "gear_master", at.x, at.y, [[Vector2(0, -8), 18.0]], p["who"], func(gm, o): use(gm, o))
		q["piece"] = id
		q["draw"] = func(c, o): _draw(g, c, o)


static func _fits(g, v: Vector2) -> bool:
	var p: Vector2 = (v + g.build_off) * TS
	var t: Vector2i = g.lvl.tile_of(p)
	for x in range(-1, 2):
		for y in range(-1, 2):
			if not g.lvl.is_floor(t.x + x, t.y + y):
				return false
	if g.props.any(func(q): return not q.get("gone", false) and q["pos"].distance_to(p) < 78.0):
		return false
	return not g.enemies.any(func(e): return e.type == "merchant" and e.pos.distance_to(p) < 90.0) and not g.houses.doors.any(func(q): return q["at"].distance_to(p) < 100.0)


# ближайшее свободное место у входа в квартал
static func _free(g, near: Vector2) -> Vector2:
	var best := near
	var far := 999.0
	for x in range(-12, 13):
		for y in range(-9, 10):
			var v := near + Vector2(x, y)
			if v.distance_to(near) < far and _fits(g, v):
				far = v.distance_to(near)
				best = v
	return best


static func use(g, o: Dictionary) -> void:
	var id: String = o["piece"]
	var p: Dictionary = PIECES[id]
	if work.get("id", "") == id:
		strike(g, _good(g))
		return
	if not on(g):
		_open(g, p, "Заходи, когда понадобится доспех.", [])
		return
	if made(g, id) and (id == "helm" or not g.Suits.broken(id)):
		_open(g, p, "Своя работа сидит ладно. Носи.", [])
		if id != "helm" and g.Suits.on(g) != id:
			g.Suits.take(g, id)
		return
	var cost := ", ".join(p["cost"].keys().map(func(r): return "%s %d" % [RES[r], p["cost"][r]]))
	var say: String = "%s Сделаем вместе: жми E, когда кольцо ляжет на жёлтый круг, и так четыре раза. Нужно: %s." % [p["words"], cost]
	_open(g, p, say, [{"t": "Делать: %s" % p["name"], "act": func():
		var lack := _lack(g, p)
		if lack != "":
			return "Не хватает: %s. Дерево рубят, камень бьют из валунов, монеты добывают сам знаешь как." % lack
		work = {"id": id, "hits": 0, "at": o["pos"]}
		return ""}])


static func _open(g, p: Dictionary, say: String, opts: Array) -> void:
	Talk.open(g, null, p["who"], p["style"], say, opts + [{"t": "Потом" if not opts.is_empty() else "Понял", "act": func(): return ""}])


static func _lack(g, p: Dictionary) -> String:
	var out := []
	for r in p["cost"]:
		var have: int = g.Yard.have(g, r)
		if have < int(p["cost"][r]):
			out.append("%s %d" % [RES[r], int(p["cost"][r]) - have])
	return ", ".join(out)


static func _ring(g) -> float:
	return lerpf(48.0, 8.0, fposmod(g.time, BEAT) / BEAT)


static func _good(g) -> bool:
	return absf(_ring(g) - 18.0) < 9.0


static func strike(g, good: bool) -> void:
	if work.is_empty():
		return
	var at: Vector2 = work["at"]
	if not good:
		g._sfx("scrape", null, 0.0)
		g._float("Рано!", at + Vector2(-24, -96), Color("ff9a7a"))
		return
	work["hits"] += 1
	g._sfx("anvil", null, 0.0)
	g.juice.dust(at, 4)
	if work["hits"] < HITS:
		return
	var id: String = work["id"]
	work = {}
	var p: Dictionary = PIECES[id]
	if _lack(g, p) != "":
		return
	g.Yard.spend(g, p["cost"])
	_mark(g, id)
	g._sfx("good", null, 0.0)
	g._float("Готово: %s!" % p["name"], g.hero.pos + Vector2(-90, -120), GOLD)
	if id != "helm":
		if not id in g.clothes_own:
			g.clothes_own.append(id)
		g.Suits.dents.erase(id)
		g.Suits.take(g, id)
	else:
		g._say("Шлем сделан своими руками: раз в 30 секунд берёт удар на себя.", 5.0)
	g._save()


static func _draw(g, c: CanvasItem, o: Dictionary) -> void:
	var at: Vector2 = o["pos"]
	g.streets.person(c, "smith", at + Vector2(-34, -6), Vector2.RIGHT, g.time, false)
	Pix.shadow(c, at + Vector2(0, -2), 28.0, 0.4)
	Pix.spr(c, "table", at, 3)
	if not work.is_empty() and work["id"] == o["piece"]:
		if g.hero.pos.distance_to(at) > 130.0:      # ушёл: начнёт заново, материал цел
			work = {}
			return
		var m := at + Vector2(0, -74)
		c.draw_circle(m, 52.0, Color(0, 0, 0, 0.55))
		c.draw_arc(m, 18.0, 0.0, TAU, 32, GOLD, 7.0)
		c.draw_arc(m, _ring(g), 0.0, TAU, 40, Color("fff4d0") if _good(g) else Color("c88a5a"), 3.0)
		var f := ThemeDB.fallback_font
		c.draw_string(f, m + Vector2(-60, -60), "E — удар %d из %d" % [work["hits"] + 1, HITS], HORIZONTAL_ALIGNMENT_CENTER, 120.0, 15, Color("ffe9a0"))
	elif on(g):
		if g.Road.left(g).any(func(id): return o["piece"] in lacks(g, String(id).get_slice(":", 1))):
			Pointer.over(c, at + Vector2(0, -40), "E", g.time)
