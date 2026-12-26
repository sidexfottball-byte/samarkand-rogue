extends RefCounted
# Торг по времени года. Зимой фруктов нет: вместо них сухофрукты, орехи и солёная рыба, на прилавках тулупы и мех,
# половина прохожих сидит дома, а кое-кто из торговцев закрыл лавку до весны. Летом еда на прилавке чаще несвежая.
const SHUT := ["Ножовщик из Чуста", "Сабельник Искандар", "Шёлковник Мирзо"]
const SWAP := {"melon": "quruq", "grapes": "yongoq"}
const STOCK := {
	"Дильноза-опа": ["quruq", "yongoq", "non"], "Зухра-опа": ["samsa", "yongoq", "tuzbaliq"], "Ошпаз Бахтиёр": ["shurpa", "plov", "baliq", "non"],
	"Пряничная Саодат": ["spice", "chai", "yongoq", "quruq"], "Ткач Шерзод": ["a_postin", "karakul", "atlas"], "Кожевник Юнус": ["a_postin", "a_felt", "a_pocket", "skin"],
	"Халвачи Навруз": ["yongoq", "quruq", "spice"]}
const FOOD_UP := 1.25        # зимой еда дороже


const NEWS := ["Весна: снег сошёл, лавки открылись. Сажай огород.", "Лето: жара на 6 дней. Пить хочется чаще, еда портится почти вдвое быстрее: спасает яхчал со льдом.",
	"Осень. Через 4 дня зима: запаси еду, шерсть и тулуп.", "Зима на 6 дней! Следи за полоской «Тепло». Тулуп продают ткач Шерзод на Базаре и кожевник Юнус у мастеров."]
static var seen := -1        # о каком времени года уже сказано


# новое время года: один раз сказать, что теперь иначе
static func tick(g) -> void:
	var s: int = g.season()
	if s == seen or g.autotest or g.scn or g.lvl != null and g.lvl.key == "school":
		return
	var first := seen < 0
	seen = s
	if first and s != 3:
		return
	if g.mode == "lair":
		g._lair_say(NEWS[s])
	else:
		g._say(NEWS[s], 8.0)


static func on(g) -> bool:
	return g.season() == 3 and g.lvl.key != "school"


static func closed(g, id: String) -> bool:
	return on(g) and id in SHUT


# что лежит у торговца сегодня. Чужой список не трогаем: отдаём свой
static func stock(g, d: Dictionary) -> Dictionary:
	if not on(g) or not d.has("goods"):
		return d
	var out := d.duplicate(true)
	if STOCK.has(d.get("first", d.get("name", ""))):
		out["goods"] = STOCK[d.get("first", d["name"])].duplicate()
		return out
	var list := []
	for id in d["goods"]:
		var q: String = SWAP.get(id, id)
		if not q in list:
			list.append(q)
	out["goods"] = list
	return out


static func shut(g, x: float, y: float, d: Dictionary) -> void:
	var p: Dictionary = g._prop("stall", x, y, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, "use", {"def": d, "time": 0.0})
	p.merge({"shut": 1, "label": "Лавка закрыта до весны", "goods": [], "m": null, "disc": {}, "use": func(gm, _p): gm._say("%s зимой не торгует. До весны: %s." % [d["name"], gm.Cellar.days(gm.Seasons.left(gm.day_n))], 4.0)}, true)


# несвежее на прилавке
static func stale(g, day: bool) -> float:
	return (0.15 if day else 0.35) * [1.0, 1.7, 1.0, 0.3][g.season()]


static func folk(g, n: int) -> int:
	return ceili(n * 0.5) if on(g) else n


static func price(g, id: String) -> float:
	return FOOD_UP if on(g) and g.GOODS[id]["kind"] == "food" else 1.0
