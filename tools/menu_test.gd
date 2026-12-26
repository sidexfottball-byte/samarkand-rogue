extends SceneTree
# Проверка меню настоящими клавишами и мышью: настройки (меняются, действуют, помнятся), новая игра поверх старой,
# выход посреди вылазки, погони и обыска. Нужна пустая папка сохранений (XDG_DATA_HOME).
# Запуск: godot --headless --fixed-fps 60 --path . -s res://tools/menu_test.gd
# С окном и -- --pics=ПАПКА ещё и снимает экраны.
const Opt := preload("res://options.gd")
const SAVE := "user://save.json"
const OLD := "user://save_old.json"
const BASE := {"name": "Рустам", "runs": 5, "day_n": 4, "bank": 120, "diff": "shadow", "sling_start": true, "clock": 900.0,
	"tutor": {"done": true, "step": 6, "school": true}, "story": {"seen": ["prologue", "school_done", "fence_intro"]}, "seen": ["home", "bazaar"]}
var g
var bad := []
var pics := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			pics = a.substr(7)
	if FileAccess.file_exists(SAVE):
		print("MENU_RESULT false [нужна пустая папка сохранений: задай XDG_DATA_HOME]")
		quit(1)
		return
	_put(BASE)
	change_scene_to_file("res://game.tscn")
	_go.call_deferred()


func _put(d: Dictionary) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))


func _read(path: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return d if d is Dictionary else {}


func _ok(name: String, good: bool, what = "") -> void:
	if not good:
		bad.append([name, what])
	print("MENU %s %s %s" % [name, "ok" if good else "ПЛОХО", "" if good else str(what)])


func _wait(secs: float) -> void:
	for k in maxi(1, int(secs * 60.0)):
		await process_frame
		_film()


# ролик пролога здесь не смотрим: закрываем, дальше идёт та же сцена словами
var films := []
func _film() -> void:
	if is_instance_valid(g) and g.story_video != null:
		films.append(g.story_video.story_id)
		g._finish_movie(false)


func _until(what: Callable, secs: float) -> bool:
	for k in int(secs * 60.0):
		if what.call():
			return true
		await process_frame
		_film()
	return what.call()


func _key(code: int, times := 1, hold := 0.05) -> void:
	for k in times:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = true
		Input.parse_input_event(e)
		await _wait(hold)
		e = e.duplicate()
		e.pressed = false
		Input.parse_input_event(e)
		await _wait(0.05)


func _mouse(at: Vector2, down := true) -> void:
	var p: Vector2 = root.get_final_transform() * at
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	Input.parse_input_event(m)
	await _wait(0.04)
	if not down:
		return
	for on in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = on
		e.position = p
		e.global_position = p
		Input.parse_input_event(e)
		await _wait(0.04)


func _pic(name: String) -> void:
	if pics != "":
		await _wait(0.4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(pics + "/" + name + ".png")


# сцена собралась заново: ждём новую игру
func _boot() -> void:
	var was = g.get_instance_id() if is_instance_valid(g) else 0
	await _until(func(): return current_scene != null and current_scene.is_node_ready() and current_scene.get_instance_id() != was and not current_scene.menu.waiting, 60.0)
	g = current_scene
	await _wait(1.0)


# заново запустить игру с того, что лежит на диске
func _again() -> void:
	Opt.v = Opt.DEFAULTS.duplicate()
	g._restart({})
	await _boot()


func _out_to_city() -> void:
	if g.mode == "title":
		await _key(KEY_ENTER)
		await _until(func(): return g.mode == "lair", 4.0)
	g.dest = "home"
	g._new_run()
	g.scene = null
	g.god = true
	await _wait(0.5)


func _pause() -> void:
	await _key(KEY_ESCAPE)
	await _until(func(): return g.pause._pause_level >= 1.0, 2.0)


func _go() -> void:
	await _boot()
	await _settings()
	await _pausing()
	await _exits()
	await _search()
	await _fresh()
	await _faults()
	print("MENU_RESULT %s %s" % [bad.is_empty(), bad])
	quit(0 if bad.is_empty() else 1)


func _db(bus: String) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))


