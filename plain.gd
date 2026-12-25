extends RefCounted
const Dishes := preload("res://dishes.gd")
const LINE := preload("res://robe_art.gd")
# Простая одежда: дехканин, водонос, купец, дервиш. Пользы от неё одна: в своих местах вора узнают и замечают не все.
# Ни защиты, ни шума, ни прибавок нет. Работает, пока сверху не надета броня или чапан и пока в этой одежде за тобой не гнались.
# Наряды записаны в Dress.SETS (from: "shop"), краски тканей в tools/plain_dye.py, здесь правила и детали поверх ткани.
const KINDS := {
	"farmer": {"who": "дехканина", "places": ["village", "home", "mahalla"], "at": "Кишлак, махалля, свой квартал", "price": 25},
	"water": {"who": "водоноса", "places": ["craft", "slums", "observatory"], "at": "Мастера, трущобы, обсерватория", "price": 30},
	"trader": {"who": "купца", "places": ["bazaar", "caravan", "rich"], "at": "Базар, караван-сарай, богатый квартал", "price": 60},
	"dervish": {"who": "дервиша", "places": ["registan", "shahizinda", "gur", "bibi", "oldgrave"], "at": "Регистан, мавзолеи, кладбище", "price": 40},
}
const PASS := 6                  # столько людей из десяти примут за своего
const CLOSE := 62.0              # вплотную лицо видно всем
const MEMORY := 2                # столько дней помнят одежду, в которой гнались
static var _was := ""


static func here(g) -> String:
	if g.town == null or g.houses.on:
		return ""
	return String(g.town.cells[g.town.cell_at(g.hero.pos)]["id"])


static func marked(g, id: String) -> bool:
	return g.day_n < int(g.dress.marks.get(id, -9))


# вор сейчас похож на своего в этом месте
static func fits(g, place := "") -> bool:
	var id: String = g.dress.on
	if g.worn.get("body", "") == "uniform" and not g.Mask.on and not g.hero.burned:      # одежда с тела (taken.gd)
		return preload("res://taken.gd").fits(g, here(g) if place == "" else place)
	if not KINDS.has(id) or String(g.worn.get("body", "")) != "" or g.Mask.on or marked(g, id):
		return false
	return (here(g) if place == "" else place) in KINDS[id]["places"]


# этот человек принял вора за своего: не присматривается и не поднимает тревогу на вид
static func fooled(g, e) -> bool:
	if g.wanted or e.gang or e.state == "chase" or not fits(g) or g._crime_now() or g._trespass():
		return false
	return share(e) and e.pos.distance_to(g.hero.pos) > CLOSE


static func share(e) -> bool:
	return hash(e.get_instance_id()) % 10 < PASS


# погнались: одежду запомнили
static func spot(g) -> void:
	var id: String = g.dress.on
	if not KINDS.has(id) or marked(g, id) or String(g.worn.get("body", "")) != "" or g.net.swapped:
		return
	g.dress.marks[id] = g.day_n + MEMORY
	g._say("Одежду %s запомнили на %d дня. Смени её дома, в сундучке." % [KINDS[id]["who"], MEMORY], 4.0)


static func tick(g) -> void:
	var id := here(g)
	var on: String = g.dress.coat if g.worn["body"] == "uniform" else g.dress.on
	var now: String = id + "/" + on if id != "" and fits(g) else ""
	if now != _was:
		_was = now
		if now != "" and g._crime_now() == false:
			g._float("Тут ты сойдёшь за " + String((KINDS if KINDS.has(on) and g.worn["body"] != "uniform" else preload("res://taken.gd").KINDS)[on]["who"]), g.hero.pos + Vector2(-90, -128), Color("cfe8ff"))


static func note(g, id: String) -> String:
	return "Одежду запомнили, дай ей отлежаться" if marked(g, id) else String(KINDS[id]["at"])


static func buy(g, id: String) -> bool:
	if id in g.dress.bought:
		g._say("Такая одежда у тебя уже есть.", 3.0)
		return false
	g.dress.bought.append(id)
	g._say("Одежда %s ждёт дома в сундучке. %s: там тебя узнаёт меньше людей." % [KINDS[id]["who"], KINDS[id]["at"]], 5.0)
	return true


# ---------- детали поверх ткани: полосы, заплаты, бурдюк ----------

