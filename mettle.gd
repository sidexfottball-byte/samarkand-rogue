extends RefCounted
# Атака и прочность: у каждого оружия свои (26.12, его слова: «у каждого оружия свой уровень прочности и свой уровень атаки»).
# Атака видна десятками: 22 — это 2 жизни сразу, а остаток копится на враге, и каждый пятый такой удар снимает лишнюю жизнь.
# Чужое (стража, прилавок, трофеи) ломается насовсем, его прочность лежит на самой вещи (dur, max).
# Своё, кованое, закалённое и клинки с вязью не пропадают: стёрлось до нуля — затупилось, бьёт вполовину, пока не наточишь.
# Точат: свой горн (железо), кузнец Равшан и кузнец на привале (монеты).
const ATK := {
	"halberd": 29, "scatter": 13, "crossbow": 36, "warhammer": 39, "sickle": 16, "matchlock": 56, "shamshir": 27,
	"my_pchak": 23, "my_axe": 37, "my_mace": 28, "my_spear": 33, "bulat": 38, "sling": 11, "kit_sabre": 22, "dagger": 12,
	"spear": 23, "mace": 34, "sabre": 24, "bow": 21, "axe": 35, "pchak": 20, "shield": 10,
	"blade_pchak": 35, "blade_sabre": 46, "blade_star": 39, "blade_zinda": 25,
	"whip": 13, "flail": 26, "twin": 14, "kard": 25, "kisten": 27, "staff": 15, "chekan": 28, "claws": 17, "fist": 10,
	"zulfikar": 38, "chakra": 23, "throwing": 12, "fire_pot": 18, "blowpipe": 11, "war_fan": 16,
	"wood_dagger": 10, "stone_dagger": 11, "wood_sabre": 14, "stone_sabre": 20, "wood_spear": 13, "stone_spear": 21, "wood_mace": 23, "stone_mace": 31,
	"wood_axe": 24, "stone_axe": 32, "wood_twin": 10, "stone_twin": 12, "wood_flail": 15, "stone_flail": 22,
	"copper_dagger": 12, "copper_sabre": 22, "copper_spear": 22, "copper_mace": 33, "copper_axe": 34,
	"akinak": 18, "orlat": 31, "mahayra": 29, "gurz": 35, "baktra": 33,
}
# сколько попаданий держит своё. Чего здесь нет, то втрое крепче чужого такого же
const LIFE := {"dagger": 90, "sling": 95, "kit_sabre": 110, "halberd": 130, "scatter": 60, "crossbow": 75, "warhammer": 150, "sickle": 85, "matchlock": 50, "shamshir": 120,
	"my_pchak": 125, "my_axe": 140, "my_mace": 160, "my_spear": 115, "bulat": 200, "blade_pchak": 180, "blade_sabre": 210, "blade_star": 240, "blade_zinda": 180,
	"akinak": 95, "orlat": 120, "mahayra": 105, "gurz": 135, "baktra": 125}
const Made := preload("res://made.gd")      # качество своей ковки
const DULL := 0.2            # отсюда предупреждаем

static var spare := 0        # поправка к цифре над врагом: на сколько десятых удар был больше или меньше снятого
static var worn := {}        # своё оружие -> сколько ударов уже сделало


static func data() -> Dictionary:
	return worn


static func restore(d) -> void:
	worn = {}
	if d is Dictionary:
		for id in d:
			if ATK.has(id) and (d[id] is float or d[id] is int) and int(d[id]) > 0:
				worn[id] = clampi(int(d[id]), 1, life(id))


static func life(wid: String) -> int:
	return Made.more(plain(wid), int(Made.arms.get(wid, 0)))


static func plain(wid: String) -> int:
	return int(LIFE.get(wid, maxi(20, int(load("res://game.gd").WEAPONS[wid]["max"]) * 3)))


static func left(wid: String) -> int:
	return maxi(0, life(wid) - int(worn.get(wid, 0)))


# имя вещи: комплект из логова (KITS) или само оружие
static func wid(g, id: String) -> String:
	return String(g.KITS[id]["wid"]) if g.KITS.has(id) else id


# что в руке прямо сейчас
static func hand(g) -> String:
	if g._blade_active():
		return g.hero.blade_on
	return String(g.hero.weapon["id"]) if g._stolen_active() else String(g.KITS[g.kit]["wid"])


# в руке своё: оно тупится, а не ломается
static func own(g) -> bool:
	return not g._stolen_active() or g.runes.mine(g, g.hero.weapon["id"])


# 0..1 для полоски
static func part(g) -> float:
	var w := hand(g)
	if own(g):
		return float(left(w)) / float(life(w)) if ATK.has(w) and w != "fist" else 1.0
	return clampf(float(g.hero.weapon["dur"]) / maxf(1.0, float(g.hero.weapon.get("max", g.hero.weapon["dur"]))), 0.0, 1.0)


static func dull(g) -> bool:
	return left(hand(g)) <= 0 if own(g) else g.Svoe.mine(g, g.hero.weapon) and int(g.hero.weapon["dur"]) <= 0


# её рисунок и имя (svoe_card.gd)
static func card(g) -> String:
	return g.Svoe.card(g.hero.weapon) if look(g) != "" else ""


# сборка того, что в руке: "" — обычная вещь
static func look(g) -> String:
	return g.Svoe.of(g.hero.weapon) if g._stolen_active() and g.Svoe.mine(g, g.hero.weapon) else ""


