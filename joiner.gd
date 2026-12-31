extends RefCounted
# Верстак в логове: из дерева, глины, камня, железа и шерсти делают всё для дома и дела (окно и мышь в bench.gd).
# Другого пути к вещам для дома нет: только верстак или кража. Готовое ложится в сумку (hoard.gd), инструменты и оружие сразу при воре.
# Монет верстак не просит. Чертежи: w дерево, i железо, s камень, k глина, b кирпич, j шерсть, c медь. Третье число — сколько штук выходит.
const LETTER := {"i": "iron", "w": "wood", "s": "stone", "k": "clay", "b": "brick", "j": "jun", "c": "copper", "m": "oil"}
const GOODS := ["iron", "wood", "stone", "clay", "brick", "jun", "copper", "oil"]
const HOUSE := [
	["sunduk", ["www", "wiw", "www"]], ["chest_blue", ["www", "wkw", "www"]], ["chest_iron", ["iwi", "w.w", "iwi"]], ["cupboard", ["www", "www", "www"]],
	["door", ["ww.", "ww.", "ww."]], ["lamp", [".i.", ".w.", ".w."]], ["lantern", [".i.", ".k.", ".w."]], ["wall_lamp", ["i..", "ik.", "..."]], ["brazier", ["i.i", ".i.", "i.i"]],
	["tahta", ["w..", "www", "w.w"]], ["table_low", ["...", "www", "w.w"]], ["table_long", ["www", "www", "w.w"]], ["stool", [".w.", "w.w", "..."]], ["bench", ["www", "...", "..."]],
	["divan", ["j.j", "jjj", "www"]], ["kurpacha", ["jjj", "jjj", "..."]], ["cushion", ["jj.", "jj.", "..."]],
	["screen", ["w.w", "w.w", "w.w"]], ["books", ["www", "w.w", "www"]], ["dishes", ["www", "kkk", "www"]], ["trophy", ["www", "...", "www"]],
	["rack", ["w.w", "wiw", "w.w"]], ["armor", ["www", ".i.", ".w."]], ["master", ["www", "s.s", "w.w"]], ["mirror", ["wiw", "wiw", "www"]],
	["jug", ["k.k", ".k.", "..."]], ["urn", [".k.", "k.k", ".k."]], ["hum", ["k.k", "k.k", "kkk"]], ["pot", ["k.k", "kkk", "..."]],
	["larder", ["www", "w.w", "w.w"]], ["trough", ["w.w", "www", "w.w"]], ["tub", ["w.w", "wiw", "www"]],
	["yaxchal", [".k.", "kbk", "bbb"]], ["sushila", ["www", ".w.", "w.w"]], ["sandal", [".j.", "www", "wkw"]], ["kigiz", ["jjj", "jjj", "jjj"]],
	["workbench", ["www", "wsw", "w.w"]], ["stone", [".s.", "sss", "sss"]], ["gifts", ["www", "...", "w.w"]], ["chess", ["ksk", "www", "w.w"]], ["beshik", ["w.w", "wjw", "www"]],
	["divan_blue", ["j.j", "jsj", "www"]], ["kurpacha_blue", ["jj.", "ss.", "jj."]], ["dastarkhan", ["jjj", "w.w", "..."]],
	["brass", [".c.", ".c.", "k.k"]], ["candles", ["k.k", "i.i", ".i."]], ["plant", [".w.", "k.k", "kkk"]], ["vase_blue", ["w.w", "k.k", ".k."]], ["lemon", [".w.", "www", "kkk"]],
	["dutar", ["..w", ".w.", "ww."]], ["samovar", ["c.c", "ccc", ".b."]], ["cage", ["wiw", "i.i", "www"]], ["fountain", ["s.s", ".s.", "sss"]],
	["suz_red", ["jjj", "jkj", "..."]], ["suz_blue", ["jjj", "jsj", "..."]], ["plates", ["k.k", ".k.", "k.k"]], ["shield", ["iwi", ".i.", "i.i"]], ["mask", ["w.w", "www", ".w."]], ["shelf_tools", ["i.i", "www", "..."]],
	["kovyor", ["jjj", "kkk", "jjj"]], ["rug_medal", ["kjk", "jjj", "kjk"]], ["rug_blue", ["sjs", "jjj", "sjs"]], ["rug_green", ["wjw", "jjj", "wjw"]], ["rug_guls", ["jkj", "kjk", "jkj"]],
	["rug_suzani", ["jwj", "kjk", "jwj"]], ["rug_stripes", ["jjj", "kkk", "..."]], ["path_red", ["jk.", "jk.", "jk."]],
	["kazan", ["i.i", "kkk", "k.k"]], ["tandir", ["bkb", "k.k", "kkk"]], ["lotok", ["w.w", "www", "..."]], ["horn", ["bbb", "bsb", "sbs"]], ["anvil", ["iii", ".i.", "www"]],
]


