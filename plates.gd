extends RefCounted
# Окно-плашки: лицо и слова сверху, ниже ответы крупными плашками с картинкой, ценой и тем, чего не хватает.
# Рисует и раскладывает разговор из talk.gd: порядок ответов тот же, меняется только вид. Уйти и Назад — кнопки внизу, крест в углу.
# Картинку берёт из ответа: "pic" — имя вещи из pix.gd, "face" — [имя, облик]; нет ни того ни другого — ищет по словам (WORDS).
const Pix := preload("res://pix.gd")
const Portrait := preload("res://portrait.gd")
const Frame := preload("res://frame.gd")
const WIDE := 984.0
const FACE := 118.0
const PAD := 20.0
const GAP := 10.0
const TALL := 88.0                 # высота плашки
const FOOT := 40.0                 # высота кнопки внизу
const WOOD := Color("4a2c1c")
const WOOD_LIT := Color("6e4527")
const COPPER := Color("c08a4a")
const SAND := Color("f3e2bd")       # плашка
const SAND_LIT := Color("fff3d2")
const SAND_OFF := Color("b7a88c")
const INK := Color("3a2114")
const RUST := Color("a5351f")
const PRICE := Color("8a4f10")
const OUT := ["Уйти", "Назад", "Спасибо, пойду", "Понятно", "Понял", "Пока"]
# эти окна остаются прежними: торговцы скотом и саженцами на Базаре, письма и сцена с отцом
const OLD_NAMES := ["Чорвадор Тоштемир", "Садовод Хайдар"]
const OLD_STYLES := ["dove", "father"]
# слово в ответе -> картинка. Первое совпавшее, поэтому частное выше общего
const WORDS := [
	["продавец", "stall"], ["сторож", "shield"], ["зазывала", "letter"], ["товар и цен", "chest"], ["своё оружие", "sword"], ["урожай", "melon"], ["выложить", "sack"], ["выручк", "coinpile"],
	["цены:", "coin"], ["книга", "scrolls"], ["заказ", "letter"], ["подать", "ring"], ["починить", "warhammer"], ["наточить", "anvil"],
	["закалить", "anvil"], ["руну", "crystal"], ["руны", "crystal"], ["другую вещь", "shield"], ["прочесть", "scrolls"], ["за чаем", "kumgan"],
	["мест в сумке", "sack"], ["показывай товар", "chest"], ["отмычк", "keyring"], ["сувенир", "blue_pot"], ["тайник", "keyscroll"], ["экскурс", "darvoza"],
	["карта", "keyscroll"], ["открыть землю", "plant"], ["расширить", "timber"], ["лоток", "stall"], ["с лавкой", "darvoza"], ["переехать", "cart"], ["землю", "plant"],
	["склад", "crate"], ["погреб", "crate"], ["огород", "melon"], ["виноград", "grapes"], ["сад", "o_olma"], ["хлев", "fence"], ["хауз", "well"], ["поле", "hay"],
	["дом работника", "house_door"], ["хозяйство", "hay"], ["лавк", "stall"], ["за всё", "coinpile"], ["принесу сам", "timber"], ["материал", "timber"], ["верни деньги", "coin"],
	["дай работу", "bricks"], ["ходок", "bricks"], ["строй быстрее", "coinpile"], ["отвар", "kumgan"], ["фляга", "kumgan"], ["пояс", "ring"], ["глаз", "astrolabe"],
	["голова", "scrolls"], ["тела", "heart"], ["в круг", "sword"], ["наводк", "keyscroll"], ["ниже", "torch"], ["слух", "letter"], ["поручен", "letter"], ["работник", "keyring"],
	["шурпа", "lagan"], ["лагман", "lagan"], ["манты", "samsa"], ["плов", "plov"], ["шашлык", "lagan"], ["чай", "kumgan"], ["железо", "ingots"], ["дерево", "timber"],
	["доск", "timber"], ["кирпич", "bricks"], ["глин", "big_jug"], ["камень", "spike_rock"], ["камн", "spike_rock"], ["досок", "timber"], ["слит", "ingots"], ["изразец", "suzani"], ["свиток", "scrolls"], ["ляган", "lagan"], ["астроляб", "astrolabe"], ["факел", "torch"], ["верёвк", "bale"], ["отдать", "sack"], ["купить", "coin"], ["нанять", "coin"],
]

static var _have := {}             # какие картинки есть
static var _names := {}            # имя товара -> картинка


