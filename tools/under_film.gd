extends SceneTree
# Съёмка хода под городом: бот жмёт настоящие клавиши и мышь, вора никто не двигает руками. Бот тот же, что в vaults_test.gd.
# xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 --path . -s res://tools/under_film.gd -- --shot=папка/f.png --wait=99999 --district=city:bazaar --day --part=run|ride|deeps [--way=palace,rich]
const KEYS := {"W": KEY_W, "A": KEY_A, "S": KEY_S, "D": KEY_D, "space": KEY_SPACE, "E": KEY_E, "M": KEY_M}
var g
var V
var shot := ""
var part := "run"
var every := 3
var keep := false
var n := 0
var kept := 0
var K := {"move": Vector2.ZERO, "roll": false, "wall": false, "interact": false, "map": false}
var held := {}


func _initialize() -> void:
	g = load("res://game.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	_film.call_deferred()


func _key(k: String, down: bool) -> void:
	if held.get(k, false) == down:
		return
	held[k] = down
	if k == "rmb":
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_RIGHT
		m.pressed = down
		m.position = root.get_mouse_position()
		Input.parse_input_event(m)
		return
	var e := InputEventKey.new()
	e.keycode = KEYS[k]
	e.physical_keycode = KEYS[k]
	e.pressed = down
	Input.parse_input_event(e)


# желание бота становится нажатиями, дальше живёт сама игра
func _tick(times := 1) -> void:
	for i in times:
		var m: Vector2 = K["move"]
		_key("D", m.x > 0.35)
		_key("A", m.x < -0.35)
		_key("S", m.y > 0.35)
		_key("W", m.y < -0.35)
		_key("space", K["roll"])
		_key("rmb", K["wall"])
		_key("E", K["interact"])
		_key("M", K["map"])
		await process_frame
		for k in ["roll", "interact", "map"]:
			K[k] = false
		if keep and n % every == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(shot.replace(".png", "_%04d.png" % kept))
			kept += 1
		n += 1


func _film() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): shot = a.substr(7)
		if a.begins_with("--part="): part = a.substr(7)
		if a.begins_with("--every="): every = int(a.substr(8))
	V = g.Vaults
	await _tick(30)
	g.pause.open = ""
	V.got["bazaar"] = true
	g.Under.open = {"home": true}
	g.hero.pets = []
	await _tick(60)      # цели за пройденный лаз зачтутся до съёмки
	g.msgs = []
	g.floaters = []
	if part == "run":
		await _run_all()
	elif part == "ride":
		await _ride_all()
	elif part == "deeps":
		await _deeps()
	print("FILM кадров ", kept, " hp ", g.hero.hp, " где ", _loc() if g.houses.on else g.hero.pos / 48.0)
	quit()


# от развилки до рычага и вагонетка
func _run_all() -> void:
	g.Under.enter_at(g, "bazaar", "bazaar")
	var list: Array = V.chain("bazaar")
	var st: Array = V.starts("bazaar")
	var fork: int = V.SETS["bazaar"]["rooms"].size()
	await _tick(40)
	g.msgs = []
	keep = true
	await _go(Vector2(st[fork] + 14.0, 5.0), 400)
	for k in range(fork + 1, list.size() - 1):
		await _go(Vector2(st[k] + 0.6, 4.5), 300)
		var goal: float = st[k + 1] - 1.4
		if list[k] == "hoard":
			await _chest(st[k])
		var ok: bool = await _bars(goal) if list[k] in ["rotbars", "swings"] else await _right(goal, 4.5)
		print("FILM ", list[k], " ", ok, " hp ", g.hero.hp, " кадр ", kept)
	var last: int = st[-1]
	await _go(Vector2(last + 1.0, 4.6), 300)
	await _go(Vector2(last + 5.6, 5.3), 300)
	await _tick(10)
	K["interact"] = true
	await _tick(150)
	await _go(Vector2(last + 10.0, 5.3), 300)
	await _go(Vector2(last + 10.0, 13.3), 300)
	await _go(Vector2(last + 7.8, 13.3), 300)
	K["interact"] = true
	await _tick(420)


