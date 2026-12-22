extends RefCounted
# Инвентарь (Tab) и пауза (Esc). Пока открыто, игра стоит.
# Украденное оружие и еда лежат в hero.inv; донёс до логова — остаётся с вором.

const Pix = preload("res://pix.gd")
const TitleArt = preload("res://title_screen.gd")
const PAUSE_ROWS := [Vector2(86, 382), Vector2(86, 437)]
const PAUSE_LABELS := ["ИГРАТЬ", "ВЫЙТИ ИЗ ИГРЫ"]
const PAUSE_SIZE := 31
const PAUSE_FADE := 0.26
const CAP := 10          # столько вещей помещается
const COLS := 6
const INV_CELLS := 24
const INV_WEAPON_BOX := Rect2(265,460,158,66)
const SAND = Color("eabf86")
const IVORY = Color("fff0d4")
const MUTED = Color("a4b8b8")
const GLAZE = Color("8ed3c7")
const COPPER = Color("8a6b55")
const STROKE = Color("385758")
const PANEL = Color("101b20")
const INSET = Color("0d171d")
const SLOT = Color("192b31")
const PANEL_BOX = Rect2(160,88,960,546)
const GLYPHS = [
	[Vector2(-13,6), Vector2(-13,-3), Vector2(-8,-10), Vector2(8,-10), Vector2(13,-3), Vector2(13,6), Vector2(-13,6), Vector2(-13,1), Vector2(13,1)],
	[Vector2(-5,-10), Vector2(-11,-9), Vector2(-15,-4), Vector2(-10,1), Vector2(-8,-1), Vector2(-8,12), Vector2(8,12), Vector2(8,-1), Vector2(10,1), Vector2(15,-4), Vector2(11,-9), Vector2(5,-10), Vector2(0,-6), Vector2(-5,-10)],
	[Vector2(-10,-11), Vector2(10,-11), Vector2(10,12), Vector2(2,12), Vector2(0,0), Vector2(-2,12), Vector2(-10,12), Vector2(-10,-11), Vector2(-10,-7), Vector2(10,-7)],
	[Vector2(-13,-10), Vector2(-5,-10), Vector2(-5,5), Vector2(-2,6), Vector2(-2,11), Vector2(-13,11), Vector2(-13,-10), Vector2(2,-10), Vector2(10,-10), Vector2(10,5), Vector2(13,6), Vector2(13,11), Vector2(2,11), Vector2(2,-10)]
]

var open := ""           # "" | "inv" | "pause" | "map"
# места на карте: id, название, где стоит, что нужно чтобы открылось
const PLACES := [
	["bazaar", "Базар", Vector2(560, 400), ""],
	["registan", "Регистан", Vector2(760, 320), "через Базар"],
	["mahalla", "Махалля", Vector2(330, 470), ""],
	["shahizinda", "Шахи-Зинда", Vector2(900, 190), "узнай тайну медальона"],
	["palace", "Дворец эмира", Vector2(640, 170), "нужны ключи от гарема"],
]
var sel := 0
var _click := false
var _pause_level := 0.0
var _pause_mouse := Vector2.INF
var _inventory_page := 0
var _inventory_wheel := 0
var _suppress_attack := false
var _trade_visible := false
var _returning_to_title := false
const MAP_REVEAL := 0.26
const MAP_FOCUS := 0.17
var _map_reveal := 0.0
var _map_focus := PackedFloat32Array()
var _map_caption := 1.0
var _map_mouse := Vector2.INF
var _map_prev_down := false
var _map_next_down := false


func toggle(name: String) -> void:
	if name == "inv":
		_inventory_page = 0
		_inventory_wheel = 0
	open = "" if open == name else name
	sel = 0


# всё, что можно взять в руку или съесть
func entries(g) -> Array:
	var h = g.hero
	var out := [{"k": "kit", "spr": g.WEAPONS[g.KITS[g.kit]["wid"]]["spr"], "name": g.KITS[g.kit]["name"], "on": (h.weapon == null or h.holster) and h.blade_on == ""}]
	if h.weapon != null:
		out.append({"k": "hand", "spr": g.WEAPONS[h.weapon["id"]]["spr"], "name": g.WEAPONS[h.weapon["id"]]["name"], "on": not h.holster and h.blade_on == "", "dur": h.weapon["dur"]})
	for b in h.blades:
		out.append({"k": "blade", "id": b, "spr": g.WEAPONS[b]["spr"], "name": g.BLADES[b]["name"], "on": h.blade_on == b})
	for i in h.inv.size():
		var it: Dictionary = h.inv[i]
		if it["k"] == "weapon":
			out.append({"k": "weapon", "i": i, "spr": g.WEAPONS[it["id"]]["spr"], "name": g.WEAPONS[it["id"]]["name"], "on": false, "dur": it["dur"]})
		else:
			out.append({"k": "food", "i": i, "good": it["id"], "name": g.GOODS[it["id"]]["name"], "on": false})
	for i in h.bag.size():
		var loot: Dictionary = h.bag[i]
		var gid: String = loot["id"]
		out.append({"k": "loot", "i": i, "good": gid, "name": g.GOODS[gid]["name"], "from": str(loot.get("from", "")), "on": false})
	return out


