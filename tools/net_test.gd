extends SceneTree
# Игра по сети: две настоящие копии рядом. Хозяин открывает город из паузы, гость находит его в списке и заходит,
# оба ходят клавишами, потом сверяют, где кто стоит. Запуск двух копий и сверка: tools/net_check.sh
#   godot --path . -s res://tools/net_test.gd -- --role=host|guest|junk --part=meet|things|men [--port=N] [--pics=ПАПКА]
# Время здесь настоящее (без --fixed-fps): копии должны жить в одном темпе.
const TS := 48.0
const SAVE := "user://save.json"
const HOST_SAVE := {"name": "Рустам", "runs": 5, "day_n": 4, "bank": 120, "diff": "shadow", "sling_start": true, "clock": 300.0,
	"tutor": {"done": true, "step": 6, "school": true}, "story": {"seen": ["prologue", "school_done", "fence_intro"]}, "seen": ["home", "bazaar"],
	"mourn": {"st": {"Ткач Шерзод": {"day": 4, "n": 1, "seen": false, "paid": false}, "Кузнец Рустам": {"day": 1, "n": 1, "seen": true, "paid": false}}, "log": [1, 4]}}
const GUEST_SAVE := {"name": "Тимур", "runs": 2, "day_n": 9, "bank": 77, "diff": "pickpocket", "sling_start": true, "clock": 900.0,
	"tutor": {"done": true, "step": 6, "school": true, "tips": {"known": ["robe"], "old": false, "quiet": false}}, "story": {"seen": ["prologue", "school_done"]}, "seen": ["home"]}
var g
var who := ""
var pics := ""
var part := "meet"
var bad := []
var shots := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--role="):
			who = a.substr(7)
		if a.begins_with("--pics="):
			pics = a.substr(7)
		if a.begins_with("--part="):
			part = a.substr(7)
		if a.begins_with("--port="):
			var net = load("res://net.gd")
			net.port = int(a.substr(7))
			net.seek_port = net.port + 1
	if who == "wire":
		_wire.call_deferred()
		return
	if who == "junk":
		_junk.call_deferred()
		return
	if FileAccess.file_exists(SAVE):
		print("NET_RESULT false [нужна пустая папка сохранений: задай XDG_DATA_HOME]")
		quit(1)
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	var d: Dictionary = (HOST_SAVE if who == "host" else GUEST_SAVE).duplicate()
	if part in ["chase", "save"]:
		d["clock"] = 850.0       # съёмка ночью
	f.store_string(JSON.stringify(d))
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
	# и дерево срублено до гостя: пень он должен увидеть с порога
	if part == "trees":
		_ok("срубил до гостя", await _fell_one())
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
	if part == "bad":
		await _men_host()
		await _until(func(): return not g.net.there, 30.0)
		return
	if part != "meet":
		await call("_%s_host" % part)
		await _until(func(): return not g.net.there, 30.0)
		return
	await _wait(0.6)
	await _film(0.6)
	# свой шаг в сторону, пока друг ходит в другую
	await _walk([[[KEY_S], 0.9], [[KEY_A], 1.0], [[KEY_W], 0.5]])
	if pics != "":
		await _tour([[[KEY_S], 1.2], [[KEY_A], 1.6], [[], 0.5], [[KEY_D], 2.6], [[KEY_W], 0.6], [[KEY_D, KEY_W], 0.7]])
	await _stand("apart")
	_ok("seen", g.net.seen_by(g))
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
	# вышел днём: деньги одни и те же дома и на улице, из тайника ничего не ушло
	_ok("host_save", d is Dictionary and d["name"] == "Рустам" and int(d["bank"]) == 120 and int(d["day_n"]) == 4, d)


func _guest() -> void:
	var before := FileAccess.get_file_as_string(SAVE)
	var was: int = g.get_instance_id()
	# в главном меню: «Играть с другом», город сам появится в списке
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	if part == "bad":
		await _by_address()
		await _boot(was)
		_ok("зашёл по адресу", g.foreign and g.mode == "play")
		await _until(func(): return g.net.with_friend(), 15.0)
		g.god = true
		await _men_guest()
		g.net.close()
		await _wait(0.5)
		return
	_ok("list", await _until(func(): return g.menu.page == "ask" and not g.net.found.is_empty(), 60.0), g.net.found)
	_ok("list_name", g.net.found.size() == 1 and g.net.found[0]["name"] == "Рустам", g.net.found)
	await _film(0.8)
	await _pick("РУСТАМ")
	_ok("joined", await _until(func(): return g.net.joined, 15.0), g.net.news)
	await _boot(was)
	_ok("inside", g.foreign and g.mode == "play" and g.town != null and g.hero_name == "Тимур", [g.mode, g.hero_name])
	_ok("host_world", g.day_n == 4 and (absf(g.clock - 300.0) < 90.0 or part in ["chase", "save"]) and g.difficulty == "shadow" and g.own_purse == 0, [g.day_n, g.clock, g.difficulty])
	_ok("sees_host", await _until(func(): return g.net.with_friend(), 10.0) and g.net.friend_name == "Рустам", g.net.friend_name)
	g.god = true
	if part != "meet":
		await call("_%s_guest" % part)
		g.net.close()
		await _wait(0.3)
		return
	await _film(0.8)
	await _walk([[[KEY_S], 0.6], [[KEY_D], 1.6], [[KEY_S], 0.5]])
	if pics != "":
		await _tour([[[KEY_D], 2.6], [[KEY_S], 1.0], [[], 0.5], [[KEY_A], 2.4], [[KEY_W], 1.0]])
	_ok("walked", g.hero.pos.distance_to(g.net.ghost.pos) > 90.0, [g.hero.pos, g.net.ghost.pos])
	await _stand("apart")
	_ok("same_clock", absf(g.net.host_time - g.net._life(g)) < 0.5, [g.net.host_time, g.net._life(g)])
	# советы у гостя свои: что знал дома, помнит, а новое увидит и унесёт с собой
	var tips = g.tutor.tips
	_ok("tips_own", tips.known.has("robe") and not tips.old and tips.live(g), [tips.known, tips.old, g.tutor.enabled])
	tips.rest = 0.0
	g.hunger = 20.0
	_ok("tips_show", await _until(func(): return tips.now == "food", 8.0), [tips.now, g.title_t])
	g.hunger = 30.0
	_ok("tips_done", await _until(func(): return tips.known.has("food"), 3.0))
	g.hunger = 90.0
	g._save()
	_ok("save_untouched", FileAccess.get_file_as_string(SAVE) == before)
	g._enter_lair()
	g.scene = null
	await _wait(1.5)
	# обратно в свою игру
	was = g.get_instance_id()
	g._return_to_title_from_pause()
	await _boot(was)
	_ok("own_game", not g.foreign and g.mode == "title" and g.hero_name == "Тимур" and g.bank == 77 and g.day_n == 9 and g.net.role == g.net.OFF, [g.mode, g.hero_name, g.bank, g.day_n])
	_ok("tips_home", g.tutor.tips.known.has("food") and g.tutor.tips.known.has("robe"), g.tutor.tips.known)
	_ok("save_same", FileAccess.get_file_as_string(SAVE) == before)
	# хозяин закрыл город, пока друг внутри
	was = g.get_instance_id()
	g.net.join("127.0.0.1", g.net.port, "Рустам")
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


# рисунок и имя для проверки: вид из частей, перекрашенный дальше ладони
func _card(k: String, title: String, tint: Color) -> String:
	var D = g.pause.Bench.Own.Draw
	var im: Image = g.Svoe._bare(k, "iron~000000")
	D.open(k, im, im)
	D.im.fill_rect(Rect2i(30 if k == "mace" else 50, 8, 20, 12), tint)
	D.on = false
	return g.Svoe.Card.keep(k, title, D.im)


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
	g.hero.weapon = {"id": "mace", "dur": 7, "max": 10, "src": g.Svoe.src(1, "231205", _card("mace", "Гром", Color("3458b8")))}
	g.hero.holster = false
	g.hero.blade_on = ""
	_ok("dropped", g._drop_active_weapon())
	g.hero.weapon = {"id": "copper_spear", "dur": 9, "max": 10, "src": g.Svoe.src(0, "310275", _card("spear", "O‘q", Color("7fb23a")))}      # своя сборка в руке: друг видит её такой же (svoe.gd)
	g.houses.robbed[g.houses.doors[5]["id"]] = g.day_n
	# вещи в чужом конце города смотрим сразу все: в игре их видит тот, кто рядом
	g.net.world._scan(g, g.town.props_all)
	var karim: Array = g.town.people_all.filter(func(e): return e.nm == "Оружейник Карим")
	g._kill_enemy(karim[0], true)      # торговца больше нет в обоих городах (mourn.gd)
	_ok("paid_by_friend", await _until(func(): return g.Mourn.st["Кузнец Рустам"]["paid"], 20.0), g.Mourn.st)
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
	_ok("mourn_same", g.town.props_all.any(func(p): return p.get("shut", -1) == 0 and p["def"]["name"] == "Ткач Шерзод") and g.town.people_all.any(func(e): return e.nm == g.Mourn.kin_name("Кузнец Рустам", 1)))
	_ok("killed_by_friend", await _until(func(): return g.town.people_all.any(func(e): return e.nm == "Оружейник Карим" and e.dead), 5.0) and g.Mourn.st.has("Оружейник Карим") and g.Mourn.fear(g), g.Mourn.st)
	g.Mourn.st["Кузнец Рустам"]["paid"] = true
	g.net.world.mourn(g, "")
	_ok("house", await _until(func(): return g.houses.robbed.get(g.houses.doors[5]["id"]) == 4, 3.0), g.houses.robbed)
	_ok("mace_seen", await _until(func(): return not _fallen().is_empty(), 5.0))
	_ok("own_seen", await _until(func(): return g.net.ghost != null and g.net.ghost.weapon != null and g.Svoe.of(g.net.ghost.weapon) == "310275", 5.0), g.net.ghost.weapon if g.net.ghost != null else null)
	var hand := [""]
	g.net.as_ghost(g, func(): hand[0] = g._arm_mat())
	_ok("own_drawn", hand[0].begins_with("copper~310275"), hand)
	# рисунок и имя приезжают следом: в позе только отпечаток (net_card.gd)
	var full := func() -> bool:
		g.net.as_ghost(g, func(): hand[0] = g._arm_mat())
		return hand[0].count("~") == 2
	_ok("card_came", await _until(full, 6.0) and g.Svoe.Card.book[hand[0].get_slice("~", 2)]["n"] == "O‘q" and g.Svoe.art("spear", hand[0]).get_pixel(60, 13).is_equal_approx(Color("7fb23a")), hand)
	_ok("card_evil", not g.net.cards.on_card(g, g.net.Letter.new(PackedByteArray([1, 3, 65, 66, 67]))) and not g.net.cards.on_card(g, g.net.Letter.new(PackedByteArray([7]))))
	if not _fallen().is_empty():
		_ok("own_fallen", await _until(func(): return g.Tiers.spr(g, "mace", _fallen()[0]["bag_item"]).begins_with("mace@iron~231205~") and g.Svoe.name_of(g, "mace", _fallen()[0]["bag_item"]) == "Гром" and _fallen()[0]["label"] == "Гром", 6.0), _fallen()[0])
		g._take_prop(_fallen()[0])
		_ok("mace_mine", g.hero.inv.any(func(it): return it["id"] == "mace" and it["dur"] == 7 and g.Svoe.of(it) == "231205") , g.hero.inv)
	await _wait(3.5)


