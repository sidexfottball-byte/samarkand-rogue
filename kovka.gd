extends RefCounted
# Ковка своими руками (31.12): мехи, молот в такт, закалка в бадье, как у Равшана (kuznya.gd), но у своей наковальни и для любой вещи.
# Экран гаснет, вор в кузнице: раскалил, выковал, окунул и вынул клещами ту самую вещь, что ковал.
# Сюда идёт любая ковка оружия, брони и медного инструмента. Закалка готового и отмычки остались быстрыми (smithy.gd).
# Материал уходит только с готовым: отошёл — всё цело. Проверка: tools/kovka_test.gd
const Pix := preload("res://pix.gd")
const F := preload("res://fine.gd")
const K := preload("res://kuznya.gd")
const Kit := preload("res://quest_kit.gd")
const ZOOM := 2.5
const FLOOR := Vector2(650, 500)               # где на экране стоит горн
const TS := 48.0
const HEAT := [2.6, 1.4]                       # секунд в зелёном: первый раз и подогрев
const HITS := 4                                # ударов за заход
const BEAT := 1.05
const SHOW := 2.3                              # столько держит готовую вещь перед собой
const ANVIL := Vector2(30, 8)

static var always := false                     # проверки: ковать по-новому и без игрока
static var _room: ImageTexture
static var _metal := {}


static func fits(g, r: Dictionary) -> bool:
	if not g.live and not always or r.has("temper") or r.has("armor") or String(r["id"]).begins_with("picks"):
		return false
	return r.has("suit") or int(r.get("copper", 0)) > 0 or int(r.get("iron", 0)) > 0


static func on(g) -> bool:
	return g.smithy.work.has("hot")


# большую вещь куют в два захода, маленькую в один
static func begin(g, r: Dictionary) -> void:
	var w: Dictionary = g.smithy.work
	var much: int = int(r.get("iron", 0)) + int(r.get("copper", 0))
	w["hot"] = {"t": 0.0, "rounds": 2 if much > 2 else 1, "step": "pump", "round": 0, "heat": 0.15, "warm": 0.0, "hits": 0, "beat": 0.0, "used": false, "swing": -1.0, "marks": [], "note": "", "note_t": 0.0, "pump": 0.0, "squeeze": 0.0,
		"pos": _of(K.PUMP), "face": 0.0, "gait": 0.0, "path": [], "anim": "pump", "frame": 0, "steam": 0.0, "sparks": [], "flash": 0.0, "jolt": 0.0, "away": 0.0, "after": 0.0, "end": 0.0, "miss": 0,
		"copper": int(r.get("copper", 0)) > 0}
	g._sfx("fire_hit", null, -8.0)


static func _of(v: Vector2) -> Vector2:
	return (v - K.FORGE) * TS


static func off_beat(q: Dictionary) -> float:
	return absf(q["beat"] - BEAT * 0.78)


# ---------- ход ----------

static func update(g, dt: float) -> void:
	var q: Dictionary = g.smithy.work["hot"]
	q["t"] += dt
	q["note_t"] = maxf(0.0, q["note_t"] - dt)
	q["flash"] = maxf(0.0, q["flash"] - dt)
	q["jolt"] = maxf(0.0, q["jolt"] - dt)
	q["steam"] = maxf(0.0, q["steam"] - dt)
	for s: Dictionary in q["sparks"]:
		s["t"] += dt
		s["v"] += Vector2(0, 520.0 * dt)
		s["p"] += s["v"] * dt
	q["sparks"] = q["sparks"].filter(func(s): return s["t"] < s["len"])
	var press: bool = g.inp["interact"] or g.inp.get("left_click", false)
	var hold: bool = g.inp.get("forge_hold", false) or g.live and (g.Opt.down("interact") or g.inp.get("attack", false))
	g.inp["interact"] = false
	g.inp["left_click"] = false
	# держит ход в сторону: ушёл, всё цело
	q["away"] = q["away"] + dt if g.inp["move"].length() > 0.1 and q["end"] <= 0.0 else 0.0
	if q["away"] > 0.55 or g.mode == "play" and g.enemies.any(func(e): return not e.dead and e.state == "chase" and not g._is_civ(e) and e.pos.distance_to(g.hero.pos) < 480.0):
		g.smithy.work = {}
		g._sfx("latch", null, -6.0)
		return
	if q["swing"] >= 0.0:
		q["swing"] += dt
		if q["swing"] > 0.34:
			q["swing"] = -1.0
	if not q["path"].is_empty():
		_walk(q, dt)
		return
	match q["step"]:
		"pump": _pump(g, q, dt, hold)
		"beat": _hammer(g, q, dt, press)
		"leave":
			_arm(q)
			q["after"] -= dt
			if q["after"] <= 0.0:
				q["swing"] = -1.0
				if q["round"] < q["rounds"]:
					q["step"] = "pump"
					q["path"] = [_of(K.ROUND[1]), _of(K.ROUND[0]), _of(K.PUMP)]
				else:
					q["step"] = "dip"
					q["face"] = 0.0
					_pose(q, "tongs", 0)
		"dip":
			_pose(q, "tongs", 0)
			if press:
				q["step"] = "end"
		"end": _end(g, q, dt)


