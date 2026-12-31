extends RefCounted
# Спящие в домах лежат на постели: голова на подушке, тело под одеялом. --scn --district=city --only=sleep_test
const City := preload("res://tools/city_test.gd")
const Art := preload("res://house_art.gd")


# где на экране лежат непрозрачные точки картинки; at — низ по центру, k — во сколько раз растянута
static func _box(t: Texture2D, at: Vector2) -> Rect2:
	var im: Image = (t.diffuse_texture if t is CanvasTexture else t).get_image()
	var u := Rect2(im.get_used_rect())
	var sz := t.get_size() * 1.5
	return Rect2(at - Vector2(sz.x / 2.0, sz.y) + u.position * 1.5, u.size * 1.5)


static func run(g) -> String:
	City.g = g
	City.bad = []
	g.city_on = true
	g.save_path = "user://sleep_test.json"
	g.live = true
	var looks := {}
	var H = g.houses
	for kind in ["poor", "upper", "rich", "tea"]:
		for n in 3:
			seed(100 + n)
			H.demo(g, kind, "night")
			for e in H.folk:
				if e.job["step"] != "sleep":
					continue
				looks[e.style] = true
				var bed: Array = g.props.filter(func(p): return p["name"] == "bed" and (p["pos"] as Vector2).distance_to(e.pos + H.BED) < 2.0)
				City._say("%s: %s спит на постели" % [kind, e.style], bed.size() == 1, [e.pos / 48.0, bed.size()])
			H.leave(g) if H.has_method("leave") else null
	print("SLEEP облики ", looks.keys())
	City._say("облики видели", looks.size() >= 5, looks.keys())
	for s in ["elder", "citizen_w", "citizen", "citizen2", "smith", "merchant", "trader_w", "cook"]:
		var bed := _box(Art.tex("bed", 0), H.BED)
		var pillow := Rect2(bed.position + Vector2(3, 9), Vector2(38, 30))
		var man := _box(g.Pix.detailed("rig:%s:right:die" % s, 2), H.LIE)
		var over := _box(Art.tex("blanket", 0), H.OVER)
		var head := man.position + Vector2(18.0, man.size.y * 0.5)
		City._say(s + ": голова на подушке", pillow.has_point(head), [pillow, head])
		City._say(s + ": не свисает с постели", man.position.x >= bed.position.x - 4.0 and man.end.x <= bed.end.x + 4.0 and man.end.y <= bed.end.y + 6.0, [bed, man])
		City._say(s + ": тело под одеялом", over.end.x >= man.end.x and over.end.y >= man.end.y - 3.0 and over.position.x <= man.position.x + 42.0 and over.position.x > head.x and over.end.y <= bed.end.y + 6.0 and over.end.x <= bed.end.x + 4.0, [over, man, bed])
	return "sleep ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
