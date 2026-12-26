extends RefCounted
# Где что находится: подземелье и старые лазы на карте города (M). Ткнул в значок — стрелка доведёт до самого входа.
# Куда идти по целям, показывает goals.gd.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Art := preload("res://vault_art.gd")
const Vaults := preload("res://vaults.gd")
const Town := preload("res://town.gd")
const Lanes := preload("res://lanes.gd")
const WELL := Vector2(56.4, 23.0)      # deep.gd
const NEAR := 150.0

static var been := false               # спускался ли в подземелье
static var pin := {}                   # куда ведёт стрелка: {key, name, at}
static var used := false               # ставил ли метку на карте
static var _list: Array = []
static var shut: Array = []            # места, закрытые по сюжету: их значков пока нет
static var extra: Array = []           # свой участок и материал для стройки (estate.gd): меняются на ходу


static func data() -> Dictionary:
	return {"been": been, "used": used}


static func restore(d) -> void:
	been = d is Dictionary and bool(d.get("been", false))
	used = d is Dictionary and bool(d.get("used", false))
	pin = {}


static func arrived() -> void:
	been = true
	pin = {}


static func off(id: String) -> Vector2:
	for row in 4:
		var col: int = Town.GRID[row].find(id)
		if col >= 0:
			var c: Array = Lanes.CELLS[row * 4 + col]
			return Vector2(c[1].position + c[2])
	return Vector2.ZERO


# {key, cell, name, what, at}
static func sights() -> Array:
	if _list.is_empty():
		_list.append({"key": "deep", "cell": "oldgrave", "name": "Подземелье", "what": "Бои, руны и клады", "at": (off("oldgrave") + WELL) * TS})
		for id in Vaults.SETS:
			_list.append({"key": id, "cell": id, "name": "Старый лаз", "what": "Ход к мастерам" if id == "bazaar" else "Ловушки и канаты", "at": (off(id) + Vaults.SETS[id]["at"]) * TS})
	return _list + extra


# значки, которые уже можно показать на карте
static func seen() -> Array:
	return sights().filter(func(s): return not s["cell"] in shut)


static func in_cell(id: String) -> Array:
	return seen().filter(func(s): return s["cell"] == id)


static func done(s: Dictionary) -> bool:
	return Vaults.got.has(s["key"])


# вход мог чуть сдвинуться от задуманного места: ведём к нему самому
static func _exact(g, s: Dictionary) -> Vector2:
	if s["key"].begins_with("res:"):
		return g.Supply.nearest(g, s["key"].substr(4))
	if ":" in s["key"]:
		return s["at"]
	for p in g.town.cell_of(s["cell"]).get("props", []):
		if p.has("deep") if s["key"] == "deep" else p["name"] == "vault_hatch":
			return p["pos"]
	return s["at"]


static func choose(g, s: Dictionary) -> void:
	used = true
	g.town.mark = ""
	pin = {} if pin.get("key", "") == s["key"] else {"key": s["key"], "name": s["name"], "at": _exact(g, s)}


# строки под часами: [имя, куда]
static func signs(g) -> Array:
	if not pin.is_empty() and g.hero.pos.distance_to(pin["at"]) < NEAR and not g.houses.on:
		pin = {}
	if not pin.is_empty():
		return [[pin["name"], pin["at"]]]
	return []


# стрелка рядом с вором: только к тому, что игрок выбрал сам, и не в бою
static func draw_arrow(g, c: CanvasItem) -> void:
	var h = g.hero
	if g.houses.on or h.dead or h.look_t > 0.0 or h.hide != null or h.rope != null or pin.is_empty() and g.town.mark in ["", g.lvl.key]:
		return
	var to: Vector2 = pin["at"] if not pin.is_empty() else g.town.cell_of(g.town.mark)["start"] * TS
	var chest: Vector2 = h.pos + Vector2(0, -34)
	var v := chest.direction_to(to)
	if h.pos.distance_to(to) < 200.0:
		return
	var o: Vector2 = (chest - g.cam_view) * g.zoom + v * (78.0 + 4.0 * sin(g.time * 4.0))
	var n := v.orthogonal()
	c.draw_colored_polygon(PackedVector2Array([o + v * 17.0, o - v * 11.0 + n * 14.0, o - v * 4.0, o - v * 11.0 - n * 14.0]), Color(0.07, 0.05, 0.05, 0.8))
	c.draw_colored_polygon(PackedVector2Array([o + v * 12.0, o - v * 7.0 + n * 9.5, o - v * 1.5, o - v * 7.0 - n * 9.5]), Color(1.0, 0.88, 0.54, 0.95))