static func _pose(q: Dictionary, anim: String, frame: int) -> void:
	q["anim"] = anim
	q["frame"] = frame


# несёт заготовку в клещах
static func _walk(q: Dictionary, dt: float) -> void:
	var to: Vector2 = q["path"][0]
	var step := 118.0 * dt
	q["face"] = 0.0 if q["step"] == "beat" else PI
	q["gait"] = fposmod(q["gait"] + step / 5.0, 12.0)
	_pose(q, "carry", int(q["gait"]))
	if q["pos"].distance_to(to) <= step:
		q["pos"] = to
		q["path"].pop_front()
		if q["path"].is_empty():
			q["face"] = PI if q["step"] == "beat" else 0.0
	else:
		q["pos"] += q["pos"].direction_to(to) * step


static func _say(q: Dictionary, text: String) -> void:
	q["note"] = text
	q["note_t"] = 1.3


static func _sparks(q: Dictionary, at: Vector2, n: int, power: float, wide := 1.35) -> void:
	for i in n:
		var v := Vector2.from_angle(-PI / 2 + randf_range(-wide, wide)) * randf_range(0.35, 1.0) * power
		q["sparks"].append({"p": at + v * randf() * 0.035, "v": v, "t": 0.0, "len": randf_range(0.14, 0.52)})


static func _pump(g, q: Dictionary, dt: float, hold: bool) -> void:
	q["face"] = 0.0
	if hold:
		var was: int = int(q["pump"] / TAU)
		q["pump"] += dt * 7.0
		q["heat"] = minf(1.0, q["heat"] + dt * 0.42)
		if int(q["pump"] / TAU) != was:
			g._sfx("rustle", null, -4.0)
			_sparks(q, K.MOUTH, 5, 110.0, 0.5)
	else:
		q["heat"] = maxf(0.0, q["heat"] - dt * 0.28)
	q["squeeze"] = move_toward(q["squeeze"], (0.5 - 0.5 * cos(q["pump"])) if hold else 0.0, dt * 6.0)
	_pose(q, "pump", roundi(q["squeeze"] * 5.0))
	if q["heat"] >= K.GREEN.x and q["heat"] <= K.GREEN.y:
		q["warm"] += dt
	if q["heat"] > 0.96:
		q["heat"] = 0.7
		q["warm"] = maxf(0.0, q["warm"] - 0.8)
		_say(q, "Перегрел! Отпускай раньше.")
		g._sfx("block", null, -6.0)
		_sparks(q, K.MOUTH, 30, 260.0)
	if q["warm"] >= HEAT[mini(q["round"], 1)]:
		q["warm"] = 0.0
		q["squeeze"] = 0.0
		q["beat"] = 0.0
		q["used"] = false
		q["step"] = "beat"
		q["path"] = [_of(K.ROUND[0]), _of(K.ROUND[1]), _of(K.HIT)]
		g._sfx("good", null, -5.0)


# молот: заносит, пока сходится кольцо, и бьёт в миг нажатия
static func _arm(q: Dictionary) -> void:
	var w: float = q["swing"]
	var f := 0
	if w >= 0.0:
		f = 4 if w < 0.09 else (5 if w < 0.2 else 6)
	elif not q["used"]:
		var top := BEAT * 0.78
		var up: float = (q["beat"] - (top - 0.42)) / 0.42
		if q["beat"] > top + 0.16:
			var d: float = q["beat"] - top - 0.16
			f = 2 if d < 0.07 else (1 if d < 0.14 else 0)
		elif up > 0.0:
			f = 1 if up < 0.3 else (2 if up < 0.55 else 3)
	_pose(q, "forge", f)


