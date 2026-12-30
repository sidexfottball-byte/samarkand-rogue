extends RefCounted
# Побочка «узор мастера» (Биби-Ханым, днём). Тихая: без краж, драк и шуток — это мечеть.
#   девять изразцов: четыре во дворе, пять на двух строительных лесах (E у лестницы — залезть, по доскам A/D)
#   с девятью — к столу уста Камола (E): поле 3×3, WASD — выбрать, E — взять и поменять местами, R — повернуть
# Награда: мастер украшает прилавок изразцами (frieze) и один раз чуть-чуть славы. Покупателей сам не приводит.
# Сценка вокруг: stage.gd "mozaika". Проверка: tools/mozaika_test.gd
const TS := 48.0
const Kit := preload("res://quest_kit.gd")

const HERO_AT := Vector2(32.0, 29.0)
const MASTER_AT := Vector2(32.0, 18.6)
const TABLE := Vector2(32.0, 19.8)
const AREA := [Rect2(16.5, 15.4, 31.0, 18.0)]
const BARE := Rect2(10.0, 11.0, 44.0, 26.0)
# леса: середина подножия; доски тянутся на HALF плиток в обе стороны, высота HIGH точек
const SCAF := [Vector2(21.6, 23.4), Vector2(42.4, 25.4)]
const HALF := 3.0
const HIGH := 96.0
const CLIMB := 1.0
# где лежат изразцы: [леса или -1, место]
const TILES := [[-1, Vector2(27.6, 27.6)], [-1, Vector2(37.8, 31.6)], [-1, Vector2(19.0, 30.6)], [-1, Vector2(43.8, 18.2)],
	[0, Vector2(21.0, 0)], [0, Vector2(23.9, 0)], [1, Vector2(40.6, 0)], [1, Vector2(43.0, 0)], [1, Vector2(44.9, 0)]]
const WAY := 165.0
const ON_PLANK := 105.0

static var q := {}
static var demo_hold := false       # для проверки: E нажата один раз
static var demo_turn := false       # для проверки: R нажата один раз
static var demo_step := Vector2i.ZERO      # для проверки: курсор на поле
static var _pieces: Array = []      # девять картинок-изразцов
static var _whole: Texture2D = null
static var _match := {}             # "i:r:j" — подходит ли изразец i, повёрнутый r раз, на место j


static func reset() -> void:
	q = {}


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func _tile(p: Vector2) -> Vector2:
	return p / TS - q["off"]


# ---------- когда доступно ----------

static func done(g) -> bool:
	return g.Tale.seen(g, "mozaika")


static func waiting(g) -> bool:
	return g.Tale.on(g) and not done(g) and g.Road.open(g, "bibi")


static func spot(g) -> Vector2:
	return (g.town.cell_off("bibi") + MASTER_AT) * TS


static func near_master(g) -> bool:
	if g.town == null or not g._is_day():
		return false
	return g.hero.pos.distance_to(spot(g)) < 9.0 * TS


static func finish(g) -> void:
	g.Goals.pick = ""
	fame(g)
	g._say("Уста Камол украсил твой прилавок изразцами. Об этом заговорили: немного славы лавке.", 9.0)


# слава один раз: сразу, а нет ещё лавки — как появится
static func fame(g) -> void:
	if not done(g) or g.story.get("mozaika_fame", false):
		return
	for lot: Dictionary in g.Yard.own(g):
		var was := float(lot["shop"]["rep"])
		lot["shop"]["rep"] = minf(100.0, was + 5.0)
		lot["shop"]["gift"] = float(lot["shop"]["rep"]) - was      # слава видна, а покупателей не прибавляет (shop.gap)
		g.story["mozaika_fame"] = true


# ---------- узор ----------

