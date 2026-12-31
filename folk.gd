extends RefCounted
# Живая улица: дети в салки, старики за чаем, пар над едой, дым, мухи, голуби.
# Всё это только видно: люди отсюда не входят в список enemies, вора не замечают и дорогу не загораживают.
const Pix = preload("res://pix.gd")
const PLAY := {"bazaar": [Rect2i(24, 24, 22, 13)], "shahizinda": [Rect2i(28, 9, 8, 19)], "mahalla": [Rect2i(24, 18, 16, 8)], "home": [Rect2i(14, 15, 36, 11)], "village": [Rect2i(6, 18, 50, 4)], "craft": [Rect2i(6, 21, 50, 5)]}

const STUCK := 2.5             # столько уходящий домой может простоять на месте

var rng := RandomNumberGenerator.new()
var g
var kids: Array = []
var tea: Array = []            # [человек, место стола]
var it := 0                    # кто водит
var freeze := 0.0              # после «осалил» водящий стоит
var t := 0.0
var steam: Array = []          # [место, вид]: plov, chai, smoke, fly
var walkers: Array = []        # кто уходит домой на закате


func fill(game) -> void:
	clear(game)
	_see(g.props)
	_kids()


func clear(game) -> void:
	g = game
	rng.seed = 5 + hash(g.lvl.key)
	kids.clear()
	tea.clear()
	steam.clear()
	walkers.clear()
	it = 0


# в городе вор перешёл в другое место: дальние люди и дымки пропадают, у ближних столов садятся новые
func travel(game) -> void:
	g = game
	var near := func(p): return g.town._close(p, g.hero.pos, 1.3)
	kids = kids.filter(func(e): return near.call(e.pos))
	tea = tea.filter(func(e): return near.call(e.pos))
	steam = steam.filter(func(s): return near.call(s[0]))
	var had := {}
	for s in steam:
		had[s[0].round()] = true
	var place: Dictionary = g.town.cells[g.town.now]
	_see(place["props"].filter(func(p): return not p["taken"] and not _smokes(had, p["pos"])))
	if kids.is_empty():
		_kids()


static func _smokes(had: Dictionary, at: Vector2) -> bool:
	for p in had:
		if p.distance_to(at) < 80.0:
			return true
	return false


func _see(list: Array) -> void:
	for p in list:
		var nm: String = p["name"]
		var at: Vector2 = p["pos"]
		if nm in ["kazan", "tandir"]:
			steam.append([at + Vector2(0, -34), "smoke" if nm == "tandir" else "plov"])
		elif p["kind"] == "trade":
			for id in p["goods"]:
				if id in ["plov", "samsa", "non", "shurpa", "lagman", "manty", "shashlik"]:
					steam.append([at + Vector2(-26 + 26 * p["goods"].find(id), -46), "plov"])
					_eaters(p, at)
					break
		elif p["kind"] == "grocery" and p.get("good", "") == "gosht":
			steam.append([at + Vector2(0, -30), "fly"])
		elif nm == "table" and g.air.outside(g, at):
			steam.append([at + Vector2(6, -34), "chai"])
			for s in 2:
				if tea.filter(func(q): return not q.job.has("bite")).size() > 3 or not _awake():
					break
				var e = _man("elder" if (s + tea.size()) % 3 != 1 else "merchant", at + Vector2(-25 + 50 * s, -15))
				e.face = PI / 2.0
				e.cyc = rng.randf_range(0, 6)
				tea.append(e)


# у прилавка с едой стоят и едят купленное: один или двое
func _eaters(p: Dictionary, at: Vector2) -> void:
	if g.lvl.key == "school":      # лавка на уроке заперта: лишним людям из неё не выйти
		return
	var foods: Array = p["goods"].filter(func(id): return g.Meals.HOW.has(id))
	for s in 2:
		if foods.is_empty() or not _awake() or tea.size() > 9:
			return
		var spot: Vector2 = at + [Vector2(118, 40), Vector2(-122, 46)][s]
		var t: Vector2i = g.lvl.tile_of(spot)
		if not g.lvl.is_floor(t.x, t.y) or g._blocked(spot, 14.0) or s == 1 and rng.randf() < 0.35:
			continue
		var e = _man(["citizen", "trader_w", "smith", "citizen_w", "citizen2"][rng.randi() % 5], spot)
		e.face = PI - 0.5 if s == 0 else 0.5
		e.cyc = rng.randf_range(0, 6)
		e.job["bite"] = foods[rng.randi() % foods.size()]
		tea.append(e)


