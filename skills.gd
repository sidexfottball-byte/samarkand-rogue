extends RefCounted
# Древо навыков и опыт. За дела идёт опыт, новый уровень даёт очко таланта (talents.gd), таланты тратятся в окне навыков (Tab).
# Три ветки: вор, боец, ловкач. Верхний навык закрыт, пока не взят тот, из которого он растёт.
# Взятые ступени лежат в g.up, как и раньше: старые сохранения ничего не теряют.
const Talents := preload("res://talents.gd")
# br — ветка, at — место в ней (столбец, ряд), need — из чего растёт, more — что даст ступень
const LIST := [
	{"id": "hp", "br": 1, "at": Vector2i(1, 0), "need": "", "name": "Стёганый чапан", "more": "+1 сердце", "desc": "Ватный халат держит удар.", "costs": [1, 2, 3]},
	{"id": "quiet", "br": 0, "at": Vector2i(1, 0), "need": "", "name": "Мягкие ичиги", "more": "шаги и перекат тише на 20%", "desc": "Сапожки из мягкой кожи.", "costs": [1, 2, 3]},
	{"id": "speed", "br": 2, "at": Vector2i(1, 0), "need": "", "name": "Лёгкие сапоги", "more": "ходишь и бегаешь на 5% быстрее", "desc": "Скороход из Ургута показал, как ставить ногу.", "costs": [1, 2, 3]},
	{"id": "wind", "br": 2, "at": Vector2i(0, 1), "need": "speed", "name": "Пояс канатоходца", "more": "дыхание возвращается на 15% быстрее", "desc": "Чаще рывок и сальто.", "costs": [1, 2, 3]},
	{"id": "edge", "br": 1, "at": Vector2i(0, 1), "need": "hp", "name": "Точильный камень", "more": "украденное оружие служит на 30% дольше", "desc": "Точильщик с базара научил править клинок.", "costs": [1, 2]},
	{"id": "picks", "br": 0, "at": Vector2i(2, 1), "need": "quiet", "name": "Отмычки мастера", "more": "зона замка шире, ещё одна попытка", "desc": "Подарок старого взломщика Юсуфа.", "costs": [1, 2]},
	{"id": "fingers", "br": 0, "at": Vector2i(0, 1), "need": "quiet", "name": "Ловкие пальцы", "more": "крадёшь на 20% быстрее", "desc": "Фокусник с площади показал пару приёмов.", "costs": [1, 2]},
	{"id": "purse", "br": 0, "at": Vector2i(0, 2), "need": "fingers", "name": "Тугой кошель", "more": "монет из кошельков и сундуков на 15% больше", "desc": "Ни одна монета не укатится.", "costs": [1, 2]},
	{"id": "calm", "br": 0, "at": Vector2i(1, 2), "need": "fingers", "name": "Честные глаза", "more": "торговец замечает кражу на 20% позже", "desc": "Смотришь на дыню, рука в халве.", "costs": [1, 2]},
	{"id": "gaze", "br": 0, "at": Vector2i(2, 2), "need": "picks", "name": "Серая тень", "more": "стража замечает на 12% медленнее", "desc": "Взгляд скользит мимо.", "costs": [1, 2]},
	{"id": "bag", "br": 0, "at": Vector2i(0, 3), "need": "purse", "name": "Глубокий хурджун", "more": "+3 места в сумке", "desc": "Перемётная сума, как у караванщиков.", "costs": [1, 2]},
	{"id": "creep", "br": 0, "at": Vector2i(2, 3), "need": "gaze", "name": "Кошачий шаг", "more": "крадёшься на 15% быстрее", "desc": "Тихо и без спешки, но вовремя.", "costs": [1, 2]},
	{"id": "guard", "br": 1, "at": Vector2i(2, 1), "need": "hp", "name": "Крепкая рука", "more": "блок отнимает на 20% меньше сил", "desc": "Как у пахлавана на праздничном кругу.", "costs": [1, 2]},
	{"id": "force", "br": 1, "at": Vector2i(0, 2), "need": "edge", "name": "Тяжёлый удар", "more": "+10 к удару любым оружием", "desc": "Бьёт не рука, а плечо.", "costs": [3]},
	{"id": "plate", "br": 1, "at": Vector2i(1, 2), "need": "guard", "name": "Подогнанный доспех", "more": "броня держит удар на 12% чаще", "desc": "Ремни подтянуты, ничего не болтается.", "costs": [1, 2]},
	{"id": "just", "br": 1, "at": Vector2i(2, 2), "need": "guard", "name": "Верный глаз", "more": "отбить удар начисто легче", "desc": "Видишь, куда пойдёт клинок.", "costs": [1, 2]},
	{"id": "thirst", "br": 1, "at": Vector2i(0, 3), "need": "force", "name": "Боевой кураж", "more": "сердце за каждых 12 врагов, потом за 8", "desc": "Победа лечит лучше отвара.", "costs": [1, 2]},
	{"id": "stand", "br": 1, "at": Vector2i(2, 3), "need": "just", "name": "Рано помирать", "more": "раз за вылазку смертельный удар оставит одно сердце", "desc": "Дома ждёт плов.", "costs": [3]},
	{"id": "roll", "br": 2, "at": Vector2i(2, 1), "need": "speed", "name": "Гибкая спина", "more": "перекат дальше на 10%", "desc": "Уроки уличных акробатов.", "costs": [1, 2]},
	{"id": "rope", "br": 2, "at": Vector2i(0, 2), "need": "wind", "name": "Цепкие пятки", "more": "на канате качает на 20% слабее", "desc": "Канат под ногой, как тропа.", "costs": [1, 2]},
	{"id": "rider", "br": 2, "at": Vector2i(1, 2), "need": "wind", "name": "Наездник", "more": "верхом на 10% быстрее", "desc": "Осёл слушается с полуслова. Почти.", "costs": [1, 2]},
	{"id": "quick", "br": 2, "at": Vector2i(2, 2), "need": "roll", "name": "Пружина", "more": "между перекатами отдых на 12% короче", "desc": "Упал, встал, пошёл дальше.", "costs": [1, 2]},
	{"id": "belly", "br": 2, "at": Vector2i(0, 3), "need": "rope", "name": "Сытый с крошки", "more": "голод приходит на 15% медленнее", "desc": "Одной лепёшки хватает до вечера.", "costs": [1, 2]},
	{"id": "build", "br": 0, "at": Vector2i(1, 3), "need": "calm", "name": "Артель Рахима", "more": "постройки строят вдвое быстрее", "desc": "Люди строителя Рахима работают на тебя в две смены.", "costs": [2]},
	{"id": "temper", "br": 1, "at": Vector2i(1, 3), "need": "plate", "name": "Уговор с кузнецом", "more": "закалка на четверть дешевле и на кусок железа меньше", "desc": "Равшан-уста считает тебя своим.", "costs": [2]},
	{"id": "slip", "br": 2, "at": Vector2i(2, 3), "need": "quick", "name": "Скользкий", "more": "после удара дольше не достать", "desc": "Схватили за рукав, а рукав пустой.", "costs": [1, 2]},
]
const BRANCH := ["ВОР", "БОЕЦ", "ЛОВКАЧ"]
const HUE := [Color("8a7be0"), Color("e0604a"), Color("4fc08d")]
# за что сколько опыта: счётчики вылазки (g.stat)
const PAY := {"kills": 10, "backstab": 4, "pickpocket": 8, "picks": 10, "stolen": 5, "loot": 6}
const FLOOR := 12              # новый ярус за спуск
const FORGE := 12
const COOK := 5
const TALENT := 25             # цель, босс, рекорд глубины: за каждое очко таланта, что за них дали
const GREEN := Color("8fe05a")