static func _hammer(g, q: Dictionary, dt: float, press: bool) -> void:
	q["face"] = PI
	q["beat"] += dt
	if q["beat"] >= BEAT:
		q["beat"] = 0.0
		q["used"] = false
		g._sfx("ui_move", null, -10.0)
	if press and not q["used"]:
		q["used"] = true
		q["swing"] = 0.0
		var k: float = g.Mettle.Made.exact(off_beat(q), 0.03, 0.16) if off_beat(q) < 0.16 else 0.0
		g.Mettle.Made.strike(g.smithy.work["id"], k)
		if off_beat(q) < 0.16:
			q["hits"] += 1
			q["marks"].append(k)
			g.smithy.work["flash"] = 0.16
			g._sfx("anvil", null, 0.0)
			_sparks(q, q["pos"] + Vector2(-35, -33), 26 if off_beat(q) <= 0.07 else 18, 250.0)
			q["flash"] = 0.09
			q["jolt"] = 0.14
			_say(q, "Есть!" if off_beat(q) > 0.07 else "В самый раз!")
			if q["hits"] >= HITS * (q["round"] + 1):
				q["round"] += 1
				q["heat"] = 0.3
				q["after"] = 0.4
				q["step"] = "leave"
		else:
			q["miss"] += 1
			g._sfx("latch", null, -8.0)
			_say(q, "Мимо такта. Бей, когда кольцо сойдётся.")
	_arm(q)


static func _end(g, q: Dictionary, dt: float) -> void:
	var was: float = q["end"]
	q["end"] += dt
	var t: float = q["end"]
	var f := 1 if t < 0.12 else (2 if t < 1.0 else 3)
	if was <= 0.0:
		g.smithy.made(g)
	if was < 0.12 and t >= 0.12:
		q["steam"] = 1.7
		g._sfx("quench", null, 0.0)
	if was < 1.0 and t >= 1.0:
		q["steam"] = 0.45
		g._sfx("dive", null, -8.0)
	_pose(q, "tongs", f)
	if t >= 1.0 + SHOW:
		g.smithy.done(g)


# ---------- вещь ----------

# картинка готовой вещи и её металл белым: по нему видно, что куётся
static func look(g) -> Array:
	var w: Dictionary = g.smithy.work
	var id: String = w["id"]
	var own: String = w.get("look", "")      # своя сборка: у каждой свой вид
	var key: String = w.get("card", "")
	if not _metal.has(id + own + key):
		var im: Image
		var wide := 40.0
		var suit: bool = w.get("suit", false)
		if id.begins_with("tool_"):
			im = g.Copper.icon(id.substr(5))
			wide = 44.0
		elif suit:
			im = Pix.tex("c_" + id).get_image()
			wide = 34.0
		else:
			var wid: String = g.KITS[id]["wid"] if g.KITS.has(id) else id
			var pic: String = g.Tiers.spr(g, wid, {"id": wid, "src": g.Svoe.src(0, own, key)} if own != "" else null)
			im = Pix.tex(pic).get_image()
			wide = clampf(Pix.size_of(Pix.tex(pic)).x * 1.15, 26.0, 66.0)
		im = im.duplicate()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		var hot: Image = im.duplicate()
		for y in im.get_height():
			for x in im.get_width():
				var p := im.get_pixel(x, y)
				var wood: bool = not suit and p.s > 0.42 and p.h < 0.2 and p.v < 0.62
				hot.set_pixel(x, y, Color(1, 1, 1, p.a) if p.a > 0.3 and not wood else Color(0, 0, 0, 0))
		_metal[id + own + key] = [ImageTexture.create_from_image(im), ImageTexture.create_from_image(hot), wide, suit]
	return _metal[id + own + key]