# по осыпающимся плитам до островка, сундук, и дальше
func _chest(x0: int) -> void:
	for k in 600:
		if _clear(_loc().x, x0 + 7.6, 4.5, 208.0):
			break
		await _tick()
	await _go(Vector2(x0 + 7.5, 4.4), 200)
	K["move"] = Vector2.UP
	await _tick(2)
	K["roll"] = true
	await _tick(45)
	K["move"] = Vector2.ZERO
	await _go(Vector2(x0 + 7.4, 2.55), 60)
	await _tick(12)
	K["interact"] = true
	await _tick(80)
	for k in 600:
		if _clear(x0 + 7.4, x0 + 15.0, 4.5, 208.0, 0.6) and not _pit(x0 + 7.5, 4.5) and not _pit(x0 + 9.5, 4.5):
			break
		await _tick()
	K["move"] = Vector2.DOWN
	await _tick(2)
	K["roll"] = true
	await _tick(34)


# новые ловушки остальных ходов настоящими нажатиями, сердца не возвращаем до конца комнаты
func _deeps() -> void:
	var U = g.Under
	var keys: Array = U.MAPS.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--way="): keys = Array(a.substr(6).split(","))
	for key in keys:
		U.enter_at(g, key, U.first_of(key))
		await _tick(40)
		var list: Array = V.chain(key)
		for k in list.size():
			if not V.Deeps.ROOMS.has(list[k]):
				continue
			g.hero.hp = g.hero.max_hp
			g.hero.pos = V.at(g, V.starts(key)[k] + 0.7, 4.5)
			await _tick(6)
			var ok: bool = await _right(V.starts(key)[k + 1] - 1.4, 4.5)
			print("FILM ", key, " ", list[k], " ", ok, " hp ", g.hero.hp, "/", g.hero.max_hp)
		K["move"] = Vector2.ZERO
		g.houses.leave(g, Vector2.INF, true)


# логово, карта ходов, вагонетка до мастеров
func _ride_all() -> void:
	g.Under.open["craft"] = true
	g._enter_lair()
	await _tick(60)
	keep = true
	await _tick(20)
	K["map"] = true
	await _tick(70)
	K["move"] = Vector2.RIGHT
	await _tick(3)
	K["move"] = Vector2.ZERO
	await _tick(50)
	K["interact"] = true
	await _tick(560)


# ---------- бот ----------

func _loc() -> Vector2:
	return (g.hero.pos - V.at(g, 0, 0)) / 48.0


func _go(to: Vector2, most := 240) -> bool:
	var goal: Vector2 = V.at(g, to.x, to.y)
	for k in most:
		if g.hero.pos.distance_to(goal) < 5.0:
			break
		K["move"] = g.hero.pos.direction_to(goal)
		await _tick()
	K["move"] = Vector2.ZERO
	return g.hero.pos.distance_to(goal) < 14.0


func _ever(x: float, y: float) -> bool:
	for k in 320:
		for more in [-0.12, 0.26]:
			if V.danger(V.at(g, x + more, y), k * 0.05) != Vector2.INF:
				return true
	return false


func _pit(x: float, y: float) -> bool:
	return g.parkour.at(V.at(g, x, y))


func _clear(x0: float, x1: float, y: float, speed: float, wait := 0.0) -> bool:
	var n := maxi(2, int(absf(x1 - x0) * 48.0 / 4.0))
	for k in n + 1:
		var x := lerpf(x0, x1, float(k) / n)
		var t: float = V.run["t"] + wait + absf(x - x0) * 48.0 / speed
		for more in [-0.06, 0.0, 0.06, 0.12]:
			if V.danger(V.at(g, x, y), t + more) != Vector2.INF:
				return false
	return true


