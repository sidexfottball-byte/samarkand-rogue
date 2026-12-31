extends RefCounted
# Общие ловушки и хитрости мест: огненные решётки, гнилые доски, грабли, ямы, угли, шар, путь по верхам.
# Ловушка — это предмет с полем haz. Опасное всегда видно заранее и без слов.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")


# корзина угля: в городе железо не валяется (31.12), а уголь горну нужен
static var _lump: ImageTexture


static func lumps(c, at: Vector2) -> void:
	if _lump == null:
		_lump = ImageTexture.create_from_image(preload("res://ore.gd").icon("coal"))
	c.draw_texture_rect(_lump, Rect2(at + Vector2(-26, -40), Vector2(52, 52)), false)


static func coal(g, x: float, y: float) -> void:
	var it := Places._use(g, "coal_heap", x, y, [], "Взять уголь", func(gm, p):
		if not gm.Pouch.give(gm, "mat:coal"):
			gm._float("Больше не унести", p["pos"] + Vector2(-60, -60), Color("ffb07a"))
			return
		p["taken"] = true
		p["kind"] = "deco"
		p["gone"] = true
		gm._sfx("brick", null, 0.0)
		gm._float("+1 уголь", p["pos"] + Vector2(-40, -60), Color("cfe0f0")))
	it["draw"] = func(c, p):
		if not p.get("gone", false):
			Pix.shadow(c, p["pos"] + Vector2(0, 4), 20.0, 0.4)
			lumps(c, p["pos"])


# связка железа, только в подземелье: пойдёт в домашнюю кузницу
static func iron(g, x: float, y: float) -> void:
	Places._use(g, "ingots", x, y, [], "Взять железо", func(gm, p):
		p["taken"] = true
		p["kind"] = "deco"
		p["gone"] = true
		gm.smithy.bag += 1
		gm._sfx("brick", null, 0.0)
		gm._float("+1 железо", p["pos"] + Vector2(-40, -60), Color("cfe0f0")))


# ---------- путь по верхам: вор сам бежит или скользит по точкам ----------

# pts — мировые точки, how: rope (скользит по канату) или roof (бежит по крышам)
static func start_ride(g, pts: Array, speed: float, how: String) -> void:
	g._leave_everything()
	g.hero.ride = {"pts": pts, "i": 0, "speed": speed, "how": how, "t": 0.0}
	g._sfx("rope" if how == "rope" else "step_dirt", null, 0.0)


