extends RefCounted
# Воздух: дым, искры, листья, брызги, перья, мотыльки. Кадры сняты в Blender (tools/blender/props.py: puff, leaf, splash).
# Почти всё считается из времени, без списка частиц: за краем экрана ничего не живёт. Список только у событий, и он ограничен.
const Pix := preload("res://pix.gd")
const Props := preload("res://props.gd")
const Hero3D := preload("res://hero3d.gd")
const CAP := 48                      # больше событий разом не держим
const PETAL := 0
const GREEN := 1
const GOLD := 2
const RED := 3
const FEATHER := 4
static var _sheets := {}
static var events: Array = []        # [что, где, когда, число]
static var clock := 0.0
static var stir := Vector2.INF       # вор: пыль в лучах расступается перед ним


static func on() -> bool:
	return Props.has("puff")


# вся полоса одной текстурой: частицы одного вида уходят на экран разом
static func _sheet(name: String) -> Texture2D:
	if not _sheets.has(name):
		var size: Array = Props.Info.ALL[name]
		var strip := Hero3D._read("res://art/props/%s.webp" % name, true)
		var w: int = size[0] * size[2]
		_sheets[name] = Pix._relief(strip.get_region(Rect2i(0, 0, w, size[1])), strip.get_region(Rect2i(0, size[1], w, size[1])))
	return _sheets[name]


# at — середина кадра
static func put(c: CanvasItem, name: String, frame: int, at: Vector2, mod := Color.WHITE, k := 1.5) -> void:
	var size: Array = Props.Info.ALL[name]
	var box := Vector2(size[0], size[1]) * k
	c.draw_texture_rect_region(_sheet(name), Rect2(((at - box * 0.5) / 1.5).round() * 1.5, box), Rect2(posmod(frame, size[2]) * size[0], 0, size[0], size[1]), mod)


# ---------- дым и огонь ----------

# струя: n клубов поднимаются на high, расходятся на wide, ветер сносит верх
static func plume(c: CanvasItem, at: Vector2, n: int, high: float, wide: float, col: Color, wind: float, rate := 0.42, k := 1.5) -> void:
	for i in n:
		var ph := fposmod(clock * rate + float(i) / n + at.x * 0.013, 1.0)
		var p := at + Vector2(sin(ph * 5.0 + i * 2.0) * wide * 0.35 + wind * ph * ph * wide * 0.9, -high * (1.0 - (1.0 - ph) * (1.0 - ph) * 0.35 - 0.65 * (1.0 - ph)))
		put(c, "puff", int(ph * 9.99), p, Color(col, col.a * minf(1.0, ph * 6.0) * (1.0 - ph * 0.75)), k)


# факел: угольки взлетают винтом и гаснут, над ними тонкий дымок
static func torch(c: CanvasItem, at: Vector2, t: float, wind: float) -> void:
	for i in 2:
		var ph := fposmod(t * 0.34 + i * 0.5 + at.x * 0.011, 1.0)
		put(c, "puff", 1 + int(ph * 6.0), at + Vector2(sin(ph * 4.0 + i) * 5.0 + wind * ph * 9.0, -30.0 - ph * 46.0), Color(0.42, 0.36, 0.40, 0.30 * sin(ph * PI)))
	embers(c, at + Vector2(0, -12), t, 6, 66.0, wind)


static func embers(c: CanvasItem, at: Vector2, t: float, n: int, high: float, wind: float) -> void:
	for i in n:
		var life := t * (0.62 + 0.09 * (i % 4)) + i * 0.37 + at.x * 0.01
		var ph := fposmod(life, 1.0)
		var turn := floorf(life) * 2.4 + i * 1.7          # каждый взлёт своим путём
		var p := at + Vector2(sin(turn) * 5.0 + sin(ph * 7.0 + turn) * (3.0 + 9.0 * ph) + wind * ph * 12.0, -high * ph * (0.75 + 0.25 * sin(turn * 3.0)))
		var hot := Color("fff0a8").lerp(Color("ff7a24"), minf(1.0, ph * 1.8))
		var w := 3.0 if ph < 0.45 and i % 2 == 0 else 1.5
		c.draw_rect(Rect2((p / 1.5).round() * 1.5, Vector2(w, w)), Color(hot, (1.0 - ph) * (0.75 + 0.25 * sin(t * 31.0 + i * 2.0))))


