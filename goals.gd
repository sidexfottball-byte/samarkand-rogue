extends RefCounted
# Цели: одна строка под часами и стрелка к месту. Сперва сюжет, потом открытые побочки; не хочешь — на карте (M) щёлкни «другая» или убери.
const TS := 48.0
const Way := preload("res://way.gd")
const Vaults := preload("res://vaults.gd")
const Bosses := preload("res://bosses.gd")
const Kin := preload("res://kin.gd")
const Road := preload("res://road.gd")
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
static var _had: Array = []      # цели, что были в прошлый раз: пропала сделанная — сказать, что дальше
static var new := true           # только что загрузились: выполненное раньше не празднуем


static func data() -> Dictionary:
	return {"dev": dev, "paid": paid, "pick": pick}


static func restore(d) -> void:
	dev = false
	paid = []
	pick = ""
	new = true
	_had = []
	if d is Dictionary:
		dev = bool(d.get("dev", false))
		pick = str(d.get("pick", ""))
		if pick != NONE and find(pick).is_empty():
			pick = ""
		if d.get("paid") is Array:
			for id in d["paid"]:      # за что платили прежние цели: пригодится, чтобы не потерять в сохранении
				if not str(id) in paid:
					paid.append(str(id))


static func find(id: String) -> Dictionary:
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
	return {}


static func done(g, id: String) -> bool:
	if id.begins_with("road:"):
		return Road.done(g, id.substr(5))
	match id:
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
	return false


# сперва сюжет, потом открытые побочки
static func left(g) -> Array:
	if g.Chapter.active(g):      # идёт первая глава: ведём только по ней
		return [g.Chapter.goal(g)]
	var list: Array = []
	if String(g.story.get("ending", "")) == "road" and not done(g, "nigora") and not g._story_seen("end_road"):
		list.append(FOE)
	list.append_array(Road.goals(g))
	if g.Lavka.active(g):      # показали лавку: пока не починена
		list.append({"id": "lavka", "text": g.Lavka.words(g), "pay": 0})
	if g.Kuznya.active(g) or g.Kuznya.waiting(g):
		list.append(KUZNYA)
	if g.Karvon.active(g) or g.Karvon.waiting(g):
		list.append(KARVON)
	if g.Kishlak.active(g) or g.Kishlak.waiting(g):
		list.append(KISHLAK)
	if g.Mahalla.waiting(g):
		list.append(MAHALLA)
	if g.Gilam.waiting(g):
		list.append(GILAM)
	if g.Mozaika.waiting(g):
		list.append(MOZAIKA)
	if g.Kitob.waiting(g):
		list.append(KITOB)
	if g.Zinda.waiting(g):
		list.append(ZINDA)
	if g.Zinda.reading(g):
		list.append(PCHAK)
	if g.Lesson.now(g) != "":
		list.push_front(g.Lesson.goal(g))
	if g.Chapter2.active(g):      # вторая глава впереди остальных, побочку лавки не повторяем
		if g.Chapter2.now(g) == "stall":
			list = list.filter(func(q): return q["id"] != "lavka")
		list.push_front(g.Chapter2.goal(g))
	return list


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
	var list := left(g)
	var ids: Array = list.map(func(q): return q["id"])
	if pick != "" and pick != NONE and not pick in ids:
		pick = ""
	# побочка сделана: сразу сказать, что дальше (новый шаг сюжета объявляет сама дорога)
	var did: bool = not new and _had.any(func(id): return not id in ids and not id.begins_with("road:") and done(g, id))
	_had = ids
	new = false
	if did:
		var q := now(g)
		g._say("Сделано." + (" Дальше: %s." % q["text"] if not q.is_empty() else ""), 8.0)


# куда идти
static func spot(g, q: Dictionary) -> Vector2:
	var id: String = q["id"]
	if id == "ch1":
		return g.Chapter.spot(g)
	if id == "ch2":
		return g.Chapter2.spot(g)
	if id == "lesson":
		return g.Lesson.spot(g)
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
	if id == "nigora":
		return Way._exact(g, Way.sights()[0])
	var key := id.get_slice(":", 1)
	if g.Tale.hidden(g, key):      # где берлога, ещё не знает: ведём просто в квартал
		return g.town.cell_of(key)["start"] * TS
	for p in g.town.cell_of(key).get("props", []):
		if p["name"] == "boss_gate":
			return p["pos"]
	return (Way.off(key) + Bosses.LIST[key]["at"]) * TS


# ---------- вид ----------

static func words(_g, q: Dictionary) -> String:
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
	if g.mode == "play" and g.Guides.done(g, "cart") and aim["to"] != Vector2.INF and g.Cart.far(g, aim["to"]) and g.Cart.why(g) == "":
		y += 19.0      # арба уже знакома: короткое напоминание под целью
		g._ink(c, f, Vector2(0, y), g.Opt.key_name(g.Opt.code("cart")) + "  доехать на арбе", HORIZONTAL_ALIGNMENT_RIGHT, 1222.0, 13, Color("e8dcc0"))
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