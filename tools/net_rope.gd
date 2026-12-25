extends RefCounted
# Канаты вдвоём (ropes.gd, net_ropes.gd). Часть rope в tools/net_test.gd.
# 1. По канату идёт хозяин, за ним стражник, хозяин рубит. Гость с улицы видит всё это.
# 2. На другом канате гость: стражник хозяина лезет за чужим вором, падает от пинка, а потом от обрубленного каната.
var t                    # сам net_test.gd
var g
var R


func _init(test) -> void:
	t = test
	g = test.g
	R = g.Ropes


func _rope(id: String) -> Dictionary:
	for i in R.by:
		if R.where(i) == id:
			return R.by[i]
	return {}


# первые два навеса от правого края каната
func _tents(r: Dictionary) -> Array:
	var a = g.Tents.find(R.foot(r, 1), Vector2.ZERO, g.Tents.REACH)
	return [a, g.Tents.find(a["pos"], Vector2(-1, 0.6), g.Tents.REACH, a)]


func _at(p: Vector2) -> void:
	g.hero.pos = p
	g.hero.hp = 5
	g.hero.dead = false
	g.cam_f = p - Vector2(640, 380)



func _climb(r: Dictionary) -> void:
	_at(R.foot(r, 0) + Vector2(0, 5))
	await t._wait(0.4)
	await t._key(KEY_E)
	t._ok("наверху", await t._until(func(): return g.hero.rope != null and g.hero.rope["phase"] == R.Phase.WALK, 8.0), g.hero.rope != null)


func _foe(kind: String, at: Vector2, for_friend := false):
	var e = g._enemy(kind, at.x / 48.0 - g.build_off.x, at.y / 48.0 - g.build_off.y, [at / 48.0 - g.build_off], 0.0)
	e.job["film"] = true
	if for_friend:
		g.net.as_ghost(g, func(): g._set_chase(e))
		e.far = true
	else:
		g._set_chase(e)
	return e


# кто из стражи сейчас на канате
func _men(r: Dictionary) -> Array:
	return g.enemies.filter(func(e): return e.job.has("rope") and e.job["rope"]["i"] == r["i"])


func _ghost_on(r: Dictionary) -> bool:
	return g.net.ghost != null and R.same(g.net.ghost.rope, r["i"]) and g.net.ghost.rope["up"] > 90.0


func host() -> void:
	g.god = true
	var r := _rope("bibi")
	_at(R.foot(r, 0) + Vector2(60, 40))
	t._ok("друг рядом", await t._until(func(): return g.net.with_friend() and g.net.ghost.pos.distance_to(g.hero.pos) < 900.0, 20.0))
	await t._wait(1.0)
	await _climb(r)
	var e = _foe("guard", R.foot(r, 0) + Vector2(30, -110))
	await t._hold([KEY_D], 2.2)
	t._ok("лезет за мной", await t._until(func(): return e.job.has("rope") and e.job["rope"]["phase"] == R.Phase.WALK and e.job["rope"]["u"] > 40.0, 8.0), e.job)
	await t._hold([KEY_D], 2.2)
	await t._until(func(): return e.job.has("rope") and e.job["rope"]["u"] > 90.0, 5.0)
	await t._key(KEY_E)
	t._ok("обрубил", await t._until(func(): return r["cut"], 3.0))
	t._ok("упал", await t._until(func(): return e.job.has("bogged"), 3.0), e.job)
	await t._wait(1.0)
	e.dead = true
	# второй канат: теперь наверху гость
	var q := _rope("registan")
	await t._hold([KEY_S], 0.5)
	await t._until(func(): return g.hero.rope == null, 3.0)
	g.hero.rope = null
	g.hero.ride = null
	_at(R.foot(q, 0) + Vector2(150, 190))
	t._ok("гость на канате", await t._until(func(): return _ghost_on(q), 25.0))
	var a = _foe("guard", R.foot(q, 0) + Vector2(40, -120), true)
	t._ok("лезет за другом", await t._until(func(): return a.job.has("rope") and a.job["rope"]["phase"] == R.Phase.WALK, 12.0), [a.job, a.state, a.far])
	t._ok("друг сбил", await t._until(func(): return a.job.has("bogged"), 15.0), a.job)
	a.dead = true
	await t._until(func(): return _ghost_on(q) and g.net.ghost.rope["u"] > 330.0, 15.0)
	var b = _foe("guard", R.foot(q, 0) + Vector2(40, -120), true)
	t._ok("второй лезет", await t._until(func():
		if b.state != "chase" and not b.job.has("rope"):      # потерял друга из виду на том краю: напомнить
			g.net.as_ghost(g, func(): g._set_chase(b))
		return b.job.has("rope") and b.job["rope"]["phase"] == R.Phase.WALK, 12.0), [b.job, b.state])
	t._ok("друг обрубил", await t._until(func(): return q["cut"], 25.0))
	t._ok("второй упал", await t._until(func(): return b.job.has("bogged") or b.dead, 4.0), b.job)
	await t._wait(1.5)
	# навесы: друг прыгнул с крыши, полотно спружинило и у меня, второе под ним порвалось
	b.dead = true
	var row := _tents(q)
	var seen := [0.0]
	t._ok("друг на навесе", await t._until(func():
		if g.net.ghost != null and g.net.ghost.leap.has("land"):
			seen[0] = maxf(seen[0], g.Leaps.lift(g.net.ghost))
		return row[0]["n"] > 0 and seen[0] > g.Tents.HIGH, 15.0), [row[0]["n"], seen[0]])
	t._ok("порвал", await t._until(func(): return row[1]["torn"], 6.0), row[1]["n"])
	await t._wait(1.5)


