extends RefCounted
# Стража с разным оружием (26.12). Кто чем бьёт, решает e.wid: по сети он уходит вместе со стражником.
# Замах всегда нарисован на полу той же формой, какой достанет удар. deal() раздаёт оружие в городе, mix() — в подземелье.
#   axe секирщик: долго заносит, рубит и отшвыривает    flail цепник: бьёт всё вокруг себя
#   twin двое клинков: сразу второй удар с подскоком      whip погонщик: достаёт издали и тянет к себе
#   throwing метатель: три ножа врозь    crossbow арбалетчик: долго целит, болт быстрый    fire_pot поджигатель: пол горит
const Pix := preload("res://pix.gd")
const Sight := preload("res://sight.gd")
const TS := 48.0
const KIND := {
	"axe": {"how": "chop", "far": 116.0, "half": 0.55, "up": 0.85, "cd": 1.6, "pace": 0.88, "hp": 1},
	"flail": {"how": "spin", "far": 112.0, "half": PI, "up": 0.80, "cd": 1.7, "pace": 0.94, "hp": 1},
	"twin": {"how": "two", "far": 98.0, "half": 0.75, "up": 0.40, "cd": 1.15, "pace": 1.12, "hp": 0},
	"whip": {"how": "lash", "far": 205.0, "half": 0.15, "up": 0.66, "cd": 1.9, "pace": 0.94, "hp": 0},
	"throwing": {"how": "knives", "far": 400.0, "up": 0.60, "cd": 1.8, "hp": 0},
	"crossbow": {"how": "bolt", "far": 620.0, "up": 1.05, "cd": 2.4, "hp": 0},
	"fire_pot": {"how": "pot", "far": 400.0, "up": 0.80, "cd": 3.2, "hp": 0},
}
const SHOOT := ["throwing", "crossbow", "fire_pot"]
const RED := Color(1.0, 0.2, 0.2)


static func of(e) -> Dictionary:
	if not e.armed or not e.type in ["guard", "archer"] or e.boss != "":
		return {}
	return KIND.get(e.wid, {})


static func up(e, was: float) -> float:
	return float(of(e).get("up", was))


static func cd(e, was: float) -> float:
	return float(of(e).get("cd", was))


static func far(e, was: float) -> float:
	return float(of(e).get("far", was + 10.0)) - 10.0


static func pace(e) -> float:
	return float(of(e).get("pace", 1.0))


# сколько прочности у выпавшего: у своего оружия вора её нет
static func dur(g, wid: String) -> int:
	var top := int(g.WEAPONS[wid]["max"])
	return top if top > 0 else 20


# ---------- кому что досталось ----------

static func arm(e, wid: String) -> void:
	e.wid = wid
	e.type = "archer" if wid in SHOOT else "guard"
	e.hp += int(KIND[wid]["hp"])


# городская стража: у того же поста каждый раз то же оружие. Примерно половина остаётся с копьём и луком
static func deal(list: Array, home := "slums") -> void:
	for e in list:
		if e.gang or e.straw or e.boss != "" or e.style != "" or e.nm != "" or not e.job.is_empty() or not e.armed:
			continue
		var n: int = posmod(hash(Vector2i((e.pos / 24.0).round())), 60)
		if e.type == "guard" and e.wid == "spear" and n % 10 < 5:
			arm(e, ["axe", "flail", "twin", "whip", "twin"][n % 10])
		elif e.type == "archer" and e.wid == "bow" and n % 5 < 3:
			arm(e, ["throwing", "crossbow" if home == "slums" else "throwing", "throwing"][n % 5])


# подземелье: среди чудищ наёмники узурпатора, каждый со своим
static func mix(crowd: Array, floor_n: int) -> Array:
	var out := crowd.duplicate()
	for i in out.size():
		if out[i] == "thug" and randf() < 0.75 or not out[i] in ["calf", "golem", "dev", "marid"] and randf() < 0.13 + 0.01 * minf(floor_n, 9):
			out[i] = "arm_" + String(KIND.keys()[randi() % KIND.size()])
	return out


static func make(g, wid: String, at: Vector2, floor_n: int):
	var e = g._enemy("guard", at.x / TS, at.y / TS, [])
	e.hp = 3 + floor_n / 4
	arm(e, wid)
	e.gang = true                    # колокола внизу нет: подмогу не зовёт
	e.style = "bandit"
	e.state = "chase"
	e.alert = 1.0
	e.last_seen = g.hero.pos
	return e


# ---------- бой ----------

# арбалетчик ведёт прицел за вором и замирает перед самым выстрелом
static func aim(g, e) -> void:
	if of(e).get("how", "") == "bolt" and e.windup > 0.38:
		e.atk_dir = e.pos.direction_to(g.hero.pos)


# второй удар парными: сразу за первым
static func again(g, e, near: float) -> bool:
	if not e.job.get("again", false):
		return false
	e.job.erase("again")
	if of(e).get("how", "") != "two" or near > 170.0:
		return false
	e.windup = 0.22
	e.atk_dir = e.pos.direction_to(g.hero.pos)
	e.kb = e.atk_dir * 300.0
	e.job["twice"] = true
	return true