# механизмы (gears.gd)
const GEARS := [
	["shaft", [".w.", ".i.", "..."]], ["belt", ["...", "www", "..i"]], ["crank", [".w.", "wi.", ".w."]], ["gearbox", ["wi.", ".iw", "..."]],
	["waterwheel", ["www", "wiw", "wiw"]], ["windshaft", ["w.w", "wiw", "wiw"]], ["saw", [".i.", "iwi", "w.w"]], ["poplar", [".w.", "kwk", "..."]],
	["drill", ["iii", "wiw", ".i."]], ["press", ["iii", ".i.", "sss"]], ["bunker", ["w.w", "w.w", ".w."]], ["vat", ["w.w", "w.w", "wi."]], ["fan", ["iwi", ".w.", ".wi"]], ["furnace", ["b.b", "b.b", "sbb"]], ["engine", ["icc", "ici", "bbb"]], ["loader", ["ii.", ".iw", "www"]], ["sorter", ["wiw", "i.i", "wiw"]], ["unloader", ["ii.", ".w.", "www"]], ["rail", ["...", "wiw", "..."], 4], ["cart", ["w.w", "w.w", "iii"]], ["stop", [".i.", "w.w", "..."]], ["winch", ["wiw", ".w.", ".i."]], ["cauldron", ["iki", "ibi", "bbb"]], ["mixer", ["ww.", "wi.", ".i."]],
	["boiler", ["bbb", "bib", "bib"]],
	["pipe", ["k..", "k..", "k.."]], ["dynamo", ["ici", "iwc", "..w"]], ["bulb", [".k.", ".i.", ".i."]], ["heater", ["iii", "s.s", "..."]],
	["pump", [".i.", "wiw", ".w."]], ["grindstone", ["sss", "sws", "w.w"]], ["mill", ["sss", ".w.", "sss"]], ["feeder", ["w.w", "wiw", ".w."]], ["lift", ["wiw", "w.w", "iwi"]], ["siren", [".w.", "iii", ".i."]],
	["jar", [".i.", "k.k", "kkk"]], ["spire", [".c.", ".c.", ".c."]], ["wire", ["c..", "...", "..."], 3],
]


# смазки (oils.gd): масло на кунжутном, смолу томят из дерева в закрытом горшке
const OILS := [["moy", ["mmm", ".k.", "..."]], ["smola", ["www", "wkw", "..."]]]


static func _cells(rows: Array) -> Array:
	var out := []
	for line: String in rows:
		for ch in line:
			out.append(LETTER.get(ch, ""))
	return out


