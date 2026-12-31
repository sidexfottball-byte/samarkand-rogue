extends RefCounted
# Простуда вдвоём (chill.gd). Часть chill в tools/net_test.gd.
# Простыл хозяин: гость видит, как с него капает, как он набирает воздух и чихает. Сам гость здоров.
var t                    # сам net_test.gd
var g


func _init(test) -> void:
	t = test
	g = test.g


func host() -> void:
	g.god = true
	t._ok("друг рядом", await t._until(func(): return g.net.with_friend() and g.net.ghost.pos.distance_to(g.hero.pos) < 700.0, 20.0))
	await t._wait(1.0)
	g.Chill.soak = 80.0
	g.Chill.ill = g.day_n
	g.Chill.next = 2.0
	await t._until(func():
		g.Chill.soak = 80.0
		return g.Chill.next > 15.0, 14.0)
	t._ok("чихнул", g.Chill.next > 15.0, [g.Chill.next, g.Chill.can(g), g.Chill.hushed(g)])
	await t._wait(3.0)


func guest() -> void:
	await t._until(func(): return g.net.ghost != null, 20.0)
	g.hero.pos = g.Ropes._open(g, g.net.ghost.pos + Vector2(90, 20))
	g.cam_f = g.hero.pos - Vector2(640, 380)
	var saw := [false, false, false]
	await t._until(func():
		var o = g.net.ghost
		if o == null: return false
		saw[0] = saw[0] or o.wet_t > 0.0
		saw[1] = saw[1] or o.show.get("move", "") == "achoo" and o.show["frame"] >= 9.0
		saw[2] = saw[2] or g.floaters.any(func(f): return "апчхи" in f["text"])
		return saw[1] and saw[2] and saw[0], 24.0)
	t._ok("видел капли", saw[0])
	t._ok("видел движение чиха", saw[1])
	t._ok("видел слово и слышал", saw[2] and g.net.acts.played.has("sneeze"), g.net.acts.played)
	t._ok("сам здоров", g.Chill.ill == 0 and not g.Chill.on() and g.Chill.soak == 0.0, [g.Chill.ill, g.Chill.soak])
