extends RefCounted
# Ущелье дэва: бой в объёме, камера за спиной вора. Правила боя прежние (game.gd, deep_foes.gd): те же клетки, удары, сердца,
# оружие. Здесь другой взгляд на них: пол зала лежит в 3D, люди и чудища стоят на нём картинками, вокруг скалы.
# 48 точек зала — одна мера ущелья. Вдвоём и в проверках бой идёт сверху, как раньше.
#   steer  — «вперёд» значит от камеры, прицел мышью попадает в пол ущелья
#   update — камера, кто где стоит, след удара, искры, пыль
# Вход без склейки. Пока дэв падает в зал, вид прежний, сверху. Он приземлился — поверх того же кадра проступает ущелье, снятое
# ровно с той же точки, и камера одним движением опускается вору за спину: скалы растут, дэв вырастает. После победы так же вверх.
# Мышь в ущелье, как в играх от третьего лица: стрелки нет, окно держит мышь, она крутит камеру, а прицел стоит в середине.
#   grips — держим ли мышь (пауза, сумка, другое окно, победа и смерть её отпускают), feel — её сдвиг, aim_dir — куда бьёт прицел.
#   u — где камера: 0 сверху, 1 за спиной. Пока она летит вниз (calm), вора не ранить, враги ждут, кнопки боя молчат.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Foes := preload("res://deep_foes.gd")
const Rocks := preload("res://gorge_rocks.gd")
const Opt := preload("res://options.gd")
const VIEW := Vector2i(640, 360)      # крупная точка: картинка вдвое мельче окна
const ATLAS := Vector2i(1024, 1024)   # лист, где рисуются все, кто стоит на полу
const GIANT := 2.0                    # во сколько раз дэв тут больше
const HUGE := 1.4                     # во столько же шире его удары (круг на полу честный)
const GIRTH := 34.0                   # дэв толстый: до него достаёшь раньше
const HERO := Rect2(480, 0, 256, 256)
const DEV := Rect2(0, 0, 480, 448)
const CELL := Vector2(170, 190)
const HOLD := 2.6                     # сколько ещё стоим в ущелье после победы
const DOWN := 2.6                     # летит вниз в первый раз
const AGAIN := 1.6                    # и потом
const UP := 1.7                       # обратно
const LATE := 3.0                     # дэв так и не упал: всё равно спускаемся
const NORTH := -PI / 2.0
const TURN := 0.0024                  # поворот на точку мыши
const MELD := 0.14                    # на этой доле пути один вид перетекает в другой
const DUSK := Color(0.62, 0.5, 0.52)  # под землёй темно: сверху ущелье того же тона, внизу светлеет
const LENS := 14.0                    # сверху смотрим издали в узкий глаз: почти чертёж, как и вид сверху

static var force := false             # проверки включают ущелье сами
static var seen := 0                  # сколько раз уже спускались

var on := false
var room := {}
var t := 0.0
var won := -1.0
var fwd := 0.0                        # куда смотрит камера, угол на полу
var head := 0.0                       # куда она смотрит внизу, за спиной
var u := 0.0                          # 0 вид сверху, 1 за спиной
var going := 0                        # 1 вниз, -1 вверх, 0 стоит
var pace := DOWN
var grow: Node3D                      # скалы и лучи: растут из пола
var plan: MeshInstance3D              # стены вокруг зала, как их видно сверху
var air: Environment
var drag := Vector2.ZERO              # сдвиг мыши с прошлого кадра, точки стола
var still := 0.0                      # сколько мышь не трогали
var tip := 0.0                        # взгляд вверх или вниз
var sight                             # кто под прицелом
var held := false                     # мышь у нас
var rays: Array = []
var root: Node = null
var stage: SubViewport
var atlas: SubViewport
var ground: SubViewport
var floor_pen: Node2D
var screen: Node2D
var cam: Camera3D
var lamp: OmniLight3D
var cells: Array = []                 # {pen, card, rect, scale, what, obj}
var slashes: Array = []
var bursts: Array = []
var waves: Array = []
var mist: Array = []
var hall := Rect2i()
var eye := Vector3.ZERO
var look := Vector3.ZERO
var dev = null
var dev_hp := 0
var fell := {}                        # поверженный дэв: {pos, t, face}
var was_atk := 0.0
var strike_t := -1.0
var turn := 0
var was_step := ""
var was_t := 0.0
var punch := 0.0
var near := 1.5                       # скалы ближе этого тают


