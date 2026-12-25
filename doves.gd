extends RefCounted
# Голубятня на крыше рядом с логовом. Кормишь голубей раз в день — они привыкают к тебе, и у них появляются дела:
# дозор (две минуты видно, где стража), письма друзьям (назавтра прилетает ответ с подарком) и монеты в гнёздах.
const TS := 48.0
const F := preload("res://fine.gd")
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const Talk := preload("res://talk.gd")
const Roofs := preload("res://roofs.gd")
const NEAR := Vector2(25.4, 14.0)          # лестница, квартал Каризгах
const FEED := 4                            # монет за горсть зерна
const WATCH := 120.0
const SEE := 1500.0
const NEED := {"watch": 1, "letter": 2, "coins": 4}      # сколько раз надо покормить
const FULL := 8
const LOFT := Vector2(9.0, 2.2)
const TROUGH := Vector2(9.0, 5.0)
const TABLE := Vector2(14.6, 3.2)
const EXIT := Vector2(2.0, 7.9)
# кому письмо: что ответит и что привяжет к лапке
const FRIENDS := {
	"lola": {"line": "«Читала вслух, соседи смеялись. Держи, нашла в чужом кармане».", "gift": "coins", "n": 25, "word": "+25 монет"},
	"temirchi": {"line": "«Почерк как у курицы, а рука верная. Вот обрезки, пригодятся».", "gift": "iron", "n": 2, "word": "железо +2"},
	"usta": {"line": "«Осталось от стройки. Не пропадать же доскам».", "gift": "wood", "n": 5, "word": "дерево +5"},
	"umid": {"line": "«Первый урожай всегда другу. Съешь, пока свежее».", "gift": "food", "n": 2, "word": "овощи на кухню"},
	"ali": {"line": "«Звёзды сегодня добры к тем, кто ходит ночью. Это на свечи».", "gift": "coins", "n": 20, "word": "+20 монет"}}
const NAMES := {"lola": "Лоле Кошке", "temirchi": "кузнецу Равшану", "usta": "строителю Рахиму", "umid": "садовнику Умиду", "ali": "звездочёту Али"}
const FROM := {"lola": "Лолы Кошки", "temirchi": "кузнеца Равшана", "usta": "строителя Рахима", "umid": "садовника Умида", "ali": "звездочёта Али"}

static var st := {"fed": 0, "day": -1, "sent": -1, "letter": {}, "coin": -1, "been": false}      # fed: сколько раз, day: когда кормил, sent: день дозора, letter: {who, day}, coin: день монет
static var watch := 0.0                    # сколько ещё летит дозор
static var B := {}                         # голуби на крыше, пока вор там
static var _loft: ImageTexture


static func _blank() -> Dictionary:
	return {"fed": 0, "day": -1, "sent": -1, "letter": {}, "coin": -1, "been": false}


static func data() -> Dictionary:
	return {"st": st, "watch": watch}


static func restore(d) -> void:
	st = _blank()
	watch = 0.0
	B = {}
	if not d is Dictionary:
		return
	watch = clampf(float(d["watch"]), 0.0, WATCH) if d.get("watch") is float or d.get("watch") is int else 0.0
	var s = d.get("st")
	if not s is Dictionary:
		return
	for k in ["fed", "day", "sent", "coin"]:
		if s.get(k) is float or s.get(k) is int:
			st[k] = int(s[k])
	st["fed"] = clampi(st["fed"], 0, 999)
	st["been"] = s.get("been") is bool and s["been"]
	var l = s.get("letter")
	if l is Dictionary and FRIENDS.has(l.get("who", "")) and (l.get("day") is float or l.get("day") is int):
		st["letter"] = {"who": String(l["who"]), "day": int(l["day"])}


static func has(what: String) -> bool:
	return st["fed"] >= NEED[what]


# ---------- в городе ----------

