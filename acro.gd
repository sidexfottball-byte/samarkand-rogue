extends RefCounted
# Акробатика: общие вещи для перекладины (swing.gd), столба (pole.gd) и прыжков от стены к стене (hop.gd).
# Всё на правой кнопке: держишь — держится, отпустил — летит. Пробел тоже отпускает.
# Здесь: кто сейчас держит вора, подсказки, пока не научился, и место, куда он упадёт, если отпустит.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Swing := preload("res://swing.gd")
const Pole := preload("res://pole.gd")
const Hop := preload("res://hop.gd")
const Reel := preload("res://reel.gd")
const KINDS := {"swing": Swing, "pole": Pole, "hop": Hop, "reel": Reel}
const LEARN := 3                      # столько раз вышло — подсказки больше не нужны
const GOLD := Color("ffd76a")
const GREY := Color("b8b0a4")

static var skill := {}                # что уже умеет: {"swing": 2}


static func restore(d) -> void:
	skill = {}
	if d is Dictionary:
		for k: Variant in d:
			skill[str(k)] = int(d[k])


static func clear() -> void:
	for k in KINDS:
		KINDS[k].list = []


static func on(h) -> bool:
	return h.ride != null and h.ride.get("how", "") == "acro"


# куда смотрит камера: качается вор, а не весь мир
static func eye(h) -> Vector2:
	return of(h).eye(h) if on(h) else h.pos


static func of(h):
	return KINDS[h.ride["what"]]


static func learned(what: String) -> bool:
	return int(skill.get(what, 0)) >= LEARN


static func well(what: String) -> void:
	skill[what] = mini(LEARN, int(skill.get(what, 0)) + 1)


# каждый кадр после шага вора. true — его держит снасть, яма под ним не в счёт
static func tick(g) -> bool:
	if on(g.hero):
		return true
	return KINDS.values().any(func(k): return k.tick(g))


# вор на снасти. Зовёт tricks.ride
static func ride(g, dt: float) -> void:
	var h = g.hero
	h.moving = false
	h.sneaking = false
	h.crowd = false
	h.kb = Vector2.ZERO
	h.ride["t"] += dt
	of(h).ride(g, dt)


static func hold(g, what: String, more: Dictionary) -> void:
	var h = g.hero
	g._leave_everything()
	h.roll_t = 0.0
	h.leap = {}
	h.charge = 0.0
	h.ward_on = false
	h.grip = false
	h.kb = Vector2.ZERO
	h.ride = {"how": "acro", "what": what, "t": 0.0}
	h.ride.merge(more)


# прыгнуть к снасти: долетит и схватится, если кнопка ещё зажата
static func leap_to(g, dir: Vector2, to: Vector2, what: String, more: Dictionary) -> void:
	var held: bool = g.parkour.at(g.hero.pos)
	g.Vaults._fly(g, dir, to, {"acro": what, "dir": dir}.merged(more))
	if held:
		_aloft(g.hero)


# прыгает не с земли, а с высоты: приседать не от чего
static func _aloft(h) -> void:
	h.leap["top"] = 34.0
	h.roll_t = h.dodge_duration * 0.85


static func caught(g, w: Dictionary) -> bool:
	return KINDS[w["acro"]].caught(g, w)


# отпустил: полёт на d в сторону dir. Чуть не достал до края — повиснет на нём руками
static func throw_off(g, dir: Vector2, to: Vector2) -> void:
	var h = g.hero
	var V = g.Vaults
	var land := settle(g, h.pos, dir, to)
	if land["ok"] == "lip":
		V._fly(g, dir, land["at"], {"lip": land["lip"], "dir": dir})
	else:
		V._fly(g, dir, land["at"], {})
	h.breath = 1.0
	_aloft(h)


# рядом с этой точкой другая снасть: перекладина, столб или батут. own — та, с которой летит
static func snag(g, from: Vector2, to: Vector2, own) -> Dictionary:
	for b in Swing.list:
		# балка на пути: мимо неё не пролетит, даже если размахнулся сильнее, чем надо
		if not is_same(b, own) and Swing.whole(b) and Geometry2D.get_closest_point_to_segment(b["at"], from, to).distance_to(b["at"]) < 44.0:
			return {"ok": "bar", "at": b["at"], "b": b, "dir": from.direction_to(b["at"])}
	for b in Pole.list:
		if not is_same(b, own) and to.distance_to(b["at"]) < 44.0:
			return {"ok": "pole", "at": b["at"], "b": b, "dir": from.direction_to(b["at"])}
	for t in g.Hides.near(g):
		if to.distance_to(t["pos"]) < 58.0:
			return {"ok": "skin", "at": t["pos"], "b": t, "dir": from.direction_to(t["pos"])}
	return {}