static func fits(g, r: Dictionary) -> bool:
	return (g.live or force) and r.get("kind", "") == "boss" and g.deep.Strata.id_of(g.deep.floor_n) == "dev" and not g.net.there and not g.coop and g.p2 == null


# ---------- начало и конец ----------

func start(g, r: Dictionary) -> void:
	stop(g)
	on = true
	room = r
	hall = r["box"]
	t = 0.0
	won = -1.0
	dev = null
	fell = {}
	was_step = ""
	strike_t = -1.0
	Foes.huge = HUGE
	var mid: Vector2 = Vector2(hall.position) * TS + Vector2(hall.size) * TS * 0.5
	head = (mid - g.hero.pos).angle()
	fwd = NORTH
	u = 0.0
	drag = Vector2.ZERO
	still = 0.0
	tip = 0.0
	sight = null
	held = false
	going = 0
	pace = DOWN if seen == 0 else AGAIN
	_build(g)
	eye = _want_eye(g, 5.6)
	look = at3(g.hero.pos, 2.0) + dir3(head) * 5.0
	_camera(g, 1.0)


# камера ещё летит вниз: бой не начался
func calm() -> bool:
	return on and won < 0.0 and u < 1.0


# вид сверху ещё на экране
func above() -> bool:
	return not on or u < MELD


func stop(g) -> void:
	if not on:
		return
	on = false
	room = {}
	Foes.huge = 1.0
	if dev != null and is_instance_valid(dev):
		dev.job.erase("girth")
	dev = null
	cells = []
	slashes = []
	bursts = []
	waves = []
	mist = []
	if root != null:
		root.queue_free()
	root = null
	_show(g, true)


func _show(g, yes: bool) -> void:
	for n in [g.world, g.floor_layer, g.world_top]:
		n.visible = yes


# ---------- меры ----------

static func at3(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x / TS, up, p.y / TS)


static func dir3(a: float) -> Vector3:
	return Vector3(cos(a), 0, sin(a))


# угол на полу -> угол на картинке: «от камеры» это спиной к нам
func turned(a: float) -> float:
	return wrapf(a - fwd - PI / 2.0, -PI, PI)


# ---------- управление ----------

func steer(g) -> void:
	if not on:
		return
	if calm() and going > 0:      # смотрим: рука ещё не знает, где тут «вперёд»
		g.inp["move"] = Vector2.ZERO
		for k in ["attack", "left_click", "left_double", "throw", "wall", "roll", "interact", "kick", "sneak"]:
			if g.inp.has(k):
				g.inp[k] = false
		return
	_swing(g)
	fwd = head if u >= 1.0 else fwd
	g.inp["move"] = (g.inp["move"] as Vector2).rotated(fwd + PI / 2.0)
	if g.demo_aim.is_zero_approx() and u >= 1.0:
		g.inp["aim"] = g.hero.pos + aim_dir(g) * 420.0


# мышь у окна: от начала спуска до подъёма после победы, пока вор сам себе хозяин
func grips(g) -> bool:
	return on and (going > 0 or u >= 1.0) and g.focused and g._hands_free() and not g.hero.dead


# сдвиг мыши. relative в точках окна зависит от его размера, screen_relative нет
func feel(e: InputEventMouseMotion) -> void:
	if held:
		drag += e.screen_relative


# мышь крутит взгляд сразу, без запаздывания: камера едет вокруг вора вместе с ним
func _swing(g) -> void:
	var by := drag * TURN * float(Opt.v["mouse"]) * smoothstep(0.75, 1.0, u)
	drag = Vector2.ZERO
	if by.is_zero_approx():
		return
	still = 0.0
	head = wrapf(head + by.x, -PI, PI)
	tip = clampf(tip - by.y, -0.3, 0.45)
	var hub := at3(g.hero.pos)
	eye = hub + (eye - hub).rotated(Vector3.UP, -by.x)
	look = hub + (look - hub).rotated(Vector3.UP, -by.x)


