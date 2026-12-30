extends RefCounted
# Жители с именами: по одному в четырнадцати местах города. У каждого распорядок (утром у дома, днём за делом,
# вечером отдыхает, ночью дома), память о воре, слухи, поручения и рассказ о Самарканде.
# Память: t — доверие от -5 до 5, met — день последней встречи, sore — до какого дня сердит, jobs — выполненные поручения.
# Факты о городе сверены (даты по Википедии, MIT и Silk Road Seattle); что легенда, то и названо легендой.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Strangers := preload("res://strangers.gd")
const Places := preload("res://places.gd")
const Fest := preload("res://fest.gd")
const Talk := preload("res://talk.gd")
const Weak := preload("res://weak.gd")

const PAY := 18              # плата за поручение, и по 4 сверху за каждое прошлое
const PAY_TOP := 42
const LIE := 10              # пустить слух о себе
const FRIEND := 3            # с такого доверия прячут от погони и рассказывают больше
const REST := 2              # через сколько дней новое поручение
const NEWS := 3              # сколько дней город помнит новость

# home, work, rest — клетки своего места; ищется ближайший свободный пол
const LIST := {
	"tursun": {"name": "Пекарь Турсун", "style": "cook", "cell": "bazaar", "home": Vector2(24.5, 25), "work": Vector2(36.5, 24.6), "rest": Vector2(44, 34), "to": "пекарю Турсуну",
		"day": "Лепёшки из тандыра, руки в муке, жизнь идёт.", "eve": "Всё продал. Теперь и посидеть можно.",
		"tale": ["Легенда о нашей лепёшке такая: эмир Бухары велел самаркандскому пекарю испечь её у себя. Взяли ту же муку, ту же воду, а вкус не тот. «Воздуха самаркандского не хватает», сказал пекарь."]},
	"yusuf": {"name": "Мударрис Юсуф", "style": "elder", "cell": "registan", "home": Vector2(23, 26), "work": Vector2(24.5, 33), "rest": Vector2(40, 27), "to": "мударрису Юсуфу",
		"day": "Ученики зубрят, я слушаю. Кто-то должен слушать.", "eve": "Вечером площадь остывает, и думается легче.",
		"tale": ["Медресе Улугбека на Регистане построили за три года, с 1417 по 1420-й. Самое старое на площади.", "Регистан значит «песчаное место». Когда-то здесь был просто песок."]},
	"rahim": {"name": "Бобо Рахим", "style": "elder", "cell": "mahalla", "home": Vector2(10, 24), "work": Vector2(27, 24.5), "rest": Vector2(46, 11), "to": "бобо Рахиму",
		"day": "Сижу, смотрю, кто куда идёт. Махалля всё видит.", "eve": "Чай, лепёшка и разговор. Что ещё надо?",
		"tale": ["Улугбек был правителем, а помнят его как звездочёта. Так и выходит: дворцы стареют, а знание нет."]},
	"hamid": {"name": "Бумажник Хамид", "style": "smith", "cell": "craft", "home": Vector2(16, 22), "work": Vector2(33, 22), "rest": Vector2(50, 22.5), "to": "бумажнику Хамиду",
		"day": "Бью тутовую кору с рассвета. Плечо гудит, а бумага гладкая.", "eve": "Листы сохнут. Теперь их черёд работать.",
		"tale": ["Нашу бумагу делают из коры молодых веток тута: варят, отбивают, сушат и лощат. Лист выходит гладкий и живёт веками.", "Говорят, бумагу нам показали китайские пленники после битвы при Таласе, в 751 году. Красиво, но это, похоже, легенда: письма на бумаге тут находили и старше."]},
	"sardor": {"name": "Караванщик Сардор", "style": "merchant", "cell": "caravan", "home": Vector2(20, 26), "work": Vector2(32, 26), "rest": Vector2(42, 28), "to": "караванщику Сардору",
		"day": "Верблюды сыты, счета пусты. Обычный день.", "eve": "Завтра снова в дорогу. А может, и послезавтра.",
		"tale": ["Когда Александр Македонский пришёл сюда, город звали Мараканда. С тех пор имя сменилось, а караваны всё те же."]},
	"ali": {"name": "Звездочёт Али", "style": "elder", "cell": "observatory", "home": Vector2(26, 34), "work": Vector2(38, 30), "rest": Vector2(24, 23), "to": "звездочёту Али",
		"day": "Днём звёзд не видно, зато видно ошибки в моих таблицах.", "eve": "Скоро взойдут. Не шуми, они этого не любят.",
		"tale": ["Дуга секстанта в обсерватории Улугбека сорок метров в радиусе, и нижний её конец уходит в скалу.", "Улугбек высчитал год почти без ошибки: промах меньше минуты. А звёзд в его книге около тысячи."]},
	"umid": {"name": "Садовник Умид", "style": "citizen2", "cell": "village", "home": Vector2(18, 19), "work": Vector2(30, 20), "rest": Vector2(44, 19), "to": "садовнику Умиду",
		"day": "Земля спины не жалеет, но и в долгу не остаётся.", "eve": "Полил, прополол, сел. Хорошо.",
		"tale": ["Реку нашу зовут Зарафшан. Старики переводят так: «та, что несёт золото». Золото в ней ищут, а находят воду. Она и дороже."]},
	"ismat": {"name": "Смотритель Исмат", "style": "citizen", "cell": "gur", "home": Vector2(20, 36), "work": Vector2(32, 38), "rest": Vector2(42, 36), "to": "смотрителю Исмату",
		"day": "Тише здесь. Кто пришёл шуметь, пусть идёт на базар.", "eve": "Закрою ворота и посижу с ними. Они не спорят.",
		"tale": ["Гур-Эмир Тимур строил не себе, а любимому внуку Мухаммаду Султану: тот умер в 1403 году. Потом и сам лёг рядом.", "На могиле Тимура лежит цельный камень тёмно-зелёного нефрита. Положил его Улугбек."]},
	"hadicha": {"name": "Хадича-хола", "style": "trader_w", "cell": "shahizinda", "home": Vector2(28, 39), "work": Vector2(33, 24), "rest": Vector2(36, 39), "to": "Хадиче-холе",
		"day": "Поднялась, помолчала, спустилась. На душе светло.", "eve": "Пора домой, а уходить не хочется.",
		"tale": ["Шахи-Зинда значит «живой царь». Легенда говорит, что Кусам ибн Аббас не умер от раны, а ушёл в колодец и живёт там до сих пор."]},
	"gulnora": {"name": "Соседка Гульнора", "style": "citizen_w", "cell": "home", "home": Vector2(31, 17), "work": Vector2(24, 22), "rest": Vector2(40, 22), "to": "соседке Гульноре",
		"day": "Бельё, дети, плов. А ты всё гуляешь?", "eve": "Уложила младших. Тишина, слышишь?",
		"tale": ["У нас говорят: близкий сосед лучше дальнего родственника. Запомни, пригодится."]},
	"farruh": {"name": "Писец Фаррух", "style": "citizen", "cell": "rich", "home": Vector2(18, 22), "work": Vector2(30, 22.5), "rest": Vector2(48, 22), "to": "писцу Фарруху",
		"day": "Бек диктует, я пишу. Половину потом вычёркиваю.", "eve": "Чернила высохли, и я тоже.",
		"tale": ["На портале Шердора тигры гонятся за оленями, а на спинах у них солнца с лицами. Строили его с 1619 по 1636 год."]},
	"doniyor": {"name": "Каменщик Дониёр", "style": "smith", "cell": "bibi", "home": Vector2(20, 34), "work": Vector2(32, 34), "rest": Vector2(44, 34), "to": "каменщику Дониёру",
		"day": "Кирпич к кирпичу. Поспешишь, и всё ляжет на голову.", "eve": "Стена стоит, я сижу. Всё правильно.",
		"tale": ["Биби-Ханым строили всего пять лет, с 1399 по 1404 год. Камень возили на слонах, их было девяносто пять.", "Легенда говорит, что зодчий влюбился в Биби-Ханым и за последнюю арку попросил поцелуй. А правда проще: строили слишком быстро, вот стены и пошли трещинами."]},
}
const THINGS := ["платок", "мешочек шафрана", "письмо", "медный кумган", "горшочек мёда", "чётки"]
const LOST := ["перстень", "кошель с ключами", "детская дудочка", "серебряная серьга", "нож для дынь"]
const TAKEN := ["мой чайник", "весы", "мой пояс", "связку сушёного урюка"]
const WANTS := ["atlas", "spice", "melon", "grapes", "kumgan", "non"]

