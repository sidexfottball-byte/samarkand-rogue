extends RefCounted
# Платок на лицо: X. Нужен там, где вора знают: в своём квартале, у своего двора и где соседи с ним здороваются.
# Без него шум и погоня в таком месте роняют славу лавки и доверие соседей. В чужом конце города или глухой ночью можно и без него.
# Днём человек в платке сам как улика: стража хватает на вид. За дела в платке розыск растёт медленнее.
static var on := false
static var clean := true            # за вылазку без платка не светился
static var paid := {}               # где уже опозорился в этот день


static func fresh() -> void:
	on = false
	clean = true
	paid = {}


static func known(g, id: String) -> bool:
	return id == "home" or int(g.houses.trust.get(id, 0)) > 0 or g.Yard.lots.any(func(l): return l["cell"] == id)


static func dark(g) -> bool:
	return g.clock > g.DUSK_END + 60.0 or g.clock < g.DAWN_END * 0.5


# днём платок на лице — уже повод
static func odd(g) -> bool:
	return on and g._is_day() and not g.houses.on and g.town != null


static func toggle(g) -> void:
	on = not on
	g._sfx("rustle", null, -2.0)
	if on:
		g._float("Лицо закрыто", g.hero.pos + Vector2(-50, -110), Color("9fc8e8"))
		if g._is_day():
			g._say("Днём в платке стража хватает на вид. Он для ночи и для своего квартала.", 4.0)
	else:
		g._float("Лицо открыто", g.hero.pos + Vector2(-50, -110), Color("ffe0b0"))


static func update(g) -> void:
	if g.inp.get("mask", false) and g.town != null and not (g.streets.event_time > 0.0 and g.hero.pos.distance_to(g.streets.event_pos) < 80.0) and g.hero.trade == null and g.hero.hide == null:
		toggle(g)
	if g.town == null or not g.ever_chase and not g.wanted or on:
		return
	if not (g.wanted or g.enemies.any(func(e): return e.state == "chase" and not e.dead and not e.gang and not e.far)):
		return
	clean = false
	var id: String = g.lvl.key
	if g.Dress.Plain.fits(g) or paid.get(id, -1) == g.day_n or not known(g, id) or dark(g) and id != "home":
		return
	paid[id] = g.day_n
	g.houses.trust[id] = maxi(-5, int(g.houses.trust.get(id, 0)) - 1)
	for l in g.Yard.lots:
		l["shop"]["rep"] = maxf(0.0, float(l["shop"]["rep"]) - 6.0)
	g._say("Тебя тут знают в лицо: соседи шепчутся%s. Платок на лицо: X." % ("" if g.Yard.lots.is_empty() else ", слава лавки упала"), 5.0)


static func gold_k() -> float:
	return 0.6 if clean and on else 1.0
