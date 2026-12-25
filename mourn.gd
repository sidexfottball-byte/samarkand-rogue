extends RefCounted
# Убил торговца: прилавок три дня под чёрной тканью, потом встаёт родня с другим лицом и ценами на четверть выше.
# В тот же день, пока вор не ушёл, товар лежит без хозяина. Видели свидетели и ушли живыми — родня не торгует, пока не заплатишь семье.
# Троих за неделю — базар боится: лавки закрываются в четыре часа, днём на площади больше стражи.
# st: первое имя лавки -> {day: когда убит, n: который по счёту, seen: узнали вора, paid: заплачено}. Подключение: game._trade_stall ставит лавку через place().
const TS := 48.0
const Mask := preload("res://mask.gd")
const Talk := preload("res://talk.gd")
const DAYS := 3
const DEARER := 1.25
const WEEK := 7
const MANY := 3
const EARLY := 540.0           # четыре часа дня
const TELL := 12.0             # столько у вора, чтобы догнать тех, кто видел
const PRICE := 120             # семье; за каждого следующего в этой лавке ещё половина
const CRAFT := {"Дильноза-опа": "Фруктовщик", "Зухра-опа": "Пирожник", "Ковровщица Ойдин": "Ковровщик", "Старьёвщица Ойша": "Старьёвщик", "Пряничная Саодат": "Пряничник",
	"Медник Анвар-ака": "Медник", "Ножовщик из Чуста": "Ножовщик", "Шёлковая Мэй": "Шёлковник", "Пряная Лакшми": "Пряничник", "Гульнора-опа": "Ткач", "Ювелир Ширин": "Ювелир", "Янтарная Млада": "Янтарщик", "Жемчужная Зайнаб": "Жемчужник", "Чайный мастер Ван": "Чайный мастер"}
const NAMES := ["Жасур", "Акмаль", "Фарход", "Санжар", "Достон", "Элёр", "Бекзод", "Нодир", "Улмас", "Камол", "Равиль", "Сардор", "Отабек", "Зафар", "Мансур", "Тимур", "Гайрат", "Хуршид", "Аброр", "Жахонгир"]
const LOOKS := {"merchant": ["citizen", "merchant"], "smith": ["citizen2", "smith"], "cook": ["citizen2", "cook"], "elder": ["merchant", "elder"], "changer": ["merchant", "changer"], "trader_w": ["citizen", "citizen2"]}
const WATCH := [[Vector2(24.8, 29.4), Vector2(43.4, 30.0)], [Vector2(43.4, 34.0), Vector2(29.0, 34.6)], [Vector2(23.6, 38.8), Vector2(23.6, 34.0)]]

static var st := {}
static var log: Array = []         # в какие дни убивал торговцев
static var eyes := {}              # только что: лавка -> {t: сколько осталось, men: кто видел}
static var told := -1              # в какой день сказали, что базар боится


static func data() -> Dictionary:
	var out: Dictionary = st.duplicate(true)
	for k in eyes:                 # игру закрыли, пока свидетели бегут: они добежали
		if out.has(k) and _alive(eyes[k]["men"]):
			out[k]["seen"] = true
	return {"st": out, "log": log, "told": told}


static func restore(d) -> void:
	st = {}
	log = []
	eyes = {}
	told = -1
	if not d is Dictionary:
		return
	var q = d.get("st", {})
	if q is Dictionary:
		for k in q:
			if q[k] is Dictionary:
				st[String(k)] = {"day": maxi(0, _int(q[k].get("day"))), "n": clampi(_int(q[k].get("n")), 1, 99), "seen": q[k].get("seen") == true, "paid": q[k].get("paid") == true}
	if d.get("log") is Array:
		for x in d["log"]:
			log.append(_int(x))
	told = _int(d.get("told", -1))


static func _int(v) -> int:
	return int(v) if v is float or v is int else 0


# ---------- кто сейчас за прилавком ----------

static func closed(g, id: String) -> bool:
	return st.has(id) and g.day_n < int(st[id]["day"]) + DAYS


static func days_left(g, id: String) -> int:
	return maxi(0, int(st[id]["day"]) + DAYS - g.day_n) if st.has(id) else 0


static func fear(g) -> bool:
	return log.filter(func(d): return g.day_n - d < WEEK).size() >= MANY


# базар боится и уже четыре часа: до утра закрыто
static func late(g) -> bool:
	return fear(g) and (g.clock >= EARLY or g.clock < g.DAWN_END * 0.5)


