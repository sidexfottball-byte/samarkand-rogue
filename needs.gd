extends RefCounted
# Жажда рядом с голодом: вода 0..100, капли под лепёшками. В жару и на бегу уходит быстрее, на дно хватает примерно полутора дней.
# Пить: колодец, арык, фонтан и хауз, чай в чайхане, кувшин в логове, дыня и виноград. С собой воду носят в бурдюке: H.
# Здесь же вид голода и жажды: экран темнеет понемногу, а за четверть минуты до обморока всё плывёт, чтобы успеть поесть или попить.
const DRY := 25.0                          # ниже сохнет горло
const DRAIN := 100.0 / (30.0 * 60.0)       # в секунду
const SIPS := 4                            # глотков в бурдюке
const SIP := 30.0
const WARN := 16.0                         # столько секунд до обморока мир плывёт
const DARK := 45.0                         # отсюда начинает темнеть
const TEA := 2
static var water := 100.0
static var skin := false
static var sips := 0
static var cough := 6.0
static var rect: ColorRect
static var copy: BackBufferCopy
static var dim := 0.0
static var swim := 0.0


static func data() -> Dictionary:
	return {"water": water, "skin": skin, "sips": sips}


static func restore(d) -> void:
	water = 100.0
	skin = false
	sips = 0
	dim = 0.0
	swim = 0.0
	if d is Dictionary:
		water = clampf(float(d.get("water", 100.0)), 0.0, 100.0)
		skin = bool(d.get("skin", false))
		sips = clampi(int(d.get("sips", 0)), 0, SIPS) if skin else 0


static func parched() -> bool:
	return water <= 0.0


static func tick(g, dt: float) -> void:
	var h = g.hero
	var k: float = (1.35 if g._hurries() else 1.0) * (1.0 + 1.4 * g.air.sweat(g))
	water = maxf(0.0, water - DRAIN * k * dt * (0.7 if g.Under.gift("caravan") else 1.0))      # бурдюк погонщика
	if water < DRY and h.hide == null:
		cough -= dt
		if cough <= 0.0:
			cough = randf_range(10.0, 16.0)
			g._float("Кхе... пить", h.pos + Vector2(-34, -96), Color("9fd8f0"))
			g._noise(h.pos, 1.1, true)


static func gain(g, n: float) -> void:
	water = minf(100.0, water + n)
	g.hero.faint_cd = maxf(g.hero.faint_cd, WARN + 4.0)
	g.Skies.drunk()


# напился у воды: заодно полный бурдюк
static func drink(g, from := "Вода") -> void:
	g.Farm.fill()      # заодно и кумган для огорода
	gain(g, 55.0)
	g.hero.eat_t = 0.8
	g._sfx("drink", null, 0.0)
	var fill := skin and sips < SIPS
	if skin:
		sips = SIPS
	g._float(from + (" и полный бурдюк" if fill else ""), g.hero.pos + Vector2(-60, -90), Color("9fd8f0"))


# H: глоток из бурдюка
static func sip(g) -> bool:
	if not skin:
		g._say("Бурдюка нет. Его продаёт кожевник Юнус в квартале мастеров.", 3.0)
		return false
	if sips <= 0:
		g._say("Бурдюк пуст. Наполни у колодца, арыка или фонтана.", 3.0)
		return false
	if water >= 97.0:
		g._say("Пить не хочется.", 2.0)
		return false
	sips -= 1
	gain(g, SIP)
	g.hero.eat_t = 0.8
	g._sfx("drink", null, 0.0)
	g._float("Глоток из бурдюка: осталось %d" % sips, g.hero.pos + Vector2(-80, -90), Color("9fd8f0"))
	return true


static func keys(g) -> void:
	var h = g.hero
	if g.inp.get("sip", false) and h.faint_t <= 0.0 and h.eat_t <= 0.0 and h.hide == null and h.trade == null and h.steal == null and h.pick == null and h.atk_t <= 0.0 and h.roll_t <= 0.0:
		sip(g)


