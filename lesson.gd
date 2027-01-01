extends RefCounted
# Уроки нового (01.01: «даём только с обучением и поменьше лишней инфы»). Медь — когда открылась мастерская:
# переплавить руду в горне и выковать медный нож. Закалка — после Регистана: закалить любое своё оружие.
# Про камень и железо хватает одного окошка. Только новой игре, после глав. Проверка: tools/unlock_test.gd
# Всё лежит в g.story["lesson"]: copper 1 горн, 2 нож; temper 1; 99 — пройдено; say — что ещё не сказано.
const Ch := preload("res://chapter.gd")
const Talk := preload("res://talk.gd")
const Unlock := preload("res://unlock.gd")
const Smelt := preload("res://smelt.gd")
const TS := 48.0
const DONE := 99
const KNIFE := "copper_dagger"
const GOLD := Color("ffcf4a")
const SAY := {
	"stone": "Теперь можно ковать из камня: так же, как из дерева. Камень бьёт сильнее.",
	"iron": "Теперь на наковальне куётся железное оружие и булат.",
	"horn": "Мастерская открыта, в ней горн. Вот медная руда и дрова: переплавь руду в слиток.",
	"knife": "Есть медь! Теперь выкуй у наковальни медный нож.",
	"copper_done": "Медный нож твой. Новую руду бей под старым кладбищем.",
	"temper": "Теперь оружие можно закалять, чтобы било сильнее. Вот железо: закали у наковальни любое своё.",
	"temper_done": "Закалено. Каждая следующая ступень бьёт ещё сильнее.",
}
const TODO := {"horn": "Переплавь медную руду в горне.", "knife": "Выкуй медный нож у наковальни.", "temper": "Закали своё оружие у наковальни."}
# что должно быть под рукой на каждом шаге, чтобы урок не застрял
const NEED := {"horn": {"ore_cu": 2, "wood": 2}, "knife": {"copper": 1, "wood": 1}, "temper": {"iron": 2}}


static func _data(g) -> Dictionary:
	if not g.story.get("lesson") is Dictionary:
		g.story["lesson"] = {}
	return g.story["lesson"]


static func _free(g) -> bool:
	return Unlock.gated(g) and not g.net.swapped and not g.net.with_friend() and not g.Chapter.active(g) and not g.Chapter2.active(g)


static func now(g) -> String:
	if not _free(g) or not g.story.get("lesson") is Dictionary:
		return ""
	var s: Dictionary = g.story["lesson"]
	match int(s.get("copper", 0)):
		1:
			return "horn"
		2:
			return "knife"
	return "temper" if int(s.get("temper", 0)) == 1 else ""


static func _say(g, id: String) -> void:
	var s := _data(g)
	if not s.get("say") is Array:
		s["say"] = []
	s["say"].append(id)
	g._save()


static func _tempered(g) -> int:
	return g.smithy.temper.values().reduce(func(a, b): return a + int(b), 0)


# медное своими руками уже лежит в сумке или в руке
static func _forged(g) -> bool:
	return (g.hero.inv + [g.hero.weapon]).any(func(it): return it is Dictionary and String(it.get("id", "")).begins_with("copper_") and g.Mettle.forged(it))


static func _give(g, step: String) -> void:
	for r in NEED.get(step, {}):
		var lack: int = NEED[step][r] - g.Yard.have(g, r)
		if lack > 0:
			g.Yard.gain(g, r, lack)


static func _start(g, key: String, step: String) -> void:
	_data(g)[key] = 1
	_give(g, step)
	_say(g, step)


