extends RefCounted
# Рыбалка. Мостки и камни у воды: ущелье Сиаб, берег мастеров, хаузы. E закидывает, поплавок нырнул — E подсекает,
# потом держишь E (или левую кнопку): золотая метка идёт вверх, отпустил — вниз. Держи её на рыбе, пока круг не замкнётся.
# Сазан идёт на кухню (жареная рыба в казане), остальное продаёт торговец или своя лавка.
const Opt := preload("res://options.gd")
const TS := 48.0
const F := preload("res://fine.gd")
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
# рыба: насколько прыткая, половина ширины, что с ней
const FISH := {
	"sazan": {"name": "Сазан", "wild": 0.7, "half": 0.17, "odds": 5},
	"usach": {"name": "Усач", "wild": 1.0, "half": 0.15, "odds": 3, "good": "f_usach"},
	"forel": {"name": "Форель", "wild": 1.35, "half": 0.14, "odds": 2, "good": "f_forel"},
	"som": {"name": "Сом", "wild": 1.1, "half": 0.12, "odds": 2, "good": "f_som", "night": true}}
const SPOTS := {"craft": [[Vector2(18.0, 38.0), -1.4], [Vector2(46.0, 38.0), -1.4]], "village": [[Vector2(24.0, 22.2), 0.6]]}
const BITE := 0.95              # столько секунд поплавок под водой

static var caught := {}          # рыба -> сколько поймал
static var R := {}               # что идёт сейчас
static var force := -1           # для проверок: 1 тянет, 0 отпустил


static func data() -> Dictionary:
	return caught


static func restore(d) -> void:
	caught = {}
	R = {}
	if d is Dictionary:
		for k in d:
			if FISH.has(k) and (d[k] is float or d[k] is int):
				caught[k] = maxi(0, int(d[k]))


static func fill(g, cell: String) -> void:
	for v in SPOTS.get(cell, []):
		var p := spot(g, v[0], v[1])
		if cell == "village":
			p["arik"] = true      # пока арык сухой, тут не ловят; сама вещь есть всегда: у двоих города должны совпасть


# место у воды; deep — на сколько плиток ниже (или выше) лежит поплавок
static func spot(g, v: Vector2, deep: float) -> Dictionary:
	var p := Places._use(g, "fish_spot", v.x, v.y, [], "Рыбачить", func(gm, w): start(gm, w))
	p["deep"] = deep
	p["draw"] = func(c, w):
		if not _empty(g, w):
			_draw_spot(g, c, w)
	return p


static func _empty(g, p: Dictionary) -> bool:
	return p.get("arik", false) and g.Kishlak.dry(g)


static func start(g, p: Dictionary) -> void:
	if _empty(g, p):
		g._say("Арык пересох, рыбы нет. Садовник Умид знает, как пустить воду.", 3.0)
		return
	if g.wanted or g.enemies.any(func(e): return not e.dead and e.state == "chase" and not e.far):
		g._say("Не до рыбы: погоня.", 2.0)
		return
	g._leave_everything()
	var far := Vector2(0, p["deep"] * TS)
	if g.houses.on and g.Siab.on(g) and not g.Siab.wet(g.Siab.ch(g, p["pos"] + far)):
		for v in [Vector2(TS * 2.0, 0), Vector2(-TS * 2.0, 0), Vector2(0, TS * 2.0), Vector2(0, -TS * 2.0)]:
			if g.Siab.wet(g.Siab.ch(g, p["pos"] + v)):
				far = v
				break
	R = {"p": p, "bob": p["pos"] + far, "st": "wait", "t": 0.0, "bite": randf_range(1.8, 4.6), "fish": "", "x": 0.3, "v": 0.0, "z": 0.5, "to": 0.5, "turn": 0.0, "win": 0.32}
	g.hero.pos = p["pos"] + Vector2(0, 2)
	g.hero.face = (R["bob"] - g.hero.pos).angle()
	g.hero.ride = {"how": "fish", "t": 0.0}
	g._sfx("throw", null, -4.0)
	if caught.is_empty():
		g._say("Жди. Поплавок нырнёт: сразу жми E.", 4.0)


static func on(g) -> bool:
	return not R.is_empty() and g.hero.ride != null and g.hero.ride.get("how", "") == "fish"


