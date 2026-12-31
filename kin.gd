extends RefCounted
# Пятеро соседей: кузнец, строитель, воровка, садовник и звездочёт. Поручений они больше не дают (30.12: мешали сюжету).
# Кто сдал все три в старом сохранении, тому подарок остаётся. st: id -> {met, step, n}: met — знакомы (голубиные письма).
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
		"hello": "Клинок у тебя тупой, а рука лёгкая. Надо будет подправить, приходи.",
		"steps": [
			{"do": "Принеси кузнецу железо", "give": "iron", "n": 3, "ask": "Принеси три слитка железа. Выплавь в своём горне из руды, она под старым кладбищем, или из чужого оружия.", "thanks": "Хорошее железо, звонкое."},
			{"do": "Закали оружие у кузнеца", "n": 1, "ask": "Теперь закалим твоё оружие. Выбери его здесь же, у меня, и заплати за уголь.", "thanks": "Слышишь, как поёт? Это уже не железка, а друг."},
			{"do": "Вставь руну в оружие", "n": 1, "ask": "В закалённом клинке есть место под руну. Камни с рунами стоят в подземелье. Возьми одну и вставь: Tab, потом R.", "thanks": "Моя работа и твоя смелость. Красиво вышло."}],
		"gift": "Для тебя закалка у Равшана теперь на четверть дешевле и берёт на один кусок железа меньше."},
	"usta": {"name": "Уста Рахим", "job": "Строитель", "style": "smith", "cell": "bazaar", "at": Vector2(30.0, 33.0), "to": "строителю Рахиму",
		"hail": "Парень! Землю под лавку не ищешь?",
		"hello": "Будет у тебя своя лавка, пристрою к ней что угодно. А пока пью чай.",
		"steps": [
			{"do": "Купи лавку", "n": 1, "ask": "Купи лавку. Я буду ждать тебя внутри, у двери.", "thanks": "С новосельем! Земля хорошая, сухая."},
			{"do": "Построй что-нибудь в лавке", "n": 1, "ask": "Закажи у меня в лавке любую постройку. Дешевле всего огород: заплати, принеси материал и подожди пару минут.", "thanks": "Стоит ровно. Можешь пинать, не упадёт. Только не сильно."},
			{"do": "Продай товар в своей лавке", "count": "sold", "n": 8, "ask": "Теперь пусть земля кормит. Разложи добычу на прилавке и продай восемь вещей.", "thanks": "Восемь покупателей, и ни один не ругался. Ты настоящий купец."}],
		"gift": "Люди Рахима строят для тебя вдвое быстрее."},
	"lola": {"name": "Лола Кошка", "job": "Воровка", "style": "citizen_w", "cell": "home", "at": Vector2(47.0, 24.0), "to": "Лоле Кошке",
		"hail": "Тсс. Ты топаешь, как осёл на мосту.",
		"hello": "Я тебя за квартал услышала. Ступай тише, сосед.",
		"steps": [
			{"do": "Обчисти прохожих со спины", "count": "pocket", "n": 3, "ask": "Начнём с карманов. Подойди со спины, крадучись, и обчисти троих. Попадёшься, счёт не пропадёт.", "thanks": "Три кошелька, и никто не обернулся. Уже не осёл."},
			{"do": "Вскрой замок", "count": "lock", "n": 2, "ask": "Теперь замки. Вскрой отмычкой два сундука, хоть на улице, хоть в чужом доме.", "thanks": "Пальцы у тебя умнее головы. Это похвала."},
			{"do": "Пройди по канату между крышами", "count": "rope", "n": 1, "ask": "И последнее. Поднимись по лестнице на крышу и перейди улицу по канату, на ту сторону.", "thanks": "Видела. Почти как я, только я ещё и красиво."}],
		"gift": "Лола научила ступать мягко: шаги, прыжки и удары слышно слабее."},
	"umid": {"name": "Садовник Умид", "job": "Садовник", "style": "citizen2", "cell": "village", "at": Vector2(30, 20), "to": "садовнику Умиду",
		"hail": "Саженцы нынче хорошие, заглядывай!",
		"hello": "Земля любит терпеливых. Надумаешь садить, заходи за саженцами.",
		"steps": [
			{"do": "Принеси садовнику дерево", "give": "wood", "n": 6, "ask": "Козы опять съели рассаду, нужен забор. Наруби шесть тополей у реки, тут рядом.", "thanks": "Вот это забор! Козы уже обиделись."},
			{"do": "Собери урожай со своей грядки", "count": "crop", "n": 3, "ask": "Посади, поливай каждый день и собери три урожая. Грядки ставит Уста Рахим на твоей земле, постройка зовётся «Огород».", "thanks": "Сам вырастил, сам собрал. Вкус совсем другой, правда?"},
			{"do": "Приготовь еду дома", "count": "cook", "n": 2, "ask": "Сырое жуют только козы. Приготовь дома два блюда, у казана или у тандыра.", "thanks": "Пахнет на весь кишлак. Соседи завидуют."}],
		"gift": "Умид научил: каждая грядка теперь даёт два урожая вместо одного."},
	"ali": {"name": "Звездочёт Али", "job": "Звездочёт", "style": "elder", "cell": "observatory", "at": Vector2(38, 30), "to": "звездочёту Али",
		"hail": "Молодой человек! Вы не боитесь темноты?",
		"hello": "Звёзды я сосчитал, а людей всё никак. Заходите, молодой человек.",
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


# прежний счёт поручений: вор по-прежнему сообщает, что сделал, но считать это больше некому
static func count(_g, _what: String, _n := 1) -> void:
	pass


# поговорили: теперь знакомы
static func know(g, id: String) -> void:
	if g.foreign or not LIST.has(id) or of(id)["met"]:
		return
	st[id] = {"met": true, "step": of(id)["step"], "n": 0}
	g._save()


static func d_hello(id: String) -> String:
	return LIST[id]["hello"]


# сам человек: где стоит на улице
static func home(g, id: String) -> Vector2:
	for e in (g.town.people_all if g.town != null else []):
		if who(e) == id and not e.dead and not e.gone:
			return e.pos
	return (Way.off(LIST[id]["cell"]) + LIST[id]["at"]) * TS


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
	var line: String = "Ты в гостях, вот и гуляй." if g.foreign else (d_hello(id) if not of(id)["met"] else {"usta": "Строить будем в лавке, я там у двери. А здесь я пью чай.", "lola": "Ходишь тихо. Почти не слышу. Почти."}.get(id, d_hello(id)))
	Talk.open(g, e, e.nm, LIST[id]["style"], line, [{"t": "Уйти"}])
	know(g, id)


# ---------- вид ----------

# на карте только те соседи, кто уже в друзьях (старое сохранение)
static func sights(g) -> Array:
	if g.foreign or g.town == null:
		return []
	return LIST.keys().filter(func(id): return perk(id)).map(func(id): return {"key": "kin:" + id, "cell": LIST[id]["cell"], "name": LIST[id]["name"], "what": "%s, твой друг" % LIST[id]["job"], "at": home(g, id), "lit": false})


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