static func _ink(x: int, y: int) -> Color:
	var u := absf(x + 0.5 - 48.0)
	var v := absf(y + 0.5 - 48.0)
	var sq := maxf(u, v)
	var di := u + v
	var cream := Color("f2e6c8")
	var gold := Color("e0a83c")
	var teal := Color("2fa9a8")
	var deep := Color("1d3570")
	var night := Color("14244e")
	if sq >= 46.0:
		return cream
	if sq >= 43.0:
		return night
	var r := Vector2(u, v).length()
	if sq <= 25.0 or di <= 35.0:      # восьмиконечная звезда
		if not (sq <= 22.0 or di <= 31.0):
			return cream
		if sq <= 14.0 or di <= 20.0:
			if r <= 3.5:
				return deep
			if r <= 8.5:
				return cream
			if not (sq <= 12.0 or di <= 17.0):
				return night
			return gold
		return teal
	var c := Vector2(48.0 - u, 48.0 - v).length()      # четверти круга по углам
	if c <= 6.0:
		return cream
	if c <= 11.0:
		return gold
	if c <= 16.0:
		return teal
	if c <= 18.0:
		return cream
	# капли посередине сторон: сверху и снизу бирюзовые, по бокам золотые
	var lean := Vector2(minf(u, v), 48.0 - maxf(u, v))
	if lean.x * 1.5 + absf(lean.y - 9.0) <= 8.0:
		return teal if v > u else gold
	if lean.x * 1.5 + absf(lean.y - 9.0) <= 10.0:
		return cream
	if minf(u, v) < 1.6:
		return cream
	if absf(u - v) < 1.6:
		return gold
	return deep if int(floorf(di / 7.0)) % 2 == 0 else night


static func _make() -> void:
	if not _pieces.is_empty():
		return
	var im := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			im.set_pixel(x, y, _ink(x, y))
	_whole = ImageTexture.create_from_image(im)
	var cut: Array = []
	for i in 9:
		cut.append(im.get_region(Rect2i((i % 3) * 32, (i / 3) * 32, 32, 32)))
		_pieces.append(ImageTexture.create_from_image(cut[i]))
	for i in 9:
		var turned: Image = cut[i].duplicate()
		for r in 4:
			for j in 9:
				_match["%d:%d:%d" % [i, r, j]] = turned.get_data() == (cut[j] as Image).get_data()
			turned.rotate_90(CLOCKWISE)


static func fits(i: int, r: int, j: int) -> bool:
	return _match.get("%d:%d:%d" % [i, r, j], false)


static func solved(board: Array) -> bool:
	for j in 9:
		if not fits(board[j][0], board[j][1], j):
			return false
	return true


static func _wrong(board: Array) -> int:
	var n := 0
	for j in 9:
		if not fits(board[j][0], board[j][1], j):
			n += 1
	return n


static func shuffle() -> Array:
	_make()
	var board := []
	while board.is_empty() or _wrong(board) < 6:
		var ids := range(9)
		ids.shuffle()
		board = []
		for i: int in ids:
			board.append([i, randi() % 4])
	return board


# ---------- начало ----------

static func begin(g, on: Dictionary) -> void:
	_make()
	q = {"off": on["off"], "t": 0.0, "got": [], "up": -1, "climb": {}, "pick": {}, "board": [], "cur": 4, "sel": -1, "won": 0.0, "done": 0.0,
		"say": {}, "e_was": true, "r_was": true, "dir_was": Vector2i.ZERO, "moves": 0, "had": g.hero.torch}
	var men: Dictionary = on["men"]
	Kit.put(men["hero"], _at(HERO_AT), -PI / 2.0, "breathe", 5.0)
	for k in SCAF.size():
		on["props"]["scaf%d" % k] = SCAF[k]
	for i in TILES.size():
		if int(TILES[i][0]) < 0:
			on["props"]["shard%d" % i] = TILES[i][1]
	on["props"]["desk"] = TABLE
	on["props"]["panel"] = Vector2(32.0, 17.9)
	g.hero.torch = 0
	g.hero.pos = men["hero"]["pos"]
	on["free"] = true
	on["bare"] = Rect2(_at(BARE.position), BARE.size * TS)
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}
	on["at"] = men["hero"]["pos"]
	g.town.stream(g, 1.0)