static func fill(g, cell: String) -> void:
	if cell != "home":
		return
	var spot := preload("res://bosses.gd")._wall(g, NEAR)
	if spot.x < 0.0:
		return
	var p := Places._use(g, "dove_ladder", spot.x, spot.y, [], "Подняться на голубятню", func(gm, q): go(gm, q["pos"] + Vector2(0, 30)))
	p["draw"] = func(c, q): _draw_ladder(g, c, q)


static func _draw_ladder(g, c: CanvasItem, p: Dictionary) -> void:
	Pix.spr(c, "ladder", p["pos"] + Vector2(0, 2), 3)
	for k in 2:
		var o: Vector2 = p["pos"] + Vector2(-34 + k * 66, -104)
		Pix.spr(c, "pigeon", o, 3, 12 + k * 12 + (1 if fmod(g.time * 0.7 + k * 0.4, 3.0) > 2.7 else 0), k == 1)
	if waits(g):
		c.draw_circle(p["pos"] + Vector2(0, -138 + sin(g.time * 3.0) * 3.0), 11.0, Color("20192c"))
		_note(c, p["pos"] + Vector2(0, -138 + sin(g.time * 3.0) * 3.0))


static func _note(c: CanvasItem, o: Vector2) -> void:
	c.draw_rect(Rect2(o + Vector2(-8, -6), Vector2(16, 12)), Color("20192c"))
	c.draw_rect(Rect2(o + Vector2(-6, -4), Vector2(12, 8)), Color("f6e8c4"))
	c.draw_line(o + Vector2(-6, -4), o + Vector2(0, 1), Color("a8743e"), 2.0)
	c.draw_line(o + Vector2(6, -4), o + Vector2(0, 1), Color("a8743e"), 2.0)


static func go(g, back: Vector2) -> void:
	if g.wanted and g.enemies.any(func(e): return not e.dead and e.state == "chase" and e.pos.distance_to(g.hero.pos) < 600.0):
		g._say("Сначала оторвись от погони.", 3.0)
		return
	g.houses.enter(g, {"id": "doves", "cell": "home", "seed": 3, "kind": "doves", "trade": "", "at": back, "site": [], "painted": false, "base": back})


# ---------- крыша ----------

static func on(g) -> bool:
	return not B.is_empty() and g.houses.on


static func _u(g, v: Vector2) -> Vector2:
	return Vector2(g.houses.plan.vault_at) + v


static func at(g, v: Vector2) -> Vector2:
	return _u(g, v) * TS


static func enter(g) -> void:
	B = {"list": [], "grain": -9.0, "t": 0.0, "fly": {}}
	var u := _u(g, LOFT)
	var p: Dictionary = g._prop("dove_loft", u.x, u.y, [[Vector2(-52, -14), 26.0], [Vector2(0, -14), 30.0], [Vector2(52, -14), 26.0]], true, "use",
		{"label": "Голубятня", "time": 0.0, "use": func(gm, _w): ask(gm)})
	p["draw"] = func(c, w): _draw_loft(c, w["pos"])
	u = _u(g, TROUGH)
	p = Places._use(g, "dove_trough", u.x, u.y, g._circ(18), "Кормить голубей", func(gm, _w): feed(gm))
	p["draw"] = func(c, w): _draw_trough(g, c, w["pos"])
	u = _u(g, TABLE)
	p = Places._use(g, "dove_table", u.x, u.y, [[Vector2(0, -8), 22.0]], "Написать другу", func(gm, _w): write(gm))
	p["draw"] = func(c, w): _draw_table(g, c, w["pos"])
	u = _u(g, EXIT)
	p = Places._use(g, "ladder_top", u.x, u.y, [], "Спуститься на улицу", func(gm, _w): gm.houses.leave(gm))
	for q in [["plant", 0.9, 1.4], ["plant", 17.0, 1.4], ["sack", 11.6, 2.4], ["crate", 1.2, 4.6]]:
		u = _u(g, Vector2(q[1], q[2]))
		g._prop(q[0], u.x, u.y, g._circ(14))
	var n := mini(12, 4 + st["fed"])
	for k in n:
		var home := at(g, LOFT) + Vector2(-60 + (k % 4) * 40, -52 - (k / 4 % 3) * 36)
		var o := at(g, Vector2(4.0 + fmod(k * 3.7, 10.0), 4.4 + fmod(k * 2.3, 3.6)))
		B["list"].append({"id": k, "pos": o, "to": o, "home": home, "st": "walk", "t": k * 0.31, "side": 1, "up": 0.0})
	g.houses._place(g, at(g, EXIT) + Vector2(8, -34), -PI / 2.0)
	if not st["been"]:
		st["been"] = true
		g._say("Старая голубятня. Насыпь зерна, и птицы к тебе привыкнут.", 5.0)
	elif waits(g):
		g._say("Голубь вернулся с письмом!", 4.0)


