extends RefCounted
# Люди из Blender: все движения на месте, ладонь в кадре, переключение туда и обратно, чего не снято, рисуется по-старому
static func run(g) -> String:
	var H = g.Pix.Hero3D
	var was: bool = H.on
	var ok := _all(g, H)
	H.on = was
	g.Pix.forget_quick()
	for k in g.Pix._texs.keys():
		if String(k).begins_with("fine:rig:"):
			g.Pix._texs.erase(k)
			g.Pix._grips.erase(k)
	return "hero3d ok=%s" % ok


static func _all(g, H) -> bool:
	H.on = false
	if not H.frame("hero", "down", "stride", 0).is_empty(): return _no("выключенный вор всё равно рисуется")
	var old: PackedByteArray = _pic(g.Pix.detailed("rig:hero:right:stride", 3))
	H.toggle(g.Pix._texs, g.Pix._grips)
	g.Pix.forget_quick()
	if _pic(g.Pix.detailed("rig:hero:right:stride", 3)) == old: return _no("F2 не сменил вора")
	if not _people(g, H) or not _houses(): return false
	# оружие: 33 поворота, рядом карта света, ладонь в середине клетки, значок того же размера, что раньше
	for id in H.ICONS:
		var strip: Image = H.arm(id)
		if strip == null or H.icon(id) == null: return _no("нет оружия " + id)
		var n := strip.get_height() / 2
		if strip.get_width() != n * H.TURNS: return _no("полоса оружия " + id)
		for k in [0, 16, 32]:
			if strip.get_region(Rect2i(k * n, 0, n, n)).get_used_rect().get_area() < 40: return _no("пустой поворот %s %d" % [id, k])
	# карта света совпадает с вором точка в точку, в одежде тоже
	for style in ["hero", "hero_chapan", "hero_doppi_lamellar"]:
		for anim in H.Grips.HAND:
			var shot: Array = H.frame(style, "se", anim, 1)
			if shot.size() < 3 or shot[2] == null: return _no("нет карты света %s %s" % [style, anim])
			var off := 0
			for y in 60:
				for x in 62:
					if (shot[0].get_pixel(x, y).a > 0.5) != (shot[2].get_pixel(x, y).a > 0.5): off += 1
			if off > 40: return _no("карта света мимо %s %s %d" % [style, anim, off])
	# вся одежда во всех движениях и не похожа на голого вора
	for style in ["hero_doppi", "hero_chapan", "hero_chapan_doppi", "hero_lamellar", "hero_leather", "hero_doppi_lamellar", "hero_doppi_leather"]:
		for anim in H.Grips.HAND:
			var bare: Array = H.frame("hero", "se", anim, 1)
			var worn: Array = H.frame(style, "se", anim, 1)
			if worn.is_empty(): return _no("нет одежды %s %s" % [style, anim])
			if worn[0].get_data() == bare[0].get_data() or worn[1] != bare[1]: return _no("одежда не видна %s %s" % [style, anim])
	if not H.frame("hero", "down", "нет_такого", 0).is_empty(): return _no("кадр из ниоткуда")
	# всё, что просит игра в бою и на ходу
	for anim in ["breathe", "idle", "crouch", "stride", "prowl", "dash", "hurt", "die", "steal", "pick", "drag", "eat", "climb", "vault", "yawn", "sip", "play", "doze", "warm", "point", "search", "beckon", "dig", "alert", "walk", "run", "sneak"] + ["slash", "return_cut", "stab", "throw", "kick", "takedown", "sidestep", "retreat", "tumble", "rush", "somersault", "wallflip", "landing", "pivot", "brace", "crush", "hook", "haul", "sweep", "toss", "drawbow", "loose", "span", "blast", "prime", "fire", "reload"].map(func(a): return "smooth_" + a):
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
				if used.get_area() < 500 or (not anim in ["smooth_tumble", "smooth_rush", "smooth_somersault", "smooth_wallflip", "smooth_landing"] and anim != "vault" and anim != "smooth_retreat" and used.end.y < 52): return _no("вор висит в воздухе %s %s %d %s" % [anim, dir, f, used])
				seen[full[0].get_data()] = true
			if seen.size() < 2: return _no("застыл %s %s" % [anim, dir])
	for gait in ["stride", "prowl", "dash"]:
		for dir in ["down", "se", "right", "ne", "up"]:
			for f in 12:
				var feet: Array = H.frame("hero", dir, "feet_" + gait, f)
				if feet.is_empty() or feet[0].get_used_rect().position.y < 24: return _no("ноги %s %s %d" % [gait, dir, f])
	H.toggle(g.Pix._texs, g.Pix._grips)
	g.Pix.forget_quick()
	if _pic(g.Pix.detailed("rig:hero:right:stride", 3)) != old: return _no("прежний вор не вернулся")
	return true