func use(g, e: Dictionary) -> void:
	var h = g.hero
	match e["k"]:
		"kit":
			h.holster = true
			h.blade_on = ""
		"hand":
			h.holster = false
			h.blade_on = ""
		"blade":
			if g._blade_known(e["id"]):
				h.blade_on = e["id"]
				h.holster = true
			else:
				g._say("Надпись ещё не прочитана.", 2.0)
		"weapon":
			var it: Dictionary = h.inv[e["i"]]
			var old = h.weapon
			h.inv.remove_at(e["i"])
			h.weapon = it.duplicate(true)
			h.weapon.erase("k")
			h.holster = false
			h.blade_on = ""
			if old != null:
				store_weapon(g, old)
		"food":
			var f: Dictionary = h.inv[e["i"]]
			h.inv.remove_at(e["i"])
			g._eat(f["id"], bool(f.get("bad", false)))


func _drop_selected(g, entry: Dictionary) -> bool:
	var bucket: Array
	match entry["k"]:
		"food", "weapon":
			bucket = g.hero.inv
		"loot":
			bucket = g.hero.bag
		_:
			# В руках, стартовое снаряжение и сюжетные клинки не из сумки.
			return false
	var index: int = entry["i"]
	if index < 0 or index >= bucket.size():
		return false
	var item: Dictionary = bucket[index]
	if not g._put_bag_item_on_ground(entry["k"], item):
		return false
	bucket.remove_at(index)
	return true


func store_weapon(g, w: Dictionary) -> bool:
	if g.hero.inv.size() >= CAP:
		return false
	var item := w.duplicate(true)
	item["k"] = "weapon"
	item["src"] = w.get("src", "")
	g.hero.inv.append(item)
	return true


func store_food(g, id: String, bad: bool) -> bool:
	if g.hero.inv.size() >= CAP:
		return false
	g.hero.inv.append({"k": "food", "id": id, "bad": bad})
	return true


func _inventory_slot(i: int) -> Rect2:
	return Rect2(536+(i%COLS)*91,224+(i/COLS)*76,78,66)


# Индексы остаются индексами entries/use. Надетое оружие вынесено из сетки,
# а лишняя добыча не отбрасывается: страницы листаются колёсиком.
func _inventory_layout(list: Array) -> Dictionary:
	var weapon := 0
	for i in list.size():
		if list[i]["on"]:
			weapon = i
			break
	var grid: Array[int] = []
	for i in list.size():
		if i != weapon:
			grid.append(i)
	var page_max: int = maxi(0, grid.size() - 1) / INV_CELLS
	var page := clampi(_inventory_page, 0, page_max)
	return {"weapon": weapon, "grid": grid, "offset": page * INV_CELLS, "page": page, "page_max": page_max}


func scroll_inventory(direction: int, mouse: Vector2) -> void:
	if open == "inv" and PANEL_BOX.has_point(mouse):
		_inventory_wheel += direction


func _hovered_inventory(layout: Dictionary, mouse: Vector2) -> int:
	if INV_WEAPON_BOX.has_point(mouse):
		return layout["weapon"]
	var grid: Array = layout["grid"]
	var offset: int = layout["offset"]
	for i in INV_CELLS:
		if _inventory_slot(i).has_point(mouse):
			return grid[i+offset] if i+offset < grid.size() else -1
	return -1



func is_game_paused() -> bool:
	return open == "pause" or _pause_level > 0.0 or _returning_to_title


func _pause_alpha() -> float:
	return smoothstep(0.0, 1.0, _pause_level)


func _pause_offset(alpha: float) -> Vector2:
	return Vector2(0, 8.0 * (1.0 - alpha))


func _pause_row_at(pointer: Vector2, alpha: float) -> int:
	for i in PAUSE_ROWS.size():
		var at: Vector2 = PAUSE_ROWS[i] + _pause_offset(alpha)
		var width := TitleArt.MOSAIC.get_string_size(PAUSE_LABELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, PAUSE_SIZE).x
		if Rect2(at - Vector2(10, 32), Vector2(width + 24, 46)).has_point(pointer):
			return i
	return -1


func _pause_frame(g, dt: float, click: bool, accept_action: bool) -> bool:
	var shown := open == "pause"
	_pause_level = move_toward(_pause_level, 1.0 if shown else 0.0, dt / PAUSE_FADE)
	var pointer: Vector2 = g.get_viewport().get_mouse_position()
	var moved := pointer != _pause_mouse
	_pause_mouse = pointer
	var up: bool = g._jp(KEY_W)
	up = g._jp(KEY_UP) or up
	var down: bool = g._jp(KEY_S)
	down = g._jp(KEY_DOWN) or down
	var confirm: bool = g._jp(KEY_ENTER) or g.inp.get("interact", false)
	# Held pause-menu input must not restart, mute, or strike once the game resumes.
	g._jp(KEY_R)
	if _click:
		_suppress_attack = true
		g.inp["attack"] = false
	if _returning_to_title:
		if _pause_level <= 0.0:
			_returning_to_title = false
			g._return_to_title_from_pause()
		return true
	if not shown or not accept_action:
		return true
	if up:
		sel = posmod(sel - 1, PAUSE_ROWS.size())
	if down:
		sel = posmod(sel + 1, PAUSE_ROWS.size())
	var alpha := _pause_alpha()
	if alpha < 0.9:
		return true
	if moved or click:
		var hovered := _pause_row_at(pointer, alpha)
		if hovered >= 0:
			sel = hovered
			confirm = confirm or click
	if confirm:
		if sel == 0:
			open = ""
		else:
			open = ""
			_returning_to_title = true
	return true


