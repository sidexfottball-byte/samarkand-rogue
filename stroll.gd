extends RefCounted
# Город ходит. Постовой не стоит столбом, а обходит свой угол; кто упёрся в стену или бочку, выбирает другую дорогу;
# знакомые жители прохаживаются у своего места. Дворец не трогаем: там посты нужны сюжету.
const TS := 48.0
const KEEP := ["palace", "koksaray"]
const STUCK := 1.2           # столько топчется на месте, прежде чем свернуть

static var held := {}        # кто застрял: id -> сколько секунд


# у постового одна точка или ни одной: придумать обход рядом. true — теперь есть куда идти
static func post(g, e) -> bool:
	if not g.live or g.town == null or e.boss != "" or e.straw or e.gang or e.type == "hound" or not e.job.is_empty() or e.t < e.stroll_t:
		return false
	e.stroll_t = e.t + 8.0
	if g.town.cells[g.town.cell_at(e.pos)]["id"] in KEEP:
		return false
	return beat(g, e)


static func beat(g, e) -> bool:
	var home: Vector2 = e.wps[0] if not e.wps.is_empty() else e.pos
	var shut := _shut(g, home)
	var way := [home]
	for k in 24:
		var q: Vector2 = home + Vector2.from_angle(randf() * TAU) * randf_range(3.0, 7.0) * TS
		var t: Vector2i = g.lvl.tile_of(q)
		if not g.lvl.is_floor(t.x, t.y) or g.lvl.astar.is_point_solid(t) or _shut(g, q) != shut:
			continue
		var steps: int = g.lvl.path(way[-1], g.lvl.center_of(t)).size()
		if steps < 3 or steps > 16:
			continue
		way.append(g.lvl.center_of(t))
		if way.size() == 3:
			break
	if way.size() < 2:
		return false
	e.wps = way
	e.wpi = 1
	return true


static func _shut(g, p: Vector2) -> bool:
	var t: Vector2i = g.lvl.tile_of(p)
	return g.town.closed.has(g.lvl.room_name_at(t.x, t.y))


# шагает, а с места не сходит: выбрать другую дорогу
static func check(g, e, dt: float) -> void:
	if not g.live or g.town == null:
		return
	var id: int = e.get_instance_id()
	var walks: bool = not e.dead and e.stun <= 0.0 and e.job.is_empty() and g.hero.trade == null \
		and (e.type == "citizen" and e.state == "walk" or not g._is_civ(e) and e.type != "hound" and e.state == "patrol" and e.wps.size() > 1)
	if not walks or e.step_dir.length() > 0.15 * dt * 60.0:
		held.erase(id)
		return
	held[id] = float(held.get(id, 0.0)) + dt
	if held[id] < STUCK:
		return
	held.erase(id)
	e.path_goal = Vector2i(-1, -1)
	if e.type == "citizen":
		e.shop = null
		e.state = "idle"
		e.cyc = 0.2
	else:
		e.wpi = (e.wpi + 1) % e.wps.size()


# житель прохаживается вокруг своего места, а с вором рядом останавливается
static func sway(g, e, base: Vector2) -> Vector2:
	if not g.live or e.pos.distance_to(base) > 170.0:
		return base
	if e.pos.distance_to(g.hero.pos) < 130.0:
		return e.pos
	var n := int(g.time / 7.0 + float(e.get_instance_id() % 97) * 0.37)
	var q: Vector2 = base + Vector2.from_angle(float(hash(n) % 628) * 0.01) * (40.0 + float(hash(n + 7) % 90))
	var t: Vector2i = g.lvl.tile_of(q)
	return q if g.lvl.is_floor(t.x, t.y) and not g.lvl.astar.is_point_solid(t) and g.lvl.los(base, q) else base


# Кого подвинули мимо общего цикла (караван, гильдия, праздник, ночные дела), тот тоже перебирает ногами, а не скользит.
# Рывок издалека (поставили на место), прыжок, удар и обморок шагами не считаем
static func feet(_g, dt: float) -> void:
	for e in _g.enemies:
		var extra: Vector2 = e.pos - e.was - e.paced if e.was.is_finite() else Vector2.ZERO
		e.was = e.pos
		e.paced = Vector2.ZERO
		var far := extra.length()
		if far < 8.0 * dt or far > 700.0 * dt + 2.0:
			continue
		if e.dead or e.stun > 0.0 or e.stagger_t > 0.0 or e.jump > 0.0 or e.job.has("rope"):
			continue
		e.moving = true
		e.step_dir = extra
		e.gait = fposmod(e.gait + far / (6.0 if e.state in ["chase", "grab", "flee"] else 5.0), 12.0)
