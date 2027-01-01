extends RefCounted
# Дорога по сюжету: кварталы открываются после боссов. Базар → Трущобы → Регистан → Обсерватория → Дворец (четыре куска скрижали).
# Кладбище и подземелье открываются только после отца. Улицы между местами свободны всегда; у ворот мест, куда ещё рано, стоит стража.
# Старые сохранения: что было открыто по прежней дороге, не закрывается. Гости и игра с другом: весь город открыт.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Way := preload("res://way.gd")
const Talk := preload("res://talk.gd")
const Places := preload("res://places.gd")
const Vaults := preload("res://vaults.gd")
const Bosses := preload("res://bosses.gd")
const Gear := preload("res://gear_path.gd")
const WHERE := {"bazaar": "на Базаре", "slums": "в Трущобах", "registan": "на Регистане", "observatory": "в Обсерватории", "palace": "во дворце"}
const DEBTS := 4                       # прежние расписки: кто раздал все, тому первая закалка даром
const STEPS := [
	{"name": "Базар", "cells": ["home", "bazaar"], "boss": "bazaar", "pay": 60},
	{"name": "Трущобы", "cells": ["slums", "mahalla", "craft", "village"], "boss": "slums", "pay": 80,
		"open": "О меняле говорит весь город, стража отошла от ворот."},
	{"name": "Регистан", "cells": ["registan", "caravan", "rich"], "boss": "registan", "pay": 120,
		"open": "Шайка атамана разбежалась, и стража успокоилась."},
	{"name": "Обсерватория", "cells": ["observatory", "gur", "bibi", "shahizinda", "koksaray"], "boss": "observatory", "pay": 160,
		"open": "Начальника ночной стражи больше нет, и старые места открыты."},
	{"name": "Дворец", "cells": ["palace"], "boss": "palace", "pay": 0,
		"open": "Четыре куска скрижали у тебя."}]
# прежняя дорога из шести шагов: по ней старые сохранения помнят, что уже было открыто
const OLD := [["home", "bazaar"], ["mahalla", "craft"], ["registan", "slums", "oldgrave"], ["caravan", "village", "rich"], ["shahizinda", "gur", "bibi", "observatory", "koksaray"], ["palace"]]
const TEXT := {
	"boss:bazaar": "Базар: первый кусок скрижали у менялы",
	"boss:slums": "Трущобы: второй кусок у атамана",
	"boss:registan": "Регистан: третий кусок у начальника стражи",
	"boss:observatory": "Обсерватория: четвёртый кусок у звездочёта",
	"boss:palace": "Дворец: найди эмира Зулмат-бека"}
const PALACE := {"home": "Загляни домой: для дворца есть помощь", "yard": "Дворец: зайди во двор дворца",
	"door": "Открой железную дверь в тронном зале", "emir": "Дворец: найди эмира Зулмат-бека"}
const EDGE := 58.0                     # на столько стража не подпускает к проходу

static var whole := true                # весь город открыт
static var step := 1                    # о каком шаге уже объявлено; 0 — ещё не считали
static var given := 0                   # расписок роздано (прежняя дорога)
static var kept: Array = []             # открытое по прежней дороге
static var _boxes := {}                # место -> прямоугольники его полов, мировые точки
static var _city = null
static var _last := Vector2.INF
static var _in := false
static var _hush := 0.0


static func data() -> Dictionary:
	return {"free": whole, "step": step, "given": given, "kept": kept, "v": 2}


# fresh — новая игра: город закрыт. Старое сохранение без этой записи: открыт весь
static func restore(g, d, fresh := false) -> void:
	whole = not fresh or g.scn or g.autotest
	step = 1
	given = 0
	kept = []
	_city = null
	if not d is Dictionary:
		return
	whole = bool(d.get("free", true))
	given = clampi(int(d.get("given", 0)), 0, DEBTS) if d.get("given") is float or d.get("given") is int else 0
	var n: int = int(d.get("step", 1)) if d.get("step") is float or d.get("step") is int else 1
	if d.has("v"):
		step = clampi(n, 0, STEPS.size())
		if d.get("kept") is Array:
			for id in d["kept"]:
				kept.append(str(id))
	else:
		step = 0
		for k in clampi(n, 1, OLD.size()):
			kept.append_array(OLD[k])


static func active(g) -> bool:
	return not whole and not g.foreign and not g.net.swapped and not g.net.with_friend()


static func step_of(id: String) -> int:
	for k in STEPS.size():
		if id in STEPS[k]["cells"]:
			return k + 1
	return STEPS.size()


# до какого шага дошёл по побитым боссам
static func _reached() -> int:
	var k := 1
	while k < STEPS.size() and Bosses.beaten.has(STEPS[k - 1]["boss"]):
		k += 1
	return k


static func open(g, id: String) -> bool:
	if not active(g) or id in kept:
		return true
	if id == "oldgrave":
		return String(g.story.get("ending", "")) != ""      # кладбище и подземелье — после отца
	if id == "village" and g.Tale.seen(g, "lavka"):
		return true      # за тополями для своей лавки пускают
	return maxi(step, _reached()) >= step_of(id)


