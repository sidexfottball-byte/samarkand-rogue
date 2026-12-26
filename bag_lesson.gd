extends RefCounted
# Обучение сумке: одна строка под инвентарём и рамка вокруг нужного места. Сделал — следующий шаг.
# Показываем только то, что сейчас можно сделать: нет еды, нет и совета про еду. Backspace убирает всё.
const Opt := preload("res://options.gd")
const Pix := preload("res://pix.gd")
const STEPS := [
	["move", "Зажми вещь мышью и перетащи в любую клетку."],
	["arm", "Перетащи оружие сюда: возьмёшь его в руку."],
	["eat", "Еду тащи на вора: съест. Или сюда: проголодается и съест сам."],
	["drop", "Лишнее вытащи за край сумки: упадёт на землю."],
	["runes", "Нажми R: там руны. Их тоже можно перетаскивать."],
]

static var done := {}


static func did(_g, id: String) -> void:
	done[id] = true


static func now(g, list: Array, layout: Dictionary) -> Array:
	if int(Opt.v["tips"]) == 0 or g.lvl != null and g.lvl.key == "school":
		return []
	var grid: Array = layout["at"].values().map(func(i): return list[i]["k"])
	for s in STEPS:
		if done.has(s[0]):
			continue
		var can := true
		match s[0]:
			"move": can = not grid.is_empty()
			"arm": can = grid.any(func(k): return k in ["kit", "hand", "weapon"])
			"eat": can = "food" in grid
			"drop": can = g.mode == "play" and g.streets.place == "street" and grid.any(func(k): return k in ["weapon", "food", "loot"])
			"runes": can = not g.runes.bag.is_empty()
		if can:
			return s
	return []


static func skip() -> void:
	for s in STEPS:
		done[s[0]] = true


static func draw(bag, g, c, list: Array, layout: Dictionary, spots: Dictionary) -> void:
	var s := now(g, list, layout)
	if s.is_empty():
		return
	var glow := Color("ffd87a", 0.55 + 0.35 * sin(Time.get_ticks_msec() * 0.006))
	for r: Rect2 in spots.get(s[0], []):
		c.draw_rect(r.grow(4.0), glow, false, 3.0)
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(s[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	var box := Rect2(640 - w / 2.0 - 24, 646, w + 48, 58)
	bag._inv_bevel(c, box, 8, bag.PANEL, bag.SAND)
	bag._inv_label(c, Vector2(640 - w / 2.0, 671), s[1], 19, bag.IVORY)
	bag._inv_label(c, Vector2(box.position.x, 693), "Backspace: больше не показывать", 13, bag.MUTED, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)