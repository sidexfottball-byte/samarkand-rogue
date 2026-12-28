extends RefCounted
# Окна поверх заставки и паузы: настройки со вкладками и вопрос с выбором («потеряешь добычу, выйти?»).
# Здесь же то, что происходит при выходе посреди дела и при новой игре поверх старой.
const Opt := preload("res://options.gd")
const Frame := preload("res://frame.gd")
const MOSAIC := preload("res://assets/registan-mosaic.ttf")
const SAND := Color("eabf86")
const IVORY := Color("fff0d4")
const MUTE := Color("b1c9ca")
const GLAZE := Color("8ed3c7")
const BOX := Rect2(70, 268, 740, 322)      # пластина с настройками
const KEYS_BOX := Rect2(70, 268, 1140, 322) # на странице клавиш она шире: два столбца
const KEY_W := 146.0                        # место под саму клавишу
const TAB_Y := 246.0
const TAB_SIZE := 23
const ROW_Y := 290.0
const ROW_H := 40.0
const VALUE := Rect2(430, 0, 350, 32)      # где в строке значение
const FOOT := ["НАЗАД", "ВЕРНУТЬ КАК БЫЛО"]
const FOOT_AT := [Vector2(86, 630), Vector2(216, 630)]
const FADE := 0.16

var g
var page := ""             # "" | "set" | "ask"
var tab := 0
var row := 0               # 0 — вкладки, дальше строки, потом «Назад» и «Вернуть как было»
var ask := {}              # title, text, items: [[надпись, действие]], sel
var ate := false           # клавиша или щелчок этого кадра уже достались меню
var closed := Callable()   # что сделать, когда настройки закроют
var level := 0.0           # как проявился вопрос
var drag := ""             # какой ползунок держат мышью
var waiting := false       # новая игра строит город
var catch := ""            # для какого дела ждём клавишу
var clash := {}            # клавиша занята: act, key, other
var word := ""             # что сказать под клавишами
var kept := ""             # сложность прежней игры, пока выбирают новую


# ---------- настройки ----------

func settings(after := Callable()) -> void:
	page = "set"
	tab = 0
	row = 0
	drag = ""
	_calm()
	closed = after


func _calm() -> void:
	catch = ""
	clash = {}
	word = ""


func close() -> void:
	_calm()
	page = ""
	drag = ""
	Opt.write()
	if closed.is_valid():
		closed.call()


func _keys_page() -> bool:
	return Opt.PAGES[tab][0] == "keys"


# сколько строк на странице, без двух надписей внизу
func _count_rows() -> int:
	return Opt.ACTS.size() if _keys_page() else _rows().size()


func _rows() -> Array:
	return Opt.ROWS[Opt.PAGES[tab][0]]


func _changed(k: String) -> void:
	Opt.apply(g)
	Opt.write()
	if k in ["sounds", "master"]:
		g._sfx("coin")


# шаг значения: ползунок на 5, остальное по кругу
func _turn(r: Array, way: int) -> void:
	var k: String = r[0]
	if r[2].is_empty():
		Opt.put(k, clampi(int(Opt.v[k]) + way * 5, 0, 100))
	else:
		var i: int = r[2].find(Opt.value(k))
		Opt.put(k, r[2][0 if i < 0 else posmod(i + way, r[2].size())])
	_changed(k)


func _slide(k: String, x: float) -> void:
	var bar := _bar(0)
	var p := clampi(roundi((x - bar.position.x) / bar.size.x * 20.0) * 5, 0, 100)
	if p != int(Opt.v[k]):
		Opt.put(k, p)
		_changed(k)


func _row_box(i: int) -> Rect2:
	return Rect2(BOX.position.x + 10, ROW_Y + i * ROW_H, BOX.size.x - 20, ROW_H - 4)


func _bar(i: int) -> Rect2:
	return Rect2(VALUE.position.x + 30, ROW_Y + i * ROW_H + 12, 220, 11)