# ---------- движения и вещи друга ----------

func _show_host() -> void:
	await load("res://tools/net_moves.gd").new(self).show_host()


func _show_guest() -> void:
	await load("res://tools/net_moves.gd").new(self).show_guest()


func _fight_host() -> void:
	await load("res://tools/net_moves.gd").new(self).fight_host()


func _fight_guest() -> void:
	await load("res://tools/net_moves.gd").new(self).fight_guest()


func _duet_host() -> void:
	await load("res://tools/net_moves.gd").new(self).duet()


func _duet_guest() -> void:
	await load("res://tools/net_moves.gd").new(self).duet()


func _hall_host() -> void:
	await load("res://tools/net_hall.gd").new(self).host()


func _hall_guest() -> void:
	await load("res://tools/net_hall.gd").new(self).guest()


func _chill_host() -> void:
	await load("res://tools/net_chill.gd").new(self).host()


func _chill_guest() -> void:
	await load("res://tools/net_chill.gd").new(self).guest()


func _oils_host() -> void:
	await load("res://tools/net_oils.gd").new(self).host()


func _oils_guest() -> void:
	await load("res://tools/net_oils.gd").new(self).guest()


func _hook_host() -> void:
	await load("res://tools/net_hook.gd").new(self).host()


func _hook_guest() -> void:
	await load("res://tools/net_hook.gd").new(self).guest()


func _rope_host() -> void:
	await load("res://tools/net_rope.gd").new(self).host()


func _rope_guest() -> void:
	await load("res://tools/net_rope.gd").new(self).guest()


func _ropes_host() -> void:
	await load("res://tools/net_rope.gd").new(self).film()


func _ropes_guest() -> void:
	await load("res://tools/net_rope.gd").new(self).film()


func _halls_host() -> void:
	await load("res://tools/net_hall.gd").new(self).film()


func _halls_guest() -> void:
	await load("res://tools/net_hall.gd").new(self).film()


func _under_host() -> void:
	await load("res://tools/net_under.gd").new(self).host()


func _under_guest() -> void:
	await load("res://tools/net_under.gd").new(self).guest()


func _ways_host() -> void:
	await load("res://tools/net_under.gd").new(self).ways_host()


func _ways_guest() -> void:
	await load("res://tools/net_under.gd").new(self).ways_guest()


# то же наоборот: ходы проходит гость, хозяин в это время в городе или в логове
func _back_host() -> void:
	await load("res://tools/net_under.gd").new(self).ways_guest()


func _back_guest() -> void:
	await load("res://tools/net_under.gd").new(self).ways_host()


func _peace_host() -> void:
	await load("res://tools/net_peace.gd").new(self).host()


func _peace_guest() -> void:
	await load("res://tools/net_peace.gd").new(self).guest()


func _coins_host() -> void:
	await load("res://tools/net_coins.gd").new(self).host()


func _coins_guest() -> void:
	await load("res://tools/net_coins.gd").new(self).guest()


func _film_host() -> void:
	await load("res://tools/net_peace.gd").new(self).film_host()


func _film_guest() -> void:
	await load("res://tools/net_peace.gd").new(self).film_guest()


func _cart_host() -> void:
	await load("res://tools/net_cart.gd").new(self).host()


func _cart_guest() -> void:
	await load("res://tools/net_cart.gd").new(self).guest()


func _ride_host() -> void:
	await load("res://tools/net_cart.gd").new(self).film_host()


func _ride_guest() -> void:
	await load("res://tools/net_cart.gd").new(self).film_guest()


func _spear_host() -> void:
	await load("res://tools/net_peace.gd").new(self).spear_host()


func _spear_guest() -> void:
	await load("res://tools/net_peace.gd").new(self).spear_guest()


# ---------- стража ----------

func _men_mark() -> void:
	var ids: Array = g.town.people_all.filter(func(e): return g.net.men.plain(e)).map(func(e): return e.net)
	ids.sort()
	print("NET_SET %s стража %d %d" % [who, ids.size(), hash(ids)])


# трое во дворе Кок-Сарая и дозорный кишлака, по их первым точкам обхода
func _guards(cell: String) -> Array:
	var spots := [Vector2(26, 35), Vector2(40, 0), Vector2(25, 22), Vector2(32.4, 29.4)] if cell == "koksaray" else [Vector2(8, 35.6)]
	var all: Array = g.town.cell_of(cell)["people"].filter(func(e): return g.net.men.plain(e) and not e.wps.is_empty())
	return spots.map(func(s):
		var best = all[0]
		for e in all:
			if e.wps[0].distance_to((s + g.town.cell_off(cell)) * TS) < best.wps[0].distance_to((s + g.town.cell_off(cell)) * TS):
				best = e
		return best)


func _jump_to(cell: String, x: float, y: float) -> void:
	g.hero.pos = (g.town.cell_off(cell) + Vector2(x, y)) * TS
	g.hero.hide = null
	g.town.tick = 0.0


func _men_host() -> void:
	_men_mark()
	await _wait(3.0)
	g._advance_clock_to(900.0)
	# двор Кок-Сарая: оба рядом, стражу ведёт хозяин
	_jump_to("koksaray", 24.0, 38.0)
	var list := _guards("koksaray")
	var a = list[0]
	a.hp = 4              # жизни стража считает хозяин: гость поднять их не может
	await _until(func(): return g.net.ghost.pos.distance_to(g.hero.pos) < 900.0, 20.0)
	g.hero.hide = {"kind": "barrel", "phase": "inside", "p": g._prop("barrel", 0, 0, []), "t": 0.0, "left": 99.0, "from": g.hero.pos}
	_ok("chases_friend", await _until(func(): return a.state == "chase" and a.far, 15.0), [a.state, a.far, a.pos, g.net.ghost.pos])
	_ok("not_me", g._music_want() != "mus_chase" and not g.menu.hunted())
	_ok("friend_hits", await _until(func(): return a.hp in [2, 3] and a.stun > 0.0, 15.0), [a.hp, a.stun])
	var b = list[2]
	_ok("friend_kills", await _until(func(): return b.dead, 10.0))
	_ok("friend_robs", await _until(func(): return list[3].robbed, 5.0))
	_ok("weapon_once", await _until(func(): return g.props.filter(func(p): return p["kind"] == "drop" and p.get("wid") == g.Tiers.arm(g, b) and p["pos"].distance_to(b.pos) < 90.0).size() == 1, 5.0))
	_ok("friend_shot", await _until(func(): return g.projs.any(func(p): return p["own"] == "friend"), 10.0))
	# друг ушёл в кишлак один и убрал там дозорного: хозяин придёт и найдёт тело
	await _until(func(): return g.net.last_street.distance_to(g.hero.pos) > 4000.0, 20.0)
	var far = _guards("village")[0]
	_ok("far_dead", await _until(func(): return far.dead, 10.0))
	_ok("far_place", far.pos.distance_to(g.net.last_street) < 1500.0, [far.pos, g.net.last_street])
	g.hero.hide = null
	_jump_to("village", 12.0, 36.0)
	await _wait(1.5)
	_ok("still_dead", far.dead and far in g.enemies)
	# подмога, которой с утра не было, видна и другу
	var e = g._enemy("guard", 0.0, 0.0, [])
	e.pos = g.hero.pos + Vector2(200, 0)
	e.straw = false
	# друг стащил халат с верёвки: халат на нём виден, верёвка пуста, издали стражник его не узнаёт
	_ok("friend_robe", await _until(func(): return g.Robe.Art.INKS.has(g.net.ghost_at["dress"]), 15.0), g.net.ghost_at["dress"])
	_ok("robe_gone", await _until(func(): return g.town.props_all.any(func(p): return p["kind"] == "robe" and p["taken"]), 5.0))
	await _wait(0.3)
	var got := []
	var look := func(dx: float): g.net.as_ghost(g, func(): e.pos = g.hero.pos + Vector2(dx, 0); got.append([g.Robe.fooled(g, e), g._hero_style()]))
	g.Robe.they_know.erase(e)      # мог увидеть саму кражу халата и тогда знает друга в лицо: тут проверяем того, кто не видел
	look.call(200.0)
	look.call(60.0)
	_ok("robe_fools", got[0][0] and not got[1][0] and got[0][1].begins_with("hero@line"), got)
	e.state = "patrol"
	await _wait(0.6)
	e.far = true
	g.net.as_ghost(g, func(): g._set_chase(e))
	_ok("robe_off", await _until(func(): return not g.Robe.Art.INKS.has(g.net.ghost_at["dress"]) and g.props.any(func(p): return p["name"] == "robe_heap"), 10.0), [e.state, e.far])
	await _wait(1.0)


