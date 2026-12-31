extends RefCounted
# Броня вора: правила и вид. Базовые слои одежды сняты в Blender (кожа, пластины, чапан), здесь их перекрашиваем
# и дорисовываем то, чем броня отличается: кольца, шипы, зеркала, карманы, мех, войлок.
# Надевается на тело (worn.body). Новая броня: строка в KINDS и в CLOTHES (game.gd), имя в WORN (net.gd, только в конец).
static func _pix():
	return load("res://pix.gd")      # pix.gd сам зовёт этот файл

# base — с какого слоя шьём, ramp — краски от тени к свету, plate — раз во сколько секунд броня съедает 1 урон (0 нет),
# heart — лишнее сердце, speed — ход, dodge — длина рывка и прыжка, noise — шум шагов
const KINDS := {
	"leather": {"base": "leather", "speed": 1.05},
	"lamellar": {"base": "lamellar", "plate": 18.0},
	"mail": {"base": "lamellar", "ramp": ["3a3f4c", "5a6170", "7d8795", "a9b4bf"], "heart": 1, "noise": 1.7, "legs": ["22242e", "3a3f4c", "5a6170", "8b95a2"], "boots": ["3a2a2c", "5a4038", "7a5a48", "9c7a60"], "price": 220},
	"heavy": {"base": "lamellar", "ramp": ["2b2a36", "4a4654", "77707a", "b3a893"], "heart": 1, "plate": 7.0, "speed": 0.84, "dodge": 0.62, "noise": 1.35, "legs": ["2b2a36", "4a4654", "6c6670", "948a86"], "boots": ["2b2a36", "55505c", "857c80", "c8b48a"], "price": 520},
	"black": {"base": "leather", "ramp": ["15131c", "23202e", "332f42", "4b4660"], "plate": 45.0, "noise": 0.3, "legs": ["12101a", "1d1a28", "2a2638", "3a3650"], "boots": ["0e0c14", "1a1722", "2a2634", "403a4c"], "price": 380},
	"spike": {"base": "leather", "ramp": ["2f2028", "4c3038", "6b4244", "8a5a50"], "plate": 30.0, "legs": ["241c28", "3a2c36", "544048", "6e5658"], "boots": ["241820", "3e2830", "5c3e40", "846058"], "price": 340},
	"mirror": {"base": "lamellar", "ramp": ["4a5a78", "7088a4", "a4bccc", "dcecf0"], "plate": 28.0, "legs": ["2c3a5c", "3e5480", "5a78a4", "8aa8c8"], "boots": ["4a4a60", "6c7488", "9aa8b4", "d0dce0"], "price": 460},
	"dev": {"base": "leather", "ramp": ["4a1c2c", "7a2c38", "a8443c", "cc6a48"], "plate": 16.0, "legs": ["2a1a20", "46282c", "643c36", "845444"], "boots": ["3a1420", "64242c", "8e3c38", "c87a50"], "price": 240},
	"pocket": {"base": "leather", "ramp": ["6a4a34", "8f6844", "b48a58", "d4ae78"], "legs": ["3a3428", "544a36", "70644a", "908260"], "boots": ["4a2c20", "6e4430", "925e40", "b88058"], "price": 280},
	"postin": {"base": "chapan", "ramp": ["5a3424", "8a5636", "b57c4c", "d8a870"], "speed": 0.95, "legs": ["3a2a28", "5a4038", "7a5a48", "9c7a60"], "boots": ["4a3428", "745440", "a07c5c", "d8c0a0"], "price": 110},
	"felt": {"base": "chapan", "ramp": ["8c7c70", "b8a994", "dccfb8", "f4ead6"], "plate": 24.0, "legs": ["5a3a34", "7e4c40", "a05c48", "bc7858"], "boots": ["7a6a5c", "a49280", "ccbca4", "ece0cc"], "price": 180},
}
const NEW := ["mail", "heavy", "black", "spike", "mirror", "dev", "pocket", "felt", "postin"]
const POCKETS := 5               # столько вещей влезает сверх обычного
const DAZZLE := 9.0              # раз во сколько секунд зеркало слепит
const THORN := 1.1               # один и тот же враг колется не чаще
# сколько ударов выдержит. Порванная не пропадает, но ничего не даёт, пока не починишь (кузнец Равшан или свой горн)
const LIFE := {"leather": 30, "lamellar": 45, "mail": 50, "heavy": 90, "black": 28, "spike": 36, "mirror": 36, "dev": 70, "pocket": 26, "felt": 30, "postin": 30}