# каждый житель из rig.gd снят: ходит, дышит, падает; стража бьёт, форма стражника умеет всё, что вор
static func _people(g, H) -> bool:
	for who in g.Pix.Rig.STYLES:
		if who.begins_with("hero") or who == "father": continue      # Даниял не ходит: он сидит на ковре, его проверяют ниже
		var need := ["breathe", "idle", "stride", "walk", "dash", "run", "hurt", "die", "alert", "steal", "doze", "sip", "point", "smooth_stab", "smooth_slash"]
		if who in ["captain", "shield", "watch", "archer", "bandit"]: need += ["search", "yawn", "warm"]
		elif who != "guard": need += ["beckon", "play"]
		if who == "archer": need.append("smooth_drawbow")
		if who == "citizen2": need += ["prowl", "sneak", "pick"]
		if who == "guard":
			for anim in H.Grips.HAND:
				if not anim in ["forge", "pump", "tongs", "carry", "sluice", "kindle", "knock", "lead", "leadstand", "porter", "porterstand", "hoist", "dangle", "gouge", "tailgrab", "tailclimb", "tailhug", "tailtop", "mount", "cling", "plunge", "drive", "spur"] and not anim in g.Combos.PATH and not anim in ["bow_low", "gun_low", "hip", "lob", "port", "port_low", "whirl", "swing", "spin", "wallhold", "slide", "reel", "reeltuck", "hookspin", "hookthrow", "hookpull", "hookwind", "ropeswing", "ropewalk", "hatchlid", "hatchgo", "achoo"]: need.append(anim)      # верхом на големе сидит только вор
		for anim in need:
			for dir in ["down", "se", "right", "ne", "up", "left"]:
				var seen := {}
				for f in [0, 6, 12, 18, 24]:
					var full: Array = H.frame(who, dir, anim, f)
					var top: Array = H.frame(who, dir, "upper_" + anim, f)
					if full.is_empty() or top.is_empty(): return _no("нет кадра %s %s %s %d" % [who, anim, dir, f])
					if full[0].get_size() != Vector2i(62, 60) or full[1] != top[1] or not Rect2(0, 0, 62, 60).has_point(full[1]): return _no("размер или ладонь %s %s %s" % [who, anim, dir])
					if full[0].get_used_rect().get_area() < 380: return _no("пустой кадр %s %s %s %d" % [who, anim, dir, f])
					seen[full[0].get_data()] = true
				if seen.size() < 2 and anim.begins_with("smooth_"): return _no("застыл %s %s %s" % [who, anim, dir])
		var shot: Array = H.frame(who, "se", "stride", 3)
		if shot.size() < 3 or shot[2] == null: return _no("нет карты света " + who)
		var off := 0
		for y in 60:
			for x in 62:
				if (shot[0].get_pixel(x, y).a > 0.5) != (shot[2].get_pixel(x, y).a > 0.5): off += 1
		if off > 40: return _no("карта света мимо %s %d" % [who, off])
		for f in 12:
			for gait in ["feet_stride", "feet_dash"]:
				if H.frame(who, "se", gait, f).is_empty(): return _no("нет ног %s" % who)
		if g.Pix.costume("rig:%s:down:breathe" % who, 0).get_data() == H.frame(who, "down", "breathe", 0)[0].get_data(): return _no("житель нарисован по-старому %s" % who)
	for anim in {"breathe": 1, "kneel": 8, "fade": 12}:
		for dir in ["down", "se", "right", "ne", "up", "left"]:
			var seen := {}
			for f in {"breathe": 1, "kneel": 8, "fade": 12}[anim]:
				var full: Array = H.frame("father", dir, anim, f)
				if full.is_empty() or full[0].get_used_rect().get_area() < 380: return _no("нет кадра father %s %s %d" % [anim, dir, f])
				seen[full[0].get_data()] = true
			if anim != "breathe" and seen.size() < 4: return _no("Даниял застыл %s %s" % [anim, dir])
	for who in ["bather", "bather2"]:
		for anim in ["breathe", "sip"]:
			if H.frame(who, "down", anim, 0).is_empty(): return _no("нет купальщика " + who)
	return H._crowd.size() <= H.KEEP


