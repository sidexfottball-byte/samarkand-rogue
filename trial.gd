extends RefCounted
# Проба оружия: подвал Ходжи Салима, на стойках вдоль стены лежит всё новое оружие. Подошёл — уже в руке, бей чучела.
# Зовут у чучела в логове (den.gd). Живёт внутри урока (school.gd, trial): вещи, часы и сохранение те же, что были до входа.
const Pix := preload("res://pix.gd")
const Frame := preload("res://frame.gd")
const TS := 48.0
const ARMS := ["zulfikar", "chakra", "throwing", "fire_pot", "blowpipe", "war_fan"]
const RACK := Vector2(18.6, 17.2)       # первая стойка, дальше через STEP
const STEP := 3.6
const DUMMIES := [Vector2(27.0, 20.8), Vector2(29.6, 23.2), Vector2(31.4, 20.6)]
const START := Vector2(19.5, 21.0)
const DOOR := Vector2(14.5, 20.5)
const HP := 16

static var pick := ""
static var karim = null
static var bow := 0.0
static var broken := {}                 # чучело -> через сколько встанет новое


static func build(g, sch) -> void:
	pick = ""
	broken = {}
	bow = 2.0
	g.traps = []
	g.parkour.clear()
	if sch.city.is_empty():
		sch.city = [g.Ropes.by, g.Tents.list]
	g.Ropes.by = {}
	g.Tents.list = []
	sch._gate(g, "shop", Vector2(41.6, 20.5), true)
	sch._gate(g, "cellar", DOOR, true)
	sch._open(g, "cellar")
	for i in ARMS.size():
		var at := spot(i)
		var id: String = ARMS[i]
		g._prop("armstand", at.x, at.y, [], false, "deco", {"draw": func(c, p): _stand(g, c, p["pos"], id)})
	for v in [Vector2(16.4, 24.6), Vector2(38.6, 24.6), Vector2(38.6, 15.2)]:
		g._prop("lampstand", v.x, v.y, [[Vector2(0, -4), 10.0]], true)
	for v in [Vector2(24.0, 24.8), Vector2(34.0, 24.8)]:
		g._prop("urn", v.x, v.y, g._circ(12))
	for i in DUMMIES.size():
		_dummy(g, sch, i)
	karim = g._enemy("guard", 34.0, 19.6, [Vector2(34.0, 18.0), Vector2(34.0, 23.0)], PI)
	karim.style = "citizen2"
	karim.nm = "Карим"
	karim.wid = "bow"
	karim.type = "archer"
	karim.robbed = true
	karim.hp = 999
	g.hero.pos = START * TS
	g.hero.face = 0.0
	g.title_t = 0.0
	take(g, ARMS[0])


static func spot(i: int) -> Vector2:
	return RACK + Vector2(i * STEP, 0)


static func _dummy(g, sch, i: int) -> void:
	var e = sch._straw(g, DUMMIES[i], PI * 0.5)
	e.hp = HP
	e.job["post"] = i


static func take(g, id: String) -> void:
	if pick == id:
		return
	var first := pick == ""
	pick = id
	var h = g.hero
	h.weapon = null
	h.charge = 0.0
	h.primed = false
	h.atk_t = 0.0
	h.atk_cd = 0.0
	h.fired = false
	g.Feats.drop(g)
	g.NewArms.clear()
	g.kits_own = ["sling", id]
	g.kit = id
	if not first:
		g._sfx("good", null, -6.0)
		g.fx.ring(h.pos + Vector2(0, -30), 8.0, 46.0, Color(g.Feats.LIST[id]["tint"]), 0.3, 5.0)


