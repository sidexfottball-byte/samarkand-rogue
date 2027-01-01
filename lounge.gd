extends RefCounted
# Посиделки в логове: сел на мягкое — наливает чай, тянет на колени курпачу, приходит кот, камера подходит ближе.
const Pix := preload("res://pix.gd")
const Turns := preload("res://turns.gd")
const SOFT := ["divan", "divan_blue", "bench", "cushion"]
const NEAR := 1.35
const TEA := 1.2           # через сколько секунд появляется пиала
const BLANKET := 1.7
const CAT := 2.4           # когда из-за дивана выходит кот
const WALK := 1.3

static var zoom := 1.0
static var shift := Vector2.ZERO    # насколько кадр сдвинут к вору, в точках экрана без приближения
static var spot := Vector2.ZERO     # куда смотрим; остаётся, пока камера отъезжает назад


static func reset() -> void:
	zoom = 1.0
	shift = Vector2.ZERO
	spot = Vector2.ZERO


static func soft(seat: Dictionary) -> bool:
	return not seat.is_empty() and seat["id"] in SOFT


static func tick(seat: Dictionary) -> void:
	if soft(seat) and seat["t"] > TEA:
		seat["tea"] = true


# view — левый верхний угол кадра логова; возвращает приближение на этот кадр
static func step(g, dt: float, view: Vector2) -> float:
	var on: bool = soft(g.Cosy.seat) and g.Cosy.seat["t"] > 0.4 and g.Opt.v["zoom"]
	if on:
		spot = g.Cosy.seat["at"] + Vector2(0, -30)
	var want := NEAR if on else 1.0
	zoom = lerpf(zoom, want, 1.0 - exp(-dt * 2.6))
	if absf(zoom - want) < 0.002:
		zoom = want
	var eye := spot - view
	shift = Vector2(clampf(eye.x, 0.0, 1280.0), clampf(eye.y, 0.0, 720.0)) * (1.0 - 1.0 / zoom)
	return zoom


# ноги на диване, повёрнутом боком: бёдра в сторону взгляда, голени вниз
static func side_legs(c: CanvasItem, top: Vector2, up: float, side: float) -> void:
	for far: float in [4.0, 0.0]:
		var from := Vector2(top.x - 3.0, top.y - 3.0 - far)
		var knee := from.x + side * 17.0
		c.draw_rect(Rect2(minf(from.x, knee) - 1.5, from.y - 1.5, absf(knee - from.x) + 6.0, 9), Color("1d1622"))
		c.draw_rect(Rect2(minf(from.x, knee), from.y, absf(knee - from.x) + 3.0, 6), Color("4c4258"))
		c.draw_rect(Rect2(knee - 3.0, from.y + 4, 9, up - 2.0), Color("1d1622"))
		c.draw_rect(Rect2(knee - 1.5, from.y + 4, 6, up - 3.5), Color("3b3346"))
		c.draw_rect(Rect2(knee - 3.0 + side * 2.0, from.y + up, 11, 6), Color("1d1622"))
		c.draw_rect(Rect2(knee - 1.5 + side * 2.0, from.y + up, 8, 4.5), Color("7a4a2c"))


# поверх вора: спинка дивана, курпача и кот
static func draw(g, c: CanvasItem, seat: Dictionary) -> void:
	if not soft(seat):
		return
	var at: Vector2 = seat["at"]
	var turn: int = seat.get("turn", 0)
	var up: float = seat["high"]
	var id: String = seat["id"]
	if turn == 2 and id in ["divan", "divan_blue"]:      # сидит к нам спиной: спинка закрывает его
		Turns.draw(c, id, at - Vector2(0, 1), 2)
	elif seat["t"] > BLANKET:
		var side := 0.0 if id == "cushion" else (-1.0 if turn == 1 else (1.0 if turn == 3 else 0.0))
		_blanket(c, Vector2(at.x + side * 11.0, at.y - 4.0 - up), maxf(up, 9.0), clampf((seat["t"] - BLANKET) * 2.0, 0.0, 1.0), 36.0 if side == 0.0 else 26.0)
	if seat["t"] > CAT:
		_cat(g, c, seat)


static func _blanket(c: CanvasItem, top: Vector2, up: float, a: float, wide: float) -> void:
	var r := Rect2(roundf(top.x - wide * 0.5), roundf(top.y - 5.0), wide, up + 3.0)
	c.draw_rect(r.grow(1.5), Color(Color("1d1622"), a))
	c.draw_rect(r, Color(Color("a8283c"), a))
	for k in int((wide - 1.0) / 7.0):
		c.draw_rect(Rect2(r.position.x + 3.0 + k * 7.0, r.position.y, 3.0, r.size.y), Color([Color("efbe75"), Color("2f8f9a")][k % 2], a))
	c.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2.0), Color(Color("f4e6c0"), a))
	for x in range(2, int(wide), 5):       # бахрома
		c.draw_rect(Rect2(r.position.x + x, r.end.y, 2.0, 3.0), Color(Color("f4e6c0"), a))


static func _cat(g, c: CanvasItem, seat: Dictionary) -> void:
	var at: Vector2 = seat["at"]
	var side := -1.0 if seat.get("turn", 0) == 1 else 1.0
	if not g.den.can_stand(at + Vector2(46.0 * side, 14)):
		side = -side
	var goal := at + Vector2(46.0 * side, 14)
	var t: float = seat["t"] - CAT
	var Pets = load("res://pets.gd")
	if t < WALK:
		var pos := goal + Vector2(70.0 * side * (1.0 - t / WALK), 0)
		Pets.sprite(c, "cat", 2, "walk", int(t * 11.0), pos, 3, side > 0.0, Color(1, 1, 1, clampf(t * 3.0, 0.0, 1.0)))
	else:
		Pets.sprite(c, "cat", 2, "sleep", int(g.time * 2.0), goal, 3, side > 0.0)