# вещь от точки at в сторону a: на наковальне растёт из бруска, в воде остывает
static func _thing(g, c: CanvasItem, at: Vector2, a: float, done: float, heat: float, whole: bool) -> void:
	var q: Array = look(g)
	var tex: Texture2D = q[0]
	var long: float = float(q[2]) * lerpf(0.5, 1.0, done)
	var k := long / tex.get_width()
	var high: float = tex.get_height() * (q[2] / tex.get_width()) * lerpf(1.35, 1.0, done)
	var back := cos(a) < 0.0
	_on(c, at, a + (PI if back else 0.0))
	var box := Rect2(-long if back else 0.0, -high * 0.5, long, high)
	if q[3]:      # броня лежит комом у клещей, а не висит концом
		box.position.y = -high * 0.62
	if whole:
		c.draw_texture_rect(tex, Rect2(box.position + Vector2(long, 0), Vector2(-long, high)) if back else box, false)
	else:
		var glow := K._glow(heat)
		var bar := clampf(1.4 - done * 2.2, 0.0, 1.0)
		if bar > 0.0:
			var th := lerpf(8.0, 5.0, done)
			var r := Rect2(-long * 0.9 if back else 0.0, -th * 0.5, long * 0.9, th)
			c.draw_rect(r.grow(1.5), Color(Color("20130c"), bar))
			c.draw_rect(r, Color(glow, bar))
			c.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1.5)), Color(glow.lerp(Color.WHITE, 0.4), bar))
		var alpha := smoothstep(0.2, 0.55, done)
		if alpha > 0.0:
			var put := func(col: Color, o: Vector2): c.draw_texture_rect(q[1], Rect2(box.position + o + Vector2(long, 0), Vector2(-long, high)) if back else Rect2(box.position + o, box.size), false, Color(col, alpha))
			for o: Vector2 in [Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(0, -1.5), Vector2(0, 1.5)]:
				put.call(Color("20130c"), o)
			put.call(glow, Vector2.ZERO)
			if heat > 0.6:
				put.call(Color(glow.lerp(Color.WHITE, 0.5), 1.0), Vector2(0, -0.75))
				put.call(glow, Vector2(0, 0.75))
	_on(c, Vector2.ZERO, 0.0)


# ---------- рисунок ----------

static var _shift := Vector2.ZERO
static var _zoom := ZOOM          # к готовой вещи камера подъезжает
static var _mid := Vector2.ZERO   # что стоит в точке FLOOR
static var _halo: ImageTexture

# точка кузницы на экран: всё рисуем в её мерке
static func _on(c: CanvasItem, at: Vector2, a: float, s := Vector2.ONE) -> void:
	c.draw_set_transform(FLOOR + _shift + (at - _mid) * _zoom, a, s * _zoom)


