extends RefCounted
# Скандал из-за еды. Стащил блюдо с чужого стола — хозяин блюда обернётся к пустому месту, спросит, встанет, потребует вернуть.
# Вернул или заплатил — мир. Уходишь или жуёшь у него на глазах — навалятся всем столом: толкают, хватают за руки, выставляют за дверь.
# У простых людей в руках ничего нет, ножей не достаёт никто. Скалку берёт только хозяин чайханы.
const TURN := 0.6           # столько смотрит на пустое место, прежде чем вскочить
const LOOK := 2.6           # ищет глазами
const PATIENCE := 9.0       # столько ждёт, пока вернёшь
const FIGHT := 14.0         # дольше не гоняются
const HOLD := 1.5           # столько держат за руки, и ты за дверью
const NEAR := 52.0

const NOM := {"plov": "мой плов", "lagman": "мой лагман", "shashlik": "мой шашлык", "manty": "мои манты", "shurpa": "моя шурпа", "samsa": "моя самса", "non": "моя лепёшка", "melon": "моя дыня", "grapes": "мой виноград", "baliq": "моя рыба", "qsamsa": "моя самса", "kompot": "мой компот", "shirguruch": "мой ширгуруч", "barak": "мой тухум-барак", "quruq": "мои сухофрукты", "yongoq": "мои орехи", "tuzbaliq": "моя рыба"}
const ACC := {"plov": "мой плов", "lagman": "мой лагман", "shashlik": "мой шашлык", "manty": "мои манты", "shurpa": "мою шурпу", "samsa": "мою самсу", "non": "мою лепёшку", "melon": "мою дыню", "grapes": "мой виноград", "baliq": "мою рыбу", "qsamsa": "мою самсу", "kompot": "мой компот", "shirguruch": "мой ширгуруч", "barak": "мой тухум-барак", "quruq": "мои сухофрукты", "yongoq": "мои орехи", "tuzbaliq": "мою рыбу"}
const LOST := ["Где %s?!", "Эй, а где %s?!", "Вай, только что тут стояло! Где %s?!", "Отвернулся на миг... Где %s?!"]
const YOU := ["Это ты взял? А ну верни!", "Стой! Это же моё у тебя!", "Парень, у тебя совесть есть?", "Я всё вижу! Ставь на место!"]
const ASK := ["Верни %s!", "Отдай %s, говорю!", "Я за это деньги платил!", "Тебя дома не кормили?", "Попросил бы, я бы сам угостил!", "Поставь на место, по-хорошему прошу!"]
const EATEN := ["Он его ест! У меня на глазах!", "Да он уже жуёт!", "Прямо в рот моё тянет, бесстыжий!"]
const PAY := ["Съел, так плати!", "Плати за обед, раз съел!"]
const NEXT := ["Стыд какой!", "У гостя со стола тащить!", "Молодёжь пошла...", "Верни человеку еду!", "Ай-ай-ай, парень!", "Нехорошо, брат!"]
const NOTME := ["Я не брал, посмотри сам!", "На меня не смотри, я свой ем!", "Не я! Мне своего хватает!"]
const RUSH := ["Держи его!", "Хватай за руки!", "Сейчас научим тебя!", "Не уйдёшь!", "Заходи с той стороны!"]
const HOST := ["В моей чайхане воровать?!", "Ну, сейчас ты у меня получишь!", "Скалкой его, скалкой!"]
const CALM := ["То-то же. Больше не трогай.", "Вот и хорошо. Садись, ешь своё.", "Ладно, бывает. Но больше так не делай."]
const PUSH := ["Пошёл отсюда!", "Руки убери!", "На, получи!", "Куда?!"]
const OUT := ["И чтоб я тебя тут не видел!", "Иди, иди! До завтра не пущу!"]

static var now := {}
static var bans := {}       # чайхана -> день, когда выставили


static func restore() -> void:
	now = {}
	bans = {}


static func on() -> bool:
	return not now.is_empty()


static func pick(list: Array) -> String:
	return list[randi() % list.size()]


