extends RefCounted
# Общее для заданий внутри сценок (weight.gd, belt.gd, shard.gd): как ходит вор, что видно из-за угла, свет взгляда, цель и подсказка
# area — где можно ходить, walls — что загораживает взгляд, hard — круги [x, y, радиус в точках]; всё в плитках места, off — его угол
const TS := 48.0
const Glide := preload("res://glide.gd")
static var edge := 0.0      # докуда слева сверху полоски вора (vitals.gd): цель на них не заходит


static func put(m: Dictionary, p: Vector2, face: float, anim: String, fps: float) -> void:
	m["pos"] = p
	m["face"] = face
	m["to"] = null
	m["anim"] = anim
	m["fps"] = fps
	m["once"] = false
	m["walk"] = false
	m.erase("turn")
	m.erase("gone")


static func act(m: Dictionary, anim: String, fps: float, once := false) -> void:
	m["anim"] = anim
	m["fps"] = fps
	m["once"] = once
	m["t"] = 0.0


static func inside(area: Array, p: Vector2) -> bool:
	return area.any(func(r: Rect2): return r.has_point(p))


static func press(hard: Array, off: Vector2, p: Vector2) -> float:
	var worst := 0.0
	for c in hard:
		worst = maxf(worst, float(c[2]) + 12.0 - p.distance_to((Vector2(c[0], c[1]) + off) * TS))
	return worst


static func step(g, p: Vector2, d: Vector2, off: Vector2, area: Array, hard: Array) -> Vector2:
	for part: Vector2 in [Vector2(d.x, 0), Vector2(0, d.y)]:
		var open: bool = g.Stage.on.get("free", false)      # пол расчищен: невидимые вещи города не мешают, держат только area и hard
		var to: Vector2 = p + part if open else g._slide(p, part, 12.0)
		if not inside(area, to / TS - off):
			continue
		if press(hard, off, to) <= press(hard, off, p) + 0.001:
			p = to
		elif part != Vector2.ZERO:      # скользит вдоль круглого бока
			for c in hard:
				var o := (Vector2(c[0], c[1]) + off) * TS
				var r: float = c[2] + 12.0
				if to.distance_to(o) < r:
					var out := o + (to - o).normalized() * r
					if press(hard, off, out) <= 0.001 and (open or not g._blocked(out, 12.0)) and out.distance_to(p) < 9.0 and inside(area, out / TS - off):
						p = out
						break
	return p


# можно ли туда встать: то же, что проверяет step
static func fits(g, from: Vector2, at: Vector2, off: Vector2, area: Array, hard: Array) -> bool:
	if not inside(area, at / TS - off) or press(hard, off, at) > press(hard, off, from) + 0.001:
		return false
	return g.Stage.on.get("free", false) or not g._walled(from, at, 12.0) and g._prop_pen(at, 12.0) <= g._prop_pen(from, 12.0) + 0.001


# вор идёт сам: mv — куда жмёт игрок, low — крадётся
static func walk(g, m: Dictionary, mv: Vector2, low: bool, dt: float, off: Vector2, area: Array, hard: Array, speed := 178.0) -> bool:
	var going := mv.length() > 0.1
	if going:
		var d := mv.limit_length() * (104.0 if low else speed) * dt
		var was: Vector2 = m["pos"]
		m["pos"] = Glide.go(was, d, func(from, by): return step(g, from, by, off, area, hard), func(from, at): return fits(g, from, at, off, area, hard))      # упёрся краем: обходит сам
		m["face"] = rotate_toward(m["face"], mv.angle(), 12.0 * dt)
		m["gait"] = fposmod(m["gait"] + maxf((m["pos"] as Vector2).distance_to(was), d.length() * 0.35) / 5.0, 12.0)
	m["walk"] = going
	m["fps"] = 5.0
	m["anim"] = ("prowl" if low else "stride") if going else ("crouch" if low else "breathe")
	g.hero.pos = m["pos"]
	return going


static func clear(walls: Array, off: Vector2, a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 10.0)
	for k in range(1, n):
		var v := a.lerp(b, float(k) / n) / TS - off
		for r: Rect2 in walls:
			if r.has_point(v):
				return false
	return true


# насколько хорошо видно вора: 0 нет, 1 в упор. how — [докуда в плитках, половина угла]
static func seen(g, from: Vector2, face: float, how: Array, p: Vector2, walls: Array, off: Vector2, close := true) -> float:
	var to := p - from
	var d := to.length()
	if close and d < 40.0:
		return 1.0
	var reach: float = how[0] * TS
	if d > reach or absf(angle_difference(face, to.angle())) > how[1] or not clear(walls, off, from, p) or not g.lvl.los(from, p):
		return 0.0
	return clampf(1.2 - d / reach * 0.75, 0.4, 1.0)


