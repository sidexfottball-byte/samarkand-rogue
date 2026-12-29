extends RefCounted
# Красота боя, общая для всех драк: золотой след за клинком, искры, замедление на сильном ударе, туман по полу
# и выход босса крупным планом. На урон не влияет. Вдвоём время не замедляем: у друга оно своё.
const Opt := preload("res://options.gd")
const FAR := ["bow", "gun", "scatter", "crossbow", "sling", "disc", "knives", "pot", "pipe"]

static var slow_t := 0.0             # сколько ещё тянуть время, в настоящих секундах
static var slow_k := 1.0
static var rest := 0.0               # замедление не чаще
static var star := {}                # выход босса: {e, name, t}
static var _cloud: ImageTexture


static func clear() -> void:
	slow_t = 0.0
	rest = 0.0
	star = {}


static func alone(g) -> bool:
	return g.live and not g.net.there and not g.coop


# ---------- время ----------

static func slow(g, long: float, k: float, wait := 1.4) -> void:
	if not alone(g) or (rest > 0.0 and long < 0.5):
		return
	slow_t = maxf(slow_t, long)
	slow_k = k
	rest = wait


# настоящее время кадра -> время боя
static func time(g, dt: float) -> float:
	rest = maxf(0.0, rest - dt)
	if not star.is_empty():
		star["t"] += dt
		if star["t"] > 1.7 or star["e"].dead:
			star = {}
	if slow_t <= 0.0 or not alone(g):
		slow_t = 0.0
		return dt
	slow_t -= dt
	return dt * lerpf(slow_k, 1.0, clampf(1.0 - slow_t / 0.12, 0.0, 1.0))


# ---------- удар ----------

# золото за клинком: ровно по мерке удара, гаснет позже самой дуги
static func trail(g, smear, w: Dictionary, spin: bool) -> void:
	if w["kind"] in FAR:
		return
	var h = g.hero
	var reach := float(w["range"])
	if float(w["arc"]) < 0.8 and not spin:
		smear.stab(g, h, "gold", reach, h.face, 0.30)
	else:
		smear.swing(g, h, "gold", reach, h.face + (PI if spin else 0.0), TAU if spin else float(w["arc"]) * 1.1, -1.0 if h.reverse_cut else 1.0, 0.34, 28.0, 0.03)


static func hit(g, e, dmg: int, dir: Vector2) -> void:
	if g.fx.by == "":
		return
	var at: Vector2 = e.pos + Vector2(0, -46)
	var strong: bool = g.fx.fine or dmg >= 5
	g.fx.embers(at, 14 if strong else 6, Color("ffcf5a"), 230.0 if strong else 150.0, 0.6, 40.0, dir * 120.0)
	if strong or e.hp <= 0:
		slow(g, 0.2, 0.3)


# босс пал: миг тянется
static func fall(g, at: Vector2) -> void:
	slow(g, 1.0, 0.22)
	g.fx.embers(at + Vector2(0, -60), 40, Color("ffcf5a"), 300.0, 1.3, 80.0)
	g.fx.ring(at + Vector2(0, -20), 20.0, 190.0, Color("ffe6a0"), 0.5, 9.0)


# ---------- выход босса ----------

static func meet(g, e, name: String) -> void:
	if e.job.has("met"):
		return
	e.job["met"] = true
	if alone(g):
		star = {"e": e, "name": name, "t": 0.0}
		g.title_t = 0.0      # имя района уступает имени босса


static var look: Array = []      # место, на которое смотрит камера, пока летает Нигора: [место, во сколько раз]


# кого показать крупно: [место, во сколько раз] или пусто
static func close(g) -> Array:
	if not look.is_empty() and g.lvl.key == "deep":
		return look
	if Opt.v["zoom"] and g.hero != null and g.lvl.key == "deep":
		var near: Array = g.deep.Foes.Ajdaha.close(g)
		if near.is_empty():
			near = g.deep.Foes.Knight.close(g)
		if not near.is_empty():
			return near
	if star.is_empty() or not Opt.v["zoom"] or star["t"] > 1.3 or g.hero.pos.distance_to(star["e"].pos) > 620.0:
		return []
	var tall: bool = star["e"].job.get("kind", "") == "marid"      # великану нужно место над головой
	return [star["e"].pos + Vector2(0, -190 if tall else -70), 1.3 if tall else 1.6]


static func draw_hud(_g, c: CanvasItem) -> void:
	if star.is_empty():
		return
	var u := clampf(star["t"] / 0.25, 0.0, 1.0) * clampf((1.7 - star["t"]) / 0.3, 0.0, 1.0)
	var bar := 62.0 * smoothstep(0.0, 1.0, u)
	c.draw_rect(Rect2(0, 0, 1280, bar), Color(0.03, 0.01, 0.03))
	c.draw_rect(Rect2(0, 720 - bar, 1280, bar), Color(0.03, 0.01, 0.03))
	var f := ThemeDB.fallback_font
	var at := Vector2(0, 620)
	c.draw_string_outline(f, at, star["name"], HORIZONTAL_ALIGNMENT_CENTER, 1280, 54, 12, Color(0.05, 0.02, 0.04, u))
	c.draw_string(f, at, star["name"], HORIZONTAL_ALIGNMENT_CENTER, 1280, 54, Color(1.0, 0.82, 0.4, u))


# ---------- туман ----------

static func mist(g, c: CanvasItem) -> void:
	if not Opt.v["mist"] or not g.live:
		return
	if _cloud == null:
		var n := FastNoiseLite.new()
		n.frequency = 0.05
		var im := Image.create(96, 48, false, Image.FORMAT_RGBA8)
		for y in 48:
			for x in 96:
				var v := Vector2((x - 47.5) / 48.0, (y - 23.5) / 24.0)
				im.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - v.length(), 0.0, 1.0) * clampf(0.6 + n.get_noise_2d(x, y * 2.0), 0.0, 1.0)))
		_cloud = ImageTexture.create_from_image(im)
	var size := Vector2(420, 190)
	var span := Vector2(1280, 720) + size * 2.0
	for i in 9:
		# клубы привязаны к месту: идёшь — остаются позади
		var drift := Vector2(i * 397.0 + g.time * (9.0 + i % 3 * 5.0), i * 211.0 + sin(g.time * 0.2 + i) * 20.0)
		var at: Vector2 = Vector2(fposmod(drift.x - g.cam.x, span.x), fposmod(drift.y - g.cam.y, span.y)) - size + g.cam
		c.draw_texture_rect(_cloud, Rect2(at.round(), size), false, Color(0.72, 0.64, 0.80, 0.16))
