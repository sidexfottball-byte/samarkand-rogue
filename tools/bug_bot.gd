extends SceneTree
# Бот-проверщик: играет в настоящую игру клавишами и мышью, жмёт всё подряд и пишет, что сломалось.
# Нейронки внутри нет. Запуск одной части (папка сохранений должна быть пустой, XDG_DATA_HOME):
#   godot --headless --fixed-fps 60 --path . -s res://tools/bug_bot.gd -- --part=bag|city|den|deep|school|walk|house|yard|vault|boss|life|fresh|map|start --seed=1 --secs=120
# Все части сразу: bash tools/bug_bot.sh. Строка «БАГ» — находка: вид, место, подробность. Одинаковые не повторяются.
const TS := 48.0
const SAVE := "user://save.json"
const KEYS := [KEY_E, KEY_E, KEY_E, KEY_F, KEY_SPACE, KEY_SPACE, KEY_Q, KEY_T, KEY_J, KEY_C, KEY_X, KEY_Z, KEY_V, KEY_H, KEY_G, KEY_M, KEY_TAB, KEY_1, KEY_2, KEY_3, KEY_4]
const BASE := {"name": "Бот", "runs": 5, "day_n": 9, "bank": 900, "diff": "shadow", "sling_start": true, "clock": 200.0, "day": true,
	"tutor": {"done": true, "step": 6, "school": true}, "story": {"seen": ["prologue", "school_done", "fence_intro", "seal", "friend"]}, "seen": ["home", "bazaar"]}
var g
var part := "bag"
var secs := 120.0
var rng := RandomNumberGenerator.new()
var found := {}
var trail: Array = []          # последние действия: как повторить
var frames := 0
var last_pos := Vector2.INF
var last_place := ""
var wall_t := 0.0
var still := {}                # житель -> [место, сколько идёт на месте]
var runs := 0
var seen_f := 0
var seen_at := {}              # житель -> где был четверть секунды назад


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="): part = a.substr(7)
		if a.begins_with("--secs="): secs = float(a.substr(7))
		if a.begins_with("--seed="): rng.seed = int(a.substr(7))
	if FileAccess.file_exists(SAVE):
		print("БОТ: нужна пустая папка сохранений (XDG_DATA_HOME)")
		quit(1)
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify(BASE))
	f.close()
	change_scene_to_file("res://game.tscn")
	_go.call_deferred()


func bug(kind: String, what) -> void:
	var id := "%s|%s" % [kind, str(what)]
	if found.has(id):
		found[id] += 1
		return
	found[id] = 1
	print("БАГ %s: %s | место %s %s | перед этим: %s" % [kind, str(what), _place(), (g.hero.pos / TS).snapped(Vector2(0.1, 0.1)), ", ".join(trail.slice(-6))])


func _place() -> String:
	return "%s/%s/%s/%s/%d" % [g.mode, g.lvl.key, g.streets.place, "дом" if g.houses.on else "", g.deep.floor_n if g.lvl.key == "deep" else 0]


func _step(n := 1) -> void:
	for k in n:
		await process_frame
		if not is_instance_valid(g) or g != current_scene:
			g = current_scene
		if g.story_video != null:
			g._finish_movie(false)
		frames += 1
		if g.runs != runs:           # новая вылазка: вора поставили в начало
			runs = g.runs
			last_pos = Vector2.INF
		_look()


func _press(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _key(code: int, n := 3) -> void:
	trail.append(OS.get_keycode_string(code))
	_press(code, true)
	await _step(n)
	_press(code, false)
	await _step(2)


func _mouse(at: Vector2) -> void:
	at = root.get_final_transform() * at       # окно без экрана крошечное, точка задана в мере игры
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)


func _button(which: int, down: bool, at: Vector2) -> void:
	at = root.get_final_transform() * at
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.pressed = down
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)


func _click(at: Vector2, which := MOUSE_BUTTON_LEFT) -> void:
	_mouse(at)
	await _step(1)
	_button(which, true, at)
	await _step(2)
	_button(which, false, at)
	await _step(2)


# ---------- что считается поломкой ----------

