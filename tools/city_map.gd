extends RefCounted
# Общий вид города сверху без окна: --scn --district=city --only=city_map -- пишет user://city_map.png
# Белым — стража, красным — разбойники, голубым — прохожие, жёлтым — добыча, зелёным — укрытия, розовым — люки и двери.

static func run(g) -> String:
	var t0 := Time.get_ticks_msec()
	var town = g.town
	var K := 4                     # точка картинки = 4 точки арта
	var big := Image.create(town.W * 32 / K, town.H * 32 / K, false, Image.FORMAT_RGB8)
	for c in town.cells:
		c["sub"]._find_way()
		var im: Image = c["sub"].paint_alone()
		im.convert(Image.FORMAT_RGB8)
		im.resize(im.get_width() / K, im.get_height() / K, Image.INTERPOLATE_TRILINEAR)
		big.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(c["base"]) * 32 / K)
	var dot := func(p: Vector2, r: int, col: Color):
		big.fill_rect(Rect2i(Vector2i(p / 48.0 * 32.0 / K) - Vector2i(r, r), Vector2i(r * 2 + 1, r * 2 + 1)), col)
	for p in town.props_all:
		var k: String = p["kind"]
		if k in ["hatch", "use"]: dot.call(p["pos"], 4, Color("ff6ad0"))
		elif k == "hide": dot.call(p["pos"], 3, Color("50e070"))
		elif k == "keychest": dot.call(p["pos"], 5, Color("ff9a20"))
		elif k != "deco": dot.call(p["pos"], 2, Color("ffe040"))
		else: dot.call(p["pos"], 1, Color("808080"))
	for e in town.people_all:
		dot.call(e.pos, 3, Color("ff3030") if e.gang else (Color("60d0ff") if g._is_civ(e) else Color.WHITE))
	big.save_png("user://city_map.png")
	return "map %d ms %s" % [Time.get_ticks_msec() - t0, ProjectSettings.globalize_path("user://city_map.png")]
