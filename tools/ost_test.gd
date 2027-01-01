extends RefCounted
# Записанная музыка и звуки: --scn --district=city --only=ost_test
# Каждому месту и боссу своя дорожка; переход плавный, без скачков громкости и без дёрганья туда-сюда.
const City := preload("res://tools/city_test.gd")
const Ost := preload("res://ost.gd")
const Pack := preload("res://sfxpack.gd")


static func run(g) -> String:
	City.g = g
	City.bad = []
	var ok := City._say
	g.save_path = "user://ost_test.json"
	City._fresh("bazaar")
	g.enemies = []
	g.mus_ready = true

	# все дорожки и записи на месте и зациклены как надо
	var whole := true
	for n in Ost.VOL:
		var s: AudioStreamOggVorbis = Ost.stream(n)
		whole = whole and s != null and s.loop and s.get_length() > 10.0
	for n in Pack.COUNT:
		for s: AudioStreamOggVorbis in Pack.takes(n):
			whole = whole and s != null and s.get_length() > 0.02 and s.loop == n.begins_with("lp_")
	ok.call("files", whole)

	var o = Ost.new()
	g.mode = "play"
	ok.call("lair", o.track(g, "mus_lair") == "home")
	ok.call("day", o.track(g, "mus_at_bazaar") == "bazaar" and o.track(g, "mus_day") == "bazaar")
	ok.call("night", o.track(g, "mus_at_bazaar_n") == "roofs" and o.track(g, "mus_night") == "roofs")
	ok.call("own", o.track(g, "mus_at_mahalla") == "mus_at_mahalla" and o.track(g, "mus_title") == "mus_title")

	# погоня: один стражник одна тема, толпа другая; начатую на меньшую не меняем
	var a = g._enemy("guard", 20.0, 30.0, [Vector2(20.0, 30.0)])
	a.state = "chase"
	g.enemies = [a]
	ok.call("chase", o.track(g, "mus_chase") == "chase")
	for k in 2:
		var more = g._enemy("guard", 21.0 + k, 30.0, [Vector2(21.0 + k, 30.0)])
		more.state = "chase"
		g.enemies.append(more)
	o.cur = "chase"
	ok.call("crowd", o.track(g, "mus_chase") == "fight_guards")
	o.cur = "fight_guards"
	g.enemies = [a]
	ok.call("keeps", o.track(g, "mus_chase") == "fight_guards")

	# переход: громкость меняется понемногу, обе дорожки переливаются
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	g.add_child(p)
	o = Ost.new()
	o.setup(p)
	g.enemies = []
	for i in 180:
		o.update(g, "mus_at_bazaar", 1.0 / 60.0)
	ok.call("starts", o.cur == "bazaar" and o.gain >= 0.99)
	# мгновенная смена места туда-сюда ничего не переключает
	for i in 30:
		o.update(g, "mus_at_mahalla" if i % 10 < 5 else "mus_at_bazaar", 1.0 / 60.0)
	ok.call("settles", o.cur == "bazaar")
	var jump := 0.0
	var last: float = o.gain
	var both := false
	g.enemies = [a]
	for i in 90:
		o.update(g, "mus_chase", 1.0 / 60.0)
		if o.cur == "chase" and i > 0:
			jump = maxf(jump, absf(o.gain - last))
		last = o.gain
		both = both or o.gain > 0.1 and o.old_gain > 0.1
	ok.call("smooth", o.cur == "chase" and both and jump < 0.05 and o.old == "")
	# после боя уходит долго, а не обрывается
	g.enemies = []
	for i in 140:
		o.update(g, "mus_at_bazaar", 1.0 / 60.0)
	ok.call("slow_out", o.cur == "bazaar" and o.old == "chase" and o.old_gain > 0.3)
	for i in 200:
		o.update(g, "mus_at_bazaar", 1.0 / 60.0)
	ok.call("done", o.old == "" and o.gain >= 0.99)
	o.main.stop()
	o.other.stop()

	# погода под ногами
	Pack.wet = true
	Pack.night = false
	Pack.sandy = false
	Pack.autumn = false
	ok.call("puddle", Pack.swap("step_stone") == "step_puddle" and Pack.swap("step_dirt") == "step_mud" and Pack.swap("step_wood") == "step_wood")
	Pack.wet = false
	Pack.night = true
	ok.call("crust", Pack.swap("step_snow") == "step_crust" and Pack.swap("step_stone") == "step_stone" and Pack.swap("clash") == "clash")

	return "ost ok=%s bad=%s" % [str(City.bad.is_empty()), str(City.bad)]
