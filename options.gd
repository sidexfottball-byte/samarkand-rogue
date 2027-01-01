extends RefCounted
# Настройки игры: картинка, окно, звук, эффекты. Лежат отдельно от сохранения и переживают новую игру.
# Любой файл спрашивает сам: const Opt := preload("res://options.gd"), дальше Opt.v["weather"] или Opt.few(n).
# В проверках и на снимках действуют значения по умолчанию, файл не читается и не пишется.
const PATH := "user://settings.json"
const DEFAULTS := {
	"full": false, "vsync": true, "fps": 0, "count": false,
	"sharp": true, "light": true, "weather": true, "mist": true, "water": true,
	"master": 100, "music": 70, "sounds": 70,
	"shake": 1.0, "flash": 1.0, "bits": 1.0, "zoom": true, "mouse": 1.0, "tips": 1, "keys": {}, "peer": "",
}
# ступени качества: что гаснет первым на слабом компьютере
const STEPS := {
	"full": {"sharp": true, "light": true, "weather": true, "mist": true, "water": true, "bits": 1.0},
	"mid": {"sharp": true, "light": false, "weather": true, "mist": false, "water": true, "bits": 0.65},
	"light": {"sharp": false, "light": false, "weather": false, "mist": false, "water": false, "bits": 0.35},
}
const PAGES := [["screen", "ЭКРАН"], ["picture", "ГРАФИКА"], ["sound", "ЗВУК"], ["effects", "ЭФФЕКТЫ"], ["keys", "УПРАВЛЕНИЕ"]]
# строка: ключ, название, значения и подписи (пусто — ползунок 0..100), пояснение внизу
const ROWS := {
	"screen": [
		["full", "Окно", [false, true], ["В окне", "На весь экран"], "F11 переключает в любой момент."],
		["vsync", "Синхронизация", [true, false], ["Включена", "Выключена"], "Убирает разрывы картинки. Выключи, если мышь отстаёт."],
		["fps", "Предел кадров", [0, 30, 60, 120, 144], ["Нет", "30", "60", "120", "144"], "Меньше кадров — тише и холоднее компьютер."],
		["count", "Счётчик кадров", [false, true], ["Скрыт", "Виден"], "Кадры в секунду в углу экрана."],
		["tips", "Советы", [1, 2, 0], ["Новичку", "Всем", "Нет"], "Короткие карточки в городе. «Всем»: и в давно начатой игре."],
	],
	"picture": [
		["quality", "Качество", ["full", "mid", "light"], ["Полное", "Среднее", "Лёгкое"], "Меняет сразу всё ниже и частицы. Лёгкое — для слабого компьютера."],
		["sharp", "Чёткость", [true, false], ["Как у экрана", "Простая"], "Простая рисует 1280 на 720 и растягивает: большой экран легче."],
		["light", "Свет", [true, false], ["Живой", "Простой"], "Живой: тени от огня, блики на изразцах, рельеф людей."],
		["weather", "Погода", [true, false], ["Полная", "Простая"], "Простая: редкий дождь и снег, без лучей и клубов."],
		["mist", "Туман по земле", [true, false], ["Есть", "Нет"], "Дымка, что ползёт по улицам."],
		["water", "Отражения", [true, false], ["Есть", "Нет"], "Лужи и огни в них."],
	],
	"sound": [
		["master", "Общая громкость", [], [], "Всё сразу."],
		["music", "Музыка", [], [], "Дутар и дойра."],
		["sounds", "Звуки", [], [], "Шаги, удары, крики, гул базара."],
	],
	"effects": [
		["shake", "Тряска экрана", [1.0, 0.4, 0.0], ["Полная", "Слабая", "Нет"], "Когда бьют и рушат."],
		["flash", "Вспышки", [1.0, 0.35, 0.0], ["Яркие", "Слабые", "Нет"], "Колокол, искры, выстрел. Береги глаза."],
		["bits", "Частицы", [1.0, 0.65, 0.35], ["Много", "Средне", "Мало"], "Пыль, искры, осколки."],
		["zoom", "Приближение", [true, false], ["Есть", "Нет"], "Камера подходит ближе при краже и тихом ударе."],
		["mouse", "Мышь в 3D", [0.4, 0.7, 1.0, 1.5, 2.2], ["Тихая", "Мягкая", "Обычная", "Быстрая", "Резкая"], "Как быстро мышь крутит камеру в бою с дэвом."],
	],
	"keys": [],
}
# дела вора: имя, обычная клавиша, слова для страницы «Управление». Клавиши меняет игрок, своё лежит в v["keys"]: дело -> клавиша.
# Мышь пишется минусом: -1 левая, -2 правая, -3 колесо, -8 и -9 боковые. Новое дело: строка сюда, в game._poll_input спроси _ja("имя")
const ACTS := [
	["up", KEY_W, "идти вверх"], ["left", KEY_A, "идти влево"], ["down", KEY_S, "идти вниз"], ["right", KEY_D, "идти вправо"],
	["sneak", KEY_SHIFT, "красться"], ["roll", KEY_SPACE, "перекат, ещё раз — рывок; прыжок"],
	["attack", -1, "удар; пращу держать и отпустить"], ["throw", -2, "блок; на бегу: по стене, схватиться"], ["kick", KEY_C, "пинок"], ["torch", KEY_R, "факел, держать — бросить"],
	["interact", KEY_E, "украсть, взять, открыть, войти"], ["steal2", KEY_F, "торговать, тащить тело"],
	["switch", KEY_Q, "бросить оружие из рук"], ["bite", KEY_X, "съесть еду сразу"], ["sip", KEY_H, "глоток из бурдюка"],
	["tab", KEY_TAB, "сумка"], ["map", KEY_M, "карта: щёлкни по значку"], ["cover", KEY_V, "лечь под чапан"],
	["mask", KEY_J, "платок на лицо"], ["sochki", KEY_Z, "бросить горсть монет"], ["call", KEY_G, "послать питомца"], ["cart", KEY_N, "арба: доехать до цели"], ["build", KEY_B, "расставить вещи, строить"], ["coat", KEY_T, "намазать оружие, держать — другая"],
]
# эти не назначить: ими ходят по меню, выбирают оружие и ответы
const BUSY := [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_BACKSPACE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_F2, KEY_F11, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_META]
const NAMES := {KEY_SPACE: "Пробел", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_CAPSLOCK: "Caps", KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/", KEY_SEMICOLON: ";", KEY_APOSTROPHE: "'", KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]",
	KEY_BACKSLASH: "\\", KEY_MINUS: "-", KEY_EQUAL: "=", KEY_QUOTELEFT: "Ё", KEY_DELETE: "Del", KEY_INSERT: "Ins", KEY_PAGEUP: "PgUp", KEY_PAGEDOWN: "PgDn", KEY_HOME: "Home", KEY_END: "End",
	-1: "ЛКМ", -2: "ПКМ", -3: "Колесо", -8: "Мышь 4", -9: "Мышь 5"}