func _look() -> void:
	if g.scene != null or g.hero.dead or g.mode not in ["play", "lair"] or g.pause.open != "":
		last_pos = Vector2.INF
		return
	var h = g.hero
	var place := _place()
	if not h.pos.is_finite():
		bug("вор пропал", h.pos)
	# прыжок через полкарты без двери, каната, лестницы и сцены
	if last_pos != Vector2.INF and place == last_place and h.rope == null and h.ride == null and h.dash.is_empty() and h.pounce.is_empty():
		var d: float = h.pos.distance_to(last_pos)
		var way := trail.slice(-5).any(func(q): return ["лаз", "Спуст", "Подн", "Залез", "олод", "окно", "дом "].any(func(w): return w in q))      # сам полез
		if d > 70.0 and not g.school.active and not way and not (g.houses.on and g.houses.home.get("kind", "") in ["vault", "sneak"]):
			bug("телепорт", "%d пикселей за кадр" % (int(d) / 50 * 50))
	last_pos = h.pos
	last_place = place
	# стоит внутри стены
	if g.streets.place == "street" and h.rope == null and h.ride == null and h.hide == null and h.trade == null:
		var t: Vector2i = g.lvl.tile_of(h.pos)
		wall_t = wall_t + 1.0 / 60.0 if g.mode == "play" and not g.lvl.is_floor(t.x, t.y) else 0.0
		if wall_t > 3.0:
			wall_t = 0.0
			bug("вор в стене", t)
	else:
		wall_t = 0.0
	if h.hp > h.max_hp or h.coins < 0 or g.bank < 0:
		bug("числа", [h.hp, h.max_hp, h.coins, g.bank])
	if frames % 15 == 0 and g.mode == "play":
		_people()


# житель хочет идти, а с места не сходит: упёрся
func _people() -> void:
	var kept := {}
	var now := {}
	for e in g.enemies + g.folk.kids + g.folk.walkers:
		if e.dead or e.straw or e.stun > 0.0 or not e.pos.is_finite():
			continue
		if e in g.folk.kids and not e.moving:      # водит или замер в салках
			kept[e] = [e.pos, 0.0]
			continue
		if seen_at.has(e) and frames - seen_f == 15 and g._is_civ(e) and g._in_view(e.pos, 0.0) and e.kb.length() < 20.0 and e.stun <= 0.0:
			var leap: float = e.pos.distance_to(seen_at[e])
			if leap > 62.0: bug("житель дёрнулся", "%s %s на %d %s" % [_who(e), e.state, int(leap) / 20 * 20, (seen_at[e] / TS).snapped(Vector2(0.5, 0.5))])
		now[e] = e.pos
		var was: Array = still.get(e, [e.pos, 0.0])
		var goes: bool = e.moving or e.state in ["investigate", "search", "leave", "walk", "home"] and e.look_t <= 0.0 or e.state == "patrol" and e.wps.size() > 1 and not e.job.has("brain")
		if goes and g._in_view(e.pos, 200.0) and not g._jammed(e) and e.pos.distance_to(was[0]) < 7.0:
			was[1] += 0.25
			if was[1] >= 5.0:
				was[1] = -20.0
				bug("житель упёрся", "%s %s%s у %s" % [_who(e), e.state, " " + str(e.job.get("kind", "")) + " " + str(e.job.get("step", "")) if e.job.has("step") else "", (e.pos / TS).snapped(Vector2(0.5, 0.5))])
		elif goes or was[1] < 0.0:
			was = [e.pos, minf(was[1] + 0.25, 0.0)]
		else:
			was = [e.pos, 0.0]
		kept[e] = was
		var t: Vector2i = g.lvl.tile_of(e.pos)
		if g.streets.place == "street" and not g.lvl.is_floor(t.x, t.y) and e.pos.distance_to(g.hero.pos) < 900.0 and not e.job.has("roof") and not e.job.has("rope") and e.jump <= 0.0:
			bug("житель в стене", "%s у %s" % [_who(e), t])
	still = kept
	seen_at = now
	seen_f = frames


func _who(e) -> String:
	return e.nm if e.nm != "" else (e.type + " " + e.style).strip_edges()


