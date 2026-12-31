extends RefCounted
# Страница «Своё оружие» у наковальни (31.12, пункт 14): слева вещь крупно и чем она отличается от обычной, справа её части и краски.
# Навёл на часть — сразу видно, какой станет; щёлкнул — выбрал. «Ковать» ведёт к той же ковке в такт (kovka.gd), «Наугад» перемешивает.
# Смотреть можно и без металла. Что выбрано, помнит made.gd (looks): у каждого вида своё.
const Pix := preload("res://pix.gd")
const S := preload("res://svoe.gd")
const Card := preload("res://svoe_card.gd")
const Draw := preload("res://svoe_draw.gd")      # холст
const DOOR := Rect2(846, 366, 330, 46)          # кнопка в окне наковальни
const DOOR2 := Rect2(846, 420, 330, 38)         # перекрасить готовое
const TITLE := Rect2(166, 598, 254, 40)         # поле имени на странице частей
const TITLE2 := Rect2(560, 72, 300, 38)         # и на холсте
const PAINT := Rect2(432, 598, 240, 40)
const PLAIN := Rect2(432, 552, 240, 36)
const PREV := Rect2(410, 72, 38, 38)            # какая из готовых вещей
const NEXT := Rect2(872, 72, 38, 38)
const VIEW := Rect2(112, 128, 560, 236)
const X := 696.0
const TILE := Vector2(113, 42)
const HEAD := {"grip": "Рукоять", "end": "Навершие", "sign": "Узор", "dye": "Цвет", "wrap": "Цвет рукояти"}
const FIRST := {"sabre": "Клинок", "dagger": "Клинок", "spear": "Наконечник", "mace": "Голова", "axe": "Лезвие"}
const TOPS := {"blade": 146.0, "grip": 220.0, "end": 294.0, "sign": 368.0, "dye": 442.0, "wrap": 508.0}
const FORGE := Rect2(960, 590, 208, 50)
const DICE := Rect2(828, 590, 120, 50)
const BACK := Rect2(696, 590, 120, 50)

static var on := false
static var id := ""              # что куём: "copper_sabre"
static var code := S.ZERO
static var title := ""           # имя, что дал игрок
static var pic = null            # его рисунок (Image) или null: вид из частей
static var typing := false
static var _pic_of = null
static var _pic_key := ""
static var redo := -1            # перекрашивает готовую вещь: которую из candidates
static var _tick := RandomNumberGenerator.new()


static func self_():
	return load("res://svoe_page.gd")


static func B():
	return load("res://bench.gd")


# рецепт из книги, к которому подходит своя сборка: то, что лежит в сетке, или открытая страница
static func recipe(g) -> Dictionary:
	var b = B()
	if b.kind != "anvil":
		return {}
	var now: Dictionary = b.made(g)
	for r in [now] if not now.is_empty() else b.recipes(g).filter(func(q): return q["key"] == b.look.get("anvil", "")):
		if r.has("raw") and r["raw"].has("make") and S.fits(g, r["raw"]["id"]):
			return r["raw"]
	return {}


static func open(g) -> void:
	id = recipe(g)["id"]
	var kind: String = g.Tiers.base(id)
	code = S.clean(g.Mettle.Made.looks.get(kind, S.ZERO))
	on = true
	redo = -1
	typing = false
	Draw.on = false
	_load(g.Mettle.Made.last.get(kind, ""))
	B().clear()
	g._sfx("ui_ok", null, -8.0)


static func _load(key: String) -> void:
	title = Card.called(key)
	pic = Card.sheet(key) if Card.painted(key, base_of()) else null


# чей лист: "sword"
static func base_of() -> String:
	for s in S.KIND:
		if id.ends_with(S.KIND[s]):
			return s
	return "sword"


static func shut() -> void:
	on = false
	typing = false
	redo = -1
	Draw.on = false


# карточка того, что сейчас на странице; "" — ни имени, ни рисунка
static func card(g) -> String:
	var key := Card.keep(base_of(), title, pic)
	g.Mettle.Made.last[g.Tiers.base(id)] = key
	if key == "":
		g.Mettle.Made.last.erase(g.Tiers.base(id))
	return key