static func leave(_g) -> void:
	B = {}


static func feed(g) -> void:
	if st["day"] == g.day_n:
		g._say("Сегодня голуби сыты. Приходи завтра.", 3.0)
		return
	if g.hero.coins < FEED:
		g._say("Горсть зерна стоит %d монеты, а у тебя нет." % FEED, 3.0)
		return
	g.hero.coins -= FEED
	st["day"] = g.day_n
	st["fed"] += 1
	B["grain"] = B["t"]
	g._sfx("rustle", null, 0.0)
	g._float("-%d" % FEED, g.hero.pos + Vector2(-14, -96), Color("f4d03f"))
	var news: String = {1: "Голуби узнали тебя. Теперь их можно выпустить в дозор: E у голубятни.", 2: "Голуби носят письма! Столик с бумагой рядом.", 4: "Голуби стали таскать в гнёзда блестящее. Загляни!"}.get(st["fed"], "")
	if news != "":
		g._sfx("good", null, 0.0)
		g._say(news, 6.0)
	g._save()


# разговор с голубятней: дозор, гнёзда, письмо
static func ask(g) -> void:
	var line := "Воркуют и косятся на твои карманы."
	if st["fed"] == 0:
		line = "Птицы дичатся. Сначала насыпь им зерна."
	elif st["fed"] < FULL:
		line = "Голуби к тебе привыкают."
	Talk.open(g, null, "Голубятня", "dove", line, _menu(g))


static func _menu(g) -> Array:
	var out := []
	if waits(g):
		out.append({"t": "Снять письмо с лапки", "act": func(): return _open(g)})
	var off := ""
	if not has("watch"):
		off = "Сначала покорми голубей"
	elif watch > 0.0:
		off = "Дозор уже летает"
	elif st["sent"] == g.day_n:
		off = "Сегодня уже летали"
	out.append({"t": "Выпустить дозор", "sub": "2 минуты видно стражу", "off": off, "act": func(): return _watch(g)})
	off = ""
	if not has("coins"):
		off = "Пока пусто: покорми ещё %d раза" % (NEED["coins"] - st["fed"]) if NEED["coins"] - st["fed"] in [2, 3, 4] else "Пока пусто: покорми ещё"
	elif st["coin"] == g.day_n:
		off = "Сегодня уже смотрел"
	out.append({"t": "Заглянуть в гнёзда", "off": off, "act": func(): return _nests(g)})
	out.append({"t": "Уйти"})
	return out


static func _watch(g) -> Dictionary:
	st["sent"] = g.day_n
	watch = WATCH
	for b in B.get("list", []):
		if b["id"] < 5:
			b["st"] = "off"
			b["t"] = -b["id"] * 0.18
	g._sfx("rustle", null, 2.0)
	g._save()
	return {"line": "Пятеро взлетели и кружат над кварталом. Спустишься на улицу, увидишь, где стража.", "opts": _menu(g)}


static func _nests(g) -> Dictionary:
	st["coin"] = g.day_n
	var n := 6 + mini(st["fed"], 12) + randi() % 5
	g.hero.coins += n
	g._sfx("coins", null, 0.0)
	g._save()
	return {"line": "Среди перьев блестит: %d %s." % [n, "монета" if n % 10 == 1 and n != 11 else ("монеты" if n % 10 in [2, 3, 4] and not n in [12, 13, 14] else "монет")], "opts": _menu(g)}


