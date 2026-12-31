extends RefCounted
# Окно разговора: лицо, слова и ответы. Почти всех рисует plates.gd, прежний вид остался письмам и двум торговцам Базара. Вор стоит, мир идёт своим чередом.
# open(g, e, имя, облик, слова, ответы); ответ — {"t": текст, "sub": цена справа, "act": Callable, "off": почему нельзя}.
# act возвращает новые слова (разговор продолжается с теми же ответами), словарь {"line", "opts"} или "" — закрыть.
const Frame := preload("res://frame.gd")
const Portrait := preload("res://portrait.gd")
const Plates := preload("res://plates.gd")       # новый вид: плашки с картинками
const BOX := Rect2(256, 0, 812, 0)

static var on = null
static var keys := {}


static func open(g, e, nm: String, style: String, line: String, opts: Array, mood := "calm") -> void:
	on = {"e": e, "nm": nm, "style": style, "line": line, "opts": opts, "sel": 0, "mood": mood, "t": 0.0}
	keys = {"up": true, "down": true, "left": true, "right": true, "e": true}
	if e != null:
		g.hero.face = (e.pos - g.hero.pos).angle()
	g._sfx("ui_ok", null, -8.0)


static func close() -> void:
	on = null


static func _row(i: int) -> Rect2:
	if on.has("rows"):      # своё окно: сортировщик (depot.gd)
		return on["rows"][i]
	if Plates.fits(on):
		return Plates.layout(on)["cards"][i]
	var n: int = on["opts"].size()
	return Rect2(BOX.position.x + 176, 694.0 - n * 30.0 + i * 30.0 - 8.0, BOX.size.x - 190, 28)


static func _edge(name: String, down: bool) -> bool:
	var was: bool = keys.get(name, false)
	keys[name] = down
	return down and not was


# зовётся до хода вора: пока идёт разговор, кнопки действий вору не достаются
static func update(g, dt: float) -> void:
	if on == null:
		return
	var h = g.hero
	on["t"] += dt
	var e = on["e"]
	if g.mode != "lair" and (h.dead or h.hurt_t > 0.0 or g.mode != "play") or e != null and (e.dead or e.pos.distance_to(h.pos) > 170.0 or e.state == "flee") or _walks(g) or g.inp.get("throw", false):
		_eat(g)
		close()
		return
	on["nav"] = maxf(0.0, float(on.get("nav", 0.0)) - dt)
	var opts: Array = on["opts"]
	var pick := -1
	var pointer: Vector2 = g.get_viewport().get_mouse_position() if g.is_inside_tree() else Vector2.ZERO
	for i in opts.size():
		if _row(i).has_point(pointer):
			if pointer != on.get("mouse", pointer):
				on["sel"] = i                  # навёл — подсветилось
			if g.inp.get("left_click", false):
				pick = i
	on["mouse"] = pointer
	if Plates.fits(on) and g.inp.get("left_click", false) and on["t"] > 0.15 and Plates.layout(on)["cross"].has_point(pointer):
		_eat(g)
		g._sfx("ui_ok", null, -8.0)
		close()
		return
	if g.inp["num"] > 0 and g.inp["num"] <= opts.size():
		pick = g.inp["num"] - 1
	if g.live:
		if _edge("enter", Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER)) and on["t"] > 0.15:
			pick = on["sel"]
		for q in [["up", KEY_UP, Vector2i.UP], ["down", KEY_DOWN, Vector2i.DOWN], ["left", KEY_LEFT, Vector2i.LEFT], ["right", KEY_RIGHT, Vector2i.RIGHT]]:
			if _edge(q[0], Input.is_key_pressed(q[1])):
				if Plates.fits(on):
					on["sel"] = Plates.step(on, q[2])
				elif q[2].y != 0:
					on["sel"] = posmod(on["sel"] + q[2].y, opts.size())
				g._sfx("ui_move", null, -10.0)
	if g.inp["interact"] and on["t"] > 0.15:
		pick = on["sel"]
	_eat(g)
	g.inp["num"] = 0
	h.moving = false
	if pick >= 0:
		choose(g, pick)