# raw — голый вор до перекраски: по шарфу и волосам видно, где шея и куда наклонён
static func paint(art: Image, raw: Image, x0: int, y0: int, id: String, dir: String, part: int, robe: Image, twist: bool) -> void:
	if not KINDS.has(id) and not LINE.INKS.has(id) or part == 2:
		return
	var w := art.get_width()
	var h := art.get_height()
	var neck := Vector2.ZERO
	var hair := Vector2.ZERO
	var band: Array[Vector2] = []
	var b := 0
	for y in h:
		for x in w:
			var c := raw.get_pixel(x0 + x, y0 + y)
			if c.a < 0.5:
				continue
			if c.h > 0.46 and c.h < 0.53 and c.s > 0.6 and c.v > 0.45:
				band.append(Vector2(x, y))
			elif c.v > 0.12 and c.v < 0.34 and (c.h > 0.88 or c.h < 0.03) and c.s < 0.6:
				hair += Vector2(x, y)
				b += 1
	if band.size() < 4 or b < 10:
		return
	hair /= b
	# конец шарфа летит за вором, шея там, где шарф ближе к голове
	band.sort_custom(func(p, q): return p.distance_squared_to(hair) < q.distance_squared_to(hair))
	band.resize(mini(band.size(), 16))
	for p in band:
		neck += p
	neck /= band.size()
	var axis := (neck - hair).normalized()
	if LINE.INKS.has(id):      # халат с верёвки: тот же узор, что сох на палке
		_robe(art, robe, x0, y0, func(p: Vector2i, c: Color) -> Color:
			return LINE.weave(id, p.x - int(neck.x), p.y - int(neck.y), c))
		return
	match id:
		"trader":      # бекасам: полосы вдоль халата
			_robe(art, robe, x0, y0, func(p: Vector2i, c: Color) -> Color:
				var k := posmod(p.x - int(neck.x), 6)
				if k == 0: return c.lerp(Color("f0b848"), 0.62)
				if k == 3: return c.lerp(Color("3fa08a"), 0.55)
				return c)
		"dervish":     # хирка из лоскутов
			var bits := [Color("a8583c"), Color("4f7a6c"), Color("c09a4c"), Color("6a5a7c"), Color("d8c89c")]
			_robe(art, robe, x0, y0, func(p: Vector2i, c: Color) -> Color:
				var q := p - Vector2i(neck) + Vector2i(60, 60)
				var cell := Vector2i(q.x / 5, q.y / 5)
				var n := hash(cell * 31) % 7
				if n >= 5: return c
				if q.x % 5 == 4 or q.y % 5 == 4: return c.darkened(0.3) if (q.x + q.y) % 2 else c
				return c.lerp(bits[n], 0.62))
		"water":
			if not twist:
				_skin(art, neck, axis, dir)


# чалма дервиша без пера и камня: торчащее стереть, остальное закрасить тканью
static func unplume(art: Image, over: Image, x0: int, y0: int) -> void:
	if over == null:
		return
	var cloth: Array[Vector2i] = []
	var odd: Array[Vector2i] = []
	var all: Array[Vector2i] = []
	for y in art.get_height():
		for x in art.get_width():
			var c := over.get_pixel(x0 + x, y0 + y)
			if c.a < 0.5:
				continue
			var p := Vector2i(x, y)
			all.append(p)
			if c.v > 0.95 and c.s < 0.12 or c.s > 0.36 and c.v > 0.42:
				odd.append(p)
			elif c.v > 0.66 and c.s < 0.2:
				cloth.append(p)
	if cloth.size() < 20:
		return
	var o := Vector2.ZERO
	for p in cloth:
		o += Vector2(p)
	o /= cloth.size()
	var far: Array = cloth.map(func(p): return Vector2(p).distance_to(o))
	far.sort()
	var r: float = far[int(far.size() * 0.93)] + 2.0
	for p in odd:
		for k in range(1, 9):
			var q := Vector2i((Vector2(p) + (o - Vector2(p)).normalized() * k + Vector2(0, 0)).round())
			if q in cloth:
				art.set_pixelv(p, art.get_pixelv(q))
				break
			q = p + Vector2i(k if p.x <= o.x else -k, 0)
			if q in cloth:
				art.set_pixelv(p, art.get_pixelv(q))
				break
	for p in all:
		if Vector2(p).distance_to(o) > r and p.y < o.y + 3.0:
			art.set_pixelv(p, Color(0, 0, 0, 0))


