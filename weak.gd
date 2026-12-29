extends RefCounted
# Слабые места: у каждого врага своё. Попал в него — удар вдвое больнее, а кое-кто теряет и щит, и фонарь.
# Первый раз место надо найти самому или выспросить у жителей (dwellers.gd). Найденное вор помнит всегда:
# пока место открыто, над врагом мигает золотой ромб.
const GOLD := Color("ffd76a")
const LIST := {
	"guard": "Стражник открыт сразу после своего выпада: копьё он тянет назад долго.",
	"archer": "Лучник вплотную беспомощен. Подойди и бей.",
	"shield": "Щитоносца бей в спину или сперва выбей щит.",
	"watch": "Дозорному разбей фонарь камнем: без света он почти слеп.",
	"hound": "Пса не руби, пни: заскулит и убежит.",
	"thug": "Разбойник шлема не носит. Камень в лоб, и он сидит на земле.",
	"bones": "Кости не режь, а дроби: молот или булава, и воин больше не встанет.",
	"spark": "Малого джинна бей, пока он копит искру: она взорвётся у него в руках.",
	"calf": "Телёнок бежит только прямо. Врезался в стену, вот тогда и бей.",
	"dev": "Дэв глуп: пусть врежется, уснёт от вина или упадёт в яму.",
	"marid": "Марид устаёт и прячется в кувшин. Бей по кувшину.",
	"ajdaha": "Чешую Аждахи клинок не берёт. Прыгай на спину и бей в загривок. Вспыхнет весь: отбивай комья.",
	"demon": "Нигора всё время в воздухе. Увернись от пике и хватай за хвост. Тени: режь натянутую нить. Во тьме тень есть только у настоящей.",
	"knight": "Латы рыцаря не взять. Застряла сабля, беги по ней и режь руку. Щит отбивай. Застряла цепь, беги к шлему.",
	"golem": "У голема на спине горячий кирпич.",
	"bat": "Летучая мышь боится огня. Держи факел, она закружит дальше.",
	"beetle": "Панцирь жука не взять. Укатится, стукнется и ляжет на спину, тогда бей. А молот переворачивает его сразу.",
	"ghoul": "Гуль слышит шаги. Замри или крадись, и он вылезет сам.",
	"drummer": "Барабанщик поднимает павших. Его бей первым.",
	"spider": "Паутину рвёт кувырок и жжёт факел. После прыжка паук долго приходит в себя.",
	"ajina": "Смотри на аджину, и она камень. Бей, когда замахнулась, или подойди с факелом.",
	"mimic": "Сундук моргнул? Это оборотень. Бей, пока он переводит дух после укуса.",
	"jinn": "Железо, что сковал сам, джинн чует даже дымом.",
}

static var known := {}


static func data() -> Array:
	return known.keys()


static func restore(d) -> void:
	known = {}
	if d is Array:
		for k in d:
			if LIST.has(String(k)):
				known[String(k)] = true


static func kind(e) -> String:
	if e.job.has("jug"):
		return "jinn"
	var k := String(e.job.get("kind", ""))
	if LIST.has(k):
		return k
	if e.gang and e.style == "bandit":
		return "thug"
	return e.type if LIST.has(e.type) else ""


# своё ли железо у вора в руке
static func iron(g) -> bool:
	return not g._stolen_active() and not g._blade_active() and g.KITS[g.kit].has("forged")


# открыто ли слабое место прямо сейчас
static func open(g, e) -> bool:
	if e.dead or e.straw:
		return false
	var step: String = String(e.job.get("step", ""))
	match kind(e):
		"guard": return not e.job.has("brain") and e.state == "chase" and e.windup <= 0.0 and (e.swing > 0.0 or e.cd > 0.0)
		"archer": return e.armed and e.pos.distance_to(g.hero.pos) < 95.0
		"shield": return e.brk_t > 0.0 or absf(angle_difference(e.face, (g.hero.pos - e.pos).angle())) > 1.9
		"watch": return not e.job.get("dark", false)
		"bones": return step != "bones" and not e.job["raised"]
		"spark": return step == "wind"
		"calf", "dev": return step in ["dizzy", "sleep", "pit"]
		"marid": return step == "jug"
		"jinn": return step in ["cast", "tired"] or iron(g)
		"ajdaha": return e.job.has("chain") and g.deep.Foes.Ajdaha.ready(e)
		"knight": return g.deep.Foes.Knight.open(g, e)
		"demon": return g.deep.Foes.Nigora.open(g, e)
		"golem": return absf(angle_difference(e.face, (g.hero.pos - e.pos).angle())) > 1.9
		"hound", "thug": return true
		"bat", "beetle", "ghoul", "drummer", "spider", "ajina", "mimic": return g.deep.Foes.Depths.open(g, e)
	return false


