extends SceneTree
# Игра по сети: две настоящие копии рядом. Хозяин открывает город из паузы, гость находит его в списке и заходит,
# оба ходят клавишами, потом сверяют, где кто стоит. Запуск двух копий и сверка: tools/net_check.sh
#   godot --path . -s res://tools/net_test.gd -- --role=host|guest|junk [--pics=ПАПКА]
# Время здесь настоящее (без --fixed-fps): копии должны жить в одном темпе.
const SAVE := "user://save.json"
const HOST_SAVE := {"name": "Рустам", "runs": 5, "day_n": 4, "bank": 120, "diff": "shadow", "sling_start": true, "clock": 300.0,
	"tutor": {"done": true, "step": 6, "school": true}, "story": {"seen": ["prologue", "school_done", "fence_intro"]}, "seen": ["home", "bazaar"]}
const GUEST_SAVE := {"name": "Тимур", "runs": 2, "day_n": 9, "bank": 77, "diff": "pickpocket", "sling_start": true, "clock": 900.0,
	"tutor": {"done": true, "step": 6, "school": true}, "story": {"seen": ["prologue", "school_done"]}, "seen": ["home"]}
var g
var who := ""
var pics := ""
var bad := []
var shots := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--role="):
			who = a.substr(7)
		if a.begins_with("--pics="):
			pics = a.substr(7)
	if who == "junk":
		_junk.call_deferred()
		return
	if FileAccess.file_exists(SAVE):
		print("NET_RESULT false [нужна пустая папка сохранений: задай XDG_DATA_HOME]")
		quit(1)
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify(HOST_SAVE if who == "host" else GUEST_SAVE))
	f.close()
	change_scene_to_file("res://game.tscn")
	_go.call_deferred()


func _ok(name: String, good: bool, what = "") -> void:
	if not good:
		bad.append([name, what])
	print("NET %s %s %s %s" % [who, name, "ok" if good else "ПЛОХО", "" if good else str(what)])


func _wait(secs: float) -> void:
	await create_timer(secs).timeout


func _until(what: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000)
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		await process_frame
	return what.call()