static func ride(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	if r["how"] == "hook":
		g.Grapple.ride(g, dt)
		return
	if r["how"] == "roof":
		g.Rooftops.ride(g, dt)
		return
	if r["how"] == "hush":
		g.Hush.ride(g, dt)
		return
	if r["how"] == "steed":
		g.Steed.ride(g, dt)
		return
	if r["how"] == "pet":
		g.Petting.tick(g, dt)
		return
	if r["how"] == "bed":
		g.Garden.work(g, dt)
		return
	if r["how"] == "chop":
		g.Orchard.work(g, dt)
		return
	if r["how"] == "fish":
		g.Fishing.tick(g, dt)
		return
	if r["how"] == "mine":
		g.Under.ride(g, dt)
		return
	if r["how"] == "hang":
		g.Vaults.hang(g, dt)
		return
	if r["how"] in ["skin", "shelf"]:
		g.Hides.ride(g, dt)
		return
	if r["how"] == "line":
		g.Lines.walk(g, dt)
		return
	if r["how"] == "acro":
		g.Acro.ride(g, dt)
		return
	if r["how"] == "rope_walk":
		g.Ropes.walk(g, dt)
		return
	r["t"] += dt
	h.moving = false
	h.sneaking = false
	h.crowd = false
	var to: Vector2 = r["pts"][r["i"]]
	var was: Vector2 = h.pos
	h.pos = h.pos.move_toward(to, float(r["speed"]) * dt)
	h.step_dir = h.pos - was
	if not h.step_dir.is_zero_approx():
		h.face = h.step_dir.angle()
	h.gait = fposmod(h.gait + h.step_dir.length() / 5.0, 12.0)
	if h.pos.distance_to(to) < 1.0:
		r["i"] += 1
		if r["i"] >= r["pts"].size():
			h.ride = null
			h.kb = Vector2.ZERO
			g.juice.dust(h.pos, 6, Vector2.ZERO, 1.0)
			g._noise(h.pos, 1.5, true)
			g._sfx("step_dirt", null, 5.0)


# канат между двумя столбами: по нему скользят туда, а если two — и обратно
static func rope(g, a: Vector2, b: Vector2, label: String, two := true) -> void:
	var from: Vector2 = (a + g.build_off) * TS
	var to: Vector2 = (b + g.build_off) * TS
	var go := func(gm, p): start_ride(gm, [p["end"]], 330.0, "rope")
	var pa := Places._use(g, "post", a.x, a.y, [], label, go)
	pa["end"] = to + Vector2(0, 16)
	if two:
		var pb := Places._use(g, "post", b.x, b.y, [], label, go)
		pb["end"] = from + Vector2(0, 16)
	else:
		g._prop("post", b.x, b.y, [], false, "deco")
	# сам канат из кусков: каждый виден отдельно, пока концы за экраном
	var n := maxi(1, int(a.distance_to(b) / 3.0))
	for k in n:
		var t0 := float(k) / n
		var t1 := float(k + 1) / n
		var m := a.lerp(b, (t0 + t1) * 0.5)
		var q: Dictionary = g._prop("rope_part", m.x, m.y, [], false, "deco")
		var ends := [_sag(from, to, t0), _sag(from, to, t1)]
		q["draw"] = func(c, _p):
			c.draw_line(ends[0], ends[1], Color("2a1c18"), 7.0)
			c.draw_line(ends[0], ends[1], Color("d8c08a"), 3.0)


static func _sag(a: Vector2, b: Vector2, t: float) -> Vector2:
	return a.lerp(b, t) + Vector2(0, -78.0 + 26.0 * sin(t * PI))


# ---------- ловушки ----------

# верёвка с черепками поперёк прохода
static func wire(g, a: Vector2, b: Vector2) -> Dictionary:
	var m := (a + b) * 0.5
	return _haz(g, "wire", m.x, m.y, {"type": "wire", "a": (a + g.build_off) * TS, "b": (b + g.build_off) * TS, "t": 0.0})

# огненная решётка в полу: тлеет, потом бьёт пламя. every — весь круг, shift — сдвиг, чтобы шла волна
static func fire(g, x: float, y: float, shift: float, every := 2.6) -> Dictionary:
	return _haz(g, "vent", x, y, {"type": "fire", "shift": shift, "every": every})


# гнилая доска: шагнул не крадучись — треснула, замешкался — упал в to
static func plank(g, x: float, y: float, to: Vector2) -> Dictionary:
	return _haz(g, "bad_plank", x, y, {"type": "plank", "to": (to + g.build_off) * TS, "t": -1.0, "down": false})


static func rake(g, x: float, y: float) -> Dictionary:
	return _haz(g, "rake", x, y, {"type": "rake", "t": 0.0})


# просевшая земля: наступил — провалился в to
static func pit(g, x: float, y: float, to: Vector2) -> Dictionary:
	return _haz(g, "pit", x, y, {"type": "pit", "to": (to + g.build_off) * TS, "down": false})


static func coals(g, x: float, y: float) -> Dictionary:
	return _haz(g, "coals", x, y, {"type": "coals", "t": 0.0})


# каменный шар катается по жёлобу туда и обратно
static func ball(g, a: Vector2, b: Vector2, every: float) -> Dictionary:
	var p := _haz(g, "ball", a.x, a.y, {"type": "ball", "a": (a + g.build_off) * TS, "b": (b + g.build_off) * TS, "every": every})
	return p


static func _haz(g, name: String, x: float, y: float, d: Dictionary) -> Dictionary:
	var p: Dictionary = g._prop(name, x, y, [], false, "deco", {"haz": d})
	p["draw"] = func(c, q): _draw(g, c, q)
	if d["type"] == "fire":
		p["glow"] = func(): return [p["pos"] + Vector2(0, -20), 210.0, 0.8, Color(1.0, 0.62, 0.28)] if fire_state(g, d) == 2 else []
	elif d["type"] == "coals":
		p["glow"] = func(): return [p["pos"], 120.0, 0.6, Color(1.0, 0.5, 0.25)]
	return p


# 0 — холодная, 1 — тлеет, 2 — горит
static func fire_state(g, d: Dictionary) -> int:
	var t := fposmod(g.time + float(d["shift"]), float(d["every"]))
	return 2 if t > float(d["every"]) - 0.8 else (1 if t > float(d["every"]) - 1.5 else 0)


static func update(g, dt: float) -> void:
	var h = g.hero
	var on: bool = not h.dead and h.ride == null and h.hide == null
	for p in g.props:
		if not p.has("haz"):
			continue
		var d: Dictionary = p["haz"]
		var off: Vector2 = h.pos - p["pos"]
		var near: float = Vector2(off.x, off.y * 1.25).length()
		match d["type"]:
			"fire":
				if on and near < 34.0 and fire_state(g, d) == 2 and h.roll_t <= 0.0 and h.inv_t <= 0.0:
					g._hurt_hero(1, p["pos"])
					h.inv_t = maxf(h.inv_t, 0.9)
					g._float("Горячо!", h.pos + Vector2(-36, -100), Color("ff9a5a"))
			"coals":
				d["t"] = maxf(0.0, float(d["t"]) - dt)
				if on and near < 36.0 and h.roll_t <= 0.0 and d["t"] <= 0.0 and h.inv_t <= 0.0:
					d["t"] = 1.0
					g._hurt_hero(1, p["pos"])
					g._float("Ай, угли!", h.pos + Vector2(-40, -100), Color("ff9a5a"))
			"plank":
				if d["down"]:
					if on and near < 26.0 and h.roll_t <= 0.0:
						_fall(g, d["to"], 1)
					continue
				if d["t"] >= 0.0:
					d["t"] += dt
					if d["t"] > 0.55:
						d["down"] = true
						g._sfx("crate", p["pos"])
						g._fx_burst(p["pos"], 10, Color("a5703f"), 140.0, 0.5)
						if on and near < 36.0:
							_fall(g, d["to"], 1)
				elif on and near < 30.0 and h.moving and not h.sneaking:
					d["t"] = 0.0
					g._sfx("plank", p["pos"])
					g._float("Хрусь!", p["pos"] + Vector2(-26, -70), Color("ffd08a"))
			"pit":
				if on and near < 28.0 and h.roll_t <= 0.0:
					if not d["down"]:
						d["down"] = true
						g._sfx("plank", p["pos"])
						g._fx_burst(p["pos"], 12, Color("8a6a4a"), 120.0, 0.6)
					_fall(g, d["to"], 0)
			"rake":
				d["t"] = maxf(0.0, float(d["t"]) - dt)
				if on and near < 26.0 and h.moving and not h.sneaking and h.roll_t <= 0.0 and d["t"] <= 0.0:
					d["t"] = 2.5
					h.numb_t = 1.4
					h.hurt_t = 0.3
					g.shake = 0.3
					g._sfx("hit_blunt", p["pos"])
					g._noise(p["pos"], 6.0, true)
					g._float("БАЦ!", h.pos + Vector2(-20, -110), Color("ffe08a"))
			"wire":
				d["t"] = maxf(0.0, float(d["t"]) - dt)
				var foot: Vector2 = Geometry2D.get_closest_point_to_segment(h.pos, d["a"], d["b"])
				if on and foot.distance_to(h.pos) < 15.0 and h.moving and not h.sneaking and h.roll_t <= 0.0 and d["t"] <= 0.0:
					d["t"] = 2.0
					g._sfx("smash", p["pos"])
					g._noise(p["pos"], 9.0, true)
					g._float("Дзынь!", p["pos"] + Vector2(-26, -60), Color("ffe08a"))
			"ball":
				d["clock"] = float(d.get("clock", g.time)) + dt
				var k := 0.5 - 0.5 * cos(float(d["clock"]) * TAU / float(d["every"]))
				var was: Vector2 = p["pos"]
				p["pos"] = d["a"].lerp(d["b"], k)
				d["roll"] = float(d.get("roll", 0.0)) + p["pos"].x - was.x + p["pos"].y - was.y
				if on and h.pos.distance_to(p["pos"] + Vector2(0, -8)) < 40.0 and h.inv_t <= 0.0 and h.roll_t <= 0.0:
					g._hurt_hero(1, p["pos"])
					h.inv_t = maxf(h.inv_t, 1.0)
					h.kb = (h.pos - p["pos"]).normalized() * 420.0
					g._sfx("hit_blunt", p["pos"])


static func _fall(g, to: Vector2, dmg: int) -> void:
	g._leave_everything()
	g.hero.pos = to
	g.hero.kb = Vector2.ZERO
	g.cam_f = to - Vector2(640, 380)
	g.blink = 1.0
	g.shake = 0.4
	g.juice.dust(to, 10, Vector2.ZERO, 1.4)
	g._sfx("body", null, 0.0)
	g._noise(to, 3.0, true)
	if dmg > 0:
		g._hurt_hero(dmg, to + Vector2(0, 40))


static func _draw(g, c: CanvasItem, p: Dictionary) -> void:
	var d: Dictionary = p["haz"]
	var at: Vector2 = p["pos"]
	match d["type"]:
		"fire":
			var st := fire_state(g, d)
			Pix.spr(c, "vent", at + Vector2(0, 18), 3, mini(st, 1))
			if st == 1:
				c.draw_circle(at, 26.0, Color(1.0, 0.5, 0.15, 0.16 + 0.10 * sin(g.time * 22.0)))
			elif st == 2:
				c.draw_circle(at + Vector2(0, -16), 46.0, Color(1.0, 0.55, 0.15, 0.22))
				for k: int in [-1, 1, 0]:
					Pix.spr(c, "flame", at + Vector2(k * 13, 8 if k == 0 else 0), 6 if k == 0 else 4, (int(g.time * 14.0) + k * 3 + 8) % 8)
		"coals":
			Pix.spr(c, "coals", at + Vector2(0, 20), 3, int(g.time * 3.0 + at.x) % 2)
		"plank":
			if d["t"] >= 0.0 and not d["down"]:
				at.x += roundf(sin(g.time * 60.0) * 2.0)
			Pix.spr(c, "bad_plank", at + Vector2(0, 22), 3, 2 if d["down"] else (1 if d["t"] >= 0.0 else 0))
		"pit":
			Pix.spr(c, "pit", at + Vector2(0, 24), 3, 1 if d["down"] else 0)
		"rake":
			Pix.spr(c, "rake", at + Vector2(0, 14), 3, 1 if d["t"] > 2.0 else 0)
		"wire":
			var shake := sin(g.time * 55.0) * 4.0 if d["t"] > 1.2 else 0.0
			var mid: Vector2 = (d["a"] + d["b"]) * 0.5 + Vector2(shake, -6.0)
			for seg in [[d["a"] + Vector2(0, -14), mid], [mid, d["b"] + Vector2(0, -14)]]:
				c.draw_line(seg[0], seg[1], Color("241820"), 5.0)
				c.draw_line(seg[0], seg[1], Color("e6d09a"), 2.0)
			for k in 4:
				var q: Vector2 = (d["a"] as Vector2).lerp(d["b"], 0.2 + k * 0.2) + Vector2(shake, 6.0)
				Pix.spr(c, "shard", q, 3, k % 2)
		"ball":
			Pix.shadow(c, at + Vector2(0, -2), 30.0, 0.5)
			Pix.spr(c, "ball", at, 3, posmod(int(float(d.get("roll", 0.0)) / 14.0), 4))


# большое здание-примета за верхней стеной; когда вор за ним, просвечивает
static func wonder(g, name: String, x: float, y: float, frame := 0) -> void:
	var p: Dictionary = g._prop(name, x, y, [], false, "deco")
	var full: Vector2 = Pix.tex(name, frame).get_size() * 1.5
	p["big"] = Rect2(p["pos"] - Vector2(full.x * 0.5, full.y), full)
	p["draw"] = func(c, q):
		var size: Vector2 = Pix.tex(name, frame).get_size() * 1.5
		var box := Rect2(q["pos"] - Vector2(size.x * 0.5, size.y), size)
		Pix.spr(c, name, q["pos"], 3, frame, false, Color(1, 1, 1, 0.3 if box.has_point(g.hero.pos + Vector2(0, -30)) else 1.0))
