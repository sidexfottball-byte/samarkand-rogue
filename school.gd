extends RefCounted
# Уроки Ходжи Салима: шесть комнат, в каждой одно новое. Двор — ходьба, перекат и рывок, тёмный коридор — свет и шум,
# лавка — кража и укрытие, подвал — оружие, сальто, прыжок от стены и бег по ней над ямой,
# крыши — канат, навес, чужой халат и горсть монет, экзамен — всё вместе.
# Учит сама комната: предмет, стрелка над ним и клавиша на полу. Шаг сделан — открывается дверь дальше.
# Здесь ничего не теряешь: попался — начинаешь с начала комнаты. Backspace пропускает всё.
# Пока идёт урок, сохранение не трогаем (game._save), а вещи и часы игрока вернутся как были.

const Pix := preload("res://pix.gd")
const Frame := preload("res://frame.gd")
const Opt := preload("res://options.gd")
const TS := 48.0
const ROOM_NAMES := ["Двор", "Тёмный коридор", "Лавка", "Подвал", "Крыши", "Экзамен"]
# шаг: [комната, имя, клавиши, что сказать]
const STEPS := [
	[0, "walk", ["W", "A", "S", "D"], "Иди сюда, {name}."],
	[0, "rope", ["ПРОБЕЛ"], "Под верёвкой — перекатом."],
	[0, "sack", ["ПРОБЕЛ"], "Мешок качается. Поймай миг и проскочи."],
	[0, "apples", ["ПРОБЕЛ"], "Карим кидает яблоки. Вбок — шаг, назад — отскок."],
	[0, "dash", ["ПРОБЕЛ", "ПРОБЕЛ"], "Гонятся? Перекат — и сразу Пробел ещё раз: рывок."],
	[1, "light", ["SHIFT"], "На свету тебя видно. Крадись по тёмной стороне."],
	[1, "noise", ["SHIFT"], "Этот спит. Побежишь — проснётся."],
	[2, "pocket", ["E"], "Подойди к нему со спины. Потом E, когда бегунок в зелёном."],
	[2, "stall", ["E"], "Торговец отвернётся — тяни самсу."],
	[2, "hide", ["E"], "Стража! Прыгай в бочку!"],
	[2, "bag", ["TAB"], "Загляни в сумку: самса там. Можно съесть."],
	[2, "lock", ["E"], "Дверь заперта. E, когда метка в зелёном."],
	[3, "sling", ["ЛКМ"], "Зажми, раскрути, отпусти. Два чучела."],
	[3, "quiet", ["ЛКМ"], "Подойди вплотную со спины и бей. Тихо."],
	[3, "swap", ["E", "КОЛЁСИКО"], "Возьми булаву. Колёсико меняет оружие."],
	[3, "flip", ["ПРОБЕЛ"], "Беги прямо на Карима — и Пробел. Через голову!"],
	[3, "wall", ["ПРОБЕЛ"], "Прижали? Беги прямо в стену — и Пробел."],
	[3, "spar", ["ПРОБЕЛ", "ЛКМ"], "Карим замахнулся — уйди. Потом бей. Три раза."],
	[3, "kick", ["C"], "Проход завален. Пни."],
	[3, "pit", ["ПКМ"], "Яма. Беги вдоль стены и держи правую кнопку."],
	[4, "cord", ["E", "D"], "Забор. Лезь по лестнице и пройди по канату."],
	[4, "awning", ["W", "ПРОБЕЛ"], "Внизу навес. Прыгай на него: он подбросит."],
	[4, "robe", ["E"], "Стащи халат с верёвки. Издали стража тебя не узнает."],
	[4, "coins", ["Z"], "А вблизи узнает! Брось горсть монет в толпу — и к двери."],
	[5, "trap", ["SHIFT"], "Плита торчит, рядом кости. Думай, куда ступаешь."],
	[5, "purse", ["E"], "Мой кошель в том сундуке. Стражник настоящий."],
	[5, "run", ["E"], "Забрал? Беги к воротам!"],
]
const POINT := {   # где вор начинает комнату заново, если попался
	0: Vector2(6.5, 36.5), 1: Vector2(29.2, 34.5), 2: Vector2(52.0, 24.2), 3: Vector2(38.4, 20.4), 4: Vector2(3.5, 13.2), 5: Vector2(20.7, 9.2)}
const KEEP := ["bank", "larder", "stock_inv", "stock_hand", "kit", "kits_own", "clock", "hunger", "heat", "runs", "daytime", "dest", "worn", "clothes_own", "day_n", "scribe_news", "rested", "start_district"]
const PASS_Y := 34.5 * TS          # середина узкого прохода во дворе
const PIT := Rect2i(7, 17, 4, 6)   # провал: перекатом не перелететь, а по стене хватит и с разбега от самой двери
const CORD := 900                  # номер каната во дворе Салима: городские идут с нуля
const LINE := Vector2(11.0, 6.4)   # верёвка с халатом
const DOOR := Vector2(18.5, 7.5)   # дверь с крыш на экзамен
const FOLK := [Vector2(14.0, 6.5), Vector2(15.3, 6.0), Vector2(16.0, 7.6), Vector2(14.9, 8.7), Vector2(13.6, 8.0)]
const TAUGHT := {"pit": ["wall"], "cord": ["ladder"], "awning": ["tent"], "robe": ["robe"], "coins": ["coins"]}      # об этом в городе уже не говорят
const BARREL := Vector2(46.0, 23.6)

const Trial := preload("res://trial.gd")

var active := false
var trial := false                 # не урок, а проба оружия (trial.gd)
var step := 0
var t := 0.0                       # сколько длится шаг
var clock := 0.0
var fade := 0.0
var said := ""
var said_t := 0.0
var kept := {}
var first_time := false            # первые уроки, а не повтор у чучела
var gates := {}                    # имя -> {"p": предмет, "open": 0..1, "want": открыта ли}
var people := {}                   # Салим, Карим, спящий: только рисуются
var straw := {}                    # чучела по шагам
var apples: Array = []
var toss := 0.0
var dodged := 0
var wake := 0.0                    # насколько спящий услышал
var guard                          # стражник комнаты
var spar_hits := 0
var spar_dodges := 0
var looked := false                # заглянул в сумку
var _was_windup := false
var moved := 0.0
var _last := Vector2.ZERO
var stall := {}
var thief_goods := 0
var hidden_t := 0.0
var lockdoor := {}
var purse := {}
var crates: Array = []
var tent := {}
var robe_line := {}
var folk: Array = []
var thrown := false
var roped := false            # на канат в этом шаге уже вставал
var city: Array = []               # канаты и навесы города на время урока


# ---------- начало и конец ----------