# вид из частей на листе, без обводки
static func parts_im(g) -> Image:
	return S._bare(base_of(), ("copper" if g.Tiers.mat(id) == "copper" else "iron") + "~" + code)


# готовые вещи своей сборки: в руке и в сумке
static func candidates(g) -> Array:
	return ([g.hero.weapon] if g.hero.weapon != null else []).filter(func(it): return S.mine(g, it)) + g.hero.inv.filter(func(it): return it["k"] == "weapon" and S.mine(g, it))


static func again(g, n: int) -> void:
	var list := candidates(g)
	if list.is_empty():
		shut()
		return
	redo = posmod(n, list.size())
	var it: Dictionary = list[redo]
	id = it["id"]
	code = S.of(it)
	_load(S.card(it))
	on = true
	typing = false
	B().clear()
	Draw.open(base_of(), pic if pic != null else parts_im(g), parts_im(g))
	g._sfx("ui_ok", null, -8.0)


# клавиши: имя и отмена. true — клавиша занята
static func key(g, e: InputEventKey) -> bool:
	if not on:
		return false
	if not typing:
		if Draw.on and e.is_command_or_control_pressed() and e.keycode in [KEY_Z, KEY_Y]:
			Draw.step(e.keycode == KEY_Z and not e.shift_pressed)
			return true
		return false
	match e.keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_TAB:
			_named(g)
		KEY_BACKSPACE:
			title = title.left(-1)
		_:
			if e.unicode > 0 and title.length() < Card.NAME and not e.is_command_or_control_pressed():
				var ch := Card.name_of("я" + String.chr(e.unicode) + "я").trim_prefix("я").trim_suffix("я")
				if ch != "" and not (ch == " " and (title == "" or title.ends_with(" "))):
					title += ch
	return true


# Enter, Esc и Tab закрывают поле имени, а не окно: эти же клавиши окно прочтёт в том же кадре
static var _deaf := -9
static func deaf() -> bool:
	return typing or Engine.get_process_frames() - _deaf <= 1


static func _named(g) -> void:
	typing = false
	_deaf = Engine.get_process_frames()
	title = Card.name_of(title)
	if redo < 0:
		card(g)


# Esc: сперва закрывает поле имени, потом холст, потом окно
static func esc(g) -> bool:
	if on and deaf():
		if typing:
			_named(g)
		return true
	if not on or not Draw.on:
		return false
	if redo >= 0:
		shut()
	else:
		Draw.on = false
	return true


static func _raw(g) -> Dictionary:
	for r in g.Tiers.todo(g):
		if r["id"] == id:
			return r
	return {}


# рецепт вместе с тем, что просят части
static func order(g, look: String) -> Dictionary:
	var r := _raw(g).duplicate()
	var more: Dictionary = S.need(g, id, look)
	for m in more:
		r[m] = int(r.get(m, 0)) + int(more[m])
	r["look"] = look
	return r


static func _canvas(g, mouse: Vector2, ev: Dictionary) -> void:
	if redo >= 0 and ev.get("press", false) and candidates(g).size() > 1:
		for q in [[PREV, -1], [NEXT, 1]]:
			if q[0].has_point(mouse):
				again(g, redo + q[1])
				return
	var said: String = Draw.frame(g, mouse, ev)
	if said == "back":
		if redo >= 0:
			shut()
		else:
			Draw.on = false
		g._sfx("ui_move", null, -8.0)
	elif said == "done":
		var same: bool = Draw.im.get_data() == Draw.plain.get_data()      # ничего не менял: вид остаётся из частей
		var no := "" if same else Card.why(base_of(), Draw.im)
		if no != "":
			B().say(no)
			g._sfx("scrape", null, -6.0)
			return
		pic = null if same else Draw.im.duplicate()
		Draw.on = false
		g._sfx("good", null, -8.0)
		if redo >= 0:
			var it: Dictionary = candidates(g)[redo]
			it["src"] = S.src(g.Mettle.Made.of(it), code, Card.keep(base_of(), title, pic))
			shut()
			g._save()
			B().say("%s: вид обновлён" % S.name_of(g, id, it))
		else:
			card(g)


static func lack(g, r: Dictionary) -> String:
	for m in ["copper", "iron", "wood", "stone"]:
		if g.Yard.have(g, m) < int(r.get(m, 0)):
			return m
	return ""


