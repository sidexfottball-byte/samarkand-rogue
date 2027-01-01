extends RefCounted
# Бросок копья: полный замах найзы или обычного копья. Летит по прямой, пробивает всех в ряд, втыкается в стену, в землю
# или в последнего, до кого долетело, и торчит, пока не поднимешь (E). Без копья в руках вор дерётся кулаками.
# Копьё одно: оно либо в руке, либо летит, либо торчит. Ушёл из места — забрал с собой, потерять нельзя.
const Jinn := preload("res://jinn.gd")
const FAR := 640.0
const SPEED := 900.0
const WIDE := 30.0
const LIFT := 34.0          # на какой высоте летит
const FIST := {"id": "fist", "dur": 999, "max": 999, "src": "fist"}
const IDS := ["spear", "my_spear"]

static var out := {}        # id, own, item, pos, dir, left, dmg, hits, stuck: "" летит | wall | ground | foe, e, t, prop, lift


static func restore() -> void:
	out = {}


static func on() -> bool:
	return not out.is_empty()


static func bare(h) -> bool:
	return h.weapon != null and h.weapon["id"] == "fist"


# копьё брошено: у своего вора или у друга, когда рисуется он
static func gone(g) -> bool:
	return on() if not g.net.swapped else not g.net.life.spear.is_empty()


# вор копит бросок или бросает: своя поза
static func pose(g) -> bool:
	var h = g.hero
	if g.net.swapped:
		return g.net.life.swing and h.atk_t > 0.0 or g.Feats.charging(g) and g.Feats.id(g) in IDS
	return (h.feat in IDS or on() and out["swing"]) and h.atk_t > 0.0 or g.Feats.charging(g) and g.Feats.id(g) in IDS


# ---------- бросок ----------

static func cast(g, w: String, dmg: int) -> void:
	var h = g.hero
	if on():
		return
	var own: bool = not g._stolen_active()
	var dir: Vector2 = g._shot_dir()      # как у стрелы: летит туда, куда смотрит прицел
	if dir.is_zero_approx():
		dir = Vector2.from_angle(h.face)
	var item = null
	if not own:
		item = h.weapon
		if not g.runes.mine(g, item["id"]) and not g.Mettle.forged(item):
			item["dur"] = maxi(1, int(item["dur"]) - 1)
	var arms: Dictionary = g.Oils.load_shot(g, h.runes.duplicate())
	out = {"id": w, "mat": "" if own else g.Svoe.mat(g, item["id"], item), "runes": arms, "own": own, "item": item, "pos": h.pos + dir * 16.0, "dir": dir, "left": FAR, "dmg": dmg, "hits": [], "stuck": "", "e": null, "t": 0.0, "prop": null, "lift": LIFT, "swing": true}
	h.feat = ""
	h.weapon = FIST.duplicate()
	h.holster = false
	g._sfx("sw_spear", null, 1.0, 0.05)
	g._sfx("throw", null, 0.0)
	g.juice.bump(dir, 8.0)
	g.juice.dust(h.pos, 4, -dir, 1.0, g._dust_col(h.pos))
	g.shake = maxf(g.shake, 0.18)
	out["fly"] = {"pos": out["pos"], "vel": dir * SPEED, "dir": dir}
	out["puff"] = 0.16
	tail(g, h, out)


# наш след: сперва сам выпад, потом хвост за летящим древком. o — своё копьё или копьё друга (net_life.gd)
static func tail(g, h, o: Dictionary) -> void:
	var kind: String = o["id"]
	g.fx.smear.stab(g, h, kind, 150.0, o["dir"].angle(), 0.24, LIFT)
	g.fx.smear.trail(g, o["fly"], kind, 230.0, o["dir"], 0.30, LIFT)
	g.fx.lens(h.pos + Vector2(0, -LIFT) + o["dir"] * 60.0, o["dir"].angle(), 150.0, 14.0, Color(g.Feats.LIST[kind]["tint"]), 0.2, 260.0)