func start(g, arms := false) -> void:
	trial = arms
	kept = {}
	# в логове сумку и руку меняли после последней записи: берём то, что есть сейчас
	if g.mode == "lair" and g.hero != null:
		g._remember_stock_hand()
	first_time = not g.tutor.done and not g.tutor.schooled
	for k in KEEP:
		var v = g.get(k)
		kept[k] = v.duplicate(true) if v is Array or v is Dictionary else v
	kept["needs"] = g.Needs.data()
	active = true
	g.stock_inv = []
	g.stock_hand = {}
	g.hero.weapon = null
	g.kit = "sling"
	g.kits_own = ["sling"]
	g.worn = {"body": "", "head": ""}
	g.daytime = false
	g.clock = 726.0           # закат: во дворе ещё светло, в коридоре уже темно
	g.hunger = 100.0
	g.dest = "school"
	g.start_district = 0
	g.mode = "play"
	g._new_run(false)
	g.p2 = null
	g.hero.snack = 0
	g.hero.blades = []
	g.hero.blade_on = ""
	g.hero.holster = false
	g.msgs = []
	fade = 1.0


func _restore(g) -> void:
	active = false
	trial = false
	g.p2 = null
	g.Needs.restore(kept.get("needs"))      # бурдюк и жажда свои, урок их не тратит
	kept.erase("needs")
	for k in kept:
		g.set(k, kept[k])
	kept = {}
	if not city.is_empty():
		g.Ropes.by = city[0]
		g.Tents.list = city[1]
		city = []
	g.Robe.fresh()
	g.Sochki.fresh()
	folk = []
	g.hero.weapon = null
	g.hero.inv = []
	g.hero.pets = []
	g.enemies = []


# выход: пройдено до конца или пропущено
func finish(g, skipped: bool) -> void:
	if trial:
		_restore(g)
		g._enter_lair()
		g._save()
		return
	_restore(g)
	g.tutor.after_school(skipped)
	if g.first_out and first_time:
		g.clock = g.FIRST_EVENING - 60.0       # уроки кончились под вечер
	g._enter_lair()
	g._save()
	if skipped:
		g._lair_say("Уроки пропущены. Повторить можно у чучела в зале.")
	else:
		# ролика тут нет: сразу домой, наряд вора и слово Салима остались
		if not g._story_seen("school_done"):
			g.story["seen"].append("school_done")
			g.dress.after(g, "school_done")
		g._lair_say("Ходжа Салим: больше мне учить тебя нечему. Живи в моём старом погребе, краденое неси ко мне.")
		g._save()


# вышел в главное меню посреди урока: вернёмся к началу в другой раз
func quit(g) -> void:
	if active:
		_restore(g)


# ---------- комнаты ----------

func build(g) -> void:
	step = 0
	t = 0.0
	said = ""
	said_t = 0.0
	gates = {}
	people = {}
	straw = {}
	apples = []
	dodged = 0
	moved = 0.0
	thief_goods = 0
	guard = null
	_last = g.lvl.start_pos * TS
	if trial:
		Trial.build(g, self)
		return
	# двор
	people["salim"] = _person(g, "merchant", Vector2(10.6, 34.4), PI * 0.9)
	people["salim"].nm = "Ходжа Салим"
	_rope(g, 13.7)
	_rope(g, 14.7)
	g._prop("barrel", 4.8, 30.2, g._circ(16))
	g._prop("barrel", 5.7, 30.1, g._circ(16))
	g._prop("plant", 11.8, 30.2, g._circ(14))
	g._prop("tut", 7.4, 32.8, [[Vector2(0, -8), 16.0]], true)
	g._prop("crate", 4.9, 38.4, g._circ(20))
	g._prop("tandir", 11.6, 38.6, g._circ(20))
	g._prop("plant", 19.9, 38.6, g._circ(14))
	people["karim"] = _person(g, "citizen2", Vector2(22.0, 30.6), PI / 2.0)
	people["karim"].nm = "Карим"
	g._prop("sack", 23.4, 30.4, g._circ(14))
	_gate(g, "yard", Vector2(26.5, 34.5), true)
	# тёмный коридор: у фонаря стражник, дальше спящий
	g._prop("lampstand", 36.2, 32.4, [[Vector2(0, -4), 10.0]], true)
	g._prop("pillar", 33.0, 33.4, [[Vector2(0, -6), 18.0]], true)
	g._prop("pillar", 40.4, 33.4, [[Vector2(0, -6), 18.0]], true)
	g._prop("cushion", 48.2, 33.5, [], false, "deco")
	for q in [Vector2(46.4, 34.6), Vector2(47.6, 35.4), Vector2(49.0, 34.8), Vector2(50.2, 35.6), Vector2(46.0, 36.4), Vector2(48.6, 36.6)]:
		_deco(g, "shards", q)
	g._prop("urn", 45.0, 32.2, g._circ(12))
	g._prop("urn", 54.6, 32.3, g._circ(12))
	g._prop("urn", 55.4, 36.8, g._circ(12))
	people["sleeper"] = _person(g, "elder", Vector2(48.2, 33.3), PI / 2.0)
	people["sleeper"].anim = "doze"
	people["sleeper"].nm = "Дядя Турсун"
	# лавка
	stall = g._prop("stall", 50.0, 19.0, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, "trade", {"label": "Лавочник Бахтиёр", "def": {}, "goods": ["samsa", "non"], "disc": {}, "m": null, "time": 0.0, "spoiled": []})
	g._prop("hbarrel", BARREL.x, BARREL.y, g._circ(22), false, "hide", {"hide": "barrel", "label": "Залезть в бочку"})
	g._prop("sack", 56.6, 16.0, g._circ(14))
	g._prop("sack", 55.8, 15.9, g._circ(14))
	g._prop("urn", 45.0, 16.0, g._circ(12))
	g._prop("crate", 56.6, 25.0, g._circ(20))
	_gate(g, "shop_in", Vector2(52.5, 28.0), false)
	lockdoor = _gate(g, "shop", Vector2(41.6, 20.5), true)["p"]
	# подвал
	for i in 3:
		straw["a%d" % i] = null
	for y in 4:
		_rope_v(g, Vector2(27.0, 14.6 + y * 1.0))
	g._prop("barrel", 38.4, 15.0, g._circ(16))
	g._prop("barrel", 39.2, 16.0, g._circ(16))
	g._prop("sack", 38.6, 24.6, g._circ(14))
	g._prop("lampstand", 31.6, 24.4, [[Vector2(0, -4), 10.0]], true)
	g._prop("lampstand", 21.0, 24.4, [[Vector2(0, -4), 10.0]], true)
	crates = []
	for i in 3:
		crates.append(g._prop("crate", 15.7, 19.7 + i, []))
	_gate(g, "cellar", Vector2(14.5, 20.5), true)
	_pit(g)
	_roofs(g)
	# экзамен
	g.traps = []
	for q in [Vector2i(22, 6), Vector2i(22, 7), Vector2i(22, 5), Vector2i(23, 8), Vector2i(31, 9), Vector2i(31, 8), Vector2i(38, 5), Vector2i(38, 6)]:
		g.traps.append({"t": q, "seen": true, "sprung": false})
	_deco(g, "bones", Vector2(23.4, 5.9))
	_deco(g, "bones", Vector2(37.2, 6.4))
	g._prop("lampstand", 27.0, 5.4, [[Vector2(0, -4), 10.0]], true)
	g._prop("lampstand", 43.0, 5.4, [[Vector2(0, -4), 10.0]], true)
	g._prop("pillar", 29.5, 7.6, [[Vector2(0, -6), 18.0]], true)
	g._prop("pillar", 35.5, 9.2, [[Vector2(0, -6), 18.0]], true)
	g._prop("crate", 40.6, 9.6, g._circ(20))
	g._prop("crate", 41.5, 9.9, g._circ(20))
	g._prop("hbarrel", 33.4, 5.2, g._circ(22), false, "hide", {"hide": "barrel", "label": "Залезть в бочку"})
	purse = g._prop("chest", 48.0, 5.0, g._circ(22), false, "keychest", {"locked": true, "pins": 2, "label": "Сундук Салима", "time": 0.0, "speed": 0.9})
	_gate(g, "exam", Vector2(52.5, 7.5), true)
	g._prop("plant", 55.0, 5.2, g._circ(14))
	g._prop("plant", 61.0, 5.2, g._circ(14))
	_enter(g)