func _kids() -> void:
	if _awake():
		for k in 4:
			var at := _spot()
			if at.x > 0.0:
				kids.append(_man("girl" if k % 2 else "boy", at))
	it = 0


func _awake() -> bool:
	return g._sun_seen() > 0.35


func _man(style: String, at: Vector2):
	var e = g._new_man(style, at)
	e.target = at
	return e


func _spot() -> Vector2:
	var areas: Array = PLAY.get(g.lvl.key, [])
	if areas.is_empty():
		return Vector2(-1, -1)
	var off := Vector2i(g.town.cell_off(g.lvl.key)) if g.town != null else Vector2i.ZERO
	for k in 30:
		var r: Rect2i = areas[rng.randi() % areas.size()]
		var c := off + Vector2i(rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1))
		if g.lvl.is_floor(c.x, c.y) and not g.lvl.astar.is_point_solid(c):
			return g.lvl.center_of(c)
	return Vector2(-1, -1)


func step(dt: float) -> void:
	t += dt
	for e in kids + tea:
		e.t += dt
		e.moving = false
	_play(dt)
	for e in tea:
		e.anim = "" if e.job.has("bite") else "sip"
	if not tea.is_empty() and not _awake():
		# допили чай и разошлись
		for e in tea:
			e.anim = ""
			_go_home(e, 52.0)
		tea.clear()
	_gaze(dt)
	for i in range(walkers.size() - 1, -1, -1):
		var e = walkers[i]
		var was: Vector2 = e.pos
		e.t += dt
		e.moving = false
		if e.job.has("exit"):
			# дошёл до порога: скрывается в дверях, а не пропадает разом
			e.job["exit"] -= dt * 2.8
			if e.job["exit"] <= 0.0:
				walkers.remove_at(i)
			continue
		# не срывается с места сразу на полной скорости
		e.job["pace"] = move_toward(float(e.job.get("pace", 45.0)), e.mood, 130.0 * dt)
		var done: bool = g._follow(e, e.target, e.job["pace"], dt)
		if e.jam_t > g.JAM and not e.job.has("other"):
			# к этой двери не пройти: идёт к другой
			e.job["other"] = true
			_nearest_door(e, e.target)
		e.step_dir = e.pos - was
		if e.moving:
			e.gait = fposmod(e.gait + e.step_dir.length() / 5.0, 12.0)
		e.cyc -= dt
		# упёрся и не идёт: до двери не добраться, уходит из виду, а не топчется в углу
		e.job["still"] = 0.0 if e.step_dir.length() > 6.0 * dt else float(e.job.get("still", 0.0)) + dt
		if (done or e.job["still"] > STUCK) and g._in_view(e.pos, 80.0):
			e.job["exit"] = 1.0
		elif done or e.cyc < 0.0 and not g._in_view(e.pos, 80.0):
			walkers.remove_at(i)


# домой: к ближайшей двери или к воротам, там человек пропадает из виду
func _go_home(e, speed: float) -> void:
	if e in walkers:      # уже идёт: второй раз в списке он бежал бы вдвое быстрее, а тень чернела бы
		return
	_nearest_door(e)
	e.state = "home"
	e.mood = speed
	e.cyc = 14.0
	e.path_goal = Vector2i(-1, -1)
	walkers.append(e)


func _nearest_door(e, but := Vector2.INF) -> void:
	var best: Vector2 = g.lvl.gate_pos
	for d: Vector2 in g.streets.doors:
		if d != but and d.distance_to(e.pos) < best.distance_to(e.pos):
			best = d
	e.target = best
	e.jam_t = 0.0