# кто стоит за лавкой, хозяина которой убили n раз
static func heir(d: Dictionary) -> Dictionary:
	var id: String = d.get("name", "")
	if not st.has(id):
		return d
	var n: int = st[id]["n"]
	var out := d.duplicate(true)
	out["name"] = kin_name(id, n)
	out["style"] = LOOKS.get(d["style"], ["citizen", "merchant"])[(n - 1) % 2]
	out["first"] = id
	return out


static func kin_name(id: String, n: int) -> String:
	if n <= 0:
		return id
	var word: String = CRAFT.get(id, id.get_slice(" ", 0))
	var own := id.get_slice(" ", id.get_slice_count(" ") - 1)
	var list := NAMES.filter(func(x): return x != own)
	return word + " " + String(list[(absi(id.hash()) + (n - 1) * 7) % list.size()])


# лавку ставят заново: true — вместо торговца закрытый прилавок
static func place(g, x: float, y: float, d: Dictionary) -> bool:
	var id: String = d.get("name", "")
	if closed(g, id):
		_shut(g, g._prop("stall", x, y, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, "use", {"def": d, "time": 0.0}), 0)
		return true
	if g.town != null and late(g):
		_shut(g, g._prop("stall", x, y, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, "use", {"def": heir(d), "time": 0.0}), 1)
		return true
	return false


# how: 0 чёрная ткань, 1 накрыто до утра
static func _shut(_g, p: Dictionary, how: int) -> void:
	p["shut"] = how
	p["kind"] = "use"
	p["label"] = "Лавка в трауре" if how == 0 else "Лавка закрыта до утра"
	p["goods"] = []
	p["m"] = null
	p["disc"] = {}
	p["use"] = ask_shut


static func ask_shut(g, p: Dictionary) -> void:
	if p["shut"] == 1:
		g._say("Базар боится: торговцев убивают, и лавки закрываются в четыре часа.", 4.0)
		return
	var id: String = p["def"]["name"]
	var n := days_left(g, id)
	g._say("Чёрная ткань: хозяина убили, товар забрала семья. %s за прилавок встанет родня." % ("Завтра" if n <= 1 else "Через %d дня" % n), 5.0)


# ---------- убийство ----------

static func _ours(g, e) -> bool:
	return e.type == "merchant" and e.stall is Dictionary and e.stall.get("def", {}).get("name", "") != "" and g.town != null and g.lvl.key != "school"


static func fell(g, e) -> void:
	if not _ours(g, e):
		return
	var d: Dictionary = e.stall["def"]
	var id: String = d.get("first", d["name"])
	var men := _saw(g, e)
	_mark(g, id, g.day_n)
	g.night.friends.erase(e.nm)
	if Mask.on:
		g._say("Ты убил торговца: %s. Лицо под платком, тебя не узнали. Товар на прилавке остался без хозяина." % e.nm, 6.0)
	elif men.is_empty():
		g._say("Ты убил торговца: %s. Никто не видел, товар на прилавке остался без хозяина." % e.nm, 6.0)
	else:
		eyes[id] = {"t": TELL, "men": men, "nm": e.nm}
		g._say("Ты убил торговца: %s, и это видели (%d). Уйдут живыми, и семья узнает, кто убил." % [e.nm, men.size()], 6.0)
	g.net.world.mourn(g, id)


static func _mark(g, id: String, day: int) -> void:
	st[id] = {"day": day, "n": int(st.get(id, {}).get("n", 0)) + 1, "seen": false, "paid": false}
	log = log.filter(func(q): return g.day_n - q < WEEK)
	log.append(day)
	if fear(g):
		g._say("Трое торговцев за неделю! Базар боится: лавки станут закрывать раньше, стражи прибавят.", 7.0)


static func _saw(g, dead) -> Array:
	if Mask.on:
		return []
	return g.enemies.filter(func(e): return e != dead and not e.dead and e.stun <= 0.0 and not e.gang and not e.straw and e.type != "hound" and e.boss == "" and not e.job.has("brain") and (g._vision(e) > 0.0 or g.Witness.aware(g, e) and not g._is_civ(e) and e.state == "chase"))


static func _alive(men: Array) -> bool:
	return men.any(func(e): return not e.dead)


# ---------- кадр ----------

static func tick(g, dt: float) -> void:
	if g.town == null or g.net.swapped:
		return
	for id in eyes.keys():
		var q: Dictionary = eyes[id]
		q["t"] -= dt
		if not _alive(q["men"]):
			eyes.erase(id)
			g._say("Рассказать некому: семья не узнает, кто убил.", 4.0)
		elif q["t"] <= 0.0:
			eyes.erase(id)
			st[id]["seen"] = true
			g._say("Семье рассказали про тебя. Родня не станет торговать, пока не заплатишь.", 5.0)
			g.net.world.mourn(g, "")
	if late(g):
		for p in g.props:
			if p["kind"] == "trade" and p.has("m") and (g.hero.trade == null or not is_same(g.hero.trade.get("p"), p)) and (g.hero.steal == null or not is_same(g.hero.steal.get("obj"), p)):
				_close(g, p)
	if told != g.day_n and fear(g) and g._is_day() and g.lvl.key == "bazaar" and not g.houses.on:
		told = g.day_n
		g._say("Базар боится: стражи больше, лавки закроются в четыре часа.", 5.0)