# куда бьёт прицел: в того, кто под ним, иначе туда, куда смотрит камера
func aim_dir(g) -> Vector2:
	var mid := Vector2(320, 180)
	var best := INF
	sight = null
	for e in g.enemies:
		if e.dead or e.gone or cam.is_position_behind(at3(e.pos)):
			continue
		var foot := cam.unproject_position(at3(e.pos))
		var top := cam.unproject_position(at3(e.pos, 4.3 * GIANT if e == dev else 1.9))
		var far: float = e.pos.distance_to(g.hero.pos)
		# вплотную под удар берём с запасом: прицел выше маленьких врагов
		if absf(mid.x - foot.x) < maxf(absf(foot.y - top.y) * 0.34, 9.0) and (mid.y > top.y - 12.0 or far < 110.0) and far < best:
			best = far
			sight = e
	if sight != null:
		return g.hero.pos.direction_to(sight.pos)
	# камера чуть правее вора: его линия и линия взгляда сходятся в десяти шагах
	var ray := cam.project_ray_normal(mid)
	var flat := Vector2(ray.x, ray.z).normalized()
	return (Vector2(eye.x, eye.z) * TS + flat * TS * 16.0 - g.hero.pos).normalized()


# ---------- каждый кадр ----------

func update(g, dt: float) -> void:
	if not on:
		return
	if g.mode != "play" or g.lvl.key != "deep" or g.deep.run.is_empty() or room.is_empty() or not room in g.deep.rooms:
		stop(g)
		return
	t += dt
	if dev == null:
		for e in g.enemies:
			if e.job.get("kind", "") == "dev" and not e.dead:
				dev = e
				dev_hp = e.hp
				e.job["girth"] = GIRTH
	if room["step"] == "open" and won < 0.0:
		won = 0.0
	if won >= 0.0:
		won += dt
		if won > HOLD:
			going = -1
			pace = UP
	elif going == 0 and u <= 0.0 and (dev != null and dev.job["step"] != "leap" or t > LATE):
		going = 1
		seen += 1
	if going != 0:
		u = clampf(u + going * dt / pace, 0.0, 1.0)
		if u <= 0.0:
			stop(g)
			return
		if u >= 1.0:
			going = 0
	_show(g, u < MELD)
	_events(g, dt)
	_camera(g, dt)
	_seat(g)
	_fly(g, dt)
	floor_pen.queue_redraw()
	screen.queue_redraw()


# что случилось за кадр: удары, прыжки, раны
func _events(g, dt: float) -> void:
	var h = g.hero
	if h.atk_t > was_atk + 0.01 and not h.throwing:
		var w: Dictionary = g._weapon_def()
		if not w["kind"] in ["bow", "gun", "scatter", "crossbow", "sling", "disc", "knives", "pot", "pipe"]:
			strike_t = h.atk_dur * 0.3
	was_atk = h.atk_t
	if strike_t >= 0.0:
		strike_t -= dt
		if strike_t < 0.0:
			turn += 1
			slash(at3(h.pos, 0.95), h.face, clampf(float(g._weapon_def()["range"]) / TS * 1.35, 1.7, 3.6), turn % 3, h.spin)
	if dev == null:
		return
	if dev.hp < dev_hp:
		var to: Vector2 = h.pos.direction_to(dev.pos)
		var near: Vector2 = dev.pos - to * minf(38.0, h.pos.distance_to(dev.pos) * 0.5)
		burst(at3(near, randf_range(1.0, 1.9)), 14 + 5 * mini(dev_hp - dev.hp, 5), Color("ffcf5a"), 5.5)
		punch = 1.0
	dev_hp = dev.hp
	if dev.dead and fell.is_empty():
		fell = {"pos": dev.pos, "t": 0.0, "face": dev.face}
		burst(at3(dev.pos, 3.0), 60, Color("ffcf5a"), 9.0)
		ring(dev.pos, 7.0)
	if not fell.is_empty():
		fell["t"] += dt
		return
	# сквозь ноги великана не ходят
	if h.roll_t <= 0.0 and dev.job["step"] != "leap" and h.pos.distance_to(dev.pos) < 30.0:
		h.pos = g._slide(h.pos, (h.pos - dev.pos).normalized() * 170.0 * dt, 13.0)
	var step: String = dev.job["step"]
	if step != was_step:
		match step:
			"land":
				if u > 0.0:      # первый прыжок видно ещё сверху, там своя пыль
					ring(dev.pos, Foes.wide(dev) / TS * 1.25)
					_dust(at3(dev.pos), 26, 6.0)
			"rest":
				if was_step == "lift":
					ring(dev.pos, 125.0 * HUGE / TS * 1.1)
					_dust(at3(dev.pos + Vector2.from_angle(dev.face) * 70.0), 22, 5.0)
			"dizzy", "fall": _dust(at3(dev.pos), 30, 6.0)
	elif step == "lift" and float(dev.job["t"]) < was_t - 0.2:      # дубина упала, и сразу новый замах
		ring(dev.pos, 125.0 * HUGE / TS * 1.1)
		_dust(at3(dev.pos + Vector2.from_angle(dev.face) * 70.0), 18, 5.0)
	was_t = float(dev.job["t"])
	if step == "dash" and fmod(dev.job["t"], 0.1) < dt:
		_dust(at3(dev.pos), 6, 3.0)
	was_step = step