static func say(g, e, line: String, col := Color("ffb08a")) -> void:
	if e == null or e.dead:
		return
	if on() and now["phase"] == "fight":      # в свалке кричат по очереди, а то слов не разобрать
		if now["t"] < now.get("hush", 0.0):
			return
		now["hush"] = now["t"] + 1.1
	var w: float = ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	g._float(line, e.pos + Vector2(30.0 - w / 2.0, -110), col)
	g.net.life.words(g, line, e.pos + Vector2(30.0 - w / 2.0, -110), col)


# звук скандала слышит и друг
static func _snd(g, id: String, pos: Vector2, vol: float) -> void:
	g._sfx(id, pos, vol)
	g.net.life.sound(g, id, pos)


static func banned(g) -> bool:
	return g.houses.on and bans.get(g.houses.home.get("id", ""), -9) == g.day_n


# идёт свалка: подсказки про подносы и топчаны не нужны
static func rough() -> bool:
	return on() and now["phase"] in ["fight", "warn"]


# руки держат: вор еле идёт
static func drag() -> float:
	return 0.3 if on() and now["hold"] > 0.0 else 1.0


# ---------- начало ----------

static func _people(g) -> Array:
	if g.houses.on:
		return g.houses.folk.filter(func(e): return not e.dead and e.stun <= 0.0 and e.job["role"] in ["tea", "host"] and not e.job["step"] in ["sleep", "sneak", "panic", "wake"])
	return g.enemies.filter(func(e): return e.type == "citizen" and not e.dead and e.stun <= 0.0 and not e.job.has("run") and e.state in ["walk", "idle", "listen", "shop"] and not e.style in ["boy", "girl"])


static func _host(g):
	if g.houses.on and g.houses.home["kind"] == "tea":
		for e in g.houses.folk:
			if e.job["role"] == "host" and not e.dead and e.stun <= 0.0 and e.job["step"] != "panic":
				return e
	return null


# вор взял блюдо p. item — оно в сумке, null — уже ест
static func taken(g, p: Dictionary, id: String, item) -> void:
	if g.net.swapped:
		return
	var men := _people(g)
	var reach := 130.0 if p.get("guests", false) else (900.0 if g.houses.on else 300.0)
	var who = null
	for e in men:
		var d: float = e.pos.distance_to(p["pos"])
		if d < reach and (g.houses.on or g._los(e.pos, p["pos"])) and (not p.get("guests", false) or e.job["role"] == "tea"):
			reach = d
			who = e
	if who == null:
		return
	var plate := {"name": "plate", "pos": p["pos"], "id": id, "guests": p.get("guests", false)}
	if on():                       # второе блюдо за один скандал: терпение кончилось
		now["item"] = item
		now["id"] = id
		if now["phase"] != "fight":
			_fight(g)
		return
	now = {"who": who, "id": id, "item": item, "plate": plate, "phase": "miss", "t": 0.0, "say": 1.2, "hold": 0.0, "crew": [], "prop": null, "far": 0.0, "price": int(g.GOODS[id]["price"]) * 2, "ate": item == null, "house": g.houses.home.get("id", "") if g.houses.on else "", "seen": false}
	for e in men:
		if not e.job.get("away", false) and g._vision(e) > 0.0 and e.pos.distance_to(g.hero.pos) < 260.0:
			now["seen"] = true
			break


# ещё тянется, а его уже заметили. true — это скандал, а не «Воры! Стража!»
static func caught(g, e) -> bool:
	var s = g.hero.steal
	if s == null or s.get("kind", "") != "prop" or not s["obj"].get("guests", false):
		return false
	g.hero.steal = null
	g.stat["caught"] += 1
	e.notice = 0.0
	e.jump = 0.45
	if on():
		if now["phase"] != "fight":
			_fight(g)
		return true
	say(g, e, pick(["Куда руки тянешь?!", "Эй! Это моя еда!", "Своё закажи!"]), Color("ff6a5a"))
	var id: String = s["obj"]["meal"]
	now = {"who": e, "id": id, "item": null, "plate": {}, "phase": "warn", "t": 0.0, "say": 9.0, "hold": 0.0, "crew": [], "prop": null, "far": 0.0, "price": 0, "ate": false, "house": g.houses.home.get("id", ""), "seen": true}
	_join(g, e, "warn")
	for o in _people(g):
		if o != e and o.pos.distance_to(e.pos) < 260.0:
			o.face = (g.hero.pos - o.pos).angle()
			if randf() < 0.6:
				say(g, o, pick(NEXT), Color("e8d2a0"))
				break
	return true