static var xp := 0             # набрано на нынешнем уровне
static var level := 1
static var _seen := {}
static var _floor := 0
static var _foes := 0          # убито для «куража»
static var _stood := 0         # какой вор уже устоял
static var flash := 0.0


static func data() -> Dictionary:
	return {"xp": xp, "level": level}


# старая игра без опыта: уровень не меньше, чем уже взято навыков
static func restore(d, ups := {}) -> void:
	xp = 0
	level = 1
	_seen = {}
	_floor = 0
	_foes = 0
	flash = 0.0
	if d is Dictionary:
		level = clampi(int(d.get("level", 1)), 1, 999)
		xp = clampi(int(d.get("xp", 0)), 0, cost(level) - 1)
	else:
		for k in ups:
			level += int(ups[k])


# бывшие подарки соседей: теперь это навыки; кто заработал их раньше, у того действуют и так (kin.gd)
static func temper(g) -> bool:
	return g._up("temper") > 0 or g.Goals.Kin.perk("temirchi")


static func build(g) -> bool:
	return g._up("build") > 0 or g.Goals.Kin.perk("usta")


# сколько опыта до следующего уровня
static func cost(lv: int) -> int:
	return 60 + 25 * lv


static func of(id: String) -> Dictionary:
	for u in LIST:
		if u["id"] == id:
			return u
	return {}


