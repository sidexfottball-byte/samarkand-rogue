extends RefCounted
# Страница рун в инвентаре (Tab, потом R или щелчок по «Руны»): слоты оружия в руке, слоты вора и мешочек.
# Щелчок по руне в мешочке ставит её в свободный слот. Вынуть можно только у кузнеца, об этом сказано под сеткой.
const Pix := preload("res://pix.gd")
const LEFT := 536.0
const HEADS := [Rect2(530, 186, 92, 30), Rect2(634, 186, 86, 30)]      # «Сумка» и «Руны»
static var told := ""          # ответ на последний щелчок
static var told_t := 0.0


static func _slot(row: int, i: int) -> Rect2:
	return Rect2(LEFT + 176 + i * 58, 226 + row * 68, 50, 50)


static func _cell(i: int) -> Rect2:
	return Rect2(LEFT + i * 59, 392, 52, 58)


# что под мышкой: [где, номер]
static func _at(g, mouse: Vector2) -> Array:
	for i in 3:
		if _slot(0, i).has_point(mouse):
			return ["arm", i]
	for i in g.runes.BODY + g.runes.COSTS.size():
		if _slot(1, i).has_point(mouse):
			return ["body", i]
	for i in g.runes.LIST.size():
		if _cell(i).has_point(mouse):
			return ["bag", i]
	return []


static func input(bag, g, mouse: Vector2, act: bool) -> bool:
	if g._jp(KEY_R) or act and HEADS[1 if not bag.runes_on else 0].has_point(mouse):
		bag.runes_on = not bag.runes_on
		told = ""
		g._sfx("ui_move", null, -8.0)
		return true
	if not bag.runes_on:
		return false
	var at := _at(g, mouse)
	if act and not at.is_empty():
		if at[0] == "bag":
			var id: String = g.runes.LIST.keys()[at[1]]
			told = g.runes.insert(g, id)
			if told == "":
				told = "«%s» %s." % [g.runes.LIST[id]["name"], "теперь в оружии" if id in g.runes.ARMS else "теперь в тебе"]
				g._sfx("rune", null, -4.0)
				g._save()
			else:
				g._sfx("ui_back", null, -8.0)
		else:
			var has: Array = g.runes.inside(g.runes.held(g)) if at[0] == "arm" else g.runes.body
			told = "Вынимает руны Равшан в квартале мастеров или твой горн." if at[1] < has.size() else "Щёлкни по руне в мешочке, она сама встанет в слот."
	return true


static func head(bag, _g, c) -> void:
	var on: bool = bag.runes_on
	bag._inv_label(c, Vector2(536, 209), "Сумка", 24, bag.MUTED if on else bag.IVORY)
	bag._inv_label(c, Vector2(640, 209), "Руны", 24, bag.IVORY if on else bag.MUTED)
	bag._inv_label(c, Vector2(712, 209), "R", 13, bag.SAND)
	bag._inv_line(c, Vector2(640 if on else 536, 216), Vector2(700 if on else 612, 216), bag.GLAZE, 2.0)


# слоты у куклы вора: слева его руны, справа руны оружия. Видно на обеих страницах
static func dots(bag, g, c) -> void:
	var R = g.runes
	var w: String = R.held(g)
	for i in R.slots_max():
		_mini(bag, g, c, Rect2(213 + (i / 3) * 24, 462 + (i % 3) * 22, 19, 19), R.body[i] if i < R.body.size() else "")
	var has: Array = R.inside(w)
	for i in R.room(g, w):
		_mini(bag, g, c, Rect2(431, 462 + i * 22, 19, 19), has[i] if i < has.size() else "")


static func _mini(bag, g, c, r: Rect2, id: String) -> void:
	bag._inv_bevel(c, r, 3, bag.SLOT, bag.STROKE if id == "" else g.runes.LIST[id]["hue"])
	if id != "":
		glyph(g, c, id, r.get_center(), 1.5, 1.6)


# знак руны палочками, без камня под ним
static func glyph(g, c, id: String, at: Vector2, k: float, wide: float, a := 1.0) -> void:
	var hue: Color = g.runes.LIST[id]["hue"]
	for q in g.runes.LIST[id]["line"]:
		c.draw_line(at + Vector2(q[0] - 4, q[1] - 4.5) * k, at + Vector2(q[2] - 4, q[3] - 4.5) * k, Color(hue, a), wide)


