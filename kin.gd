extends RefCounted
# Пятеро, без кого вору не прожить: кузнец, строитель, воровка, садовник и звездочёт. У каждого дело в три шага и подарок навсегда.
# Шаг берут и сдают только разговором. Что делать дальше, говорят строка под часами (goals.gd), лицо на карте (way.gd) и знак над головой.
# st: id -> {met, step, n}. step 0..3 — сколько шагов сдано, n — счёт текущего шага.
const TS := 48.0
const Talk := preload("res://talk.gd")
const Strangers := preload("res://strangers.gd")
const Fest := preload("res://fest.gd")
const Portrait := preload("res://portrait.gd")
const Way := preload("res://way.gd")
const PAY := [30, 50, 80]
const HAIL := 230.0
const ORDER := ["lola", "temirchi", "usta", "umid", "ali"]      # Лола стоит у самого логова, с ней первой и знакомятся

# at — где стоит (клетка места). do — строка цели, ask — его слова, thanks — когда сдал. n — сколько раз, count — что считаем
const LIST := {
	"temirchi": {"name": "Равшан-уста", "job": "Кузнец", "style": "smith", "cell": "craft", "at": Vector2(45.4, 22.6), "to": "кузнецу Равшану",
		"hail": "Эй! С таким клинком далеко не уйдёшь.",
		"hello": "Клинок у тебя тупой, рука лёгкая. Помоги мне с железом, а я помогу тебе с клинком.",
		"steps": [
			{"do": "Принеси кузнецу железо", "give": "iron", "n": 3, "ask": "Принеси три слитка железа. Выплавь в своём горне из руды, она под старым кладбищем, или купи у Салима на Базаре.", "thanks": "Хорошее железо, звонкое."},
			{"do": "Закали оружие у кузнеца", "n": 1, "ask": "Теперь закалим твоё оружие. Выбери его здесь же, у меня, и заплати за уголь.", "thanks": "Слышишь, как поёт? Это уже не железка, а друг."},
			{"do": "Вставь руну в оружие", "n": 1, "ask": "В закалённом клинке есть место под руну. Камни с рунами стоят в подземелье. Возьми одну и вставь: Tab, потом R.", "thanks": "Моя работа и твоя смелость. Красиво вышло."}],
		"gift": "Для тебя закалка у Равшана теперь на четверть дешевле и берёт на один кусок железа меньше."},
	"usta": {"name": "Уста Рахим", "job": "Строитель", "style": "smith", "cell": "bazaar", "at": Vector2(30.0, 33.0), "to": "строителю Рахиму",
		"hail": "Парень! Землю под лавку не ищешь?",
		"hello": "Вор без своей лавки носит краденое по кругу. Купи землю, и я поставлю на ней что угодно.",
		"steps": [
			{"do": "Купи землю под лавку", "n": 1, "ask": "Купи участок. Лавка на нём уже стоит, и я буду ждать у ворот.", "thanks": "С новосельем! Земля хорошая, сухая."},
			{"do": "Построй что-нибудь на участке", "n": 1, "ask": "Закажи у меня на участке любую постройку. Дешевле всего огород: заплати, принеси материал и подожди пару минут.", "thanks": "Стоит ровно. Можешь пинать, не упадёт. Только не сильно."},
			{"do": "Продай товар в своей лавке", "count": "sold", "n": 8, "ask": "Теперь пусть земля кормит. Разложи добычу на прилавке и продай восемь вещей.", "thanks": "Восемь покупателей, и ни один не ругался. Ты настоящий купец."}],
		"gift": "Люди Рахима строят для тебя вдвое быстрее."},
	"lola": {"name": "Лола Кошка", "job": "Воровка", "style": "citizen_w", "cell": "home", "at": Vector2(47.0, 24.0), "to": "Лоле Кошке",
		"hail": "Тсс. Ты топаешь, как осёл на мосту.",
		"hello": "Я тебя за квартал услышала. Хочешь, научу ходить так, чтобы не слышали?",
		"steps": [
			{"do": "Обчисти прохожих со спины", "count": "pocket", "n": 3, "ask": "Начнём с карманов. Подойди со спины, крадучись, и обчисти троих. Попадёшься, счёт не пропадёт.", "thanks": "Три кошелька, и никто не обернулся. Уже не осёл."},
			{"do": "Вскрой замок", "count": "lock", "n": 2, "ask": "Теперь замки. Вскрой отмычкой два сундука, хоть на улице, хоть в чужом доме.", "thanks": "Пальцы у тебя умнее головы. Это похвала."},
			{"do": "Пройди по канату между крышами", "count": "rope", "n": 1, "ask": "И последнее. Поднимись по лестнице на крышу и перейди улицу по канату, на ту сторону.", "thanks": "Видела. Почти как я, только я ещё и красиво."}],
		"gift": "Лола научила ступать мягко: шаги, прыжки и удары слышно слабее."},
	"umid": {"name": "Садовник Умид", "job": "Садовник", "style": "citizen2", "cell": "village", "at": Vector2(30, 20), "to": "садовнику Умиду",
		"hail": "Помоги, а? Урожаем поделюсь.",
		"hello": "Земля любит терпеливых. Помоги мне с забором, а я научу тебя кормиться со своей грядки.",
		"steps": [
			{"do": "Принеси садовнику дерево", "give": "wood", "n": 6, "ask": "Козы опять съели рассаду, нужен забор. Наруби шесть тополей у реки, тут рядом.", "thanks": "Вот это забор! Козы уже обиделись."},
			{"do": "Собери урожай со своей грядки", "count": "crop", "n": 3, "ask": "Посади, поливай каждый день и собери три урожая. Грядки ставит Уста Рахим на твоей земле, постройка зовётся «Огород».", "thanks": "Сам вырастил, сам собрал. Вкус совсем другой, правда?"},
			{"do": "Приготовь еду дома", "count": "cook", "n": 2, "ask": "Сырое жуют только козы. Приготовь дома два блюда, у казана или у тандыра.", "thanks": "Пахнет на весь кишлак. Соседи завидуют."}],
		"gift": "Умид научил: каждая грядка теперь даёт два урожая вместо одного."},
	"ali": {"name": "Звездочёт Али", "job": "Звездочёт", "style": "elder", "cell": "observatory", "at": Vector2(38, 30), "to": "звездочёту Али",
		"hail": "Молодой человек! Вы не боитесь темноты?",
		"hello": "Звёзды я сосчитал. А под городом, говорят, целый мир, и никто не принёс оттуда ни строчки. Принесёшь?",
		"steps": [
			{"do": "Спустись на второй ярус подземелья", "n": 1, "ask": "Колодец стоит на старом кладбище. Спустись до второго яруса и расскажи, что там.", "thanks": "Красный свет и вода вниз? Подожди, я записываю."},
			{"do": "Пройди один старый лаз", "n": 1, "ask": "По городу спрятаны старые лазы с ловушками. Пройди любой до конца, они отмечены на карте.", "thanks": "Значит, механизмы ещё ходят! Мастера были великие."},
			{"do": "Победи дэва на третьем ярусе", "n": 1, "ask": "Остался хозяин подземелья, дэв. Он на третьем ярусе. Осторожно, книга мне нужна, но ты нужнее.", "thanks": "Ты вернулся! Садись, рассказывай всё с самого начала."}],
		"gift": "Али дал амулет: на каждом новом ярусе подземелья к тебе возвращаются два сердца."},
}

