extends RefCounted
# Дворец, второе задание: ночью через пустой зал в покои Зулмат-бека (сценка вокруг: stage.gd, "lamps"; двор: дворец эмира).
#   у светильника стража видит далеко, в темноте только вблизи. Держи E — светильник гаснет, и его сторож идёт зажигать
#   третий стоит в самых дверях: сам не уйдёт, пока рядом не погаснет его свет. Бегом топаешь: вблизи услышат
# Проверка: tools/lamps_test.gd
const TS := 48.0
const D := 1.5
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const AREA := [Rect2(18.5, 5.0, 27.2, 9.6), Rect2(45.0, 8.4, 2.4, 1.3)]
const START := Vector2(19.3, 9.2)
const HALF := Vector2(34.4, 14.3)
const GOAL := Vector2(46.5, 9.0)
const PILLARS := [Vector2(21.5, 7.83), Vector2(26.5, 7.83), Vector2(37.5, 7.83), Vector2(42.5, 7.83), Vector2(21.5, 12.5), Vector2(26.5, 12.5), Vector2(37.5, 12.5), Vector2(42.5, 12.5)]
const TABLES := {"feast1": Vector2(28.7, 10.25), "feast2": Vector2(35.3, 10.25)}
const LAMPS := [Vector2(23.4, 10.2), Vector2(29.0, 5.4), Vector2(30.2, 13.2), Vector2(35.0, 5.4), Vector2(39.4, 13.6), Vector2(41.2, 9.9)]
const OWNER := ["n1", "n1", "n2", "n2", "n3", "n3"]
const LIGHT := 2.7                       # плитки: где светло
const ROUNDS := {"n1": [Vector2(24.6, 6.4), Vector2(24.8, 13.9), Vector2(20.0, 13.9), Vector2(20.0, 6.4)], "n2": [Vector2(32.0, 13.6), Vector2(32.0, 8.1)], "n3": [Vector2(45.3, 9.0)]}
const LOOK := {"n1": 0.0, "n2": 0.0, "n3": PI}
const FAR := 6.0                         # видят на свету и в темноте
const NEAR := 1.9
const WIDE := 0.44
const STEP := 62.0
const HURRY := 96.0
const SNUFF := 0.55
const HEAR := 120.0

const CODE := "shader_type canvas_item;
uniform vec3 spot[10];
uniform float power[10];
uniform float dark = 0.7;
void fragment() {
	vec2 p = floor(UV * vec2(1280.0, 720.0) / 4.0) * 4.0;
	float lit = 0.0;
	for (int k = 0; k < 10; k++) {
		vec2 v = (p - spot[k].xy) * vec2(1.0, 1.18);
		lit = max(lit, power[k] * (1.0 - smoothstep(spot[k].z * 0.55, spot[k].z, length(v))));
	}
	float grain = mod(p.x / 4.0 + p.y / 4.0, 2.0) * 0.06;
	lit = floor(clamp(lit + grain, 0.0, 1.0) * 7.0) / 7.0;
	COLOR = mix(vec4(0.03, 0.045, 0.16, dark), vec4(1.0, 0.55, 0.18, 0.10), lit);
}"

static var q := {}
static var demo := {}      # для съёмки и проверки: {hold}
static var shade: ColorRect = null


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func ready(on: Dictionary) -> void:      # светильники горят с начала сценки
	q = {"off": on["off"], "t": 0.0, "burn": [], "glow": [], "tries": 0, "moved": 0.0, "done": 0.0, "half": false, "play": false, "notice": 0.0, "lost": 0.0, "hold": 0.0, "at": -1, "men": {}, "who": ""}
	for l in LAMPS:
		q["burn"].append(true)
		q["glow"].append(1.0)


static func begin(_g, on: Dictionary) -> void:
	ready(on)
	q["play"] = true
	_reset(on)


