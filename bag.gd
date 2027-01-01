extends RefCounted
# Инвентарь (Tab) и пауза (Esc). Пока открыто, игра стоит.
# Украденное оружие и еда лежат в hero.inv; донёс до логова — остаётся с вором.

const Pix = preload("res://pix.gd")
const TitleArt = preload("res://title_screen.gd")
const PAUSE_ROWS := [Vector2(86, 372), Vector2(86, 424), Vector2(86, 476), Vector2(86, 528), Vector2(86, 580)]
const PAUSE_LABELS := ["ПРОДОЛЖИТЬ", "НАСТРОЙКИ", "ИГРАТЬ С ДРУГОМ", "В ГЛАВНОЕ МЕНЮ", "ВЫЙТИ ИЗ ИГРЫ"]
const PAUSE_SIZE := 31
const PAUSE_FADE := 0.26
const CAP := 24          # столько вещей помещается: все клетки, что видны (INV_CELLS)
const STACK := 128       # в одной клетке: еда, добыча, материал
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
	[Vector2(-11,13), Vector2(-11,-5), Vector2(-7,-10), Vector2(-4,-10), Vector2(-4,-14), Vector2(4,-14), Vector2(4,-10), Vector2(7,-10), Vector2(11,-5), Vector2(11,13), Vector2(-11,13), Vector2(-11,1), Vector2(11,1), Vector2(4,1), Vector2(4,6), Vector2(-4,6), Vector2(-4,1)],
	[Vector2(-14,-2), Vector2(14,-2), Vector2(11,6), Vector2(5,10), Vector2(-5,10), Vector2(-11,6), Vector2(-14,-2), Vector2(-9,-6), Vector2(0,-9), Vector2(9,-6), Vector2(14,-2)]
]

const Runes := preload("res://rune_page.gd")
const Carry := preload("res://carry.gd")      # перетаскивание, рюкзак, одежда при себе
const Hub := preload("res://hub.gd")           # вкладки окна на Tab
var map_look := false        # карту открыли там, откуда по ней не ходят
var runes_on := false        # в инвентаре открыта страница рун
var open := ""           # "" | "inv" | "pause" | "map"
const Chart := preload("res://chart.gd")
const Bench := preload("res://bench.gd")       # сетка у наковальни и казана
var Station = load("res://station.gd")         # станция: навыки, руны, приёмы
const Coffer := preload("res://coffer.gd")     # сундук и прилавок со своими ячейками
const DeepMap := preload("res://deep_map.gd")     # карта яруса подземелья
static var PLACES := Chart.places()     # места на карте: id, название, середина
var sel := 0
var _click := false
var _rclick := false
var _pause_level := 0.0
var _pause_mouse := Vector2.INF
var _inventory_page := 0
var _inventory_wheel := 0
var _suppress_attack := false
var _trade_visible := false
var _windowed := false      # в прошлом кадре поверх мира было окно
var _ui_lmb := false        # эта кнопка нажата в окне: в мир не идёт, пока не отпустят
var _ui_rmb := false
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
	var out := [{"k": "kit", "wid": g.KITS[g.kit]["wid"], "spr": g.WEAPONS[g.KITS[g.kit]["wid"]]["spr"], "name": g.KITS[g.kit]["name"], "on": (h.weapon == null or h.holster) and h.blade_on == ""}]
	if h.weapon != null:
		out.append({"k": "hand", "wid": h.weapon["id"], "spr": g.Tiers.spr(g, h.weapon["id"], h.weapon), "name": g.Svoe.name_of(g, h.weapon["id"], h.weapon), "on": not h.holster and h.blade_on == "", "ref": h.weapon, "dur": h.weapon["dur"], "mine": g.runes.mine(g, h.weapon["id"])})
	for b in h.blades:
		out.append({"k": "blade", "id": b, "wid": b, "spr": g.WEAPONS[b]["spr"], "name": g.BLADES[b]["name"], "on": h.blade_on == b})
	for i in h.inv.size():
		var it: Dictionary = h.inv[i]
		if it["k"] == "weapon":
			out.append({"k": "weapon", "i": i, "wid": it["id"], "ref": it, "spr": g.Tiers.spr(g, it["id"], it), "name": g.Svoe.name_of(g, it["id"], it), "on": false, "dur": it["dur"], "mine": g.runes.mine(g, it["id"])})
		else:
			_pile(out, {"k": "food", "i": i, "ref": it, "good": it["id"], "name": g.GOODS[it["id"]]["name"], "on": false})
	for i in h.bag.size():
		var loot: Dictionary = h.bag[i]
		var gid: String = loot["id"]
		_pile(out, {"k": "loot", "i": i, "ref": loot, "good": gid, "name": g.GOODS[gid]["name"], "from": str(loot.get("from", "")), "on": false})
	for id in Carry.spare(g):
		out.append({"k": "cloth", "id": id, "name": Carry.cloth_name(g, id), "on": false})
	out.append_array(g.Pouch.entries(g))
	return out