# ---------- карта ----------

static func at(s: Dictionary) -> Vector2:
	return load("res://chart.gd").at(s["at"])


# значок под курсором
static func hit(mouse: Vector2) -> Dictionary:
	for s in seen():
		if at(s).distance_to(mouse) < 14.0:
			return s
	return {}


static func icon(c: CanvasItem, s: Dictionary, o: Vector2, lit := false) -> void:
	if ":" in s["key"]:
		_icon_own(c, s, o, lit)
		return
	var deep: bool = s["key"] == "deep"
	c.draw_circle(o, 14.0 if lit else 12.0, Color("3b3028"))
	c.draw_circle(o, 12.0 if lit else 10.0, Color("b8322a") if deep else (Color("7f8a72") if done(s) else Color("2f6a78")))
	if deep:
		# колодец: кольцо и красный свет
		c.draw_circle(o, 6.0, Color("f8e8c0"))
		c.draw_circle(o, 3.5, Color("3a0f10"))
	else:
		# крышка люка с кольцом
		c.draw_rect(Rect2(o - Vector2(6, 5), Vector2(12, 10)), Color("f8e8c0"))
		c.draw_line(o + Vector2(-6, 0), o + Vector2(6, 0), Color("3b3028"), 1.5)
		c.draw_arc(o + Vector2(0, 2), 2.5, 0.0, TAU, 10, Color("3b3028"), 1.5)


# свой участок: домик с полосатым навесом; материал: кружок его цвета
static func _icon_own(c: CanvasItem, s: Dictionary, o: Vector2, lit: bool) -> void:
	if s["key"].begins_with("kin:"):
		load("res://kin.gd").icon(c, s, o, lit)
		return
	var r := (15.0 if lit else 13.0) if not s.get("small", false) else (13.0 if lit else 10.0)
	var B := load("res://blocks.gd")
	c.draw_circle(o, r, Color("3b3028"))
	if s["key"].begins_with("res:"):
		c.draw_circle(o, r - 2.0, Color("f8e8c0"))
		var hue: Color = B.TINT[s["key"].substr(4)]
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -7), o + Vector2(7, 0), o + Vector2(0, 7), o + Vector2(-7, 0)]), hue.darkened(0.45))
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -5), o + Vector2(5, 0), o + Vector2(0, 5), o + Vector2(-5, 0)]), hue)
		return
	c.draw_circle(o, r - 2.0, Color("2f7a4a"))
	c.draw_rect(Rect2(o + Vector2(-7, -1), Vector2(14, 8)), Color("f8e8c0"))
	c.draw_rect(Rect2(o + Vector2(-2, 2), Vector2(4, 5)), Color("3b3028"))
	for k in 4:
		c.draw_rect(Rect2(o + Vector2(-8 + k * 4, -7), Vector2(4, 6)), Color("a8283c") if k % 2 == 0 else Color("f4e6c0"))


static func draw_map(g, c: CanvasItem) -> void:
	var over := hit(g.get_viewport().get_mouse_position())
	for s in seen():
		var o := at(s)
		icon(c, s, o, s == over)
		if pin.get("key", "") == s["key"]:
			c.draw_arc(o, 17.0 + 2.0 * sin(Time.get_ticks_msec() * 0.006), 0.0, TAU, 24, Color("d8432f"), 3.0)


# справа, под рассказом о месте: что там есть
static func draw_side(c: CanvasItem, id: String, o: Vector2, wide: float) -> void:
	var f := ThemeDB.fallback_font
	for s in in_cell(id):
		icon(c, s, o + Vector2(13, 0))
		c.draw_string(f, o + Vector2(34, -1), s["name"], HORIZONTAL_ALIGNMENT_LEFT, wide - 34.0, 17, Color("5a2a20"))
		c.draw_string(f, o + Vector2(34, 16), "пройден" if done(s) else s["what"], HORIZONTAL_ALIGNMENT_LEFT, wide - 34.0, 14, Color("3b3028"))
		o.y += 44.0