const Made := preload("res://made.gd")

static var hides := 0            # шкуры дэва
static var pick := "mail"        # что сейчас на стойке в логове
static var shine := 0.0          # до следующей вспышки
static var cool := 0.0
static var pricked := {}
static var dents := {}           # броня -> сколько ударов уже приняла


static func base(id: String) -> String:
	return KINDS[id]["base"] if KINDS.has(id) else id


static func on(g) -> String:
	var b := String(g.worn.get("body", ""))
	return b if KINDS.has(b) and not broken(b) else ""


# прочность с нуля: своя ковка бывает крепче (made.gd)
static func top(id: String) -> int:
	return Made.more(int(LIFE.get(id, 0)), int(Made.suits.get(id, 0)))


static func left(id: String) -> int:
	return maxi(0, top(id) - int(dents.get(id, 0)))


static func broken(id: String) -> bool:
	return LIFE.has(id) and left(id) <= 0


# 0..1, меньше нуля — это не броня
static func life(id: String) -> float:
	return float(left(id)) / float(top(id)) if LIFE.has(id) else -1.0


# каждый удар, дошедший до брони, её портит
static func scuff(g) -> void:
	var id := on(g)
	if id == "" or g.lvl.key == "school":
		return
	if left(id) > 1:
		dents[id] = int(dents.get(id, 0)) + 1
		return
	fit(g, id, "")
	dents[id] = top(id)
	g._sfx("hit_pierce", null, 0.0)
	g._float("Броня порвалась!", g.hero.pos + Vector2(-70, -118), Color("ff9a7a"))
	g._say("%s: порвалась. Починит кузнец Равшан или твой горн." % String(g.CLOTHES[id]["name"]), 5.0)


static func mend(g, id: String) -> void:
	var was := broken(id) and String(g.worn.get("body", "")) == id
	dents.erase(id)
	if was:
		fit(g, "", id)


# что чинить: сперва то, что на плечах, потом самое битое
static func torn(g) -> String:
	var worn := String(g.worn.get("body", ""))
	if dents.has(worn):
		return worn
	var best := ""
	for id in dents:
		if (id in g.clothes_own or id in g.hero.new_clothes) and (best == "" or life(id) < life(best)):
			best = id
	return best


static func mend_price(g, id: String) -> int:
	return maxi(10, int(ceil(float(g.CLOTHES[id].get("price", 100)) * 0.35 * (1.0 - life(id)) / 5.0)) * 5)


static func val(g, key: String, plain):
	var b := on(g)
	return KINDS[b].get(key, plain) if b != "" else plain


# раз во сколько секунд броня держит удар: укрепление у наковальни считается (talents.gd)
static func plate(g) -> float:
	var b := on(g)
	return Made.plate(b, g.Talents.plate(b, KINDS[b].get("plate", 0.0))) * (1.0 - 0.12 * g._up("plate")) if b != "" else 0.0


static func restore(d) -> void:
	hides = 0
	pick = "mail"
	shine = 0.0
	pricked = {}
	dents = {}
	if d is Dictionary:
		if d.get("dents") is Dictionary:
			for id in d["dents"]:
				if LIFE.has(id) and (d["dents"][id] is float or d["dents"][id] is int) and int(d["dents"][id]) > 0:
					dents[id] = clampi(int(d["dents"][id]), 1, top(id))
		hides = clampi(int(str(d.get("hides", 0))), 0, 99)
		if str(d.get("pick", "")) in NEW:
			pick = str(d["pick"])


static func data() -> Dictionary:
	return {"hides": hides, "pick": pick, "dents": dents}


# ---------- бой ----------

# удар по вору: true — броня съела его целиком
static func soak(g, dmg: int, from: Vector2) -> bool:
	var h = g.hero
	var every: float = plate(g)
	if dmg > 0:
		scuff(g)
	if every <= 0.0 or h.armor_cd > 0.0 or dmg <= 0:
		return false
	h.armor_cd = every
	g._clash(h.pos + Vector2.UP * 40.0, (from - h.pos).angle())
	g._float("Доспех", h.pos + Vector2(-30, -90), Color("8fead8"))
	return true


