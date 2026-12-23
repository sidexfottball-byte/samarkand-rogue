extends RefCounted
# --scn --only=dress_test. Наряды по сюжету: приходят после своих сцен, меняются у зеркала, видны на воре, переживают сохранение.
static func run(g) -> String:
	var bad := []
	var say := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var was := [g.runs, g.story["seen"].duplicate(), g.worn.duplicate(), g.clothes_own.duplicate(), g.tutor.done, g.tutor.schooled, g.tutor.legacy, g.mode, g.save_path]
	g.save_path = "user://dress_test.json"
	g.runs = 0
	g.story["seen"] = []
	g.tutor.done = false
	g.tutor.schooled = false
	g.tutor.legacy = false
	g.worn = {"body": "", "head": ""}
	g.dress.restore(g, null)
	say.call("новичок в лохмотьях", g.dress.on == "rags" and g._hero_dress() == "hero@rags_patch", g._hero_dress())
	say.call("пока один наряд", g.dress.owned(g) == ["rags"] and not g.dress.turn(g, 1), g.dress.owned(g))
	var got := []
	for id in ["school_done", "fence_intro", "seal", "friend", "letter_bazaar", "letter_shahizinda", "end_throne"]:
		g.story["seen"].append(id)
		g.dress.after(g, id)
		if got.is_empty() or got[-1] != g.dress.on:
			got.append(g.dress.on)
	say.call("наряды по сюжету", got == ["thief", "night", "guest", "noble", "emir"], got)
	say.call("все шесть у зеркала", g.dress.owned(g).size() == 6)
	# сам выбрал: следующий не надевается за него
	g.dress.turn(g, 1)
	say.call("по кругу", g.dress.on == "rags" and g.dress.picked, g.dress.on)
	g.dress.after(g, "end_rob")
	say.call("выбор игрока не трогаем", g.dress.on == "rags")
	g.dress.turn(g, -1)
	# поверх наряда доспех, чапан и тюбетейка; форма прячет всё
	for it in [["", false, "hero@emir_chapan_turban"], ["lamellar", false, "hero@emir_lamellar_turban"], ["chapan", true, "hero@emir_chapan_doppi"], ["uniform", false, "guard"]]:
		say.call("поверх " + str(it[0]), g.Dress.style("emir", it[0], it[1]) == it[2], g.Dress.style("emir", it[0], it[1]))
	say.call("обычный вор прежний", g.Dress.style("thief", "", false) == "hero" and g.Dress.style("thief", "leather", true) == "hero_leather_doppi")
	# на картинке другие ткани, а тело то же
	var base: Image = g.Pix.Hero3D.frame("hero", "down", "breathe", 0)[0]
	for id in g.Dress.SETS:
		if id == "thief":
			continue
		for anim in ["breathe", "stride", "die", "slash", "tumble", "climb"]:
			for dir in ["down", "right", "up"]:
				var st: String = g.Dress.style(id, "", false)
				var shot: Array = g.Pix.Hero3D.frame(st, dir, anim, 1)
				say.call("кадр %s %s %s" % [st, dir, anim], not shot.is_empty())
		var im: Image = g.Pix.Hero3D.frame(g.Dress.style(id, "", false), "down", "breathe", 0)[0]
		var other := 0
		for y in im.get_height():
			for x in im.get_width():
				other += int(im.get_pixel(x, y) != base.get_pixel(x, y))
		say.call("другие ткани " + id, other > 350, other)
		say.call("портрет " + id, g.Portrait.tex(g.Dress.style(id, "", false)) != null and g.Portrait.look("hero@" + id)["robe"] != g.Portrait.look("hero")["robe"])
	# старый рисовальщик (F2) знает только прежнюю одежду
	say.call("прежний рисовальщик", g.Dress.plain("hero@emir_lamellar_turban") == "hero_lamellar" and g.Dress.plain("guard") == "guard")
	# сохранение и старая игра без нарядов
	var d: Dictionary = JSON.parse_string(JSON.stringify(g.dress.data()))
	g.dress.on = "rags"
	g.dress.restore(g, d)
	say.call("сохранение", g.dress.on == "emir" and g.dress.picked)
	g.runs = 4
	g.dress.restore(g, null)
	say.call("старое сохранение: наряд вора", g.dress.on == "thief")
	g.story["seen"] = []
	g.dress.restore(g, {"on": "emir", "picked": true})
	say.call("не заслужил — не носит", g.dress.on == "rags")
	var mirror: Array = g.den.objects(g).filter(func(o): return o["kind"] == "mirror")
	say.call("зеркало в логове", mirror.size() == 1)
	g.runs = was[0]
	g.story["seen"] = was[1]
	g.worn = was[2]
	g.clothes_own = was[3]
	g.tutor.done = was[4]
	g.tutor.schooled = was[5]
	g.tutor.legacy = was[6]
	g.save_path = was[8]
	g.dress.restore(g, null)
	return "dress ok=%s%s" % [str(bad.is_empty()), "" if bad.is_empty() else "  " + "; ".join(bad.slice(0, 8))]