func _want_eye(g, far: float) -> Vector3:
	var side := dir3(head + PI / 2.0)
	return at3(g.hero.pos, 2.25) - dir3(head) * far + side * 0.75


func _camera(g, dt: float) -> void:
	var goal = dev.pos if dev != null and not dev.dead else (fell["pos"] if not fell.is_empty() and won < 1.4 else null)
	var gap := 9.0
	if goal != null:
		var to: Vector2 = goal - g.hero.pos
		gap = to.length() / TS
		# вплотную угол скачет: камера почти не крутится
		var hurry := 3.4 * clampf((gap - 0.5) / 2.5, 0.05, 1.0)
		# внизу камеру крутит мышь. Сама она довернёт, только если дэва не видно, а мышь давно лежит
		if u < 1.0:
			head = lerp_angle(head, to.angle(), 1.0 - exp(-hurry * dt))
		elif still > 1.2 and absf(angle_difference(head, to.angle())) > 0.8:
			head = lerp_angle(head, to.angle(), 1.0 - exp(-hurry * 0.5 * dt))
	still += dt
	var close := 1.0 - clampf((gap - 2.0) / 7.0, 0.0, 1.0)
	eye = eye.lerp(_want_eye(g, 5.3 + close * 1.3), 1.0 - exp(-9.0 * dt))
	look = look.lerp(at3(g.hero.pos, 2.35 + close * 0.7) + dir3(head) * 6.0, 1.0 - exp(-8.0 * dt))
	punch = maxf(0.0, punch - dt * 5.0)
	var past := not Rect2(hall).grow(-0.3).has_point(Vector2(eye.x, eye.z))      # камера за стеной
	near = lerpf(near, minf(eye.distance_to(at3(goal, 2.0)) + 1.5, 24.0) if past and goal != null else (7.0 if past else 1.5), 1.0 - exp(-7.0 * dt))
	Rocks.melt(near * u)
	var jolt: float = float(Opt.v["shake"]) * g.shake * 0.35
	var off := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * jolt
	fwd = head
	if u >= 1.0:
		cam.look_at_from_position(eye + off, look + off + Vector3.UP * tan(tip) * 6.0, Vector3.UP)
		cam.fov = 62.0 - punch * 2.5
	else:
		_descend(g, off)
	air.fog_density = 0.028 * minf(1.0, 6.0 / cam.position.distance_to(at3(g.hero.pos, 1.0)))
	var tall := smoothstep(0.28, 0.9, u)
	grow.visible = tall > 0.0
	grow.scale = Vector3(1, maxf(0.01, tall), 1)
	for r in rays:
		r.set_shader_parameter("a", smoothstep(0.6, 1.0, u))
	plan.visible = u < 0.62
	(plan.material_override as StandardMaterial3D).albedo_color = Color(0.62, 0.56, 0.62, 1.0 - smoothstep(0.2, 0.6, u))
	for q in mist:
		if not q.has("r"):
			q["node"].visible = u > 0.5
			q["node"].material_override.albedo_color.a = 0.30 * smoothstep(0.5, 1.0, u)
	lamp.position = at3(g.hero.pos, 2.6) - dir3(fwd) * 0.8
	lamp.light_energy = 2.1 + 0.2 * sin(g.time * 9.0) + 0.1 * sin(g.time * 23.0)