static func cone(g, c: CanvasItem, from: Vector2, face: float, how: Array, notice: float, walls: Array, off: Vector2) -> void:
	var reach: float = how[0] * TS
	var pts := PackedVector2Array([from])
	for n in 15:
		var v := Vector2.from_angle(face + lerpf(-how[1], how[1], n / 14.0))
		var r := 14.0
		while r < reach:
			var q := from + v * (r + 10.0)
			var t: Vector2i = g.lvl.tile_of(q)
			if not g.lvl.is_floor(t.x, t.y) or walls.any(func(w: Rect2): return w.has_point(q / TS - off)):
				break
			r += 10.0
		pts.append(from + v * minf(r, reach))
	var tone := Color("ffd45a").lerp(Color("ff4a3a"), clampf(notice * 1.3, 0.0, 1.0))
	c.draw_colored_polygon(pts, Color(tone, 0.34 + 0.16 * notice))
	pts.append(from)
	c.draw_polyline(pts, Color(tone, 0.85), 2.5)


# круг на мостовой: здесь, среди людей, вора не видно
static func ring(c: CanvasItem, o: Vector2, r: float, t: float) -> void:
	c.draw_set_transform(o + Vector2(0, 2), 0.0, Vector2(1.0, 0.62))
	c.draw_circle(Vector2.ZERO, r, Color(0.25, 0.85, 0.75, 0.23 + 0.03 * sin(t * 2.4)))
	for k in 20:
		c.draw_arc(Vector2.ZERO, r, k * TAU / 20.0 + t * 0.12, (k + 0.55) * TAU / 20.0 + t * 0.12, 4, Color(0.5, 1.0, 0.9, 0.9), 3.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func eye(g, c: CanvasItem, top: Vector2, n: float) -> void:
	c.draw_circle(top, 11.0, Color(0.07, 0.05, 0.05, 0.85))
	c.draw_arc(top, 8.5, -PI / 2.0, -PI / 2.0 + TAU * n, 20, Color("ffd45a").lerp(Color("ff4a3a"), n), 4.0)
	g._ink(c, ThemeDB.fallback_font, top + Vector2(-10, 5), "!" if n > 0.6 else "?", HORIZONTAL_ALIGNMENT_CENTER, 20.0, 13, Color("fff3d8"))


static func say(g, c: CanvasItem, at: Vector2, text: String, dye: String, size := 14) -> void:
	caption(c, at, text, Color(dye), size)


# подпись над человеком: тёмная плашка под буквами, чтобы читалась и на светлой стене; длинная — в две строки
# at — середина нижней строки
static func caption(c: CanvasItem, at: Vector2, text: String, col: Color, size := 14, wide := 250.0) -> void:
	var f := ThemeDB.fallback_font
	var box := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, wide, size)
	var w := minf(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, box.x)
	var line := f.get_height(size)
	var from := at + Vector2(-wide / 2.0, -(box.y - line))
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.08, 0.05, 0.06, 0.78 * col.a)
	back.set_corner_radius_all(6)
	c.draw_style_box(back, Rect2(at.x - w / 2.0 - 8, from.y - f.get_ascent(size) - 3, w + 16, box.y + 6))
	c.draw_multiline_string(f, from, text, HORIZONTAL_ALIGNMENT_CENTER, wide, size, -1, col)


static func bar(c: CanvasItem, at: Vector2, share: float) -> void:
	c.draw_rect(Rect2(at + Vector2(-30, 0), Vector2(60, 9)), Color(0.07, 0.05, 0.05, 0.85))
	c.draw_rect(Rect2(at + Vector2(-28, 2), Vector2(56.0 * clampf(share, 0.0, 1.0), 5)), Color("ffd45a"))


static func arrow(c: CanvasItem, p: Vector2, t: float) -> void:      # стрелка: сюда
	p.y -= 5.0 * absf(sin(t * 3.2))
	for w in [[9.0, "2a1118"], [6.0, "ffd45a"]]:
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-w[0], -w[0] * 0.8), p + Vector2(w[0], -w[0] * 0.8), p + Vector2(0, w[0])]), Color(w[1]))


static func goal(c: CanvasItem, text: String, t: float, mid := 640.0) -> void:
	var f := ThemeDB.fallback_font
	var wide := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 70.0
	var x := mid - wide / 2.0
	var low := 0.0
	if mid < 400.0 and edge > 0.0:      # цель нарочно слева: встаёт под полосками
		x = maxf(20.0, x)
		low = 110.0
	else:
		x = maxf(x, edge)
	var box := Rect2(x, 18.0 + low - (70.0 + low) * (1.0 - smoothstep(0.0, 0.5, t)), wide, 46)
	c.draw_rect(box.grow(3), Color("2a1118"))
	c.draw_rect(box, Color("1f7672"))
	c.draw_rect(box.grow(-4), Color("e6b84e"), false, 1.5)
	c.draw_string(f, box.position + Vector2(35, 32), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("fdf4d8"))


static func tip(c: CanvasItem, text: String) -> void:
	if text == "":
		return
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 44.0
	c.draw_rect(Rect2(640 - w / 2.0, 646, w, 40), Color(0.07, 0.05, 0.05, 0.82))
	c.draw_string(f, Vector2(640 - w / 2.0 + 22, 673), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("ffe6a8"))


static func dark(c: CanvasItem, caught: float) -> void:
	if caught > 0.9:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.02, 0.04, smoothstep(0.9, 1.45, caught)))