static func draw(g, c: CanvasItem) -> void:
	var q: Dictionary = g.smithy.work["hot"]
	_shift = Vector2(0, sin(q["t"] * 90.0) * 22.0 * q["jolt"])
	if _room == null:
		_room = ImageTexture.create_from_image(_paint_room())
		var glow := Image.create(96, 96, false, Image.FORMAT_RGBA8)
		for y in 96:
			for x in 96:
				glow.set_pixel(x, y, Color(1.0, 0.55, 0.2, pow(clampf(1.0 - Vector2(x - 47.5, y - 47.5).length() / 48.0, 0.0, 1.0), 1.8)))
		_halo = ImageTexture.create_from_image(glow)
	var near := smoothstep(0.7, 1.5, q["end"])
	_zoom = lerpf(ZOOM, 4.4, near)
	_mid = Vector2(98, -4) * near
	_on(c, Vector2.ZERO, 0.0)
	c.draw_texture_rect(_room, Rect2((Vector2(-32, -18) - FLOOR) / ZOOM, Vector2(1344, 756) / ZOOM), false)
	var t: float = q["t"]
	var fire: float = q["heat"] if q["step"] == "pump" else 0.35
	# свет горна дышит на стене и на полу
	var wide := 190.0 + 5.0 * sin(t * 7.0) + 3.0 * sin(t * 17.0)
	c.draw_texture_rect(_halo, Rect2(K.MOUTH - Vector2(wide, wide), Vector2(wide, wide) * 2.0), false, Color(1, 1, 1, 0.3 + 0.35 * fire))
	_on(c, Vector2.ZERO, 0.0)
	K._draw_bellows(c, _of(K.BELLOWS), roundf(q["squeeze"] * 5.0) / 5.0)
	Pix.shadow(c, Vector2(-34, -2), 30.0, 0.45)
	Pix.spr(c, "horn", Vector2(-34, 0), 3)
	_fire(c, t, fire)
	Pix.shadow(c, ANVIL - Vector2(0, 2), 26.0, 0.4)
	Pix.spr(c, "anvil_forge_bare" if q["anim"] == "forge" else "anvil_forge", ANVIL, 3)
	var ahead: bool = q["pos"].y < _of(K.BUCKET).y - 0.5
	if not ahead:
		_bucket(c, q)
	if q["step"] == "pump" and q["path"].is_empty():
		_in_fire(c, q)
	if q["end"] > 1.0:      # лучи за готовой вещью и за спиной
		var u := smoothstep(1.0, 1.35, q["end"])
		var mid := _jaw(q) + Vector2(20, -8)
		for i in 10:
			var a: float = TAU * i / 10.0 + t * 0.5
			c.draw_colored_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a - 0.11) * 74.0 * u, mid + Vector2.from_angle(a + 0.11) * 74.0 * u]), Color(1.0, 0.86, 0.5, 0.16 * u))
	_hero(g, c, q)
	if ahead:
		_bucket(c, q)
	_in_hand(g, c, q)
	_tool(c, q)
	for s: Dictionary in q["sparks"]:
		var u: float = s["t"] / s["len"]
		var tail: Vector2 = s["p"] - s["v"] * 0.028
		c.draw_line(tail, s["p"], Color(1.0, 0.45, 0.1, 0.9 * (1.0 - u)), 3.0)
		c.draw_line(tail.lerp(s["p"], 0.5), s["p"], Color("fff6c8").lerp(Color("ffa030"), u), 1.5)
	if q["flash"] > 0.0:
		c.draw_circle(q["pos"] + Vector2(-35, -33), 4.0 + 90.0 * q["flash"], Color(1.0, 0.85, 0.45, q["flash"] * 5.0))
	if q["step"] == "beat" and q["path"].is_empty():
		var p := ANVIL + Vector2(0, -86)
		var left: float = (BEAT * 0.78 - q["beat"]) / (BEAT * 0.78)
		var r := 15.0 + 34.0 * maxf(left, -0.25)
		var hot: bool = off_beat(q) < 0.16 and not q["used"]
		c.draw_arc(p, 15.0, 0.0, TAU, 28, Color("2a1118"), 5.0)
		c.draw_arc(p, 15.0, 0.0, TAU, 28, Color("ffd45a") if hot else Color("fdf4d8"), 2.5)
		if not q["used"]:
			c.draw_arc(p, r, 0.0, TAU, 32, Color("2a1118"), 5.0)
			c.draw_arc(p, r, 0.0, TAU, 32, Color("7de08a") if hot else Color("ff9a5a"), 3.0)
	elif q["step"] == "dip":
		Kit.arrow(c, _of(K.BUCKET) + Vector2(0, -52), t)
	c.draw_set_transform(Vector2.ZERO)
	_words(g, c, q)
	var shade := maxf(1.0 - t / 0.35, smoothstep(0.7 + SHOW, 0.97 + SHOW, q["end"]))
	if shade > 0.0:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.02, 0.05, shade))


static func _hero(g, c: CanvasItem, q: Dictionary) -> void:
	Pix.shadow(c, q["pos"] + Vector2(0, -3), 22.0, 0.5)
	var side: Array = Pix.Thief.facing(Vector2.from_angle(q["face"]))
	Pix.spr(c, "rig:%s:%s:%s" % [g._hero_dress(), side[0], q["anim"]], q["pos"].round(), 3, q["frame"], side[1])


static func _tool(c: CanvasItem, q: Dictionary) -> void:
	if not K.TOOLS.has(q["anim"]):
		return
	var at: Vector2 = q["pos"].round()
	c.draw_texture_rect_region(K.TOOLS[q["anim"]], Rect2(at.x - 72.0, at.y - 120.0, -144.0 if q["face"] > 1.5 else 144.0, 120.0), Rect2(q["frame"] * 96, 0, 96, 80))