# по дуге сверху вниз. Все меры идут разом: наклон, поворот, сколько пола в кадре и ширина глаза, поэтому рывка нет нигде
func _descend(g, off: Vector3) -> void:
	var k := smoothstep(0.0, 1.0, u) * 0.5 + (u * u * u * (u * (u * 6.0 - 15.0) + 10.0)) * 0.5
	var to := (look - eye).normalized()
	var reach := 6.0
	fwd = lerp_angle(NORTH, head, smoothstep(0.05, 0.95, u))
	var yaw := lerp_angle(NORTH, atan2(to.z, to.x), smoothstep(0.05, 0.95, u))
	var dip := lerpf(PI / 2.0, asin(-to.y), k)
	var over: Vector2 = g.cam_view + Vector2(640, 360) / g.zoom      # середина прежнего кадра
	var mid := at3(over).lerp(eye + to * reach, k)
	var tall: float = 720.0 / g.zoom / TS * pow(2.0 * reach * tan(deg_to_rad(31.0)) / (720.0 / g.zoom / TS), k)
	var lens := lerpf(LENS, 62.0, k)
	var flat := dir3(yaw)
	var ray := flat * cos(dip) - Vector3.UP * sin(dip)
	var from: Vector3 = mid - ray * (tall * 0.5 / tan(deg_to_rad(lens * 0.5)))
	cam.look_at_from_position(from + off * k, from + off * k + ray, flat * sin(dip) + Vector3.UP * cos(dip))
	cam.fov = lens


# ---------- кто стоит на полу ----------

func _seat(g) -> void:
	for c in cells:
		c["what"] = ""
	var h = g.hero
	_put(cells[0], "hero", h, h.pos, 0.0)
	if dev != null and not dev.dead:
		var high: float = dev.job.get("z", 0.0) if dev.job["step"] == "leap" else 0.0
		_put(cells[1], "dev", dev, dev.pos, high / TS * 1.4)
	elif not fell.is_empty() and fell["t"] < 1.9:
		_put(cells[1], "fell", fell, fell["pos"], -maxf(0.0, fell["t"] - 0.9) * 5.0)
	var i := 2
	for e in g.enemies:
		if e != dev and not e.gone and i < cells.size():
			_put(cells[i], "foe", e, e.pos, 0.0)
			i += 1
	for a in h.pets:
		if i < cells.size():
			_put(cells[i], "pet", a, a["pos"], 0.0)
			i += 1
	var area := Rect2(Vector2(hall.position) * TS, Vector2(hall.size) * TS).grow(TS * 1.2)
	for p in g.props:
		if i >= cells.size():
			break
		if area.has_point(p["pos"]) and not lies(p) and not p.get("broken", false) and not p.get("gone", false) and not (p["taken"] and p.get("vanish", false)):
			_put(cells[i], "prop", p, p["pos"], 0.0)
			i += 1
	for c in cells:
		if c["what"] in ["foe", "prop", "pet"] and c["card"].position.distance_to(cam.position * Vector3(1, 0 if u >= 1.0 else 1, 1)) < 3.6:
			c["what"] = ""          # встал перед самой камерой: не загораживай
	for c in cells:
		c["pen"].visible = c["what"] != ""
		c["card"].visible = c["what"] != ""
		if c["what"] != "":
			c["pen"].queue_redraw()


# это лежит на полу, а не стоит
static func lies(p: Dictionary) -> bool:
	return p.get("flat", false) or p["name"] in ["dev_pit", "pit_stair", "bones"]


func _put(c: Dictionary, what: String, obj, at: Vector2, up: float) -> void:
	c["what"] = what
	c["obj"] = obj
	c["pen"].position = (c["foot"] - at).round()
	c["card"].position = at3(at, up)
	# сверху картинка лежит лицом к камере, как в прежнем виде, внизу стоит столбом. Кто южнее, тот ближе: так же, как рисуется сверху
	var paint: ShaderMaterial = c["card"].material_override
	var lay := 1.0 - smoothstep(0.25, 1.0, u)
	paint.set_shader_parameter("lay", lay)
	paint.set_shader_parameter("lift", (0.35 + (at.y / TS - hall.position.y) * 0.01) * lay)
	paint.set_shader_parameter("size", lerpf(1.0 / GIANT, 1.0, smoothstep(0.1, 0.9, u)) if c == cells[1] else 1.0)


