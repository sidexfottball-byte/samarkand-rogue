extends RefCounted
# Советы в городе: короткая карточка сверху и стрелка над вещью, когда вор впервые подошёл к делу.
# По одной за раз. Сделал сам, прочёл или нажал Backspace — больше не повторится (список в сохранении).
# Держать Backspace — убрать все. В старых играх молчат, пока в настройках не выбрано «Всем».
# Новый совет: строка в LIST, где он всплывает — в spot(), как понять, что игрок уже умеет, — в did().
# Что умеет подвал Ходжи Салима (карманы, замки, бочки, бой, яма), здесь не повторяем.
const Frame := preload("res://frame.gd")
const Pix := preload("res://pix.gd")
const B := preload("res://blocks.gd")
const Opt := preload("res://options.gd")
const Talk := preload("res://talk.gd")
const NEAR := 170.0
const READ := 4.0            # меньше этого карточка не прочитана: покажем ещё раз
const LIFE := 16.0
const REST := 25.0           # тишина между советами
const HOLD := 0.8
# тема, клавиши, слова, картинка. Порядок — от срочного и лёгкого к сложному: из двух сразу берём верхний
const LIST := {
	"cut": ["КАНАТ", ["E"], "Стража на канате! Обруби его с края, пусть летят вниз.", "rope"],
	"ward": ["БОЙ", ["ПКМ"], "Держи правую кнопку, глядя на врага: блок. Нажал в миг удара: отбил!", "sword"],
	"coins": ["ПОГОНЯ", ["Z"], "Брось горсть монет: толпа загородит страже дорогу.", "coin"],
	"line": ["КАНАТ", ["W A S D"], "Иди прямо на канат. С правой кнопкой бегом, но можно сорваться.", "rope"],
	"rope": ["КАНАТ", ["A", "D", "ПКМ"], "С правой кнопкой бегом, но можно сорваться. Пробел: спрыгнуть.", "rope"],
	"tent": ["НАВЕС", ["ПРОБЕЛ"], "Внизу навес: прыгай, он подбросит. Пробел у полотна: ещё дальше.", "tent"],
	"food": ["ГОЛОД", ["TAB"], "Лепёшки под сердцами тают. Поешь из сумки или купи на базаре.", "non"],
	"water": ["ЖАЖДА", ["E"], "Хочется пить. Колодец, фонтан и арык поят даром.", "well"],
	"cold": ["ХОЛОД", [], "«Тепло» тает на снегу. Грейся у огня, в домах, ешь горячее, купи тулуп.", "c_postin"],
	"sack": ["КРАЖА", ["E"], "Краденое в мешке. Донеси домой: продать его можно только в своей лавке.", "sack"],
	"brand": ["КРАЖА", [], "На вещи клеймо мастера: такую ищут. Неси домой, продашь в своей лавке.", "sack"],
	"poster": ["РОЗЫСК", ["E"], "Это твой плакат. Сорви, и награда за голову упадёт. Не при страже!", "poster"],
	"mask": ["РОЗЫСК", ["J"], "За голову дают награду. Ночью закрой лицо платком: розыск вырастет меньше.", "poster"],
	"robe": ["МАСКИРОВКА", ["E"], "Стащи халат с верёвки: издали стража тебя не узнает.", "robe"],
	"wall": ["ПАРКУР", ["ПКМ"], "Беги вдоль стены и держи правую кнопку: пробежишь прямо по ней.", ""],
	"ladder": ["КАНАТ", ["E"], "Канат ведёт на другую крышу. Стража лезет по нему медленно.", "rope"],
	"perch": ["НАВЕС", ["E"], "Залезь на площадку: с неё прыгают по навесам, с одного на другой.", "tent"],
	"skin": ["БАТУТ", ["ПРОБЕЛ"], "Кожа подбросит туда, куда держишь. Пробел, пока она прогнута: выше и дальше.", "tent"],
	"skid": ["ПОДКАТ", ["ПРОБЕЛ"], "Решётка не до пола. Разбегись прямо на неё и нажми Пробел: проедешь снизу.", "hatch"],
	"hatch": ["ЛОВУШКИ", ["E"], "Старый лаз. Внизу ловушки и провалы, а на дне слабое место босса.", "hatch"],
	"vault": ["ЛОВУШКИ", ["ПРОБЕЛ"], "Сначала посмотри, потом иди. Пробел у края: прыжок. Повис: Пробел ещё раз.", "hatch"],
	"node": ["МАТЕРИАЛ", ["ЛКМ"], "Наведи и держи левую кнопку: пойдёт на стройку. Унесёшь {cap}, с ослом больше.", "b:poplar"],
	"haul": ["МАТЕРИАЛ", [], "Неси {where}, там он уже твой. Поймают по дороге, отберут.", "b:boards"],
	"lot": ["СВОЯ ЛАВКА", ["E"], "Продаётся место. Поставь дешёвый лоток или возьми сразу с лавкой.", "b:sign"],
	"trade": ["ЛАВКА", ["E"], "Встань у прилавка и выложи добычу: краденое берут только здесь.", "b:counter"],
	"build": ["СТРОЙКА", ["E"], "У ворот ждёт строитель. Выбери у него, что пристроить к лавке.", "b:face:brick_wall"],
	"mats": ["СТРОЙКА", ["M", "Q"], "Где взять материал, видно на карте, страница «Добыча». Щёлкни строку.", "b:boards"],
	"give": ["СТРОЙКА", ["E"], "Материал с тобой: отдай его строителю у ворот, и работа начнётся.", "b:bricks"],
	"wait": ["СТРОЙКА", [], "Строят сами, ждать рядом не нужно. Время видно под часами.", "b:face:brick_wall"],
	"cook": ["КУХНЯ", ["E"], "Готовь из продуктов: своё блюдо даёт силу. Правая кнопка: другое блюдо.", "b:kazan"],
	"bed": ["ОГОРОД", ["E"], "Посади, а увидишь каплю над грядкой, полей. Правая кнопка: другие семена.", "b:bed"],
	"stone": ["РУНЫ", ["E"], "Коснись камня и выбери одну руну из трёх.", "rune_stone"],
	"seat": ["РУНЫ", ["TAB", "R"], "Руна лежит в мешочке. Открой сумку, нажми R и поставь её в слот.", "rune_ot"],
	"map": ["КАРТА", ["M"], "Не знаешь, куда идти? Щёлкни на карте по значку, и стрелка доведёт.", "letter"],
	"smith": ["КУЗНЕЦ", ["E"], "Равшан закаляет оружие: удар сильнее и новое место под руну.", "anvil"],
}
const HOT := ["cut", "line", "ward", "coins", "rope", "tent", "skid", "skin"]      # нужны посреди погони и на высоте