# кто достал вора вблизи, тот накололся; солнце в зеркалах слепит
static func answer(g, from: Vector2) -> void:
	var id := on(g)
	if not id in ["spike", "mirror"]:
		return
	var h = g.hero
	var foe = null
	var near := 60.0
	for e in g.enemies:
		if e.dead or e.gone or g._is_civ(e):
			continue
		var d: float = e.pos.distance_to(h.pos)
		var off: float = e.pos.distance_to(from)
		if d < 130.0 and off < near:      # тот, кто бил, а не тот, кто стоит рядом
			near = off
			foe = e
	if foe == null:
		return
	if id == "spike" and foe.pos.distance_to(h.pos) < 118.0 and g.time > float(pricked.get(foe, -9.0)):
		for k in pricked.keys():
			if g.time > float(pricked[k]):
				pricked.erase(k)
		pricked[foe] = g.time + THORN
		g._float("Укололся!", foe.pos + Vector2(-40, -112), Color("ffd0a0"))
		g._sfx("hit_pierce", foe.pos, -2.0)
		g._hurt_enemy(foe, 1, (foe.pos - h.pos).normalized(), 0.45)
	elif id == "mirror":
		dazzle(g, foe)


static func sunny(g) -> bool:
	return g.air.sun > 0.45 and g.air.strength < 0.5 and g.air.outside(g, g.hero.pos)


static func dazzle(g, e) -> void:
	if shine > 0.0 or not sunny(g):
		return
	shine = DAZZLE
	e.windup = 0.0
	e.stun = maxf(e.stun, 1.5 if not e.job.has("big") else 0.5)
	g._sfx("sw_light", g.hero.pos, 2.0)
	g._flash(g.hero.pos + Vector2(0, -44), 210.0, 1.3, 0.35, Color(1.0, 0.96, 0.8))
	g.juice.star(g.hero.pos + Vector2(0, -44), 46.0, Color("fffbe0"))
	g._float("Ослеп!", e.pos + Vector2(-30, -112), Color("fff2b0"))


# каждый кадр: зеркало ловит того, кто замахнулся рядом
static func tick(g, dt: float) -> void:
	shine = maxf(0.0, shine - dt)
	if on(g) != "mirror" or shine > 0.0 or not sunny(g):
		return
	for e in g.enemies:
		if not e.dead and e.windup > 0.0 and not g._is_civ(e) and e.pos.distance_to(g.hero.pos) < 150.0:
			dazzle(g, e)
			return


static func fireproof(g) -> bool:
	if on(g) != "dev":
		return false
	if g.time > cool or g.time < cool - 1.0:      # от стрел и клинков огонь не защищает
		cool = g.time + 0.6
		g._float("Не жжёт", g.hero.pos + Vector2(-34, -92), Color("ffb070"))
	return true


# лишнее сердце: надел на вылазке — сразу, снял — сразу
static func fit(g, was: String, now: String) -> void:
	var a: int = 0 if broken(was) else KINDS.get(was, {}).get("heart", 0)
	var b: int = 0 if broken(now) else KINDS.get(now, {}).get("heart", 0)
	if g.hero == null or a == b:
		return
	g.hero.max_hp = maxi(1, g.hero.max_hp + b - a)
	g.hero.hp = clampi(g.hero.hp + maxi(0, b - a), 1, g.hero.max_hp)


# снял с прилавка или купил на улице: сразу на плечи, дома станет своей
static func take(g, id: String) -> void:
	var h = g.hero
	if not id in g.clothes_own and not id in h.new_clothes:
		h.new_clothes.append(id)
	var was := String(g.worn["body"])
	g.worn["body"] = id
	fit(g, was, id)
	h.armor_cd = 0.0
	g._sfx("rustle", null, 0.0)
	g._float("Надел: %s" % String(g.CLOTHES[id]["name"]).to_lower(), h.pos + Vector2(-70, -96), Color("cfe8ff"))
	g._say(String(g.CLOTHES[id]["use"]), 5.0)


# торговец вернул своё
static func give_back(g, id: String) -> bool:
	var h = g.hero
	if not id in h.new_clothes:
		return false
	h.new_clothes.erase(id)
	if g.worn["body"] == id:
		g.worn["body"] = ""
		fit(g, id, "")
	return true


# с побитого дэва
static func skin(g, at: Vector2) -> void:
	hides += 1
	g._float("Шкура дэва", at + Vector2(-50, -120), Color("ffb080"))
	g._say("Шкура дэва: из неё дома сошьёшь броню, которую не берёт огонь.", 5.0)


