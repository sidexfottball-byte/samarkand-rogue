extends RefCounted
# Чайхана с живой музыкой: дутарист и дойрист у стены чайханы, рядом играет их пьеса (music.gd «tea»), а не мелодия района.
# Кинешь монету: сыграют громче, и пока играют, шагов вора рядом никто не слышит.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Strangers := preload("res://strangers.gd")
const Facades := preload("res://facades.gd")
const HEAR := 360.0          # ближе — слышно музыкантов
const LOUD := 30.0           # сколько секунд играют громко за монету
const COVER := 300.0         # где шаги тонут в музыке
const LAST := 0.80           # играют и вечером, пока чайхана открыта (доля суток)

static var loud := 0.0
static var by := false          # вор слышит музыкантов
static var look := 0.0


const WHERE := ["bazaar", "mahalla", "caravan", "craft", "home"]      # у усыпальниц и цитадели не играют

static func fill(g, town, c: Dictionary) -> void:
	if not c["id"] in WHERE:
		return
	for f in town.fronts_all:
		if f.get("kind", "") != "tea":
			continue
		var door: Vector2 = Facades.door(f)
		if not town.area(c).has_point(door + Vector2(0, 60)):
			continue
		var at := _spot(g, door)
		if at.x >= 0.0:
			_seat(g, at)
			return


# место для двоих: у стены сбоку от двери, на полу и не в чужих вещах
static func _spot(g, door: Vector2) -> Vector2:
	for dx: float in [104.0, -104.0, 128.0, -128.0, 152.0, -152.0]:
		var p := door + Vector2(dx, 40)
		var free := true
		for s: float in [-46.0, -18.0, 18.0, 46.0]:
			for dy: float in [0.0, 30.0]:
				var t: Vector2i = g.lvl.tile_of(p + Vector2(s, dy))
				free = free and g.lvl.is_floor(t.x, t.y)
		for q in g.props:
			if q["pos"].distance_to(p) < 66.0:
				free = false
		for e in g.enemies:      # прохожие ходят у каждого по-своему: вдвоём место музыкантов должно совпасть
			if e.type == "merchant" and e.pos.distance_to(p) < 60.0:
				free = false
		if free:
			return p
	return Vector2(-1, -1)


static func _seat(g, at: Vector2) -> void:
	var home: Vector2 = at / TS - g.build_off
	var pair := []
	for k in 2:
		var e = Strangers._man(g, ["elder", "citizen2"][k], home.x - 0.62 + k * 1.24, home.y, _play, {"part": k})
		e.job.erase("day")
		e.nm = ["Дутарист", "Дойрист"][k]
		e.face = PI / 2.0
		e.job["draw"] = func(gm, q): _draw(gm, q)
		pair.append(e)
	var p: Dictionary = preload("res://places.gd")._use(g, "band", home.x, home.y + 0.72, [], "Бросить монету музыкантам", _pay)
	p["who"] = pair
	p["draw"] = func(c, q): _draw_bowl(c, q)


static func playing(e) -> bool:
	return not e.dead and e.stun <= 0.0 and not e.moving and e.jump <= 0.0 and e.stagger_t <= 0.0 and e.state != "flee"


static func _play(g, e, _dt: float) -> void:
	if g.clock > g.CYCLE * LAST or g.clock < g.DAWN_END * 0.4:
		e.gone = true
		if e in g.enemies:
			g.folk._go_home(e, 62.0)
		return
	e.state = "cell"
	e.alert = maxf(0.0, e.alert - 0.01)
	e.face = PI / 2.0


# ближайшие музыканты, что сейчас играют: место или null
static func near(g, at: Vector2, reach: float):
	for p in g.props:
		if p["name"] == "band" and p["pos"].distance_to(at) < reach and p["who"].any(func(e): return e in g.enemies and playing(e)):
			return p
	return null


static func update(g, dt: float) -> void:
	loud = maxf(0.0, loud - dt)
	look -= dt
	if look <= 0.0:
		look = 0.25
		by = near(g, g.hero.pos, HEAR + (80.0 if by else 0.0)) != null      # у края не щёлкает туда-сюда


# музыка прячет шаги
static func hush(g, at: Vector2) -> float:
	return 0.25 if loud > 0.0 and near(g, at, COVER) != null else 1.0