static var mem := {}
static var news := []        # [[день, слова]]
static var task = null       # {k, from, to, item, has, cell, at}
static var lie_day := 0      # день, когда город верит, что вор ушёл
static var hid_day := {}     # у кого уже прятался сегодня


static func data() -> Dictionary:
	var t = task
	if t != null and t.has("at"):
		t = t.duplicate()
		t["at"] = [task["at"].x, task["at"].y]
	return {"mem": mem, "news": news, "task": t, "lie": lie_day, "hid": hid_day}


static func restore(d) -> void:
	mem = {}
	news = []
	task = null
	lie_day = 0
	hid_day = {}
	Talk.close()
	if not d is Dictionary:
		return
	if d.get("mem") is Dictionary:
		for id in d["mem"]:
			if LIST.has(id) and d["mem"][id] is Dictionary:
				mem[id] = {}
				for k in ["t", "met", "sore", "jobs", "told", "last"]:
					mem[id][k] = int(d["mem"][id].get(k, 0))
	for n in d.get("news", []):
		if n is Array and n.size() == 2:
			news.append([int(n[0]), String(n[1])])
	lie_day = int(d.get("lie", 0))
	if d.get("hid") is Dictionary:
		for id in d["hid"]:
			if LIST.has(id):
				hid_day[id] = int(d["hid"][id])
	var t = d.get("task")
	if t is Dictionary and LIST.has(String(t.get("from", ""))) and String(t.get("k", "")) in ["carry", "find", "guard", "want"] and (t["k"] != "carry" or LIST.has(String(t.get("to", "")))):
		task = t.duplicate()
		if t.has("at") and t["at"] is Array and t["at"].size() == 2:
			task["at"] = Vector2(t["at"][0], t["at"][1])
		else:
			task.erase("at")


