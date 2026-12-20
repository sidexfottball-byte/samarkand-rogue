extends Node2D
# Тень Самарканда: рогалик. Главная сцена: комнаты, забег, улучшения между забегами.
# Районы заданы списком DISTRICTS, чтобы потом добавлять новые (Регистан, крыши и т.д.).

const ROOM := Rect2(100, 100, 1080, 520)
const PlayerScript := preload("res://player.gd")
const EnemyScript := preload("res://enemy.gd")
const ProjectileScript := preload("res://projectile.gd")
const PickupScript := preload("res://pickup.gd")
const HudScript := preload("res://hud.gd")
const SAVE_PATH := "user://save.json"

# Первый район. Остальные добавим по одному.
const DISTRICTS := [
	{"name": "Базар", "rooms": 4, "boss": "Начальник стражи"},
]

const UPGRADES := {
	"hp": {"title": "Здоровье +1", "base": 10, "max": 5},
	"dmg": {"title": "Сила удара +1", "base": 15, "max": 3},
	"spd": {"title": "Скорость +10%", "base": 10, "max": 3},
}

var state := "title"
var player
var district := 0
var room_index := 0
var doors_open := false
var obstacles: Array[Rect2] = []
var obstacle_bodies: Array = []
var coins_run := 0
var total_coins := 0
var upg := {"hp": 0, "dmg": 0, "spd": 0}
var rng := RandomNumberGenerator.new()
var msg := ""
var msg_t := 0.0
var win_t := -1.0
var run_kills := 0
var hud

var autotest := false
var test_time := 0.0
var shot_dir := ""
var shot_t := -1.0
var shot_name := ""
var bot_last := Vector2.ZERO
var bot_stuck := 0
var bot_detour := 0.0
var bot_detour_t := 0.0


func rooms_total() -> int:
	return DISTRICTS[district]["rooms"]


func _ready() -> void:
	rng.randomize()
	_setup_input()
	_load_save()
	_make_walls()
	hud = Node2D.new()
	hud.set_script(HudScript)
	hud.main = self
	hud.z_index = 100
	add_child(hud)
	var args := OS.get_cmdline_user_args()
	autotest = "--autotest" in args
	for a in args:
		if a.begins_with("--shotdir="):
			shot_dir = a.substr(10)
	if autotest:
		Engine.time_scale = 3.0
		start_run()


func _setup_input() -> void:
	_bind("left", [KEY_A, KEY_LEFT])
	_bind("right", [KEY_D, KEY_RIGHT])
	_bind("up", [KEY_W, KEY_UP])
	_bind("down", [KEY_S, KEY_DOWN])
	_bind("attack", [KEY_J], [MOUSE_BUTTON_LEFT])
	_bind("throw", [KEY_K], [MOUSE_BUTTON_RIGHT])
	_bind("dash", [KEY_SPACE])
	_bind("start", [KEY_ENTER, KEY_KP_ENTER])
	_bind("quit", [KEY_ESCAPE])
	_bind("buy_hp", [KEY_1])
	_bind("buy_dmg", [KEY_2])
	_bind("buy_spd", [KEY_3])


func _bind(action: String, keys: Array, mouse: Array = []) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
	for m in mouse:
		var me := InputEventMouseButton.new()
		me.button_index = m
		InputMap.action_add_event(action, me)


func _add_box(body: StaticBody2D, r: Rect2) -> void:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.get_center()
	body.add_child(cs)


func _make_walls() -> void:
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	add_child(wall)
	var t := 60.0
	_add_box(wall, Rect2(ROOM.position.x - t, ROOM.position.y - t, ROOM.size.x + 2.0 * t, t))
	_add_box(wall, Rect2(ROOM.position.x - t, ROOM.end.y, ROOM.size.x + 2.0 * t, t))
	_add_box(wall, Rect2(ROOM.position.x - t, ROOM.position.y, t, ROOM.size.y))
	_add_box(wall, Rect2(ROOM.end.x, ROOM.position.y, t, ROOM.size.y))


