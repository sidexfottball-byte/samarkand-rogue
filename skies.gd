extends RefCounted
# Небо, которое меняет игру: гроза, жара и приметы. Дождь, буря и туман считает atmosphere.gd, холод и простуда в frost.gd и chill.gd.
# Гроза: молния на полсекунды освещает улицу, вора видно как днём. Через секунду гремит, и пока гремит, стража его не слышит: ломай, беги, бей.
# Молнии стоят по часам, поэтому у хозяина и у друга они одни и те же.
# Жара: на солнце полоска «Жарко» растёт, дошла до края — напекло: бежит медленнее, пока не остынет. Сердец жара не отнимает.
# Спасают тень, дом, вода и тюбетейка. В сценках, заданиях и с боссом жара стоит на месте, а молний нет.
const Pix := preload("res://pix.gd")
const BOLTS := [32.0, 58.0, 84.0, 110.0]     # на какой секунде грозы бьёт, плюс до десяти секунд
const FLASH := 0.5
const ROLL := 1.1                # от молнии до грома
const LOUD := 3.4                # столько гремит
const LEFT := 0.12               # столько остаётся от шума вора под гром
const BAKE := 70.0               # секунд на солнце, чтобы напекло
const WARN := 55.0
const COOL := 45.0               # отсюда снова бежит как обычно
const OMEN_AT := 22.0            # за столько секунд видно, что погода меняется
static var burn := 0.0           # 0..100
static var baked := false
static var told := false
static var t := -1.0             # сколько прошло от молнии
static var rolled := false
static var taught := false       # про гром сказано один раз за игру
static var last := -1            # какая молния была последней
static var omen := -1            # о какой смене погоды уже сказано


static func data() -> Dictionary:
	return {"burn": burn, "baked": baked, "taught": taught}


static func restore(d) -> void:
	burn = 0.0
	baked = false
	taught = false
	if d is Dictionary:
		burn = clampf(float(d.get("burn", 0.0)), 0.0, 100.0)
		baked = bool(d.get("baked", false)) and burn > COOL
		taught = bool(d.get("taught", false))
	told = burn >= WARN
	last = -1
	omen = -1
	calm()


static func calm() -> void:
	t = -1.0
	rolled = false


static func tick(g, dt: float) -> void:
	_storm(g, dt)
	_heat(g, dt)
	_signs(g)


# ---------- гроза ----------

# номер молнии, которая бьёт в эту секунду, или -1
static func due(clock: float, day: int) -> int:
	var slot := int(clock / 150.0)
	var phase := fposmod(clock, 150.0)
	for k in BOLTS.size():
		var at: float = BOLTS[k] + 10.0 * Pix._h(day * 8 + slot, k, 23)
		if phase >= at and phase < at + 0.4:
			return (day * 8 + slot) * 4 + k
	return -1


static func stormy(g) -> bool:
	return g.air.rain > 0.5 and not g.air.snowy and g.lvl.key not in ["deep", "school"]


static func _storm(g, dt: float) -> void:
	if t >= 0.0:
		t += dt
		if t >= ROLL and not rolled:
			rolled = true
			g._sfx("thunder", null, -9.0 if g.houses.on or g.air.shelter else 0.0)
			g.shake = maxf(g.shake, 0.22)
			if not taught and g.live:
				taught = true
				g._say("Гром! Пока гремит, стража тебя не слышит.", 5.0)
		if t >= ROLL + LOUD:
			calm()
		return
	if not stormy(g) or g.Chill.hushed(g) or g.air.forced >= 0:
		return
	var n := due(g.clock, int(g.day_n))
	if n >= 0 and n != last:
		last = n
		strike(g)


static func strike(_g) -> void:
	t = 0.0
	rolled = false


# 0..1: вспышка, сдвоенная, как у настоящей молнии
static func flash() -> float:
	if t < 0.0 or t > FLASH:
		return 0.0
	return maxf(1.0 - t / 0.14, 0.0) if t < 0.18 else maxf(0.0, 0.8 * (1.0 - (t - 0.18) / (FLASH - 0.18)))


static func loud() -> bool:
	return t >= ROLL and t < ROLL + LOUD


static func hush(g) -> float:
	return LEFT if loud() and g.lvl.key != "deep" else 1.0


# ---------- жара ----------

static func _heat(g, dt: float) -> void:
	var sun: float = g.air.sweat(g) if not g.houses.on and g.streets.place == "street" else 0.0
	if g.lvl.key in ["deep", "school"]:
		sun = 0.0
	if sun > 0.2:
		if not g.Chill.hushed(g):
			var k := (1.25 if g._hurries() else 1.0) * (0.55 if g._wearing("doppi") else 1.0)
			burn = minf(100.0, burn + 100.0 / BAKE * sun * k * dt)
	elif burn > 0.0:
		burn = maxf(0.0, burn - (14.0 if g.air.cool > 0.0 or g.houses.on else 7.0) * dt)
	if burn < 20.0:
		told = false
	elif burn >= WARN and not told:
		told = true
		g._say("Припекает! В тень или к воде, а то голову напечёт.", 5.0)
	if burn >= 100.0 and not baked:
		baked = true
		g._say("Голову напекло: бежишь медленнее. Остынь в тени или у воды.", 5.0)
		g._float("Уф...", g.hero.pos + Vector2(-20, -100), Color("ffb070"))
	elif baked and burn < COOL:
		baked = false
		g._float("Отпустило", g.hero.pos + Vector2(-40, -100), Color("9fd8f0"))