static func of(id: String) -> Dictionary:
	if not mem.has(id):
		mem[id] = {"t": 0, "met": 0, "sore": 0, "jobs": 0, "told": 0, "last": -9}
	return mem[id]


static func trust(id: String, by: int) -> void:
	of(id)["t"] = clampi(of(id)["t"] + by, -5, 5)


# новость для слухов: что случилось в городе
static func tell(g, words: String) -> void:
	for n in news:
		if n[1] == words:
			n[0] = g.day_n
			return
	news.append([g.day_n, words])
	if news.size() > 8:
		news.pop_front()


# ---------- распорядок ----------

static func fill(g, cell: String) -> void:
	for id in LIST:
		var d: Dictionary = LIST[id]
		if d["cell"] != cell:
			continue
		var spots := {}
		for k in ["home", "work", "rest"]:
			var at: Vector2 = Fest._free(g, d[k].x, d[k].y, 18.0)
			spots[k] = ((at if at.x >= 0.0 else d[k]) + g.build_off) * TS
		var part := when(g, id)
		if part == "" or g.enemies.any(func(o): return o.job.get("dweller", "") == id and not o.dead and not o.gone):
			continue          # спит дома или уже на улице
		var e = Strangers._man(g, d["style"], 0, 0, _live, {"dweller": id, "spots": spots})
		e.pos = spots[part]
		e.job["home"] = spots["home"]
		e.nm = d["name"]
		e.robbed = false
		e.job["on_rob"] = _robbed
	if task != null and task["k"] == "find" and task["cell"] == cell and not task["has"] and not g.props.any(func(p): return p["name"] == "lost" and p.get("sign", "") == _sign() and not p.get("gone", false)):
		_drop_lost(g)