# ---------- забег и комнаты ----------

func start_run() -> void:
	_clear_room()
	if is_instance_valid(player):
		player.queue_free()
	coins_run = 0
	run_kills = 0
	win_t = -1.0
	player = PlayerScript.new()
	player.main = self
	player.max_hp = 6 + upg["hp"]
	player.hp = player.max_hp
	player.damage = 2 + upg["dmg"]
	player.speed = 260.0 * (1.0 + 0.1 * upg["spd"])
	player.died.connect(_on_player_died)
	player.god = autotest
	add_child(player)
	state = "playing"
	load_room(0)


func _clear_room() -> void:
	for n in get_tree().get_nodes_in_group("transient"):
		n.queue_free()
	for b in obstacle_bodies:
		b.queue_free()
	obstacle_bodies.clear()
	obstacles.clear()


func load_room(i: int) -> void:
	room_index = i
	doors_open = false
	_clear_room()
	player.position = Vector2(ROOM.position.x + 70.0, ROOM.get_center().y)
	player.velocity = Vector2.ZERO
	_make_obstacles()
	var last := i == rooms_total() - 1
	if last:
		spawn_enemy("boss", Vector2(ROOM.end.x - 220.0, ROOM.get_center().y))
		show_message("%s. Босс: %s" % [DISTRICTS[district]["name"], DISTRICTS[district]["boss"]])
	else:
		for k in 2 + i:
			spawn_enemy("guard", _free_pos(480.0))
		for k in i:
			spawn_enemy("archer", _free_pos(560.0))
		show_message("%s, комната %d из %d" % [DISTRICTS[district]["name"], i + 1, rooms_total()])
	if shot_dir != "":
		shot_t = 1.6
		shot_name = "room%d" % (i + 1)


func _make_obstacles() -> void:
	var count := rng.randi_range(3, 5)
	var tries := 0
	while obstacles.size() < count and tries < 80:
		tries += 1
		var sz := Vector2(rng.randf_range(54.0, 84.0), rng.randf_range(54.0, 84.0))
		var pos := Vector2(
			rng.randf_range(ROOM.position.x + 190.0, ROOM.end.x - 170.0),
			rng.randf_range(ROOM.position.y + 40.0, ROOM.end.y - 40.0 - sz.y))
		var r := Rect2(pos, sz)
		var ok := true
		for o in obstacles:
			if o.grow(70.0).intersects(r):
				ok = false
		if ok and r.end.x > ROOM.end.x - 150.0 and absf(r.get_center().y - ROOM.get_center().y) < 110.0:
			ok = false
		if ok:
			obstacles.append(r)
			var b := StaticBody2D.new()
			b.collision_layer = 1
			_add_box(b, r)
			add_child(b)
			obstacle_bodies.append(b)


func _free_pos(min_dx: float) -> Vector2:
	for k in 30:
		var p := Vector2(
			rng.randf_range(ROOM.position.x + min_dx, ROOM.end.x - 70.0),
			rng.randf_range(ROOM.position.y + 60.0, ROOM.end.y - 60.0))
		if not is_blocked(p) and not _near_obstacle(p, 40.0):
			return p
	return Vector2(ROOM.end.x - 100.0, ROOM.get_center().y)


func _near_obstacle(p: Vector2, margin: float) -> bool:
	for o in obstacles:
		if o.grow(margin).has_point(p):
			return true
	return false


func is_blocked(p: Vector2) -> bool:
	if not ROOM.has_point(p):
		return true
	for o in obstacles:
		if o.has_point(p):
			return true
	return false


func spawn_enemy(kind: String, pos: Vector2):
	var e := CharacterBody2D.new()
	e.set_script(EnemyScript)
	e.main = self
	e.kind = kind
	e.position = pos
	add_child(e)
	return e


