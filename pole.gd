extends RefCounted
# Столб посреди провала. Держи правую кнопку у края — вор прыгнет, обхватит его и закружится.
# Отпустил (или Пробел) — летит в ту сторону, куда вытянуты ноги. Куда сядет, показывает круг на полу.
# На развилке верный островок помечен тем же узором, что вырезан на стене над столбом.
# Новый: буква O в ROOMS (vaults.gd).
const TS := 48.0
const Pix := preload("res://pix.gd")
const HAND := 58.0             # ладони над полом
const TALL := 138.0
const ROUND := 30.0            # от столба до живота
const SLOW := 3.4              # с такой скоростью закружился
const FAST := 5.0              # и до такой разгонится
const FLING := 205.0
const NEAR := 40.0
const REACH := 240.0

static var list: Array = []


static func add(g, at: Vector2) -> void:
	var b := {"at": at}
	list.append(b)
	var u: Vector2 = at / TS - g.build_off
	var p: Dictionary = g._prop("acro_pole", u.x, u.y, [], false, "deco")
	p["draw"] = func(c, _p): _draw(g, c, b)


static func tick(g) -> bool:
	var h = g.hero
	if list.is_empty() or not g.inp.get("wall", false) or h.ride != null or h.dead or h.hurt_t > 0.0:
		return false
	if h.roll_t > 0.0:
		if h.leap.has("grab") or not h.dodge in ["somersault", "walloff", "wallflip"] or not h.leap.has("to"):
			return false
		var now: float = g.Leaps.u(h)
		for b in list:
			if now > 0.45 and now < 0.84 and h.pos.distance_to(b["at"]) < 34.0:
				return caught(g, {"b": b, "dir": h.roll_dir})
		return false
	if h.atk_t > 0.0 or h.faint_t > 0.0 or h.carry != null or g.Leaps.Walls.on(h):
		return false
	var move: Vector2 = g.inp["move"]
	if move.length() < 0.1:
		if not g.inp.get("throw", false):
			return false
		move = Vector2.from_angle(h.face)
	var best = null
	for b in list:
		var v: Vector2 = b["at"] - h.pos
		if v.length() > NEAR and v.length() < REACH and v.normalized().dot(move.normalized()) > 0.8 and (best == null or v.length() < h.pos.distance_to(best["at"])):
			best = b
	if best == null:
		return false
	var dir: Vector2 = h.pos.direction_to(best["at"])
	if not range(1, 12).any(func(k): return g.parkour.at(h.pos + dir * k * 9.0)):
		return false
	g.Acro.leap_to(g, dir, best["at"] - dir * ROUND, "pole", {"b": best})
	return true


static func caught(g, w: Dictionary) -> bool:
	var h = g.hero
	if not g.inp.get("wall", false):
		return false
	var dir: Vector2 = w["dir"]
	var spin := 1.0 if dir.y <= 0.05 else -1.0      # снизу вверх огибает по часовой, сверху вниз — против
	g.Acro.hold(g, "pole", {"b": w["b"], "a": (-dir).angle(), "w": SLOW * spin, "good": false, "was": 0.0})
	_place(h)
	g._sfx("body", null, -6.0)
	g._sfx("sw_light", null, -8.0, 0.1)
	return true


static func eye(h) -> Vector2:
	return h.ride["b"]["at"]


static func _place(h) -> void:
	var r: Dictionary = h.ride
	h.pos = r["b"]["at"] + Vector2.from_angle(r["a"]) * ROUND
	h.face = r["a"] + PI


