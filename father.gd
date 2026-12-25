extends RefCounted
# Конец первой главы: личина Зулмат-бека лопнула, внутри сидел Даниял, отец вора (boss_looks.gd рисует само чудище).
#   scene_   в тронном зале: вор подходит, опускается рядом на колени, они говорят, отец затихает, остаётся перстень
#   draw_road картинки последней сцены «Дороги» (game.gd, end_road)
#   mend     старые сохранения, где история кончилась троном или кражей перстня
# Спасти отца нельзя ни силой, ни люстрой. Крови на экране нет.
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Talk := preload("res://talk.gd")

const BREAK := 1.9            # столько лопается личина
const FADE := 2.6             # столько отец оседает
const NEAR := 136.0
# слова отца и что отвечает вор. {name} — как зовут вора
const PAGES := [
	["Личина раскололась, как пустой кувшин. Внутри на коленях сидит человек и щурится на свет.", "Кто ты?"],
	["Даниял. Был здесь эмиром, давно… Подойди ближе. Этот медальон я сам повесил сыну на шею.", "Отец? Ты же пропал той ночью."],
	["Послы привезли перстень, в подарок. Я надел, а снять уже не смог. Десять лет Зулмат ходила в моём теле, а я смотрел и не мог крикнуть.", "Мама погибла той ночью."],
	["Знаю. Я всё видел. У тебя её глаза, {name}.", "Обопрись на меня, я тебя выведу."],
	["Поздно, сынок. Тьма держалась мной, а я ею. Ты не виноват. Ты меня отпустил.", "Не уходи…"],
]

static var again := false     # старый финал отменён, вору об этом ещё не сказали


# ---------- прощание в зале ----------

static func _name(g) -> String:
	var n: String = g.net.friend_name if g.foreign else g.hero_name
	return n if n != "" else "сынок"


# где отец: там, где упало чудище
static func at(F: Dictionary) -> Vector2:
	return F["e"].pos


# зовёт bosses.gd каждый кадр после победы
static func scene_(g, F: Dictionary, dt: float) -> void:
	var h = g.hero
	var act: String = F.get("act", "crack")
	F["at_t"] = F.get("at_t", 0.0) + dt
	if act in ["talk", "fade"]:      # опускается сбоку, а не спиной к нам
		var side := 1.0 if h.pos.x >= at(F).x else -1.0
		var to: Vector2 = at(F) + Vector2(58.0 * side, 12)
		if h.pos.distance_to(to) > 3.0:
			h.pos = g._slide(h.pos, (to - h.pos).limit_length(150.0 * dt), 12.0)
	if act in ["talk", "fade", "still"] and knees(g):
		h.face = (at(F) - h.pos).angle()
	match act:
		"crack":
			var e = F["e"]      # чтобы не под самым троном и не в углу
			var mid: Vector2 = g.Bosses.at(g, 11.0, 7.4)
			var goal := Vector2(clampf(e.pos.x, mid.x - 300.0, mid.x + 300.0), clampf(e.pos.y, mid.y - 90.0, mid.y + 90.0))
			e.pos = g._slide(e.pos, (goal - e.pos).limit_length(130.0 * dt), 14.0)
			for k in [[0.45, "crash"], [0.95, "smash"], [1.35, "smash"]]:
				if F["at_t"] >= k[0] and F["at_t"] - dt < k[0]:
					g._sfx(k[1], null, -2.0)
					g.shake = 0.5
					g.fx.stones(at(F) + Vector2(0, -60), 9, Color("4d3d70"), 0.9)
					g.fx.stones(at(F) + Vector2(0, -90), 5, Color("e8b84a"), 0.9)
			if F["at_t"] > BREAK:
				g.fx.smoke(at(F), 16, Color(0.20, 0.15, 0.30, 0.8), 40.0, 60.0)
				_to(F, "wait")
				g._say("Там был человек. Подойди к нему.", 6.0)
		"wait":
			if not h.dead and h.roll_t <= 0.0 and Talk.on == null and F["at_t"] > 0.7 and h.pos.distance_to(at(F)) < NEAR:
				_page(g, F, int(F.get("page", 0)))
				_to(F, "talk")
		"talk":
			if Talk.on == null and F["act"] == "talk":      # отошёл: отец ждёт, разговор с того же места
				_to(F, "wait")
				F["at_t"] = -0.6
		"fade":
			h.moving = false
			if F["at_t"] > FADE:
				_to(F, "still")
		"still":
			if Talk.on == null and F["at_t"] > 0.2 and h.pos.distance_to(at(F)) < NEAR * 1.6:
				Talk.open(g, null, "Тронный зал", "father", "Он затих. Рука, которая десять лет носила перстень, наконец пуста.", [{"t": "Поднять перстень", "act": func():
					_to(F, "ring")
					g.Bosses.ring(g)
					return ""}], "rest")