func _tab_box(i: int) -> Rect2:
	var x := 86.0
	for k in i:
		x += MOSAIC.get_string_size(Opt.PAGES[k][1], HORIZONTAL_ALIGNMENT_LEFT, -1, TAB_SIZE).x + 30.0
	return Rect2(x - 10, TAB_Y - 27, MOSAIC.get_string_size(Opt.PAGES[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, TAB_SIZE).x + 20, 40)


func _foot_box(i: int) -> Rect2:
	return Rect2(FOOT_AT[i] - Vector2(10, 28), Vector2(MOSAIC.get_string_size(FOOT[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 20, 40))


# что под мышью: номер строки, как в row; -1 — ничего. Вкладка отдельно: -10 - номер
func _under(at: Vector2) -> int:
	for i in Opt.PAGES.size():
		if _tab_box(i).has_point(at):
			return -10 - i
	var n := _count_rows()
	for i in n:
		if (key_box(i) if _keys_page() else _row_box(i)).has_point(at):
			return i + 1
	for i in 2:
		if _foot_box(i).has_point(at):
			return n + 1 + i
	return -1


func _press(sel: int) -> void:
	var n := _count_rows()
	if sel == n + 1:
		close()
	elif sel == n + 2:
		Opt.reset(Opt.PAGES[tab][0])
		_calm()
		if _keys_page():
			word = "Все клавиши снова обычные."
		_changed("")
	elif sel >= 1 and _keys_page():
		_calm()
		catch = Opt.ACTS[sel - 1][0]
	elif sel >= 1:
		if not _rows()[sel - 1][2].is_empty():
			_turn(_rows()[sel - 1], 1)


# ждём клавишу для дела: первая же нажатая и будет ею. Esc — передумал
func _catch_key(e: InputEvent) -> void:
	var k := 0
	if e is InputEventKey and e.pressed and not e.echo:
		k = e.keycode if e.keycode != KEY_NONE and e.keycode < 0x100 or e.keycode >= KEY_SPECIAL else DisplayServer.keyboard_get_keycode_from_physical(e.physical_keycode)
		if k >= 0x100 and k < KEY_SPECIAL:
			k = e.physical_keycode      # русская раскладка: берём клавишу по месту
	elif e is InputEventMouseButton and e.pressed:
		k = -e.button_index
	else:
		return
	if not clash.is_empty():      # уже спросили: занято, отдать?
		if k in [KEY_ENTER, KEY_KP_ENTER] or k == int(clash["key"]):
			_bind(catch, int(clash["key"]))
		elif k == KEY_ESCAPE or k < 0:
			_calm()
			word = "Осталось как было."
		return
	if k == KEY_ESCAPE:
		_calm()
		return
	var no := Opt.refuse(catch, k)
	if no != "":
		word = no + " Нажми другую."
		return
	var other := Opt.owner(k)
	if other != "" and other != catch:
		# обмен тоже должен быть возможен: удар нельзя отдать на клавишу мыши чужому делу
		if Opt.refuse(other, Opt.code(catch)) != "":
			word = "%s занята: %s. Сначала дай тому другую." % [Opt.key_name(k), Opt.words(other)]
			return
		clash = {"key": k, "other": other}
		word = "%s уже занята: %s. Ещё раз или Enter: поменять местами. Esc: оставить." % [Opt.key_name(k), Opt.words(other)]
		g._sfx("latch", null, -4.0)
		return
	_bind(catch, k)


func _bind(act: String, k: int) -> void:
	Opt.bind(act, k)
	_calm()
	word = "%s: %s" % [Opt.key_name(k), Opt.words(act)]
	_changed("")
	g._sfx("ui_ok", null, -6.0)
	g.prev_keys["@" + act] = true      # этим же нажатием дело не сделается


func _set_input(e: InputEvent) -> void:
	if catch != "":
		_catch_key(e)
		return
	var n := _count_rows()
	if e is InputEventMouseMotion:
		if drag != "" and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_slide(drag, e.position.x)
			return
		drag = ""
		var at := _under(e.position)
		if at > 0:
			row = at
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		drag = ""
		if not e.pressed:
			return
		var at := _under(e.position)
		if at <= -10:
			tab = -10 - at
			row = 0
			_calm()
		elif at > 0 and at <= n and _keys_page():
			row = at
			_press(at)
		elif at > 0 and at <= n:
			row = at
			var r: Array = _rows()[at - 1]
			if r[2].is_empty():
				if e.position.x > VALUE.position.x:
					drag = r[0]
					_slide(drag, e.position.x)
			else:
				_turn(r, -1 if absf(e.position.x - VALUE.position.x - 12) < 22 else 1)
		elif at > n:
			row = at
			_press(at)
	elif e is InputEventKey and e.pressed:
		var way := {KEY_LEFT: -1, KEY_A: -1, KEY_RIGHT: 1, KEY_D: 1}.get(e.keycode, 0) as int
		if e.echo and way == 0:
			return
		match e.keycode:
			KEY_ESCAPE:
				close()
			KEY_UP, KEY_W:
				row = n if row == n + 2 else posmod(row - 1, n + 2)
			KEY_DOWN, KEY_S:
				row = 0 if row >= n + 1 else row + 1
			KEY_TAB:
				_calm()
				tab = posmod(tab + (-1 if e.shift_pressed else 1), Opt.PAGES.size())
				row = 0
			KEY_ENTER, KEY_KP_ENTER, KEY_E:
				_press(row)
		if way != 0:
			if row == 0:
				if not e.echo:
					_calm()
					tab = posmod(tab + way, Opt.PAGES.size())
			elif row <= n and _keys_page():      # в соседний столбец
				var half := _half()
				row = clampi(row + way * half, 1, n) if (row + way * half >= 1 and row + way * half <= n) else row
			elif row <= n:
				if not e.echo or _rows()[row - 1][2].is_empty():
					_turn(_rows()[row - 1], way)
			else:
				row = n + 1 if row == n + 2 else n + 2


# страница клавиш: два столбца, в каждом половина дел
func _half() -> int:
	return ceili(Opt.ACTS.size() / 2.0)


func key_box(i: int) -> Rect2:
	var half := _half()
	return Rect2(82 + 560 * (i / half), 274 + 23.4 * (i % half), 552, 22)


func _draw_keys(c: CanvasItem, f: Font, offset: Vector2, alpha: float) -> void:
	for i in Opt.ACTS.size():
		var act: String = Opt.ACTS[i][0]
		var b := key_box(i)
		b.position += offset
		var on := row == i + 1
		var wait := catch == act
		if on:
			c.draw_rect(b, Color(0.22, 0.37, 0.39, 0.45 * alpha))
			c.draw_rect(Rect2(b.position, Vector2(3, b.size.y)), Color(SAND, alpha))
		var cap := Rect2(b.position + Vector2(10, 1), Vector2(KEY_W - 30.0, 20))
		var own: bool = Opt.v["keys"].has(act)
		c.draw_rect(cap, Color(Color("f0bd45") if wait else Color("0a1216"), alpha))
		c.draw_rect(cap, Color(SAND if on or own else Color("6d5a3c"), alpha), false, 1.0)
		var say := ("нажми…" if int(g.time * 3.0) % 2 == 0 or g.pause.open != "" else "") if wait else Opt.key_name(Opt.code(act))
		c.draw_string(f, cap.position + Vector2(0, 15), say, HORIZONTAL_ALIGNMENT_CENTER, cap.size.x, 15, Color(Color("20192c") if wait else (GLAZE if own else SAND), alpha))
		c.draw_string(f, b.position + Vector2(KEY_W, 16), Opt.words(act), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(IVORY if on else Color("d8cfbb"), alpha))


func draw_settings(c: CanvasItem, alpha: float, offset: Vector2) -> void:
	var f := ThemeDB.fallback_font
	g.title_screen._inscription(c, Vector2(82, 217) + offset, "НАСТРОЙКИ", 42, alpha)
	for i in Opt.PAGES.size():
		var at := _tab_box(i).position + Vector2(10, 27) + offset
		var on := i == tab
		_word(c, at, Opt.PAGES[i][1], TAB_SIZE, SAND if on else (MUTE if row != 0 else IVORY), alpha)
		if on:
			c.draw_line(at + Vector2(0, 8), at + Vector2(_tab_box(i).size.x - 20, 8), Color(GLAZE if row == 0 else SAND, alpha), 2.0)
	c.draw_set_transform(offset)
	Frame.panel(c, KEYS_BOX if _rows().is_empty() else BOX, alpha)
	c.draw_set_transform(Vector2.ZERO)
	var note := "← → или Tab — другой раздел"
	var rows := _rows()
	for i in rows.size():
		var r: Array = rows[i]
		var box := _row_box(i)
		box.position += offset
		var on := row == i + 1
		if on:
			note = r[4]
			c.draw_rect(box, Color(0.22, 0.37, 0.39, 0.45 * alpha))
			c.draw_rect(Rect2(box.position, Vector2(3, box.size.y)), Color(SAND, alpha))
		c.draw_string(f, box.position + Vector2(16, 25), r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(IVORY if on else Color("d8cfbb"), alpha))
		var ink := Color(SAND if on else IVORY, alpha)
		var x := VALUE.position.x + offset.x
		var y := box.position.y + 25
		if r[2].is_empty():
			var bar := _bar(i)
			bar.position += offset
			_slider(c, bar, float(Opt.v[r[0]]) / 100.0, on, alpha)
			c.draw_string(f, Vector2(x + 262, y), Opt.label(r), HORIZONTAL_ALIGNMENT_RIGHT, 48, 18, ink)
		else:
			c.draw_string(f, Vector2(x + 6, y), "‹", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(ink, ink.a * (1.0 if on else 0.4)))
			c.draw_string(f, Vector2(x + 30, y), Opt.label(r), HORIZONTAL_ALIGNMENT_CENTER, 260, 18, ink)
			c.draw_string(f, Vector2(x + 306, y), "›", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(ink, ink.a * (1.0 if on else 0.4)))
	if rows.is_empty():
		_draw_keys(c, f, offset, alpha)
		note = "Выбери дело, Enter или щелчок, потом нажми свою клавишу.   1–9 и колесо: оружие, Esc: пауза, стрелки тоже ходят."
		if catch != "" and word == "":
			note = "Нажми клавишу или кнопку мыши: %s.   Esc: оставить %s." % [Opt.words(catch), Opt.key_name(Opt.code(catch))]
		elif word != "":
			note = word
	c.draw_string(f, Vector2(92, BOX.end.y - 14) + offset, note, HORIZONTAL_ALIGNMENT_LEFT, 1100 if rows.is_empty() else 700, 15, Color(Color("ffb07a") if not clash.is_empty() or catch != "" and word != "" else MUTE, alpha))
	for i in 2:
		var on: bool = row == _count_rows() + 1 + i
		_word(c, FOOT_AT[i] + offset, FOOT[i], 24, SAND if on else (IVORY if i == 0 else MUTE), alpha)
		if on:
			c.draw_line(FOOT_AT[i] + offset + Vector2(0, 8), FOOT_AT[i] + offset + Vector2(_foot_box(i).size.x - 20, 8), Color(GLAZE, alpha), 1.5)
	if g != null and g.mode != "settings":
		c.draw_rect(Rect2(Vector2(76, 649) + offset, Vector2(404, 28)), Color(0.03, 0.05, 0.07, 0.94 * alpha))      # за подсказкой просвечивали «Свет» и «Шум»
	c.draw_string(f, Vector2(86, 668) + offset, "↑ ↓ строка   ·   Enter назначить   ·   Esc назад" if _keys_page() else "↑ ↓ строка   ·   ← → изменить   ·   Esc назад", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(MUTE, alpha))


func _slider(c: CanvasItem, r: Rect2, k: float, on: bool, alpha: float) -> void:
	c.draw_rect(r.grow(1.5), Color(Frame.COPPER.darkened(0.25), alpha))
	c.draw_rect(r, Color(Color("0a1216"), alpha))
	var col := Color("f0bd45") if on else Color("b98f45")
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y)), Color(col.darkened(0.18), alpha))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y * 0.45)), Color(col.lightened(0.2), alpha))
	Frame.star(c, Vector2(r.position.x + r.size.x * k, r.get_center().y), 9.0, Color(SAND, alpha), Color(GLAZE.darkened(0.35), alpha))