static func ride(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	r["w"] = move_toward(r["w"], FAST * signf(r["w"]), 1.4 * dt)
	r["a"] += r["w"] * dt
	r["was"] += absf(r["w"]) * dt
	if r["was"] > PI:      # свист на каждом полукруге
		r["was"] -= PI
		g._sfx("sw_light", null, -12.0, 0.15)
	_place(h)
	var l := landing(g)
	r["mark"] = l
	r["good"] = l["ok"] != "hole"
	if r["t"] > 0.12 and (g.inp["roll"] or not g.inp.get("wall", false)):
		g.inp["roll"] = false
		_let_go(g, l)


# {ok, at, dir}; чуть промахнулся по сторонам — прощаем
static func landing(g) -> Dictionary:
	var h = g.hero
	var r: Dictionary = h.ride
	var from: Vector2 = r["b"]["at"]
	for off in [0.0, 0.12, -0.12, 0.22, -0.22]:
		var dir := Vector2.from_angle(r["a"] + off)
		var to := from + dir * FLING
		for b in list:
			if b != r["b"] and to.distance_to(b["at"]) < 44.0:
				return {"ok": "pole", "at": b["at"], "b": b, "dir": from.direction_to(b["at"])}
		var l: Dictionary = g.Acro.settle(g, h.pos, dir, to)
		if l["ok"] != "hole" and l["at"].distance_to(from) > 90.0:
			l["dir"] = dir
			return l
	var way := Vector2.from_angle(r["a"])
	return {"ok": "hole", "at": from + way * FLING, "dir": way}


static func _let_go(g, l: Dictionary) -> void:
	var h = g.hero
	h.ride = null
	h.face = (l["dir"] as Vector2).angle()
	if l["ok"] != "hole":
		g.Acro.well("pole")
	if l["ok"] == "pole":
		g.Acro.leap_to(g, l["dir"], l["at"] - l["dir"] * ROUND, "pole", {"b": l["b"]})
		return
	g.Acro.throw_off(g, l["dir"], l["at"])


# ---------- рисунок ----------

# сторон восемь, между ними ещё по пять поворотов
static func pose(h) -> Array:
	var eighth := PI / 4.0
	var off := wrapf(h.face - roundf(h.face / eighth) * eighth, -PI, PI) / (PI / 20.0)
	var flip: bool = Pix.Thief.facing(Vector2.from_angle(h.face))[1]
	return ["spin", clampi(roundi(2.0 + (off if flip else -off)), 0, 4)]


static func draw_hero(g) -> void:
	var h = g.hero
	var p := pose(h)
	g.Acro.by_hand(g, p[0], p[1], h.face, h.ride["b"]["at"] + Vector2(cos(h.ride["a"]) * 5.0, -HAND + sin(h.ride["a"]) * 4.0))


static func _draw(g, c: CanvasItem, b: Dictionary) -> void:
	var p: Vector2 = (b["at"] as Vector2).round()
	var shake := roundf(sin(g.time * 40.0)) if g.Acro.on(g.hero) and g.hero.ride["what"] == "pole" and g.hero.ride["b"] == b else 0.0
	# низ уходит в темноту
	for k in 6:
		var dark := Color("6f4a2e").lerp(Color("040609"), (k + 1) / 6.0)
		c.draw_rect(Rect2(p + Vector2(-9, k * 9), Vector2(18, 9)), Color("20140f").lerp(Color("040609"), k / 6.0))
		c.draw_rect(Rect2(p + Vector2(-6, k * 9), Vector2(12, 9)), dark)
	var x := p.x + shake
	c.draw_rect(Rect2(x - 9, p.y - TALL, 18, TALL), Color("20140f"))
	c.draw_rect(Rect2(x - 6, p.y - TALL, 12, TALL), Color("8a5a34"))
	c.draw_rect(Rect2(x - 6, p.y - TALL, 3, TALL), Color("b57c48"))
	c.draw_rect(Rect2(x + 3, p.y - TALL, 3, TALL), Color("6f4a2e"))
	# резные пояса
	for y in [18.0, 96.0]:
		c.draw_rect(Rect2(x - 9, p.y - y - 12, 18, 12), Color("20140f"))
		c.draw_rect(Rect2(x - 7.5, p.y - y - 10.5, 15, 9), Color("e0b24a"))
		for k in 3:
			c.draw_rect(Rect2(x - 6 + k * 4.5, p.y - y - 9, 3, 3), Color("2f7f8a"))
			c.draw_rect(Rect2(x - 6 + k * 4.5, p.y - y - 4.5, 3, 1.5), Color("8a5a34"))
	# где руки: стёрто до блеска
	c.draw_rect(Rect2(x - 6, p.y - HAND - 9, 12, 18), Color("c99a62"))
	c.draw_rect(Rect2(x - 6, p.y - HAND - 9, 3, 18), Color("ecc890"))
	# навершие
	c.draw_rect(Rect2(x - 12, p.y - TALL - 6, 24, 9), Color("20140f"))
	c.draw_rect(Rect2(x - 9, p.y - TALL - 4.5, 18, 6), Color("b57c48"))


static func draw_high(g, c: CanvasItem) -> void:
	var h = g.hero
	if list.is_empty() or h.dead:
		return
	if g.Acro.on(h) and h.ride["what"] == "pole" and h.ride.has("mark"):
		var l: Dictionary = h.ride["mark"]
		g.Acro.mark(g, c, l["at"], l["ok"] != "hole")
		if not g.Acro.learned("pole"):
			var on_way: bool = l["ok"] != "hole" and l["at"].distance_to(g.parkour.safe) > 130.0      # назад к началу не зовём
			g.Acro.mouse(g, c, h.ride["b"]["at"] + Vector2(0, 74), "Отпусти!" if on_way else "держи и кружись", not on_way)
	elif not g.Acro.learned("pole") and h.ride == null and h.roll_t <= 0.0:
		for b in list:
			var v: Vector2 = b["at"] - h.pos
			if v.length() < 330.0 and v.length() > NEAR and v.x * cos(h.face) >= 0.0 and g.Acro.here(g, b["at"]):
				g.Acro.mouse(g, c, b["at"] + Vector2(0, 74), "держи: обхватишь столб")
				return