# ---------- люди в деле ----------

static func _join(g, e, act: String) -> void:
	if e.job.has("row"):
		e.job["row"]["act"] = act
		return
	var row := {"act": act, "t": 0.0, "cd": randf_range(0.1, 0.5), "wind": 0.0, "hit": 0.0, "from": e.pos, "to": e.pos, "hop": 0.0, "pin": e == _host(g), "was": e.job.get("step", ""), "street": not g.houses.on}
	if e.job.has("seat"):             # из-за стола: шаг туда, где свободно и ближе к вору
		var best := INF
		for r in [34.0, 50.0, 68.0, 88.0]:
			for k in 12:
				var q: Vector2 = e.pos + Vector2.from_angle(k * TAU / 12.0) * r
				var d: float = q.distance_to(g.hero.pos) + r
				if d < best and not g._blocked(q, 13.0) and q.distance_to(g.hero.pos) > 34.0:
					best = d
					row["to"] = q
		row["hop"] = 0.3
	e.job["row"] = row
	e.jump = 0.3
	e.robbed = true
	now["crew"].append(e)
	if row["street"]:
		e.shop = null
		e.job["run"] = live
		e.job["draw"] = draw
	else:
		e.job["step"] = "row"


static func _leave(e) -> void:
	var row: Dictionary = e.job.get("row", {})
	if row.is_empty():
		return
	if row["street"]:
		e.job.erase("run")
		e.job.erase("draw")
		e.job.erase("row")
		e.state = "idle"
		e.cyc = 1.0
	elif e.job["step"] == "row":
		if e.job.has("seat"):
			row["act"] = "home"
			row["t"] = 0.0
		else:
			e.job.erase("row")
			e.job["step"] = "stand"
			e.job["t"] = 1.0
	else:
		e.job.erase("row")


static func finish(_g) -> void:
	if not on():
		return
	if now["prop"] != null:
		now["prop"]["taken"] = true
		now["prop"]["gone"] = true
	for e in now["crew"]:
		_leave(e)
	now = {}


static func _fight(g) -> void:
	now["phase"] = "fight"
	now["t"] = 0.0
	now["say"] = 0.6
	if now["prop"] != null:
		now["prop"]["taken"] = true
		now["prop"]["gone"] = true
		now["prop"] = null
	_join(g, now["who"], "fight")
	var near := _people(g).filter(func(e): return e != now["who"] and e.job.get("role", "") != "host" and e.pos.distance_to(now["who"].pos) < 420.0 and not e.style in ["elder", "citizen_w"])
	near.sort_custom(func(a, b): return a.pos.distance_to(g.hero.pos) < b.pos.distance_to(g.hero.pos))
	for e in near.slice(0, 2):
		_join(g, e, "fight")
	var h = _host(g)
	if h != null:
		_join(g, h, "fight")
		say(g, h, pick(HOST), Color("ff6a5a"))
	_snd(g, "thief", now["who"].pos, 0.0)
	g._say("Навалились всем столом! Беги к двери или отдай, что взял." if g.houses.on else "За тобой бегут. Уноси ноги!", 4.0)


# ---------- кадр ----------