func _right(goal: float, y: float, most := 2600) -> bool:
	var falls := 0
	var hp0: int = g.hero.hp
	for k in most:
		var p := _loc()
		if g.hero.hp < hp0:
			falls += 1
			hp0 = g.hero.hp
			if falls > 3:
				return false
			await _tick(80)
			hp0 = g.hero.hp
			await _go(Vector2(_loc().x, y), 60)
			continue
		if p.x >= goal and g.hero.ride == null and g.hero.roll_t <= 0.0:
			K["move"] = Vector2.ZERO
			return true
		if g.hero.roll_t > 0.0:
			await _tick()
			continue
		if g.Lines.on(g.hero) or g.parkour.lines.any(func(l): return absf(l["a"].y - g.hero.pos.y) < 14.0 and absf(l["a"].x - g.hero.pos.x) < 34.0):
			await _walk_line(p, y)
			continue
		if g.hero.ride != null and g.hero.ride["how"] == "skin":
			# на коже: прыгает на месте, пока впереди не станет чисто, и всегда с Пробелом
			var clear := _clear(p.x + 0.6, p.x + 6.4, y, 330.0, 0.1)
			K["move"] = Vector2.RIGHT if clear else Vector2.ZERO
			K["roll"] = clear and g.hero.ride["t"] > 0.1
			await _tick()
			continue
		if g.hero.ride != null and g.hero.ride["how"] == "shelf":
			K["move"] = Vector2.RIGHT
			await _tick()
			continue
		if g.Hides.near(g).any(func(t): return t["pos"].x > g.hero.pos.x and t["pos"].x < g.hero.pos.x + 90.0):
			K["move"] = Vector2.RIGHT
			await _tick()
			continue
		if not g.Skids.ahead(g, Vector2.RIGHT, 150.0).is_empty():
			# низкая решётка: разбежался и поехал
			var fast: bool = g.hero.run_t >= 0.2
			if not fast and g.Skids.ahead(g, Vector2.RIGHT, 70.0).size() > 0:
				await _go(Vector2(p.x - 1.6, y), 60)
				continue
			K["move"] = Vector2(1.0, clampf((y - p.y) * 2.0, -0.5, 0.5)).normalized()
			K["roll"] = fast and not g.Skids.ahead(g, Vector2.RIGHT).is_empty()
			await _tick()
			continue
		var edge := p.x
		if g.hero.ride == null:
			while edge < p.x + 1.2 and not _pit(edge, y):
				edge += 0.1
		if g.hero.ride != null or edge < p.x + 0.62:
			if g.hero.ride != null and not g.hero.ride["bar"]:
				K["move"] = Vector2.RIGHT
				await _tick()
				continue
			# прыжок: полёт около 0,52 с
			K["move"] = Vector2.ZERO
			if _clear(p.x + 0.6, p.x + 4.6, y, 420.0, 0.1):
				K["move"] = Vector2.RIGHT
				K["roll"] = true
			await _tick()
			continue
		# до следующего спокойного места
		var stop := p.x + 0.3
		while stop < goal and (_ever(stop, y) or V.run["crumbs"].has(Vector2i(int(stop), int(y)))) and not _pit(stop + 0.4, y):
			stop += 0.3
		if absf(p.y - y) > 0.1:
			await _go(Vector2(p.x, y), 30)
		if stop - p.x < 0.35 or _clear(p.x, stop + 0.12, y, 208.0):
			var hp1: int = g.hero.hp
			while _loc().x < stop and g.hero.hp == hp1 and g.hero.roll_t <= 0.0 and not _pit(_loc().x + 0.45, y) and g.Skids.ahead(g, Vector2.RIGHT, 150.0).is_empty():
				K["move"] = Vector2(1.0, clampf((y - _loc().y) * 2.0, -0.5, 0.5)).normalized()
				await _tick()
		else:
			K["move"] = Vector2.ZERO
			await _tick()
	return false


func _walk_line(p: Vector2, y: float) -> void:
	K["wall"] = false
	K["move"] = Vector2.RIGHT
	if _ever(p.x + 0.15, y) or _ever(p.x + 0.3, y):
		var stop := p.x + 0.3
		while _ever(stop, y):
			stop += 0.1
		var here: bool = V.danger(g.hero.pos, V.run["t"] + 0.15) != Vector2.INF
		K["wall"] = _clear(p.x, stop + 0.1, y, 200.0) or _ever(p.x, y)
		if not K["wall"] and not here:
			K["move"] = Vector2.ZERO
	await _tick()
	K["wall"] = false


func _bars(goal: float, most := 2400) -> bool:
	var falls := 0
	var hp0: int = g.hero.hp
	for k in most:
		var h = g.hero
		if h.hp < hp0:
			falls += 1
			K["move"] = Vector2.ZERO
			K["wall"] = false
			await _tick(80)
			hp0 = h.hp
			if falls > 3:
				return false
			continue
		if _loc().x >= goal and h.ride == null and h.roll_t <= 0.0:
			K["move"] = Vector2.ZERO
			K["wall"] = false
			return true
		K["move"] = Vector2(1.0, clampf((4.5 - _loc().y) * 2.0, -0.5, 0.5)).normalized() if h.ride == null else Vector2.RIGHT
		K["wall"] = true
		if g.Acro.on(h) and h.ride.get("good", false) and h.ride["w"] > 0.0 and h.ride["mark"]["at"].x - h.pos.x > 110.0:
			K["wall"] = false
		await _tick()
	return false