static var v := DEFAULTS.duplicate()
static var asked := {}               # какими настройки были в файле
static var saves := false            # настоящая игра: читать и писать файл, трогать окно


# ---------- файл ----------

static func read() -> void:
	v = DEFAULTS.duplicate()
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
	if d is Dictionary:
		for k in DEFAULTS:
			if d.has(k):
				v[k] = _sane(k, d[k])
	asked = v.duplicate()


# из файла может прийти что угодно: берём только то, что бывает
static func _sane(k: String, x):
	if k == "keys":
		return _sane_keys(x)
	if k == "peer":      # адрес друга, к кому заходил в прошлый раз
		return x if x is String and x.is_valid_ip_address() and x.length() < 16 else ""
	for page in ROWS.values():
		for r in page:
			if r[0] != k:
				continue
			if r[2].is_empty():
				return clampi(int(x), 0, 100) if x is float or x is int else DEFAULTS[k]
			for good in r[2]:
				if good is bool and x is bool and good == x or not good is bool and (x is float or x is int) and is_equal_approx(float(good), float(x)):
					return good
	return DEFAULTS[k]


static func write() -> void:
	if not saves or v == asked and FileAccess.file_exists(PATH):
		return      # ничего не меняли: может, настройки поправила вторая копия игры
	var mine := v.duplicate()
	var was := asked
	read()
	for k in mine:
		if mine[k] != was.get(k):
			v[k] = mine[k]
	asked = v.duplicate()
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(v, "\t"))