# вода под рукой: колодец, фонтан, хауз, арык
static func spring(g) -> String:
	var at: Vector2 = g.hero.pos
	for p in g.props:
		var nm: String = p["name"]
		if nm in ["well", "fountain", "hauz"] and p["kind"] != "use" and not p.get("broken", false):
			var d: float = at.distance_to(p["pos"] + Vector2(0, -22 if nm != "well" else 0)) - {"well": 0.0, "fountain": 40.0, "hauz": 60.0}[nm]
			if d < 72.0:
				return {"well": "Напиться из колодца", "fountain": "Напиться из фонтана", "hauz": "Напиться из хауза"}[nm]
	for d: Vector2 in [Vector2.ZERO, Vector2(0, 40), Vector2(0, -40), Vector2(40, 0), Vector2(-40, 0)]:
		if g.lvl.in_arik(at + d) and not g.Kishlak.dry_now:
			return "Напиться из арыка"
	return ""


static func wants() -> bool:
	return water < 92.0 or skin and sips < SIPS


static func offer(g) -> Dictionary:
	if not wants() or g.hero.eat_t > 0.0 or g.hero.hide != null:
		return {}
	var what := spring(g)
	if what == "":
		return {}
	return {"type": "use", "obj": {"use": func(gm, _p): drink(gm)}, "label": what if water < 92.0 else "Наполнить бурдюк"}


# чайхана: пиала чая из самовара
static func tea(g, _p = null) -> void:
	if water >= 97.0 and g.Chill.ill == 0:
		g._say("Чай подождёт: пить не хочется.", 2.0)
		return
	if g._means() < TEA:
		g._float("Нужно %d монеты" % TEA, g.hero.pos + Vector2(-50, -110), Color("ffb0a0"))
		return
	g._pay(TEA)
	gain(g, 80.0)
	g.Frost.gain(g, 45.0)
	g.hero.eat_t = 0.8
	g._sfx("drink", null, 0.0)
	if not g.Chill.cure(g, "Простуда прошла"):
		g._float("Пиала чая", g.hero.pos + Vector2(-40, -90), Color("9fd8f0"))


static func buy(g) -> bool:
	if skin:
		g._say("Бурдюк у тебя уже есть.", 3.0)
		return false
	skin = true
	sips = SIPS
	g._say("Бурдюк полон: %d глотка. Пить: H. Наполнить можно у любой воды." % SIPS, 5.0)
	return true


static func note() -> String:
	return "вода %d из 100%s" % [int(water), " · бурдюк %d из %d" % [sips, SIPS] if skin else ""]


# логово: кувшин у дастархана
static func jug(g) -> bool:
	var can: bool = g.Farm.fill()
	if not wants():
		g._lair_say("Набрал воды в кумган." if can else "Пить не хочется.")
		return can
	water = 100.0
	if skin:
		sips = SIPS
	g._sfx("drink", null, 0.0)
	g._lair_say("Напился" + (" и наполнил бурдюк." if skin else "."))
	g._save()
	return true


# ---------- вид ----------

const DROP := ["...#...", "..#o#..", "..#o#..", ".#ooo#.", "#owooo#", "#owooo#", "#ooooo#", ".#ooo#.", "..###.."]
const BAG := ["....##..", "...#yy#.", "...####.", "..#bbb#.", ".#blbbb#", "#blbbbb#", "#bbbbbd#", "#bbbbdd#", ".#bddd#.", "..####.."]
const INK := {"#": "1a1626", "b": "8a5a3c", "l": "c08a5a", "d": "5e3a2a", "y": "e0b860"}