# ---------- части ----------

func _go() -> void:
	for k in 3600:
		await process_frame
		if current_scene != null and current_scene.is_node_ready() and not current_scene.menu.waiting:
			break
	g = current_scene
	await _step(30)
	g._play_from_title()
	await _step(20)
	g.scene = null
	g.god = true
	match part:
		"bag": await _bag()
		"city": await _roam(false)
		"den": await _den()
		"deep": await _roam(true)
		"school": await _school()
		"walk": await _walk()
		"house": await _rooms()
		"yard": await _yard()
		"vault": await _halls("vault")
		"boss": await _halls("boss")
		"fresh": await _fresh()
		"map": await _map()
		"start": await _start()
		"life":                       # без бессмертия: ранят, ловят, сажают
			g.god = false
			await _roam(false)
	print("БОТ часть %s: кадров %d, видов поломок %d" % [part, frames, found.size()])
	for id in found:
		if found[id] > 1:
			print("  %d раз: %s" % [found[id], id])
	quit(0)


func _sum() -> Dictionary:
	var h = g.hero
	var out := {}
	var add := func(k): out[k] = int(out.get(k, 0)) + 1
	if h.weapon != null: add.call("w:%s:%d" % [h.weapon["id"], int(h.weapon["dur"])])
	for it in h.inv:
		add.call("%s:%s:%d" % ["w" if it["k"] == "weapon" else "f", it["id"], int(it.get("dur", 0))])
	for it in h.bag: add.call("l:" + String(it["id"]))
	for id in g.clothes_own: add.call("c:" + String(id))
	for id in g.runes.bag:
		for k in int(g.runes.bag[id]): add.call("r:" + String(id))
	for id in g.runes.body: add.call("r:" + String(id))
	for w in g.runes.arms if "arms" in g.runes else {}:
		for id in g.runes.arms[w]: add.call("r:" + String(id))
	return out


# сумка: таскает вещи куда попало, ничего не должно пропасть или раздвоиться
func _bag() -> void:
	g.dest = "home"
	g._new_run()
	g.scene = null
	await _step(40)
	var h = g.hero
	h.weapon = {"id": "sabre", "dur": 20, "max": 30, "src": ""}
	h.inv = [{"k": "weapon", "id": "axe", "dur": 9, "max": 25, "src": ""}, {"k": "weapon", "id": "spear", "dur": 7, "max": 12, "src": ""}]
	for id in ["samsa", "non", "non", "samsa"]:
		h.inv.append({"k": "food", "id": id, "bad": false})
	h.bag = [{"id": "atlas", "from": "Лавка"}, {"id": "atlas", "from": "Лавка"}]
	g.clothes_own = ["mail", "leather", "doppi"]
	g.pause.Carry.packed = ["leather"]
	g.worn = {"body": "mail", "head": "doppi"}
	await _key(KEY_TAB)
	if g.pause.open != "inv":
		bug("сумка не открылась", g.pause.open)
		return
	var B = g.pause
	var C = B.Carry
	var spots: Array = [C.ARM.get_center(), C.HEAD.get_center(), C.BODY.get_center(), C.PACK.get_center(), C.MEAL.get_center(), Vector2(520, 300), B.Runes.HEADS[0].get_center(), B.Runes.HEADS[1].get_center()]
	for i in 24: spots.append(B._inventory_slot(i).get_center())
	for k in int(secs * 4.0):
		if B.open != "inv":
			await _key(KEY_TAB)
			continue
		var before := _sum()
		var a: Vector2 = spots[rng.randi() % spots.size()]
		var b: Vector2 = spots[rng.randi() % spots.size()]
		match rng.randi() % 7:
			0, 1, 2:
				trail.append("тащу %s на %s" % [a, b])
				_mouse(a)
				await _step(1)
				_button(MOUSE_BUTTON_LEFT, true, a)
				await _step(2)
				_mouse(a.lerp(b, 0.5))
				await _step(1)
				_mouse(b)
				await _step(1)
				_button(MOUSE_BUTTON_LEFT, false, b)
				await _step(2)
			3, 4:
				trail.append("щёлк %s" % a)
				await _click(a)
			5:
				trail.append("колесо")
				B.scroll_inventory(1 if rng.randf() < 0.5 else -1, a)
				await _step(2)
			6:
				trail.append("Tab туда и обратно")
				await _key(KEY_TAB)
				await _key(KEY_TAB)
		_bag_ok(before)