func _word(c: CanvasItem, at: Vector2, s: String, px: int, col: Color, alpha: float) -> void:
	c.draw_string(MOSAIC, at + Vector2(1, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0.04, 0.07, 0.13, 0.80 * alpha))
	c.draw_string(MOSAIC, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(col, alpha))


# ---------- вопрос ----------

# items: [[надпись, действие]]; Esc и первый выбор — всегда самое безопасное, оно стоит последним
func question(title: String, text: String, items: Array) -> void:
	ask = {"title": title, "text": text, "items": items, "sel": items.size() - 1}
	page = "ask"
	level = 0.0


func _ask_box() -> Rect2:
	var h: float = 128.0 + _ask_text().y + 46.0 * ask["items"].size()
	return Rect2(330, 360 - h * 0.5, 620, h)


func _ask_text() -> Vector2:
	return ThemeDB.fallback_font.get_multiline_string_size(ask["text"], HORIZONTAL_ALIGNMENT_LEFT, 556.0, 19)


func _ask_row(i: int) -> Rect2:
	var b := _ask_box()
	return Rect2(b.position.x + 22, b.end.y - 24 - 46 * (ask["items"].size() - i), b.size.x - 44, 42)


func _answer(i: int) -> void:
	var act: Callable = ask["items"][i][1]
	page = ""
	if act.is_valid():
		act.call()


