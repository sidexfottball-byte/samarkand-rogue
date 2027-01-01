extends RefCounted
# Первая глава новой игры вместо уроков в подвале. Всё на одной площади у дома, рядом с Базаром.
# Одно задание учит одной вещи: лепёшка (ходить и брать), кошель (воровать), сбыт (сумка), стража (перекат и бочка),
# сундук (отмычки), свой клинок (верстак в логове) — и дальше к меняле (weight.gd, belt.gd, bosses.gd).
# Где стоять и что жать, показывают кольцо с клавишей, стрелка цели и карточка сверху. Старые сохранения главу не видят.
# Проверка: tools/chapter_test.gd
const TS := 48.0
const Pix := preload("res://pix.gd")
const Frame := preload("res://frame.gd")
const Talk := preload("res://talk.gd")
const Places := preload("res://places.gd")
const Bench := preload("res://bench.gd")
const Pointer := preload("res://pointer.gd")
const Lair := preload("res://lair_school.gd")

const DONE := 99
const KNIFE := "wood_dagger"
const TRINKET := "chai"
const GOLD := Color("ffcf4a")
# где что стоит, плитки квартала «home»
const AT := {"salim": Vector2(36.6, 17.2), "bread": Vector2(43.6, 17.8), "mark": Vector2(32.4, 19.6), "barrel": Vector2(42.4, 21.0), "chest": Vector2(30.2, 17.8)}
# имя шага, заголовок, что делать, клавиши
const STEPS := [
	["up", "Наверх", "Салим ждёт на площади у твоей двери. Подойди к туннелю в стене и выйди.", ["W A S D", "E"]],
	["bread", "Лепёшка", "Подойди к лепёшке и возьми её.", ["W A S D", "E"]],
	["pocket", "Чужой кошель", "Зайди зеваке за спину. Нажми E, потом ещё раз E, когда бегунок в зелёном.", ["SHIFT тихо", "E"]],
	["sell", "Сбыт", "Чай у тебя в сумке. Нажми TAB, посмотри и закрой сумку.", ["TAB"]],
	["hide", "Стража", "Перекатись, а потом залезь в бочку и посиди.", ["ПРОБЕЛ", "E"]],
	["lock", "Закрытый сундук", "Открой сундук отмычкой: E, потом E, когда метка в зелёном.", ["E"]],
	["craft", "Свой клинок", "Спустись в логово, найди верстак и собери деревянный нож.", ["E", "ЛКМ"]],
	["go", "Меняла", "Нож есть. Иди на Базар: пора поговорить с менялой.", ["M карта"]],
]
# что Салим говорит в начале шага
const WORDS := {
	"bread": "Сперва поешь: голодный вор шумит животом. Лепёшка на столе.",
	"pocket": "Видишь зеваку? Кошель берут только со спины и без шума. В лицо не лезь.",
	"sell": "Что взял, то лежит в сумке. Открой её и посмотри. Потом неси мне: я куплю. Своя лавка у тебя будет позже.",
	"hide": "Поймают — не дерись со всеми. Перекат уводит из-под удара, а в бочке тебя не найдут.",
	"lock": "Лучшее добро лежит под замком. Вот отмычки. В моём сундуке монеты и два полена: они тебе пригодятся.",
	"craft": "Свой старый верстак я уже снёс тебе в логово. Из двух поленьев выйдет нож. На верстаке делают оружие, мебель и всё для дома: купить это нельзя.",
	"go": "Теперь ты не пустой. Меняла Абдулла обсчитывает весь Базар, и у него первый кусок скрижали.",
}

static var force := false          # для проверки
static var seen_bag := false
static var rolled := false
static var hid := 0.0
static var told := -1              # о каком шаге Салим уже сказал сам
static var t := 0.0
static var under := false          # карточка сейчас внизу


static func wanted(g) -> bool:
	return force or not g.scn and not g.autotest


static func step(g) -> int:
	return int(g.story.get("ch1", -1))


static func active(g) -> bool:
	var k := step(g)
	return k >= 0 and k < STEPS.size() and wanted(g) and not g.foreign and not g.net.swapped and not g.net.with_friend()


static func now(g) -> String:
	return STEPS[step(g)][0] if active(g) else ""


# идёт обучение (эта глава или вторая): праздники, ночные напасти и прохожие ждут
static func calm(g) -> bool:
	return active(g) or g.Chapter2.active(g)