# дома: шесть видов, у каждого стена до мостовой, дверь на месте, снег сверху и свет в окнах; соседи в ряду разные
static func _houses() -> bool:
	var F := preload("res://facades.gd")
	for kind in F.Info.ALL:
		var sheet: Array = F.sheet(kind)
		if sheet.is_empty(): return _no("нет домов " + kind)
		for v in F.Info.ALL[kind].size():
			var inf: Dictionary = F.Info.ALL[kind][v]
			var at := Vector2i(0, v * F.H)
			var im: Image = sheet[0]
			for x in F.W:
				if im.get_pixel(at.x + x, at.y + F.FOOT - 3).a < 0.5: return _no("дом висит над мостовой %s %d %d" % [kind, v, x])
			if inf["door"] < 16 or inf["door"] > F.W - 16: return _no("дверь за краем %s %d" % [kind, v])
			if im.get_region(Rect2i(at + Vector2i(F.W, 0), Vector2i(F.W, 80))).get_used_rect().get_area() < 900: return _no("нет снега %s %d" % [kind, v])
			for w in inf["win"]:
				if im.get_region(Rect2i(at + Vector2i(F.W * 2 + w[0] - 6, F.FOOT - w[1] - 6), Vector2i(12, 12))).get_used_rect().get_area() < 30: return _no("окно не светится %s %d %s" % [kind, v, w])
	# лавки: товар решает ряд, навес качается; большие здания того же размера, что прежние рисунки
	for q in [["atlas", 1], ["sabre", 2], ["non", 3], ["kumgan", 4], ["melon", 0]]:
		if F.stall({"goods": [q[0]]}, 2) != 8 + q[1] * 4 + 2: return _no("лавка не по товару " + q[0])
	for k in 20:
		if F.stall_image(8 + k).get_used_rect().get_area() < 2000: return _no("пустая лавка %d" % k)
	for k in 32:
		if F.awning_image(k).get_used_rect().get_area() < 1500 or F.awning_image(k).get_data() == F.awning_image(k / 8 * 8 + (k + 1) % 8).get_data(): return _no("навес застыл %d" % k)
	# глаза оживших воинов: ровно тот цвет, что light.gdshader оставляет гореть
	for anim in ["walk", "idle", "slash", "rise", "heap"]:
		var im: Image = F.Hero3D._read("res://art/mobs/bones/%s.webp" % anim, true)
		var lit := 0
		for y in im.get_height():
			for x in im.get_width():
				var q := im.get_pixel(x, y)
				lit += int(q.a > 0.5 and Vector3(q.r - 0.302, q.g - 1.0, q.b - 0.851).length() < 0.02)
		if lit < 8 * im.get_width() / 96: return _no("у воина не горят глаза " + anim)
	var W := preload("res://wonders.gd")
	for name in F.Hero3D.BUILT:
		var new := W.make(name, 0)
		F.Hero3D.on = false
		var old := W.make(name, 0)
		F.Hero3D.on = true
		if new.get_size() != old.get_size() or new.get_data() == old.get_data(): return _no("здание " + name)
	for room in F.LAND:
		var row := []
		for k in 12:
			row.append(F.pick(room, 317 + k * 292, row))
			if room != "tea" and k > 0 and row[k]["pic"] == row[k - 1]["pic"]: return _no("два одинаковых дома подряд " + room)
	return true


static func _no(why: String) -> bool:
	print("HERO3D: ", why)
	return false

static func _pic(t: Texture2D) -> PackedByteArray:
	return (t.diffuse_texture if t is CanvasTexture else t).get_image().get_data()