static func open(g, id: String) -> bool:
	var u := of(id)
	return u["need"] == "" or g._up(id) > 0 or g._up(u["need"]) > 0


# ---------- опыт ----------

static func add(g, n: int) -> void:
	if n <= 0 or g.net.swapped or g.foreign or g.lvl.key == "school":
		return
	xp += n
	var won := 0
	while xp >= cost(level):
		xp -= cost(level)
		level += 1
		won += 1
	flash = 0.7
	if won > 0:
		flash = 2.5
		Talents.points += won
		g._sfx("good", null, 0.0)
		var text := "Уровень %d: +%d %s" % [level, won, Talents.word(won)]
		if g.mode == "play":
			g._float(text, g.hero.pos + Vector2(-84, -128), GREEN)
		else:
			g.den.pop(text, g.den.pos + Vector2(0, -120))


# сверяет счётчики вылазки: что прибавилось, за то и опыт
static func tick(g, dt: float) -> void:
	flash = maxf(0.0, flash - dt)
	if g.net.swapped or g.foreign or g.lvl.key == "school":
		_seen = {}
		return
	var n := 0
	for k in PAY:
		var now: int = int(g.stat.get(k, 0))
		var more: int = now - int(_seen.get(k, now))
		_seen[k] = now
		if more > 0:
			var each: int = PAY[k]
			if k == "kills":
				_spree(g, more)
				if g.lvl.key == "deep":
					each += 2 * int(g.deep.floor_n)      # чем ниже, тем злее
			n += more * each
	var fl: int = g.deep.floor_n if g.lvl.key == "deep" else 0
	if fl > _floor and fl > 1:
		n += FLOOR
	_floor = fl
	add(g, n)


# ---------- что навыки делают ----------

static func _spree(g, n: int) -> void:
	var lv: int = g._up("thirst")
	if lv <= 0:
		return
	_foes += n
	var each := 12 if lv == 1 else 8
	if _foes >= each:
		_foes -= each
		if g.hero.hp < g.hero.max_hp and not g.hero.dead:
			g.hero.hp += 1
			g._float("+сердце", g.hero.pos + Vector2(-30, -104), Color("ff9a9a"))


# смертельный удар: первый за вылазку оставляет одно сердце
static func stand(g, dmg: int) -> bool:
	var h = g.hero
	if h.hp > dmg or h.hp <= 0 or g._up("stand") <= 0 or _stood == h.get_instance_id():
		return false
	_stood = h.get_instance_id()
	h.hp = 1
	h.inv_t = 1.6
	h.flash = 0.25
	g.shake = 0.6
	g._sfx("clash", null, 0.0)
	g._float("Рано помирать!", h.pos + Vector2(-64, -110), Color("ffe199"))
	return true


static func coins(g, n: int) -> int:
	return roundi(n * (1.0 + 0.15 * g._up("purse")))


# ---------- учиться ----------

# чего не хватает; пусто — можно брать
static func why(g, id: String) -> String:
	var u := of(id)
	var lv: int = g._up(id)
	if lv >= u["costs"].size():
		return "Изучено до конца"
	if not open(g, id):
		return "Сначала: %s" % of(u["need"])["name"]
	var price: int = u["costs"][lv]
	if Talents.points < price:
		return "Нужно %d %s, есть %d" % [price, Talents.word(price), Talents.points]
	return ""


static func learn(g, id: String) -> bool:
	if why(g, id) != "":
		return false
	var hearts: int = g._up("hp")
	if g.foreign:
		return g.net.den._learn(g, LIST.map(func(u): return u["id"]).find(id), g._up_cost(id))
	if not g._buy(id):
		return false
	g.Guides.did(g, "skill")
	if g.mode == "play" and g._up("hp") > hearts:      # новое сердце сразу при воре
		g.hero.max_hp += 1
		g.hero.hp += 1
	return true


# ---------- окно ----------

const BOX := Rect2(90, 46, 1100, 628)
const NODE := 62.0
const STEP := Vector2(104, 90)
const TOP := 212.0

static var t := 0.0
static var note := ""
static var note_t := 0.0
static var bloom := {}         # навык -> сколько ещё сиять после покупки
static var last := "quiet"     # про что рассказываем внизу


static func show(g) -> bool:
	t = 0.0
	note_t = 0.0
	bloom = {}
	g.pause.open = "tree"
	g._sfx("ui_ok", null, -8.0)
	return true


static func spot(u: Dictionary) -> Vector2:
	var mid: float = BOX.position.x + 190.0 + int(u["br"]) * 360.0
	return Vector2(mid + (u["at"].x - 1) * STEP.x, TOP + u["at"].y * STEP.y)


