extends RefCounted
# Босс на двоих (net_boss.gd): хозяин входит в зал, через секунду за ним гость. Часть hall в tools/net_test.gd.
# Гость видит шаги босса, людей и отметки, бьёт его, трогает зеркало, а под конец хозяин выходит и бой остаётся гостю.
var t                    # сам net_test.gd
var g
var B
var hurt := 0            # сколько раз босс достал вора на этом экране


func _init(test) -> void:
	t = test
	g = test.g
	B = g.Bosses


func _go(key: String) -> void:
	if key == "palace":
		g.Vaults.got["palace"] = true
	B.go(g, key, g.hero.pos)


func _live() -> void:
	g.god = false
	g.hero.hp = 9
	g.hero.dead = false


# живём secs секунд: вор не умирает, каждый кадр зовём what
func _run(secs: float, what := func(): pass) -> void:
	var end := Time.get_ticks_msec() + int(secs * 1000)
	while Time.get_ticks_msec() < end:
		if g.hero.hp < 9:
			hurt += 1
		_live()
		what.call()
		await t.process_frame


func _met(key: String) -> bool:
	var ok: bool = await t._until(func():
		_live()
		return g.net.boss.both(g), 20.0 if OS.get_environment("HALL") == "" else 90.0)
	t._ok("вместе у " + key, ok)
	return ok


func _out() -> void:
	if g.houses.on:
		g.houses.leave(g)
	g.homeward = false      # из тронного зала победитель идёт домой, а проверке ещё в другие залы
	await t._until(func(): return g.net.ghost_at["place"] != g.net.Place.HOUSE, 15.0)
	await t._wait(0.6)


# оба видят прощание, каждый на своём экране листает его сам
func _farewell() -> void:
	var pages := {}
	var end := Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < end and not B.F.get("ring", false):
		_live()
		if B.F.get("act", "") == "wait":
			g.hero.pos = B.F["e"].pos + Vector2(60 if t.who == "host" else -60, 14)
		if B.Talk.on != null:
			pages[B.Talk.on["line"]] = true
			if B.Talk.on["t"] > 0.2:
				B.Talk.choose(g, 0)
		await t.process_frame
	t._ok("прощание", pages.size() == 5 and B.F.get("ring", false), pages.size())
	await t._wait(1.0)


func host() -> void:
	for key in ["bazaar", "registan", "palace", "observatory", "slums"]:
		await t._wait(1.0)
		_go(key)
		if not await _met(key):
			return
		var steps := {}
		var prey := {}
		var full: int = B.F["full"]
		var look := func():
			if not B.F.is_empty():
				steps[B.F["step"]] = true
				prey[B.F.get("prey", false)] = true
		if key == "slums":      # горсть песка другу в глаза
			await _run(3.0, look)
			B.Buran._start(B, g, B.F["e"], "kr_sand", g.net.ghost.pos - B.F["e"].pos)
			await _run(4.0, look)
		else:
			await _run(7.0, look)
		t._ok("веду я " + key, not B.F.get("far", false))
		t._ok("гость достал " + key, B.F["e"].hp < full, [B.F["e"].hp, full])
		t._ok("гонится за обоими " + key, prey.size() == 2, prey)
		B.F["e"].hp = B.F["full"] / 2
		await _run(5.0, look)
		if key == "registan":      # сорвавшийся зверь хватает друга зубами, а я выбиваю
			await _bite()
		if key == "palace":      # человек Зулмат-бек зовёт на поединок друга, тот отбивает
			await _challenge(steps, look)
		if key == "observatory":      # созвездие разбивает друг, а я жду, когда рухнет небо
			await _sky(steps, look)
			await _stay(look)
		print("NET_HALL_STEPS %s %s" % [key, steps.keys()])
		if key != "slums":
			B.F["e"].hp = 1          # добьёт гость
			await t._until(func():
				_live()
				return B.F["over"] != "", 12.0)
			t._ok("победа " + key, B.F["over"] == "force", B.F["over"])
			await _run(2.4)
			if key == "palace":
				await _farewell()
				t._ok("история закончена", g.story["ending"] == "road", g.story["ending"])
		await _out()
	await t._wait(5.0)