# рисует прежний художник, только на другом листе и повернув лицо к нашей камере
func _paint(g, c: Dictionary) -> void:
	if not on or c["what"] == "":
		return
	var was = g.world
	var pen: Node2D = c["pen"]
	var o = c["obj"]
	g.world = pen
	Pix.bare = true
	match c["what"]:
		"hero":
			var keep := [o.face, o.step_dir, o.roll_dir]
			o.face = turned(o.face)
			o.step_dir = (o.step_dir as Vector2).rotated(-fwd - PI / 2.0)
			o.roll_dir = (o.roll_dir as Vector2).rotated(-fwd - PI / 2.0)
			g._draw_hero()
			o.face = keep[0]
			o.step_dir = keep[1]
			o.roll_dir = keep[2]
		"dev", "foe":
			var face: float = o.face
			var z = o.job.get("z")
			o.face = turned(face)
			if z != null:
				o.job["z"] = 0.0
			if o.job.has("draw"):
				o.job["draw"].call(g, o)
			else:
				g._draw_enemy(o)
			o.face = face
			if z != null:
				o.job["z"] = z
		"fell":
			var u: float = o["t"]
			Mob.draw(pen, "dev", "dizzy" if u < 0.35 else "fall", int(u * 8.0), o["pos"], Vector2.from_angle(turned(o["face"])), Color(1, 1, 1).lerp(Color(1.9, 1.5, 0.8), clampf(u, 0.0, 1.0)), false)
		"pet": g._draw_pet(o)
		"prop": g._draw_prop(o)
	Pix.bare = false
	g.world = was


func _paint_floor(g) -> void:
	if not on:
		return
	var c := floor_pen
	var was = g.world
	g.world = c
	c.draw_texture_rect(g.lvl.texture, Rect2(Vector2.ZERO, Vector2(g.lvl.W, g.lvl.H) * TS), false)
	g.fx.draw_marks(g, c)
	for p in g.props:
		if lies(p):
			g._draw_prop(p)
	g.deep.draw_low(g, c)
	_blot(c, g.hero.pos, 21.0, 0.6)
	for e in g.enemies:
		if not e.dead:
			var lift: float = e.job.get("z", 0.0) if e == dev and e.job["step"] == "leap" else 0.0
			_blot(c, e.pos, (88.0 if e == dev else 22.0) * (1.0 - minf(lift, 300.0) / 600.0), 0.6)
	g.world = was


func _blot(c: Node2D, at: Vector2, r: float, a: float) -> void:
	c.draw_circle(at, r, Color(0.02, 0.01, 0.05, a * 0.5))
	c.draw_circle(at, r * 0.7, Color(0.02, 0.01, 0.05, a * 0.6))


# ---------- след удара, искры, пыль ----------

# way: 0 справа вниз, 1 обратно, 2 сверху
func slash(at: Vector3, a: float, reach: float, way: int, whole := false) -> void:
	var q: Dictionary = slashes[turn % slashes.size()]
	var n: MeshInstance3D = q["node"]
	q["t"] = 0.0
	n.visible = true
	var lean: float = [0.5, -0.5, 1.35][way]
	if whole:
		lean = 0.08
	# полумесяц поднят к камере: плашмя его было бы не видно
	n.basis = Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, lean) * Basis(Vector3.BACK, 0.25 if whole else 0.85) * Basis.from_scale(Vector3(reach, reach, -reach if way == 1 else reach))
	n.position = at + dir3(a) * 0.15 + Vector3(0, 0.25, 0)
	burst(at + dir3(a) * reach * 0.8, 5, Color("ffdf8a"), 2.6)


func burst(at: Vector3, n: int, col: Color, speed: float) -> void:
	_puff(bursts, at, maxi(4, int(n * float(Opt.v["bits"]))), speed, col)


func _dust(at: Vector3, n: int, speed: float) -> void:
	_puff(waves, at, maxi(4, int(n * float(Opt.v["bits"]))), speed, Color(0.62, 0.5, 0.42))


func _puff(pool: Array, at: Vector3, n: int, speed: float, col: Color) -> void:
	var p: CPUParticles3D = pool.pop_front()
	pool.append(p)
	p.emitting = false
	p.position = at
	p.amount = n
	p.color = col
	p.initial_velocity_min = speed * 0.25
	p.initial_velocity_max = speed
	p.restart()
	p.emitting = true


