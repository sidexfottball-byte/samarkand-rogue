extends RefCounted
# Первый меч (31.12): в начале игры вору один раз предлагают вытесать деревянную саблю. Можно и отказаться: праща при нём.
# Спрашиваем в логове, когда вор осмотрелся и встал, и только до первого побеждённого хозяина. Дерево на саблю даём сразу.
# Проверка: tools/made_test.gd
const Talk := preload("res://talk.gd")
const Bench := preload("res://bench.gd")
const ID := "wood_sabre"
const STILL := 1.2                               # столько постоял: не перебиваем того, кто бежит

static var force := false                        # для проверки
static var _t := 0.0


static func waits(g) -> bool:
	if g.story.get("first_arm", "") != "" or not g.Bosses.beaten.is_empty() or g.foreign or g.net.swapped or g.net.with_friend() or g.Chapter.active(g):
		return false
	if not force and (not g.live or g.scn or g.autotest or not g._story_seen("prologue")):
		return false
	return g.kits_own == ["sling"] and g.blades_own.is_empty() and g.hero.weapon == null and not g.hero.inv.any(func(it): return it["k"] == "weapon")


static func anvil(g) -> Vector2:
	for o in g.den.objects(g):
		if o["kind"] == "anvil":
			return o["pos"]
	return Vector2.INF


static func tick(g, dt: float) -> void:
	if g.scene != null or g.jail != null or g.inspect != null or Talk.on != null or g.pause.open != "" or g.Yard.building or not g.smithy.work.is_empty() \
			or g.den.leaving >= 0.0 or g.inp["move"].length() > 0.1 or g.tutor.current(g) == "walk" or not waits(g):
		_t = 0.0
		return
	_t += dt
	if _t < STILL or anvil(g) == Vector2.INF:
		return
	_t = 0.0
	g.story["first_arm"] = "asked"
	var lack: int = maxi(0, 3 - g.Yard.have(g, "wood"))
	Talk.open(g, null, g.hero_name if g.hero_name.strip_edges() != "" else "Вор", "me:" + g._portrait_who("Вор"),
		"С одной пращой вблизи придётся туго. На наковальне можно вытесать деревянную саблю%s." % (", доски я припас" if lack > 0 else ""), [
		{"t": "Вытесать саблю", "sub": "дерево 3", "act": func():
			Talk.close()
			_go(g, lack)
			return ""},
		{"t": "Пойду с пращой", "act": func():
			g._lair_say("Передумаешь: наковальня тут, в логове.")
			g._save()
			return ""}])
	g._save()


static func _go(g, lack: int) -> void:
	g.story["first_arm"] = "make"
	if lack > 0:
		g.Yard.gain(g, "wood", lack)
	g._save()
	Bench.open(g, "anvil", anvil(g))
	Bench.look["anvil"] = ID
	Bench.lay(g, ID)


# первая сабля сразу в руке: новичок ещё не знает про сумку
static func made(g, id: String) -> bool:
	if id != ID or g.story.get("first_arm", "") != "make":
		return false
	g.story["first_arm"] = "done"
	if g.hero.weapon == null and not g.hero.inv.is_empty() and g.hero.inv[-1].get("id", "") == ID:
		g.hero.weapon = g.hero.inv.pop_back()
		g.hero.weapon.erase("k")
		g.hero.holster = false
		g.hero.blade_on = ""
		return true
	return false