static var st := {}
static var hailed := {}           # кого уже окликнул сегодня
static var _pics := {}


static func data() -> Dictionary:
	return st


static func restore(d) -> void:
	st = {}
	hailed = {}
	if not d is Dictionary:
		return
	for id in LIST:
		var q = d.get(id)
		if q is Dictionary:
			st[id] = {"met": bool(q.get("met", false)), "step": clampi(_int(q.get("step")), 0, 3), "n": clampi(_int(q.get("n")), 0, 99)}


static func _int(v) -> int:
	return int(v) if v is float or v is int else 0


static func of(id: String) -> Dictionary:
	return st.get(id, {"met": false, "step": 0, "n": 0})


static func perk(id: String) -> bool:
	return of(id)["step"] >= 3


static func step_of(id: String) -> Dictionary:
	return LIST[id]["steps"][of(id)["step"]] if of(id)["step"] < 3 else {}


# ---------- счёт ----------

# вор что-то сделал: считается тому, кто об этом просил
static func count(g, what: String, n := 1) -> void:
	if g.net.swapped or g.foreign or g.lvl != null and g.lvl.key == "school":
		return
	for id in st:
		var s := step_of(id)
		if s.get("count", "") != what or not st[id]["met"] or st[id]["n"] >= s["n"]:
			continue
		st[id]["n"] = mini(int(s["n"]), int(st[id]["n"]) + n)
		if st[id]["n"] >= s["n"]:
			g._sfx("good", null, -3.0)
			g._say("Готово! Вернись к %s." % LIST[id]["to"], 4.0)