static func _pay(g, p: Dictionary) -> void:
	if near(g, p["pos"], 40.0) == null:
		g._float("Музыканты ушли", p["pos"] + Vector2(-60, -90), Color("cfc4b0"))
		return
	if g.hero.coins < 1:
		g._float("Нет монеты", g.hero.pos + Vector2(-40, -110), Color("ffb0a0"))
		return
	g.hero.coins -= 1
	loud = LOUD
	g._sfx("coin", p["pos"])
	g._float("Рахмат!", p["pos"] + Vector2(-30, -110), Color("ffe08a"))
	g._say("Музыканты заиграли громче: рядом с ними шагов не слышно.", 4.0)


# деревянный ларец с монетами: на тарелку с едой не похож
static func _draw_bowl(c, p: Dictionary) -> void:
	var at: Vector2 = ((p["pos"] + Vector2(-13.5, -19.5)) / 1.5).round() * 1.5
	Pix.shadow(c, p["pos"] + Vector2(0, -2), 16.0, 0.42)
	for q in [[0, 0, 18, 13, "2c1a22"], [1, 1, 16, 5, "3a2130"], [1, 7, 16, 5, "8a5230"], [1, 7, 16, 1, "c98a4e"], [1, 11, 16, 1, "6a3c26"], [1, 1, 16, 1, "a4683c"],
			[3, 4, 4, 2, "e6b84e"], [6, 3, 4, 2, "ffd76a"], [9, 4, 4, 2, "c8963a"], [12, 4, 3, 2, "e6b84e"], [5, 5, 3, 1, "a87428"], [10, 5, 4, 1, "ffd76a"],
			[3, 7, 1, 5, "e9b84a"], [14, 7, 1, 5, "e9b84a"], [8, 8, 2, 2, "e9b84a"], [8, 9, 1, 1, "3a2130"]]:
		c.draw_rect(Rect2(at + Vector2(q[0], q[1]) * 1.5, Vector2(q[2], q[3]) * 1.5), Color(q[4]))


static func _draw(g, e) -> void:
	if not playing(e):
		Strangers._draw_as(g, e, "breathe", 0)
		return
	var drum: bool = e.job["part"] == 1
	var beat: float = g.time * (4.2 if loud > 0.0 else 3.2)
	var f := int(beat * (2.0 if drum else 1.0)) % 2
	var pos: Vector2 = e.pos
	Pix.shadow(g.world, pos + Vector2(0, -3), 22.0, 0.5)
	g._spr_rig(e.style, PI / 2.0, "play", f, pos, Color(1.7, 1.7, 1.7) if e.flash > 0.0 else Color.WHITE)
	var c: CanvasItem = g.world
	if drum:
		# дойра: обод, кожа, колечки; дрожит от удара
		var at := pos + Vector2(-2, -34 - (2 if f == 1 else 0))
		c.draw_circle(at, 17.0, Color("4a2a1a"))
		c.draw_circle(at, 15.0, Color("8a5230"))
		c.draw_circle(at, 12.5, Color("efdcb4"))
		c.draw_circle(at + Vector2(-3, -3), 7.0, Color("fbeed0"))
		for k in 8:
			c.draw_rect(Rect2((at + Vector2.from_angle(k * TAU / 8.0 + f * 0.1) * 15.5).round() - Vector2(1.5, 1.5), Vector2(3, 3)), Color("e6b84e"))
		var palm := at + Vector2(9 if f == 1 else 15, 4)
		c.draw_circle(palm, 4.5, Color("b9794e"))
	for k in 2:
		var ph := fmod(g.time * 0.55 + k * 0.5 + (0.25 if drum else 0.0), 1.0)
		var q := pos + Vector2((26.0 if drum else -26.0) + sin(ph * 6.0 + k) * 9.0, -74.0 - ph * 44.0)
		var tint := Color("ffe08a") if loud > 0.0 else Color("e8d4a4")
		tint.a = sin(ph * PI)
		c.draw_circle(q, 3.6, tint)
		c.draw_line(q + Vector2(3, 0), q + Vector2(3, -13), tint, 2.0)
		c.draw_line(q + Vector2(3, -13), q + Vector2(9, -10), tint, 2.0)