# в полёте: след не отстаёт до самой стены
static func sparks(g, o: Dictionary, dt: float) -> void:
	o["puff"] -= dt
	if o["puff"] <= 0.0:
		o["puff"] = 0.11
		g.fx.smear.trail(g, o["fly"], o["id"], 200.0, o["dir"], 0.24, LIFT)
		g.fx.embers(o["pos"] + Vector2(0, -LIFT), 2, Color(g.Feats.LIST[o["id"]]["tint"]), 30.0, 0.35, 10.0, -o["dir"] * 60.0)


static func tick(g, dt: float) -> void:
	var h = g.hero
	if not on():
		if bare(h):
			h.weapon = null
		return
	# сменилось место: копьё снова в руке
	if out["prop"] != null and not is_same(_find(g), out["prop"]) or out.has("home") and not is_same(out["home"], g.lvl):
		back(g)
		return
	out["home"] = g.lvl
	var spent: bool = out["own"] and g.kit == "my_spear"      # улетел сам комплект: брать нечего, кроме кулаков
	if bare(h) and (h.holster or h.blade_on != "") and not spent:
		h.weapon = null      # выбрал другое оружие: пустые руки не перебивают выбор (02.01: пращу было не взять)
	if h.weapon == null and spent or bare(h):
		h.weapon = FIST.duplicate()
		h.holster = false
	out["t"] += dt
	if h.atk_t <= 0.0:
		out["swing"] = false
	if out["stuck"] == "":
		_fly(g, dt)
	elif out["stuck"] == "foe":
		var e = out["e"]
		if e == null or e.dead or not e in g.enemies:
			_drop(g, "ground")
		else:
			out["pos"] = e.pos
			out["prop"]["pos"] = e.pos + Vector2(0, 1)


static func _find(g):
	for p in g.props:
		if is_same(p, out["prop"]):
			return p
	return null


static func _fly(g, dt: float) -> void:
	var go: float = minf(SPEED * dt, out["left"])
	var dir: Vector2 = out["dir"]
	while go > 0.0:
		var s := minf(10.0, go)
		go -= s
		out["left"] -= s
		var next: Vector2 = out["pos"] + dir * s
		var cell: Vector2i = g.lvl.tile_of(next)
		if not g.lvl.is_floor(cell.x, cell.y) or g._in_pillar(next):
			_stick(g, "wall")
			return
		out["pos"] = next
		for p in g.props:
			if g._fragile(p) and p["pos"].distance_to(next) < 22.0:
				g._smash(p, dir)
		for e in g.enemies:
			if e.dead or g._is_civ(e) or e in out["hits"] or not _meets(g, e, next) or Jinn.misty(g, e) or g.night.on and g.night.spares(g, e, 100.0):
				continue
			out["hits"].append(e)
			if g.runes.by(g, out["runes"], func(): return _hit(g, e)):
				return
	out["fly"]["pos"] = out["pos"]
	sparks(g, out, dt)
	if out["left"] <= 0.0:
		_stick(g, "ground")


# древко на высоте LIFT: годится любая часть тела, от ног до шапки, и сам след на земле
static func _meets(g, e, at: Vector2) -> bool:
	if e.pos.distance_to(at) < WIDE:
		return true
	var up := at + Vector2(0, -LIFT)
	return not g.gorge.on and Geometry2D.get_closest_point_to_segment(up, e.pos + Vector2(0, -60), e.pos + Vector2(0, -8)).distance_to(up) < 19.0


