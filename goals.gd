extends RefCounted
# Цели: одна строка под часами и стрелка к месту. Не обязательны: выполнил — монеты и следующая, не хочешь — на карте (M) щёлкни «другая» или убери.
const TS := 48.0
const Way := preload("res://way.gd")
const Vaults := preload("res://vaults.gd")
const Bosses := preload("res://bosses.gd")
const Kin := preload("res://kin.gd")
const Supply := preload("res://supply.gd")
const Road := preload("res://road.gd")
const LIST := [
	{"id": "deep", "text": "Спустись в подземелье", "pay": 30},
	{"id": "rune", "text": "Вставь руну, она на третьем ярусе", "pay": 40},
	{"id": "dev", "text": "Победи дэва на третьем ярусе", "pay": 80},
	{"id": "vault:bazaar", "text": "Пройди старый лаз на Базаре", "pay": 60},
	{"id": "boss:bazaar", "text": "Победи менялу на Базаре", "pay": 80},
	{"id": "vault:slums", "text": "Пройди старый лаз в Трущобах", "pay": 70},
	{"id": "boss:slums", "text": "Победи атамана в Трущобах", "pay": 90},
	{"id": "sneak:feast", "text": "Проберись ночью на пир к беку: Дома беков", "pay": 100},
	{"id": "vault:registan", "text": "Пройди старый лаз на Регистане", "pay": 80},
	{"id": "boss:registan", "text": "Победи начальника стражи на Регистане", "pay": 100},
	{"id": "vault:observatory", "text": "Пройди старый лаз в Обсерватории", "pay": 90},
	{"id": "boss:observatory", "text": "Победи звездочёта в Обсерватории", "pay": 110},
	{"id": "vault:palace", "text": "Пройди старый лаз во дворце", "pay": 100},
	{"id": "boss:palace", "text": "Победи Зулмат-бека", "pay": 200},
]
const FOE := {"id": "nigora", "text": "Нигора ушла в подземелье: найди её на пятнадцатом ярусе", "pay": 0}      # после отца, стоит первой
const LAVKA := {"id": "lavka", "text": "Своя лавка: почини заброшенную лавку на Базаре", "pay": 0}
const KUZNYA := {"id": "kuznya", "text": "Крюк: помоги кузнецу Равшану в квартале мастеров", "pay": 0}
const KARVON := {"id": "karvon", "text": "Караван: поговори с Сардором и доведи верблюдов", "pay": 0}
const KISHLAK := {"id": "kishlak", "text": "Кишлак: поговори с Умидом и пусти воду на поле", "pay": 0}
const ZINDA := {"id": "zinda", "text": "Шахи-Зинда, вечером: помоги отцу найти сына", "pay": 0}
const PCHAK := {"id": "pchak", "text": "Покажи пчак с вязью мастеру Равшану", "pay": 0}
const KITOB := {"id": "kitob", "text": "Гур-Эмир: проследи и верни книгу смотрителя", "pay": 0}
const MOZAIKA := {"id": "mozaika", "text": "Биби-Ханым: помоги мастеру сложить узор", "pay": 0}
const GILAM := {"id": "gilam", "text": "Дома беков: ночью вынеси вдове мамин ковёр", "pay": 0}
const MAHALLA := {"id": "mahalla", "text": "Махалля: ночью проводи семью домой", "pay": 0}
const NONE := "none"
const BOX := Rect2(816, 494, 232, 66)      # на карте, справа внизу

static var dev := false          # дэв хоть раз побеждён
static var paid: Array = []      # за что уже заплачено
static var pick := ""            # выбранная цель; "" — первая невыполненная, NONE — без целей
static var _had: Array = []      # дела шага, что были в прошлый раз: пропало — сделано
static var _step := 0
static var new := true           # только что загрузились: выполненное раньше не празднуем


static func data() -> Dictionary:
	return {"dev": dev, "paid": paid, "pick": pick}