# одинаковая еда и одинаковая добыча лежат одной стопкой: "refs" и "is" — все вещи стопки
func _pile(out: Array, e: Dictionary) -> void:
	var it: Dictionary = e["ref"]
	for x in out:
		if x["k"] == e["k"] and x["refs"].size() < STACK and x["good"] == e["good"] and x.get("from", "") == e.get("from", "") \
				and bool(x["ref"].get("bad", false)) == bool(it.get("bad", false)) and bool(x["ref"].get("pin", false)) == bool(it.get("pin", false)):
			x["refs"].append(it)
			x["is"].append(e["i"])
			return
	e["refs"] = [it]
	e["is"] = [e["i"]]
	out.append(e)


func use(g, e: Dictionary) -> void:
	var h = g.hero
	if not e["k"] in ["food", "loot"]:      # замах остаётся у прежнего оружия
		h.charge = 0.0
		h.primed = false
	if h.atk_t > 0.0 and e["k"] != "food":
		# начатый удар отменяется: новое оружие не стреляет чужим замахом
		h.atk_t = 0.0
		h.atk_hit = true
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
			var old = null if g.Javelin.bare(h) else h.weapon      # копьё ещё летит: в руке пусто, прятать нечего
			h.inv.remove_at(e["i"])
			h.weapon = it.duplicate(true)
			h.weapon.erase("k")
			h.holster = false
			h.blade_on = ""
			if old != null:
				# место освободилось только что: прежнее ложится всегда, даже в переполненную сумку
				var back: Dictionary = old.duplicate(true)
				back["k"] = "weapon"
				back["src"] = old.get("src", "")
				h.inv.append(back)
		"food":
			var f: Dictionary = h.inv[e["i"]]
			h.inv.remove_at(e["i"])
			g._carry_release(f)
			if f.has("took") and g.deep.run.has("eaten"):
				g.deep.run["eaten"].append(int(f["took"]))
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
	g._carry_release(item)
	return true


# куртка с карманами вмещает больше
func room(g) -> int:
	return CAP + (2 if g.Under.gift("slums") else 0) + Carry.up * Carry.MORE + (g.Suits.POCKETS if g.Suits.on(g) == "pocket" else 0) + 3 * g._up("bag")


# сколько мест занято: каждое оружие и каждая стопка еды. Ячейка «Еда» отдельно
func used(g) -> int:
	var n := 0
	var food := {}
	for it in g.hero.inv:
		if it["k"] == "weapon":
			n += 1
		elif not it.get("pin", false):
			var key := "%s:%s" % [it["id"], it.get("bad", false)]
			food[key] = int(food.get(key, 0)) + 1
	for key in food:
		n += ceili(food[key] / float(STACK))
	return n