# ---------- письма ----------

static func waits(g) -> bool:
	return not st["letter"].is_empty() and g.day_n > int(st["letter"]["day"])


static func write(g) -> void:
	if waits(g):
		Talk.open(g, null, "Письмо", "dove", "Голубь сидит на столе и протягивает лапку.", [{"t": "Снять письмо с лапки", "act": func(): return _open(g)}, {"t": "Уйти"}])
		return
	if not has("letter"):
		g._say("Голуби тебя ещё не слушаются. Покорми их два дня.", 4.0)
		return
	if not st["letter"].is_empty():
		g._say("Голубь ещё в пути. Ответ будет завтра.", 3.0)
		return
	var out := []
	for id in FRIENDS:
		var known: bool = g.Goals.Kin.of(id)["met"]
		out.append({"t": "Письмо " + NAMES[id], "off": "" if known else "Вы ещё не знакомы", "act": func(): return _send(g, id)})
	out.append({"t": "Уйти"})
	Talk.open(g, null, "Бумага и калам", "dove", "Кому написать? Ответ придёт завтра.", out)


static func _send(g, id: String) -> Dictionary:
	st["letter"] = {"who": id, "day": g.day_n}
	for b in B.get("list", []):
		if b["id"] == 5 or b["id"] == 0 and B["list"].size() < 6:
			b["st"] = "off"
			b["t"] = 0.0
			b["note"] = true
	g._sfx("rustle", null, 2.0)
	g._save()
	return {"line": "Голубь с письмом полетел к своему другу. Загляни завтра.", "opts": [{"t": "Уйти"}]}


static func _open(g) -> Dictionary:
	var id: String = st["letter"]["who"]
	var d: Dictionary = FRIENDS[id]
	st["letter"] = {}
	match String(d["gift"]):
		"coins": g.hero.coins += int(d["n"])
		"food":
			for k in int(d["n"]):
				g.pantry.append({"id": ["sabzi", "piyoz"][k % 2], "day": g.day_n})
		_: g.Yard.gain(g, d["gift"], int(d["n"]))
	g._sfx("good", null, 0.0)
	g._float(String(d["word"]), g.hero.pos + Vector2(-50, -110), Color("8ff0a0"))
	g._save()
	return {"line": "От %s: %s" % [FROM[id], d["line"]], "opts": [{"t": "Спрятать письмо"}]}


# ---------- ход ----------

static func tick(g, dt: float) -> void:
	if watch > 0.0 and g.mode == "play" and not g.houses.on and Talk.on == null and g.lvl.key != "deep":
		watch = maxf(0.0, watch - dt)
		if watch == 0.0:
			g._say("Голуби вернулись на крышу.", 3.0)


static func update(g, dt: float) -> void:
	if not on(g):
		return
	B["t"] += dt
	var meal: bool = B["t"] - B["grain"] < 14.0
	var pan := at(g, TROUGH)
	for b in B["list"]:
		b["t"] += dt
		if b["st"] == "off":
			if b["t"] > 0.0:
				b["up"] += (60.0 + b["t"] * 190.0) * dt
				b["pos"].x += (150.0 + b["id"] * 22.0) * dt * (1 if b["id"] % 2 == 0 else -1)
				b["side"] = 1 if b["id"] % 2 == 0 else -1
			continue
		var goal: Vector2 = b["to"]
		if meal:
			goal = pan + Vector2.from_angle(b["id"] * 1.1 + 0.4) * Vector2(52.0 + (b["id"] % 3) * 16.0, 30.0 + (b["id"] % 3) * 8.0)
		elif b["t"] > 3.0 + b["id"] % 4:
			b["t"] = 0.0
			var u := Vector2(3.0 + randf() * 12.0, 4.2 + randf() * 4.0)
			b["to"] = at(g, u) if randf() < 0.75 else b["home"]
			goal = b["to"]
		# вор подошёл вплотную: отбегает
		if not meal and b["pos"].distance_to(g.hero.pos) < 46.0 and g.hero.moving:
			b["to"] = b["pos"] + (b["pos"] - g.hero.pos).normalized() * 90.0
			b["to"] = b["to"].clamp(at(g, Vector2(0.8, 3.6)), at(g, Vector2(17.2, 8.4)))
			goal = b["to"]
		var way: Vector2 = goal - b["pos"]
		var nest: bool = goal == b["home"] or b["pos"].distance_to(b["home"]) < 4.0 and goal == b["pos"]
		b["fly"] = nest and way.length() > 5.0 or way.length() > 170.0 or b["pos"].y < at(g, Vector2(0, 2.6)).y and way.length() > 5.0
		if way.length() > 3.0:
			b["pos"] += way.normalized() * minf(way.length(), (210.0 if b["fly"] else 46.0 if not meal else 90.0) * dt)
			b["side"] = 1 if way.x >= 0.0 else -1
			b["walk"] = true
		else:
			b["walk"] = false
		b["up"] = move_toward(b["up"], 26.0 if b["fly"] else 0.0, 90.0 * dt)


