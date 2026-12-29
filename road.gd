extends RefCounted
# Дорога по сюжету. Город открывается в шесть шагов: у ворот мест, куда ещё рано, стоит стража.
# Сделал дела шага — стража уходит, открываются следующие места. Улицы между местами свободны всегда.
# Старые сохранения, гости и игра с другом: весь город открыт, как раньше.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Way := preload("res://way.gd")
const Talk := preload("res://talk.gd")
const Places := preload("res://places.gd")
const Vaults := preload("res://vaults.gd")
const Bosses := preload("res://bosses.gd")
const DEBTS := 4                       # сколько расписок раздать
const PAGES := ["shahizinda", "gur", "bibi", "observatory"]      # где лежат куски письма
const BRAWL := Vector2(44.0, 34.0)     # на Базаре: разбойники трясут торговца
const STEPS := [
	{"name": "Первые кражи", "cells": ["home", "bazaar"], "pay": 60, "do": ["vault:bazaar", "letter:bazaar", "brawl"]},
	{"name": "Долги махалли", "cells": ["mahalla", "craft"], "pay": 80, "do": ["letter:mahalla", "debts", "blade"],
		"open": "О драке на Базаре говорит весь город, стража ушла туда разбираться."},
	{"name": "Хозяева ночи", "cells": ["registan", "slums", "oldgrave"], "pay": 120, "do": ["deep", "boss:slums", "boss:registan"],
		"open": "Соседи за тебя горой. Они увели стражу от ворот."},
	{"name": "Большие дела", "cells": ["caravan", "village", "rich"], "pay": 160, "do": ["loot:caravan", "loot:village", "sneak:feast", "boss:bazaar"],
		"open": "Начальника ночной стражи больше нет, и его люди разбежались от ворот."},
	{"name": "Мамины записки", "cells": ["shahizinda", "gur", "bibi", "observatory", "koksaray"], "pay": 200, "do": ["letter:shahizinda", "letter:gur", "letter:bibi", "letter:observatory", "boss:observatory"],
		"open": "Мирзо-домла поговорил со стражей. Старые места открыты."},
	{"name": "Дворец", "cells": ["palace"], "pay": 0, "do": ["boss:palace"],
		"open": "Мамины записки собраны. Зебо ждёт тебя у калитки дворца."}]
const TEXT := {
	"vault:bazaar": "Пройди старый лаз на Базаре: ловушки и канаты",
	"letter:bazaar": "Укради долговую книгу из хранилища менялы",
	"brawl": "Прогони разбойников от торговца на Базаре",
	"letter:mahalla": "Укради расписку из дома сборщика податей",
	"debts": "Раздай соседям в Махалле их долговые расписки",
	"blade": "Закали оружие у кузнеца Равшана",
	"deep": "Спустись в подземелье под старым кладбищем",
	"boss:slums": "Победи атамана в Трущобах",
	"boss:registan": "Победи начальника стражи на Регистане",
	"loot:caravan": "Забери кассу караван-сарая",
	"loot:village": "Забери кубышку старосты в Кишлаке",
	"loot:rich": "Забери ларец бека в Домах беков",
	"sneak:feast": "Проберись ночью на пир к беку: Дома беков",
	"boss:bazaar": "Победи менялу на Базаре",
	"letter:shahizinda": "Найди мамину записку в Шахи-Зинде, за плитами с дротиками",
	"letter:gur": "Найди мамину записку в склепе Гур-Эмира",
	"letter:bibi": "Найди мамину записку на лесах Биби-Ханым",
	"letter:observatory": "Найди мамину записку в хранилище Обсерватории",
	"boss:observatory": "Победи звездочёта в Обсерватории",
	"boss:palace": "Победи Зулмат-бека во дворце"}
const EDGE := 58.0                     # на столько стража не подпускает к проходу

static var whole := true                # весь город открыт
static var step := 1
static var did := {}                   # brawl, loot:*: сделано
static var given := 0                  # расписок роздано
static var _boxes := {}                # место -> прямоугольники его полов, мировые точки
static var _city = null
static var _last := Vector2.INF
static var _in := false
static var _hush := 0.0
static var _thugs := []


static func data() -> Dictionary:
	return {"free": whole, "step": step, "did": did, "given": given}