static func _say(who: String, text: String, t := 2.8) -> void:
	q["say"] = {"who": who, "text": text, "t": t}


static func _hard() -> Array:
	var a := [[TABLE.x - 0.6, TABLE.y - 0.1, 18.0], [TABLE.x + 0.6, TABLE.y - 0.1, 18.0], [MASTER_AT.x, MASTER_AT.y, 14.0]]
	for s: Vector2 in SCAF:
		for dx: float in [-HALF, 0.0, HALF]:
			a.append([s.x + dx, s.y, 7.0])
	return a


static func ladder_x(k: int) -> float:
	return SCAF[k].x - HALF + 0.55


static func near_ladder(p: Vector2) -> int:
	for k in SCAF.size():
		if p.distance_to(Vector2(ladder_x(k), SCAF[k].y + 0.45)) < 0.85:
			return k
	return -1


static func near_tile(p: Vector2, up: int) -> int:
	for i in TILES.size():
		if i in q["got"] or int(TILES[i][0]) != up:
			continue
		var at: Vector2 = TILES[i][1]
		if (absf(p.x - at.x) < 0.6) if up >= 0 else p.distance_to(at) < 0.9:
			return i
	return -1


static func near_table(p: Vector2) -> bool:
	return p.distance_to(TABLE + Vector2(0, 0.9)) < 1.5


# ---------- по ходу ----------

static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	g.town.stream(g, dt)
	g.clock = g.CYCLE * floorf(g.clock / g.CYCLE) + 300.0      # пока складывают, вечер не наступает
	g.hero.torch = 0
	if not q["say"].is_empty():
		q["say"]["t"] -= dt
		if q["say"]["t"] <= 0.0:
			q["say"] = {}
	var m: Dictionary = on["men"]["hero"]
	var e: bool = demo_hold or g.Opt.down("interact") or g.inp.get("interact", false)
	var press: bool = demo_hold or (e and not q["e_was"])
	demo_hold = false
	q["e_was"] = e
	g.inp["interact"] = false
	var r: bool = demo_turn or g.Opt.down("torch") or g.inp.get("torch", false)
	var turn: bool = demo_turn or (r and not q["r_was"])
	demo_turn = false
	q["r_was"] = r
	if q["done"] > 0.0:
		q["done"] += dt
		if q["done"] > 1.2:
			g.hero.torch = q["had"]
			return true
	elif not q["board"].is_empty():
		_puzzle(g, m, press, turn, dt)
	else:
		_walk(g, m, press, dt)
	g.hero.pos = m["pos"]
	on["at"] = (on["at"] as Vector2).lerp(m["pos"] - Vector2(0, float(m.get("z", 0.0))), 1.0 - exp(-dt * 3.0))
	return false


