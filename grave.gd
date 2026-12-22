extends RefCounted
# Старое кладбище. Фишка: ночью над могилами бродит огонёк. Крадись за ним — приведёт к кладу, побежишь — погаснет.
# Ловушка: просевшая земля над кяризом. Провалишься, но это и короткий путь вниз.
const TS := 48.0
const Tricks := preload("res://tricks.gd")
const Places := preload("res://places.gd")
const PATH := [Vector2(29.6, 22.6), Vector2(23.0, 24.6), Vector2(17.4, 21.4), Vector2(11.0, 23.6), Vector2(10.6, 13.0), Vector2(20.6, 10.4), Vector2(34.4, 14.6)]
const GOLD := 95


static func add(g) -> void:
	Tricks.wonder(g, "old_dome", 51.5, 5.9)
	Tricks.pit(g, 27.0, 19.4, Vector2(24.0, 41.0))
	Tricks.pit(g, 14.6, 14.8, Vector2(11.0, 41.4))
	Tricks.pit(g, 48.6, 27.4, Vector2(50.0, 38.6))
	var pts := []
	for v: Vector2 in PATH:
		pts.append((v + g.build_off) * TS)
	var p: Dictionary = g._prop("wisp", PATH[0].x, PATH[0].y, [], false, "deco", {"pts": pts, "i": 0, "off": 0.0, "done": false})
	p["draw"] = func(c, q): _draw(g, c, q)
	p["glow"] = func(): return [p["pos"] + Vector2(0, -34), 190.0, 0.9, Color(0.45, 1.0, 0.9)] if shown(g, p) else []


static func shown(g, p: Dictionary) -> bool:
	return not p["done"] and p["off"] <= 0.0 and not g._is_day()


static func _draw(g, c: CanvasItem, p: Dictionary) -> void:
	if not shown(g, p):
		return
	var at: Vector2 = p["pos"] + Vector2(sin(g.time * 2.1) * 6.0, -40.0 + sin(g.time * 3.3) * 7.0)
	for k in 3:
		c.draw_circle(at, 44.0 - k * 14.0, Color(0.35, 0.95, 0.85, 0.08 + 0.06 * k))
	preload("res://pix.gd").spr(c, "wisp", at + Vector2(0, 16), 3, int(g.time * 9.0) % 3)


static func update(g, dt: float) -> void:
	var h = g.hero
	for p in g.props:
		if p["name"] != "wisp" or p["done"]:
			continue
		if p["off"] > 0.0:
			p["off"] = maxf(0.0, float(p["off"]) - dt)
			if p["off"] <= 0.0:
				p["i"] = 0
				p["pos"] = p["pts"][0]
			continue
		if not shown(g, p):
			continue
		var near: float = p["pos"].distance_to(h.pos)
		if near < 220.0 and h.moving and not h.sneaking:
			# испугался топота
			p["off"] = 7.0
			g._fx_burst(p["pos"] + Vector2(0, -40), 14, Color("6ff0dc"), 130.0, 0.6)
			g._float("Погас...", p["pos"] + Vector2(-34, -90), Color("6ff0dc"))
			g._sfx("whoosh", p["pos"], -8.0)
			continue
		var to: Vector2 = p["pts"][p["i"]]
		if p["pos"].distance_to(to) > 2.0:
			p["pos"] = p["pos"].move_toward(to, 96.0 * dt)
		elif near < 150.0:
			if p["i"] < p["pts"].size() - 1:
				p["i"] += 1
			else:
				p["done"] = true
				g._fx_burst(p["pos"] + Vector2(0, -30), 26, Color("6ff0dc"), 200.0, 0.9)
				g._sfx("hatch", p["pos"], -2.0)
				g._float("Здесь!", p["pos"] + Vector2(-24, -100), Color("6ff0dc"))
				var was: Vector2 = g.build_off
				g.build_off = Vector2.ZERO
				Places._stash(g, p["pos"].x / TS, p["pos"].y / TS, GOLD)
				g.build_off = was
