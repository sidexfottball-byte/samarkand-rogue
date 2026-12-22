extends RefCounted

# Each strip contains sky on the left, the *same* city silhouette on the right.
# Separate sky/roof layers let the celestial bodies set behind the actual skyline.
const SKYLINE := preload("res://assets/samarkand-skyline-cycle.png")
const MOSAIC := preload("res://assets/registan-mosaic.ttf")
const TILE_INLAY := preload("res://assets/registan-inlay.ttf")
const GLAZE := Color("51979a")
const EDGE := Color("203e49")
const CYCLE_SECONDS := 72.0
const CANVAS := Rect2(0, 0, 1280, 720)
const LAMPS := [Vector2(428, 211), Vector2(589, 297), Vector2(381, 305), Vector2(496, 308), Vector2(624, 311), Vector2(549, 315), Vector2(515, 318), Vector2(574, 330), Vector2(438, 333), Vector2(503, 342)]
enum Action { PLAY, SETTINGS, EXIT }
const MENU_LABELS := ["Играть", "Настройки", "Выход"]
const MENU_ORIGIN := Vector2(86, 424)
const MENU_STEP := 52.0
const MENU_SIZE := 31
enum SettingsRow { SOUND, GRAPHICS, CONTROLS, BACK, SAVE, DEFAULTS }
const SETTINGS_LABELS := ["ЗВУК", "ГРАФИКА", "УПРАВЛЕНИЕ", "НАЗАД", "СОХРАНИТЬ", "ПО УМОЛЧАНИЮ"]
const SETTINGS_BASELINES := [
	Vector2(86, 343), Vector2(86, 397), Vector2(86, 451),
	Vector2(86, 558), Vector2(205, 558), Vector2(384, 558),
]
const SETTINGS_CATEGORY_SIZE := 30
const SETTINGS_ACTION_SIZE := 24
const SETTINGS_TRANSITION_SECS := 0.60
enum NamePart { FIELD, NEXT, BACK }
const FIELD := Rect2(86, 349, 424, 58)
const NAME_INTRO_SECS := 0.78
const NAME_PROMPT := "Как зовут героя?"
const NAME_ACTION_SIZE := 24
const NAME_ACTIONS := ["ПРОДОЛЖИТЬ", "НАЗАД"]
const NAME_BASELINES := [Vector2(86, 474), Vector2(323, 474)]
enum DifficultyPart { PICKPOCKET, SHADOW, START, BACK }
const DIFF_IDS := ["pickpocket", "shadow"]
const DIFF_ROWS := [Vector2(86, 356), Vector2(86, 465)]
const DIFF_START := Vector2(86, 584)
const DIFF_BACK := Vector2(253, 584)
const DIFF_TRANSITION_SECS := 0.62
const IVORY := Color("fff0d4")
const SAND := Color("eabf86")
const MUTE := Color("b1c9ca")
var focused_item: int = Action.PLAY
var settings_focus: int = SettingsRow.SOUND
var _settings_from := 0.0
var _settings_to := 0.0
var _settings_started := 0.0
var name_focus: int = NamePart.FIELD
var name_warning := false
var caret_started := 0.0
var name_opened_at := -NAME_INTRO_SECS
var _diff_from := 0.0
var _diff_to := 0.0
var _diff_started := 0.0

func render(c: CanvasItem, page: String, value: String, t: float, pointer: Vector2, diff_data: Dictionary, selected_diff: int) -> void:
	_skyline(c, t)
	# Copper inset and the eight-point ornament echo the tiled portals.
	var copper := Color("a47761")
	for x in [30.0,1250.0]:
		var dr := 1.0 if x < 640.0 else -1.0
		for y in [28.0,692.0]:
			var dy := 1.0 if y < 360.0 else -1.0
			c.draw_line(Vector2(x,y), Vector2(x+dr*70,y), copper, 1)
			c.draw_line(Vector2(x,y), Vector2(x,y+dy*46), copper, 1)
	for i in 10:
		var x := 835.0 + fmod(float(i * 83) + t * (4.0+float(i%3)), 382.0)
		var y := 520.0 + float((i*37)%140) - fmod(t*7.0+float(i*7),36.0)
		var alpha := (0.1+0.3*(sin(t*0.9+float(i))*0.5+0.5))*(.7+.3*cos(t*TAU/CYCLE_SECONDS))
		c.draw_rect(Rect2(x,y,2,2),Color(1.0,0.68,0.36,alpha))
	seal(c, Vector2(103,157))
	c.draw_line(Vector2(133,157),Vector2(305,157),copper,1)
	var f := ThemeDB.fallback_font
	if page == "diff" or (page == "name" and _diff_amount(t) > 0.0):
		_draw_difficulty_transition(c, f, value, t, pointer, diff_data, selected_diff)
	elif page == "name":
		var age := _name_age(t)
		var outgoing := 1.0 - smoothstep(0.0, 0.17, age)
		if outgoing > 0.0:
			_title_overlay(c, f, outgoing)
		_name_form(c, f, value, t, pointer, age)
	else:
		_draw_settings_transition(c, f, t)