static func _walk(g, m: Dictionary, press: bool, dt: float) -> void:
	var mv: Vector2 = g.inp["move"]
	if not q["climb"].is_empty():
		_climbing(m, dt)
		return
	if not q["pick"].is_empty():
		q["pick"]["t"] -= dt
		if q["pick"]["t"] <= 0.0:
			q["pick"] = {}
			Kit.act(m, "breathe", 5.0)
		return
	var p := _tile(m["pos"])
	var up: int = q["up"]
	if press:
		var i := near_tile(p, up)
		if i >= 0:
			q["got"].append(i)
			q["pick"] = {"t": 0.45}
			m["walk"] = false
			Kit.act(m, "crouch", 6.0)
			g._sfx("coins", null, -14.0)
			var n: int = q["got"].size()
			if n == 9:
				_say("hero", "Все девять. Несу мастеру.", 2.6)
			return
		if up >= 0 and p.x < ladder_x(up) + 0.5:
			q["climb"] = {"k": up, "t": 0.0, "way": -1}
			g._sfx("rustle", null, -8.0)
			return
		if up < 0 and near_ladder(p) >= 0:
			q["climb"] = {"k": near_ladder(p), "t": 0.0, "way": 1}
			g._sfx("rustle", null, -8.0)
			return
		if up < 0 and near_table(p):
			if q["got"].size() < 9:
				_say("master", "Ещё не все: собрано %d из девяти." % q["got"].size(), 2.6)
			else:
				q["board"] = shuffle()
				q["cur"] = 4
				q["sel"] = -1
				m["walk"] = false
				m["face"] = -PI / 2.0
				Kit.act(m, "breathe", 5.0)
				g._sfx("rustle", null, -4.0)
			return
	if up < 0:
		Kit.walk(g, m, mv, g.inp["sneak"], dt, q["off"], AREA, _hard(), WAY)
		return
	# на досках: только вдоль, шагом
	var s: Vector2 = SCAF[up]
	var x := clampf(p.x + signf(mv.x) * (1.0 if absf(mv.x) > 0.3 else 0.0) * ON_PLANK / TS * dt, s.x - HALF + 0.35, s.x + HALF - 0.35)
	var moved := absf(x - p.x) * TS
	m["pos"] = _at(Vector2(x, s.y + 0.05))
	m["walk"] = moved > 0.1
	m["anim"] = "stride" if m["walk"] else "breathe"
	m["fps"] = 5.0
	if m["walk"]:
		m["face"] = 0.0 if mv.x > 0.0 else PI
		m["gait"] = fposmod(m["gait"] + moved / 5.0, 12.0)
	else:
		m["face"] = rotate_toward(m["face"], PI / 2.0, 6.0 * dt)


static func _climbing(m: Dictionary, dt: float) -> void:
	var c: Dictionary = q["climb"]
	var k: int = c["k"]
	c["t"] += dt
	var u := clampf(c["t"] / CLIMB, 0.0, 1.0)
	var high: float = u if c["way"] > 0 else 1.0 - u
	m["pos"] = _at(Vector2(ladder_x(k), SCAF[k].y + 0.05))
	m["z"] = HIGH * high
	m["face"] = -PI / 2.0
	m["walk"] = false
	m["anim"] = "climb"
	m["fps"] = 9.0
	m["once"] = false
	if u < 1.0:
		return
	q["climb"] = {}
	if c["way"] > 0:
		q["up"] = k
		m["face"] = 0.0
	else:
		q["up"] = -1
		m["z"] = 0.0
		m["pos"] = _at(Vector2(ladder_x(k), SCAF[k].y + 0.45))
	Kit.act(m, "breathe", 5.0)


static func _puzzle(g, m: Dictionary, press: bool, turn: bool, dt: float) -> void:
	m["walk"] = false
	if q["won"] > 0.0:
		q["won"] += dt
		if q["won"] > 2.2:
			q["board"] = []
			q["done"] = 0.01
		return
	var mv: Vector2 = g.inp["move"]
	var dir := Vector2i(int(signf(mv.x)) if absf(mv.x) > 0.5 else 0, int(signf(mv.y)) if absf(mv.y) > 0.5 else 0)
	var step := demo_step
	demo_step = Vector2i.ZERO
	if step == Vector2i.ZERO and dir != q["dir_was"]:
		step = dir
	q["dir_was"] = dir
	if step != Vector2i.ZERO:
		var x := clampi(q["cur"] % 3 + step.x, 0, 2)
		var y := clampi(q["cur"] / 3 + step.y, 0, 2)
		q["cur"] = y * 3 + x
		g._sfx("rustle", null, -18.0)
	var board: Array = q["board"]
	if turn:
		board[q["cur"]][1] = (int(board[q["cur"]][1]) + 1) % 4
		q["moves"] += 1
		g._sfx("thud", null, -16.0)
	elif press:
		if q["sel"] < 0:
			q["sel"] = q["cur"]
			g._sfx("rustle", null, -10.0)
		else:
			var a: Array = board[q["sel"]]
			board[q["sel"]] = board[q["cur"]]
			board[q["cur"]] = a
			q["sel"] = -1
			q["moves"] += 1
			g._sfx("thud", null, -12.0)
	if solved(board):
		q["won"] = 0.01
		q["sel"] = -1
		g._sfx("coins", null, -6.0)