# отпустил снасть: на соседнюю, на пол или мимо
static func let_go(g, what: String, l: Dictionary) -> void:
	var h = g.hero
	var dir: Vector2 = l["dir"]
	h.ride = null
	h.face = dir.angle()
	if l["ok"] != "hole":
		well(what)
	match l["ok"]:
		"bar":
			var side := Vector2(signf(dir.x) if absf(dir.x) > 0.01 else 1.0, 0)
			leap_to(g, dir, l["at"] - side * Swing.LONG * sin(0.25), "swing", {"b": l["b"], "side": side})
		"pole": leap_to(g, dir, l["at"] - dir * Pole.ROUND, "pole", {"b": l["b"]})
		"skin":
			g.Vaults._fly(g, dir, l["at"], {})
			_aloft(h)
			h.leap["skin"] = l["b"]
		_: throw_off(g, dir, l["at"])


# что будет там, куда летит: firm — пол, lip — край, hole — провал
static func settle(g, from: Vector2, dir: Vector2, to: Vector2) -> Dictionary:
	var V = g.Vaults
	var far := from.distance_to(to)
	var way := from.direction_to(to)
	for k in range(1, int(far / 8.0) + 1):      # стена на дороге: ближе не пустит
		if g._blocked(from + way * k * 8.0, 12.0):
			to = from + way * maxf(0.0, k - 1.0) * 8.0
			break
	for d in [0.0, 10.0, 20.0, 30.0]:
		for s in [1.0, -1.0]:
			var p: Vector2 = to + dir * d * s
			if not V._hole(g, p) and not V._solid(g, p):
				var mid := (p / TS).floor() * TS + Vector2(TS, TS) * 0.5      # не на самую кромку
				if [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN].any(func(n): return V._hole(g, p + n * 20.0)) and not V._solid(g, mid):
					p = p.lerp(mid, 0.8)
				return {"ok": "firm", "at": p}
	for d in [40.0, 50.0, 60.0]:
		var p: Vector2 = to + dir * d
		if not V._hole(g, p) and not V._solid(g, p):
			return {"ok": "lip", "at": p - dir * 32.0, "lip": p}
	return {"ok": "hole", "at": to}


# в этой ли комнате лаза
static func here(g, p: Vector2) -> bool:
	return g.Vaults._room_of(int((p.x - g.Vaults.at(g, 0, 0).x) / TS)) == g.Vaults.run["room"]


# ---------- рисунок ----------

static func pose(h) -> Array:
	return of(h).pose(h)


static func draw_hero(g) -> void:
	of(g.hero).draw_hero(g)


# вор держится руками за точку pin: кадр ставится так, чтобы ладонь попала в неё
static func by_hand(g, anim: String, frame: int, face: float, pin: Vector2) -> void:
	var h = g.hero
	var style: String = g._hero_style().trim_suffix("_torch")
	var at: Vector2 = pin - g._hand(style, anim, frame, face, Vector2.ZERO)
	g.hero_look = [style, anim, frame, face]
	g._spr_rig(style, face, anim, frame, at.round(), Color(1.6, 0.6, 0.6) if h.flash > 0.0 else Color.WHITE)


# круг на полу: сюда он сядет, если отпустит сейчас. Золотой — там твёрдо
static func mark(g, c: CanvasItem, at: Vector2, good: bool) -> void:
	var col := GOLD if good else GREY
	var beat := 0.75 + 0.25 * sin(g.time * 12.0) if good else 0.45
	c.draw_set_transform(at.round(), 0.0, Vector2(1.0, 0.5))
	c.draw_arc(Vector2.ZERO, 21.0, 0.0, TAU, 20, Color(0.06, 0.05, 0.08, 0.7 * beat), 8.0)
	c.draw_arc(Vector2.ZERO, 21.0, 0.0, TAU, 20, Color(col, beat), 4.0)
	if good:
		c.draw_circle(Vector2.ZERO, 9.0, Color(col, 0.6 * beat))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# мышь с горящей правой кнопкой и слово рядом
static func mouse(g, c: CanvasItem, at: Vector2, word: String, lit := true) -> void:
	var f := ThemeDB.fallback_font
	var beat := 0.5 + 0.5 * sin(g.time * 5.0)
	var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var m := (at - Vector2((w + 38.0) * 0.5, 20)).round()
	c.draw_rect(Rect2(m + Vector2(-8, -5), Vector2(w + 54.0, 49)), Color(0.06, 0.05, 0.09, 0.72))
	c.draw_rect(Rect2(m + Vector2(3, 0), Vector2(24, 39)), Color("20192c"))
	c.draw_rect(Rect2(m + Vector2(0, 3), Vector2(30, 33)), Color("20192c"))
	c.draw_rect(Rect2(m + Vector2(3, 3), Vector2(24, 33)), Color("f3e2bd"))
	c.draw_rect(Rect2(m + Vector2(15, 3), Vector2(12, 15)), Color("d8a860").lerp(Color("ff7a3a"), beat) if lit else Color("f3e2bd"))
	c.draw_rect(Rect2(m + Vector2(13, 3), Vector2(3, 15)), Color("20192c"))
	c.draw_rect(Rect2(m + Vector2(3, 18), Vector2(24, 3)), Color("20192c"))
	c.draw_string(f, m + Vector2(38, 26), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffe9b8"))


static func draw_high(g, c: CanvasItem) -> void:
	for k in KINDS:
		KINDS[k].draw_high(g, c)