static func _jaw(q: Dictionary) -> Vector2:
	var v: Vector2 = K.JAWS[q["anim"]][q["frame"]] * 1.5
	return q["pos"] + (Vector2(-v.x, v.y) if q["face"] > 1.5 else v)


# заготовка в руках: на наковальне, в клещах, над бадьёй
static func _in_hand(g, c: CanvasItem, q: Dictionary) -> void:
	var done: float = float(q["hits"]) / (HITS * q["rounds"])
	match q["anim"]:
		"forge":
			var at: Vector2 = q["pos"] + K.ON_ANVIL
			c.draw_circle(at + Vector2(-14, 0), 16.0 + 2.0 * sin(q["t"] * 9.0), Color(1.0, 0.55, 0.15, 0.2))
			_thing(g, c, at, PI, done, 0.9, false)
		"carry":
			_thing(g, c, _jaw(q), 0.08 if q["face"] < 1.5 else PI - 0.08, done, 0.85 if q["step"] == "beat" else 0.4, false)
		"tongs":
			match q["frame"]:
				0: _thing(g, c, _jaw(q), 0.25, 1.0, 0.62, false)
				1: _thing(g, c, _jaw(q), 1.05, 1.0, 0.6, false)
				3:
					var at := _jaw(q)
					_thing(g, c, at, -0.3, 1.0, 0.0, true)
					for i in 4:      # капли с кромки
						var d := fmod(q["end"] * 1.6 + i * 0.27, 1.0)
						c.draw_rect(Rect2((at + Vector2(8 + i * 9, 2 + 26.0 * d * d)).round(), Vector2(2, 3)), Color(0.7, 0.9, 1.0, (1.0 - d) * clampf(2.2 - q["end"], 0.0, 1.0)))


# конец заготовки в огне, щипцы торчат наружу
static func _in_fire(c: CanvasItem, q: Dictionary) -> void:
	var out: Vector2 = K.MOUTH + Vector2(23, 13)
	K._bar(c, out, K.MOUTH, K._glow(q["heat"] * 0.6), 0)


static func _fire(c: CanvasItem, t: float, heat: float) -> void:
	var m: Vector2 = K.MOUTH
	c.draw_circle(m, 6.0 + 7.0 * heat + sin(t * 11.0) * 1.2, Color(1.0, 0.45, 0.1, 0.35 + 0.4 * heat))
	c.draw_circle(m + Vector2(0, 1), 3.0 + 5.0 * heat, Color(1.0, 0.82, 0.35, 0.5 + 0.4 * heat))
	for n in int(3 + 8 * heat):
		var ph := fmod(t * 1.7 + n * 0.29, 1.0)
		var x := sin(n * 2.4 + t * 3.0) * 7.0
		c.draw_line(m + Vector2(x, 2 - 9.0 * ph), m + Vector2(x * 0.8, -3 - 13.0 * ph), Color(1.0, 0.75 - 0.3 * ph, 0.2, 0.8 * (1.0 - ph)), 2.5)


static func _bucket(c: CanvasItem, q: Dictionary) -> void:
	var p := _of(K.BUCKET)
	Pix.shadow(c, p + Vector2(0, -1), 17.0, 0.4)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-15, -24), p + Vector2(15, -24), p + Vector2(11, 0), p + Vector2(-11, 0)]), Color("20130c"))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, -22), p + Vector2(12, -22), p + Vector2(9, -2), p + Vector2(-9, -2)]), Color("8a5a34"))
	for y in [-17.0, -7.0]:
		c.draw_rect(Rect2(p + Vector2(-12, y), Vector2(24, 3)), Color("8a94a8"))
	c.draw_rect(Rect2(p + Vector2(-12, -24), Vector2(24, 5)), Color("3c6f84"))
	c.draw_rect(Rect2(p + Vector2(-8 + 2.0 * sin(q["t"] * 2.0), -23), Vector2(8, 2)), Color("9fd6e8"))
	if q["steam"] > 0.0:
		var age: float = 1.7 - q["steam"]
		for n in 11:
			var u := fmod(age * 1.1 + n * 0.093, 1.0)
			var at := p + Vector2(8.0 + 14.0 * u + sin(n * 2.3 + age * 3.0) * (3.0 + 10.0 * u), -16.0 - 66.0 * u)
			Pix.spr(c, "puff", at, 2, mini(9, int(u * 10.0)), n % 2 == 1, Color(1.5, 1.6, 1.75, 0.5 * (1.0 - u * u) * minf(1.0, q["steam"] * 1.5)))