# сколько из нужного уже есть
static func got(g, id: String) -> int:
	var s := step_of(id)
	if s.is_empty():
		return 0
	if s.has("give"):
		return mini(int(s["n"]), g.Masters._steel(g) if s["give"] == "iron" else g.Yard.have(g, s["give"]))
	if s.has("count"):
		return of(id)["n"]
	var yes := false
	match id + str(of(id)["step"]):
		"temirchi1": yes = g.smithy.temper.values().any(func(n): return int(n) > 0)
		"temirchi2": yes = g.runes.arms.values().any(func(a): return not a.is_empty())
		"usta0": yes = not g.Yard.own(g).is_empty()
		"usta1": yes = g.Yard.own(g).any(func(l): return int(l.get("lvl", 0)) >= 2 or not l.get("adds", []).is_empty())
		"ali0": yes = g.Talents.deepest >= 2
		"ali1": yes = not g.Vaults.got.is_empty()
		"ali2": yes = g.Goals.dev
	return 1 if yes else 0


static func ready(g, id: String) -> bool:
	var s := step_of(id)
	return not s.is_empty() and of(id)["met"] and got(g, id) >= int(s["n"])


# ---------- цели ----------

# одна цель на каждого, кому вор ещё нужен. Сперва начатое, потом знакомства: за раз город не заваливает
static func goals(g) -> Array:
	var ids: Array = LIST.keys().filter(func(id): return of(id)["step"] < 3)
	ids.sort_custom(func(a, b): return _rank(g, a) * 10 + ORDER.find(a) < _rank(g, b) * 10 + ORDER.find(b))
	return ids.map(func(id): return {"id": "kin:" + id, "text": line(g, id), "pay": PAY[of(id)["step"]]})


static func _rank(g, id: String) -> int:
	return -1 if ready(g, id) else int(of(id)["step"]) * 2 + (0 if of(id)["met"] else 1)


static func line(g, id: String) -> String:
	var d: Dictionary = LIST[id]
	if not of(id)["met"]:
		return "Познакомься: %s (%s)" % [_low(d), g.DTEXT[d["cell"]]["name"]]
	if ready(g, id):
		return "Вернись к %s" % d["to"]
	var s := step_of(id)
	return s["do"] + (" %d/%d" % [got(g, id), s["n"]] if int(s["n"]) > 1 else "")


static func _low(d: Dictionary) -> String:
	return String(d["job"]).to_lower() + " " + String(d["name"]).trim_suffix("-уста").trim_prefix("Уста ").trim_prefix(d["job"] + " ")


# сам человек: где стоит на улице
static func home(g, id: String) -> Vector2:
	for e in (g.town.people_all if g.town != null else []):
		if who(e) == id and not e.dead and not e.gone:
			return e.pos
	return (Way.off(LIST[id]["cell"]) + LIST[id]["at"]) * TS


# куда вести по цели. Вор сам решает, где воровать: тогда стрелки нет
static func spot(g, id: String) -> Vector2:
	if not of(id)["met"] or ready(g, id):
		return home(g, id)
	var well: Vector2 = Way._exact(g, Way.sights()[0])
	match id + str(of(id)["step"]):
		"temirchi0", "temirchi2", "ali0", "ali2": return well
		"temirchi1": return home(g, id)
		"usta0": return _door(g, false)
		"usta1", "usta2", "umid1": return _door(g, true)
		"umid0": return (Way.off("village") + g.Yard.Estate.FROM["wood"][2]) * TS
		"umid2": return (Way.off("home") + Vector2(40.0, 14.6)) * TS
		"lola2": return _rope(g)
		"ali1":
			for s in Way.sights():
				if g.Vaults.SETS.has(s["key"]) and s["cell"] in g.places_seen:
					return Way._exact(g, s)
			return Way._exact(g, Way.sights()[1])
	return g.hero.pos


static func _near(g, list: Array) -> Vector2:
	var best := INF
	var to: Vector2 = g.hero.pos
	for p: Vector2 in list:
		if p.distance_to(g.hero.pos) < best:
			best = p.distance_to(g.hero.pos)
			to = p
	return to


# дверь своей земли, а пока её нет, ближайшая продажная
static func _door(g, mine: bool) -> Vector2:
	var own: Array = g.Yard.own(g).map(func(l): return l["id"]) if mine else []
	var list: Array = g.houses.doors.filter(func(d): return d["id"] in own) if not own.is_empty() else g.houses.doors.filter(func(d): return d["kind"] == "mine" and g.Yard.lot_of(d["id"]).is_empty())
	return _near(g, list.map(func(d): return d["at"]))