static func fits(on: Dictionary) -> bool:
	return not on.has("rows") and not on["style"] in OLD_STYLES and not on["nm"] in OLD_NAMES


static func leaves(it: Dictionary) -> bool:
	return it["t"] in OUT


static func _font() -> Font:
	return ThemeDB.fallback_font


static func _lines(s: String, width: float, size: int) -> float:
	return _font().get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, width, size).y


# где что стоит: {box, cards: [Rect2 на каждый ответ], cross, cols}
static func layout(on: Dictionary) -> Dictionary:
	var opts: Array = on["opts"]
	var cards := []
	var foot := []
	for i in opts.size():
		(foot if leaves(opts[i]) else cards).append(i)
	var cols := 1 if cards.size() == 1 else (2 if cards.size() in [2, 4] else 3)
	var rows := ceili(cards.size() / float(cols))
	var head := maxf(FACE, 34.0 + _lines(on["line"], WIDE - PAD * 2 - FACE - 60.0, 18)) + PAD
	var tall := TALL if rows < 5 else 70.0
	var h := PAD + head + rows * (tall + GAP) + (FOOT + GAP if not foot.is_empty() else 0.0) + PAD - GAP
	var box := Rect2(640.0 - WIDE / 2.0, maxf(12.0, 372.0 - h / 2.0), WIDE, h)
	var out := []
	out.resize(opts.size())
	var w := (WIDE - PAD * 2 - GAP * (cols - 1)) / cols
	if cols == 1:
		w = minf(w, 460.0)
	var x0 := box.get_center().x - (w * cols + GAP * (cols - 1)) / 2.0
	var y0 := box.position.y + PAD + head
	for k in cards.size():
		out[cards[k]] = Rect2(x0 + (k % cols) * (w + GAP), y0 + (k / cols) * (tall + GAP), w, tall)
	var fw := 190.0
	for k in foot.size():
		out[foot[k]] = Rect2(box.end.x - PAD - (foot.size() - k) * fw - (foot.size() - k - 1) * GAP, box.end.y - PAD - FOOT, fw, FOOT)
	return {"box": box, "cards": out, "cross": Rect2(box.end.x - 46, box.position.y + 10, 36, 36), "cols": cols}


# куда уйти с этого ряда стрелкой: way — на сколько плашек
static func step(on: Dictionary, way: Vector2i) -> int:
	var all: Array = layout(on)["cards"]
	var me: Rect2 = all[on["sel"]]
	var best := int(on["sel"])
	var bd := INF
	for i in all.size():
		var to: Vector2 = all[i].get_center() - me.get_center()
		var along := to.dot(Vector2(way))
		if i == on["sel"] or along < 6.0:
			continue
		var d := along + 3.0 * absf(to.dot(Vector2(-way.y, way.x)))
		if d < bd:
			bd = d
			best = i
	return best


# ---------- картинки ----------

static func _is(name: String) -> bool:
	if not _have.has(name):
		_have[name] = ResourceLoader.exists("res://art/props/%s.webp" % name) or ResourceLoader.exists("res://art/arms/icons/%s.webp" % name)
	return _have[name]


static func pic(g, it: Dictionary) -> String:
	if it.has("pic"):
		return it["pic"]
	var s := String(it["t"]).to_lower()
	if _names.is_empty():
		for id in g.GOODS:
			if g.GOODS[id]["kind"] in ["stuff", "dress"]:
				continue
			_names[String(g.GOODS[id]["name"]).to_lower()] = String(g.GOODS[id]["spr"])
		for id in g.WEAPONS:
			_names[String(g.WEAPONS[id]["name"]).to_lower()] = String(g.WEAPONS[id]["spr"])
	var good := ""
	for nm in _names:
		if nm.length() > good.length() and (" " + s).contains(" " + nm):      # с начала слова: «навесом» — не сом
			good = nm
	if good != "":
		return _names[good]
	for w in WORDS:
		if s.contains(w[0]):
			return w[1]
	return ""