# сумку открыли. Зовётся и при открытой сумке: игра в это время стоит и tick не идёт (game.gd _process)
static func peek(g) -> void:
	if not seen_bag and g.mode in ["play", "lair"] and g.pause.open == "inv" and now(g) == "sell":
		seen_bag = true
		told = -1      # закрыл сумку рядом с Салимом — он заговорит сам


# карточка уходит вниз, когда цель в верхней половине экрана: не закрывать туннель и тех, к кому идут
static func low(g, at: Vector2) -> bool:
	var view: Vector2 = g.den.cam(g) + g.Lounge.shift if g.mode == "lair" else g.cam_view
	under = (at.y - view.y) * g.zoom < (430.0 if under else 370.0)      # запас, чтобы не прыгала туда-сюда
	return under or g.houses.on


static func begin(g) -> void:
	g.story["ch1"] = 0
	g.tutor.done = true      # прежние подсказки первого забега не нужны: глава ведёт сама
	if g.first_out:
		g.clock = g.FIRST_EVENING - 60.0      # как после прежних уроков: на площадь выходит светлым вечером, а не ночью
	_clear()
	Lair.begin(g)      # сперва урок в самом логове (lair_school.gd)
	g._save()


static func _clear() -> void:
	seen_bag = false
	rolled = false
	hid = 0.0
	told = -1


# ---------- что стоит на площади ----------

static func fill(g, id: String) -> void:
	if id != "home":
		return
	var salim: Vector2 = AT["salim"]
	var p := Places._use(g, "ch_salim", salim.x, salim.y, [[Vector2(0, -8), 16.0]], "Поговорить: Салим", func(gm, _p): talk(gm))
	p["draw"] = func(c, q): g.streets.person(c, "merchant", q["pos"], Vector2.DOWN, g.time, true)
	var bread: Vector2 = AT["bread"]
	Places._use(g, "non", bread.x, bread.y, [], "Взять лепёшку", func(gm, _p): take_bread(gm))["ch"] = "bread"
	p["ch"] = "salim"
	var barrel: Vector2 = AT["barrel"]
	g._prop("hbarrel", barrel.x, barrel.y, g._circ(22), false, "hide", {"hide": "barrel", "label": "Залезть в бочку", "ch": "barrel"})
	var chest: Vector2 = AT["chest"]
	g._prop("chest", chest.x, chest.y, g._circ(20), false, "chest", {"locked": true, "pins": 1, "value": 20, "label": "Сундук Салима", "time": 0.0, "speed": 0.7, "ch": "chest"})
	var e = g._civ("citizen", "citizen2", (AT["mark"] + g.build_off) * TS)
	e.nm = "Зевака"
	e.face = PI / 2.0
	e.job = {"practice": true}


static func _prop(g, what: String) -> Dictionary:
	for p in g.props:
		if p.get("ch", "") == what:
			return p
	return {}


static func _mark(g):
	for e in g.enemies:
		if e.job.has("practice"):
			return e
	return null


# вне главы вещей на площади нет: уехали далеко и никому не мешают
static func _show(p: Dictionary, on: bool) -> void:
	if p.is_empty() or on == not p.has("ch_at"):
		return
	if on:
		p["pos"] = p["ch_at"]
		p["cols"] = p["ch_cols"]
		p.erase("ch_at")
		p.erase("ch_cols")
	else:
		p["ch_at"] = p["pos"]
		p["ch_cols"] = p["cols"]
		p["pos"] = Vector2(-9000, -9000)
		p["cols"] = []


# ---------- ход главы ----------