static func title(g) -> String:
	var w: Dictionary = g.smithy.work
	var id: String = w["id"]
	if id.begins_with("tool_"):
		return g.Copper.TOOLS[id.substr(5)]["name"]
	if w.get("suit", false):
		return g.CLOTHES[id]["name"]
	if w.get("look", "") != "":
		return g.Svoe.name_of(g, id, {"id": id, "src": g.Svoe.src(0, w["look"], w.get("card", ""))})
	return g.KITS[id]["name"] if g.KITS.has(id) else (g.Tiers.IRON[id] if g.Tiers.IRON.has(id) else g.WEAPONS[id]["name"])


static func _words(g, c: CanvasItem, q: Dictionary) -> void:
	var f := ThemeDB.fallback_font
	var nm := title(g)
	if q["end"] > 1.0:
		Kit.goal(c, "Готово: %s" % (nm if g.Svoe.Card.called(g.smithy.work.get("card", "")) != "" else nm.to_lower()), q["end"] - 1.0)
		if not String(g.smithy.work["id"]).begins_with("tool_"):
			var n: int = g.smithy.made(g)
			g._ink(c, f, Vector2(240, 104), g.Mettle.Made.words(g, g.smithy.work["id"], n, g.smithy.work.get("suit", false), g.smithy.work.get("look", "")), HORIZONTAL_ALIGNMENT_CENTER, 800.0, 24, [Color("d8cfc0"), Color("a8e0a0"), Color("8fd0ff"), Color("ffd45a")][n])
		return
	if q["step"] == "end":
		return
	var metal := "медь" if q["copper"] else "железо"
	var walking: bool = not q["path"].is_empty()
	var goal: String = {"pump": "Раскали %s: держи жар в зелёном" % metal if q["round"] == 0 else "Остыло: подогрей", "beat": "Чем точнее в такт, тем лучше вещь", "leave": "Куй: бей в такт", "dip": "Закали в бадье"}[q["step"]]
	Kit.goal(c, "%s. %s" % [nm, goal], q["t"])
	if q["step"] == "pump" and not walking:
		var box := Rect2(440, 586, 400, 30)
		c.draw_rect(box.grow(4), Color("2a1118"))
		c.draw_rect(box, Color("3a2430"))
		c.draw_rect(Rect2(box.position.x + box.size.x * K.GREEN.x, box.position.y, box.size.x * (K.GREEN.y - K.GREEN.x), box.size.y), Color("2f8a4a"))
		c.draw_rect(Rect2(box.position + Vector2(0, 9), Vector2(box.size.x * q["heat"], 12)), Color("8a2a1a").lerp(Color("ffd45a"), q["heat"]))
		var x: float = box.position.x + box.size.x * q["heat"]
		c.draw_rect(Rect2(x - 4, box.position.y - 6, 8, box.size.y + 12), Color("2a1118"))
		c.draw_rect(Rect2(x - 2, box.position.y - 4, 4, box.size.y + 8), Color("fdf4d8"))
		c.draw_string(f, box.position + Vector2(-62, 22), "Жар", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffe6a8"))
		c.draw_rect(Rect2(440, 624, 400, 8), Color(0.07, 0.05, 0.05, 0.85))
		c.draw_rect(Rect2(442, 626, 396.0 * clampf(q["warm"] / HEAT[mini(q["round"], 1)], 0.0, 1.0), 4), Color("ffb050"))
	elif q["step"] in ["beat", "leave"] and not walking:
		var all: int = HITS * q["rounds"]
		for n in all:
			var p := Vector2(640 - all * 15 + 30 * n + 15, 608)
			c.draw_circle(p, 11, Color("2a1118"))
			c.draw_circle(p, 8, Color("5a4050") if n >= q["marks"].size() else Color("c8703a").lerp(Color("ffd45a"), smoothstep(0.1, 0.6, q["marks"][n])).lerp(Color("8af08a"), smoothstep(0.75, 0.95, q["marks"][n])))      # зелёный — удар точно в такт
	if q["note_t"] > 0.0:
		g._ink(c, f, Vector2(340, 110), q["note"], HORIZONTAL_ALIGNMENT_CENTER, 600.0, 22, Color(1.0, 0.93, 0.75, minf(1.0, q["note_t"] * 2.0)))
	if not walking and q["step"] != "leave":
		Kit.tip(c, g.Opt.say({"pump": "E  держи и отпускай: качать мехи", "beat": "E: ударить, когда кольцо сойдётся", "dip": "E: окунуть в воду"}[q["step"]]))
	c.draw_string(f, Vector2(1010, 700), "Уйти: держи A или D", HORIZONTAL_ALIGNMENT_RIGHT, 250, 15, Color(1.0, 0.93, 0.75, 0.6))


# стена из сырца, полки с инструментом, утоптанный пол
static func _paint_room() -> Image:
	var W := 360
	var H := 202
	var im := F.blank(W, H)
	var edge := 118
	for y in H:
		for x in W:
			var near := clampf(1.0 - Vector2(x - 158, (y - 118) * 1.25).length() / 215.0, 0.0, 1.0)
			var col: Color
			if y < edge:
				var row := y / 8
				var bx := x + (9 if row % 2 else 0)
				var n := F.h(bx / 18, row, 5)
				col = Color("4a3340").lerp(Color("5c4148"), n)
				if y % 8 == 7 or bx % 18 == 17:
					col = Color("2e2030")
				elif y % 8 == 0:
					col = col.lightened(0.07)
				if F.h(x, y, 11) > 0.965:
					col = col.darkened(0.16)
			else:
				var n := F.h(x / 3, y / 2, 21) * 0.5 + F.h(x / 11, y / 6, 8) * 0.5
				col = Color("43323a").lerp(Color("574046"), n)
				if F.h(x, y, 33) > 0.985:
					col = Color("6a5450")
				if y < edge + 3:
					col = Color("241826")
			col = col.lerp(Color("c8783c"), near * near * 0.42) if y < edge else col.lerp(Color("b06a3c"), near * near * 0.38)
			im.set_pixel(x, y, col.darkened(0.42 * (1.0 - near)))
	# доска с крючками: клещи, молоты, подковы
	F.box(im, 214, 38, 92, 4, Color("2a1a18"))
	F.box(im, 214, 38, 92, 2, Color("7a4c30"))
	for i in 6:
		var x := 220 + i * 15
		F.box(im, x, 42, 1, 3, Color("8a94a8"))
		match i % 3:
			0:
				F.box(im, x - 1, 45, 3, 20, Color("5a3826"))
				F.box(im, x - 5, 63, 11, 6, Color("3a4258"))
				F.box(im, x - 5, 63, 11, 1, Color("8a98b0"))
			1:
				F.line(im, Vector2(x - 2, 45), Vector2(x + 2, 58), 1, Color("6a7890"))
				F.line(im, Vector2(x + 2, 45), Vector2(x - 2, 58), 1, Color("6a7890"))
				F.line(im, Vector2(x - 2, 58), Vector2(x, 66), 1, Color("6a7890"))
				F.line(im, Vector2(x + 2, 58), Vector2(x, 66), 1, Color("6a7890"))
			2:
				F.line(im, Vector2(x - 4, 47), Vector2(x - 4, 53), 2, Color("7a6a62"))
				F.line(im, Vector2(x + 4, 47), Vector2(x + 4, 53), 2, Color("7a6a62"))
				F.line(im, Vector2(x - 3, 55), Vector2(x + 3, 55), 2, Color("7a6a62"))
	# полка с кувшинами и слитками
	F.box(im, 52, 60, 66, 4, Color("2a1a18"))
	F.box(im, 52, 60, 66, 2, Color("7a4c30"))
	for i in 3:
		F.ell(im, 60 + i * 13, 54, 5, 6, [Color("8a4a30"), Color("3f7f86"), Color("9a6a3c")][i])
		F.box(im, 58 + i * 13, 46, 5, 3, Color("5a3024"))
	for i in 3:
		F.box(im, 96 + (i % 2) * 9, 55 - (i / 2) * 4, 8, 4, Color("c8743c") if i < 2 else Color("e0955a"))
		F.box(im, 96 + (i % 2) * 9, 55 - (i / 2) * 4, 8, 1, Color("ffd0a0"))
	return im