static func restore(d) -> void:
	dev = false
	paid = []
	pick = ""
	new = true
	_step = 0
	if d is Dictionary:
		dev = bool(d.get("dev", false))
		pick = str(d.get("pick", ""))
		if pick != NONE and find(pick).is_empty():
			pick = ""
		if d.get("paid") is Array:
			for id in d["paid"]:
				if not find(str(id)).is_empty() and not str(id) in paid:
					paid.append(str(id))


static func find(id: String) -> Dictionary:
	if id.begins_with("kin:") and Kin.LIST.has(id.substr(4)):
		return {"id": id}
	if id.begins_with("road:") and Road.TEXT.has(id.substr(5)):
		return {"id": id}
	if id == "nigora":
		return FOE
	if id == "lavka":
		return LAVKA
	if id == "kuznya":
		return KUZNYA
	if id == "karvon":
		return KARVON
	if id == "kishlak":
		return KISHLAK
	if id == "mahalla":
		return MAHALLA
	if id == "gilam":
		return GILAM
	if id == "mozaika":
		return MOZAIKA
	if id == "kitob":
		return KITOB
	if id == "zinda":
		return ZINDA
	if id == "pchak":
		return PCHAK
	for q in Supply.LIST + LIST:
		if q["id"] == id:
			return q
	return {}


static func done(g, id: String) -> bool:
	if id in paid:
		return true
	if id.begins_with("kin:"):
		return Kin.perk(id.substr(4))
	if id.begins_with("road:"):
		return Road.done(g, id.substr(5))
	if id.begins_with("farm:"):
		return Supply.done(g, id)
	match id:
		"deep": return Way.been
		"rune": return not g.runes.body.is_empty() or g.runes.arms.values().any(func(a): return not a.is_empty())
		"dev": return dev
		"nigora": return bool(g.story.get("nigora_down", false))
		"lavka": return g.Tale.seen(g, "remont")
		"kuznya": return g.Kuznya.done(g)
		"karvon": return g.Karvon.done(g)
		"kishlak": return g.Kishlak.done(g)
		"mahalla": return g.Mahalla.done(g)
		"gilam": return g.Gilam.done(g)
		"mozaika": return g.Mozaika.done(g)
		"kitob": return g.Kitob.done(g)
		"zinda": return g.Zinda.done(g)
		"pchak": return g.Tale.seen(g, "pchak")
	var key := id.get_slice(":", 1)
	if id.begins_with("sneak:"):
		return g.Sneaks.got.has(key)
	if id.begins_with("vault:"):
		return Vaults.got.has(key)
	return Bosses.beaten.has(key) or key == "palace" and String(g.story.get("ending", "")) != ""


static func left(g) -> Array:
	var rest: Array = Kin.goals(g) + Supply.goals(g) + LIST.filter(func(q): return not done(g, q["id"]))
	var foe: Array = [FOE] if String(g.story.get("ending", "")) == "road" and not done(g, "nigora") and not g._story_seen("end_road") else []
	if g.Lavka.active(g):      # показали лавку: она первой, пока не починена
		foe.append({"id": "lavka", "text": g.Lavka.words(g), "pay": 0})
	if g.Kuznya.active(g):
		foe.append(KUZNYA)
	if g.Karvon.active(g):
		foe.append(KARVON)
	if g.Kishlak.active(g):
		foe.append(KISHLAK)
	if g.Mahalla.waiting(g):
		foe.append(MAHALLA)
	if g.Gilam.waiting(g):
		foe.append(GILAM)
	if g.Mozaika.waiting(g):
		foe.append(MOZAIKA)
	if g.Kitob.waiting(g):
		foe.append(KITOB)
	if g.Zinda.waiting(g):
		foe.append(ZINDA)
	if g.Zinda.reading(g):
		foe.append(PCHAK)
	return foe + Road.goals(g) + rest.filter(func(q): return not Road.early(g, q["id"]) and not g.Lavka.hides(g, q["id"]))      # сперва сюжет, потом люди и остальное


static func now(g) -> Dictionary:
	if pick == NONE:
		return {}
	var list := left(g)
	for q in list:
		if q["id"] == pick:
			return q
	return list[0] if not list.is_empty() else {}


# взял дело: дальше ведём по нему, если игрок не убрал цели совсем
static func follow(id: String) -> void:
	if pick != NONE:
		pick = id