func _ask_input(e: InputEvent) -> void:
	var n: int = ask["items"].size()
	if e is InputEventMouse:
		var at := -1
		for i in n:
			if _ask_row(i).has_point(e.position):
				at = i
		if at >= 0:
			ask["sel"] = at
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and level > 0.6:
				_answer(at)
	elif e is InputEventKey and e.pressed and ask.has("typed") and _type_address(e):
		pass
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				_answer(n - 1)
			KEY_UP, KEY_W, KEY_LEFT, KEY_A:
				ask["sel"] = posmod(int(ask["sel"]) - 1, n)
			KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D:
				ask["sel"] = posmod(int(ask["sel"]) + 1, n)
			KEY_ENTER, KEY_KP_ENTER, KEY_E:
				if level > 0.6:
					_answer(int(ask["sel"]))


# строка для адреса: только цифры и точки, Ctrl+V тоже
func _type_address(e: InputEventKey) -> bool:
	var add := ""
	if e.keycode == KEY_DELETE:
		ask["typed"] = ""
	if e.keycode == KEY_BACKSPACE:
		ask["typed"] = String(ask["typed"]).left(-1)
	elif e.keycode == KEY_V and e.is_command_or_control_pressed():
		add = DisplayServer.clipboard_get().strip_edges()
		if add.is_valid_ip_address() and not ":" in add:      # целый адрес встаёт вместо набранного
			ask["typed"] = ""
	else:
		add = String.chr(e.unicode) if e.unicode > 0 else ""
	var fits := ""
	for ch in add:
		if ch in "0123456789.," and String(ask["typed"]).length() + fits.length() < 15:
			fits += ch.replace(",", ".")
	ask["typed"] += fits
	ask["text"] = "%s\n\n%s_" % [ask["lead"], ask["typed"]]
	return fits != "" or e.keycode in [KEY_BACKSPACE, KEY_DELETE]


