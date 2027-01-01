extends RefCounted
# Станция вора: одна на навыки, руны и боевые приёмы, сверху вкладки. Открывают стол мастера в логове и Tab
# где угодно: учить можно и не дома. Окно держит сумка под именем "tree" (bag.gd).
const Moves := preload("res://moves.gd")
const Art := preload("res://moves_art.gd")
const Skills := preload("res://skills.gd")
const Talents := preload("res://talents.gd")
const RunePage := preload("res://rune_page.gd")
const Hub := preload("res://hub.gd")
const TABS := ["Навыки", "Руны", "Приёмы"]
const BOX := Rect2(90, 46, 1100, 628)
const TILE := 46.0
const STEP := 53.0
const GAP := 14.0                             # между ветками
const VIEW := Rect2(776, 190, 398, 270)       # где крутится приём
const LEARN := Rect2(776, 590, 398, 48)
const GROW := Rect2(130, 420, 340, 52)        # ещё один слот под руну
# вид оружия: ключ, имя, чем рисовать в показе
const ARMS := [["sabre", "Сабля", "sword"], ["pchak", "Пчак", "pchak"], ["spear", "Копьё", "spear"], ["axe", "Топор", "axe"], ["mace", "Булава", "mace"]]
const FIRST := ["ЛКМ", "C", "ПКМ", "E"]       # внутри категории приёмы стоят по первой кнопке
const GOLD := Color("ffd76a")
const BLUE := Color("7fc4e6")
const FREE_INK := Color("8fe07a")            # приём идёт и без своего оружия

static var tab := 0
static var weapon := "sabre"
static var sel := ""
static var t := 0.0
static var note := ""
static var _thumbs: Texture2D = null


static func show(g, which: int) -> bool:
	Skills.show(g)
	tab = which
	t = 0.0
	note = ""
	RunePage.hold = {}
	RunePage.told = ""
	var w: String = Moves.klass(g.Feats.id(g)) if g.hero != null else ""
	if w != "":
		weapon = w
	sel = ""
	return true


static func tab_box(i: int) -> Rect2:      # его вкладки стоят в общем ряду окна
	return Hub.box(Hub.TREE + i)


static func arm_box(i: int) -> Rect2:
	return Rect2(106, 128 + i * 58, 126, 50)


# колонки по категориям: атаки выбранного оружия, захваты и защита (они идут с любым)
static func groups() -> Array:
	var out := []
	for k in Moves.CATS:
		var list := []
		for b in FIRST:
			list.append_array(Moves.listed(weapon if k[0] == "hit" else "sabre", b).filter(func(id): return Moves.cat(id) == k[0]))
		if not list.is_empty():
			out.append({"cat": k[0], "name": k[1], "ids": list, "cols": maxi(2, ceili(list.size() / 5.0))})
	var wide := -GAP - (STEP - TILE)
	for q in out:
		wide += q["cols"] * STEP + GAP
	var x := 250.0 + maxf(0.0, (506.0 - wide) * 0.5)
	for q in out:
		q["x"] = x
		q["mid"] = x + (q["cols"] * STEP - (STEP - TILE)) * 0.5
		x += q["cols"] * STEP + GAP
	return out


# где на экране плитка каждого приёма
static func tiles() -> Dictionary:
	var out := {}
	for q in groups():
		for i in q["ids"].size():
			out[q["ids"][i]] = Rect2(q["x"] + (i % int(q["cols"])) * STEP, 236.0 + (i / int(q["cols"])) * STEP, TILE, TILE)
	return out


# кадр окна; false — закрыть
static func frame(g, mouse: Vector2, press: bool, dt: float, down := false) -> bool:
	t += dt
	if press:
		for i in TABS.size():
			if tab_box(i).has_point(mouse):
				if tab != i:
					tab = i
					t = 0.0
					note = ""
					g._sfx("ui_move", null, -8.0)
				return true
	if tab == 0:
		return Skills.frame(g, mouse, press, dt)
	if press and not BOX.has_point(mouse):
		return false
	if tab == 1:
		_runes(g, mouse, press, down)
		return true
	var all := tiles()
	if not all.has(sel):
		sel = all.keys()[0] if not all.is_empty() else ""
	if not press:
		return true
	for i in ARMS.size():
		if arm_box(i).has_point(mouse) and not Moves.listed(ARMS[i][0]).is_empty():
			weapon = ARMS[i][0]
			sel = ""
			t = 0.0
			note = ""
			g._sfx("ui_move", null, -8.0)
			return true
	for id in all:
		if (all[id] as Rect2).has_point(mouse):
			sel = id
			g.Guides.did(g, "move")
			t = 0.0
			note = ""
			g._sfx("ui_move", null, -12.0)
			return true
	return true