static func tick(g, dt: float) -> void:
	if not on():
		return
	var h = g.hero
	var who = now["who"]
	if now["house"] != (g.houses.home.get("id", "") if g.houses.on else ""):
		_fled(g)
		return
	if now["phase"] == "crowd":
		now["t"] += dt
		now["say"] -= dt
		now["hold"] = minf(0.6, now["hold"] + dt) if now.get("grab", false) else maxf(0.0, now["hold"] - dt * 0.5)
		now["grab"] = false
		now["crew"] = now["crew"].filter(func(e): return e.job.has("row"))
		if now["say"] <= 0.0 and not now["crew"].is_empty():
			now["say"] = 2.0
			say(g, now["crew"][randi() % now["crew"].size()], pick(RUSH), Color("ff8a5a"))
		if h.dead or now["t"] > 8.0 or now["t"] > 1.5 and not who.state in ["shout", "grab"] or now["crew"].all(func(e): return e.pos.distance_to(h.pos) > 460.0):
			finish(g)
		return
	if h.dead or who.dead or who.stun > 0.0 or g.houses.on and who.job["step"] in ["panic", "wake"]:
		finish(g)              # дошло до драки: дальше зовут стражу
		return
	now["t"] += dt
	now["say"] -= dt
	# держат за руки: сколько бы их ни было, время идёт одно. Первые секунды только толкают
	now["hold"] = now["hold"] + dt if now.get("grab", false) and now["t"] > 2.6 else maxf(0.0, now["hold"] - dt * 0.5)
	now["grab"] = false
	if not now["ate"] and now["phase"] != "warn" and not _has(g):
		now["ate"] = true
		now["item"] = null
		if now["phase"] == "ask":
			say(g, who, pick(EATEN), Color("ff6a5a"))
			now["say"] = 2.2
			now["t"] = maxf(now["t"], PATIENCE - 4.0)
	match now["phase"]:
		"miss": _miss(g)
		"look": _look(g)
		"ask": _ask(g)
		"warn":
			if now["t"] > 3.4:
				finish(g)
		"fight": _brawl(g, dt)
	if on() and now["prop"] != null:
		now["prop"]["pos"] = who.pos + Vector2(0, 2)


static func _has(g) -> bool:
	for q in g.hero.inv:
		if is_same(q, now["item"]):
			return true
	return false


# обернулся к столу, а блюда нет
static func _miss(g) -> void:
	var who = now["who"]
	var sees: bool = not who.job.get("away", false) and (not g.houses.on or who.job.has("seat") or who.pos.distance_to(now["plate"]["pos"]) < 190.0 and now["t"] > 2.0)
	if now["seen"]:
		sees = now["t"] > 0.35
	if not sees or now["t"] < TURN:
		if now["t"] > 45.0:
			finish(g)
		return
	now["phase"] = "look"
	now["t"] = 0.0
	now["say"] = 1.3
	who.jump = 0.45
	who.notice = 0.0
	_snd(g, "shout", who.pos, -3.0)
	say(g, who, pick(LOST) % NOM[now["id"]] if not now["seen"] else pick(YOU), Color("ff8a5a"))


static func _look(g) -> void:
	var who = now["who"]
	var h = g.hero
	who.face = (now["plate"]["pos"] - who.pos).angle() if now["t"] < 0.7 and not now["seen"] else ((h.pos - who.pos).angle() if now["seen"] else who.face + sin(now["t"] * 4.0) * 0.09)
	if now["say"] <= 0.0 and now["t"] > 1.2 and not now["seen"]:
		now["say"] = 9.0
		for o in _people(g):
			if o != who and o.pos.distance_to(who.pos) < 200.0:
				o.face = (who.pos - o.pos).angle()
				say(g, o, pick(NOTME), Color("e8d2a0"))
				break
	if now["t"] < (1.0 if now["seen"] else LOOK):
		return
	var d: float = who.pos.distance_to(h.pos)
	var there: bool = h.hide == null and not g._hero_hidden() and d < 420.0 and g._los(who.pos, h.pos)
	if there and (now["seen"] or g.Meals.on() or d < 330.0):
		now["phase"] = "ask"
		now["t"] = 0.0
		now["say"] = 1.8
		if not now["seen"]:
			say(g, who, pick(YOU), Color("ff8a5a"))
		_join(g, who, "ask")
		_offer(g)
		return
	say(g, who, "Хозяин! У меня еду со стола унесли!" if _host(g) != null else "Унесли, шайтаны...", Color("ffb08a"))
	var cook = _host(g)
	if cook != null:
		cook.face = (who.pos - cook.pos).angle()
		say(g, cook, "Не шуми, новое принесу! А вора поймаю, скалкой угощу.", Color("ffe0b0"))
	finish(g)


# у обиженного можно взяться за E: вернуть или заплатить
static func _offer(g) -> void:
	var p: Dictionary = g._prop("peace", now["who"].pos.x / 48.0, now["who"].pos.y / 48.0, [], false, "use", {"label": "", "use": func(gg, _p): _peace(gg), "time": 0.0})
	p["pos"] = now["who"].pos
	p["draw"] = func(_c, _q): pass
	now["prop"] = p
	_label(g)


