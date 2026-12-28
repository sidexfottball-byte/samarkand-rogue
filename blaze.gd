extends RefCounted
# Живой огонь (29.12): клубы летят, раздуваются, краснеют и тают дымом. Края у струи нет: каждый клуб гаснет сам по себе.
# p это место на полу, z высота над ним. Горячий клуб обжигает вора, пока не покраснел. Картинки: tools/blaze_art.py.
const Pix := preload("res://pix.gd")
const S := 48.0
const MOST := 620
const TONGUE := Vector2(40, 56)

class Bit:
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var z := 0.0
	var fall := 0.0                  # к какой высоте опускается
	var rise := 0.0
	var t := 0.0
	var life := 1.0
	var kin := 0
	var size := 1.0
	var hot := false

static var bits: Array[Bit] = []


static func clear() -> void:
	bits.clear()


static func add(p: Vector2, z: float, v: Vector2, life: float, size: float, rise := 30.0, hot := false) -> Bit:
	if bits.size() >= MOST:
		bits.pop_front()
	var b := Bit.new()
	b.p = p
	b.z = z
	b.fall = z
	b.v = v
	b.life = life
	b.size = size
	b.rise = rise
	b.hot = hot
	b.kin = randi() % 4
	bits.append(b)
	return b


# вспышка: во все стороны и вверх
static func burst(at: Vector2, n: int, speed: float, size := 1.3) -> void:
	for k in n:
		var a := TAU * k / n + randf() * 0.4
		add(at, randf_range(4.0, 26.0), Vector2(cos(a), sin(a) * 0.6) * speed * randf_range(0.4, 1.0), randf_range(0.45, 0.9), size * randf_range(0.7, 1.15), randf_range(40.0, 120.0))


static func column(at: Vector2, n: int) -> void:
	for k in n:
		add(at + Vector2(randf_range(-26, 26), randf_range(-12, 12)), randf_range(0.0, 60.0), Vector2(randf_range(-30, 30), 0), randf_range(0.5, 1.0), randf_range(1.0, 1.9), randf_range(160.0, 420.0))


static func update(g, dt: float) -> void:
	var h = g.hero
	var burn := false
	for b in bits:
		b.t += dt
		var u: float = b.t / b.life
		b.p += b.v * dt
		b.v *= exp(-0.55 * dt)
		if b.hot:
			b.z = lerpf(b.z, b.fall, 1.0 - exp(-7.0 * dt))
			if g._blocked(b.p, 3.0):
				b.p -= b.v * dt                    # о стену разбивается и растекается
				b.v = b.v.orthogonal() * randf_range(-0.35, 0.35)
				b.t += b.life * 0.12
			if u < 0.62 and not burn and b.z < 70.0 and b.p.distance_to(h.pos + Vector2(0, -10)) < 20.0 + 12.0 * u:
				burn = true
		b.z += b.rise * (0.4 + u) * dt
	bits = bits.filter(func(b): return b.t < b.life)
	if burn and h.ride == null and not h.dead and not g._rolled_away() and h.inv_t <= 0.0 and not g.Suits.fireproof(g):
		g._hurt_hero(1, h.pos - Vector2.from_angle(h.face))


static func draw(g, c: CanvasItem) -> void:
	var t: Texture2D = g.fx.sheet("gout")
	if t == null:
		return
	for b in bits:
		var f := clampi(int(b.t / b.life * 12.0), 0, 11)
		var s := S * 1.5 * b.size
		c.draw_texture_rect_region(t, Rect2((b.p + Vector2(-s * 0.5, -b.z - s * 0.5)).round(), Vector2(s, s)), Rect2(f * S, b.kin * S, S, S))


# огненный шар: ком змея
static func ball(g, c: CanvasItem, at: Vector2, size: float, seedy := 0.0) -> void:
	var t: Texture2D = g.fx.sheet("gout")
	if t != null:
		var f := 3 + int(g.time * 15.0 + seedy) % 3
		var s := S * 1.5 * size
		c.draw_texture_rect_region(t, Rect2((at - Vector2(s, s) * 0.5).round(), Vector2(s, s)), Rect2(f * S, (int(g.time * 9.0 + seedy) % 4) * S, S, S))


# язык пламени на полу
static func tongue(g, c: CanvasItem, at: Vector2, kin: int, size: float) -> void:
	var t: Texture2D = g.fx.sheet("tongue")
	if t != null:
		var s := TONGUE * 1.5 * size
		c.draw_texture_rect_region(t, Rect2((at - Vector2(s.x * 0.5, s.y - 6.0)).round(), s), Rect2((int(g.time * 14.0) + kin * 5) % 12 * TONGUE.x, kin % 3 * TONGUE.y, TONGUE.x, TONGUE.y))