static func _pick(g) -> String:
	var pool := []
	for id in FISH:
		if FISH[id].get("night", false) and g._clock_is_day() or id == "forel" and not g.Siab.on(g):
			continue
		for k in int(FISH[id]["odds"]):
			pool.append(id)
	return pool[randi() % pool.size()]


static func _pull() -> bool:
	if force >= 0:
		return force == 1
	return Opt.down("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Opt.down("roll")


static func stop(g) -> void:
	R = {}
	g.hero.ride = null
	g.hero.atk_cd = maxf(g.hero.atk_cd, 0.4)


# зовёт tricks.ride
static func tick(g, dt: float) -> void:
	var h = g.hero
	if R.is_empty():
		h.ride = null
		return
	h.moving = false
	h.sneaking = false
	h.atk_cd = maxf(h.atk_cd, 0.3)
	h.charge = 0.0
	R["t"] += dt
	var press: bool = g.inp.get("interact", false) or g.inp.get("left_click", false) or g.inp.get("roll", false)
	g.inp["interact"] = false
	g.inp["roll"] = false
	if g.inp["move"].length() > 0.1 and R["st"] != "pull" and R["t"] > 0.3 or g.wanted:
		stop(g)
		return
	match R["st"]:
		"wait":
			if press and R["t"] > 0.4:
				g._float("Рано!", h.pos + Vector2(-26, -100), Color("ffd08a"))
				stop(g)
			elif R["t"] >= R["bite"]:
				R["st"] = "bite"
				R["t"] = 0.0
				g._sfx("splash", R["bob"], 0.0)
		"bite":
			if press:
				R["st"] = "pull"
				R["t"] = 0.0
				R["fish"] = _pick(g)
				g._sfx("rope", null, -4.0)
				if caught.is_empty():
					g._say("Держи E: метка идёт вверх, отпустишь: вниз. Не выпускай рыбу из метки.", 6.0)
			elif R["t"] > BITE:
				R["st"] = "wait"
				R["t"] = 0.0
				R["bite"] = randf_range(1.6, 3.6)
				g._float("Сорвалась", R["bob"] + Vector2(-40, -30), Color("d8c8a8"))
		"pull":
			_fight(g, dt)


static func _fight(g, dt: float) -> void:
	var how: Dictionary = FISH[R["fish"]]
	R["v"] = clampf(R["v"] + (2.6 if _pull() else -2.3) * dt, -0.9, 0.9)
	R["x"] += R["v"] * dt
	if R["x"] <= 0.0 or R["x"] >= 1.0:
		R["x"] = clampf(R["x"], 0.0, 1.0)
		R["v"] = 0.0
	R["turn"] -= dt
	if R["turn"] <= 0.0:
		R["turn"] = randf_range(0.7, 1.7) / how["wild"]
		R["to"] = clampf(R["z"] + randf_range(-0.45, 0.45) * how["wild"], 0.12, 0.88)
	R["z"] = move_toward(R["z"], R["to"], 0.42 * how["wild"] * dt)
	var held: bool = absf(R["x"] - R["z"]) < how["half"]
	R["win"] = clampf(R["win"] + (0.27 if held else -0.17) * dt, 0.0, 1.0)
	if R["win"] >= 1.0:
		_land(g)
	elif R["win"] <= 0.0:
		g._float("Ушла!", R["bob"] + Vector2(-26, -30), Color("ffb07a"))
		g._sfx("splash", null, -2.0)
		stop(g)


static func _land(g) -> void:
	var id: String = R["fish"]
	var how: Dictionary = FISH[id]
	var first := not caught.has(id)
	caught[id] = int(caught.get(id, 0)) + 1
	g._sfx("good" if first else "splash", null, 0.0)
	var at: Vector2 = g.hero.pos
	stop(g)
	if how.has("good"):
		g._to_bag(how["good"])
		g._float("%s!" % how["name"], at + Vector2(-26, -110), Color("9fe0f0"))
		if first:
			g._say("%s! Выложи в своей лавке, там купят." % how["name"], 5.0)
	else:
		g.pantry.append({"id": "fish", "day": g.day_n})
		g._float("Сазан: на кухню", at + Vector2(-60, -110), Color("9fe0f0"))
		if first:
			g._say("Сазан на кухне. Дома в казане из него и масла выйдет жареная рыба.", 5.0)
	g._save()


# ---------- вид ----------

static func _draw_spot(g, c: CanvasItem, p: Dictionary) -> void:
	var o: Vector2 = p["pos"]
	# камень, на котором сидят, и рогатина для удочки
	Pix.shadow(c, o + Vector2(0, 2), 22.0, 0.35)
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(-20, 4), o + Vector2(-16, -10), o + Vector2(12, -12), o + Vector2(21, 2), o + Vector2(6, 9)]), Color("20242f"))
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(-17, 2), o + Vector2(-14, -8), o + Vector2(11, -10), o + Vector2(18, 1), o + Vector2(5, 6)]), Color("8a8280"))
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(-13, -7), o + Vector2(10, -9), o + Vector2(12, -4), o + Vector2(-10, -2)]), Color("aaa29c"))
	if on(g) and R["p"] == p:
		return
	var a := o + Vector2(18, 0)
	c.draw_line(a, a + Vector2(10, -58), Color("20192c"), 6.0)
	c.draw_line(a, a + Vector2(10, -58), Color("a8763c"), 3.0)


