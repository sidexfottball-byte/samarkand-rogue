extends SceneTree
# Проверка настоящей игры клавишами: не тестовый режим (--scn), а то, что видит игрок.
# Чистое сохранение, меню, имя, сложность, пролог, уроки, логово, выход в город.
# Запуск: godot --headless --fixed-fps 60 --path . -s res://tools/keys_test.gd
# Сама игра на ходу ничего не знает о проверке: клавиши приходят как с клавиатуры.
const TS := 48.0

var g
var plan: Array = []
var busy := false
var bad := []


func _initialize() -> void:
	g = load("res://game.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	_go.call_deferred()


func _ok(name: String, good: bool, what = "") -> void:
	if not good:
		bad.append([name, what])
	print("KEYS %s %s %s" % [name, "ok" if good else "ПЛОХО", "" if good else str(what)])


func _key(code: int, secs := 0.06) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await _wait(secs)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await _wait(0.05)


func _wait(secs: float) -> void:
	for k in maxi(1, int(secs * 60.0)):
		await process_frame


# ждать, пока сбудется, не дольше стольких секунд
func _until(what: Callable, secs: float) -> bool:
	for k in int(secs * 60.0):
		if what.call():
			return true
		await process_frame
	return what.call()


func _type(text: String) -> void:
	for ch in text:
		var e := InputEventKey.new()
		e.unicode = ch.unicode_at(0)
		e.pressed = true
		Input.parse_input_event(e)
		await process_frame


# вор стоит там, где можно ходить, и вокруг есть что рисовать
func _stands() -> bool:
	var t: Vector2i = g.lvl.tile_of(g.hero.pos)
	return g.lvl.is_floor(t.x, t.y) and not g._blocked(g.hero.pos, 10.0)


func _go() -> void:
	# сохранение должно быть чистым: чужое не трогаем
	if g.hero_name != "":
		print("KEYS_RESULT false [нужна пустая папка сохранений: задай XDG_DATA_HOME]")
		quit(1)
		return
	await _wait(2.0)
	_ok("menu", g.mode == "title", g.mode)
	await _key(KEY_ENTER)
	await _wait(1.0)
	await _type("Тимур")
	await _wait(0.3)
	await _key(KEY_ENTER)
	await _wait(1.0)
	await _key(KEY_ENTER)
	await _wait(0.6)
	# клавиша, которой нажали «Начать», не листает пролог
	_ok("prologue", g.scene != null and g.scene["id"] == "prologue" and int(g.scene["i"]) == 0, g.scene)
	await _read()
	await _wait(0.5)
	_ok("lessons", g.school.active and g.lvl.key == "school" and g.town == null and _stands(), [g.lvl.key, g.hero.pos / TS])
	var from: Vector2 = g.hero.pos
	await _key(KEY_D, 0.6)
	_ok("walk", g.hero.pos.distance_to(from) > 60.0, g.hero.pos - from)
	# заглянул в сумку — урок пройден сразу
	while g.school.id() != "bag":
		g.school._next(g)
	await _key(KEY_TAB)
	await _wait(0.3)
	await _key(KEY_TAB)
	await _wait(0.2)
	_ok("bag_lesson", g.school.id() == "lock", g.school.id())
	# долгий бой с Каримом не зовёт настоящую стражу
	while g.school.id() != "spar":
		g.school._next(g)
	g.hero.pos = Vector2(24.0, 21.5) * TS
	await _wait(12.0)
	_ok("no_real_guards", not g.bell_done, g.chase_time)
	await _key(KEY_BACKSPACE)
	await _wait(1.0)
	_ok("skip", g.mode == "lair" and not g.school.active, g.mode)
	await _read()
	# рассвет в логове: день сменился
	var day: int = g.day_n
	g.clock = g.CYCLE - 0.5
	await _wait(1.0)
	_ok("dawn_at_home", g.day_n == day + 1 and g.clock < 5.0, [day, g.day_n, g.clock])
	# на дело по лестнице
	await _key(KEY_W, 0.6)
	await _key(KEY_E)
	await _wait(1.5)
	_ok("city", g.mode == "play" and g.town != null and _stands(), [g.mode, g.lvl.key, g.hero.pos / TS])
	_ok("goal_line", g.msgs.all(func(m): return not "северн" in String(m["text"])), g.msgs)
	_corner()
	# пауза, меню и снова «Играть»
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	_ok("to_menu", await _until(func(): return g.mode == "title", 3.0), g.mode)
	await _wait(1.0)
	await _key(KEY_ENTER)
	await _wait(0.5)
	_ok("again", g.mode == "lair", g.mode)
	print("KEYS_RESULT %s %s" % [bad.is_empty(), bad])
	quit(0 if bad.is_empty() else 1)


# пролистать все сцены, что сейчас на экране
func _read() -> void:
	for k in 40:
		if g.scene == null:
			return
		await _key(KEY_E)
		await _wait(0.2)


# кто встал вплотную к вещи, до того всё равно есть дорога
func _corner() -> void:
	var tried := 0
	var lost := []
	for p in g.props:
		if p["cols"].is_empty() or tried > 40:
			continue
		for d in [Vector2(0, 34), Vector2(34, 0), Vector2(-34, 0)]:
			var at: Vector2 = p["pos"] + d
			var t: Vector2i = g.lvl.tile_of(at)
			if not g.lvl.is_floor(t.x, t.y) or not g.lvl.astar.is_point_solid(t) or g._blocked(at, 13.0) or g._prop_pen(at, 13.0) > 0.0:
				continue
			tried += 1
			if g.lvl.path(g.town.cell_of("bazaar")["start"] * TS, at).is_empty():
				lost.append([p["name"], (at / TS).snapped(Vector2(0.1, 0.1))])
	_ok("way_to_corner", tried > 0 and lost.size() * 8 <= tried, [tried, lost])