# нажатие, сделанное в окне, до вора не доходит: и то, которым окно закрыли
static func _eat(g) -> void:
	for k in ["interact", "attack", "throw", "wall", "roll", "cover", "haggle", "steal2", "switch", "sochki", "sip", "mask", "call", "bite", "kick", "left_click"]:
		g.inp[k] = false


# уходит от разговора ногами. Стрелки вверх и вниз листают ответы, а не ведут прочь
static func _walks(g) -> bool:
	if g.live and [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT].any(func(k): return Input.is_key_pressed(k)):
		on["nav"] = 0.3
	return g.inp["move"].length() > 0.4 and on["t"] > 0.25 and float(on.get("nav", 0.0)) <= 0.0


# колесо мыши листает ответы, а не оружие
static func turn(g, way: int) -> void:
	on["sel"] = posmod(int(on["sel"]) + way, on["opts"].size())
	g._sfx("ui_move", null, -10.0)


static func choose(g, i: int) -> void:
	var it: Dictionary = on["opts"][i]
	on["sel"] = i
	if it.get("off", "") != "":
		on["line"] = it["off"]
		return
	g._sfx("ui_ok", null, -8.0)
	var was = on
	var back = it["act"].call() if it.has("act") else ""
	if on != was:
		return          # ответ сам открыл другой разговор или закрыл этот
	if back is Dictionary:
		on["line"] = back["line"]
		on["opts"] = back["opts"]
		on["sel"] = 0
		on["mood"] = back.get("mood", on["mood"])
	elif String(back) == "":
		close()
	else:
		on["line"] = String(back)


static func draw(g, c: CanvasItem, f: Font) -> void:
	if on == null:
		return
	if on.has("paint"):
		on["paint"].call(c, f)
		return
	if Plates.fits(on):
		Plates.draw(g, c, on)
		return
	var opts: Array = on["opts"]
	var n := opts.size()
	var words: Vector2 = f.get_multiline_string_size(on["line"], HORIZONTAL_ALIGNMENT_LEFT, BOX.size.x - 200, 18)
	var tall := maxf(168.0, 52.0 + words.y + n * 30.0 + 18.0)
	var r := Rect2(BOX.position.x, 700.0 - tall, BOX.size.x, tall)
	Frame.panel(c, r, 1.1)
	var face := Rect2(r.position + Vector2(14, 14), Vector2(146, 146))
	if on["style"] == "dove":
		g.Doves.face(g, c, face)
	else:
		var who := Portrait.face_of(on["nm"], on["style"])
		c.draw_texture_rect(Portrait.tex(who, on["mood"], fmod(g.time, 3.7) < 0.13), face, false)
	c.draw_rect(face, Color("6e4521"), false, 2.0)
	c.draw_string(f, r.position + Vector2(180, 32), on["nm"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("7ec8d0"))
	if on["style"] != "father":      # не до монет
		c.draw_string(f, Vector2(r.position.x, r.position.y + 32), "у тебя %d монет" % (on["purse"].call() if on.has("purse") else g._means()), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 14, Color("f4d03f"))
	c.draw_multiline_string(f, r.position + Vector2(180, 58), on["line"], HORIZONTAL_ALIGNMENT_LEFT, BOX.size.x - 200, 18, -1, Color(1, 0.98, 0.93, 0.96))
	for i in n:
		var row := _row(i)
		var it: Dictionary = opts[i]
		if i == on["sel"]:
			c.draw_rect(row, Color(0.94, 0.79, 0.46, 0.18))
			c.draw_rect(Rect2(row.position, Vector2(3, row.size.y)), Color("e6b84e"))
		var tint := Color(1, 1, 1, 0.45) if it.get("off", "") != "" else Color("ffe9a0")
		c.draw_string(f, row.position + Vector2(12, 20), it["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, tint)
		if it.has("sub"):
			c.draw_string(f, Vector2(row.position.x, row.position.y + 20), it["sub"], HORIZONTAL_ALIGNMENT_RIGHT, row.size.x - 12, 15, Color("f4d03f"))