static func _robe(art: Image, robe: Image, x0: int, y0: int, ink: Callable) -> void:
	if robe == null:
		return
	for y in art.get_height():
		for x in art.get_width():
			var c := robe.get_pixel(x0 + x, y0 + y)
			if c.a > 0.5 and c.v > 0.30 and c.h > 0.42 and c.h < 0.62 and c.s > 0.25 and not (c.s > 0.6 and c.v > 0.62):
				var at := Vector2i(x, y)
				art.set_pixelv(at, ink.call(at, art.get_pixelv(at)))


# бурдюк за спиной на ремне
static func _skin(art: Image, neck: Vector2, axis: Vector2, dir: String) -> void:
	var back := Vector2(-axis.y, axis.x)
	var o := neck + axis * 9.0
	var rx := 6.6
	match dir:
		"down": o += back * 8.0; rx = 4.6
		"se": o += back * 8.5; rx = 4.8
		"right": o += back * 7.5; rx = 4.8
		"ne": o += back * 3.0; rx = 6.0
	var ry := 7.4
	var behind := dir in ["down", "se", "right"]
	if behind:      # прижать к спине
		for k in 9:
			var q := Vector2i((o - back * (rx - 1.5)).round())
			if q.x >= 0 and q.y >= 0 and q.x < art.get_width() and q.y < art.get_height() and art.get_pixelv(q).a > 0.5:
				break
			o -= back
	var ink := [Color("241a24"), Color("5c3a28"), Color("80543a"), Color("a87850"), Color("d0a878")]
	for y in range(-11, 11):
		for x in range(-9, 10):
			var q := Vector2i((o + Vector2(x, y)).round())
			if q.x < 0 or q.y < 0 or q.x >= art.get_width() or q.y >= art.get_height():
				continue
			var d := Vector2(q) - o
			var u := d.dot(back) / rx
			var v := d.dot(axis) / ry
			var r := Vector2(u, v).length()
			var spout := absf(d.dot(back)) < 1.6 and v < -0.8 and v > -1.35      # завязанное горло
			if r > 1.0 and not spout:
				continue
			if behind and art.get_pixelv(q).a > 0.5 and u < 0.35:
				continue
			var k := 0 if r > 0.84 and not spout else (3 if u + v < -0.5 else (2 if u + v < 0.35 else 1))
			if k == 3 and r < 0.55 and u + v < -0.6: k = 4
			if spout: k = 4 if v > -1.05 else 1
			art.set_pixelv(q, ink[k])
	if dir in ["down", "se"]:      # ремень через грудь
		for i in range(0, 13):
			var q := Vector2i((neck + axis * (2.0 + i * 0.8) + back * (-6.0 + i * 1.0)).round())
			if q.x >= 0 and q.y >= 0 and q.x < art.get_width() and q.y < art.get_height() and art.get_pixelv(q).a > 0.5:
				art.set_pixelv(q, Color("4a2e22"))


# бурдюк отдельно: для прилавка (needs.gd)
static func bag() -> Image:
	var im := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	_skin(im, Vector2(12, 4), Vector2(0, 1), "up")
	return im.get_region(im.get_used_rect())


# вид на прилавке: одна одежда, без вора; крашеные точки и есть ткань
static func icon(id: String) -> Image:
	var H3 = load("res://hero3d.gd")
	var D = load("res://dress.gd")
	var fr: Array = H3.frame(D.style(id, "", false), "down", "breathe", 0)
	var raw: Array = H3.frame("hero", "down", "breathe", 0)
	if fr.is_empty() or raw.is_empty():
		return null
	var im: Image = fr[0].duplicate()
	for y in im.get_height():
		for x in im.get_width():
			if y < 26 or y > 50 or im.get_pixel(x, y).is_equal_approx(raw[0].get_pixel(x, y)):
				im.set_pixel(x, y, Color(0, 0, 0, 0))
	var rim: Image = im.duplicate()
	for y in range(1, im.get_height() - 1):
		for x in range(1, im.get_width() - 1):
			if im.get_pixel(x, y).a < 0.5:
				for s: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if im.get_pixelv(Vector2i(x, y) + s).a > 0.5:
						rim.set_pixel(x, y, Color("1e1628"))
						break
	return rim.get_region(rim.get_used_rect())
