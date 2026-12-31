extends RefCounted
# Купель в логове: разделся, залез, отмылся и вышел чистым. Денег не берёт, и узелок никто не тронет (в городе bath.gd).
# Чистота та же, что после бани: wash.gd. Движение, E или щелчок — вылезти.
const Wash := preload("res://wash.gd")
const Bath := preload("res://bath.gd")
const StArt := preload("res://stead_art.gd")
const SOAK := 5.0
const UP := 30.0            # вода выше пола на столько

static var seat := {}       # at, back, t, grime, done


static func on() -> bool:
	return not seat.is_empty()


static func reset() -> void:
	seat = {}


static func object(g, at: Vector2) -> Dictionary:
	var n: int = Wash.age(g)
	return {"kind": "tub", "pos": at, "r": 72.0, "verb": "помыться", "info": "даром · " + ("чистый" if n <= Wash.FRESH and Wash.soaped else ("пора: пахнет" if Wash.smell(g) > 0 else "мылся %d дн. назад" % n)), "keep": true, "fail": "",
		"act": func(): return climb(g, at)}


static func climb(g, at: Vector2) -> bool:
	if g.mode != "lair":
		g._say("Мыться у всех на виду? Купель для логова.", 3.0)
		return true
	seat = {"at": at + Vector2(0, 14), "back": g.den.pos, "t": 0.0, "grime": Wash.smell(g), "done": false}
	g.den.pos = seat["at"] + Vector2(0, 1)
	g._sfx("rustle", null, -4.0)
	g._sfx("splash", null, -2.0)
	return true


static func out(g) -> void:
	if not on():
		return
	g.den.pos = seat["back"]
	if not seat["done"]:
		g.den.pop("Рано вылез", g.den.pos + Vector2(0, -100))
	seat = {}
	g._sfx("splash", null, -8.0)


# true — вор в воде, остальное логово ждёт
static func tick(g, dt: float) -> bool:
	if not on():
		return false
	seat["t"] += dt
	if seat["t"] >= SOAK and not seat["done"]:
		seat["done"] = true
		Wash.clean(g)
		g.Frost.warm = 100.0
		g.hero.sick_t = 0.0
		if g.Chill.cure(g, ""):
			g.den.pop("Простуда прошла", seat["at"] + Vector2(0, -134))
		g._sfx("good", null, -4.0)
		g.den.pop("Чистый!", seat["at"] + Vector2(0, -110))
		g._save()
	if seat["t"] > 0.5 and (g.inp["move"].length() > 0.1 or g.inp.get("interact", false) or g.inp.get("left_click", false)):
		out(g)
		for k in ["interact", "left_click", "attack"]:
			g.inp[k] = false
		return false
	return true


static func draw(g, c: CanvasItem) -> void:
	var at: Vector2 = seat["at"] - Vector2(0, UP)
	Bath._soaking(g, c, at, minf(seat["t"] / SOAK, 1.0) * Bath.SOAK, seat["grime"])
	for k in 2:
		StArt.steam(c, at + Vector2(-16 + k * 32, -6), g.time + k * 1.7, 0.8)
	var k := clampf(seat["t"] / SOAK, 0.0, 1.0)
	if k < 1.0:      # сколько осталось мыться
		c.draw_rect(Rect2(at.x - 31, at.y - 92, 62, 8), Color(0, 0, 0, 0.7))
		c.draw_rect(Rect2(at.x - 29, at.y - 90, 58 * k, 4), Color("bfe8f0"))
