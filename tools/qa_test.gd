extends SceneTree
# Проверки по QA-отчёту 23.12: вещи и сохранение не теряются. Нужна пустая папка сохранений (XDG_DATA_HOME).
# Запуск: godot --headless --fixed-fps 60 --path . -s res://tools/qa_test.gd
const SAVE := "user://save.json"
const BASE := {"name": "Тимур", "runs": 5, "day_n": 9, "bank": 321, "diff": "shadow", "sling_start": true, "clock": 900.0,
	"tutor": {"done": true, "step": 6, "school": true}, "story": {"seen": ["prologue", "school_done", "fence_intro", "seal", "friend"]}, "seen": ["home", "bazaar"],
	"inventory_hand": {"id": "axe", "dur": 4, "max": 10, "src": "stall:Карим"}, "pen": [{"kind": "dog", "owner": "", "hid": 0, "lv": 3, "own": true, "with": true}]}
var g
var bad := []


func _initialize() -> void:
	if FileAccess.file_exists(SAVE):
		print("QA_RESULT false [нужна пустая папка сохранений: задай XDG_DATA_HOME]")
		quit(1)
		return
	_put(BASE)
	change_scene_to_file("res://game.tscn")
	_go.call_deferred()


func _put(d: Dictionary) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))


func _read() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	return d if d is Dictionary else {}


func _ok(name: String, good: bool, what = "") -> void:
	if not good:
		bad.append(name)
	print("QA %s %s %s" % [name, "ok" if good else "ПЛОХО", "" if good else str(what)])


func _wait(secs: float) -> void:
	for k in maxi(1, int(secs * 60.0)):
		await process_frame


func _boot() -> void:
	var was = g.get_instance_id() if is_instance_valid(g) else 0
	for k in 3600:
		await process_frame
		if current_scene != null and current_scene.is_node_ready() and current_scene.get_instance_id() != was and not current_scene.menu.waiting:
			break
	g = current_scene
	await _wait(0.5)


func _again(d: Dictionary) -> void:
	_put(d)
	g._restart({})
	await _boot()


func _lair() -> void:
	g._play_from_title()
	await _wait(0.3)
	g.scene = null


func _out() -> void:
	g.dest = "home"
	g._new_run()
	g.scene = null
	g.god = true
	await _wait(0.5)


func _arms() -> Array:
	var out := []
	if g.hero.weapon != null:
		out.append(g.hero.weapon["id"])
	for it in g.hero.inv:
		if it["k"] == "weapon":
			out.append(it["id"])
	out.sort()
	return out


