extends RefCounted
# Указатель: --scn --district=city --only=pointer_test
const City := preload("res://tools/city_test.gd")
const Pointer := preload("res://pointer.gd")
static var g


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	City._fresh("bazaar")
	g._update_play(1.0 / 30.0)
	g._update_cam(5.0)
	var near: Vector2 = Pointer.on_screen(g, g.hero.pos)
	City._say("цель у вора: на экране", Pointer.SCREEN.has_point(near), near)
	var far: Vector2 = Pointer.on_screen(g, g.hero.pos + Vector2(3000, 0))
	City._say("дальняя цель: стрелка у края", not Pointer.SCREEN.has_point(far) and far.x > Pointer.SCREEN.end.x, far)
	return "pointer ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
