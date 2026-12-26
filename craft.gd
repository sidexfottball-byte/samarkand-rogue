extends RefCounted
# Квартал мастеров. Фишка: шлюз на Сиабе. Открыт — мельницы ревут и глушат шаги.
# Закрыт — колёса стоят, тихо, зато открывается тайник мельника на берегу у среднего колеса.
# Ловушка: рассыпанные угли у казны цеха.
const TS := 48.0
const Places := preload("res://places.gd")
const Tricks := preload("res://tricks.gd")
const ROAR := 760.0          # докуда слышно мельницу


static func add(g) -> void:
	Tricks.wonder(g, "kiln", 30.0, 4.9)
	if g._is_day():      # бронники на улице мастеров
		g._trade_stall(34.0, 21.4, {"name": "Бронник Саид", "style": "smith", "goods": ["a_heavy", "a_spike", "a_mirror"]})
		g._trade_stall(39.6, 25.6, {"name": "Кожевник Юнус", "style": "elder", "goods": ["a_pocket", "a_black", "a_felt", "skin"]})
	for v: Vector2 in [Vector2(13.6, 6.9), Vector2(13.9, 8.5), Vector2(15.3, 9.3)]:
		Tricks.coals(g, v.x, v.y)
	for v: Vector2 in [Vector2(5.4, 9.0), Vector2(6.6, 15.0), Vector2(17.0, 12.0)]:
		Tricks.iron(g, v.x, v.y)
	var wheels: Array = g.props.filter(func(p): return p["name"] == "mill")
	wheels = wheels.filter(func(p): return p["pos"].distance_to((Vector2(32, 36) + g.build_off) * TS) < 1400.0)
	var gate := Places._use(g, "sluice", 24.0, 34.6, g._circ(14), "Закрыть шлюз", turn)
	gate["open"] = true
	gate["draw"] = func(c, p): preload("res://pix.gd").spr(c, "sluice", p["pos"], 3, 1 if p["open"] else 0)
	gate["wheels"] = wheels
	for w in wheels:
		w["gate"] = gate
		w["draw"] = func(c, p): preload("res://pix.gd").spr(c, "mill", p["pos"], 3, int(g.time * 14.0) % preload("res://pix.gd").Props.count("mill", 4) if gate["open"] else 0)
	# тайник на берегу у среднего колеса, не в воде: пока шлюз открыт, его заливает и не видно
	var box := Places._chest(g, 35.9, 34.3, "Тайник мельника", 85, 2)
	box["kind"] = "deco"
	box["gone"] = true
	gate["box"] = box


static func turn(g, gate: Dictionary) -> void:
	gate["open"] = not gate["open"]
	gate["label"] = "Закрыть шлюз" if gate["open"] else "Открыть шлюз"
	g._sfx("lever", gate["pos"], 4.0)
	g._sfx("dive", gate["pos"], -4.0)
	var box: Dictionary = gate["box"]
	if not box["taken"]:
		box["gone"] = gate["open"]
		box["kind"] = "deco" if gate["open"] else "chest"
	if not gate["open"]:
		g._float("Тихо...", gate["pos"] + Vector2(-30, -80), Color("9ad0ec"))
		# мельник кричит, что вода встала: ближний дозорный идёт смотреть
		g._noise(gate["pos"], 7.0)


static func update(g, _dt: float) -> void:
	for p in g.props:
		if p["name"] == "mill" and p.has("gate") and p["gate"]["open"]:
			if g.hero.pos.distance_to(p["pos"]) < ROAR:
				g.hero.hush = minf(g.hero.hush, 0.12)
			if randf() < 0.25:
				g._fx_burst(p["pos"] + Vector2(randf_range(-40, 40), -6), 1, Color("cfeefc"), 90.0, 0.4)