# провал за подвалом во всю ширину: дорога одна, по северной стене. Упал — минус сердце и снова у края (parkour.gd)
func _pit(g) -> void:
	var p = g.parkour
	p.clear()
	p.home = g.lvl
	p.live = true
	for x in range(PIT.position.x, PIT.end.x):
		for y in range(PIT.position.y, PIT.end.y):
			p.tiles[Vector2i(x, y)] = true
			g.lvl.astar.set_point_solid(Vector2i(x, y), true)
	p.safe = Vector2(PIT.end.x + 1.2, PIT.position.y + 3.0) * TS
	for k in 8:
		var x := PIT.end.x + 0.7 - k * 0.75
		var high := 40.0 * smoothstep(0.0, 0.9, k * 0.75) * smoothstep(0.0, 1.2, x - PIT.position.x + 0.9) + (4.0 if k % 2 == 0 else -4.0)
		p.marks.append({"p": Vector2(x, PIT.position.y) * TS + p._on_wall("n", high), "k": k, "big": false, "side": "n"})


# двор за подвалом: забор, над ним канат, за забором навес, верёвка с халатом и прохожие. Всё то же, что в городе
func _roofs(g) -> void:
	for y in 4:
		_rope_v(g, Vector2(8.2, 10.6 + y))
	if not g.Ropes.by.has(CORD):          # городские канаты и навесы ждут за забором: у двора свои места
		city = [g.Ropes.by, g.Tents.list]
	g.Ropes.by = {}
	g.Tents.list = []
	var c := {"id": "school", "org": Vector2.ZERO, "n": -7}
	g.Ropes._hang(g, c, CORD, ["school", 5, 14, 12])
	g.Ropes.by[CORD]["firm"] = true       # этот канат не обрубить: без него дальше не пройти
	g.Tents._put(g, c, Vector2(11.5, 10.5) * TS)
	tent = g.Tents.list.back()
	robe_line = g.Robe.hang(g, LINE * TS, "lineblue")
	g._prop("barrel", 2.6, 10.7, g._circ(16))
	g._prop("urn", 6.9, 10.5, g._circ(12))
	g._prop("lampstand", 4.4, 10.6, [[Vector2(0, -4), 10.0]], true)
	g._prop("sack", 9.5, 4.8, g._circ(14))
	g._prop("plant", 17.4, 9.6, g._circ(14))
	g._prop("lampstand", 13.2, 4.6, [[Vector2(0, -4), 10.0]], true)
	_gate(g, "roofs", DOOR, true)


func _folk(g) -> void:
	for e in folk:
		g.enemies.erase(e)
	folk = []
	for k in FOLK.size():
		var e = g._civ("citizen", ["citizen", "elder", "citizen2"][k % 3], FOLK[k] * TS)
		e.face = (Vector2(15, 7.4) * TS - e.pos).angle()
		e.robbed = true
		folk.append(e)


func _person(g, style: String, at: Vector2, face: float):
	var e = g._new_man(style, at * TS)
	e.face = face
	e.cyc = at.x
	return e


func _deco(g, sprite: String, at: Vector2) -> void:
	g._prop(sprite, at.x, at.y, [], false, "deco", {"draw": func(c, p): Pix.spr(c, sprite, p["pos"], 3)})


# верёвка поперёк прохода: пропускает только того, кто катится
func _rope(g, tx: float) -> void:
	var p: Dictionary = g._prop("rope", tx, 34.5, [], false, "deco")
	p["rope"] = []
	for k in 7:
		p["rope"].append([Vector2(0, -72 + k * 24), 9.0])
	p["cols"] = p["rope"]
	p["draw"] = _draw_rope


# низкая верёвка в подвале: за неё не зайти, а камень перелетит
func _rope_v(g, at: Vector2) -> void:
	var p: Dictionary = g._prop("rope", at.x, at.y, [], false, "deco")
	p["cols"] = [[Vector2(0, -12), 13.0], [Vector2(0, 12), 13.0]]
	p["draw"] = _draw_fence


func _gate(g, id: String, at: Vector2, side: bool) -> Dictionary:
	var p: Dictionary = g._prop("sgate", at.x, at.y, [], true, "deco")
	var cols := []
	for k in 6:
		var d := -60.0 + k * 24.0
		cols.append([Vector2(0, d) if side else Vector2(d, 0), 15.0])
	p["cols"] = cols
	p["side"] = side
	p["gate"] = id
	p["draw"] = _draw_gate
	gates[id] = {"p": p, "open": 0.0, "want": false}
	return gates[id]


func _open(g, id: String) -> void:
	if gates[id]["want"]:
		return
	gates[id]["want"] = true
	gates[id]["p"]["cols"] = []
	gates[id]["p"]["los"] = false
	g._sfx("bars", null, -8.0)
	g.juice.dust(gates[id]["p"]["pos"], 6, Vector2.ZERO, 1.0)


func _shut(id: String) -> void:
	if not gates[id]["want"]:
		return
	gates[id]["want"] = false
	var cols := []
	for k in 6:
		var d := -60.0 + k * 24.0
		cols.append([Vector2(0, d) if gates[id]["p"]["side"] else Vector2(d, 0), 15.0])
	gates[id]["p"]["cols"] = cols
	gates[id]["p"]["los"] = true


