extends RefCounted
# Городская баня: заплатил банщику, разделся до полотенца, окунулся в бассейн и вышел чистым (wash.gd).
# Раздевалка: в чужих узелках кошельки и одежда, но и к узелку вора может подойти чужая рука. Успеешь выйти из воды — вернёшь.
const Wash := preload("res://wash.gd")
const Art := preload("res://house_art.gd")
const TS := 48.0
const COST := 3
const SOAK := 6.0           # секунд в воде до чистоты
const SNEAK := 3.5          # столько чужак роется в узелке
const PURSE := 60           # больше из кошелька не унесёт
const GARB := ["farmer", "water", "dervish"]      # что бывает в чужом узелке
const WHERE := Vector2(0.75, -0.7)      # где сидит вор: клетки от края бассейна

static var on := false          # вор в полотенце
static var soak := -1.0         # сколько уже в воде, -1 — на суше
static var washed := false
static var grime := 0
static var count := 0           # сколько раз мылся: в первый раз не крадут
static var risk := false        # сегодня к узелку подойдут
static var rob = null
static var fuss := -1.0         # когда хватятся пропажи
static var spot := Vector2.ZERO
static var edge := Vector2.ZERO
static var bench := Vector2.ZERO


static func data() -> Dictionary:
	return {"count": count}


static func restore(d) -> void:
	reset()
	count = maxi(0, int(d.get("count", 0))) if d is Dictionary else 0


static func reset() -> void:
	on = false
	soak = -1.0
	washed = false
	risk = false
	rob = null
	fuss = -1.0


# ---------- раздеться и одеться ----------

static func furnish(g, houses, x: float, y: float) -> void:
	bench = Vector2(x, y) * TS
	var p: Dictionary = houses.Places._use(g, "undress", x, y, [[Vector2(-30, -10), 18.0], [Vector2(0, -10), 18.0], [Vector2(30, -10), 18.0]], "", strip)
	p["draw"] = func(c, q):
		g.Pix.shadow(c, q["pos"] + Vector2(0, -3), 30.0, 0.4)
		Art.spr(c, "bench", q["pos"], 0)
		if on and (rob == null or not rob.job.get("got", false)):
			Art.spr(c, "bundle", q["pos"] + Vector2(-20, -24), 3)
		elif not on:
			towels(c, q["pos"] + Vector2(0, -26))
	label(p)


# стопка чистых полотенец на лавке
static func towels(c: CanvasItem, at: Vector2) -> void:
	for s in 2:
		for k in 3:
			var r := Rect2(at + Vector2(-34 + s * 38, -4.5 - k * 6), Vector2(30, 6))
			c.draw_rect(r, Color("4a3f4c"))
			c.draw_rect(r.grow_individual(-1.5, -1.5, -1.5, 0), Color("fbf6ea") if k == 2 else Color("e6dccb"))
			c.draw_rect(Rect2(r.position + Vector2(21, 1.5), Vector2(3, 4.5)), Color("c84b38") if s == 0 else Color("2f8fa8"))


static func label(p: Dictionary) -> void:
	p["label"] = "Одеться" if on else "Помыться: %d монеты" % COST


static func strip(g, p: Dictionary) -> void:
	var h = g.hero
	if on:
		dress(g)
		label(p)
		return
	if g._means() < COST:
		g._say("Банщик: «Сначала %d монеты, потом вода»." % COST, 3.0)
		return
	g._pay(COST)
	on = true
	washed = false
	risk = count > 0 and g._clock_is_day() and randf() < 0.4
	g._sfx("coin", null, 0.0)
	g._sfx("rustle", null, -3.0)
	g._say("Вещи в узелке на лавке. Полотенце на пояс и в воду!", 4.0)
	label(p)


static func dress(g) -> void:
	if not on:
		return
	on = false
	soak = -1.0
	g._sfx("rustle", null, -3.0)
	if washed:
		g._float("С лёгким паром!", g.hero.pos + Vector2(-60, -100), Color("bfe8f0"))


# ---------- вода ----------

static func pool(g, houses, x: float, y: float) -> void:
	spot = (Vector2(x, y) + WHERE) * TS
	edge = Vector2(x + WHERE.x, y + 0.75) * TS
	var p: Dictionary = houses.Places._use(g, "dip", x + WHERE.x, y + 0.45, [], "Окунуться", dip)
	p["draw"] = func(_c, _q): pass


static func dip(g, p: Dictionary) -> void:
	if soak >= 0.0:
		out(g)
	elif not on:
		g._say("В одежде в воду нельзя. Лавка и полотенца внизу, у входа.", 3.5)
	else:
		soak = 0.0
		grime = Wash.smell(g)
		g.hero.pos = spot
		g._sfx("splash", spot, 0.0)
	p["label"] = "Вылезти" if soak >= 0.0 else "Окунуться"