# часть дня: home, work, rest или "" — спит дома
static func when(g, id := "") -> String:
	var h: float = g._clock_hours()
	if id in ["umid", "ali"] and (h < 6.0 or h >= 21.5):      # важные люди на месте и ночью: звездочёт за работой
		return "work" if id == "ali" else "home"
	if h < 6.0 or h >= 21.5:
		return ""
	return "home" if h < 8.5 else ("work" if h < 16.5 else "rest")


static func _live(g, e, dt: float) -> void:
	var part := when(g, e.job["dweller"])
	if part == "":
		if e.pos.distance_to(e.job["spots"]["home"]) < 40.0 or e.pos.distance_to(g.hero.pos) > 800.0 and not g._in_view(e.pos, 120.0):
			e.gone = true
			g.enemies.erase(e)
			return
		part = "home"
	if e.state in ["flee", "home"]:
		return
	e.alert = maxf(0.0, e.alert - dt * 0.3)
	e.state = "cell"
	var to: Vector2 = g.Stroll.sway(g, e, e.job["spots"][part])
	var away: float = e.pos.distance_to(to)
	if Talk.on != null and Talk.on["e"] == e:
		e.moving = false
		e.face = lerp_angle(e.face, (g.hero.pos - e.pos).angle(), minf(1.0, dt * 8.0))
	elif away > 26.0:
		if e.pos.distance_to(g.hero.pos) > 900.0 and not g._in_view(e.pos, 120.0) and not g._in_view(to, 120.0):      # переставляем, только пока никто не видит
			e.pos = to
			return
		if g._follow(e, to, 66.0, dt):
			e.moving = false
	else:
		e.moving = false
		var near: Vector2 = g.hero.pos - e.pos
		var want: float = near.angle() if near.length() < 130.0 else PI / 2.0 + 0.7 * sin(floorf(g.time * 0.23 + e.pos.x) * 2.4)
		e.face = lerp_angle(e.face, want, minf(1.0, dt * 4.0))


# с кем рядом можно заговорить
static func near(g) -> Dictionary:
	var h = g.hero
	if h.bag == null or Talk.on != null:
		return {}
	for e in g.enemies:
		if not e.job.has("dweller") or e.dead or e.stun > 0.0 or e.state in ["flee", "home"] or e.pos.distance_to(h.pos) > 78.0:
			continue
		if h.sneaking and not e.robbed and g._angle_diff(e.face, (h.pos - e.pos).angle()) > 1.9:
			continue          # подкрался со спины — рука тянется к кошельку
		var id: String = e.job["dweller"]
		if _hunted(g):
			if of(id)["t"] >= FRIEND and hid_day.get(id, 0) != g.day_n:
				return {"type": "use", "label": "Спрячь меня! (%s)" % e.nm, "obj": {"use": _hide, "m": e, "pos": e.pos}}
			continue
		return {"type": "use", "label": "Поговорить: " + e.nm, "obj": {"use": _chat, "m": e, "pos": e.pos}}
	return {}


static func _hunted(g) -> bool:
	return g.enemies.any(func(o): return not o.dead and not g._is_civ(o) and o.state == "chase" and not o.far)


# друг уводит погоню: «Туда побежал!»
static func _hide(g, p: Dictionary) -> void:
	var e = p["m"]
	hid_day[e.job["dweller"]] = g.day_n
	for o in g.enemies:
		if not o.dead and not g._is_civ(o) and o.state == "chase":
			o.state = "look"
			o.alert = 0.0
			o.wait = 2.0
			o.look_t = 0.0
			o.last_seen = o.pos
			o.face = (o.pos - g.hero.pos).angle()
	g.wanted = false
	g.wanted_t = 0.0
	g.hero.inv_t = maxf(g.hero.inv_t, 1.0)
	g._float("Туда побежал, держите!", e.pos + Vector2(-90, -110), Color("ffe8b8"))
	g._say("%s показал страже не в ту сторону." % e.nm, 4.0)


static func _robbed(g, e) -> void:
	var id: String = e.job["dweller"]
	e.robbed = true
	tell(g, "У человека средь бела дня кошелёк увели. %s до сих пор ищет." % LIST[id]["name"])
	trust(id, -1)


