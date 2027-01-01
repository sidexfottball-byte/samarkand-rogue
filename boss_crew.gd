extends RefCounted
# Боссы не дерутся в одиночку и пращой их не взять (02.01).
#   Свита: выходит с началом боя, на второй половине подходит ещё. Стоит смирно, пока идёт разговор, поединок или зверь держит вора.
#   Камень босс отбивает, пока сам не открылся (выдохся, упал, переводит дух).
#   Кто молотит без разбора, того отмахивают: красный круг вокруг хозяина.
#   Ночной зверь на Регистане перегрызает пращу насовсем: дальше вор дерётся своим оружием.
# Проверка: tools/boss_crew_test.gd

const Places := preload("res://places.gd")

# кто выходит: [в начале, на второй половине, оружие, здоровье]
const CREW := {
	"bazaar": [2, 0, "mace", 9],          # на второй половине меняла и так зовёт рыцарей
	"slums": [2, 1, "sabre", 10],
	"registan": [2, 1, "sabre", 13],
	"observatory": [2, 1, "dagger", 11],
	"palace": [2, 0, "sabre", 14],        # на второй половине щиты и тени уже есть
}
const TOUGH := 1.35                      # во столько раз босс крепче прежнего (ставит bosses.gd)
const OPEN := ["dizzy", "rest", "still", "greed", "throw", "relight", "gd_yank", "gd_reel", "ow_fall", "ow_land", "em_broken"]
const FREEZE := ["talk", "gd_worry", "gd_lunge", "em_duel", "em_stance", "smoke", "tear", "gd_tear"]      # один на один
const BITE_AT := 8.0                     # с этой секунды боя зверь рвёт пращу, как только достанет
const BITE_LATE := 18.0                  # а к этой уже и так
const SPAM := 3                          # ударов за SPAM_T, и босс отмахивается
const SPAM_T := 1.8

static var off := false                  # для проверок, где нужен один хозяин


static func tick(g, F: Dictionary, e, dt: float) -> void:
	if F.get("far", false):      # людей ведёт друг; достанется бой мне — второй свиты не будет
		F["crew"] = true
		if F["phase"] >= 2:
			F["crew2"] = true
		return
	if off or F["over"] != "" or F["step"] == "talk" or not g.Stage.on.is_empty() or g.Talk.on != null:
		return
	if not F.has("crew"):
		F["crew"] = true
		_call(g, F, 0)
	if F["phase"] >= 2 and not F.has("crew2"):
		F["crew2"] = true
		_call(g, F, 1)
	_hold(g, F)
	_shove(g, F, e)
	if F["key"] == "registan":
		_bite(g, F, e)


static func _call(g, F: Dictionary, wave: int) -> void:
	var B = g.Bosses
	if F.get("beast", false):           # за железной дверью людей нет: его тени
		B._shades(g, F["e"])
		return
	var row: Array = CREW[F["key"]]
	for k in int(row[wave]):
		var u: Vector2 = B._u(g, 2.4 if (k + wave) % 2 == 0 else 19.6, 7.0 + wave)
		var m = Places.gang(g, u.x, u.y, [])
		if m == null:
			m = g.enemies[-1]
		if not F["key"] in ["bazaar", "slums"]:
			m.style = ""                   # стража, не разбойники
		m.wid = row[2]
		m.hp = int(row[3])
		m.robbed = true
		m.state = "chase"
		m.alert = 1.0
		m.last_seen = g.hero.pos
		m.jump = 0.45
		m.set_meta("crew", true)
		F["men"].append(m)
		g.fx.smoke(m.pos, 8, Color(0.8, 0.7, 0.6, 0.6))


# пока хозяин говорит, фехтует один на один или держит вора в зубах, свита ждёт
static func _hold(g, F: Dictionary) -> void:
	var wait: bool = F["step"] in FREEZE
	for m in F["men"]:
		if m.dead or m.gone or not m.has_meta("crew"):
			continue
		if wait and m.job.is_empty():
			m.job = {"brain": _wait, "bossy": true, "wait": true}
			m.windup = 0.0
		elif not wait and m.job.get("wait", false):
			m.job = {}