# ---------- стойка в логове ----------

static func object(g) -> Dictionary:
	var c: Dictionary = g.CLOTHES[pick]
	var own: bool = pick in g.clothes_own
	var worn: bool = g._wearing(pick)
	var need: bool = pick == "dev" and not own and hides < 1
	var o := {"kind": "suits", "pos": Vector2(706, 640), "r": 56.0, "worn": worn,
		"verb": ("снять: " if worn else "надеть: ") + String(c["name"]).to_lower() if own else ("сшить: " if pick == "dev" else "купить: ") + String(c["name"]).to_lower(),
		"info": "нужна шкура дэва" if need else (("порвалась, почини в горне" if broken(pick) else "%s · прочность %d из %d" % [c["short"], left(pick), LIFE[pick]]) if own and dents.has(pick) else String(c["short"])),
		"price": -1 if own or need else int(c["price"]),
		"act": func(): return wear(g), "keep": true, "alt": "другая броня", "alt_act": func(): return turn(g), "solid": Rect2(682, 624, 48, 18)}
	return o


static func turn(g) -> bool:
	pick = NEW[(NEW.find(pick) + 1) % NEW.size()]
	g._sfx("rustle", null, -4.0)
	g._lair_say("%s. %s" % [g.CLOTHES[pick]["name"], g.CLOTHES[pick]["use"]])
	return true


static func wear(g) -> bool:
	if pick == "dev" and not pick in g.clothes_own:
		if hides < 1:
			g._lair_say("Нужна шкура дэва: он приходит в город ночью и живёт в подземелье.")
			return false
		if g._cloth_activate(pick):
			hides -= 1
			g._save()
			return true
		return false
	return g._cloth_activate(pick)


static func draw_stand(g, c: CanvasItem, p: Vector2) -> void:
	_pix().shadow(c, p + Vector2(0, -2), 26.0, 0.45)
	c.draw_rect(Rect2(p.x - 20, p.y - 6, 40, 6), Color("4a2c1a"))
	c.draw_rect(Rect2(p.x - 3, p.y - 92, 6, 88), Color("6b4226"))
	c.draw_rect(Rect2(p.x - 25, p.y - 82, 50, 6), Color("8a5a32"))
	var t: Texture2D = _pix().tex("c_" + pick, 0)
	var s: Vector2 = t.get_size() * 2.0
	c.draw_texture_rect(t, Rect2((p + Vector2(-s.x * 0.5, -86)).round(), s), false, Color.WHITE if pick in g.clothes_own else Color(0.62, 0.66, 0.78))


# ---------- вид ----------

static var _ramps := {}
static func _ramp(id: String) -> Array:
	if not _ramps.has(id):
		_ramps[id] = Array(KINDS[id]["ramp"]).map(func(h): return Color(h))
	return _ramps[id]


# точка ткани этого слоя, а не кушак, шарф или обводка
static func _cloth(b: String, c: Color) -> bool:
	if c.a < 0.5 or c.v < 0.30:
		return false
	match b:
		"leather": return c.h > 0.015 and c.h < 0.095 and c.s > 0.3 and c.s < 0.78
		"lamellar": return c.h > 0.4 and c.h < 0.72 and c.s < 0.42
	return c.h > 0.42 and c.h < 0.62 and c.s > 0.25