static func out(g) -> void:
	soak = -1.0
	g.hero.pos = edge
	g._sfx("splash", edge, -4.0)
	for p in g.props:
		if p["name"] == "dip":
			p["label"] = "Окунуться"
	if on and not washed:
		g._say("Рано вылез: ещё не отмылся.", 2.5)


static func update(g, houses, dt: float) -> void:
	var h = g.hero
	if fuss > 0.0:
		fuss -= dt
		if fuss <= 0.0:
			missed(g, houses)
	if soak < 0.0:
		return
	h.pos = spot
	h.kb = Vector2.ZERO
	h.moving = false
	h.roll_t = 0.0
	h.face = PI / 2.0
	soak += dt
	if soak >= SOAK and not washed:
		washed = true
		count += 1
		Wash.clean(g)
		g.Frost.warm = 100.0
		h.sick_t = 0.0
		g.Chill.cure(g, "Простуда прошла")
		g._float("Чистый!", spot + Vector2(-34, -80), Color("bfe8f0"))
		g._say("Как заново родился. Чистому и цены ниже, и к карману ближе.", 4.0)
		g._save()
	if risk and soak > 1.8:
		risk = false
		intrude(g, houses)
	if soak > 0.6 and (g.inp["move"].length() > 0.3 or g.inp["roll"]):
		out(g)


# ---------- чужая рука в узелке вора ----------

static func intrude(g, houses) -> void:
	rob = houses._man(g, "citizen", (bench + Vector2(-20, -50)) / TS, "sneak", "sneak")
	rob.face = PI / 2.0
	rob.job["t"] = SNEAK
	rob.job["got"] = false
	g._sfx("rustle", bench, 0.0)
	g._say("Шорох в раздевалке: кто-то роется в твоём узелке!", 4.0)


static func sneak(g, houses, e, dt: float) -> void:
	var j: Dictionary = e.job
	j["t"] -= dt
	if not j.get("done", false) and e.pos.distance_to(g.hero.pos) < 54.0 and soak < 0.0:
		j["done"] = true
		j["got"] = false
		j["t"] = 0.0
		e.jump = 0.45
		g._float("Пусти! Я узелок перепутал!", e.pos + Vector2(-90, -112), Color("ffd08a"))
		g._say("Поймал за руку: всё твоё на месте.", 3.5)
		g._sfx("thief", e.pos, -4.0)
	if j["t"] > 0.0:
		e.face = PI / 2.0
		return
	if not j["got"] and not j.get("done", false):
		j["got"] = true
		j["done"] = false
	var to: Vector2 = (houses.plan.exit_at + Vector2(0, -0.1)) * TS
	if g._follow(e, to, 118.0, dt) or e.pos.distance_to(to) < 26.0:
		if j["got"]:
			lose(g)
		e.gone = true
		houses.folk.erase(e)
		rob = null


static func lose(g) -> void:
	var h = g.hero
	var n := mini(PURSE, ceili(h.coins / 3.0))
	g._pay(n)
	var what := []
	if n > 0:
		what.append("%d монет" % n)
	var id: String = g.dress.on
	if id in g.dress.bought:
		what.append(String(g.Dress.SETS[id]["name"]).to_lower())
		g.dress.bought.erase(id)
		g.dress.on = "thief" if g.dress.has(g, "thief") else "rags"
	g._say("Узелок обчистили! Унесли: %s." % " и ".join(what) if not what.is_empty() else "В твоём узелке рылись, но брать было нечего.", 5.0)
	g._sfx("thief", bench, 0.0)
	g._save()


# ---------- чужие узелки ----------

# вор взял чужой узелок: внутри бывает одежда
static func looted(g, p: Dictionary) -> void:
	if p["name"] != "bundle":
		return
	if fuss < 0.0:
		fuss = 14.0
	if not p.get("garb", false):
		return
	var left := GARB.filter(func(id): return not id in g.dress.bought)
	if left.is_empty():
		g.hero.coins += 8
		g._say("В узелке ещё и рубаха: ушла за 8 монет.", 3.0)
		return
	var id: String = left[randi() % left.size()]
	g.dress.bought.append(id)
	g._say("В узелке %s! Надеть можно дома, он у стойки с одеждой." % String(g.Dress.SETS[id]["name"]).to_lower(), 5.0)


# кто-то вышел одеваться, а узелка нет
static func missed(g, houses) -> void:
	for e in houses.folk:
		if e.job["role"] in ["bath", "dry"] and not e.dead and e.job["step"] == "sit":
			houses._shout(g, e, "Где мои штаны?!")
			return


# ---------- вид ----------

