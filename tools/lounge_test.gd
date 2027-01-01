extends RefCounted
# Посиделки (lounge.gd): сел на повёрнутый диван, чай, крупный план. --scn --district=city --only=lounge_test
const Turns := preload("res://turns.gd")
const Lounge := preload("res://lounge.gd")


static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var Y = g.Yard
	var U = Y.Burrow
	var K = g.Cosy
	g.save_path = "user://lounge_test.json"
	g.city_on = true
	g.jail = null
	g.pen = []
	Y.restore(null)
	U.furnish(g)
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.jail = null
	g.den.crawl = 0.0
	for k in ["interact", "left_click"]:
		g.inp[k] = false
	g.inp["move"] = Vector2.ZERO
	var lot: Dictionary = U.lot
	var zoom_was = g.Opt.v["zoom"]
	g.Opt.v["zoom"] = true
	# ---- сел на повёрнутый диван: смотрит туда же
	var at: Vector2 = U.foot(Vector2i(3, 5)) - Vector2(0, 14)
	for q in [[1, PI], [2, -PI / 2.0], [3, 0.0], [0, PI / 2.0]]:
		K.reset()
		lot["blocks"]["3,5"] = ["divan", 2]
		Turns.mark(lot, "3,5", q[0])
		var o: Dictionary = K.object(g, lot, "3,5", "divan", at)
		o["act"].call()
		ok.call("смотрит %d" % q[0], is_equal_approx(K.seat["view"], q[1]) and K.seat["turn"] == q[0], K.seat)
	# ---- чай и крупный план
	ok.call("сперва без чая", not K.seat["tea"] and Lounge.zoom == 1.0)
	for i in 70:
		K.tick(g, 0.05)
		g._update_cam(0.05)
	ok.call("налил чаю", K.seat["tea"], K.seat)
	ok.call("кадр ближе", g.zoom > 1.25 and is_equal_approx(g.world.scale.x, g.zoom), [g.zoom, g.world.scale])
	K.rise(g)
	for i in 120:
		g._update_cam(0.05)
	ok.call("встал — кадр вернулся", g.zoom == 1.0 and Lounge.shift == Vector2.ZERO and g.world.scale == Vector2.ONE, [g.zoom, Lounge.shift])
	# ---- кто отключил зум, тому кадр не двигают; на табурете не кутаются
	g.Opt.v["zoom"] = false
	K.object(g, lot, "3,5", "divan", at)["act"].call()
	for i in 40:
		K.tick(g, 0.05)
		g._update_cam(0.05)
	ok.call("без зума", g.zoom == 1.0, g.zoom)
	ok.call("мягкое", Lounge.soft(K.seat) and not Lounge.soft({"id": "stool"}) and not Lounge.soft({}))
	K.reset()
	g.Opt.v["zoom"] = zoom_was
	return "lounge ok=%s bad=%s" % [bad.is_empty(), " | ".join(bad)]