func _men_guest() -> void:
	_men_mark()
	await _until(func(): return g.net.ghost.pos.distance_to(g.town.cell_off("koksaray") * TS) < 4000.0 and not g._is_day(), 20.0)
	_jump_to("koksaray", 32.0, 36.0)
	var list := _guards("koksaray")
	var a = list[0]
	_ok("puppets", await _until(func(): return g.net.men.is_puppet(a), 5.0))
	# просто чужого стража прогоняет, гонится за вором с руками в чужом добре (witness.gd)
	g.hero.steal = {"kind": "prop", "obj": g._prop("pot", 0, 0, []), "t": 60.0, "total": 60.0}
	_ok("chases_me", await _until(func(): return a.state == "chase" and not a.far, 15.0), [a.state, a.far])
	g.hero.steal = null
	_ok("hits_me", await _until(func(): return int(g.stat["hits"]) > 0, 15.0), a.pos.distance_to(g.hero.pos))
	_ok("hunted", g.menu.hunted() and g._music_want() == "mus_chase")
	await _until(func(): return a.hp == 4, 5.0)
	g._hurt_enemy(a, 1, Vector2.RIGHT, 2.0)
	var left: int = a.hp          # раскрывшийся после замаха страж теряет вдвое больше
	await _wait(0.6 if part != "bad" else 2.0)
	_ok("hit_stays", left < 4 and a.hp == left and a.stun > 0.0, [a.hp, a.stun])
	g._kill_enemy(list[2], true)
	list[3].robbed = true
	await _wait(1.0 if part != "bad" else 2.5)
	_ok("dead_stays", list[2].dead and list[3].robbed)
	# связь замолчала на полсекунды, кукла жила сама, и тут её убили: хозяин должен узнать
	var men = g.net.men
	var quiet: Array = g.enemies.filter(func(e): return men.is_puppet(e) and men.plain(e) and not e.dead and not e in list and e.pos.distance_to(g.hero.pos) < 1100.0)
	if quiet.is_empty():
		quiet = [list[1]]
	men.puppet.erase(quiet[0].net)
	g._kill_enemy(quiet[0], true)
	_ok("dead_in_silence", await _until(func(): return men.last[quiet[0].net]["flags"] & men.Is.DEAD != 0 and men.is_puppet(quiet[0]) and not men.owed.has(quiet[0].net), 8.0) and quiet[0].dead, [quiet[0].dead, men.owed])
	g.projs.append({"pos": g.hero.pos, "vel": Vector2(0, -400), "dmg": 1, "own": "hero", "kind": "stone", "life": 1.0, "lift": 20.0, "stun": 1.0})
	await _wait(1.5)
	_jump_to("village", 12.0, 36.0)
	await _wait(1.0)
	var far = _guards("village")[0]
	_ok("mine_here", not g.net.men.is_puppet(far) and far in g.enemies)
	g._kill_enemy(far, true)
	await _until(func(): return g.net.ghost.pos.distance_to(g.hero.pos) < 900.0, 20.0)
	_ok("newcomer", await _until(func(): return g.enemies.any(func(e): return g.net.men.born.has(e.net)), 5.0))
	await _wait(1.0)
	var lines: Array = g.town.props_all.filter(func(p): return p["kind"] == "robe" and not p["taken"])
	g.worn["body"] = ""
	g.Robe.take(g, lines[0])
	_ok("robe_on", g.Robe.on == lines[0]["ink"])
	await _wait(0.8)
	_ok("robe_spotted", await _until(func(): return g.Robe.on == "", 12.0))
	await _wait(1.5)


# ---------- съёмка: один крадёт, за другим погоня (только с --pics) ----------

# зажать клавиши на столько игровых секунд и снимать каждый кадр
# логово: дома оба, вещь по виду
func _home() -> void:
	g._enter_lair()
	g.scene = null
	g.inspect = null


func _use(kind: String, alt := false, id := "") -> void:
	var all: Array = g.den.objects(g)
	if kind == "kit":
		all = [g.den.kit_rack(g, Vector2.ZERO)]
		g.net.den.objects(g, all, false)
	for o in all:
		if o["kind"] == kind and (id == "" or o.get("id", "") == id):
			g.den.use(g, o, alt)
			return
	_ok("вещь " + kind + id, false)


func _den_mark(tag: String) -> void:
	var kits: Array = g.kits_own.duplicate()
	var clothes: Array = g.clothes_own.duplicate()
	kits.sort()
	clothes.sort()
	print("NET_SET %s %s %d %s %s %s %d" % [who, tag, g.bank, kits, clothes, g.UPGRADES.map(func(u): return g._up(u["id"])), int(g.museum.state.size())])


func _den_host() -> void:
	var pal = g.net.den
	g.museum.state["gur"] = g.museum.SHOWN
	_home()
	_ok("друг дома", await _until(func(): return pal.friend_here(g), 20.0))
	_ok("добыча не в сундуке", g.bank == 120 and g.own_purse == 0, [g.bank, g.own_purse])
	_ok("друг положил", await _until(func(): return g.bank == 220, 20.0), g.bank)
	_ok("форма в логове", "uniform" in g.clothes_own, g.clothes_own)
	_ok("друг купил нож", await _until(func(): return "knife" in g.kits_own, 20.0) and g.bank == 220 - int(g.KITS["knife"]["cost"]), [g.kits_own, g.bank])
	var was: int = g.bank
	_use("rug", true)
	_ok("взял себе", g.own_purse == mini(50, was) and g.bank == was - g.own_purse, [g.own_purse, g.bank])
	_ok("друг принёс рис", await _until(func(): return int(g.larder.get("ris", 0)) == 1, 5.0), g.larder)
	await _act([KEY_A, KEY_S], 0.7)
	await _wait(0.8)
	_den_mark("логово")
	# друг в зиндане: идём во дворец
	_ok("друг попался", await _until(func(): return pal.friend_caught(), 30.0), g.net.ghost_at)
	g._new_run()
	g.scene = null
	g.hero.pos = pal.pit_pos(g) + Vector2(0, 60)
	g.town.tick = 0.0
	await _wait(1.0)
	_ok("яма рядом", not pal.pit_target(g).is_empty() and g._interact_target(true).get("type", "") == "use", g._interact_target(true))
	var near := _around(g.hero.pos, 900.0)
	print("NET стражи у ямы ", near.map(func(e): return int(e.pos.distance_to(g.hero.pos))))
	for e in near:
		e.stun = 30.0
	await _key(KEY_E)
	await _film(1.2)
	await _until(func(): return pal.haul >= 1.0, 5.0)
	_ok("тянет", pal.haul >= 1.0)
	print("NET тянул ", pal.haul, " hurt ", g.hero.hurt_t, " ушёл ", g.hero.pos.distance_to(pal.haul_at))
	_ok("друг на воле", await _until(func(): return g.net.seen_by(g), 10.0) and g.net.ghost.pos.distance_to(g.hero.pos) < 200.0, g.net.ghost_at)
	await _film(1.5)
	_ok("друг ушёл", await _until(func(): return not g.net.there, 40.0))
	_ok("кошелёк друга записан", int(g.guests.get("Тимур", -1)) > 0, g.guests)
	g.own_purse = 30
	var purse: int = g.own_purse
	was = g.bank
	_home()
	await _wait(0.5)
	_ok("один: своё в сундуке", purse > 0 and g.bank == was + purse and g.own_purse == 0, [purse, was, g.bank, g.own_purse])
	g._save()
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_ok("сохранение хозяина", int(d["bank"]) == g.bank and d["name"] == "Рустам" and d["guests"].has("Тимур") and "knife" in d["kits"], d)
	_ok("находка друга у хозяина", "akinak" in d["kits"] and "akinak" in d["relics"], [d["kits"], d.get("relics")])


func _den_guest() -> void:
	var before := FileAccess.get_file_as_string(SAVE)
	var pal = g.net.den
	_ok("логово хозяина", await _until(func(): return g.bank == 120 and g.museum.state.has("gur"), 10.0), [g.bank, g.museum.state])
	g.hero.coins = 200
	g.ever_chase = true
	g.hero.new_clothes = ["uniform"]
	g.go_home()
	_ok("дошёл", g.mode == "win", g.mode)
	_home()
	_ok("добыча своя", g.own_purse == 200 and g.bank == 120, [g.own_purse, g.bank])
	_ok("хозяин дома", await _until(func(): return pal.friend_here(g), 20.0))
	await _wait(1.0)
	_use("rug")
	_use("rug")
	_ok("положил сам", g.own_purse == 100 and await _until(func(): return g.bank == 220, 3.0), [g.own_purse, g.bank])
	_ok("нашёл древнее", g.Relics.take(g, "akinak") and g.kit == "akinak" and not g.Relics.found.has("akinak"))
	await _wait(1.2)
	_ok("находка на общей стойке", "akinak" in g.kits_own and g.Relics.got(g, "akinak") and not g.Relics.take(g, "akinak"), g.kits_own)
	_ok("в гостях не спится", not g._has_furn("tahta") and g.bank == 220)
	await _wait(1.0)
	g.den.rack_pick = g.KIT_ORDER.filter(func(q): return q in g.kits_own or not g.KITS[q].has("forged")).find("knife")
	_use("kit", false, "knife")
	_ok("нож куплен", await _until(func(): return "knife" in g.kits_own, 5.0), g.kits_own)
	_use("kit", false, "knife")
	_ok("нож с собой", g.kit == "knife", g.kit)
	# рис с базара: платит из своего кошелька, рис уходит на кухню хозяина
	var had: int = g.own_purse
	var chest: int = g.bank
	g.hero.coins = 0
	g._buy_grocery({"good": "ris", "pos": g.hero.pos})
	_ok("еда на свои", g.own_purse == had - 6 and g.bank == chest, [had, g.own_purse, g.bank])
	await _act([KEY_D, KEY_S], 0.7)
	await _wait(2.3)
	_den_mark("логово")
	# схватили с добычей, друг вытащит
	g._new_run()
	g.scene = null
	g.hero.coins = 77
	g.hero.inv = [{"k": "weapon", "id": "sabre", "dur": 3, "max": 5, "src": ""}]
	var purse: int = g.own_purse
	g._arrest("Проверка.")
	_home()
	_ok("в зиндане", g.jail != null and g.jail["left"] > 60.0 and g.zindan.objects(g).all(func(o): return not o["kind"] in ["bed", "hole"]), g.jail)
	await _film(1.0)
	_ok("вытащили", await _until(func(): return g.mode == "play" and g.jail == null, 40.0), g.jail)
	_ok("добыча цела", g.hero.coins == 77 and g.hero.inv.size() == 1 and g.own_purse == purse, [g.hero.coins, g.hero.inv, g.own_purse, purse])
	_ok("у ямы", g.hero.pos.distance_to(pal.pit_pos(g)) < 120.0)
	await _wait(3.0)
	# никто не пришёл: срок вышел, но без добычи
	g._arrest("Проверка.")
	_home()
	g.jail["left"] = 1.0
	_ok("отпустили", await _until(func(): return g.jail == null, 5.0))
	_ok("без добычи", g.mode == "lair" and g.own_purse == purse and g.stock_inv.is_empty(), [g.own_purse, purse, g.stock_inv])
	_ok("своё сохранение цело", FileAccess.get_file_as_string(SAVE) == before)
	await _wait(1.0)


# подземелье: что посеяно, у обоих одно
func _deep_mark(tag: String) -> void:
	var list: Array = g.net.deep.things.filter(func(p): return not p["taken"]).map(func(p): return int(p["net"]))
	list.sort()
	var pit: Array = g.parkour.tiles.keys() if g.parkour.live else []
	pit.sort()
	print("NET_SET %s %s %d %s %d %d провал %d %d" % [who, tag, g.deep.floor_n, g.deep.rooms.map(func(r): return [r["box"], r["kind"]]), list.size(), list.hash(), pit.size(), pit.hash()])


func _deep_in(k: int) -> void:
	var b: Rect2i = g.deep.rooms[k]["box"]
	g.hero.pos = (Vector2(b.position) + Vector2(b.size) * 0.5 + Vector2(2.0 if who == "host" else -2.0, 2.0)) * TS


# бить всех подряд, пока комната не открыта
func _deep_fight(k: int, mine: Callable) -> bool:
	var r: Dictionary = g.deep.rooms[k]
	return await _until(func():
		for e in g.enemies:
			if not e.dead and mine.call(e) and randf() < 0.05 and not e.job.get("step", "") in ["leap"]:
				g._hurt_enemy(e, 2, Vector2.RIGHT, 0.2)
				break
		return r["step"] == "open", 40.0)


