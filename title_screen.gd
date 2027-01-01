extends RefCounted

# Each strip contains sky on the left, the *same* city silhouette on the right.
# Separate sky/roof layers let the celestial bodies set behind the actual skyline.
const Sunset = preload("res://samarkand_sunset/dusk.gd")
var sunset := Sunset.new()
const MOSAIC := preload("res://assets/registan-mosaic.ttf")
const TILE_INLAY := preload("res://assets/registan-inlay.ttf")
const GLAZE := Color("51979a")
const EDGE := Color("203e49")
const CYCLE_SECONDS := 72.0
const CANVAS := Rect2(0, 0, 1280, 720)
const LAMPS := [Vector2(428, 211), Vector2(589, 297), Vector2(381, 305), Vector2(496, 308), Vector2(624, 311), Vector2(549, 315), Vector2(515, 318), Vector2(574, 330), Vector2(438, 333), Vector2(503, 342)]
enum Action { PLAY, SETTINGS, EXIT, NEW, FRIEND }
const MENU_LABELS := {Action.PLAY: "Играть", Action.NEW: "Новая игра", Action.FRIEND: "Играть с другом", Action.SETTINGS: "Настройки", Action.EXIT: "Выход"}
const MENU_ORIGIN := Vector2(88, 340)
const MENU_STEP := 62.0
const MENU_SIZE := 31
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
var saved := ""            # чья игра сохранена: тогда есть «Продолжить» и «Новая игра»
var menu = null            # menu.gd: рисует настройки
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
	var shade := _settings_amount(t)
	if page == "name" or page == "diff":
		shade = 1.0 if page == "diff" else smoothstep(0.0,0.25,_name_age(t))
	sunset.backdrop(c, t, shade)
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
		menu.draw_settings(c, settings_alpha, _settings_shift(settings_alpha))

func _opacity(color: Color, amount: float) -> Color:
	return Color(color, color.a * amount)

func _title_overlay(c: CanvasItem, f: Font, alpha: float, shift := Vector2.ZERO) -> void:
	var offset := shift + Vector2(0, -6.0 * (1.0 - alpha))
	sunset.overlay(c, items(), focused_item, saved, offset, alpha)

func _inscription(c: CanvasItem, baseline: Vector2, label: String, px: int, alpha: float) -> void:
	# Ivory tiles with a cool outline and jointed turquoise inlay on the large lettering.
	c.draw_string_outline(MOSAIC, baseline + Vector2(2, 3), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 3, _opacity(Color("101b29"), alpha))
	c.draw_string_outline(MOSAIC, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 2, _opacity(EDGE, alpha))
	c.draw_string(MOSAIC, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _opacity(IVORY, alpha))
	if px >= 60:
		c.draw_string(TILE_INLAY, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _opacity(GLAZE, alpha))

func items() -> Array:
	return [Action.PLAY, Action.NEW, Action.FRIEND, Action.SETTINGS, Action.EXIT] if saved != "" else [Action.PLAY, Action.FRIEND, Action.SETTINGS, Action.EXIT]


func _menu_label(item: int) -> String:
	return "ПРОДОЛЖИТЬ" if item == Action.PLAY and saved != "" else String(MENU_LABELS[item]).to_upper()

func _menu_label_width(item: int) -> float:
	return MOSAIC.get_string_size(_menu_label(item), HORIZONTAL_ALIGNMENT_LEFT, -1, MENU_SIZE).x

func menu_item_at(at: Vector2, t: float) -> int:
	if not title_controls_visible(t):
		return -1
	var amount := _settings_amount(t)
	var offset := _main_shift(amount) + Vector2(0, -6.0 * (1.0 - _title_alpha(amount)))
	var order := items()
	for i in order.size():
		var rect := sunset.rect_for(i, saved != "")
		rect.size.y = minf(rect.size.y, 56.0)
		rect.size.x += 6.0
		if rect.has_point(at-offset):
			return int(order[i])
	return -1

func step_focus(direction: int) -> void:
	var list := items()
	focused_item = list[posmod(list.find(focused_item) + direction, list.size())]

func open_settings(t: float) -> void:
	_start_settings_transition(1.0, t)

func close_settings(t: float) -> void:
	_start_settings_transition(0.0, t)

func clear_settings_transition() -> void:
	_settings_from = 0.0
	_settings_to = 0.0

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