static var _pics := {}             # значок одной картинкой: по точкам он рисуется один раз
static func _dots(c: CanvasItem, art: Array, at: Vector2, k: float, inks: Dictionary, full := 1.0) -> void:
	var w: int = String(art[0]).length()
	var key := "%s %s %.2f" % [art[0], inks.get("o", ""), full]
	if not _pics.has(key):
		var im := Image.create_empty(w, art.size(), false, Image.FORMAT_RGBA8)
		for y in art.size():
			for x in w:
				var s: String = art[y][x]
				if s == ".":
					continue
				var ink = inks.get(s, "ffffff")
				if s != "#" and s in "ow" and x >= w * full:
					ink = "3a3a4e"
				im.set_pixel(x, y, Color(ink))
		_pics[key] = ImageTexture.create_from_image(im)
	c.draw_texture_rect(_pics[key], Rect2(at, Vector2(w, art.size()) * k), false)


static func draw(g, c: CanvasItem, first: Vector2, step := 24) -> void:
	var n: int = g.hero.max_hp
	var halves := clampi(ceili(water * n * 2 / 100.0), 0, n * 2)
	var low := water < DRY
	var inks := {"#": "1a1626", "o": "e08a5a" if low else "4aa8d8", "w": "ffd8b0" if low else "c8f0ff"}
	for k in n:
		var bob := roundf(sin(g.time * 5.0 + k) * 1.5) if low else 0.0
		_dots(c, DROP, first + Vector2(k * step - 7, -9 + bob), 2.0, inks, clampi(halves - 2 * k, 0, 2) * 0.5 + (0.08 if halves - 2 * k == 1 else 0.0))
	if skin:
		var at := first + Vector2(n * step - 4, -11)
		_dots(c, BAG, at, 2.0, INK)
		for k in SIPS:
			c.draw_rect(Rect2(at.x + 21, at.y + 15 - k * 5, 8, 4), Color("1a1626"))
			c.draw_rect(Rect2(at.x + 22, at.y + 16 - k * 5, 6, 2), Color("7cc8ee") if k < sips else Color("4a4658"))


# темнота и «плывёт»: доля 0..1 для шейдера
static func look(g) -> Vector2:
	var h = g.hero
	var need := maxf(clampf((DARK - g.hunger) / DARK, 0.0, 1.0), clampf((DARK - water) / DARK, 0.0, 1.0))
	var sway := 0.0
	if g.hunger <= 0.0 or water <= 0.0:
		sway = clampf((WARN - h.faint_cd) / WARN, 0.0, 1.0) * 0.85 + 0.15
	if h.faint_t > 0.0 and (g.hunger <= 0.0 or water <= 0.0):
		return Vector2(1.6, 1.0)
	return Vector2(pow(need, 1.7), sway)


static func screen(g) -> void:
	if rect == null or not is_instance_valid(rect):
		rect = ColorRect.new()
		rect.size = Vector2(1280, 720)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.z_index = 54      # под подсказками (55): голод темнит улицу, а плашки остаются
		var m := ShaderMaterial.new()
		m.shader = load("res://needs.gdshader")
		rect.material = m
		rect.visible = false
		# свежий снимок экрана: без него шейдер видит кадр ещё до света
		copy = BackBufferCopy.new()
		copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		copy.z_index = 53
		copy.visible = false
		g.add_child.call_deferred(copy)
		g.add_child.call_deferred(rect)
	var want := look(g) if g.mode == "play" and not g.hero.dead and not g.school.active else Vector2.ZERO
	var dt: float = minf(0.1, g.get_process_delta_time())
	dim = move_toward(dim, want.x, dt * (1.6 if want.x > 1.0 or dim > 1.0 else 0.7))
	swim = move_toward(swim, want.y, dt * 0.8)
	rect.visible = dim > 0.01 or swim > 0.01
	copy.visible = rect.visible
	if rect.visible:
		var m: ShaderMaterial = rect.material
		m.set_shader_parameter("dark", dim)
		m.set_shader_parameter("swim", swim)
		m.set_shader_parameter("time", g.time)
		m.set_shader_parameter("dry", 1.0 if water < g.hunger else 0.0)