# каждый ярус у обоих один, хотя друг по стенам уже бегал, а хозяин нет
func _deep_floors() -> void:
	if who == "guest":
		g.wall_known = 2
	g.deep.enter(g)
	for n in [2, 4, 5, 1]:
		await _until(func(): return g.net.deep.with_me(g), 20.0)
		await _wait(1.0)
		_deep_mark("ярус %d" % g.deep.floor_n)
		g.deep.floor_n = n - 1
		g.deep.down(g)


# комната с провалом: друг падает, потом берёт клад на том берегу
func _pit_prize() -> Dictionary:
	return g.props.filter(func(p): return p.get("label", "") == "Сундук за провалом")[0]


func _deep_host() -> void:
	var d = g.net.deep
	await _deep_floors()
	_ok("вместе на ярусе", await _until(func(): return d.with_me(g), 20.0), [d.sown, g.net.ghost_at])
	await _wait(1.0)
	_deep_mark("ярус")
	_deep_in(1)
	var r: Dictionary = g.deep.rooms[1]
	_ok("бой начался", await _until(func(): return r["step"] == "fight", 5.0), r["step"])
	await _wait(1.5)
	print("NET_SET host враги ", r["foes"].size())
	_ok("видит друга", g.net.seen_by(g))
	# ближе к другу — бросится на друга
	g.hero.pos.x = (r["box"].end.x - 1.4) * TS          # отошёл в дальний угол
	_ok("враг выбрал друга", await _until(func(): return g.enemies.any(func(e): return e.far), 20.0))
	_ok("комната пройдена", await _deep_fight(1, func(e): return not e.far), r["foes"].map(func(e): return [e.hp, e.dead, e.job]))
	await _wait(1.0)
	_deep_mark("награда")
	_ok("друг упал в провал", await _until(func(): return g.net.ghost.dodge == "plunge" and g.net.ghost.roll_t > 0.0, 20.0))
	_ok("друг взял клад", await _until(func(): return _pit_prize()["taken"], 10.0))
	_ok("друг над провалом не упал зря", not g.parkour.at(g.net.ghost.pos))
	# вторую комнату открывает друг
	var q: Dictionary = g.deep.rooms[5]
	_ok("друг начал бой", await _until(func(): return q["step"] == "friend", 10.0), q["step"])
	_ok("враги друга здесь", await _until(func(): return g.enemies.size() >= 2 and g.enemies.all(func(e): return not g.net.men.is_puppet(e)), 5.0), g.enemies.size())
	_ok("друг ушёл наверх", await _until(func(): return not d.with_me(g), 25.0))
	await _wait(0.5)
	_ok("дальше веду я", q["step"] in ["fight", "spawn", "open"], q["step"])
	_deep_in(5)
	_ok("закончил один", await _deep_fight(5, func(_e): return true), q["step"])
	_ok("поднялся", true)
	g.deep.leave(g)
	await _wait(0.5)
	_ok("снова вместе", await _until(func(): return g.net.seen_by(g), 10.0))
	_ok("наверху чисто", d.sown == 0 and d.crew.is_empty() and g.enemies.all(func(e): return not e.job.get("kind", "") in d.KINDS))


func _deep_guest() -> void:
	var d = g.net.deep
	await _deep_floors()
	_ok("вместе на ярусе", await _until(func(): return d.with_me(g), 20.0))
	await _wait(1.0)
	_deep_mark("ярус")
	var r: Dictionary = g.deep.rooms[1]
	_ok("друг закрыл комнату", await _until(func(): return r["step"] == "friend", 15.0), r["step"])
	_ok("решётка пускает", g.props.filter(func(p): return p.get("bar", -1) == r["id"]).all(func(p): return p["cols"].is_empty()))
	var had: int = g.hero.coins       # до входа: пока я шёл, хозяин мог и всю комнату закончить
	_deep_in(1)
	await _wait(1.5)
	_ok("за спиной закрылась", g.props.any(func(p): return p.get("bar", -1) == r["id"] and not p["cols"].is_empty()))
	await _until(func(): return not g.enemies.is_empty(), 5.0)
	print("NET_SET guest враги ", g.enemies.size())
	_ok("куклы", g.enemies.all(func(e): return g.net.men.is_puppet(e)))
	await _until(func(): return g.enemies.any(func(e): return not e.far and not e.dead), 20.0)      # пусть сперва кто-то выберет меня
	await _wait(1.0)
	_ok("комната пройдена", await _deep_fight(1, func(e): return not e.far), g.enemies.map(func(e): return [e.hp, e.dead, e.job.get("step", "")]))
	_ok("монеты обоим", g.hero.coins > had)
	await _wait(1.0)
	_deep_mark("награда")
	await _wait(1.0)
	g.hero.pos = (Vector2(g.parkour.tiles.keys()[0]) + Vector2(0.5, 0.5)) * TS
	_ok("упал", await _until(func(): return g.hero.dodge == "plunge", 2.0))
	_ok("вылез у входа", await _until(func(): return g.hero.roll_t <= 0.0 and g.hero.pos.distance_to(g.parkour.safe) < 20.0, 3.0))
	await _wait(0.5)
	g.hero.pos = _pit_prize()["pos"] + Vector2(0, 30)
	g._open_chest(_pit_prize())
	await _wait(1.0)
	_deep_in(5)
	await _wait(4.0)
	_ok("мой бой", g.deep.rooms[5]["step"] == "fight" and not g.enemies.is_empty(), g.deep.rooms[5]["step"])
	g.deep.leave(g)
	_ok("наверху", g.town != null and d.sown == 0)
	_ok("снова вместе", await _until(func(): return g.net.seen_by(g), 60.0))
	await _wait(1.5)


# привал вдвоём: одна комната на двоих, полки общие, черты, навыки и таланты у каждого свои; вниз идут порознь и снова встречаются
func _halt_thing(name: String, k := 0) -> Dictionary:
	var list: Array = g.props.filter(func(p): return p["name"] == name)
	return list[k] if k < list.size() else {"taken": false, "pos": Vector2.ZERO}


func _halt_down() -> void:
	g.deep.enter(g)
	await _until(func(): return g.net.deep.with_me(g), 25.0)
	await _wait(1.0)


func _halt_host() -> void:
	var d = g.net.deep
	var H = g.deep.Halt
	await _halt_down()
	_ok("вместе на первом ярусе", d.with_me(g))
	g.deep.rest(g)
	await _wait(2.0)
	_ok("я на привале, друг ещё на ярусе", not d.with_me(g) and H.on)
	_ok("друг пришёл на привал", await _until(func(): return d.with_me(g), 15.0))
	await _wait(1.0)
	_deep_mark("привал")
	g.hero.pos = (Vector2(H.BOX.position) + Vector2(8, 8)) * TS
	await _wait(1.0)
	_ok("вижу друга", g.net.ghost != null and g.net.ghost.pos.distance_to(g.hero.pos) < 1300.0 and g.net.seen_by(g))
	# моя черта и мой навык его не гасят
	var hp: int = g.hero.max_hp
	H._raise(g, g.props.filter(func(p): return p.get("trait", "") == "chid")[0])
	H._learn(g, _halt_thing("lavh"))
	_ok("черта моя", g.hero.max_hp == hp + 1 and H.skills.size() == 1)
	_ok("друг купил отвар: полка пуста и у меня", await _until(func(): return _halt_thing("deep_shelf", 1)["taken"], 20.0))
	_ok("но камни мои целы", _halt_thing("stele")["kind"] == "use")
	await _wait(1.5)
	g.deep.down(g)
	_ok("на втором ярусе снова вместе", await _until(func(): return d.with_me(g) and g.deep.floor_n == 2, 20.0))
	await _wait(1.0)
	_deep_mark("после привала")
	# оборотня разбудил друг: сундук пропал и у меня, чудище общее
	_ok("оборотень друга виден", await _until(func(): return g.enemies.any(func(e): return e.job.get("kind", "") == "mimic"), 20.0))
	_ok("оборотень побеждён", await _until(func(): return not g.enemies.any(func(e): return e.job.get("kind", "") == "mimic" and not e.dead), 25.0))
	_ok("друг погиб и ушёл, я внизу", await _until(func(): return not d.with_me(g), 20.0) and g.deep.floor_n == 2)
	_ok("черты при мне", g.hero.max_hp == hp + 1)
	g.deep.leave(g)
	_ok("наверху сердца прежние", g.hero.max_hp == hp, [g.hero.max_hp, hp])
	await _wait(2.0)


func _halt_guest() -> void:
	var d = g.net.deep
	var H = g.deep.Halt
	await _halt_down()
	_ok("вместе на первом ярусе", d.with_me(g))
	_ok("друг ушёл на привал", await _until(func(): return not d.with_me(g), 10.0))
	await _wait(3.0)
	g.deep.rest(g)
	_ok("вместе на привале", await _until(func(): return d.with_me(g), 10.0))
	await _wait(1.0)
	_deep_mark("привал")
	g.hero.pos = (Vector2(H.BOX.position) + Vector2(10, 8)) * TS
	await _wait(5.0)
	_ok("камни и свитки мои", H.gifts == 1 and H.scrolls == 1 and g.props.filter(func(p): return p["name"] == "lavh").all(func(p): return not p["taken"]))
	var hp: int = g.hero.max_hp
	H._raise(g, g.props.filter(func(p): return p.get("trait", "") == "zor")[0])
	_ok("сила моя, сердец не прибавилось", H.traits == {"zor": 1} and g.hero.max_hp == hp, H.traits)
	g.hero.coins = 100
	g.hero.hp = 2
	g.deep.Strata._buy(g, _halt_thing("deep_shelf", 1))
	_ok("купил отвар", g.hero.hp == g.hero.max_hp and g.hero.coins < 100, g.hero.coins)
	_ok("друг ушёл вниз", await _until(func(): return not d.with_me(g), 15.0))
	await _wait(1.0)
	var purse: int = g.hero.coins
	g.deep.down(g)
	_ok("догнал", await _until(func(): return d.with_me(g), 15.0))
	await _wait(1.0)
	_deep_mark("после привала")
	await _wait(2.0)
	var e = g.deep.Foes.make(g, "mimic", g.hero.pos + Vector2(120, 0), 2)
	await _wait(3.0)
	_ok("оборотень скачет", e.job["step"] in ["walk", "wind", "cut", "rest"], e.job["step"])
	for k in 40:
		if e.dead:
			break
		g.hero.hp = g.hero.max_hp
		g._hurt_enemy(e, 3, Vector2.RIGHT, 0.0)
		await _wait(0.2)
	_ok("победил", e.dead)
	await _wait(2.0)
	g.hero.coins += 50
	g.hero.hp = 1
	g.hero.inv_t = 0.0
	g.god = false
	g._hurt_hero(3, g.hero.pos + Vector2(20, 0))
	_ok("донесённое до привала цело", g.town != null and g.hero.coins == purse and H.traits.is_empty(), [g.hero.coins, purse])
	await _wait(4.0)


