extends RefCounted
# Регистан, канаты: --scn --district=city --only=tightrope_test
const City := preload("res://tools/city_test.gd")
const Belt := preload("res://tools/belt_test.gd")
const TS := 48.0
static var g
static var lazy := false      # не делает трюков: толпа заскучает, вылезет стражник


# игрок-автомат: шест ровно, трюк, когда скучно, стражника пинком
static func drive(gm) -> void:
	var W = gm.Stage.Wire
	var q: Dictionary = W.q
	var h: Dictionary = gm.Stage.on["men"]["hero"]
	var mv := Vector2(W.WAY[q["row"]], clampf(-(q["tilt"] * 3.4 + q["vel"] * 1.7), -1.0, 1.0))
	var d := {"act": false, "hop": false, "hit": false}
	if not q["foe"].is_empty():
		var to: float = q["foe"]["x"] - h["pos"].x
		mv.x = signf(to) if absf(to) > 58.0 else 0.0
		d["hit"] = absf(to) < 64.0 and q["foe"]["st"] in ["come", "wind", "blow"]
	elif W.near_mark(h["pos"]):
		d["hop"] = absf(q["tilt"]) < 0.4
	elif not lazy and q["joy"] < 0.55 and absf(q["tilt"]) < 0.25:
		d["act"] = true
	elif absf(q["tilt"]) > 0.5:
		mv.x = 0.0
	gm.inp["move"] = mv
	gm.demo_move = mv
	W.demo = d


static func stop(gm) -> void:
	gm.inp["move"] = Vector2.ZERO
	gm.demo_move = Vector2.ZERO
	gm.Stage.Wire.demo = {}


static func _until(what: Callable, secs: float) -> bool:
	for k in int(secs * 30.0):
		if what.call():
			stop(g)
			return true
		if Belt._playing():
			drive(g)
		Belt._frame()
	stop(g)
	return what.call()


static func run(game) -> String:
	g = game
	Belt.g = g
	City.g = g
	City.bad = []
	var T = g.Tale
	var W = g.Stage.Wire
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["registan"], "beast": false}
	g.Bosses.restore(null)
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	g.inp["attack"] = false
	City._fresh("registan")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant")
	City._say("в караульню не пускают", T.door(g, "registan") and not g.houses.on, "")
	T.play(g, "wire")
	City._say("разговор доходит до задания", Belt._until(Belt._playing, 30.0), g.Stage.on.get("i", -1))
	var men: Dictionary = g.Stage.on["men"]
	W.demo = {"act": false}
	# руки на месте: без шеста падает и начинает тот же канат
	City._say("сам не удержится", Belt._until(func(): return W.q["fall"] > 0.0, 25.0), W.q["tilt"])
	City._say("заново с того же каната", Belt._until(func(): return W.q["fall"] <= 0.0, 4.0) and W.q["row"] == 0 and men["hero"]["z"] == W.HIGH, W.q["row"])
	# трюк веселит
	W.q["joy"] = 0.4
	W.demo = {"act": true}
	Belt._frame(3)
	W.demo = {"act": false}
	W.q["tilt"] = 0.0
	Belt._frame(32)
	City._say("трюк веселит толпу", W.q["joy"] > 0.65 and W.q["tricks"] == 1 and W.q["mood"] == "glad", W.q["joy"])
	for how in ["lazy", "tricks"]:
		lazy = how == "lazy"
		W.q["row"] = 0
		W.q["fights"] = 0
		W.q["joy"] = 0.7
		W._reset(g, g.Stage.on)
		var tries: int = W.q["tries"]
		var t0: float = W.q["t"]
		if lazy:
			City._say("заскучали: стражник лезет", _until(func(): return not W.q["foe"].is_empty(), 60.0), W.q["joy"])
			City._say("стражника сбросил", _until(func(): return W.q["foe"].is_empty(), 30.0) and W.q["joy"] > 0.6, [W.q["foe"], W.q["joy"], W.q["tries"] - tries])
			# стоит столбом: удар стражника сбивает
			W.q["joy"] = 0.0
			Belt._frame(3)
			W.demo = {"act": false}
			City._say("прозевал удар: упал", Belt._until(func():
				if W.q["foe"].get("st", "") in ["up", "come"]:
					W.q["tilt"] = 0.3
					W.q["vel"] = 0.0
				return W.q["fall"] > 0.0, 25.0), W.q["foe"])
			Belt._until(func(): return W.q["fall"] <= 0.0, 4.0)
		else:
			City._say("проходится целиком", _until(func(): return not Belt._playing(), 120.0), [W.q["row"], W.q["tilt"], W.q["tries"] - tries])
			City._say("с трюками стража не лезет", W.q["fights"] == 0, W.q["fights"])
		print("WIRE ", how, " падений ", W.q["tries"] - tries, " трюков ", W.q["tricks"], " секунд ", snappedf(W.q["t"] - t0, 0.1))
	City._say("сценка до конца", Belt._until(func(): return g.Stage.on.is_empty(), 30.0), g.Stage.on.get("i", -1))
	City._say("записано, вор на земле", T.seen(g, "wire") and not g._blocked(g.hero.pos, 10.0), g.hero.pos / TS - g.town.cell_off("registan"))
	T.quit(g)
	T.force = false
	g.story = was
	g.Bosses.restore(null)
	return "tightrope ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