static func tick(g, dt: float) -> void:
	t += dt
	Lair.tick(g, dt)
	var on := active(g)
	if calm(g):
		g.streets.event_time = 0.0      # прохожий со своей бедой не лезет в урок
	if g.town != null and g.mode == "play":
		for what: String in ["salim", "bread", "barrel", "chest"]:
			_show(_prop(g, what), on)
		var m = _mark(g)
		if m != null:
			m.gone = not on
	if not on or g.scene != null:
		return
	var h = g.hero
	var id := now(g)
	var m2 = _mark(g)
	if m2 != null and g.town != null and not m2.robbed:      # стоит и зевает на месте
		m2.pos = (AT["mark"] + g.town.cell_off("home")) * TS
		m2.face = PI / 2.0
		m2.state = "idle"
		if h.pick == null:
			m2.alert = 0.0
	if g.mode == "play" and told != step(g) and WORDS.has(id) and Talk.on == null and g.pause.open == "" and not g.houses.on:
		var s := _prop(g, "salim")
		if not s.is_empty() and h.pos.distance_to(s["pos"]) < 170.0:
			told = step(g)
			talk(g)
	match id:
		"up":
			if g.mode == "play" and g.town != null:
				_next(g, 0)
		"bread":
			var b := _prop(g, "bread")
			if b.get("taken", false):
				_next(g, 5)
		"pocket":
			if m2 != null and m2.robbed:
				g._to_bag(TRINKET)
				_next(g, 5)
		"hide":
			rolled = rolled or h.roll_t > 0.0
			hid = hid + dt if rolled and h.hide != null else 0.0
			if hid > 1.2:
				g.Yard.picks = maxi(g.Yard.picks, 6)
				_next(g, 5)
		"sell":
			peek(g)      # новый чай тут не выдаётся: выброшенный и подобранный двоился бы
		"lock":
			if g.mode == "play":
				g.Yard.picks = maxi(g.Yard.picks, 1)
			if _prop(g, "chest").get("taken", false):
				g.Yard.gain(g, "wood", 2)
				g._float("+2 дерева", h.pos + Vector2(-40, -120), Color("d9a25a"))
				Bench.look["bench"] = KNIFE
				_next(g, 0)
		"craft":
			if g.mode == "lair":
				bench_gift(g)
			if has_knife(g):
				_next(g, 10)
			elif g.Yard.have(g, "wood") < 2 and g.pause.open != "craft":
				g.Yard.gain(g, "wood", 2 - g.Yard.have(g, "wood"))
		"go":
			if g.mode == "play" and g.lvl.key == "bazaar":
				_finish(g, 30)


# у новичка в логове только наковальня: верстак Салим отдаёт сейчас, а не после первого хозяина (nest.gd)
static func bench_gift(g) -> void:
	var U = g.Yard.Burrow
	if not U.ready or U.lot["blocks"].values().any(func(b): return b[0] == "workbench"):
		return
	if U._place(g, "workbench", Vector2i(0, 6)):
		if not U.Nest.has("bench"):
			U.Nest.done.append("bench")
		U.rebuild()
		g._save()


static func has_knife(g) -> bool:
	var h = g.hero
	return h.weapon != null and h.weapon["id"] == KNIFE or h.inv.any(func(q): return q.get("id", "") == KNIFE) or g.stock_inv.any(func(q): return q is Dictionary and q.get("id", "") == KNIFE)


static func take_bread(g) -> void:
	if now(g) != "bread":
		g._say("Сперва поговори с Салимом.", 2.5)
		return
	var b := _prop(g, "bread")
	b["taken"] = true
	g._sfx("eat", null, 0.0)


static func _pay(g, coins: int) -> void:
	if coins > 0:
		g.hero.coins += coins
		g._fx_coins(g.hero.pos)
		g._float("+%d" % coins, g.hero.pos + Vector2(0, -90), Color("f4d03f"))


static func _next(g, coins: int) -> void:
	_pay(g, coins)
	g._sfx("good", null, 0.0)
	g.story["ch1"] = step(g) + 1
	seen_bag = false
	rolled = false
	hid = 0.0
	g._save()


static func _finish(g, coins: int) -> void:
	_pay(g, coins)
	g._sfx("good", null, 0.0)
	g.story["ch1"] = DONE
	if coins == 0:      # пропустил обучение: и вторую главу не начинаем
		g.story["ch2"] = DONE
	g.tutor.schooled = true
	g._save()


static func sell(g) -> int:
	var sum := 0
	for it in g.hero.bag:
		sum += int(g.GOODS.get(it.get("id", ""), {}).get("value", 0))
	g.hero.bag.clear()
	_pay(g, sum)
	_next(g, 0)
	return sum


static func talk(g) -> void:
	var id := now(g)
	if id == "":
		return
	told = step(g)
	var line: String = WORDS.get(id, "Всё по порядку. Смотри наверх экрана: там сказано, что делать.")
	var opts := [{"t": "Понял", "act": func(): return ""}]
	if id == "sell":
		if not seen_bag:
			line += " Сперва загляни в сумку: нажми TAB, посмотри и закрой."
		elif g.hero.bag.is_empty():      # выбросил или оставил: урок не застревает и даром ничего не даёт
			line = "Сумка пустая? Обронил где-то. Ладно, на первый раз прощаю."
			opts = [{"t": "Учи дальше", "act": func():
				_next(g, 0)
				return ""}, {"t": "Сейчас подберу", "act": func(): return ""}]
		else:
			var sum := 0
			for it in g.hero.bag:
				sum += int(g.GOODS.get(it.get("id", ""), {}).get("value", 0))
			opts = [{"t": "Отдать добычу за %d монет" % sum, "act": func():
				sell(g)
				return ""}]
	if id == "bread":      # пропустить можно только в самом начале и с переспросом
		opts.append({"t": "Пропустить обучение", "act": func():
			return {"line": "Точно? Тогда про кошельки, сумку, отмычки и верстак я не расскажу.", "opts": [
				{"t": "Нет, учи дальше", "act": func(): return ""},
				{"t": "Да, пропустить", "act": func():
					_finish(g, 0)
					return ""}]}})
	Talk.open(g, null, "Ходжа Салим", "merchant", line, opts)