# мотыльки у ночного фонаря
static func moths(c: CanvasItem, at: Vector2, t: float, night: float) -> void:
	for i in 3:
		var a := t * (1.7 + 0.5 * i) + i * 2.1 + at.x
		var p := at + Vector2(cos(a) * (17.0 + 7.0 * sin(t * 0.9 + i)), sin(a * 1.6 + i) * 11.0)
		var wide := 1.5 if int(t * 16.0 + i) % 2 else 4.5
		c.draw_rect(Rect2(((p - Vector2(wide * 0.5, 0)) / 1.5).round() * 1.5, Vector2(wide, 1.5)), Color(1.0, 0.93, 0.76, 0.85 * night))


# ---------- листья ----------

static func leaf(c: CanvasItem, kind: int, turn: float, at: Vector2, a := 1.0) -> void:
	put(c, "leaf", kind * 8 + posmod(int(turn), 8), at, Color(1, 1, 1, a))


# с дерева слетает своё: лепестки, листья, зимой снег с веток. Лист кружит, ложится и тает
static func shed(c: CanvasItem, tree: Vector2, fruit: bool, season: int, t: float, wind: float) -> void:
	var n: int = [7 if fruit else 2, 1, 7, 2][season]
	for i in n:
		var span := 7.0 + (i % 3) * 1.6
		var life := t / span + Pix._h(int(tree.x), i, 31)
		var turn := int(life)
		var u := life - turn
		var side := Pix._h(turn, i, int(tree.x) % 97) * 2.0 - 1.0
		var start := tree + Vector2(side * 48.0, -76.0 - 42.0 * Pix._h(i, turn, 33) * (1.0 - absf(side) * 0.6))
		var foot := 10.0 * Pix._h(turn, i, 34) + 6.0
		if season == 3:
			# ком снега сорвался с ветки
			var drop := u * 6.0
			if drop < 1.0:
				for j in 4:
					var q := start + Vector2((j - 1.5) * 5.0 * drop + sin(j * 2.0) * 3.0, (tree.y + foot - start.y) * drop * drop - (j % 2) * 5.0)
					c.draw_rect(Rect2((q / 1.5).round() * 1.5, Vector2(3, 3)), Color(0.95, 0.98, 1.0, 0.95))
			continue
		var air := minf(1.0, u / 0.62)
		var p := Vector2(start.x + (sin(air * 9.0 + i) * 13.0 + wind * 5.0) * sin(air * PI * 0.5) + side * 16.0 * air + 22.0 * air, lerpf(start.y, tree.y + foot, air * (0.55 + 0.45 * air)))
		if u > 0.62:
			p = Vector2(start.x + sin(9.0 + i) * 13.0 + side * 16.0 + 22.0, tree.y + foot)
		var kind: int = [PETAL if fruit else GREEN, GREEN, (RED if fruit else GOLD) if i % 3 else GOLD, 0][season]
		leaf(c, kind, (air * 26.0 + i * 3.0) if u < 0.62 else 6.0 + i, p, minf(1.0, (1.0 - u) * 6.0))


# что ветер несёт по всему экрану; o — угол экрана в мире. Слои летят с разной скоростью, поэтому воздух глубокий
static func drift(c: CanvasItem, o: Vector2, season: int, t: float) -> void:
	for i in (22 if season == 0 else 24):
		var fall: float = 27.0 if season == 0 else 46.0
		var blow: float = (30.0 if season == 0 else 26.0) + 2.0 * (i % 9)
		var p := o + Vector2(fposmod(i * 193 + t * blow + 14.0 * sin(t * 1.6 + i) - o.x * 1.12, 1340.0) - 30.0, fposmod(i * 73 + t * (31.0 + fall) + 22.0 * sin(t + i) - o.y * 1.12, 800.0) - 40.0)
		leaf(c, PETAL if season == 0 else (RED if i % 3 == 0 else GOLD), t * (7.0 + i % 4) + i * 3, p, 0.95)