static func _rope(g) -> Vector2:
	return _near(g, g.Ropes.by.values().filter(func(r): return not r.get("perch", false) and not r["cut"]).map(func(r): return g.Ropes.foot(r, 0)))


# ---------- люди на улице ----------

# кузнец стоит у себя (masters.gd), садовник и звездочёт живут своим днём (dwellers.gd), этих двоих ставим сами
static func fill(g, cell: String) -> void:
	for id in ["usta", "lola"]:
		var d: Dictionary = LIST[id]
		if d["cell"] != cell:
			continue
		var at: Vector2 = Fest._free(g, d["at"].x, d["at"].y, 30.0)
		var e = Strangers._man(g, d["style"], 0, 0, g.Masters._live, {"kin": id})
		e.pos = ((at if at.x >= 0.0 else d["at"]) + g.build_off) * TS
		e.job["home"] = e.pos
		e.nm = d["name"]
		e.robbed = true


static func who(e) -> String:
	if e.job.has("kin"):
		return e.job["kin"]
	if e.job.get("master", "") == "temirchi":
		return "temirchi"
	return e.job["dweller"] if e.job.get("dweller", "") in ["umid", "ali"] else ""


static func near(g) -> Dictionary:
	if Talk.on != null or g.hero.bag == null:
		return {}
	for e in g.enemies:
		if e.job.has("kin") and not e.dead and e.stun <= 0.0 and not e.state in ["flee", "home"] and e.pos.distance_to(g.hero.pos) < 78.0:
			if g.Dwellers._hunted(g):
				return {}
			return {"type": "use", "label": "Поговорить: " + e.nm, "obj": {"use": func(gm, _q): _chat(gm, e), "m": e, "pos": e.pos}}
	return {}


static func _chat(g, e) -> void:
	var id: String = who(e)
	var d: Dictionary = LIST[id]
	Talk.open(g, e, e.nm, d["style"], _small(g, id), _menu(g, id))


static func _small(g, id: String) -> String:
	if g.foreign:
		return "Ты в гостях, вот и гуляй. О делах поговорим в твоём городе."
	if not of(id)["met"]:
		return d_hello(id)
	if of(id)["step"] >= 3:
		return {"usta": "Строить будем на участке, я там у ворот. А здесь я пью чай.", "lola": "Ходишь тихо. Почти не слышу. Почти."}[id]
	return "Ну что, получилось?" if ready(g, id) else String(step_of(id)["ask"])


static func d_hello(id: String) -> String:
	return LIST[id]["hello"]


static func _menu(g, id: String) -> Array:
	var out := opts(g, id, func(): return _menu(g, id))
	out.append({"t": "Уйти"})
	return out


# что добавить к разговору. back возвращает ответы того, с кем говорим: у кузнеца и жителей они свои
static func opts(g, id: String, back: Callable) -> Array:
	if g.foreign or not LIST.has(id) or of(id)["step"] >= 3:
		return []
	if not of(id)["met"]:
		return [{"t": "Чем помочь?", "act": func(): return _meet(g, id, back)}]
	var s := step_of(id)
	if ready(g, id):
		return [{"t": "Отдать: %s %d" % [{"iron": "железо", "wood": "дерево"}[s["give"]], int(s["n"])] if s.has("give") else "Готово, я всё сделал", "sub": "+%d монет" % PAY[of(id)["step"]], "act": func(): return _finish(g, id, back)}]
	return [{"t": "Напомни, что сделать", "sub": "%d/%d" % [got(g, id), int(s["n"])], "act": func(): return {"line": s["ask"], "opts": back.call()}}]


static func _meet(g, id: String, back: Callable) -> Dictionary:
	st[id] = {"met": true, "step": 0, "n": 0}
	g.Goals.follow("kin:" + id)
	g._save()
	return {"line": step_of(id)["ask"], "opts": back.call()}


