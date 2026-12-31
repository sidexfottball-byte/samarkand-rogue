extends RefCounted
# Боссы-чудища: облик и движения. Кого, когда и чем ранит, решает bosses.gd, здесь только картинка (tools/blender/beasts.py).
# F2 возвращает прежних людей: тогда draw() отвечает «нет», и bosses.gd рисует по-старому.
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const KIND := {"registan": "hound", "observatory": "owl", "slums": "buran", "palace": "zulmat"}
const BIG := {"hound": 1.0, "owl": 1.0, "buran": 1.0, "zulmat": 1.0, "captive": 1.0}
const Captive := preload("res://captive.gd")
const BORN := 1.3      # столько из атамана вылезает чудище


static func on(key: String) -> bool:
	return KIND.has(key) and Pix.Hero3D.on


static func warm(key: String) -> void:
	if KIND.has(key):
		Mob.warm(KIND[key])


# движение и кадр: [имя, кадр, по кругу]
static func pose(g, F: Dictionary, e) -> Array:
	if F.has("show"):      # показ: движение задаёт съёмка
		return F["show"]
	var st: float = F["st"]
	var t: float = g.time
	if F.get("beast", false):
		return Captive.pose(F, e, st, t)
	if F["key"] == "slums" and F["over"] != "":
		return ["fall", int(st * 9.0), false]
	if F["key"] == "palace":
		return _zulmat(F, e, st, t)
	if F["over"] != "" and st > 0.2:
		return ["lie", int(t * 4.0), true]
	if F["key"] == "slums":
		return _buran(F, e, st, t)
	if F["key"] == "observatory":
		return _owl(F, e, st, t)
	var H = preload("res://hound_fight.gd")
	match F["step"]:
		"gd_p1", "gd_p2", "gd_bite", "gd_bite2":      # бьёт ровно на середине движения
			F["blow"] = {"gd_p1": "swipe", "gd_p2": "paw2", "gd_bite": "bite", "gd_bite2": "bite"}[F["step"]]
			var w: float = H.wind(F, F["step"])
			return [F["blow"], int(st / w * 4.0) if st < w else 4 + int((st - w) * 22.0), false]
		"gd_rear": return ["rear", int(st * 12.0), false]
		"gd_pounce":
			if st < H.CROUCH: return ["leap", int(st / H.CROUCH * 3.0), false]
			if st < H.CROUCH + H.AIR: return ["leap", 3 + int((st - H.CROUCH) / H.AIR * 4.0), false]
			return ["leap", 7 + int((st - H.CROUCH - H.AIR) * 14.0), false]
		"gd_leash": return ["aim", int(st * 16.0), true] if st < H.RUSH else ["run", int(st * 24.0), true]
		"gd_sweep":
			if st < H.SWEEP_WIND: return ["aim", int(st * 18.0), true]
			return ["run", int(st * 24.0), true] if st < H.SWEEP_WIND + H.SWEEP else ["idle", int(t * 8.0), true]
		"gd_lunge":
			F["blow"] = "lunge"
			if st < H.SNARL: return ["snarl", int(st / 0.45 * 6.0) if st < 0.45 else 4 + int(st * 14.0) % 2, false]
			return ["lunge", int((st - H.SNARL) / H.LUNGE * 8.0), false]
		"gd_worry": return ["worry", int(st * 16.0), true]
		"gd_reel": return ["reel", int(st / H.REEL * 10.0), false]
		"gd_toss": return ["toss", int(st / H.TOSS * 8.0), false]
		"gd_shake": return ["shake", int(st * 22.0), true]
		"gd_tear": return ["tear", int(st / H.TEAR * 12.0), false]
		"gd_brake": return ["rear", int(st * 10.0), false]
		"gd_yank": return ["yank", int(st * 16.0) if st < 0.6 else 9 + int(st * 9.0) % 5, false]
		"flash": return ["howl", int(st / 0.9 * 8.0), false]
		"aim": return ["aim", int(st * 16.0), true]
		"dash": return ["run", int(st * 22.0), true]
		"dizzy": return ["sniff" if F.get("sniffs", false) else "dizzy", int(st * (6.0 if F.get("sniffs", false) else 7.0)), true]
		"rest":
			if F.get("howls", false):
				return ["howl", 2 + int(st * 9.0) % 6, true]
			if F.get("blow", "") != "" and st < 0.3:
				return [F["blow"], 6 + int(st * 9.0), false]
	if e.moving:
		return ["walk", int(e.gait), true]
	return ["idle", int(t * 6.0), true]


# откуда у совы идёт луч: голова вынесена вперёд, картинка знает только восемь сторон
static func eyes(e, a: float) -> Vector2:
	var d := Vector2.from_angle(roundf(preload("res://owl_fight.gd").turned(Vector2.from_angle(a)).angle() / (PI / 4.0)) * PI / 4.0)
	return e.pos + Vector2(d.x * 82.0, d.y * 26.0 - 56.0)


