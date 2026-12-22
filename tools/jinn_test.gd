extends RefCounted
# Проверка джиннов: --scn --only=jinn_test
const City := preload("res://tools/city_test.gd")
const J := preload("res://jinn.gd")
const TS := 48.0
static var g


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _jug(id: String) -> Dictionary:
	for p in g.town.cell_of(id)["props"]:
		if p.has("jug"):
			return p
	return {}


static func _open(id: String) -> Dictionary:
	City._fresh(id)
	g.god = false
	var p := _jug(id)
	if p.is_empty():
		return p
	City._put(p["pos"] + Vector2(0, 46))
	_quiet()
	return p


static func _quiet() -> void:
	for e in g.town.people_all:
		if not e.job.has("brain"):
			e.gone = true
	g.enemies = g.enemies.filter(func(e): return e.job.has("brain"))
	g.hero.inv_t = 0.0


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	var day0: int = g.day_n
	g.clock = g.NIGHT_START
	# за шесть дней кувшин побывает в каждом месте, и везде к нему и к ответам можно подойти
	var seen := {}
	for day in range(1, 7):
		var ids := J.today(day)
		_ok("three", ids.size() == 3 and ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], ids)
		for id in ids:
			if seen.has(id):
				continue
			seen[id] = true
			g.day_n = day
			var p := _open(id)
			_ok("jug_" + id, not p.is_empty())
			if p.is_empty():
				continue
			_ok("free_" + id, not g._blocked(g.hero.pos, 13.0), g.hero.pos / TS - g.town.cell_off(id))
			_ok("target_" + id, g._interact_target().get("obj") == p, g._interact_target().get("label", ""))
			g._interact()
			City._tick(40)
			_ok("ask_" + id, p["jug"]["step"] == "ask" and p["jug"]["things"].size() == 3)
			for q in p["jug"]["things"]:
				City._put(q["pos"] + Vector2(0, 26))
				_ok("answer_%s" % id, not g._blocked(g.hero.pos, 13.0) and g._interact_target().get("obj") == q, [q["pos"] / TS - g.town.cell_off(id), g._interact_target().get("label", "")])
	_ok("all_places", seen.size() == 6, seen.keys())
	# верный ответ ведёт к трём дарам, взять можно один
	g.day_n = 1
	var home: String = J.today(1)[0]
	var p := _open(home)
	g._interact()
	City._tick(5)
	var right: Dictionary = p["jug"]["things"].filter(func(q): return q["name"] == p["jug"]["ask"]["a"][0])[0]
	right["use"].call(g, right)
	_ok("gifts", p["jug"]["step"] == "gift" and p["jug"]["things"].size() == 3)
	var gold: Dictionary = p["jug"]["things"][1]
	var c0: int = g.hero.coins
	gold["use"].call(g, gold)
	City._tick(20)
	_ok("one_gift", g.hero.coins == c0 + J.GOLD and p["jug"]["step"] == "done" and p["jug"]["things"].is_empty())
	# неверный ответ — бой: дым не ранить, во время колдовства ранить можно
	p = _open(home)
	g._interact()
	City._tick(5)
	var wrong: Dictionary = p["jug"]["things"].filter(func(q): return q["name"] != p["jug"]["ask"]["a"][0])[0]
	wrong["use"].call(g, wrong)
	var e = p["jug"]["e"]
	_ok("fight", e != null and e.job["step"] == "smoke")
	g._hurt_enemy(e, 3, Vector2.RIGHT, 0.0)
	_ok("smoke_safe", e.hp == J.HP, e.hp)
	g.hero.hp = 5
	var burned := false
	for i in 400:
		City._tick()
		if g.hero.hp < 5:
			burned = true
			break
	_ok("burns", burned and e.job["step"] in ["cast", "tired"], e.job["step"])
	g._hurt_enemy(e, 3, Vector2.RIGHT, 0.0)
	_ok("solid", e.hp == J.HP - 3, e.hp)
	# ушёл далеко — джинн вернулся в кувшин
	City._put(p["pos"] + Vector2(0, 46))
	g.hero.pos = p["pos"] + Vector2(J.FAR + 60.0, 0)
	J.update(g, 0.02)
	_ok("back", p["jug"]["step"] == "shut" and p["kind"] == "use" and e.gone)
	# добил — те же дары, тела не остаётся
	City._put(p["pos"] + Vector2(0, 46))
	_quiet()
	J.open(g, p)
	J._clear(p)
	J.fight(g, p)
	e = p["jug"]["e"]
	e.job["step"] = "tired"
	g._hurt_enemy(e, 20, Vector2.RIGHT, 0.0)
	_ok("won", p["jug"]["step"] == "gift" and e.gone)
	var hush: Dictionary = p["jug"]["things"][2]
	hush["use"].call(g, hush)
	City._tick(15)
	_ok("calm", is_equal_approx(g.hero.hush, J.CALM) and not g.enemies.has(e), g.hero.hush)
	City._fresh(home)
	City._tick(3)
	_ok("calm_ends", g.hero.hush == 1.0, g.hero.hush)
	g.day_n = day0
	g.city_on = false
	g._new_run()
	return "jinn ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]