func _settings() -> void:
	_ok("title", g.mode == "title" and g.hero_name == "Рустам" and g.title_screen.items().size() == 5, [g.mode, g.hero_name])
	await _pic("01_menu")
	await _key(KEY_DOWN, 3)
	await _key(KEY_ENTER)
	await _wait(0.8)
	_ok("open", g.mode == "settings" and g.menu.page == "set", g.mode)
	await _pic("02_ekran")
	# экран: предел кадров и счётчик клавишами
	await _key(KEY_DOWN, 3)
	await _key(KEY_RIGHT, 2)
	_ok("fps", Opt.v["fps"] == 60 and Engine.max_fps == 60, Engine.max_fps)
	await _key(KEY_LEFT, 2)
	_ok("fps_back", Engine.max_fps == 0, Engine.max_fps)
	# графика: лёгкая ступень гасит всё сразу, своя настройка поверх неё зовётся «Своё»
	await _key(KEY_TAB)
	await _key(KEY_DOWN)
	await _key(KEY_LEFT)
	_ok("light_step", Opt.quality() == "light" and not Opt.v["water"] and g.world.material == null and g.light_mat.get_shader_parameter("plain") == 1.0 and g.grade_mat.get_shader_parameter("puffs") == 0.0 and root.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT, Opt.v)
	await _pic("03_grafika")
	await _key(KEY_DOWN, 2)
	await _key(KEY_RIGHT)
	_ok("own", Opt.v["light"] and g.world.material != null and Opt.quality() == "" and Opt.label(Opt.ROWS["picture"][0]) == "Своё", Opt.v)
	# звук: музыка клавишами до нуля, звуки мышью
	await _key(KEY_TAB)
	await _key(KEY_DOWN, 2)
	await _key(KEY_LEFT, 14)
	_ok("music_off", Opt.v["music"] == 0 and AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), Opt.v["music"])
	var before := _db("Sounds")
	var bar: Rect2 = g.menu._bar(2)
	await _mouse(Vector2(bar.position.x + bar.size.x * 0.25, bar.get_center().y))
	_ok("sounds_mouse", Opt.v["sounds"] == 25 and _db("Sounds") < before - 10.0, [Opt.v["sounds"], _db("Sounds")])
	await _pic("04_zvuk")
	# эффекты: вкладка мышью
	await _mouse(g.menu._tab_box(3).get_center())
	await _key(KEY_DOWN)
	await _key(KEY_LEFT)
	_ok("shake_off", g.menu.tab == 3 and Opt.v["shake"] == 0.0, [g.menu.tab, Opt.v["shake"]])
	await _pic("05_effekty")
	await _mouse(g.menu._tab_box(4).get_center())
	await _pic("06_upravlenie")
	# каждая строка управления целиком в своём столбце
	var font := ThemeDB.fallback_font
	var tight := []
	for i in Opt.ACTS.size():
		var b: Rect2 = g.menu.key_box(i)
		if g.menu.KEY_W + font.get_string_size(Opt.ACTS[i][2], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > b.size.x or b.end.y > g.menu.KEYS_BOX.end.y - 28.0 or b.end.x > g.menu.KEYS_BOX.end.x:
			tight.append(Opt.ACTS[i][2])
	_ok("keys_fit", tight.is_empty(), tight)
	await _binds()
	await _key(KEY_ESCAPE)
	await _wait(0.8)
	_ok("closed", g.mode == "title" and g.menu.page == "", [g.mode, g.menu.page])
	# запомнилось и после перезапуска подействовало
	await _again()
	_ok("keys_remembered", Opt.v["keys"] == {"interact": KEY_F, "steal2": KEY_E, "kick": KEY_K, "attack": KEY_L}, Opt.v["keys"])
	_ok("remembered", Opt.v["music"] == 0 and Opt.v["sounds"] == 25 and Opt.v["shake"] == 0.0 and Opt.v["light"] and not Opt.v["water"] and AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and g.grade_mat.get_shader_parameter("puffs") == 0.0, Opt.v)
	# мусор в файле не ломает игру
	var f := FileAccess.open(Opt.PATH, FileAccess.WRITE)
	f.store_string('{"music": "громко", "fps": 7, "sounds": 900, "light": 5, "keys": {"kick": 69, "roll": -1, "bite": "x", "чужое": 70}}')
	f.close()
	Opt.read()
	_ok("junk", Opt.v["music"] == 70 and Opt.v["fps"] == 0 and Opt.v["sounds"] == 100 and Opt.v["light"] == true and Opt.v["keys"].is_empty(), Opt.v)
	Opt.v = Opt.DEFAULTS.duplicate()
	Opt.write()
	Opt.apply(g)


# назначить клавиши: простую, занятую с обменом, запретную, мышь, передумать, вернуть обычные
func _binds() -> void:
	var at := func(act: String) -> Vector2:
		for i in Opt.ACTS.size():
			if Opt.ACTS[i][0] == act:
				return g.menu.key_box(i).get_center()
		return Vector2.ZERO
	await _mouse(at.call("kick"))
	_ok("waits", g.menu.catch == "kick", g.menu.catch)
	await _pic("06b_zhdu")
	await _key(KEY_K)
	_ok("bound", Opt.code("kick") == KEY_K and g.menu.catch == "" and Opt.say("C") == "K", Opt.v["keys"])
	# занятая: сперва предупредит, Esc оставит, второй раз поменяет местами
	await _mouse(at.call("interact"))
	await _key(KEY_F)
	_ok("warns", Opt.code("interact") == KEY_E and not g.menu.clash.is_empty() and "занята" in g.menu.word, g.menu.word)
	await _pic("06c_zanyata")
	await _key(KEY_ESCAPE)
	_ok("kept", Opt.code("interact") == KEY_E and g.menu.catch == "" and g.menu.page == "set")
	await _mouse(at.call("interact"))
	await _key(KEY_F)
	await _key(KEY_ENTER)
	_ok("swapped", Opt.code("interact") == KEY_F and Opt.code("steal2") == KEY_E and Opt.say("Украсть. E    F  торговать") == "Украсть. F    E  торговать", Opt.v["keys"])
	# запретные
	await _mouse(at.call("roll"))
	for k in [KEY_1, KEY_UP, KEY_F11]:
		await _key(k)
	_ok("refused", Opt.code("roll") == KEY_SPACE and g.menu.catch == "roll", g.menu.word)
	await _mouse(at.call("tab"))      # левая кнопка мыши чужому делу не даётся
	_ok("mouse_refused", Opt.code("roll") == KEY_SPACE and g.menu.catch == "roll")
	await _key(KEY_ESCAPE)
	await _mouse(at.call("attack"))
	await _key(KEY_L)
	_ok("attack_key", Opt.code("attack") == KEY_L and Opt.say("ЛКМ") == "L")
	await _pic("06d_svoi")
	# клавишами: строка, Enter, буква; потом вернуть всё обычное и снова поставить
	var mine: Dictionary = Opt.v["keys"]
	await _mouse(g.menu._foot_box(1).get_center())
	_ok("keys_reset", Opt.v["keys"].is_empty() and Opt.code("kick") == KEY_C)
	await _mouse(g.menu._tab_box(4).get_center())
	await _key(KEY_DOWN, 2)
	await _key(KEY_ENTER)
	await _key(KEY_O)
	_ok("by_keys", Opt.code("left") == KEY_O and Opt.say("WASD — идти") == "WOSD — идти", [Opt.v["keys"], Opt.say("WASD — идти")])
	Opt.put("keys", mine)
	Opt.write()


# в городе работают назначенные клавиши, а прежние молчат
func _play_keys() -> void:
	Opt.put("keys", {"interact": KEY_F, "steal2": KEY_E, "kick": KEY_K, "attack": KEY_L, "right": KEY_P})
	var h = g.hero
	var x: float = h.pos.x
	await _key(KEY_D, 1, 0.3)
	_ok("old_key_silent", absf(h.pos.x - x) < 1.0, h.pos.x - x)
	await _key(KEY_P, 1, 0.3)
	_ok("new_key_walks", h.pos.x - x > 20.0, h.pos.x - x)
	h.kick_cd = 0.0
	await _key(KEY_C)
	_ok("kick_old", h.kick_t <= 0.0 and h.kick_cd <= 0.0)
	await _key(KEY_K)
	_ok("kick_new", h.kick_cd > 0.0, h.kick_cd)
	await _wait(1.0)
	await _mouse(Vector2(700, 300))
	_ok("click_no_hit", h.atk_t <= 0.0 and h.atk_cd <= 0.0, [h.atk_t, h.atk_cd])
	await _key(KEY_L)
	_ok("hit_new", h.atk_cd > 0.0, h.atk_cd)
	await _wait(1.0)
	Opt.put("keys", {})


func _pausing() -> void:
	await _out_to_city()
	_ok("city", g.mode == "play" and g.town != null, g.mode)
	await _play_keys()
	await _pause()
	await _pic("07_pauza")
	var t: float = g.time
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	_ok("pause_settings", g.menu.page == "set" and g.pause.is_game_paused(), g.menu.page)
	await _key(KEY_TAB)
	await _pic("08_pauza_nastroyki")
	_ok("stands", is_equal_approx(t, g.time), g.time - t)
	# Esc закрывает настройки, но не паузу
	await _key(KEY_ESCAPE)
	_ok("esc_one_step", g.menu.page == "" and g.pause.open == "pause", [g.menu.page, g.pause.open])
	await _key(KEY_ESCAPE)
	await _wait(0.4)
	_ok("resumed", g.mode == "play" and not g.pause.is_game_paused())


func _exits() -> void:
	# добыча при воре: сначала вопрос, «Остаться» ничего не меняет
	g.hero.coins = 48
	g.hero.bag = [{"id": g.GOODS.keys()[0], "from": ""}, {"id": g.GOODS.keys()[1], "from": ""}]
	g.hero.weapon = {"id": "mace", "dur": 9, "max": 9, "src": ""}
	await _pause()
	await _key(KEY_DOWN, 3)
	await _key(KEY_ENTER)
	await _wait(0.3)
	_ok("warned", g.menu.page == "ask" and "48 монет" in g.menu.ask["text"] and "2 вещи" in g.menu.ask["text"], g.menu.ask)
	await _pic("09_vyhod_dobycha")
	await _key(KEY_ENTER)
	await _wait(0.2)
	_ok("stay", g.menu.page == "" and g.pause.open == "pause" and g.hero.coins == 48, [g.menu.page, g.pause.open])
	await _key(KEY_ESCAPE)
	await _wait(0.4)
	# погоня: выход — это сдаться
	var e = g._enemy("guard", g.hero.pos.x / 48.0 + 3.0, g.hero.pos.y / 48.0, [])
	if not e in g.enemies:
		g.enemies.append(e)
	e.state = "chase"
	var heat: int = g.heat
	g.menu.leave(false)
	_ok("chase_warned", g.menu.page == "ask" and "поймали" in g.menu.ask["text"], g.menu.ask)
	g.pause.open = "pause"
	await _pic("10_vyhod_pogonya")
	await _wait(0.3)
	e.state = "chase"
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	await _until(func(): return g.mode == "title", 3.0)
	_ok("jailed", g.mode == "title" and g.jail != null and g.heat > heat and int(_read(SAVE).get("jail", {}).get("days", 0)) == 2, [g.mode, g.jail, g.heat])
	await _again()
	await _key(KEY_ENTER)
	await _wait(0.5)
	_ok("still_jailed", g.mode == "lair" and g.jail != null, g.jail)
	g.jail = null
	# экран ареста тоже не выход
	await _out_to_city()
	g._arrest("Проверка")
	g._return_to_title_from_pause()
	_ok("arrest_kept", g.jail != null, g.jail)
	g.jail = null
	await _wait(0.5)
	# крестик окна: первый раз спрашивает
	await _key(KEY_ENTER)
	await _wait(0.4)
	await _out_to_city()
	g.hero.coins = 5
	g.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await _wait(0.4)
	_ok("window_close", g.menu.page == "ask" and g.pause.is_game_paused(), g.menu.page)
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	await _wait(0.4)
	g.hero.coins = 0
	g.hero.bag = []
	g._return_to_title_from_pause()


func _search() -> void:
	await _wait(0.5)
	await _key(KEY_ENTER)
	await _wait(0.4)
	g.scene = null
	g.bank = 900
	g._start_inspect()
	await _wait(0.3)
	_ok("search", g.inspect != null and _read(SAVE).get("inspect") is Dictionary, g.inspect)
	await _pause()
	_ok("pause_in_search", g.pause.is_game_paused() and g.inspect != null)
	await _key(KEY_ESCAPE)
	await _wait(0.4)
	await _again()
	await _key(KEY_ENTER)
	await _wait(0.5)
	_ok("search_waits", g.mode == "lair" and g.inspect != null and g.inspect["q"].size() > 0, g.inspect)
	await _key(KEY_ENTER)
	await _wait(0.3)
	_ok("search_answered", g.inspect == null and _read(SAVE).get("inspect") == null, g.inspect)
	g.bank = 120
	g.jail = null
	g._return_to_title_from_pause()


func _fresh() -> void:
	await _wait(0.5)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(0.3)
	_ok("asked", g.menu.page == "ask" and "Рустам" in g.menu.ask["text"], g.menu.ask)
	await _pic("11_novaya_igra")
	await _key(KEY_ESCAPE)
	# дошёл до сложности, выбрал другую и передумал: у Рустама всё по-прежнему
	await _key(KEY_ENTER)
	await _wait(0.3)
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	await _wait(1.0)
	g._name_input("А")
	g._name_input("\n")
	await _wait(0.8)
	await _key(KEY_1)
	await _key(KEY_ESCAPE)
	await _wait(0.8)
	await _key(KEY_ESCAPE)
	await _wait(0.4)
	_ok("changed_mind", g.mode == "title" and g.difficulty == "shadow", [g.mode, g.difficulty])
	await _key(KEY_DOWN)
	_ok("cancel", g.menu.page == "" and g.mode == "title" and g.hero_name == "Рустам")
	await _key(KEY_ENTER)
	await _wait(0.3)
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	await _wait(1.0)
	_ok("name", g.mode == "name", g.mode)
	for ch in "Тимур":
		var e := InputEventKey.new()
		e.unicode = ch.unicode_at(0)
		e.pressed = true
		Input.parse_input_event(e)
		await process_frame
	await _key(KEY_ENTER)
	await _wait(1.0)
	# до «Начать» старая игра цела
	_ok("old_safe", _read(SAVE).get("name") == "Рустам", _read(SAVE).get("name"))
	await _key(KEY_1)
	await _key(KEY_ENTER)
	await _boot()
	_ok("new_hero", g.hero_name == "Тимур" and g.bank == 0 and g.day_n == 1 and g.runs == 0 and g.jail == null and g.difficulty == "pickpocket" and g.scene != null and g.scene["id"] == "prologue", [g.hero_name, g.bank, g.day_n, g.scene])
	_ok("copy", _read(OLD).get("name") == "Рустам" and int(_read(OLD).get("bank", 0)) == 120 and _read(OLD).get("diff") == "shadow" and _read(SAVE).get("name") == "Тимур", _read(OLD).get("name"))
	# вернуть копию: игры меняются местами
	g.scene = null
	g._return_to_title_from_pause()
	await _wait(0.5)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(0.3)
	await _pic("12_vernut_kopiyu")
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	await _boot()
	_ok("swapped", g.mode == "title" and g.hero_name == "Рустам" and g.bank == 120 and _read(OLD).get("name") == "Тимур", [g.mode, g.hero_name, _read(OLD).get("name")])


# порча файла, полный диск и вторая копия игры
func _faults() -> void:
	var DIR := ProjectSettings.globalize_path("user://")
	# PERSIST-06: писать некуда
	await _key(KEY_ENTER)
	await _until(func(): return g.mode == "lair", 4.0)
	g.scene = null
	DirAccess.make_dir_absolute(DIR + "save.json.new")
	g.bank = 71
	g._save()
	g._lair_say("Куплено: мягкие ичиги.")
	_ok("fail_told", g.save_bad and g.lair_msg == g.SAVE_FAIL, g.lair_msg)
	g._return_to_title_from_pause()
	await _wait(0.4)
	_ok("fail_title", g.menu.page == "ask" and g.mode == "title", g.menu.page)
	await _pic("13_ne_zapisalos")
	await _key(KEY_ENTER)
	g.menu.quit_now()
	_ok("fail_quit", g.menu.page == "ask" and int(_read(SAVE).get("bank", 0)) == 120, _read(SAVE).get("bank"))
	await _wait(0.8)
	await _key(KEY_ESCAPE)
	DirAccess.remove_absolute(DIR + "save.json.new")
	g._save()
	_ok("fail_over", not g.save_bad and int(_read(SAVE).get("bank", 0)) == 71, _read(SAVE).get("bank"))
	# PERSIST-07: испорчен один пёс
	var d := _read(SAVE)
	d["pen"] = [{"kind": "dog", "lv": {}}]
	_put(d)
	await _again()
	await _key(KEY_ENTER)
	await _wait(0.8)
	_ok("part_asks", g.save_broken and g.menu.page == "ask" and g.mode == "title" and _read(OLD).get("name") == "Тимур", [g.save_broken, g.menu.page])
	await _pic("14_chast")
	await _key(KEY_UP, 2)
	await _key(KEY_ENTER)
	await _boot()
	_ok("part_back", g.hero_name == "Тимур" and not g.save_broken, g.hero_name)
	# PERSIST-04: есть только копия
	DirAccess.remove_absolute(DIR + "save.json")
	await _again()
	_ok("lone", g.hero_name == "", g.hero_name)
	await _key(KEY_ENTER)
	await _wait(0.8)
	_ok("lone_asks", g.menu.page == "ask" and g.mode == "title", g.menu.page)
	await _pic("15_prezhnyaya")
	await _key(KEY_UP, 2)
	await _key(KEY_ENTER)
	await _boot()
	_ok("lone_back", g.hero_name == "Тимур", g.hero_name)
	# PERSIST-09: выученное в гостях
	g.tutor.tips.away = {"food": true}
	g.tutor.tips.restore({"known": []}, true)
	g._save()
	_ok("tip_saved", "food" in _read(SAVE)["tutor"]["tips"]["known"])
	g.menu.restore_copy()
	_ok("tip_own", g.tutor.tips.away.is_empty())
	await _boot()
	# PERSIST-08: вторая копия ничего не меняла
	Opt.saves = true
	Opt.v["music"] = 70
	Opt.write()
	var f := FileAccess.open(Opt.PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"music": 45, "sounds": 30}))
	f.close()
	Opt.write()
	_ok("opt_kept", int(_read(Opt.PATH)["music"]) == 45, _read(Opt.PATH))
	Opt.v["master"] = 50
	Opt.write()
	_ok("opt_mix", int(_read(Opt.PATH)["music"]) == 45 and int(_read(Opt.PATH)["master"]) == 50 and int(_read(Opt.PATH)["sounds"]) == 30, _read(Opt.PATH))
	Opt.saves = false
	# PERSIST-10
	g.menu.tab = Opt.PAGES.size() - 1
	_ok("hidden_button", g.menu._under(g.menu._foot_box(1).get_center()) == Opt.ACTS.size() + 2 and g.menu._under(g.menu._foot_box(0).get_center()) == Opt.ACTS.size() + 1)
