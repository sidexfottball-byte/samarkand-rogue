extends RefCounted
# Холод зимой: у вора есть тепло 0..100. На снегу оно тает, ночью и в снегопад быстрее, у огня и под крышей прибывает.
# Тулуп, войлок и чапан держат тепло дольше. Горячая еда, чай и баня греют сразу. На нуле мороз забирает сердечки, последнее не тронет.
# В логове тепло своё у каждой комнаты: огонь, войлок на стенах, ковры и ступень комнаты (grow.gd). Полоска внизу слева.
const FULL := 260.0          # секунд от тепла до нуля днём, стоя, в одной рубахе
const COLD := 50.0           # ниже мёрзнет
const BITTER := 25.0         # ниже ноги не идут
const BITE := 22.0           # раз во сколько секунд мороз на нуле забирает сердце
const FIRE := 150.0          # так близко греет огонь
const TORCH := 105.0
# во сколько раз медленнее мёрзнешь
const COAT := {"postin": 0.25, "felt": 0.38, "dev": 0.45, "chapan": 0.5, "uniform": 0.7, "leather": 0.8, "pocket": 0.8, "black": 0.85, "lamellar": 0.95, "mail": 1.1, "heavy": 1.1, "mirror": 1.1}
const HOT := {"shurpa": 45.0, "lagman": 35.0, "shirguruch": 35.0, "plov": 30.0, "manty": 28.0, "barak": 24.0, "samsa": 20.0, "qsamsa": 20.0, "shashlik": 20.0, "baliq": 14.0}
const FIRES := ["tandir", "kazan", "forge", "horn", "samovar", "brazier", "gulxan"]
# чем греется комната логова
const ROOM := {"kazan": 22.0, "tandir": 26.0, "horn": 30.0, "sandal": 34.0, "brazier": 24.0, "samovar": 8.0, "lantern": 3.0, "lamp": 3.0, "brass": 3.0, "candles": 2.0, "wall_lamp": 3.0}
const FELT := 10.0
const BARE := 30.0           # пустая комната в мороз
const WORDS := [[80.0, "тепло"], [55.0, "терпимо"], [40.0, "прохладно"], [0.0, "холодно"]]

static var warm := 100.0
static var force := false    # проверки
static var near := 0.0       # сколько тепла даёт место, в секунду
static var look_t := 0.0
static var bite_t := BITE
static var brr := 4.0
static var told := 0         # о чём уже сказано: 1 мёрзнет, 2 совсем плохо
static var room := 100.0     # тепло комнаты логова, где вор стоит
static var room_t := 0.0
static var _rime: ImageTexture


static func data() -> Dictionary:
	return {"warm": warm}


static func restore(d) -> void:
	warm = clampf(float(d.get("warm", 100.0)), 0.0, 100.0) if d is Dictionary else 100.0
	near = 0.0
	look_t = 0.0
	bite_t = BITE
	told = 0
	room_t = 0.0


static func winter(g) -> bool:
	return g.season() == 3 and (force or not g.autotest and not g.scn)


# мороз достаёт вора: на улице города, но не под землёй и не на уроке
static func on(g) -> bool:
	return winter(g) and g.lvl != null and not g.lvl.key in ["deep", "school"]


static func indoors(g) -> bool:
	return g.houses.on or g.streets.place != "street"


# во сколько раз одежда держит тепло
static func coat(g) -> float:
	var body := String(g.worn.get("body", ""))
	var k: float = COAT.get(body, 1.0) if not g.Suits.KINDS.has(body) or not g.Suits.broken(body) else 0.9
	if g.dress.on != "" and k > 0.75:
		k = 0.75      # поверх рубахи ещё один наряд
	return k * (0.92 if String(g.worn.get("head", "")) != "" else 1.0)


# огонь рядом: сколько прибавит в секунду
static func fire(g) -> float:
	var at: Vector2 = g.hero.pos
	var best := 0.0
	for p in g.props:
		if p["name"] in FIRES and not p.get("broken", false):
			var d: float = at.distance_to(p["pos"])
			if d < FIRE:
				best = maxf(best, 11.0 * (1.0 - 0.45 * d / FIRE))
	if best == 0.0:
		for t: Vector2 in g.lvl.torches:
			if at.distance_to(t + Vector2(0, 70)) < TORCH:
				return 3.0
		for l: Vector4 in g.lamps:
			if at.distance_to(Vector2(l.x, l.y + 60)) < TORCH:
				return 3.0
	return best