# ---------- удар ----------

# сколько снять на самом деле. Считается для ударов и выстрелов вора: пинок, огонь и питомцы сюда не относятся
static func hit(g, e, dmg: int) -> int:
	spare = 0
	if g.fx.by == "" or g.runes.deep or g.runes.alien or dmg <= 0 or g.net.swapped:
		return dmg
	if dull(g):
		return maxi(1, (dmg + 1) / 2)
	var part_ := int(ATK.get(hand(g), 10)) % 10 + Made.atk(g, hand(g), Made.held(g, hand(g)), look(g))
	var more := chip(e, part_)
	spare = part_ - more * 10
	return dmg + more


# цифра над врагом в тех же десятках, что и «удар» у оружия
static func shown(dmg: int) -> String:
	return "-%d" % maxi(1, dmg * 10 + spare)


# десятые доли удара копятся на враге: набралась целая — снимается
static func chip(e, tenths: int) -> int:
	e.chip += tenths
	var n: int = e.chip / 10
	e.chip -= n * 10
	return n


# своё оружие попало: стёрлось на один удар
static func wear(g) -> void:
	var w := hand(g)
	if w == "fist" or not ATK.has(w) or g.lvl == null or g.lvl.key == "school" or left(w) <= 0:
		return
	Made.adopt(g, w)
	worn[w] = int(worn.get(w, 0)) + 1
	var nm: String = g.WEAPONS[w]["name"]
	if left(w) == 0:
		g._sfx("scrape", null, 0.0)
		g._float("Затупилось!", g.hero.pos + Vector2(-50, -118), Color("ff9a7a"))
		g._say("%s: оружие затупилось и бьёт вполовину. Наточи в своём горне или у кузнеца." % nm, 6.0)
	elif left(w) == int(life(w) * DULL):
		g._say("%s скоро затупится: осталось %d. Наточи в своём горне или у кузнеца." % [nm, left(w)], 5.0)


static func mend(id: String) -> void:
	worn.erase(id)


# ---------- слова ----------

# с закалкой: каждая ступень даёт ещё целую жизнь
static func power(g, w: String, it = null) -> int:
	var n := int(g.smithy.temper.get(w, 0)) if not g.KITS.has(w) or String(g.KITS[w]["wid"]) == w or g._stolen_active() else 0
	for id in g.KITS:
		if String(g.KITS[id]["wid"]) == w:
			n = maxi(n, int(g.smithy.temper.get(id, 0)))
	return int(ATK.get(w, 10)) + 10 * n + Made.atk(g, w, maxi(Made.of(it), int(Made.arms.get(w, 0)) if not it is Dictionary or g.runes.mine(g, w) else 0), g.Svoe.of(it) if g.Svoe.mine(g, it) else "")


# «удар 22 · прочность 88 из 110». it — чужая вещь со своей прочностью
static func about(g, w: String, it = null) -> String:
	if it is Dictionary and not g.runes.mine(g, w):
		if int(it["dur"]) <= 0:
			return "удар %d · затупилось, наточи%s" % [power(g, w, it), _made(Made.of(it))]
		return "удар %d · прочность %d из %d%s" % [power(g, w, it), int(it["dur"]), int(it.get("max", it["dur"])), _made(Made.of(it))]
	return "удар %d · %s%s" % [power(g, w, it), "затупилось, наточи" if left(w) <= 0 else "прочность %d из %d" % [left(w), life(w)], _made(maxi(Made.of(it), int(Made.arms.get(w, 0))))]


static func _made(n: int) -> String:
	return " · " + String(Made.NAMES[n]).to_lower() if n > 0 else ""


# для книги рецептов и стойки: каким выйдет
static func fresh(g, w: String, mine: bool) -> String:
	return "Удар %d, прочность %d" % [int(ATK.get(w, 10)), life(w) if mine else g.FoeArms.dur(g, w)]


# ---------- точить ----------

# что из своего стёрлось: сперва то, что в руке, потом самое тупое
static func blunt(g) -> Array:
	var out: Array = g.smithy.own(g).map(func(id): return wid(g, id)).filter(func(w): return worn.has(w))
	var now := hand(g)
	if own(g) and worn.has(now) and not now in out:
		out.append(now)
	var uniq := []
	for w in out:
		if not w in uniq:
			uniq.append(w)
	uniq.sort_custom(func(a, b): return a == now or b != now and float(left(a)) / life(a) < float(left(b)) / life(b))
	return uniq


# строка для кузнеца: {} — точить нечего. full — цена с нуля до новой
static func offer(g, full: float) -> Dictionary:
	var it = g.hero.weapon
	if it != null and it.has("max") and int(it["dur"]) < int(it["max"]) and not g.runes.mine(g, it["id"]):
		return {"t": "Наточить: %s, прочность %d из %d" % [g.Svoe.low(g, it["id"], it), int(it["dur"]), int(it["max"])], "price": maxi(5, int(ceil(full * (1.0 - float(it["dur"]) / float(it["max"]))))), "act": func(): it["dur"] = it["max"]}
	for w in blunt(g):
		return {"t": "Наточить: %s, прочность %d из %d" % [String(g.WEAPONS[w]["name"]).to_lower(), left(w), life(w)], "price": maxi(5, int(ceil(full * (1.0 - float(left(w)) / float(life(w)))))), "act": func(): mend(w)}
	return {}