func draw_ask(c: CanvasItem) -> void:
	level = minf(1.0, level + g.get_process_delta_time() / FADE)
	var f := ThemeDB.fallback_font
	var b := _ask_box()
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.03, 0.05, 0.55 * level))
	c.draw_rect(b, Color(Frame.LACQUER, 0.75 * level))
	Frame.panel(c, b, level)
	_word(c, b.position + Vector2(32, 54), ask["title"], 34, SAND, level)
	c.draw_multiline_string(f, b.position + Vector2(32, 92), ask["text"], HORIZONTAL_ALIGNMENT_LEFT, 556.0, 19, -1, Color(IVORY, level))
	for i in ask["items"].size():
		var r := _ask_row(i)
		var on: bool = i == int(ask["sel"])
		if on:
			c.draw_rect(r, Color(0.22, 0.37, 0.39, 0.45 * level))
			c.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), Color(SAND, level))
		_word(c, r.position + Vector2(14, 30), ask["items"][i][0], 24, SAND if on else IVORY, level)


# ---------- ввод и рисование ----------

# true — событие досталось меню
func input(e: InputEvent) -> bool:
	if waiting:
		return true
	if page == "":
		return false
	if e is InputEventKey or e is InputEventMouseButton:
		ate = true
	if page == "set":
		_set_input(e)
	else:
		_ask_input(e)
	return true


