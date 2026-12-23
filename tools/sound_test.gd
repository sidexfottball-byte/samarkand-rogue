extends RefCounted
# Проверка звуков: --scn --only=sound_test
# Каждое имя, которое зовёт игра, есть в таблице и собирается; стражу, замахи и груду слышно; сторона, стена и предел голосов работают.
const City := preload("res://tools/city_test.gd")
const Sfx := preload("res://sfx.gd")
const Ears := preload("res://ears.gd")
const Foes := preload("res://deep_foes.gd")
const Golem := preload("res://golem.gd")
const TS := 48.0
static var g


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _tick(n: int) -> void:
	for i in n:
		g._process(1.0 / 60.0)


static func _heard(name: String) -> int:
	return int(g.sfx_log.get(name, 0))


# первый довод вызова: до запятой на верхнем уровне
static func _first(s: String) -> String:
	var deep := 0
	var quote := false
	for i in s.length():
		var c := s[i]
		if c == '"':
			quote = not quote
		elif quote:
			continue
		elif c in ["(", "[", "{"]:
			deep += 1
		elif c in [")", "]", "}"]:
			deep -= 1
			if deep < 0:
				return s.left(i)
		elif c == "," and deep == 0:
			return s.left(i)
	return s


# все имена звуков, какие встречаются в коде: и прямо, и в выборе «если — иначе», и в словаре
static func names_in_code() -> Dictionary:
	var out := {}
	var plain := RegEx.create_from_string('^\\s*"(\\w+)"\\s*$')
	var forms := [RegEx.create_from_string(':\\s*"(\\w+)"'), RegEx.create_from_string('"(\\w+)"\\s+if'), RegEx.create_from_string('else\\s+"(\\w+)"'), RegEx.create_from_string(',\\s*"(\\w+)"\\)\\s*$')]
	for f in DirAccess.get_files_at("res://"):
		if not f.ends_with(".gd"):
			continue
		var n := 0
		for line in FileAccess.get_file_as_string("res://" + f).split("\n"):
			n += 1
			var at := line.find("_sfx(")
			while at >= 0:
				var arg := _first(line.substr(at + 5))
				var m := plain.search(arg)
				if m != null:
					out[m.get_string(1)] = "%s:%d" % [f, n]
				else:
					for r: RegEx in forms:
						for q in r.search_all(arg):
							out[q.get_string(1)] = "%s:%d" % [f, n]
				at = line.find("_sfx(", at + 5)
	for v in g.FRAGILE.values():
		out[v["sfx"]] = "FRAGILE"
	for w in g.WEAPONS.values():
		out[Ears.swing(w)] = "замах: " + w["name"]
	for k in Ears.STEPS.values():
		for v in k.values():
			out[v] = "STEPS"
	for n in Ears.LOOPS:
		out[n] = "LOOPS"
	return out