var known := {}              # что уже знает
var old := false             # игра началась до советов
var quiet := false           # игрок их убрал
var now := ""
var t := 0.0
var read := {}               # сколько секунд висела каждая
var rest := REST
var lost := 0.0              # отошёл от вещи
var at := Vector2.INF
var bye := ""                # последняя уходит с галочкой
var bye_t := 0.0
var held := 0.0
var look := 0.0
var _water := 100.0
var _food := 100.0
var _near := {}


# гость в чужом городе в своё сохранение не пишет: что выучил там, вернётся домой вместе с ним
static var own := {}
static var away := {}


# clean: сохранения ещё нет, вор начинает с чистого листа
func begin(clean := false) -> void:
	if clean:
		away = {}
	own = {"known": known, "old": old, "quiet": quiet}


# в чужом городе советы свои: что знал дома, того не повторяют
func visit() -> void:
	known = own.get("known", {}).duplicate()
	old = own.get("old", false)
	quiet = own.get("quiet", false)


func data() -> Dictionary:
	return {"known": known.keys(), "old": old, "quiet": quiet}


func restore(d, begun: bool) -> void:
	known = {}
	now = ""
	old = not d is Dictionary and begun
	quiet = d is Dictionary and bool(d.get("quiet", false))
	if d is Dictionary:
		old = bool(d.get("old", false))
		if d.get("known") is Array:
			for id in d["known"]:
				if id is String and LIST.has(id):
					known[id] = true
	known.merge(away)
	begin()


# новичку сами, старой игре только по слову «Всем»
func live(g) -> bool:
	var how := int(Opt.v["tips"])
	return g.tutor.enabled and (how == 2 or how == 1 and not old and not quiet)


func learn(id: String) -> void:
	known[id] = true


func _close(g, done: bool) -> void:
	if done or float(read.get(now, 0.0)) >= READ:
		learn(now)
		if g.foreign:
			away[now] = true
		g._save()
	now = ""
	at = Vector2.INF
	rest = REST


