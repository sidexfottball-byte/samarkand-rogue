extends RefCounted
# Карта яруса подземелья (M). Видно комнаты, где вор уже был, и двери в соседние: там знак вопроса.
# Лист бумаги и рамку рисует bag.gd, тут только комнаты, ходы и значки.
const TS := 48.0
const Pix := preload("res://pix.gd")
const FIELD := Rect2(262, 150, 756, 400)      # сюда на листе ложится ярус
const INK := Color("4a3626")


static func here(g) -> bool:
	return g.town == null and g.lvl != null and g.lvl.key == "deep" and not g.deep.rooms.is_empty()


# помним, где побывал
static func step(g) -> void:
	var t: Vector2 = g.hero.pos / TS
	for r in g.deep.rooms:
		if not r.has("seen") and Rect2(r["box"]).has_point(t):
			r["seen"] = true


# 2 — был, 1 — видел дверь, 0 — не знает. Комнаты идут цепочкой, сосед — следующая по списку
static var nose := false


static func known(rooms: Array, k: int) -> int:
	if rooms[k].has("seen"):
		return 2
	if nose:
		return 2                       # навык «Чутьё»
	if k > 0 and rooms[k - 1].has("seen") or k < rooms.size() - 1 and rooms[k + 1].has("seen"):
		return 1
	return 0


# лист: масштаб и сдвиг. Считаем по всем комнатам, чтобы карта не прыгала, когда открываешь новую
static func fit(rooms: Array) -> Transform2D:
	var all := Rect2(rooms[0]["box"])
	for r in rooms:
		all = all.merge(Rect2(r["box"]))
	var s := minf(FIELD.size.x / all.size.x, FIELD.size.y / all.size.y)
	return Transform2D(0.0, Vector2(s, s), 0.0, FIELD.get_center() - all.get_center() * s)


# что нарисовать в комнате: [спрайт, кадр] или пусто
static func sign_of(g, r: Dictionary) -> Array:
	match r["kind"]:
		"start":
			return ["rope", 0]
		"rune":
			var st: Array = g.props.filter(func(p): return p["name"] == "rune_stone" and Rect2(r["box"]).has_point(p["pos"] / TS))
			return ["rune_stone", 1 if not st.is_empty() and st[0]["done"] else 0]
		"halt":
			return ["anvil", 0]
		"loot", "leap":
			return ["chest", 0]
		"end", "boss":
			return ["pit_stair", 0] if r["step"] == "open" else ["bones", 0]
	return []


static func draw(g, bag, c: CanvasItem) -> void:
	nose = g.deep.Halt.has(g, "nose")
	bag._draw_sheet(c)
	bag._map_heading(c, "ПРИВАЛ" if g.deep.Halt.on else "ЯРУС %d" % g.deep.floor_n, 105)
	var rooms: Array = g.deep.rooms
	var m := fit(rooms)
	# ходы под комнатами: рисуем, если известны оба конца
	for k in rooms.size() - 1:
		if maxi(known(rooms, k), known(rooms, k + 1)) == 2:
			var a: Vector2 = m * Rect2(rooms[k]["box"]).get_center()
			var b: Vector2 = m * Rect2(rooms[k + 1]["box"]).get_center()
			if absf(a.x - b.x) > absf(a.y - b.y):
				b.y = a.y
			else:
				b.x = a.x
			c.draw_line(a, b, INK, 20.0)
			c.draw_line(a, b, Color("c9a470"), 14.0)
	for k in rooms.size():
		var how := known(rooms, k)
		if how == 0:
			continue
		var r: Dictionary = rooms[k]
		var box: Rect2 = m * Rect2(r["box"])
		c.draw_rect(box, INK)
		c.draw_rect(box.grow(-3.0), Color("f0d6a4") if how == 2 else Color("a98a62"))
		if how == 1:
			c.draw_string(ThemeDB.fallback_font, Vector2(box.position.x, box.get_center().y + 14.0), "?", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 40, INK)
			continue
		var s := sign_of(g, r)
		if not s.is_empty():
			var art := Pix.tex(s[0], s[1])
			# значок в углу: середину комнаты оставляем метке вора
			var size := art.get_size() * minf(1.0, 60.0 / maxf(art.get_width(), art.get_height()))
			c.draw_texture_rect(art, Rect2((box.position + Vector2(10, 10)).round(), size), false)
	# вор: красный ромб, острый конец туда, куда он смотрит
	var me: Vector2 = m * (g.hero.pos / TS)
	var to := Vector2.from_angle(g.hero.face)
	var beat := 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.006)
	for layer in [[4.0, INK], [0.0, Color("d8402e")]]:
		var w: float = 9.0 * beat + layer[0]
		c.draw_colored_polygon(PackedVector2Array([me + to * w * 1.6, me + to.orthogonal() * w, me - to * w, me - to.orthogonal() * w]), layer[1])