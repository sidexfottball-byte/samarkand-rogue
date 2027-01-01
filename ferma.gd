extends RefCounted
# Обустройство своими руками в комнате земледелия и в хлеву, как на ферме: заборы, калитка, лозы, пруд, грядки, земля и дорожки.
# B в такой комнате включает режим: ЛКМ ставит (держать и вести — рисует ряд), ПКМ убирает в запас, R поворачивает,
# первая ячейка «Перенести» берёт вещь и переставляет вместе с посаженным. Убранное лежит в lot["stock"] и ставится даром.
# Что игрок трогал сам (lot["mine"]), строитель при расширении больше не переставляет (estate.gd).
const B := preload("res://blocks.gd")
const Wing := preload("res://wing.gd")
const Turns := preload("res://turns.gd")
const Props := preload("res://props.gd")
const Coffer := preload("res://coffer.gd")
const K := 1.5
const ROOMS := ["garden", "byre"]
const FLOORS := ["Пол", ["soil", "stonepath", "tiles", "planks"]]
const NICE := ["Украшения", ["bush", "pot", "plant", "lantern", "bench", "jug"]]
const TABS := {
	"garden": [["Огород", ["bed", "arable", "water", "sprinkler", "scarecrow"]], ["Заборы и лозы", ["fence", "gate", "vine"]], FLOORS, NICE],
	"byre": [["Загон", ["fence", "gate", "byre", "hay", "water", "jug"]], FLOORS, NICE],
}
const FREE := ["bed", "arable"]      # вскопать землю ничего не стоит
const SHORT := {"": "Перенести", "bed": "Грядка", "arable": "Пашня", "water": "Пруд", "sprinkler": "Поливалка", "scarecrow": "Пугало", "fence": "Забор", "gate": "Калитка",
	"vine": "Виноградная лоза", "byre": "Кормушка", "hay": "Сено", "jug": "Кувшин", "soil": "Земля", "stonepath": "Каменная дорожка", "tiles": "Кирпичный пол", "planks": "Доски",
	"bush": "Куст с цветами", "pot": "Горшок", "plant": "Цветок", "lantern": "Фонарь", "bench": "Топчан"}
const PANEL := Rect2(190, 552, 900, 160)

static var on := false
static var room_ := ""
static var tab := 0
static var pick := 1            # 0 — «Перенести»
static var carry := ""          # клетка вещи, которую переносят
static var hot := Vector2i(-99, -99)
static var last := Vector2i(-99, -99)
static var erased := Vector2i(-99, -99)
static var sure := 0.0          # «Очистить» нажато раз: ждём второго
static var dirty := false


static func off(g = null) -> void:
	if g != null and on and dirty:
		g._save()
	on = false
	carry = ""
	dirty = false
	sure = 0.0


# комната, где стоит вор, если её можно обустраивать: "garden", "byre" или ""
static func room(g, lot: Dictionary) -> String:
	if g.mode != "play" or lot.is_empty() or not g.net.yard.mine(g, lot):
		return ""
	var r: String = Wing.at(lot, Vector2i((g.hero.pos / 48.0).floor()) - g.Yard.org(g))
	return r if r in ROOMS else ""


static func list() -> Array:
	return [""] + TABS[room_][tab % TABS[room_].size()][1]


static func chosen() -> String:
	var all := list()
	return all[pick % all.size()]


static func price(id: String) -> Dictionary:
	return {} if id in FREE else B.price(id)


static func spare(lot: Dictionary, id: String) -> int:
	return int(lot.get("stock", {}).get(id, 0))


static func _put_by(lot: Dictionary, id: String, n := 1) -> void:
	if not lot.has("stock"):
		lot["stock"] = {}
	lot["stock"][id] = spare(lot, id) + n
	if int(lot["stock"][id]) <= 0:
		lot["stock"].erase(id)


static func known(id: String) -> bool:
	return TABS.values().any(func(t): return t.any(func(q): return id in q[1]))


# ---------- что можно ----------