static func _reset(on: Dictionary) -> void:
	var men: Dictionary = on["men"]
	for n in LAMPS.size():
		q["burn"][n] = true
	q["notice"] = 0.0
	q["lost"] = 0.0
	q["hold"] = 0.0
	q["free"] = false
	q["men"] = {}
	for k in ROUNDS:
		q["men"][k] = {"i": 0, "rest": 0.5, "go": -1, "st": "round", "t": 0.0}
		Kit.put(men[k], _at(ROUNDS[k][0]), LOOK[k], "breathe", 5.0)
	Kit.put(men["hero"], _at(HALF if q["half"] else START), 0.0, "breathe", 5.0)
	on["at"] = _eye(men["hero"]["pos"])
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}
	on["free"] = true


static func _eye(p: Vector2) -> Vector2:
	return _at(Vector2(clampf(p.x / TS - q["off"].x, 27.4, 38.2), 9.5))


static func walls() -> Array:
	return PILLARS.map(func(v): return Rect2(v.x - 0.34, v.y - 0.55, 0.68, 0.6))


static func hard() -> Array:
	var out := [[32.0, 6.1, 34.0]]
	for v in PILLARS:
		out.append([v.x, v.y, 20.0])
	for v in LAMPS:
		out.append([v.x, v.y, 8.0])
	for k in TABLES:
		for x in [-1.35, -0.7, 0.0, 0.7, 1.35]:
			out.append([TABLES[k].x + x, TABLES[k].y - 0.2, 12.0])
	return out


static func bright(p: Vector2) -> bool:
	for n in LAMPS.size():
		if q["burn"][n] and p.distance_to(_at(LAMPS[n])) < LIGHT * TS:
			return true
	return false


static func near(p: Vector2) -> int:
	for n in LAMPS.size():
		if q["burn"][n] and p.distance_to(_at(LAMPS[n])) < 64.0:
			return n
	return -1


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	var men: Dictionary = on["men"]
	var h: Dictionary = men["hero"]
	if q["done"] > 0.0:
		q["done"] += dt
		return q["done"] > 0.5
	if q["lost"] > 0.0:
		q["lost"] += dt
		if q["lost"] > 1.9:
			q["tries"] += 1
			_reset(on)
			on["dip"] = 0.5
		return false
	on["at"] = (on["at"] as Vector2).lerp(_eye(h["pos"]), 1.0 - exp(-dt * 3.0))
	_hero(g, h, dt)
	for k in ROUNDS:
		_guard(g, k, men[k], dt)
	_watch(g, men, dt)
	var v: Vector2 = h["pos"] / TS - q["off"]
	if v.x > 33.4:
		q["half"] = true
	if v.x > GOAL.x - 0.5 and q["lost"] <= 0.0:
		q["done"] = 0.001
		h["walk"] = false
		Kit.act(h, "crouch", 5.0)
		g._sfx("good", null, 0.0)
	return false


static func _hero(g, h: Dictionary, dt: float) -> void:
	var press: bool = demo.get("hold", false) or demo.is_empty() and g.Opt.down("interact")
	if not q["free"]:      # E, которой листали разговор, лампу не гасит
		q["free"] = not press
		press = false
	var n := near(h["pos"])
	if press and n >= 0:
		q["hold"] += dt
		q["at"] = n
		h["walk"] = false
		h["anim"] = "steal"
		h["fps"] = 9.0
		h["face"] = rotate_toward(h["face"], (_at(LAMPS[n]) - h["pos"]).angle(), 12.0 * dt)
		if q["hold"] >= SNUFF:
			q["hold"] = 0.0
			q["free"] = false
			q["burn"][n] = false
			Kit.act(h, "breathe", 5.0)
			g._sfx("rustle", h["pos"], 2.0)
			var s: Dictionary = q["men"][OWNER[n]]
			if s["st"] != "light" and s["st"] != "go":
				s["st"] = "huh"
				s["t"] = 0.0
				s["go"] = n
		return
	q["hold"] = 0.0
	if Kit.walk(g, h, g.inp["move"], g.inp["sneak"], dt, q["off"], AREA, hard()):
		q["moved"] += dt


