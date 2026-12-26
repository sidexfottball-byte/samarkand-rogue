extends RefCounted
# Погас или загорелся один светильник: свет пересчитывается только вокруг него и в стороне от кадра, игра не замирает.
# Целиком карту света считает _bake_light (game.gd) при входе. Заметность вора берётся из g.lamps сразу, ждать картинку ей не надо.
const TS := 48.0
const MARGIN := 7          # запас, чтобы свет соседей доходил до куска

static var line := []      # что ещё посчитать: прямоугольники в клетках
static var job := {}       # {task, box, lvl, map, out}


# светильник номер i переменился
static func lamp(g, i: int) -> void:
	if g.town != null or g.light_map == null:
		g._bake_light()
		return
	var l: Vector4 = g.lamps[i]
	var r := ceili(l.z / TS) + 1
	var at := Vector2i((Vector2(l.x, l.y) / TS).floor())
	var box := Rect2i(at - Vector2i(r, r), Vector2i(r, r) * 2 + Vector2i.ONE).intersection(Rect2i(0, 0, g.lvl.W, g.lvl.H))
	if box.has_area() and not box in line:
		line.append(box)
	tick(g)


# каждый кадр (_update_lights)
static func tick(g) -> void:
	if not job.is_empty():
		if not WorkerThreadPool.is_task_completed(job["task"]):
			return
		_land(g)
	if g.town != null or g.light_map == null:
		line = []
	if not line.is_empty():
		_start(g, line.pop_front())


# досчитать сразу (проверки)
static func finish(g) -> void:
	while not job.is_empty() or not line.is_empty():
		if not job.is_empty():
			_land(g)
		tick(g)


# карту посчитали заново целиком: недоделанное уже не нужно
static func drop() -> void:
	line = []


static func _start(g, box: Rect2i) -> void:
	# потоку свои копии: игра тем временем двигает вещи
	var props := []
	for p in g.props:
		props.append({"name": p["name"], "pos": p["pos"], "los": p["los"], "cols": p["cols"].duplicate()})
	var from := {"torches": g.lvl.torches.duplicate(), "lamps": g.lamps.duplicate(), "fronts": g.lvl.city.fronts.duplicate(), "props": props}
	var out := []
	var lvl = g.lvl
	var maker = load("res://lightmap.gd").new()
	job = {"box": box, "lvl": lvl, "map": g.light_map, "out": out}
	job["task"] = WorkerThreadPool.add_task(func(): out.append(maker.region(lvl, box, from, MARGIN)), false, "relight")


static func _land(g) -> void:
	var q := job
	job = {}
	WorkerThreadPool.wait_for_task_completion(q["task"])
	if q["out"].is_empty() or q["map"] != g.light_map or q["lvl"] != g.lvl:
		return              # вор уже в другом месте
	var im: Image = q["out"][0]
	var per := int(TS / 12.0)
	g.light_img.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), q["box"].position * per)
	g.light_map.update(g.light_img)