static func _picture(g, c: CanvasItem, it: Dictionary, well: Rect2, off: bool) -> void:
	c.draw_rect(well, Color("2b3b3c") if not off else Color("4c4a44"))
	c.draw_rect(well, WOOD, false, 2.0)
	c.draw_rect(well.grow(-3.0), Color(COPPER, 0.35), false, 1.0)
	if it.has("face"):
		c.draw_texture_rect(Portrait.tex(Portrait.face_of(it["face"][0], it["face"][1]), "calm", false), well.grow(-2.0), false)
		return
	if it.has("oil"):      # флакон смазки (oils.gd)
		g.Oils.Art.icon(c, it["oil"], well.get_center(), 5.0, 0.5 if off else 1.0)
		return
	var name := pic(g, it)
	if name == "":      # просто слова: облачко речи
		var m := well.get_center()
		c.draw_rect(Rect2(m + Vector2(-18, -14), Vector2(36, 22)), SAND)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(-9, 7), m + Vector2(3, 7), m + Vector2(-9, 17)]), SAND)
		for k in 3:
			c.draw_circle(m + Vector2(-9 + k * 9, -3), 2.6, INK)
		return
	var t := Pix.tex(name)
	var big := t.get_size()
	var room := well.size - Vector2(10, 10)
	var k := minf(room.x / big.x, room.y / big.y)
	k = minf(k, 3.0)
	var sz := big * k
	c.draw_texture_rect(t, Rect2((well.get_center() - sz / 2.0).round(), sz), false, Color(1, 1, 1, 0.5) if off else Color.WHITE)


# ---------- рисование ----------

static func _plank(c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.45))
	c.draw_rect(r, WOOD)
	var y := r.position.y + 14.0
	while y < r.end.y - 6.0:       # доски
		c.draw_rect(Rect2(r.position.x + 4, y, r.size.x - 8, 1), Color(0, 0, 0, 0.22))
		c.draw_rect(Rect2(r.position.x + 4, y + 1, r.size.x - 8, 1), Color(1, 0.8, 0.5, 0.06))
		y += 34.0
	c.draw_rect(r, INK, false, 4.0)
	c.draw_rect(r.grow(-4.0), COPPER, false, 2.0)
	# ковровая кайма поверху
	var band := Rect2(r.position + Vector2(8, 7), Vector2(r.size.x - 16, 8))
	c.draw_rect(band, Color("8c2f26"))
	var x := band.position.x + 8.0
	var n := 0
	while x < band.end.x - 6.0:
		var m := Vector2(x, band.get_center().y)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(-5, 0), m + Vector2(0, -3), m + Vector2(5, 0), m + Vector2(0, 3)]), Color("e6b84e") if n % 2 == 0 else Color("2f8f88"))
		x += 15.0
		n += 1
	for q in [r.position + Vector2(4, 4), Vector2(r.end.x - 4, r.position.y + 4), Vector2(r.position.x + 4, r.end.y - 4), r.end - Vector2(4, 4)]:
		Frame.star(c, q, 7.0, COPPER, Color("2f8f88"))


static func coin(c: CanvasItem, at: Vector2, s := 7.0) -> void:
	c.draw_circle(at, s, Color("7a4a10"))
	c.draw_circle(at, s - 1.5, Color("f0bd3a"))
	c.draw_rect(Rect2(at - Vector2(s, s) * 0.28, Vector2(s, s) * 0.56), Color("a8701e"))


static func _fit(s: String, width: float, size: int, rows: int, least := 12) -> int:
	while size > least and _lines(s, width, size) > _font().get_height(size) * rows + 2.0:
		size -= 1
	return size


static func _money(s: String) -> bool:
	return s.is_valid_int() or s.contains("монет")