func _go() -> void:
	await _boot()

	# 75: простоявшая на заставке копия не затирает свежую игру
	var newer := BASE.duplicate(true)
	newer["name"] = "Новый"
	_put(newer)
	_ok("75 копия видит чужую запись", g._save_stale())
	g._activate_title_item(0)      # «Продолжить»: сначала перечитать
	await _boot()
	_ok("75 перечитано", g.hero_name == "Новый", g.hero_name)

	# 04: пёс на прогулке есть в сохранении
	await _again(BASE)
	await _lair()
	await _out()
	g._save()
	var pen: Array = _read().get("pen", [])
	_ok("04 пёс записан", pen.size() == 1 and pen[0]["kind"] == "dog" and g.hero.pets.size() == 1, pen)

	# 01: банщик отдаёт сданный топор
	var spear := {"k": "weapon", "id": "spear", "dur": 7, "max": 12, "src": ""}
	g.hero.inv = [spear]
	var bath = null
	for d in g.houses.doors:
		if d["kind"] == "bath":
			bath = d
			break
	g.houses.enter(g, bath)
	g.pause.use(g, {"k": "weapon", "i": 0})
	g.houses.leave(g, Vector2.INF, true)
	_ok("01 баня", _arms() == ["axe", "spear"] and g.hero.weapon["id"] == "axe", _arms())

	# 05: торговец забирает только краденый экземпляр
	await _again(BASE.merged({"clock": 200.0, "day": true}, true))
	await _lair()
	g.dest = "bazaar"
	g._new_run()
	g.scene = null
	g.god = true
	await _wait(1.0)
	g.hero.inv = []
	var m = null
	for e in g.enemies:
		if e.type == "merchant" and e.stall != null and not e.dead:
			m = e
			break
	var own: Dictionary = g.hero.weapon
	g._apply_good("axe", true, m)
	var had: int = m.stall["goods"].count("axe")
	g.pause.use(g, {"k": "weapon", "i": 0})      # снова своё в руку, краденое в сумку
	g._merchant_reclaim(m)
	_ok("05 своё цело", g.hero.weapon != null and g.hero.weapon["dur"] == own["dur"] and _arms() == ["axe"], _arms())
	_ok("05 вернулось на прилавок", m.stall["goods"].count("axe") == had + 1, m.stall["goods"])

	# 29: железо с пустым кошельком доходит домой и записано
	g.hero.coins = 0
	g.smithy.bag = 1
	var iron: int = g.smithy.iron
	g.go_home()
	_ok("29 железо", g.Yard.have(g, "iron") == iron + 1 and int(_read().get("smith", {}).get("iron", 0)) + int(_read().get("pouch", {}).get("iron", 0)) == iron + 1, [_read().get("smith"), _read().get("pouch")])

	# 48: урок не трогает только что взятое оружие
	await _again(BASE)
	await _lair()
	g.pause.use(g, {"k": "hand"})
	g.hero.inv.append({"k": "weapon", "id": "spear", "dur": 8, "max": 12, "src": ""})
	g.pause.use(g, {"k": "weapon", "i": g.hero.inv.size() - 1})
	var before := _arms()
	g.school.start(g)
	g.school.finish(g, true)
	_ok("48 урок", _arms() == before and g.hero.weapon["id"] == "spear", [before, _arms()])

	# 42: смена сезона посреди выхода; 40: гости чайханы по часам; 82: брошенное в доме
	await _again(BASE)
	await _lair()
	await _out()
	g.day_n = 13
	g.town._reseason(g)
	_ok("42 сезон", g.lvl.season == g.season(), [g.lvl.season, g.season()])
	var tea = null
	for d in g.houses.doors:
		if d["kind"] == "tea":
			tea = d
			break
	g.clock = 900.0
	g.houses.enter(g, tea)
	var at_night: int = g.houses.folk.size()
	g.clock = 300.0
	await _wait(0.3)
	var at_day: int = g.houses.folk.size()
	g.clock = 900.0
	await _wait(0.3)
	_ok("40 гости чайханы", at_day > at_night and g.houses.folk.size() == at_night, [at_night, at_day, g.houses.folk.size()])
	g.hero.inv = [{"k": "food", "id": "samsa", "bad": false}]
	g.pause._drop_selected(g, {"k": "food", "i": 0})
	g.houses.leave(g, Vector2.INF, true)
	g.houses.enter(g, tea)
	_ok("82 брошенное на месте", g.props.any(func(p): return p.get("bag_kind", "") == "food" and not p["taken"]), g.hero.inv)
	g.houses.leave(g, Vector2.INF, true)

	# 30: арест записан целиком сразу
	var bank_was: int = g.bank
	g._arrest("проверка")
	var rec := _read()
	_ok("30 приговор записан", rec.get("jail") != null and int(rec.get("bank", 0)) < bank_was, rec.get("jail"))

	# 02: выбор о скупщике не пропадает, если закрыть игру посреди сцены
	var st := BASE.duplicate(true)
	st["story"] = {"seen": ["prologue", "school_done", "fence_intro", "seal", "friend", "letter_bazaar", "letter_mahalla", "betrayal"], "letters": ["bazaar", "mahalla"], "friend": true}
	st["runs"] = 6
	await _again(st)
	g._play_from_title()
	await _wait(0.3)
	_ok("02 сцена повторяется", g.scene != null and g.scene["id"] == "betrayal", g.scene.get("id") if g.scene != null else null)

	# 03: файл с дырой читается целиком и не обнуляется
	var holed := BASE.duplicate(true)
	holed["inv"] = [{"k": "weapon", "id": "axe"}]
	await _again(holed)
	_ok("03 дыра в вещи", g.day_n == 9 and g.bank == 321 and g.stock_inv.size() == 1 and not g.save_broken, [g.day_n, g.bank])
	var broken := BASE.duplicate(true)
	broken["pen"] = [{"kind": "dog", "lv": {}}]
	await _again(broken)
	_ok("03 оригинал отложен", g.save_broken and FileAccess.file_exists("user://save_bad.json"))

	print("QA_RESULT %s %s" % [str(bad.is_empty()), str(bad)])
	quit(0 if bad.is_empty() else 1)