func _consume_modal_input(g, lmb: bool) -> void:
	# Та же мышь и те же кнопки не должны повторить действие уже в мире.
	_suppress_attack = _suppress_attack or lmb
	for action in ["attack", "throw", "interact", "switch", "left_click", "map"]:
		g.inp[action] = false
	g._jp(KEY_ENTER)


func _close_inventory(g, lmb: bool) -> void:
	open = ""
	_consume_modal_input(g, lmb)


# true — игра стоит
func update(g, dt: float) -> bool:
	var h = g.hero
	var lmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var click := lmb and not _click
	_click = lmb
	var trading: bool = g.mode == "play" and (h.trade != null or h.sell != null)
	# Торговец может закрыть окно сам. Не превращаем кнопку, уже удержанную
	# над вкладкой, в удар после такого закрытия. Новый клик остаётся обычным.
	if _trade_visible and not trading and lmb and not click:
		_suppress_attack = true
	_trade_visible = trading
	if _suppress_attack:
		if lmb:
			g.inp["attack"] = false
			g.inp["left_click"] = false
		else:
			_suppress_attack = false
	if g.inspect != null:
		# Вопрос стражника — модальное окно: ни Esc, ни Tab не открывают другие меню.
		g._jp(KEY_ESCAPE)
		return false
	if g.mode in ["title", "settings"]:
		g._jp(KEY_ESCAPE)
		open = ""
		_pause_level = 0.0
		return false
	if g.mode in ["name", "diff"] or g.scene != null:
		if g.scene != null:
			g._jp(KEY_ESCAPE)  # Hold through closing must not open pause.
		open = ""
		_pause_level = 0.0
		return false
	if _returning_to_title:
		g._jp(KEY_ESCAPE)
		return _pause_frame(g, dt, false, false)
	if g._jp(KEY_ESCAPE):
		var was_paused := is_game_paused()
		if open == "inv":
			_close_inventory(g, lmb)
		elif open == "map":
			open = ""
			_suppress_attack = _suppress_attack or lmb
			# Закрытие карты поглощает этот кадр: E не запускает дело, M не открывает её заново.
			return true
		elif open != "":
			open = ""
		elif trading:
			g._cancel_action("")
			_trade_visible = false
			_consume_modal_input(g, lmb)
			return true
		elif g.mode == "play" and h.pick != null:
			g._cancel_action("")
		else:
			toggle("pause")
		if was_paused or is_game_paused():
			return _pause_frame(g, dt, false, false)
		return open != ""
	# E и Tab уже прочитаны в _poll_input — берём оттуда
	var tab: bool = g.inp.get("tab", false) and (g.mode != "play" or h.trade == null) and open != "map"
	if tab:
		if open == "inv":
			_close_inventory(g, lmb)
			return false
		toggle("inv")
		_pause_level = 0.0
		g._jp(KEY_ENTER)
		return true
	if is_game_paused():
		return _pause_frame(g, dt, click, true)
	if open == "":
		return false
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
	if open == "map":
		# Нажатие M внутри карты не выдаётся лестнице даже в кадре подтверждения.
		g.inp["map"] = false
		var previous := sel
		_update_map(g, mouse, click)
		if open == "map":
			_tick_map_motion(dt, previous)
		return open != ""
	var list := entries(g)
	var layout := _inventory_layout(list)
	var enter: bool = g._jp(KEY_ENTER)
	var drop: bool = g.inp.get("switch", false)
	var use_item: bool = g.inp.get("interact", false) or enter
	# При одновременном вводе само действие относится к уже показанной странице.
	_inventory_page = layout["page"]
	if _inventory_wheel != 0 and not (drop or use_item or click):
		_inventory_page = clampi(_inventory_page + _inventory_wheel, 0, layout["page_max"])
		layout = _inventory_layout(list)
	_inventory_wheel = 0
	var hover := _hovered_inventory(layout, mouse)
	sel = hover
	if hover < 0:
		return true
	if click and Input.is_key_pressed(KEY_SHIFT):
		# Быстро надеть только снаряжение; еда и добыча не попадают в обычное действие.
		if list[hover]["k"] in ["kit", "hand", "blade", "weapon"]:
			use(g, list[hover])
		return true
	if drop:
		_drop_selected(g, list[hover])
		return true
	if use_item or click:
		use(g, list[hover])
	return true


func open_map(g) -> void:
	open = "map"
	sel = 0
	for i in PLACES.size():
		if PLACES[i][0] == g.dest:
			sel = i
	_map_reveal = 0.0
	_map_focus.resize(PLACES.size())
	_map_focus.fill(0.0)
	_map_focus[sel] = 1.0
	_map_caption = 1.0
	_map_mouse = g.get_viewport().get_mouse_position()
	# Отличаем уже зажатые кнопки от первого нового нажатия после открытия.
	_click = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_map_prev_down = _map_prev_pressed()
	_map_next_down = _map_next_pressed()


func _tick_map_motion(dt: float, previous: int) -> void:
	_map_reveal = minf(_map_reveal + dt / MAP_REVEAL, 1.0)
	if previous != sel:
		_map_caption = 0.0
	_map_caption = minf(_map_caption + dt / MAP_FOCUS, 1.0)
	for i in PLACES.size():
		_map_focus[i] = move_toward(_map_focus[i], 1.0 if i == sel else 0.0, dt / MAP_FOCUS)


func _map_prev_pressed() -> bool:
	return Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_W)