static func _runes(g, mouse: Vector2, press: bool, down: bool) -> void:
	var bag = g.pause
	if press and GROW.has_point(mouse):
		if g.runes.grow(g):
			note = "Ещё один слот под руну"
		else:
			note = "Все места уже куплены" if g.runes.level >= g.runes.COSTS.size() else "Не хватает монет в сундуке"
		return
	var was: bool = bag.runes_on
	bag.runes_on = true
	var head: bool = RunePage.HEADS[0].has_point(mouse) or RunePage.HEADS[1].has_point(mouse)
	# как в сумке: щелчок или перетащил мышью
	var act: bool = press and not head and not RunePage.grab(g, mouse)
	if not RunePage.hold.is_empty() and not (press or down) and RunePage.let_go(g, mouse):
		act = true
	RunePage.input(bag, g, mouse, act)
	bag.runes_on = was


# ---------- рисунок ----------

static func draw(bag, g, c) -> void:
	if tab == 0:
		Skills.draw(bag, g, c)
	else:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.013, 0.023, 0.03, 0.7))
		bag._inv_bevel(c, BOX.grow(6), 16, Color(0.01, 0.02, 0.02, 0.62), Color(0, 0, 0, 0))
		bag._inv_bevel(c, BOX, 15, bag.PANEL, bag.COPPER)
		bag._inv_label(c, Vector2(900, 90), "очки навыков: %d" % Talents.points, 18, Talents.TINT)
		bag._inv_label(c, Vector2(900, 116), "монеты в сундуке: %d" % g.bank, 18, GOLD)
		bag._inv_label(c, Vector2(1060, 664), "Esc  закрыть", 15, bag.MUTED)
		if tab == 1:
			_draw_runes(bag, g, c)
		else:
			_draw_moves(bag, g, c)