# ---------- рисунок ----------

# изразец лежит: квадратик глазури с бликом
static func _shard(c: CanvasItem, p: Vector2, i: int, t: float) -> void:
	var ink := Color("2a1a22")
	c.draw_set_transform(p, 0.35 * ((i % 3) - 1), Vector2(1.0, 0.7))
	c.draw_rect(Rect2(-16, -16, 32, 32), ink)
	c.draw_rect(Rect2(-15, -15, 30, 30), Color("f2e6c8"))
	c.draw_texture_rect(_pieces[i], Rect2(-13, -13, 26, 26), false)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var k := fmod(t * 0.8 + i * 0.37, 2.0)
	if k < 0.5:      # вспыхивает блик: вот он
		var a := sin(k / 0.5 * PI)
		var at := p + Vector2(7, -10)
		c.draw_line(at + Vector2(-7, 0) * a, at + Vector2(7, 0) * a, Color(1, 1, 0.92, a), 2.0)
		c.draw_line(at + Vector2(0, -7) * a, at + Vector2(0, 7) * a, Color(1, 1, 0.92, a), 2.0)


static func _scaffold(g, c: CanvasItem, p: Vector2, k: int) -> void:
	var ink := Color("2a1a18")
	var wood := Color("9a6a3c")
	var light := Color("c08a50")
	var w := HALF * TS
	g.Pix.shadow(c, p + Vector2(0, -2), w * 0.9, 0.22)
	for dx: float in [-w, 0.0, w]:      # стойки с перилами
		c.draw_rect(Rect2(p.x + dx - 6, p.y - HIGH - 46, 12, HIGH + 46), ink)
		c.draw_rect(Rect2(p.x + dx - 4, p.y - HIGH - 44, 8, HIGH + 42), wood)
	for s: float in [-1.0, 1.0]:      # раскосы
		c.draw_line(p + Vector2(0, -4), p + Vector2(s * w, -HIGH + 14), ink, 7.0)
		c.draw_line(p + Vector2(0, -4), p + Vector2(s * w, -HIGH + 14), wood.darkened(0.15), 4.0)
	c.draw_line(p + Vector2(-w, -HIGH - 40), p + Vector2(w, -HIGH - 40), ink, 4.0)      # верёвка-перила
	c.draw_line(p + Vector2(-w, -HIGH - 40), p + Vector2(w, -HIGH - 40), Color("d8b878"), 2.0)
	c.draw_rect(Rect2(p.x - w - 12, p.y - HIGH - 6, w * 2 + 24, 18), ink)      # настил
	c.draw_rect(Rect2(p.x - w - 10, p.y - HIGH - 4, w * 2 + 20, 7), light)
	c.draw_rect(Rect2(p.x - w - 10, p.y - HIGH + 3, w * 2 + 20, 7), wood)
	var x := p.x - w + 26.0
	while x < p.x + w:
		c.draw_line(Vector2(x, p.y - HIGH - 4), Vector2(x, p.y - HIGH + 10), ink, 2.0)
		x += 44.0
	var lx := p.x - w + 0.55 * TS      # лестница
	for s: float in [-16.0, 16.0]:
		c.draw_line(Vector2(lx + s, p.y + 8), Vector2(lx + s, p.y - HIGH - 14), ink, 7.0)
		c.draw_line(Vector2(lx + s, p.y + 8), Vector2(lx + s, p.y - HIGH - 14), light, 4.0)
	var y := p.y - 4.0
	while y > p.y - HIGH:
		c.draw_line(Vector2(lx - 16, y), Vector2(lx + 16, y), ink, 6.0)
		c.draw_line(Vector2(lx - 15, y - 1), Vector2(lx + 15, y - 1), wood, 3.0)
		y -= 17.0
	for i in TILES.size():
		if int(TILES[i][0]) == k and not i in q["got"]:
			_shard(c, Vector2((TILES[i][1].x + q["off"].x) * TS, p.y - HIGH - 8), i, q["t"])