# true — удар отсюда
static func strike(g, e) -> bool:
	var k := of(e)
	if k.is_empty():
		return false
	var d: Vector2 = e.atk_dir
	var from: Vector2 = e.pos + d * 22.0 + Vector2(0, -20)
	var how: String = k["how"]
	if how == "pot" and (g.net.there or g.coop):
		how = "knives"                 # огонь на полу у друга не горит: вдвоём он кидает ножи
	match how:
		"knives":
			for n in [-1, 0, 1]:
				g.projs.append({"pos": from, "vel": d.rotated(n * 0.22) * 430.0, "dmg": 1, "own": "enemy", "kind": "knife", "life": 1.3})
			g.juice.dust(e.pos, 2)
		"bolt":
			g.projs.append({"pos": from, "vel": d * 820.0, "dmg": 1, "own": "enemy", "kind": "bolt", "life": 1.2, "lift": 0.0, "pierced": null})
			g.fx.twang(from + d * 6.0, d.angle())
			e.kb = -d * 120.0
		"pot":
			g.NewArms.lob_foe(g, e.pos, g.hero.pos)
		_:
			g.fx.jab(g, e, float(k["far"]))
			_reach(g, e, k)
	return true


static func hits(k: Dictionary, e, at: Vector2) -> bool:
	var to: Vector2 = at - e.pos
	if to.length() > float(k["far"]) + 10.0:
		return false
	if k["how"] == "lash":
		return to.dot(e.atk_dir) > 0.0 and absf(to.cross(e.atk_dir)) < 26.0
	return k["how"] == "spin" or absf(angle_difference(e.atk_dir.angle(), to.angle())) < float(k["half"]) or to.length() < 24.0


static func _reach(g, e, k: Dictionary) -> void:
	var h = g.hero
	if k["how"] == "chop":
		var at: Vector2 = e.pos + e.atk_dir * 74.0
		g.fx.mark(g, "crack", at, g.fx.ground(g, at), 8.0)
		g.fx.stones(at, 4, g.fx.ground(g, at), 0.6, Vector2.ZERO, 2.0)
		if g._in_view(at):
			g.shake = maxf(g.shake, 0.18)
	if k["how"] == "two" and not e.job.has("twice"):
		e.job["again"] = true
	e.job.erase("twice")
	if not hits(k, e, h.pos) or not g._los(e.pos, h.pos):
		return
	if g.net.swapped:
		g.net.men.reached(g, e)
		return
	var hp: int = h.hp
	g._struck(e)
	if h.hp >= hp or h.dead:
		return
	match k["how"]:
		"chop": h.kb = e.atk_dir * 620.0
		"spin": h.kb = e.pos.direction_to(h.pos) * 430.0
		"lash": h.kb = -e.atk_dir * 520.0      # захлестнул и дёрнул к себе


# мах: вызывается и у друга по сети
static func jab(g, e) -> bool:
	var k := of(e)
	if k.is_empty() or e.wid in SHOOT:
		return not k.is_empty()
	var d: Vector2 = e.atk_dir
	if not g._in_view(e.pos) or d.is_zero_approx():
		return true
	var s = g.fx.smear
	var way := 1.0 if cos(d.angle()) >= -0.01 else -1.0
	var r := float(k["far"])
	match k["how"]:
		"chop": s.chop(g, e, "foe_axe", r, d.angle(), 1.1)
		"spin":
			s.swing(g, e, "foe_flail", r, d.angle(), TAU * 0.94, way, 0.24)
			g.fx.ring_dust(e.pos, 9, 190.0, g.fx._dusty(g, e.pos))
		"two": s.swing(g, e, "foe_twin", r, d.angle(), 1.5, way if e.cut % 2 == 0 else -way)
		"lash": s.stab(g, e, "foe_whip", r, d.angle())
	e.cut += 1
	g.fx.puff(e.pos, d * 40.0, 0.4, g.fx._dusty(g, e.pos), false)
	return true


# ---------- рисунок ----------

static func anim(e, was: String) -> String:
	if of(e).is_empty():
		return was
	return "smooth_stab" if e.wid in ["whip", "crossbow"] else "smooth_slash"


