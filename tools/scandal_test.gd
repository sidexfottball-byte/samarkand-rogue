extends RefCounted
# --scn --district=city --only=scandal_test. Украденная еда: обернулся, спросил, вернул или заплатил; ушёл — навалились и выставили. Ножей у простых людей нет.
static func run(g) -> String:
	var bad := []
	var say := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var S = g.Scandal
	var M = g.Meals
	g.save_path = "user://scandal_test.json"
	g.city_on = true
	g.dest = "bazaar"
	g.day_n = 5
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g._new_run()
	g.mode = "play"
	g.live = true
	var h = g.hero
	g.worn = {"body": "", "head": ""}
	# слова есть для каждого блюда
	for id in M.HOW:
		say.call("слова " + id, S.NOM.has(id) and S.ACC.has(id))
	# на улицах и в домах ни у кого из простых людей нет оружия
	var folk := 0
	for e in g.enemies:
		if g._is_civ(e):
			folk += 1
			say.call("оружие у горожанина", not e.armed, e.style)
	say.call("люди на Базаре", folk > 5, folk)
	var tea: Array = g.houses.doors.filter(func(d): return d["kind"] == "tea" and d["site"].is_empty())
	g.houses.robbed = {}
	var step := func(sec: float, until: Callable = Callable()) -> void:
		for k in int(sec * 20.0):
			g.time += 0.05
			S.tick(g, 0.05)
			if g.houses.on:
				for e in g.houses.folk.duplicate():
					e.t += 0.05
					g.houses._live(g, e, 0.05)
			if until.is_valid() and until.call():
				return
	var open := func() -> Dictionary:
		if g.houses.on:
			g.houses.leave(g, Vector2.INF, true)
		S.restore()
		M.stop(g)
		g.houses.robbed = {}
		g.houses.enter(g, tea[0])
		h.inv = []
		h.hp = h.max_hp
		h.coins = 50
		h.steal = null
		var p: Dictionary = g.props.filter(func(q): return q.get("guests", false))[0]
		h.pos = p["pos"] + Vector2(0, 60)
		return p
	# взял незаметно: сосед обернулся, искал глазами, спросил; вернул — блюдо на столе, все сидят
	var p: Dictionary = open.call()
	for k in 400:
		if g.houses.folk.all(func(e): return e.job["role"] != "tea" or e.pos.distance_to(p["pos"]) > 260.0 or M.away(g, e.pos)):
			break
		g.time += 0.05
	step.call(0.05)
	g._take_prop(p)
	say.call("началось", S.on() and S.now["phase"] == "miss", S.now.get("phase", ""))
	step.call(9.0, func(): return S.on() and S.now["phase"] == "ask")
	say.call("спросил", S.on() and S.now["phase"] == "ask", S.now.get("phase", ""))
	if S.on() and S.now["prop"] != null:
		say.call("подпись", String(S.now["prop"]["label"]).begins_with("Вернуть"), S.now["prop"]["label"])
		step.call(1.0)
		say.call("встал", S.now["who"].job["step"] == "row")
		S.now["prop"]["use"].call(g, S.now["prop"])
		say.call("вернул", not S.on() and h.inv.is_empty() and not p["taken"])
	step.call(9.0, func(): return g.houses.folk.all(func(e): return e.job["step"] != "row"))
	say.call("сели", g.houses.folk.all(func(e): return e.job["role"] != "tea" or e.job["step"] == "sit" and e.pos.distance_to(e.job["seat"]) < 1.0), g.houses.folk.map(func(e): return e.job["step"]))
	say.call("без стражи", not g.houses.raised)
	# съел на месте: берут плату
	p = open.call()
	p["eat"] = true
	g._take_prop(p)
	step.call(12.0, func(): return S.on() and S.now["phase"] == "ask")
	if S.on() and S.now["prop"] != null:
		say.call("подпись платы", String(S.now["prop"]["label"]).begins_with("Заплатить"), S.now["prop"]["label"])
		var cost: int = S.now["price"]
		S.now["prop"]["use"].call(g, S.now["prop"])
		say.call("заплатил", not S.on() and h.coins == 50 - cost, h.coins)
	else:
		say.call("спросил про съеденное", false, S.now.get("phase", ""))
	# молчит и стоит: навалились, хозяин со скалкой, выставили
	p = open.call()
	g._take_prop(p)
	step.call(25.0, func(): return S.on() and S.now["phase"] == "fight")
	say.call("навалились", S.on() and S.now["phase"] == "fight", S.now.get("phase", ""))
	if S.on():
		var pins: Array = S.now["crew"].filter(func(e): return e.job["row"]["pin"])
		say.call("скалка только у хозяина", pins.size() == 1 and pins[0].job["role"] == "host")
		say.call("трое или больше", S.now["crew"].size() >= 2, S.now["crew"].size())
		say.call("без оружия", S.now["crew"].all(func(e): return not e.armed))
		var hp: int = h.hp
		step.call(14.0, func(): return not S.on())
		say.call("выставили", not g.houses.on and h.inv.is_empty(), [g.houses.on, h.inv.size()])
		say.call("жив", not h.dead and h.hp >= hp - 4, h.hp)
		g.houses.enter(g, tea[0])
		say.call("до завтра не обслужит", S.banned(g))
	# заметили руку: не дал взять, стражу не звали
	p = open.call()
	h.steal = {"kind": "prop", "obj": p, "t": 1.2, "total": 1.2}
	var near = g.houses.folk.filter(func(e): return e.job["role"] == "tea")[0]
	g.houses._shout(g, near)
	say.call("одёрнул", h.steal == null and S.on() and S.now["phase"] == "warn" and not g.houses.raised)
	step.call(5.0)
	say.call("успокоились", not S.on())
	# убежал, пока гнались
	p = open.call()
	g._take_prop(p)
	step.call(25.0, func(): return S.on() and S.now["phase"] == "fight")
	g.houses.leave(g)
	step.call(0.1)
	say.call("крик из дверей", not S.on() and g.wanted)
	# улица: пропажу замечает прохожий
	S.restore()
	g.wanted = false
	g.enemies = []      # другой прохожий ближе не окажется
	var man = g._civ("citizen", "citizen", h.pos + Vector2(70, 0))
	var bread: Dictionary = {"name": "grapes_plate", "pos": h.pos, "kind": "snack", "meal": "non", "label": "Лепёшка", "taken": false}
	g._take_prop(bread)
	say.call("на улице", S.on() and S.now["who"] == man)
	for k in 200:
		S.tick(g, 0.05)
		if S.on() and S.now["phase"] == "ask":
			break
	say.call("требует", S.on() and S.now["phase"] == "ask" and man.job.has("run"), S.now.get("phase", ""))
	S.finish(g)
	say.call("отпустило", not man.job.has("run") and not man.job.has("draw"))
	S.restore()
	M.restore()
	g.live = false
	# никто в игре не клянётся: правило в STYLE.md
	for name in DirAccess.get_files_at("res://"):
		if name.ends_with(".gd"):
			var text := FileAccess.get_file_as_string("res://" + name).to_lower()
			for word in ["клян", "клятв", "ей-богу", "ей богу", "вот те крест"]:
				if word in text:
					bad.append("клятва в %s: %s" % [name, word])
	return "scandal ok=%s %s" % [str(bad.is_empty()), " | ".join(bad.slice(0, 8))]
