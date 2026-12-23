extends SceneTree
# Съёмка настоящей игры клавишами: сценарий нажимает кнопки, вора никто не двигает руками.
# xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 --path . -s res://tools/film_keys.gd -- \
#   --shot=папка/f.png --wait=99999 --district=city:bazaar --day --play="D .6; D+Shift .5; D+space .1; aim 200,-40; lmb .1; wait .3"
# Шаг: клавиши через «+», потом сколько секунд держать. hold X / free X — зажать и отпустить. aim x,y — прицел от вора.
# at x,y — поставить вора (в плитках), call имя — вызвать подготовку из PREP. --every=N — каждый N-й кадр, --quiet — без снимков.
const KEYS := {"W": KEY_W, "A": KEY_A, "S": KEY_S, "D": KEY_D, "Shift": KEY_SHIFT, "space": KEY_SPACE, "E": KEY_E, "V": KEY_V, "C": KEY_C, "Q": KEY_Q, "F": KEY_F, "G": KEY_G, "T": KEY_T, "R": KEY_R, "X": KEY_X, "Z": KEY_Z, "Tab": KEY_TAB, "1": KEY_1, "2": KEY_2, "3": KEY_3}
var g
var shot := ""
var every := 3
var n := 0
var kept := 0
var quiet := false
var aim := Vector2(200, 0)
var log := []


func _initialize() -> void:
	g = load("res://game.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	_go.call_deferred()


func _go() -> void:
	var play := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--play="): play = a.substr(7)
		if a.begins_with("--shot="): shot = a.substr(7)
		if a.begins_with("--every="): every = int(a.substr(8))
		if a == "--quiet": quiet = true
	for k in 30: await _tick(false)
	for step in play.split(";", false):
		await _step(step.strip_edges())
	print("FILM кадров ", kept, " ", log)
	quit()


func _step(line: String) -> void:
	var w := line.split(" ", false)
	if w.is_empty(): return
	match w[0]:
		"wait": await _run(float(w[1]))
		"aim": aim = _v(w[1])
		"light": g.menu.Opt.put("quality", w[1]); g.menu.Opt.apply(g)      # light full|mid|light
		"plate": g.title_t = 0.0        # убрать вывеску места
		"at":
			g.hero.pos = _v(w[1]) * 48.0
			g.cam_f = g.hero.pos - Vector2(640, 380)
		"set":
			g.hero.set(w[1], str_to_var(w[2]))
		"put":     # put вид,dx,dy — враг рядом с вором
			var q := w[1].split(",")
			var at: Vector2 = (g.hero.pos + Vector2(float(q[1]), float(q[2]))) / 48.0 - g.build_off
			var e = g._enemy(q[0], at.x, at.y, [at], PI)
			if q.size() > 3: g._set_chase(e)
		"arm": g.hero.weapon = null if w[1] == "-" else {"id": w[1], "dur": 99, "max": 99, "src": "film"}
		"kit":
			g.kits_own = [w[1]]
			g.kit = w[1]
		"wear": g.worn = {"body": w[1] if w[1] != "-" else "", "head": w[2] if w.size() > 2 else ""}
		"hold": _press(w[1], true)
		"free": _press(w[1], false)
		"say": log.append([w[1], g.hero.get(w[1])])
		_:
			var keys := w[0].split("+")
			for k in keys: _press(k, true)
			await _run(float(w[1]) if w.size() > 1 else 0.08)
			for k in keys: _press(k, false)


func _v(t: String) -> Vector2:
	return Vector2(float(t.get_slice(",", 0)), float(t.get_slice(",", 1)))


func _press(k: String, down: bool) -> void:
	if k in ["lmb", "rmb"]:
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT if k == "lmb" else MOUSE_BUTTON_RIGHT
		m.pressed = down
		m.position = _mouse()
		Input.parse_input_event(m)
		return
	var e := InputEventKey.new()
	e.keycode = KEYS[k]
	e.physical_keycode = KEYS[k]
	e.pressed = down
	Input.parse_input_event(e)


func _mouse() -> Vector2:
	return (g.hero.pos + aim - g.cam_view) * g.zoom


func _run(secs: float) -> void:
	for k in maxi(1, roundi(secs * 60.0)): await _tick(not quiet)


func _tick(keep: bool) -> void:
	root.warp_mouse(_mouse())
	await process_frame
	if not keep: return
	if n % every == 0:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shot.replace(".png", "_%04d.png" % kept))
		kept += 1
	n += 1