static func _to(F: Dictionary, act: String) -> void:
	F["act"] = act
	F["at_t"] = 0.0


static func _page(g, F: Dictionary, k: int) -> void:
	F["page"] = k
	var w := _words(g, F, k)
	Talk.open(g, null, "Человек в старой парче" if k == 0 else "Даниял", "father", w["line"], w["opts"], w["mood"])
	g.hero.face = (at(F) - g.hero.pos).angle()


static func _words(g, F: Dictionary, k: int) -> Dictionary:
	var last := k == PAGES.size() - 1
	return {"line": String(PAGES[k][0]).replace("{name}", _name(g)), "mood": "sad", "opts": [{"t": PAGES[k][1], "act": func():
		if last:
			_to(F, "fade")
			return ""
		_page(g, F, k + 1)
		return ""}]}


# вор стоит на коленях рядом с отцом
static func knees(g) -> bool:
	var F: Dictionary = g.Bosses.F
	return not F.is_empty() and F.get("act", "") in ["talk", "fade", "still"] and not g.hero.moving and g.hero.pos.distance_to(at(F)) < NEAR * 1.6


static func draw(g, F: Dictionary) -> void:
	var c: CanvasItem = g.world
	var act: String = F.get("act", "crack")
	var t: float = F.get("at_t", 0.0)
	var p := at(F)
	if act == "crack":
		return
	var k: float = 0.0 if act != "wait" or F.get("page", 0) > 0 else clampf(1.0 - t / 1.4, 0.0, 1.0)
	c.draw_set_transform(p + Vector2(0, -4), 0.0, Vector2(1.0, 0.5))      # свет, который держали в клетке
	for q in 4:
		c.draw_circle(Vector2.ZERO, 92.0 - q * 20.0, Color(1.0, 0.80, 0.46, 0.05))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for q in 13:      # черепки личины и лоскуты вокруг
		var v := Vector2.from_angle(q * 2.4) * Vector2(42 + (q * 17) % 34, 22 + (q * 11) % 18)
		c.draw_rect(Rect2((p + v).round(), Vector2(6 if q % 3 else 9, 4)), [Color("33274e"), Color("4d3d70"), Color("c9962e")][q % 3])
	Pix.shadow(c, p + Vector2(0, -3), 26.0, 0.5)
	var side := 0.6 if g.hero.pos.x >= p.x else PI - 0.6
	if not F.has("side"):
		F["side"] = side
	elif act == "wait":
		F["side"] = side
	match act:
		"wait", "talk": g._spr_rig("father", F["side"], "kneel", int(g.time * 4.0) % 8, p)
		"fade": g._spr_rig("father", F["side"], "fade", clampi(int(t / FADE * 12.0), 0, 11), p)
		_: g._spr_rig("father", F["side"], "fade", 11, p)
	if act == "still":      # перстень откатился
		var r := p + Vector2(34.0 * -signf(cos(F["side"])), 16)
		c.draw_arc(r, 6.0, 0.0, TAU, 14, Color("7a5218"), 4.0)
		c.draw_arc(r, 6.0, 0.0, TAU, 14, Color("f0c050"), 2.0)
		c.draw_rect(Rect2(r + Vector2(-3, -10), Vector2(6, 5)), Color("15101c"))
		c.draw_circle(r + Vector2(-3, -9), 2.0 + 1.5 * absf(sin(g.time * 3.0)), Color(1, 0.95, 0.7, 0.8))
	if k > 0.0:      # остов чудища тает
		Mob.draw(c, "zulmat", "crack", 11, p + Vector2(0, 4), Vector2.DOWN, Color(1, 1, 1, k), false)


# ---------- старые сохранения ----------

# прежние концовки (трон или кража перстня) отменены: дом, добро, наряд и льготы при воре, а Зулмат-бек снова во дворце
static func mend(g) -> void:
	again = false
	# прежняя ошибка: Зулмат-бек побеждён, а перстень так и не подняли. Бой ждёт снова
	if g.Bosses.beaten.has("palace") and String(g.story.get("ending", "")) == "":
		g.Bosses.beaten.erase("palace")
	if g.Bosses.beaten.has("registan") and not g.story.get("keys", false):
		g.Bosses.beaten.erase("registan")
	if String(g.story.get("ending", "")) in ["throne", "rob"]:
		g.story["ending"] = ""
		g.Bosses.beaten.erase("palace")
		if not "palace" in g.places_seen:
			g.places_seen.append("palace")
		again = true