# true — вышел в дверь, пора домой
static func update(g, sch, dt: float) -> bool:
	var h = g.hero
	h.hp = h.max_hp
	g.wanted = false
	g.chase_time = 0.0
	for i in ARMS.size():
		if h.pos.distance_to(spot(i) * TS + Vector2(0, 26)) < 44.0:
			take(g, ARMS[i])
	for e in g.enemies:
		if e.straw and not e.dead:
			e.alert = 0.0
			e.state = "patrol"
			e.kb *= 0.25
			var post: Vector2 = DUMMIES[int(e.job["post"])] * TS
			e.pos = e.pos.lerp(post, minf(1.0, dt * 3.0))
		elif e.straw and not broken.has(e.job["post"]):
			sch._break(g, e)
			broken[e.job["post"]] = 1.4
	for i in broken.keys():
		broken[i] -= dt
		if broken[i] <= 0.0:
			broken.erase(i)
			g.enemies = g.enemies.filter(func(e): return not (e.straw and e.job["post"] == i))
			_dummy(g, sch, i)
	if karim != null:
		karim.hp = 999
		karim.alert = 0.0
		karim.windup = 0.0
		if karim.state == "chase" or karim.state == "search":
			karim.state = "patrol"
		# с веерами он стреляет: есть что отбивать
		bow -= dt
		if g.kit == "war_fan" and bow <= 0.0 and karim.stun <= 0.0 and h.pos.distance_to(karim.pos) > 90.0:
			bow = 2.0
			var from: Vector2 = karim.pos
			var dir: Vector2 = from.direction_to(h.pos)
			karim.face = dir.angle()
			g.projs.append({"pos": from + dir * 22.0 + Vector2(0, -20), "vel": dir * 380.0, "dmg": 1, "own": "enemy", "kind": "arrow", "life": 2.0})
			g.fx.twang(from + dir * 26.0 + Vector2(0, -20), dir.angle())
	return h.pos.x < (DOOR.x + 0.2) * TS


static func _stand(g, c: CanvasItem, at: Vector2, id: String) -> void:
	var on: bool = g.kit == id
	var tint := Color(g.Feats.LIST[id]["tint"])
	Pix.shadow(c, at + Vector2(0, 12), 34.0, 0.45)
	if on:
		c.draw_rect(Rect2(at + Vector2(-46, -12), Vector2(92, 32)), Color(tint, 0.35 + 0.15 * sin(g.time * 5.0)))
	c.draw_rect(Rect2(at + Vector2(-42, -8), Vector2(84, 24)), Color("20192c"))
	c.draw_rect(Rect2(at + Vector2(-39, -5), Vector2(78, 9)), Color("b07a48"))
	c.draw_rect(Rect2(at + Vector2(-39, -5), Vector2(78, 3)), Color("d8a468"))
	c.draw_rect(Rect2(at + Vector2(-39, 4), Vector2(78, 9)), Color("7a4c2a"))
	if on:
		return
	Pix.spr_center(c, String(g.WEAPONS[id]["spr"]), at + Vector2(0, -26 + roundf(sin(g.time * 3.0 + at.x) * 3.0)), 3)


static func draw_marks(g, c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	for i in ARMS.size():
		var at := spot(i) * TS
		if g.hero.pos.distance_to(at) < 150.0:
			var name: String = g.WEAPONS[ARMS[i]]["name"]
			c.draw_string_outline(f, at + Vector2(-90, 38), name, HORIZONTAL_ALIGNMENT_CENTER, 180, 16, 5, Color("20192c"))
			c.draw_string(f, at + Vector2(-90, 38), name, HORIZONTAL_ALIGNMENT_CENTER, 180, 16, Color("ffe9c0"))
	var d := DOOR * TS + Vector2(46 + sin(g.time * 5.0) * 5.0, 0)
	c.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -13), d + Vector2(0, 13), d + Vector2(-18, 0)]), Color("f4d03f"))
	c.draw_string_outline(f, d + Vector2(-20, -22), "Домой", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color("20192c"))
	c.draw_string(f, d + Vector2(-20, -22), "Домой", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffe9c0"))


static func draw_hud(g, sch, c: CanvasItem) -> void:
	if g.pause.open == "" and pick != "":
		var f := ThemeDB.fallback_font
		var s: Dictionary = g.Feats.LIST[pick]
		var rows := [["ЛКМ", g.Opt.say(String(g.KITS[pick]["desc"]))], ["ДЕРЖИ ЛКМ", g.Opt.say(String(s["name"]) + ". " + String(s["tip"]))]]
		var w := 0.0
		for q in rows:
			w = maxf(w, f.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x)
		var r := Rect2(640.0 - (w + 170.0) * 0.5, 12, w + 170.0, 84)
		Frame.panel(c, r)
		for i in 2:
			sch.keycap(c, f, r.position + Vector2(14, 7 + i * 37), rows[i][0], 0.0)
			c.draw_string(f, r.position + Vector2(150, 29 + i * 37), rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("fff0d4"))
	if sch.fade > 0.0:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.01, 0.04, minf(1.0, sch.fade * 1.4)))