# art — вор уже в базовой одежде, over — слой одежды; part 2 — одни ноги
static func paint(art: Image, over: Image, x0: int, y0: int, id: String, dir: String, part: int) -> void:
	if not KINDS.has(id) or not KINDS[id].has("ramp"):
		return
	var w := art.get_width()
	var h := art.get_height()
	var ramp := _ramp(id)
	var b := base(id)
	var spots: Array[Vector2i] = []
	var lo := Vector2i(w, h)
	var hi := Vector2i(-1, -1)
	for y in h:
		for x in w:
			var c := over.get_pixel(x0 + x, y0 + y)
			if not _cloth(b, c) or art.get_pixel(x, y).a < 0.5:
				continue
			spots.append(Vector2i(x, y))
			lo = lo.min(Vector2i(x, y))
			hi = hi.max(Vector2i(x, y))
			var v := clampf((c.get_luminance() - 0.26) / 0.44, 0.0, 0.999) * 3.0
			var k := int(v)
			art.set_pixel(x, y, (ramp[k] as Color).lerp(ramp[k + 1], snappedf(v - k, 0.5)))
	if spots.is_empty():
		return
	var set_ := {}
	for p in spots:
		set_[p] = true
	var mid := (lo + hi) / 2
	match id:
		"mail":      # кольца через одно
			for p in spots:
				if (p.x + p.y * 2) % 4 == 0:
					art.set_pixelv(p, art.get_pixelv(p).darkened(0.34))
				elif (p.x + p.y * 2) % 4 == 2:
					art.set_pixelv(p, art.get_pixelv(p).lightened(0.16))
		"heavy":      # широкие пластины с бронзовым краем, плечи шире
			for p in spots:
				if (p.y - lo.y) % 5 == 4:
					art.set_pixelv(p, Color("a87a3c") if (p.x + p.y) % 3 else Color("e0b258"))
				elif (p.y - lo.y) % 5 == 0:
					art.set_pixelv(p, art.get_pixelv(p).lightened(0.2))
			if part != 2:
				for p in spots:
					if p.y < lo.y + 7:
						for s: int in [-1, 1]:
							var q: Vector2i = p + Vector2i(s, 0)
							if not set_.has(q) and (q.x < lo.x + 3 or q.x > hi.x - 3):
								_dot(art, q, Color("8f8790"))
								_dot(art, q + Vector2i(s, 0), Color("8f8790"))
								_dot(art, q + Vector2i(s * 2, 0), Color("241c30"))
		"black":      # швы крест-накрест, матово
			for p in spots:
				if (p.x + p.y) % 6 == 0 or (p.x - p.y + 60) % 6 == 0:
					art.set_pixelv(p, art.get_pixelv(p).darkened(0.3))
		"spike":      # заклёпки и шипы по краю
			for p in spots:
				if (p.x - lo.x) % 4 == 1 and (p.y - lo.y) % 4 == 1:
					art.set_pixelv(p, Color("d8dee6"))
			if part != 2:
				for p in spots:
					for s: int in [-1, 1]:
						if p.y < lo.y + (hi.y - lo.y) * 0.62 and (p.y - lo.y) % 4 == 1 and not set_.has(p + Vector2i(s, 0)) and (p.x <= lo.x + 4 or p.x >= hi.x - 4):
							_dot(art, p + Vector2i(s, 0), Color("aeb8c4"))
							_dot(art, p + Vector2i(s * 2, 0), Color("d8dee6"))
							_dot(art, p + Vector2i(s * 3, -1), Color("f6fafc"))
		"mirror":      # чар-айна: круглые зеркала на груди и спине
			if part != 2:
				var o := Vector2i(mid.x, lo.y + (hi.y - lo.y) * 2 / 5) if dir != "right" else Vector2i(mid.x + 1, lo.y + 8)
				var r := 4.6 if dir in ["down", "up"] else 3.7
				for y in range(-6, 7):
					for x in range(-6, 7):
						var d := Vector2(x, y).length()
						var q := o + Vector2i(x, y)
						if d > r + 1.0 or q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or art.get_pixelv(q).a < 0.5:
							continue
						if d > r:
							art.set_pixelv(q, Color("d8a440"))
						else:
							art.set_pixelv(q, Color("ffffff") if x + y < -2 and x + y > -5 else (Color("c4e4f0") if x + y < 2 else Color("8ab4cc")))
		"dev":      # косматый мех
			for p in spots:
				var n := hash(p * 7) % 9
				if n < 2:
					art.set_pixelv(p, art.get_pixelv(p).darkened(0.28))
				elif n == 8:
					art.set_pixelv(p, art.get_pixelv(p).lightened(0.22))
				if not set_.has(p + Vector2i(0, 1)) and p.x % 3 != 1:
					_dot(art, p + Vector2i(0, 1), Color("7a2c38"))
			if part != 2:      # косматый воротник и клочья на плечах
				for p in spots:
					if p.y <= lo.y + 3:
						art.set_pixelv(p, Color("f0c080") if (p.x + p.y) % 2 else Color("cc8c50"))
						for s: int in [-1, 1]:
							if not set_.has(p + Vector2i(s, 0)) and (p.x < lo.x + 4 or p.x > hi.x - 4):
								_dot(art, p + Vector2i(s, 0), Color("cc8c50"))
								_dot(art, p + Vector2i(s * 2, 0 if p.y % 2 else 1), Color("8a5434"))
		"pocket":      # карманы с клапанами
			for s in ([Vector2i(-7, -5), Vector2i(3, -5), Vector2i(-6, 1), Vector2i(3, 1), Vector2i(-7, 7), Vector2i(4, 7)] if dir in ["down", "up", "se", "ne"] else [Vector2i(-2, 1), Vector2i(-2, 7)]):
				for y in 4:
					for x in 5:
						var q: Vector2i = mid + s + Vector2i(x, y)
						if set_.has(q):
							art.set_pixelv(q, Color("5a3a28") if y == 0 or x == 0 or x == 4 or y == 3 else (Color("f0c860") if x == 2 and y == 1 else Color("c89a64")))
		"postin":      # белая овчина по вороту, полам и подолу
			for p in spots:
				var fur := Color("f4ead8") if hash(p * 5) % 3 else Color("d8c8ac")
				if part != 2 and p.y <= lo.y + 3 or p.y >= hi.y - 2 or dir in ["down", "se"] and part != 2 and absi(p.x - mid.x) <= 1:
					art.set_pixelv(p, fur)
		"felt":      # аппликация: красная и синяя тесьма
			for p in spots:
				if (p.y - lo.y) % 9 == 7:
					art.set_pixelv(p, Color("b8403a"))
				elif (p.y - lo.y) % 9 == 5 and p.x % 3 != 0:
					art.set_pixelv(p, Color("2f6a9a"))