func _map_next_pressed() -> bool:
	return Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_S)


func _update_map(g, mouse: Vector2, click: bool) -> void:
	var enter: bool = g._jp(KEY_ENTER)
	var go: bool = g.inp.get("interact", false) or enter
	var prev_pressed := _map_prev_pressed()
	var next_pressed := _map_next_pressed()
	# Каждая группа отвечает за одно направление. Одновременные противоположные
	# группы нейтральны, отпускание или добавление второй клавиши шага не создаёт.
	if prev_pressed and not next_pressed and not _map_prev_down:
		sel = posmod(sel - 1, PLACES.size())
	elif next_pressed and not prev_pressed and not _map_next_down:
		sel = posmod(sel + 1, PLACES.size())
	_map_prev_down = prev_pressed
	_map_next_down = next_pressed
	# Неподвижный курсор не перебивает клавиатуру. Анимация не меняет старые зоны.
	if mouse != _map_mouse or click:
		for i in PLACES.size():
			if mouse.distance_to(PLACES[i][2]) < 60.0:
				sel = i
				if click:
					go = true
				break
		_map_mouse = mouse
	if go and PLACES[sel][0] in g._dests():
		g.dest = PLACES[sel][0]
		g._save()
		g._sfx("click", null, -8.0)
		open = ""


func _draw_map(g, c) -> void:
	var font := ThemeDB.fallback_font
	var paper := Rect2(216, 116, 848, 473)
	var ink := Color("3b3028")
	var edge := Color("a88857")
	var quilt := Color("8ba69a")
	_inv_bevel(c, Rect2(195,60,890,574), 17, Color("101b20"), COPPER)
	_inv_bevel(c, Rect2(202,67,876,560), 13, Color.TRANSPARENT, Color("385758"))
	_inv_bevel(c, paper.grow(3), 9, Color("785b42"), edge)
	_inv_bevel(c, paper, 7, Color("d7b783"), Color("d9c292"))
	# Тёплая неоднородная бумага, вычерченная от руки рамка и бордюр из глазури.
	c.draw_polygon(
		PackedVector2Array([paper.position + Vector2(8,3), Vector2(paper.end.x-8,paper.position.y+3), paper.end-Vector2(8,3), Vector2(paper.position.x+8,paper.end.y-3)]),
		PackedColorArray([Color("ebcc95"), Color("dec08a"), Color("bd955e"), Color("d5ad76")]))
	for k in range(830):
		var x := 227+posmod(k*137+31,824)
		var y := 126+posmod(k*k*29+k*43+13,454)
		var tone := Color(0.47,0.31,0.19,0.13) if k%3==0 else Color(1.0,0.96,0.78,0.14)
		c.draw_rect(Rect2(x,y,1 if k%2==0 else 2,1),tone)
	c.draw_rect(paper.grow(-9), Color("9e7b54"), false, 1)
	for x in [237.0,1043.0]:
		var dr := 1.0 if x<640.0 else -1.0
		for y in [137.0,568.0]:
			var dv := 1.0 if y<300.0 else -1.0
			c.draw_polyline(PackedVector2Array([Vector2(x+dr*31,y),Vector2(x,y),Vector2(x,y+dv*29)]), Color("7c7858"),2)
			_inv_diamond(c, Vector2(x,y),5,Color("3b6b65"))
			_inv_diamond(c, Vector2(x+dr*10,y+dv*10),3,Color("a26040"))
	for x in [219.0,1061.0]:
		_inv_diamond(c, Vector2(x,89),4,SAND)
	c.draw_line(Vector2(230,89),Vector2(434,89),Color("385758"))
	c.draw_line(Vector2(846,89),Vector2(1050,89),Color("385758"))
	_map_heading(c, "САМАРКАНД", 105)
	# Только маршруты исходной схемы; штрихи построек не означают новые переходы.
	var home := Vector2(420,290)
	var routes := [[home,Vector2(488,336),PLACES[0][2]],
		[home,Vector2(374,385),PLACES[2][2]], [PLACES[0][2],Vector2(664,369),PLACES[1][2]],
		[PLACES[1][2],Vector2(811,251),PLACES[3][2]], [PLACES[1][2],Vector2(710,244),PLACES[4][2]]]
	for route in routes:
		for k in range(2):
			c.draw_line(route[k], route[k+1], Color(0.97,0.88,0.61,0.68), 7.0)
			c.draw_dashed_line(route[k], route[k+1], Color("816340"), 2.0, 7.0)
	for cluster in [[Vector2(278,214),Color("8ca27b")],[Vector2(335,249),Color("a98458")],
			[Vector2(465,195),Color("aa8760")],[Vector2(694,481),Color("a98458")],
			[Vector2(935,402),Color("aa8760")],[Vector2(976,318),Color("8ca27b")],
			[Vector2(877,501),Color("a98458")],[Vector2(513,514),Color("8ca27b")]]:
		_map_neighbourhood(c,cluster[0],cluster[1])
	_map_compass(c,Vector2(971,474))
	_map_building(c,home,5,Color("7d573a"),Color("c7844b"),Color("eed09a"))
	c.draw_string(font, home+Vector2(-56,35),"дом",HORIZONTAL_ALIGNMENT_CENTER,112,15,ink)
	var dl: Array = g._dests()
	for i in PLACES.size():
		var id: String = PLACES[i][0]
		var at: Vector2 = PLACES[i][2]
		var can: bool = id in dl
		var via_bazaar: bool = id == "registan"
		var accent := Color("426e67") if can else (Color("a77639") if via_bazaar else Color("756861"))
		var current: bool = id == g.dest
		var focus := smoothstep(0.0, 1.0, _map_focus[i])
		c.draw_circle(at+Vector2(0,3),34,Color(0.31,0.19,0.14,0.22))
		c.draw_circle(at,33,accent)
		c.draw_circle(at,29,Color("eed4a4").lerp(accent,0.23))
		c.draw_arc(at,29,0,TAU,48,Color("805e44"),1)
		if current:
			c.draw_arc(at,36,0,TAU,56,Color("fff1bf"),3)
		if focus > 0.0:
			var radius := lerpf(39.0, 42.0, focus)
			var ring := Color(Color("315d56"), focus)
			c.draw_arc(at,radius,0,TAU,64,ring,2)
			for angle in [0.0,PI*0.5,PI,PI*1.5]:
				_inv_diamond(c, at+Vector2.from_angle(angle)*radius,3,ring)
		_map_building(c,at,i,accent,Color("c08444") if can else accent.lightened(0.2),Color("f7dfb0"))
		if not can and not via_bazaar:
			_map_lock(c,at+Vector2(24,-23))
		var label: String=PLACES[i][1]
		var width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		_inv_bevel(c,Rect2(at.x-width*0.5-9,at.y+44,width+18,24),4,Color("eed2a0"),Color("b18b5d").lerp(accent, focus))
		c.draw_string(font,at+Vector2(-86,62),label,HORIZONTAL_ALIGNMENT_CENTER,172,18,ink)
	var selected: Array = PLACES[sel]
	var line := "E  идти сюда" if selected[0] in dl else ("туда ведёт дорога через Базар" if selected[0]=="registan" else "Закрыто: "+String(selected[3]))
	_inv_diamond(c,Vector2(322,610),3,quilt)
	_inv_diamond(c,Vector2(958,610),3,quilt)
	c.draw_line(Vector2(332,610),Vector2(417,610),STROKE)
	c.draw_line(Vector2(863,610),Vector2(948,610),STROKE)
	var caption := smoothstep(0.0, 1.0, _map_caption)
	_center(c,line,617.0+roundf(3.0*(1.0-caption)),18,Color(IVORY, lerpf(0.63, 1.0, caption)))