# сколько тепла уходит в секунду
static func loss(g) -> float:
	var k: float = coat(g) * (1.35 if not g._clock_is_day() else 1.0) * (1.0 + 0.5 * g.air.rain)
	if g._hurries():
		k *= 0.85      # на ходу теплее
	if g.air.shelter:
		k *= 0.6
	return 100.0 / FULL * k


static func tick(g, dt: float) -> void:
	if not on(g):
		if warm < 100.0:
			gain(g, 8.0 * dt)
		return
	if _rime == null:      # инеем занимаемся сразу, пока экран ещё в заставке
		_rime = _bake()
	look_t -= dt
	if look_t <= 0.0:
		look_t = 0.35
		near = 7.0 if indoors(g) else fire(g)
	var h = g.hero
	var was := warm
	if near > 3.5:
		warm = minf(100.0, warm + near * dt)
	elif near > 0.0:      # факел: не согреет до конца, но и замёрзнуть не даст
		warm = move_toward(warm, maxf(warm, 60.0), near * dt)
	else:
		warm = maxf(0.0, warm - loss(g) * dt)
	if warm > COLD + 15.0:
		told = 0
	if warm < COLD and told < 1:
		told = 1
		g._say("Ты мёрзнешь! К огню, в любой дом или поешь горячего.", 5.0)
	if warm < BITTER and told < 2:
		told = 2
		g._say("Совсем замёрз, ноги не идут! Скорее к тандыру или в дом.", 5.0)
	if warm < COLD and warm <= was and h.hide == null:
		brr -= dt
		if brr <= 0.0:
			brr = randf_range(7.0, 12.0)
			g._float(["Бр-р-р...", "Холодно...", "Зуб на зуб не попадает"][randi() % 3], h.pos + Vector2(-40, -100), Color("cfe8ff"))
	if warm > 0.0:
		bite_t = minf(BITE, bite_t + dt)
		return
	bite_t -= dt
	if bite_t > 0.0 or h.dead or h.hide != null or h.roll_t > 0.0:
		return
	bite_t = BITE
	if h.hp > 1 and not g.god:
		h.hp -= 1
		g._float("Мороз кусает!  -1 ♥", h.pos + Vector2(-70, -104), Color("9fd0ff"))
	elif h.faint_t <= 0.0:
		h.faint_t = 2.5
		h.steal = null
		h.pick = null
		h.trade = null
		g._float("Окоченел!", h.pos + Vector2(-44, -104), Color("9fd0ff"))


static func gain(_g, n: float) -> void:
	warm = minf(100.0, warm + n)


# зимой в воду
static func dip(g) -> void:
	if on(g):
		warm = maxf(0.0, warm - 40.0)
		g._float("Ледяная вода!", g.hero.pos + Vector2(-60, -116), Color("9fd0ff"))


# поел горячего
static func ate(g, id: String) -> void:
	if winter(g) and HOT.has(id) and warm < 100.0:
		gain(g, HOT[id])
		g._float("Согрелся", g.hero.pos + Vector2(-34, -116), Color("ffb870"))


# ноги на морозе
static func pace(g) -> float:
	return lerpf(0.74, 1.0, warm / BITTER) if warm < BITTER and on(g) else 1.0


# ---------- логово ----------

# тепло комнаты зимой: {warm, id, fires, felt}
static func room_of(g, id: String) -> float:
	var u = g.Yard.Burrow
	var out: float = BARE + 12.0 * u.Grow.plus(id) if id != "" else BARE
	if id == "":
		return out
	var r: Rect2i = u.Grow.rect(id)
	var lot: Dictionary = u.lot
	var felt := 0.0
	var rugs := 0.0
	for k in lot["blocks"]:
		var name: String = lot["blocks"][k][0]
		var hang: bool = u.B.LIST[name].has("hang")
		if not r.has_point(u.cell(k) + (Vector2i.DOWN if hang else Vector2i.ZERO)) or lot.get("off", {}).has(k):
			continue
		if name == "kigiz":
			felt = minf(3.0 * FELT, felt + FELT)
		elif u.B.LIST[name].has("rug"):
			rugs = minf(12.0, rugs + 6.0)
		else:
			out += ROOM.get(name, 0.0)
	if id == "hall":
		out += 14.0      # факелы и старый ковёр
	return clampf(out + felt + rugs + u.Gears.heat(r), 0.0, 100.0)


static func here(g) -> String:
	var u = g.Yard.Burrow
	return u.Grow.at(u.at(g.den.pos))


static func lair(g, dt: float) -> void:
	if not winter(g):
		room = 100.0
		gain(g, 20.0 * dt)
		return
	room_t -= dt
	if room_t <= 0.0:
		room_t = 0.4
		room = room_of(g, here(g))
	warm = move_toward(warm, maxf(room, minf(warm, BARE)), (6.0 if room > warm else 0.35) * dt)


