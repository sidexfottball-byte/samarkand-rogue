extends RefCounted
# Куда смотрит вор. Гуляет или крадётся — туда, куда ведут кнопки; мышь его не крутит.
# В бою (рядом погоня, замах, удар, блок) — на курсор, и камера чуть сдвигается туда же. Бой кончился — ещё HOLD секунд помнит.
const Pix := preload("res://pix.gd")
const HOLD := 1.0
const NEAR := 420.0
const CHEST := Vector2(0, -34)      # взгляд считаем от груди: курсор водят вокруг тела, а не вокруг подошв
const DEAD := 24.0                  # курсор на самом воре: не вертится
const EDGE := 0.12                  # запас на границе двух сторон, чтобы не дёргался
const LAG := 0.07                   # отпустил две кнопки не разом: наискосок так наискосок и остаётся

static var shift := Vector2.ZERO    # сдвиг камеры


static func fight(g) -> bool:
	var h = g.hero
	if g.inp["attack"] or h.charge > 0.0 or h.ward_on:
		return true
	for e in g.enemies:
		if not e.dead and not e.far and (e.state == "chase" or e.windup > 0.0 or e.job.has("brain")) and e.pos.distance_to(h.pos) < NEAR and not g._is_civ(e):
			return true
	return false


# шаг: повернуться по ходу
static func step(g, v: Vector2, dt: float) -> void:
	var h = g.hero
	if h.atk_t > 0.0 or h.look_t > 0.0:
		return
	var turn := absf(angle_difference(h.face, v.angle()))
	var slant := absf(sin(2.0 * h.face)) > 0.9      # сейчас смотрит наискосок
	if g.live and slant and turn > 0.6 and turn < 0.95 and h.turn_t < LAG:
		h.turn_t += dt
		return
	h.turn_t = 0.0
	h.face = v.angle()


static func tick(g, dt: float) -> void:
	var h = g.hero
	if not g.live:
		h.look_t = 0.0
		return
	h.look_t = HOLD if fight(g) else maxf(0.0, h.look_t - dt)
	if h.look_t <= 0.0 or h.atk_t > 0.0:
		return
	var v: Vector2 = g.inp["aim"] - h.pos - CHEST
	if v.length() > DEAD:
		h.face = turned(h.face, v.angle())


# новая сторона, только если курсор ушёл за границу с запасом
static func turned(was: float, to: float) -> float:
	var side: Array = Pix.Thief.facing(Vector2.from_angle(was))
	if Pix.Thief.facing(Vector2.from_angle(to)) != side and Pix.Thief.facing(Vector2.from_angle(to - EDGE * signf(angle_difference(was, to)))) == side:
		return was
	return to


static func camera(g, dt: float) -> Vector2:
	var want := Vector2.ZERO
	if g.live and g.hero.look_t > 0.0 and not g.hero.dead and g.p2 == null and g.demo_aim.is_zero_approx():
		want = ((g.get_viewport().get_mouse_position() - Vector2(640, 360)) * 0.16).limit_length(90.0)
	shift = shift.lerp(want, 1.0 - exp(-4.0 * dt))
	return shift