# fresh — новая игра: город закрыт. Старое сохранение без этой записи: открыт весь
static func restore(g, d, fresh := false) -> void:
	whole = not fresh or g.scn or g.autotest
	step = 1
	did = {}
	given = 0
	_city = null
	_thugs = []
	if d is Dictionary:
		whole = bool(d.get("free", true))
		step = clampi(int(d.get("step", 1)), 1, STEPS.size()) if d.get("step") is float or d.get("step") is int else 1
		given = clampi(int(d.get("given", 0)), 0, DEBTS) if d.get("given") is float or d.get("given") is int else 0
		if d.get("did") is Dictionary:
			for k in d["did"]:
				if TEXT.has(str(k)):
					did[str(k)] = true


static func active(g) -> bool:
	return not whole and not g.foreign and not g.net.swapped and not g.net.with_friend()


static func step_of(id: String) -> int:
	for k in STEPS.size():
		if id in STEPS[k]["cells"]:
			return k + 1
	return 1


static func open(g, id: String) -> bool:
	return not active(g) or step >= step_of(id) or id == "village" and g.Tale.seen(g, "lavka")      # за тополями для своей лавки пускают


# ---------- дела шага ----------

static func done(g, id: String) -> bool:
	var key := id.get_slice(":", 1)
	if id.begins_with("letter:"):
		return key in g.story["letters"]
	if id.begins_with("vault:"):
		return Vaults.got.has(key)
	if id.begins_with("sneak:"):
		return g.Sneaks.got.has(key)
	if id.begins_with("boss:"):
		return Bosses.beaten.has(key) or key == "palace" and String(g.story.get("ending", "")) != ""
	match id:
		"deep": return Way.been
		"debts": return given >= DEBTS
		"blade": return g.smithy.temper.values().any(func(n): return int(n) > 0)
	return did.has(id)


static func left(g) -> Array:
	return STEPS[step - 1]["do"].filter(func(id): return not done(g, id) and not (id == "debts" and not done(g, "letter:mahalla")))


static func goals(g) -> Array:
	if not active(g):
		return []
	return left(g).map(func(id): return {"id": "road:" + id, "text": text(g, id), "pay": 0})


static func text(g, id: String) -> String:
	if id.begins_with("letter:") and id.get_slice(":", 1) in g.hero.letters:
		return "Донеси находку до дома"
	if id == "boss:palace" and g.story.get("beast", false):
		return "Открой железную дверь в тронном зале"
	return TEXT[id] + (" %d/%d" % [given, DEBTS] if id == "debts" else "")


# куда вести. Пустой ответ (INF) — это обычная цель, её место знает goals.gd
static func spot(g, id: String) -> Vector2:
	var key := id.get_slice(":", 1)
	if id.begins_with("letter:"):
		return home(g) if key in g.hero.letters else (Way.off(key) + g.LETTER_SPOTS[key]) * TS
	match id:
		"brawl": return (Way.off("bazaar") + BRAWL) * TS
		"blade": return g.Goals.Kin.home(g, "temirchi")
		"debts":
			var e = _debtor(g, 1e9)
			return e.pos if e != null else g.town.cell_of("mahalla")["start"] * TS
	if id.begins_with("loot:"):
		for p in g.town.cell_of(key).get("props", []):
			if p["kind"] == "keychest":
				return p["pos"]
		return g.town.cell_of(key)["start"] * TS
	return Vector2.INF


static func home(g) -> Vector2:
	return (Way.off("home") + Vector2(40.0, 14.6)) * TS


# вор сделал то, что само по себе не помнится
static func note(g, id: String) -> void:
	if active(g) and TEXT.has(id):
		did[id] = true


# цель чужого шага не показываем: идти туда рано
static func early(g, id: String) -> bool:
	if not active(g):
		return false
	if id.begins_with("kin:"):
		var k := id.substr(4)
		var o: Dictionary = g.Goals.Kin.of(k)
		var need: String = {"temirchi0": "oldgrave", "temirchi2": "oldgrave", "ali0": "oldgrave", "ali2": "oldgrave", "umid0": "craft"}.get(k + str(o["step"]), "") if o["met"] else ""
		return not open(g, g.Goals.Kin.LIST[k]["cell"]) or need != "" and not open(g, need)
	if id == "farm:dig":
		return step < 2
	if id == "sneak:feast":
		return not open(g, "rich") or step == 4
	if id in ["deep", "rune", "dev"]:
		return id in STEPS[step - 1]["do"] or not open(g, "oldgrave")
	return id in STEPS[step - 1]["do"] or ":" in id and not id.begins_with("farm:") and not open(g, id.get_slice(":", 1))