func _pinned(g, id: String, bad: bool) -> int:
	return g.hero.inv.filter(func(it): return it["k"] == "food" and it.get("pin", false) and it["id"] == id and bool(it.get("bad", false)) == bad).size()


# влезет ли ещё n штук: еда ложится к своей стопке
func fits(g, kind: String, id := "", bad := false, n := 1) -> bool:
	if used(g) < room(g):
		return true
	if kind != "food":
		return false
	var have: int = g.hero.inv.filter(func(it): return it["k"] == "food" and not it.get("pin", false) and it["id"] == id and bool(it.get("bad", false)) == bad).size()
	var tail := posmod(-have, STACK)
	var meal := _pinned(g, id, bad)
	return n <= tail + (STACK - meal if meal > 0 else 0)

func store_weapon(g, w: Dictionary) -> bool:
	if not fits(g, "weapon"):
		return false
	var item := w.duplicate(true)
	item["k"] = "weapon"
	item["src"] = w.get("src", "")
	g.hero.inv.append(item)
	return true


func store_food(g, id: String, bad: bool) -> bool:
	if not fits(g, "food", id, bad):
		return false
	var it := {"k": "food", "id": id, "bad": bad}
	var meal := _pinned(g, id, bad)
	if meal > 0 and meal < STACK:      # такая же лежит в ячейке «Еда»: туда и ложится
		it["pin"] = true
	g.hero.inv.append(it)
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
	var put := Carry.arrange(list, weapon)
	var last := 0
	for n in put["at"]:
		last = maxi(last, n)
	var page_max: int = last / INV_CELLS
	var page := clampi(_inventory_page, 0, page_max)
	return {"weapon": weapon, "grid": grid, "offset": page * INV_CELLS, "page": page, "page_max": page_max, "at": put["at"], "meal": put["meal"]}


func scroll_inventory(direction: int, mouse: Vector2) -> void:
	if open == "inv" and PANEL_BOX.has_point(mouse):
		_inventory_wheel += direction


func _hovered_inventory(layout: Dictionary, mouse: Vector2) -> int:
	if INV_WEAPON_BOX.has_point(mouse):
		return layout["weapon"]
	for i in INV_CELLS:
		if _inventory_slot(i).has_point(mouse):
			return layout["at"].get(i + int(layout["offset"]), -1)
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
		match sel:
			0: open = ""
			1: g.menu.settings()
			2: g.net.host_menu(g)
			3: g.menu.leave(false)
			4: g.menu.leave(true)
	return true


