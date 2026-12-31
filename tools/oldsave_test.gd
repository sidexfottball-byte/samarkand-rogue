extends RefCounted
# Сохранение прежней отправленной сборки (main 30.12, 3dc80eac) открывается в новой, ничего не теряет и живёт дальше
# вместе с новым: зверями и своим оружием. --scn --district=city --only=oldsave_test
const City := preload("res://tools/city_test.gd")
const OLD := "res://tools/saves/main_30dek.json"
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	_all()
	return "oldsave ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _file() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(g.save_path))


# чего из старого нет или стало другим
static func _lost(a, b, at: String, out: Array) -> void:
	if a is Dictionary and b is Dictionary:
		for k in a:
			if not b.has(k):
				out.append(at + "/" + str(k) + " пропало")
			else:
				_lost(a[k], b[k], at + "/" + str(k), out)
	elif a is Array and b is Array and a.size() == b.size():
		for i in a.size():
			_lost(a[i], b[i], "%s/%d" % [at, i], out)
	elif JSON.stringify(a) != JSON.stringify(b):
		out.append("%s: %s -> %s" % [at, str(a).left(60), str(b).left(60)])


static func _all() -> void:
	g.city_on = true
	g.save_path = "user://oldsave_test.json"
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OLD))
	_ok("читается до конца", g._apply_save(old.duplicate(true)) == true)
	_ok("звери на месте", g.Herd.own.map(func(a): return a["kind"]) == ["cow", "hen", "goat", "sheep", "cow", "hen"] and g.Herd.own[0]["ready"], g.Herd.own)
	_ok("лавка на месте", g.Yard.lots.size() == 1 and int(g.Yard.lots[0]["big"]["byre"]) == 2 and not g.Herd.byre(g).is_empty(), g.Yard.lots.size())
	_ok("загон логова", g.pen.size() == 1 and g.pen[0]["kind"] == "horse")
	_ok("места прибавилось", g.Herd.cap(g) == 8 and g.Herd.room(g, "horse"))
	# год стал короче (31.12): время года то же, поэтому сравниваем уже пересчитанный
	_ok("время года то же", g.Seasons.of_day(int(old["day_n"])) == _was(old), [old["day_n"], old["year"], g.Seasons.shift])
	old["year"] = [float(g.Seasons.shift), float(g.Seasons.YEAR)]
	g._save()
	var out := []
	_lost(old, _file(), "", out)
	out = out.filter(func(q): return not q.begins_with("/road/") and not q.begins_with("/seen:") and not q.contains("10,14"))      # прежние поручения убраны нарочно (пункт 26), в /seen дописан дом, табличку «Расширить» из комнаты убрали (31.12)
	_ok("ничего не потеряно", out.is_empty(), out)
	# дальше уже с новым
	g.Herd.add(g, "camel")
	g.hero.weapon = {"id": "sword", "dur": 3, "max": 9, "src": g.Svoe.src(1, "120304")}
	for id in g.WEAPONS:
		if g.Svoe.fits(g, id):
			g.hero.weapon["id"] = id
			break
	var made := [g.hero.weapon["id"], g.hero.weapon["src"]]
	if g.has_method("_keep_hand"):
		g._keep_hand()
	g._save()
	_ok("новое сохранение читается", g._apply_save(_file()) == true and g.Herd.own.size() == 7 and g.Herd.own[6]["kind"] == "camel", g.Herd.own.size())
	_ok("своё оружие помнит", g.Svoe.fits(g, made[0]) and g.Svoe.mine(g, {"id": made[0], "src": made[1]}), made)


static func _was(old: Dictionary) -> int:
	var d := posmod(int(old["day_n"]) - 1 + int(old["year"][0]), 18)
	for s in 4:
		if d < g.Seasons.MID_SPAN[s]:
			return s
		d -= g.Seasons.MID_SPAN[s]
	return -1