# салки: один водит, остальные бегут от него; увидят драку или погоню — врассыпную по домам
func _play(dt: float) -> void:
	if kids.is_empty():
		return
	if not _awake() or g.wanted:
		for e in kids:
			_go_home(e, 128.0 if g.wanted else 80.0)
		kids.clear()
		return
	freeze = maxf(0.0, freeze - dt)
	it = it % kids.size()
	var hunter = kids[it]
	for k in kids.size():
		var e = kids[k]
		var was: Vector2 = e.pos
		e.anim = ""
		e.cyc -= dt
		if k == it:
			if freeze > 0.0:
				e.anim = "point"
				continue
			var prey = null
			for o in kids:
				if o != e and (prey == null or o.pos.distance_to(e.pos) < prey.pos.distance_to(e.pos)):
					prey = o
			if prey != null:
				g._follow(e, prey.pos, 118.0, dt)
				if prey.pos.distance_to(e.pos) < 34.0:
					it = kids.find(prey)
					freeze = 1.3
					prey.face = (e.pos - prey.pos).angle()
					e.target = _spot()
					e.cyc = 6.0
		else:
			var near: bool = e.pos.distance_to(hunter.pos) < 190.0
			if g._follow(e, e.target, 126.0 if near and freeze <= 0.0 else 70.0, dt) or e.cyc < 0.0 or e.target.x < 0.0:
				if near or e.cyc < -1.4:
					# убегает туда, где водящего нет
					var best := _spot()
					for q in 4:
						var s := _spot()
						if s.distance_to(hunter.pos) > best.distance_to(hunter.pos):
							best = s
					e.target = best
					e.cyc = rng.randf_range(3.0, 6.0)
		e.step_dir = e.pos - was
		if e.moving:
			e.gait = fposmod(e.gait + e.step_dir.length() / 5.5, 12.0)
			if rng.randf() < dt * 3.0:
				g.juice.dust(e.pos, 1, Vector2.ZERO, 0.45)


# бегущего вора провожают взглядом
func _gaze(dt: float) -> void:
	var h = g.hero
	var rush: bool = h.moving and not h.sneaking and not h.dead and h.hide == null and (h.roll_t > 0.0 or not h.crowd)
	for list in [g.enemies, kids, tea]:
		for e in list:
			if e.type != "citizen" or e.dead:
				continue
			var see: bool = rush and e.pos.distance_to(h.pos) < 165.0
			if see:
				e.gaze_t = 0.9
			else:
				e.gaze_t -= dt
			e.gaze = move_toward(e.gaze, 1.0 if e.gaze_t > 0.0 and not e.state in ["flee", "shop"] and not (e.moving and e.type == "citizen" and e.style in ["boy", "girl"]) else 0.0, dt * 4.5)


# люди для общей сортировки по глубине
func ents(list: Array) -> void:
	for e in kids + walkers:
		if g._in_view(e.pos, 120.0):
			list.append([e.pos.y, "extra", e])
	for e in tea:
		if g._in_view(e.pos, 120.0):
			list.append([e.pos.y, "tea", e])


# за столом: видно по пояс, ноги под скатертью
func draw_tea(e) -> void:
	if e.job.has("bite"):
		var b := int(e.t * 9.0 + e.cyc * 9.0) % 60
		var id: String = e.job["bite"]
		g.Pix.shadow(g.world, e.pos + Vector2(0, -3), 22.0, 0.5)
		if b < 50 and g.Meals.has(g, e.style, g.Meals.anim(id, 0)):
			g.Meals.person(g, g.world, e.style, e.face, id, b % 10, e.pos, INF, b / 60.0)
		else:
			g._spr_rig(e.style, e.face, "breathe", b % 16, e.pos)
		return
	var face := lerp_angle(e.face, (g.hero.pos - e.pos).angle(), e.gaze)
	if g.Meals.has(g, e.style, "dine"):
		var was: float = e.face
		e.face = face
		g.Meals.guest(g, g.world, e, g.Meals.dish_of(e), e.pos + Vector2(0, 17), e.pos.y + 2.0, int(e.t * 9.0 + e.cyc * 9.0))
		e.face = was
		return
	var f := int(e.t * 1.6 + e.cyc) % 14
	g._spr_rig_clip(e.style, face, "sip" if f < 8 else "breathe", f if f < 8 else int(e.t * 5.0) % 16, e.pos + Vector2(0, 17), e.pos.y + 2.0)