func to_title() -> void:
	open = ""
	_returning_to_title = true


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
	var freed := _click and not lmb
	_click = lmb
	var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var rclick := rmb and not _rclick
	_rclick = rmb
	if open != "inv":
		Carry.held = {}
		Runes.hold = {}
	Carry.told_t = maxf(0.0, Carry.told_t - dt)
	# одно место для всех окон (разговор с любым жителем, вопрос стражника, сценка, стройка, ковка): нажатие в окне,
	# и то, которым окно закрыли, не становится ударом (31.12)
	var windowed: bool = g.mode == "play" and (g.Talk.on != null or g.inspect != null or g.scene != null or g.Yard.building or not g.smithy.work.is_empty()) or open != ""      # и книга, сетка у наковальни, холст
	_ui_lmb = lmb and (_ui_lmb or windowed or _windowed)
	_ui_rmb = rmb and (_ui_rmb or windowed or _windowed)
	_windowed = windowed
	if not windowed:
		if _ui_lmb:
			g.inp["attack"] = false
			g.inp["left_click"] = false
		if _ui_rmb:
			g.inp["throw"] = false
			g.inp["wall"] = false
	var trading: bool = g.mode == "play" and (h.trade != null)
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
	var menu_busy: bool = g.menu.page != "" or g.menu.ate
	g.menu.ate = false
	if Hub.back >= 0 and (g.menu.page != "set" or open != "pause"):
		# настройки из окна закрыли: назад на прежнюю вкладку
		var to: int = Hub.back
		Hub.back = -1
		if open == "pause":
			open = ""
			_pause_level = 0.0
			g._jp(KEY_ESCAPE)      # этим Esc закрыли настройки, не окно
			Hub.go(g, to)
			return true
	if Hub.input(g, click, g.get_viewport().get_mouse_position()):
		_consume_modal_input(g, lmb)
		return true
	if menu_busy and is_game_paused():
		# настройки или вопрос поверх паузы: клавиши этого кадра уже у них
		g._jp(KEY_ESCAPE)
		return _pause_frame(g, dt, false, false)
	if g.inspect != null and not is_game_paused():
		# Вопрос стражника ждёт ответа: сумку не открыть, а пауза его не отменит.
		if g._jp(KEY_ESCAPE):
			toggle("pause")
			return _pause_frame(g, dt, false, false)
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
		elif open == "craft" and Bench.Own.esc(g):
			return true
		elif open in ["map", "craft", "box", "tree"]:
			open = ""
			Coffer.shut(g)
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
		elif g.Talk.on != null:
			g.Talk.close()
			return true
		else:
			toggle("pause")
		if was_paused or is_game_paused():
			return _pause_frame(g, dt, false, false)
		return open != ""
	# E и Tab уже прочитаны в _poll_input — берём оттуда
	var tab: bool = g.inp.get("tab", false) and g.inspect == null and (g.mode != "play" or h.trade == null) and (open != "map" or g.convoy.here == "")
	if open != "box" and not Coffer.lot.is_empty():
		Coffer.shut(g)
	if open == "box":
		return _box(g, dt, click, freed, lmb, rclick, tab)
	if open == "craft":
		return _craft(g, dt, click, freed, lmb, rclick, tab)
	if open == "tree":
		return _tree(g, dt, click, lmb, tab)
	if tab:
		if open in ["inv", "map"]:
			_close_inventory(g, lmb)
			return false
		toggle("inv")
		_pause_level = 0.0
		g._jp(KEY_ENTER)
		return true
	if is_game_paused():
		return _pause_frame(g, dt, click, true)
	# M открывает вкладку карты; у лестницы в логове этим занят сам лаз (den.gd)
	if open == "" and g.inp.get("map", false) and g.mode in ["play", "lair"] and not trading and h.pick == null and not h.dead and g.Talk.on == null and g.inspect == null \
			and not g.Yard.building and g.smithy.work.is_empty() and not (g.mode == "lair" and g.Stead.near.get("kind", "") == "exit"):
		Hub.go(g, Hub.MAP)
		_consume_modal_input(g, lmb)
		return true
	if open == "":
		return false
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
	if open == "map":
		# Нажатие M внутри карты не выдаётся лестнице даже в кадре подтверждения.
		if g.inp.get("map", false):
			open = ""
			_consume_modal_input(g, lmb)
			return true
		g.inp["map"] = false
		var previous := sel
		if not DeepMap.here(g):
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
	if g._jp(KEY_BACKSPACE):
		Carry.Lesson.skip()
	var act := use_item
	if runes_on:
		act = act or rclick
		if click and not Runes.grab(g, mouse):
			act = true
		if freed and Runes.let_go(g, mouse):
			act = true
	elif click and Carry.SORT.has_point(mouse) and Carry.held.is_empty():
		Carry.sort(self, g)
		return true
	if Runes.input(self, g, mouse, act):
		Carry.held = {}
		return true
	sel = _hovered_inventory(layout, mouse)
	Carry.frame(self, g, mouse, {"press": click, "release": freed, "shift": Input.is_key_pressed(KEY_SHIFT), "use": use_item or rclick, "drop": drop})
	return true