func _diff_amount(t: float) -> float:
	return move_toward(_diff_from, _diff_to, maxf(0.0, t - _diff_started) / DIFF_TRANSITION_SECS)

func show_difficulty(visible: bool, t: float) -> void:
	_diff_from = _diff_amount(t)
	_diff_to = 1.0 if visible else 0.0
	_diff_started = t

func _difficulty_alpha(amount: float) -> float:
	return smoothstep(0.35, 1.0, amount)

func _difficulty_offset(amount: float) -> Vector2:
	return Vector2(0.0, 10.0 * (1.0 - _difficulty_alpha(amount)))

func name_controls_after_difficulty(t: float) -> bool:
	return 1.0 - smoothstep(0.0, 0.54, _diff_amount(t)) >= 0.7

func difficulty_controls_visible(t: float) -> bool:
	return _difficulty_alpha(_diff_amount(t)) >= 0.7

func difficulty_part_at(at: Vector2, t: float) -> int:
	if not difficulty_controls_visible(t):
		return -1
	var offset := _difficulty_offset(_diff_amount(t))
	for i in DIFF_ROWS.size():
		var baseline: Vector2 = DIFF_ROWS[i] + offset
		if Rect2(baseline - Vector2(10, 28), Vector2(566, 92)).has_point(at):
			return i
	for part in [DifficultyPart.START, DifficultyPart.BACK]:
		var baseline := (DIFF_START if part == DifficultyPart.START else DIFF_BACK) + offset
		if Rect2(baseline - Vector2(9, 28), Vector2(121, 43)).has_point(at):
			return part
	return -1

func _draw_difficulty_transition(c: CanvasItem, f: Font, value: String, t: float, pointer: Vector2, data: Dictionary, selected: int) -> void:
	var amount := _diff_amount(t)
	var field_alpha := 1.0 - smoothstep(0.0, 0.54, amount)
	var diff_alpha := _difficulty_alpha(amount)
	# Both overlays use the skyline above, so entering and going back never reset the sun.
	if field_alpha > 0.0:
		_name_form(c, f, value, t, pointer, _name_age(t), field_alpha)
	if diff_alpha > 0.0:
		_difficulty_form(c, f, value, data, selected, difficulty_part_at(pointer, t), _difficulty_offset(amount), diff_alpha)

