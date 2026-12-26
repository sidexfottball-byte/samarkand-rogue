extends RefCounted
# Что вор набрал: руны, фляга, черты и навыки привала. В бою это один маленький значок с числом, чтобы не мешал,
# а сам список лежит в инвентаре под вором: навёл мышь — имя и польза.
const Pix := preload("res://pix.gd")
const AT := Vector2(214, 573)       # первый значок в инвентаре
const STEP := 23.0


static func items(g) -> Array:
	var H = g.deep.Halt
	var out := []
	for id in g.hero.runes:
		if int(g.hero.runes[id]) > 0:
			var d: Dictionary = g.runes.LIST[id]
			out.append({"rune": id, "n": int(g.hero.runes[id]), "hue": d["hue"], "text": "%s: %s" % [d["name"], d["tip"]]})
	if H.Stars.sips > 0:
		out.append({"flask": true, "n": H.Stars.sips, "hue": Color("e0a050"), "text": "Фляга: спасёт на последнем сердце"})
	for id in H.TRAITS:
		if int(H.traits.get(id, 0)) > 0:
			var d: Dictionary = H.TRAITS[id]
			var n := int(H.traits[id])
			out.append({"sign": id, "n": n, "hue": d["hue"], "text": "%s %d: %s" % [d["name"], n, d["more"][n - 1] if not d["more"].is_empty() else d["tip"]]})
	for id: String in H.skills:
		out.append({"sign": id, "n": 0, "hue": H.SKILLS[id]["hue"], "text": "%s: %s" % [H.SKILLS[id]["name"], H.SKILLS[id]["tip"]]})
	return out


# на экране боя
static func hud(g, c: CanvasItem, y: float) -> void:
	var n := items(g).size()
	if n == 0:
		return
	var at := Vector2(40, y + 14)
	for k in 2:
		var w := 7.0 - k * 3.0
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -w), at + Vector2(w, 0), at + Vector2(0, w), at + Vector2(-w, 0)]), Color("e6b048", 0.85) if k == 0 else Color("2a1a30"))
	c.draw_string_outline(ThemeDB.fallback_font, at + Vector2(12, 5), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(0.07, 0.05, 0.05, 0.85))
	c.draw_string(ThemeDB.fallback_font, at + Vector2(12, 5), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("fff3d8", 0.85))


static func cell(i: int) -> Rect2:
	return Rect2(AT + Vector2(i * STEP - 10.0, -10.0), Vector2(20, 20))


# в инвентаре
static func draw(bag, g, c: CanvasItem, mouse: Vector2) -> void:
	var list := items(g)
	var told := -1
	for i in mini(12, list.size()):
		var it: Dictionary = list[i]
		var mid := cell(i).get_center()
		var hot := cell(i).has_point(mouse)
		if hot:
			told = i
		c.draw_rect(cell(i), Color(0.07, 0.06, 0.11, 0.86))
		c.draw_rect(cell(i), Color(it["hue"], 1.0 if hot else 0.55), false, 1.0)
		if it.has("rune"):
			Pix.spr_center(c, "rune_" + String(it["rune"]), mid, 1)
		elif it.has("flask"):
			Pix.spr_center(c, "kumgan", mid, 1)
		else:
			g.deep.Halt.rune_sign(c, it["sign"], mid, 1.5, it["hue"])
		if it["n"] > 1:
			c.draw_string_outline(ThemeDB.fallback_font, mid + Vector2(4, 11), str(it["n"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color("0a1216"))
			c.draw_string(ThemeDB.fallback_font, mid + Vector2(4, 11), str(it["n"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("fff3d8"))
	if told >= 0:
		var s: String = list[told]["text"]
		var w := ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24.0
		var box := Rect2(200, 528, w, 28)
		c.draw_rect(box, Color("0a1216"))
		c.draw_rect(box, Color(list[told]["hue"], 0.8), false, 1.0)
		bag._inv_label(c, box.position + Vector2(12, 20), s, 15)
