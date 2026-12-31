extends RefCounted
# Верхом: на любого осла, коня или верблюда, что идёт за вором. E — сесть, E или Пробел — слезть.
# Быстрее бега, но топот слышен дальше, а драться и воровать с седла нельзя: ЛКМ и ПКМ сперва ссаживают.
# В дом, в подземелье и в лаз вьючный зверь не лезет, а в лаз с ловушками — никто: ждут у входа (out).
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
# pace — быстрее бега во сколько раз; up — на сколько вор выше земли; seat — где сидит, назад от середины
const KINDS := {
	"donkey": {"pace": 1.4, "up": 17.0, "seat": 7.0, "leg": 37.0},
	"horse": {"pace": 1.95, "up": 23.0, "seat": 8.0, "leg": 44.0},
	"camel": {"pace": 1.6, "up": 36.0, "seat": 2.0, "leg": 55.0},
}
const REACH := 78.0
const RUN := 215.0
const LOUD := 5.0              # топот слышно за столько клеток

static var off_t := -9.0       # когда слез: той же кнопкой сразу обратно не садится
static var told := false


static func pace(g, kind: String) -> float:
	return float(KINDS[kind]["pace"]) * (1.0 + 0.1 * g._up("rider"))


static func on(h) -> bool:
	return h.ride != null and h.ride.get("how", "") == "steed"


static func mounted(g, a: Dictionary) -> bool:
	return on(g.hero) and is_same(g.hero.ride["a"], a)


# ждёт у входа: не бежит, не рисуется, под ногами не путается
static func out(g, a: Dictionary) -> bool:
	if g.mode != "play":
		return false
	return g.Vaults.on(g) or KINDS.has(a["kind"]) and (g.houses.on or g.lvl.key == "deep")


static func near(g) -> Dictionary:
	var h = g.hero
	if h.ride != null or h.dead or h.carry != null or g.hero_drag != null or h.rope != null or h.roll_t > 0.0 or g.time - off_t < 0.3 and g.time >= off_t:
		return {}
	var best := {}
	var bd := REACH
	for a in h.pets:
		if KINDS.has(a["kind"]) and not out(g, a) and h.pos.distance_to(a["pos"]) < bd:
			bd = h.pos.distance_to(a["pos"])
			best = a
	if best.is_empty():
		return {}
	return {"type": "use", "label": "Сесть верхом: " + String((g.Herd.KIND if best.has("herd") else g.ANIMALS)[best["kind"]]["name"]).to_lower(), "obj": {"use": func(gm, _q): mount(gm, best), "pos": best["pos"]}}


static func mount(g, a: Dictionary) -> void:
	var h = g.hero
	g._leave_everything()
	h.ride = {"how": "steed", "a": a, "t": 0.0, "hp": h.hp, "step": 0.0, "from": h.pos}
	h.kb = Vector2.ZERO
	h.face = 0.0 if cos(h.face) >= 0.0 else PI
	h.pos = a["pos"] if not g._walled(h.pos, a["pos"], g.HERO_R) and g._prop_pen(a["pos"], g.HERO_R) <= 0.0 else h.pos
	a["pos"] = h.pos
	g._sfx("rustle", null, -2.0)
	if not told:
		told = true
		g._say("E или Пробел: слезть.", 3.0)


static func dismount(g) -> void:
	var h = g.hero
	var a: Dictionary = h.ride["a"]
	h.ride = null
	off_t = g.time
	a["walk"] = false
	for d: Vector2 in [Vector2(0, 30), Vector2(-40, 8), Vector2(40, 8), Vector2(0, -30)]:
		var p: Vector2 = h.pos + d
		if not g._blocked(p, g.HERO_R) and g._prop_pen(p, g.HERO_R) <= 0.0 and not g.parkour.at(p):
			h.pos = p
			break
	g._sfx("step_soft", null, 0.0)