# третий ярус: дэв на двоих, потом голем
func _boss_down() -> bool:
	if who == "guest":
		await _until(func(): return g.net.ghost_at["home"] == 3, 25.0)
	g.deep.enter(g)
	g.deep.floor_n = 2
	g.deep.down(g)
	return await _until(func(): return g.net.deep.with_me(g), 25.0)


func _boss_host() -> void:
	_ok("вместе у дэва", await _boss_down())
	await _wait(1.5)
	_deep_in(3)
	var r: Dictionary = g.deep.rooms[3]
	_ok("дэв упал", await _until(func(): return r["step"] == "fight" and g.enemies.any(func(e): return e.job.get("kind", "") == "dev"), 6.0))
	var dev = g.enemies.filter(func(e): return e.job.get("kind", "") == "dev")[0]
	var seen := {}
	await _wait(3.0)
	seen[dev.far] = true
	g.hero.pos.x += 12 * TS * (1.0 if dev.pos.x < g.hero.pos.x else -1.0)       # отошёл: теперь ближе друг
	await _until(func():
		seen[dev.far] = true
		return seen.size() == 2, 25.0)
	_ok("бросался на обоих", seen.size() == 2, seen)
	print("NET_DEV host %d %d %s" % [int(dev.pos.x), int(dev.pos.y), dev.job["step"]])
	_ok("дэв повержен", await _deep_fight(3, func(e): return e.hp > 3 or e.job["kind"] != "dev"), r["step"])
	await _wait(1.0)
	_deep_mark("клад")
	var b: Rect2i = r["box"]
	var gol = g.deep.Foes.make(g, "golem", (Vector2(b.position) + Vector2(5, 6)) * TS, 3)
	# друг едет на первом големе
	_ok("друг верхом", await _until(func(): return g.net.deep.friend_rides(gol), 30.0), gol.job["step"])
	_ok("голема ведёт друг", g.net.men.is_puppet(gol))
	if pics != "":
		g.hero.pos = gol.pos + Vector2(150, 90)
		await _film(2.5)
	_ok("голем приручён", await _until(func(): return gol.job.get("tame", false) and g.net.ghost.ride["step"] == "drive", 10.0), gol.job)
	var wall: Dictionary = g.GolemRide.niche(g, Vector2(b.position.x + 5.0, b.position.y + 0.3), 3)
	g.net.deep._name(g, g.props)
	await _wait(3.5)
	if pics != "":
		await _film(1.0)
	print("NET_SET host голем %d %d" % [roundi(gol.pos.x / 4.0), roundi(gol.pos.y / 4.0)])
	_ok("друг проломил стену", await _until(func(): return wall["open"], 10.0))
	await _wait(0.5)
	_ok("клад из стены", g.props.filter(func(p): return p.get("label", "") == "Тайник" and p.has("net")).size() == 1)
	_ok("слез, голем рассыпался", await _until(func(): return gol.dead and g.net.ghost.ride == null, 10.0), gol.job)
	gol = g.deep.Foes.make(g, "golem", (Vector2(b.position) + Vector2(5, 6)) * TS, 3)
	await _wait(3.0)
	_ok("голем цел", not gol.dead and gol.job["step"] != "fall", gol.job["step"])
	_ok("друг вынул кирпич", await _until(func(): return gol.dead, 30.0), gol.job["step"])
	await _wait(1.0)


func _boss_guest() -> void:
	_ok("вместе у дэва", await _boss_down())
	var r: Dictionary = g.deep.rooms[3]
	await _until(func(): return r["step"] == "friend", 15.0)
	_deep_in(3)
	_ok("дэв здесь", await _until(func(): return g.enemies.any(func(e): return e.job.get("kind", "") == "dev"), 6.0))
	var dev = g.enemies.filter(func(e): return e.job.get("kind", "") == "dev")[0]
	var steps := {}
	for k in 60:
		steps[dev.job["step"]] = true
		await _wait(0.1)
	_ok("дэв живёт своей жизнью", steps.size() >= 3, steps)
	_ok("дэв повержен", await _deep_fight(3, func(_e): return true), r["step"])
	await _wait(1.0)
	_deep_mark("клад")
	_ok("голем пришёл", await _until(func(): return g.enemies.any(func(e): return e.job.get("kind", "") == "golem"), 30.0))
	var gol = g.enemies.filter(func(e): return e.job.get("kind", "") == "golem")[0]
	var h = g.hero
	h.pos = gol.pos + Vector2(0, 70)
	await _until(func(): return gol.job["step"] == "stuck" and gol.job["t"] < 1.0, 30.0)
	h.pos = gol.job["spot"]
	g.GolemRide.mount(g, gol)
	_ok("влез", await _until(func(): return h.ride != null and h.ride["step"] == "hold", 5.0), h.ride)
	await _wait(0.4)
	h.ride["need"] = 1
	h.ride["phase"] = "lull"
	h.ride["pt"] = 0.0
	g.GolemRide._pierce(g, h.ride, gol)
	_ok("еду", h.ride != null and h.ride["step"] == "drive" and not g.net.men.is_puppet(gol))
	g.GolemRide.niche(g, Vector2(r["box"].position.x + 5.0, r["box"].position.y + 0.3), 3)
	g.net.deep._name(g, g.props)
	var from: Vector2 = gol.pos
	await _hold([KEY_D], 1.6)
	await _wait(2.0)
	_ok("голем идёт", gol.pos.distance_to(from) > 60.0, gol.pos - from)
	print("NET_SET guest голем %d %d" % [roundi(gol.pos.x / 4.0), roundi(gol.pos.y / 4.0)])
	g.GolemRide.slam(g, gol, (Vector2(r["box"].position) + Vector2(5.0, 0.8)) * TS, 92.0, 9)
	await _wait(1.0)
	_ok("клад из стены", g.props.filter(func(p): return p.get("label", "") == "Тайник" and p.has("net")).size() == 1)
	await _key(KEY_SPACE)
	_ok("спрыгнул", await _until(func(): return h.ride == null, 2.0))
	_ok("голем рассыпался и у меня", await _until(func(): return gol.dead, 4.0), gol.job["step"])
	_ok("второй пришёл", await _until(func(): return g.enemies.any(func(e): return e.job.get("kind", "") == "golem" and not e.dead), 10.0))
	gol = g.enemies.filter(func(e): return e.job.get("kind", "") == "golem" and not e.dead)[0]
	await _wait(3.0)
	_ok("голем кукла", g.net.men.is_puppet(gol) and gol.job["brick"]["pos"].distance_to(gol.pos) < 40.0)
	g._hurt_enemy(gol, gol.hp / 2, Vector2.RIGHT, 0.0)
	await _wait(1.0)
	g._hurt_enemy(gol, 1, Vector2.RIGHT, 0.0)
	_ok("кирпич расшатан", await _until(func(): return gol.job["brick"]["kind"] == "loot", 20.0), [gol.hp, gol.job["loose"], gol.job["step"]])
	g._take_prop(gol.job["brick"])
	_ok("голем рассыпался", await _until(func(): return gol.dead, 6.0), gol.job["step"])
	await _wait(2.0)


# съёмка: друг в зиндане, хозяин пришёл во дворец и вытащил
func _save_host() -> void:
	var pal = g.net.den
	await _until(func(): return pal.friend_caught(), 30.0)
	g.deep._place_hero(g, pal.pit_pos(g) + Vector2(-48, 470))
	g.town.tick = 0.0
	g.town.still_t = 0
	g.town.stream(g, 1.0)
	g.town.ready_now(g)
	await _wait(2.5)
	for e in _around(pal.pit_pos(g), 1400.0):      # стражу у темницы он уже оглушил
		e.stun = 90.0
	await _act([KEY_W], 1.9)
	await _until(func(): return g.net.ghost_at["place"] == g.net.Place.JAIL, 1.0)
	while g.hero.pos.distance_to(pal.pit_pos(g)) > 62.0 and g.hero.pos.y > pal.pit_pos(g).y:
		var d: Vector2 = pal.pit_pos(g) - g.hero.pos
		await _act([KEY_W] if absf(d.x) < 20.0 else [KEY_D if d.x > 0.0 else KEY_A], 0.1)
	await _act([KEY_E], 0.1)
	var end: float = g.time + 9.0
	while g.time < end and not g.net.seen_by(g):
		await _film(0.1)
	await _act([], 0.7)
	await _act([KEY_S], 2.2)
	_ok("спас", g.net.seen_by(g))


func _save_guest() -> void:
	g.hero.coins = 120
	g._arrest("Тебя схватили.")
	_home()
	await _until(func(): return g.net.last_street.distance_to(g.net.den.pit_pos(g)) < 600.0, 25.0)
	await _wait(2.0)
	while g.jail != null:
		await _act([KEY_A], 0.5)
		if g.jail != null:
			await _act([KEY_D], 0.5)
	await _act([], 1.0)
	await _act([KEY_S], 2.0)
	_ok("на воле с добычей", g.hero.coins == 120, g.hero.coins)


func _act(codes: Array, secs: float) -> void:
	for c in codes:
		_press(c, true)
	var end: float = g.time + secs
	while g.time < end:
		await _film(0.01)
	for c in codes:
		_press(c, false)


func _chase_host() -> void:
	_jump_to("bazaar", 31.0, 27.5)
	await _until(func(): return g.net.ghost.pos.distance_to(g.hero.pos) < 900.0, 20.0)
	await _wait(0.5)
	var well := Vector2.ZERO
	for p in g.props:
		if p["name"] == "fountain" and p["pos"].distance_to((g.town.cell_off("bazaar") + Vector2(34.5, 32)) * TS) < 500.0:
			well = p["pos"]
	_ok("фонтан на месте", well != Vector2.ZERO)
	await _wait(4.0)
	# стать на глазах у ближайшего стражника: дальше всё сам и клавишами
	var list := _around(well, 1100.0)
	list.sort_custom(func(a, b): return a.pos.distance_to(well) < b.pos.distance_to(well))
	var e = list[0]
	g.hero.pos = e.pos + (well - e.pos).normalized() * 130.0
	e.face = (g.hero.pos - e.pos).angle()
	await _until(func(): return list.any(func(q): return q.state == "chase" and not q.far), 8.0)
	var end: float = g.time + 13.0
	var k := roundi((g.hero.pos - well).angle() / (TAU / 8.0))
	while g.time < end:
		var to: Vector2 = well + Vector2(cos(k * TAU / 8.0) * 125.0, sin(k * TAU / 8.0) * 100.0)
		var d: Vector2 = to - g.hero.pos
		if d.length() < 40.0:
			k += 1
			continue
		var keys := []
		if absf(d.x) > 16.0:
			keys.append(KEY_D if d.x > 0.0 else KEY_A)
		if absf(d.y) > 16.0:
			keys.append(KEY_S if d.y > 0.0 else KEY_W)
		var was: Vector2 = g.hero.pos
		await _act(keys, 0.12)
		if g.hero.pos.distance_to(was) < 3.0:      # упёрся в столб: дальше по кругу
			k += 1
	print("NET_FILM погоня ", list.map(func(q): return [q.state, q.far]), " hp ", g.hero.hp)