# ---------- куда идти ----------

static func goal(g) -> Dictionary:
	if Lair.on(g):
		return {"id": "ch1", "text": Lair.goal_text(g), "pay": 0}
	return {"id": "ch1", "text": "Задание %d из %d: %s" % [step(g) + 1, STEPS.size(), STEPS[step(g)][1]], "pay": 0}


# место в городе, куда сейчас надо
static func spot(g) -> Vector2:
	var id := now(g)
	if g.town == null:      # ушли под землю: там главе показывать нечего
		return g.hero.pos
	var off: Vector2 = g.town.cell_off("home")
	match id:
		"bread":
			return (AT["bread"] + off) * TS
		"lock":
			return (AT["chest"] + off) * TS
		"pocket":
			var m = _mark(g)
			return m.pos if m != null else (AT["mark"] + off) * TS
		"sell":
			return (AT["salim"] + off) * TS
		"hide":
			return (AT["barrel"] + off) * TS
		"craft":
			return (off + Vector2(40.0, 14.6)) * TS
		"go":
			var c: Dictionary = g.town.cell_of("bazaar")
			for p in c.get("props", []):
				if p["name"] == "boss_gate":
					return p["pos"]
			return c["start"] * TS
	return (AT["salim"] + off) * TS


# в логове: туннель наружу или верстак
static func lair_spot(g) -> Vector2:
	if Lair.on(g) and Lair.spot(g) != Vector2.INF:
		return Lair.spot(g)
	if now(g) == "craft":
		var U = g.Yard.Burrow
		for k: String in U.lot["blocks"]:
			if U.lot["blocks"][k][0] == "workbench":
				var v: PackedStringArray = k.split(",")
				return U.foot(Vector2i(int(v[0]), int(v[1])))
	return g.den.MOUTH + Vector2(0, 20)


static func _key(g) -> String:
	match now(g):
		"pocket":
			var m = _mark(g)
			return "E" if m != null and g.hero.pos.distance_to(m.pos) < 60.0 else "СЗАДИ"
		"sell":
			return "TAB" if not seen_bag else "E"
		"go":
			return ""
	return "E"


# ---------- вид ----------

# кольцо и клавиша над тем, что нужно (в мире: город и логово)
static func mark(g, c: CanvasItem) -> void:
	if Lair.on(g):
		Lair.mark(g, c)
		return
	if not active(g) or g.pause.open != "" or Talk.on != null:
		return
	var at := Vector2.INF
	if g.mode == "lair":
		at = lair_spot(g)
	elif g.mode == "play" and g.town != null and not g.houses.on and now(g) != "up":
		at = spot(g)
	if at == Vector2.INF:
		return
	var beat := 0.5 + 0.5 * sin(t * 5.0)
	c.draw_set_transform(at + Vector2(0, -4), 0.0, Vector2(1.0, 0.55))
	c.draw_arc(Vector2.ZERO, 30.0 + 5.0 * beat, 0.0, TAU, 32, Color(0.07, 0.05, 0.05, 0.8), 7.0)
	c.draw_arc(Vector2.ZERO, 30.0 + 5.0 * beat, 0.0, TAU, 32, GOLD, 3.5)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Pointer.over(c, at, _key(g), t)


static func _cap(c: CanvasItem, mid: Vector2, key: String) -> void:
	var f := ThemeDB.fallback_font
	var w := maxf(30.0, f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16.0)
	var r := Rect2(mid.x - w / 2.0, mid.y - 15, w, 30)
	c.draw_rect(r.grow(3), Color(0.07, 0.05, 0.05, 0.9))
	c.draw_rect(r, Color("f4ead0"))
	c.draw_rect(Rect2(r.position.x, r.end.y - 5, w, 5), Color("c9b98e"))
	c.draw_string(f, Vector2(r.position.x, mid.y + 5), key, HORIZONTAL_ALIGNMENT_CENTER, w, 16, Color("20192c"))


