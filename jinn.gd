extends RefCounted
# Джинны. В городе стоят запечатанные кувшины, над ними вьётся синий дым.
# Откупорил — джинн загадывает загадку, а ответы лежат перед ним: возьми верный.
# Угадал или победил — выбираешь один дар из трёх. Не угадал — бой.
# В бою он дым, и удары идут насквозь; плотным становится, только когда колдует. Круги на земле — куда ударит огонь.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Places := preload("res://places.gd")
const Mate := preload("res://mate.gd")
const Prowl := preload("res://prowl.gd")
# где может стоять кувшин; каждый день открыты три места из всех
const SPOTS := {
	"gur": Vector2(52.0, 15.0), "observatory": Vector2(27.4, 25.0), "caravan": Vector2(39.0, 20.0),
	"rich": Vector2(32.0, 23.0), "bibi": Vector2(32.0, 26.6), "oldgrave": Vector2(51.4, 22.6),
}
# в духе узбекских топишмоков: загадка, верный ответ и две обманки (рисунок, имя)
const ASK := [
	{"q": "Семь халатов носит, а сам с кулак", "a": ["piyoz", "Лук"], "no": [["melon", "Дыня"], ["non", "Лепёшка"]]},
	{"q": "Под землёй золотой колышек", "a": ["sabzi", "Морковь"], "no": [["coin", "Монета"], ["pchak", "Нож"]]},
	{"q": "Слой на слое, а умный не бросит", "a": ["mini", "Книга"], "no": [["samsa", "Самса"], ["suzani", "Сюзане"]]},
	{"q": "Ночью солнце в клетке сидит", "a": ["lantern", "Фонарь"], "no": [["grapes", "Виноград"], ["coin", "Монета"]]},
	{"q": "Сто братьев на одной ножке", "a": ["grapes", "Виноград"], "no": [["piyoz", "Лук"], ["lantern", "Фонарь"]]},
	{"q": "Жёлтый халат, а внутри мёд", "a": ["melon", "Дыня"], "no": [["non", "Лепёшка"], ["sabzi", "Морковь"]]},
	{"q": "Нос длинный, нальёшь — запоёт", "a": ["kumgan", "Кумган"], "no": [["mini", "Книга"], ["melon", "Дыня"]]},
	{"q": "Луна со звёздами, из огня вышла", "a": ["non", "Лепёшка"], "no": [["lantern", "Фонарь"], ["kumgan", "Кумган"]]},
]
const GIFTS := [["heart", "Здоровье"], ["coinpile", "Золото"], ["ic_quiet", "Тихий шаг"]]
const SERVANT := ["jinn_jug", "Джинн-слуга"]      # когда вор одолел уже двоих (mate.gd)
const GOLD := 90
const CALM := 0.35           # тихий шаг до конца вылазки
const FAR := 640.0
const HP := 8


static func today(day: int) -> Array:
	var ids: Array = SPOTS.keys()
	return [ids[day % 6], ids[(day + 2 + day / 6 % 2) % 6], ids[(day + 4) % 6]]


static func add(g, id: String) -> void:
	if not SPOTS.has(id) or not id in today(g.day_n):
		return
	var p := Places._use(g, "jinn_jug", SPOTS[id].x, SPOTS[id].y, g._circ(14), "Откупорить кувшин", open)
	p["jug"] = {"step": "shut", "t": 0.0, "ask": ASK[(g.day_n * 3 + SPOTS.keys().find(id)) % ASK.size()], "things": [], "e": null}
	p["draw"] = func(c, q): _draw_jug(g, c, q)
	p["glow"] = func(): return _glow(g, p)


# синий свет: слабый у кувшина, яркий у самого джинна
static func _glow(g, p: Dictionary) -> Array:
	var j: Dictionary = p["jug"]
	match j["step"]:
		"done": return []
		"shut": return [p["pos"] + Vector2(0, -50), 130.0, 0.5 + 0.08 * sin(g.time * 3.0), Color(0.45, 0.75, 1.0)]
		"fight":
			var hot: bool = j["e"].job["step"] != "smoke"
			return [j["e"].pos + Vector2(0, -70), 300.0, 1.1 if hot else 0.8, Color(1.0, 0.72, 0.45) if hot else Color(0.5, 0.78, 1.0)]
	return [p["pos"] + Vector2(0, -60), 310.0, 1.1, Color(0.62, 0.82, 1.0)]