static func box(u: Dictionary) -> Rect2:
	return Rect2(spot(u) - Vector2(NODE, NODE) / 2.0, Vector2(NODE, NODE))


static func at(mouse: Vector2) -> String:
	for u in LIST:
		if box(u).grow(5.0).has_point(mouse):
			return u["id"]
	return ""


# кадр окна; false — закрыть
static func frame(g, mouse: Vector2, press: bool, dt: float) -> bool:
	t += dt
	note_t = maxf(0.0, note_t - dt)
	for k in bloom.keys():
		bloom[k] -= dt
		if bloom[k] <= 0.0:
			bloom.erase(k)
	var id := at(mouse)
	if id != "" and id != last:
		last = id
		g._sfx("ui_move", null, -14.0)
	if not press:
		return true
	if id == "":
		return BOX.has_point(mouse)
	if learn(g, id):
		bloom[id] = 0.9
		note = "Изучено!"
		g._sfx("good", null, 0.0)
	else:
		note = why(g, id)
		g._sfx("latch", null, -8.0)
	note_t = 2.0
	return true


static func draw(bag, g, c) -> void:
	var f: Font = ThemeDB.fallback_font
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.013, 0.023, 0.03, 0.7))
	bag._inv_bevel(c, BOX.grow(6), 16, Color(0.01, 0.02, 0.02, 0.62), Color(0, 0, 0, 0))
	bag._inv_bevel(c, BOX, 15, bag.PANEL, bag.COPPER)
	bag._inv_bevel(c, BOX.grow(-6), 12, Color.TRANSPARENT, Color("253e43"))
	for font in [[bag.TitleArt.MOSAIC, bag.IVORY], [bag.TitleArt.TILE_INLAY, Color("41948c")]]:
		c.draw_string(font[0], Vector2(116, 98), "НАВЫКИ", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, font[1])
	# уровень и опыт
	var bar := Rect2(470, 78, 340, 14)
	c.draw_string(f, Vector2(470, 70), "Уровень %d" % level, HORIZONTAL_ALIGNMENT_LEFT, 200.0, 18, GREEN)
	c.draw_string(f, Vector2(610, 70), "%d / %d" % [xp, cost(level)], HORIZONTAL_ALIGNMENT_RIGHT, 200.0, 14, bag.MUTED)
	strip(c, bar, 20)
	Talents.star(c, Vector2(868, 80), 11.0)
	c.draw_string(f, Vector2(888, 88), str(Talents.points), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Talents.TINT)
	c.draw_string(f, Vector2(1040, 86), "Esc  закрыть", HORIZONTAL_ALIGNMENT_RIGHT, 126.0, 15, bag.MUTED)
	for b in 3:
		var x := BOX.position.x + 190.0 + b * 360.0
		c.draw_string(f, Vector2(x - 150, 150), BRANCH[b], HORIZONTAL_ALIGNMENT_CENTER, 300.0, 22, HUE[b].lightened(0.25))
		for s: float in [-1.0, 1.0]:
			c.draw_line(Vector2(x + s * 62.0, 142), Vector2(x + s * 150.0, 142), Color(HUE[b], 0.45), 2.0)
		if b > 0:
			c.draw_line(Vector2(x - 180, 132), Vector2(x - 180, 536), Color("253e43"), 2.0)
	# ветви
	for u in LIST:
		if u["need"] == "":
			continue
		var a := spot(of(u["need"])) + Vector2(0, NODE / 2.0)
		var z := spot(u) - Vector2(0, NODE / 2.0)
		var col: Color = HUE[u["br"]] if g._up(u["need"]) > 0 else Color("34464c")
		var y := (a.y + z.y) / 2.0
		for w in [[7.0, Color("0a1216")], [3.0, col]]:
			c.draw_polyline(PackedVector2Array([a, Vector2(a.x, y), Vector2(z.x, y), z]), w[1], w[0])
	var hot := at(g.get_viewport().get_mouse_position())
	for u in LIST:
		_node(bag, g, c, f, u, hot == u["id"])
	_about(bag, g, c, f)