static func box(row: String, i: int) -> Rect2:
	var y: float = TOPS[row] + 8.0
	return Rect2(X + i * 34.2, y, 28, 28) if row in ["dye", "wrap"] else Rect2(Vector2(X + i * (TILE.x + 7.0), y), TILE)


static func at(p: Vector2) -> Array:
	for row in S.ROWS:
		for i in S.size(row):
			if box(row, i).has_point(p):
				return [row, i]
	return []


static func word(g, row: String, i: int) -> String:
	if row in ["dye", "wrap"]:
		return S.DYE_NAMES[i]
	return S.BLADES[g.Tiers.base(id)][i] if row == "blade" else S.PARTS[row][i]["name"]


# кадр окна; false — закрыть всё
static func frame(g, mouse: Vector2, ev: Dictionary) -> bool:
	if ev.get("press", false):
		var field := (TITLE2 if Draw.on else TITLE).has_point(mouse)
		if typing and not field:
			_named(g)
		elif field:
			typing = true
			g._sfx("ui_move", null, -8.0)
			return true
	if Draw.on:
		_canvas(g, mouse, ev)
		return true
	if not ev.get("press", false):
		return true
	var q := at(mouse)
	if PAINT.has_point(mouse):
		Draw.open(base_of(), pic if pic != null else parts_im(g), parts_im(g))
		g._sfx("ui_ok", null, -8.0)
	elif pic != null and PLAIN.has_point(mouse):
		pic = null
		card(g)
		g._sfx("rustle", null, -8.0)
	elif not q.is_empty():
		code = S.put(code, q[0], q[1])
		g.Mettle.Made.looks[g.Tiers.base(id)] = code
		g._sfx("rustle", null, -8.0)
	elif DICE.has_point(mouse):
		_tick.randomize()
		for row in S.ROWS:
			code = S.put(code, row, _tick.randi_range(0, S.size(row) - 1))
		g.Mettle.Made.looks[g.Tiers.base(id)] = code
		g._sfx("rustle", null, -6.0)
	elif BACK.has_point(mouse):
		on = false
		g._sfx("ui_move", null, -8.0)
	elif FORGE.has_point(mouse):
		return not forge(g)
	return true


# к горну. false — остались в окне: чего-то не хватает
static func forge(g) -> bool:
	var b = B()
	var r := order(g, code)
	r["card"] = card(g)
	var no := lack(g, r)
	if no != "" or not g.Tiers.room(g, id) or not g.smithy.start(g, r, b.at):
		b.say(b.where(g, no) if no != "" else "Освободи место в сумке")
		g._sfx("scrape", null, -6.0)
		return false
	b._to_work(g)
	return true


# ---------- рисунок ----------

static func _pic(g, look: String) -> Texture2D:
	if pic != null and not is_same(pic, _pic_of):      # складывать рисунок в книгу каждый кадр дорого
		_pic_of = pic
		_pic_key = Card.keep(base_of(), "", pic)
	var key := _pic_key if pic != null else ""
	return Pix.tex(g.Tiers.spr(g, id, {"id": id, "src": S.src(0, look, key)}))


# поле имени: рамка, буквы и палочка
static func field(bag, c: CanvasItem, r: Rect2, mouse: Vector2) -> void:
	bag._inv_label(c, r.position + Vector2(-50, 26), "Имя", 16, bag.SAND)
	bag._inv_bevel(c, r, 5, Color("243e42") if typing else bag.INSET, bag.SAND if typing else (bag.GLAZE if r.has_point(mouse) else bag.STROKE))
	if title == "" and not typing:
		bag._inv_label(c, r.position + Vector2(12, 27), "щёлкни и назови", 16, bag.MUTED)
		return
	var f := ThemeDB.fallback_font
	c.draw_string(f, r.position + Vector2(12, 27), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, 19, bag.IVORY)
	if typing and fmod(B().t, 1.0) < 0.6:
		var x := r.position.x + 14 + f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		c.draw_rect(Rect2(x, r.position.y + 9, 2, r.size.y - 18), bag.SAND)