static func _label(g) -> void:
	now["prop"]["label"] = ("Вернуть: " + String(g.GOODS[now["id"]]["name"])) if not now["ate"] else "Заплатить %d монет" % now["price"]


static func _ask(g) -> void:
	var who = now["who"]
	var h = g.hero
	_label(g)
	if now["say"] <= 0.0:
		now["say"] = 2.7
		if randf() < 0.7:
			var line := pick(PAY if now["ate"] else ASK)
			say(g, who, line % ACC[now["id"]] if "%s" in line else line)
			_snd(g, "shout", who.pos, -8.0)
		else:
			for o in _people(g):
				if o != who and o.pos.distance_to(who.pos) < 360.0:
					o.face = (h.pos - o.pos).angle()
					say(g, o, pick(NEXT), Color("e8d2a0"))
					break
	var d: float = who.pos.distance_to(h.pos)
	if now["t"] > PATIENCE or d > 300.0 and now["t"] > 1.5:
		_fight(g)


static func _peace(g) -> void:
	if not on():
		return
	var who = now["who"]
	var h = g.hero
	if now["ate"]:
		if g._means() < now["price"]:
			g._float("Не хватает монет", h.pos + Vector2(-60, -96), Color("ff9a5a"))
			return
		g._pay(now["price"])
		g._sfx("coin", null, 0.0)
		say(g, who, pick(["Ладно, в расчёте.", "Вот это другой разговор.", "Закажу новое. Иди с миром."]), Color("9fe08a"))
	else:
		_give_back(g)
		say(g, who, pick(CALM), Color("9fe08a"))
	finish(g)


static func _give_back(g) -> void:
	for i in g.hero.inv.size():
		if is_same(g.hero.inv[i], now["item"]):
			g.hero.inv.remove_at(i)
			break
	g._sfx("rustle", null, -4.0)
	if now["plate"].get("guests", false):      # блюдо снова на столе
		var id: String = now["id"]
		for p in g.props:
			if p.get("guests", false) and p.get("meal", "") == id and p["taken"] and p["pos"].distance_to(now["plate"]["pos"]) < 4.0:
				p["taken"] = false
				p["eat"] = false
				break


static func _brawl(g, dt: float) -> void:
	var h = g.hero
	if now["say"] <= 0.0 and now["t"] >= now.get("hush", 0.0):
		now["say"] = randf_range(1.3, 2.2)
		var men: Array = now["crew"].filter(func(e): return not e.dead and e.stun <= 0.0)
		if not men.is_empty():
			var e = men[randi() % men.size()]
			say(g, e, pick(HOST if e.job["row"]["pin"] else RUSH), Color("ff8a5a"))
	var lost: bool = g._hero_hidden() or not now["crew"].any(func(e): return e.pos.distance_to(h.pos) < 430.0 and g._los(e.pos, h.pos))
	now["far"] = now["far"] + dt if lost else 0.0
	if now["hold"] >= HOLD:
		_out(g)
	elif now["far"] > 3.5 or now["t"] > FIGHT:
		say(g, now["who"], pick(["Ушёл, шайтан!", "Попадёшься ещё!", "Уф... быстрый какой."]))
		if not g.houses.on:
			g.streets.report_crime(g)
		finish(g)


# скрутили: еду назад или плату, и за дверь
static func _out(g) -> void:
	var h = g.hero
	var who = now["who"]
	var cost := 0
	if now["ate"]:
		cost = mini(h.coins, now["price"])
		g._pay(cost)
	else:
		_give_back(g)
	var what: String = "Забрали %d монет за обед" % cost if now["ate"] else "Отняли: " + String(g.GOODS[now["id"]]["name"]).to_lower()
	var tea: bool = g.houses.on and g.houses.home["kind"] == "tea"
	var line := pick(OUT)
	finish(g)
	h.kb = Vector2(0, 260)
	h.hurt_t = 0.3
	h.numb_t = maxf(h.numb_t, 0.5)
	g._sfx("body", null, 0.0)
	if tea:
		bans[g.houses.home["id"]] = g.day_n
		g.houses.leave(g, Vector2.INF, true)
		g._float("«%s»" % line, h.pos + Vector2(-110, -140), Color("ff8a5a"))
		g._say("%s и выставили за дверь. До завтра чайханщик тебя не обслужит." % what, 5.0)
	else:
		say(g, who, pick(["Ещё раз увижу, пеняй на себя!", "Иди и подумай!"]))
		g._say("%s." % what, 4.0)
	g.juice.dust(h.pos, 6)