# в заданиях и с боссом жара не мешает
static func pace(g) -> float:
	return 0.8 if baked and not g.Chill.hushed(g) else 1.0


# попил: полегчало
static func drunk() -> void:
	burn = maxf(0.0, burn - 40.0)


static func home(g, dt: float) -> void:
	calm()
	burn = maxf(0.0, burn - 14.0 * dt)
	if burn < COOL:
		baked = false


# ---------- приметы ----------

# какая погода придёт вот-вот: 0, если никакая
static func coming(g) -> int:
	if g.air.forced >= 0 or g.autotest or g.scn:
		return 0
	var clock: float = g.clock + OMEN_AT
	var day: int = g.day_n
	if clock >= g.CYCLE:
		clock -= g.CYCLE
		day += 1
	var k: int = g.air.plan(clock, day)
	var now: int = g.air.plan(g.clock, int(g.day_n))
	if int(clock / 150.0) == int(g.clock / 150.0):      # ещё не началась, но это уже её часы
		return k if g.air.strength < 0.3 and fposmod(g.clock, 150.0) < 20.0 else 0
	return k if k != now else 0


static func _signs(g) -> void:
	var k := coming(g)
	if k == 0 or g.houses.on or g.lvl.key in ["deep", "school"] or g.town == null or g.air.snowy:
		return
	var id := int(g.day_n) * 8 + int((g.clock + OMEN_AT) / 150.0)
	if id == omen or not g.live or g.mode != "play" or not g.air.outside(g, g.hero.pos):
		return
	omen = id
	g._say(g.air.OMEN[k], 5.0)
	if k == 1:
		g._sfx("thunder", null, -16.0)      # ворчит вдалеке


# рядом с часами: какая погода стоит или вот-вот придёт
static func sign_(g) -> String:
	if g.houses.on or g.lvl.key == "deep":
		return ""
	if g.air.strength >= 0.3:
		return ", снег" if g.air.snowy and g.air.kind == 1 else ", гроза" if g.air.kind == 1 else ", " + String(g.air.NAMES[g.air.kind]).to_lower()
	var k := coming(g)
	return "" if k == 0 else ", скоро снег" if g.air.snowy and k == 1 else ", " + String(g.air.SOON[k])


# ---------- рисунок ----------

# полоска там, где зимой тепло: жара бывает только летом
static func draw(g, c: CanvasItem) -> void:
	if burn > 4.0 and g.season() != 3:
		var y: float = g.Vitals.ROW["warm"]
		var a := clampf((burn - 4.0) / 6.0, 0.0, 1.0)
		_sun(c, Vector2(26, y), a)
		var hot := 0.5 + 0.5 * sin(g.time * 9.0) if baked else 0.0
		g.Vitals.row(c, y, "Жарко", burn / 100.0, Color("f0bd45").lerp(Color("ff6a3a"), clampf(burn / 80.0 - 0.25, 0.0, 1.0)).lerp(Color("fff0c0"), hot * 0.5), a)
	var f := flash()
	if f > 0.0:      # днём вспышку иначе не видно; глазам не больно: не белый лист, а голубой отсвет
		var out: bool = not g.houses.on and not g.air.shelter
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.80, 0.88, 1.0, f * (0.26 if out else 0.08)))


static func _sun(c: CanvasItem, o: Vector2, a: float) -> void:
	for k in 8:
		var v := Vector2.from_angle(k * TAU / 8.0)
		c.draw_line(o + v * 5.0, o + v * 9.5, Color(0.1, 0.07, 0.1, a), 4.0)
	for k in 8:
		var v := Vector2.from_angle(k * TAU / 8.0)
		c.draw_line(o + v * 5.5, o + v * 8.5, Color(1.0, 0.76, 0.3, a), 2.0)
	c.draw_circle(o, 5.5, Color(0.1, 0.07, 0.1, a))
	c.draw_circle(o, 4.0, Color(1.0, 0.76, 0.3, a))


# капли пота над головой, пока припекает
static func draw_high(g, c: CanvasItem) -> void:
	if burn < WARN or g.hero.dead or g.hero.hide != null or g.net.swapped:
		return
	for k in (3 if baked else 2):
		var u := fposmod(g.time * 0.9 + k * 0.41, 1.0)
		var side := -1.0 if k % 2 else 1.0
		var at: Vector2 = g.hero.pos + Vector2(side * (12.0 + 9.0 * u), -66.0 - 12.0 * sin(u * PI) + 14.0 * u)
		var col := Color(0.62, 0.86, 1.0, 1.0 - u * u)
		c.draw_rect(Rect2(at.round() - Vector2(3, 3), Vector2(6, 9)), Color(0.1, 0.14, 0.24, col.a * 0.7))
		c.draw_rect(Rect2(at.round() - Vector2(1.5, 1.5), Vector2(3, 6)), col)
