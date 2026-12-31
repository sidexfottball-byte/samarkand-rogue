extends SceneTree
# Клик по окну жителя не бьёт его (31.12): настоящая игра с нажатой мышью. godot --headless --path . -s res://tools/click_test.gd
# Без окна указатель стоит в углу, поэтому первую строчку ответа ставим туда (rows — своё окно, как у сортировщика).
var g
var bad := []


func _initialize() -> void:
	g = load("res://game.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	_go.call_deferred()


func _run(n: int) -> void:
	for k in n:
		g.god = true
		await process_frame


func _btn(b: int, down: bool, at: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = b
	ev.pressed = down
	ev.position = at
	ev.global_position = at
	Input.parse_input_event(ev)


func _key(code: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)


func _go() -> void:
	await _run(5)
	var City = load("res://tools/city_test.gd")
	City.g = g
	City.bad = []
	City._fresh("home")
	g.tutor.finish(g)
	g.live = true
	await _run(20)
	var T = load("res://talk.gd")
	for how in ["opt", "num", "rmb"]:
		var e = g._civ("citizen", "citizen", g.hero.pos + Vector2(60, 0))
		var picked := {"n": 0}
		T.open(g, e, "Проба", "citizen", "Здравствуй.", [{"t": "Купить стройку", "act": func():
			picked["n"] += 1
			return ""}, {"t": "Уйти", "act": func(): return ""}])
		T.on["rows"] = [Rect2(-200, -500, 400, 600), Rect2(900, 600, 10, 10)]
		await _run(20)
		var at := Vector2.ZERO
		var button := MOUSE_BUTTON_RIGHT if how == "rmb" else MOUSE_BUTTON_LEFT
		var hits := 0
		var hp: int = e.hp
		var weapon = g.hero.weapon
		_btn(button, true, at)
		if how == "num":      # окно закрыли цифрой, а мышь ещё держат
			await _run(3)
			_key(KEY_2, true)
			await _run(2)
			_key(KEY_2, false)
		for k in 40:
			await _run(1)
			if g.hero.atk_t > 0.0 or (how == "rmb" and (g.inp["throw"] or g.inp["wall"]) and g.Talk.on == null):
				hits += 1
		_btn(button, false, at)
		for k in 15:
			await _run(1)
			if g.hero.atk_t > 0.0:
				hits += 1
		var open: bool = T.on != null
		if open or hits > 0 or e.hp != hp or how == "opt" and picked["n"] != 1:
			bad.append("%s: открыто %s, выбрано %d, ударов %d" % [how, open, picked["n"], hits])
		# после отпускания удар снова работает
		if how != "rmb":
			_btn(MOUSE_BUTTON_LEFT, true, at)
			var after := 0
			for k in 10:
				await _run(1)
				if g.hero.atk_t > 0.0:
					after += 1
			_btn(MOUSE_BUTTON_LEFT, false, at)
			for k in 10:
				await _run(1)
				if g.hero.atk_t > 0.0:
					after += 1
			if after == 0:
				bad.append("%s: после отпускания удар не работает" % how)
		T.close()
		e.gone = true
		g.enemies.erase(e)
		await _run(30)
	print("CLICK_RESULT ", bad.is_empty(), " ", bad)
	quit()