# true — дальше не летит
static func _hit(g, e) -> bool:
	var dir: Vector2 = out["dir"]
	var h = g.hero
	if g._shield_blocks(e, dir):          # щит держит удар, но сам раскрыт
		e.brk_t = 5.0
		e.kb = dir * 320.0
		e.stagger_t = 0.3
		if e.state != "chase":
			g._set_chase(e)
		g._clash(e.pos + Vector2(0, -40) - dir * 18.0, dir.angle())
		g._float("Щит пробит!", e.pos + Vector2(-44, -104), Color("ffd08a"))
		_stick(g, "ground")
		return true
	var was: String = h.feat
	h.feat = out["id"]
	g.Feats.land(g, e, out["dmg"], dir, {"push": 340.0})
	h.feat = was
	g._sfx("hit_pierce", e.pos, 0.0)
	g._impact(0.04)
	g.shake = maxf(g.shake, 0.16)
	# за ним никого: остаётся в нём
	for o in g.enemies:
		if o == e or o.dead or g._is_civ(o) or o in out["hits"]:
			continue
		var to: Vector2 = o.pos - e.pos
		if to.dot(dir) > 0.0 and to.dot(dir) < out["left"] and absf(to.cross(dir)) < WIDE and g.lvl.los(e.pos, o.pos):
			return false
	if e.dead or e.job.get("bossy", false) or e.job.has("brain") and e.type != "guard":
		if e.dead:
			out["pos"] = e.pos + dir * 14.0
		_stick(g, "ground")
		return true
	out["e"] = e
	_stick(g, "foe")
	return true


static func _stick(g, where: String) -> void:
	out["stuck"] = where
	out["t"] = 0.0
	out["fly"]["pos"] = out["pos"]
	if where == "wall":
		out["lift"] = 40.0 if out["dir"].y > -0.5 else 30.0
	thud(g, out)
	if where != "foe":
		g._noise(out["pos"], 4.0 if where == "wall" else 3.0, true)
	g.shake = maxf(g.shake, 0.14)
	_prop(g)


# щепки, пыль и стук
static func thud(g, o: Dictionary) -> void:
	var at: Vector2 = o["pos"]
	var dir: Vector2 = o["dir"]
	match o["stuck"]:
		"wall":
			g._sfx("plank", at, 1.0)
			g._sfx("thud", at, -2.0)
			g.fx.embers(at + dir * 12.0 + Vector2(0, -LIFT), 8, Color("ffd9a0"), 120.0, 0.4, 60.0, -dir * 80.0)
			g.fx.stones(at + dir * 6.0, 4, Color("b98a5c"), 1.0, -dir * 0.6, 2.0)
		"ground":
			g._sfx("stick", at, 0.0)
			g.juice.dust(at, 6, dir, 1.1, g._dust_col(at))


# воткнулось в человека, а он упал: лежит рядом
static func _drop(g, where: String) -> void:
	var e = out["e"]
	out["e"] = null
	out["stuck"] = where
	out["t"] = 0.0
	if e != null:
		out["pos"] = g._slide(e.pos, out["dir"] * 16.0, 8.0)
	out["prop"]["pos"] = out["pos"]


static func _prop(g) -> void:
	var p: Dictionary = g._prop("javelin", 0.0, 0.0, [], false, "use", {"label": "Поднять: " + title(g), "use": func(gg, _p): take(gg), "time": 0.0})
	p["pos"] = out["pos"] + Vector2(0, 1)
	p["draw"] = func(c, _q): draw_stuck(g, c)
	out["prop"] = p


# ---------- снова в руке ----------

static func take(g) -> void:
	if not on():
		return
	var h = g.hero
	if not bare(h) and h.weapon != null and not out["own"]:
		if not g.pause.store_weapon(g, h.weapon):
			g._say("Руки заняты, а сумка полна.", 2.5)
			return
		h.weapon = null
	var name := title(g)
	_home(g)
	h.atk_cd = maxf(h.atk_cd, 0.15)
	g._sfx("rustle", null, 0.0)
	g._float(name + " в руке", h.pos + Vector2(-54, -96), Color("ffe6b8"))
	g.fx.ring(h.pos + Vector2(0, -34), 8.0, 34.0, Color("ffe6b8"), 0.2, 4.0)


# место сменилось или вор ушёл домой: забрал с собой
static func back(g) -> void:
	if not on():
		if bare(g.hero):
			g.hero.weapon = null
		return
	_home(g)


