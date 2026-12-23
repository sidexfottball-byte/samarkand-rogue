extends RefCounted
# Музыка районов и чайхана с музыкантами: --scn --district=city --only=band_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var Band = g.Band
	var Mus = g.Mus
	g.save_path = "user://band_test.json"
	g.city_on = true
	g.dest = "home"
	g.daytime = true
	g._advance_clock_to(g.DAY_START + 60.0)
	g._new_run()
	g.music_on = true
	g.mode = "play"
	# у каждого места города своя пьеса, днём и ночью
	var was: String = g.lvl.key
	var tunes := {}
	Band.by = false
	for c in g.town.cells:
		g.lvl.key = c["id"]
		g.enemies = g.enemies.filter(func(e): return e.state != "chase")
		g.mus_cur = ""
		tunes[g._music_want()] = c["id"]
	ok.call("шестнадцать разных", tunes.size() == g.town.cells.size() and g.town.cells.size() == 16, tunes)
	g.lvl.key = was
	for k in Mus.TUNES:
		var t: Dictionary = Mus.TUNES[k]
		ok.call("такты " + k, t["mel"].size() % int(t["beat"]) == 0 and t["mel"].any(func(d): return d >= 0))
	# две пьесы разные, зациклены и слышны
	var a: AudioStreamWAV = Mus.get_stream("mus_at_mahalla")
	var b: AudioStreamWAV = Mus.get_stream("mus_at_tea")
	for w in [a, b]:
		var peak := 0
		for i in range(0, w.data.size() - 1, 200):
			peak = maxi(peak, absi(w.data.decode_s16(i)))
		ok.call("звучит", w.loop_mode == AudioStreamWAV.LOOP_FORWARD and peak > 8000, peak)
	ok.call("разные", a.data != b.data)
	# музыканты у чайхан
	var bands: Array = g.town.props_all.filter(func(p): return p["name"] == "band")
	ok.call("чайханы с музыкой", bands.size() >= 3, bands.map(func(p): return g.town.cells[p["cell"]]["id"]))
	if bands.is_empty():
		return "band ok=false  нет музыкантов"
	print("  чайханы: ", bands.map(func(p): return "%s %s" % [g.town.cells[p["cell"]]["id"], (p["pos"] / 48.0).round()]))
	var p: Dictionary = bands[0]
	for q in bands:
		ok.call("двое", q["who"].size() == 2)
		ok.call("на полу", q["who"].all(func(e): return g.lvl.is_floor(g.lvl.tile_of(e.pos).x, g.lvl.tile_of(e.pos).y)))
	g.hero.pos = p["pos"] + Vector2(0, 60)
	for k in 40:
		g._step(1.0 / 30.0)
	ok.call("слышно чайхану", Band.by and g._music_want() == "mus_at_tea", [Band.by, g._music_want()])
	g.hero.coins = 3
	p["use"].call(g, p)
	ok.call("монета", g.hero.coins == 2 and Band.loud > 0.0 and g._mus_loud("mus_at_tea") > -10.0)
	ok.call("шаги тонут", Band.hush(g, g.hero.pos) < 1.0 and Band.hush(g, g.hero.pos + Vector2(2000, 0)) == 1.0)
	Band.loud = 0.0
	ok.call("тише", Band.hush(g, g.hero.pos) == 1.0)
	for e in p["who"]:
		e.state = "flee"
	ok.call("разбежались", Band.near(g, p["pos"], 100.0) == null)
	return "band ok=%s%s" % [str(bad.is_empty()), "" if bad.is_empty() else "  " + "; ".join(bad.slice(0, 8))]
