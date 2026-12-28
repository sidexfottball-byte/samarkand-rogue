extends RefCounted
# Сюжетные сценки: --scn --district=city --only=stage_test
const City := preload("res://tools/city_test.gd")


static func run(g) -> String:
	City.g = g
	City.bad = []
	var S = g.Stage
	g.clock = 200.0
	City._fresh("bazaar")
	g.Mask.on = false
	for id in S.PLAYS:
		for k in S.PLAYS[id]["cast"]:      # все движения сняты
			var q: Array = S.PLAYS[id]["cast"][k]
			if q[0] != "":
				City._say("%s: %s умеет %s" % [id, k, q[3]], g.Pix.Hero3D.Crowd.HAND.get(q[0], {}).has("breathe" if q[3] == "breathe" else q[3]), "")
		var wears := {}
		for s in S.PLAYS[id]["script"]:
			if s[0] in ["wear", "dress"]:
				wears[s[1]] = s[2]
			if s[0] in ["act", "wear"]:      # движение снято для того наряда, что сейчас на человеке
				var st: String = wears.get(s[1], S.PLAYS[id]["cast"][s[1]][0])
				var move: String = s[2] if s[0] == "act" else s[3]
				var hand: Dictionary = g.Pix.Hero3D.Grips.HAND if st == "" else g.Pix.Hero3D.Crowd.HAND.get(st, {})
				City._say("%s: %s, движение %s" % [id, s[1], move], hand.has(move), st)
		g.inp["interact"] = false
		g.inp["roll"] = false
		if S.PLAYS[id].get("hall", false):      # эта идёт внутри дома
			g.Bosses.go(g, S.PLAYS[id].get("cell", "bazaar"), g.hero.pos)
		S.start(g, id)
		var said := {}
		var t := 0.0
		var quest: bool = S.QUESTS.has(id)      # внутри есть задание: само оно проверено в weight_test, здесь пропускаем
		while not S.on.is_empty() and t < 90.0:
			S.tick(g, 1.0 / 30.0)
			if not S.on.is_empty() and S.on["play"] != null:
				S.on["play"] = null
			if not S.on.is_empty() and not S.on["line"].is_empty():
				said[S.on["line"]["text"]] = true
			t += 1.0 / 30.0
		City._say("%s: доиграла до конца" % id, S.on.is_empty() and t < 80.0, t)
		City._say("%s: все реплики прозвучали" % id, said.size() == S.PLAYS[id]["script"].filter(func(s): return s[0] == "say").size(), said.size())
		if not S.PLAYS[id].get("lair", false): City._say("%s: вор стоит на полу" % id, not g._blocked(g.hero.pos, 10.0), g.hero.pos)
		S.start(g, id)
		for k in 30: S.tick(g, 1.0 / 30.0)
		g.inp["roll"] = true
		S.tick(g, 1.0 / 30.0)
		g.inp["roll"] = false
		if quest:      # первый пробел приводит к заданию, а не мимо него
			for k in 60: S.tick(g, 1.0 / 30.0)
			City._say("%s: пробел ведёт к заданию" % id, S.on.get("play") != null, "")
			S.on["play"] = null
			for k in 40: S.tick(g, 1.0 / 30.0)
			g.inp["roll"] = true
			S.tick(g, 1.0 / 30.0)
			g.inp["roll"] = false
		for k in 40:
			if not S.on.is_empty(): S.tick(g, 1.0 / 30.0)
		City._say("%s: пробел пропускает" % id, S.on.is_empty(), "")
		if g.houses.on:
			g.houses.leave(g, Vector2.INF, true)
	City._say("после базара лицо закрыто", g.Mask.on, "")
	g.Mask.on = false
	return "stage ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
