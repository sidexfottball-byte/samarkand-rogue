extends RefCounted
# Погасить светильник без заминки: --scn --district=city --only=relight_test
# Кусок, посчитанный в стороне, совпадает с полным пересчётом, и щелчок по фитилю не держит кадр.
const City := preload("res://tools/city_test.gd")


static func run(g) -> String:
	City.g = g
	City.bad = []
	var ok := City._say
	g.save_path = "user://relight_test.json"
	g.Sneaks.restore(null)
	City._fresh("home")
	g.clock = 900.0
	g.Sneaks.go(g, "feast", g.Sneaks.spot(g, "feast") + Vector2(0, 30))
	ok.call("на пиру", g.houses.on and g.light_map != null)
	var L: Array = g.Sneaks.S["lamps"]
	var before: Image = g.light_img.duplicate()
	var worst := 0.0
	for k in [0, 5, 6, L.size() - 1]:
		var a := Time.get_ticks_usec()
		g.Sneaks._snuff(g, L[k])
		worst = maxf(worst, (Time.get_ticks_usec() - a) / 1000.0)
	ok.call("щелчок не держит кадр", worst < 40.0, worst)
	g.Relight.finish(g)
	var part: Image = g.light_img.duplicate()
	ok.call("стало темнее", _diff(part, before)[1] > 0.2, _diff(part, before))
	g._bake_light()
	var d := _diff(part, g.light_img)
	ok.call("кусок сошёлся с полным расчётом", d[1] < 0.02, d)
	# зажгли снова: как было
	for k in [0, 5, 6, L.size() - 1]:
		g.Sneaks._light(g, L[k], 1.0)
		g.Relight.lamp(g, L[k]["lamp"])
	g.Relight.finish(g)
	d = _diff(g.light_img, before)
	ok.call("зажгли: как было", d[1] < 0.02, d)
	# ушёл, пока считалось: чужая карта цела
	g.Sneaks._snuff(g, L[0])
	g.houses.leave(g, Vector2.INF, true)
	var town: Image = g.light_img.duplicate()
	g.Relight.finish(g)
	ok.call("в городе свет свой", g.town != null and g.light_img.get_size() == town.get_size() and g.light_img.get_data() == town.get_data() and g.Relight.job.is_empty())
	return "relight ok=%s bad=%s" % [City.bad.is_empty(), City.bad]


# [сколько точек разошлось, наибольшая разница]
static func _diff(a: Image, b: Image) -> Array:
	var n := 0
	var top := 0.0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			var d := maxf(maxf(absf(p.r - q.r), absf(p.g - q.g)), maxf(absf(p.b - q.b), absf(p.a - q.a)))
			if d > 0.01:
				n += 1
			top = maxf(top, d)
	return [n, top]
