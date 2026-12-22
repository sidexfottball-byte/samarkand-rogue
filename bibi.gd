extends RefCounted
# Биби-Ханым, великая стройка. Фишка: канаты между лесами и грузы на блоках, которые роняют на охрану.
# Ловушка: гнилые доски на лесах. Идёшь крадучись — держат, бежишь — проваливаешься.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const Tricks := preload("res://tricks.gd")


static func fill(g) -> void:
	Tricks.wonder(g, "bibi_portal", 32.0, 3.9)
	Places._hatch(g, 17.4, 32.6)
	for v: Vector2 in [Vector2(20.0, 20.0), Vector2(21.6, 20.4), Vector2(43.0, 21.0), Vector2(27.0, 27.0), Vector2(39.4, 27.6)]:
		g._prop("bricks", v.x, v.y, g._circ(24))
	g._prop("cart", 33.0, 21.6, [[Vector2(-20, -8), 24.0], [Vector2(20, -8), 24.0]], true)
	Places._box(g, [Vector2(46.6, 16.4), Vector2(46.8, 31.6)])
	Places._hide(g, 24.0, 32.4)
	Places._hide(g, 45.0, 23.6)
	Places._lamps(g, [Vector2(26.0, 17.0), Vector2(38.0, 17.0)])
	Places._weapon(g, 28.6, 28.8, "warhammer")
	# лестницы на леса и вниз, за спину охране
	Places._way(g, "ladder", Vector2(18.0, 15.4), "Залезть на леса", "ladder_top", Vector2(15.8, 6.9), "Спуститься во двор")
	Places._way(g, "ladder_top", Vector2(5.6, 6.9), "Спуститься внутрь", "ladder", Vector2(5.4, 19.4), "Залезть на леса")
	Places._way(g, "ladder", Vector2(46.0, 15.4), "Залезть на леса", "ladder_top", Vector2(48.2, 6.9), "Спуститься во двор")
	Places._way(g, "ladder_top", Vector2(58.4, 6.9), "Спуститься внутрь", "ladder", Vector2(58.6, 19.4), "Залезть на леса")
	# канаты: между лесами над главным айваном и вниз, на середину двора
	Tricks.rope(g, Vector2(16.8, 5.4), Vector2(47.2, 5.4), "Скользнуть по канату")
	Tricks.rope(g, Vector2(13.6, 7.4), Vector2(26.4, 21.4), "Съехать во двор", false)
	Tricks.rope(g, Vector2(50.4, 7.4), Vector2(37.6, 21.4), "Съехать во двор", false)
	for v: Vector2 in [Vector2(9.0, 7.0), Vector2(11.4, 6.2), Vector2(8.0, 5.2)]:
		Tricks.plank(g, v.x, v.y, Vector2(7.6, 25.0))
	for v: Vector2 in [Vector2(55.0, 7.0), Vector2(52.6, 6.2), Vector2(56.0, 5.2)]:
		Tricks.plank(g, v.x, v.y, Vector2(56.4, 25.0))
	Places._loot(g, "sack", 10.4, 4.9, "Сусальное золото", 26, 0.8)
	Places._loot(g, "sack", 53.6, 4.9, "Лазурит в мешке", 34, 0.8)
	Places._stash(g, 58.4, 5.0, 55)
	# грузы на блоках: ворот у стены, под грузом тень
	_load(g, Vector2(30.0, 24.2), Vector2(19.0, 25.4))
	_load(g, Vector2(35.0, 30.8), Vector2(43.8, 29.4))
	# кладовые за охраной
	Places._chest(g, 7.4, 30.6, "Шкатулка зодчего", 0, 4, true)
	Places._loot(g, "coinpile", 9.6, 20.0, "Плата каменщикам", 40, 1.0)
	Places._chest(g, 56.4, 30.6, "Сундук подрядчика", 58, 3)
	Places._loot(g, "kumgan", 54.4, 20.0, "Серебряный кумган", 30, 0.7)
	Tricks.iron(g, 45.6, 31.8)
	Tricks.iron(g, 25.0, 9.2)
	# главный айван
	Places._pillars(g, [Vector2(25.0, 7.0), Vector2(39.0, 7.0)])
	Places._loot(g, "scrolls", 23.4, 5.4, "Чертежи арки", 26, 1.1, 22.0)
	Places._loot(g, "candle", 40.6, 5.4, "Бронзовый светильник", 36, 0.9, 10.0)
	g._enemy("shield", 14.6, 29.2, [Vector2(14.6, 29.2)], 0.0)
	g._enemy("shield", 49.6, 29.2, [Vector2(49.6, 29.2)], PI)
	g._enemy("watch", 24.0, 24.0, [Vector2(24, 24), Vector2(40, 24), Vector2(40, 30.8), Vector2(24, 30.8)])
	g._enemy("guard", 28.0, 18.4, [Vector2(28, 18.4), Vector2(37, 18.4)])
	g._enemy("archer", 32.4, 8.4, [Vector2(32.4, 8.4)], PI / 2.0)


# ---------- груз ----------

static func _load(g, at: Vector2, winch: Vector2) -> void:
	var p: Dictionary = g._prop("load", at.x, at.y, [], false, "deco", {"high": 170.0, "fall": false, "down": false})
	p["draw"] = func(c, q): _draw_load(g, c, q)
	var w := Places._use(g, "winch", winch.x, winch.y, g._circ(16), "Отпустить груз", func(gm, q):
		q["kind"] = "deco"
		q["load"]["fall"] = true
		gm._sfx("scrape", q["pos"], 0.0))
	w["load"] = p


static func _draw_load(g, c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	if p["down"]:
		Pix.shadow(c, at + Vector2(0, -4), 44.0, 0.4)
		Pix.spr(c, "bricks", at, 3)
		return
	var high := float(p["high"])
	# тень и круг: видно, куда упадёт
	Pix.shadow(c, at, 52.0, 0.55)
	c.draw_arc(at, 58.0, 0.0, TAU, 28, Color(1.0, 0.75, 0.3, 0.25 + 0.15 * sin(g.time * 4.0)), 2.0)
	var top := at + Vector2(sin(g.time * 1.3 + at.x) * 5.0, -high)
	if not p["fall"]:
		c.draw_line(top + Vector2(0, -46), top + Vector2(0, -420), Color("2a1c18"), 6.0)
		c.draw_line(top + Vector2(0, -46), top + Vector2(0, -420), Color("d8c08a"), 2.0)
	Pix.spr(c, "load", top, 3)


static func update(g, dt: float) -> void:
	for p in g.props:
		if p["name"] != "load" or not p["fall"] or p["down"]:
			continue
		p["speed"] = float(p.get("speed", 60.0)) + 1500.0 * dt
		p["high"] = float(p["high"]) - p["speed"] * dt
		if p["high"] > 0.0:
			continue
		p["down"] = true
		g.shake = 0.7
		g._sfx("smash", p["pos"], 2.0)
		g._fx_burst(p["pos"], 22, Color("c99a63"), 260.0, 0.7)
		g.juice.dust(p["pos"], 16, Vector2.ZERO, 1.8)
		for e in g.enemies:
			if not e.dead and not g._is_civ(e) and e.pos.distance_to(p["pos"]) < 86.0:
				g._kill_enemy(e, false)
		if g.hero.pos.distance_to(p["pos"]) < 70.0:
			g._hurt_hero(2, p["pos"])
		g._noise(p["pos"], 11.0)