# ---------- вода ----------

# дождь бьёт по мостовой: каждый венчик в новом месте
static func rain(c: CanvasItem, o: Vector2, t: float, power: float, lvl) -> void:
	for i in 26:
		var life := t * (2.1 + 0.2 * (i % 4)) + i * 0.137
		var turn := int(life)
		var p := Vector2(Pix._h(turn, i, 51) * 1320.0, Pix._h(i, turn, 52) * 760.0)
		p = o + Vector2(fposmod(p.x - o.x, 1320.0) - 20.0, fposmod(p.y - o.y, 760.0) - 20.0)
		if lvl == null or lvl.is_floor(int(p.x / 48.0), int(p.y / 48.0)):      # по крышам не видно
			put(c, "splash", int((life - turn) * 6.0), p, Color(0.86, 0.94, 1.0, 0.75 * power))


static func note(what: String, at: Vector2, n := 0) -> void:
	if events.size() >= CAP:
		events.pop_front()
	events.append([what, at, clock, n])


# вода в домашнем бассейне: блики идут к борту, расходятся круги
static func pool(c: CanvasItem, box: Rect2, t: float) -> void:
	for i in 9:
		var ph := fposmod(t * 0.23 + i * 0.61, 1.0)
		var p := box.position + Vector2((0.12 + 0.76 * fposmod(i * 0.37 + ph * 0.10, 1.0)) * box.size.x, (0.16 + 0.70 * fposmod(i * 0.53, 1.0)) * box.size.y)
		c.draw_rect(Rect2((p / 1.5).round() * 1.5, Vector2(roundf((6.0 + 12.0 * sin(ph * PI)) / 1.5) * 1.5, 1.5)), Color(0.90, 1.0, 0.98, 0.75 * sin(ph * PI)))
	for i in 2:
		var ph := fposmod(t * 0.31 + i * 0.5, 1.0)
		var turn := floorf(t * 0.31 + i * 0.5)
		var at := box.position + Vector2(0.2 + 0.6 * Pix._h(int(turn), i, 61), 0.25 + 0.5 * Pix._h(i, int(turn), 62)) * box.size
		c.draw_set_transform(at, 0.0, Vector2(1.0, 0.55))
		c.draw_arc(Vector2.ZERO, 4.0 + 22.0 * ph, 0.0, TAU, 18, Color(0.88, 0.99, 1.0, 0.55 * (1.0 - ph)), 1.5)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------- каждый кадр ----------

static func step(g, t: float) -> void:
	clock = t
	stir = g.hero.pos
	if t < 0.1:
		events.clear()
	for i in range(events.size() - 1, -1, -1):
		if t - float(events[i][2]) > (3.4 if events[i][0] == "feather" else 0.42) or t < float(events[i][2]):
			events.remove_at(i)
	# в дождь прохожие тоже шлёпают по лужам
	if g.air.wet > 0.15:
		var beat := int(t * 60.0)
		for i in g.enemies.size():
			if (beat + i * 7) % 20 == 0:
				var e = g.enemies[i]
				if e.moving and not e.dead and g._in_view(e.pos, 20.0) and g.air.outside(g, e.pos):
					note("splash", e.pos + Vector2(4 if i % 2 else -4, 0))


static func draw(c: CanvasItem, seen: Callable) -> void:
	for e in events:
		if not seen.call(e[1], 60.0):
			continue
		var gone: float = clock - float(e[2])
		if e[0] == "splash":
			put(c, "splash", int(gone * 15.0), e[1], Color(0.90, 0.97, 1.0, 0.95))
		else:
			# перо качается из стороны в сторону и опускается
			var p: Vector2 = e[1] + Vector2(sin(gone * 3.2 + e[3]) * 15.0, -34.0 + minf(34.0, gone * 15.0))
			leaf(c, FEATHER, gone * 4.0 + e[3], p, minf(1.0, (3.4 - gone) * 2.0))