func update(g, dt: float) -> void:
	bye_t = maxf(0.0, bye_t - dt)
	if not live(g) or g.school.active or g.mode != "play" or g.lvl == null:
		now = ""
		return
	for id in LIST:
		if not known.has(id) and did(g, id):
			learn(id)
			if g.foreign:
				away[id] = true
			if id == now:
				bye = now
				bye_t = 1.1
				g._sfx("good", null, -8.0)
				_close(g, true)
	_water = g.Needs.water
	_food = g.hunger
	rest = maxf(0.0, rest - dt)
	look -= dt
	if now != "":
		t += dt
		read[now] = float(read.get(now, 0.0)) + dt
		if _backspace(g, dt):
			return
		if look <= 0.0:
			look = 0.1
			_scan(g)
		var p = spot(g, now) if _free(g, now in HOT) else null
		lost = 0.0 if p != null else lost + dt * (1.0 if _free(g, now in HOT) else 5.0)
		if p != null:
			at = p
		if t > LIFE:
			_close(g, true)
		elif lost > 0.9:
			_close(g, false)
		return
	held = 0.0
	if look > 0.0:
		return
	look = 0.25
	var calm := rest <= 0.0 and _free(g, false)
	if not calm and not _free(g, true):
		return
	_scan(g)
	for id in LIST:
		if known.has(id) or not calm and not id in HOT:
			continue
		var p = spot(g, id)
		if p != null:
			now = id
			at = p
			t = 0.0
			lost = 0.0
			g._sfx("paper", null, -10.0)
			return


# Backspace — понятно. Держать — убрать все советы
func _backspace(g, dt: float) -> bool:
	if Input.is_key_pressed(KEY_BACKSPACE):
		held += dt
		if held >= HOLD:
			quiet = true
			if int(Opt.v["tips"]) == 2:
				Opt.put("tips", 1)
			held = 0.0
			_close(g, true)
			g._say("Советов больше не будет. Вернуть их: Настройки, Экран, «Советы: всем».", 5.0)
			return true
	elif held > 0.0:
		held = 0.0
		_close(g, true)
		return true
	return false


# руки и глаза свободны. hot — совет нужен прямо в погоне
func _free(g, hot: bool) -> bool:
	var h = g.hero
	if h.dead or g.scene != null or g.jail != null or g.inspect != null or Talk.on != null or g.title_t > 0.0 or h.trade != null or g.tutor.current(g) != "":
		return false
	if not g.Bosses.F.is_empty() or not g.Guild.show.is_empty() or not g.Guild.flee.is_empty() or g.Fest.tug != null or g.net.swapped:
		return false
	if hot:
		return true
	if h.hide != null or h.pick != null or h.steal != null or h.rope != null or h.ride != null or g.Yard.building:
		return false
	for e in g.enemies:
		if not e.dead and not g._is_civ(e) and e.state == "chase" and not e.far:
			return false
	return true


# что лежит рядом: вещь каждого вида, ближайшая
func _scan(g) -> void:
	_near = {}
	var h: Vector2 = g.hero.pos
	for p in g.props:
		if p["taken"] or p["kind"] == "deco":
			continue
		var d: float = h.distance_to(p["pos"])
		if d > NEAR or not _seen(g, h, p["pos"]):
			continue
		for k in [p["kind"], p["name"]]:
			if k == "rope_ladder" and p.get("label", "") == "Залезть на площадку":
				k = "perch"
			if not _near.has(k) or _near[k][0] > d:
				_near[k] = [d, p["pos"]]


# за стеной не считается
static func _seen(g, from: Vector2, to: Vector2) -> bool:
	var n := int(from.distance_to(to) / 20.0)
	for k in range(1, n - 1):
		if g._blocked(from.lerp(to, float(k) / n), 4.0):
			return false
	return true


func _by(k: String, up := 96.0):
	return _near[k][1] + Vector2(0, -up) if _near.has(k) else null