static func tell(g) -> void:
	if again and g.mode == "lair" and g.scene == null:
		again = false
		g._lair_say("Говорят, Зулмат-бек снова во дворце, и лицо у него теперь чужое. Твой дом и добро на месте.")


# ---------- «Дороги» ----------

static func _band(c: CanvasItem, r: Rect2, top: Color, low: Color, o: float) -> void:
	for k in 15:
		c.draw_rect(Rect2(r.position + Vector2(0, r.size.y * k / 15.0), Vector2(r.size.x, r.size.y / 15.0 + 1.0)), Color(top.lerp(low, k / 14.0), o))


static func _stars(c: CanvasItem, r: Rect2, time: float, o: float) -> void:
	for k in 44:
		var v := Vector2(fmod(k * 73.1, r.size.x - 4.0), fmod(k * 37.7, r.size.y - 4.0))
		c.draw_rect(Rect2(r.position + v, Vector2(2, 2) if k % 5 else Vector2(3, 3)), Color(1, 1, 0.9, (0.35 + 0.5 * (0.5 + 0.5 * sin(time * 1.7 + k))) * o))


# гряда: ломаная от края до края, не выходит за рамку
static func _ridge(c: CanvasItem, r: Rect2, y: float, tall: float, step: float, move: float, dye: Color, sharp := false, snow := Color.TRANSPARENT) -> void:
	var x := 0.0
	while x < r.size.x:
		var u := (x + move) / step
		var h: float = absf(fposmod(u, 1.0) - 0.5) * 2.0 if sharp else 0.5 + 0.5 * cos(u * TAU)
		h = (1.0 - h if sharp else h) * tall * (0.65 + 0.35 * absf(sin(floorf(u) * 2.7 + 1.0)))
		var w := minf(3.0, r.size.x - x)
		c.draw_rect(Rect2(r.position + Vector2(x, y - h), Vector2(w, r.size.y - y + h)), dye)
		if snow.a > 0.0 and h > tall * 0.55:
			c.draw_rect(Rect2(r.position + Vector2(x, y - h), Vector2(w, (h - tall * 0.55) * 0.8 + 3.0)), snow)
		x += 3.0


static func _walker(g, c: CanvasItem, p: Vector2, o: float, camel := false) -> void:
	c.draw_set_transform(p, 0.0, Vector2(1.0, 0.3))
	c.draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.3 * o))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	g._spr_rig_on(c, g._hero_style(), 0.0, "stride", int(g.time * 7.0) % 12, p, 3, o)
	if camel:
		Mob.draw(c, "camel", "walk", int(g.time * 8.0), p + Vector2(-86, 2), Vector2.RIGHT, Color(1, 1, 1, o), true, 1.1)