# ---------- вид ----------

static func _draw_dove(g, c: CanvasItem, b: Dictionary) -> void:
	if b["st"] == "off" and b["up"] > 700.0:
		return
	var id: int = b["id"]
	var pose := 0
	if b["st"] == "off" and b["t"] > 0.0 or b.get("fly", false):
		pose = 4 + int(g.time * 24.0 + id) % 8
	elif b.get("walk", false):
		pose = 1 + int(g.time * 7.0 + id) % 2
	elif fposmod(g.time * 0.8 + id * 0.37, 2.6) > 1.8 or B["t"] - B["grain"] < 14.0 and fposmod(g.time * 2.0 + id * 0.3, 1.0) > 0.4:
		pose = 3
	var o: Vector2 = b["pos"] - Vector2(0, b["up"])
	if b["up"] < 200.0 and b["pos"].y > at(g, Vector2(0, 2.8)).y:
		c.draw_rect(Rect2(b["pos"] + Vector2(-9, -2), Vector2(18, 3)), Color(0.05, 0.02, 0.1, 0.3))
	Pix.spr(c, "pigeon", (o / 1.5).round() * 1.5, 3, (id % 3) * 12 + pose, b["side"] < 0)
	if b.get("note", false):
		_note(c, o + Vector2(0, 6))


static func draw_high(g, c: CanvasItem) -> void:
	if not on(g):
		return
	for b in B["list"]:
		_draw_dove(g, c, b)
	if waits(g):
		var o := at(g, TABLE) + Vector2(0, -44)
		Pix.spr(c, "pigeon", o, 3, 12, true)
		_note(c, o + Vector2(-20, -26 + sin(g.time * 3.0) * 3.0))


# вместо лица в разговоре: белый голубь на жёрдочке
static func face(g, c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(r, Color("2f6f86"))
	c.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.55), Vector2(r.size.x, r.size.y * 0.45)), Color("c98a52"))
	c.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.55), Vector2(r.size.x, 4)), Color("e8b87a"))
	c.draw_rect(Rect2(r.position + Vector2(8, 112), Vector2(r.size.x - 16, 10)), Color("20192c"))
	c.draw_rect(Rect2(r.position + Vector2(8, 114), Vector2(r.size.x - 16, 6)), Color("9a6638"))
	var beat := fposmod(g.time * 0.8, 3.0)
	Pix.spr(c, "pigeon", r.position + Vector2(r.size.x * 0.5, 118), 9, 12 + (3 if beat > 2.5 else 0))


