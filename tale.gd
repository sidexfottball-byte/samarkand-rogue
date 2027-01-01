extends RefCounted
# Когда включаются сюжетные сценки (сами сценки: stage.gd).
#   пришёл в квартал в первый раз, и его хозяин ещё не побит — сценка квартала, потом вор стоит там же, где стоял
#   дворец: двор перед тронным залом — пир, поднос, ночью светильники и покои; Зулмат-бек упал — Нигора и железная дверь; зверь за дверью упал — отец,
#   сила Нигоры, и домой; в логове — финал
# С другом по сети, в гостях и в старых проверках всё идёт по-прежнему. Проверка этого файла: tools/tale_test.gd
const TS := 48.0
const Bosses := preload("res://bosses.gd")
const Road := preload("res://road.gd")
const Talk := preload("res://talk.gd")
const Places := preload("res://places.gd")
const Lavka := preload("res://lavka.gd")
const Kuznya := preload("res://kuznya.gd")
const Karvon := preload("res://karvon.gd")
const Kishlak := preload("res://kishlak.gd")
const Mahalla := preload("res://mahalla.gd")
const Gilam := preload("res://gilam.gd")
const Mozaika := preload("res://mozaika.gd")
const Kitob := preload("res://kitob.gd")
const Zinda := preload("res://zinda.gd")
const Pix := preload("res://pix.gd")
const QUARTERS := ["bazaar", "slums", "registan", "observatory", "palace"]
const YARD := Rect2(22.0, 16.6, 20.0, 11.4)      # двор дворца, плитки места
const DOOR := Vector2(30.0, 4.5)                 # железная дверь в тронном зале
const QUEST := {"bazaar": ["weight", "belt"], "slums": ["water", "bone"], "registan": ["wire", "barrack"], "observatory": ["rings", "moon"], "palace": ["tray", "lamps", "chamber"]}      # задания квартала: одно за другим, сразу за сценкой
const CALM := 3.4                                # столько вор уже в квартале: название места прочитано
const NOON := 200.0

static var force := false          # для проверки
static var now := {}               # идёт сценка: {id, back, clock, mask}
static var next := ""              # бой кончился: со следующего кадра эта сценка
static var _t := 0.0
static var _cell := ""


static func on(g) -> bool:
	return (force or not g.scn and not g.autotest) and not g.foreign and not g.net.swapped and not g.net.with_friend()


static func seen(g, id: String) -> bool:
	return id in g.story.get("scenes", [])


# сценка от начала до конца. back — куда вернуть вора (INF: остаётся там, где его оставила сценка)
static func play(g, id: String, back := Vector2.INF) -> void:
	now = {"id": id, "back": back, "clock": g.clock, "mask": g.Mask.on, "face": g.hero.face}
	g._leave_everything()
	Talk.close()
	g.pause.open = ""
	if not g.Stage.PLAYS[id].get("lair", false):
		g.clock = g.NIGHT_START + 60.0 if g.Stage.PLAYS[id].get("night_clock", false) else float(g.Stage.PLAYS[id].get("clock", NOON))      # у каждой сценки своё время: свет такой, какой задуман
	g.Stage.start(g, id)


# каждый кадр, пока идёт сценка: закончилась — вернуть мир и пойти дальше
static func after(g) -> void:
	if now.is_empty() or not g.Stage.on.is_empty():
		return
	var q := now
	now = {}
	if not g.Stage.PLAYS[q["id"]].get("lair", false):
		g.clock = q["clock"]
	g.Mask.on = q["mask"]
	if not seen(g, q["id"]):
		g.story.get_or_add("scenes", []).append(q["id"])
	if q["back"] != Vector2.INF:
		g.hero.pos = q["back"]
		g.hero.face = q["face"]
		g.cam_f = g.hero.pos - Vector2(640, 380)
		g.town.stream(g, 1.0)
		g.town.ready_now(g)
	_hold(g)
	match q["id"]:
		"bazaar", "weight":
			g._save()
			play(g, _next(g, "bazaar"), q["back"])
		"slums":
			g._save()
			play(g, _next(g, "slums"))      # после задания вор стоит у найденной двери
		"registan":
			g._save()
			play(g, _next(g, "registan"))
		"observatory":
			g._save()
			play(g, _next(g, "observatory"))
		"palace", "tray":
			g._save()
			play(g, _next(g, "palace"), q["back"])
		"lamps":
			g._save()
			_inside(g, "palace", "chamber")
		"rings":
			g._save()
			_inside(g, "observatory", "moon")
		"water":
			g._save()
			play(g, "bone")
		"bone":
			g._save()
			visit(g)
		"wire":
			g._save()
			_inside(g, "registan", "barrack")
		"ataman", "barrack", "moon", "chamber":
			g._save()
			Bosses.caught(g)
		"belt":
			g._save()
			burgle(g)
		"shard":
			g._save()
			Bosses.caught(g)
		"lavka":
			Lavka.shown(g)
			g._save()
		"remont":
			Lavka.own(g)
			g._save()
		"kuznya_hello":
			Kuznya.met(g)
			g._save()
		"kuznya":
			Kuznya.finish(g)
			g._save()
		"karvon_hello":
			Karvon.met(g)
			g._save()
		"karvon":
			Karvon.finish(g)
			g._save()
		"kishlak_hello":
			Kishlak.met(g)
			g._save()
		"kishlak":
			Kishlak.finish(g)
			g._save()
		"mahalla":
			Mahalla.finish(g)
			g._save()
		"gilam":
			Gilam.finish(g)
			g._save()
		"mozaika":
			Mozaika.finish(g)
			g._save()
		"kitob":
			Kitob.finish(g)
			g._save()
		"zinda":
			Zinda.finish(g)
			g._save()
		"pchak":
			Zinda.finish_master(g)
			g._save()
		"nigora":
			g.story["beast"] = true
			_gate(g)
			g._save()
			fight(g)
		"father":
			play(g, "power")
		"power":
			g.story["beast"] = false
			if g.story.get("ending", "") == "":
				g.story["ending"] = "road"
				g._trophy("palace")
			g._save()
			g.go_home(true)
		"finale":
			g.story["seen"].append("end_road")
			g.dress.after(g, "end_road")
			g._save()
		_:
			g._save()
	g.News.after(g, q["id"])