# попадание: сколько на самом деле отнять. Зовётся из game._hurt_enemy, когда щит уже не мешает
static func hit(g, e, dmg: int, dir: Vector2) -> int:
	if g.runes.deep or not g.live and not on:
		return dmg
	var by: String = g.fx.by
	match kind(e):
		"ajdaha":
			return maxi(1, dmg / 2) if e.job.get("scale", false) else dmg
		"guard":
			if by not in ["stone", "ball", "pierce"] and open(g, e):
				found(g, e)
				return dmg * 2
		"archer":
			if by not in ["stone", "ball"] and open(g, e):
				found(g, e)
				return dmg * 2
		"shield":
			if dir != Vector2.ZERO and absf(angle_difference(e.face, dir.angle())) < 1.0 or e.brk_t > 0.0:
				found(g, e)
				return dmg * 2
		"thug":
			if by == "stone":
				found(g, e)
				e.stun = maxf(e.stun, 3.0)
				return dmg * 2
		"bones":
			if by == "blunt" and not e.job["raised"]:
				found(g, e)
				e.job["raised"] = true          # раздробленные кости не соберутся
				return dmg * 2
		"spark":
			if e.job["step"] == "wind":
				found(g, e)
				e.job["step"] = "walk"
				e.job["t"] = 0.0
				g.fx.cast(e.pos + Vector2(0, -42), false)
				return dmg * 2
		"calf", "dev", "marid", "golem", "beetle", "ghoul", "spider", "ajina", "drummer", "mimic", "knight", "demon":
			if open(g, e):
				if e.job.has("knight"):
					return g.deep.Foes.Knight.soften(e, dmg)
				if e.job.has("witch"):
					return g.deep.Foes.Nigora.soften(g, e, dmg)
				found(g, e, false)             # прибавку к удару они считают сами
		"jinn":
			if e.job["step"] == "smoke":
				found(g, e)
				return maxi(1, dmg / 2)
	return dmg


# камень из пращи: у дозорного бьёт фонарь, даже если тот ещё не видел вора
static func stone(g, e) -> void:
	if g.runes.deep or not g.live and not on:
		return
	match kind(e):
		"watch":
			if not e.job.get("dark", false):
				e.job["dark"] = true
				var at: Vector2 = g._lantern_pos(e)
				g._sfx("smash", at, 0.0)
				g._fx_burst(at, 16, Color("ffb04a"), 170.0, 0.6)
				g.juice.chips(at, 6, [Color("ffd98a"), Color("8a6a3a")], Vector2.from_angle(e.face), 0.8, 2.0)
				found(g, e)
				g._float("Фонарь! Ничего не вижу!", e.pos + Vector2(-90, -124), Color("cfe8ff"))
		"thug":
			e.stun = maxf(e.stun, 3.0)
			found(g, e)


# пинок: пёс поджимает хвост и бежит прочь
static func boot(g, e) -> void:
	if kind(e) == "hound" and (g.live or on):
		found(g, e)
		e.stun = 1.0
		e.fed_t = maxf(e.fed_t, 6.0)


static func found(g, e, loud := true) -> void:
	var k := kind(e)
	if loud and e.job.get("weak_t", -9.0) + 0.5 < g.time:
		g._float("Слабое место!", e.pos + Vector2(-58, -132), GOLD)
		g.juice.star(e.pos + Vector2(0, -50), 46.0, GOLD)
		g._sfx("good", null, -10.0)
	e.job["weak_t"] = g.time
	learn(g, k)


static func learn(g, k: String) -> void:
	if k == "" or known.has(k):
		return
	known[k] = true
	g._say("Запомнил: " + LIST[k], 6.0)


# что ещё не знает вор: житель подскажет, раз в день одно
static func tip(day: int) -> String:
	var left: Array = LIST.keys().filter(func(k): return not known.has(k))
	return "" if left.is_empty() else String(left[day % left.size()])


# ромб над открытым врагом: только про тех, кого вор уже изучил
static func draw(g, c: CanvasItem) -> void:
	if g.lvl.key == "school":
		return
	for e in g.enemies:
		if e.dead or e.gone or e.state != "chase" or not known.has(kind(e)) or kind(e) in ["hound", "thug", "watch"] or not open(g, e):
			continue
		if kind(e) == "bones" and g.fx.way(g._weapon_def()) != "blunt":
			continue
		var high: float = {"dev": 236.0, "calf": 150.0, "golem": 190.0, "ajdaha": 200.0, "knight": 186.0, "demon": 230.0, "marid": 130.0, "jinn": 172.0}.get(kind(e), 112.0)
		var at: Vector2 = e.pos + Vector2(0, -high + sin(g.time * 9.0) * 3.0)
		var r := 9.0
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r - 3), at + Vector2(r + 2, 0), at + Vector2(0, r + 3), at + Vector2(-r - 2, 0)]), Color("2a1a10"))
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r - 1, 0), at + Vector2(0, r), at + Vector2(-r + 1, 0)]), GOLD)


static var on := false           # проверки включают явно: старые тесты считают урон без слабых мест