# дозор: белый голубь над каждым стражником, у края экрана стрелка к ближним
static func draw_watch(g, c: CanvasItem) -> void:
	if watch <= 0.0 or g.houses.on or g.lvl.key == "deep" or g.mode != "play":
		return
	var view := Rect2(g.cam_view, Vector2(1280, 720) / g.zoom).grow(-46.0)
	var far := []
	for e in g.enemies:
		if e.dead or not e.type in ["guard", "watch", "archer", "shield"]:
			continue
		var d: float = e.pos.distance_to(g.hero.pos)
		if d > SEE:
			continue
		if view.has_point(e.pos):
			var o: Vector2 = e.pos + Vector2(sin(g.time * 2.0 + e.pos.x) * 9.0, -112.0 + sin(g.time * 4.0) * 3.0)
			Pix.spr(c, "pigeon", o, 3, 12 + 4 + int(g.time * 20.0) % 8, sin(g.time * 2.0 + e.pos.x + 1.57) < 0.0)
			c.draw_arc(e.pos + Vector2(0, -4), 26.0, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.35), 2.0)
		else:
			far.append([d, e.pos])
	far.sort_custom(func(a, b): return a[0] < b[0])
	for q in far.slice(0, 5):
		var mid := view.get_center()
		var way: Vector2 = q[1] - mid
		var k := minf(view.size.x * 0.5 / maxf(absf(way.x), 0.01), view.size.y * 0.5 / maxf(absf(way.y), 0.01))
		var o := mid + way * k
		var a := clampf(1.25 - q[0] / SEE, 0.35, 1.0)
		var n := way.normalized()
		c.draw_circle(o, 17.0, Color(0.08, 0.06, 0.12, 0.55 * a))
		Pix.spr(c, "pigeon", o + Vector2(0, 14), 3, 12, n.x < 0.0, Color(1, 1, 1, a))
		var tip := o + n * 27.0
		c.draw_colored_polygon(PackedVector2Array([tip, o + n * 18.0 + n.orthogonal() * 8.0, o + n * 18.0 - n.orthogonal() * 8.0]), Color(1.0, 0.45, 0.35, a))


# сколько ещё летают: строка под часами. Возвращает, где писать следующую
static func draw_line(g, c: CanvasItem, f: Font, y: float) -> float:
	if watch <= 0.0 or g.houses.on or g.lvl.key == "deep":
		return y
	g._ink(c, f, Vector2(0, y), "Дозор голубей %d:%02d" % [int(watch) / 60, int(watch) % 60], HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 14, Color("e8f2ff"))
	return y + 20.0


static func _draw_loft(c: CanvasItem, o: Vector2) -> void:
	if _loft == null:
		_loft = ImageTexture.create_from_image(_loft_art())
	Pix.shadow(c, o + Vector2(0, -4), 92.0, 0.45)
	var sz: Vector2 = _loft.get_size() * 1.5
	c.draw_texture_rect(_loft, Rect2((o + Vector2(-sz.x * 0.5, 4.0 - sz.y)).round(), sz), false)


# глиняное основание, над ним деревянные гнёзда в четыре окна и три ряда, сверху камышовый навес
static func _loft_art() -> Image:
	var w := 132
	var h := 124
	var i := F.blank(w, h)
	var clay := Color("b08458")
	var wood := Color("9a6638")
	for y in range(96, h - 2):
		for x in range(8, w - 8):
			i.set_pixel(x, y, F.tone(clay, (F.h(x / 3, y / 2, 71) - 0.5) * 0.14 - (y - 96) * 0.006))
	F.box(i, 8, 96, w - 16, 2, F.tone(clay, 0.2))
	F.box(i, 8, h - 4, w - 16, 2, F.tone(clay, -0.35))
	F.box(i, 4, 18, w - 8, 78, F.tone(wood, -0.35))
	for y in range(20, 94):
		for x in range(6, w - 6):
			i.set_pixel(x, y, F.tone(wood, (F.h(x / 9, 3, 72) - 0.5) * 0.16 + (F.h(x, y / 7, 73) - 0.5) * 0.10 - (0.3 if x % 15 == 0 else 0.0)))
	for r in 3:
		for k in 4:
			var x := 16 + k * 27
			var y := 26 + r * 23
			F.box(i, x - 2, y - 1, 22, 17, F.tone(wood, -0.5))
			F.ell(i, x + 9, y + 6, 9.6, 8.0, F.tone(wood, -0.5))
			F.ell(i, x + 9, y + 7, 8.0, 7.0, Color("241824"))
			F.box(i, x + 1, y + 7, 17, 8, Color("241824"))
			for q in 7:
				F.box(i, x + 1 + q * 2 + int(F.h(q, k, r) * 2), y + 12 + q % 2, 3, 2, [Color("d8b45a"), Color("b8923e")][q % 2])
		F.box(i, 8, 26 + r * 23 + 16, w - 16, 3, F.tone(wood, 0.22))
		F.box(i, 8, 26 + r * 23 + 19, w - 16, 1, F.tone(wood, -0.5))
	for x: int in [4, w - 9]:
		F.box(i, x, 14, 5, 84, F.tone(wood, -0.15))
		F.box(i, x, 14, 2, 84, F.tone(wood, 0.15))
	for x in range(0, w):      # камыш
		var d := int(F.h(x, 1, 74) * 5)
		F.box(i, x, 6 + int(F.h(x, 2, 75) * 3), 1, 14 + d, F.tone(Color("c9a654"), (F.h(x, 3, 76) - 0.5) * 0.5))
	F.box(i, 0, 11, w, 2, Color("8a6a34"))
	return F.rim(i)