# волна по полу
func ring(at: Vector2, r: float) -> void:
	var q: Dictionary = {"node": MeshInstance3D.new(), "t": 0.0, "r": r}
	var n: MeshInstance3D = q["node"]
	n.mesh = Rocks.disc()
	n.material_override = Rocks.ring_paint()
	n.position = at3(at, 0.06)
	n.scale = Vector3(0.1, 1, 0.1)
	stage.add_child(n)
	mist.append(q)


func _fly(g, dt: float) -> void:
	for q in slashes:
		if q["t"] < 0.42:
			q["t"] += dt
			q["node"].material_override.set_shader_parameter("p", q["t"] / 0.42)
			q["node"].visible = q["t"] < 0.42
	for q in mist:
		if q.has("r"):
			q["t"] += dt
			var u: float = q["t"] / 0.55
			var s: float = q["r"] * (1.0 - pow(1.0 - minf(u, 1.0), 3.0))
			q["node"].scale = Vector3(s, 1, s)
			q["node"].material_override.set_shader_parameter("a", 1.0 - u)
			if u >= 1.0:
				q["node"].queue_free()
		else:
			q["node"].position = q["home"] + Vector3(sin(g.time * 0.13 + q["k"]) * 2.5, sin(g.time * 0.3 + q["k"]) * 0.2, cos(g.time * 0.1 + q["k"] * 2.0) * 1.8)
	mist = mist.filter(func(q): return not q.has("r") or q["t"] < 0.55)


# ---------- окно ----------

func spot(p: Vector2, up: float) -> Vector2:
	var v := at3(p, up)
	return Vector2(-999, -999) if cam.is_position_behind(v) else cam.unproject_position(v) * 2.0


# дэв за краем экрана: стрелка с той стороны, куда повернуться
func _draw_lost(g, c: CanvasItem) -> void:
	if u < 1.0 or dev == null or dev.dead:
		return
	var off := angle_difference(head, g.hero.pos.angle_to_point(dev.pos))
	var a := smoothstep(0.8, 0.95, absf(off)) * (0.7 + 0.3 * sin(g.time * 9.0))
	if a <= 0.0:
		return
	var way := signf(off)
	var at := Vector2(640.0 + way * 590.0, 360.0)
	var tri := func(big: float) -> PackedVector2Array: return PackedVector2Array([at + Vector2(way * 24.0 * big, 0), at + Vector2(-way * 12.0 * big, -26.0 * big), at + Vector2(-way * 12.0 * big, 26.0 * big)])
	c.draw_colored_polygon(tri.call(1.3), Color(0.05, 0.02, 0.04, a * 0.8))
	c.draw_colored_polygon(tri.call(1.0), Color(1.0, 0.42, 0.3, a))


