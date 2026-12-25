extends RefCounted
# Еда не лежит на полу: это неуважение к ней (слово автора, STYLE.md «Еда»). Всё съестное, что стоит само по себе,
# рисуется на хонтахте: низкий резной столик под дастарханом. Выложенное из сумки ложится на расстеленный платок.
# Съели или унесли — столик остаётся, платок убирают.
const F := preload("res://fine.gd")
const Pix := preload("res://pix.gd")
const RED := Color("b23a35")
const TEAL := Color("23929a")
const IVORY := Color("f0dfb8")
const WOOD := Color("8a5230")
const TOP := 21.0              # высота столешницы
const FOOD := ["non", "grapes_plate", "plov", "samsa", "melon", "grapes", "shurpa", "lagman", "manty", "shashlik", "fruit"]
const COLS := [[Vector2(-13, -7), 10.0], [Vector2(13, -7), 10.0]]
static var _tex := {}


# столик стоит на дороге: сквозь него и по нему не ходят
static func solid(p: Dictionary) -> bool:
	return p["kind"] in ["snack", "treat"] and p["name"] in FOOD and not p.get("laid", false)


# эта вещь — еда сама по себе. laid — под ней уже нарисован свой стол или скатерть
static func bare(p: Dictionary) -> bool:
	return (p["name"] in FOOD or p.get("bag_kind", "") == "food" or p.has("cloth")) and not p.has("draw")


# у нарисованной по-своему еды должна стоять отметка laid: проверяет tools/sofra_test.gd
static func on_floor(p: Dictionary) -> bool:
	return (p["name"] in FOOD or p["kind"] in ["snack", "treat"] or p.get("bag_kind", "") == "food") and p.has("draw") and not p.get("laid", false)


# столик остаётся и пустым
static func stays(p: Dictionary) -> bool:
	return p["taken"] and p.get("bag_kind", "") == "" and not p.has("cloth") and bare(p)


static func draw(g, c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	if p.get("bag_kind", "") == "food" or p.has("cloth"):
		_put(c, "kerchief", at + Vector2(0, 5))
		c.draw_circle(at + Vector2(0, -6), 18.0, Color(1, 0.9, 0.5, 0.1 + 0.08 * sin(g.time * 5.0)))
		Pix.spr(c, p["spr"], at + Vector2(0, -3), 2)
		return
	var id: String = p.get("meal", "non" if p["name"] == "non" or p.get("food", "") in ["Лепёшка"] else p["name"])
	table(c, at, "" if p["taken"] else id)


# хонтахта с блюдом
static func table(c: CanvasItem, at: Vector2, id: String) -> void:
	Pix.shadow(c, at + Vector2(0, -3), 34.0, 0.42)
	_put(c, "table", at)
	if id != "":
		Pix.spr(c, id, at + Vector2(0, -TOP - (1.0 if id == "non" else 0.0)), 2)


static func _put(c: CanvasItem, name: String, at: Vector2) -> void:
	if not _tex.has(name):
		_tex[name] = ImageTexture.create_from_image(F.rim(_table() if name == "table" else _kerchief()))
	var t: Texture2D = _tex[name]
	var sz := t.get_size() * 1.5
	c.draw_texture_rect(t, Rect2(roundf(at.x - sz.x / 2.0), roundf(at.y - sz.y), sz.x, sz.y), false)


static func _table() -> Image:
	var i := F.blank(44, 26)
	for x: int in [3, 37]:                       # ножки точёные
		F.box(i, x, 17, 4, 8, F.tone(WOOD, -0.25))
		F.box(i, x, 17, 1, 8, F.tone(WOOD, 0.12))
		F.box(i, x - 1, 20, 6, 2, F.tone(WOOD, -0.05))
	F.box(i, 7, 16, 30, 3, F.tone(WOOD, -0.45))
	for k in 6:                                  # резная царга
		F.box(i, 8 + k * 5, 18, 3, 1, F.tone(WOOD, -0.2))
	F.box(i, 1, 13, 42, 4, F.tone(WOOD, -0.05))
	F.box(i, 1, 13, 42, 1, F.tone(WOOD, 0.3))
	F.box(i, 2, 3, 40, 11, F.tone(WOOD, 0.2))
	# дастархан: углы свисают спереди
	F.box(i, 5, 2, 34, 12, F.tone(TEAL, -0.15))
	F.box(i, 6, 3, 32, 11, IVORY)
	F.box(i, 5, 14, 34, 3, F.tone(TEAL, -0.3))
	F.box(i, 6, 14, 32, 2, F.tone(IVORY, -0.16))
	for k in 8:
		F.box(i, 7 + k * 4, 4, 2, 1, RED if k % 2 else TEAL)
		F.box(i, 7 + k * 4, 12, 2, 1, TEAL if k % 2 else RED)
		F.box(i, 7 + k * 4, 14, 2, 1, F.tone(RED, -0.1))
	for x in range(5, 39, 2):                    # бахрома
		F.px(i, x, 17, F.tone(IVORY, -0.1))
	F.ell(i, 22, 9, 9, 3.4, F.tone(IVORY, -0.1))
	return i


static func _kerchief() -> Image:
	var i := F.blank(34, 17)
	for y in 15:
		var w := int(16.0 * (1.0 - absf(y - 7.0) / 9.5))
		F.box(i, 17 - w, y + 1, w * 2, 1, F.tone(TEAL, -0.1 - y * 0.012))
		if w > 3:
			F.box(i, 17 - w + 2, y + 1, w * 2 - 4, 1, F.tone(IVORY, 0.05 - y * 0.012) if y > 1 and y < 13 else RED)
	for q: Vector2i in [Vector2i(6, 8), Vector2i(27, 8), Vector2i(12, 4), Vector2i(21, 4), Vector2i(12, 12), Vector2i(21, 12)]:
		F.box(i, q.x, q.y, 2, 1, RED)
	return i