# сундук или прилавок
func _box(g, dt: float, click: bool, freed: bool, lmb: bool, rclick: bool, tab: bool) -> bool:
	var close: bool = tab or g.inp.get("interact", false) and Coffer.t > 0.15 or g.mode == "play" and g.hero.dead
	if not close:
		close = not Coffer.frame(g, g.get_viewport().get_mouse_position(), {"press": click, "release": freed, "right": rclick, "rhold": Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT), "shift": Input.is_key_pressed(KEY_SHIFT)}, dt)
	if close:
		open = ""
		Coffer.shut(g)
		_consume_modal_input(g, lmb)
	return true


# окно верстака: E, Tab и Esc закрывают, материал остаётся целым
func _craft(g, dt: float, click: bool, freed: bool, lmb: bool, rclick: bool, tab: bool) -> bool:
	var shut: bool = tab or g.inp.get("interact", false) and Bench.t > 0.15 or g.mode == "play" and g.hero.dead
	if Bench.Own.deaf() and not (g.mode == "play" and g.hero.dead):
		shut = false      # буквы имени окно не закрывают
	if not shut:
		var mouse: Vector2 = g.get_viewport().get_mouse_position()
		shut = not Bench.frame(g, mouse, {"press": click, "release": freed, "hold": lmb, "right": rclick, "rhold": Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT), "shift": Input.is_key_pressed(KEY_SHIFT)}, dt) and open == "craft"
	if shut:
		open = ""
	if open == "":
		_consume_modal_input(g, lmb)
	return true


# древо навыков
func _tree(g, dt: float, click: bool, lmb: bool, tab: bool) -> bool:
	var shut: bool = tab or g.inp.get("interact", false) and Station.t > 0.15 or g.mode == "play" and g.hero.dead
	if shut or not Station.frame(g, g.get_viewport().get_mouse_position(), click, dt, lmb):
		open = ""
		_consume_modal_input(g, lmb)
	return true


# после перестановки: дома запись сразу, на вылазке обычным порядком
func _keep(g) -> void:
	if g.mode == "lair":
		g._save()

func open_map(g) -> void:
	open = "map"
	map_look = false
	g.convoy.here = ""
	g.Supply.on = false
	g.Power.on = false
	g.Power._held = {}
	sel = 0
	for i in PLACES.size():
		if PLACES[i][0] == (g.lvl.key if g.mode == "play" else String(g.dest)):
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
	return Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)


func _map_next_pressed() -> bool:
	return Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)