# где показать: точка над вещью, INF — просто карточка, null — сейчас не к месту
func spot(g, id: String):
	var h = g.hero
	var city: bool = g.town != null and not g.houses.on
	match id:
		"cut":
			if h.rope != null and h.rope["phase"] == g.Ropes.Phase.WALK and not h.rope["r"]["cut"] and not g.Ropes.riders(g, h.rope["r"]).is_empty():
				return Vector2.INF
		"coins":
			if city and g._means() >= g.Sochki.COST and g._clock_is_day() and h.rope == null and h.hide == null and g.Sochki.wait <= 0.0:
				for e in g.enemies:
					if not e.dead and not g._is_civ(e) and e.type != "hound" and e.state == "chase" and not e.far and e.pos.distance_to(h.pos) < 420.0:
						return Vector2.INF if g.Sochki._who(g, g.Sochki._land(g)).size() >= g.Sochki.FEW else null
		"line":
			for l in g.parkour.lines:
				if minf(h.pos.distance_to(l["a"]), h.pos.distance_to(l["b"])) < NEAR or g.Lines.on(h):
					return Vector2.INF
		"rope":
			if h.rope != null and h.rope["phase"] == g.Ropes.Phase.WALK and not g.Ropes.on_ledge(h.rope["r"], h.rope["u"]):
				return Vector2.INF
		"tent":
			if h.rope != null and h.rope["phase"] == g.Ropes.Phase.WALK and g.Ropes.on_ledge(h.rope["r"], h.rope["u"]):
				var c = g.Tents.find(h.pos, Vector2.ZERO, g.Tents.REACH)
				return c["pos"] + Vector2(0, -92) if c != null else null
		"food":
			return Vector2.INF if g.hunger < 45.0 else null
		"water":
			if g.Needs.water < 50.0:
				for k in ["well", "fountain", "hauz"]:
					if _near.has(k):
						return _by(k)
				return Vector2.INF
		"cold":
			return Vector2.INF if g.Frost.on(g) and g.Frost.warm < 85.0 else null
		"sack":
			return Vector2.INF if city and not h.bag.is_empty() else null
		"brand":
			return _by("trade", 130.0) if h.bag.any(func(b): return g.GOODS[b["id"]].has("mark")) else null
		"poster":
			return _by("poster", 84.0)
		"mask":
			return Vector2.INF if city and g.bounty.gold > 0 and not g._clock_is_day() else null
		"robe":
			return _by("robe", 104.0)
		"ward":
			return Vector2.INF if g.Ward.danger(g) or now == id and g.enemies.any(func(e): return e.state == "chase" and not e.dead) else null
		"wall":
			if g.wall_known == 0 and h.moving and not h.sneaking and h.run_t > 0.5 and h.roll_t <= 0.0:
				var w: Dictionary = g.Leaps.Walls.near(g, g.inp["move"])
				return Vector2.INF if not w.is_empty() and w["t"] != Vector2.ZERO or now == id else null
			return Vector2.INF if now == id else null
		"ladder":
			return _by("rope_ladder", 150.0)
		"perch":
			return _by("perch", 150.0)
		"skin":
			for t in g.Hides.near(g):
				if t["pos"].distance_to(h.pos) < NEAR:
					return t["pos"] + Vector2(0, -70)
		"skid":
			return Vector2.INF if not g.Skids.ahead(g, Vector2.RIGHT, 330.0).is_empty() else null
		"hatch":
			return _by("vault_hatch", 60.0)
		"vault":
			return Vector2.INF if g.Vaults.on(g) else null
		"node":
			return _by("node", 120.0)
		"haul":
			return Vector2.INF if city and _load(g) > 0 else null
		"lot", "build", "trade", "cook", "bed", "mats", "give", "wait":
			return _land(g, id)
		"stone":
			return _by("rune_stone", 84.0)
		"seat":
			return Vector2.INF if g.runes.sum(g.runes.bag) > 0 else null
		"map":
			return Vector2.INF if city else null
		"smith":
			for e in g.enemies:
				if e.job.get("master", "") == "temirchi" and not e.dead and e.pos.distance_to(h.pos) < NEAR and _seen(g, h.pos, e.pos):
					return e.pos + Vector2(0, -106)
	return null