static func _home(g) -> void:
	var h = g.hero
	if out["prop"] != null:
		out["prop"]["taken"] = true
		out["prop"]["gone"] = true
	if bare(h):
		h.weapon = null
	if out["item"] != null:
		if h.weapon == null:
			h.weapon = out["item"]
			h.holster = false
		elif not g.pause.store_weapon(g, out["item"]):
			var spare: Dictionary = out["item"].duplicate(true)
			spare["k"] = "weapon"
			h.inv.append(spare)
	out = {}


# ---------- вид ----------

# в руке: древко над плечом, остриё в цель; отпустил — руки пусты. true — нарисовано
static func draw_hand(g, prog: float, hand: Vector2) -> bool:
	if not pose(g):
		return false
	var h = g.hero
	if prog >= 0.5 or gone(g):
		g.Pix.fist(g.world, hand, Color("e6a16c"))
		return true
	var dir := Vector2.from_angle(h.face)
	var back_k := smoothstep(0.0, 0.2, prog) if h.atk_t <= 0.0 else 1.0      # отпустил: остриё уже смотрит в цель
	var tilt := lerpf(0.0, -0.10 * (1.0 if dir.x >= 0.0 else -1.0), back_k) if absf(dir.x) > 0.3 else 0.0
	g.Pix.held(g.world, "spear", hand, lerp_angle(g._side_ang(h.face, -1.2), h.face + tilt, back_k), Color("e6a16c"), 24.0)
	return true


# брошенное своё или добытое: деревянное так и зовётся деревянным
static func title(g) -> String:
	return g.Svoe.name_of(g, out["id"] if out["item"] == null else out["item"]["id"], out["item"])


static func draw_fly(g, c: CanvasItem) -> void:
	if on() and out["stuck"] == "":
		flying(g, c, out)


static func flying(g, c: CanvasItem, o: Dictionary) -> void:
	g.Pix.shadow(c, o["pos"], 20.0, 0.35)
	g.Pix.mat = o.get("mat", "")
	g.Pix.piece(c, "spear", o["pos"] + Vector2(0, -LIFT) - o["dir"] * 16.0, o["dir"].angle() + sin(o["t"] * 60.0) * 0.02)
	g.Pix.mat = ""


# торчит и дрожит: чем дальше, тем тише
static func draw_stuck(g, c: CanvasItem) -> void:
	if not on() or out["stuck"] == "":
		return
	g.Pix.mat = out.get("mat", "")
	stuck(g, c, out["stuck"], out["pos"], out["dir"], out["t"], out["lift"])
	g.Pix.mat = ""


static func stuck(g, c: CanvasItem, where: String, at: Vector2, dir: Vector2, t: float, lift: float) -> void:
	var shake := sin(t * 58.0) * 0.20 * exp(-t * 5.5)
	var side := 1.0 if dir.x >= 0.0 else -1.0
	match where:
		"wall":
			var a := dir.angle() + 0.06 * side + shake
			g.Pix.shadow(c, at - dir * 24.0, 16.0, 0.3)
			g.Pix.piece(c, "spear", at + Vector2(0, -lift) - Vector2.from_angle(a) * 34.0, a)
			c.draw_rect(Rect2(at + Vector2(0, -lift) + dir * 13.0 - Vector2(3, 3), Vector2(6, 6)), Color(0.08, 0.05, 0.08, 0.7))
		"ground":
			# остриё в земле, древко назад и вверх
			var a := PI / 2.0 - side * (0.62 if absf(dir.x) > 0.35 else 0.18) + shake
			g.Pix.shadow(c, at, 13.0, 0.45)
			g.Pix.piece(c, "spear", at - Vector2.from_angle(a) * 38.0, a)
			for k in 4:
				c.draw_rect(Rect2((at + Vector2(-7.5 + k * 4.5, -1.5 - (k % 2) * 1.5)).round(), Vector2(3, 3)), Color(0.36, 0.24, 0.16, 0.9))
		"foe":
			# вошло сверху вниз: древко торчит к тому, кто бросил
			var a := dir.angle() + (0.42 * side if absf(dir.x) > 0.35 else 0.0) + shake
			g.Pix.piece(c, "spear", at + Vector2(0, -40) - Vector2.from_angle(a) * 24.0, a)