# ---------- клавиши ----------

static func code(act: String) -> int:
	if v["keys"].has(act):
		return v["keys"][act]
	for a in ACTS:
		if a[0] == act:
			return a[1]
	return KEY_NONE


static func down(act: String) -> bool:
	var k := code(act)
	return Input.is_mouse_button_pressed(-k) if k < 0 else Input.is_key_pressed(k)


static func key_name(k: int) -> String:
	return NAMES[k] if NAMES.has(k) else OS.get_keycode_string(k)


# чьё это уже: имя дела или ""
static func owner(k: int) -> String:
	for a in ACTS:
		if code(a[0]) == k:
			return a[0]
	return ""


static func words(act: String) -> String:
	for a in ACTS:
		if a[0] == act:
			return a[2]
	return ""


# почему эту клавишу дать нельзя, или ""
static func refuse(act: String, k: int) -> String:
	if k in BUSY:
		return "%s занята самой игрой: меню, оружие или ответы." % key_name(k)
	if k in [-1, -2] and not act in ["attack", "throw"]:
		return "%s нужна для окон. Её можно дать только удару или блоку." % key_name(k)
	if k == KEY_NONE or k < 0 and not NAMES.has(k):
		return "Эту клавишу игра не различает."
	return ""


# назначить. Занятую забирает и отдаёт прежнему делу старую клавишу этого
static func bind(act: String, k: int) -> void:
	var mine: Dictionary = v["keys"].duplicate()
	var other := owner(k)
	var was := code(act)
	mine[act] = k
	if other != "" and other != act:
		mine[other] = was
	v["keys"] = _slim(mine)


static func _slim(d: Dictionary) -> Dictionary:
	var out := {}
	for a in ACTS:
		if d.has(a[0]) and d[a[0]] != a[1]:
			out[a[0]] = d[a[0]]
	return out


# из файла: только знакомые дела, разрешённые клавиши и без повторов, иначе всё обычное
static func _sane_keys(x) -> Dictionary:
	if not x is Dictionary:
		return {}
	var out := {}
	for a in ACTS:
		if x.has(a[0]) and (x[a[0]] is float or x[a[0]] is int) and refuse(a[0], int(x[a[0]])) == "":
			out[a[0]] = int(x[a[0]])
	var seen := []
	for a in ACTS:
		var k: int = out.get(a[0], a[1])
		if k in seen or k in [-1, -2] and not a[0] in ["attack", "throw"]:
			return {}
		seen.append(k)
	return _slim(out)


# слова подсказок написаны под обычные клавиши: здесь они меняются на назначенные. Латинская буква сама по себе — это клавиша.
# mouse=false — строка про окно, где мышь остаётся мышью. R бывает и страницей «Сила», и рунами, поэтому факел пишется {факел}
const SAY := {"E": "interact", "F": "steal2", "Q": "switch", "X": "bite", "V": "cover", "B": "build", "J": "mask", "Z": "sochki", "H": "sip", "G": "call", "M": "map", "C": "kick", "W": "up", "A": "left", "S": "down", "D": "right",
	"Shift": "sneak", "SHIFT": "sneak", "Tab": "tab", "TAB": "tab", "Пробел": "roll", "ПРОБЕЛ": "roll", "ЛКМ": "attack", "ПКМ": "throw"}
static var _token: RegEx
static var _said := {}
static var _said_for := {}