static func draw_low(_g, _on: Dictionary, _c: CanvasItem) -> void:
	pass


static func draw_thing(g, k: String, p: Vector2) -> void:
	if q.is_empty():
		return
	var c: CanvasItem = g.world
	var ink := Color("2a1a18")
	if k.begins_with("scaf"):
		_scaffold(g, c, p, int(k.substr(4)))
	elif k.begins_with("shard"):
		var i := int(k.substr(5))
		if not i in q["got"]:
			_shard(c, p + Vector2(0, -6), i, q["t"])
	elif k == "desk":      # низкий стол мастера с глиняной доской
		g.Pix.shadow(c, p + Vector2(0, -2), 52.0, 0.4)
		for s: float in [-40.0, 34.0]:
			c.draw_rect(Rect2(p.x + s, p.y - 22, 8, 22), ink)
			c.draw_rect(Rect2(p.x + s + 2, p.y - 22, 4, 20), Color("7a4a2a"))
		c.draw_rect(Rect2(p.x - 50, p.y - 40, 100, 22), ink)
		c.draw_rect(Rect2(p.x - 48, p.y - 38, 96, 12), Color("b07a48"))
		c.draw_rect(Rect2(p.x - 48, p.y - 26, 96, 6), Color("7a4a2a"))
		c.draw_rect(Rect2(p.x - 22, p.y - 37, 44, 10), Color("d8c4a0"))
		if q["done"] == 0.0 and q["board"].is_empty():
			for n in mini(q["got"].size(), 9):
				c.draw_rect(Rect2(p.x - 21 + (n % 5) * 8, p.y - 36 + (n / 5) * 5, 7, 4), Color("2fa9a8"))
	elif k == "panel" and q["done"] > 0.0:
		var r := Rect2(p.x - 60, p.y - 136, 120, 120)
		g.Pix.shadow(c, p + Vector2(0, -2), 66.0, 0.4)
		for s: float in [-48.0, 40.0]:
			c.draw_rect(Rect2(p.x + s, p.y - 20, 8, 20), ink)
		c.draw_rect(r.grow(8), ink)
		c.draw_rect(r.grow(6), Color("8a5a30"))
		c.draw_texture_rect(_whole, r, false)


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty() or q["say"].is_empty():
		return
	var who: String = q["say"]["who"]
	if on["men"].has(who):
		Kit.say(g, c, on["men"][who]["pos"] + Vector2(0, -116 - float(on["men"][who].get("z", 0.0))), q["say"]["text"], "fff3d8", 15)