func _update_map(g, mouse: Vector2, click: bool) -> void:
	if g.mode == "play" and g.town != null and g.convoy.here == "" and not map_look:
		var did: String = g.Power.input(g, mouse, click)
		if did == "":
			did = g.Supply.input(g, mouse, click)
		if did != "":
			if did == "go":
				open = ""
				_consume_modal_input(g, click)
			_map_mouse = mouse
			return
	var enter: bool = g._jp(KEY_ENTER)
	var go: bool = g.inp.get("interact", false) or enter
	var prev_pressed := _map_prev_pressed()
	var next_pressed := _map_next_pressed()
	# Каждая группа отвечает за одно направление. Одновременные противоположные
	# группы нейтральны, отпускание или добавление второй клавиши шага не создаёт.
	var jump := 4 if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) else 1
	if prev_pressed and not next_pressed and not _map_prev_down:
		sel = posmod(sel - jump, PLACES.size())
	elif next_pressed and not prev_pressed and not _map_next_down:
		sel = posmod(sel + jump, PLACES.size())
	var under: bool = g.Under.page(g)
	var turn := int(next_pressed and not prev_pressed and not _map_next_down) - int(prev_pressed and not next_pressed and not _map_prev_down)
	_map_prev_down = prev_pressed
	_map_next_down = next_pressed
	if map_look:      # только посмотреть: наводим, читаем, никуда не идём
		if mouse != _map_mouse:
			for i in PLACES.size():
				if Chart.box(i).has_point(mouse):
					sel = i
			_map_mouse = mouse
		return
	if under:
		if g.Under.input(g, mouse, mouse != _map_mouse, click, go, turn) == "go":
			open = ""
			_consume_modal_input(g, click)
		_map_mouse = mouse
		return
	# Неподвижный курсор не перебивает клавиатуру. Анимация не меняет старые зоны.
	if click and g.mode == "play" and g.convoy.here == "":
		var s: Dictionary = g.Way.hit(mouse)
		if not s.is_empty():
			g.Way.choose(g, s)
			g._sfx("ui_ok", null, 0.0)
			open = ""
			_consume_modal_input(g, click)
			return
	if click and g.mode == "play" and g.town != null and g.Goals.BOX.has_point(mouse):
		g.Goals.turn(g)
		g._sfx("ui_move", null, 0.0)
		return
	if mouse != _map_mouse or click:
		for i in PLACES.size():
			if Chart.box(i).has_point(mouse):
				sel = i
				if click:
					go = true
				break
		_map_mouse = mouse
	if g.mode == "play":
		if go:
			var id: String = PLACES[sel][0]
			if g.convoy.here != "":
				if g.convoy.go(g, id):
					open = ""
					_consume_modal_input(g, click)
				return
			g.town.mark = "" if g.town.mark == id else id
			g.Way.pin = {}
			g.Way.used = true
			g._sfx("ui_ok", null, 0.0)
			open = ""
			_consume_modal_input(g, click)
		return
	if go and PLACES[sel][0] in g._dests():
		g.dest = PLACES[sel][0]
		g._save()
		g.den.leaving = 0.0
		g._sfx("hatch", null, -4.0)
		g._sfx("ui_move", null, 0.0)
		open = ""
		_consume_modal_input(g, click)


# лист бумаги в рамке: общий для города и подземелья
func _draw_sheet(c) -> void:
	var paper := Rect2(216, 116, 848, 473)
	var edge := Color("a88857")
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


func _draw_map(g, c) -> void:
	var quilt := Color("8ba69a")
	_draw_sheet(c)
	if g.Under.page(g) and not map_look:
		_map_heading(c, "ПОД ГОРОДОМ", 105)
		g.Under.draw_page(g, c)
		_center(c, g.Under.words(g), 617.0, 18, IVORY)
		return
	var mining: bool = g.mode == "play" and g.town != null and g.convoy.here == "" and not map_look
	if mining and g.Power.on:
		_map_heading(c, "СИЛА", 105)
		g.Power.draw(g, c)
		g.Power.draw_tab(g, c)
		g.Supply.draw_tab(g, c)
		_center(c, g.Power.hint(g), 617.0, 18, IVORY)
		return
	if mining and g.Supply.on:
		_map_heading(c, "ДОБЫЧА", 105)
		g.Supply.draw(g, c)
		g.Supply.draw_tab(g, c)
		g.Power.draw_tab(g, c)
		_center(c, g.Supply.hint(g), 617.0, 18, IVORY)
		return
	_map_heading(c, ("САМАРКАНД" if g.mode != "lair" or map_look else "КУДА ВЫЙТИ?") if g.convoy.here == "" else "КУДА ЕХАТЬ?", 105)
	var dl: Array = g._dests()
	Chart.draw(g, c, PLACES, sel, dl)
	if mining:
		g.Supply.draw_tab(g, c)
		g.Power.draw_tab(g, c)
	var line := Chart.hint(g, PLACES[sel][0], dl)
	if map_look:
		line = String(PLACES[sel][1]) + (": выход по карте у лестницы" if g.mode == "lair" else "")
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
	if g.menu.page == "set":
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.035, 0.045, 0.072, 0.62 * alpha))      # подписи игры не спорят с настройками
		g.menu.draw_settings(c, alpha, offset)
		return
	g.title_screen._inscription(c, Vector2(82,271) + offset, "ПАУЗА", 91, alpha)
	for i in PAUSE_ROWS.size():
		var baseline: Vector2 = PAUSE_ROWS[i] + offset
		var ink := Color(TitleArt.SAND if i == sel else TitleArt.IVORY, alpha)
		c.draw_string(TitleArt.MOSAIC, baseline + Vector2(1,2), PAUSE_LABELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, PAUSE_SIZE, Color(0.04,0.07,0.13,0.80 * alpha))
		c.draw_string(TitleArt.MOSAIC, baseline, PAUSE_LABELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, PAUSE_SIZE, ink)
	if g.menu.page == "ask":
		g.menu.draw_ask(c)