func _bag_ok(before: Dictionary) -> void:
	var B = g.pause
	var now := _sum()
	if now != before:
		var diff := []
		for id in before.merged(now):
			var n: int = int(now.get(id, 0)) - int(before.get(id, 0))
			if n != 0: diff.append("%s %+d" % [id, n])
		bug("сумка: вещи изменились", diff)
	if B.open != "inv" or B.runes_on: return
	var list: Array = B.entries(g)
	var l: Dictionary = B._inventory_layout(list)
	if l["at"].size() + 1 + (1 if l["meal"] >= 0 else 0) != list.size():
		bug("сумка: вещь не видно", [l["at"].size(), list.size()])
	for n in l["at"]:
		if n / B.INV_CELLS > l["page_max"]:
			bug("сумка: вещь за последней страницей", n)


# бродит, жмёт, открывает и закрывает окна
func _roam(deep: bool) -> void:
	g.dest = ["home", "bazaar", "registan", "mahalla", "craft", "slums", "caravan", "village"][rng.randi() % 8]
	g._new_run()
	g.scene = null
	await _step(60)
	if deep:
		g.deep.enter(g)
		await _step(60)
	var till := frames + int(secs * 60.0)
	var held := [KEY_W, KEY_A, KEY_S, KEY_D]
	while frames < till:
		if g.mode not in ["play", "lair"]:
			await _key(KEY_ENTER)
			await _step(30)
			if g.mode not in ["play", "lair"]: await _key(KEY_E)
		if g.mode == "lair":
			g.scene = null
			g._new_run()
			g.scene = null
			await _step(40)
			if deep: g.deep.enter(g)
		var d: int = held[rng.randi() % 4]
		var d2: int = held[rng.randi() % 4]
		trail.append("иду " + OS.get_keycode_string(d) + OS.get_keycode_string(d2))
		_mouse(Vector2(rng.randf_range(100, 1180), rng.randf_range(80, 640)))
		var from: Vector2 = g.hero.pos
		_press(d, true)
		if d2 != d: _press(d2, true)
		await _step(rng.randi_range(10, 90))
		_press(d, false)
		_press(d2, false)
		match rng.randi() % 5:
			0, 1: await _key(KEYS[rng.randi() % KEYS.size()])
			2:
				trail.append("ЛКМ")
				await _click(Vector2(rng.randf_range(100, 1180), rng.randf_range(80, 640)))
			3:
				trail.append("ПКМ")
				await _click(Vector2(rng.randf_range(100, 1180), rng.randf_range(80, 640)), MOUSE_BUTTON_RIGHT)
		if from.distance_to(g.hero.pos) < 1.0 and rng.randf() < 0.3:
			await _free()


# стоит на месте: закрыть окна и попробовать уйти во все стороны
func _free() -> void:
	for k in 8:
		if g.pause.open == "" and g.scene == null and g.hero.trade == null and g.hero.sell == null: break
		await _key(KEY_ESCAPE)
		if g.pause.is_game_paused(): await _key(KEY_ESCAPE)
		if g.scene != null: await _key(KEY_E)
		await _step(20)
	if g.mode != "play" or g.hero.dead: return
	if g.scene != null or g.pause.open != "" or g.hero.trade != null or g.hero.sell != null:
		bug("окно не закрывается", [g.pause.open, g.scene["id"] if g.scene != null else "", g.hero.trade != null, g.hero.sell != null])
		g.scene = null
		return
	if g.hero.hide != null: await _key(KEY_E)
	for round in 6:
		if g.mode != "play" or g.hero.dead: return
		for k in [KEY_W, KEY_D, KEY_S, KEY_A]:
			var from: Vector2 = g.streets.pos if g.streets.place != "street" else g.hero.pos
			_press(k, true)
			await _step(25)
			_press(k, false)
			var now: Vector2 = g.streets.pos if g.streets.place != "street" else g.hero.pos
			if from.distance_to(now) > 4.0: return
		await _step(120)
	bug("вор застрял", [g.hero.hide != null, g.hero.rope != null, g.hero.faint_t > 0.0, g.streets.place])
	g._new_run()
	g.scene = null