# каждый кадр в седле. Зовёт tricks.ride
static func ride(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	var a: Dictionary = r["a"]
	r["t"] += dt
	h.sneaking = false
	h.crowd = false
	h.moving = false
	# ударили, зверя увели или захотел слезть
	var hit: bool = h.hp < r["hp"]
	r["hp"] = h.hp
	if hit or not a in h.pets or r["t"] > 0.25 and (g.inp["interact"] or g.inp["roll"] or g.inp.get("left_click", false) or g.inp.get("throw", false)):
		g.inp["interact"] = false
		g.inp["roll"] = false
		dismount(g)
		_rest(g, dt)
		return
	var mv: Vector2 = g.inp["move"]
	var was: Vector2 = h.pos
	if mv.length() > 0.1 and r["t"] > 0.15:
		var v: Vector2 = mv.normalized() * RUN * pace(g, a["kind"]) * g.runes.speed(g)
		# по кускам: на такой скорости тонкую стену иначе проскочишь
		var n := maxi(1, ceili(v.length() * dt / 8.0))
		for k in n:
			h.pos = g._slide(h.pos, v * dt / n, g.HERO_R)
		h.face = v.angle()
		a["dir"] = mv.normalized()
		a["face"] = 1 if mv.x > 0.0 else (-1 if mv.x < 0.0 else int(a.get("face", 1)))
	h.step_dir = h.pos - was
	h.moving = not h.step_dir.is_zero_approx()
	a["pos"] = h.pos
	a["walk"] = h.moving
	if h.moving:
		r["step"] += h.step_dir.length()
		if r["step"] > 62.0:
			r["step"] = 0.0
			g.ears.hero_step(g)
			g._noise(h.pos, LOUD * g._quiet_k(), true)
			g.juice.dust(h.pos + Vector2(0, -2), 2, -mv.normalized(), 0.8, g._dust_col(h.pos))
	_rest(g, dt)


# остальное живёт как при ходьбе: ловушки под копытами, другие звери, Карим
static func _rest(g, dt: float) -> void:
	g._update_traps()
	g._update_pets(dt)
	g._update_friend(dt)
	g._update_p2(dt)


# ---------- рисунок ----------

static func draw_hero(g) -> bool:
	var h = g.hero
	if h.dead or not on(h):
		return false
	var a: Dictionary = h.ride["a"]
	var q: Dictionary = KINDS[a["kind"]]
	var c: CanvasItem = g.world
	var look: Vector2 = a.get("dir", Vector2(a.get("face", 1), 0.0))
	var walk: bool = a.get("walk", false)
	var side: Array = Pix.Thief.facing(look)
	var left := -1.0 if side[1] else 1.0
	var fast: float = 13.0 if a["kind"] != "horse" else 17.0
	var f := int(g.time * (fast if walk else 5.0))
	var bob := roundf(absf(sin(g.time * fast * 0.8)) * 3.0) if walk else 0.0
	var at: Vector2 = h.pos
	var k := smoothstep(0.0, 0.18, h.ride["t"])
	var back: float = {"right": 1.0, "se": 0.7, "ne": 0.7}.get(side[0], 0.0)
	var seat := at + Vector2(-left * float(q["seat"]) * back, -float(q["up"]) * k - bob)
	var style: String = g._hero_style().trim_suffix("_torch")
	var mod := Color(1.6, 0.6, 0.6) if h.flash > 0.0 else Color.WHITE
	Pix.shadow(c, at + Vector2(0, -3), 34.0, 0.45)
	g.hero_look = [style, "breathe", int(h.t * 5.0) % 16, look.angle()]
	# вор за спиной зверя, ноги прячет бок; ближняя нога свисает поверх. Уезжает от нас — голова зверя за вором, круп перед ним
	var away: bool = side[0] in ["up", "ne"]
	if away:
		Mob.draw(c, a.get("pic", a["kind"]), "walk" if walk else "idle", f, at, look)
	g._spr_rig(style, look.angle(), "breathe", int(h.t * 5.0) % 16, seat, mod)
	if away and Mob.draw(c, a.get("pic", a["kind"]), "walk" if walk else "idle", f, at, look, Color.WHITE, true, 1.0, float(q["up"]) + 26.0):
		pass
	elif not Mob.draw(c, a.get("pic", a["kind"]), "walk" if walk else "idle", f, at, look):
		if a["kind"] == "camel":
			Pix.spr(c, "a_camel", at, 3, f % 2 if walk else 0, side[1])
		else:
			g.Strangers.ass(c, "walk" if walk else "idle", f, at, look)
	if back > 0.0:
		_leg(c, seat.x + left * 5.0, at.y - float(q["leg"]) - bob, left)
	return true


# штанина и сапог носком вперёд
static func _leg(c: CanvasItem, x: float, y: float, s: float) -> void:
	var o := Vector2(roundf(x), roundf(y))
	var box := func(p: Vector2, z: Vector2, col: Color): c.draw_rect(Rect2(o + Vector2(p.x if s > 0.0 else -p.x - z.x, p.y), z), col)
	box.call(Vector2(-6, 0), Vector2(12, 21), Color("20192c"))
	box.call(Vector2(-6, 12), Vector2(18, 12), Color("20192c"))
	box.call(Vector2(-3, 0), Vector2(6, 12), Color("4a3f5c"))
	box.call(Vector2(-3, 12), Vector2(6, 9), Color("7a4a2a"))
	box.call(Vector2(3, 15), Vector2(6, 6), Color("7a4a2a"))
	box.call(Vector2(-3, 12), Vector2(6, 3), Color("a8743f"))