# пар, дым и мухи поверх предметов
func draw_air(c: CanvasItem) -> void:
	var wind: float = g.air.wind
	for s in steam:
		var at: Vector2 = s[0]
		if not g._in_view(at, 120.0):
			continue
		match s[1]:
			"plov":
				_cloud(c, at, 5, 44.0, 15.0, Color(0.97, 0.95, 0.92, 0.42), wind)
			"chai":
				_cloud(c, at, 3, 26.0, 8.0, Color(0.97, 0.97, 0.98, 0.42), wind)
			"smoke":
				_cloud(c, at, 7, 96.0, 24.0, Color(0.72, 0.68, 0.70, 0.40), wind)
			"fly":
				for k in 5:
					var a := t * (4.2 + k * 0.9) + k * 2.1
					var p := at + Vector2(cos(a) * (10 + k * 2), sin(a * 1.4) * 8 - 6)
					c.draw_rect(Rect2((p / 1.5).round() * 1.5, Vector2(3, 3)), Color(0.07, 0.06, 0.10, 0.95))
					c.draw_rect(Rect2((p / 1.5).round() * 1.5 + Vector2(-1.5, -1.5), Vector2(1.5, 1.5)), Color(0.8, 0.85, 0.95, 0.5))


	if g.lvl.season == 3:
		# на морозе видно дыхание
		for e in g.enemies + kids:
			if not e.dead and g._in_view(e.pos, 40.0):
				_breath(c, e.pos, e.face, e.t + e.pos.x * 0.0)
		if g.hero.hide == null:
			_breath(c, g.hero.pos, g.hero.face, t)


func _breath(c: CanvasItem, at: Vector2, face: float, clock: float) -> void:
	var ph := fmod(clock, 2.6)
	if ph > 1.0:
		return
	var d := Vector2.from_angle(face)
	var p := at + Vector2(d.x * (13 + 15 * ph), -58 + d.y * 6 - 8 * ph)
	var s := roundf((7.0 + 10.0 * ph) / 1.5) * 1.5
	c.draw_texture_rect(g.juice.puffs[clampi(int(ph * 5.0), 0, 4)], Rect2((p / 1.5).round() * 1.5 - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(0.95, 0.98, 1.0, 0.55 * (1.0 - ph)))


func _cloud(c: CanvasItem, at: Vector2, n: int, high: float, wide: float, col: Color, wind: float) -> void:
	if Pix.Props.has("puff"):
		preload("res://motes.gd").plume(c, at, n, high, wide, Color(col, col.a * 1.15), wind)
		return
	for k in n:
		var ph := fposmod(t * 0.42 + float(k) / n + at.x * 0.013, 1.0)
		var p := at + Vector2(sin(ph * 5.0 + k * 2.0) * wide * 0.35 + wind * ph * wide * 0.5, -high * ph)
		var s := roundf((wide * (0.7 + 0.9 * ph)) / 1.5) * 1.5
		c.draw_texture_rect(g.juice.puffs[clampi(int(ph * 5.0), 0, 4)], Rect2((p / 1.5).round() * 1.5 - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(col, col.a * sin(ph * PI)))


# полотно на верёвке: верх закреплён, низ гуляет
static func drape(c: CanvasItem, frame: int, at: Vector2, bend: float, mod := Color.WHITE) -> void:
	var tex := Pix.tex("drape", frame)
	var w := tex.get_width()
	var h := tex.get_height()
	var y := 0
	while y < h:
		var n := mini(3, h - y)
		var u := float(y) / h
		var dx := roundf(bend * u * u * 0.9 / 1.5) * 1.5 + roundf(sin(u * 5.0 + bend * 0.8) * u * 1.6 / 1.5) * 1.5
		c.draw_texture_rect_region(tex, Rect2(at.x + dx, at.y + y * 1.5, w * 1.5, n * 1.5), Rect2(0, y, w, n), mod)
		y += n