# украл с прилавка: пока торговец бежит, двое прохожих хватают вора за рукава
static func crowd(g, m) -> void:
	if on() or g.houses.on or g.net.swapped or not g.live:
		return
	var men := _people(g).filter(func(e): return e.pos.distance_to(g.hero.pos) < 300.0 and not e.style in ["elder", "citizen_w"] and g._los(e.pos, g.hero.pos))
	if men.is_empty():
		return
	men.sort_custom(func(a, b): return a.pos.distance_to(g.hero.pos) < b.pos.distance_to(g.hero.pos))
	now = {"who": m, "id": "", "item": null, "plate": {}, "phase": "crowd", "t": 0.0, "say": 0.7, "hold": 0.0, "crew": [], "prop": null, "far": 0.0, "price": 0, "ate": true, "house": "", "seen": true}
	for e in men.slice(0, 2):
		_join(g, e, "fight")


# выбежал, пока за ним гнались
static func _fled(g) -> void:
	var hot: bool = now["phase"] in ["ask", "fight"]
	finish(g)
	if hot:
		g.streets.report_crime(g)
		g.wanted = true
		g.wanted_t = 12.0
		g._say("Из дверей кричат: «Держи его! Еду украл!»", 4.0)
		g._sfx("shout", null, 0.0)


# каждый встаёт со своей стороны: лиц не загораживают ни вор, ни подсказка над ним
const SLOTS := [Vector2(-49, 2), Vector2(49, 2), Vector2(-30, 38), Vector2(30, 38), Vector2(0, -46)]

static func _slot(g, e) -> Vector2:
	var row: Dictionary = e.job["row"]
	var h = g.hero
	var busy: Array = now["crew"].filter(func(o): return o != e and not (row["pin"] and not o.job.get("row", {}).get("pin", true)) and o.job.has("row") and o.job["row"].has("slot")).map(func(o): return o.job["row"]["slot"]) if on() else []
	var best := INF
	var at := -1
	for k in SLOTS.size():
		if k in busy or g._blocked(h.pos + SLOTS[k], 12.0) or not g._los(h.pos, h.pos + SLOTS[k]):
			continue
		var d: float = e.pos.distance_to(h.pos + SLOTS[k]) + (70.0 if k == 4 else 0.0) - (24.0 if row.get("slot", -1) == k else 0.0) - (90.0 if row["pin"] and k < 2 else 0.0)
		if d < best:
			best = d
			at = k
	if at < 0:
		return h.pos
	row["slot"] = at
	return h.pos + SLOTS[at]