func _around(at: Vector2, r: float) -> Array:
	return g.enemies.filter(func(e): return g.net.men.plain(e) and e.pos.distance_to(at) < r)


func _chase_guest() -> void:
	await _until(func(): return g.net.ghost.pos.distance_to(g.town.cell_off("bazaar") * TS) < 3500.0, 20.0)
	_jump_to("bazaar", 26.4, 34.0)
	await _until(func(): return _around(g.net.ghost.pos, 1000.0).any(func(e): return e.state == "chase" and e.far), 20.0)
	await _act([], 0.8)
	await _act([KEY_W], 0.9)
	await _act([KEY_SHIFT, KEY_W], 0.4)
	await _act([KEY_E], 0.1)
	await _act([], 1.3)
	await _act([KEY_SHIFT, KEY_S], 0.5)
	await _act([KEY_SHIFT, KEY_D], 2.4)
	await _act([KEY_D], 1.6)
	await _act([KEY_W], 0.3)
	await _act([KEY_E], 0.1)
	await _act([], 1.4)
	print("NET_FILM добыча ", g.hero.coins, " ", g.hero.pos / TS - g.town.cell_off("bazaar"))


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


# ---------- плохая связь и обрывы ----------

# адрес цифрами: клавишами, как это сделает друг
func _by_address() -> void:
	await _until(func(): return not g.net.found.is_empty(), 60.0)
	await _pick("ВВЕСТИ")
	for k in 15:
		await _key(KEY_BACKSPACE)
	var goal := OS.get_environment("NET_ADDR") if OS.has_environment("NET_ADDR") else "127.0.0.1"      # вход через Hamachi: NET_ADDR=25.…
	for ch in goal.insert(goal.length() - 1, "x"):
		var e := InputEventKey.new()
		e.keycode = KEY_PERIOD if ch == "." else (KEY_X if ch == "x" else KEY_0 + int(ch))
		e.unicode = ch.unicode_at(0)
		e.pressed = true
		Input.parse_input_event(e)
		await process_frame
	_ok("адрес набран", g.menu.ask.get("typed", "") == goal, g.menu.ask)
	if goal == "127.0.0.1":
		g.net.port += 5                  # там сидит плохой провод
	await _key(KEY_ENTER)
	_ok("впустили", await _until(func(): return g.net.joined, 15.0), g.net.news)


# провод между игрой и игрой: задержка 40–160 мс, каждое двадцатое письмо пропадает, порядок путается
func _wire() -> void:
	var net = load("res://net.gd")
	var near := PacketPeerUDP.new()
	var far := PacketPeerUDP.new()
	near.bind(net.port + 5, "127.0.0.1")
	far.bind(0, "127.0.0.1")
	far.set_dest_address("127.0.0.1", net.port)
	var line := []
	var back := 0
	var lost := 0
	var sent := 0
	var idle := Time.get_ticks_msec()
	while Time.get_ticks_msec() - idle < (90000 if back == 0 else 8000):
		var now := Time.get_ticks_msec()
		for side in [near, far]:
			while side.get_available_packet_count() > 0:
				var b: PackedByteArray = side.get_packet()
				if side == near:
					back = near.get_packet_port()
					near.set_dest_address("127.0.0.1", back)
				idle = now
				sent += 1
				if randf() < 0.05:
					lost += 1
				else:
					line.append([now + randi_range(40, 160), far if side == near else near, b])
		for it in line:
			if it[0] <= now:
				it[1].put_packet(it[2])
		line = line.filter(func(it): return it[0] > now)
		OS.delay_msec(2)
	print("NET_WIRE писем %d, пропало %d" % [sent, lost])
	quit(0)


# у друга выключили компьютер
func _cut_guest() -> void:
	_jump_to("bazaar", 30.0, 30.0)
	await _wait(2.0)
	print("NET_RESULT guest true []")
	await _wait(0.2)
	OS.kill(OS.get_process_id())


func _cut_host() -> void:
	_jump_to("bazaar", 33.0, 30.0)
	_ok("друг рядом", await _until(func(): return g.net.seen_by(g), 15.0))
	var t := Time.get_ticks_msec()
	_ok("друг пропал", await _until(func(): return not g.net.there, 25.0))
	print("NET заметил за ", Time.get_ticks_msec() - t)
	await _wait(1.0)
	_ok("игра идёт", g.mode == "play" and g.net.role == g.net.HOST and g.net.ghost == null and g.enemies.all(func(e): return not e.far))
	g._save()
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_ok("сохранение цело", d is Dictionary and d["name"] == "Рустам")


# выключили компьютер хозяина
func _gone_host() -> void:
	await _wait(3.0)
	print("NET_RESULT host true []")
	await _wait(0.2)
	OS.kill(OS.get_process_id())


func _gone_guest() -> void:
	var before := FileAccess.get_file_as_string(SAVE)
	var was: int = g.get_instance_id()
	g.deep.enter(g)
	await _boot(was)
	_ok("вернулся к себе", not g.foreign and g.hero_name == "Тимур" and g.bank == 77 and "пропала" in String(g.menu.ask.get("text", "")), [g.foreign, g.hero_name, g.bank, g.menu.ask])
	_ok("сохранение цело", FileAccess.get_file_as_string(SAVE) == before)


# вредитель: случайные байты, обрезанные и раздутые письма, позы без входа
func _junk() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var net = load("res://net.gd").new()
	var u := PacketPeerUDP.new()
	u.bind(0, "0.0.0.0")
	for port in [net.port, net.seek_port]:
		u.set_dest_address("127.0.0.1", port)
		for k in 400:
			var b := PackedByteArray()
			for i in rng.randi_range(0, 200):
				b.append(rng.randi() & 255)
			u.put_packet(b)
	# молчуны занимают все места: через пять секунд их выставят
	for k in 3:
		var q := ENetConnection.new()
		q.create_host(1, 2)
		q.connect_to_host("127.0.0.1", net.port, 2)
		for j in 20:
			q.service(5)
		set_meta("mute%d" % k, q)
	for round in 6:
		var w := ENetConnection.new()
		w.create_host(1, 2)
		var p := w.connect_to_host("127.0.0.1", net.port, 2)
		var sent := false
		for k in 60:
			var ev := w.service(10)
			if ev[0] == ENetConnection.EVENT_CONNECT:
				sent = true
				var hello = net.Pen.new(net.Msg.HELLO)
				hello.s.put_u16(net.PROTO)
				hello.s.put_u32(net.map_mark(load("res://game.gd")))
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


# ---------- дворы и лавки ----------

func _yard_door(cell: String) -> Dictionary:
	return g.houses.doors.filter(func(d): return d["kind"] == "mine" and d["cell"] == cell)[0]


func _yard_host() -> void:
	var Y = g.Yard
	var S = g.Shop
	g.bank = 900
	g.own_purse = 900
	var d := _yard_door("mahalla")
	_ok("купил", Y._buy(g, d) == "" and Y.lots.size() == 1 and Y.lots[0]["own"] == "", Y.lots.size())
	Y.lots[0]["land"] = Y.Land.OLD.duplicate()
	Y.lots[0]["blocks"] = {}      # готовую лавку убираем: тут свои места
	Y.lots[0]["shop"]["crew"] = {"guard": {"nm": "Норбек", "style": "smith", "lv": 2, "wage": 18}}
	for r in Y.res:
		Y.res[r] = 90
	g.hero.pos = d["at"] + Vector2(0, 20)
	g.houses.enter(g, d)
	var lot: Dictionary = Y.here(g)
	for q in [[4, 4], [6, 4], [8, 4]]:
		Y.put(g, lot, Vector2i(q[0], q[1]), "counter")
	for k in 5:
		lot["shop"]["goods"].append(S.ware(g, "kumgan", false))
	S.fill(lot)
	lot["dog"] = 1
	_ok("кормушка", Y.put(g, lot, Vector2i(4, 9), "byre"))
	for id in ["camel", "goose", "rabbit"]:
		g.Herd.add(g, id)
	g.Herd.own[1]["ready"] = true
	g.houses.leave(g, Vector2.INF, true)
	# друг купил свой двор и построил прилавок
	_ok("двор друга", await _until(func(): return Y.lots.size() == 2 and Y.lots[1]["own"] == "Тимур" and Y.lots[1]["blocks"].size() == 2, 30.0), Y.lots.map(func(l): return [l["own"], l["blocks"].size()]))
	_ok("склад друга", int(Y.wards.get("Тимур", {}).get("wood", 0)) == 46, Y.wards)
	_ok("соперник", not g.net.yard.rival(g).is_empty() and not g.net.yard.mine(g, Y.lots[1]))
	# друг купил вещь днём и стянул ночью: пёс поднял шум
	_ok("друг купил", await _until(func(): return lot["shop"]["goods"].size() == 4 and int(lot["shop"]["till"]) > 0, 20.0), [lot["shop"]["goods"].size(), lot["shop"]["till"]])
	_ok("грабят", await _until(func(): return g.net.yard.alarm > 0.0, 20.0) and lot["shop"]["goods"].size() == 3, lot["shop"]["goods"].size())
	g.hero.pos = d["at"] + Vector2(0, 20)
	g.houses.enter(g, d)
	await _until(func(): return g.net.with_friend(), 5.0)
	g.hero.pos = g.net.ghost.pos + Vector2(30, 0)
	await _wait(0.3)
	_ok("схватить", not g.net.yard.target(g).is_empty(), [g.net.yard.alarm, g.net.with_friend()])
	g.net.yard.caught(g)
	g.Talk.on["opts"][2]["act"].call()
	g.Talk.close()
	_ok("товар назад", await _until(func(): return lot["shop"]["goods"].size() == 4, 10.0), lot["shop"]["goods"].size())
	# общий двор: друг ставит у меня стену
	Y.shared = true
	_ok("друг строит у меня", await _until(func(): return lot["blocks"].has("10,8"), 20.0), lot["blocks"].keys())
	_ok("хозяин тот же", lot["own"] == "")
	# касса одна: нажали оба. Письма в пути могут поделить выручку, но вместе выйдет не больше, чем лежало
	lot["shop"]["till"] = 37
	await _wait(1.6)
	var had: int = g.hero.coins
	S.cash(g, lot)
	await _until(func(): return lot["blocks"].has("10,9") or lot["blocks"].has("10,10"), 15.0)
	var out := int(lot["shop"].get("paid", 0))
	_ok("выручка один раз", (g.hero.coins > had or lot["blocks"].has("10,9")) and out >= 32 and out <= 37 and int(lot["shop"]["till"]) == 0, [g.hero.coins - had, lot["blocks"].has("10,9"), lot["shop"]["till"], out])
	# друг переехал: прежнего двора нет ни у кого
	_ok("друг переехал", await _until(func(): return Y.lots.size() == 2 and Y.lots[1]["cell"] != "bazaar", 25.0), Y.lots.map(func(l): return l["cell"]))
	await _wait(4.0)
	print("NET_SET дворы ", _yards())
	await _until(func(): return not g.net.there, 30.0)
	# сохранение помнит двор друга
	g._save()
	var kept = JSON.parse_string(FileAccess.get_file_as_string(g.save_path))
	_ok("сохранил двор друга", kept["yard"]["lots"].size() == 2 and kept["yard"]["wards"].has("Тимур"))