static func _node(bag, g, c, f: Font, u: Dictionary, over: bool) -> void:
	var id: String = u["id"]
	var b := box(u)
	var lv: int = g._up(id)
	var top: int = u["costs"].size()
	var can: bool = why(g, id) == ""
	var free: bool = open(g, id)
	var hue: Color = HUE[u["br"]]
	if can:      # можно взять прямо сейчас: рамка дышит
		bag._inv_bevel(c, b.grow(5.0 + sin(t * 4.0) * 2.0), 9, Color(Talents.TINT, 0.18), Color(Talents.TINT, 0.8))
	bag._inv_bevel(c, b, 7, hue.darkened(0.55) if lv > 0 else (Color("243e42") if over and free else bag.SLOT), hue if lv > 0 else (bag.GLAZE if over else bag.STROKE))
	_pic(g, c, id, b.get_center() + Vector2(0, -5), 2, Color.WHITE if lv > 0 else (Color(0.8, 0.8, 0.8) if free else Color(0.22, 0.27, 0.3)))
	for k in top:
		var p := Vector2(b.get_center().x + (k - (top - 1) / 2.0) * 13.0, b.end.y - 8.0)
		bag._inv_diamond(c, p, 5.0, Color("0a1216"))
		bag._inv_diamond(c, p, 3.5, Color("ffd76a") if k < lv else Color("3b4c50"))
	if not free:      # замочек
		var q := b.position + Vector2(NODE - 12, 14)
		c.draw_arc(q + Vector2(0, -3), 4.0, PI, TAU, 8, bag.MUTED, 2.0)
		c.draw_rect(Rect2(q + Vector2(-6, -3), Vector2(12, 9)), bag.MUTED)
	if bloom.has(id):
		var k: float = 1.0 - bloom[id] / 0.9
		c.draw_arc(b.get_center(), 30.0 + 44.0 * k, 0.0, TAU, 32, Color(1.0, 0.92, 0.6, 1.0 - k), 4.0)


static func _pic(g, c, id: String, mid: Vector2, s: int, mod := Color.WHITE) -> void:
	var q: Texture2D = g.Pix.tex("ic_" + id)
	var z := q.get_size() * s
	c.draw_texture_rect(q, Rect2((mid - z / 2.0).round(), z), false, mod)


static func _about(bag, g, c, f: Font) -> void:
	var u := of(last)
	var lv: int = g._up(last)
	var r := Rect2(116, 548, 1048, 106)
	bag._inv_bevel(c, r, 8, bag.SLOT, HUE[u["br"]].darkened(0.2))
	_pic(g, c, last, r.position + Vector2(52, 53), 3)
	c.draw_string(f, r.position + Vector2(104, 34), u["name"], HORIZONTAL_ALIGNMENT_LEFT, 420.0, 22, bag.IVORY)
	c.draw_string(f, r.position + Vector2(104, 62), String(u["more"]), HORIZONTAL_ALIGNMENT_LEFT, 640.0, 18, Color("ffd76a"))
	c.draw_string(f, r.position + Vector2(104, 88), u["desc"], HORIZONTAL_ALIGNMENT_LEFT, 640.0, 15, bag.MUTED)
	var word := why(g, last)
	c.draw_string(f, r.position + Vector2(748, 34), "%d из %d" % [lv, u["costs"].size()], HORIZONTAL_ALIGNMENT_RIGHT, 280.0, 17, bag.MUTED)
	if word == "":
		var price: int = u["costs"][lv]
		c.draw_string(f, r.position + Vector2(748, 68), "ЛКМ  изучить за %d" % price, HORIZONTAL_ALIGNMENT_RIGHT, 254.0, 19, Talents.TINT)
		Talents.star(c, r.position + Vector2(1018, 61), 7.0)
	else:
		c.draw_string(f, r.position + Vector2(700, 68), word, HORIZONTAL_ALIGNMENT_RIGHT, 328.0, 17, GREEN if lv >= u["costs"].size() else Color("f0906a"))
	if note_t > 0.0:
		c.draw_string(f, r.position + Vector2(700, 94), note if note != word else "", HORIZONTAL_ALIGNMENT_RIGHT, 328.0, 16, Color(1, 1, 1, minf(1.0, note_t)))


# зелёная полоска опыта, как насечки на линейке
static func strip(c, r: Rect2, cuts := 10) -> void:
	c.draw_rect(r.grow(2.0), Color("0a1216"))
	c.draw_rect(r, Color("22331f"))
	var w: float = r.size.x * clampf(float(xp) / cost(level), 0.0, 1.0)
	c.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), GREEN.lerp(Color.WHITE, clampf(flash, 0.0, 1.0) * 0.6))
	c.draw_rect(Rect2(r.position, Vector2(w, maxf(1.0, r.size.y * 0.3))), Color(1, 1, 1, 0.3))
	for k in range(1, cuts):
		c.draw_rect(Rect2(r.position + Vector2(r.size.x * k / cuts, 0), Vector2(1, r.size.y)), Color("0a1216"))