func draw_wait(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.04, 0.06, 0.92))
	_word(c, Vector2(86, 372), "ГОТОВИМ ГОРОД", 40, SAND, 1.0)


# ---------- выход посреди дела ----------

# стража уже бежит за вором: выйти из игры — не способ уйти от неё
func hunted() -> bool:
	if g.mode != "play" or g.school.active or g.hero.dead or g.lvl.key == "deep":
		return false
	for e in g.enemies:
		if not e.dead and e.state == "chase" and not e.far and not e.gang and not g._is_civ(e) and not e.straw:
			return true
	return false


# что вор потеряет, если выйти сейчас; пусто — терять нечего
func losses() -> Array:
	var h = g.hero
	var out := []
	if g.mode != "play" or g.school.active or h.dead:
		return out
	var coins: int = h.coins + g.trophies
	if coins > 0:
		out.append(_count(coins, "монета", "монеты", "монет") + (" вместе с кошельком из дома" if h.purse0 > 0 else ""))
	var things: int = h.bag.size() + h.furn.size() + h.letters.size() + h.new_clothes.size() + (1 if h.key else 0)
	things += h.food_loot.size()
	if h.carry != null and g.GOODS[h.carry["id"]]["kind"] in ["armor", "rare"]:
		things += 1      # сумка и оружие уже посчитаны выше, второй раз не считаем
	# оружие и еда, которых не было дома
	var had := {}
	for it in g.stock_inv + ([g.stock_hand] if not g.stock_hand.is_empty() else []):
		had[it["id"]] = int(had.get(it["id"], 0)) + 1
	var arms := []
	for it in h.inv + ([h.weapon] if h.weapon != null else []):
		if int(had.get(it["id"], 0)) > 0:
			had[it["id"]] -= 1
		elif g.WEAPONS.has(it["id"]):
			arms.append(String(g.WEAPONS[it["id"]]["name"]).to_lower())
		else:
			things += 1
	for b in h.found:
		arms.append("«%s»" % g.BLADES[b]["name"])
	if things > 0:
		out.append(_count(things, "вещь", "вещи", "вещей") + " из добычи")
	out.append_array(arms)
	for a in h.pets:
		if not a.get("own", false):
			out.append(String(g.ANIMALS[a["kind"]]["name"]).to_lower())
	if g.runes.mark != null and g.runes.total() > g.runes.sum(g.runes.mark["bag"]) + g.runes.mark["body"].size() + g.runes.mark["arms"].values().reduce(func(a, b): return a + b.size(), 0):
		out.append("руны, что нашёл сегодня")
	return out