func draw(g, c) -> void:
	_draw_page(g, c)
	Hub.draw(self, g, c)      # вкладки поверх любой страницы окна


func _draw_page(g, c) -> void:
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
		if DeepMap.here(g):
			DeepMap.draw(g, self, c)
		else:
			_draw_map(g, c)
		if _map_reveal < 1.0:
			c.draw_set_transform(Vector2.ZERO)
		return
	if open == "box":
		Coffer.draw(self, g, c)
		return
	if open == "craft":
		Bench.draw(self, g, c)
		return
	if open == "tree":
		Station.draw(self, g, c)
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

func _inv_gear(c, i: int, pos: Vector2, name: String, clothes := "", full := false, hot := false):
	var box := Rect2(pos-Vector2(29,29),Vector2(58,58))
	_inv_bevel(c, box,5,SLOT,GLAZE if hot else STROKE)
	_inv_line(c, box.position+Vector2(7,4), box.position+Vector2(51,4), Color("254147"))
	var pts := PackedVector2Array()
	for v in GLYPHS[i]:
		pts.append(pos+v)
	if full:
		pass
	elif clothes == "":
		c.draw_polyline(pts,Color("638586"),2.0,true)
	else:
		Pix.spr_center(c, "c_"+clothes, pos, 2)
	_inv_label(c, pos+Vector2(-43,50),name,14,MUTED,86,HORIZONTAL_ALIGNMENT_CENTER)