static func why_not(g, lot: Dictionary, c: Vector2i, id: String, own := "") -> String:
	if not Wing.room(lot, room_).has_point(c):
		return "Ставь внутри комнаты"
	var k: String = g.Yard.key(c)
	if B.FLOORS.has(id):
		return " " if lot["floors"].get(k, "") == id else ""      # уже так: молча
	if Wing.clear(lot, c):
		return "Проход оставь свободным"
	if lot["blocks"].has(k) and k != own:
		return "Тут занято"
	if own == "" and B.LIST[id].get("one", false) and lot["blocks"].values().any(func(b): return b[0] == id):
		return "Такая уже стоит: перенеси её"
	if B.LIST[id].get("solid", false):
		var box: Rect2 = Rect2(g.Yard.foot(g, c) - Vector2(24, 48), Vector2(48, 48)).grow(13.0)
		for man in [g.hero] + g.enemies:
			if box.has_point(man.pos):
				return "Тут стоят"
	return ""


static func _float(g, c: Vector2i, text: String) -> void:
	g._float(text, g.Yard.foot(g, c) + Vector2(-70, -60), Color("ffb07a"))


static func _after(g, lot: Dictionary) -> void:
	if not lot.has("mine"):
		lot["mine"] = []
	if not room_ in lot["mine"]:
		lot["mine"].append(room_)
	dirty = true
	if room_ == "byre":
		g.Herd.live = {}      # звери расходятся заново, по эту сторону забора
	g.Yard.rebuild(g)


# поставить выбранное на клетку: сперва из запаса, иначе за материал
static func place(g, lot: Dictionary, c: Vector2i, id: String, say := true) -> bool:
	var why := why_not(g, lot, c, id)
	if why != "":
		if say and why != " ":
			_float(g, c, why)
		return false
	var k: String = g.Yard.key(c)
	var need := price(id)
	if spare(lot, id) > 0:
		_put_by(lot, id, -1)
	elif not g.Yard.can(g, need):
		if say:
			_float(g, c, "Не хватает: " + g.Yard.lack(g, need))
		return false
	else:
		g.Yard.spend(g, need)
	if B.FLOORS.has(id):
		if lot["floors"].has(k):
			_put_by(lot, lot["floors"][k])
		lot["floors"][k] = id
	else:
		lot["blocks"][k] = [id, int(B.LIST[id]["hp"])]
		Turns.mark(lot, k, Turns.held(id))
		if id in ["bed", "arable"]:
			g.Stead.bed(lot, k)
	g._sfx("thud", g.Yard.foot(g, c), -6.0)
	g.juice.dust(g.Yard.foot(g, c), 3)
	_after(g, lot)
	return true


# убрать вещь с клетки в запас; под ней пол — он остаётся до следующего раза
static func erase(g, lot: Dictionary, c: Vector2i, say := true) -> bool:
	if not Wing.room(lot, room_).has_point(c):
		return false
	var k: String = g.Yard.key(c)
	if lot["blocks"].has(k):
		var id: String = lot["blocks"][k][0]
		var hp: int = lot["blocks"][k][1]
		var no := ""
		var crop: Dictionary = lot.get("beds", {}).get(k, {})
		if not known(id):
			no = "Это можно только перенести"
		elif id in ["bed", "arable"] and String(crop.get("crop", "")) != "" and not crop.get("rot", false):
			no = "Тут растёт: сперва собери"
		elif id == "byre" and not g.Herd.own.is_empty():
			no = "Кормушку со зверями только перенести"
		elif hp > 0 and hp < int(B.LIST[id]["hp"]):
			no = "Сперва почини"
		elif Coffer.full(lot, k):
			no = "Сперва освободи сундук"
		else:
			no = g.Stead.keeps(g, lot, id)
		if no != "":
			if say:
				_float(g, c, no)
			return false
		if hp > 0:
			_put_by(lot, id)
		for part in ["blocks", "beds", "turns", "off", "top"]:
			lot.get(part, {}).erase(k)
	elif lot["floors"].has(k) and known(lot["floors"][k]):
		_put_by(lot, lot["floors"][k])
		lot["floors"].erase(k)
	else:
		return false
	g._sfx("stick", g.Yard.foot(g, c), -6.0)
	_after(g, lot)
	return true