static func tick(g, dt: float) -> void:
	if g.town == null or g.houses.on or not active(g):
		return
	_hush = maxf(0.0, _hush - dt)
	_hold(g)
	_brawl(g)
	if step < STEPS.size() and STEPS[step - 1]["do"].all(func(id): return done(g, id)):
		_next(g)


static func _next(g) -> void:
	var pay: int = STEPS[step - 1]["pay"]
	step += 1
	var s: Dictionary = STEPS[step - 1]
	g.hero.coins += pay
	g._fx_coins(g.hero.pos)
	g._sfx("good", null, 0.0)
	g._float("+%d" % pay, g.hero.pos + Vector2(0, -90), Color("f4d03f"))
	if open(g, g.lvl.key) and not g.lvl.key in g.places_seen:
		g.places_seen.append(g.lvl.key)
	g._say("%s Теперь открыто: %s." % [s["open"], names(g, s["cells"])], 10.0)
	g._save()


static func names(g, ids: Array) -> String:
	return ", ".join(ids.map(func(id): return g.DTEXT[id]["name"]))


# ---------- ворота ----------

# ставится вместе с местом: у каждого прохода на улицу шлагбаум и стража
static func fill(g, c: Dictionary) -> void:
	var id: String = c["id"]
	if not active(g) or open(g, id):
		return
	for r in g.town.links_of(id):
		var side := Vector2i(-1 if r[0] < 0 else (1 if r[0] + r[2] > 64 else 0), 0)
		if side.x == 0:
			side.y = -1 if r[1] < 0 else (1 if r[1] + r[3] > 44 else 0)
		if side == Vector2i.ZERO:
			continue
		var mid := Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)
		var at := Vector2(r[0] if side.x < 0 else r[0] + r[2], mid.y) if side.x != 0 else Vector2(mid.x, r[1] if side.y < 0 else r[1] + r[3])
		var wide: float = (r[3] if side.x != 0 else r[2]) * TS
		var p: Dictionary = Places._use(g, "road_gate", at.x, at.y + (r[3] * 0.5 - 0.1 if side.x != 0 else 0.3), [], "Стража у ворот", func(gm, q): _ask(gm, q["place"]))
		p["place"] = id
		p["side"] = side
		p["wide"] = wide
		p["draw"] = func(cv, q): _draw(g, cv, q)


static func _draw(g, c: CanvasItem, p: Dictionary) -> void:
	if open(g, p["place"]):
		p["kind"] = "deco"
		p["label"] = ""
		return
	var o: Vector2 = p["pos"]
	var side: Vector2i = p["side"]
	var a: Vector2
	var b: Vector2
	if side.x != 0:
		a = o - Vector2(0, float(p["wide"]) - 18.0)
		b = o - Vector2(0, 6)
	else:
		a = o - Vector2(float(p["wide"]) * 0.5 - 8.0, 0)
		b = o + Vector2(float(p["wide"]) * 0.5 - 8.0, 0)
	# стража стоит за жердью, лицом к улице
	var man := (a + b) * 0.5 + (Vector2(-side.x * 24.0, 8) if side.x != 0 else Vector2(0, -8 if side.y > 0 else 24))
	if side.y >= 0:
		g.streets.person(c, "guard", man, Vector2(side) if side.x != 0 else Vector2.DOWN, g.time, true)
	for q: Vector2 in [a, b]:
		Pix.shadow(c, q, 9.0, 0.4)
		c.draw_rect(Rect2(q + Vector2(-6, -40), Vector2(12, 40)), Color("20192c"))
		c.draw_rect(Rect2(q + Vector2(-4, -38), Vector2(8, 36)), Color("8a5a34"))
	# жердь поперёк: красное с белым, видно издалека
	var u := a + Vector2(0, -30)
	var v := b + Vector2(0, -30)
	c.draw_line(u, v, Color("20192c"), 11.0)
	var n := maxi(3, int(u.distance_to(v) / 22.0))
	for k in n:
		c.draw_line(u.lerp(v, float(k) / n), u.lerp(v, float(k + 1) / n), Color("c8402f") if k % 2 == 0 else Color("f4ead0"), 6.0)
	if side.y < 0:
		g.streets.person(c, "guard", man, Vector2.UP, g.time, true)