func guest() -> void:
	g.god = true
	var r := _rope("bibi")
	_at(R.foot(r, 0) + Vector2(110, 120))
	t._ok("вижу его на канате", await t._until(func(): return _ghost_on(r), 30.0))
	t._ok("идёт, раскинув руки", await t._until(func(): return g.net.ghost.show.get("move", "") == "tight", 8.0), g.net.ghost.show)
	t._ok("за ним стражник", await t._until(func(): return _men(r).any(func(e): return g.net.men.is_puppet(e) and e.job["rope"]["up"] > 90.0), 12.0), _men(r).size())
	var who: Array = _men(r)
	t._ok("канат обрублен", await t._until(func(): return r["cut"], 20.0))
	t._ok("стражник в сене", await t._until(func(): return who.any(func(e): return e.job.has("bogged")), 4.0), who.map(func(e): return e.job))
	t._ok("друг слез", await t._until(func(): return g.net.ghost.rope == null, 8.0))
	# мой канат
	var q := _rope("registan")
	await t._wait(1.0)
	await _climb(q)
	await t._hold([KEY_D], 1.4)
	t._ok("стражник за мной", await t._until(func(): return _men(q).any(func(e): return e.job["rope"]["phase"] == R.Phase.WALK and absf(e.pos.x - g.hero.pos.x) < 76.0), 20.0), _men(q).map(func(e): return e.job))
	var foe = _men(q)[0] if not _men(q).is_empty() else null
	for k in 14:
		if foe == null or not foe.job.has("rope") or foe.job["rope"]["phase"] == R.Phase.FALL:
			break
		# бьём, только пока он рядом на канате: иначе удар стал бы прыжком на того, кто внизу
		if absf(foe.pos.x - g.hero.pos.x) > 88.0 or g.hero.rope == null:
			await t._wait(0.3)
			continue
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		Input.parse_input_event(click)
		await t._wait(0.1)
		click = click.duplicate()
		click.pressed = false
		Input.parse_input_event(click)
		await t._wait(0.5)
	t._ok("сбил", await t._until(func(): return foe != null and (not foe.job.has("rope") or foe.job["rope"]["phase"] == R.Phase.FALL), 3.0))
	if g.hero.rope == null or g.hero.rope["phase"] == R.Phase.FALL:
		await t._until(func(): return g.hero.rope == null, 3.0)
		g.hero.hide = null
		await _climb(q)
	t._press(KEY_D, true)
	t._ok("на том краю", await t._until(func(): return g.hero.rope != null and g.hero.rope["u"] > q["len"] + 8.0, 9.0), g.hero.rope["u"] if g.hero.rope != null else -1)
	t._press(KEY_D, false)
	await t._until(func(): return _men(q).any(func(e): return e.job["rope"]["phase"] == R.Phase.WALK), 14.0)
	await t._key(KEY_E)
	t._ok("обрубил", await t._until(func(): return q["cut"], 3.0))
	await t._wait(1.2)      # дольше нельзя: через три секунды вор сам слезает со столба
	# с крыши на навесы
	var row := _tents(q)
	row[1]["n"] = g.Tents.MOST
	t._press(KEY_S, true)
	await t._key(KEY_SPACE)
	t._press(KEY_A, true)            # с первого навеса наискосок ко второму
	t._ok("прыгнул на навес", await t._until(func(): return row[0]["n"] > 0, 3.0), g.hero.leap.keys())
	t._ok("второй навес порвался", await t._until(func(): return row[1]["torn"], 3.0), row[1]["n"])
	t._press(KEY_A, false)
	t._press(KEY_S, false)
	await t._wait(3.0)


# ---------- съёмка двух экранов рядом: FILM=папка, часть ropes (в проверки не входит) ----------

const SHOTS := {
	"host": "aim 200,-90; wait 1.3; key E .06; wait .2; foes; wait .75; key D 4.0; wait .1; key E .06; wait 3.6",
	"guest": "aim 200,-90; wait .2; key E .06; wait .95; key D 4.1; key S .5; wait .7; key S .6; aim -100,-120; wait 4.0"}


func film() -> void:
	var M = load("res://tools/net_moves.gd").new(t)
	var r := _rope("bibi")
	M.film = OS.get_environment("FILM") + "/ropes"
	DirAccess.make_dir_recursive_absolute(M.film)
	M.frame = 0
	g.god = true
	_at(R.foot(r, 0) + Vector2(4 if t.who == "guest" else 46, 6 if t.who == "guest" else 40))
	await t._until(func(): return g.net.with_friend() and g.net.ghost.pos.distance_to(g.hero.pos) < 300.0, 60.0)
	await t._wait(5.0)           # увидели друг друга оба, и только потом шаг в шаг: иначе связь рвётся
	g.title_t = 0.0
	for line in SHOTS[t.who].split(";"):
		if line.strip_edges() == "foes":
			_foe("guard", R.foot(r, 0) + Vector2(60, -190))
			_foe("watch", R.foot(r, 0) + Vector2(110, -240))
		else:
			if line.contains("key E") and g.hero.rope == null:
				_at(R.foot(r, 0) + Vector2(2, 5))
			await M.play(line)
	FileAccess.open("%s/%s.done" % [M.film, t.who], FileAccess.WRITE).store_8(1)
	while not FileAccess.file_exists("%s/%s.done" % [M.film, "guest" if t.who == "host" else "host"]):
		await M.run(M.DT)