# ---------- сюжет ----------

static func done(g, id: String) -> bool:
	var key := id.get_slice(":", 1)
	if id.begins_with("vault:"):
		return Vaults.got.has(key)
	if id.begins_with("sneak:"):
		return g.Sneaks.got.has(key)
	if id.begins_with("boss:"):
		return Bosses.beaten.has(key) or key == "palace" and String(g.story.get("ending", "")) != ""
	return false


# следующее по сюжету: первый ещё не побитый по порядку
static func left(g) -> Array:
	if String(g.story.get("ending", "")) != "":
		return []
	for s in STEPS:
		var id: String = "boss:" + s["boss"]
		if not done(g, id):
			return [id]
	return []


static func goals(g) -> Array:
	if g.foreign or g.net.swapped or g.net.with_friend():
		return []
	return left(g).map(func(id): return {"id": "road:" + id, "text": text(g, id), "pay": 0})


static func text(g, id: String) -> String:
	var ready: String = Gear.goal(g, id.get_slice(":", 1))      # сперва своя экипировка
	if ready != "":
		return ready
	return PALACE[palace(g)] if id == "boss:palace" else TEXT[id]


# что сейчас делать с дворцом. Двери на улице у эмира нет: ведём туда, где дело правда начнётся
static func palace(g) -> String:
	if g.story.get("beast", false):
		return "door"
	if g.Tale.on(g):
		if not g._story_seen("palace"):
			return "home"
		if (["palace"] + g.Tale.QUEST["palace"]).any(func(k): return not g.Tale.seen(g, k)):
			return "yard"
	return "emir"


# куда вести. Пустой ответ (INF) — это обычная цель, её место знает goals.gd
static func spot(g, id: String) -> Vector2:
	var ready: Vector2 = Gear.spot(g, id.get_slice(":", 1))
	if ready != Vector2.INF:
		return ready
	if id != "boss:palace":
		return Vector2.INF
	var off: Vector2 = g.town.cell_off("palace")
	match palace(g):
		"home": return home(g)
		"yard": return (off + g.Tale.YARD.get_center()) * TS
		"door": return (off + g.Tale.DOOR) * TS
	for e in g.enemies:
		if e.boss == "zulmat" and not e.dead and not e.gone:
			return e.pos
	return (off + Vector2(32.0, 10.2)) * TS      # его обход по верхнему двору


static func home(g) -> Vector2:
	return (Way.off("home") + Vector2(40.0, 14.6)) * TS


static func tick(g, dt: float) -> void:
	if g.town == null or g.houses.on or not active(g):
		return
	_hush = maxf(0.0, _hush - dt)
	_hold(g)
	var now := _reached()
	if step == 0:
		step = now
	elif now > step:
		_next(g, now)


static func _next(g, now: int) -> void:
	var pay := 0
	var cells: Array = []
	for k in range(step, now):
		pay += int(STEPS[k - 1]["pay"])
		cells.append_array(STEPS[k]["cells"])
	step = now
	g.hero.coins += pay
	g._fx_coins(g.hero.pos)
	g._sfx("good", null, 0.0)
	g._float("+%d" % pay, g.hero.pos + Vector2(0, -90), Color("f4d03f"))
	if open(g, g.lvl.key) and not g.lvl.key in g.places_seen:
		g.places_seen.append(g.lvl.key)
	g._say("%s Теперь открыто: %s." % [STEPS[now - 1]["open"], names(g, cells)], 10.0)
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
	if id == "oldgrave":
		return "Кладбище под замком, приказ. Пока не найдёшь отца, сюда не суйся."
	var n := step_of(id)
	var line := "%s закрыт для чужих. " % g.DTEXT[id]["name"] if n > maxi(step, _reached()) + 1 else "Сюда пока нельзя, приказ. "
	var todo := left(g)
	return line.strip_edges() if todo.is_empty() else line + "Сперва закончи дело %s." % WHERE[String(todo[0]).get_slice(":", 1)]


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


# первая закалка даром тому, кто по прежней дороге раздал все расписки
static func treat(g) -> bool:
	return active(g) and given >= DEBTS and not g.smithy.temper.values().any(func(n): return int(n) > 0)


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
	if id == "oldgrave":
		return "Стража не пускает.\n\nОткроется, когда найдёшь отца."
	var n := step_of(id)
	if n > maxi(step, _reached()) + 1:
		return "Стража не пускает.\n\nОткроется позже: шаг %d из %d, «%s»." % [n, STEPS.size(), STEPS[n - 1]["name"]]
	return "Стража не пускает. Чтобы открыть:\n\n" + "\n".join(left(g).map(func(q): return "• " + text(g, q)))


static func title(g) -> String:
	var n := maxi(1, maxi(step, _reached()))
	return "Шаг %d: %s" % [n, STEPS[n - 1]["name"]] if active(g) else "Цель"