static func _draw_trough(g, c: CanvasItem, o: Vector2) -> void:
	Pix.shadow(c, o + Vector2(0, -2), 30.0, 0.4)
	c.draw_rect(Rect2(o + Vector2(-32, -17), Vector2(64, 18)), Color("20192c"))
	c.draw_rect(Rect2(o + Vector2(-30, -15), Vector2(60, 14)), Color("9a6638"))
	c.draw_rect(Rect2(o + Vector2(-30, -15), Vector2(60, 3)), Color("c48a4e"))
	c.draw_rect(Rect2(o + Vector2(-26, -11), Vector2(52, 7)), Color("4a2e1c"))
	if st["day"] == g.day_n:
		for k in 15:
			c.draw_rect(Rect2(o + Vector2(-25 + k * 3.4, -10 + (k * 7) % 4), Vector2(3, 3)), Color("f0cf6a") if k % 3 else Color("c99a3a"))
	if B["t"] - B["grain"] < 14.0:
		for k in 26:
			var v := Vector2.from_angle(k * 2.4) * Vector2(34.0 + (k * 13) % 38, 20.0 + (k * 7) % 20)
			c.draw_rect(Rect2((o + v).round(), Vector2(3, 3)), Color("f0cf6a"))


static func _draw_table(g, c: CanvasItem, o: Vector2) -> void:
	Pix.shadow(c, o + Vector2(0, -2), 28.0, 0.4)
	for x in [-25.0, 19.0]:
		c.draw_rect(Rect2(o + Vector2(x, -18), Vector2(8, 18)), Color("20192c"))
		c.draw_rect(Rect2(o + Vector2(x + 2, -16), Vector2(4, 14)), Color("7a4c28"))
	c.draw_rect(Rect2(o + Vector2(-31, -34), Vector2(62, 20)), Color("20192c"))
	c.draw_rect(Rect2(o + Vector2(-29, -32), Vector2(58, 12)), Color("b87a42"))
	c.draw_rect(Rect2(o + Vector2(-29, -32), Vector2(58, 3)), Color("d8a060"))
	c.draw_rect(Rect2(o + Vector2(-29, -20), Vector2(58, 4)), Color("7a4c28"))
	c.draw_rect(Rect2(o + Vector2(-20, -31), Vector2(18, 11)), Color("f6e8c4"))
	for k in 3:
		c.draw_rect(Rect2(o + Vector2(-17, -29 + k * 3), Vector2(12 - k * 3, 1)), Color("5a4634"))
	c.draw_rect(Rect2(o + Vector2(9, -36), Vector2(9, 11)), Color("20192c"))      # чернильница и калам
	c.draw_rect(Rect2(o + Vector2(11, -34), Vector2(5, 7)), Color("2f7f92"))
	c.draw_line(o + Vector2(14, -34), o + Vector2(24, -52), Color("20192c"), 5.0)
	c.draw_line(o + Vector2(14, -34), o + Vector2(24, -52), Color("d8b45a"), 2.0)