# щелчок на карте: следующая, после последней — без целей, потом снова с первой
static func turn(g) -> void:
	var list := left(g)
	if pick == NONE or list.is_empty():
		pick = ""
		return
	var old: String = now(g).get("id", "")
	var i := list.find_custom(func(q): return q["id"] == old) + 1
	pick = list[i]["id"] if i < list.size() else NONE


static func tick(g) -> void:
	if g.net.swapped or g.foreign or g.lvl.key == "school":
		return
	var pay := 0
	for q in Supply.LIST + LIST:
		if q["id"] in paid or not done(g, q["id"]):
			continue
		paid.append(q["id"])
		if new:
			continue
		g.hero.coins += int(q["pay"])
		g._fx_coins(g.hero.pos)
		g._sfx("good", null, 0.0)
		pay += int(q["pay"])
	new = false
	if pick in paid or pick == "nigora" and done(g, pick) or (pick.begins_with("kin:") or pick.begins_with("road:")) and done(g, pick):
		pick = ""
	_next(g, pay)


# сделал дело: сразу сказать, что дальше
static func _next(g, pay: int) -> void:
	var rest: Array = Road.left(g) if Road.active(g) else []
	var did: bool = Road.active(g) and _step == Road.step and _had.any(func(id): return not id in rest)
	var same: bool = _step == Road.step or not Road.active(g)      # новый шаг объявляет сама дорога
	_step = Road.step
	_had = rest
	if pay > 0:
		g._float("+%d" % pay, g.hero.pos + Vector2(-10, -110), Color("f4d03f"))
	if pay == 0 and not did or not same:
		return
	var q := now(g)
	g._say(("Цель выполнена: +%d." % pay if pay > 0 else "Сделано.") + (" Дальше: %s." % q["text"] if not q.is_empty() else ""), 8.0)


# куда идти
static func spot(g, q: Dictionary) -> Vector2:
	var id: String = q["id"]
	if id == "lavka":
		return g.Lavka.spot(g)
	if id == "kuznya":
		return Kin.home(g, "temirchi")
	if id == "karvon":
		return g.Karvon.spot(g)
	if id == "kishlak":
		return g.Kishlak.spot(g)
	if id == "mahalla":
		return g.Mahalla.spot(g)
	if id == "gilam":
		return g.Gilam.spot(g)
	if id == "mozaika":
		return g.Mozaika.spot(g)
	if id == "kitob":
		return g.Kitob.spot(g)
	if id == "zinda":
		return g.Zinda.spot(g)
	if id == "pchak":
		return g.Zinda.master_spot(g)
	if id.begins_with("road:"):
		id = id.substr(5)
		var at := Road.spot(g, id)
		if at != Vector2.INF:
			return at
	if id.begins_with("kin:"):
		return Kin.spot(g, id.substr(4))
	if id.begins_with("farm:"):
		return Supply.spot(g, id)
	if id in ["deep", "rune", "dev", "nigora"]:
		return Way._exact(g, Way.sights()[0])
	var key := id.get_slice(":", 1)
	if id.begins_with("vault:"):
		for s in Way.sights():
			if s["key"] == key:
				return Way._exact(g, s)
	if id == "sneak:feast" or key == "palace":
		var way: Vector2 = g.Sneaks.spot(g, "feast" if key == "feast" else "garden")
		if way != Vector2.INF:
			return way
		key = "rich" if key == "feast" else key
		return g.town.cell_of(key)["start"] * TS
	if g.Tale.hidden(g, key):      # где берлога, ещё не знает: ведём просто в квартал
		return g.town.cell_of(key)["start"] * TS
	for p in g.town.cell_of(key).get("props", []):
		if p["name"] == "boss_gate":
			return p["pos"]
	return (Way.off(key) + Bosses.LIST[key]["at"]) * TS


# ---------- вид ----------

# что написать: пир днём ещё не начался, и вход у него не дверь, а лестница
static func words(g, q: Dictionary) -> String:
	if q["id"] == "sneak:feast":
		return "Пир у бека начнётся ночью: лестница у забора, Дома беков" if g._clock_is_day() else "Пир у бека идёт: лестница у забора, Дома беков"
	return q["text"]