func guest() -> void:
	for key in ["bazaar", "registan", "palace", "observatory", "slums"]:
		await t._until(func(): return g.net.ghost_at.get("place", -1) == g.net.Place.HOUSE, 25.0)
		await t._wait(1.0)
		_go(key)
		if not await _met(key):
			return
		var saw := {"steps": {}, "far": 0, "marks": 0, "gone": 0.0, "out": false, "men": 0, "looks": {}, "phase": 1}
		var hp := [9]
		var hit := [0.0]
		var look := func():
			if B.F.is_empty():
				return
			var e = B.F["e"]
			if not B.F.get("far", false):
				return
			saw["far"] += 1
			saw["steps"][B.F["step"]] = true
			saw["marks"] = maxi(saw["marks"], B.F["marks"].size())
			saw["men"] = maxi(saw["men"], B.F["men"].size())
			saw["out"] = saw["out"] or B.F.get("out", false)
			saw["phase"] = maxi(saw["phase"], B.F["phase"])
			if B.Hound.held(B) and B.F["st"] > 0.3:
				saw["held"] = g.hero.pos.distance_to(e.pos)
			saw["toss"] = saw.get("toss", false) or B.F["step"] == "gd_toss"
			if B.F["step"] == "gd_lunge":
				g.hero.inv_t = 0.0      # в проверке друг от пасти не уворачивается
			saw["eye"] = saw.get("eye", false) or B.F.has("eye")
			if key != "bazaar":
				saw["looks"][B.Looks.pose(g, B.F, e)[0]] = true
			if Time.get_ticks_msec() * 0.001 > hit[0]:
				hit[0] = Time.get_ticks_msec() * 0.001 + 1.6
				g._hurt_enemy(e, 1, Vector2.DOWN, 0.0)
		await _run(3.0, look)
		if key == "observatory":
			var p: Dictionary = g.net.boss.things(g)[1]
			p["use"].call(g, p)
			var lit := [false]      # луч может попасть в зеркало сразу, тогда оно тут же отвернётся
			await _run(0.8, func():
				look.call()
				lit[0] = lit[0] or p["set"] > 0.0 and p["kind"] == "deco")
			t._ok("зеркало повернулось", lit[0], [p["set"], p["kind"]])
		if key == "palace":
			var p: Dictionary = g.net.boss.things(g)[0]
			p["use"].call(g, p)
			await _run(0.8, look)
			t._ok("лебёдка отперта", B.F.get("open", false) and p["label"] == "Уронить люстру", [B.F.get("open", false), p["label"]])
		await _run(8.0, look)
		print("NET_HALL %s %s" % [key, saw])
		t._ok("кукла " + key, saw["far"] > 100, saw["far"])
		t._ok("шаги " + key, saw["steps"].size() >= 4, saw["steps"].keys())
		t._ok("отметки " + key, saw["marks"] >= 1)
		t._ok("вторая повадка " + key, saw["phase"] == 2)
		if key == "registan":
			await t._until(func():
				look.call()
				_live()
				return saw["steps"].has("gd_reel"), 16.0)
			await _run(0.5, look)
			t._ok("меня держат в зубах", float(saw.get("held", 999.0)) < 60.0, [saw.get("held", -1), saw["steps"].keys()])
			t._ok("друг выбил меня из пасти", saw["steps"].has("gd_reel") and not B.Hound.held(B), saw["steps"].keys())
		if key == "palace":
			await _parry(look)
		if key == "observatory":
			await _smash(saw, look)
			await _flee(look)
		if key == "bazaar":
			t._ok("весы видны у друга", saw["steps"].keys().any(func(n): return n.begins_with("vz_")), saw["steps"].keys())
		if key == "slums":
			t._ok("песок долетел до друга", saw["eye"], saw["steps"].keys())
			t._ok("чудище вылезло у друга", saw["out"] and saw["looks"].size() >= 4, saw["looks"].keys())
			t._ok("атаман дерётся один", saw["men"] == 0 and saw["steps"].keys().any(func(n): return n.begins_with("kr_")), [saw["men"], saw["steps"].keys()])
			var had: int = B.F["e"].hp
			await t._until(func():
				_live()
				return not B.F.get("far", false), 20.0)
			t._ok("бой остался мне", not B.F.get("far", false) and B.F["over"] == "" and absi(B.F["e"].hp - had) < 8, [had, B.F["e"].hp])
			var steps := {}
			await _run(4.0, func(): steps[B.F["step"]] = true)
			t._ok("дальше веду я", steps.size() >= 3, steps.keys())
		else:
			await t._until(func():
				look.call()
				_live()
				return B.F["over"] != "", 14.0)
			t._ok("победа видна " + key, B.F["over"] == "force" and B.beaten.get(key, "") == "force", B.F["over"])
			await _run(2.0)
			if key == "palace":
				t._ok("оба лица у друга", saw["out"] and saw["looks"].size() >= 4, saw["looks"].keys())
				await _farewell()
				t._ok("история своя", g.foreign and g.story["ending"] != "road", g.story["ending"])
		t._ok("босс достаёт и меня " + key, hurt > 0, hurt)
		hurt = 0
		t._ok("мусор " + key, junk())
		await _out()