# «Перенести»: первый щелчок берёт, второй ставит. Посаженное и поворот едут вместе с вещью
static func move(g, lot: Dictionary, c: Vector2i) -> bool:
	var k: String = g.Yard.key(c)
	if carry == "" or not lot["blocks"].has(carry):
		carry = ""
		if not Wing.room(lot, room_).has_point(c) or not lot["blocks"].has(k):
			return false
		if Coffer.full(lot, k):
			_float(g, c, "Сперва освободи сундук")
			return false
		carry = k
		g._sfx("ui_move", null, -6.0)
		return true
	if k == carry:
		carry = ""
		return true
	var id: String = lot["blocks"][carry][0]
	var why := why_not(g, lot, c, id, carry)
	if why != "":
		_float(g, c, why)
		return false
	for part in ["blocks", "beds", "turns", "off", "top"]:
		if lot.get(part, {}).has(carry):
			lot[part][k] = lot[part][carry]
			lot[part].erase(carry)
	carry = ""
	g._sfx("thud", g.Yard.foot(g, c), -6.0)
	_after(g, lot)
	return true


# R: крутим то, что несём; иначе вещь под курсором; иначе то, что собрались ставить
static func turn(g, lot: Dictionary) -> void:
	var k: String = carry if carry != "" else g.Yard.key(hot)
	if lot["blocks"].has(k) and Turns.faces(lot["blocks"][k][0]) > 1:
		var id: String = lot["blocks"][k][0]
		Turns.mark(lot, k, Turns.next(id, Turns.of(lot, k)))
		g._sfx("stick", null, -6.0)
		_after(g, lot)
		return
	var held := chosen()
	if held != "" and Turns.faces(held) > 1:
		Turns.take_up(held, Turns.next(held, Turns.held(held)))
		g._sfx("ui_move", null, -8.0)


# всё убрать в запас; грядки с урожаем и кормушка со зверями остаются
static func clear_room(g, lot: Dictionary) -> int:
	var n := 0
	var r: Rect2i = Wing.room(lot, room_)
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			for i in 2:      # сперва вещь, потом пол под ней
				if erase(g, lot, Vector2i(x, y), false):
					n += 1
	return n


# ---------- кнопки ----------

static func _slot(i: int) -> Rect2:
	return Rect2(PANEL.position + Vector2(16 + i * 78, 44), Vector2(72, 56))


static func _clear_box() -> Rect2:
	return Rect2(PANEL.end.x - 332, PANEL.position.y + 8, 180, 28)


static func _build_box() -> Rect2:
	return Rect2(PANEL.end.x - 142, PANEL.position.y + 8, 128, 28)