# ---------- пол и город вокруг ----------

# для roofs.gd: крыши города лежат везде, кроме нашей
class Around extends RefCounted:
	var W := 0
	var H := 0
	var look := "bazaar"
	var season := 0
	var own := PackedByteArray([1])
	var plan
	func is_floor(x: int, y: int) -> bool:
		return plan.is_floor(x - 1, y) and plan.is_floor(x + 1, y) and plan.is_floor(x, y - 2) and plan.is_floor(x, y + 1)      # соседние крыши подходят вплотную
	func is_own(_x: int, _y: int) -> bool:
		return false


static func paint(plan) -> Image:
	var N := F.T
	var im := Image.create(plan.W * N, plan.H * N, false, Image.FORMAT_RGBA8)
	im.fill(Color("241a20"))
	var a := Around.new()
	a.W = plan.W
	a.H = plan.H
	a.plan = plan
	Roofs.paint(im, a)
	var r: Array = plan.rooms[0]
	var o := Vector2i(r[0], r[1]) * N
	var s := Vector2i(r[2], r[3]) * N
	var tone := Color("b8895a")
	# стена дома под крышей
	F.box(im, o.x, o.y + s.y, s.x, 58, F.tone(tone, -0.34))
	F.box(im, o.x, o.y + s.y, s.x, 5, F.tone(tone, -0.55))
	for x in range(o.x + 22, o.x + s.x - 24, 52):
		F.box(im, x, o.y + s.y + 16, 18, 28, Color("20192c"))
		F.box(im, x + 2, o.y + s.y + 18, 14, 24, Color("6a4a3a"))
		F.box(im, x + 8, o.y + s.y + 18, 2, 24, Color("20192c"))
	for y in range(o.y, o.y + s.y):
		for x in range(o.x, o.x + s.x):
			var n := F.h(x / 5, y / 3, 81) * 0.5 + F.h(x / 2, y / 2, 82) * 0.3 + F.h(x, y, 83) * 0.2
			var c := F.tone(tone, (n - 0.5) * 0.18)
			if F.h(x / 26, y / 19, 84) > 0.86:
				c = F.tone(c, -0.07)
			im.set_pixel(x, y, c)
	for k in 160:      # солома в глине и трещины
		var q := Vector2i(o.x + 6 + int(F.h(k, 1, 85) * (s.x - 14)), o.y + 12 + int(F.h(k, 2, 86) * (s.y - 22)))
		F.box(im, q.x, q.y, 2 + k % 4, 1, F.tone(tone, 0.2 if k % 3 else -0.22))
	# бортик по краю
	for e in [Rect2i(o.x - 4, o.y - 6, s.x + 8, 9), Rect2i(o.x - 4, o.y - 6, 9, s.y + 10), Rect2i(o.x + s.x - 5, o.y - 6, 9, s.y + 10), Rect2i(o.x - 4, o.y + s.y - 5, s.x + 8, 9)]:
		F.box(im, e.position.x, e.position.y, e.size.x, e.size.y, F.tone(tone, 0.16))
		F.box(im, e.position.x, e.position.y, e.size.x, 1, F.tone(tone, 0.34))
		F.box(im, e.position.x, e.end.y - 1, e.size.x, 1, F.tone(tone, -0.3))
	F.box(im, o.x + 5, o.y + 3, s.x - 10, 4, F.tone(tone, -0.24))
	# лаз с лестницей
	var h := o + Vector2i(EXIT * N) - Vector2i(14, 12)
	F.box(im, h.x - 2, h.y - 2, 32, 22, F.tone(tone, 0.3))
	F.box(im, h.x, h.y, 28, 18, Color("20192c"))
	for x: int in [6, 20]:
		F.box(im, h.x + x, h.y - 6, 3, 22, Color("a8743e"))
	for k in 3:
		F.box(im, h.x + 6, h.y - 2 + k * 6, 16, 2, Color("c48a4e"))
	return im