static func say(s: String, mouse := true) -> String:
	if v["keys"].is_empty() or s == "":
		return s.replace("{факел}", key_name(code("torch"))).replace("{смазка}", key_name(code("coat")))
	if not is_same(_said_for, v["keys"]) or _said.size() > 400:
		_said = {}
		_said_for = v["keys"]
	var key := "%s|%s" % [s, mouse]
	if _said.has(key):
		return _said[key]
	if _token == null:
		_token = RegEx.create_from_string("(?<![\\p{L}\\p{N}])(WASD|Shift|SHIFT|Tab|TAB|Пробел|ПРОБЕЛ|ЛКМ|ПКМ|[A-Z])(?![\\p{L}\\p{N}])")
	var out := ""
	var at := 0
	for m in _token.search_all(s):
		var t := m.get_string(1)
		var now := t
		if t == "WASD":
			var four := ["up", "left", "down", "right"].map(func(a): return key_name(code(a)))
			now = ("" if four.all(func(n): return n.length() == 1) else ", ").join(four)
		elif SAY.has(t) and (mouse or not t in ["ЛКМ", "ПКМ"]):
			now = key_name(code(SAY[t])) if v["keys"].has(SAY[t]) else t
		out += s.substr(at, m.get_start(1) - at) + now
		at = m.get_end(1)
	out += s.substr(at)
	if mouse and v["keys"].has("throw"):
		out = out.replace("правой кнопкой", "кнопкой «%s»" % key_name(code("throw"))).replace("правую кнопку", "кнопку «%s»" % key_name(code("throw")))
	out = out.replace("{факел}", key_name(code("torch"))).replace("{смазка}", key_name(code("coat")))
	_said[key] = out
	return out


# ---------- значения ----------

static func quality() -> String:
	for id in STEPS:
		if STEPS[id].keys().all(func(k): return v[k] == STEPS[id][k]):
			return id
	return ""


static func value(k: String):
	return quality() if k == "quality" else v[k]


static func put(k: String, x) -> void:
	if k == "quality":
		v.merge(STEPS[x], true)
	else:
		v[k] = x


static func label(r: Array) -> String:
	if r[2].is_empty():
		return "%d" % int(v[r[0]])
	var i: int = r[2].find(value(r[0]))
	return r[3][i] if i >= 0 else "Своё"


static func reset(page: String) -> void:
	if page == "keys":
		v["keys"] = {}
	for r in ROWS[page]:
		put(r[0], "full" if r[0] == "quality" else DEFAULTS[r[0]])


# сколько частиц пустить вместо n
static func few(n: int) -> int:
	return n if v["bits"] >= 1.0 or n <= 1 else maxi(1, roundi(n * float(v["bits"])))


# ---------- применить ----------

static func _bus(id: String, percent: int, base: float) -> void:
	var i := AudioServer.get_bus_index(id)
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, id)
		AudioServer.set_bus_send(i, "Master")
	AudioServer.set_bus_mute(i, percent <= 0)
	# base — где ползунок стоит у прежней громкости, выше неё есть запас
	AudioServer.set_bus_volume_db(i, linear_to_db(pow(maxi(percent, 1) / base, 2.0)))


static func sound() -> void:
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())      # громко — не значит хрипло
	_bus("Master", int(v["master"]), 100.0)
	_bus("Music", int(v["music"]), 70.0)
	_bus("Sounds", int(v["sounds"]), 70.0)


static func screen(win: Window) -> void:
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if v["sharp"] else Window.CONTENT_SCALE_MODE_VIEWPORT
	Engine.max_fps = int(v["fps"])
	if not saves or DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.VSYNC_ENABLED if v["vsync"] else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != want:
		DisplayServer.window_set_vsync_mode(want)
	var now := win.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if now != v["full"]:
		win.mode = Window.MODE_FULLSCREEN if v["full"] else Window.MODE_WINDOWED


static func apply(g) -> void:
	sound()
	screen(g.get_window())
	g.light_mat.set_shader_parameter("plain", 0.0 if v["light"] else 1.0)
	g.world.material = g.people_mat if v["light"] else null
	g.grade_mat.set_shader_parameter("puffs", 1.0 if v["mist"] else 0.0)
