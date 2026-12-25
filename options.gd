extends RefCounted
# Настройки игры: картинка, окно, звук, эффекты. Лежат отдельно от сохранения и переживают новую игру.
# Любой файл спрашивает сам: const Opt := preload("res://options.gd"), дальше Opt.v["weather"] или Opt.few(n).
# В проверках и на снимках действуют значения по умолчанию, файл не читается и не пишется.
const PATH := "user://settings.json"
const DEFAULTS := {
	"full": false, "vsync": true, "fps": 0, "count": false,
	"sharp": true, "light": true, "weather": true, "mist": true, "water": true,
	"master": 100, "music": 70, "sounds": 70,
	"shake": 1.0, "flash": 1.0, "bits": 1.0, "zoom": true, "tips": 1,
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
	],
	"keys": [],
}
const KEYS := [
	["WASD, стрелки", "идти"], ["Shift", "красться"], ["Пробел", "перекат, ещё раз — рывок"], ["Бегом + Пробел", "через врага, от стены"],
	["ЛКМ", "удар, пращу зажать и отпустить"], ["ПКМ", "враг перед тобой: блок; на бегу: по стене"], ["V", "пинок"], ["R", "факел, держать — бросить"],
	["E", "украсть, взять, открыть, войти"], ["F", "торговать и торговаться, тащить тело"],
	["Q", "бросить оружие из рук"], ["1–9, колесо", "сменить оружие"], ["C", "лечь под чапан"],
	["B", "в логове расставить вещи, на участке позвать строителя"], ["X", "платок на лицо"], ["Z", "бросить горсть монет толпе"], ["H", "глоток из бурдюка"], ["J", "съесть еду сразу"], ["G", "послать пса"], ["Tab", "сумка"], ["M", "карта: щёлкни по значку, стрелка доведёт"], ["Esc", "пауза"],
]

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