static func door(bag, g, c: CanvasItem, mouse: Vector2) -> void:
	var over := DOOR.has_point(mouse)
	bag._inv_bevel(c, DOOR, 6, Color("2c4a4c") if over else Color("203a3e"), bag.SAND if over else bag.GLAZE)
	bag._inv_label(c, DOOR.position + Vector2(0, 30), "Собрать свой вид", 19, bag.IVORY, DOOR.size.x, HORIZONTAL_ALIGNMENT_CENTER)


static func door2(bag, c: CanvasItem, mouse: Vector2) -> void:
	var over := DOOR2.has_point(mouse)
	bag._inv_bevel(c, DOOR2, 6, Color("243e42") if over else bag.SLOT, bag.GLAZE if over else bag.STROKE)
	bag._inv_label(c, DOOR2.position + Vector2(0, 25), "Перерисовать готовое", 16, bag.IVORY, DOOR2.size.x, HORIZONTAL_ALIGNMENT_CENTER)


static func _button(bag, c: CanvasItem, r: Rect2, text: String, mouse: Vector2, main := false, off := false) -> void:
	var over := r.has_point(mouse)
	var fill := Color("7a4a24") if main and not off else Color("203a3e")
	bag._inv_bevel(c, r, 6, fill.lightened(0.12) if over else fill, bag.SAND if main and not off or over else bag.STROKE)
	bag._inv_label(c, r.position + Vector2(0, r.size.y * 0.5 + 7.0), text, 19 if r.size.y >= 44.0 else 17, bag.MUTED if off else bag.IVORY, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)


# [имя, было, стало, как показать, больше — лучше]
static func stats(g, look: String) -> Array:
	var M = g.Mettle.Made
	var was: Dictionary = g.WEAPONS[id]
	var now: Dictionary = S.def(g, id, look)
	var hit: int = g.Mettle.ATK.get(id, 10)
	return [
		["Удар", hit, hit + M.atk(g, id, 0, look), "%d", true],
		["Прочность", M.tough(g, id, 0), M.tough(g, id, 0), "%d", true],
		["Ударов в минуту", 60.0 / maxf(0.05, was["cd"]), 60.0 / maxf(0.05, now["cd"]), "%d", true],
		["Достаёт, шагов", was["range"] / 48.0, now["range"] / 48.0, "%.1f", true],
		["Взмах, градусов", rad_to_deg(was["arc"]), rad_to_deg(now["arc"]), "%d", true],
		["Оглушает, секунд", was.get("stun", 0.0), now.get("stun", 0.0), "%.2f", true],
		["Шум", was["noise"], now["noise"], "%.1f", false]]


