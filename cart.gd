extends RefCounted
# Арба: чтобы не бегать через весь город. N — доехать прямо к нынешней цели (строка под часами).
# Не во время погони, не с ношей и не по сети. Из логова N сразу выводит на улицу и везёт. Проверка: tools/cart_test.gd
const TS := 48.0
const Ch := preload("res://chapter.gd")

const FAR := 30.0 * TS          # ближе этого быстрее дойти самому
const FADE := 0.8

static var fade := 0.0          # темнота после поездки: гаснет


static func _mine(g) -> bool:
	return not g.foreign and not g.net.swapped and not g.net.with_friend()


static func _quest(g) -> Dictionary:
	var q: Dictionary = g.Goals.now(g)
	return {} if g.Chapter.active(g) else q      # в первой главе всё под боком


# есть ли куда ехать: цель не здесь и не рядом
static func far(g, to := Vector2.INF) -> bool:
	if not _mine(g):
		return false
	var q := _quest(g)
	if q.is_empty():
		return false
	if g.mode == "lair":
		return q["id"] != "lesson"      # урок идёт прямо в логове
	if g.mode != "play" or g.town == null or g.houses.on or g.lvl.key in ["school", "deep"]:
		return false
	if to == Vector2.INF:
		to = g.Goals.spot(g, q)
	return to != g.hero.pos and g.hero.pos.distance_to(to) > FAR


# почему сейчас нельзя; "" — можно
static func why(g) -> String:
	if g.mode == "lair":
		return ""
	var h = g.hero
	if g.scene != null or g.jail != null or g.inspect != null or not g.Stage.on.is_empty() or g.Sneaks.on(g) or g.convoy.here != "":
		return "Сейчас не уехать: сперва закончи дело."
	if g.wanted or g.enemies.any(func(e): return not e.dead and not e.gone and e.state == "chase" and e.pos.distance_to(h.pos) < 900.0):
		return "Погоня! Арбакеш не повезёт, пока за тобой гонятся."
	if h.dead or h.carry != null or h.hide != null or h.ride != null or h.rope != null or h.steal != null or h.pick != null or g.hero_drag != null:
		return "С ношей и посреди дела на арбу не сесть."
	return ""


# свободное место в двух-четырёх шагах от цели, чтобы не свалиться человеку на голову
static func _landing(g, to: Vector2) -> Vector2:
	for r: float in [3.0, 4.0, 2.0, 5.0, 6.0, 8.0, 10.0]:
		for k in 12:
			var a := PI / 2.0 + (k + 1) / 2 * (1.0 if k % 2 == 1 else -1.0) * TAU / 12.0      # сперва снизу: там обычно улица
			var p := to + Vector2.from_angle(a) * r * TS
			var t: Vector2i = g.town.tile_of(p)
			if g.town.is_floor(t.x, t.y) and not g._blocked(p, 14.0) and g.Road.shut_at(g, p) == "":
				return p
	return Vector2.INF


static func ride(g) -> bool:
	if not far(g):
		return false
	var no := why(g)
	if no != "":
		g._say(no, 3.0)
		return false
	if g.mode == "lair":      # выйти своей дверью
		g.Yard.building = false
		g.Yard.Burrow.leave(g)
		g.daytime = g._clock_is_day()
		g.dest = "home"
		g._new_run()
		if g.town == null or g.mode != "play":
			return false
	var q := _quest(g)
	if q.is_empty():
		return false
	var to: Vector2 = g.Goals.spot(g, q)
	g.town.stream(g, 1.0)      # сперва место должно стоять, потом ищем, куда встать
	var from: Vector2 = g.hero.pos
	g.hero.pos = to
	g.town.stream(g, 1.0)
	var at := _landing(g, to)
	if at == Vector2.INF:
		g.hero.pos = from
		g.town.stream(g, 1.0)
		g._say("Туда арба не проедет: дойди пешком.", 3.0)
		return false
	g._leave_everything()
	g.hero.pos = at
	g.hero.kb = Vector2.ZERO
	g.cam_f = at - Vector2(640, 380)
	g.town.stream(g, 1.0)
	g.town.ready_now(g)
	g.Road.slip(g)
	g.Way.pin = {}
	fade = FADE
	g.Guides.did(g, "cart")
	g._sfx("ui_ok", null, 0.0)
	g._say("Арбакеш довёз. Цель рядом: иди по золотой стрелке.", 4.0)
	g._save()
	return true


static func tick(g, dt: float) -> void:
	fade = maxf(0.0, fade - dt)
	if g.inp.get("cart", false) and g.pause.open == "" and g.Talk.on == null:
		ride(g)


# затемнение после поездки; пока ни разу не ездил — объяснение, что это и зачем
static func draw(g, c: CanvasItem) -> void:
	if fade > 0.0:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.02, 0.04, smoothstep(0.0, FADE * 0.7, fade)))
		return
	if not g.Guides.wanted(g) or g.Guides.done(g, "cart") or g.pause.open != "" or g.Talk.on != null or g.scene != null or not g.Stage.on.is_empty():
		return
	var aim: Vector2 = g.Goals._aimed(g)["to"] if g.mode == "play" else Vector2.INF      # цель считана заранее: не каждый кадр
	if g.mode == "play" and aim == Vector2.INF or not g.mode in ["play", "lair"] or not g.smithy.work.is_empty() or not far(g, aim) or why(g) != "":
		return
	Ch.card(c, "Далеко идти? Есть арба", "Арбакеш довезёт прямо к цели, бесплатно. Только не во время погони.", [g.Opt.key_name(g.Opt.code("cart"))], true)