# зверь прыгает на друга; когда пасть сомкнулась, я бью, пока не разожмёт
func _bite() -> void:
	var F: Dictionary = B.F
	var e = F["e"]
	F["grab_at"] = 1.0e9
	F["pounce_at"] = 1.0e9
	await t._until(func():
		_live()
		return F["step"] in ["walk", "rest"], 12.0)
	await _run(1.3)
	var at: Vector2 = g.net.ghost.pos
	var off := Vector2.ZERO      # откуда прыгать: чистое место и ровная дорога до друга
	for v: Vector2 in [Vector2(0, -170), Vector2(170, 0), Vector2(-170, 0), Vector2(0, 170), Vector2(130, -130), Vector2(-130, -130)]:
		if range(9).all(func(k): return not g._blocked(at + v * (1.0 - k / 8.0), 16.0)):
			off = v
			break
	e.pos = at + off
	g.hero.pos = e.pos + off.normalized() * 200.0      # я за спиной зверя
	F["marks"] = []
	g.hero.inv_t = 9.0      # пасть должна достать друга, а не меня
	B.Hound._grab_start(B, g, e, g.net.ghost.pos - e.pos)
	var caught: bool = await t._until(func():
		_live()
		return F["step"] == "gd_worry", 3.0)
	t._ok("друг в пасти", caught and int(F.get("left", 0)) == 1, [F["step"], F.get("left", 0)])
	await _run(0.8)
	var hit := [0.0]
	await _run(2.0, func():
		if F["step"] == "gd_worry" and Time.get_ticks_msec() * 0.001 > hit[0]:
			hit[0] = Time.get_ticks_msec() * 0.001 + 0.25
			g._hurt_enemy(e, 1, Vector2.ZERO, 0.0))
	t._ok("я выбил друга", F["step"] in ["gd_reel", "rest", "walk"], [F["step"], F.get("grip", 0)])
	g.hero.inv_t = 0.0


# поединок с Зулмат-беком-человеком: вдвоём сюжет выключен, поэтому «человек» ставится руками на обоих экранах
func _challenge(steps: Dictionary, look: Callable) -> void:
	var Z = load("res://zulmat_fight.gd")
	B.F["man"] = true
	B.F["duel_at"] = 1.0e9
	await _run(1.2, look)
	g.hero.inv_t = 30.0
	B.F["marks"] = []
	var at: Vector2 = g.net.ghost.pos
	B.F["e"].pos = at + Vector2(-90, 0)
	B.F["e"].face = 0.0
	g.hero.pos = at + Vector2(-330, 0)
	B.F["left"] = 8
	B.F["prey"] = true
	B._to("em_stance")
	await t._until(func():
		look.call()
		_live()
		g.hero.inv_t = 9.0
		return steps.has("em_broken"), 12.0)
	t._ok("друг отбил все три удара, Зулмат-бек открылся", steps.has("em_broken"), [B.F.get("left", 0), steps.keys()])
	await _run(3.5, look)
	B.F["man"] = false
	B.F["marks"] = []
	B._to("walk")
	g.hero.inv_t = 0.0