static func draw(g, c: CanvasItem, on: Dictionary) -> void:
	var f := _font()
	var L := layout(on)
	var box: Rect2 = L["box"]
	var opts: Array = on["opts"]
	var mouse: Vector2 = g.get_viewport().get_mouse_position() if g.is_inside_tree() else Vector2.ZERO
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.015, 0.01, 0.42))
	_plank(c, box)
	var face := Rect2(box.position + Vector2(PAD, PAD + 4), Vector2(FACE - 8, FACE - 8))
	c.draw_texture_rect(Portrait.tex(Portrait.face_of(on["nm"], on["style"]), on["mood"], fmod(g.time, 3.7) < 0.13), face, false)
	c.draw_rect(face, INK, false, 4.0)
	c.draw_rect(face.grow(-1.0), COPPER, false, 2.0)
	var tx := face.end.x + 18.0
	c.draw_string(f, Vector2(tx, face.position.y + 20), on["nm"], HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("ffd98a"))
	c.draw_multiline_string(f, Vector2(tx, face.position.y + 47), on["line"], HORIZONTAL_ALIGNMENT_LEFT, WIDE - PAD * 2 - FACE - 60.0, 18, -1, Color("fff4dc"))
	# кошелёк слева от креста
	var purse := str(int(on["purse"].call() if on.has("purse") else g._means()))
	var pw := f.get_string_size(purse, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 40.0
	var bag := Rect2(L["cross"].position.x - pw - 10.0, box.position.y + 20, pw, 26)
	c.draw_rect(bag, Color("2a170e"))
	c.draw_rect(bag, COPPER, false, 1.0)
	coin(c, bag.position + Vector2(14, 13), 8.0)
	c.draw_string(f, bag.position + Vector2(28, 19), purse, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffd34e"))
	# крест
	var cross: Rect2 = L["cross"]
	var hot := cross.has_point(mouse)
	c.draw_rect(cross, Color("c8452c") if hot else Color("93301f"))
	c.draw_rect(cross, INK, false, 2.0)
	var m := cross.get_center()
	for q in [Vector2(8, 8), Vector2(8, -8)]:
		c.draw_line(m - q, m + q, SAND_LIT, 4.0)
	for i in opts.size():
		var r: Rect2 = L["cards"][i]
		var lit: bool = i == on["sel"]
		if leaves(opts[i]):
			_foot(c, f, opts[i]["t"], r, lit)
		else:
			_card(g, c, f, opts[i], r, lit, i)


static func _foot(c: CanvasItem, f: Font, s: String, r: Rect2, lit: bool) -> void:
	c.draw_rect(Rect2(r.position + Vector2(0, 3), r.size), Color(0, 0, 0, 0.4))
	c.draw_rect(r, WOOD_LIT.lightened(0.18) if lit else WOOD_LIT)
	c.draw_rect(r, Color("ffd34e") if lit else COPPER, false, 2.0)
	c.draw_string(f, Vector2(r.position.x, r.get_center().y + 7), s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 19, SAND_LIT)


static func _card(g, c: CanvasItem, f: Font, it: Dictionary, r: Rect2, lit: bool, i: int) -> void:
	var off: String = it.get("off", "")
	if lit:
		r.position.y -= 2.0
	c.draw_rect(Rect2(r.position + Vector2(0, 5 if lit else 3), r.size), Color(0, 0, 0, 0.42))
	c.draw_rect(r, SAND_OFF if off != "" else (SAND_LIT if lit else SAND))
	c.draw_rect(Rect2(r.position.x, r.end.y - 5, r.size.x, 5), Color(0.45, 0.28, 0.12, 0.28))
	c.draw_rect(r, INK, false, 2.0)
	if lit:
		c.draw_rect(r.grow(2.0), Color("ffc93c"), false, 3.0)
	var side := r.size.y - 16.0
	var well := Rect2(r.position + Vector2(8, 8), Vector2(side, side))
	_picture(g, c, it, well, off != "")
	var x := well.end.x + 10.0
	var w := r.end.x - x - 8.0
	var sub: String = it.get("sub", "")
	var tail := off if off != "" else sub
	var rows := 2 if tail != "" else 3
	var name: String = it["t"]
	if off != "" and off.length() > 26:      # длинная причина важнее цены
		rows = 1
	var size := _fit(name, w - 12.0, 17, rows)
	var line := f.get_height(size)
	var high := _lines(name, w - 12.0, size)
	var top := r.position.y + 10.0 if tail != "" else r.get_center().y - high / 2.0
	c.draw_multiline_string(f, Vector2(x, top + f.get_ascent(size)), name, HORIZONTAL_ALIGNMENT_LEFT, w - 12.0, size, rows, INK if off == "" else Color(INK, 0.75))
	if off != "":
		var os := _fit(off, w, 13, 1 if rows == 2 else 3, 10)
		var oh := minf(_lines(off, w, os), f.get_height(os) * 3.0)
		c.draw_multiline_string(f, Vector2(x, r.end.y - 9.0 - oh + f.get_ascent(os)), off, HORIZONTAL_ALIGNMENT_LEFT, w, os, 3, RUST)
	elif sub != "":
		var px := x
		if _money(sub):
			coin(c, Vector2(x + 7, r.end.y - 18), 7.0)
			px += 19.0
		var ss := _fit(sub, w - 20.0, 16, 1, 11)
		c.draw_string(f, Vector2(px, r.end.y - 12), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, PRICE)
	if i < 9:       # цифра на клавиатуре
		c.draw_string(f, Vector2(r.position.x, r.position.y + 14), str(i + 1), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 6, 12, Color(INK, 0.45))
