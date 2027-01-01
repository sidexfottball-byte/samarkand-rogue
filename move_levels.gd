extends RefCounted
# Приём за уровень (01.01: «уровень апнулся, и вот тебе комбо с пояснением»). Порядок в Moves.LEVELS: с уровня 2 по одному.
# Покупать приёмы больше не надо, купленное раньше остаётся. Что получил и какие кнопки жать, говорит окошко,
# когда вокруг спокойно. Не сказанное помнит сохранение: g.story["newmove"]. Проверка: tools/moves_test.gd
const Moves := preload("res://moves.gd")
const Art := preload("res://moves_art.gd")
const Talk := preload("res://talk.gd")

static var force := false          # для проверки


static func wanted(g) -> bool:
	return force or not g.scn and not g.autotest


static func tick(g) -> void:
	if not wanted(g) or g.net.swapped or g.foreign or g.lvl == null or g.lvl.key == "school":
		return
	var fresh := []
	for i in mini(Moves.LEVELS.size(), g.Skills.level - 1):
		var id: String = Moves.LEVELS[i]
		if not Moves.known.has(id):
			Moves.known[id] = true
			fresh.append(id)
	if not fresh.is_empty():
		var list: Array = g.story["newmove"] if g.story.get("newmove") is Array else []
		g.story["newmove"] = list + fresh
		g._save()
		if g.mode == "play":
			g._float("Новый приём!", g.hero.pos + Vector2(-60, -148), Color("ffe08a"))
	_tell(g)


static func words(id: String) -> String:
	var m: Dictionary = Art.move(id)
	var need := "Сабля не нужна." if id in Moves.FREE else String(Moves.NEED[m["weapon"]]) + "."
	return "Новый приём «%s». В драке со стражником жми по очереди: %s. %s" % [m["name"], ", ".join(Moves.keys_of(m)), need]


static func _tell(g) -> void:
	var list = g.story.get("newmove")
	if not list is Array or list.is_empty() or Talk.on != null or g.pause.open != "" or g.scene != null or not g.Stage.on.is_empty() or not g.mode in ["play", "lair"] or not g.smithy.work.is_empty() or Moves.on(g):
		return
	if g.mode == "play" and g.enemies.any(func(e): return not e.dead and e.state == "chase" and e.pos.distance_to(g.hero.pos) < 900.0):
		return
	var ids: Array = list.filter(func(id): return not Art.move(str(id)).is_empty())
	g.story["newmove"] = []
	g._save()
	if ids.is_empty():
		return
	var id := str(ids[-1])
	var text := words(id)
	if ids.size() > 1:      # старое сохранение с уровнем: не сыпать окошками
		text = "Открыто приёмов: %d, все за твои уровни. Например, «%s»: %s." % [ids.size(), Art.move(id)["name"], ", ".join(Moves.keys_of(Art.move(id)))]
	Talk.open(g, null, g.hero_name if g.hero_name.strip_edges() != "" else "Вор", "me:" + g._portrait_who("Вор"), text, [
		{"t": "Понял", "act": func(): return ""},
		{"t": "Посмотреть приём", "act": func():
			Talk.close()
			show(g, id)
			return ""}])


# окно приёмов сразу на этом: там видно, как он выглядит
static func show(g, id: String) -> void:
	g.pause.Station.show(g, 2)
	if not id in Moves.FREE:
		g.pause.Station.weapon = String(Art.move(id)["weapon"])
	g.pause.Station.sel = id
