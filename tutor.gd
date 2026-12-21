extends RefCounted
# Обучение: в первом забеге подсказки по одной. Сделал действие — появляется следующая.
# Backspace пропускает всё. Показывается один раз: в сохранении остаётся отметка.

const STEPS := [
	["lair", "walk", "Пройдись по комнате: клавиши W A S D"],
	["lair", "chest", "Подойди к сундуку слева и нажми E — это твой тайник"],
	["lair", "back", "Закрой меню клавишей Esc"],
	["lair", "menu", "Tab — меню: мастера, дом, огород. Открой его и закрой клавишей Esc"],
	["lair", "door", "Пора на дело: подойди к двери внизу комнаты и нажми E"],
	["play", "sneak", "Держи Shift и иди: так тише и тебя труднее заметить"],
	["play", "steal", "Зайди стражнику за спину и нажми E — срежь кошелёк"],
	["play", "fight", "Если заметили: левая кнопка мыши — удар, Пробел — перекат"],
	["play", "goal", "Цель: золотой ключ в хранилище. С ним уходи через северные ворота"],
]
const GOAL_TIME := 20.0   # последняя подсказка висит столько секунд

var enabled := false      # в тестах и на снимках обучения нет
var done := false
var step := 0
var t := 0.0
var seen_menu := false
var attacked := false
var rolled := false


func data() -> Dictionary:
	return {"done": done, "step": step}


func restore(d) -> void:
	if not d is Dictionary:
		d = {}
	done = bool(d.get("done", false))
	step = clampi(int(d.get("step", 0)), 0, STEPS.size() - 1)
	# после перезапуска меню закрыто: начинаем с того шага, который можно выполнить сразу
	if STEPS[step][1] == "back":
		step -= 1


# шаг, который сейчас на экране; "" — ничего не показываем
func current(g) -> String:
	if not enabled or done or g.mode != STEPS[step][0] or g.scene != null or g.jail != null or g.inspect != null:
		return ""
	if g.streets.board:
		return ""
	return STEPS[step][1]


func text(g) -> String:
	if STEPS[step][1] == "goal":
		if g.lvl.key != "bazaar":
			return "Цель: забрать добычу и уйти с ней через ворота или люк"
		if g.hero.key:
			return "Ключ у тебя! Уходи через северные ворота"
	return STEPS[step][2]


func _first_play() -> int:
	for i in STEPS.size():
		if STEPS[i][0] == "play":
			return i
	return 0


func _next(g) -> void:
	t = 0.0
	seen_menu = false
	attacked = false
	rolled = false
	g._sfx("coin", null, -10.0)
	if step >= STEPS.size() - 1:
		finish(g)
		return
	step += 1
	if g.mode == "lair":
		g._save()


func finish(g) -> void:
	done = true
	g._save()


func update(g, dt: float) -> void:
	if not enabled or done:
		return
	# вышел на дело, не дочитав про логово: переходим к подсказкам на улице
	if g.mode == "play" and STEPS[step][0] == "lair":
		step = _first_play()
		t = 0.0
	# сбежал из района раньше, чем кончились подсказки про цель
	if STEPS[step][1] == "goal" and (g.mode == "win" or (g.mode == "play" and g.district > g.start_district)):
		finish(g)
		return
	var id := current(g)
	if id == "":
		return
	if g._jp(KEY_BACKSPACE):
		finish(g)
		if g.mode == "lair":
			g._lair_say("Обучение пропущено.")
		else:
			g._say("Обучение пропущено.", 3.0)
		return
	var walking: bool = g.streets.walking
	match id:
		"walk":
			if walking and g.streets.home.distance_to(Vector2(372, 455)) > 50.0:
				_next(g)
		"chest":
			if not walking and g.lair_tab == "stash":
				_next(g)
		"back":
			if walking:
				_next(g)
		"menu":
			if not walking:
				seen_menu = true
			elif seen_menu:
				_next(g)
		"sneak":
			if g.hero.sneaking and g.hero.moving:
				t += dt
			if t > 1.2:
				_next(g)
		"steal":
			if int(g.stat["pickpocket"]) > 0:
				_next(g)
		"fight":
			if bool(g.inp["attack"]):
				attacked = true
			if bool(g.inp["roll"]):
				rolled = true
			if attacked and rolled:
				_next(g)
		"goal":
			t += dt
			if t > GOAL_TIME:
				_next(g)


func draw(g, c) -> void:
	if current(g) == "" or (g.mode == "play" and (g.hero.trade != null or g.title_t > 0.0)):
		return
	var f := ThemeDB.fallback_font
	# сверху по центру: не закрывает вора, сообщения и панели
	var r := Rect2(310, 14, 660, 60)
	if g.mode == "lair" and not g.streets.walking:
		r = Rect2(36, 90, 672, 56)   # справа открыто меню
	var glow := 0.65 + 0.35 * sin(g.time * 4.0)
	c.draw_rect(r, Color(0.06, 0.08, 0.13, 0.93))
	c.draw_rect(r, Color(0.96, 0.8, 0.5, glow), false, 2.0)
	c.draw_string(f, r.position + Vector2(16, 22), "Обучение  %d/%d" % [step + 1, STEPS.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("86e5d1"))
	c.draw_string(f, r.position + Vector2(0, 22), "Backspace — пропустить", HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16.0, 13, Color(1, 1, 1, 0.55))
	c.draw_string(f, r.position + Vector2(16, 46), text(g), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 32.0, 18, Color("f9ebce"))
