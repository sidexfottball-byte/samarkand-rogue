extends RefCounted
# Как видно смазку: крашеный клинок с каплями, огонь вдоль клинка, пятна и пузыри на враге, облако перца, флакон на экране.
# Клинок красим по его же точкам: свет и тень остаются, поэтому своё нарисованное и древнее оружие узнаются.
const Pix := preload("res://pix.gd")
const HUE := {"yad": Color("6fae2e"), "moy": Color("d9962e"), "smola": Color("3a2a2e"), "qalampir": Color("c8401e")}
const INK := {"yad": Color("b4ee6a"), "moy": Color("ffc96a"), "smola": Color("d9cbd2"), "qalampir": Color("ff9c74")}      # слова над головой
const FROM := {"spear": 0.66, "staff": 0.62, "mace": 0.5, "axe": 0.45, "chekan": 0.5, "halberd": 0.55, "warhammer": 0.5, "gurz": 0.5, "baktra": 0.45, "whip": 0.35, "sickle": 0.35}
const U := 1.5
const BLOTS := [[-7.0, -40.0, 4.5], [5.0, -33.0, 6.0], [-3.0, -24.0, 4.5], [9.0, -45.0, 3.0], [1.0, -60.0, 4.5], [-9.0, -30.0, 3.0]]

static var bits: Array = []       # капли и брызги: {at, v, t, life, col, s, floor}
static var puffs: Array = []      # облака перца: {at, t}
static var flares: Array = []     # огонь на враге, которого поджёг друг: {e, t}
static var _pics := {}


static func clear() -> void:
	bits = []
	puffs = []
	flares = []


# ---------- клинок ----------

# n×n, ладонь в середине, клинок смотрит под углом a
static func dab(im: Image, a: float, name: String, k: String) -> Image:
	var out: Image = im.duplicate()
	if out.is_compressed():
		out.decompress()
	out.convert(Image.FORMAT_RGBA8)
	var n := out.get_width()
	var box := out.get_used_rect()
	var mid := Vector2(n, out.get_height()) * 0.5
	var dir := Vector2.from_angle(a)
	var top := 0.0
	for p: Vector2 in [box.position, box.end, Vector2(box.position.x, box.end.y), Vector2(box.end.x, box.position.y)]:
		top = maxf(top, (p - mid).dot(dir))
	var base: String = name.get_slice("_", 1) if name.get_slice("_", 0) in ["wood", "stone", "copper"] else name
	var from: float = maxf(top * float(FROM.get(base, 0.34)), 5.0)
	var hue: Color = HUE[k]
	var dark := hue.darkened(0.45)
	var pale := hue.lightened(0.28)
	var wet := hue.lightened(0.62)
	var dry := k == "qalampir"
	for y in range(box.position.y, box.end.y):
		var vy := y + 0.5 - mid.y
		for x in range(box.position.x, box.end.x):
			var vx := x + 0.5 - mid.x
			var u := vx * dir.x + vy * dir.y
			if u < from:
				continue
			var q := out.get_pixel(x, y)
			if q.a < 0.5 or q.v < 0.2:      # контур остаётся
				continue
			var w := posmod(int(u * 2.0) * 7 + int(vx * dir.y - vy * dir.x + 40.0) * 3, 11)      # потёки идут вдоль клинка неровно
			if u < from + 4.0 and w < 6 or w == 0:
				continue
			var c := dark.lerp(pale, smoothstep(0.25, 0.95, q.v))
			if q.v > 0.8 and w % 4 == 1:
				c = wet      # мокрый блик
			if dry:
				c = q.lerp(c, 0.85 if w % 2 == 0 else 0.4)      # перец сухой: лежит крупой
			out.set_pixel(x, y, Color(c, q.a))
	return out