# карточка сверху, стрелка к краю в логове и подсказка прямо на верстаке
static func draw(g, c: CanvasItem) -> void:
	if Lair.on(g):
		Lair.draw(g, c)
		return
	if not active(g) or g.scene != null or g.jail != null or g.inspect != null or not g.Stage.on.is_empty():
		return
	if g.pause.open == "craft":
		_bench(g, c)
		return
	if g.pause.open != "" or Talk.on != null or g.mode != "play" and g.mode != "lair":
		return
	var s: Array = STEPS[step(g)]
	var text: String = s[2]
	var keys: Array = s[3]
	if s[0] == "sell" and seen_bag:
		text = "Подойди к Салиму, нажми E и выбери «Отдать добычу»."
		keys = ["E"]
	card(c, "Задание %d из %d · %s" % [step(g) + 1, STEPS.size(), s[1]], text, keys, low(g, lair_spot(g) if g.mode == "lair" else spot(g)))
	if g.mode == "lair" or g.town != null and not g.houses.on and now(g) != "up":
		Pointer.edge(g, c, lair_spot(g) if g.mode == "lair" else spot(g), t)


static var _said := ""      # что на карточке и с какой поры: прочитанное сворачивается в одну строку и не закрывает город
static var _since := 0
const FOLD := 7000          # через столько миллисекунд


# карточка задания сверху: заголовок, что делать, клавиши (ей же пишет вторая глава)
static func card(c: CanvasItem, head: String, text: String, keys: Array, low := false, fold := true) -> void:      # low: внизу, чтобы не закрыть комнату
	var f := ThemeDB.fallback_font
	if _said != head + text:
		_said = head + text
		_since = Time.get_ticks_msec()
	if fold and Time.get_ticks_msec() - _since > FOLD:
		var wide := f.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 28.0
		var strip := Rect2(640 - wide / 2.0, 672.0 if low else 92.0, wide, 26)
		c.draw_rect(strip, Color(0.07, 0.05, 0.05, 0.7))
		c.draw_string(f, Vector2(strip.position.x, strip.position.y + 18), head, HORIZONTAL_ALIGNMENT_CENTER, wide, 14, GOLD)
		return
	var size := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, 440.0, 15, 4)
	var box := Rect2(640 - 235, 92, 470, size.y + (70 if not keys.is_empty() else 40))
	if low:
		box.position.y = 700.0 - box.size.y
	Frame.panel(c, box, 1.0, false)
	c.draw_string(f, Vector2(box.position.x, box.position.y + 22), head, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 14, GOLD)
	c.draw_multiline_string(f, Vector2(box.position.x + 15, box.position.y + 28 + f.get_ascent(15)), text, HORIZONTAL_ALIGNMENT_CENTER, 440.0, 15, 4, Color.WHITE)
	var widths := keys.map(func(k): return maxf(30.0, f.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16.0))
	var x: float = 640.0 - (widths.reduce(func(a, b): return a + b, 0.0) + 14.0 * (keys.size() - 1)) / 2.0
	for i in keys.size():
		_cap(c, Vector2(x + widths[i] / 2.0, box.end.y - 20), keys[i])
		x += widths[i] + 14.0

# что подсветить в окне верстака: сперва строку ножа в книге, потом готовый нож
static func bench_hint(g) -> Array:
	if now(g) != "craft" or Bench.kind != "bench":
		return []
	var made: Dictionary = Bench.made(g)
	if made.get("key", "") == KNIFE:
		return [Bench.OUT, "Щёлкни: забери нож"]
	var list: Array = Bench.recipes(g)
	for i in list.size():
		if list[i]["key"] == KNIFE:
			if i >= Bench.top and i < Bench.top + Bench.ROWS:
				return [Bench.row_box(i - Bench.top), "Щёлкни рецепт: деревья разложатся сами"]
			return [Bench.BOOK, "Крути колесо: ищи «Деревянный нож»"]
	return []


static func _bench(g, c: CanvasItem) -> void:
	var hint := bench_hint(g)
	if hint.is_empty():
		return
	var r: Rect2 = hint[0]
	var beat := 0.5 + 0.5 * sin(t * 5.0)
	c.draw_rect(r.grow(5.0 + 4.0 * beat), GOLD, false, 4.0)
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(hint[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 28.0
	var at := Rect2(clampf(r.get_center().x - w / 2.0, 100.0, 1180.0 - w), 14, w, 34)
	Frame.panel(c, at, 1.0, false)
	c.draw_string(f, Vector2(at.position.x, at.position.y + 23), hint[1], HORIZONTAL_ALIGNMENT_CENTER, w, 18, GOLD)