static func _finish(g, id: String, back: Callable) -> Dictionary:
	var s := step_of(id)
	if not ready(g, id):
		return {"line": s["ask"], "opts": back.call()}
	if s.get("give", "") == "iron":
		g.Masters._spend_iron(g, int(s["n"]))
	elif s.has("give"):
		g.Yard.spend(g, {s["give"]: int(s["n"])})
	var pay: int = PAY[st[id]["step"]]
	st[id]["step"] += 1
	st[id]["n"] = 0
	g.hero.coins += pay
	g._fx_coins(g.hero.pos)
	g._sfx("good", null, 0.0)
	g._float("+%d" % pay, g.hero.pos + Vector2(0, -90), Color("f4d03f"))
	var words: String = s["thanks"]
	if st[id]["step"] >= 3:
		words += "\n" + LIST[id]["gift"]
		g._say(LIST[id]["gift"], 7.0)
	else:
		words += "\n" + step_of(id)["ask"]
		g.Goals.follow("kin:" + id)
	g._save()
	return {"line": words, "opts": back.call(), "mood": "glad"}


# проходишь мимо незнакомого: он окликает сам, раз в день
static func tick(g) -> void:
	if g.net.swapped or g.foreign or g.town == null or g.houses.on or Talk.on != null or g.wanted:
		return
	for e in g.enemies:
		var id := who(e)
		if id == "" or of(id)["met"] or hailed.get(id, 0) == g.day_n or e.dead or e.stun > 0.0 or e.state != "cell" or e.pos.distance_to(g.hero.pos) > HAIL:
			continue
		if g.Dwellers._hunted(g):
			return
		hailed[id] = g.day_n
		g._float(LIST[id]["hail"], e.pos + Vector2(-110, -118), Color("ffe8b8"))
		g._sfx("ui_ok", e.pos, -6.0)


# ---------- вид ----------

# знак над головой: золотой — подойди, зелёный — есть что сдать
static func draw_over(g, c: CanvasItem) -> void:
	if g.town == null or g.houses.on or g.foreign:
		return
	for e in g.enemies:
		var id := who(e)
		if id == "" or e.dead or e.gone or e.stun > 0.0 or of(id)["step"] >= 3 or not g._in_view(e.pos, 60.0):
			continue
		var full := ready(g, id)
		if of(id)["met"] and not full:
			continue
		var o: Vector2 = e.pos + Vector2(0, -112 + roundf(3.0 * sin(g.time * 3.0)))
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -15), o + Vector2(12, 0), o + Vector2(0, 15), o + Vector2(-12, 0)]), Color("2b1a14"))
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -12), o + Vector2(9, 0), o + Vector2(0, 12), o + Vector2(-9, 0)]), Color("5fc48a") if full else Color("f0c04a"))
		c.draw_rect(Rect2(o + Vector2(-1.5, -7), Vector2(3, 8)), Color("2b1a14"))
		c.draw_rect(Rect2(o + Vector2(-1.5, 3), Vector2(3, 3)), Color("2b1a14"))


# лица на карте: {key, cell, name, what, at}
static func sights(g) -> Array:
	if g.foreign or g.town == null:
		return []
	return LIST.keys().map(func(id): return {"key": "kin:" + id, "cell": LIST[id]["cell"], "name": LIST[id]["name"], "what": what(g, id), "at": home(g, id), "lit": of(id)["step"] < 3 and (not of(id)["met"] or ready(g, id))})


static func what(g, id: String) -> String:
	if of(id)["step"] >= 3:
		return "%s, твой друг" % LIST[id]["job"]
	if not of(id)["met"]:
		return "%s, есть дело к тебе" % LIST[id]["job"]
	return "Ждёт тебя, всё готово" if ready(g, id) else line(g, id)


# портрет в кружке
static func icon(c: CanvasItem, s: Dictionary, o: Vector2, lit: bool) -> void:
	var r := 17.0 if lit else 14.5
	c.draw_circle(o, r, Color("3b3028"))
	c.draw_circle(o, r - 1.5, Color("5fae7c") if s["what"].begins_with("Ждёт") else (Color("e6b84e") if s.get("lit", false) else Color("c9a878")))
	var t := _round(s["key"].substr(4))
	c.draw_texture_rect(t, Rect2(o - Vector2.ONE * (r - 3.5), Vector2.ONE * (r - 3.5) * 2.0), false)


static func _round(id: String) -> ImageTexture:
	if not _pics.has(id):
		var im: Image = Portrait.make(Portrait.face_of(LIST[id]["name"], LIST[id]["style"])).get_region(Rect2i(33, 22, 84, 84))
		im.convert(Image.FORMAT_RGBA8)
		for y in 84:
			for x in 84:
				if Vector2(x - 41.5, y - 41.5).length() > 41.5:
					im.set_pixel(x, y, Color(0, 0, 0, 0))
		im.resize(28, 28, Image.INTERPOLATE_LANCZOS)
		_pics[id] = ImageTexture.create_from_image(im)
	return _pics[id]