# логово: обойти, у каждой вещи нажать E и закрыть
func _den() -> void:
	await _step(60)
	var till := frames + int(secs * 60.0)
	while frames < till:
		if g.mode != "lair":
			g._enter_lair()
			g.scene = null
			await _step(30)
		var list: Array = g.den.objects(g)
		if list.is_empty():
			bug("логово пустое", 0)
			return
		var o: Dictionary = list[rng.randi() % list.size()]
		for k in 30:
			var at: Vector2 = o["pos"] + Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60))
			if g.den.can_stand(at):
				g.den.pos = at
				break
		trail.append("у «%s»" % o.get("label", o.get("id", "?")))
		await _step(4)
		for k in rng.randi_range(1, 5):
			var c: int = [KEY_E, KEY_E, KEY_E, KEY_F, KEY_SPACE, KEY_ENTER, KEY_DOWN, KEY_UP, KEY_Q, KEY_B, KEY_1, KEY_2, KEY_W, KEY_A, KEY_S, KEY_D, KEY_TAB, KEY_M][rng.randi() % 18]
			await _key(c)
			await _step(6)
			if rng.randf() < 0.4: await _click(Vector2(rng.randf_range(100, 1180), rng.randf_range(80, 640)))
		for k in 8:
			if g.scene == null and g.pause.open == "": break
			await _key(KEY_ESCAPE if k % 2 == 0 else KEY_E)
			await _step(10)
		if g.pause.is_game_paused(): await _key(KEY_ESCAPE)
		await _step(20)
		if g.mode == "lair" and not g.den.can_stand(g.den.pos):
			bug("логово: вор в стене", (g.den.pos / TS).snapped(Vector2(0.5, 0.5)))


# обучение: в каждом уроке побродить и понажимать, смотрим на людей
func _school() -> void:
	g.school.start(g)
	await _step(60)
	var steps := 0
	while g.school.active and steps < 60:
		var id: String = g.school.id()
		trail.append("урок " + id)
		var till := frames + int(60.0 * maxf(8.0, secs / 25.0))
		while frames < till and g.school.active and g.school.id() == id:
			await _amble()
		if not g.school.active: break
		if g.school.id() == id: g.school._next(g)
		steps += 1


func _amble() -> void:
	var held := [KEY_W, KEY_A, KEY_S, KEY_D]
	var d: int = held[rng.randi() % 4]
	var d2: int = held[rng.randi() % 4]
	trail.append("иду " + OS.get_keycode_string(d) + OS.get_keycode_string(d2))
	_press(d, true)
	if d2 != d: _press(d2, true)
	await _step(rng.randi_range(10, 60))
	_press(d, false)
	_press(d2, false)
	if rng.randf() < 0.5:
		await _key([KEY_E, KEY_SPACE, KEY_F, KEY_Z, KEY_V, KEY_Q][rng.randi() % 6])


# весь город: встать у двери, прилавка, человека или вещи и понажимать
func _walk() -> void:
	var till := frames + int(secs * 60.0)
	var places := ["home", "bazaar", "registan", "mahalla", "craft", "slums", "caravan", "village", "shahizinda", "palace", "koksaray", "gur", "bibi", "observatory", "rich", "oldgrave"]
	var n := rng.randi() % places.size()
	while frames < till:
		g.dest = places[n % places.size()]
		n += 1
		g._new_run()
		g.scene = null
		await _step(40)
		var stop := frames + 60 * 28
		while frames < stop and g.mode == "play" and g.streets.place == "street" and not g.houses.on and g.lvl.key != "deep":
			await _near()
			await _amble()
			await _busy()
		if g.houses.on:
			await _house_in(8)
		await _free()


