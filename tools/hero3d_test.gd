extends RefCounted
# Вор из Blender: все движения на месте, ладонь в кадре, переключение туда и обратно, другая одежда рисуется по-старому
static func run(g) -> String:
	var H = g.Pix.Hero3D
	var was: bool = H.on
	var ok := _all(g, H)
	H.on = was
	for k in g.Pix._texs.keys():
		if String(k).begins_with("fine:rig:hero"):
			g.Pix._texs.erase(k)
			g.Pix._grips.erase(k)
	return "hero3d ok=%s" % ok


static func _all(g, H) -> bool:
	H.on = false
	if not H.frame("hero", "down", "stride", 0).is_empty(): return _no("выключенный вор всё равно рисуется")
	var old: PackedByteArray = g.Pix.detailed("rig:hero:right:stride", 3).get_image().get_data()
	H.toggle(g.Pix._texs, g.Pix._grips)
	if g.Pix.detailed("rig:hero:right:stride", 3).get_image().get_data() == old: return _no("F2 не сменил вора")
	if not H.frame("guard", "down", "stride", 0).is_empty(): return _no("стражу рисует вор")
	# вся одежда во всех движениях и не похожа на голого вора
	for style in ["hero_doppi", "hero_chapan", "hero_chapan_doppi", "hero_lamellar", "hero_leather", "hero_doppi_lamellar", "hero_doppi_leather"]:
		for anim in H.Grips.HAND:
			var bare: Array = H.frame("hero", "se", anim, 1)
			var worn: Array = H.frame(style, "se", anim, 1)
			if worn.is_empty(): return _no("нет одежды %s %s" % [style, anim])
			if worn[0].get_data() == bare[0].get_data() or worn[1] != bare[1]: return _no("одежда не видна %s %s" % [style, anim])
	if not H.frame("hero", "down", "нет_такого", 0).is_empty(): return _no("кадр из ниоткуда")
	# всё, что просит игра в бою и на ходу
	for anim in ["breathe", "idle", "crouch", "stride", "prowl", "dash", "hurt", "die", "steal", "pick", "drag", "eat", "climb", "vault", "yawn", "sip", "play", "doze", "warm", "point", "search", "beckon", "dig", "alert", "walk", "run", "sneak"] + ["slash", "return_cut", "stab", "throw", "kick", "takedown", "sidestep", "retreat", "tumble", "pivot", "brace", "crush", "hook", "haul", "sweep", "toss", "drawbow", "loose", "span", "blast", "prime", "fire", "reload"].map(func(a): return "smooth_" + a):
		var smooth: bool = anim.begins_with("smooth_")
		for dir in ["down", "se", "right", "ne", "up"]:
			var seen := {}
			for f in ([0, 6, 12, 18, 24] if smooth else [0, 1, 2, 3, 6, 9]):
				var full: Array = H.frame("hero", dir, anim, f)
				var top: Array = H.frame("hero", dir, "upper_" + anim, f)
				if full.is_empty() or top.is_empty(): return _no("нет кадра %s %s %d" % [anim, dir, f])
				if full[0].get_size() != Vector2i(62, 60) or full[1] != top[1]: return _no("размер или ладонь %s %s" % [anim, dir])
				if not Rect2(0, 0, 62, 60).has_point(full[1]): return _no("ладонь вне кадра %s %s %d %s" % [anim, dir, f, full[1]])
				var used: Rect2i = full[0].get_used_rect()
				if used.get_area() < 500 or (anim != "smooth_tumble" and anim != "vault" and anim != "smooth_retreat" and used.end.y < 52): return _no("вор висит в воздухе %s %s %d %s" % [anim, dir, f, used])
				seen[full[0].get_data()] = true
			if seen.size() < 2: return _no("застыл %s %s" % [anim, dir])
	for gait in ["stride", "prowl", "dash"]:
		for dir in ["down", "se", "right", "ne", "up"]:
			for f in 12:
				var feet: Array = H.frame("hero", dir, "feet_" + gait, f)
				if feet.is_empty() or feet[0].get_used_rect().position.y < 24: return _no("ноги %s %s %d" % [gait, dir, f])
	H.toggle(g.Pix._texs, g.Pix._grips)
	if g.Pix.detailed("rig:hero:right:stride", 3).get_image().get_data() != old: return _no("прежний вор не вернулся")
	return true


static func _no(why: String) -> bool:
	print("HERO3D: ", why)
	return false