# поймал за руку: помнит долго
static func caught(g, e) -> void:
	if e.job.has("dweller"):
		var id: String = e.job["dweller"]
		of(id)["sore"] = g.day_n + 3
		trust(id, -3)
		tell(g, "%s поймал вора за руку. Приметы уже все знают." % LIST[id]["name"])


# ---------- разговор ----------

static func _chat(g, p: Dictionary) -> void:
	var e = p["m"]
	var id: String = e.job["dweller"]
	var m := of(id)
	if m["sore"] >= g.day_n:
		Talk.open(g, e, e.nm, e.style, "Я помню твою руку в моём кармане. Ступай, пока стражу не позвал.", [{"t": "Возместить убыток", "sub": "15", "act": func(): return _sorry(g, id)}, {"t": "Уйти"}], "angry")
		return
	var line := hello(g, id)
	if not g.foreign and id in ["umid", "ali"] and not g.Goals.Kin.of(id)["met"]:
		line = g.Goals.Kin.d_hello(id)
	m["met"] = g.day_n
	Talk.open(g, e, e.nm, e.style, line, _menu(g, id), mood(g, id))


static func mood(_g, id: String) -> String:
	var t: int = of(id)["t"]
	return "glad" if t >= 2 else ("angry" if t <= -2 else "calm")


static func _menu(g, id: String) -> Array:
	var out := []
	if not g.foreign and id in ["umid", "ali"]:
		out = g.Goals.Kin.opts(g, id, func(): return _menu(g, id))
		if id == "umid":
			out.append({"t": "Саженцы плодовых деревьев", "act": func(): return {"line": "Яблоня любит солнце, гранат терпение, а козы любят всё сразу. Что посадишь?", "opts": g.Orchard.goods(g, func(): return {"line": "Заходи ещё.", "opts": _menu(g, id)})}})
	if id == "umid" and g.Kishlak.active(g):
		out.insert(0, {"t": "Пустить воду", "act": func():
			g.Kishlak.start(g)
			return ""})
	if id == "sardor" and g.Karvon.active(g):
		out.append({"t": "Вести караван", "act": func():
			g.Karvon.start(g)
			return ""})
	if task != null and _ready(g, id):
		out.append({"t": {"carry": "Отдать: " + String(task["item"]), "want": "Отдать: " + String(task["item"])}.get(task["k"], "Вернуть: " + String(task["item"])), "act": func(): return _finish(g, id)})
	elif task != null and task["from"] == id:
		out.append({"t": "Про поручение", "act": func(): return _recall(g)})
		out.append({"t": "Отказаться от поручения", "act": func(): return _drop(g, id)})
	else:
		out.append({"t": "Есть поручение?", "act": func(): return _ask(g, id)})
	out.append({"t": "Что слышно в городе?", "act": func(): return rumour(g, id)})
	out.append({"t": "Расскажи о Самарканде", "act": func(): return tale(id)})
	out.append({"t": "Пустить слух, что вор ушёл из города", "sub": str(LIE), "act": func(): return _lie(g, id), "off": "Врать за незнакомца? Сперва выполни моё поручение, ответ 1." if of(id)["t"] < 1 else ""})
	out.append({"t": "Уйти"})
	return out


static func _name(g) -> String:
	return g.hero_name if g.hero_name.strip_edges() != "" else "друг"


# первые слова: что житель помнит и что видит перед собой
static func hello(g, id: String) -> String:
	var m := of(id)
	var d: Dictionary = LIST[id]
	var t: int = m["t"]
	if g.bounty.level() >= 3 and lie_day != g.day_n:
		return "%s, твоё лицо на каждом плакате. Ходи крышами и надень тюбетейку." % _name(g) if t >= FRIEND else "Где-то я тебя видел... На стене, кажется. Говори быстрее."
	if Fest.on(g):
		return {"navruz": "С Наврузом! Сумаляк уже пробовал?", "hayit": "Хайит муборак! Проходи, гостем будешь.", "harvest": "Урожай в этом году какой! Дыню возьми, не спорь."}[Fest.today(g)]
	if g.worn.get("body", "") == "" and g.dress.on == "emir":
		return "Повелитель?! Простите, не признал сразу."
	if g.worn.get("body", "") == "" and g.dress.on == "rags" and t <= 0:
		return "Худо одет, сынок. Лепёшки у меня нет, а доброе слово найдётся."
	if m["jobs"] > 0 and m["met"] < g.day_n:
		return "А, %s! Я помню, как ты меня выручил. Проходи." % _name(g)
	if m["met"] > 0 and g.day_n - m["met"] >= 4:
		return "Давно тебя не было, %s. Я уж думал, в зиндане сидишь." % _name(g)
	if g.air.kind == 3 and g.air.strength > 0.4:
		return "Песок в глаза, песок в чай. Говори, пока рот не забило."
	if m["met"] == 0:
		return "Не видел тебя раньше. Я %s." % d["name"]
	return d["eve"] if when(g) == "rest" else d["day"]