# поверх уже нарисованного оружия: капли или огонь. at — ладонь, tip — остриё
static func over(c: CanvasItem, at: Vector2, tip: Vector2, coat: Dictionary, t: float) -> void:
	var way := tip - at
	if way.length() < 12.0:
		return
	if coat["lit"]:
		var long := way.length()
		var n := clampi(int(long / 9.0), 3, 9)
		c.draw_line(at + way * 0.4, tip, Color(1.0, 0.55, 0.15, 0.35), 9.0)
		for i in n:
			var u := lerpf(0.42, 1.0, float(i) / float(n - 1))
			_tongue(c, at + way * u, 0.5 + 0.22 * sin(t * 11.0 + i * 2.1) + 0.18 * u, int(t * 14.0 + i * 3) % 8)
		return
	if coat["k"] == "qalampir":
		for i in 3:
			var ph := fposmod(t * 0.7 + i * 0.37, 1.0)
			_dot(c, at + way * (0.5 + 0.18 * i) + Vector2(sin(ph * 6.0 + i) * 4.0, 4.0 + ph * 12.0), 1.5, Color(HUE["qalampir"].lightened(0.2), 1.0 - ph))
		return
	var slow: float = {"yad": 0.9, "moy": 0.8, "smola": 0.45}[coat["k"]]
	for i in 3:
		var ph := fposmod(t * slow + i * 0.37, 1.0)
		var from := at + way * (0.5 + 0.23 * i)
		var hue: Color = HUE[coat["k"]]
		var drop := from + Vector2(0, 3.0 + 26.0 * ph * ph)
		if coat["k"] == "smola" and ph < 0.7:      # смола тянется нитью
			c.draw_line(from, drop, hue.darkened(0.25), 1.5)
		_dot(c, drop, 3.0 if ph < 0.85 else 1.5, hue.darkened(0.2))
		_dot(c, drop + Vector2(-0.75, -1.5), 1.5, hue.lightened(0.5))


static func _tongue(c: CanvasItem, at: Vector2, k: float, f: int) -> void:
	var t: Texture2D = Pix.tex("flame", f)
	var s := t.get_size() * U * k
	c.draw_texture_rect(t, Rect2((at + Vector2(-s.x * 0.5, 4.0 - s.y)).round(), s), false, Color(1.0, 0.82, 0.62))


static func _dot(c: CanvasItem, at: Vector2, s: float, col: Color) -> void:
	c.draw_rect(Rect2((at / U).round() * U - Vector2(s, s) * 0.5, Vector2(s, s)), col)


# ---------- враг ----------

static func _bit(at: Vector2, v: Vector2, life: float, col: Color, s: float, floor_y: float) -> void:
	if bits.size() < 220:
		bits.append({"at": at, "v": v, "t": 0.0, "life": life, "col": col, "s": s, "floor": floor_y})


static func splash(g, e, k: String) -> void:
	var hue: Color = HUE[k]
	for i in 12 if k != "qalampir" else 22:
		var a := randf() * TAU
		var v := Vector2(cos(a), sin(a) * 0.7 - 0.5) * randf_range(40.0, 130.0)
		_bit(e.pos + Vector2(randf_range(-8, 8), randf_range(-56, -30)), v, randf_range(0.35, 0.75), hue.lightened(randf_range(-0.1, 0.35)) if k != "smola" else hue.lightened(randf_range(0.0, 0.22)), [1.5, 3.0, 3.0, 4.5][randi() % 4] if k != "qalampir" else 1.5, e.pos.y + randf_range(-4, 6))


# яд укусил
static func pang(_g, e) -> void:
	for i in 6:
		_bit(e.pos + Vector2(randf_range(-10, 10), randf_range(-58, -34)), Vector2(randf_range(-26, 26), randf_range(-70, -30)), 0.6, HUE["yad"].lightened(randf_range(0.0, 0.4)), 3.0, e.pos.y)


static func cloud(g, at: Vector2) -> void:
	puffs.append({"at": at, "t": 0.0})
	g._sfx("fire_hit", at, 0.0)
	g._sfx("hit_smoke", at, -2.0)


static func flare(e) -> void:
	flares = flares.filter(func(q): return not is_same(q["e"], e))
	flares.append({"e": e, "t": 2.4})


static func step(dt: float) -> void:
	for q in bits:
		q["t"] += dt
		if q["at"].y < q["floor"]:
			q["v"].y += 320.0 * dt
			q["at"] += q["v"] * dt
	bits = bits.filter(func(q): return q["t"] < q["life"])
	for q in puffs:
		q["t"] += dt
	puffs = puffs.filter(func(q): return q["t"] < 1.3)
	for q in flares:
		q["t"] -= dt
	flares = flares.filter(func(q): return q["t"] > 0.0 and not q["e"].dead)