static func tick(g) -> void:
	if not _free(g) or g.scene != null or not g.Stage.on.is_empty():
		return
	var s := _data(g)
	for what in ["stone", "iron"]:
		if not s.has(what) and Unlock.open(g, what):
			s[what] = DONE
			_say(g, what)
	if not s.has("copper") and Unlock.open(g, "copper"):
		_start(g, "copper", "horn")
	elif int(s.get("copper", 0)) == DONE and not s.has("temper") and Unlock.open(g, "temper"):
		s["temper_n"] = _tempered(g)
		g.Talents.points = maxi(g.Talents.points, int(g.Talents.STEP[0]))      # на первую ступень закалки
		_start(g, "temper", "temper")
	match now(g):
		"horn":
			if g.Yard.have(g, "copper") >= 1 or _forged(g):
				s["copper"] = 2
				_give(g, "knife")
				_say(g, "knife")
		"knife":
			if _forged(g):
				_finish(g, "copper", "copper_done")
		"temper":
			if _tempered(g) > int(s.get("temper_n", 0)):
				_finish(g, "temper", "temper_done")
	if not _quiet(g):
		return
	_give(g, now(g))
	var list = s.get("say")
	if list is Array and not list.is_empty():
		var id := str(list.pop_front())
		if SAY.has(id):
			Talk.open(g, null, "Мастер Равшан", "smith", SAY[id], [{"t": "Понял", "act": func(): return ""}])
		g._save()


static func _finish(g, key: String, said: String) -> void:
	_data(g)[key] = DONE
	Ch._pay(g, 40)
	g._sfx("good", null, 0.0)
	_say(g, said)


# вор ничем не занят: можно говорить и подкладывать материал
static func _quiet(g) -> bool:
	if Talk.on != null or g.pause.open != "" or not g.mode in ["play", "lair"] or not g.smithy.work.is_empty() or Smelt.on():
		return false
	return g.mode != "play" or not g.enemies.any(func(e): return not e.dead and e.state == "chase" and e.pos.distance_to(g.hero.pos) < 900.0)


# ---------- подсказки ----------

# какой рецепт подсветить в открытом окне (guides.gd); "+" — любая закалка
static func want(g, kind: String) -> String:
	match [now(g), kind]:
		["horn", "horn"]:
			return "melt:ore_cu"
		["knife", "anvil"]:
			return KNIFE
		["temper", "anvil"]:
			return "+"
	return ""


static func words(g) -> String:
	var id := now(g)
	if id == "":
		return ""
	return ("Спустись в логово. " if g.mode == "play" else "") + String(TODO[id])


static func goal(g) -> Dictionary:
	return {"id": "lesson", "text": "Урок: " + ("закалка" if now(g) == "temper" else "медь"), "pay": 0}


static func spot(g) -> Vector2:
	if g.town == null:
		return g.hero.pos
	return (g.town.cell_off("home") + Vector2(40.0, 14.6)) * TS


static func lair_spot(g) -> Vector2:
	var kind := "melt" if now(g) == "horn" else "anvil"
	for o in g.den.objects(g):
		if o["kind"] == kind:
			return o["pos"]
	return g.den.MOUTH + Vector2(0, 20)


static func mark(g, c: CanvasItem) -> void:
	if now(g) == "" or g.mode != "lair" or g.pause.open != "" or Talk.on != null or not g.smithy.work.is_empty() or Smelt.on():
		return
	var at := lair_spot(g)
	var beat := 0.5 + 0.5 * sin(Ch.t * 5.0)
	c.draw_set_transform(at + Vector2(0, -4), 0.0, Vector2(1.0, 0.55))
	c.draw_arc(Vector2.ZERO, 30.0 + 5.0 * beat, 0.0, TAU, 32, Color(0.07, 0.05, 0.05, 0.8), 7.0)
	c.draw_arc(Vector2.ZERO, 30.0 + 5.0 * beat, 0.0, TAU, 32, GOLD, 3.5)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Ch.Pointer.over(c, at, "E", Ch.t)


static func draw(g, c: CanvasItem) -> void:
	if now(g) == "" or g.scene != null or g.jail != null or g.inspect != null or not g.Stage.on.is_empty():
		return
	if g.pause.open != "" or Talk.on != null or not g.mode in ["play", "lair"] or not g.smithy.work.is_empty() or Smelt.on():
		return
	Ch.card(c, goal(g)["text"], words(g), ["E"], Ch.low(g, lair_spot(g) if g.mode == "lair" else spot(g)))
