extends RefCounted
# Обучение: в первом забеге подсказки по одной. Сделал действие — появляется следующая.
# Backspace пропускает всё. Показывается один раз: в сохранении остаётся отметка.
# Остальному учат уроки Ходжи Салима (school.gd) и советы в городе (tips.gd).

const STEPS := [
	["lair", "walk", "Пройдись: W A S D"],
	["lair", "use", "Подойди к любой вещи и нажми E"],
	["lair", "door", "Пора на дело: туннель в стене, E"],
	["play", "sneak", "Держи Shift и иди: так тише и тебя труднее заметить"],
	["play", "steal", "Стражник спиной: E, потом E в зелёном"],
	["play", "fight", "Заметили? Зажми и отпусти ЛКМ. Пробел — перекат, дважды — рывок"],
	["play", "goal", "Цель: золотой ключ в хранилище. С ним уходи через северные ворота"],
]
const GOAL_TIME := 20.0   # последняя подсказка висит столько секунд

var tips = preload("res://tips.gd").new()     # советы в городе, по одному
var enabled := false      # в тестах и на снимках обучения нет
var done := false
var step := 0
var t := 0.0
var attacked := false
var rolled := false
var schooled := false     # прошёл уроки Ходжи Салима: уличные подсказки уже не нужны, только цель
var legacy := false       # начал играть до уроков: их ему не навязываем


func data() -> Dictionary:
	return {"done": done, "step": step, "school": schooled, "legacy": legacy, "tips": tips.data()}


func restore(d) -> void:
	if not d is Dictionary:
		d = {}
	done = bool(d.get("done", false))
	step = clampi(int(d.get("step", 0)), 0, STEPS.size() - 1)
	schooled = bool(d.get("school", false))
	legacy = bool(d.get("legacy", not d.has("school") and int(d.get("step", 0)) > 0))
	tips.restore(d.get("tips"), done or schooled or legacy or step > 0)


# шаг, который сейчас на экране; "" — ничего не показываем
func current(g) -> String:
	if not enabled or done or g.school.active or g.mode != STEPS[step][0] or g.scene != null or g.jail != null or g.inspect != null:
		return ""
	return STEPS[step][1]


func text(g) -> String:
	if STEPS[step][1] == "goal":
		if g.town != null:
			return "Бери, что плохо лежит, и неси домой. M — карта, стрелка под часами ведёт к дому"
		if g.lvl.key != "bazaar":
			return "Цель: забрать добычу и уйти с ней через ворота или люк"
		if g.hero.key:
			return "Ключ у тебя! Уходи через северные ворота"
	return STEPS[step][2]


# после уроков остаётся показать логово и цель; пропустил уроки — подсказок не будет
func after_school(skipped: bool) -> void:
	schooled = true
	if skipped:
		done = true
	elif not done:
		step = 1
		t = 0.0


func _first_play() -> int:
	if schooled:
		return STEPS.size() - 1
	for i in STEPS.size():
		if STEPS[i][0] == "play":
			return i
	return 0


func _next(g) -> void:
	t = 0.0
	attacked = false
	rolled = false
	g._sfx("good", null, -6.0)
	if step >= STEPS.size() - 1:
		finish(g)
		return
	step += 1
	if schooled and STEPS[step][0] == "play":
		step = STEPS.size() - 1
	if g.mode == "lair":
		g._save()


func finish(g) -> void:
	done = true
	g._save()


func update(g, dt: float) -> void:
	tips.update(g, dt)
	if not enabled or done or g.school.active:
		return
	# вышел на дело, не дочитав про логово: переходим к подсказкам на улице
	if g.mode == "play" and STEPS[step][0] == "lair":
		step = _first_play()
		t = 0.0
	# сбежал из района раньше, чем кончились подсказки про цель
	if STEPS[step][1] == "goal" and (g.mode == "win" or (g.mode == "play" and g.town == null and g.district > g.start_district)):
		finish(g)
		return
	var id := current(g)
	if id == "":
		return
	if g._jp(KEY_BACKSPACE) or pressed(g, skip_rect(g)):
		finish(g)
		if g.mode == "lair":
			g._lair_say("Обучение пропущено.")
		else:
			g._say("Обучение пропущено.", 3.0)
		return
	match id:
		"walk":
			if g.den.pos.distance_to(g.den.START) > 50.0:
				_next(g)
		"use":
			if g.den.used:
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


# ---------- кнопка «Пропустить обучение» ----------

func skip_rect(g) -> Rect2:
	return Rect2(505, 546, 270, 36) if g.mode == "lair" else Rect2(505, 82, 270, 36)


func _over(g, r: Rect2) -> bool:
	return r.has_point(g.get_viewport().get_mouse_position())


func pressed(g, r: Rect2) -> bool:
	return g.live and g.inp["left_click"] and _over(g, r)


func button(g, c, r: Rect2) -> void:
	var f := ThemeDB.fallback_font
	var on := _over(g, r)
	c.draw_rect(r, Color("20192c"))
	c.draw_rect(r.grow(-2.0), Color("f3e2bd") if on else Color("c98a3a"))
	c.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4.0, 3)), Color("fff8e4") if on else Color("eabf86"))
	c.draw_string(f, r.position + Vector2(0, 24), "Пропустить обучение", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color("2a1c2e"))


func draw(g, c) -> void:
	tips.draw(g, c)
	if current(g) == "" or (g.mode == "play" and (g.hero.trade != null or g.title_t > 0.0)):
		return
	var f := ThemeDB.fallback_font
	# сверху по центру: не закрывает вора, сообщения и панели
	var r := Rect2(310, 14, 660, 60)
	if g.mode == "lair":
		r = Rect2(310, 590, 660, 60)   # сверху лестница и оружие
	var glow := 0.65 + 0.35 * sin(g.time * 4.0)
	c.draw_rect(r, Color(0.06, 0.08, 0.13, 0.93))
	c.draw_rect(r, Color(0.96, 0.8, 0.5, glow), false, 2.0)
	# после уроков Ходжи Салима остаётся три подсказки: вещь, лестница, цель
	var at: int = [0, 1, 2, 3, 3, 3, 3][step] if schooled else step + 1
	c.draw_string(f, r.position + Vector2(16, 22), "Обучение  %d/%d" % [maxi(1, at), 3 if schooled else STEPS.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("86e5d1"))
	button(g, c, skip_rect(g))
	var line: String = g.Opt.say(text(g))
	# длинная подсказка мельчает, но не обрезается
	var size := 18
	while size > 12 and f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > r.size.x - 32.0:
		size -= 1
	c.draw_string(f, r.position + Vector2(16, 46), line, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 32.0, size, Color("f9ebce"))