func _map_heading(c, title: String, y: float) -> void:
	var f := TitleArt.MOSAIC
	var w := f.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,35).x
	var at := Vector2(640-w*0.5,y)
	c.draw_string(f,at,title,HORIZONTAL_ALIGNMENT_LEFT,-1,35,IVORY)
	c.draw_string(TitleArt.TILE_INLAY,at,title,HORIZONTAL_ALIGNMENT_LEFT,-1,35,Color("54998f"))


func _map_neighbourhood(c, at: Vector2, hue: Color) -> void:
	for i in range(8):
		var x := float((i%3)*16 + (i*3)%11)
		var y := float((i/3)*14 + (i*7)%7)
		var r := Rect2(at+Vector2(x-23,y-13),Vector2(7+i%3,6+i%4))
		if i%3==0:
			c.draw_circle(r.get_center(),4,Color(hue,0.38))
		else:
			c.draw_rect(r,Color(hue,0.38))
			c.draw_line(r.position+Vector2(1,1),Vector2(r.end.x,r.position.y+1),Color(1.0,0.9,0.69,0.61))


func _map_compass(c, at: Vector2) -> void:
	c.draw_arc(at,25,0,TAU,40,Color("927d57"),1)
	c.draw_arc(at,19,0,TAU,40,Color(0.50,0.37,0.23,0.38),1)
	for i in 4:
		var d := Vector2.from_angle(i*PI*0.5-PI*0.5)
		var t := d.orthogonal()
		var end := at+d*(34 if i==0 else 26)
		c.draw_colored_polygon(PackedVector2Array([at,end,at+t*6]),Color("567771"))
		c.draw_colored_polygon(PackedVector2Array([at-t*6,end,at]),Color("b68956"))
	c.draw_circle(at,3,Color("7a6148"))


func _map_arch(c, at: Vector2, s: float, base: Color, fill: Color) -> void:
	var a := PackedVector2Array([at+Vector2(-s,8),at+Vector2(-s,-5),at+Vector2(-s*0.62,-10),at+Vector2(0,-14),at+Vector2(s*0.62,-10),at+Vector2(s,-5),at+Vector2(s,8)])
	c.draw_colored_polygon(a,base)
	c.draw_rect(Rect2(at+Vector2(-s*0.39,-1),Vector2(s*0.78,9)),fill)