static func _count(n: int, one: String, few: String, many: String) -> String:
	var t := n % 100
	var w := many
	if t < 11 or t > 14:
		w = one if n % 10 == 1 else (few if n % 10 in [2, 3, 4] else many)
	return "%d %s" % [n, w]


# «В главное меню» и «Выйти из игры» из паузы. Если есть что терять, сначала спрашиваем
func leave(quit: bool) -> void:
	var go := (func(): quit_now()) if quit else (func(): g.pause.to_title())
	var verb := "ВЫЙТИ"
	if hunted():
		var d: Dictionary = g.DIFFS[g.difficulty]
		var days := int(d["jail"])
		question("ЗА ТОБОЙ ПОГОНЯ", "Выйдешь сейчас — считай, поймали: зиндан на %s, всё, что при тебе, отберут.%s\n\nОторвись от стражи, тогда выходи." % ["день" if days == 1 else g._days(days), " И пятую часть тайника растащат." if float(d["bank_loss"]) > 0.0 else ""], [["СДАТЬСЯ И " + verb, go], ["ОСТАТЬСЯ", Callable()]])
		return
	if g.mode == "play" and g.school.active:
		question("УРОК НЕ ОКОНЧЕН", "Уроки Ходжи Салима начнутся сначала.", [[verb, go], ["ОСТАТЬСЯ", Callable()]])
		return
	var lost := losses()
	if lost.is_empty():
		go.call()
		return
	question("ВЫЛАЗКА ОБОРВЁТСЯ", "Пропадёт: %s.\n\nСохранится только то, что донёс до дома." % ", ".join(lost), [[verb, go], ["ОСТАТЬСЯ", Callable()]])


# последствия выхода: погоня кончается зинданом, а пойманному не сбежать с экрана ареста
func settle() -> void:
	g.Tale.quit(g)
	if g.mode == "play" and hunted():
		g._arrest("Ты бросил дело посреди погони, и стража тебя взяла.")
	elif g.mode == "play" and not g.school.active and (g.ever_chase or int(g.stat.get("caught", 0)) > 0):
		g.heat += 1
	if g.mode in ["dead", "win"]:
		g.booting = true          # сцену сюжета покажем после «Продолжить»
		g._enter_lair()
		g.booting = false


# передумал начинать заново: у прежней игры остаётся её сложность
func unpick() -> void:
	if kept != "":
		g.difficulty = kept
		kept = ""


func quit_now(force := false) -> void:
	unpick()
	if not force:
		settle()
	# с заставки писать нечего: всё уже записано, а простоявшая копия затёрла бы свежую игру
	if g.hero_name.strip_edges() != "" and not g.mode in ["title", "name", "diff", "settings"]:
		g.school.quit(g)
		g._pets_home()
		g._save()
	elif g.mode == "title" and g.hero_name.strip_edges() != "" and (g.save_bad or not g.save_broken and not g.tutor.tips.away.is_empty()):
		g._save()      # та запись не удалась или вернулся из гостей: выученное там тоже его
	if g.save_bad and not force:
		question("ИГРА НЕ ЗАПИСАЛАСЬ", "Проверь место на диске. Прежнее сохранение цело, но то, что было после него, пропадёт.", [["ВЫЙТИ БЕЗ ЗАПИСИ", quit_now.bind(true)], ["ОСТАТЬСЯ", Callable()]])
		return
	Opt.write()
	g.net.close()
	g.get_tree().quit()