# ---------- ход урока ----------

func id() -> String:
	return STEPS[step][1]


func room() -> int:
	return STEPS[step][0]


func _next(g) -> void:
	if step >= STEPS.size() - 1:
		return
	var was := room()
	for k in TAUGHT.get(id(), []):
		g.tutor.tips.learn(k)
	step += 1
	t = 0.0
	g._sfx("good", null, -4.0)
	if room() != was:
		g.hero.hp = g.hero.max_hp
	_enter(g)


# для снимков и проверок: сразу к нужному шагу
func jump(g, to: int) -> void:
	while step < mini(to, STEPS.size() - 1):
		_next(g)
	said_t = 9.0


# что появляется в комнате к началу шага
func _enter(g) -> void:
	said = String(STEPS[step][3])
	said_t = 0.0
	match id():
		"apples":
			dodged = 0
			toss = 1.6
			apples = []
		"light":
			g.clock = 900.0        # пока возились во дворе, стемнело
			_open(g, "yard")
			people["salim"].pos = Vector2(53.6, 34.8) * TS
			people["salim"].face = PI
			guard = g._enemy("guard", 37.6, 32.8, [Vector2(37.6, 32.8)], PI * 0.62)
			guard.robbed = true
		"noise":
			wake = 0.0
		"pocket":
			_open(g, "shop_in")
			if guard != null:
				g.enemies.erase(guard)
				guard = null
			people["salim"].pos = Vector2(56.0, 21.4) * TS
			var m = g._civ("merchant", "cook", stall["pos"] + Vector2(60, 8))
			m.home = m.pos
			m.home_face = PI * 0.8
			m.face = m.home_face
			m.nm = "Лавочник"
			m.stall = stall
			m.cyc = 3.0
			stall["m"] = m
			var b = g._civ("citizen", "citizen", stall["pos"] + Vector2(-150, 64))
			b.state = "still"
			b.face = -PI * 0.35
			b.offer = {"done": true}
			people["buyer"] = b
		"stall":
			people["buyer"].robbed = true
		"bag":
			looked = false
		"hide":
			hidden_t = 0.0
			g._float("Эй! Моя самса! Стража!", stall["m"].pos + Vector2(-80, -110), Color("ff6a5a"))
			g._sfx("thief", stall["m"].pos, 0.0)
			stall["m"].jump = 0.45
			guard = null
		"lock":
			lockdoor["kind"] = "chest"
			lockdoor["label"] = "дверь в подвал"
			lockdoor["locked"] = true
			lockdoor["pins"] = 2
			lockdoor["speed"] = 0.85
			lockdoor["value"] = 0
			lockdoor["time"] = 0.0
		"sling":
			_open(g, "shop")
			people["salim"].pos = Vector2(36.6, 16.0) * TS
			people["salim"].face = PI
			if stall["m"] != null:
				g.enemies.erase(stall["m"])
			g.enemies.erase(people["buyer"])
			people.erase("buyer")
			straw["a0"] = _straw(g, Vector2(24.6, 16.2), 0.0)
			straw["a1"] = _straw(g, Vector2(23.0, 17.8), 0.0)
		"quiet":
			straw["q"] = _straw(g, Vector2(29.0, 21.6), PI)
		"swap":
			g.arsenal.number = 0
			g._prop("weapon_drop", 24.6, 21.4, [], false, "drop", {"wid": "mace", "dur": 10, "label": "Булава", "time": 0.0})
		"flip":
			_spar_on(g)
			guard.state = "patrol"
			guard.face = 0.0
			guard.job["brain"] = func(gm, e, dt): e.face = lerp_angle(e.face, (gm.hero.pos - e.pos).angle(), minf(1.0, dt * 3.0))
		"wall":
			g._float("Ого!", guard.pos + Vector2(-20, -100), Color("cfe8ff"))
		"spar":
			if guard != null:
				g.enemies.erase(guard)
			_spar_on(g)
		"kick":
			g._float("Сдаюсь!", people["karim"].pos + Vector2(-20, -100), Color("cfe8ff"))
			_open(g, "cellar")
			g.hero.breath = 1.0
			for p in crates:
				p["cols"] = g._circ(23)
		"cord":
			roped = false
			people["salim"].pos = Vector2(16.9, 5.2) * TS
			people["salim"].face = PI
			people.erase("karim")
			_folk(g)
		"coins":
			thrown = false
			g.hero.coins += g.Sochki.COST * 2
			g._float("Салим дал тебе %d монет" % (g.Sochki.COST * 2), people["salim"].pos + Vector2(-100, -110), Color("f4d03f"))
			_open(g, "roofs")
			guard = g._enemy("guard", 19.3, 7.6, [], PI)
			guard.robbed = true
			guard.job["brain"] = _stroll
		"trap":
			_shut("roofs")
			people["salim"].pos = Vector2(59.6, 9.0) * TS
			people["salim"].face = PI * 0.9
			_exam_guard(g)
		"run":
			_open(g, "exam")
			g._ring_bell()
			g.chase_time = 0.0


# стражник идёт мимо: в чужом халате не узнаёт, пока не окажется вплотную
func _stroll(g, e, dt: float) -> void:
	e.alert = 0.0
	g._follow(e, g.hero.pos, 105.0, dt)
	if e.pos.x < 16.6 * TS and not thrown:
		_shut("roofs")
	if e.pos.distance_to(g.hero.pos) < 82.0:
		e.job.erase("brain")
		g._float("Стой! Это не твой халат!", e.pos + Vector2(-110, -110), Color("ff6a5a"))
		g._set_chase(e)


func _straw(g, at: Vector2, face: float):
	var e = g._enemy("guard", at.x, at.y, [], face)
	e.straw = true
	e.hp = 1
	e.armed = false
	e.robbed = true
	e.stripped = true
	return e


func _spar_on(g) -> void:
	spar_hits = 0
	spar_dodges = 0
	var k = g._enemy("guard", 21.4, 21.0, [], 0.0)
	k.style = "citizen2"
	k.hp = 60
	k.wid = "mace"
	k.robbed = true
	k.stripped = true
	k.nm = "Карим"
	g._set_chase(k)
	people["karim"] = k
	guard = k


func _exam_guard(g) -> void:
	for e in g.enemies.duplicate():
		if not e.straw:
			g.enemies.erase(e)
	folk = []
	guard = g._enemy("guard", 45.0, 8.4, [Vector2(45.0, 8.4), Vector2(27.5, 8.8)], PI)
	people.erase("karim")