# вещи на земле перед джинном
static func _lay(g, p: Dictionary, list: Array, label: String, what: Callable) -> void:
	_clear(p)
	var was: Vector2 = g.build_off
	g.build_off = Vector2.ZERO
	for k in list.size():
		var at: Vector2 = p["pos"] / TS + Vector2((k - (list.size() - 1) * 0.5) * 1.9, 1.9)
		var q := Places._use(g, list[k][0], at.x, at.y, [], label + String(list[k][1]), what)
		q["jug_of"] = p
		q["n"] = k
		q["draw"] = func(c, r): _draw_thing(g, c, r)
		p["jug"]["things"].append(q)
	g.build_off = was


static func _clear(p: Dictionary) -> void:
	for q in p["jug"]["things"]:
		q["gone"] = true
		q["taken"] = true
		q["kind"] = "deco"
	p["jug"]["things"] = []


static func open(g, p: Dictionary) -> void:
	var j: Dictionary = p["jug"]
	p["kind"] = "deco"
	j["step"] = "ask"
	j["t"] = 0.0
	g.shake = 0.35
	g._sfx("jug_out", p["pos"])
	g._fx_burst(p["pos"] + Vector2(0, -40), 24, Color("5aa8ff"), 180.0, 0.9)
	var list: Array = [j["ask"]["a"]] + j["ask"]["no"]
	list.shuffle()
	_lay(g, p, list, "Ответ: ", answer)


static func answer(g, q: Dictionary) -> void:
	var p: Dictionary = q["jug_of"]
	var j: Dictionary = p["jug"]
	if q["name"] == j["ask"]["a"][0]:
		g._float("Верно!", p["pos"] + Vector2(-30, -222), Color("9fe4ff"))
		g._sfx("good", null, 0.0)
		reward(g, p)
	else:
		_clear(p)
		g._sfx("jinn_laugh", p["pos"])
		g._float("Ха! Не угадал!", p["pos"] + Vector2(-70, -222), Color("ff8a6a"))
		fight(g, p)


static func reward(g, p: Dictionary) -> void:
	p["jug"]["step"] = "gift"
	p["jug"]["t"] = 0.0
	Mate.wins += 1
	_lay(g, p, GIFTS + [SERVANT] if Mate.wins > Mate.NEED and not Mate.have else GIFTS, "Дар: ", gift)


static func gift(g, q: Dictionary) -> void:
	var p: Dictionary = q["jug_of"]
	match int(q["n"]):
		0:
			g.hero.hp = g.hero.max_hp
			g._float("Как новенький", g.hero.pos + Vector2(-60, -100), Color("ff9a9a"))
		1:
			var gold: int = GOLD * (2 if p["jug"].get("red", false) else 1)      # ифрит богаче
			g.hero.coins += gold
			g._fx_coins(q["pos"])
			g._float("+%d" % gold, g.hero.pos + Vector2(-10, -100), Color("f4d03f"))
		2:
			g.hero.calm = CALM
			g._float("Шаги почти не слышны", g.hero.pos + Vector2(-90, -100), Color("9fe4ff"))
		3:
			Mate.join(g)
	g._sfx("rune", null, 0.0)
	_clear(p)
	p["jug"]["step"] = "done"
	g._fx_burst(p["pos"] + Vector2(0, -60), 24, Color("5aa8ff"), 220.0, 0.9)


# ---------- бой ----------

static func fight(g, p: Dictionary) -> void:
	var was: Vector2 = g.build_off
	g.build_off = Vector2.ZERO
	var e = g._enemy("guard", p["pos"].x / TS, p["pos"].y / TS - 0.6, [])
	g.build_off = was
	e.armed = false
	e.gang = true              # сам по себе, со стражей не заодно
	e.robbed = true
	# после полуночи в кувшине сидит ифрит: красный, живучий, и огня под ногами больше
	var red: bool = Prowl.deep(g)
	p["jug"]["red"] = red
	e.hp = HP + (4 if red else 0)
	e.state = "chase"
	e.job = {"brain": brain, "draw": _draw_foe, "ward": ward, "end": end, "jug": p, "step": "smoke", "t": 0.0, "marks": [], "red": red, "full": e.hp}
	if red:
		g._float("ИФРИТ!", p["pos"] + Vector2(-40, -250), Color("ff6a4a"))
	p["jug"]["step"] = "fight"
	p["jug"]["e"] = e