static func _tab_boxes() -> Array:
	var out := []
	var x := PANEL.position.x + 22.0
	for i in TABS[room_].size():
		var w: float = ThemeDB.fallback_font.get_string_size("%d %s" % [i + 1, TABS[room_][i][0]], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		out.append(Rect2(x - 7, PANEL.position.y + 8, w + 14, 28))
		x += w + 22.0
	return out


static func _panel(g, lot: Dictionary, at: Vector2) -> void:
	var tabs := _tab_boxes()
	for i in tabs.size():
		if tabs[i].has_point(at):
			tab = i
			pick = 1
			carry = ""
	for i in list().size():
		if _slot(i).has_point(at):
			pick = i
			carry = ""
	g._sfx("ui_move", null, -8.0)
	if _clear_box().has_point(at):
		if sure > 0.0:
			var n := clear_room(g, lot)
			g._float("Убрано в запас: %d" % n, g.hero.pos + Vector2(-80, -90), Color("9fe08a"))
			sure = 0.0
		else:
			sure = 3.0
	elif _build_box().has_point(at):
		off(g)
		g.Yard.Estate.open(g, lot)


# true — режим занят, остальным кнопки не достаются
static func input(g, lot: Dictionary, dt: float, screen := Vector2.INF) -> bool:
	var r := room(g, lot)
	if on and r != room_:      # вышел из комнаты
		off(g)
	if g.inp.get("build", false):
		if on:
			off(g)
			g._sfx("ui_back", null, -6.0)
			return true
		if r == "":
			return false
		on = true
		room_ = r
		tab = 0
		pick = 1
		carry = ""
		last = Vector2i(-99, -99)
		g._sfx("ui_ok", null, -6.0)
		return true
	if not on:
		return false
	sure = maxf(0.0, sure - dt)
	hot = g.Yard.aim_cell(g)
	if screen == Vector2.INF:
		screen = g.get_viewport().get_mouse_position()
	var click: bool = g.inp.get("left_click", false)
	var held: bool = g.inp.get("attack", false)
	var num: int = g.inp.get("num", 0)
	if num > 0 and num <= TABS[room_].size():
		tab = num - 1
		pick = 1
		carry = ""
		g._sfx("ui_move", null, -8.0)
	if g.inp.get("switch", false) or g.inp.get("wheel", 0) != 0:
		pick = posmod(pick + (1 if g.inp.get("switch", false) else int(g.inp["wheel"])), list().size())
		carry = ""
		g._sfx("ui_move", null, -8.0)
	if Turns.pressed(g):
		turn(g, lot)
	if PANEL.has_point(screen):
		if click:
			_panel(g, lot, screen)
	else:
		var id := chosen()
		var rub: bool = g.inp.get("throw", false)
		if rub or g.inp.get("wall", false):
			if carry != "":
				if rub:
					carry = ""
					g._sfx("ui_back", null, -6.0)
			elif rub or hot != erased:
				erase(g, lot, hot, rub)
			erased = hot
		else:
			erased = Vector2i(-99, -99)
			if id == "":
				if click:
					move(g, lot, hot)
			elif click or held and hot != last:
				place(g, lot, hot, id, click)
		last = hot if held else Vector2i(-99, -99)
	if on and dirty and not held and not g.inp.get("wall", false):
		g._save()
		dirty = false
	for key in ["attack", "left_click", "throw", "wall", "switch", "kick", "steal2", "interact", "torch"]:
		g.inp[key] = false
	g.inp["num"] = 0
	g.inp["wheel"] = 0
	return true


# ---------- картинки ----------

static func _spr(c: CanvasItem, name: String, frame: int, bottom: Vector2, mod: Color) -> void:
	var t: Texture2D = load("res://pix.gd").tex(name, frame)
	var s := t.get_size() * K
	c.draw_texture_rect(t, Rect2((bottom - Vector2(s.x * 0.5, s.y)).round(), s), false, mod)


# забор и калитка: к каким соседям тянутся. Биты: 1 вверх, 2 вправо, 4 вниз, 8 влево; t 1 — только поперёк, 2 — только вдоль
static func mask(lot: Dictionary, c: Vector2i, t: int) -> int:
	var m := 0
	for q in [[Vector2i.UP, 1], [Vector2i.RIGHT, 2], [Vector2i.DOWN, 4], [Vector2i.LEFT, 8]]:
		var k := "%d,%d" % [c.x + q[0].x, c.y + q[0].y]
		if lot["blocks"].get(k, [""])[0] in ["fence", "gate"]:
			m |= q[1]
	if t == 1:
		return m & 10 if m & 10 else 10
	if t == 2:
		return m & 5 if m & 5 else 5
	return m if m else 10


static func upright(lot: Dictionary, c: Vector2i, t: int) -> bool:
	var m := mask(lot, c, t)
	return t == 2 or t == 0 and m & 5 != 0 and m & 10 == 0


static func has_art(id: String) -> bool:
	return id in ["fence", "gate", "vine", "bush"] and Props.has("fm_gate")


# вещь на клетке cell: at — низ клетки
static func draw(g, c: CanvasItem, lot: Dictionary, cell: Vector2i, id: String, at: Vector2, t: int, mod := Color.WHITE, stage := 3) -> void:
	match id:
		"fence":
			_spr(c, "fm_fence", mask(lot, cell, t), at + Vector2(0, -1.5), mod)
		"gate":
			var open: bool = mod.a == 1.0 and g.Yard._near(g, at)
			_spr(c, "fm_gate", (2 if upright(lot, cell, t) else 0) + (1 if open else 0), at + Vector2(0, 1.5), mod)
		"vine":
			if t == 1:
				_spr(c, "fm_vine_v", stage, at + Vector2(0, -4), mod)
			else:
				_spr(c, "fm_vine", stage, at + Vector2(0, -8), mod)
		"bush":
			_spr(c, "fm_bush", t % 2, at + Vector2(0, -6), mod)


static func icon(id: String) -> Texture2D:
	var Pix = load("res://pix.gd")
	match id:
		"fence": return Pix.tex("fm_fence", 10)
		"gate": return Pix.tex("fm_gate", 0)
		"vine": return Pix.tex("fm_vine", 3)
		"bush": return Pix.tex("fm_bush", 0)
		"bed": return Pix.tex("fm_soil", 0)
		"arable": return Pix.tex("fm_bugdoy", 3)
	return B.tex("floor:" + id if B.FLOORS.has(id) else id)


static func _fit(c: CanvasItem, t: Texture2D, box: Rect2, mod := Color.WHITE) -> void:
	var s := t.get_size() * minf(box.size.x / t.get_width(), box.size.y / t.get_height())
	c.draw_texture_rect(t, Rect2(box.get_center() - s * 0.5, s), false, mod)


# поверх комнаты: сетка, клетка под мышью и то, что в неё встанет
static func draw_world(g, c: CanvasItem, lot: Dictionary) -> void:
	if not on:
		return
	var r: Rect2i = Wing.room(lot, room_)
	var from: Vector2 = g.Yard.foot(g, r.position) - Vector2(24, 48)
	for x in r.size.x + 1:
		c.draw_line(from + Vector2(x * 48, 0), from + Vector2(x * 48, r.size.y * 48), Color(1, 1, 1, 0.1), 1.0)
	for y in r.size.y + 1:
		c.draw_line(from + Vector2(0, y * 48), from + Vector2(r.size.x * 48, y * 48), Color(1, 1, 1, 0.1), 1.0)
	var id := chosen()
	var box := Rect2(g.Yard.foot(g, hot) - Vector2(24, 48), Vector2(48, 48))
	var k: String = g.Yard.key(hot)
	if id == "":
		if carry != "" and lot["blocks"].has(carry):
			c.draw_rect(Rect2(g.Yard.foot(g, g.Yard.cell(carry)) - Vector2(24, 48), Vector2(48, 48)), Color("ffe08a"), false, 3.0)
			var what: String = lot["blocks"][carry][0]
			var fits := why_not(g, lot, hot, what, carry) == ""
			c.draw_rect(box, Color(0.6, 1.0, 0.6, 0.3) if fits else Color(1.0, 0.4, 0.35, 0.3))
			_ghost(g, c, lot, what, Turns.of(lot, carry))
		else:
			c.draw_rect(box, Color("ffe08a") if lot["blocks"].has(k) else Color(1, 1, 1, 0.4), false, 2.0)
	else:
		var ok: bool = why_not(g, lot, hot, id) == "" and (spare(lot, id) > 0 or g.Yard.can(g, price(id)))
		c.draw_rect(box, Color(0.6, 1.0, 0.6, 0.3) if ok else Color(1.0, 0.4, 0.35, 0.3))
		if ok:
			_ghost(g, c, lot, id, Turns.held(id))
	var under: String = lot["blocks"][k][0] if lot["blocks"].has(k) else id
	if under != "" and Turns.faces(under) > 1 and r.has_point(hot):
		Turns.hint(g, c, g.Yard.foot(g, hot))


static func _ghost(g, c: CanvasItem, lot: Dictionary, id: String, t: int) -> void:
	var at: Vector2 = g.Yard.foot(g, hot)
	var tint := Color(1, 1, 1, 0.65)
	if has_art(id):
		draw(g, c, lot, hot, id, at, t, tint)
	elif B.FLOORS.has(id):
		c.draw_texture_rect(B.tex("floor:" + id), Rect2(at - Vector2(24, 48), Vector2(48, 48)), false, tint)
	else:
		_fit(c, icon(id), Rect2(at - Vector2(24, 48), Vector2(48, 48)), tint)


# панель внизу; вне режима — только подсказка, что тут можно обустраивать
static func draw_hud(g, c: CanvasItem, f: Font, lot: Dictionary) -> void:
	if not on:
		if room(g, lot) != "" and g.Talk.on == null:
			var word: String = g.Opt.say("B — обустроить комнату", false)
			var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			c.draw_string_outline(f, Vector2(640 - w * 0.5, 30), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color("2a1a16"))
			c.draw_string(f, Vector2(640 - w * 0.5, 30), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffe7a8"))
		return
	g.Talk.Frame.panel(c, PANEL, 1.1)
	var boxes := _tab_boxes()
	for i in boxes.size():
		c.draw_string(f, Vector2(boxes[i].position.x + 7, PANEL.position.y + 28), "%d %s" % [i + 1, TABS[room_][i][0]], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffe08a") if i == tab else Color(1, 1, 1, 0.5))
	for q in [[_clear_box(), "Точно? Жми ещё" if sure > 0.0 else "Очистить комнату", sure > 0.0], [_build_box(), "Строитель", false]]:
		var area: Rect2 = q[0]
		c.draw_rect(area, Color(0.7, 0.25, 0.2, 0.5) if q[2] else Color(0, 0, 0, 0.3))
		c.draw_rect(area, Color(1, 1, 1, 0.25), false, 1.0)
		c.draw_string(f, area.position + Vector2(0, 19), q[1], HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 14, Color("fff4d8"))
	var all := list()
	for i in all.size():
		var box := _slot(i)
		var me := i == pick % all.size()
		var id: String = all[i]
		c.draw_rect(box, Color(0.94, 0.79, 0.46, 0.25) if me else Color(0, 0, 0, 0.25))
		c.draw_rect(box, Color("e6b84e") if me else Color(1, 1, 1, 0.18), false, 2.0 if me else 1.0)
		if id == "":      # четыре стрелки
			var m := box.get_center()
			for d: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
				c.draw_line(m, m + d * 17.0, Color("fff4d8"), 3.0)
				c.draw_colored_polygon(PackedVector2Array([m + d * 23.0, m + d * 14.0 + d.orthogonal() * 6.0, m + d * 14.0 - d.orthogonal() * 6.0]), Color("fff4d8"))
			continue
		_fit(c, icon(id), box.grow(-6), Color.WHITE if spare(lot, id) > 0 or g.Yard.can(g, price(id)) else Color(0.55, 0.45, 0.45))
		if spare(lot, id) > 0:
			c.draw_string(f, box.position + Vector2(4, 15), "×%d" % spare(lot, id), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("9fe08a"))
	var now := chosen()
	var line := "Перенести: щёлкни вещь, потом новое место"
	var good := true
	if now != "":
		var need := price(now)
		var words := []
		for q in need:
			words.append("%s %d" % [B.RES[q], int(need[q])])
		var cost := "в запасе %d" % spare(lot, now) if spare(lot, now) > 0 else (", ".join(words) if not words.is_empty() else "даром")
		line = "%s: %s" % [SHORT.get(now, now), cost]
		good = spare(lot, now) > 0 or g.Yard.can(g, need)
	c.draw_string(f, PANEL.position + Vector2(22, 124), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("fff4d8") if good else Color("ffb0a0"))
	c.draw_string(f, Vector2(PANEL.position.x, PANEL.position.y + 146), g.Opt.say("ЛКМ поставить, веди — ряд    ПКМ убрать в запас    R повернуть    B готово", false), HORIZONTAL_ALIGNMENT_RIGHT, PANEL.size.x - 22, 14, Color(1, 1, 1, 0.7))