# встать рядом с чем-нибудь, что можно тронуть
func _near() -> void:
	var list: Array = g.props.filter(func(p): return not p["taken"] and p["kind"] != "deco")
	for e in g.enemies:
		if not e.dead and g._is_civ(e): list.append({"pos": e.pos, "name": "житель " + e.style})
	if list.is_empty(): return
	var p: Dictionary = list[rng.randi() % list.size()]
	for k in 30:
		var at: Vector2 = p["pos"] + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(26.0, 70.0)
		if not g._blocked(at, 14.0) and g._prop_pen(at, 14.0) <= 0.0 and not g.parkour.at(at):
			if g.hero.ride != null or g.hero.rope != null or g.hero.hide != null: return
			g.hero.pos = at
			last_pos = Vector2.INF
			seen_at = {}
			trail.append("у «%s»" % p.get("label", p.get("name", "?")))
			await _step(3)
			return


# нажать, что предлагают, пощёлкать по окну и закрыть его
func _busy() -> void:
	for k in rng.randi_range(1, 4):
		await _key([KEY_E, KEY_E, KEY_F, KEY_ENTER, KEY_DOWN, KEY_Q, KEY_1, KEY_2][rng.randi() % 8])
		await _step(8)
		if rng.randf() < 0.5: await _click(Vector2(rng.randf_range(100, 1180), rng.randf_range(80, 690)))
	for k in 10:
		if g.Talk.on == null and g.hero.trade == null and g.hero.sell == null and g.pause.open == "" and g.scene == null and g.inspect == null: return
		await _key(KEY_ESCAPE if k % 2 == 0 else KEY_ENTER)
		await _step(8)
	bug("окно не закрылось", [g.Talk.on != null, g.hero.trade != null, g.hero.sell != null, g.pause.open, g.scene != null, g.inspect != null])
	g.Talk.close()
	g.hero.trade = null
	g.hero.sell = null
	g.pause.open = ""
	g.inspect = null


# пожить внутри дома, пещеры или зала
func _house_in(turns: int) -> void:
	for k in turns:
		if not g.houses.on or g.mode != "play" or g.hero.dead: return
		if rng.randf() < 0.6: await _near()
		await _amble()
		await _busy()
		if rng.randf() < 0.3: await _click(Vector2(rng.randf_range(100, 1180), rng.randf_range(80, 640)))


func _out() -> void:
	if g.houses.on:
		g.houses.leave(g)
		last_pos = Vector2.INF
		await _step(20)
		if g.houses.on: bug("из дома не выйти", g.houses.home.get("kind", "?"))
	var t: Vector2i = g.lvl.tile_of(g.hero.pos)
	if g.mode == "play" and g.streets.place == "street" and not g.lvl.is_floor(t.x, t.y):
		bug("вышел в стену", t)


# дома всех видов подряд
func _rooms() -> void:
	g._new_run()
	g.scene = null
	await _step(60)
	var by := {}
	for d in g.houses.doors:
		if not d["kind"] in ["mine", "guild", "roofs"]:
			by[d["kind"]] = by.get(d["kind"], []) + [d]
	var till := frames + int(secs * 60.0)
	var n := 0
	while frames < till:
		if g.mode != "play" or g.town == null:
			g.scene = null
			g._new_run()
			g.scene = null
			await _step(40)
		var kind: String = by.keys()[n % by.size()]
		n += 1
		var d: Dictionary = by[kind][rng.randi() % by[kind].size()]
		trail.append("дом %s %s" % [kind, d["id"]])
		g.houses.enter(g, d)
		last_pos = Vector2.INF
		await _step(20)
		if g.Talk.on != null: g.Talk.close()
		await _house_in(14)
		await _out()