static func tale(id: String) -> String:
	var m := of(id)
	var list: Array = LIST[id]["tale"]
	var s: String = list[m["told"] % list.size()]
	m["told"] += 1
	return s


# слух: сперва новости о делах вора, потом то, что пригодится
static func rumour(g, id: String) -> String:
	news = news.filter(func(n): return g.day_n - n[0] < NEWS)
	var list := []
	for n in news:
		list.append(n[1])
	var c: Dictionary = preload("res://caravan.gd").today(g)
	list.append("Говорят, пришёл караван из %s. Товар свежий, охрана сонная." % c["from"])
	for k in range(1, 5):
		var f := Fest.of_day(g.day_n + k)
		if f != "":
			list.append("%s %s. Весь город ждёт." % ["Завтра" if k == 1 else "Через %s" % g._days(k), Fest.LIST[f]["name"]])
	if of(id)["t"] >= 1:
		list.append("Только тебе скажу: кто-то спрятал деньги под камнем. Место зовётся «%s»." % g.DTEXT[Strangers.stash_of(g.day_n)[0]]["name"])
	else:
		list.append("Есть слух про спрятанные деньги, но я тебя пока плохо знаю.")
	# как бить того, кого вор ещё не раскусил: старики видали всякое
	var foe := Weak.tip(g.day_n + hash(id) % 7)
	if foe != "":
		list.append("Меня старый нукер учил. " + Weak.LIST[foe])
	var m := of(id)
	var k: int = m.get("heard", hash(id) % list.size())
	m["heard"] = k + 1
	if foe != "" and k % list.size() == list.size() - 1:
		Weak.learn(g, foe)
	return list[k % list.size()]


static func _lie(g, id: String) -> String:
	if lie_day == g.day_n:
		return "Уже говорят, не переживай."
	if of(id)["t"] < 1:
		return "Врать за незнакомца? Сперва помоги чем-нибудь."
	if g._means() < LIE:
		return "Такой слух стоит %d монет. Язык у меня не казённый." % LIE
	g._pay(LIE)
	lie_day = g.day_n
	g._sfx("coin", null, -4.0)
	return "Скажу, что ты ушёл в Бухару. До завтра стража в лица вглядываться не будет."


static func _sorry(g, id: String) -> String:
	if g._means() < 15:
		return "И где твои пятнадцать монет?"
	g._pay(15)
	of(id)["sore"] = 0
	trust(id, 1)
	g._sfx("coin", null, -4.0)
	Talk.on["opts"] = _menu(g, id)
	Talk.on["mood"] = "calm"
	return "Ладно. Но кошелёк я теперь держу спереди."


# ---------- поручения ----------

static func pay(id: String) -> int:
	return mini(PAY_TOP, PAY + 4 * int(of(id)["jobs"]))