# хозяин накрыл товар и ушёл
static func _close(g, p: Dictionary) -> void:
	var m = p["m"]
	if m != null and not m.dead:
		if m.state in ["shout", "grab"]:
			return
		g._drop_customer(m)
		if m.pos.distance_to(g.hero.pos) < 700.0:
			g._float("Закрываюсь!", m.pos + Vector2(-50, -100), Color("ffd08a"))
		m.gone = true
	if m == null or not m.dead:
		_shut(g, p, 1)


static func fill(g, id: String) -> void:
	if id != "bazaar" or not g._is_day() or not fear(g):
		return
	for w in WATCH:
		g._enemy("guard", w[0].x, w[0].y, w)


# ---------- родня ----------

static func price(p: Dictionary) -> float:
	return DEARER if p.get("def", {}).has("first") else 1.0


static func greet(p: Dictionary) -> String:
	return "Бери, что надо, и ступай." if st[p["def"]["first"]]["paid"] else "Лавка теперь моя. Смотри, что нужно."


static func cross(p: Dictionary) -> bool:
	var q: Dictionary = st.get(p.get("def", {}).get("first", ""), {})
	return not q.is_empty() and q["seen"] and not q["paid"]


static func due(id: String) -> int:
	return PRICE + PRICE / 2 * (int(st[id]["n"]) - 1)


static func _lost(id: String) -> String:
	var n: int = st[id]["n"]
	var she: bool = n == 1 and (id.ends_with("-опа") or id.get_slice(" ", 0).ends_with("а") or id.get_slice(" ", 0).ends_with("ая") or id in ["Ювелир Ширин", "Водонос Хуршида"])
	if she:
		return "мою мать"
	return "моего отца" if n % 2 == 1 else "моего брата"


# разговор вместо торга
static func ask(g, p: Dictionary) -> void:
	var m = p["m"]
	var id: String = p["def"]["first"]
	var sum := due(id)
	if m.state == "busy":
		m.state = "watch"
		m.cyc = 3.0
	var pay := func():
		if g.hero.coins < sum:
			return "Тут не хватает. Семье нужно %d монет, приходи с ними." % sum
		g._pay(sum)
		st[id]["paid"] = true
		g._sfx("coins", null, -2.0)
		g._save()
		g.net.world.mourn(g, "")
		return {"line": "Деньги возьму: детей кормить надо. Торговать буду, но видеть тебя мне тяжело.", "opts": [
			{"t": "Посмотреть товар", "act": func():
				Talk.close()
				g._open_trade(p)
				return ""}, {"t": "Уйти", "act": func(): return ""}]}
	Talk.open(g, m, m.nm, m.style, "Мне сказали, это ты убил %s. Я тебе ничего не продам. Хочешь ходить на этот базар, заплати семье." % _lost(id),
		[{"t": "Заплатить семье", "sub": "%d" % sum, "act": pay}, {"t": "Уйти", "act": func(): return ""}], "sad")


# ---------- вдвоём ----------

# торговцев каждый видит своих, а кто убит, знают оба
static func pack() -> Array:
	var out := []
	for id in st:
		out.append([id, int(st[id]["day"]), int(st[id]["n"]), int(st[id]["seen"]) + 2 * int(st[id]["paid"])])
	return out


static func unpack(list: Array, days: Array) -> void:
	st = {}
	for q in list:
		st[q[0]] = {"day": q[1], "n": q[2], "seen": q[3] & 1 != 0, "paid": q[3] & 2 != 0}
	log = days


# друг убил торговца: у меня он тоже лежит
static func gone(g, id: String) -> void:
	if g.town == null:
		return
	for e in g.town.people_all:
		if e.type == "merchant" and not e.dead and e.stall is Dictionary and e.stall.get("def", {}).get("first", e.stall.get("def", {}).get("name", "")) == id:
			g._drop_customer(e)
			if g.hero.trade != null and g.hero.trade["p"] is Dictionary and g.hero.trade["p"].get("m") == e:
				g.hero.trade = null
				g.hero.sell = null
			e.dead = true
			e.dead_t = 0.0
			e.state = "dead"
			e.moving = false
			g._say("%s убил торговца: %s." % [g.net.friend_name, e.nm], 4.0)