# купить дом, строить, ломать, торговать
func _yard() -> void:
	var Y = load("res://yard.gd")
	g._new_run()
	g.scene = null
	await _step(60)
	var till := frames + int(secs * 60.0)
	while frames < till:
		if g.mode != "play" or g.town == null:
			g.scene = null
			g._new_run()
			g.scene = null
			await _step(40)
		g.bank = 9000
		for r in Y.res: Y.res[r] = 200
		var list: Array = g.houses.doors.filter(func(d): return d["kind"] == "mine")
		if Y.lots.is_empty(): Y._buy(g, list[rng.randi() % list.size()])
		var own: Array = list.filter(func(d): return d["id"] == Y.lots[0]["id"])
		if own.is_empty():
			bug("купленный дом пропал", Y.lots[0]["id"])
			return
		g.houses.enter(g, own[0])
		last_pos = Vector2.INF
		await _step(20)
		if not g.houses.on:
			bug("в свой дом не войти", own[0]["id"])
			return
		for k in 12:
			if not g.houses.on: break
			if rng.randf() < 0.6:
				trail.append("стройка")
				await _key(KEY_B)
				for q in rng.randi_range(2, 8):
					match rng.randi() % 5:
						0: await _key([KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6][rng.randi() % 6])
						1: await _key(KEY_Q)
						2: await _click(Vector2(rng.randf_range(100, 1180), rng.randf_range(80, 700)), MOUSE_BUTTON_RIGHT)
						_: await _click(Vector2(rng.randf_range(100, 1180), rng.randf_range(80, 700)))
				if Y.building: await _key(KEY_B)
				if Y.building: bug("стройка не закрылась", 0)
				Y.building = false
				var t: Vector2i = g.lvl.tile_of(g.hero.pos)
				if g._blocked(g.hero.pos, 6.0): bug("вора застроили", t)
			await _house_in(2)
		for r in Y.res:
			if Y.res[r] < 0: bug("материал меньше нуля", [r, Y.res[r]])
		await _out()


# старые лазы и залы боссов: походить, подраться, выйти
func _halls(what: String) -> void:
	var K = load("res://%s.gd" % ("vaults" if what == "vault" else "bosses"))
	var keys: Array = (K.SETS if what == "vault" else K.LIST).keys()
	g._new_run()
	g.scene = null
	await _step(60)
	var till := frames + int(secs * 60.0)
	var n := rng.randi() % keys.size()
	while frames < till:
		if g.mode != "play" or g.town == null:
			g.scene = null
			g._new_run()
			g.scene = null
			await _step(40)
		var key: String = keys[n % keys.size()]
		n += 1
		trail.append("%s %s" % [what, key])
		K.go(g, key, g.hero.pos)
		last_pos = Vector2.INF
		await _step(20)
		if not g.houses.on: bug("внутрь не попасть", what + " " + key)
		var stop := frames + 60 * 45
		while frames < stop and g.houses.on and g.mode == "play" and not g.hero.dead:
			await _amble()
			if what == "boss":
				for e in g.enemies:
					if not e.dead and e.pos.distance_to(g.hero.pos) > 90.0 and rng.randf() < 0.3: g.inp["aim"] = e.pos
				await _click(Vector2(rng.randf_range(300, 980), rng.randf_range(150, 600)))
			elif rng.randf() < 0.3:
				await _near()
			if g.Talk.on != null: await _busy()
		await _out()