# попался: комната начинается заново, ничего не пропало
func fail(g, why: String) -> void:
	if fade > 0.5:
		return
	if trial:
		g.hero.hp = g.hero.max_hp
		g.hero.dead = false
		return
	fade = 1.0
	var r := room()
	var h = g.hero
	g._leave_everything()
	h.pos = POINT[r] * TS
	h.hp = h.max_hp
	h.inv_t = 1.0
	h.kb = Vector2.ZERO
	h.dead = false
	g.mode = "play"
	g.projs = []
	g.bell_done = false
	g.wanted = false
	g.cam_f = h.pos - Vector2(640, 380)
	g._float(why, h.pos + Vector2(-60, -110), Color("ffd08a"))
	match r:
		1:
			if id() == "noise":
				h.pos = Vector2(43.6, 36.0) * TS
				wake = 0.0
			elif guard != null:
				guard.state = "patrol"
				guard.alert = 0.0
				guard.pos = guard.wps[0]
				guard.face = guard.base_face
				guard.path = []
		2:
			if id() == "hide":
				g.enemies.erase(guard)
				guard = null
				hidden_t = 0.0
				t = 0.0
		3:
			if id() == "spar" and guard != null:
				g.enemies.erase(guard)
				_spar_on(g)
		4:
			if id() == "robe" or id() == "coins":
				h.pos = Vector2(12.6, 11.6) * TS
			if id() == "coins":            # халат снова на верёвке, народ на месте
				step -= 1
				g.enemies.erase(guard)
				guard = null
				g.Robe.fresh()
				g.Sochki.fresh()      # прежняя кучка монет в счёт не идёт
				robe_line["taken"] = false
				_shut("roofs")
				_folk(g)
				said = String(STEPS[step][3])
			g.cam_f = h.pos - Vector2(640, 380)
		5:
			g.enemies = g.enemies.filter(func(e): return e.straw)
			for tr in g.traps:
				tr["sprung"] = false
			if id() == "run":
				step -= 1
				_shut("exam")
				h.key = false
				purse["taken"] = false
				purse["locked"] = true
				said = String(STEPS[step][3])
			_exam_guard(g)
	g._update_cam(1.0)


const SKIP := Rect2(505, 104, 270, 36)      # кнопка «Пропустить обучение», под словами Салима


func update(g, dt: float) -> void:
	if g.lvl == null or g.lvl.key != "school" or g.mode != "play":
		return
	clock += dt
	t += dt
	said_t += dt
	fade = maxf(0.0, fade - dt * 1.6)
	if active and g.live and (g._jp(KEY_BACKSPACE) or not trial and g.pause.open == "" and g.tutor.pressed(g, SKIP)):
		finish(g, true)
		return
	var h = g.hero
	for id_ in gates:
		var q: Dictionary = gates[id_]
		q["open"] = move_toward(q["open"], 1.0 if q["want"] else 0.0, dt * 2.5)
	if trial:
		if Trial.update(g, self, dt):
			finish(g, true)
		return
	for p in g.props:
		if p.has("rope"):
			p["cols"] = [] if h.roll_t > 0.0 else p["rope"]
	for k in ["salim", "karim", "sleeper"]:
		if people.has(k) and people[k] != guard:
			people[k].t += dt
			if k == "salim" and people[k].pos.distance_to(h.pos) < 420.0:
				people[k].face = lerp_angle(people[k].face, (h.pos - people[k].pos).angle(), minf(1.0, dt * 4.0))
	for e in g.enemies:
		if e.straw and not e.dead:
			e.alert = 0.0
			e.state = "patrol"
			e.kb *= 0.3
			if e.stun > 0.0:
				_break(g, e)
	for e in folk:                # стоят и болтают, пока не зазвенят монеты
		if not e.dead and e.job.is_empty() and e.stun <= 0.0:
			e.state = "idle"
			e.cyc = 1.0
			e.alert = 0.0
			e.notice = 0.0
	_apples(g, dt)
	_sacks(g)
	if id() != "run":
		g.chase_time = 0.0     # подкрепление на уроки не зовём, как бы долго Карим ни гонял
	# сытость и часы на уроке стоят
	match id():
		"walk":
			moved += h.pos.distance_to(_last)
			if moved > 160.0:
				_next(g)
		"rope":
			if h.pos.x > 15.1 * TS:
				_next(g)
		"sack":
			if h.pos.x > 19.2 * TS:
				_next(g)
		"apples":
			if dodged >= 3:
				_next(g)
		"dash":
			if h.dodge == "rush" and h.roll_t > 0.0:
				_next(g)
		"flip", "wall":
			var want := "somersault" if id() == "flip" else "wallflip"
			if h.dodge == want and h.roll_t > 0.0 and h.leap.get("down", false) and (want == "wallflip" or h.leap.has("foe")):
				h.breath = 1.0
				_next(g)
		"light":
			if guard != null and guard.state == "chase":
				fail(g, "Заметил! Держись тени")
			elif h.pos.x > 42.0 * TS:
				_next(g)
		"noise":
			_sleep(g, dt)
			if h.pos.x > 50.8 * TS and h.pos.y < 33.6 * TS:
				_next(g)
		"pocket":
			var b = people["buyer"]
			b.state = "still"
			b.alert = 0.0
			b.notice = 0.0
			stall["m"].notice = 0.0
			if stall["m"].state in ["shout", "grab"]:
				_calm(g)
			if b.robbed:
				_next(g)
		"stall":
			_shopkeeper(g, dt)
			if h.steal == null and int(g.stat["stolen"]) > thief_goods:
				thief_goods = int(g.stat["stolen"])
				h.carry = null
				_next(g)
		"hide":
			_hunt(g, dt)
		"bag":
			if looked or g.pause.open == "inv" or t > 14.0:
				_next(g)
		"lock":
			if lockdoor["taken"]:
				lockdoor["kind"] = "deco"
				_next(g)
		"sling":
			if straw["a0"].dead and straw["a1"].dead:
				_next(g)
		"quiet":
			if straw["q"].dead:
				_next(g)
		"swap":
			# оружие поднято, и вор хоть раз сменил его колёсиком
			if h.weapon == null and h.inv.is_empty():
				said = String(STEPS[step][3])
			elif g.arsenal.number > 0 or h.holster or t > 40.0:
				_next(g)
		"spar":
			_spar(g)
		"kick":
			var left := 0
			for p in crates:
				if not p.get("broken", false):
					left += 1
			if left <= 1 or h.pos.x < 14.4 * TS:
				for p in crates:
					if p.get("broken", false):
						p["cols"] = []
			if h.pos.x < 14.0 * TS and absf(h.pos.y - 20.0 * TS) < 4.0 * TS:
				_next(g)
		"pit":
			if h.pos.x < PIT.position.x * TS and absf(h.pos.y - 20.0 * TS) < 4.0 * TS:
				_next(g)
		"cord":
			roped = roped or h.rope != null
			if h.pos.x > 13.0 * TS and h.rope != null or roped and h.rope == null and h.pos.x > 8.9 * TS:
				_next(g)
		"awning":
			if int(tent["n"]) > 0:
				_next(g)
		"robe":
			if g.Robe.on != "":
				_next(g)
		"coins":
			if not thrown and not g.Sochki.heaps.is_empty():
				thrown = true
				_open(g, "roofs")
			if thrown and h.pos.x > 20.2 * TS:
				_next(g)
		"trap":
			if h.pos.x > 26.0 * TS:
				_next(g)
		"purse":
			if h.key:
				_next(g)
	_last = h.pos