static func _ask(g, id: String) -> void:
	Talk.open(g, null, "Стражник у ворот", "guard", why(g, id), [{"t": "Понял", "act": func(): return ""}])


# что скажет стража: чего не хватает, чтобы пройти
static func why(g, id: String) -> String:
	var n := step_of(id)
	var line := "%s закрыт для чужих. " % g.DTEXT[id]["name"] if n > step + 1 else "Сюда пока нельзя, приказ. "
	return line + "Тебе сперва: %s." % "; ".join(left(g).map(func(q): return text(g, q).substr(0, 1).to_lower() + text(g, q).substr(1)))


static func boxes(g, id: String) -> Array:
	if _city != g.town:
		_city = g.town
		_boxes = {}
		_last = Vector2.INF
	if not _boxes.has(id):
		var out := []
		var c: Dictionary = g.town.cell_of(id)
		for r in c["sub"].rooms.filter(func(q): return q.size() < 6 or not _lane(c, q)) + c["sub"].halls:
			out.append(Rect2((Vector2(c["base"]) + Vector2(r[0], r[1])) * TS, Vector2(r[2], r[3]) * TS).grow(EDGE))
		_boxes[id] = out
	return _boxes[id]


static func _lane(c: Dictionary, r: Array) -> bool:
	if r[4] != 9:
		return false
	return g_lanes().any(func(q): return Rect2i(q[0], q[1], q[2], q[3]).intersection(Rect2i(c["base"], c["size"])) == Rect2i(r[0] + c["base"].x, r[1] + c["base"].y, r[2], r[3]))


static func g_lanes() -> Array:
	return Way.Lanes.LANES


# в каком закрытом месте точка; "" — ни в каком
static func shut_at(g, p: Vector2) -> String:
	if not active(g):
		return ""
	var c: Dictionary = g.town.cells[g.town.cell_at(p)]
	for id in [c["id"]] if not open(g, c["id"]) else []:
		if boxes(g, id).any(func(b): return b.has_point(p)):
			return id
	return ""


# вор упёрся в стражу: шаг внутрь не принимается. Кто оказался внутри не ногами (сбежал из темницы), того выпустят
static func _hold(g) -> void:
	var h = g.hero
	if _city != g.town:
		boxes(g, "home")
		_in = shut_at(g, h.pos) != ""
	var id := shut_at(g, h.pos)
	if id == "" or _in:
		_in = _in and id != ""
		if id == "":
			_last = h.pos
		return
	if h.rope != null or _last == Vector2.INF:
		if _last == Vector2.INF:
			_in = true
		return
	var to: Vector2 = h.pos
	h.pos = _last
	for q: Vector2 in [Vector2(to.x, _last.y), Vector2(_last.x, to.y)]:
		if _last.distance_to(to) < 60.0 and shut_at(g, q) == "" and not g._blocked(q, 14.0):
			h.pos = q
			_last = q
			break
	h.kb = Vector2.ZERO
	if _hush <= 0.0:
		_hush = 5.0
		g._float("Стой! Сюда нельзя", h.pos + Vector2(-70, -120), Color("ffb07a"))
		var first: String = text(g, left(g)[0]) if not left(g).is_empty() else "загляни домой"
		g._say("Сюда пока нельзя. Сперва: %s." % (first.substr(0, 1).to_lower() + first.substr(1)), 5.0)


# вылез из-под земли: в закрытом месте стража не гонит обратно, выйти к своим можно, вернуться улицей нельзя
static func slip(g) -> void:
	_last = Vector2.INF
	_in = g.town != null and shut_at(g, g.hero.pos) != ""


# ---------- драка на Базаре ----------