# штаны и сапоги под броню: raw — голый вор до перекраски нарядом
static func legs(art: Image, raw: Image, x0: int, y0: int, id: String, upside: bool) -> void:
	if not KINDS.has(id) or not KINDS[id].has("legs"):
		return
	if not _ramps.has(id + "/legs"):
		for k in ["legs", "boots"]:
			_ramps[id + "/" + k] = Array(KINDS[id][k]).map(func(h): return Color(h))
	var a: Array = _ramps[id + "/legs"]
	var b: Array = _ramps[id + "/boots"]
	for y in art.get_height():
		for x in art.get_width():
			var c := raw.get_pixel(x0 + x, y0 + y)
			if c.a < 0.5 or c.v < 0.28:
				continue
			if c.h > 0.6 and c.h < 0.715 and c.s < 0.37 and c.v < 0.56 and (y > 30 or upside):
				art.set_pixel(x, y, _shade(a, (c.v - 0.32) / 0.20))
			elif not upside and y > 42 and (c.h < 0.055 or c.h > 0.9) and c.s > 0.38 and c.s < 0.56 and c.v < 0.64:
				art.set_pixel(x, y, _shade(b, (c.v - 0.30) / 0.31))


static func _shade(ramp: Array, u: float) -> Color:
	var v := clampf(u, 0.0, 0.999) * 3.0
	return (ramp[int(v)] as Color).lerp(ramp[int(v) + 1], snappedf(v - int(v), 0.5))


static func _dot(art: Image, p: Vector2i, c: Color) -> void:
	if p.x >= 0 and p.y >= 0 and p.x < art.get_width() and p.y < art.get_height():
		art.set_pixelv(p, c)


# железный доспех отдельно от вора: ворот, наплечья, грудь, пояс, подол
const IRON := ["lamellar", "mail", "spike", "mirror", "heavy", "leather", "black", "dev", "pocket", "felt", "postin"]
const CUT := [
	"......##......##......",
	"...#####......#####...",
	"..#######....#######..",
	".####################.",
	"######################",
	"######################",
	"######################",
	"######################",
	"#####.##########.#####",
	"####..##########..####",
	".##...##########...##.",
	"......##########......",
	"......##########......",
	"......##########......",
	"......bbbbbbbbbb......",
	"......bbbbbbbbbb......",
	".....############.....",
	".....############.....",
	"....##############....",
	"....##############....",
	"....######..######....",
	"....#####....#####....",
]