func _calm(g) -> void:
	var m = stall["m"]
	m.state = "watch"
	m.cyc = 1.5
	m.wary_t = 0.0
	m.refuse_t = 0.0
	m.notice = 0.0
	m.pos = m.home


# лавочник то смотрит, то отворачивается: такт ровный, его легко прочитать
func _shopkeeper(g, dt: float) -> void:
	var m = stall["m"]
	people["buyer"].state = "still"
	people["buyer"].alert = 0.0
	people["buyer"].notice = 0.0
	if m.state in ["shout", "grab", "home"]:
		_calm(g)
		g._float("Ну-ка руки! Ещё раз.", m.pos + Vector2(-60, -110), Color("ffd08a"))
	if m.state == "watch" and m.cyc > 2.4:
		m.cyc = 2.4
	if m.state == "busy" and m.cyc < 0.2 and g.hero.steal != null:
		m.cyc = 0.2


# стражник входит, ищет и уходит, если вор спрятался
func _hunt(g, dt: float) -> void:
	var h = g.hero
	_calm(g)
	people["buyer"].state = "still"
	if guard == null and t > 2.2:
		guard = g._enemy("guard", 52.5, 29.4, [], -PI / 2.0)
		guard.robbed = true
		g._set_chase(guard)
	var inside: bool = h.hide != null and h.hide["phase"] == "inside"
	if inside:
		h.hide["left"] = maxf(h.hide["left"], 4.0)
		hidden_t += dt
	if guard == null:
		return
	if hidden_t > 5.0 and guard.state != "chase":
		guard.state = "leave"
		if g._follow(guard, Vector2(52.5, 30.0) * TS, 130.0, dt) or guard.pos.y > 28.4 * TS:
			g.enemies.erase(guard)
			guard = null
			g._float("Никого... Показалось.", Vector2(52.5, 26.0) * TS + Vector2(-80, -60), Color("ffd08a"))
			_next(g)
	elif guard.state != "chase" and guard.state != "search":
		guard.state = "search"
		guard.look_t = 2.0
		guard.last_seen = BARREL * TS + Vector2(90, 20)
	elif not inside and guard.state != "chase" and h.hide == null:
		g._set_chase(guard)


# спящий: слышит бег и хруст черепков, крадущегося не слышит
func _sleep(g, dt: float) -> void:
	var h = g.hero
	var s = people["sleeper"]
	var d: float = h.pos.distance_to(s.pos)
	var loud := 0.0
	if h.moving and d < 330.0:
		loud = 0.0 if h.sneaking else 1.9
		if h.roll_t > 0.0:
			loud = 3.0
		if h.sneaking and d < 44.0:
			loud = 1.2
	if loud > 0.0:
		wake += loud * dt
		if int(h.t * 7.0) % 3 == 0 and not h.sneaking:
			g.noise_vis = 1.0
	else:
		wake = maxf(0.0, wake - dt * 0.5)
	s.anim = "doze" if wake < 0.6 else "alert"
	if wake >= 1.0:
		wake = 0.0
		g._sfx("shout", s.pos, 0.0)
		fail(g, "«Кто тут бегает?!»")


# ---------- двор: мешки и яблоки ----------

func sack_at(k: int) -> Vector2:
	return Vector2((16.4 + k * 1.35) * TS, PASS_Y + sin(clock * 2.5 + k * 2.1) * 66.0)


func _sacks(g) -> void:
	var h = g.hero
	if h.roll_t > 0.0 or h.inv_t > 0.0:
		return
	for k in 2:
		if sack_at(k).distance_to(h.pos + Vector2(0, -6)) < 30.0:
			h.kb = Vector2(-430, 0)
			h.inv_t = 0.7
			h.hurt_t = 0.28
			g._sfx("hit_blunt", null, 0.0)
			g.juice.dust(h.pos, 6, Vector2.LEFT, 1.0)
			g._float("Ох!", h.pos + Vector2(-10, -100), Color("ffd08a"))


func _apples(g, dt: float) -> void:
	var h = g.hero
	var k = people.get("karim")
	if id() == "apples" and k != null:
		k.anim = "point" if toss < 0.55 else ""
		k.face = (h.pos - k.pos).angle()
		toss -= dt
		if toss <= 0.0 and h.pos.x > 18.4 * TS:
			toss = 1.7
			var from: Vector2 = k.pos + Vector2(0, -20)
			apples.append({"p": from, "v": (h.pos - from).normalized() * 330.0, "t": 1.5})
			g._sfx("throw", k.pos, 0.0)
	for a in apples:
		a["p"] += a["v"] * dt
		a["t"] -= dt
		if a["p"].distance_to(h.pos + Vector2(0, -8)) < 24.0 and a["t"] > 0.0:
			if h.roll_t > 0.0 or h.inv_t > 0.0:
				continue
			a["t"] = -9.0
			h.kb = a["v"].normalized() * 260.0
			h.inv_t = 0.5
			h.hurt_t = 0.28
			g._sfx("hit_blunt", null, -5.0)
			g._float("Бам!", h.pos + Vector2(-10, -100), Color("ffd08a"))
		elif a["t"] <= 0.0 or g._blocked(a["p"], 4.0):
			if a["t"] > -5.0:
				dodged += 1
				a["t"] = -9.0
				g._float("%d / 3" % mini(dodged, 3), h.pos + Vector2(-14, -100), Color("7ee0a0"))
				g.juice.chips(a["p"], 6, [Color("c23a2e"), Color("f2e2b0")], a["v"].normalized(), 0.6, 4.0)
	apples = apples.filter(func(a): return a["t"] > -5.0)


# ---------- подвал ----------

func _break(g, e) -> void:
	e.dead = true
	e.dead_t = 0.0
	e.body_hidden = true
	g.juice.chips(e.pos + Vector2(0, -30), 18, [Color("d9ab55"), Color("a8352f"), Color("efe2c0")], Vector2.from_angle(e.face + PI), 1.0, 26.0)
	g.juice.dust(e.pos, 7, Vector2.ZERO, 1.1)
	g._sfx("crate", e.pos, -4.0)