# крестик окна и Alt+F4: первый раз спрашиваем, если есть что терять, второй раз выходим
func window_close() -> void:
	if waiting:
		return
	if g.mode != "play" or page == "ask":
		quit_now(page == "ask" and g.save_bad)
		return
	page = ""
	leave(true)
	if page == "ask":
		g.pause.open = "pause"


# ---------- новая игра поверх старой ----------

func _copy_path() -> String:
	return g.save_path.trim_suffix(".json") + "_old.json"


# «Тимур, день 3, 120 монет в тайнике»; пусто — читать нечего
static func about(nm: String, day: int, bank: int) -> String:
	return "%s, день %d, %s в тайнике" % [nm, day, _count(bank, "монета", "монеты", "монет")]


func copy_about() -> String:
	if not FileAccess.file_exists(_copy_path()):
		return ""
	var d = JSON.parse_string(FileAccess.get_file_as_string(_copy_path()))
	if not d is Dictionary or String(d.get("name", "")).strip_edges() == "":
		return ""
	return about(String(d["name"]), int(d.get("day_n", 1)), int(d.get("bank", 0)))


func new_game(start: Callable) -> void:
	var old := copy_about()
	var text := "Сейчас у тебя: %s.\n\nЭта игра уйдёт в копию, вернуть её можно здесь же." % about(g.hero_name, g.day_n, g.bank)
	var items := [["НАЧАТЬ ЗАНОВО", start]]
	if old != "":
		text += " Копия одна, прежняя сотрётся: %s." % old
		items.append(["ВЕРНУТЬ КОПИЮ", swap])
	items.append(["ОСТАВИТЬ КАК ЕСТЬ", Callable()])
	question("НОВАЯ ИГРА", text, items)


# основной файл не читается: сначала предлагаем копию, а не новую игру
func broken_save(start: Callable) -> void:
	if g.hero_name.strip_edges() != "":
		question("СОХРАНЕНИЕ ПОВРЕЖДЕНО", "Прочиталась только часть, остальное пропадёт. Сам файл отложен в save_bad.json. Есть целая копия: %s." % copy_about(), [["ВЕРНУТЬ КОПИЮ", restore_copy], ["ИГРАТЬ С ТЕМ, ЧТО ЕСТЬ", start], ["НАЗАД", Callable()]])
		return
	question("СОХРАНЕНИЕ НЕ ЧИТАЕТСЯ", "Оно отложено в save_bad.json. Есть копия: %s." % copy_about(), [["ВЕРНУТЬ КОПИЮ", restore_copy], ["НАЧАТЬ ЗАНОВО", start], ["НАЗАД", Callable()]])


# новую игру начали и не успели: прежняя цела, но лежит в копии
func lone_copy(start: Callable) -> void:
	question("ЕСТЬ ПРЕЖНЯЯ ИГРА", "Новая игра так и не началась. Прежняя цела: %s." % copy_about(), [["ВЕРНУТЬ ПРЕЖНЮЮ", restore_copy], ["НАЧАТЬ НОВУЮ", start], ["НАЗАД", Callable()]])


func restore_copy() -> void:
	g.tutor.tips.away = {}      # выученное в гостях было у другого вора
	DirAccess.copy_absolute(_copy_path(), g.save_path)
	g._restart({})


# сохранение и копия меняются местами: ничего не пропадает
func swap() -> void:
	g._save()
	g.tutor.tips.away = {}
	var t: String = g.save_path + ".swap"
	DirAccess.rename_absolute(g.save_path, t)
	DirAccess.rename_absolute(_copy_path(), g.save_path)
	DirAccess.rename_absolute(t, _copy_path())
	g._restart({})


# имя и сложность выбраны: только теперь старая игра уходит в копию
func begin(nm: String, diff: int) -> void:
	unpick()
	g._save()
	DirAccess.rename_absolute(g.save_path, _copy_path())
	g._restart({"name": nm, "diff": diff})