static func _wait(g, m, _dt: float) -> void:
	m.moving = false
	m.face = (g.hero.pos - m.pos).angle()


# камень пращи: true — босс отбил
static func swats(g, p: Dictionary, e) -> bool:
	var F: Dictionary = g.Bosses.F
	if off or F.is_empty() or F.get("e") != e or F["over"] != "" or F["step"] in OPEN:
		return false
	var back: Vector2 = -(p["vel"] as Vector2).normalized()
	e.face = back.angle()
	g._clash(e.pos + back * 24.0 + Vector2.UP * 40.0, e.face)
	g._sfx("block", e.pos, 0.0)
	g._float("Отскочил от шкуры" if F.get("beast", false) or F["key"] == "registan" else "Отбил камень!", e.pos + Vector2(-60, -124), Color("cfe8ff"))
	return true


static func _shove(g, F: Dictionary, e) -> void:
	var hits: int = F.get("hits", 0)
	if hits == int(F.get("seen_hits", 0)):
		return
	F["seen_hits"] = hits
	var taps: Array = F.get("spam", []).filter(func(t): return F["t"] - t < SPAM_T)
	taps.append(F["t"])
	F["spam"] = taps
	if taps.size() < SPAM or not F["step"] in ["walk", "rest"] or F["t"] < F.get("shove_at", 0.0):
		return
	F["spam"] = []
	F["shove_at"] = F["t"] + (4.5 if F["phase"] == 1 else 3.2)
	var B = g.Bosses
	g._float("Отойди!", e.pos + Vector2(-30, -140), Color("ff9a6a"))
	B.mark(g, "circle", {"at": e.pos, "r": 108.0, "max": 0.55, "done": func(m): B._swing(g, e, (g.hero.pos - e.pos).normalized(), m)})


static func _bite(g, F: Dictionary, e) -> void:
	if gone(g) or g.foreign or not "sling" in g.kits_own:
		return
	var near: bool = e.pos.distance_to(g.hero.pos) < 150.0
	if F["phase"] < 2 and (F["t"] < BITE_AT or not near) and F["t"] < BITE_LATE:
		return
	bite(g)
	g.juice.dust(g.hero.pos, 10, (g.hero.pos - e.pos).normalized(), 1.2)
	g.shake = 0.5
	g._sfx("bark", e.pos, 4.0)
	g._sfx("crash", g.hero.pos, -4.0)
	g._float("Хрясь! Пращи больше нет", g.hero.pos + Vector2(-100, -130), Color("ff7a6a"))
	var next: String = g.KITS[g.kit]["name"].to_lower()
	g._say("Зверь сорвал пращу с пояса и разгрыз. Такую уже не сплести. " + ("В руке теперь %s." % next if g.kit != "fist" else "Бей кулаками или уйди и сделай себе оружие на наковальне."), 7.0)


static func gone(g) -> bool:
	return bool(g.story.get("sling_gone", false))


static func bite(g) -> void:
	g.story["sling_gone"] = true
	g.hero.charge = 0.0
	mend(g)


# что взять, когда пращи нет
static func bare_kit(g) -> String:
	for id in g.kits_own:
		if id != "sling" and id != "fist":
			return id
	return "fist"


# своё оружие пропало (отобрали, продал): чем остаться
static func spare(g) -> String:
	if gone(g):
		return bare_kit(g)
	if not "sling" in g.kits_own:
		g.kits_own.append("sling")
	return "sling"


# после загрузки и после укуса: пращи нет ни в руке, ни на стойке
static func mend(g) -> void:
	if not gone(g):
		return
	g.kits_own.erase("sling")
	if g.kit == "sling" or g.kit != "fist" and not g.kit in g.kits_own:
		g.kit = bare_kit(g)