# Карим бьёт палкой с большим замахом и не всерьёз; считаем удачные уклонения и удары
func _spar(g) -> void:
	var k = guard
	if k == null:
		return
	if k.state != "chase":
		k.state = "chase"
		k.unseen = 0.0
	k.cd = maxf(k.cd, 0.0)
	var now: bool = k.windup > 0.0
	if now and not _was_windup:
		k.windup = 0.75
		spar_hits_before = int(g.stat["hits"])
	if not now and _was_windup and k.stun <= 0.0 and int(g.stat["hits"]) == spar_hits_before:
		spar_dodges += 1
		k.cd = 1.5
		g._float("Ушёл!", g.hero.pos + Vector2(-30, -110), Color("7ee0a0"))
	_was_windup = now
	if k.hp < spar_hp:
		spar_hits += 1
		g._float("%d / 3" % mini(3, spar_hits), k.pos + Vector2(-14, -110), Color("7ee0a0"))
	spar_hp = k.hp
	g.hero.hp = maxi(g.hero.hp, 2)
	if spar_hits >= 3:
		g.enemies.erase(k)
		guard = null
		people["karim"] = _person(g, "citizen2", k.pos / TS, k.face)
		people["karim"].nm = "Карим"
		_next(g)

var spar_hits_before := 0
var spar_hp := 60


# ---------- рисование ----------

func ents(list: Array) -> void:
	for k in people:
		if people[k] != guard and k != "buyer":
			list.append([people[k].pos.y, "extra", people[k]])
	for k in 2:
		list.append([sack_at(k).y, "school_sack", k])


func draw_straw(g, e) -> void:
	var c = g.world
	Pix.shadow(c, e.pos + Vector2(0, -3), 24.0, 0.4)
	var back: bool = absf(angle_difference(e.face, PI)) < 0.8
	var wob: float = sin(clock * 30.0) * 3.0 * clampf(e.flash * 6.0, 0.0, 1.0)
	Pix.spr(c, "straw", e.pos + Vector2(wob, 4), 3, 2 if e.dead else (1 if back else 0), not back and not e.dead)


func draw_sack(g, k: int) -> void:
	var c = g.world
	var p := sack_at(k)
	Pix.shadow(c, p, 26.0, 0.45)
	var top := Vector2(p.x, PASS_Y - 130.0)
	c.draw_line(top, p + Vector2(0, -66), Color("3a2530"), 5.0)
	c.draw_line(top, p + Vector2(0, -66), Color("b08a5c"), 2.5)
	Pix.spr(c, "swing_sack", p + Vector2(0, -10), 3)


func _draw_rope(c, p: Dictionary) -> void:
	var x: float = p["pos"].x
	var y0: float = p["pos"].y - 74.0
	var y1: float = p["pos"].y + 66.0
	for y: float in [y0, y1]:
		c.draw_rect(Rect2(x - 6, y - 44, 12, 48), Color("241a2b"))
		c.draw_rect(Rect2(x - 4.5, y - 42, 9, 45), Color("9a5c38"))
		c.draw_rect(Rect2(x - 4.5, y - 42, 3, 45), Color("c98a58"))
	var n := 16
	for lift: float in [34.0, 20.0]:
		for k in n:
			var u := float(k) / n
			var y := lerpf(y0, y1, u) - lift + sin(u * PI) * 7.0
			c.draw_rect(Rect2(x - 3, y, 6, 10), Color("3a2530"))
			c.draw_rect(Rect2(x - 1.5, y, 3, 9), Color("d9b27a") if k % 2 else Color("b98f5a"))
	for k in 4:
		var y := lerpf(y0, y1, 0.2 + k * 0.2) - 30.0
		var dye: Color = [Color("c35e48"), Color("297b85"), Color("e3b967"), Color("7a4a8c")][k]
		c.draw_colored_polygon(PackedVector2Array([Vector2(x + 2, y), Vector2(x + 2, y + 12), Vector2(x + 16 + sin(clock * 3.0 + k) * 3.0, y + 8)]), dye)