static func word(n: float) -> String:
	for q in WORDS:
		if n >= q[0]:
			return q[1]
	return ""


# выспался: в холодной комнате толком не отдохнуть. true — замёрз
static func slept(g) -> bool:
	if not winter(g):
		warm = 100.0
		return false
	var n := room_of(g, here(g)) if g.mode == "lair" else BARE
	warm = n
	return n < 55.0


# ---------- вид ----------

static func bar(c: CanvasItem, f: Font, at: Vector2, t: float) -> void:
	var low := warm < COLD
	var col := Color("f08a3c") if not low else (Color("8cc4f0") if warm >= BITTER or int(t * 4.0) % 2 == 0 else Color("e8f6ff"))
	_mark(c, at + Vector2(16, 15), low)
	c.draw_string(f, at + Vector2(32, 20), "Тепло", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("f1ddb2"))
	var box := Rect2(at + Vector2(80, 11), Vector2(132, 9))
	c.draw_rect(box.grow(1.5), Color("120e1a"))
	c.draw_rect(box, Color("352c40"))
	c.draw_rect(Rect2(box.position, Vector2(box.size.x * warm / 100.0, box.size.y)), col)
	c.draw_rect(Rect2(box.position, Vector2(box.size.x * warm / 100.0, 3)), col.lightened(0.3))
	c.draw_rect(Rect2(box.position.x + box.size.x * COLD / 100.0, box.position.y - 2, 1.5, 13), Color(1, 1, 1, 0.45))


# огонёк или снежинка
static func _mark(c: CanvasItem, p: Vector2, cold: bool) -> void:
	if cold:
		for k in 3:
			var v := Vector2.from_angle(k * PI / 3.0 + PI / 6.0) * 8.0
			c.draw_line(p - v, p + v, Color("bfe4ff"), 2.0)
		c.draw_circle(p, 2.5, Color("ffffff"))
		return
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(6, 1), p + Vector2(4, 7), p + Vector2(-4, 7), p + Vector2(-6, 1)]), Color("e8622c"))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3), p + Vector2(3, 3), p + Vector2(2, 7), p + Vector2(-2, 7), p + Vector2(-3, 3)]), Color("ffd86a"))


# иней ползёт с краёв экрана, чем холоднее, тем дальше
static func draw(g, c: CanvasItem) -> void:
	if not on(g) and not (g.mode == "lair" and winter(g)):
		return
	if warm < COLD:
		if _rime == null:
			_rime = _bake()
		c.draw_texture_rect(_rime, Rect2(0, 0, 1280, 720), false, Color(1, 1, 1, clampf((COLD - warm) / COLD, 0.0, 1.0) * 0.85))
	if g.hero.dead or g.Yard.building:
		return
	var f := ThemeDB.fallback_font
	var at := Vector2(24, 600) if g.mode != "lair" else Vector2(24, 675)
	g.Frame.panel(c, Rect2(at.x, at.y, 224, 31), 1.0, false)
	bar(c, f, at, g.time)
	var s := ""
	if g.mode == "lair":
		s = "В комнате %s: %d" % [word(room), int(room)]
	elif near > 3.5:
		s = "Греешься"
	elif near > 0.0:
		s = "Факел чуть греет"
	elif warm < COLD:
		s = "Мёрзнешь: к огню, в дом или поешь горячего"
	if s != "":
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		g.Frame.panel(c, Rect2(at.x + 230, at.y, w + 24, 31), 1.0, false)
		c.draw_string(f, at + Vector2(242, 21), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffd9a0") if near > 0.0 or g.mode == "lair" and room >= 55.0 else Color("cfe8ff"))


static func _bake() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 12
	n.frequency = 0.045
	n.fractal_octaves = 3
	var im := Image.create(320, 180, false, Image.FORMAT_RGBA8)
	for y in 180:
		for x in 320:
			var d := minf(minf(x, 319 - x), minf(y, 179 - y) * 1.15)
			var k := 1.0 - d / (34.0 + 26.0 * n.get_noise_2d(x, y))
			if k <= 0.0:
				continue
			var vein := absf(n.get_noise_2d(x * 2.6 + y * 0.9, y * 2.6 - x * 0.7)) < 0.06
			im.set_pixel(x, y, Color(Color("f2faff") if vein else Color("a9cdea"), snappedf(clampf(k * (1.0 if vein else 0.62), 0.0, 0.9), 0.1)))
	return ImageTexture.create_from_image(im)