# ущелье, голубятня, оба стелса: войти, пожить, поставить в случайное место, выйти
func _fresh() -> void:
	g._new_run()
	g.scene = null
	g.Road.whole = true
	await _step(60)
	var till := frames + int(secs * 60.0)
	var n := rng.randi() % 5
	while frames < till:
		if g.mode != "play" or g.town == null:
			g.scene = null
			g._new_run()
			g.scene = null
			await _step(40)
		var way: String = ["village", "craft", "doves", "feast", "garden"][n % 5]
		n += 1
		trail.append("новое место " + way)
		var back: Vector2 = g.hero.pos
		match way:
			"village", "craft": g.Siab.go(g, way, back)
			"doves": g.Doves.go(g, back)
			_: g.Sneaks.go(g, way, back)
		last_pos = Vector2.INF
		await _step(20)
		if not g.houses.on: bug("внутрь не попасть", way)
		if way in ["village", "craft"] and rng.randf() < 0.6: g.Siab.hook = true
		var stop := frames + 60 * 60
		var stuck := 0
		while frames < stop and g.houses.on and g.mode == "play" and not g.hero.dead:
			if g.Doves.on(g): g.hero.coins = maxi(g.hero.coins, 50)
			if way in ["village", "craft"] and rng.randf() < 0.12:
				var q: Vector2 = g.Siab.at(g, rng.randf_range(2, 52), rng.randf_range(2, 52))
				if not g._blocked(q, 14.0) and g.Siab.ch(g, q) != "o" and g.hero.ride == null:
					g.hero.pos = q
					g.Siab.S["last"] = q
					last_pos = Vector2.INF
					trail.append("в ущелье у %s (%s)" % [(q / TS - Vector2(g.houses.plan.vault_at)).snapped(Vector2(0.1, 0.1)), g.Siab.ch(g, q)])
			elif rng.randf() < 0.3: await _near()
			var was: Vector2 = g.hero.pos
			await _amble()
			if rng.randf() < 0.3: await _click(Vector2(rng.randf_range(100, 1180), rng.randf_range(80, 640)), MOUSE_BUTTON_RIGHT if rng.randf() < 0.5 else MOUSE_BUTTON_LEFT)
			if rng.randf() < 0.4 or g.Talk.on != null: await _busy()
			if g.houses.on and (g.Siab.on(g) or g.Sneaks.on(g) or g.Doves.on(g)) and g.Talk.on == null and not g.Fishing.on(g) and was.distance_to(g.hero.pos) < 1.0:
				stuck += 1
				if stuck == 14: bug("новое место: вор стоит", [way, (g.hero.pos / TS - Vector2(g.houses.plan.vault_at)).snapped(Vector2(0.1, 0.1)), g.hero.hide != null])
			else: stuck = 0
			if g.houses.on and g._blocked(g.hero.pos, 4.0) and g.hero.ride == null and g.hero.hide == null and not g.Siab.on(g):
				bug("новое место: вор в стене", [way, (g.hero.pos / TS - Vector2(g.houses.plan.vault_at)).snapped(Vector2(0.5, 0.5))])
		await _out()
		if g.mode == "play" and not g.hero.dead:
			await _amble()
			var from: Vector2 = g.hero.pos
			await _free()


# карта и её страницы: Q добыча, R сила, щелчки, стрелки; деньги и вещи не должны меняться сами
func _map() -> void:
	g._new_run()
	g.scene = null
	await _step(60)
	var till := frames + int(secs * 60.0)
	while frames < till:
		if g.mode != "play" or g.hero.dead:
			g._new_run()
			g.scene = null
			await _step(40)
		g.Road.whole = rng.randf() < 0.5
		g.Road.step = rng.randi_range(1, 6)
		await _key(KEY_M)
		await _step(4)
		if g.pause.open == "":
			await _amble()
			continue
		var before := [_sum(), g.hero.coins, g.bank]
		for k in rng.randi_range(3, 14):
			match rng.randi() % 5:
				0: await _key([KEY_Q, KEY_R][rng.randi() % 2])
				1: await _key([KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_W, KEY_S][rng.randi() % 6])
				2: await _key([KEY_ENTER, KEY_E, KEY_SPACE, KEY_1, KEY_2, KEY_3][rng.randi() % 6])
				_: await _click(Vector2(rng.randf_range(20, 1260), rng.randf_range(20, 700)))
		if [_sum(), g.hero.coins, g.bank] != before and g.pause.open != "": bug("карта меняет вещи", [before[1], g.hero.coins, before[2], g.bank])
		for k in 6:
			if g.pause.open == "" and not g.pause.is_game_paused(): break
			await _key(KEY_ESCAPE)
		if g.pause.open != "": bug("карта не закрылась", g.pause.open)
		await _amble()


# новая игра с воротами: у каждого шага обойти город и потрогать стражу
func _start() -> void:
	var till := frames + int(secs * 60.0)
	g.Road.whole = false
	var n := rng.randi() % 6
	while frames < till:
		g.Road.whole = false
		g.Road.step = n % 6 + 1
		n += 1
		trail.append("шаг %d" % g.Road.step)
		g.dest = "home"
		g._new_run()
		g.scene = null
		await _step(40)
		var stop := frames + 60 * 40
		while frames < stop and g.mode == "play" and not g.hero.dead and not g.houses.on:
			await _near()
			await _amble()
			await _busy()
		if g.houses.on: await _house_in(4)
		await _free()