func _press(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


# столько кадров клавиша видна игре и на медленной машине
func _key(code: int) -> void:
	_press(code, true)
	for k in 3:
		await process_frame
	_press(code, false)
	for k in 3:
		await process_frame


func _hold(codes: Array, secs: float) -> void:
	for c in codes:
		_press(c, true)
	await _wait(secs)
	for c in codes:
		_press(c, false)


func _boot(was: int) -> void:
	await _until(func(): return current_scene != null and current_scene.is_node_ready() and current_scene.get_instance_id() != was and not current_scene.menu.waiting, 90.0)
	g = current_scene
	await _wait(1.0)


func _pick(text: String) -> bool:
	for i in g.menu.ask["items"].size():
		if text in String(g.menu.ask["items"][i][0]):
			while int(g.menu.ask["sel"]) != i:
				await _key(KEY_UP)
			await _until(func(): return g.menu.level > 0.7, 3.0)
			await _key(KEY_ENTER)
			return true
	return false


func _go() -> void:
	await _boot(0)
	if who == "host":
		await _host()
	else:
		await _guest()
	print("NET_RESULT %s %s %s" % [who, bad.is_empty(), bad])
	quit(0 if bad.is_empty() else 1)


# вор и друг стоят: печатаем обоих, сверит net_check.sh
func _stand(tag: String) -> void:
	await _wait(1.5)
	var gh = g.net.ghost
	print("NET_AT %s %s me %d %d friend %d %d" % [who, tag, roundi(g.hero.pos.x), roundi(g.hero.pos.y), roundi(gh.pos.x) if gh != null else -1, roundi(gh.pos.y) if gh != null else -1])


func _host() -> void:
	await _key(KEY_ENTER)
	await _until(func(): return g.mode == "lair", 5.0)
	g.scene = null
	g.dest = "home"
	g._new_run()
	g.scene = null
	g.god = true
	await _wait(0.5)
	_ok("closed_at_first", g.net.role == g.net.OFF and g.net.wire == null and g.net.seek == null)
	# украдено ещё до того, как город открыли: друг должен это узнать при входе
	g._take_prop(_thing("Сюзане на верёвке"))
	# открыть город из паузы
	await _key(KEY_ESCAPE)
	await _until(func(): return g.pause._pause_level >= 1.0, 3.0)
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _film(0.4)
	await _pick("ОТКРЫТЬ")
	_ok("opened", g.net.role == g.net.HOST, g.net.news)
	await _wait(0.4)
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	await _until(func(): return not g.pause.is_game_paused(), 3.0)
	print("NET_READY")
	_ok("friend_came", await _until(func(): return g.net.with_friend(), 90.0))
	_ok("friend_name", g.net.friend_name == "Тимур", g.net.friend_name)
	await _wait(0.6)
	await _film(0.6)
	# свой шаг в сторону, пока друг ходит в другую
	await _walk([[[KEY_S], 0.9], [[KEY_A], 1.0], [[KEY_W], 0.5]])
	if pics != "":
		await _tour([[[KEY_S], 1.2], [[KEY_A], 1.6], [[], 0.5], [[KEY_D], 2.6], [[KEY_W], 0.6], [[KEY_D, KEY_W], 0.7]])
	await _stand("apart")
	_ok("seen", g.net.seen_by(g))
	await _things_host()
	await _until(func(): return g.net.ghost != null and g.net.ghost_at["place"] == g.net.Place.LAIR, 25.0)
	_ok("friend_home", g.net.with_friend() and g.net.ghost_at["place"] == g.net.Place.LAIR and not g.net.seen_by(g), g.net.ghost_at)
	_ok("friend_left", await _until(func(): return not g.net.there, 30.0))
	_ok("still_open", g.net.role == g.net.HOST and g.net.far == null and g.mode == "play")
	# друг зашёл снова, а хозяин закрыл город: друг должен оказаться дома, а не в пустоте
	_ok("friend_again", await _until(func(): return g.net.with_friend(), 60.0))
	await _wait(1.0)
	g.net.close()
	await _wait(0.5)
	_ok("reopened", g.net.open_city() == "", g.net.news)
	print("NET_ALONE")
	# чужие письма: мусор в оба порта, игра идёт дальше
	await _wait(6.0)
	var t: float = g.time
	await _wait(0.5)
	_ok("junk_survived", g.net.role == g.net.HOST and g.net.far == null and g.time > t and is_finite(g.hero.pos.x))
	g.net.close()
	_ok("shut", g.net.wire == null and g.net.seek == null)
	g._save()
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	# дважды вышел днём, оба раза взял из тайника по 60
	_ok("host_save", d is Dictionary and d["name"] == "Рустам" and int(d["bank"]) == 0 and int(d["day_n"]) == 4, d)


func _guest() -> void:
	var before := FileAccess.get_file_as_string(SAVE)
	var was: int = g.get_instance_id()
	# в главном меню: «Играть с другом», город сам появится в списке
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	_ok("list", await _until(func(): return g.menu.page == "ask" and not g.net.found.is_empty(), 60.0), g.net.found)
	_ok("list_name", g.net.found.size() == 1 and g.net.found[0]["name"] == "Рустам", g.net.found)
	await _film(0.8)
	await _pick("РУСТАМ")
	_ok("joined", await _until(func(): return g.net.joined, 15.0), g.net.news)
	await _boot(was)
	_ok("inside", g.foreign and g.mode == "play" and g.town != null and g.hero_name == "Тимур", [g.mode, g.hero_name])
	_ok("host_world", g.day_n == 4 and absf(g.clock - 300.0) < 90.0 and g.difficulty == "shadow" and g.bank == 0, [g.day_n, g.clock, g.difficulty])
	_ok("sees_host", await _until(func(): return g.net.with_friend(), 10.0) and g.net.friend_name == "Рустам", g.net.friend_name)
	g.god = true
	await _film(0.8)
	await _walk([[[KEY_S], 0.6], [[KEY_D], 1.6], [[KEY_S], 0.5]])
	if pics != "":
		await _tour([[[KEY_D], 2.6], [[KEY_S], 1.0], [[], 0.5], [[KEY_A], 2.4], [[KEY_W], 1.0]])
	_ok("walked", g.hero.pos.distance_to(g.net.ghost.pos) > 90.0, [g.hero.pos, g.net.ghost.pos])
	await _stand("apart")
	_ok("same_clock", absf(g.net.host_time - g.net._life(g)) < 0.5, [g.net.host_time, g.net._life(g)])
	g._save()
	_ok("save_untouched", FileAccess.get_file_as_string(SAVE) == before)
	await _things_guest()
	g._enter_lair()
	g.scene = null
	await _wait(1.5)
	# обратно в свою игру
	was = g.get_instance_id()
	g._return_to_title_from_pause()
	await _boot(was)
	_ok("own_game", not g.foreign and g.mode == "title" and g.hero_name == "Тимур" and g.bank == 77 and g.day_n == 9 and g.net.role == g.net.OFF, [g.mode, g.hero_name, g.bank, g.day_n])
	_ok("save_same", FileAccess.get_file_as_string(SAVE) == before)
	# хозяин закрыл город, пока друг внутри
	was = g.get_instance_id()
	g.net.join("127.0.0.1", g.net.PORT, "Рустам")
	await _boot(was)
	was = g.get_instance_id()
	_ok("again", g.foreign and g.net.joined)
	await _boot(was)
	_ok("thrown_home", not g.foreign and g.hero_name == "Тимур" and g.bank == 77 and g.menu.page == "ask" and "пропала" in String(g.menu.ask["text"]), [g.mode, g.hero_name, g.menu.ask])
	_ok("save_still", FileAccess.get_file_as_string(SAVE) == before)


# вещь города по надписи, где бы она ни стояла
func _thing(label: String) -> Dictionary:
	for p in g.town.props_all:
		if p.get("label", "") == label:
			return p
	return {}


# имена всех вещей города: у двоих они должны совпасть до последней бочки
func _set_mark() -> void:
	var ids: Array = g.town.props_all.filter(func(p): return p.has("net") and not p.has("bag_kind") and p["kind"] != "drop").map(func(p): return p["net"])
	ids.sort()
	print("NET_SET %s %d %d" % [who, ids.size(), hash(ids)])


func _fallen() -> Array:
	return g.props.filter(func(p): return p["kind"] == "drop" and p.has("bag_item"))


func _named(n: String) -> Array:
	return g.town.props_all.filter(func(p): return p["name"] == n)


func _things_host() -> void:
	_set_mark()
	# взять, разбить, открыть загадкой дверь, уронить булаву, обчистить дом
	g._take_prop(_thing("Книги переписчика"))
	var crate: Dictionary = _named("crate")[0]
	g._smash(crate, Vector2.RIGHT)
	var dials := _named("dial")
	for d in dials:
		d["sign"] = posmod(int(d["want"]) - (1 if d == dials[0] else 0), 4)
	g.Places._turn(g, dials[0])
	g.hero.weapon = {"id": "mace", "dur": 7, "max": 10, "src": ""}
	g.hero.holster = false
	g.hero.blade_on = ""
	_ok("dropped", g._drop_active_weapon())
	g.houses.robbed[g.houses.doors[5]["id"]] = g.day_n
	# вещи в чужом конце города смотрим сразу все: в игре их видит тот, кто рядом
	g.net.world._scan(g, g.town.props_all)
	_ok("mace_taken_by_friend", await _until(func(): return _fallen().size() == 1 and _fallen()[0]["taken"], 20.0), _fallen())
	# выйти из логова заново: собранное не выросло
	g._enter_lair()
	g.scene = null
	await _wait(0.5)
	g.dest = "home"
	g._new_run()
	g.scene = null
	await _wait(1.0)
	_ok("still_gone", _thing("Книги переписчика")["taken"] and _thing("Сюзане на верёвке")["taken"] and _named("stone_door")[0]["cols"].is_empty() and not _thing("Медный кумган")["taken"])


func _things_guest() -> void:
	_set_mark()
	_ok("stolen_before", _thing("Сюзане на верёвке")["taken"])
	_ok("stolen", await _until(func(): return _thing("Книги переписчика")["taken"], 10.0))
	_ok("smashed", await _until(func(): return _named("crate")[0].get("broken", false), 3.0))
	var door: Dictionary = _named("stone_door")[0]
	_ok("door", await _until(func(): return door["cols"].is_empty() and door.get("open", false) and not door["los"], 3.0), door)
	_ok("house", await _until(func(): return g.houses.robbed.get(g.houses.doors[5]["id"]) == 4, 3.0), g.houses.robbed)
	_ok("mace_seen", await _until(func(): return not _fallen().is_empty(), 5.0))
	if not _fallen().is_empty():
		g._take_prop(_fallen()[0])
		_ok("mace_mine", g.hero.inv.any(func(it): return it["id"] == "mace" and it["dur"] == 7) , g.hero.inv)
	await _wait(3.5)


# прошёл список [клавиши, секунды]; при --pics снимает кадры по ходу
func _walk(steps: Array) -> void:
	for s in steps:
		if pics == "":
			await _hold(s[0], s[1])
			continue
		for c in s[0]:
			_press(c, true)
		await _film(s[1])
		for c in s[0]:
			_press(c, false)


# только для съёмки: разошлись подальше, вернулись, в конце каждый машет оружием
func _tour(steps: Array) -> void:
	await _walk(steps)
	for k in 2:
		g.hero.atk_cd = 0.0
		g._start_attack(g.net.ghost.pos)
		await _film(0.5)


# кадры с меткой настоящего времени: по ней два окна потом складываются рядом
func _film(secs: float) -> void:
	if pics == "":
		await _wait(secs)
		return
	var end := Time.get_ticks_msec() + int(secs * 1000)
	while Time.get_ticks_msec() < end:
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.save_jpg("%s/%s_%d.jpg" % [pics, who, int(Time.get_unix_time_from_system() * 1000)], 0.9)
		await process_frame


# вредитель: случайные байты, обрезанные и раздутые письма, позы без входа
func _junk() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var net = load("res://net.gd").new()
	var u := PacketPeerUDP.new()
	u.bind(0, "0.0.0.0")
	for port in [net.PORT, net.SEEK_PORT]:
		u.set_dest_address("127.0.0.1", port)
		for k in 400:
			var b := PackedByteArray()
			for i in rng.randi_range(0, 200):
				b.append(rng.randi() & 255)
			u.put_packet(b)
	for round in 6:
		var w := ENetConnection.new()
		w.create_host(1, 2)
		var p := w.connect_to_host("127.0.0.1", net.PORT, 2)
		var sent := false
		for k in 60:
			var ev := w.service(10)
			if ev[0] == ENetConnection.EVENT_CONNECT:
				sent = true
				var hello = net.Pen.new(net.Msg.HELLO)
				hello.s.put_u16(net.PROTO)
				hello.s.put_u32(net.map_mark())
				hello.text("Вредитель<>[b]" if round > 1 else "Я")
				if round > 0:
					p.send(0, hello.s.data_array, 1)
				for i in 200:
					var b := PackedByteArray([[1, 2, 4, 5, 99][i % 5]])
					for j in rng.randi_range(0, 6000 if i % 50 == 0 else 90):
						b.append(rng.randi() & 255)
					p.send(i % 2, b, 1)
		print("JUNK round %d %s" % [round, sent])
		w.destroy()
	quit(0)