# цель и место для стрелки перебирают всех людей города: узнаём их четыре раза в секунду, а не каждый кадр
static var _aim := {}
static func _aimed(g) -> Dictionary:
	var ms := Time.get_ticks_msec()
	if _aim.is_empty() or ms >= _aim["till"] or _aim["pick"] != pick or not is_same(_aim["lvl"], g.lvl):
		var q := now(g)
		var to := Vector2.INF
		if not q.is_empty() and g.town != null and not g.houses.on:
			to = spot(g, q)
			if to == g.hero.pos:      # вор сам решает, где: стрелки нет
				to = Vector2.INF
		_aim = {"till": ms + 250, "pick": pick, "lvl": g.lvl, "q": q, "to": to}
	return _aim


static func draw(g, c: CanvasItem, f: Font, y: float) -> float:
	var aim := _aimed(g)
	var q: Dictionary = aim["q"]
	if q.is_empty() or g.foreign or g.lvl.key == "school" or g.tutor.current(g) != "":
		return y
	var o := Vector2(1240, y - 5)
	var v := Vector2.ZERO
	if g.town != null and not g.houses.on:
		var to: Vector2 = aim["to"] - g.hero.pos if aim["to"] != Vector2.INF else Vector2.ZERO
		if to.length() > 90.0:
			v = to.normalized()
		g.Travel.mark(g, c, g.hero.pos + to)
	if v == Vector2.ZERO:
		c.draw_circle(o, 6.0, Color(0.07, 0.05, 0.05, 0.85))
		c.draw_circle(o, 4.0, Color("ffcf4a"))
	else:
		var n := v.orthogonal()
		c.draw_colored_polygon(PackedVector2Array([o + v * 13.0, o - v * 9.5 + n * 9.5, o - v * 5.0, o - v * 9.5 - n * 9.5]), Color(0.07, 0.05, 0.05, 0.85))
		c.draw_colored_polygon(PackedVector2Array([o + v * 9.0, o - v * 6.0 + n * 6.0, o - v * 2.5, o - v * 6.0 - n * 6.0]), Color("ffcf4a"))
	g._ink(c, f, Vector2(0, y), g.Sneaks.task(g) if g.Sneaks.on(g) else words(g, q), HORIZONTAL_ALIGNMENT_RIGHT, 1222.0, 15, Color("ffcf4a"))
	return y + 21.0


static func draw_map(g, c: CanvasItem) -> void:
	if g.town == null or g.mode != "play":
		return
	var f := ThemeDB.fallback_font
	var hot := BOX.has_point(g.get_viewport().get_mouse_position())
	var q := now(g)
	c.draw_rect(BOX, Color(0.35, 0.2, 0.1, 0.2 if hot else 0.1))
	c.draw_rect(BOX, Color("8a5a34"), false, 2.0)
	c.draw_string(f, BOX.position + Vector2(10, 18), Road.title(g), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("8a5a34"))
	c.draw_string(f, BOX.position + Vector2(0, 18), "другая" if not q.is_empty() else ("вернуть" if pick == NONE else ""), HORIZONTAL_ALIGNMENT_RIGHT, BOX.size.x - 10.0, 14, Color("a8352f"))
	c.draw_multiline_string(f, BOX.position + Vector2(10, 38), words(g, q).get_slice(" (", 0) if not q.is_empty() else ("Гуляй как хочешь" if pick == NONE else "Все цели выполнены"), HORIZONTAL_ALIGNMENT_LEFT, BOX.size.x - 20.0, 15, 2, Color("3b3028"))
	if not q.is_empty():
		var o: Vector2 = load("res://chart.gd").at(spot(g, q))
		c.draw_arc(o, 17.0 + 2.0 * sin(Time.get_ticks_msec() * 0.005), 0.0, TAU, 24, Color("3b3028"), 5.0)
		c.draw_arc(o, 17.0 + 2.0 * sin(Time.get_ticks_msec() * 0.005), 0.0, TAU, 24, Color("ffcf4a"), 3.0)