func _draw_screen(g) -> void:
	if not on:
		return
	var c := screen
	if u <= 0.0:
		return
	c.draw_texture_rect(stage.get_texture(), Rect2(0, 0, 1280, 720), false, Color(DUSK.lerp(Color.WHITE, smoothstep(0.0, 0.6, u)), smoothstep(0.0, MELD, u)))
	if u < MELD:
		return
	_draw_lost(g, c)
	var f := ThemeDB.fallback_font
	# числа: у дэва повыше, над тем, кому досталось
	for q in g.floaters:
		var who: Vector2 = g.hero.pos
		var tall := 1.0
		for e in g.enemies:
			if (q["pos"] - e.pos + Vector2(20, 90)).length() < (q["pos"] - who + Vector2(20, 90)).length():
				who = e.pos
				tall = 1.7 if e == dev else 1.0
		var at := spot(who, clampf((who.y - q["pos"].y) / TS, 0.6, 5.0) * tall)
		var big := 30 if String(q["text"]).begins_with("-") else 22
		var w := f.get_string_size(q["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		var col := Color(q["col"], clampf(float(q["t"]) * 2.0, 0.0, 1.0))
		at = Vector2(clampf(at.x - w * 0.5, 20.0, 1260.0 - w), clampf(at.y, 110.0, 690.0))
		c.draw_string_outline(f, at, q["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, big, 6, Color(0.05, 0.02, 0.04, col.a * 0.85))
		c.draw_string(f, at, q["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, big, col)
	if g.mode == "play" and not g.hero.dead:
		var tg: Dictionary = g._interact_target(true)
		if tg.get("label", "") != "":
			var s: String = Opt.say(String(tg.get("key", "E")) + "  " + String(tg["label"]))
			var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			var at := spot(g.hero.pos, 2.5) - Vector2(w * 0.5, 0)
			c.draw_rect(Rect2(at - Vector2(9, 20), Vector2(w + 18, 28)), Color(0, 0, 0, 0.7))
			c.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffe9a0"))


# ---------- сборка ----------

func _build(g) -> void:
	root = Node.new()
	g.add_child(root)
	atlas = _port(ATLAS, true)
	ground = _port(Vector2i(hall.size) * int(TS), false)
	stage = _port(VIEW, false)
	stage.own_world_3d = true
	floor_pen = Node2D.new()
	floor_pen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	floor_pen.position = -Vector2(hall.position) * TS
	floor_pen.draw.connect(_paint_floor.bind(g))
	ground.add_child(floor_pen)
	var made := Rocks.build(stage, hall, ground.get_texture())
	grow = made["grow"]
	air = made["air"]
	rays = made["rays"]
	plan = Rocks.plan(stage, g.lvl.texture, Vector2(g.lvl.W, g.lvl.H))
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.15
	cam.far = 160.0
	stage.add_child(cam)
	cam.current = true
	lamp = OmniLight3D.new()
	lamp.light_color = Color("ffb070")
	lamp.omni_range = 11.0
	stage.add_child(lamp)
	cells = []
	_cell(g, HERO, Vector2(128, 196), 1.0, true)
	_cell(g, DEV, Vector2(240, 392), GIANT, false)
	for y in 3:
		for x in 6:
			_cell(g, Rect2(Vector2(x * CELL.x, 450 + y * CELL.y), CELL), Vector2(CELL.x * 0.5, CELL.y - 22), 1.0, false)
	for i in 4:
		var n := MeshInstance3D.new()
		n.mesh = Rocks.blade()
		n.material_override = Rocks.gold()
		n.visible = false
		stage.add_child(n)
		slashes.append({"node": n, "t": 9.0})
	for i in 5:
		bursts.append(Rocks.sparks(stage, true))
		waves.append(Rocks.sparks(stage, false))
	if Opt.v["mist"]:
		mist = Rocks.fog(stage, hall)
	screen = Node2D.new()
	screen.z_index = 52
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.draw.connect(_draw_screen.bind(g))
	root.add_child(screen)


func _port(size: Vector2i, clear: bool) -> SubViewport:
	var v := SubViewport.new()
	v.size = size
	v.transparent_bg = clear
	v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	return v


func _cell(g, r: Rect2, foot: Vector2, k: float, soft: bool) -> void:
	var pen := Node2D.new()
	pen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	atlas.add_child(pen)
	var card := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = r.size / TS * k
	q.center_offset = Vector3((r.size.x * 0.5 - foot.x) / TS * k, (foot.y - r.size.y * 0.5) / TS * k, 0)
	card.mesh = q
	card.material_override = Rocks.card(atlas.get_texture(), Rect2(r.position / Vector2(ATLAS), r.size / Vector2(ATLAS)), soft)
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.extra_cull_margin = 4.0
	stage.add_child(card)
	var c := {"pen": pen, "card": card, "foot": r.position + foot, "what": "", "obj": null}
	pen.draw.connect(func(): _paint(g, c))
	cells.append(c)


# сразу к дэву, минуя ярусы: ключ --gorge. Настоящее сохранение не трогаем
static func demo(g) -> void:
	g.live = true
	g.tutor.enabled = false
	if g.town == null:                    # с заглавного экрана города ещё нет, а без него вниз не пускают
		g.city_on = true
		g.dest = "oldgrave"
		g._new_run()
	g.mode = "play"
	g.scene = null
	g.hero.max_hp = maxi(g.hero.max_hp, 6)
	g.hero.hp = g.hero.max_hp
	g.kits_own = ["knife", "sling", "sabre"]
	g.kit = "sabre"
	g.deep.enter(g)
	g.deep.floor_n = 3
	g.deep._open(g)
	var b: Rect2i = g.deep.rooms[-1]["box"]
	g.hero.pos = Vector2(b.position.x + 5.0, b.get_center().y + 1.0) * TS
	g.hero.torch = 2