static func _draw_runes(bag, g, c) -> void:
	bag._inv_label(c, Vector2(130, 100), "РУНЫ", 34, bag.IVORY)
	bag._inv_label(c, Vector2(130, 160), "За монеты из сундука вор", 18, bag.SAND)
	bag._inv_label(c, Vector2(130, 186), "получает ещё слот под руну.", 18, bag.SAND)
	bag._inv_label(c, Vector2(130, 230), "Сами руны ставятся справа:", 16, bag.MUTED)
	bag._inv_label(c, Vector2(130, 254), "щёлкни по руне в мешочке.", 16, bag.MUTED)
	var full: bool = g.runes.level >= g.runes.COSTS.size()
	var can: bool = not full and g.bank >= g.runes.COSTS[mini(g.runes.level, g.runes.COSTS.size() - 1)]
	bag._inv_bevel(c, GROW, 8, Color("243e42") if can else bag.SLOT, GOLD if can else bag.STROKE)
	bag._inv_label(c, GROW.position + Vector2(0, 33), "Все места куплены" if full else "Ещё слот за %d монет" % g.runes.COSTS[g.runes.level], 19, GOLD if can else bag.MUTED, GROW.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if note != "":
		bag._inv_label(c, GROW.position + Vector2(0, 84), note, 16, bag.SAND, GROW.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	RunePage.draw(bag, g, c)


static func _cap(bag, c, at: Vector2, key: String, lit: bool) -> float:
	var w := maxf(34.0, 18.0 + key.length() * 13.0)
	bag._inv_bevel(c, Rect2(at, Vector2(w, 30)), 6, GOLD if lit else bag.SLOT, GOLD if lit else bag.STROKE)
	bag._inv_label(c, at + Vector2(0, 21), key, 17, Color("1b1014") if lit else bag.IVORY, w, HORIZONTAL_ALIGNMENT_CENTER)
	return w


static func _thumb(c, id: String, r: Rect2, mod: Color) -> void:
	if _thumbs == null:
		_thumbs = load("res://art/moves/thumbs.png")
	var i: int = int(Art.move(id).get("thumb", 0))
	c.draw_texture_rect_region(_thumbs, r, Rect2((i % 8) * 46, (i / 8) * 46, 46, 46), mod)


static func _draw_moves(bag, g, c) -> void:
	bag._inv_label(c, Vector2(110, 100), "ПРИЁМЫ", 34, bag.IVORY)
	var held: String = Moves.klass(g.Feats.id(g)) if g.hero != null else ""
	for i in ARMS.size():
		var r := arm_box(i)
		var list: Array = Moves.listed(ARMS[i][0])
		var on: bool = weapon == ARMS[i][0]
		bag._inv_bevel(c, r, 7, Color("243e42") if on else bag.SLOT, GOLD if on else bag.STROKE)
		bag._inv_label(c, r.position + Vector2(10, 22), ARMS[i][1], 18, bag.IVORY if not list.is_empty() else bag.MUTED)
		var have: int = list.filter(func(id): return Moves.known.has(id)).size()
		bag._inv_label(c, r.position + Vector2(10, 42), "скоро" if list.is_empty() else "изучено %d из %d" % [have, list.size()], 13, bag.SAND if held == ARMS[i][0] else bag.MUTED)
	bag._inv_label(c, Vector2(110, 440), "Приёмы идут в драке", 14, bag.MUTED)
	bag._inv_label(c, Vector2(110, 460), "со стражей.", 14, bag.MUTED)
	var all := tiles()
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
	# ствол сверху, от него три категории; под названием сказано, нужна ли сабля
	var heads := groups()
	if not heads.is_empty():
		var top := Vector2(503, 140)
		c.draw_circle(top, 11.0, BLUE)
		c.draw_line(Vector2(minf(heads[0]["mid"], top.x), 164), Vector2(maxf(heads[-1]["mid"], top.x), 164), bag.STROKE, 3.0)
		c.draw_line(top + Vector2(0, 10), Vector2(503, 164), bag.STROKE, 3.0)
		for h in heads:
			var mid: float = h["mid"]
			var lit: bool = sel in h["ids"]
			c.draw_line(Vector2(mid, 164), Vector2(mid, 232), GOLD if lit else bag.STROKE, 3.0)
			_cap(bag, c, Vector2(mid - maxf(34.0, 18.0 + String(h["name"]).length() * 13.0) / 2.0, 172), h["name"], lit)
			var free: bool = h["cat"] != "hit"
			var own: String = "без сабли" if free else String(ARMS.filter(func(a): return a[0] == weapon)[0][1]).to_lower()
			bag._inv_label(c, Vector2(mid - 60, 222), "%s · %d" % [own, h["ids"].size()], 14, FREE_INK if free else bag.IVORY, 120.0, HORIZONTAL_ALIGNMENT_CENTER)
	for id in all:
		var r: Rect2 = all[id]
		var have: bool = Moves.known.has(id)
		var over := r.has_point(mouse)
		bag._inv_bevel(c, r.grow(3.0), 6, bag.SLOT, BLUE if id == sel else (GOLD if have else (bag.GLAZE if over else bag.STROKE)))
		_thumb(c, id, r, Color.WHITE if have or id == sel or over else Color(0.36, 0.4, 0.44))
		if id == sel:
			c.draw_rect(r.grow(4.0), BLUE, false, 2.0)
	bag._inv_label(c, Vector2(250, 650), "золотая рамка: изучено    синяя: выбрано    тёмные: откроются с уровнем", 13, bag.MUTED)
	if sel == "" or not all.has(sel):
		return
	_draw_preview(bag, g, c, sel)


static func _draw_preview(bag, g, c, id: String) -> void:
	var m: Dictionary = Art.move(id)
	var frames: Array = m["frames"]
	var total := 600.0
	for q in frames:
		total += float(q[0])
	var left := fmod(t * 1000.0, total)
	var f := 0
	while f < frames.size() - 1 and left >= float(frames[f][0]):
		left -= float(frames[f][0])
		f += 1
	bag._inv_label(c, Vector2(776, 152), m["name"], 24, bag.IVORY, 398.0)
	var x := 776.0
	var keys: Array = m["keys"]
	for i in keys.size():
		var lit: bool = f >= int(keys[i][0]) and (i == keys.size() - 1 or f < int(keys[i + 1][0]))
		var w := _cap(bag, c, Vector2(x, 466), keys[i][1], lit)
		bag._inv_label(c, Vector2(x - 20, 514), keys[i][2], 12, bag.SAND if lit else bag.MUTED, w + 40.0, HORIZONTAL_ALIGNMENT_CENTER)
		x += maxf(w + 26.0, 86.0)
	bag._inv_bevel(c, VIEW, 6, Color("5f4e49"), bag.STROKE)
	var ground := VIEW.end.y - 44.0
	c.draw_rect(Rect2(VIEW.position.x + 2, ground - 6, VIEW.size.x - 4, VIEW.end.y - ground + 4), Color("8a7058"))
	# середина сцены, чтобы бойцы не уезжали из окошка
	var mid := 0.0
	var count := 0
	for k in range(maxi(0, f - 12), mini(frames.size(), f + 13)):
		for a in frames[k][1]:
			mid += float(a[4])
			count += 1
	var o := Vector2(VIEW.get_center().x - mid / maxf(1, count), ground)
	var blade := "sword"
	for a in ARMS:
		if a[0] == weapon:
			blade = a[2]
	for q in frames[f][2]:
		var p := o + Vector2(q[0], q[1])
		if VIEW.grow(-10).has_point(p):
			g.Pix.held(c, "sword", p, float(q[2]))
	var hero_style := "hero"      # показ приёма всегда в обычной одежде вора, что бы на нём ни было (02.01, его слова)
	for a in frames[f][1]:
		var who := int(a[0])
		var style := hero_style if who == 0 else "guard"
		var anim := "mv_" + id + ("f" if who == 2 else "")
		var pos := o + Vector2(a[4], a[5])
		if pos.x < VIEW.position.x + 30 or pos.x > VIEW.end.x - 30:
			continue
		var hand := o + Vector2(a[6], a[7])
		var weapon_now := blade if who == 0 else "sword"
		var skin: Color = Moves.SKIN if who == 0 else g.Rig.STYLES["guard"]["skin"]
		if int(a[9]) == 1 and int(a[10]) == 1:
			g.Pix.held(c, weapon_now, hand, float(a[8]), skin)
		g.Pix.spr(c, "rig:%s:%s:%s" % [style, Moves.DIRS[int(a[2])], anim], pos, 3, int(a[1]), int(a[3]) == 1, Color(1.7, 1.7, 1.7) if int(a[11]) == 1 else Color.WHITE)
		if int(a[9]) == 1 and int(a[10]) == 0:
			g.Pix.held(c, weapon_now, hand, float(a[8]), skin)
	for s in m["sparks"]:
		var age := f - int(s[0])
		if age >= 0 and age < 5:
			var p := o + Vector2(s[1], s[2])
			var r := (6.0 - age) * float(s[3]) * 2.0
			c.draw_line(p - Vector2(r, 0), p + Vector2(r, 0), Color("ffffe6"), 2.0)
			c.draw_line(p - Vector2(0, r), p + Vector2(0, r), Color("ffffe6"), 2.0)
	var needs := []
	if id in Moves.FREE:
		needs.append("Сабля не нужна")
	elif g.hero != null and Moves.klass(g.Feats.id(g)) != m["weapon"]:
		needs.append(Moves.NEED[m["weapon"]])
	if int(m["two"]) == 1:
		needs.append("Нужны два стражника рядом")
	if not needs.is_empty():
		bag._inv_label(c, Vector2(776, 546), ". ".join(needs), 14, FREE_INK if id in Moves.FREE else Color("ffb070"))
	var have: bool = Moves.known.has(id)
	bag._inv_bevel(c, LEARN, 8, Color("243e42") if have else bag.SLOT, GOLD if have else bag.STROKE)
	bag._inv_label(c, LEARN.position + Vector2(0, 31), Moves.why(g, id), 19, GOLD if have else bag.MUTED, LEARN.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if not have and g.Skills.level > 0:
		bag._inv_label(c, Vector2(776, 578), "Сейчас у тебя уровень %d" % g.Skills.level, 14, bag.SAND, 398.0, HORIZONTAL_ALIGNMENT_CENTER)
