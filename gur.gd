extends RefCounted
# Гур-Эмир. Фишка: каменные воины склепа оживают, когда берёшь чашу, и идут, пока на них не смотришь.
# Ловушка: огненные решётки в полу, видно, как тлеют. Саму гробницу не грабят: чашу спрятал хранитель.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const Tricks := preload("res://tricks.gd")
const MEN := [Vector2(6.0, 38.2), Vector2(15.0, 38.2), Vector2(5.6, 32.4), Vector2(15.4, 32.4)]
const PACE := 150.0


static func fill(g) -> void:
	Tricks.wonder(g, "gur_dome", 32.0, 5.2)
	Places._hatch(g, 21.4, 35.6)
	Places._trees(g, [Vector2(22.4, 26.6), Vector2(41.6, 26.6), Vector2(41.6, 35.4)])
	g._prop("fountain", 32.0, 31.0, [[Vector2(0, -22), 66.0]])
	Places._lamps(g, [Vector2(29.6, 25.4), Vector2(34.6, 25.4)])
	Places._hide(g, 24.0, 35.8)
	# мавзолей: нефритовое надгробие в середине
	g._prop("jade", 32.0, 12.0, [[Vector2(-40, -12), 20.0], [Vector2(0, -12), 22.0], [Vector2(40, -12), 20.0]], false, "deco")
	Places._pillars(g, [Vector2(27.0, 10.0), Vector2(37.0, 10.0), Vector2(27.0, 15.4), Vector2(37.0, 15.4)])
	Places._loot(g, "candle", 28.6, 8.6, "Серебряный подсвечник", 38, 0.9, 10.0)
	Places._loot(g, "candle", 35.4, 8.6, "Серебряный подсвечник", 38, 0.9, 10.0)
	Places._way(g, "well", Vector2(37.2, 17.2), "Спуститься в склеп", "rope", Vector2(10.5, 30.6), "Подняться")
	# склеп: решётки волной поперёк, за ними чаша и воины
	Places._lamps(g, [Vector2(8.0, 40.2), Vector2(13.0, 40.2)])
	for k in 6:
		Tricks.fire(g, 5.0 + k * 2.2, 34.8, k * 0.43)
	var cup := Places._chest(g, 10.5, 39.4, "Тайник хранителя", 0, 4, true)
	Places._loot(g, "coinpile", 5.2, 40.2, "Старые дирхемы", 36, 1.0)
	Places._loot(g, "coinpile", 15.8, 40.2, "Старые дирхемы", 30, 1.0)
	g._prop("bones", 7.4, 36.4, [], false, "deco")
	g._prop("bones", 13.0, 33.4, [], false, "deco")
	for v: Vector2 in MEN:
		var p: Dictionary = g._prop("stone_man", v.x, v.y, [], false, "deco", {"cup": cup, "wake": 0.0, "hit": 0.0})
		p["home"] = p["pos"]
		p["draw"] = func(c, q): _draw_man(g, c, q)
	# медресе и ханака
	Places._loot(g, "scrolls", 7.4, 9.6, "Коран с золотом", 42, 1.1, 22.0)
	Places._loot(g, "scrolls", 16.4, 9.6, "Родословная Тимуридов", 30, 1.1, 22.0)
	Places._chest(g, 12.0, 9.4, "Сундук мутавалли", 46)
	Places._stash(g, 16.6, 17.4, 50)
	Places._loot(g, "suzani", 47.6, 17.6, "Молитвенный ковёр", 28, 1.0)
	Places._loot(g, "kumgan", 56.4, 9.6, "Медный кумган", 20, 0.7)
	Places._chest(g, 52.0, 9.4, "Пожертвования", 40)
	g._prop("urn", 56.8, 17.6, [], false, "heart", {"label": "Целебный кувшин", "time": 0.0})
	g._enemy("guard", 23.0, 33.4, [Vector2(23, 33.4), Vector2(41, 33.4)])
	g._enemy("watch", 25.0, 28.2, [Vector2(25, 28.2), Vector2(39.6, 28.2)])
	g._enemy("shield", 32.0, 16.0, [Vector2(32, 16)], PI / 2.0)
	g._enemy("guard", 8.0, 15.0, [Vector2(8, 15), Vector2(16, 15)])
	g._enemy("guard", 48.0, 14.0, [Vector2(48, 14), Vector2(56, 14)])


static func _draw_man(g, c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	Pix.shadow(c, at + Vector2(0, -3), 28.0, 0.5)
	var up: bool = p["wake"] >= 1.0
	if p["wake"] > 0.0 and not up:
		at.x += roundf(sin(g.time * 50.0) * 2.0)
	Pix.spr(c, "stone_man", at, 3, 1 if up else 0)
	if up:
		c.draw_circle(at + Vector2(0, -92), 26.0, Color(0.2, 0.95, 0.85, 0.10 + 0.05 * sin(g.time * 6.0)))


# вор смотрит на воина: лицом к нему и без стены между ними
static func seen(g, p: Dictionary) -> bool:
	var to: Vector2 = p["pos"] - g.hero.pos
	return g._angle_diff(g.hero.face, to.angle()) < 1.15 and g._los(g.hero.pos, p["pos"])


static func update(g, dt: float) -> void:
	var h = g.hero
	var t: Vector2i = g.lvl.tile_of(h.pos)
	var here: bool = g.lvl.room_name_at(t.x, t.y) == "gr_crypt" and not h.dead
	for p in g.props:
		if p["name"] != "stone_man":
			continue
		p["hit"] = maxf(0.0, float(p["hit"]) - dt)
		if not here:
			# вор ушёл: воины снова на местах
			if p["wake"] > 0.0:
				p["wake"] = 0.0
				p["pos"] = p["home"]
			continue
		if not p["cup"]["taken"] and not g.props.any(func(q): return q["kind"] == "letter" and q["taken"] and q["pos"].distance_to(p["cup"]["pos"]) < 260.0):      # чаша или письмо
			continue
		if p["wake"] <= 0.0:
			p["wake"] = 0.01
			g.shake = 0.5
			g._sfx("slab", p["pos"])
			if p["home"].distance_to(p["cup"]["pos"]) < 250.0 and p["home"].x < p["cup"]["pos"].x:
				g._say("Каменные воины проснулись. Смотри на них, и они замрут!", 5.0)
		if p["wake"] < 1.0:
			p["wake"] = minf(1.0, float(p["wake"]) + dt * 0.8)
			continue
		var to: Vector2 = h.pos - p["pos"]
		if seen(g, p):
			continue
		if to.length() > 44.0:
			var free := true
			var next: Vector2 = g._slide(p["pos"], to.normalized() * PACE * dt, 13.0)
			for q in g.props:
				if q["name"] == "stone_man" and q != p and q["pos"].distance_to(next) < 40.0 and q["pos"].distance_to(h.pos) < next.distance_to(h.pos):
					free = false
			if free:
				p["pos"] = next
		elif p["hit"] <= 0.0 and h.inv_t <= 0.0:
			p["hit"] = 1.4
			g._hurt_hero(1, p["pos"])
			h.kb = to.normalized() * 380.0
			g._sfx("hit_blunt", p["pos"])
