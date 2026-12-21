extends RefCounted
# Инвентарь (I или Tab) и пауза (Esc). Пока открыто, игра стоит.
# Украденное оружие и еда лежат в hero.inv; донёс до логова — остаётся с вором.

const Pix = preload("res://pix.gd")
const CAP := 10          # столько вещей помещается
const COLS := 6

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


func toggle(name: String) -> void:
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
		var gid: String = h.bag[i]["id"]
		out.append({"k": "loot", "good": gid, "name": g.GOODS[gid]["name"], "on": false})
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
			h.weapon = {"id": it["id"], "dur": it["dur"], "max": it["max"], "src": it["src"]}
			h.holster = false
			h.blade_on = ""
			if old != null:
				store_weapon(g, old)
		"food":
			var f: Dictionary = h.inv[e["i"]]
			h.inv.remove_at(e["i"])
			g._eat(f["id"], bool(f.get("bad", false)))


func store_weapon(g, w: Dictionary) -> bool:
	if g.hero.inv.size() >= CAP:
		return false
	g.hero.inv.append({"k": "weapon", "id": w["id"], "dur": w["dur"], "max": w["max"], "src": w.get("src", "")})
	return true


func store_food(g, id: String, bad: bool) -> bool:
	if g.hero.inv.size() >= CAP:
		return false
	g.hero.inv.append({"k": "food", "id": id, "bad": bad})
	return true


func _slot(i: int) -> Rect2:
	return Rect2(340 + (i % COLS) * 100, 232 + (i / COLS) * 100, 90, 90)


func _buttons() -> Array:
	return [Rect2(490, 300, 300, 56), Rect2(490, 372, 300, 56)]


# true — игра стоит
func update(g) -> bool:
	var h = g.hero
	var lmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var click := lmb and not _click
	_click = lmb
	if g.mode in ["name", "diff"] or g.scene != null:
		open = ""
		return false
	if g._jp(KEY_ESCAPE):
		if open != "":
			open = ""
		elif g.mode == "play" and (h.trade != null or h.pick != null or h.sell != null):
			g._cancel_action("")
		else:
			toggle("pause")
		return open != ""
	# E и Tab уже прочитаны в _poll_input — берём оттуда
	var tab: bool = g.inp.get("tab", false) and (g.mode != "play" or h.trade == null) and open != "map"
	if g._jp(KEY_I) or tab:
		toggle("inv")
	if open == "":
		return false
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
	if open == "map":
		_update_map(g, mouse, click)
		return open != ""
	var n: int = 2 if open == "pause" else entries(g).size()
	var step := 1 if open == "pause" else COLS
	if g._jp(KEY_W) or g._jp(KEY_UP):
		sel = posmod(sel - step, n)
	if g._jp(KEY_S) or g._jp(KEY_DOWN):
		sel = posmod(sel + step, n)
	if open == "inv":
		if g._jp(KEY_A) or g._jp(KEY_LEFT):
			sel = posmod(sel - 1, n)
		if g._jp(KEY_D) or g._jp(KEY_RIGHT):
			sel = posmod(sel + 1, n)
	var go: bool = g.inp.get("interact", false) or g._jp(KEY_ENTER)
	for i in n:
		var r: Rect2 = _buttons()[i] if open == "pause" else _slot(i)
		if r.has_point(mouse):
			sel = i
			if click:
				go = true
	if go and n > 0:
		sel = clampi(sel, 0, n - 1)
		if open == "pause":
			if sel == 0:
				open = ""
			else:
				g._save()
				g.get_tree().quit()
		else:
			use(g, entries(g)[sel])
			sel = clampi(sel, 0, entries(g).size() - 1)
	return open != ""


func open_map(g) -> void:
	open = "map"
	sel = 0
	for i in PLACES.size():
		if PLACES[i][0] == g.dest:
			sel = i
	# это нажатие F уже потрачено
	_click = true


func _update_map(g, mouse: Vector2, click: bool) -> void:
	var go: bool = g.inp.get("interact", false) or g._jp(KEY_ENTER)
	if g._jp(KEY_A) or g._jp(KEY_LEFT) or g._jp(KEY_W):
		sel = posmod(sel - 1, PLACES.size())
	if g._jp(KEY_D) or g._jp(KEY_RIGHT) or g._jp(KEY_S):
		sel = posmod(sel + 1, PLACES.size())
	for i in PLACES.size():
		if mouse.distance_to(PLACES[i][2]) < 60.0:
			sel = i
			if click:
				go = true
	if go and PLACES[sel][0] in g._dests():
		g.dest = PLACES[sel][0]
		g._save()
		g._sfx("click", null, -8.0)
		open = ""