static func run(game) -> String:
	g = game
	City.bad = []
	# имена
	var used := names_in_code()
	var lost := used.keys().filter(func(n): return not Sfx.LIST.has(n))
	_ok("names_exist", lost.is_empty(), lost.map(func(n): return "%s (%s)" % [n, used[n]]))
	var idle: Array = Sfx.LIST.keys().filter(func(n): return not used.has(n) and not n.begins_with("amb_") and not n.begins_with("step_") and not n in ["hit_cut", "hit_bone", "hit_brick", "hit_smoke", "hit_pierce", "hit_blunt"])
	_ok("nothing_forgotten", idle.is_empty(), idle)
	# файлы
	var t0 := Time.get_ticks_msec()
	var broken := []
	var secs := 0.0
	for n in Sfx.LIST:
		for s in Sfx.takes(n):
			if s == null or s.get_length() < 0.03 or s.get_length() > 15.0:
				broken.append(n)
			else:
				secs += s.get_length()
	var ms := Time.get_ticks_msec() - t0
	_ok("files", broken.is_empty() and ms < 4000, [broken, "%d мс" % ms, "%.0f с звука" % secs])
	# город: шаги стражи, «Хм?», замах, падение
	g.god = true
	g.daytime = false
	g.start_district = 0
	g._new_run()
	g.enemies = []
	g._reset_actor(Vector2(6.5, 35.5), false)
	g.sfx_log = {}
	var e = g._enemy("guard", 11.0, 35.5, [Vector2(15, 35.5), Vector2(11, 35.5)])
	g.hero.pos = Vector2(6.5, 35.5) * TS
	g.hero.inv_t = 99.0
	for i in 200:
		e.state = "patrol"
		e.alert = 0.0
		_tick(1)
	var steps := _heard("boot") + _heard("boot_run")
	_ok("guard_steps", steps >= 3, steps)
	g.sfx_log = {}
	e.state = "patrol"
	e.heard = {}
	g.ears._fighter(g, e)
	e.state = "investigate"
	g.ears._fighter(g, e)
	g.ears._fighter(g, e)
	_ok("guard_hmm", _heard("hmm") == 1, _heard("hmm"))
	g.sfx_log = {}
	e.windup = 0.5
	g.ears._fighter(g, e)
	e.windup = 0.0
	e.swing = 0.3
	g.ears._fighter(g, e)
	e.swing = 0.0
	e.dead = true
	g.ears._fighter(g, e)
	_ok("guard_strike", _heard("gear") == 1 and _heard("sw_spear") == 1 and _heard("body") == 1, g.sfx_log)
	# игра и слух стражи — разные вещи: звук никого не будит
	var calm = g._enemy("guard", 12.0, 35.5, [], PI)
	calm.state = "patrol"
	var was: String = calm.state
	g._sfx("land", calm.pos)
	_ok("npc_deaf_to_files", calm.state == was, calm.state)
	# пол
	var floors := {}
	for d in [["snow", 3], ["stone", 0]]:
		g.lvl.season = d[1]
		g.air.update(g, 0.0)
		var spots: Array = g.lvl.rooms.filter(func(r): return r[5] == "square" or r[5] == "market").slice(0, 1)
		if not spots.is_empty():
			floors[d[0]] = g.ears.floor_at(g, (Vector2(spots[0][0], spots[0][1]) + Vector2(spots[0][2], spots[0][3]) * 0.5) * TS)
	_ok("floors", floors.is_empty() or floors.get("snow") == "snow" and floors.get("stone") != "snow", floors)
	# подземелье: замах дэва и пробуждение груды
	g.deep.floor_n = 3
	g.deep._open(g)
	var b: Rect2i = g.deep.rooms[-1]["box"]
	var mid := (Vector2(b.position) + Vector2(b.size) * 0.5) * TS
	g.props = []
	g.enemies = []
	g.hero.pos = mid
	g.hero.inv_t = 999.0
	var dev = Foes.make(g, "dev", mid + Vector2(70, 0), 3)
	g.enemies = [dev]
	g.sfx_log = {}
	for k in 30:            # чем начнёт, прыжком или дубиной, решает случай: ждём и то и другое
		if _heard("dev_draw") > 0 and _heard("slam") > 0:
			break
		_tick(20)
	_ok("dev_warns", _heard("dev_draw") > 0 and _heard("slam") > 0, g.sfx_log)
	g._hurt_enemy(dev, 1, Vector2.RIGHT, 0.0)
	_tick(2)
	_ok("dev_groans", _heard("dev_hurt") > 0)
	var bones = Foes.make(g, "bones", mid + Vector2(60, 0), 3)
	g.enemies = [bones]
	g.sfx_log = {}
	_tick(90)
	_ok("bones_warn", _heard("bone_draw") > 0 and _heard("sw_blade") > 0, g.sfx_log)
	# проигрыватели: сторона, стена, вдали тихо, не больше положенного
	var own: bool = g.ears.voices.is_empty()
	if own:
		g.ears.setup(g)
	g.set("sfx_ready", true)
	var ears = g.ears
	_ok("voices", ears.voices.size() == Ears.VOICES)
	_ok("sides", ears._way(g, mid + Vector2(-700, 0), 10.0).right(1) == "0" and ears._way(g, mid + Vector2(700, 0), 10.0).right(1) == "4" and ears._way(g, null, 0.0) == "S2")
	_ok("wall", ears._way(g, mid + Vector2(0, -3000), 3000.0).begins_with("W"))
	_ok("fades", Ears.fade(100.0, 600.0) > Ears.fade(500.0, 600.0) and Ears.fade(600.0, 600.0) <= -20.0)
	ears.play(g, "boot", mid + Vector2(5000, 0))
	_ok("far_is_silent", ears.voices.all(func(v): return v.name != "boot"))
	for k in 40:
		ears.born = {}
		ears.play(g, "land", mid + Vector2(k, 0))
	var many: int = ears.voices.filter(func(v): return v.name == "land").size()
	_ok("cap", many <= int(Sfx.LIST["land"][4]), many)
	ears.tick = 0.0
	ears.update(g, 0.02)
	_ok("bed", ears.bed_name == "amb_deep" and AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index("Hall"), 0), ears.bed_name)
	g.deep.leave(g)
	g._enter_lair()
	return "sound ok=%s %s" % [str(City.bad.is_empty()), str(City.bad)]