func _beasts(lot: Dictionary) -> Array:
	var out := []
	g.Herd.objects(g, lot, g.Herd.pen_of(g, lot), g.hero.pos, out)
	return out


func _yards() -> String:
	return " ".join(g.Yard.lots.map(func(l): return "%s:%s:%d:%d" % [l["id"], l["own"], l["blocks"].size(), l["shop"]["goods"].size()]))


func _yard_guest() -> void:
	var Y = g.Yard
	_ok("вижу двор", await _until(func(): return Y.lots.size() == 1 and Y.lots[0]["shop"]["goods"].size() == 5, 30.0), Y.lots.size())
	if Y.lots.is_empty():
		return
	var lot: Dictionary = Y.lots[0]
	_ok("сторож друга виден", lot["shop"]["crew"].get("guard", {}).get("lv", -1) == 2, lot["shop"]["crew"])
	_ok("не мой", lot["own"] == "" and not g.net.yard.mine(g, lot))
	g.own_purse = 1600
	g.hero.coins = 100
	var d := _yard_door("bazaar")
	_ok("купил", Y._buy(g, d) == "" and Y.lots.size() == 2 and Y.lots[1]["own"] == "Тимур" and g.own_purse < 600, [Y.lots.size(), g.own_purse])
	Y.lots[1]["land"] = Y.Land.OLD.duplicate()
	Y.lots[1]["blocks"] = {}
	Y.res["wood"] = 50
	g.hero.pos = d["at"] + Vector2(0, 20)
	g.houses.enter(g, d)
	Y.put(g, Y.here(g), Vector2i(5, 5), "counter")
	Y.put(g, Y.here(g), Vector2i(8, 5), "counter")
	await _wait(2.5)
	g.houses.leave(g, Vector2.INF, true)
	# в лавке хозяина: днём покупаю
	d = g.houses.doors.filter(func(q): return q["id"] == lot["id"])[0]
	_ok("дверь", d["kind"] == "mine" and "хозяин" in Y.label(d, g), Y.label(d, g))
	g.hero.pos = d["at"] + Vector2(0, 20)
	g.houses.enter(g, d)
	lot = Y.here(g)
	_ok("звери друга те же", await _until(func(): return lot.get("herd", []) == [["camel", 0], ["goose", 2], ["rabbit", 0]] and g.Herd.live.size() == 3, 10.0), [lot.get("herd"), g.Herd.live.size(), g.Herd.own.size()])
	_ok("чужих не доят", g.Herd.own.is_empty() and not _beasts(lot).any(func(o): return not String(o["verb"]).begins_with("погладить")) and _beasts(lot).size() == 3, _beasts(lot).map(func(o): return o["verb"]))
	g.hero.coins = 100
	g.net.yard.counter(g, lot)
	g.Talk.on["opts"][0]["act"].call()
	g.Talk.close()
	_ok("покупка", g.hero.bag.size() == 1 and g.hero.coins < 100, [g.hero.bag.size(), g.hero.coins])
	await _wait(2.0)
	# ночью стягиваю: часы у гостя подвинем на миг
	var was: float = g.clock
	g.clock = 900.0
	g.net.yard.counter(g, lot)
	g.clock = was
	_ok("стянул", g.hero.bag.size() == 2 and g.net.yard.swiped.size() == 1)
	_ok("поймали", await _until(func(): return not g.houses.on, 20.0) and g.hero.bag.size() == 1 and g.net.yard.swiped.is_empty(), [g.houses.on, g.hero.bag.size()])
	_ok("общий", await _until(func(): return Y.shared, 10.0) and g.net.yard.mine(g, Y.lots[0]))
	g.hero.pos = d["at"] + Vector2(0, 20)
	g.houses.enter(g, d)
	lot = Y.here(g)
	_ok("стена", Y.put(g, lot, Vector2i(10, 8), "fence"))
	await _until(func(): return int(lot["shop"]["till"]) == 37, 15.0)
	var had: int = g.hero.coins
	g.Shop.cash(g, lot)
	await _wait(2.5)
	_ok("отметка", Y.put(g, lot, Vector2i(10, 9 if g.hero.coins > had else 10), "fence"), g.hero.coins - had)
	await _wait(1.5)
	# переезд: старый двор продан и обратно не всплывает
	g.own_purse = 3000
	var to: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine" and Y.lot_of(q["id"]).is_empty() and not q["cell"] in ["mahalla", "bazaar"])[0]
	Y._move(g, to, Y.lots.filter(func(l): return l["own"] == "Тимур")[0])
	await _wait(6.0)
	_ok("переехал", Y.lots.size() == 2 and not Y.lots.any(func(l): return l["cell"] == "bazaar"), Y.lots.map(func(l): return l["cell"]))
	# житель из заданий при игре вдвоём: друг его бьёт насмерть, а он падает и потом встаёт
	var named = g.Strangers._man(g, "citizen", g.hero.pos.x / TS + 1.0, g.hero.pos.y / TS, func(_g, _e, _dt): pass, {"dweller": "umid"})
	g._kill_enemy(named, false)
	_ok("житель задания упал", named.dead and named.job.has("faint"))
	_ok("и встал", await _until(func(): return not named.dead and named.hp > 0, g.FAINT + 6.0), [named.dead, named.hp])
	print("NET_SET дворы ", _yards())
	g.net.close()
	await _wait(0.5)


# ---------- снова в гостях: что сделано вдвоём, тем и осталось ----------

func _lines() -> Array:
	var out := _named("line")
	out.sort_custom(func(a, b): return a["net"] < b["net"])
	return out


func _again_host() -> void:
	var Y = g.Yard
	await _wait(1.0)
	g.hero.pos = _lines()[0]["pos"] + Vector2(0, 40)
	await _wait(1.0)
	# один халат на двоих: снимают разом
	g.Mask.on = true
	await _wait(0.12)
	var line: Dictionary = _lines()[0]
	if not line["taken"]:
		g.Robe.take(g, line)
	await _wait(2.0)
	_ok("MP-02 халат у хозяина", g.Robe.on != "")
	# одну землю купили разом
	g.bank = 3000
	g.own_purse = 3000
	var d := _yard_door("bazaar")
	g.Mask.on = false
	_ok("MP-14 купил", Y._buy(g, d) == "" and Y.lots.size() == 1)
	await _wait(5.0)
	_ok("MP-14 земля хозяина", Y.lots.size() == 1 and Y.lots[0]["own"] == "", Y.lots.map(func(l): return l["own"]))
	# купил соседнюю землю: друг во дворе это видит
	g.hero.pos = d["at"] + Vector2(0, 20)
	g.houses.enter(g, d)
	_ok("друг во дворе", await _until(func(): return g.net.seen_by(g), 20.0))
	await _wait(1.0)
	var lot: Dictionary = Y.here(g)
	lot["land"].append("garden")
	Y.rebuild(g)
	await _wait(3.0)
	g.houses.leave(g, Vector2.INF, true)
	# бросил монеты, пока друг в доме
	await _until(func(): return g.net.ghost_at.get("place", -1) == g.net.Place.HOUSE and g.net.ghost_at["home"] != String(d["id"]).hash() & 0xffffffff, 20.0)
	g.Sochki._heap(g, g.hero.pos + Vector2(60, 0), true)
	g.Sochki.heaps[-1]["idle"] = -99.0
	# булава на земле
	g.hero.weapon = {"id": "mace", "dur": 7, "max": 10, "src": ""}
	g.hero.holster = false
	g.hero.blade_on = ""
	g._drop_active_weapon()
	_ok("гость ушёл", await _until(func(): return not g.net.there, 40.0))
	_ok("MP-07 склад друга", int(Y.wards.get("Тимур", {}).get("wood", 0)) == 3 and int(Y.wards["Тимур"]["iron"]) == 2, Y.wards)
	_ok("MP-05 верёвка пуста", _lines()[1]["taken"])
	_ok("гость снова", await _until(func(): return g.net.with_friend(), 60.0))
	await _wait(6.0)


func _again_guest() -> void:
	var Y = g.Yard
	g.hero.pos = _lines()[0]["pos"] + Vector2(20, 40)
	_ok("MP-11 платок друга", await _until(func(): return g.net.ghost_at.get("mask", false), 20.0) and not g.Mask.on)
	print("снял ", _lines()[0]["taken"])
	if not _lines()[0]["taken"]:
		g.Robe.take(g, _lines()[0])
	await _wait(2.0)
	_ok("MP-02 у гостя нет", g.Robe.on == "" and _lines()[0]["taken"], g.Robe.on)
	g.own_purse = 3000
	g.hero.coins = 0
	await _until(func(): return not g.net.ghost_at.get("mask", true), 20.0)
	Y._buy(g, _yard_door("bazaar"))
	_ok("MP-14 монеты назад", await _until(func(): return g.own_purse == 3000 and Y.lots.size() == 1 and Y.lots[0]["own"] == "", 8.0), [g.own_purse, Y.lots.map(func(l): return l["own"])])
	var d := _yard_door("bazaar")
	g.hero.pos = d["at"] + Vector2(0, 20)
	g.houses.enter(g, d)
	var lot: Dictionary = Y.here(g)
	_ok("MP-08 земля куплена", await _until(func(): return "garden" in Y.here(g).get("land", []), 15.0), lot.get("land"))
	await _wait(0.5)
	var open := 0      # новый кусок пуст: ходить можно по всему
	for q in Y.Land.cells({"land": ["garden"]}):
		if g.lvl.is_floor((Y.org(g) + q).x, (Y.org(g) + q).y):
			open += 1
	_ok("MP-08 проходима", open > 20, open)
	g.houses.leave(g, Vector2.INF, true)
	# материал носил, а земли ещё нет
	Y.res["wood"] = 3
	g.smithy.iron = 2
	g.hero.pos = _lines()[1]["pos"] + Vector2(0, 40)
	await _wait(1.0)
	g.Robe.take(g, _lines()[1])
	await _wait(1.0)
	var home: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "poor" and q["cell"] == d["cell"])[0]
	g.hero.pos = home["at"] + Vector2(0, 20)
	g.houses.enter(g, home)
	await _wait(4.0)
	g.houses.leave(g, Vector2.INF, true)
	g.hero.pos = d["at"] + Vector2(0, 30)
	_ok("MP-10 кучка видна", await _until(func(): return not g.Sochki.heaps.is_empty(), 5.0), g.net.seen_by(g))
	await _wait(1.0)
	var was: int = g.get_instance_id()
	g._return_to_title_from_pause()
	await _boot(was)
	was = g.get_instance_id()
	g.net.join("127.0.0.1", g.net.port, "Рустам")
	await _boot(was)
	Y = g.Yard
	_ok("снова в городе", await _until(func(): return g.net.with_friend(), 20.0))
	g.god = true
	_ok("MP-07 материал цел", await _until(func(): return int(Y.res["wood"]) == 3 and g.smithy.iron == 2, 8.0), [Y.res, g.smithy.iron])
	_ok("MP-05 верёвки пусты", await _until(func(): return _lines()[0]["taken"] and _lines()[1]["taken"], 5.0), _lines().map(func(p): return p["taken"]))
	g.hero.pos = g.net.ghost.pos
	_ok("MP-05 булава видна", await _until(func(): return not _fallen().is_empty(), 5.0))
	await _wait(1.0)