# человек в скандале: ведёт себя сам, пока не сядет обратно
static func live(g, e, dt: float) -> void:
	var row: Dictionary = e.job["row"]
	var h = g.hero
	e.moving = false
	row["t"] += dt
	row["hit"] = maxf(0.0, row["hit"] - dt)
	if e.state == "flee":
		_leave(e)
		return
	if row["hop"] > 0.0:              # встаёт из-за стола или садится
		row["hop"] = maxf(0.0, row["hop"] - dt)
		e.pos = (row["from"] as Vector2).lerp(row["to"], 1.0 - row["hop"] / 0.3)
		if row["hop"] <= 0.0 and row["act"] == "sit":
			e.job.erase("row")
			e.job["step"] = "sit"
			e.face = e.job["side"]
		return
	var to: Vector2 = h.pos - e.pos
	var d := to.length()
	match row["act"]:
		"ask", "warn":
			if row["act"] == "warn" and row["wind"] <= 0.0 and row["cd"] > 0.0 and d < NEAR + 14.0:
				row["cd"] = 0.0
				row["wind"] = 0.3
			if row["wind"] > 0.0:
				_shove(g, e, row, dt, to)
			elif row["t"] > 0.4 and _come(g, e, 105.0, dt):
				pass
			else:
				e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 9.0))
		"fight":
			row["cd"] = maxf(0.0, row["cd"] - dt)
			if row["wind"] > 0.0:
				_shove(g, e, row, dt, to)
			elif _come(g, e, 168.0 if not row["pin"] else 150.0, dt):
				pass
			else:
				e.face = to.angle()
				if h.roll_t > 0.0 or g._hero_hidden():
					return
				if row["cd"] <= 0.0:
					row["wind"] = 0.5 if row["pin"] else 0.34
				elif not row["pin"] and on():      # держит за рукав
					row["grip"] = 0.15
					now["grab"] = true
			row["grip"] = maxf(0.0, row.get("grip", 0.0) - dt)
		"home":
			if g._follow(e, e.job["seat"], 84.0, dt) or e.pos.distance_to(e.job["seat"]) < 92.0 and row["t"] > 0.5 or row["t"] > 7.0:
				row["act"] = "sit"
				row["from"] = e.pos
				row["to"] = e.job["seat"]
				row["hop"] = 0.3


# идёт к своему месту у вора. false — уже там
static func _come(g, e, speed: float, dt: float) -> bool:
	var at := _slot(g, e)
	var d: float = e.pos.distance_to(at)
	if d < 9.0 or d < 22.0 and e.pos.distance_to(g.hero.pos) < NEAR + 6.0:
		return false
	if d < 60.0:                      # последние шаги напрямую
		var was: Vector2 = e.pos
		e.pos = g._slide(e.pos, (at - e.pos).normalized() * minf(speed * dt, d), 11.0)
		e.moving = e.pos.distance_to(was) > 0.05
		if not e.moving:
			return e.pos.distance_to(g.hero.pos) > NEAR + 10.0
		e.face = (at - was).angle()
		return true
	g._follow(e, at, speed, dt)
	return true


# толчок ладонями; у хозяина удар скалкой
static func _shove(g, e, row: Dictionary, dt: float, to: Vector2) -> void:
	var h = g.hero
	row["wind"] -= dt
	e.face = to.angle()
	if row["wind"] > 0.0:
		return
	row["wind"] = 0.0
	row["hit"] = 0.3
	row["cd"] = randf_range(2.0, 2.8) if row["pin"] else randf_range(1.4, 2.2)
	if to.length() > NEAR + 26.0 or h.roll_t > 0.0 or h.dead or h.inv_t > 0.0 and row["pin"]:
		return
	if row["pin"]:
		g._hurt_hero(1, e.pos)
		g._float("Бам!", h.pos + Vector2(0, -96), Color("ffd08a"))
	else:
		h.hurt_t = maxf(h.hurt_t, 0.2)
		if randf() < 0.5:
			say(g, e, pick(PUSH))
	h.kb = to.normalized() * 260.0
	_snd(g, "body", h.pos, -4.0)
	g.juice.dust(h.pos, 3, -to.normalized())
	g.shake = maxf(g.shake, 0.12)


# ---------- вид ----------