static func _ask(g, id: String) -> Variant:
	if task != null:
		return "Сперва закончи с прежним делом: %s." % goal(g)
	var m := of(id)
	if m["t"] <= -3:
		return "Тебе? Поручение? Нет уж."
	if g.day_n - m["last"] < REST:
		return "Пока ничего. Загляни через день-другой."
	var r := RandomNumberGenerator.new()
	r.seed = hash([id, g.day_n, m["jobs"]])
	var kind: String = ["carry", "find", "guard", "want"][(m["jobs"] + hash(id)) % 4]
	var t := {"k": kind, "from": id, "to": id, "item": "", "has": false, "cell": LIST[id]["cell"]}
	var line := ""
	match kind:
		"carry":
			var others: Array = LIST.keys().filter(func(k): return k != id and LIST[k]["cell"] in g.places_seen and g.Road.open(g, LIST[k]["cell"]))
			if others.is_empty():
				others = LIST.keys().filter(func(k): return k != id and g.Road.open(g, LIST[k]["cell"]))
			t["to"] = others[r.randi() % others.size()]
			t["item"] = THINGS[r.randi() % THINGS.size()]
			t["has"] = true
			t["cell"] = LIST[t["to"]]["cell"]
			line = "Отнеси %s: %s. Место зовётся «%s»." % [t["item"], LIST[t["to"]]["to"], g.DTEXT[t["cell"]]["name"]]
		"find":
			t["item"] = LOST[r.randi() % LOST.size()]
			var c: Dictionary = g.town.cell_of(t["cell"])
			var at: Vector2 = g.town.street_spot(c)
			for k in 12:
				var q: Vector2 = g.town.street_spot(c)
				if q.x >= 0.0 and q.distance_to(g.hero.pos) > 500.0 and q.distance_to(g.hero.pos) < 1500.0:
					at = q
					break
			t["at"] = at
			line = "Потерялось: %s. Где-то здесь, на улице. Глаза у тебя молодые, поищи." % t["item"]
		"guard":
			t["item"] = TAKEN[r.randi() % TAKEN.size()]
			line = "Стражник отобрал %s. Прямо на улице! Обчисти любого стражника в этом месте, у них всё общее." % t["item"]
		"want":
			var good: String = WANTS[r.randi() % WANTS.size()]
			t["good"] = good
			t["item"] = String(g.GOODS[good]["name"]).to_lower()
			line = "Мне бы %s. Где возьмёшь, не спрошу. Принеси в мешке." % _what(t["item"])
	return {"line": line + " Плачу %d." % pay(id), "opts": [
		{"t": "Возьмусь", "act": func(): return _take(g, id, t)}, {"t": "Не сейчас", "act": func(): return {"line": "Как знаешь.", "opts": _menu(g, id)}}], "mood": "calm"}


static func _what(nm: String) -> String:
	return "вещь: " + nm


static func _take(g, id: String, t: Dictionary) -> Dictionary:
	task = t
	if t["k"] == "find":
		_drop_lost(g)
	g._sfx("paper", null, -6.0)
	return {"line": "Вот и славно. Жду.", "opts": _menu(g, id)}


static func _recall(g) -> String:
	return "Ты обещал: %s." % goal(g)


static func _drop(g, id: String) -> Dictionary:
	task = null
	_sweep(g)
	of(id)["last"] = g.day_n
	trust(id, -1)
	return {"line": "Эх. Ладно, найду другого.", "opts": _menu(g, id), "mood": "sad"}


# что делать дальше, одной строкой: для экрана и разговора
static func goal(g) -> String:
	if task == null:
		return ""
	var who: Dictionary = LIST[task["to"]]
	var where: String = g.DTEXT[task["cell"]]["name"]
	match task["k"]:
		"carry":
			return "отнести %s, %s (%s)" % [task["item"], who["to"], where]
		"find":
			return "вернуть находку %s" % who["to"] if task["has"] else "найти на улице: %s (%s)" % [task["item"], where]
		"guard":
			return "вернуть %s %s" % [task["item"], who["to"]] if task["has"] else "обчистить стражника (%s)" % where
	return "принести в мешке: %s, %s" % [task["item"], who["to"]]


static func _ready(g, id: String) -> bool:
	if task == null or task["to"] != id:
		return false
	if task["k"] == "want":
		return not _stock(g).is_empty()
	return task["has"]


# где лежит то, что просили: добыча в мешке, еда в сумке. [откуда, номер] или пусто
static func _stock(g) -> Array:
	for list in [g.hero.bag, g.hero.inv]:
		for i in list.size():
			if list[i].get("id", "") == task["good"] and not list[i].get("bad", false):
				return [list, i]
	return []