static func _brawl(g) -> void:
	if step != 1 or did.has("brawl"):
		return
	var at: Vector2 = (Way.off("bazaar") + BRAWL) * TS
	if _thugs.is_empty():
		if g.hero.pos.distance_to(at) > 520.0 or g.hero.pos.distance_to(at) < 260.0 or g.hero.dead:
			return
		var was: Vector2 = g.build_off
		g.build_off = Vector2.ZERO
		for k in 3:
			var q := at + Vector2((k - 1) * 46, absf(k - 1) * 14.0)
			var e = Places.gang(g, q.x / TS, q.y / TS, [])
			if e == null:
				e = g.enemies[-1]
			e.hp = 2
			_thugs.append(e)
		g.build_off = was
		g._sfx("shout", at, 3.0)
		g._say("Разбойники трясут торговца! Прогони их.", 5.0)
		return
	if _thugs.all(func(e): return e.dead or e.gone):
		did["brawl"] = true
		_thugs = []
		g.hero.coins += 15
		g._float("+15", g.hero.pos + Vector2(-10, -110), Color("f4d03f"))
		g._sfx("good", null, 0.0)
		g._say("Торговец цел и сунул тебе 15 монет. На Базаре тебя запомнят.", 5.0)
	elif _thugs.any(func(e): return not e.dead and not e.gone and not e in g.town.people_all and not e in g.enemies):
		_thugs = []


# ---------- расписки ----------

static func _debtor(g, far: float):
	var best = null
	for e in g.town.people_all:
		if e.type != "citizen" or e.dead or e.gone or e.job.has("debt") or e.stun > 0.0 or e.state in ["flee", "home"] or g.town.cells[g.town.cell_at(e.pos)]["id"] != "mahalla":
			continue
		var d: float = e.pos.distance_to(g.hero.pos)
		if d < far:
			far = d
			best = e
	return best


static func near(g) -> Dictionary:
	if g.town == null or not active(g) or step != 2 or given >= DEBTS or not done(g, "letter:mahalla") or Talk.on != null or g.wanted:
		return {}
	var e = _debtor(g, 74.0)
	if e == null:
		return {}
	return {"type": "use", "label": "Отдать расписку, долга больше нет", "obj": {"use": func(gm, _q): _give(gm, e), "m": e, "pos": e.pos}}


static func _give(g, e) -> void:
	e.job["debt"] = true
	given += 1
	e.face = (g.hero.pos - e.pos).angle()
	g._sfx("paper", null, 0.0)
	g._float(["Долг мой?! Спасибо, брат!", "Теперь и дышать легче!", "Дети сегодня поедят досыта!", "Вся махалля за тебя!"][given - 1], e.pos + Vector2(-90, -120), Color("9fe0c0"))
	g.houses.trust["mahalla"] = mini(5, int(g.houses.trust.get("mahalla", 0)) + 1)
	if given >= DEBTS:
		g.hero.coins += 100
		g._fx_coins(g.hero.pos)
		g._say("Соседи сложились: +100 монет, на землю с лавкой. А кузнец Равшан закалит тебе клинок даром.", 8.0)
	g._save()


# первая закалка за расписки: даром и без железа
static func treat(g) -> bool:
	return active(g) and given >= DEBTS and not done(g, "blade")


# ---------- карта ----------

static func draw_lock(c: CanvasItem, b: Rect2) -> void:
	c.draw_rect(b.grow(-2), Color(0.20, 0.13, 0.09, 0.62))
	var o := b.get_center() + Vector2(0, 14)
	c.draw_arc(o + Vector2(0, -6), 6.0, PI, TAU, 12, Color("20192c"), 5.0)
	c.draw_arc(o + Vector2(0, -6), 6.0, PI, TAU, 12, Color("e8c872"), 2.5)
	c.draw_rect(Rect2(o + Vector2(-10, -6), Vector2(20, 15)), Color("20192c"))
	c.draw_rect(Rect2(o + Vector2(-8, -4), Vector2(16, 11)), Color("e8c872"))
	c.draw_rect(Rect2(o + Vector2(-1.5, -1), Vector2(3, 5)), Color("20192c"))


# справа на карте: когда откроется
static func about(g, id: String) -> String:
	var n := step_of(id)
	if n > step + 1:
		return "Стража не пускает.\n\nОткроется позже: шаг %d из %d, «%s»." % [n, STEPS.size(), STEPS[n - 1]["name"]]
	return "Стража не пускает. Чтобы открыть:\n\n" + "\n".join(left(g).map(func(q): return "• " + text(g, q)))


static func title(g) -> String:
	return "Шаг %d: %s" % [step, STEPS[step - 1]["name"]] if active(g) else "Цель"
