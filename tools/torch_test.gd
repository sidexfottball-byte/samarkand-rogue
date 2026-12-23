extends RefCounted
# Факелы и палитры по всему городу: ни один не висит на двери, окне, лавке, вывеске, большом здании или перед вещью у стены
static func run(g) -> String:
	var bad := []
	g.city_on = true
	g.start_district = 0
	g.dest = "home"
	g._new_run()
	var town = g.town
	var F = preload("res://facades.gd")
	var on_house := 0
	for t: Vector2 in town.torches_all:
		var foot := (floorf(t.y / 48.0) + 1.0) * 48.0          # низ стены под пламенем
		foot += 0.0 if town.is_floor(int(t.x / 48.0), int(foot / 48.0)) else 48.0
		var tile := Vector2i(int(t.x / 48.0), int(foot / 48.0))
		if not town.is_floor(tile.x, tile.y) or town.is_floor(tile.x, tile.y - 1):
			bad.append("не на стене %s" % (t / 48.0))
			continue
		for f in town.fronts_all:
			var x: float = (t.x - 3.0 - f["p"].x * 3.0) / 1.5
			if absf(f["p"].y * 3.0 - foot) < 2.0 and x > 0.0 and x < 128.0:
				on_house += 1
				if f.has("pic") and not F.Info.ALL[f["kind"]][f["v"]]["torch"].any(func(q): return absf(q - x) < 1.5):
					bad.append("на фасаде %s x=%d %s" % [f["pic"], x, t / 48.0])
		for d in g.houses.doors:
			if absf(d["at"].x - t.x) < 27.0 and absf(d["at"].y - foot) < 60.0:
				bad.append("на двери %s %s" % [d["kind"], t / 48.0])
		for id in g.streets.yards:
			for p: Vector2 in g.streets.yards[id].get("doors", []) + g.streets.yards[id].get("ladders", []):
				if absf(p.x - t.x) < 27.0 and absf(p.y - foot) < 60.0:
					bad.append("на входе %s" % (t / 48.0))
		for p in town.props_all:
			if p.has("big") and p["big"].grow(-4.0).has_point(t):
				bad.append("на здании %s %s" % [p["name"], t / 48.0])
			elif p["name"] in ["darvoza", "door", "hatch", "stone_door", "ladder", "scrolls", "stall", "shield_rack", "f_kovyor", "suzani", "palace_door"] and absf(p["pos"].x - t.x) < 36.0 and p["pos"].y > foot - 60.0 and p["pos"].y < foot + 30.0:
				bad.append("на вещи %s %s" % [p["name"], t / 48.0])
	for k in town.fronts_all.size():
		for q in range(k):
			var a: Vector2i = town.fronts_all[k]["p"]
			var b: Vector2i = town.fronts_all[q]["p"]
			if a.y == b.y and absi(a.x - b.x) < 64:
				bad.append("дома внахлёст %s %s" % [a / 16, b / 16])
	# палитры: у каждого места свой цвет, соседи по карте не похожи
	var P := preload("res://palettes.gd")
	P.town_map(town)
	var seen := {}
	for c in town.cells:
		var mid := Vector2i(c["start"])
		var got: Color = P._town_layers[2].get_pixelv(mid)
		var want := Color(P.ALL[c["id"]]["c"][2])
		if Vector3(got.r - want.r, got.g - want.g, got.b - want.b).length() > 0.25:
			bad.append("цвет места %s: %s вместо %s" % [c["id"], got, want])
		for id in seen:
			if Vector3(got.r - seen[id].r, got.g - seen[id].g, got.b - seen[id].b).length() < 0.04:
				bad.append("%s и %s одного цвета" % [c["id"], id])
		seen[c["id"]] = got
	for l in bad.slice(0, 40):
		print("TORCH: ", l)
	if town.torches_all.size() < 200: bad.append("мало факелов")
	return "torch ok=%s всего=%d на домах=%d плохих=%d" % [bad.is_empty(), town.torches_all.size(), on_house, bad.size()]