func spawn_projectile(pos: Vector2, vel: Vector2, dmg: int, friendly: bool) -> void:
	var p := Node2D.new()
	p.set_script(ProjectileScript)
	p.main = self
	p.position = pos
	p.vel = vel
	p.damage = dmg + (player.damage - 2 if friendly else 0) / 2
	p.friendly = friendly
	add_child(p)


func spawn_pickup(kind: String, pos: Vector2) -> void:
	var p := Node2D.new()
	p.set_script(PickupScript)
	p.main = self
	p.kind = kind
	p.position = pos
	add_child(p)


func on_enemy_died(e) -> void:
	run_kills += 1
	var n := 1 + (1 if rng.randf() < 0.5 else 0)
	if e.kind == "boss":
		n = 12
	for k in n:
		spawn_pickup("coin", e.position + Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-18.0, 18.0)))
	if e.kind != "boss" and rng.randf() < 0.15:
		spawn_pickup("heart", e.position)
	if get_tree().get_nodes_in_group("enemies").is_empty():
		_room_cleared()


func _room_cleared() -> void:
	doors_open = true
	if room_index == rooms_total() - 1:
		win_t = 1.8
		show_message("Начальник стражи повержен!")
	else:
		show_message("Проход открыт: иди направо")


func show_message(t: String) -> void:
	msg = t
	msg_t = 3.0


func _on_player_died() -> void:
	_finish("dead")


func _finish(s: String) -> void:
	state = s
	win_t = -1.0
	total_coins += coins_run
	_save()
	if shot_dir != "":
		shot_t = 0.4
		shot_name = "end_" + s
	if autotest:
		print("AUTOTEST_RESULT ", s, " rooms=", room_index + 1, " kills=", run_kills, " coins=", coins_run)


# ---------- сохранение и улучшения ----------

func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"coins": total_coins, "upg": upg}))


func _load_save() -> void:
	if autotest or not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) == TYPE_DICTIONARY:
		total_coins = int(data.get("coins", 0))
		var u = data.get("upg", {})
		for k in upg.keys():
			upg[k] = int(u.get(k, 0))


func upgrade_cost(key: String) -> int:
	return UPGRADES[key]["base"] * (upg[key] + 1)


func buy(key: String) -> void:
	if upg[key] >= UPGRADES[key]["max"]:
		return
	var c := upgrade_cost(key)
	if total_coins >= c:
		total_coins -= c
		upg[key] += 1
		_save()


# ---------- цикл ----------

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("quit"):
		get_tree().quit()
	if state != "playing":
		if Input.is_action_just_pressed("start"):
			start_run()
		for key in ["hp", "dmg", "spd"]:
			if Input.is_action_just_pressed("buy_" + key):
				buy(key)


func _physics_process(delta: float) -> void:
	msg_t = maxf(0.0, msg_t - delta)
	if shot_t > 0.0:
		shot_t -= delta
		if shot_t <= 0.0:
			_take_shot()
	if autotest:
		test_time += delta
		if state == "playing":
			_run_bot()
		if int(test_time) % 10 == 0 and int(test_time) != int(test_time - delta):
			var es := get_tree().get_nodes_in_group("enemies")
			var info := ""
			for e in es:
				info += " %s hp=%d pos=%s" % [e.kind, e.hp, str(e.position.round())]
			print("T=", int(test_time), " player=", player.position.round(), " hp=", player.hp, " enemies:", info)
		if test_time > 150.0:
			print("AUTOTEST_RESULT timeout state=", state, " room=", room_index + 1)
			get_tree().quit(1)
		elif state != "playing":
			get_tree().quit(0)
	if state == "playing":
		if win_t > 0.0:
			win_t -= delta
			if win_t <= 0.0:
				_finish("won")
		elif doors_open and room_index < rooms_total() - 1:
			if player.position.x > ROOM.end.x - 28.0 and absf(player.position.y - ROOM.get_center().y) < 60.0:
				load_room(room_index + 1)
	queue_redraw()