static func _cuirass(id: String) -> Image:
	var ramp: Array = KINDS[id].get("ramp", ["4a3428", "7a5a3c", "a8865a", "d8bc88"]).map(func(q): return Color(q))
	var out := Image.create(28, 26, false, Image.FORMAT_RGBA8)
	var at := Vector2i(3, 2)
	for y in CUT.size():
		for x in 22:
			var q: String = CUT[y][x]
			if q == ".":
				continue
			var c := _shade(ramp, 0.92 - absf(x - 8.0) / 15.0 - y * 0.012)      # свет слева сверху
			if q == "b":
				c = Color("6a3a2c") if y == 15 else Color("8f5238")
				if x in [10, 11]:
					c = Color("e0b258")
			else:
				match id:
					"lamellar":      # ряды пластин на шнуре
						c = c.darkened(0.34) if y % 4 == 3 else (c.darkened(0.16) if (x + (y / 4 % 2) * 2) % 4 == 0 else c)
					"mail":
						c = c.darkened(0.36) if (x + y * 2) % 4 == 0 else (c.lightened(0.18) if (x + y * 2) % 4 == 2 else c)
					"heavy":
						c = Color("c8964a") if y % 5 == 3 else (c.lightened(0.16) if y % 5 == 4 else c)
					"black", "felt":      # стёжка ромбом
						c = c.darkened(0.24) if (x + y) % 6 == 0 or (x - y + 60) % 6 == 0 else c
					"postin":      # овчина мехом наружу по краям
						if y < 4 or y > 19 or x in [10, 11] or y in [9, 10] and (x < 5 or x > 16):
							c = Color("f4ead8") if hash(Vector2i(x, y)) % 3 else Color("cdbb9c")
					"leather":
						c = c.darkened(0.3) if x in [10, 11] and y % 3 < 2 or y == 13 else c
					"dev":
						c = c.darkened(0.3) if hash(Vector2i(x, y)) % 5 == 0 else (c.lightened(0.15) if hash(Vector2i(y, x)) % 5 == 0 else c)
					"pocket":
						if y in [8, 17] and (x in range(6, 10) or x in range(12, 16)):
							c = c.lightened(0.25)
						elif (y in range(9, 12) or y in range(18, 21)) and x in [6, 9, 12, 15] or y in [12, 20] and (x in range(6, 10) or x in range(12, 16)):
							c = c.darkened(0.35)
					"spike":
						c = Color("e4eaf0") if x % 4 == 1 and y % 4 == 1 else c
			out.set_pixelv(at + Vector2i(x, y), c)
	if id == "mirror":      # чар-айна: круглое зеркало на груди
		for y in range(-5, 6):
			for x in range(-5, 6):
				var d := Vector2(x + 0.5, y).length()
				if d < 5.2:
					out.set_pixelv(at + Vector2i(11 + x, 7 + y), Color("d8a440") if d > 4.0 else (Color.WHITE if x + y in [-4, -3] else (Color("c4e4f0") if x + y < 2 else Color("8ab4cc"))))
	if id == "spike":
		for p: Vector2i in [Vector2i(0, 3), Vector2i(3, 0), Vector2i(21, 3), Vector2i(18, 0)]:
			var way := Vector2i(-1 if p.x < 11 else 1, -1)
			out.set_pixelv(at + p, Color("aeb8c4"))
			out.set_pixelv(at + p + way, Color("f6fafc"))
	var rim := out.duplicate()
	for y in range(0, 26):
		for x in range(0, 28):
			if out.get_pixel(x, y).a < 0.5:
				for s: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var n := Vector2i(x, y) + s
					if n.x >= 0 and n.y >= 0 and n.x < 28 and n.y < 26 and out.get_pixelv(n).a > 0.5:
						rim.set_pixel(x, y, Color("1e1628"))
						break
	return rim.get_region(rim.get_used_rect())


# броня без вора: для стойки, прилавка и полоски
static func icon(id: String) -> Image:
	if id in IRON:
		return _cuirass(id)
	var H3 = load("res://hero3d.gd")
	var over: Image = H3._strip(base(id) + "/breathe")
	if over == null:
		return null
	var w: int = H3.W
	var h: int = H3.H
	var full := over.get_region(Rect2i(0, 0, w, h))
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var c := full.get_pixel(x, y)
			if _cloth(base(id), c):
				out.set_pixel(x, y, c)
	paint(out, over, 0, 0, id, "down", 0)
	# тёмный контур
	var rim := out.duplicate()
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if out.get_pixel(x, y).a < 0.5:
				for s: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if out.get_pixelv(Vector2i(x, y) + s).a > 0.5:
						rim.set_pixel(x, y, Color("7a7296") if id == "black" else Color("1e1628"))      # чёрное видно и на тёмном
						break
	return rim.get_region(rim.get_used_rect())