# участок: вывеска на улице, а внутри стройка и хозяйство
func _land(g, id: String):
	if id == "lot":
		if g.town == null or g.houses.on or not g.Yard.own(g).is_empty() or g.Lavka.locked(g):
			return null
		for d in g.houses.near_map.get(g.houses._spot_key(g.hero.pos), []):
			if d["kind"] == "mine" and d["at"].distance_to(g.hero.pos) < NEAR:
				return d["at"] + Vector2(0, -120)
		return null
	var E = g.Yard.Estate
	if id in ["mats", "wait"]:
		for l in g.Yard.own(g):
			if id == "wait" and E.busy(l) or id == "mats" and E.left(l).keys().any(func(r): return E.mine(g, r) < int(E.left(l)[r])):
				return Vector2.INF
		return null
	var lot: Dictionary = g.Stead.lot_here(g)
	if lot.is_empty():
		return null
	match id:
		"trade":
			if g.mode == "lair" or not lot["shop"]["goods"].is_empty():
				return null
			for k in lot["blocks"]:
				if lot["blocks"][k][0] == "counter" and g.Yard.whole(lot, k):
					return g.Yard.foot(g, g.Yard.cell(k)) + Vector2(0, -64)
			return null
		"build", "give":
			var man = E.body(g)
			if man == null or id == "build" and not known.has("trade") or id == "give" and not E.left(lot).keys().any(func(r): return E.mine(g, r) > 0):
				return null
			return man.pos + Vector2(0, -106)
	var kind: Array = ["kazan", "tandir"] if id == "cook" else ["bed_plot"]
	return g.Stead.near["pos"] + Vector2(0, -96) if String(g.Stead.near.get("kind", "")) in kind else null


func _load(g) -> int:
	return g.Yard.load_n() + g.smithy.bag


# игрок сделал это сам: совет уже не нужен
func did(g, id: String) -> bool:
	var h = g.hero
	match id:
		"cut": return h.rope != null and h.rope["phase"] == g.Ropes.Phase.CUT
		"coins": return g.Sochki.toss > 0.0
		"line": return g.Lines.on(h) and h.ride["u"] > h.ride["len"] * 0.8
		"rope": return h.rope != null and bool(h.rope.get("fast", false)) and float(h.rope.get("w", 0.0)) > 0.25
		"tent": return h.roll_t > 0.0 and g.Tents.above(h)
		"food": return g.hunger > _food + 2.0 or g.Meals.on()
		"water": return g.Needs.water > _water + 4.0
		"cold": return false
		"sack": return now == id and h.bag.is_empty()
		"brand": return now == id and h.bag.is_empty()
		"poster": return not g.bounty.torn.is_empty()
		"mask": return g.Mask.on
		"robe": return g.Robe.on != ""
		"ward": return h.ward_on and h.ward_seen > 0.0
		"wall": return g.wall_known > 0 or g.Leaps.Walls.on(h) and float(h.leap.get("dist", 0.0)) > 60.0
		"ladder": return h.rope != null and not h.rope["r"].get("perch", false)
		"perch": return h.rope != null and h.rope["r"].get("perch", false)
		"skin": return h.ride != null and h.ride.get("how", "") == "skin" and h.ride["boost"]
		"skid": return h.roll_t > 0.0 and h.dodge == "slide"
		"hatch": return g.Vaults.on(g)
		"vault": return not g.Vaults.got.is_empty() or h.ride != null and h.ride.get("how", "") == "hang"
		"node": return _load(g) > 0
		"haul": return now == id and _load(g) == 0
		"lot": return not g.Yard.own(g).is_empty()
		"build": return g.Yard.Estate.opened
		"mats": return now == id and g.Way.pin.get("key", "").begins_with("res:")
		"give": return g.Yard.Estate.gave
		"trade": return g.Yard.own(g).any(func(l): return not l["shop"]["goods"].is_empty())
		"cook": return not g.den.cook.is_empty()
		"bed": return g.Stead.beds(g).any(func(b): return String(b["crop"]) != "")
		"stone": return g.runes.total() > 0 or g.runes.sum(g.runes.bag) > 0
		"seat": return not g.runes.body.is_empty() or g.runes.arms.values().any(func(a): return not a.is_empty())
		"map": return g.Way.used
		"smith": return Talk.on != null and now == id
	return false


func words(g, id: String) -> String:
	return String(LIST[id][2]).format({"cap": g.Yard.cap(g), "where": "на свой двор" if not g.Yard.own(g).is_empty() else "домой"})


# ---------- рисунок ----------