func _parry(look: Callable) -> void:
	var Z = load("res://zulmat_fight.gd")
	await t._until(func():
		look.call()
		_live()
		return not B.F.is_empty() and B.F.get("far", false), 6.0)
	B.F["man"] = true
	var saw := {"duel": false, "broken": false, "tap": 0.0}
	await t._until(func():
		look.call()
		_live()
		g.hero.inv_t = 9.0
		if B.F.is_empty():
			return false
		var step: String = B.F["step"]
		saw["broken"] = saw["broken"] or step == "em_broken"
		var tap := false      # нажатие настоящей мышью: игра сама читает кнопку каждый кадр
		if step == "em_duel":
			saw["duel"] = true
			var st: float = B.F["st"]
			var k := int(st / Z.BEAT)
			if k < 3 and st >= (k + Z.HIT) * Z.BEAT - 0.06 and st < (k + Z.HIT) * Z.BEAT + 0.05 and int(saw.get("k", -1)) != k:
				saw["k"] = k
				tap = true
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = tap
		Input.parse_input_event(ev)
		return saw["broken"], 14.0)
	t._ok("поединок у друга: отбил и вижу, что он открылся", saw["duel"] and saw["broken"], [saw, B.F.get("left", 0)])
	await _run(3.5, look)
	B.F["man"] = false
	g.hero.inv_t = 0.0


# созвездие: я стою и смотрю, звёзды бьёт друг
func _sky(steps: Dictionary, look: Callable) -> void:
	B.F["sky_at"] = 0.0
	g.hero.inv_t = 40.0
	await t._until(func():
		look.call()
		_live()
		return steps.has("ow_fall"), 30.0)
	t._ok("небо рухнуло от ударов друга", steps.has("ow_fall"), [B.F.get("left", 0), steps.keys()])
	g.hero.inv_t = 0.0


# друг подбегает к каждой целой звезде и бьёт
func _smash(saw: Dictionary, look: Callable) -> void:
	var O = load("res://owl_fight.gd")
	var next := [0.0]
	await t._until(func():
		look.call()
		_live()
		g.hero.inv_t = 9.0
		if not B.F.is_empty() and B.F["step"] == "ow_sky" and Time.get_ticks_msec() * 0.001 > next[0]:
			next[0] = Time.get_ticks_msec() * 0.001 + 0.35
			for k in 5:
				if not O.broken(B.F, k):
					g.hero.pos = O.node(B, g, k) + Vector2(0, 40)
					g.hero.face = -PI * 0.5
					g.hero.atk_t = 0.2
					break
		return saw["steps"].has("ow_fall"), 34.0)
	t._ok("друг видит, как рухнуло небо", saw["steps"].has("ow_fall"), saw["steps"].keys())
	g.hero.inv_t = 0.0


# второе созвездие: я в круге, друг снаружи — бросается сова на него
func _stay(look: Callable) -> void:
	var O = load("res://owl_fight.gd")
	var seen := {"off": 9.0}
	B.F["sky_at"] = 0.0
	await t._until(func():
		look.call()
		_live()
		if B.F.is_empty():
			return false
		var step: String = B.F["step"]
		B.F["marks"] = B.F["marks"].filter(func(m): return not m.get("star", false))
		if step in O.SKY or step == "ow_burn":
			g.hero.pos = O.center(B, g) + Vector2(0, 90)
			g.hero.inv_t = 9.0
		if step == "ow_hunt" and g.net.ghost != null:
			seen["off"] = minf(seen["off"], absf(angle_difference((B.F["way"] as Vector2).angle(), (g.net.ghost.pos - B.F["e"].pos).angle())))
		return step == "ow_burn" and seen["off"] < 9.0, 40.0)
	t._ok("сова бросается на друга за кругом", seen["off"] < 0.25, seen["off"])
	g.hero.inv_t = 0.0


func _flee(look: Callable) -> void:
	var O = load("res://owl_fight.gd")
	var got := {"hunt": false, "bit": false}
	await t._until(func():
		if not B.F.is_empty() and B.F["step"] == "ow_swoop" and g.hero.hp < 9:
			got["bit"] = true
		look.call()
		_live()
		if B.F.is_empty():
			return false
		var step: String = B.F["step"]
		got["hunt"] = got["hunt"] or step == "ow_hunt"
		if step in O.SKY:
			g.hero.pos = O.center(B, g) + Vector2(330, 60)
			g.hero.inv_t = 0.0 if step == "ow_swoop" else 1.0
		return got["bit"], 45.0)
	t._ok("я вышел из круга, и сова достала меня пике", got["hunt"] and got["bit"], got)
	g.hero.inv_t = 0.0