# что человек делает сейчас: движение, кадр, ноги, скалка. Это же уходит другу по сети (net_life.gd)
static func look(g, e) -> Dictionary:
	var row: Dictionary = e.job.get("row", {})
	var q := {"style": e.style, "face": e.face, "anim": "breathe", "frame": int(e.t * 5.0 + e.cyc * 7.0) % 16, "step": Vector2.ZERO, "legs": "stride", "gait": int(e.gait), "up": 0.0, "pin": false, "pin_a": -1.15, "flash": e.flash > 0.0}
	if row.is_empty():                # торговец бежит или держит, чужак роется в узелке
		q["up"] = sin(minf(1.0, e.jump / 0.45) * PI) * 12.0
		q["pin_a"] = 0.0
		if e.moving:
			q["legs"] = "dash" if e.state in ["chase", "grab", "flee"] else "stride"
			q["anim"] = q["legs"]
			q["frame"] = int(e.gait)
			q["step"] = e.step_dir
		elif e.state == "grab" or e.job.get("step", "") == "sneak":
			q["anim"] = "steal"
			q["frame"] = int(e.t * 7.0) % 4
		elif e.state == "shout":
			q["anim"] = "point"
			q["frame"] = int(e.t * 4.0) % 2
		return q
	q["up"] = sin(row["hop"] / 0.3 * PI) * 12.0 if row["hop"] > 0.0 else sin(minf(1.0, e.jump / 0.45) * PI) * 12.0
	q["pin"] = row["pin"]
	q["legs"] = "dash" if row["act"] == "fight" else "stride"
	var hit: String = "smooth_slash" if row["pin"] else "smooth_stab"
	if row["wind"] > 0.0:
		q["anim"] = hit
		var all := 0.5 if row["pin"] else 0.34
		q["frame"] = roundi(6.0 * smoothstep(0.0, all, all - row["wind"]))
		q["pin_a"] = lerpf(-1.15, -2.3, 1.0 - row["wind"] / 0.5)
	elif row["hit"] > 0.0:
		q["anim"] = hit
		q["frame"] = roundi(lerpf(8.0, 22.0, 1.0 - row["hit"] / 0.3))
		q["pin_a"] = lerpf(-1.6, 0.75, minf(1.0, (1.0 - row["hit"] / 0.3) * 2.2))
	elif e.moving:
		q["anim"] = q["legs"]
		q["frame"] = int(e.gait)
		q["step"] = e.step_dir
	elif row.get("grip", 0.0) > 0.0:
		q["anim"] = "steal"
		q["frame"] = int(e.t * 7.0) % 4
	elif row["act"] in ["ask", "warn"]:
		q["anim"] = "point" if fmod(e.t, 2.4) < 1.1 else "beckon"      # то тычет пальцем, то тянет ладонь: «отдай»
		q["frame"] = int(e.t * 4.0) % 2
	return q


static func draw(g, e) -> void:
	if not e.job.has("row") or e.dead or e.stun > 0.0 or e.stagger_t > 0.0 or e.jump > 0.0:
		var keep = e.job.get("draw", null)
		e.job.erase("draw")
		g._draw_enemy(e)
		if keep != null:
			e.job["draw"] = keep
		return
	body(g, g.world, look(g, e), e.pos)


static func body(g, c: CanvasItem, q: Dictionary, pos: Vector2) -> void:
	g.Pix.shadow(c, pos + Vector2(0, -3), 22.0, 0.5)
	var back: bool = String(g.Pix.Thief.facing(Vector2.from_angle(q["face"]))[0]) in ["ne", "up"]
	var at: Vector2 = pos + Vector2(0, -q["up"])
	if q["pin"] and back:
		_pin(g, c, q, at)
	g._spr_rig(q["style"], q["face"], q["anim"], q["frame"], at, Color(1.7, 1.7, 1.7) if q["flash"] else Color.WHITE, q["step"], q["legs"], q["gait"])
	if q["pin"] and not back:
		_pin(g, c, q, at)


# скалка в руке хозяина: толстая середина, тонкие ручки
static func _pin(g, c: CanvasItem, q: Dictionary, at: Vector2) -> void:
	var pose: String = q["anim"] if q["step"].is_zero_approx() else "upper_" + q["anim"]
	var hand: Vector2 = g._hand(q["style"], pose, q["frame"], q["face"], at)
	var side := 1.0 if cos(q["face"]) >= -0.01 else -1.0
	var a: float = q["pin_a"]
	var v := Vector2(cos(a) * side, sin(a))
	var n := v.orthogonal()
	for k in range(-3, 24):
		var w := 1 if k < 4 or k > 19 else 3
		var tone: Color = Color("8a5a34") if w == 1 else Color("c98a4e")
		for m in range(-w - 1, w + 2):
			var edge: bool = absi(m) == w + 1
			if edge and (k == -3 or k == 23):
				continue
			var col: Color = Color("3a2226") if edge or k in [-3, 23] or k in [4, 19] and absi(m) > 1 else (tone.lightened(0.22) if m == -w + (0 if w == 1 else 1) else (tone.darkened(0.2) if m == w else tone))
			g.Meals.dot(c, hand + v * k * 1.5 + n * m * 1.5, col)