# стрелка над вещью
func draw_mark(g, c: CanvasItem) -> void:
	if now == "" or at == Vector2.INF or t < 0.15:
		return
	var y := at.y + roundf(sin(g.time * 5.0) * 5.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(at.x - 18, y - 17), Vector2(at.x + 18, y - 17), Vector2(at.x, y + 9)]), Color("20192c"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(at.x - 13, y - 14), Vector2(at.x + 13, y - 14), Vector2(at.x, y + 4)]), Color("f4d03f"))


func draw(g, c: CanvasItem) -> void:
	var id := now if now != "" else (bye if bye_t > 0.0 else "")
	if id == "" or g.pause.open != "":
		return
	card(g, c, id, smoothstep(0.0, 0.25, t) if now != "" else smoothstep(0.0, 0.3, bye_t), now == "", held / HOLD)


static func _keys_wide(f: Font, keys: Array) -> float:
	var w := 0.0
	for k in keys:
		w += maxf(34.0, f.get_string_size(Opt.say(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 20.0) + 8.0
	return w


# карточка: картинка, тема, слова и клавиши. show — выезжает сверху, done — сделано
func card(g, c: CanvasItem, id: String, show: float, done: bool, hold := 0.0, top := 12.0) -> void:
	var f := ThemeDB.fallback_font
	var q: Array = LIST[id]
	var line: String = Opt.say(words(g, id))
	var size := 19
	var kw := _keys_wide(f, q[1])
	while size > 15 and f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + kw + 104.0 > 940.0:
		size -= 1
	var w := maxf(f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, 330.0) + kw + 104.0
	var r := Rect2(640.0 - w / 2.0, top - (1.0 - show) * 84.0, w, 66)
	Frame.panel(c, r)
	c.draw_rect(Rect2(r.position + Vector2(9, 8), Vector2(54, 50)), Color(0, 0, 0, 0.28))
	_icon(g, c, String(q[3]), Rect2(r.position + Vector2(11, 10), Vector2(50, 46)))
	c.draw_string(f, r.position + Vector2(76, 23), "ГОТОВО" if done else String(q[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("9fe08a") if done else Color("8ed3c7"))
	if done:
		Frame.star(c, r.position + Vector2(76 + 74, 18), 5.0, Color("9fe08a"), Color("e8ffd8"))
	else:
		c.draw_string(f, Vector2(r.position.x, r.position.y + 21), "Backspace: понятно, держать: убрать все", HORIZONTAL_ALIGNMENT_RIGHT, w - 16.0 - kw, 11, Color(1, 1, 1, 0.5))
	c.draw_string(f, r.position + Vector2(76, 47), line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("fff0d4"))
	var x := r.end.x - kw - 6.0
	for k in q[1]:
		x += preload("res://school.gd").keycap(c, f, Vector2(x, r.position.y + 16), k, 0.5 + 0.5 * sin(g.time * 5.0)) + 8.0
	if hold > 0.0:
		c.draw_rect(Rect2(r.position + Vector2(10, 61), Vector2((w - 20.0) * hold, 2)), Color("ffb07a"))


func _icon(g, c: CanvasItem, name: String, box: Rect2) -> void:
	if name == "poster":
		g.bounty.paper(c, box.get_center() + Vector2(0, 2), maxi(1, g.bounty.gold), 0.86)
		return
	if name == "robe":
		var art: Texture2D = g.Robe.Art.line("linered", true, 0, 5.0)
		var part := Rect2(art.get_width() * 0.5 - art.get_height() * 0.42, art.get_height() * 0.08, art.get_height() * 0.84, art.get_height() * 0.78)
		c.draw_texture_rect_region(art, box, part)
		return
	var tx: Texture2D = null
	if name == "rope":
		tx = Pix.detailed("rig:hero:right:tight", 2)
		c.draw_line(box.position + Vector2(0, 42), Vector2(box.end.x, box.position.y + 42), Color("20192c"), 5.0)
		c.draw_line(box.position + Vector2(0, 42), Vector2(box.end.x, box.position.y + 42), Color("e0c890"), 2.0)
	elif name == "":
		# вор бежит по стене
		tx = Pix.detailed("rig:hero:right:wallrun_r", 2)
	elif name.begins_with("b:"):
		tx = B.tex(name.substr(2))
	else:
		tx = Pix.tex(name)
	if tx == null:
		return
	var s: Vector2 = tx.get_size()
	var k := minf(box.size.x / s.x, box.size.y / s.y)
	c.draw_texture_rect(tx, Rect2(box.get_center() - s * k * 0.5, s * k), false)