# три страны одна за другой: пески, снежный перевал, море
static func _land(g, c: CanvasItem, r: Rect2, k: int, o: float) -> void:
	var t: float = g.time
	match k:
		0:
			_band(c, r, Color("3b2f5c"), Color("f0a060"), o)
			c.draw_circle(r.position + Vector2(222, 132), 26.0, Color(1.0, 0.86, 0.56, o))
			_ridge(c, r, 196, 34, 150, t * 9.0, Color(Color("b06a40"), o))
			_ridge(c, r, 232, 26, 210, t * 22.0, Color(Color("d08a50"), o))
			_walker(g, c, r.position + Vector2(178, 258), o, true)
		1:
			_band(c, r, Color("5a7698"), Color("d8e4ec"), o)
			_ridge(c, r, 190, 108, 120, t * 6.0, Color(Color("5f7590"), o), true, Color(Color("f4f8fc"), o))
			_ridge(c, r, 230, 46, 96, t * 16.0 + 40.0, Color(Color("8ea2b6"), o), true, Color(1, 1, 1, o))
			c.draw_rect(Rect2(r.position + Vector2(0, 232), Vector2(r.size.x, r.size.y - 232)), Color(Color("e8eef4"), o))
			_walker(g, c, r.position + Vector2(150, 262), o)
			for q in 46:      # метель навстречу
				var v := Vector2(fposmod(q * 61.0 - t * (90.0 + q % 5 * 24.0), r.size.x - 4.0), fposmod(q * 43.0 + t * (38.0 + q % 4 * 10.0), r.size.y - 4.0))
				c.draw_rect(Rect2(r.position + v, Vector2(3, 3) if q % 3 else Vector2(2, 2)), Color(1, 1, 1, 0.85 * o))
		_:
			_band(c, r, Color("16304e"), Color("6fa0a8"), o)
			c.draw_circle(r.position + Vector2(74, 62), 17.0, Color(0.96, 0.95, 0.86, o))
			c.draw_rect(Rect2(r.position + Vector2(0, 170), Vector2(r.size.x, 130)), Color(Color("1f4a60"), o))
			for q in 24:
				var y := 178.0 + q * 5.0
				var x := fposmod(q * 57.0 - t * (8.0 + q), r.size.x - 34.0)
				c.draw_rect(Rect2(r.position + Vector2(x, y), Vector2(12 + q % 4 * 6, 2)), Color(0.78, 0.92, 0.94, (0.22 + 0.2 * absf(sin(t + q))) * o))
			var b := r.position + Vector2(150, 226 + 3.0 * sin(t * 1.6))
			c.draw_colored_polygon(PackedVector2Array([b + Vector2(-82, -8), b + Vector2(86, -12), b + Vector2(62, 22), b + Vector2(-58, 22)]), Color(Color("4a2c1c"), o))
			c.draw_rect(Rect2(b + Vector2(-80, -10), Vector2(164, 5)), Color(Color("8a5a34"), o))
			c.draw_rect(Rect2(b + Vector2(20, -148), Vector2(5, 140)), Color(Color("3a2418"), o))
			c.draw_colored_polygon(PackedVector2Array([b + Vector2(26, -144), b + Vector2(78 + 4.0 * sin(t * 2.0), -70), b + Vector2(26, -34)]), Color(Color("e2d3b0"), o))
			g._spr_rig_on(c, g._hero_style(), 0.0, "breathe", int(t * 5.0) % 16, b + Vector2(-34, -8), 3, o)