func _draw_map(g, c) -> void:
	var font := ThemeDB.fallback_font
	c.draw_rect(Rect2(200, 70, 880, 560), Color("3a2c20"))
	c.draw_rect(Rect2(212, 82, 856, 536), Color("c9a870"))
	_center(c, "Самарканд", 122, 30, Color("4a2c14"))
	var home := Vector2(420, 290)
	for road in [[home, PLACES[0][2]], [home, PLACES[2][2]], [PLACES[0][2], PLACES[1][2]], [PLACES[1][2], PLACES[3][2]], [PLACES[1][2], PLACES[4][2]]]:
		c.draw_dashed_line(road[0], road[1], Color(0.35, 0.22, 0.1, 0.7), 4.0, 10.0)
	c.draw_rect(Rect2(home - Vector2(16, 12), Vector2(32, 24)), Color("7a4a2a"))
	c.draw_colored_polygon(PackedVector2Array([home + Vector2(-22, -12), home + Vector2(0, -32), home + Vector2(22, -12)]), Color("9a5a34"))
	c.draw_string(font, home + Vector2(-60, 32), "дом", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 15, Color("4a2c14"))
	var dl: Array = g._dests()
	for i in PLACES.size():
		var id: String = PLACES[i][0]
		var at: Vector2 = PLACES[i][2]
		var can: bool = id in dl
		var by_way: bool = id == "registan"
		var col := Color("2f8f5a") if can else (Color("b0802a") if by_way else Color("6a6058"))
		c.draw_circle(at, 30.0, Color("4a2c14"))
		c.draw_circle(at, 26.0, col)
		if id == g.dest:
			c.draw_arc(at, 37.0, 0.0, TAU, 32, Color("fff2b0"), 4.0)
		if i == sel:
			c.draw_arc(at, 44.0, 0.0, TAU, 32, Color("b02a1a"), 4.0)
		if not can and not by_way:
			# замок
			c.draw_rect(Rect2(at - Vector2(11, 3), Vector2(22, 17)), Color("2a2420"))
			c.draw_arc(at + Vector2(0, -3), 8.0, PI, TAU, 10, Color("2a2420"), 4.0)
		c.draw_string(font, at + Vector2(-90, 58), PLACES[i][1], HORIZONTAL_ALIGNMENT_CENTER, 180.0, 19, Color("2a1808"))
	var s: Array = PLACES[sel]
	var line := "E  идти сюда" if s[0] in dl else ("туда ведёт дорога через Базар" if s[0] == "registan" else "Закрыто: " + String(s[3]))
	_center(c, line, 590, 20, Color("4a2c14"))


func _center(c, s: String, y: float, size: int, col: Color) -> void:
	c.draw_string(ThemeDB.fallback_font, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, size, col)


func draw(g, c) -> void:
	if open == "":
		return
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.6))
	if open == "map":
		_draw_map(g, c)
		return
	if open == "pause":
		_center(c, "Пауза", 260, 36, Color("f4d03f"))
		var names := ["Играть", "Выйти из игры"]
		for i in 2:
			var r: Rect2 = _buttons()[i]
			c.draw_rect(r, Color("1b1830"))
			c.draw_rect(r, Color("f4d03f") if i == sel else Color("6a5a7a"), false, 3.0)
			c.draw_string(ThemeDB.fallback_font, r.position + Vector2(0, 36), names[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Color.WHITE)
		return
	var list := entries(g)
	c.draw_rect(Rect2(320, 176, 640, 390), Color("151226"))
	c.draw_rect(Rect2(320, 176, 640, 390), Color("a06a3a"), false, 3.0)
	_center(c, "Инвентарь", 214, 24, Color("e8d2a0"))
	for i in maxi(list.size(), COLS * 2):
		var r := _slot(i)
		c.draw_rect(r, Color("221e36"))
		if i >= list.size():
			continue
		var e: Dictionary = list[i]
		var mid := r.get_center()
		if e.has("good"):
			Pix.spr_center(c, g.GOODS[e["good"]]["spr"], mid, 4)
		else:
			Pix.weapon(c, e["spr"], mid + Vector2(-22, 22), -PI / 4.0, 4)
		if e.has("dur"):
			c.draw_string(ThemeDB.fallback_font, r.position + Vector2(6, 84), str(e["dur"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.6))
		if e["on"]:
			c.draw_rect(r, Color("7ee0a0"), false, 3.0)
		if i == sel:
			c.draw_rect(r.grow(3), Color("f4d03f"), false, 3.0)
	if sel < list.size():
		_center(c, list[sel]["name"], 520, 20, Color.WHITE)
	_center(c, "Монеты %d     ножи %d     лепёшки псу %d" % [g.hero.coins, g.hero.knives, g.hero.treats], 550, 15, Color(1, 1, 1, 0.55))