func _inv_item_weapon(c, e: Dictionary, start: Vector2, angle: float, limit: float) -> void:
	if e["spr"] == "fist":      # пращи больше нет: вместо картинки кулак
		var at := start + Vector2.from_angle(angle) * limit * 0.5
		c.draw_rect(Rect2(at + Vector2(-16, -16), Vector2(32, 32)), Color("e6a16c"))
		for x: float in [-9.0, -1.0, 7.0]:
			c.draw_rect(Rect2(at + Vector2(x, -16), Vector2(2, 16)), Color("8a5438"))
		c.draw_rect(Rect2(at + Vector2(-16, 4), Vector2(24, 12)), Color("b9794e"))
		return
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
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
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
	Runes.head(self, g, c)
	if not runes_on:
		_inv_label(c, Vector2(736,209),"Места %d/%d" % [mini(layout["at"].size(), room(g)), room(g)],15,SAND if layout["at"].size() >= room(g) else MUTED,112.0)
		var hot: bool = Carry.SORT.has_point(mouse)
		_inv_bevel(c, Carry.SORT,4,Color("243e42") if hot else SLOT,GLAZE if hot else STROKE)
		_inv_label(c, Carry.SORT.position+Vector2(0,19),"Сортировать",15,IVORY if hot else SAND,Carry.SORT.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	if layout["page_max"] > 0 and not runes_on:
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
	Carry.draw_slots(self, g, c, list, layout, mouse)
	var weapon_box := INV_WEAPON_BOX
	var weapon: Dictionary = list[layout["weapon"]]
	_inv_bevel(c, weapon_box,5,SLOT,GLAZE if weapon_box.has_point(mouse) else STROKE)
	_inv_line(c, weapon_box.position+Vector2(8,4),weapon_box.position+Vector2(150,4),Color("254147"))
	if not Carry.same(Carry.held, weapon):
		_inv_item_weapon(c, weapon, Vector2(302,503), -PI/8.0, 52.0)
	Carry.bar(g, c, weapon, weapon_box)
	var made: String = weapon["name"]
	var kind := "Оружие"
	if "@" in String(weapon["spr"]):      # деревянное и каменное: слово сверху, вещь снизу
		var cut := made.rfind(" ")
		if g.Svoe.Card.called(g.Svoe.card(weapon.get("ref"))) != "":      # имя от игрока: сверху вид, снизу имя целиком
			kind = g.Svoe.TYPES[g.Tiers.base(weapon["wid"])]
		else:
			kind = made.get_slice(" ", 0)
			made = made.substr(cut + 1).capitalize()
	_inv_label(c, Vector2(356,481),kind,11,MUTED)
	var fit := 17
	while fit > 10 and ThemeDB.fallback_font.get_string_size(made, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x > 64.0:
		fit -= 1
	_inv_label(c, Vector2(356,507),made,fit if fit > 10 else 11,IVORY,66.0)
	_inv_label(c, Vector2(213,554),g.hero_name,20,SAND,262,HORIZONTAL_ALIGNMENT_CENTER)
	Runes.dots(self, g, c)
	if runes_on:
		Runes.draw(self, g, c)
		return
	for i in INV_CELLS:
		var box := _inventory_slot(i)
		var pos := box.position
		var index: int = layout["at"].get(offset + i, -1)
		var e: Dictionary = list[index] if index >= 0 else {}
		var chosen: bool = box.has_point(mouse)
		_inv_bevel(c, box,4,Color("243e42") if chosen else SLOT,GLAZE if chosen else STROKE)
		_inv_line(c, pos+Vector2(7,4),pos+Vector2(71,4),Color("547a75") if chosen else Color("294249"))
		if e.is_empty() or Carry.same(Carry.held, e):
			_inv_diamond(c, box.get_center(),1.5,Color("365153"))
			continue
		Carry.icon(self, g, c, e, box.get_center())
		if e["k"]=="loot":
			_inv_diamond(c, pos+Vector2(67,11),3.5,SAND)
		if e.get("mine", false):
			_inv_label(c, pos+Vector2(8,58),"своё",13,SAND)
		Carry.bar(g, c, e, box)
		Carry.count(self, c, e, box)
	var item_box := Rect2(536,533,533,45)
	_inv_bevel(c, item_box,5,INSET,STROKE)
	Carry.draw_info(self, g, c, list, layout, mouse)
	_inv_line(c, Vector2(196,589),Vector2(1084,589),Color("344a48"))
	Pix.spr_center(c,"coin",Vector2(206,609),2)
	_inv_label(c, Vector2(223,615),"Монеты %d" % g._means() + (", с собой %d" % g.hero.coins if g.hero.coins > 0 else ""),15,SAND,190.0)
	_inv_label(c, Vector2(420,615),"Лепёшки псу %d" % g.hero.treats,15,MUTED,118.0)
	g.Picks.icon(c, Vector2(548,609), 1.5, g.Picks.level(g))
	_inv_label(c, Vector2(564,615),"Отмычки %d, %s" % [g.Yard.picks, g.Picks.NAMES[g.Picks.level(g)]],15,SAND if g.Yard.picks > 0 else MUTED,260.0)
	var cell: Rect2 = Rect2()
	for n in layout["at"]:
		if n >= offset and n < offset + INV_CELLS and list[layout["at"][n]]["k"] != "loot" and cell.size == Vector2.ZERO:
			cell = _inventory_slot(n - offset)
	Carry.Lesson.draw(self, g, c, list, layout, {"move": [cell], "arm": [Carry.ARM], "eat": [Carry.MEAL, Carry.THIEF], "runes": [Hub.box(Hub.TREE + 1)]})
	g.Strip.draw(self, g, c, mouse)
	Carry.draw_held(self, g, c, list, mouse)
