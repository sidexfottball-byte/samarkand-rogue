extends RefCounted
# Промок и простыл. Под дождём вор мокнет: полоска «Мокро» внизу слева, с одежды капает. Под навесом, в доме и у огня сохнет.
# Промок насквозь — простыл: изредка чихает, и стража рядом это слышит. Сердец простуда не отнимает.
# Чих видно заранее: полоска «Чих» дошла до края, вор набирает воздух, на земле круг — докуда слышно. Присел — чихнёт в рукав, тише.
# Лечат чай (чайхана, самовар дома) и баня с купелью. Через DAYS дня проходит само.
# Чиха не бывает в сценках, в заданиях, в бою с боссом, в укрытии и на верёвке: сам по себе он ничего не проваливает.
const Pix := preload("res://pix.gd")
const Needs := preload("res://needs.gd")
const FULL := 75.0           # секунд ливня без навеса, чтобы промокнуть насквозь
const WARN := 50.0           # отсюда капает и сказано, что делать
const FIRST := 12.0          # первый чих после простуды
const GAP := Vector2(26.0, 38.0)
const WIND := 1.2            # набирает воздух
const LEAD := 0.36           # столько в звуке вдоха до самого чиха
const LAST := 1.9            # весь чих
const LOUD := 5.0            # на сколько клеток слышно
const SOFT := 2.0            # присел: в рукав
const DAYS := 2
# где нужна тишина: задания со своей игрой. Пока такое идёт, счёт до чиха стоит
const TASKS := ["barrack", "belt", "bone", "gilam", "karvon", "kishlak", "kitob", "kuznya", "lamps", "mahalla", "moon", "mozaika", "rings", "tightrope", "tray", "water", "weight", "zinda"]

static var soak := 0.0       # 0..100
static var ill := 0          # день, когда простыл. Ноль: здоров
static var next := FIRST     # до чиха
static var gap := FIRST
static var t := -1.0         # идёт чих
static var told := false
static var force := false    # проверки: дождь считается и в них
static var puff := []        # облачка: место, время, сила. И свои, и друга
static var _tasks: Array = []


static func data() -> Dictionary:
	return {"soak": soak, "ill": ill}


static func restore(d) -> void:
	soak = 0.0
	ill = 0
	if d is Dictionary:
		soak = clampf(float(d.get("soak", 0.0)), 0.0, 100.0)
		ill = maxi(0, int(d.get("ill", 0)))
	_rearm(FIRST)
	t = -1.0
	told = false
	puff = []


static func _rearm(n: float) -> void:
	gap = n
	next = n


# сейчас мокнет: дождь, а над головой ничего
static func rained(g) -> float:
	if g.air.snowy or g.streets.place != "street" or g.houses.on or g.lvl.key in ["deep", "school"]:
		return 0.0
	if g.air.shelter or g.air.shade_at(g.hero.pos) or g.hero.hide != null:
		return 0.0
	return g.air.rain


static func tick(g, dt: float) -> void:
	for q in puff:
		q["t"] += dt
		if q["t"] >= 0.0 and q["t"] - dt < 0.0:
			var loud: bool = q["far"] > SOFT
			g._float("А-апчхи!" if loud else "Пчхи", q["at"] + Vector2(-34, -104), Color("ffd08a") if loud else Color("c8bfa8"))
	puff = puff.filter(func(q): return q["t"] < 0.6)
	var h = g.hero
	var wet: float = rained(g)
	if wet > 0.15:
		soak = minf(100.0, soak + 100.0 / FULL * wet * lerpf(0.6, 1.0, minf(1.0, g.Frost.coat(g))) * dt)
	elif soak > 0.0:
		var inside: bool = g.houses.on or g.streets.place != "street"
		soak = maxf(0.0, soak - (9.0 if inside or g.Frost.fire(g) > 3.5 else (4.0 if g.air.hot > 0.3 else 2.2)) * dt)
	if soak < 20.0:
		told = false
	if ill == 0:
		if soak >= WARN and not told:
			told = true
			g._say("Промок! Под навес, в дом или к огню, а то простынешь.", 5.0)
		if soak >= 100.0:
			catch_(g)
		return
	if g.day_n >= ill + DAYS:
		cure(g, "Простуда прошла")
		return
	_sneeze(g, h, dt)