func _map_building(c, at: Vector2, kind: int, base: Color, warm: Color, pale: Color) -> void:
	var q := Color("634835")
	c.draw_line(at+Vector2(-24,17),at+Vector2(24,17),q,2)
	match kind:
		0: # базар: навес с полосами и прилавок
			c.draw_rect(Rect2(at+Vector2(-16,-1),Vector2(32,16)),base)
			c.draw_rect(Rect2(at+Vector2(-12,4),Vector2(24,6)),pale)
			for k in 5:
				var x := -20.0+k*8.0
				c.draw_colored_polygon(PackedVector2Array([at+Vector2(x+3,-14),at+Vector2(x+10,-14),at+Vector2(x+8,-2),at+Vector2(x,-2)]),warm if k%2==0 else pale)
			c.draw_line(at+Vector2(-20,-2),at+Vector2(20,-2),q,1)
		1: # Регистан: три пештака
			for dx in [-15,15]:
				_map_arch(c,at+Vector2(dx,6),7,base,pale)
			c.draw_rect(Rect2(at+Vector2(-8,-15),Vector2(16,30)),base)
			_map_arch(c,at+Vector2(0,6),6,pale,base.darkened(0.38))
			c.draw_rect(Rect2(at+Vector2(-9,-16),Vector2(18,3)),warm)
		2: # Махалля: два разных жилых дома и зелень
			for j in 2:
				var dx := -19.0+j*19.0
				var sy := -1.0+j*5.0
				c.draw_rect(Rect2(at+Vector2(dx,sy),Vector2(17,15-j*4)),pale)
				c.draw_colored_polygon(PackedVector2Array([at+Vector2(dx-2,sy),at+Vector2(dx+6,sy-10),at+Vector2(dx+19,sy)]),warm)
				c.draw_rect(Rect2(at+Vector2(dx+5,sy+5),Vector2(5,7)),base)
			c.draw_circle(at+Vector2(17,-6),5,base)
			c.draw_line(at+Vector2(17,-3),at+Vector2(17,13),q,2)
		3: # Шахи-Зинда: купола над арками
			for j in 2:
				var dx := -10.0+j*19.0
				var sy := float(j*4)
				c.draw_circle(at+Vector2(dx,-7+sy),8-j,base)
				c.draw_rect(Rect2(at+Vector2(dx-8,-6+sy),Vector2(16,21-sy)),warm)
				_map_arch(c,at+Vector2(dx,7),6,base,pale)
		4: # дворец: башни и высокий портал
			for dx in [-16,16]:
				c.draw_rect(Rect2(at+Vector2(dx-5,-10),Vector2(10,25)),base)
				c.draw_rect(Rect2(at+Vector2(dx-5,-13),Vector2(10,4)),warm)
			c.draw_rect(Rect2(at+Vector2(-12,-5),Vector2(24,20)),pale)
			_map_arch(c,at+Vector2(0,7),8,base,q)
		_: # логово, обозначенное домом без нового направления
			c.draw_rect(Rect2(at+Vector2(-15,-4),Vector2(30,20)),pale)
			c.draw_colored_polygon(PackedVector2Array([at+Vector2(-21,-4),at+Vector2(0,-19),at+Vector2(21,-4)]),warm)
			c.draw_rect(Rect2(at+Vector2(-4,4),Vector2(8,12)),base)
			c.draw_line(at+Vector2(-19,-4),at+Vector2(19,-4),q,1)


func _map_lock(c, at: Vector2) -> void:
	c.draw_circle(at,11,Color("544946"))
	c.draw_arc(at+Vector2(0,-1),4.0,PI,TAU,12,Color("ffe0a2"),2)
	c.draw_rect(Rect2(at+Vector2(-5,-1),Vector2(10,8)),Color("ffe0a2"))
	c.draw_rect(Rect2(at+Vector2(-0.75,2),Vector2(1.5,3)),Color("544946"))

func _center(c, s: String, y: float, size: int, col: Color) -> void:
	c.draw_string(ThemeDB.fallback_font, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, size, col)


func _draw_pause(g, c: CanvasItem) -> void:
	var alpha := _pause_alpha()
	var offset := _pause_offset(alpha)
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.035, 0.045, 0.072, 0.33 * alpha))
	var near := Color(0.037, 0.059, 0.095, 0.47 * alpha)
	var far := Color(near, 0.0)
	c.draw_polygon(PackedVector2Array([Vector2(0,0), Vector2(802,0), Vector2(802,720), Vector2(0,720)]),
		PackedColorArray([near, far, far, near]))
	var copper := Color("a47761")
	copper.a *= alpha
	for x in [30.0,1250.0]:
		var dx := 1.0 if x < 640.0 else -1.0
		for y in [28.0,692.0]:
			var dy := 1.0 if y < 360.0 else -1.0
			c.draw_line(Vector2(x,y), Vector2(x+dx*70,y), copper, 1)
			c.draw_line(Vector2(x,y), Vector2(x,y+dy*46), copper, 1)
	if alpha >= 1.0:
		g.title_screen.seal(c, Vector2(103,157))
	else:
		var center := Vector2(103,157) + offset
		var seal := PackedVector2Array()
		for i in 16:
			var angle := TAU*float(i)/16.0 - PI/2.0
			seal.append(center + Vector2.from_angle(angle) * (17.0 if i%2==0 else 10.0))
		var gold := Color(TitleArt.SAND, alpha)
		c.draw_colored_polygon(seal, Color(Color("395f68"), alpha))
		seal.append(seal[0])
		c.draw_polyline(seal, gold, 1.0)
		c.draw_rect(Rect2(center-Vector2(3,3),Vector2(6,6)),gold)
	c.draw_line(Vector2(133,157)+offset,Vector2(305,157)+offset,copper,1)
	g.title_screen._inscription(c, Vector2(82,271) + offset, "ПАУЗА", 91, alpha)
	for i in PAUSE_ROWS.size():
		var baseline: Vector2 = PAUSE_ROWS[i] + offset
		var ink := Color(TitleArt.SAND if i == sel else TitleArt.IVORY, alpha)
		c.draw_string(TitleArt.MOSAIC, baseline + Vector2(1,2), PAUSE_LABELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, PAUSE_SIZE, Color(0.04,0.07,0.13,0.80 * alpha))
		c.draw_string(TitleArt.MOSAIC, baseline, PAUSE_LABELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, PAUSE_SIZE, ink)