static func _big(bag, g, c, r: Rect2, id: String, hot: bool, shut := "") -> void:
	bag._inv_bevel(c, r, 5, bag.INSET if shut != "" else (Color("243e42") if hot else bag.SLOT), bag.GLAZE if hot else (bag.STROKE if id == "" else Color(g.runes.LIST[id]["hue"], 0.8)))
	if id != "":
		var hue: Color = g.runes.LIST[id]["hue"]
		c.draw_circle(r.get_center(), 19.0, Color(hue, 0.14 + 0.05 * sin(g.time * 3.0 + r.position.x)))
		glyph(g, c, id, r.get_center(), 3.0, 4.0)
	elif shut != "":
		bag._inv_label(c, r.position + Vector2(0, 31), shut, 15, bag.STROKE.lightened(0.15), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		bag._inv_diamond(c, r.get_center(), 2.0, Color("4a6c6c"))


static func draw(bag, g, c) -> void:
	var R = g.runes
	var at := _at(g, g.get_viewport().get_mouse_position())
	var w: String = R.held(g)
	var step: int = R.room(g, w)
	var has: Array = R.inside(w)
	bag._inv_label(c, Vector2(LEFT, 247), R.title(g, w) if w != "" else "Чужое оружие", 18, bag.IVORY, 170.0)
	bag._inv_label(c, Vector2(LEFT, 267), ("ступень %d, удар +%d" % [step, step] if step > 0 else "не закалено") if w != "" else "рун не держит", 14, bag.MUTED, 170.0)
	for i in 3:
		_big(bag, g, c, _slot(0, i), has[i] if i < has.size() else "", at == ["arm", i], "" if i < step else ["I", "II", "III"][i])
	bag._inv_label(c, Vector2(LEFT, 315), g.hero_name if g.hero_name != "" else "Сам вор", 18, bag.IVORY, 170.0)
	bag._inv_label(c, Vector2(LEFT, 335), "слотов %d из %d" % [R.slots_max(), R.BODY + R.COSTS.size()], 14, bag.MUTED, 170.0)
	for i in R.BODY + R.COSTS.size():
		_big(bag, g, c, _slot(1, i), R.body[i] if i < R.body.size() else "", at == ["body", i], "" if i < R.slots_max() else "·")
	bag._inv_label(c, Vector2(LEFT, 382), "Мешочек", 18, bag.IVORY)
	bag._inv_label(c, Vector2(LEFT + 92, 382), "щёлкни, и руна встанет в слот", 14, bag.MUTED)
	var ids: Array = R.LIST.keys()
	for i in ids.size():
		var r := _cell(i)
		var n := int(R.bag.get(ids[i], 0))
		var hot: bool = at == ["bag", i]
		bag._inv_bevel(c, r, 4, Color("243e42") if hot else bag.SLOT, bag.GLAZE if hot else bag.STROKE)
		glyph(g, c, ids[i], r.get_center() + Vector2(0, -6), 2.6, 3.6, 1.0 if n > 0 else 0.26)
		bag._inv_label(c, r.position + Vector2(0, 53), str(n) if n > 0 else "", 14, bag.SAND, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# что даёт руна под мышкой
	var id := ""
	if not at.is_empty():
		var from: Array = {"arm": has, "body": R.body, "bag": ids}[at[0]]
		id = from[at[1]] if at[1] < from.size() else ""
	var box := Rect2(LEFT, 462, 551, 112)
	bag._inv_bevel(c, box, 6, bag.INSET, bag.STROKE)
	if id != "":
		var d: Dictionary = R.LIST[id]
		bag._inv_label(c, box.position + Vector2(16, 30), d["name"], 20, d["hue"])
		bag._inv_label(c, box.position + Vector2(130, 30), "в оружие" if id in R.ARMS else "в самого вора", 15, bag.MUTED)
		for k in 3:
			var lit: bool = R.lv(g, id) == k + 1
			bag._inv_label(c, box.position + Vector2(16, 56 + k * 20), ["одна:", "две:", "три:"][k], 15, bag.SAND if lit else bag.MUTED)
			bag._inv_label(c, box.position + Vector2(66, 56 + k * 20), d["more"][k], 15, bag.IVORY if lit else bag.MUTED)
	elif at.size() > 0 and at[0] == "arm" and at[1] >= step:
		bag._inv_label(c, box.position + Vector2(16, 30), "Слот закрыт", 20, bag.SAND)
		bag._inv_label(c, box.position + Vector2(16, 56), "Закали оружие: кузнец Равшан в квартале мастеров", 15, bag.MUTED)
		bag._inv_label(c, box.position + Vector2(16, 76), "или своя наковальня на участке. Ступень даёт слот и +1 к удару.", 15, bag.MUTED)
	else:
		bag._inv_label(c, box.position + Vector2(16, 30), "Наведи на руну", 20, bag.SAND)
		bag._inv_label(c, box.position + Vector2(16, 56), "Огонь, лёд, молния, железо и кровь ложатся в оружие,", 15, bag.MUTED)
		bag._inv_label(c, box.position + Vector2(16, 76), "ветер, тень, камень и золото в самого вора.", 15, bag.MUTED)
		bag._inv_label(c, box.position + Vector2(16, 96), "Одинаковые складываются. Вынимает руны кузнец.", 15, bag.MUTED)
	if told != "":
		bag._inv_label(c, Vector2(LEFT, 611), told, 15, bag.SAND, 551.0)
