extends RefCounted
# Толпа стражи без тормозов. Пока ходят враги (один проход цикла), общее считается один раз на всех:
# свет на воре, вещи-преграды по клеткам и список того, что заслоняет взгляд. Вне прохода всё как обычно, без запаса.
const TS := 48.0
const CELL := 64.0
const R := 16.0                   # на такой радиус рассчитаны клетки

static var on := false
static var _props: Array = []     # для какого списка вещей посчитано
static var _near := {}            # клетка → [[место, радиус], …]
static var _shade := PackedVector3Array()      # что заслоняет взгляд: место и радиус
static var _lit_at := Vector2.INF
static var _lit := 0.0
static var _age := 0              # сколько проходов сетке: вещи почти не двигаются, пересобираем раз в несколько
static var _count := -1
static var fallen: Array = []     # поверженные этого кадра: их ищет взглядом каждый стражник


static func begin(g) -> void:
	on = true
	_lit_at = Vector2.INF
	fallen.clear()
	for e in g.enemies:
		if e.dead:
			fallen.append(e)
	_age += 1
	if _age < 10 and _count == g.props.size() and is_same(_props, g.props):
		return
	_age = 0
	_count = g.props.size()
	_props = g.props
	_near = {}
	_shade.clear()
	for p in g.props:
		var cols: Array = p["cols"]
		if cols.is_empty():
			continue
		for c in cols:
			var at: Vector2 = p["pos"] + c[0]
			var r: float = float(c[1])
			if p["los"]:
				_shade.append(Vector3(at.x, at.y, r * 0.8))
			var a := Vector2i(((at - Vector2.ONE * (r + R)) / CELL).floor())
			var b := Vector2i(((at + Vector2.ONE * (r + R)) / CELL).floor())
			for y in range(a.y, b.y + 1):
				for x in range(a.x, b.x + 1):
					var k := Vector2i(x, y)
					if _near.has(k):
						_near[k].append([at, r])
					else:
						_near[k] = [[at, r]]


static func end() -> void:
	on = false


# детям, гостям и прохожим та же сетка: они ходят сразу после стражи
static func again(g) -> void:
	on = _count == g.props.size() and is_same(_props, g.props)
	_lit_at = Vector2.INF


static func ready(g) -> bool:
	return on and is_same(_props, g.props)


static func pen(p: Vector2, r: float) -> float:
	var worst := 0.0
	for c in _near.get(Vector2i((p / CELL).floor()), []):
		worst = maxf(worst, r + c[1] - p.distance_to(c[0]))
	return worst


# между a и b ничего не стоит. Сперва грубо по коробке: почти все вещи города далеко в стороне
static func clear(a: Vector2, b: Vector2) -> bool:
	var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y))
	var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y))
	var d := b - a
	var dist := d.length()
	var dir := d / maxf(dist, 0.001)
	for q in _shade:
		if q.x + q.z < lo.x or q.x - q.z > hi.x or q.y + q.z < lo.y or q.y - q.z > hi.y:
			continue
		var at := Vector2(q.x, q.y)
		if (a + dir * clampf((at - a).dot(dir), 0.0, dist)).distance_to(at) < q.z:
			return false
	return true

# свет на воре: один на всех, кто на него смотрит
static func light(g, p: Vector2) -> float:
	if not ready(g):
		return g._light_at(p)
	if p != _lit_at:
		_lit_at = p
		_lit = g._light_at(p)
	return _lit


# край конуса: луч идёт от клетки к клетке, а не мелкими шагами
static func edge(lvl, pos: Vector2, face: float, half: float, rng: float, n := 16) -> PackedVector2Array:
	var eye := pos + Vector2(0, -6)
	var pts := PackedVector2Array([eye])
	for i in range(n + 1):
		var dir := Vector2.from_angle(face - half + 2.0 * half * float(i) / float(n))
		var r := reach(lvl, pos, dir, rng)
		if r > 6.0:              # луч, упёршийся в стену сразу, даёт точку в самом глазу: из таких многоугольник не собрать
			pts.append(eye + dir * r)
	return pts


static func reach(lvl, pos: Vector2, dir: Vector2, rng: float) -> float:
	var x := floori(pos.x / TS)
	var y := floori(pos.y / TS)
	var sx := 1 if dir.x > 0.0 else -1
	var sy := 1 if dir.y > 0.0 else -1
	var dx := TS / absf(dir.x) if absf(dir.x) > 0.0001 else INF
	var dy := TS / absf(dir.y) if absf(dir.y) > 0.0001 else INF
	var tx := (((x + 1) * TS - pos.x) if sx > 0 else (pos.x - x * TS)) / absf(dir.x) if dx < INF else INF
	var ty := (((y + 1) * TS - pos.y) if sy > 0 else (pos.y - y * TS)) / absf(dir.y) if dy < INF else INF
	while true:
		var t := minf(tx, ty)
		if t >= rng:
			return rng
		if tx < ty:
			x += sx
			tx += dx
		else:
			y += sy
			ty += dy
		if not lvl.is_floor(x, y):
			return t
	return rng

# ---------- все конусы одним рисунком: полсотни отдельных многоугольников каждый кадр тормозят сильнее самой стражи ----------

static var _pts := PackedVector2Array()
static var _cols := PackedColorArray()
static var _idx := PackedInt32Array()
static var _rim := PackedVector2Array()
static var _rim_cols := PackedColorArray()


static func fan(pts: PackedVector2Array, fill: Color, line: Color) -> void:
	var from := _pts.size()
	_pts.append_array(pts)
	var tint := PackedColorArray()
	tint.resize(pts.size())
	tint.fill(fill)
	_cols.append_array(tint)
	for i in range(1, pts.size() - 1):
		_idx.append(from)
		_idx.append(from + i)
		_idx.append(from + i + 1)
		_rim.append(pts[i])
		_rim.append(pts[i + 1])
		_rim_cols.append(line)


static func paint(c: CanvasItem) -> void:
	if _idx.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _idx, _pts, _cols)
	c.draw_multiline_colors(_rim, _rim_cols, 1.5)
	_pts.clear()
	_cols.clear()
	_idx.clear()
	_rim.clear()
	_rim_cols.clear()