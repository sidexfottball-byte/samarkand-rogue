extends RefCounted
# Инвентарь (I или Tab) и пауза (Esc). Пока открыто, игра стоит.
# Украденное оружие и еда лежат в hero.inv; донёс до логова — остаётся с вором.

const Pix = preload("res://pix.gd")
const CAP := 10          # столько вещей помещается
const COLS := 6

var open := ""           # "" | "inv" | "pause"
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
	var tab: bool = g.mode == "play" and h.trade == null and g._jp(KEY_TAB)
	if g._jp(KEY_I) or tab:
		toggle("inv")
	if open == "":
		return false
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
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
	var go: bool = g._jp(KEY_E) or g._jp(KEY_ENTER)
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


func _center(c, s: String, y: float, size: int, col: Color) -> void:
	c.draw_string(ThemeDB.fallback_font, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, size, col)


func draw(g, c) -> void:
	if open == "":
		return
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.6))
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