# сидит с удочкой: руки вперёд
static func draw_hero(g) -> bool:
	var h = g.hero
	if h.dead or not on(g):
		return false
	var style: String = g._hero_style()
	var f := int(g.time * (9.0 if R["st"] == "pull" else 2.0)) % 4
	Pix.shadow(g.world, h.pos + Vector2(0, -3), 22.0, 0.45)
	g.hero_look = [style, "warm", f, h.face]
	g._spr_rig(style, h.face, "warm", f, h.pos)
	return true


# удочка в руках, леска и поплавок
static func draw_line(g, c: CanvasItem) -> void:
	if not on(g):
		return
	var h = g.hero
	var side: Vector2 = (R["bob"] - h.pos).normalized()
	var hand: Vector2 = h.pos + Vector2(side.x * 12.0, -30.0)
	var bend: float = 0.0 if R["st"] != "pull" else 10.0 + 6.0 * sin(g.time * 9.0)
	var tip: Vector2 = hand + Vector2(side.x * 52.0 + (18.0 if absf(side.x) < 0.3 else 0.0), -34.0 + bend)
	c.draw_line(hand, tip, Color("20192c"), 6.0)
	c.draw_line(hand, tip, Color("a8763c"), 3.0)
	var bob: Vector2 = R["bob"] + Vector2(sin(g.time * 1.7) * 2.0, sin(g.time * 2.6) * 1.5)
	if R["st"] == "bite":
		bob.y += 7.0
	elif R["st"] == "pull":
		bob += Vector2(sin(g.time * 3.1) * 16.0, 5.0 + cos(g.time * 4.3) * 5.0)
	var mid := (tip + bob) * 0.5 + Vector2(0, 14.0 if R["st"] == "wait" else 0.0)
	c.draw_polyline(PackedVector2Array([tip, mid, bob]), Color(0.95, 0.97, 1.0, 0.75), 1.5)
	c.draw_set_transform(bob, 0.0, Vector2(1.0, 0.4))
	c.draw_arc(Vector2.ZERO, 8.0 + fmod(g.time * 14.0, 14.0), 0.0, TAU, 20, Color(0.9, 0.98, 1.0, 0.6 * (1.0 - fmod(g.time, 1.0))), 2.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if R["st"] == "wait":
		c.draw_circle(bob, 6.0, Color("20192c"))
		c.draw_circle(bob + Vector2(0, 1), 4.0, Color("fff2dc"))
		c.draw_circle(bob + Vector2(0, -2), 4.0, Color("d8402f"))
	elif R["st"] == "bite":
		g._ink(c, ThemeDB.fallback_font, h.pos + Vector2(-20, -104), "!", HORIZONTAL_ALIGNMENT_CENTER, 40.0, 34, Color("ffd45a"))
	if R["st"] == "pull":
		_draw_fight(g, c)


static func _draw_fight(g, c: CanvasItem) -> void:
	var h = g.hero
	var side := 1.0 if R["bob"].x <= h.pos.x + 30.0 else -1.0
	var r := Rect2(h.pos + Vector2(side * 74.0 - 13.0, -150.0), Vector2(26, 170))
	c.draw_rect(r.grow(4), Color("20192c"))
	c.draw_rect(r, Color("1f5064"))
	c.draw_rect(Rect2(r.position, Vector2(26, 60)), Color("2f7f92"))
	var how: Dictionary = FISH[R["fish"]]
	var y: float = r.end.y - R["x"] * r.size.y
	var half: float = how["half"] * r.size.y
	var held: bool = absf(R["x"] - R["z"]) < how["half"]
	var top := maxf(r.position.y, y - half)
	c.draw_rect(Rect2(r.position.x, top, 26, minf(r.end.y, y + half) - top), Color(1.0, 0.83, 0.35, 0.75) if held else Color(1.0, 0.83, 0.35, 0.38))
	var fy: float = r.end.y - R["z"] * r.size.y
	Pix.spr_center(c, "fish_" + R["fish"], Vector2(r.get_center().x + sin(g.time * 14.0) * 2.0, fy), 2)
	var o := Vector2(r.get_center().x, r.position.y - 24.0)
	c.draw_circle(o, 14.0, Color("20192c"))
	c.draw_arc(o, 10.0, -PI / 2.0, -PI / 2.0 + TAU * R["win"], 24, Color("7ef0a0") if R["win"] > 0.3 else Color("ff8a5a"), 5.0)


# рисунки рыб, 20×12 точек вдвое мельче
static func art(name: String) -> Image:
	if name == "baliq":
		return F.rim(_dish())
	if not name.begins_with("fish_") or not FISH.has(name.substr(5)):
		return null
	return F.rim(raw(name))


static func raw(name: String) -> Image:
	var tone: Array = {"sazan": ["b8863a", "e8bf62", "8a5a24"], "usach": ["7d8a6a", "b9c49a", "56603f"], "forel": ["6f8fa8", "c8dfe8", "d8644e"], "som": ["4c4a5c", "8a879c", "2f2c3a"]}[name.substr(5)]
	var a := Color(tone[0])
	var b := Color(tone[1])
	var d := Color(tone[2])
	var i := F.blank(30, 18)
	F.ell(i, 13, 9, 10.5 if name != "fish_som" else 11.5, 5.4 if name != "fish_som" else 4.6, a)
	F.ell(i, 13, 11, 8.6, 2.6, b)
	for k in 6:      # хвост
		F.box(i, 22 + k, 9 - k / 2 - 1, 1, k + 3, d if k > 3 else a)
	F.box(i, 10, 2, 6, 2, d)
	F.box(i, 12, 14, 4, 2, d)
	for k in 5:
		F.px(i, 9 + k * 3, 7 + (k % 2), d if name in ["fish_forel", "fish_sazan"] else a.darkened(0.15))
	F.ell(i, 6, 8, 1.5, 1.5, Color("fff6e0"))
	F.px(i, 6, 8, Color("1a1626"))
	F.box(i, 8, 6, 1, 6, a.darkened(0.25))
	if name in ["fish_som", "fish_usach"]:
		F.line(i, Vector2(3, 11), Vector2(0, 14), 1, d)
		F.line(i, Vector2(4, 12), Vector2(3, 16), 1, d)
	return i


# жареная рыба на блюде
static func _dish() -> Image:
	var i := F.blank(32, 20)
	F.ell(i, 16, 13, 14, 5.6, Color("e8dcc0"))
	F.ell(i, 16, 12, 11.6, 4.0, Color("2f7f92"))
	F.ell(i, 15, 10, 9.0, 3.8, Color("b8702c"))
	F.ell(i, 15, 9, 7.4, 2.2, Color("e0a04a"))
	for k in 4:
		F.box(i, 22 + k, 10 - k / 2 - 1, 1, k + 2, Color("8a4a1e"))
	for k in 3:
		F.line(i, Vector2(10 + k * 4, 7), Vector2(12 + k * 4, 12), 1, Color("8a4a1e"))
	F.px(i, 8, 9, Color("fff6e0"))
	F.ell(i, 24, 14, 1.8, 1.4, Color("7fae4a"))
	F.ell(i, 7, 14, 1.8, 1.4, Color("d8503a"))
	return i