# дорога стражника: столы и трон обходит по проходу
static func _way(from: Vector2, to: Vector2) -> Vector2:
	var a: Vector2 = from / TS - q["off"]
	var b := to
	for r: Rect2 in [Rect2(26.6, 9.5, 4.2, 1.2), Rect2(33.2, 9.5, 4.2, 1.2), Rect2(31.0, 5.2, 2.0, 1.7)]:
		for n in range(1, 24):
			if r.has_point(a.lerp(b, n / 24.0)):
				var side := r.position.x - 0.5 if absf(a.x - r.position.x) + absf(b.x - r.position.x) < absf(a.x - r.end.x) + absf(b.x - r.end.x) else r.end.x + 0.5
				if r.size.x < 3.0:
					return Vector2(clampf(a.x, 31.0, 33.0), 7.4) if a.y < 7.3 and absf(a.x - 32.0) > 1.4 else Vector2(b.x, 7.5)
				if absf(a.x - side) > 0.25:
					return Vector2(side, a.y)
				return Vector2(side, b.y)
	return b


static func _guard(g, k: String, m: Dictionary, dt: float) -> void:
	var s: Dictionary = q["men"][k]
	s["t"] += dt
	match s["st"]:
		"huh":      # заметил, что стало темно
			m["walk"] = false
			m["anim"] = "breathe"
			m["fps"] = 5.0
			m["face"] = rotate_toward(m["face"], (_at(LAMPS[s["go"]]) - m["pos"]).angle(), 5.0 * dt)
			if s["t"] > 1.1:
				s["st"] = "go"
		"go":
			var l: Vector2 = LAMPS[s["go"]]
			if _walk(m, l + Vector2(0.0, 0.75) if l.y < 7.0 else l + Vector2(0.75 * signf(m["pos"].x - _at(l).x + 0.01), 0.0), HURRY, dt):
				s["st"] = "light"
				s["t"] = 0.0
		"light":
			m["walk"] = false
			m["anim"] = "steal"
			m["fps"] = 7.0
			m["face"] = rotate_toward(m["face"], (_at(LAMPS[s["go"]]) - m["pos"]).angle(), 8.0 * dt)
			if s["t"] > 1.5:
				q["burn"][s["go"]] = true
				g._sfx("rune", m["pos"], -10.0)
				s["st"] = "round"
				s["rest"] = 0.4
				for n in LAMPS.size():      # погас ещё один — сразу к нему
					if OWNER[n] == k and not q["burn"][n]:
						s["st"] = "huh"
						s["t"] = 0.4
						s["go"] = n
		"round":
			if s["rest"] > 0.0:
				s["rest"] -= dt
				m["walk"] = false
				m["anim"] = "breathe"
				m["fps"] = 5.0
				if ROUNDS[k].size() == 1:
					m["face"] = rotate_toward(m["face"], LOOK[k] + 0.35 * sin(q["t"] * 0.8), 5.0 * dt)
			elif _walk(m, ROUNDS[k][s["i"]], STEP, dt):
				s["i"] = (s["i"] + 1) % ROUNDS[k].size()
				s["rest"] = 0.7


static func _walk(m: Dictionary, to: Vector2, speed: float, dt: float) -> bool:
	var goal := _way(m["pos"], to)
	var v: Vector2 = _at(goal) - m["pos"]
	var step := speed * dt
	m["walk"] = true
	m["anim"] = "stride"
	m["face"] = rotate_toward(m["face"], v.angle(), 7.0 * dt)
	m["gait"] = fposmod(m["gait"] + step / 5.0, 12.0)
	if v.length() <= step:
		m["pos"] = _at(goal)
		return goal.distance_to(to) < 0.01
	m["pos"] += v.normalized() * step
	return false


static func how(p: Vector2) -> Array:
	return [FAR if bright(p) else NEAR, WIDE]