# испорченные письма не роняют игру
func junk() -> bool:
	for k in 60:
		var b := PackedByteArray()
		b.resize(randi() % 90)
		for i in b.size():
			b[i] = randi() % 256
		g.net.boss.on_boss(g, g.net.Letter.new(b))
	return true


# ---------- съёмка двух экранов рядом: FILM=папка HALL=место, часть halls (в проверки не входит) ----------

const SHOTS := {
	"slums": {"hp": 10, "host": "arm sabre; aim 0,-120; key W .3; key A .4; wait 1.0; hit .35; hit .35; hit .35; hit .35; hit .4; wait 1.0; key A .5; wait .6; key D .7; wait .8; key W .4; wait 1.6; key S .4; hit .4; hit .4; wait 1.2",
		"guest": "arm mace; aim 0,-120; key W .2; key D .6; wait 1.4; key A .4; hit .5; hit .5; hit .6; wait .8; key D .6; wait .8; key W .6; aim -120,-40; hit .5; hit .5; wait .8; key S .5; wait 2.0"},
	"registan": {"hp": 14, "host": "arm sabre; aim 0,-120; key W .4; key A .5; wait 1.4; hit .35; hit .35; hit .35; key A .5; wait .8; key D .6; wait 1.0; hit .35; hit .35; wait 2.4",
		"guest": "arm mace; aim -120,-60; key W .4; key D .8; wait 1.4; key A .5; hit .5; hit .5; wait .6; hit .5; hit .5; wait .5; key D .5; wait 2.8"},
	"palace": {"hp": 11, "host": "arm sabre; aim 0,-120; key W .4; key A .5; wait 1.0; hit .35; hit .35; hit .35; key A .5; wait 1.4; key D .6; wait .8; hit .35; hit .35; wait 1.2; key W .4; hit .35; hit .35; wait 2.6",
		"guest": "arm mace; aim -120,-60; key W .4; key D .8; wait 1.2; key A .5; hit .5; hit .5; wait .8; hit .5; hit .5; wait .5; key D .5; wait 1.4; key W .3; hit .5; hit .5; wait 2.2"},
	"observatory": {"hp": 16, "host": "arm sabre; aim 0,-120; key W .4; key A .6; wait 5.4; key D .5; wait 1.2; key W .4; hit .35; hit .35; wait 1.6",
		"guest": "arm mace; aim -60,-120; key W .3; key D .9; wait 5.0; key A .5; wait 1.4; key W .4; hit .5; hit .5; wait 1.4"}}


func film() -> void:
	var M = load("res://tools/net_moves.gd").new(t)
	for key in [OS.get_environment("HALL")]:
		M.film = "%s/%s" % [OS.get_environment("FILM"), key]
		DirAccess.make_dir_recursive_absolute(M.film)
		M.frame = 0
		if t.who == "guest":
			await t._until(func(): return g.net.ghost_at.get("place", -1) == g.net.Place.HOUSE, 60.0)
			await t._wait(0.4)
		else:
			await t._wait(1.5)
		_go(key)
		await _met(key)
		await _run(5.0)      # увидели друг друга оба, и только потом шаг в шаг: иначе связь рвётся
		if t.who == "host":
			B.F["e"].hp = SHOTS[key]["hp"]
			B.F["step"] = "talk"
			B.F["st"] = 0.0
			B.F["phase"] = 1
			B.F["e"].pos = B.at(g, 11.0, 5.6)
			B.F["marks"] = []
		g.hero.pos = B.at(g, 11.0, 9.5)
		g.hero.pos += Vector2(-70.0 if t.who == "host" else 70.0, 0.0)
		g.title_t = 0.0
		await M.play(SHOTS[key][t.who])
		FileAccess.open("%s/%s.done" % [M.film, t.who], FileAccess.WRITE).store_8(1)
		while not FileAccess.file_exists("%s/%s.done" % [M.film, "guest" if t.who == "host" else "host"]):
			await M.run(M.DT)