static func draw_road(g, c: CanvasItem, r: Rect2, k: int, o: float) -> void:
	var t: float = g.time
	match k:
		0:      # пустой трон на рассвете
			_band(c, r, Color("2a1a26"), Color("5e3230"), o)
			c.draw_rect(Rect2(r.position + Vector2(0, 236), Vector2(r.size.x, 64)), Color(Color("6b4a3a"), o))
			c.draw_rect(Rect2(r.position + Vector2(104, 236), Vector2(92, 64)), Color(Color("8f2b30"), o))
			Pix.spr(c, "throne", r.position + Vector2(150, 246), 5, 0, false, Color(1, 1, 1, o))
			for q in 3:
				var x := 26.0 + q * 74.0
				c.draw_colored_polygon(PackedVector2Array([r.position + Vector2(x, 0), r.position + Vector2(x + 26, 0), r.position + Vector2(x + 96, 299), r.position + Vector2(x + 36, 299)]), Color(1.0, 0.86, 0.56, 0.09 * o))
			for q in 18:
				c.draw_rect(Rect2(r.position + Vector2(fposmod(q * 47.0 + 5.0 * sin(t * 0.7 + q), 296.0), fposmod(q * 31.0 - t * 5.0, 290.0)), Vector2(2, 2)), Color(1, 0.9, 0.7, 0.4 * o))
		1:      # пески, снег, море: каждая страна по три секунды
			var u := fmod(maxf(0.0, t - float(g.scene.get("page_at", 0.0) if g.scene != null else 0.0)), 9.0) / 3.0
			var n := int(u)
			_land(g, c, r, n, o)
			var fade := smoothstep(0.86, 1.0, u - n)
			if fade > 0.0:
				_land(g, c, r, (n + 1) % 3, o * fade)
		2:      # костёр
			_band(c, r, Color("070b1c"), Color("1c2440"), o)
			_stars(c, Rect2(r.position, Vector2(r.size.x, 180)), t, o)
			_ridge(c, r, 214, 26, 170, 30.0, Color(Color("141a2e"), o))
			c.draw_rect(Rect2(r.position + Vector2(0, 226), Vector2(r.size.x, 74)), Color(Color("2a2430"), o))
			var f := r.position + Vector2(178, 262)
			c.draw_set_transform(f, 0.0, Vector2(1.0, 0.44))      # свет ложится на землю и не вылезает за рамку
			for q in 5:
				c.draw_circle(Vector2.ZERO, 82.0 - q * 14.0, Color(1.0, 0.55, 0.2, (0.07 + 0.01 * sin(t * 9.0 + q)) * o))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c.draw_line(f + Vector2(-20, 6), f + Vector2(18, -2), Color(Color("4a2c1a"), o), 6.0)
			c.draw_line(f + Vector2(-16, -3), f + Vector2(20, 7), Color(Color("5e3a22"), o), 6.0)
			for q in 7:
				var h := 16.0 + 13.0 * absf(sin(t * 7.0 + q * 1.9)) * (1.0 - absf(q - 3) * 0.22)
				c.draw_rect(Rect2(f + Vector2(-14 + q * 4, -h), Vector2(4, h)), Color(1.0, 0.44 + 0.09 * (q % 3), 0.12, o))
				c.draw_rect(Rect2(f + Vector2(-13 + q * 4, -h * 0.5), Vector2(3, h * 0.5)), Color(1.0, 0.86, 0.4, o))
			for q in 9:
				var y := fposmod(q * 23.0 + t * 34.0, 120.0)
				c.draw_rect(Rect2(f + Vector2(12.0 * sin(t * 1.3 + q * 2.1), -20.0 - y), Vector2(2, 2)), Color(1.0, 0.7, 0.3, (1.0 - y / 120.0) * o))
			g._spr_rig_on(c, g._hero_style(), 0.5, "kneel", int(t * 4.0) % 8, r.position + Vector2(108, 268), 4, o)
		3:      # перстень на ладони темноты: камень пуст, внутри вырезан чужой город
			_band(c, r, Color("0c0a14"), Color("241a30"), o)
			var m := r.position + Vector2(150, 176)
			for q in 4:
				c.draw_circle(m, 116.0 - q * 20.0, Color(1.0, 0.78, 0.4, 0.035 * o))
			for q in [[72.0, 24.0, "6a4414"], [72.0, 18.0, "c8902e"], [76.0, 7.0, "f6d684"], [62.0, 3.0, "8a5c1c"]]:
				c.draw_arc(m, q[0], 0.0, TAU, 64, Color(Color(q[2]), o), q[1])
			for q in 24:      # резьба по кругу
				var a := q * TAU / 24.0 + 0.1
				if absf(angle_difference(a, -PI / 2.0)) > 0.5:
					c.draw_line(m + Vector2.from_angle(a) * 67.0, m + Vector2.from_angle(a) * (73.0 + 4.0 * (q % 3)), Color(Color("5a3810"), o), 3.0)
			var s := m + Vector2(0, -88)
			c.draw_colored_polygon(PackedVector2Array([s + Vector2(-34, 6), s + Vector2(-22, -24), s + Vector2(22, -24), s + Vector2(34, 6), s + Vector2(20, 22), s + Vector2(-20, 22)]), Color(Color("c8902e"), o))
			c.draw_colored_polygon(PackedVector2Array([s + Vector2(-25, 3), s + Vector2(-16, -18), s + Vector2(16, -18), s + Vector2(25, 3), s + Vector2(13, 16), s + Vector2(-13, 16)]), Color(Color("0a0810"), o))
			c.draw_polyline(PackedVector2Array([s + Vector2(-6, -18), s + Vector2(2, -6), s + Vector2(-4, 2), s + Vector2(6, 16)]), Color(Color("8a7ab0"), o), 2.0)
			c.draw_rect(Rect2(s + Vector2(-15, -14), Vector2(5, 3)), Color(1, 1, 1, (0.4 + 0.3 * sin(t * 2.0)) * o))
		_:      # караван возвращается: Самарканд вдали на рассвете
			_band(c, r, Color("4a5a86"), Color("ffcf94"), o)
			c.draw_circle(r.position + Vector2(150, 170), 34.0, Color(1.0, 0.93, 0.74, o))
			var far := Color(Color("6a5a7c"), o)
			for q in [[40, 40], [92, 58], [150, 46], [206, 60], [262, 38]]:      # город виден только тенью
				c.draw_circle(r.position + Vector2(q[0], 200 - q[1] * 0.4), q[1] * 0.42, far)
				c.draw_rect(Rect2(r.position + Vector2(q[0] - q[1] * 0.42, 200 - q[1] * 0.4), Vector2(q[1] * 0.84, 60)), far)
			for q in [66, 122, 180, 236]:
				c.draw_rect(Rect2(r.position + Vector2(q, 142), Vector2(7, 90)), far)
			c.draw_rect(Rect2(r.position + Vector2(0, 208), Vector2(r.size.x, 40)), far)
			_ridge(c, r, 240, 20, 190, t * 18.0, Color(Color("c89058"), o))
			_walker(g, c, r.position + Vector2(178, 266), o, true)