static func _watch(g, men: Dictionary, dt: float) -> void:
	var h: Dictionary = men["hero"]
	var worst := 0.0
	var ears := 0.0
	for k in ROUNDS:
		var m: Dictionary = men[k]
		var see := Kit.seen(g, m["pos"], m["face"], how(h["pos"]), h["pos"], walls(), q["off"])
		if see > worst:
			worst = see
			q["who"] = k
		if h["walk"] and not g.inp["sneak"] and m["pos"].distance_to(h["pos"]) < HEAR:
			ears = 0.7
			q["who"] = k if worst <= 0.0 else q["who"]
			m["face"] = rotate_toward(m["face"], (h["pos"] - m["pos"]).angle(), 3.0 * dt)
	var add := maxf(worst * 1.7, ears)
	q["notice"] = clampf(q["notice"] + (add if add > 0.0 else -0.5) * dt, 0.0, 1.0)
	if q["notice"] >= 1.0:
		q["lost"] = 0.001
		h["walk"] = false
		Kit.act(h, "alert", 10.0, true)
		for k in ROUNDS:
			men[k]["walk"] = false
			men[k]["turn"] = (h["pos"] - men[k]["pos"]).angle()
			Kit.act(men[k], "alert", 10.0, true)
		g._sfx("shout", null, 0.0)


# ---------- рисунок ----------

static func _dot(c: CanvasItem, p: Vector2, x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2((p + Vector2(x, y) * D).snapped(Vector2(D, D)), Vector2(w, h) * D), col)