func _take_shot() -> void:
	DirAccess.make_dir_recursive_absolute(shot_dir)
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [shot_dir, shot_name])
	print("SHOT ", shot_name)


func _run_bot() -> void:
	var p = player
	p.bot = true
	p.bot_attack = false
	p.bot_throw = false
	p.bot_dash = false
	var es := get_tree().get_nodes_in_group("enemies")
	var dir := Vector2.ZERO
	if es.is_empty():
		if doors_open:
			dir = (Vector2(ROOM.end.x - 10.0, ROOM.get_center().y) - p.position).normalized()
	else:
		var best = es[0]
		for e in es:
			if e.position.distance_to(p.position) < best.position.distance_to(p.position):
				best = e
		var to: Vector2 = best.position - p.position
		var d := to.length()
		p.bot_aim = to
		dir = to.normalized() if d > 60.0 else Vector2.ZERO
		p.bot_attack = d < 90.0 + best.radius
		p.bot_throw = d >= 90.0
	# Обход препятствий: если почти не двигаемся, идём вбок.
	if dir != Vector2.ZERO and p.position.distance_to(bot_last) < 0.6:
		bot_stuck += 1
	else:
		bot_stuck = 0
	bot_last = p.position
	if bot_stuck > 8:
		if bot_detour == 0.0:
			bot_detour = 1.0 if p.position.y < ROOM.get_center().y else -1.0
		bot_detour_t = 0.9
	if bot_detour_t > 0.0:
		bot_detour_t -= 1.0 / 60.0
		dir = dir.orthogonal() * bot_detour
		dir = dir.normalized()
		if absf(dir.y) < 0.3:
			dir = Vector2(0.0, bot_detour)
	else:
		bot_detour = 0.0
	p.bot_move = dir

# ---------- рисование ----------

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("2a2118"))
	draw_rect(ROOM.grow(60.0), Color("7a4f2b"))
	draw_rect(ROOM, Color("d9b97a"))
	var line := Color(0.55, 0.4, 0.2, 0.18)
	var x := ROOM.position.x
	while x < ROOM.end.x:
		draw_line(Vector2(x, ROOM.position.y), Vector2(x, ROOM.end.y), line, 1.0)
		x += 54.0
	var y := ROOM.position.y
	while y < ROOM.end.y:
		draw_line(Vector2(ROOM.position.x, y), Vector2(ROOM.end.x, y), line, 1.0)
		y += 54.0
	var carpet := Rect2(ROOM.position.x + 250.0, ROOM.position.y + 110.0, ROOM.size.x - 500.0, ROOM.size.y - 220.0)
	draw_rect(carpet, Color("1b6f8a"))
	draw_rect(carpet.grow(-14.0), Color("2aa3b5"), false, 2.0)
	draw_rect(carpet, Color("e0b040"), false, 4.0)
	draw_circle(carpet.get_center(), 46.0, Color("e0b040", 0.35))
	draw_circle(carpet.get_center(), 28.0, Color("1b6f8a"))
	draw_rect(ROOM.grow(10.0), Color("1d4f8c"), false, 20.0)

	var cy := ROOM.get_center().y
	var open := doors_open and state == "playing" and room_index < rooms_total() - 1
	var door := Rect2(ROOM.end.x - 4.0, cy - 50.0, 34.0, 100.0)
	draw_rect(door, Color("2e8b57") if open else Color("b8892a"))
	if open:
		draw_colored_polygon(PackedVector2Array([Vector2(ROOM.end.x - 40.0, cy - 16.0), Vector2(ROOM.end.x - 14.0, cy), Vector2(ROOM.end.x - 40.0, cy + 16.0)]), Color("e8f5e0"))

	for o in obstacles:
		draw_rect(Rect2(o.position + Vector2(4, 8), o.size), Color(0, 0, 0, 0.22))
		draw_rect(o, Color("6b4423"))
		var sx := o.position.x
		var i := 0
		while sx < o.end.x:
			var w := minf(14.0, o.end.x - sx)
			draw_rect(Rect2(sx, o.position.y, w, 20.0), Color("c0392b") if i % 2 == 0 else Color("f1e4c3"))
			sx += 14.0
			i += 1
		draw_rect(o, Color("3a2412"), false, 2.0)


