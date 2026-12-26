extends RefCounted
# Стража с разным оружием: удар достаёт туда, куда нарисован. И зрение толпы: общий расчёт на кадр даёт то же, что и обычный.
# --scn --district=city --only=sentry_test
const A := preload("res://tools/arms_test.gd")
const City := preload("res://tools/city_test.gd")


static func run(g) -> String:
	A.g = g
	A.F = g.Feats
	City.g = g
	City.bad = []
	A._room()
	var F = g.FoeArms
	var S = g.Sight
	var h = g.hero
	var ok := City._say
	# ---- у каждого вида свой удар
	for wid: String in F.KIND:
		A._ready_with("sabre")
		h.coins = 0
		h.inv_t = 0.0
		h.kb = Vector2.ZERO
		h.hp = 5
		var e = A._foe("guard", 80.0)
		F.arm(e, wid)
		ok.call("тип " + wid, e.type == ("archer" if wid in F.SHOOT else "guard") and not F.of(e).is_empty(), e.type)
		e.atk_dir = e.pos.direction_to(h.pos)
		ok.call("бьёт " + wid, F.strike(g, e))
		if wid in F.SHOOT:
			ok.call("выстрел " + wid, wid == "fire_pot" or g.projs.filter(func(q): return q["own"] == "enemy").size() == (3 if wid == "throwing" else 1), g.projs.size())
			continue
		ok.call("ранил " + wid, h.hp < 5, h.hp)
		if wid == "whip":
			ok.call("кнут тянет к себе", h.kb.dot(e.atk_dir) < 0.0, h.kb)
		elif wid != "twin":
			ok.call("отшвырнул " + wid, h.kb.dot(e.atk_dir) > 0.0, h.kb)
		# дальше своей длины не достаёт; за спиной достаёт только цеп
		var k: Dictionary = F.of(e)
		ok.call("дальше не достаёт " + wid, not F.hits(k, e, e.pos + e.atk_dir * (float(k["far"]) + 30.0)))
		ok.call("за спиной " + wid, F.hits(k, e, e.pos - e.atk_dir * 60.0) == (wid == "flail"))
	# парными бьёт дважды
	var two = A._foe("guard", 80.0)
	F.arm(two, "twin")
	two.atk_dir = two.pos.direction_to(h.pos)
	F.strike(g, two)
	ok.call("второй удар парными", F.again(g, two, 80.0) and two.windup > 0.0)
	F.strike(g, two)
	ok.call("третьего нет", not F.again(g, two, 80.0))
	# у поста каждый раз то же оружие, часть остаётся с копьём и луком
	var deal := func() -> Array:
		var list := []
		for i in 60:
			var e = g._enemy("guard" if i % 2 else "archer", 3.0 + i * 1.7, 4.0 + i % 7, [])
			g.enemies.erase(e)
			list.append(e)
		F.deal(list)
		return list.map(func(e): return e.wid)
	var first: Array = deal.call()
	ok.call("у поста то же оружие", first == deal.call())
	ok.call("оружие разное", "spear" in first and "bow" in first and F.KIND.keys().filter(func(w): return w in first).size() >= 4, first)
	var kinds := {}
	for i in 60:
		for w in F.mix(["thug", "thug", "dev"], 5):
			kinds[w] = true
	ok.call("в подземелье тоже", kinds.has("dev") and kinds.keys().filter(func(w): return w.begins_with("arm_")).size() == F.KIND.size(), kinds.keys())
	# ---- зрение: с общим расчётом и без него одно и то же
	A._ready_with("sabre")
	var spots := []
	for i in 80:
		spots.append(A.mid + Vector2.from_angle(i * 0.7) * (20.0 + i * 9.0))      # до 730: дальше стен большого зала
	var look := func() -> Array:
		return spots.map(func(q): return [g._los(q, h.pos), g._blocked(q, 12.0), snappedf(S.light(g, h.pos), 0.0001)])
	var plain: Array = look.call()
	S.begin(g)
	var fast: Array = look.call()
	ok.call("расчёт включён", S.ready(g))
	S.end()
	ok.call("видят одинаково", plain == fast)
	ok.call("и видно, и не видно", plain.any(func(q): return q[0]) and plain.any(func(q): return not q[0]))
	ok.call("после кадра выключен", not S.ready(g))
	# край конуса не заходит в стену
	for i in 24:
		var d := Vector2.from_angle(TAU * i / 24.0 + 0.01)
		var r: float = S.reach(g.lvl, A.mid, d, 900.0)
		var on: Vector2 = A.mid + d * (r - 2.0)
		var off: Vector2 = A.mid + d * (r + 2.0)
		ok.call("край конуса %d" % i, g.lvl.is_floor(floori(on.x / 48.0), floori(on.y / 48.0)) and (r >= 900.0 or not g.lvl.is_floor(floori(off.x / 48.0), floori(off.y / 48.0))), r)
	# три десятка стражников разом: кадр проходит и конусы собираются
	g.enemies.clear()
	for i in 30:
		var e = g._enemy("guard", (A.mid.x - 90 + i % 6 * 30) / 48.0 - g.build_off.x, (A.mid.y - 60 + i / 6 * 30) / 48.0 - g.build_off.y, [])
		F.arm(e, F.KIND.keys()[i % F.KIND.size()])
	A._tick(40)
	ok.call("толпа ходит", g.enemies.size() == 30 and not S.on, g.enemies.size())
	return "sentry ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