# вышел в главное меню посреди сценки: мир такой, каким был до неё, а сценка начнётся в другой раз заново
static func quit(g) -> void:
	if not now.is_empty():
		if not g.Stage.PLAYS[now["id"]].get("lair", false):
			g.clock = now["clock"]
		g.Mask.on = now["mask"]
	now = {}
	next = ""
	_cell = ""
	g.Stage.on = {}


static func _hold(g) -> void:      # E, которой листали сценку, не должна ничего открыть
	g._hold_keys()
	g.inp["interact"] = false
	g.inp["roll"] = false


# ---------- в городе ----------

static func _quiet(g) -> bool:
	var h = g.hero
	if g.houses.on or g.scene != null or g.jail != null or g.inspect != null or Talk.on != null or g.pause.open != "" or h.dead or g.streets.place != "street":
		return false
	if h.steal != null or h.pick != null or h.trade != null or h.carry != null or h.hide != null or h.ride != null or h.rope != null or h.roll_t > 0.0 or h.atk_t > 0.0 or g.hero_drag != null:
		return false
	return not g.enemies.any(func(e): return not e.dead and not e.gone and e.state == "chase" and e.pos.distance_to(h.pos) < 900.0)


# первое, чего ещё не было: сценка квартала, потом его задания
static func _next(g, id: String) -> String:
	for k in [id] + QUEST.get(id, []):
		if not seen(g, k):
			return k
	return id


# ---------- Дом менялы ----------

# дверь зала: true — открылась или осталась закрытой по сюжету, спрашивать дальше не надо
static func door(g, id: String) -> bool:
	if hidden(g, id):
		g._say("Ковёр как ковёр.", 2.5)
		return true
	if id == "registan" and on(g) and not seen(g, "barrack"):
		if seen(g, "wire"):
			_inside(g, "registan", "barrack")
		else:
			g._say("Стой! Посторонним вход запрещён!", 3.0)
		return true
	if id == "observatory" and on(g) and not seen(g, "moon"):
		if seen(g, "rings"):
			_inside(g, "observatory", "moon")
		else:
			g._say("Заперто. Дверь держат звёздные круги.", 3.0)
		return true
	if id == "slums" and on(g) and not seen(g, "ataman"):
		if seen(g, "bone"):
			visit(g)
		else:
			play(g, "bone")
		return true
	if id != "bazaar" or not on(g) or seen(g, "shard"):
		return false
	if not seen(g, "belt"):
		g._say("Заперто. Ключ Абдулла-бай носит на поясе.", 4.0)
		return true
	burgle(g)
	return true


# берлогу атамана никто не видит, пока о ней не проговорились (water.gd): на стене висит ковёр
static func hidden(g, id: String) -> bool:
	return id == "slums" and on(g) and not seen(g, "water") and not Bosses.beaten.has(id)


# внутрь по ключу: сперва тихо к ларцу, бой потом
static func burgle(g) -> void:
	_inside(g, "bazaar", "shard")


# к атаману по слову: сперва разговор
static func visit(g) -> void:
	_inside(g, "slums", "ataman")


static func _inside(g, id: String, what: String) -> void:
	var back: Vector2 = g.hero.pos
	for p in g.props:
		if p["name"] == "boss_gate" and p.get("label", "").ends_with(Bosses.LIST[id]["hall"]):
			back = p["pos"] + Vector2(0, 30)
	Bosses.quiet = true
	Bosses.go(g, id, back)
	Bosses.quiet = false
	if Bosses.on(g):
		play(g, what)