# ---------- деревья и халат вдвоём ----------

# большое дикое дерево подальше от людей: у обоих копий выберется одно и то же
func _tree() -> Dictionary:
	var list: Array = g.town.props_all.filter(func(p): return p.has("tid") and p["tree"] != "uzum" and not p["holy"] and p.get("up", 3) == 3 \
		and not g.enemies.any(func(e): return e.pos.distance_to(p["pos"]) < 260.0))
	list.sort_custom(func(a, b): return a["tid"] < b["tid"])
	return {} if list.is_empty() else list[0]


func _stumps() -> Array:
	return g.town.props_all.filter(func(p): return p.has("tid") and g.Orchard.st["cut"].has(p["tid"]) and p["name"] == "tonka")


func _fell_one() -> bool:
	var p := _tree()
	if p.is_empty():
		return false
	g.hero.pos = p["pos"] + Vector2(-40, 4)
	await _wait(1.0)
	g.Orchard.fell(g, p)
	return p["name"] == "tonka"


func _trees_host() -> void:
	_ok("пень от друга", await _until(func(): return _stumps().size() >= 2, 60.0), g.Orchard.st["cut"])
	await _wait(1.0)
	_ok("срубил при друге", await _fell_one())
	await _until(func(): return not g.net.there, 40.0)


func _trees_guest() -> void:
	_ok("пень с порога", await _until(func(): return _stumps().size() >= 1, 20.0), g.Orchard.st["cut"])
	var p := _tree()
	_ok("есть дерево", not p.is_empty())
	if p.is_empty():
		return
	g.hero.pos = p["pos"] + Vector2(-40, 4)
	await _wait(1.5)
	# рубит сам, тем же входом, что и левая кнопка
	var end := Time.get_ticks_msec() + 20000
	while p["name"] != "tonka" and Time.get_ticks_msec() < end:
		if g.hero.ride == null:
			g.inp["attack"] = true
			g.inp["aim"] = p["pos"] + Vector2(0, -50)
			g.Orchard.input(g)
		await process_frame
	_ok("гость рубит", p["name"] == "tonka", [p["name"], p["hits"], g.hero.ride])
	await _wait(1.0)
	var logs: Array = g.Orchard.drops.filter(func(q): return q["drop"] == "wood")
	var was := int(g.Yard.bag.get("wood", 0))
	if not logs.is_empty():
		g.hero.pos = logs[0]["pos"]
	_ok("поленья гостю", await _until(func(): return int(g.Yard.bag.get("wood", 0)) > was, 5.0), [logs.size(), was])
	_ok("пень хозяина виден", await _until(func(): return _stumps().size() >= 3, 40.0), g.Orchard.st["cut"])
	# халат с верёвки виден в сумке и там же снимается
	var lines: Array = g.town.props_all.filter(func(q): return q["kind"] == "robe" and not q["taken"])
	_ok("есть халат", not lines.is_empty())
	if lines.is_empty():
		return
	g.Robe.take(g, lines[0])
	var Carry: Script = load("res://carry.gd")
	Carry.frame(g.pause, g, Carry.BODY.get_center(), {"press": true})
	_ok("халат снят в сумке", g.Robe.on == "", g.Robe.on)


# ---------- обустройство огорода и чай вдвоём ----------

func _inside(d: Dictionary) -> Dictionary:
	g.hero.pos = d["at"] + Vector2(0, 20)
	g.houses.enter(g, d)
	return g.Yard.here(g)


# стол хозяина в логове: первая клетка, где на нём есть посуда
func _tea_table(lot: Dictionary) -> String:
	for k in lot.get("top", {}):
		if lot["blocks"].has(k) and not lot["top"][k].is_empty():
			return k
	return ""


func _ferma_host() -> void:
	var Y = g.Yard
	var Fm = Y.Ferma
	g.bank = 900
	g.own_purse = 900
	# чайный стол в своём логове
	g._enter_lair()
	g.scene = null
	await _wait(0.5)
	var lair: Dictionary = Y.Burrow.lot
	var free: Array = lair["dug"].keys().filter(func(k): return not lair["blocks"].has(k))
	lair["blocks"][free[0]] = ["table_low", 1]
	g.Tableware.seed_tables(lair)
	var table := _tea_table(lair)
	var cups: int = lair["top"].get(table, []).size()
	_ok("чайный стол", table != "" and cups > 0, [free[0], lair.get("top")])
	g.dest = "home"
	g._new_run()
	g.scene = null
	await _wait(0.5)
	# свой огород
	var d := _yard_door("mahalla")
	_ok("купил", Y._buy(g, d) == "" and Y.lots.size() == 1)
	Y.Estate.lay(Y.lots[0], "garden")
	for r in Y.res:
		Y.res[r] = 90
	var lot := _inside(d)
	g.hero.coins = 500
	Fm.room_ = "garden"
	var done := true
	for q in [[-6, 12, "fence"], [-5, 12, "fence"], [-3, 12, "gate"], [-6, 9, "vine"], [-1, 9, "water"], [-1, 10, "soil"]]:
		done = Fm.place(g, lot, Vector2i(q[0], q[1]), q[2]) and done
	Y.Turns.mark(lot, "-6,9", 1)
	_ok("расставил", done)
	g.houses.leave(g, Vector2.INF, true)
	# друг расставил у себя
	var got := await _until(func(): return Y.lots.size() == 2 and Y.lots[1]["blocks"].has("-5,12") and String(Y.lots[1].get("beds", {}).get("-1,13", {}).get("crop", "")) == "turp", 45.0)
	_ok("огород друга у меня", got, Y.lots.map(func(l): return [l["own"], l["blocks"].keys()]))
	if got:
		var his: Dictionary = Y.lots[1]
		_ok("запас друга и пометка", Fm.spare(his, "fence") == 1 and "garden" in his.get("mine", []) and not his["blocks"].has("-4,12"), [his.get("stock"), his.get("mine")])
		_ok("поворот друга", Y.Turns.of(his, "-6,9") == 1, Y.Turns.of(his, "-6,9"))
	# друг взял пиалу с моего стола
	_ok("чай: друг взял посуду", await _until(func(): return lair["top"].get(table, []).size() == cups - 1, 30.0), [cups, lair["top"].get(table, []).size()])
	print("NET_SET ферма ", _yards())
	await _until(func(): return not g.net.there, 30.0)


func _ferma_guest() -> void:
	var Y = g.Yard
	var Fm = Y.Ferma
	_ok("вижу обстановку хозяина", await _until(func(): return Y.lots.size() == 1 and Y.lots[0]["blocks"].has("-6,9") and Y.lots[0]["floors"].get("-1,10", "") == "soil", 40.0), Y.lots.map(func(l): return l["blocks"].keys()))
	if Y.lots.is_empty():
		return
	var theirs: Dictionary = Y.lots[0]
	_ok("поворот хозяина", Y.Turns.of(theirs, "-6,9") == 1 and theirs["blocks"].has("-3,12"))
	g.own_purse = 1600
	g.hero.coins = 500
	var d := _yard_door("bazaar")
	_ok("купил", Y._buy(g, d) == "" and Y.lots.size() == 2)
	Y.Estate.lay(Y.lot_of(d["id"]), "garden")
	Y.res["wood"] = 50
	Y.res["stone"] = 20
	var lot := _inside(d)
	g.hero.pos = Y.foot(g, Vector2i(-3, 10)) - Vector2(0, 20)
	_ok("у себя обустраивать можно", Fm.room(g, lot) == "garden", Fm.room(g, lot))
	Fm.room_ = "garden"
	var done := true
	for x in [-6, -5, -4]:
		done = Fm.place(g, lot, Vector2i(x, 12), "fence") and done
	done = Fm.place(g, lot, Vector2i(-6, 9), "vine") and done
	Y.Turns.mark(lot, "-6,9", 1)
	done = Fm.erase(g, lot, Vector2i(-4, 12)) and done
	done = Fm.place(g, lot, Vector2i(-1, 13), "bed") and done
	g.Farm.sow(g, g.Stead.bed(lot, "-1,13"), "turp")
	_ok("расставил", done)
	await _wait(5.0)
	lot = Y.lot_of(d["id"])
	_ok("моё не откатилось", lot["blocks"].has("-5,12") and not lot["blocks"].has("-4,12") and Fm.spare(lot, "fence") == 1 and String(lot["beds"].get("-1,13", {}).get("crop", "")) == "turp", [lot["blocks"].keys(), lot.get("stock")])
	g.houses.leave(g, Vector2.INF, true)
	# в чужом огороде не хозяйничаю
	d = g.houses.doors.filter(func(q): return q["id"] == theirs["id"])[0]
	var other := _inside(d)
	g.hero.pos = Y.foot(g, Vector2i(-3, 10)) - Vector2(0, 20)
	_ok("в чужом нельзя", Fm.room(g, other) == "", Fm.room(g, other))
	g.houses.leave(g, Vector2.INF, true)
	# чай в логове хозяина
	g._enter_lair()
	g.scene = null
	await _wait(1.5)
	var lair: Dictionary = Y.Burrow.lot
	var table := _tea_table(lair)
	_ok("вижу чайный стол", table != "", lair.get("top"))
	if table != "":
		var q: Dictionary = lair["top"][table][0]
		var at: Vector2 = g.Tableware.rect(g, lair, table, q).get_center()
		g.den.pos = g.Tableware.foot(g, table) + Vector2(0, 10)      # в логове вор ходит по den.pos
		g.Talk.on = null
		_ok("взял пиалу", g.Tableware.click(g, lair, false, true, at, Vector2(20, 20)) and not g.Tableware.hand.is_empty(), [g.Tableware.hand, g.Talk.on != null, g.inspect != null, g.Stage.on.is_empty(), g.Yard.building, g.Tableware.near(g, table)])
	await _wait(5.0)
	print("NET_SET ферма ", _yards())