static func catch_(g) -> void:
	ill = maxi(1, g.day_n)
	_rearm(FIRST)
	g._say("Простыл! Чих услышит стража. Лечат чай и баня.", 6.0)
	g._float("Хлюп...", g.hero.pos + Vector2(-28, -100), Color("9fd8f0"))
	g._save()


static func cure(g, word: String) -> bool:
	soak = 0.0
	if ill == 0:
		return false
	ill = 0
	t = -1.0
	if word != "":
		if g.mode == "lair":
			g.den.pop(word, g.den.pos + Vector2(0, -124))
		else:
			g._float(word, g.hero.pos + Vector2(-60, -116), Color("ffd08a"))
	return true


# чих сейчас уместен: вор на ногах, руки свободны, рядом не задание
static func can(g) -> bool:
	var h = g.hero
	if h.dead or h.faint_t > 0.0 or h.hide != null or h.ride != null or h.rope != null or h.trade != null or h.steal != null or h.pick != null or h.eat_t > 0.0:
		return false
	if h.roll_t > 0.0 or h.atk_t > 0.0 or h.kick_t > 0.0 or h.td_t > 0.0 or h.hurt_t > 0.0 or h.cover_t > 0.0 or h.carry != null or g.hero_drag != null or g.Bath.soak >= 0.0:
		return false
	return not hushed(g)


# здесь нужна тишина: сценка, разговор, задание, босс
static func hushed(g) -> bool:
	if not g.Stage.on.is_empty() or g.mode != "play" or g.jail != null or g.scene != null or g.Bosses.on(g) or g.Sneaks.on(g) or g.streets.place != "street" or g.lvl.key == "school":
		return true
	if g.enemies.any(func(e): return not e.dead and e.job.get("boss", false)):      # хозяин логова: у подземных боссов тоже без чиха
		return true
	if _tasks.is_empty():
		for n in TASKS:
			_tasks.append(load("res://%s.gd" % n))
	return _tasks.any(func(s): return not s.q.is_empty())


static func _sneeze(g, h, dt: float) -> void:
	if t < 0.0:
		if hushed(g):
			return
		next = maxf(0.0, next - dt)
		if next <= 0.0 and can(g):
			t = 0.0
			g._float("А-а-а...", h.pos + Vector2(-28, -100), Color("ffd08a"))
		return
	if not can(g):      # ударили, кувыркнулся, заговорили: сбилось, но ненадолго
		t = -1.0
		next = maxf(next, 3.0)
		return
	var was := t
	t += dt
	if was < WIND - LEAD and t >= WIND - LEAD:
		burst(g, h.pos, h.face, reach(g))
		g.net.acts.tell(g, "sneeze", "", h.pos, reach(g))
	if was < WIND and t >= WIND:
		g._noise(h.pos, reach(g), true)
		_rearm(randf_range(GAP.x, GAP.y))
	if t >= LAST:
		t = -1.0


static func reach(g) -> float:
	return SOFT if g.hero.sneaking else LOUD


# сам чих: звук, слово, брызги. Зовёт и друг (net_acts.gd)
static func burst(g, at: Vector2, face: float, far: float) -> void:
	g._sfx("sneeze", at, 0.0 if far > SOFT else -9.0)
	puff.append({"at": at, "dir": Vector2.from_angle(face), "t": -LEAD, "far": far})


static func on() -> bool:
	return t >= 0.0


static func pose() -> Array:
	return ["achoo", mini(10, int(t / WIND * 11.0)) if t < WIND else 11 + clampi(int((t - WIND) / (LAST - WIND) * 5.0), 0, 4)]