static func tick(g, dt: float) -> void:
	if g.town == null or not on(g) or not now.is_empty():
		return
	var id: String = g.lvl.key
	if id == "palace" and g.story.get("beast", false):
		_gate(g)
	Lavka.ruins(g)
	Lavka.salim(g)
	if id == "bazaar" and Lavka.waiting(g):      # Салим ждёт: сценка начнётся, когда вор сам подойдёт и заговорит
		return
	if id == "craft" and Kuznya.waiting(g) and Kuznya.near_smith(g):
		_offer(g, dt, "kuznya_hello")
		return
	if id == "caravan" and Karvon.waiting(g) and Karvon.near_master(g):
		_offer(g, dt, "karvon_hello")
		return
	if id == "village" and Kishlak.waiting(g) and Kishlak.near_umid(g):
		_offer(g, dt, "kishlak_hello")
		return
	if id == "mahalla" and Mahalla.waiting(g) and Mahalla.near_family(g):
		_offer(g, dt, "mahalla")
		return
	if id == "shahizinda" and Zinda.waiting(g) and Zinda.near_father(g):
		_offer(g, dt, "zinda")
		return
	if id == "craft" and Zinda.reading(g) and Zinda.near_master(g):
		_offer(g, dt, "pchak")
		return
	if id == "gur" and Kitob.waiting(g) and Kitob.near_keeper(g):
		_offer(g, dt, "kitob")
		return
	if id == "bibi" and Mozaika.waiting(g) and Mozaika.near_master(g):
		_offer(g, dt, "mozaika")
		return
	if id == "rich" and Gilam.waiting(g) and Gilam.near_widow(g):
		_offer(g, dt, "gilam")
		return
	if id == "bazaar" and g.Chapter.active(g):      # сперва первая глава (chapter.gd)
		return
	var what := _next(g, id)      # задание бросил на полпути: начнётся снова
	if not id in QUARTERS or seen(g, what) or Bosses.beaten.has(id) or g.story.get("beast", false) or not Road.open(g, id):
		return
	if _cell != id:
		_cell = id
		_t = 0.0
	if id == "palace" and not YARD.has_point(g.hero.pos / TS - g.town.cell_off("palace")):
		return
	if what in ["barrack", "moon", "chamber"] and not g.Gear.lacks(g, id).is_empty():      # не готов: цель скажет, что сделать
		return
	_t += dt
	if _t > CALM and _quiet(g):
		_cell = ""
		if what in ["barrack", "moon", "chamber"]:      # это уже внутри зала
			_inside(g, id, what)
			return
		play(g, what, g.hero.pos)


# вор на месте и ничем не занят: через пару секунд начинается сценка
static func _offer(g, dt: float, what: String) -> void:
	if _cell != what:
		_cell = what
		_t = 0.0
	_t += dt
	if _t > CALM and _quiet(g):
		_cell = ""
		play(g, what, g.hero.pos)


# ---------- дворец ----------

# из зала уходим в начале кадра, а не посреди обхода врагов
static func go_on(g) -> void:
	var id := next
	next = ""
	if not Bosses.on(g):
		return
	if id == "father":
		slain(g)
	else:
		falls(g)


# Зулмат-бек упал: выходит Нигора
static func falls(g) -> void:
	_out(g)
	play(g, "nigora")


# зверь лёг: отец
static func slain(g) -> void:
	_out(g)
	play(g, "father")


static func _out(g) -> void:
	for e in g.houses.run.get("enemies", []):
		if e.state == "chase":
			e.state = "patrol"
			e.alert = 0.0
		if e.boss == "zulmat":
			e.gone = true
	Bosses.F = {}
	g.houses.cop_t = -1.0
	g.houses.leave(g, Vector2.INF, true)


static func fight(g) -> void:
	Bosses.go(g, "palace", (g.town.cell_off("palace") + DOOR + Vector2(0, 1.2)) * TS)


# вернулся после поражения: дверь на месте, цепей уже нет
static func _gate(g) -> void:
	for e in g.enemies:
		if e.boss == "zulmat":
			e.gone = true
	if g.props.any(func(p): return p["name"] == "tale_gate"):
		return
	var p := Places._use(g, "tale_gate", DOOR.x, DOOR.y, [], "Открыть железную дверь", func(gm, _q): fight(gm))
	p["pos"] = (g.town.cell_off("palace") + DOOR) * TS
	p["draw"] = func(c, q): g.Stage.Art._irondoor(c, q["pos"] + Vector2(0, -14), {}, g.time)


# ---------- логово ----------

# отец погиб, но Нигора ещё в подземелье: последняя сценка ждёт победы над ней
static func waits(g) -> bool:
	return on(g) and not g.story.get("nigora_down", false)

static func home(g) -> bool:
	if not on(g) or String(g.story.get("ending", "")) != "road" or g._story_seen("end_road") or seen(g, "finale") or not g.story.get("nigora_down", false):
		return false
	play(g, "finale")
	return true