static func _board(g, c: CanvasItem) -> void:
	var ink := Color("2a1118")
	var f := ThemeDB.fallback_font
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.04, 0.03, 0.05, 0.6))
	var box := Rect2(250, 86, 780, 546)
	c.draw_rect(box.grow(4), ink)
	c.draw_rect(box, Color("1f4a52"))
	c.draw_rect(box.grow(-6), Color("e6b84e"), false, 2.0)
	c.draw_string(f, box.position + Vector2(0, 44), "Сложи узор, как было", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 26, Color("fdf4d8"))
	var at := Vector2(292, 170)
	var cell := 128.0
	var board: Array = q["board"]
	var won: bool = q["won"] > 0.0
	var gap := 0.0 if won else 4.0
	c.draw_rect(Rect2(at - Vector2(8, 8), Vector2(cell * 3 + 16, cell * 3 + 16)), Color("8a5a30") if not won else Color("ffd45a"))
	for j in 9:
		var r := Rect2(at + Vector2(j % 3, j / 3) * cell, Vector2(cell, cell))
		c.draw_set_transform(r.get_center(), int(board[j][1]) * PI / 2.0, Vector2.ONE)
		c.draw_texture_rect(_pieces[board[j][0]], Rect2(-Vector2(cell - gap, cell - gap) / 2.0, Vector2(cell - gap, cell - gap)), false)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not won:
		if q["sel"] >= 0:
			c.draw_rect(Rect2(at + Vector2(q["sel"] % 3, q["sel"] / 3) * cell, Vector2(cell, cell)).grow(-3), Color("ff8a4a"), false, 6.0)
		var cur := Rect2(at + Vector2(q["cur"] % 3, q["cur"] / 3) * cell, Vector2(cell, cell))
		c.draw_rect(cur.grow(2), ink, false, 7.0)
		c.draw_rect(cur.grow(2), Color("ffe27a"), false, 3.0)
	c.draw_string(f, Vector2(720, 190), "Рисунок мастера", HORIZONTAL_ALIGNMENT_CENTER, 260.0, 18, Color("ffe6a8"))
	c.draw_rect(Rect2(756, 204, 196, 196).grow(4), ink)
	c.draw_texture_rect(_whole, Rect2(756, 204, 196, 196), false)
	if won:
		c.draw_string(f, Vector2(250, 606), "Уста Камол: «Вот он. Как при моём учителе».", HORIZONTAL_ALIGNMENT_CENTER, 780.0, 22, Color("ffe27a"))
	var keys := [["WASD", "выбрать"], [g.Opt.key_name(g.Opt.code("interact")), "взять и поменять"], [g.Opt.key_name(g.Opt.code("torch")), "повернуть"]]
	for n in keys.size():
		c.draw_string(f, Vector2(720, 456 + n * 34), "%s: %s" % keys[n], HORIZONTAL_ALIGNMENT_CENTER, 260.0, 19, Color("fdf4d8"))


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty() or q["done"] > 0.0:
		return
	if not q["board"].is_empty():
		_board(g, c)
		return
	var p := _tile(on["men"]["hero"]["pos"])
	var n: int = q["got"].size()
	Kit.goal(c, "Отнеси изразцы мастеру" if n == 9 else "Собери изразцы во дворе и на лесах: %d из 9" % n, q["t"])
	var key: String = g.Opt.key_name(g.Opt.code("interact"))
	var tip := ""
	var up: int = q["up"]
	if q["climb"].is_empty() and q["pick"].is_empty():
		if near_tile(p, up) >= 0:
			tip = "%s: поднять изразец" % key
		elif up >= 0 and p.x < ladder_x(up) + 0.5:
			tip = "%s: слезть" % key
		elif up < 0 and near_ladder(p) >= 0:
			tip = "%s: залезть на леса" % key
		elif up < 0 and near_table(p):
			tip = "%s: к столу мастера" % key
	Kit.tip(c, tip)


# изразцы на прилавке: подарок мастера
static func frieze(c: CanvasItem, at: Vector2) -> void:
	var r := Rect2(at + Vector2(-23, -9), Vector2(46, 8))
	c.draw_rect(r.grow(1.5), Color("2a1a22"))
	c.draw_rect(r, Color("1d3570"))
	for i in 5:
		var m := r.position + Vector2(5.0 + i * 9.0, 4.0)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -3.8), m + Vector2(4, 0), m + Vector2(0, 3.8), m + Vector2(-4, 0)]), Color("2fa9a8") if i % 2 == 0 else Color("e0a83c"))
		c.draw_circle(m, 1.2, Color("f2e6c8"))
	c.draw_line(r.position, r.position + Vector2(r.size.x, 0), Color("f2e6c8"), 1.0)
