extends RefCounted
static func run(g) -> String:
	var R = g.Ropes
	for i in R.LIST.size():
		var r = R.by.get(i)
		if r == null: print("NO ", R.LIST[i]); continue
		print(R.LIST[i], " row ", int(r["a"].y / 48.0), " soft ", r["soft"].map(func(s): return [snappedf(s[0] / 48.0, .1), s[1]]), " foot blocked ", g._blocked(R.foot(r, 0), 13.0), g._blocked(R.foot(r, 1), 13.0))
		for p in g.town.props_all:
			if absf(p["pos"].y - r["a"].y) < 80 and p["pos"].x > r["a"].x - 30 and p["pos"].x < r["b"].x + 30 and not String(p["name"]).begins_with("rope_"): print("    ", p["name"], " ", p["kind"], " ", (p["pos"] - r["a"]) / 48.0)
	return "x"