static func draw(bag, g, c: CanvasItem, mouse: Vector2) -> void:
	var b = B()
	if Draw.on:
		Draw.draw(self_(), bag, g, c, mouse)
		field(bag, c, TITLE2, mouse)
		if redo >= 0 and candidates(g).size() > 1:
			_button(bag, c, PREV, "‹", mouse)
			_button(bag, c, NEXT, "›", mouse)
		return
	var over := at(mouse)
	var look := S.put(code, over[0], over[1]) if not over.is_empty() else code      # наведённая часть примеряется сразу
	# вещь крупно
	bag._inv_bevel(c, VIEW, 8, bag.INSET, bag.STROKE)
	var tex := _pic(g, look)
	var k := floorf(minf(500.0 / tex.get_width(), 200.0 / tex.get_height()))
	var sz := tex.get_size() * k
	var spot := (VIEW.get_center() + Vector2(0, -8) - sz * 0.5).round()
	for i in 3:
		c.draw_circle(VIEW.get_center() + Vector2(0, -8), 104.0 - i * 30.0, Color(1.0, 0.8, 0.45, 0.025))
	c.draw_texture_rect(tex, Rect2(spot, sz), false)
	bag._inv_label(c, VIEW.position + Vector2(0, VIEW.size.y - 12), title if title != "" else S.title(g, id, look), 21, bag.SAND, VIEW.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# чем отличается от обычной
	var y := VIEW.end.y + 32.0
	bag._inv_label(c, Vector2(116, y), "Против обычной", 15, bag.MUTED)
	for q in stats(g, look).filter(func(q): return float(q[1]) + float(q[2]) > 0.0):
		y += 25.0
		var a: String = q[3] % q[1]
		var z: String = q[3] % q[2]
		bag._inv_label(c, Vector2(116, y), q[0], 17, bag.IVORY)
		if a == z:
			bag._inv_label(c, Vector2(330, y), a, 17, bag.MUTED)
			continue
		var good: bool = (float(q[2]) > float(q[1])) == q[4]
		var tint := Color("8fe08a") if good else Color("f08a6a")
		bag._inv_label(c, Vector2(330, y), a, 17, bag.MUTED)
		c.draw_line(Vector2(384, y - 6), Vector2(404, y - 6), tint, 2.0)
		c.draw_colored_polygon(PackedVector2Array([Vector2(404, y - 11), Vector2(412, y - 6), Vector2(404, y - 1)]), tint)
		bag._inv_label(c, Vector2(424, y), z, 17, tint)
	# материал
	var r := order(g, look)
	var x := 560.0
	var my := VIEW.end.y + 32.0
	bag._inv_label(c, Vector2(x - 14, my), "Уйдёт", 15, bag.MUTED)
	for m in ["copper", "iron", "wood", "stone"]:
		if int(r.get(m, 0)) > 0:
			my += 34.0
			b.icon(g, c, m, Vector2(x, my - 6), 1)
			var have: int = g.Yard.have(g, m)
			bag._inv_label(c, Vector2(x + 22, my), "%d из %d" % [mini(have, r[m]), r[m]], 17, bag.IVORY if have >= int(r[m]) else Color("f06954"))
	field(bag, c, TITLE, mouse)
	_button(bag, c, PAINT, "Нарисовать" if pic == null else "Править рисунок", mouse)
	if pic != null:
		_button(bag, c, PLAIN, "Вернуть вид из частей", mouse)
	# части
	for row in S.ROWS:
		bag._inv_label(c, Vector2(X, TOPS[row]), FIRST[g.Tiers.base(id)] if row == "blade" else HEAD[row], 15, bag.SAND)
		for i in S.size(row):
			var p := box(row, i)
			var chosen: bool = S.at(code, row) == i
			var hot := p.has_point(mouse)
			if row in ["dye", "wrap"]:
				var tint := Color(S.DYES[i]) if i > 0 else (Color("d8743a") if row == "dye" and g.Tiers.mat(id) == "copper" else (Color("a4b4c8") if row == "dye" else Color("8a5638")))
				if chosen or hot:
					c.draw_rect(p.grow(4), bag.IVORY if chosen else bag.STROKE, false, 2.0)
				c.draw_rect(p, tint)
				c.draw_rect(Rect2(p.position, Vector2(p.size.x, 5)), tint.lightened(0.3))
				c.draw_rect(Rect2(p.position + Vector2(0, p.size.y - 5), Vector2(p.size.x, 5)), tint.darkened(0.3))
				if i == 0:      # без краски
					c.draw_line(p.position + Vector2(6, 22), p.position + Vector2(22, 6), Color("20150f"), 2.0)
				continue
			bag._inv_bevel(c, p, 5, Color("2f5250") if chosen else (Color("243e42") if hot else bag.SLOT), bag.SAND if chosen else (bag.GLAZE if hot else bag.STROKE))
			bag._inv_label(c, p.position + Vector2(0, 27), word(g, row, i), 16, bag.IVORY if chosen or hot else bag.MUTED, p.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# строка внизу: что даёт часть под рукой
	var line: String = "Наведи, чтобы примерить. Щёлкни, чтобы выбрать." if pic == null else "Вид ты нарисовал. Части меняют удар."
	if b.note_t > 0.0:
		line = b.note
	elif not over.is_empty():
		var tip: String = "только вид" if over[0] in ["dye", "wrap"] else S.PARTS[over[0]][over[1]].get("tip", "без поправок" if over[0] != "sign" else "только вид")
		line = "%s: %s" % [word(g, over[0], over[1]), tip]
	bag._inv_label(c, Vector2(X, 576), line, 15, bag.GLAZE, 474.0)
	_button(bag, c, BACK, "Назад", mouse)
	_button(bag, c, DICE, "Наугад", mouse)
	_button(bag, c, FORGE, "Ковать", mouse, true, lack(g, r) != "")