func _draw_fence(c, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	c.draw_rect(Rect2(at.x - 5, at.y - 30, 10, 34), Color("241a2b"))
	c.draw_rect(Rect2(at.x - 3.5, at.y - 28, 7, 31), Color("9a5c38"))
	c.draw_rect(Rect2(at.x - 3.5, at.y - 28, 2, 31), Color("c98a58"))
	c.draw_rect(Rect2(at.x - 2, at.y - 20, 4, 48), Color("3a2530"))
	c.draw_rect(Rect2(at.x - 1, at.y - 20, 2, 48), Color("d9b27a"))


# дверь из толстых досок; открываясь, уходит в стену
func _draw_gate(c, p: Dictionary) -> void:
	var k: float = 1.0 - float(gates[p["gate"]]["open"])
	if k <= 0.02:
		return
	var at: Vector2 = p["pos"]
	if p["side"]:
		var top := at.y - 72.0 - 56.0
		var long := 200.0 * k
		c.draw_rect(Rect2(at.x - 13, top, 26, long), Color("241a2b"))
		c.draw_rect(Rect2(at.x - 10, top, 20, long - 4), Color("8a5232"))
		c.draw_rect(Rect2(at.x - 10, top, 5, long - 4), Color("b87c48"))
		c.draw_rect(Rect2(at.x + 6, top, 4, long - 4), Color("5f3523"))
		for j in 4:
			var y := top + 20 + j * 46.0
			if y < top + long - 12:
				c.draw_rect(Rect2(at.x - 12, y, 24, 8), Color("565a6b"))
				c.draw_rect(Rect2(at.x - 12, y, 24, 2), Color("9aa0b4"))
				c.draw_rect(Rect2(at.x - 3, y + 3, 4, 3), Color("20192c"))
		if p["gate"] == "shop" and k > 0.9:
			# висячий замок: эту дверь вскрывают
			c.draw_arc(at + Vector2(17, -8), 7.0, PI, TAU, 10, Color("9aa0b4"), 3.0)
			c.draw_rect(Rect2(at + Vector2(7, -8), Vector2(20, 17)), Color("20192c"))
			c.draw_rect(Rect2(at + Vector2(9, -6), Vector2(16, 13)), Color("f2c230"))
			c.draw_rect(Rect2(at + Vector2(15, -2), Vector2(4, 6)), Color("20192c"))
		return
	var h := 104.0 * k
	var r := Rect2(at.x - 72, at.y - h, 144, h)
	c.draw_rect(r, Color("241a2b"))
	for j in 9:
		var x := r.position.x + 3 + j * 15.6
		c.draw_rect(Rect2(x, r.position.y + 3, 13, h - 5), Color("8a5232") if j % 2 else Color("965c38"))
		c.draw_rect(Rect2(x, r.position.y + 3, 3, h - 5), Color("b87c48"))
	for y: float in [16.0, 66.0]:
		if y < h - 10:
			c.draw_rect(Rect2(r.position.x, r.position.y + y, 144, 9), Color("565a6b"))
			c.draw_rect(Rect2(r.position.x, r.position.y + y, 144, 2), Color("9aa0b4"))


# куда смотреть: точка над предметом этого шага
func _target(g) -> Vector2:
	match id():
		"rope": return Vector2(13.7 * TS, PASS_Y - 60)
		"sack": return Vector2(17.0 * TS, PASS_Y - 150)
		"pocket": return people["buyer"].pos + Vector2(0, -106)
		"stall": return stall["pos"] + Vector2(-4, -96)
		"hide": return BARREL * TS + Vector2(0, -76)
		"lock": return lockdoor["pos"] + Vector2(16, -60)
		"sling": return (straw["a0"] if not straw["a0"].dead else straw["a1"]).pos + Vector2(0, -106)
		"quiet": return straw["q"].pos + Vector2(0, -106)
		"swap": return Vector2(24.6, 21.4) * TS + Vector2(0, -44) if g.hero.weapon == null and g.hero.inv.is_empty() else Vector2.INF
		"kick": return Vector2(15.7, 20.5) * TS + Vector2(0, -60)
		"pit": return Vector2(PIT.end.x + 0.6, PIT.position.y) * TS + Vector2(0, -8)
		"cord": return Vector2(5.46, 9.4) * TS if g.hero.rope == null else Vector2(14.2, 8.7) * TS
		"awning": return tent["pos"] + Vector2(0, -104) if g.hero.rope != null or g.hero.roll_t > 0.0 else Vector2(13.54, 9.4) * TS
		"robe": return robe_line["pos"] + Vector2(0, -100)
		"coins": return DOOR * TS + Vector2(0, -130) if thrown else Vector2.INF
		"flip": return guard.pos + Vector2(0, -106)
		"purse": return purse["pos"] + Vector2(0, -60)
		"run": return g.lvl.gate_pos + Vector2(0, -96)
	return Vector2.INF


func draw_marks(g, c) -> void:
	if trial:
		Trial.draw_marks(g, c)
		return
	if g.hero.steal != null or g.hero.pick != null:
		return
	var at := _target(g)
	if at != Vector2.INF:
		var y := at.y + roundf(sin(clock * 5.0) * 5.0)
		var tri := PackedVector2Array([Vector2(at.x - 13, y - 14), Vector2(at.x + 13, y - 14), Vector2(at.x, y + 4)])
		c.draw_colored_polygon(PackedVector2Array([Vector2(at.x - 18, y - 17), Vector2(at.x + 18, y - 17), Vector2(at.x, y + 9)]), Color("20192c"))
		c.draw_colored_polygon(tri, Color("f4d03f"))
	# спящий: шкала того, что он услышал
	if room() == 1 and people.has("sleeper"):
		var s = people["sleeper"]
		var f := ThemeDB.fallback_font
		if wake < 0.05:
			var u := fmod(clock * 0.6, 1.0)
			c.draw_string(f, s.pos + Vector2(12 + u * 16, -84 - u * 26), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 16 + int(u * 8), Color(0.8, 0.95, 1.0, 1.0 - u))
			c.draw_string(f, s.pos + Vector2(6, -80), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.8, 0.95, 1.0, 0.8))
		else:
			c.draw_rect(Rect2(s.pos + Vector2(-32, -108), Vector2(64, 10)), Color(0, 0, 0, 0.75))
			c.draw_rect(Rect2(s.pos + Vector2(-30, -106), Vector2(60 * clampf(wake, 0, 1), 6)), Color("ff7a4a"))


static func keycap(c, f: Font, at: Vector2, key: String, glow: float) -> float:
	key = Opt.say(key)
	var w := maxf(34.0, f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 20.0)
	c.draw_rect(Rect2(at + Vector2(0, 4), Vector2(w, 32)), Color("6a4a34"))
	c.draw_rect(Rect2(at, Vector2(w, 31)), Color("20192c"))
	c.draw_rect(Rect2(at + Vector2(2, 2), Vector2(w - 4, 27)), Color("f3e2bd").lerp(Color("ffd76a"), glow))
	c.draw_rect(Rect2(at + Vector2(2, 2), Vector2(w - 4, 3)), Color("fff8e4"))
	c.draw_string(f, at + Vector2(0, 22), key, HORIZONTAL_ALIGNMENT_CENTER, w, 17, Color("2a1c2e"))
	return w


func draw_hud(g, c) -> void:
	if trial:
		Trial.draw_hud(g, self, c)
		return
	var f := ThemeDB.fallback_font
	if g.pause.open == "" and g.title_t < 1.4:
		var line: String = Opt.say(said).replace("{name}", g.hero_name if g.hero_name != "" else "малец")
		var keys: Array = STEPS[step][2]
		var kw := -8.0
		for k in keys:
			kw += maxf(34.0, f.get_string_size(Opt.say(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 20.0) + 8.0
		var tw := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var w := maxf(tw, 270.0) + kw + 122.0
		var r := Rect2(640.0 - w / 2.0, 14, w, 82)
		Frame.panel(c, r)
		g._draw_face(c, Rect2(r.position + Vector2(8, 8), Vector2(66, 66)), g.Portrait.WHO.get("Ходжа Салим", "merchant"), "sly" if room() != 5 else "calm")
		var show := line.substr(0, int(said_t * 46.0))
		c.draw_string(f, r.position + Vector2(88, 32), "Ходжа Салим", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("8ed3c7"))
		c.draw_string(f, r.position + Vector2(88, 58), show, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("fff0d4"))
		var x := r.end.x - kw - 14.0
		for k in keys:
			x += keycap(c, f, Vector2(x, r.position.y + 22), k, 0.5 + 0.5 * sin(clock * 5.0)) + 8.0
		# шесть огоньков: какая это комната
		for i in ROOM_NAMES.size():
			var at := Vector2(r.position.x + 92 + i * 15, r.end.y - 12)
			Frame.star(c, at, 4.5, Color("eabf86") if i <= room() else Color("50606a"), Color("8ed3c7") if i < room() else (Color("fff0d4") if i == room() else Color("22333a")))
		c.draw_string(f, Vector2(r.position.x + 191, r.end.y - 7), ROOM_NAMES[room()], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("eabf86"))
		g.tutor.button(g, c, SKIP)
		if room() == 1:
			# на что смотреть внизу слева: свет или шум
			var y := 654.0 if id() == "light" else 679.0
			c.draw_rect(Rect2(28, y, 216, 24), Color(1.0, 0.85, 0.4, 0.5 + 0.5 * sin(clock * 5.0)), false, 3.0)
	if fade > 0.0:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.01, 0.04, minf(1.0, fade * 1.4)))
