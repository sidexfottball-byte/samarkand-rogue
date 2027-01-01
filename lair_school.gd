extends RefCounted
# Урок в логове в самом начале новой игры (02.01, слова хозяина: «как появился, сразу обучать»):
# стены ломаются, на верстаке мастерят, вещь ставят в режиме стройки, навыки и руны в окне на Tab.
# Один шаг — одно действие: карточка сверху, кольцо со стрелкой на цели, подсветка в окне, пока не сделано.
# Идёт до первого задания (chapter.gd «Наверх»), из логова не выпускает. Старые сохранения урока не видят.
# Всё лежит в g.story: lairs — шаг, lairs_n — сколько было в начале шага. Проверка: tools/lair_school_test.gd
const Bench := preload("res://bench.gd")
const Talk := preload("res://talk.gd")
const Frame := preload("res://frame.gd")
const Pointer := preload("res://pointer.gd")
const Hub := preload("res://hub.gd")
const RunePage := preload("res://rune_page.gd")

const DONE := 99
const STOOL := "stool"
const RUNE := "tosh"
const GOLD := Color("ffcf4a")
# имя шага, заголовок, что делать, клавиши
const STEPS := [
	["hello", "", "", []],
	["dig", "Стены ломаются", "Логово твоё, его можно расширять. Подойди к стене в кольце, наведи мышь и бей ЛКМ, пока не рухнет.", ["W A S D", "ЛКМ"]],
	["craft", "Верстак", "Вещи для дома не купить: их мастерят. Подойди к верстаку, нажми E, щёлкни рецепт, потом готовый табурет.", ["E", "ЛКМ"]],
	["place", "Стройка", "Нажми B: табурет уже в руке. ЛКМ по полу ставит, ПКМ разбирает обратно. Поставил — закрой на B.", ["B", "ЛКМ", "ПКМ", "B"]],
	["skill", "Навыки", "За новые уровни дают очки. Нажми TAB, потом 3 и выучи подсвеченный навык. Закрыть окно: Esc.", ["TAB", "3", "Esc"]],
	["rune", "Руны", "Руна «Камень» даёт сердце. Нажми TAB, потом 4 и щёлкни по руне в мешочке. Закрыть окно: Esc.", ["TAB", "4", "Esc"]],
]

static var force := false          # для проверки
static var wall := Vector2i(-999, -999)      # какую стену показываем
static var asked := false          # вступление уже на экране


static func on(g) -> bool:
	return (force or not g.scn and not g.autotest) and g.story.has("lairs") and int(g.story["lairs"]) < DONE and not g.foreign and not g.net.swapped and not g.net.with_friend()


static func step(g) -> int:
	return clampi(int(g.story.get("lairs", 0)), 0, STEPS.size() - 1)


static func now(g) -> String:
	return STEPS[step(g)][0] if on(g) else ""


static func begin(g) -> void:
	g.story["lairs"] = 0
	g.story.erase("lairs_n")
	asked = false
	wall = Vector2i(-999, -999)


static func goal_text(g) -> String:
	var i := step(g)
	return "Логово" if i == 0 else "Логово, %d из %d: %s" % [i, STEPS.size() - 1, STEPS[i][1]]


static func _stools(g) -> int:
	return g.Yard.Burrow.lot["blocks"].values().filter(func(b): return b[0] == STOOL).size()


static func _learned(g) -> int:
	return g.up.values().reduce(func(a, b): return a + int(b), 0)


static func _prep(g, id: String) -> void:
	var n := 0
	match id:
		"dig":
			n = g.Yard.Burrow.lot["dug"].size()
		"craft":
			g.Chapter.bench_gift(g)
			_wood(g)
			Bench.look["bench"] = "b:" + STOOL
		"place":
			g.Yard.look(g)
			g.Yard.show(STOOL)
		"skill":
			n = _learned(g)
			g.Talents.points = maxi(g.Talents.points, 1)
		"rune":
			n = g.runes.body.size()
			if g.runes.body.is_empty() and int(g.runes.bag.get(RUNE, 0)) <= 0:
				g.runes.bag[RUNE] = 1
	g.story["lairs_n"] = n


# на табурет идёт три доски
static func _wood(g) -> void:
	var lack: int = 3 - g.Yard.have(g, "wood")
	if lack > 0:
		g.Yard.gain(g, "wood", lack)


static func _passed(g, id: String) -> bool:
	var n := int(g.story.get("lairs_n", 0))
	match id:
		"dig":
			return g.Yard.Burrow.lot["dug"].size() > n
		"craft":
			return g.Yard.stock(g, STOOL) > 0 or _stools(g) > 0
		"place":
			return _stools(g) > 0 and not g.Yard.building
		"skill":
			return _learned(g) > n
		"rune":
			return g.runes.body.size() > n
	return false


static func _next(g) -> void:
	var i := step(g) + 1
	if i >= STEPS.size():
		_finish(g)
		return
	g.story["lairs"] = i
	_prep(g, STEPS[i][0])
	g._save()


static func _finish(g) -> void:
	g.story["lairs"] = DONE
	g.story.erase("lairs_n")
	g._sfx("good", null, 0.0)
	g._save()


