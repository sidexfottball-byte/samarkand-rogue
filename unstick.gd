extends RefCounted
# Сторож подземелья и залов боссов: бой не должен зависнуть.
# Враг застрял в стене, вылетел из запертой комнаты или замер — возвращаем его в бой. Пропал из мира — считаем побеждённым.
const TS := 48.0
const WALL := 1.2          # столько можно быть в стене или за решёткой
const STILL := 9.0         # столько стоять на месте, никого не трогая
const REST := ["sleep", "pit", "jug", "bones", "leap", "dizzy", "stand", "flip"]      # это не зависание: так и задумано


# кто ещё дерётся в комнате яруса
static func left(foes: Array) -> Array:
	return foes.filter(func(e): return not e.dead and not e.gone and not e.job.get("tame", false))


static func room(g, r: Dictionary, dt: float) -> void:
	var box := Rect2(r["box"])
	box = Rect2(box.position * TS, box.size * TS)
	for e in left(r["foes"]):
		if e.job.get("step", "") in REST:
			e.job["stuck"] = 0.0
			e.job["idle"] = 0.0
			continue
		if not box.grow(20.0).has_point(e.pos) or g._blocked(e.pos, 6.0):
			e.job["stuck"] = float(e.job.get("stuck", 0.0)) + dt
			if e.job["stuck"] > WALL:
				_back(g, e, box)
			continue
		e.job["stuck"] = 0.0
		if e.pos.distance_to(e.job.get("was_at", Vector2.INF)) > 26.0 or e.hp != int(e.job.get("was_hp", -1)):
			e.job["was_at"] = e.pos
			e.job["was_hp"] = e.hp
			e.job["idle"] = 0.0
			continue
		e.job["idle"] = float(e.job.get("idle", 0.0)) + dt
		if e.job["idle"] > STILL and e.pos.distance_to(g.hero.pos) > 150.0:
			_back(g, e, box)


# свободное место в комнате, подальше от вора: на голову не сваливается
static func _back(g, e, box: Rect2) -> void:
	var best := box.get_center()
	var far := -1.0
	for k in 60:
		var at := box.position + Vector2(randf_range(60.0, box.size.x - 60.0), randf_range(80.0, box.size.y - 60.0))
		if g._blocked(at, 16.0) or g._prop_pen(at, 16.0) > 0.0 or g.parkour.at(at):
			continue
		var d: float = minf(at.distance_to(g.hero.pos), 260.0) + randf() * 40.0
		if d > far:
			far = d
			best = at
	e.pos = best
	e.kb = Vector2.ZERO
	e.path = []
	e.repath = 0.0
	e.job["stuck"] = 0.0
	e.job["idle"] = 0.0
	if e.job.has("step"):
		e.job["step"] = "walk"
		e.job["t"] = 0.0
	g.juice.dust(best, 8)


# босс города: один и тот же приём дольше двадцати секунд — повадка сбилась, начинает заново
static func boss(g, F: Dictionary, dt: float) -> void:
	var e = F["e"]
	if F["over"] != "" or F.get("far", false):
		return
	if g._blocked(e.pos, 6.0):
		F["stuck"] = float(F.get("stuck", 0.0)) + dt
	else:
		F["stuck"] = 0.0
		F["safe"] = e.pos
	if F["stuck"] > WALL and F.has("safe"):
		e.pos = F["safe"]
		F["stuck"] = 0.0
	if F["st"] > 20.0:
		F["marks"] = []
		F["beam"] = -1.0
		F["step"] = "walk"
		F["st"] = 0.0
		e.state = "chase"