static func _owl(F: Dictionary, e, st: float, t: float) -> Array:
	match F["step"]:
		"warm", "beam": return ["glare", int(st * 10.0), true]
		"ow_rise": return ["rise", int(st / preload("res://owl_fight.gd").RISE * 8.0), false]
		"ow_aim": return ["fly", int(t * 14.0), true]
		"ow_dive": return ["dive", int(st * 16.0), true]
		"ow_land": return ["rise", 7 - int(st * 16.0), false] if st < 0.25 else ["idle", int(t * 8.0), true]
		"ow_gust":
			var w: float = preload("res://owl_fight.gd").GUST
			return ["gust", int(st / w * 4.0) if st < w else 4 + int((st - w) * 16.0), false]
		"ow_sky": return ["fly", int(t * 8.0), true]
		"ow_hunt": return ["fly", int(t * 16.0), true]
		"ow_swoop": return ["dive", int(st * 16.0), true]
		"ow_burn": return ["call", 4 + int(st * 9.0) % 4, true]
		"ow_fall": return ["crash", int(st / preload("res://owl_fight.gd").FALL * 3.0) if st < 0.45 else 3 + int((st - 0.45) * 8.0), false]
		"stars": return ["call", int(st * 11.0) if st < 0.6 else 6 + int(st * 7.0) % 2, false]
		"dizzy": return ["dizzy", int(st * 6.0), true]
		"rest":
			if F.get("howls", false):
				return ["call", int(st * 10.0), false]
	if e.moving:
		return ["fly", int(t * 11.0), true]
	return ["idle", int(t * 4.0), true]


# чудище сидит в атамане: наружу после половины жизни, из дыма опять выходит человеком и лопается
static func _buran(F: Dictionary, e, st: float, t: float) -> Array:
	match F["step"]:
		"kr_a", "kr_b", "kr_back", "kr_ring", "kr_yank":      # замах когтями, потом круговой мах телом
			var w: float = preload("res://buran_fight.gd").wind(F, F["step"])
			return ["wind", int(st * 14.0), true] if st < w else ["spin", int((st - w) * 30.0), true]
		"kr_fake": return ["wind", int(st * 14.0), true]
		"kr_slide": return ["glide", int(st * 26.0), true]
		"slash": return ["wind", int(st * 14.0), true]
		"lunge": return ["dash", int(st * 18.0), true]
		"behind":
			F["blow"] = "spin"
			return ["burst", 3 + int((st - 0.2) / 0.4 * 7.0), false] if st < 0.58 else ["spin", int((st - 0.58) * 24.0), true]
		"dizzy": return ["dizzy", int(st * 7.0), true]
		"rest":
			if F.get("howls", false):
				return ["burst", int(st / BORN * 12.0), false]
			if F.get("blow", "") == "spin" and st < 0.3:
				return ["spin", 2 + int(st * 24.0), true]
	if e.moving:
		return ["glide", int(t * 12.0), true]
	return ["idle", int(t * 9.0), true]


# два лица: F["out"] — вперёд смотрит тёмное. Меняет их на ходу, за треть секунды, а в смене повадки не спеша
static func _zulmat(F: Dictionary, e, st: float, t: float) -> Array:
	if F["over"] != "":
		return ["crack", int(F.get("at_t", 0.0) / 1.7 * 12.0), false]
	var out: bool = F.get("out", false)
	if F.get("mask", false) != out:
		F["mask"] = out
		F["flip"] = t
	if F["step"] == "rest" and F.get("howls", false):
		F["flip"] = -9.0
		return ["turn", int(st / BORN * 12.0), false]
	var d := "d" if out else ""
	var s: float = t - F.get("flip", -9.0)
	if s < 0.33 and F["step"] in ["walk", "rest"]:
		var k := int(s / 0.33 * 5.0)
		return ["turn", 3 + k if out else 8 - k, false]
	match F["step"]:
		"cut":
			F["blow"] = "cut"
			var long: float = 0.5 if F.get("left", 1) == (1 if F["phase"] == 1 else 2) else 0.44
			return [d + "cut", mini(5, int(st / long * 4.0)), false]
		"guard": return [d + "guard", int(t * 5.0), true]
		"aim": return [d + "aim", int(st * 16.0), true]
		"dash": return [d + "dash", int(st * 18.0), true]
		"spikes": return ["dcall", int(st / 1.25 * 5.6), false]
		"dizzy": return [d + "dizzy", int(st * 7.0), true]
		"rest":
			if F.get("blow", "") == "cut" and st < 0.34:
				return [d + "cut", 5 + int(st * 11.0), false]
	if e.moving:
		return [d + "glide", int(t * 10.0), true]
	return [d + "idle", int(t * 6.0), true]