# куда придётся удар: той же формой
static func _warn(g, c: CanvasItem, e, k: Dictionary) -> void:
	var u := clampf(1.0 - e.windup / float(k["up"]), 0.0, 1.0)
	var fill := Color(RED, 0.10 + 0.22 * u)
	var line := Color(1.0, 0.32, 0.26, 0.35 + 0.5 * u)
	var a: float = e.atk_dir.angle()
	var r := float(k["far"])
	match k["how"]:
		"chop", "two":
			var pts := PackedVector2Array([e.pos])
			for i in 13:
				pts.append(e.pos + Vector2.from_angle(a + lerpf(-1, 1, i / 12.0) * float(k["half"])) * r)
			c.draw_colored_polygon(pts, fill)
			pts.append(e.pos)
			c.draw_polyline(pts, line, 2.5)
		"spin":
			c.draw_circle(e.pos, r, fill)
			c.draw_arc(e.pos, r, 0.0, TAU, 40, line, 3.0)
			c.draw_arc(e.pos, r * u, 0.0, TAU, 32, Color(line, line.a * 0.6), 2.0)
		"lash":
			var side: Vector2 = e.atk_dir.orthogonal() * 20.0
			var end: Vector2 = e.pos + e.atk_dir * r
			c.draw_colored_polygon(PackedVector2Array([e.pos - side, end - side, end + side, e.pos + side]), fill)
			c.draw_polyline(PackedVector2Array([e.pos - side, end - side, end + side, e.pos + side]), line, 2.5)
		"knives":
			for n in [-1, 0, 1]:
				var d: Vector2 = e.atk_dir.rotated(n * 0.22)
				c.draw_line(e.pos + d * 24.0, e.pos + d * Sight.reach(g.lvl, e.pos, d, r), Color(line, line.a * 0.6), 2.0 + 2.0 * u)
		"bolt":
			var far_: float = Sight.reach(g.lvl, e.pos, e.atk_dir, r)
			var set_: bool = e.windup <= 0.38      # прицел замер: пора уходить
			c.draw_line(e.pos + e.atk_dir * 24.0, e.pos + e.atk_dir * far_, Color(1.0, 0.85, 0.4, 0.9) if set_ else Color(line, 0.4), 5.0 if set_ else 2.0)
		"pot":
			c.draw_circle(e.pos + Vector2(0, -88), 7.0 + 3.0 * sin(g.time * 24.0), Color(1.0, 0.6, 0.2, 0.7))


# true — нарисовано
static func draw(g, e, hand: Vector2, skin: Color) -> bool:
	var k := of(e)
	if k.is_empty():
		return false
	var c: CanvasItem = g.world
	var busy: bool = e.windup > 0.0 or e.swing > 0.0
	if e.windup > 0.0:
		_warn(g, c, e, k)
	var face: float = e.atk_dir.angle() if busy else e.face
	var sx := 1.0 if cos(face) >= -0.01 else -1.0
	var hx: float = -sx if e.wid == "twin" and int(e.cut) % 2 == (0 if e.swing > 0.0 else 1) else sx
	var u: float = 1.0 - e.swing / 0.3
	var a: float = g._side_ang(face, 0.75)
	if e.windup > 0.0:
		a = face - 2.0 * hx
	elif e.swing > 0.0:
		a = face + (-2.0 + 2.8 * u) * hx
	match e.wid:
		"twin":
			var left := Vector2(2.0 * e.pos.x - hand.x, hand.y - 2.0)
			var b: float = PI - a if not busy else face - angle_difference(face, a) * 0.8
			Pix.held(c, "twin", left, b, skin)
			Pix.held(c, "twin", hand, a, skin)
		"flail":
			var turn: float = g.time * 17.0 if e.windup > 0.0 else a
			var stick := -PI * 0.5 + 0.3 * sx if e.windup > 0.0 else a
			Pix.held(c, "flail", hand, stick, skin)
			var top := hand + Vector2.from_angle(stick) * 27.0
			var ball := top + (Vector2(cos(turn) * 26.0, sin(turn) * 12.0) if e.windup > 0.0 else (Vector2.from_angle(a) * 24.0 if e.swing > 0.0 else Vector2(sin(e.t * 5.0) * 4.0, 14.0)))
			g.Feats.Art.chain(c, top, ball, 3.0)
			Pix.piece(c, "flail_bar", ball, (ball - top).angle())
		"whip":
			if e.swing > 0.0:
				a = face
			Pix.held(c, "whip", hand, a, skin)
			if e.swing > 0.0:
				var end: Vector2 = e.pos + e.atk_dir * float(k["far"]) * sin(minf(1.0, u * 1.4) * PI * 0.5) + Vector2(0, -20)
				var tip: Vector2 = hand + Vector2.from_angle(a) * 14.0
				g.Feats.Art.rope(c, g.Feats.Art.curve(func(q): return tip.lerp(end, q) + Vector2(0, sin(q * TAU) * 14.0 * (1.0 - u)), tip.distance_to(end)), 4.5, 1.5, [Color("20192c"), Color("a8683a"), Color("7a4326"), Color("f0c088")])
		"crossbow":
			var ang: float = face if busy or e.state == "chase" else g._side_ang(face, 0.5)
			g._crossbow(hand, ang, 0.0 if e.swing > 0.0 else 1.0, e.swing <= 0.0)
		"fire_pot":
			if e.swing <= 0.0:
				Pix.held(c, "fire_pot", hand, -PI * 0.5 - 0.4 * sx if e.windup > 0.0 else g._side_ang(face, -1.2), skin)
		"throwing":
			if e.swing <= 0.0:
				Pix.held(c, "throwing", hand, a, skin)
		_:
			Pix.held(c, String(e.wid), hand, a, skin)
	return true