static func draw_low(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	var h: Vector2 = on["men"]["hero"]["pos"]
	for k in ROUNDS:
		var m: Dictionary = on["men"][k]
		Kit.cone(g, c, m["pos"], m["face"], how(h), q["notice"] if q["who"] == k else 0.0, walls(), q["off"])


static func draw_thing(g, k: String, p: Vector2) -> void:
	var c: CanvasItem = g.world
	var t: float = g.Stage.on["t"]
	if k.begins_with("feast"):
		_table(c, p)
		return
	var n := int(k.substr(4))
	var lit: bool = q.is_empty() or q["burn"][n]
	Pix.shadow(c, p + Vector2(0, -2), 16.0, 0.5)
	_dot(c, p, -8, -4, 16, 5, Color("1c1220"))
	_dot(c, p, -7, -3, 14, 3, Color("b8862e"))
	_dot(c, p, -2, -34, 4, 31, Color("1c1220"))
	_dot(c, p, -1, -34, 2, 31, Color("e0a83c"))
	_dot(c, p, -3, -20, 6, 3, Color("ffd87a"))
	for x in [-9, 0, 9]:      # три рожка
		var y := -36 if x != 0 else -40
		_dot(c, p, x - 4, y, 8, 5, Color("1c1220"))
		_dot(c, p, x - 3, y + 1, 6, 3, Color("e0a83c"))
		if x != 0: _dot(c, p, mini(x, 0) - 1, -33, 10, 2, Color("8a5a1c"))
		if lit:
			var tall := 7 + int(2.0 * sin(t * 9.0 + x))
			_dot(c, p, x - 2, y - tall, 4, tall, Color("ff9a2c"))
			_dot(c, p, x - 1, y - tall + 2, 2, tall - 2, Color("fff0a8"))
		else:
			_dot(c, p, x - 1, y - 3, 2, 3, Color("4a4250"))


static func _table(c: CanvasItem, p: Vector2) -> void:      # после пира: скатерть и чайники, еду унесли
	Pix.shadow(c, p + Vector2(0, -2), 84.0, 0.4)
	_dot(c, p, -58, -21, 116, 21, Color("241320"))
	_dot(c, p, -57, -20, 114, 9, Color("f4e8cc"))
	for x in range(-56, 56, 6): _dot(c, p, x, -13, 3, 1, Color("c0504a"))
	_dot(c, p, -57, -11, 114, 10, Color("8f2436"))
	for x in range(-54, 54, 9): _dot(c, p, x, -9, 1, 6, Color("6a1828"))
	_dot(c, p, -57, -2, 114, 1, Color("e0a83c"))
	for x in [-40, 4, 36]:
		_dot(c, p, x, -24, 8, 8, Color("1f4a86"))
		_dot(c, p, x + 1, -23, 6, 6, Color("3f7fc0"))
		_dot(c, p, x + 3, -26, 3, 2, Color("f0c868"))
		_dot(c, p, x + 11, -19, 4, 3, Color("eef2ec"))


static func draw_top(_g, _on: Dictionary, _c: CanvasItem) -> void:
	pass


# темнота: поверх мира, но под окнами. Дырки в ней — светильники, фонари стражи и чуть-чуть сам вор
static func gloom(g, on: Dictionary) -> void:
	if shade == null or not is_instance_valid(shade):
		shade = ColorRect.new()
		shade.size = Vector2(1280, 720)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.z_index = 57      # мир и его верх под темнотой, окна над ней
		var sh := Shader.new()
		sh.code = CODE
		var m := ShaderMaterial.new()
		m.shader = sh
		shade.material = m
		g.add_child.call_deferred(shade)
	shade.visible = true
	var spots: Array[Vector3] = []
	var power: Array[float] = []
	var put := func(p: Vector2, r: float, u: float):
		var v: Vector2 = (p - g.cam_view) * g.zoom
		spots.append(Vector3(v.x, v.y, r * TS * g.zoom))
		power.append(u)
	for n in LAMPS.size():
		var to := 1.0 if q["burn"][n] else 0.0
		q["glow"][n] = move_toward(q["glow"][n], to, 0.09)
		put.call(_at(LAMPS[n]) + Vector2(0, -8), LIGHT * 1.12 + 0.05 * sin(on["t"] * 7.0 + n), q["glow"][n])
	for k in ROUNDS:
		var m: Dictionary = on["men"][k]
		put.call(m["pos"] + Vector2.from_angle(m["face"]) * 18.0 + Vector2(0, -14), 1.55, 0.0 if m.has("gone") else 0.62)
	put.call(on["men"]["hero"]["pos"] + Vector2(0, -26), 1.15, 0.0 if on["men"]["hero"].has("gone") else 0.5)
	while spots.size() < 10:
		spots.append(Vector3.ZERO)
		power.append(0.0)
	shade.material.set_shader_parameter("spot", spots)
	shade.material.set_shader_parameter("power", power)
	shade.material.set_shader_parameter("dark", 0.72)


static func off() -> void:
	if shade != null and is_instance_valid(shade):
		shade.visible = false


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	var h: Vector2 = on["men"]["hero"]["pos"]
	var t: float = q["t"]
	c.draw_set_transform(-g.cam_view * g.zoom, 0.0, Vector2(g.zoom, g.zoom))      # поверх темноты
	if q["lost"] <= 0.0:
		Kit.arrow(c, _at(Vector2(46.2, 8.0)), t)
		for k in ROUNDS:
			var s: Dictionary = q["men"][k]
			var top: Vector2 = on["men"][k]["pos"] + Vector2(0, -92)
			if s["st"] in ["huh", "go"]:
				Kit.say(g, c, top, "Опять погас…", "ffe6a8", 14)
			if q["who"] == k and q["notice"] > 0.03:
				Kit.eye(g, c, top + Vector2(0, -6), q["notice"])
		if q["hold"] > 0.0:
			Kit.bar(c, h + Vector2(0, -92), q["hold"] / SNUFF)
	else:
		Kit.say(g, c, on["men"][q["who"]]["pos"] + Vector2(0, -92), "Вор во дворце!", "ffb09a", 18)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Kit.goal(c, "Проберись в покои Зулмат-бека", t, 640.0)
	if q["lost"] > 0.0:
		Kit.dark(c, q["lost"])
	elif near(h) >= 0:
		Kit.tip(c, g.Opt.say("E  держи: погасить светильник"))
	elif bright(h):
		Kit.tip(c, "Тут светло: видно издалека")
	elif t > 1.0:
		Kit.tip(c, "В темноте тебя видно только вблизи")