# его тени: та же тьма, только меньше и насквозь видно
static func shade(g, s) -> bool:
	if not on("palace"):
		return false
	var a := "didle"
	var f := int(g.time * 6.0)
	if s.windup > 0.0:
		a = "dcut"
		f = 1 + int((0.6 - s.windup) / 0.6 * 3.0)
	elif s.swing > 0.0:
		a = "dcut"
		f = 5
	elif s.moving:
		a = "dglide"
		f = int(g.time * 10.0)
	return Mob.draw(g.world, "zulmat", a, f, s.pos + Vector2(0, 3), Vector2.from_angle(s.face), Color(0.62, 0.44, 0.95, 0.62), a != "dcut", 0.68)


# пока это человек, рисует bosses.gd
static func hidden(F: Dictionary) -> bool:
	if F.get("man", false):      # Зулмат-бек только человек
		return true
	if F["key"] != "slums":
		return false
	if not F.get("out", false):
		return true
	return (F["step"] == "behind" and F["st"] < 0.2) or (F["over"] != "" and F["st"] > 1.0)


static func draw(g, F: Dictionary, e) -> bool:
	if not on(F["key"]) or hidden(F):
		return false
	var kind: String = "captive" if F.get("beast", false) else KIND[F["key"]]
	var c: CanvasItem = g.world
	var p: Array = pose(g, F, e)
	var look := Vector2.from_angle(e.face)
	if F["over"] != "":      # лежит мордой к нам, а не спиной
		look = Vector2(0.7 if look.x >= 0.0 else -0.7, 0.7)
	if kind == "owl":
		look = preload("res://owl_fight.gd").turned(look)
	var side := absf(look.x)
	var up: float = Captive.lift(F) if kind == "captive" else preload("res://hound_fight.gd").lift(F) if kind == "hound" else preload("res://owl_fight.gd").lift(F) if kind == "owl" else 0.0
	var small := 1.0 - up / 420.0
	c.draw_set_transform(e.pos + Vector2(0, -4), 0.0, Vector2(1.0, lerpf(0.62, 0.42, side)))
	c.draw_circle(Vector2.ZERO, lerpf(40.0, 58.0, side) * small, Color(0, 0, 0, 0.3))
	c.draw_circle(Vector2.ZERO, lerpf(30.0, 44.0, side) * small, Color(0, 0, 0, 0.22))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var mod := Color(1.9, 1.5, 1.5) if e.flash > 0.0 else Color.WHITE
	if kind == "owl" and F["dark"] > 0.0 and F["over"] == "":      # в темноте: голубой свет под ней и светлее перо
		c.draw_set_transform(e.pos + Vector2(0, -10), 0.0, Vector2(1.0, 0.62))
		for k in 5:
			c.draw_circle(Vector2.ZERO, 108.0 - k * 17.0, Color(0.62, 0.74, 1.0, 0.055))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if e.flash <= 0.0:
			mod = Color(1.5, 1.55, 1.7)
	if kind == "hound" and F["dark"] > 0.0 and F["over"] == "":      # в темноте: светлое пятно на полу под ним и чуть светлее шерсть
		c.draw_set_transform(e.pos + Vector2(0, -16), 0.0, Vector2(1.0, 0.66))
		for k in 5:
			c.draw_circle(Vector2.ZERO, 104.0 - k * 16.0, Color(1.0, 0.82, 0.56, 0.055))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if e.flash <= 0.0:
			mod = Color(1.55, 1.45, 1.6)
	if kind == "hound" and F["over"] == "":      # свет фонаря на полу
		var hot: float = 1.0 if p[0] == "howl" else 0.45
		var at: Vector2 = e.pos + look * Vector2(44, 26)
		c.draw_set_transform(at, 0.0, Vector2(1.0, 0.6))
		for k in 3:
			c.draw_circle(Vector2.ZERO, (70.0 - k * 20.0) * (0.8 + 0.5 * hot), Color(1.0, 0.72, 0.3, 0.07 * hot + 0.03))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if kind == "zulmat":      # тьма стелется по полу и держит вокруг себя лиловый свет, чтобы его было видно без ламп
		c.draw_set_transform(e.pos + Vector2(0, -6), 0.0, Vector2(1.0, 0.55))
		for q in 5:
			c.draw_circle(Vector2(sin(g.time * 1.3 + q) * 5.0, 0), 112.0 - q * 18.0 + 4.0 * sin(g.time * 3.0 + q), Color(0.44, 0.30, 0.72, 0.06))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if kind == "buran" and p[0] != "fall":      # пыль вокруг смерча, чтобы его было видно в тёмной берлоге
		c.draw_set_transform(e.pos + Vector2(0, -6), 0.0, Vector2(1.0, 0.6))
		for q in 4:
			c.draw_circle(Vector2.ZERO, 118.0 - q * 22.0 + 5.0 * sin(g.time * 5.0 + q), Color(0.95, 0.68, 0.38, 0.075))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var drawn: bool = Mob.draw(c, kind, p[0], p[1], e.pos + Vector2(0, 4 - up), look, mod, p[2], BIG[kind])
	if kind == "hound":
		preload("res://hound_fight.gd").draw_held(g.Bosses, g, e, look, mod)
	return drawn