static func tick(g, _dt: float) -> void:
	if not on(g):
		return
	if g.mode == "play" and g.town != null:      # как-то выбрался в город: урок не держим
		g.story["lairs"] = DONE
		return
	if g.mode != "lair" or g.scene != null or g.jail != null or g.inspect != null or not g.Stage.on.is_empty() or g.den.crawl > 0.0:
		return
	var id := now(g)
	if id == "hello":
		if not asked and Talk.on == null and g.pause.open == "":
			asked = true
			Talk.open(g, null, "Записка Ходжи Салима", "merchant", "Это твоё логово. Тут ломают стены, мастерят вещи, учат навыки и вставляют руны. Попробуй всё по разу, потом поднимайся ко мне.", [
				{"t": "Покажи", "act": func():
					_next(g)
					return ""},
				{"t": "Я всё это знаю", "act": func():
					_finish(g)
					return ""}])
		elif asked and Talk.on == null and g.pause.open == "":
			asked = false      # закрыл, не выбрав: спросим ещё раз
		return
	if id == "craft" and g.pause.open != "craft" and not _passed(g, id):
		_wood(g)
	if id == "dig" and not g.Yard.Burrow.can_dig(wall):
		wall = _side_wall(g)
	if g.pause.open == "" and Talk.on == null and _passed(g, id):
		g._float("Получилось!", g.den.pos + Vector2(-40, -110), GOLD)
		g._sfx("good", null, 0.0)
		_next(g)


# ближайшая боковая стена, у которой можно встать: по ней и бить
static func _side_wall(g) -> Vector2i:
	var B = g.Yard.Burrow
	var best := Vector2i(-999, -999)
	var far := INF
	for y in range(B.RANGE.position.y, B.RANGE.end.y):
		for x in range(B.RANGE.position.x, B.RANGE.end.x):
			var c := Vector2i(x, y)
			if not B.can_dig(c):
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
				if B.open(c + d) and B.clear_at(B.foot(c + d) - Vector2(0, 12)):
					var dist: float = B.box(c).get_center().distance_to(g.den.pos)
					if dist < far:
						far = dist
						best = c
	return best


# куда вести стрелку в логове; INF — идти некуда
static func spot(g) -> Vector2:
	var B = g.Yard.Burrow
	match now(g):
		"dig":
			return B.box(wall).get_center() if B.can_dig(wall) else Vector2.INF
		"craft":
			for k: String in B.lot["blocks"]:
				if B.lot["blocks"][k][0] == "workbench":
					return B.foot(B.cell(k))
	return Vector2.INF


static func mark(g, c: CanvasItem) -> void:
	if g.mode != "lair" or g.pause.open != "" or Talk.on != null or g.Yard.building:
		return
	var at := spot(g)
	if at == Vector2.INF:
		return
	var beat: float = 0.5 + 0.5 * sin(g.time * 5.0)
	var dig := now(g) == "dig"
	if dig:
		c.draw_rect(g.Yard.Burrow.box(wall).grow(3.0 + 3.0 * beat), GOLD, false, 4.0)
	else:
		c.draw_set_transform(at + Vector2(0, -4), 0.0, Vector2(1.0, 0.55))
		c.draw_arc(Vector2.ZERO, 30.0 + 5.0 * beat, 0.0, TAU, 32, Color(0.07, 0.05, 0.05, 0.8), 7.0)
		c.draw_arc(Vector2.ZERO, 30.0 + 5.0 * beat, 0.0, TAU, 32, GOLD, 3.5)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Pointer.over(c, at, "ЛКМ" if dig else "E", g.time)


# что подсветить в открытом окне: [прямоугольник, слова] или пусто
static func hint(g) -> Array:
	var id := now(g)
	if id == "craft" and g.pause.open == "craft" and Bench.kind == "bench":
		var key := "b:" + STOOL
		if Bench.made(g).get("key", "") == key:
			return [Bench.OUT, "Щёлкни: забери табурет"]
		var list: Array = Bench.recipes(g)
		for i in list.size():
			if list[i]["key"] == key:
				if i >= Bench.top and i < Bench.top + Bench.ROWS:
					return [Bench.row_box(i - Bench.top), "Щёлкни рецепт: доски разложатся сами"]
				return [Bench.BOOK, "Крути колесо: ищи «Табурет»"]
	if id in ["craft", "place", "dig"] and g.pause.open != "":
		return []
	var want: int = {"skill": 0, "rune": 1}.get(id, -1)
	if want < 0 or Hub.current(g) < 0:
		return []
	if Hub.current(g) != Hub.TREE + want:
		return [Hub.box(Hub.TREE + want), "Сюда: вкладка «%s»" % Hub.NAMES[Hub.TREE + want]]
	if id == "rune" and int(g.runes.bag.get(RUNE, 0)) > 0:
		return [RunePage._cell(g.runes.LIST.keys().find(RUNE)), "Щёлкни по руне"]
	return []


static func draw(g, c: CanvasItem) -> void:
	if g.mode != "lair" or g.scene != null or g.jail != null or g.inspect != null or not g.Stage.on.is_empty() or now(g) == "hello":
		return
	if g.pause.open != "":
		var h := hint(g)
		if h.is_empty():
			return
		var r: Rect2 = h[0]
		var beat: float = 0.5 + 0.5 * sin(g.time * 5.0)
		c.draw_rect(r.grow(4.0 + 3.0 * beat), GOLD, false, 4.0)
		var f := ThemeDB.fallback_font
		var w := f.get_string_size(h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 28.0
		var at := Rect2(clampf(r.get_center().x - w / 2.0, 20.0, 1260.0 - w), r.end.y + 14.0 if r.end.y < 640.0 else r.position.y - 48.0, w, 34)
		Frame.panel(c, at, 1.0, false)
		c.draw_string(f, Vector2(at.position.x, at.position.y + 23), h[1], HORIZONTAL_ALIGNMENT_CENTER, w, 18, GOLD)
		return
	if Talk.on != null:
		return
	var s: Array = STEPS[step(g)]
	var to := spot(g)
	g.Chapter.card(c, "Логово %d из %d · %s" % [step(g), STEPS.size() - 1, s[1]], s[2], s[3], to != Vector2.INF and g.Chapter.low(g, to), false)
	if to != Vector2.INF:
		Pointer.edge(g, c, to, g.time)