func draw(g, c) -> void:
	if is_game_paused():
		_draw_pause(g, c)
		return
	if open == "":
		return
	if open == "map":
		var entering := 1.0 - pow(1.0 - _map_reveal, 3.0)
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.6 * entering))
		if _map_reveal < 1.0:
			var zoom := lerpf(0.965, 1.0, entering)
			var offset := Vector2(640,350)*(1.0-zoom)+Vector2(0,14.0*(1.0-entering))
			c.draw_set_transform(offset, 0.0, Vector2(zoom, zoom))
		_draw_map(g, c)
		if _map_reveal < 1.0:
			c.draw_set_transform(Vector2.ZERO)
		return
	_draw_inventory(g, c)


func _inv_label(c, at: Vector2, value: String, size: int, color: Color = IVORY, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT):
	var font := ThemeDB.fallback_font
	var shown := value
	if width > 0.0:
		while not shown.is_empty() and font.get_string_size(shown if shown == value else shown+"…", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			shown = shown.left(shown.length()-1)
		if shown != value:
			shown += "…"
	c.draw_string(font,at,shown,align,width,size,color)

func _inv_line(c, a: Vector2, b: Vector2, color: Color, w := 1.0):
	c.draw_line(a,b,color,w)

func _inv_diamond(c, mid: Vector2, size: float, color: Color):
	var pts := PackedVector2Array([mid+Vector2(0,-size),mid+Vector2(size,0),mid+Vector2(0,size),mid+Vector2(-size,0)])
	c.draw_colored_polygon(pts,color)

func _inv_bevel(c, box: Rect2, ch: float, color: Color, edge: Color):
	var x := box.position.x
	var y := box.position.y
	var e := box.end
	var pts := PackedVector2Array([Vector2(x+ch,y),Vector2(e.x-ch,y),Vector2(e.x,y+ch),Vector2(e.x,e.y-ch),Vector2(e.x-ch,e.y),Vector2(x+ch,e.y),Vector2(x,e.y-ch),Vector2(x,y+ch)])
	c.draw_colored_polygon(pts,color)
	pts.append(pts[0])
	c.draw_polyline(pts,edge,1.0,true)

func _inv_gear(c, i: int, pos: Vector2, name: String, clothes := ""):
	var box := Rect2(pos-Vector2(29,29),Vector2(58,58))
	_inv_bevel(c, box,5,SLOT,STROKE)
	_inv_line(c, box.position+Vector2(7,4), box.position+Vector2(51,4), Color("254147"))
	var pts := PackedVector2Array()
	for v in GLYPHS[i]:
		pts.append(pos+v)
	if clothes == "":
		c.draw_polyline(pts,Color("638586"),2.0,true)
	else:
		Pix.spr_center(c, "c_"+clothes, pos, 2)
	_inv_label(c, pos+Vector2(-43,50),name,14,MUTED,86,HORIZONTAL_ALIGNMENT_CENTER)

func _inv_item_weapon(c, e: Dictionary, start: Vector2, angle: float, limit: float) -> void:
	var tex := Pix.tex(e["spr"])
	var scale := minf(3.0, limit / maxf(1.0, Pix.size_of(tex).x)) * 0.5
	c.draw_set_transform(start, angle, Vector2(scale,scale))
	c.draw_texture(tex, Vector2(0, -tex.get_height()/2.0))
	c.draw_set_transform(Vector2.ZERO)


func _draw_inventory(g, c) -> void:
	var list := entries(g)
	var layout := _inventory_layout(list)
	var grid: Array = layout["grid"]
	var offset: int = layout["offset"]
	var visual_sel := _hovered_inventory(layout, g.get_viewport().get_mouse_position())
	var selected: Dictionary = list[visual_sel] if visual_sel >= 0 and visual_sel < list.size() else {}
	c.draw_rect(Rect2(0,0,1280,720),Color(0.013,0.023,0.03,0.64))
	_inv_bevel(c, PANEL_BOX.grow(6),16,Color(0.01,0.02,0.02,0.62),Color(0.02,0.03,0.03,0.0))
	_inv_bevel(c, PANEL_BOX,15,PANEL,COPPER)
	_inv_bevel(c, PANEL_BOX.grow(-6),12,Color.TRANSPARENT,Color("253e43"))
	for x in [173.0,1106.0]:
		var sign_x := 1.0 if x < 640.0 else -1.0
		for y in [101.0,620.0]:
			var sign_y := 1.0 if y < 360.0 else -1.0
			_inv_line(c, Vector2(x,y),Vector2(x+43*sign_x,y),SAND,1.0)
			_inv_line(c, Vector2(x,y),Vector2(x,y+35*sign_y),SAND,1.0)
			_inv_diamond(c, Vector2(x+49*sign_x,y),3.0,GLAZE)
	g.title_screen.seal(c,Vector2(207,133))
	c.draw_string(TitleArt.MOSAIC,Vector2(240,149),"ИНВЕНТАРЬ",HORIZONTAL_ALIGNMENT_LEFT,-1,42,IVORY)
	c.draw_string(TitleArt.TILE_INLAY,Vector2(240,149),"ИНВЕНТАРЬ",HORIZONTAL_ALIGNMENT_LEFT,-1,42,Color("41948c"))
	_inv_line(c, Vector2(193,170),Vector2(1087,170),Color("344a48"))
	_inv_line(c, Vector2(504,188),Vector2(504,574),Color("344a48"))
	for y in [185.0,577.0]:
		_inv_diamond(c, Vector2(504,y),3,SAND)
	_inv_label(c, Vector2(199,209),"Экипировка",24)
	_inv_label(c, Vector2(536,209),"Сумка",24)
	if layout["page_max"] > 0:
		_inv_label(c, Vector2(997,209),"%d / %d" % [layout["page"] + 1, layout["page_max"] + 1],15,MUTED,72.0,HORIZONTAL_ALIGNMENT_RIGHT)
	# Torso preview displays the actual standing hero in the same rig and outfit as gameplay.
	var arch := PackedVector2Array([Vector2(279,448),Vector2(279,331),Vector2(291,293),Vector2(315,271),Vector2(344,245),Vector2(373,271),Vector2(397,293),Vector2(409,331),Vector2(409,448),Vector2(279,448)])
	c.draw_colored_polygon(arch,INSET)
	c.draw_polyline(arch,Color("29484b"),1.0,true)
	var inner_arch := PackedVector2Array([Vector2(288,437),Vector2(288,332),Vector2(301,297),Vector2(344,257),Vector2(387,297),Vector2(400,332),Vector2(400,437),Vector2(288,437)])
	c.draw_polyline(inner_arch,Color("466665"),1.0,true)
	_inv_diamond(c, Vector2(344,246),4.0,GLAZE)
	Pix.shadow(c,Vector2(344,427),43.0,0.8)
	g._spr_rig_on(c,g._hero_style(),PI/2.0,"idle",0,Vector2(344,428),6)
	_inv_gear(c, 0,Vector2(234,274),"Голова",str(g.worn.get("head","")))
	_inv_gear(c, 1,Vector2(234,377),"Корпус",str(g.worn.get("body","")))
	_inv_gear(c, 2,Vector2(454,274),"Ноги")
	_inv_gear(c, 3,Vector2(454,377),"Обувь")
	var weapon_box := INV_WEAPON_BOX
	var weapon: Dictionary = list[layout["weapon"]]
	_inv_bevel(c, weapon_box,5,SLOT,GLAZE if visual_sel == layout["weapon"] and not grid.is_empty() else STROKE)
	_inv_line(c, weapon_box.position+Vector2(8,4),weapon_box.position+Vector2(150,4),Color("254147"))
	_inv_item_weapon(c, weapon, Vector2(302,503), -PI/8.0, 52.0)
	_inv_label(c, Vector2(356,481),"Оружие",12,MUTED)
	_inv_label(c, Vector2(356,507),weapon["name"],17,IVORY,62.0)
	_inv_label(c, Vector2(213,554),g.hero_name,20,SAND,262,HORIZONTAL_ALIGNMENT_CENTER)
	for i in INV_CELLS:
		var box := _inventory_slot(i)
		var pos := box.position
		var grid_slot := offset+i
		var index: int = grid[grid_slot] if grid_slot < grid.size() else -1
		var e: Dictionary = list[index] if index >= 0 else {}
		var chosen := index >= 0 and index == visual_sel
		_inv_bevel(c, box,4,Color("243e42") if chosen else SLOT,GLAZE if chosen else STROKE)
		_inv_line(c, pos+Vector2(7,4),pos+Vector2(71,4),Color("547a75") if chosen else Color("294249"))
		if e.is_empty():
			_inv_diamond(c, box.get_center(),1.5,Color("365153"))
			continue
		var mid := box.get_center()
		if e.has("good"):
			var goods: Dictionary = g.GOODS[e["good"]]
			Pix.spr_center(c,goods["spr"],mid,3)
			if e["k"]=="loot":
				_inv_diamond(c, pos+Vector2(67,11),3.5,SAND)
		else:
			_inv_item_weapon(c, e, mid+Vector2(-16,15), -PI/4.0, 62.0)
		if e.has("dur"):
			_inv_label(c, pos+Vector2(8,55),str(e["dur"]),15,MUTED)
	var item_box := Rect2(536,533,533,45)
	_inv_bevel(c, item_box,5,INSET,STROKE)
	if grid.is_empty():
		_inv_label(c, Vector2(552,561),"Пусто",17,MUTED)
	elif selected.is_empty():
		pass
	elif selected["k"] == "loot":
		_inv_diamond(c, Vector2(551,555),4,SAND)
		_inv_label(c, Vector2(564,561),selected["name"],18,IVORY,176.0)
		_inv_label(c, Vector2(746,561),"Добыча",14,SAND)
		_inv_label(c, Vector2(823,561),selected["from"],15,MUTED,228,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		_inv_label(c, Vector2(552,561),selected["name"],18,IVORY,436.0)
	_inv_line(c, Vector2(196,589),Vector2(1084,589),Color("344a48"))
	Pix.spr_center(c,"coin",Vector2(206,609),2)
	_inv_label(c, Vector2(223,615),"Монеты %d" % g.hero.coins,15,SAND,114.0)
	_inv_label(c, Vector2(342,615),"Ножи %d" % g.hero.knives,15,MUTED,78.0)
	_inv_label(c, Vector2(426,615),"Лепёшки псу %d" % g.hero.treats,15,MUTED,220.0)