func _difficulty_form(c: CanvasItem, f: Font, value: String, data: Dictionary, selected: int, hovered: int, offset: Vector2, alpha: float) -> void:
	_inscription(c, Vector2(82,248) + offset, "СЛОЖНОСТЬ", 65, alpha)
	var question := "%s, как пойдёшь на дело?" % value.strip_edges()
	c.draw_string(f, Vector2(87,301) + offset + Vector2(1, 2), question, HORIZONTAL_ALIGNMENT_LEFT, 565, 27, _opacity(Color("121921"), alpha))
	c.draw_string(f, Vector2(87,301) + offset, question, HORIZONTAL_ALIGNMENT_LEFT, 565, 27, _opacity(SAND, alpha))
	for i in DIFF_IDS.size():
		var baseline: Vector2 = DIFF_ROWS[i] + offset
		var details: Dictionary = data[DIFF_IDS[i]]
		var label := String(details["name"]).to_upper()
		var info := String(details["desc"])
		# Only line breaks: leave the original rules and phrasing untouched.
		info = info.replace(", у вора", ",\nу вора") if i == 0 else info.replace(". Схватили", ".\nСхватили")
		var ink := Color("f7d2a1") if i == selected else (SAND if i == hovered else IVORY)
		var count := str(i+1) + " ·"
		c.draw_string(f, baseline + Vector2(0, -2), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, _opacity(ink, alpha))
		c.draw_string(MOSAIC, baseline + Vector2(34, 2), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, _opacity(Color("13202b"), alpha))
		c.draw_string(MOSAIC, baseline + Vector2(33, 0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, _opacity(ink, alpha))
		var text_at := baseline + Vector2(0, 31)
		c.draw_multiline_string(f, text_at + Vector2(1, 2), info, HORIZONTAL_ALIGNMENT_LEFT, 645, 19, -1, _opacity(Color("101a25"), alpha))
		c.draw_multiline_string(f, text_at, info, HORIZONTAL_ALIGNMENT_LEFT, 645, 19, -1, _opacity(Color("efdfc4"), alpha))
	for i in 2:
		var baseline := (DIFF_START if i == 0 else DIFF_BACK) + offset
		var label := "НАЧАТЬ" if i == 0 else "НАЗАД"
		var ink := Color("ffe1ac") if hovered == DifficultyPart.START + i else (SAND if i == 0 else MUTE)
		c.draw_string(MOSAIC, baseline + Vector2(1, 2), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, _opacity(Color("13202b"), alpha))
		c.draw_string(MOSAIC, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, _opacity(ink, alpha))
	c.draw_string(f, Vector2(86,630) + offset, "1 или 2 — выбрать, Enter — начать. Сложность потом не меняется.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, _opacity(MUTE, alpha))

func _settings_amount(t: float) -> float:
	return move_toward(_settings_from, _settings_to, maxf(0.0, t - _settings_started) / SETTINGS_TRANSITION_SECS)

func _start_settings_transition(destination: float, t: float) -> void:
	# Keep the current blend when Escape reverses a transition mid-flight.
	_settings_from = _settings_amount(t)
	_settings_to = destination
	_settings_started = t

func _title_alpha(amount: float) -> float:
	return 1.0 - smoothstep(0.0, 0.57, amount)

func _settings_alpha(amount: float) -> float:
	return smoothstep(0.39, 1.0, amount)

func _main_shift(amount: float) -> Vector2:
	return Vector2(-14.0 * smoothstep(0.0, 0.57, amount), 0.0)

func _settings_shift(alpha: float) -> Vector2:
	return Vector2(14.0 * (1.0 - alpha), 0.0)

func title_controls_visible(t: float) -> bool:
	return _title_alpha(_settings_amount(t)) >= 0.7

func settings_controls_visible(t: float) -> bool:
	return _settings_alpha(_settings_amount(t)) >= 0.7

func _draw_settings_transition(c: CanvasItem, f: Font, t: float) -> void:
	var amount := _settings_amount(t)
	var title_alpha := _title_alpha(amount)
	var settings_alpha := _settings_alpha(amount)
	# The city and ornament were already drawn once; only these two layers move.
	if title_alpha > 0.0:
		_title_overlay(c, f, title_alpha, _main_shift(amount))
	if settings_alpha > 0.0:
		_settings_overlay(c, f, settings_alpha, _settings_shift(settings_alpha))

func _opacity(color: Color, amount: float) -> Color:
	return Color(color, color.a * amount)

func _title_overlay(c: CanvasItem, f: Font, alpha: float, shift := Vector2.ZERO) -> void:
	var offset := shift + Vector2(0, -6.0 * (1.0 - alpha))
	_inscription(c, Vector2(82,267) + offset, "ТЕНЬ", 100, alpha)
	_inscription(c, Vector2(82,343) + offset, "САМАРКАНДА", 68, alpha)
	_menu(c, f, offset, alpha)

func _inscription(c: CanvasItem, baseline: Vector2, label: String, px: int, alpha: float) -> void:
	# Ivory tiles with a cool outline and jointed turquoise inlay on the large lettering.
	c.draw_string_outline(MOSAIC, baseline + Vector2(2, 3), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 3, _opacity(Color("101b29"), alpha))
	c.draw_string_outline(MOSAIC, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 2, _opacity(EDGE, alpha))
	c.draw_string(MOSAIC, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _opacity(IVORY, alpha))
	if px >= 60:
		c.draw_string(TILE_INLAY, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _opacity(GLAZE, alpha))

func _menu_label(item: int) -> String:
	return MENU_LABELS[item].to_upper()

func _menu_label_width(item: int) -> float:
	return MOSAIC.get_string_size(_menu_label(item), HORIZONTAL_ALIGNMENT_LEFT, -1, MENU_SIZE).x

func menu_item_at(at: Vector2, t: float) -> int:
	if not title_controls_visible(t):
		return -1
	var amount := _settings_amount(t)
	var offset := _main_shift(amount) + Vector2(0, -6.0 * (1.0 - _title_alpha(amount)))
	for item in MENU_LABELS.size():
		var baseline := _menu_baseline(item) + offset
		var width := _menu_label_width(item)
		if Rect2(baseline - Vector2(10, 32), Vector2(width + 24, 46)).has_point(at):
			return item
	return -1

func step_focus(direction: int) -> void:
	focused_item = posmod(focused_item + direction, MENU_LABELS.size())

func _menu_baseline(item: int) -> Vector2:
	return MENU_ORIGIN + Vector2(0, item * MENU_STEP)

func _menu(c: CanvasItem, f: Font, offset: Vector2, alpha: float) -> void:
	for item in MENU_LABELS.size():
		var baseline := _menu_baseline(item) + offset
		var selected := item == focused_item
		var color := SAND if selected else IVORY
		# Letters only. A tiny shadow preserves readability as sun lights up the walls.
		c.draw_string(MOSAIC, baseline + Vector2(1, 2), _menu_label(item), HORIZONTAL_ALIGNMENT_LEFT, -1, MENU_SIZE, Color(0.04, 0.07, 0.13, 0.80 * alpha))
		c.draw_string(MOSAIC, baseline, _menu_label(item), HORIZONTAL_ALIGNMENT_LEFT, -1, MENU_SIZE, _opacity(color, alpha))
	c.draw_string(f, MENU_ORIGIN + Vector2(0, 157) + offset, "↑ ↓  ·  Enter", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, _opacity(MUTE, alpha))

func _settings_label_size(index: int) -> int:
	return SETTINGS_CATEGORY_SIZE if index < SettingsRow.BACK else SETTINGS_ACTION_SIZE

func _settings_label_width(index: int) -> float:
	return MOSAIC.get_string_size(SETTINGS_LABELS[index], HORIZONTAL_ALIGNMENT_LEFT, -1, _settings_label_size(index)).x

func settings_item_at(at: Vector2, t: float) -> int:
	if not settings_controls_visible(t):
		return -1
	var offset := _settings_shift(_settings_alpha(_settings_amount(t)))
	for i in SETTINGS_LABELS.size():
		var baseline: Vector2 = SETTINGS_BASELINES[i] + offset
		if Rect2(baseline - Vector2(10, 32), Vector2(_settings_label_width(i) + 24, 46)).has_point(at):
			return i
	return -1

func open_settings(t: float) -> void:
	settings_focus = SettingsRow.SOUND
	_start_settings_transition(1.0, t)

func close_settings(t: float) -> void:
	_start_settings_transition(0.0, t)

func clear_settings_transition() -> void:
	_settings_from = 0.0
	_settings_to = 0.0

func step_settings_focus(direction: int, horizontal: bool = false) -> void:
	if horizontal:
		if settings_focus >= SettingsRow.BACK:
			var n := SETTINGS_LABELS.size() - SettingsRow.BACK
			settings_focus = SettingsRow.BACK + posmod(settings_focus - SettingsRow.BACK + direction, n)
	else:
		# Up/down see the footer as one row; left/right move within that row.
		settings_focus = posmod(mini(settings_focus, SettingsRow.BACK) + direction, SettingsRow.BACK + 1)

func _settings_overlay(c: CanvasItem, f: Font, alpha: float, offset: Vector2) -> void:
	_inscription(c, Vector2(82,256) + offset, "НАСТРОЙКИ", 70, alpha)
	for i in SETTINGS_LABELS.size():
		var baseline: Vector2 = SETTINGS_BASELINES[i] + offset
		var selected := i == settings_focus
		var back := i == SettingsRow.BACK
		var px := _settings_label_size(i)
		var col := Color("dad4c5") if selected else Color("a7b3b9")
		if back:
			col = Color("ffe1ac") if selected else SAND
		c.draw_string(MOSAIC, baseline + Vector2(1, 2), SETTINGS_LABELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0.04, 0.07, 0.13, 0.8 * alpha))
		c.draw_string(MOSAIC, baseline, SETTINGS_LABELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, _opacity(col, alpha))
	for tile in 5:
		c.draw_rect(Rect2(Vector2(86 + tile * 9, 505) + offset, Vector2(5, 2)), _opacity(Color("629595"), alpha))
	c.draw_string(f, Vector2(86,607) + offset, "↑ ↓ ← →  ·  Выбор    Esc  ·  Назад", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, _opacity(MUTE, alpha))

func seal(c: CanvasItem, at: Vector2) -> void:
	var ps := PackedVector2Array()
	for i in 16:
		var angle := TAU*float(i)/16.0 - PI/2.0
		ps.append(at+Vector2.from_angle(angle)*(17.0 if i%2==0 else 10.0))
	c.draw_colored_polygon(ps, Color("395f68"))
	ps.append(ps[0])
	c.draw_polyline(ps, SAND, 1.0)
	c.draw_rect(Rect2(at-Vector2(3,3),Vector2(6,6)),SAND)

func focus_name(part: int, t: float) -> void:
	name_focus = part
	caret_started = t

func open_name(t: float) -> void:
	_diff_from = 0.0
	_diff_to = 0.0
	name_opened_at = t
	name_warning = false
	focus_name(NamePart.FIELD, t)

func step_name_focus(direction: int, can_continue: bool, t: float) -> void:
	var next_part := posmod(name_focus + direction, 3)
	if next_part == NamePart.NEXT and not can_continue:
		next_part = posmod(next_part + direction, 3)
	focus_name(next_part, t)

func _name_action_width(index: int) -> float:
	return MOSAIC.get_string_size(NAME_ACTIONS[index], HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_ACTION_SIZE).x

func _name_age(t: float) -> float:
	return clampf(t - name_opened_at, 0.0, NAME_INTRO_SECS)

func _field_progress(age: float) -> float:
	return smoothstep(0.25, 0.59, age)

func _action_progress(age: float) -> float:
	return smoothstep(0.43, 0.73, age)

func _animated_field(progress: float) -> Rect2:
	return Rect2(FIELD.position + Vector2(0, 7.0 * (1.0 - progress)), FIELD.size)

func _action_baseline(index: int, progress: float) -> Vector2:
	return NAME_BASELINES[index] + Vector2(0, 6.0 * (1.0 - progress))

func name_part_at(at: Vector2, t: float) -> int:
	if not name_controls_after_difficulty(t):
		return -1
	var age := _name_age(t)
	var field_progress := _field_progress(age)
	var action_progress := _action_progress(age)
	# The keyboard is live immediately. Mouse regions only activate once visible.
	if field_progress >= 0.5 and _animated_field(field_progress).has_point(at):
		return NamePart.FIELD
	if action_progress >= 0.7:
		for i in NAME_ACTIONS.size():
			var baseline := _action_baseline(i, action_progress)
			if Rect2(baseline - Vector2(8, 29), Vector2(_name_action_width(i) + 20, 42)).has_point(at):
				return NamePart.NEXT + i
	return -1

func _field_outline(r: Rect2, cut: float) -> PackedVector2Array:
	var x := r.position.x
	var y := r.position.y
	var right := r.end.x
	var low := r.end.y
	return PackedVector2Array([
		Vector2(x + cut, y), Vector2(right - cut, y), Vector2(right, y + cut),
		Vector2(right, low - cut), Vector2(right - cut, low), Vector2(x + cut, low),
		Vector2(x, low - cut), Vector2(x, y + cut)
	])

func _name_form(c: CanvasItem, f: Font, value: String, t: float, pointer: Vector2, age: float, opacity := 1.0) -> void:
	var title_alpha := smoothstep(0.11, 0.45, age)
	var prompt_alpha := smoothstep(0.20, 0.51, age)
	var field_alpha := _field_progress(age)
	var actions_alpha := _action_progress(age)
	var help_alpha := smoothstep(0.55, NAME_INTRO_SECS, age)
	if title_alpha > 0.0:
		_inscription(c, Vector2(86,235 + 10.0 * (1.0-title_alpha)), "ТЕНЬ САМАРКАНДА", 44, title_alpha * opacity)
	if prompt_alpha > 0.0:
		c.draw_string(f, Vector2(86,318 + 8.0 * (1.0-prompt_alpha)), NAME_PROMPT, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, _opacity(SAND, prompt_alpha * opacity))
	if field_alpha > 0.0:
		_draw_name_field(c, f, value, t, age, field_alpha, opacity)
	if actions_alpha > 0.0:
		_draw_name_actions(c, value, pointer, t, actions_alpha, opacity)
	if help_alpha > 0.0:
		c.draw_string(f, Vector2(86,526 + 4.0 * (1.0-help_alpha)), "↑ ↓  ·  Выбор    Enter  ·  Подтвердить    Esc  ·  Назад", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, _opacity(MUTE, help_alpha * opacity))

func _draw_name_field(c: CanvasItem, f: Font, value: String, t: float, age: float, progress: float, opacity: float) -> void:
	var alpha := progress * opacity
	var focused := name_focus == NamePart.FIELD
	var field := _animated_field(progress)
	var rim := Color("78b9b0") if focused else Color("5b747d")
	if name_warning:
		rim = Color("ce936d")
	# Glaze and the tiny corner tiles light up after the field starts appearing.
	var glaze := smoothstep(0.32, 0.67, age)
	var trim := _opacity(rim, alpha * lerpf(0.48, 1.0, glaze))
	var outline := _field_outline(field, 8.0)
	c.draw_colored_polygon(_field_outline(Rect2(field.position + Vector2(2, 4), field.size), 8.0), Color(0.03, 0.07, 0.11, 0.66 * alpha))
	c.draw_colored_polygon(outline, Color(0.06, 0.12, 0.19, 0.91 * alpha))
	outline.append(outline[0])
	c.draw_polyline(outline, trim, 1.5, true)
	for side in [0, 1]:
		var edge_y := field.position.y + 5.0 if side == 0 else field.end.y - 5.0
		for tile in 4:
			var offset := 14.0 + tile * 8.0
			var edge_x := field.position.x + offset if side == 0 else field.end.x - offset - 5.0
			var tile_light := smoothstep(0.35 + tile * 0.033, 0.56 + tile * 0.033, age)
			c.draw_rect(Rect2(edge_x, edge_y, 5, 2), _opacity(trim, (0.65 if focused else 0.48) * tile_light))
	var ornament := Vector2(field.end.x - 25, field.get_center().y)
	c.draw_colored_polygon(PackedVector2Array([ornament + Vector2(0,-5), ornament + Vector2(5,0), ornament + Vector2(0,5), ornament + Vector2(-5,0)]), _opacity(trim, 0.69))
	var text_at := field.position + Vector2(21, 38)
	var width := field.size.x - 67.0
	var font_size := 28
	while font_size > 20 and f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width - 4.0:
		font_size -= 1
	if value.is_empty():
		c.draw_string(f, text_at, "Напиши имя", HORIZONTAL_ALIGNMENT_LEFT, width, 25, _opacity(Color("93a4ae"), alpha))
	else:
		c.draw_string(f, text_at, value, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, _opacity(IVORY, alpha))
	if focused and (age < NAME_INTRO_SECS or fposmod(t - caret_started, 1.1) < 0.60):
		var x := text_at.x + f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if value.is_empty():
			x -= 7.0
		c.draw_line(Vector2(x, text_at.y - 22), Vector2(x, text_at.y + 4), _opacity(Color("8dc9bb"), alpha), 1.5)
	if name_warning:
		c.draw_string(f, Vector2(86, field.end.y + 26), "Сначала введи имя", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, _opacity(Color("f0ad85"), alpha))

func _draw_name_actions(c: CanvasItem, value: String, pointer: Vector2, t: float, progress: float, opacity: float) -> void:
	var alpha := progress * opacity
	var ready := not value.strip_edges().is_empty()
	var hovered := name_part_at(pointer, t)
	for i in NAME_ACTIONS.size():
		var part := NamePart.NEXT + i
		var enabled := ready or part == NamePart.BACK
		var kbd := name_focus == part
		var hot := hovered == part or kbd
		var color := Color("9098a2")
		if enabled:
			color = Color("ffe1ac") if hot else (SAND if part == NamePart.NEXT else MUTE)
		var baseline := _action_baseline(i, progress)
		c.draw_string(MOSAIC, baseline + Vector2(1, 2), NAME_ACTIONS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_ACTION_SIZE, Color(0.04, 0.07, 0.13, 0.80 * alpha))
		c.draw_string(MOSAIC, baseline, NAME_ACTIONS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_ACTION_SIZE, _opacity(color, alpha))
		if enabled and kbd:
			c.draw_line(baseline + Vector2(0, 8), baseline + Vector2(_name_action_width(i), 8), _opacity(Color("78b9b0"), alpha), 1.5)

func _plate(c: CanvasItem, plate: int, buildings: bool, weight: float) -> void:
	if weight > 0.0:
		var region := Rect2(640 if buildings else 0, plate * 360, 640, 360)
		c.draw_texture_rect_region(SKYLINE, CANVAS, region, Color(1, 1, 1, weight), false, true)

func _skyline(c: CanvasItem, t: float) -> void:
	# Menu and name entry share the game clock, not the world simulation.
	var p := fposmod(t / CYCLE_SECONDS, 1.0)
	var a: int
	var b: int
	var blend: float
	if p < 0.22:
		a = 0; b = 1; blend = smoothstep(0.015, 0.22, p)
	elif p < 0.53:
		a = 1; b = 2; blend = smoothstep(0.22, 0.44, p)
	elif p < 0.77:
		a = 2; b = 3; blend = smoothstep(0.56, 0.77, p)
	else:
		a = 3; b = 0; blend = smoothstep(0.77, 0.98, p)
	_plate(c, a, false, 1.0)
	_plate(c, b, false, blend)
	var daylight := smoothstep(0.115, 0.285, p) * (1.0 - smoothstep(0.718, 0.90, p))
	var moon := 1.0 - smoothstep(0.035, 0.245, minf(p, 1.0 - p))
	var theta := p * TAU
	if moon > 0.0:
		var pos := Vector2(494 + sin(theta) * 93, 38 + (1.0 - cos(theta)) * 132).round()
		c.draw_texture_rect_region(SKYLINE, Rect2(2.0 * pos, Vector2(136,136)), Rect2(0,1440,68,68), Color(1,1,1,moon))
	if p > 0.14 and p < 0.86:
		var arc := (p - 0.14) / 0.72
		var sun := 2.0 * Vector2(338.0 + arc * 280.0, 216.0 - sin(arc * PI) * 151.0).round()
		var warmth := 1.0 - sin(arc * PI)
		var col := Color("fff0b5").lerp(Color("ffad73"), warmth)
		for radius in [50.0, 39.0, 29.0]:
			c.draw_circle(sun, radius, Color(col, .043), true, -1.0, false)
		# Stepped scanlines keep the sun in the same pixel grid as the domes.
		for y in range(-9, 10):
			var dx := floori(sqrt(90.0 - y*y))
			c.draw_rect(Rect2(sun + Vector2(-dx*2,y*2), Vector2(2+dx*4,2)), col)
	_wind(c, t, daylight)
	_plate(c, a, true, 1.0)
	_plate(c, b, true, blend)
	# Small pools of lamplight breathe in place; windows change into shaded recesses by day.
	for i in LAMPS.size():
		var glow := (1.0-daylight)*(.13 + .055*sin(t*1.6+i*1.7)+.028*sin(t*2.63+i))
		c.draw_rect(Rect2(2 * LAMPS[i], Vector2(4,6)), Color(1.0,.70,.33,glow))

func _wind(c: CanvasItem, t: float, day: float) -> void:
	# These wisps wrap outside the frame, never across a visible edge.
	for j in 3:
		var x := fposmod([476.0, 244.0, 33.0][j] + 180.0 + t * (1.05 + .54*j), 850.0) - 180.0
		var y := [107.0, 78.0, 42.0][j] as float
		var clouds := Color("e7d4bd") if j == 0 else Color("f0decb")
		clouds.a = (0.27 if j == 0 else 0.055) + day*(0.055 if j == 0 else 0.12)
		for i in 6:
			var start := Vector2(floorf(x+i*20),y+floorf(5*sin(float(i)+.19*j)))
			c.draw_rect(Rect2(start*2, Vector2(48.0 if j==1 else 80.0, 2)), clouds)
	if day < .01:
		return
	# One distant flock, deliberately small next to the skyline.
	var bx := fposmod(t * 7.2 + 265.0, 790.0) - 65.0
	for i in 4:
		var bird := Vector2(bx - i*7.0, 116.0 + sin(t*.13)*7.0 + i*2.8).round()*2.0
		var wing := -2.0 if sin(t*4.2 - i*.9) > -.1 else 2.0
		var tone := Color(.18,.26,.30,.62*day)
		c.draw_line(bird - Vector2(5,-wing), bird, tone, 2)
		c.draw_line(bird, bird + Vector2(5,wing), tone, 2)