# сейчас это дым: копьё летит насквозь
static func misty(g, e) -> bool:
	return e.job.has("jug") and not e.job.get("step", "") in ["cast", "tired"] and not (g.Weak.iron(g) and not g.runes.deep and (g.live or g.Weak.on))


static func ward(g, e) -> bool:
	if e.job["step"] == "cast" or e.job["step"] == "tired":
		return false
	if g.Weak.iron(g) and not g.runes.deep and (g.live or g.Weak.on):
		return false              # железо, что сковал сам, достаёт и дым (weak.gd)
	g._float("Сквозь дым", e.pos + Vector2(-40, -150), Color("9fc8ff"))
	return true


static func brain(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	j["t"] += dt
	e.state = "chase"
	e.alert = 1.0
	e.unseen = 0.0
	var to: Vector2 = h.pos - e.pos
	e.face = to.angle()
	match j["step"]:
		"smoke":
			# летит сквозь стены и держится на расстоянии
			var side := to.normalized().orthogonal() * sin(j["t"] * 2.0) * 60.0
			if to.length() > 150.0:
				e.pos += (to.normalized() * 105.0 + side) * dt
			else:
				e.pos += side * dt
			if j["t"] > (1.4 if j["red"] else 2.0) and to.length() < 420.0:
				j["step"] = "cast"
				j["t"] = 0.0
				j["marks"] = [h.pos, h.pos + h.step_dir.normalized() * 100.0 if h.moving else h.pos + Vector2(84, 0), h.pos + to.normalized().orthogonal() * 84.0]
				if j["red"]:
					j["marks"].append_array([h.pos - to.normalized().orthogonal() * 84.0, h.pos - to.normalized() * 96.0])
				g._sfx("jinn_draw", e.pos)
		"cast":
			if j["t"] > 0.85:
				j["step"] = "tired"
				j["t"] = 0.0
				g.shake = 0.3
				g._sfx("blast", e.pos)
				for m: Vector2 in j["marks"]:
					g._fx_burst(m + Vector2(0, -14), 14, Color("ff9a3a"), 170.0, 0.5)
					g.fx.smear.blast(g, m, 10.0, 44.0, Color("ff9a38"), 0.24, 9.0, 0.0)
					if m.distance_to(h.pos) < 44.0 and not g._rolled_away() and h.inv_t <= 0.0 and not g.Suits.fireproof(g):
						g._hurt_hero(1, m + Vector2(0, 10))
						h.inv_t = maxf(h.inv_t, 0.8)
		"tired":
			if j["t"] > 1.7:
				j["step"] = "smoke"
				j["t"] = 0.0


static func end(g, e) -> void:
	e.gone = true
	e.dead = true
	var p: Dictionary = e.job["jug"]
	p["jug"]["e"] = null
	g.stat["kills"] += 1
	g.runes.slain(g, e)
	g.shake = 0.5
	g._sfx("jinn_gone", e.pos)
	g._fx_burst(e.pos + Vector2(0, -60), 36, Color("5aa8ff"), 260.0, 1.0)
	g._float("Твоя взяла, вор!", p["pos"] + Vector2(-80, -222), Color("9fe4ff"))
	reward(g, p)


static func update(g, dt: float) -> void:
	for p in g.props:
		if not p.has("jug"):
			continue
		var j: Dictionary = p["jug"]
		j["t"] += dt
		if j["step"] in ["ask", "fight"] and (p["pos"].distance_to(g.hero.pos) > FAR or g.hero.dead):
			# вор ушёл: джинн возвращается в кувшин
			_clear(p)
			if j["e"] != null:
				j["e"].gone = true
				j["e"].dead = true
				j["e"] = null
			j["step"] = "shut"
			p["kind"] = "use"


# ---------- рисование ----------

static func _draw_jug(g, c: CanvasItem, p: Dictionary) -> void:
	var j: Dictionary = p["jug"]
	var at: Vector2 = p["pos"]
	Pix.shadow(c, at + Vector2(0, -2), 18.0, 0.45)
	Pix.spr(c, "jinn_jug", at, 3, 0 if j["step"] == "shut" else 1)
	if j["step"] == "shut":
		for k in 5:
			var ph := fmod(g.time * 0.45 + k * 0.2, 1.0)
			c.draw_circle(at + Vector2(sin(ph * 7.0 + k * 1.7) * 12.0, -58.0 - ph * 56.0), 5.0 + ph * 10.0, Color(0.35, 0.72, 1.0, 0.62 * (1.0 - ph)))
	elif j["step"] in ["ask", "gift"]:
		var up := minf(1.0, float(j["t"]) * 2.0) if j["step"] == "ask" else 1.0
		_body(g, c, at + Vector2(0, -22), 0, 0.92 * up)
		if j["step"] == "ask" and up >= 1.0:
			_say(c, at + Vector2(0, -186), j["ask"]["q"])
		elif j["step"] == "gift":
			_say(c, at + Vector2(0, -186), "Выбирай один дар")


static func _say(c: CanvasItem, at: Vector2, text: String) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 28.0
	var r := Rect2(at.x - w * 0.5, at.y - 24.0, w, 34.0)
	c.draw_rect(r.grow(3.0), Color("0c1424"))
	c.draw_rect(r, Color("1c3358"))
	c.draw_rect(r, Color("7fc0f0"), false, 2.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(at.x - 8, r.end.y), Vector2(at.x + 8, r.end.y), Vector2(at.x, r.end.y + 10)]), Color("7fc0f0"))
	c.draw_string(f, Vector2(r.position.x + 14.0, r.position.y + 24.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("f2f8ff"))


static func _draw_thing(g, c: CanvasItem, q: Dictionary) -> void:
	var at: Vector2 = q["pos"] + Vector2(0, sin(g.time * 3.0 + q["n"]) * 4.0)
	c.draw_circle(q["pos"] + Vector2(0, -12), 30.0, Color(0.45, 0.78, 1.0, 0.16 + 0.05 * sin(g.time * 4.0)))
	c.draw_arc(q["pos"] + Vector2(0, -12), 30.0, 0.0, TAU, 28, Color(0.6, 0.85, 1.0, 0.55), 2.0)
	Pix.spr_center(c, q["name"], at + Vector2(0, -16), 3)


static func _body(g, c: CanvasItem, at: Vector2, frame: int, a: float, red := false) -> void:
	at = (at + Vector2(sin(g.time * 1.6) * 5.0, sin(g.time * 2.3) * 5.0)).round()
	if not Mob.draw(c, "jinn", ["idle", "cast", "tired"][frame], int(g.time * (12.0 if frame == 1 else 8.0)), at, Vector2.DOWN, Color(2.6, 0.62, 0.42, a) if red else Color(1, 1, 1, a)):
		Pix.spr(c, "jinn", at, 3, frame, false, Color(2.6, 0.62, 0.42, a) if red else Color(1, 1, 1, a))


static func _draw_foe(g, e) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	if j["step"] == "cast":
		for m: Vector2 in j["marks"]:
			var k := clampf(float(j["t"]) / 0.85, 0.0, 1.0)
			c.draw_circle(m, 44.0, Color(1.0, 0.35, 0.1, 0.22))
			c.draw_circle(m, 44.0 * k, Color(1.0, 0.55, 0.15, 0.40))
			c.draw_arc(m, 44.0, 0.0, TAU, 32, Color("ffb04a"), 3.0)
	elif j["step"] == "tired" and j["t"] < 0.45:
		for m: Vector2 in j["marks"]:
			Pix.spr(c, "flame", m + Vector2(0, 14), 7, int(g.time * 16.0 + m.x) % 8)
	Pix.shadow(c, e.pos + Vector2(0, -3), 30.0, 0.35)
	var a: float = 0.38 if j["step"] == "smoke" else 1.0
	_body(g, c, e.pos + (Vector2(sin(g.time * 40.0) * 4.0, 0) if e.flash > 0.0 else Vector2.ZERO), 1 if j["step"] == "cast" else (2 if j["step"] == "tired" else 0), a, j["red"])
	for k in int(j["full"]):
		c.draw_rect(Rect2(e.pos + Vector2(-32 + k * 8, -156), Vector2(6, 5)), (Color("ff7a4a") if j["red"] else Color("7fc0f0")) if k < e.hp else Color(0.1, 0.1, 0.2, 0.7))