static func _finish(g, id: String) -> Dictionary:
	var from: String = task["from"]
	if task["k"] == "want":
		var q := _stock(g)
		g._carry_release(q[0][q[1]])
		q[0].remove_at(q[1])
	var sum := pay(from)
	g.hero.coins += sum
	var m := of(from)
	m["jobs"] += 1
	m["last"] = g.day_n
	trust(from, 1)
	if id != from:
		trust(id, 1)
	g.streets.rep = mini(10, g.streets.rep + 1)
	task = null
	_sweep(g)
	g._sfx("coins", null, -2.0)
	g._float("+%d" % sum, g.hero.pos + Vector2(0, -90), Color("f4d03f"))
	var line := "Дошло в целости! Вот твои %d монет." % sum
	if of(from)["t"] == FRIEND:
		line += " %s теперь тебе друг: за погоней можно спрятаться у своих." % LIST[from]["name"]
	return {"line": line, "opts": _menu(g, id), "mood": "glad"}


# обчистил стражника там, где просили
static func pocketed(g, e) -> void:
	if task == null or task["k"] != "guard" or task["has"] or g._is_civ(e) or e.gang or e.type == "hound" or g.lvl.key != task["cell"]:
		return
	task["has"] = true
	g._say("Нашёл: %s. Верни %s." % [task["item"], LIST[task["to"]]["to"]], 4.0)


# чья это пропажа: старая находка новому хозяину не подойдёт
static func _sign() -> String:
	return "%s %s %s" % [task["from"], task["item"], str(task.get("at", ""))]


static func _drop_lost(g) -> void:
	if not task.has("at"):
		return
	var keep: Vector2 = g.build_off
	g.build_off = Vector2.ZERO
	var p := Places._use(g, "lost", task["at"].x / TS, task["at"].y / TS, [], "Поднять: " + String(task["item"]), _pick)
	g.build_off = keep
	p["cell"] = g.town.cell_at(p["pos"])
	p["sign"] = _sign()
	p["draw"] = func(c, q): _draw_lost(g, c, q)
	if not g.town.props_all.has(p) and not is_same(g.props, g.town.props_all):
		if g.town.now >= 0 and keep == Vector2.ZERO:
			g.town.props_all.append(p)


static func _pick(g, p: Dictionary) -> void:
	p["gone"] = true
	p["kind"] = "deco"
	if task == null or task["k"] != "find" or p.get("sign", "") != _sign():
		g._say("Чья-то старая потеря. Хозяин её уже не ждёт.", 3.0)
		return
	task["has"] = true
	g._sfx("rustle", p["pos"])
	g._say("Нашёл: %s. Верни %s." % [task["item"], LIST[task["to"]]["to"]], 4.0)


static func _sweep(g) -> void:
	for p in g.props + (g.town.props_all if g.town != null else []):
		if p["name"] == "lost":
			p["gone"] = true
			p["kind"] = "deco"


static func _draw_lost(g, c: CanvasItem, p: Dictionary) -> void:
	if p.get("gone", false):
		return
	var at: Vector2 = p["pos"]
	Pix.shadow(c, at + Vector2(0, -1), 9.0, 0.4)
	c.draw_rect(Rect2(at.x - 6, at.y - 9, 12, 8), Color("7a4a22"))
	c.draw_rect(Rect2(at.x - 4, at.y - 8, 8, 5), Color("e6b84e"))
	var beat: float = 0.5 + 0.5 * sin(g.time * 4.0)
	for k in 4:
		var ray := Vector2.from_angle(k * PI / 2.0 + g.time * 0.6) * (10.0 + 5.0 * beat)
		c.draw_line(at + Vector2(0, -6) + ray * 0.5, at + Vector2(0, -6) + ray, Color(1.0, 0.92, 0.6, 0.35 + 0.5 * beat), 2.0)


# куда идти: точка на карте
static func spot(g) -> Vector2:
	if task == null or g.town == null:
		return Vector2(-1, -1)
	if task["k"] == "find" and not task["has"]:
		return g.town.area(g.town.cell_of(task["cell"])).get_center()
	var id: String = task["to"]
	return (LIST[id]["work"] + g.town.cell_off(LIST[id]["cell"])) * TS