static func recipes(g) -> Array:
	var out := []
	# сначала то, что нужно на деле
	for r in g.Picks.todo(g):
		out.append({"key": r["id"], "name": r["name"], "plan": _cells(r["plan"]), "n": g.Picks.MADE + g.Yard.Burrow.Grow.plus("machine") if r["id"] == "picks" else 1, "tip": r["tip"], "raw": r})
	if not g.Needs.skin:
		out.append({"key": "skin", "name": "Бурдюк", "plan": _cells([".j.", "j.j", "jjj"]), "n": 1, "tip": "Четыре глотка воды с собой. Шерсть даёт овца", "spr": "waterskin"})
	if not "felt" in g.clothes_own:
		out.append({"key": "felt", "name": g.CLOTHES["felt"]["name"], "plan": _cells(["j.j", "jjj", "jjj"]), "n": 1, "tip": g.CLOTHES["felt"].get("short", g.CLOTHES["felt"]["use"]), "spr": "c_felt"})
	if not "postin" in g.clothes_own:
		out.append({"key": "postin", "name": g.CLOTHES["postin"]["name"], "plan": _cells(["jwj", "jjj", "j.j"]), "n": 1, "tip": "В мороз греет вчетверо дольше", "spr": "c_postin"})
	for q in OILS:      # яд и перец только у кузнеца
		out.append({"key": "oil:" + q[0], "name": g.Oils.LIST[q[0]]["name"], "plan": _cells(q[1]), "n": 1, "tip": "Флакон на %d ударов. С собой: %d" % [g.Oils.STROKES, g.Oils.have(q[0])], "oil": q[0],
			"off": "Больше трёх не унести" if g.Oils.have(q[0]) >= g.Oils.CAP else ""})
	out.append({"key": "brick", "name": "Кирпич", "plan": _cells([".k.", "kwk", ".k."]), "n": 4 + 2 * g.Yard.Burrow.Grow.plus("boiler"), "tip": "Обжечь глину на дровах. Пойдёт в печь, горн и стены", "icon": "brick"})
	for q in HOUSE + GEARS:
		var d: Dictionary = g.Yard.B.LIST[q[0]]
		var many: int = g.Yard.stock(g, q[0])
		var name_: String = String(d["name"]).get_slice(":", 0).trim_suffix(" для вещей")
		var use_: String = String(d["name"]).get_slice(":", 1).strip_edges() if ":" in String(d["name"]) else "Для дома"
		out.append({"key": "b:" + q[0], "name": name_, "plan": _cells(q[1]), "n": q[2] if q.size() > 2 else 1, "tip": use_.substr(0, 1).to_upper() + use_.substr(1) + (". Есть: %d" % many if many > 0 else ""), "block": q[0]})
	for r in g.Tiers.todo(g):      # медное и железное только на наковальне
		if r["id"].begins_with("wood_") or r["id"].begins_with("stone_"):
			out.append({"key": r["id"], "name": g.WEAPONS[r["id"]]["name"], "plan": _cells(r["plan"]), "n": 1, "tip": r["tip"].substr(0, 1).to_upper() + r["tip"].substr(1), "raw": r})
	return out


static func have(g, id: String) -> int:
	return g.Pouch.count(g, "herb:jun") if id == "jun" else (int(g.larder.get("oil", 0)) if id == "oil" else g.Yard.have(g, id))


static func where(id: String) -> String:
	return "Шерсть: остриги овцу в своём хлеву" if id == "jun" else ""


static func pay(g, plan: Array) -> void:
	for id in GOODS:
		var n: int = plan.count(id)
		if n > 0 and id == "jun":
			g.Pouch.take(g, "herb:jun", n)
		elif n > 0 and id == "oil":
			g.larder["oil"] = maxi(0, int(g.larder.get("oil", 0)) - n)
		elif n > 0:
			g.Yard.spend(g, {id: n})


# готово: что куда легло, теми же словами скажет окно
# last = false: дальше сделают ещё, звук и запись один раз в конце (bench.gd)
static func make(g, r: Dictionary, last := true) -> String:
	pay(g, r["plan"])
	if last:
		g._sfx("stick", null, 0.0)
		g._sfx("gear", null, -6.0)
	var word := ""
	if r.has("raw"):
		if r["raw"]["id"] == "picks":
			g.Yard.picks += int(r["n"]) - g.Picks.MADE
		word = g.Tiers.made(g, r["raw"]["id"])
	elif r.has("oil"):
		g.Oils.gain(r["oil"])
		word = g.Opt.say("%s: с собой %d. Намазать: {смазка}" % [r["name"], g.Oils.have(r["oil"])], false)
	elif r.has("block"):
		var id: String = r["block"]
		for i in int(r["n"]):
			g.Pouch.Hoard.add(g, id)
		g.Yard.show(id)
		word = g.Opt.say(("%s в сумке. Нажми B и поставь или возьми в сумке правой кнопкой." if g.Pouch.Hoard.is_thing(id) else "%s готова. Нажми B и поставь.") % r["name"], false)
	else:
		match r["key"]:
			"skin":
				g.Needs.skin = true
				g.Needs.sips = g.Needs.SIPS
				word = "Бурдюк готов и полон воды"
			"felt", "postin":
				g.clothes_own.append(r["key"])
				word = "%s ждёт на стойке с бронёй" % r["name"]
			"brick":
				g.Pouch.pick(g, "brick", int(r["n"]))
				word = "Кирпичей: %d" % g.Yard.have(g, "brick")
	if last:
		g._save()
	return word


static func object(g, at: Vector2) -> Dictionary:
	return {"kind": "workbench", "pos": at, "r": 74.0, "verb": "мастерить", "info": "мебель, сундуки, отмычки, утварь", "keep": true, "fail": "",
		"act": func():
			if g.foreign:
				g._lair_say("Чужой верстак: мастерит хозяин.")
				return true
			return g.pause.Bench.open(g, "bench", at)}