static func ring(g, at: Vector2) -> void:
	var c: CanvasItem = g.world
	c.draw_set_transform(at + Vector2(0, -4), 0.0, Vector2(1.0, 0.35))
	c.draw_arc(Vector2.ZERO, 24.0 + 4.0 * sin(g.time * 2.0 + at.x), 0.0, TAU, 20, Color(0.85, 0.97, 1.0, 0.6), 2.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# полотенце на плечах у тех, кто в воде: at — вода у груди
static func shawl(c: CanvasItem, at: Vector2, edge_c: Color) -> void:
	at = (at / 1.5).round() * 1.5
	for s: float in [-1.0, 1.0]:
		var x := at.x + (7.5 if s > 0.0 else -18.0)
		c.draw_rect(Rect2(x + (0.0 if s > 0.0 else 1.5), at.y - 19.5, 9.0, 15.0), Color("4a3f4c"))      # контур
		c.draw_rect(Rect2(x - (1.5 if s > 0.0 else 0.0), at.y - 18.0, 12.0, 13.5), Color("4a3f4c"))
		c.draw_rect(Rect2(x, at.y - 18.0, 10.5, 12.0), Color("fbf6ea"))
		c.draw_rect(Rect2(x + (7.5 if s > 0.0 else 6.0), at.y - 16.5, 1.5, 10.5), Color("d6cab8"))      # складка
		c.draw_rect(Rect2(x + 3.0, at.y - 15.0, 1.5, 7.5), Color("ece3d0"))
		c.draw_rect(Rect2(x, at.y - 9.0, 10.5, 1.5), edge_c)


# банщика видно сразу: стопка полотенец в руках
static func keeper(g, e) -> void:
	var c: CanvasItem = g.world
	if sin(e.face) > -0.5:
		var side := 0.0 if absf(cos(e.face)) < 0.5 else signf(cos(e.face)) * 9.0
		var at: Vector2 = ((e.pos + Vector2(side, -27)) / 1.5).round() * 1.5
		for k in 3:
			var y := at.y - k * 6.0
			c.draw_rect(Rect2(at.x - 13.5, y - 6.0, 27.0, 7.5), Color("4a3f4c"))
			c.draw_rect(Rect2(at.x - 12.0, y - 4.5, 24.0, 4.5), Color("fbf6ea") if k != 1 else Color("9fd0d4"))
			c.draw_rect(Rect2(at.x - 12.0, y - 1.5, 24.0, 1.5), Color("d6cab8") if k != 1 else Color("6fa8b0"))


# вор в бассейне: true — нарисован
static func draw_hero(g) -> bool:
	var show: Dictionary = g.hero.show if g.net.swapped else {}
	if g.net.swapped and not show.get("water", false) or not g.net.swapped and soak < 0.0:
		return false
	_soaking(g, g.world, spot if not g.net.swapped else g.hero.pos, soak if not g.net.swapped else show["part"] * SOAK, grime if not g.net.swapped else int(show["smell"]))
	return true


static func _soaking(g, c: CanvasItem, spot: Vector2, soak: float, grime: int) -> void:
	var left := clampf(1.0 - soak / SOAK, 0.0, 1.0)
	if grime > 0:
		# грязь расходится по воде и тает
		c.draw_set_transform(spot + Vector2(0, -2), 0.0, Vector2(1.0, 0.4))
		for k in 7:
			var a: float = k * 0.9 + soak * 0.25
			c.draw_circle(Vector2(cos(a), sin(a)) * (16.0 + 7.0 * soak), 9.0 + 2.5 * soak, Color(0.33, 0.22, 0.12, 0.34 * left))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	ring(g, spot)
	g._spr_rig_clip("hero@bath", PI / 2.0, "breathe", int(g.time * 5.0) % 16, spot + Vector2(0, 38.0 + 2.0 * sin(g.time * 1.5)), spot.y)
	# пена
	for k in 14:
		var a: float = k * 0.449 + sin(g.time * 0.6 + k) * 0.15
		var q := spot + Vector2(cos(a) * (25.0 + (k % 3) * 4.5), sin(a) * 9.0 - 4.0 + (k % 2) * 2.0)
		q = (q / 1.5).round() * 1.5
		var r: float = [1.5, 3.0, 4.5][k % 3]
		var tone := Color(0.93, 0.99, 1.0, 0.8 * minf(1.0, soak))
		c.draw_rect(Rect2(q - Vector2(r, r - 1.5), Vector2(r * 2.0, r * 2.0 - 3.0 if r > 1.5 else 1.5)), tone)
		c.draw_rect(Rect2(q - Vector2(r - 1.5, r), Vector2(maxf(1.5, r * 2.0 - 3.0), 1.5)), tone)
		c.draw_rect(Rect2(q + Vector2(1.5 - r, r - 1.5), Vector2(maxf(1.5, r * 2.0 - 3.0), 1.5)), Color(tone, tone.a * 0.7))