# снаряд со смазкой: крашеный наконечник и след, а горящий летит с огнём
static func shot(g, c: CanvasItem, p: Dictionary, pos: Vector2, dir: Vector2) -> void:
	var q = p["runes"].get("coat") if p.has("runes") else null
	if not q is Array:
		return
	if q[1]:
		c.draw_line(pos - dir * 40.0, pos, Color(1.0, 0.5, 0.15, 0.4), 8.0)
		for i in 4:
			_tongue(c, pos - dir * i * 9.0, 0.62 - i * 0.12, int(g.time * 16.0 + i * 3) % 8)
		return
	var hue: Color = HUE[q[0]].lightened(0.15)
	c.draw_line(pos - dir * 46.0, pos - dir * 8.0, Color(hue, 0.35), 3.0)
	c.draw_line(pos - dir * 5.0, pos + dir * 8.0, hue, 6.0)
	_dot(c, pos + dir * 3.0 + Vector2(0, -1.5), 1.5, hue.lightened(0.6))


# лужица смолы под ногами: рисуется под людьми
static func low(g, c: CanvasItem, marks: Array) -> void:
	for q in marks:
		if q["k"] != "smola" or q["e"].dead or not g._in_view(q["e"].pos, 40.0):
			continue
		var a: float = clampf(float(q["t"]), 0.0, 1.0)
		c.draw_set_transform(q["e"].pos + Vector2(0, -2), 0.0, Vector2(1.0, 0.45))
		c.draw_circle(Vector2.ZERO, 25.0, Color(0.10, 0.07, 0.08, 0.75 * a))
		c.draw_circle(Vector2(11, 7), 15.0, Color(0.10, 0.07, 0.08, 0.75 * a))
		c.draw_arc(Vector2(-4, -4), 14.0, 3.7, 5.0, 8, Color(0.75, 0.68, 0.72, 0.5 * a), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw(g, c: CanvasItem, marks: Array) -> void:
	for q in marks:
		var e = q["e"]
		if e.dead or not g._in_view(e.pos, 80.0):
			continue
		var tall: float = 1.0 if not e.job.get("big", false) else 2.2
		var t: float = g.time + e.pos.x * 0.0 + float(q["born"])
		match q["k"]:
			"yad":      # пузыри поднимаются и лопаются
				for i in 5:
					var ph := fposmod(t * 0.8 + i * 0.21, 1.0)
					var at: Vector2 = e.pos + Vector2(sin(i * 2.4 + ph * 3.0) * 13.0, -26.0 * tall - ph * 46.0 * tall)
					var r := (2.0 + 2.5 * ph) if ph < 0.88 else 5.5
					c.draw_circle(at, r + 1.5, Color(HUE["yad"].darkened(0.6), 0.8 * (1.0 - ph * 0.5)))
					c.draw_circle(at, r, Color(HUE["yad"].lightened(0.15), 0.9 if ph < 0.88 else 0.25))
					_dot(c, at + Vector2(-1.0, -1.5), 1.5, Color(0.93, 1.0, 0.8, 0.9))
			"moy", "smola":      # стекает с плеч
				var hue: Color = HUE[q["k"]]
				for q2: Array in BLOTS:      # кляксы на плечах, груди и шапке
					var at: Vector2 = e.pos + Vector2(q2[0] * (1.0 if cos(e.face) >= 0.0 else -1.0), q2[1] * tall)
					var w: float = q2[2]
					c.draw_rect(Rect2((at / U).round() * U - Vector2(w, w * 0.5), Vector2(w * 2.0, w)), hue.darkened(0.3))
					c.draw_rect(Rect2((at / U).round() * U - Vector2(w * 0.5, w * 0.5 + 1.5), Vector2(w, w + 3.0)), hue.darkened(0.3))
					c.draw_rect(Rect2((at / U).round() * U - Vector2(w * 0.5, w * 0.5), Vector2(w, w * 0.7)), hue)
					_dot(c, at + Vector2(-w * 0.5, -w * 0.3), 1.5, hue.lightened(0.6))
				for i in 3:
					var ph := fposmod(t * (0.9 if q["k"] == "moy" else 0.45) + i * 0.37, 1.0)
					var from: Vector2 = e.pos + Vector2(BLOTS[i][0] * (1.0 if cos(e.face) >= 0.0 else -1.0), BLOTS[i][1] * tall + 3.0)
					var fall := from + Vector2(0, 32.0 * ph * ph)
					if q["k"] == "smola" and ph < 0.75:
						c.draw_line(from.round(), fall.round(), hue.darkened(0.2), 1.5)
					_dot(c, fall, 3.0, hue.darkened(0.15))
			"qalampir":      # красная пыль у лица и чих толчками
				var ph := fposmod(float(g.time) * 1.7, 1.0)
				var head: Vector2 = e.pos + Vector2(0, -56.0 * tall)
				for i in 6:      # осело на лице и вороте
					_dot(c, head + Vector2(-9.0 + i * 3.6, 6.0 + (i * 7) % 5 * 2.0), 3.0, HUE["qalampir"].lightened(0.1 * (i % 3)))
				for i in 11:
					var a: float = (0.0 if cos(e.face) >= 0.0 else PI) + (i - 5) * 0.17
					var far := 12.0 + 40.0 * (1.0 - (1.0 - ph) * (1.0 - ph)) + (i % 3) * 5.0
					var at: Vector2 = head + Vector2(0, 6) + Vector2.from_angle(a) * far
					c.draw_circle(at, 4.5 + 5.0 * ph, Color(HUE["qalampir"].darkened(0.45), 0.55 * (1.0 - ph)))
					c.draw_circle(at, 3.0 + 4.0 * ph, Color(HUE["qalampir"].lightened(0.2 + 0.14 * (i % 3)), 0.95 * (1.0 - ph)))
	for q in flares:
		_tongue(c, q["e"].pos + Vector2(-6, -6), 1.0, int(g.time * 14.0) % 8)
		_tongue(c, q["e"].pos + Vector2(8, -18), 0.8, int(g.time * 14.0 + 4) % 8)
	for q in bits:
		_dot(c, q["at"], q["s"], Color(q["col"], minf(1.0, (q["life"] - q["t"]) * 5.0)))
	for q in puffs:
		var u: float = q["t"] / 1.3
		var grow := 1.0 - pow(1.0 - minf(1.0, u * 1.6), 3.0)
		for i in 22:
			var a := i * 2.399
			var r := (16.0 + 100.0 * fposmod(i * 0.618, 1.0)) * grow
			var at: Vector2 = q["at"] + Vector2(cos(a) * r, sin(a) * r * 0.6 - 34.0 - 26.0 * u)
			var s := (7.0 + 6.0 * fposmod(i * 0.37, 1.0)) * (0.6 + 0.6 * grow)
			c.draw_circle(at, s, Color(HUE["qalampir"].lightened(0.1 + 0.25 * fposmod(i * 0.53, 1.0)), 0.62 * (1.0 - u * u)))


# ---------- флакон на экране ----------

const FLASK := ["...kkk...", "...kck...", "...kkk...", "...kgk...", "..kgggk..", ".kglllgk.", "kgllwllgk", "kgllllllk", "kglllllgk", "kgllllldk", ".kddddDk.", "..kkkkk.."]


static func flask(k: String) -> Texture2D:
	if not _pics.has(k):
		var hue: Color = HUE[k]
		var ink := {"k": Color("1a1626"), "c": Color("b98a54"), "g": Color("a9c4c4"), "l": hue.lightened(0.05), "w": hue.lightened(0.6), "d": hue.darkened(0.3), "D": hue.darkened(0.45)}
		var im := Image.create(9, FLASK.size(), false, Image.FORMAT_RGBA8)
		for y in FLASK.size():
			for x in 9:
				if FLASK[y][x] != ".":
					im.set_pixel(x, y, ink[FLASK[y][x]])
		_pics[k] = ImageTexture.create_from_image(im)
	return _pics[k]


static func icon(c: CanvasItem, k: String, mid: Vector2, s := 2.0, a := 1.0) -> void:
	var t := flask(k)
	var z := t.get_size() * s
	c.draw_texture_rect(t, Rect2((mid - z * 0.5).round(), z), false, Color(1, 1, 1, a))


# внизу слева, над полоской тепла: что на клинке и сколько ударов осталось; держишь клавишу — все флаконы
static func hud(g, c: CanvasItem, O) -> void:
	var V = g.Vitals
	var y := 618.0
	if O.held >= O.HOLD or O.on():
		V.shade(c, Vector2(100, y - 12), Vector2(170, 60), 0.5)
		var i := 0
		for k in O.ORDER:
			var n: int = O.have(k)
			var at := Vector2(28 + i * 46, y - 6)
			icon(c, k, at, 3.0 if k == O.pick else 2.0, 1.0 if n > 0 else 0.35)
			V.text(c, at + Vector2(8, 16), str(n), 13)
			i += 1
		V.text(c, Vector2(16, y - 34), "%s: %s" % [O.LIST[O.pick]["name"], O.LIST[O.pick]["tip"]], 14)
		return
	var w: String = g.runes.held(g)
	if O.coat.has(w):
		var q: Array = O.coat[w]
		icon(c, q[0], Vector2(26, y), 2.0)
		var lit: bool = O.burning(g)
		V.row(c, y, "%d" % int(q[1]), float(q[1]) / O.STROKES if not lit else O.lit / float(O.LIT.get(q[0], 1.0)), HUE[q[0]].lightened(0.25) if not lit else Color("ff9a3a"))
	elif O.have(O.pick) > 0:
		icon(c, O.pick, Vector2(26, y), 2.0, 0.75)
		V.text(c, Vector2(42, y + 6), "%d  %s" % [O.have(O.pick), g.Opt.say("{смазка}", false)], 13)


# мажет: оружие стоит в левой руке, правая водит по нему ветошью (те же кадры, где вор чистит ствол). Стрелы мажет по одной
static func rub(g, c: CanvasItem, hand: Vector2, k: String, u: float) -> void:
	var h = g.hero
	var side := 1.0 if cos(h.face) >= -0.01 else -1.0
	var left: Vector2 = g.Feats.Art.other(g, hand)
	var a := -PI / 2.0 + (0.36 if g._weapon_def()["kind"] == "melee" else 0.7) * side
	var hue: Color = HUE[k]
	var d: Dictionary = g._weapon_def()
	if String(d["kind"]) in g.Oils.BOWS:
		var way := Vector2.from_angle(a)
		var foot := left - way * 8.0
		var top := left + way * 34.0
		c.draw_line(foot, top, Color("1a1626"), 5.0)
		c.draw_line(foot, top, Color("d8c8a0"), 2.0)
		for n in 2:
			c.draw_line(foot + way * (2.0 + n * 4.0), foot + way * (n * 4.0 - 3.0) + Vector2(5, 0), Color("c8503a"), 2.0)
			c.draw_line(foot + way * (2.0 + n * 4.0), foot + way * (n * 4.0 - 3.0) - Vector2(5, 0), Color("c8503a"), 2.0)
		c.draw_colored_polygon(PackedVector2Array([top - way * 2.0 + Vector2(-5, 0), top + way * 9.0, top - way * 2.0 + Vector2(5, 0)]), hue if u > 0.4 else Color("c8d4e4"))
		Pix.fist(c, left, Color("e6a16c"))
	else:
		Pix.held(c, String(d["spr"]), left, a, Color("e6a16c"), 12.0 if d["spr"] in ["spear", "staff"] else -1.0)
	var at := left + Vector2.from_angle(a) * maxf(4.0, (left.y - hand.y) * 1.05 + 5.0)
	c.draw_rect(Rect2((at + Vector2(-7.5, -6)).round(), Vector2(15, 12)), Color("1a1626"))
	c.draw_rect(Rect2((at + Vector2(-6, -4.5)).round(), Vector2(12, 9)), Color("e0d0b0").lerp(hue, 0.35))
	c.draw_rect(Rect2((at + Vector2(-6, 0)).round(), Vector2(12, 4.5)), hue)
	c.draw_rect(Rect2((at + Vector2(-3, -3)).round(), Vector2(3, 1.5)), Color("fff4dc"))
	Pix.fist(c, at + Vector2(0, 6), Color("e6a16c"))
	if int(g.time * 30.0) % 4 == 0:
		_bit(at + Vector2(randf_range(-4, 4), 6), Vector2(randf_range(-14, 14), 10), 0.45, hue.lightened(0.15), 3.0 if k != "qalampir" else 1.5, h.pos.y + 4.0)