# сколько с него капает: 0..1
static func drip() -> float:
	return clampf((soak - 25.0) / 50.0, 0.0, 1.0)


# ---------- рисунок ----------

# на земле, пока набирает воздух: докуда услышат
static func draw_low(g, c: CanvasItem) -> void:
	if t < 0.0 or t > WIND + 0.25:
		return
	var k := clampf(t / WIND, 0.0, 1.0)
	var a := 0.8 * k if t < WIND else 0.9 * (1.0 - (t - WIND) / 0.25)
	var r: float = reach(g) * 48.0 * (0.25 + 0.75 * smoothstep(0.0, 1.0, k))
	c.draw_set_transform(g.hero.pos + Vector2(0, -3), 0.0, Vector2.ONE)
	c.draw_circle(Vector2.ZERO, r, Color(1.0, 0.72, 0.35, a * 0.12))
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, Color(0.08, 0.05, 0.08, a * 0.8), 8.0)
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, Color(1.0, 0.93, 0.62, minf(1.0, a * 1.2)), 4.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_high(_g, c: CanvasItem) -> void:
	for q in puff:
		if q["t"] < 0.0:
			continue
		var k: float = q["t"] / 0.6
		var side: Vector2 = (q["dir"] as Vector2) * Vector2(1.0, 0.7)
		for n in 9:
			var dir := side.rotated((float(n) - 4.0) * 0.16)
			var at: Vector2 = q["at"] + Vector2(0, -40) + dir * (20.0 + (20.0 + (n * 7) % 5 * 5.0) * sqrt(k)) + Vector2(0, 22.0 * k * k)
			var s := 6.0 - 3.0 * k if n % 3 == 0 else 4.0
			c.draw_rect(Rect2(at.round(), Vector2(s, s)).grow(1.5), Color(0.16, 0.3, 0.42, 0.55 * (1.0 - k)))
			c.draw_rect(Rect2(at.round(), Vector2(s, s)), Color(0.86, 0.95, 1.0, 0.85 * (1.0 - k)))


# полоска над остальными: мокрый или скоро чих
static func draw(g, c: CanvasItem) -> void:
	var y: float = g.Vitals.ROW["warm"] - 20.0
	if ill > 0:
		var k := 1.0 if t >= 0.0 else 1.0 - next / gap
		var hot := t >= 0.0 or next < 3.0
		var pulse := 0.5 + 0.5 * sin(g.time * 14.0) if hot else 0.0
		_nose(c, Vector2(20, y - 8))
		g.Vitals.row(c, y, "Чих", k, Color("d8a468").lerp(Color("ff8a5a"), clampf(k * 1.2 - 0.3, 0.0, 1.0)).lerp(Color("fff0c0"), pulse * 0.6))
		y -= 20.0
	if soak > 4.0:
		var ink := {"#": "1a1626", "o": "4aa8d8", "w": "c8f0ff"}
		Needs._dots(c, Needs.DROP, Vector2(19, y - 9), 2.0, ink)
		g.Vitals.row(c, y, "Мокро", soak / 100.0, Color("5ab4e0").lerp(Color("ff8a5a"), clampf((soak - 75.0) / 25.0, 0.0, 1.0)), clampf((soak - 4.0) / 6.0, 0.0, 1.0))


# платок с узелком
static func _nose(c: CanvasItem, at: Vector2) -> void:
	c.draw_rect(Rect2(at + Vector2(0, 2), Vector2(14, 13)), Color("1a1626"))
	c.draw_rect(Rect2(at + Vector2(2, 4), Vector2(10, 9)), Color("e8e0cc"))
	c.draw_rect(Rect2(at + Vector2(2, 10), Vector2(10, 2)), Color("4aa6a0"))
	c.draw_rect(Rect2(at + Vector2(4, 0), Vector2(6, 5)), Color("1a1626"))
	c.draw_rect(Rect2(at + Vector2(6, 2), Vector2(2, 3)), Color("e8e0cc"))