func _heart(c: CanvasItem, p: Vector2, full: bool) -> void:
	var col := Color("d9342b") if full else Color(0.3, 0.12, 0.12)
	c.draw_circle(p + Vector2(-5, -3), 6.5, col)
	c.draw_circle(p + Vector2(5, -3), 6.5, col)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-11, 0), p + Vector2(11, 0), p + Vector2(0, 13)]), col)


func _text(c: CanvasItem, t: String, y: float, size: int, col: Color = Color.WHITE) -> void:
	c.draw_string(ThemeDB.fallback_font, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, size, col)


func draw_hud(c: CanvasItem) -> void:
	var font := ThemeDB.fallback_font
	if state == "playing" and is_instance_valid(player):
		for i in player.max_hp:
			_heart(c, Vector2(44.0 + i * 30.0, 44.0), i < player.hp)
		c.draw_string(font, Vector2(36, 86), "Рывок", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.8))
		c.draw_rect(Rect2(96, 74, 100, 10), Color(0, 0, 0, 0.5))
		c.draw_rect(Rect2(96, 74, 100.0 * (1.0 - player.dash_cd / 0.8), 10), Color("5dade2"))
		c.draw_string(font, Vector2(1080, 52), "Монеты: %d" % coins_run, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f4d03f"))
		_text(c, "%s, комната %d из %d" % [DISTRICTS[district]["name"], room_index + 1, rooms_total()], 52.0, 22, Color(1, 1, 1, 0.85))
		if msg_t > 0.0:
			_text(c, msg, 676.0, 28, Color(1, 1, 1, minf(1.0, msg_t)))
		return
	# экраны: заставка, поражение, победа
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.04, 0.08, 0.88))
	var title := "ТЕНЬ САМАРКАНДА"
	var sub := "Рогалик. Базар ждёт."
	if state == "dead":
		title = "Тебя поймала стража"
		sub = "Комнат пройдено: %d. Врагов побеждено: %d. Монет за забег: %d." % [room_index + 1, run_kills, coins_run]
	elif state == "won":
		title = "Ты сбежал с базара!"
		sub = "Врагов побеждено: %d. Монет за забег: %d." % [run_kills, coins_run]
	_text(c, title, 150.0, 54, Color("f4d03f"))
	_text(c, sub, 200.0, 24, Color(1, 1, 1, 0.9))
	_text(c, "Улучшения за монеты (в кошеле: %d)" % total_coins, 290.0, 26, Color("5dade2"))
	var n := 1
	var yy := 340.0
	for key in ["hp", "dmg", "spd"]:
		var u: Dictionary = UPGRADES[key]
		var lvl: int = upg[key]
		var line := "%d. %s    уровень %d из %d    " % [n, u["title"], lvl, u["max"]]
		var col := Color(1, 1, 1, 0.9)
		if lvl >= u["max"]:
			line += "максимум"
			col = Color(1, 1, 1, 0.5)
		else:
			line += "цена %d" % upgrade_cost(key)
			if total_coins < upgrade_cost(key):
				col = Color(1, 1, 1, 0.5)
		_text(c, line, yy, 24, col)
		yy += 40.0
		n += 1
	_text(c, "Enter: начать забег.   Esc: выход.", 520.0, 28, Color("e8f5e0"))
	_text(c, "WASD или стрелки: ходьба.  Мышь: прицел.  Левая кнопка (или J): удар.  Правая (или K): кинжал.  Пробел: рывок.", 580.0, 18, Color(1, 1, 1, 0.7))
