extends RefCounted
# Голубятня: --scn --district=city --only=doves_test
const City := preload("res://tools/city_test.gd")
const DT := 1.0 / 60.0
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func _tick(n := 1) -> void:
	for i in n:
		g.time += DT
		g._update_play(DT)
		for k in ["roll", "throw", "interact"]:
			g.inp[k] = false


static func _pick(word: String) -> bool:
	if g.Talk.on == null:
		return false
	for k in g.Talk.on["opts"].size():
		if String(g.Talk.on["opts"][k]["t"]).begins_with(word) and String(g.Talk.on["opts"][k].get("off", "")) == "":
			g.Talk.choose(g, k)
			return true
	return false


static func _use(name: String) -> bool:
	for p in g.props:
		if p["name"] == name:
			g.hero.pos = p["pos"] + Vector2(0, 40)
			_tick(8)
			g.inp["interact"] = true
			_tick(4)
			return true
	return false


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	_all()
	return "doves ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _all() -> void:
	var D = g.Doves
	City._fresh("home")
	g.Road.whole = true
	g.tutor.finish(g)
	D.restore(null)
	g.Goals.Kin.restore(null)
	var ls: Array = g.props.filter(func(p): return p["name"] == "dove_ladder")
	_ok("лестница на улице", ls.size() == 1, ls.size())
	if ls.is_empty():
		return
	var way: Array = g.lvl.path(g.hero.pos, ls[0]["pos"] + Vector2(0, 40))
	_ok("до лестницы можно дойти", way.size() > 1, way.size())
	_ok("E: на крышу", _use("dove_ladder") and D.on(g), g.houses.home.get("kind", "") if g.houses.on else "улица")
	if not D.on(g):
		return
	_tick(60)
	_ok("голуби ходят", D.B["list"].size() >= 4)
	D.ask(g)
	_ok("дозор закрыт, пока не кормил", not _pick("Выпустить"))
	g.Talk.close()
	g.hero.coins = 0
	D.feed(g)
	_ok("без монет не кормит", D.st["fed"] == 0)
	g.hero.coins = 50
	_ok("E: кормить", _use("dove_trough") and D.st["fed"] == 1 and g.hero.coins == 46, [D.st, g.hero.coins])
	D.feed(g)
	_ok("второй раз за день нельзя", D.st["fed"] == 1 and g.hero.coins == 46)
	_tick(200)
	var pan: Vector2 = D.at(g, D.TROUGH)
	_ok("слетелись к зерну", D.B["list"].filter(func(b): return b["pos"].distance_to(pan) < 110.0).size() >= 4)
	_ok("E: голубятня", _use("dove_loft") and g.Talk.on != null)
	_ok("дозор улетел", _pick("Выпустить") and D.watch == D.WATCH)
	g.Talk.close()
	_tick(60)
	_ok("на крыше время дозора стоит", D.watch == D.WATCH)
	g.day_n += 1
	D.feed(g)
	_ok("письма открылись", D.has("letter"))
	D.write(g)
	_ok("незнакомым не пишут", not _pick("Письмо"))
	g.Talk.close()
	for id in D.FRIENDS:
		g.Goals.Kin.st[id] = {"met": true, "step": 0, "n": 0}
	for id in D.FRIENDS:
		D.write(g)
		_ok("письмо: " + id, _pick("Письмо " + D.NAMES[id]) and D.st["letter"].get("who", "") == id, D.st["letter"])
		g.Talk.close()
		_ok("в тот же день ответа нет: " + id, not D.waits(g))
		g.day_n += 1
		_ok("назавтра ответ: " + id, D.waits(g))
		var was := [g.hero.coins, g.smithy.iron, g.Yard.have(g, "wood"), g.pantry.size()]
		D.write(g)
		_ok("письмо снял: " + id, _pick("Снять") and D.st["letter"].is_empty())
		var now := [g.hero.coins, g.smithy.iron, g.Yard.have(g, "wood"), g.pantry.size()]
		var up := 0
		for k in 4:
			up += 1 if now[k] > was[k] else 0
		_ok("подарок пришёл: " + id, up == 1, [was, now])
		g.Talk.close()
		D.feed(g)
	D.ask(g)
	var c: int = g.hero.coins
	_ok("монеты в гнёздах", _pick("Заглянуть") and g.hero.coins > c)
	_ok("раз в день", not _pick("Заглянуть"))
	g.Talk.close()
	var keep = JSON.parse_string(JSON.stringify(D.data()))
	D.restore(keep)
	_ok("сохраняется", D.st["fed"] >= 7 and D.watch == D.WATCH, D.data())
	D.enter(g)
	_ok("E: спуститься", _use("ladder_top") and not g.houses.on, g.houses.on)
	_tick(120)
	_ok("на улице дозор идёт", D.watch < D.WATCH and D.watch > D.WATCH - 5.0, D.watch)
	D.restore({"st": {"fed": "x", "letter": {"who": "никто", "day": 1}}, "watch": []})
	_ok("битое сохранение", D.st["fed"] == 0 and D.st["letter"].is_empty() and D.watch == 0.0)
	D.restore(null)
	g.Goals.Kin.restore(null)
