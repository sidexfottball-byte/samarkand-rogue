extends RefCounted
# Смешные тихие убийства: ЛКМ сзади начинает шутку, второе нажатие её заканчивает. 4 начала на 5 концов — 20 разных.
# Начала идут по кругу: шапка на глаза, не то плечо, мешок на голову, подножка.
# Концы: ЛКМ — медный таз; рядом второй стражник — лбами; навёл на стог или фонтан — пинок туда; ПКМ — закатать в ковёр; Пробел — осёл.
# Не нажал ничего — обычное тихое убийство по оружию. Сцену ведёт hush.gd, здесь только свои движения и рисунок.
const Mob := preload("res://mob3d.gd")
const NAMES := ["cap", "tap", "bag", "trip"]
const ENDS := ["basin", "rug", "heads", "boot", "mule"]
const PAY := 5                 # за новую шутку
const SOON := 0.5              # раньше этого конец не начнётся, даже если нажал сразу
const FROM := 0.12
const NEAR := 120.0            # второй стражник для «лбами»
const FAR := 240.0             # докуда долетит от пинка
const LIE := 26.0
const HEAD := Vector2(0, -60)  # лицо стоящего
const START := {
	"cap": {"dur": 0.95, "h": [[0.0, "smooth_hush_gag", 0, 9], [0.22, "smooth_hush_gag", 9, 4], [0.4, "breathe", 0, 5]], "gap": [[0.0, 28.0], [0.14, 20.0], [0.4, 34.0], [0.95, 32.0]], "say": "Кто погасил солнце?!"},
	"tap": {"dur": 0.95, "h": [[0.0, "smooth_stab", 0, 12], [0.16, "smooth_stab", 12, 6], [0.24, "smooth_stab", 6, 12], [0.34, "breathe", 0, 4]], "gap": [[0.0, 34.0], [0.95, 32.0]], "say": "Э? Кто там?"},
	"bag": {"dur": 1.1, "h": [[0.0, "smooth_hush_gag", 0, 10], [0.24, "breathe", 0, 6]], "gap": [[0.0, 28.0], [0.14, 20.0], [0.3, 46.0], [1.1, 34.0]], "say": "М-м-м!"},
	"trip": {"dur": 0.95, "h": [[0.0, "smooth_kick", 0, 24], [0.36, "breathe", 0, 5]], "gap": [[0.0, 32.0], [0.95, 32.0]], "say": "Камень, что ли?"},
}
const END := {
	"basin": {"dur": 1.35, "hit": 0.34, "noise": 1.6, "h": [[0.0, "smooth_hush_clout", 0, 8], [0.24, "smooth_hush_clout", 8, 16], [0.36, "smooth_hush_clout", 16, 24], [0.62, "breathe", 0, 6]], "gap": [[0.0, 32.0], [0.3, 28.0], [1.35, 34.0]]},
	"rug": {"dur": 1.15, "hit": 0.3, "noise": 0.4, "h": [[0.0, "smooth_hush_lay", 0, 24], [0.45, "smooth_kick", 4, 24], [0.85, "breathe", 0, 3]], "gap": [[0.0, 32.0], [0.3, 24.0], [1.15, 24.0]]},
	"heads": {"dur": 1.15, "hit": 0.36, "noise": 0.9, "h": [[0.0, "smooth_hush_lock", 0, 8], [0.26, "smooth_hush_lock", 8, 16], [0.6, "breathe", 0, 5]], "gap": [[0.0, 32.0], [0.24, 0.0], [1.15, 0.0]]},
	"boot": {"dur": 1.05, "hit": 0.2, "noise": 0.7, "h": [[0.0, "smooth_kick", 0, 24], [0.42, "breathe", 0, 5]], "gap": [[0.0, 32.0], [0.2, 26.0], [1.05, 26.0]]},
	"mule": {"dur": 1.7, "hit": 0.62, "noise": 1.2, "h": [[0.0, "breathe", 0, 4], [0.5, "smooth_hush_lay", 0, 14], [1.0, "smooth_hush_lay", 14, 0], [1.2, "breathe", 0, 4]], "gap": [[0.0, 32.0], [0.5, 46.0], [1.7, 46.0]]},
}

static var seen := {}          # какие пары уже показал
static var turn := 0


static func data() -> Array:
	return seen.keys()


static func restore(d) -> void:
	seen = {}
	if d is Array:
		for k in d:
			var two := String(k).split("+") if k is String else PackedStringArray()
			if two.size() == 2 and two[0] in NAMES and two[1] in ENDS:
				seen[String(k)] = true


static func next(g) -> String:
	if g.hero.hide != null or g.hero.rope != null:
		return ""
	turn += 1
	return NAMES[(turn - 1) % NAMES.size()]


# ряды движений, сдвинутые на t
static func _late(rows: Array, t: float) -> Array:
	return rows.map(func(r): return [r[0] + t] + r.slice(1))


static func _join(joke: String, end: Dictionary, t: float) -> Dictionary:
	var a: Dictionary = START[joke]
	var act := {"lead": t, "dur": t + float(end["dur"]), "hit": t + float(end["hit"]), "noise": end["noise"]}
	act["h"] = a["h"].filter(func(r): return r[0] < t) + _late(end["h"], t)
	act["v"] = [[0.0, "breathe", 0, 0]] + _late(end.get("v", [[0.0, "breathe", 0, 0]]), t)
	act["gap"] = a["gap"].filter(func(r): return r[0] < t) + _late(end["gap"], t)
	return act


static func begin(joke: String, base: Dictionary) -> Dictionary:
	return _join(joke, base, float(START[joke]["dur"]))


# ---------- выбор конца ----------

static func other(g, S: Dictionary):
	var best = null
	var near := NEAR
	for e in g.enemies:
		if not is_same(e, S["e"]) and g.Hush.plain(g, e) and e.alert < 0.95 and e.state != "chase" and e.pos.distance_to(S["at"]) < near and g.lvl.los(S["at"], e.pos):
			near = e.pos.distance_to(S["at"])
			best = e
	return best


# кто стоял рядом и ничего не подозревал: до конца начала шутки не поймёт, что происходит. Иначе «лбами» не успеть
static func mates(g, e) -> Array:
	return g.enemies.filter(func(b): return not is_same(b, e) and g.Hush.plain(g, b) and b.alert < 0.35 and b.state in ["patrol", "look", "idle"] and b.pos.distance_to(e.pos) < NEAR + 40.0)


static func dull(g, b) -> bool:
	if not g.Hush.on(g):
		return false
	var S: Dictionary = g.Hush.S
	return S.has("mates") and S["end"] == "" and S["t"] < float(S["act"]["lead"]) and S["mates"].any(func(q): return is_same(q, b))


# стог или фонтан, на который навёл
static func soft(g, S: Dictionary, aim: Vector2):
	var best = null
	var near := 130.0
	for p in g.props:
		if p["name"] in ["hay", "fountain"] and p["pos"].distance_to(S["at"]) < FAR:
			var d: float = (p["pos"] + Vector2(0, -20)).distance_to(aim)
			if d < near:
				near = d
				best = p
	return best


static func street(g) -> bool:
	return g.town != null and not g.houses.on and g.mode == "play"


static func choose(g, S: Dictionary) -> String:
	if g.inp["throw"]:
		return "rug"
	if g.inp["roll"] and street(g):
		return "mule"
	if g.inp["left_click"]:
		if soft(g, S, g.inp["aim"]) != null:
			return "boot"
		return "heads" if other(g, S) != null else "basin"
	return ""


static func hint(g) -> String:
	var S: Dictionary = g.Hush.S
	if not S.has("joke") or S["end"] != "" or S["t"] >= S["act"]["lead"]:
		return ""
	var lmb := "ЛКМ  пинок" if soft(g, S, g.inp["aim"]) != null else ("ЛКМ  лбами" if other(g, S) != null else "ЛКМ  таз")
	return lmb + "     ПКМ  ковёр" + ("     Пробел  осёл" if street(g) else "")


static func tick(g, S: Dictionary) -> void:
	var t: float = S["t"]
	if not S["said"].has("start") and t > 0.2:
		S["said"]["start"] = true
		g._float(START[S["joke"]]["say"], S["at"] + Vector2(-46, -112), Color("fff0d0"))
		g._sfx({"cap": "joke_turban", "tap": "joke_tap", "bag": "joke_sack", "trip": "joke_trip"}[S["joke"]], S["at"], -3.0)
	if t > 0.5 and S["joke"] == "tap" and _once(S, "more"):
		g._sfx("joke_huh", S["at"], -3.0)
	if t > 0.5 and S["joke"] == "bag" and _once(S, "more"):
		g._sfx("joke_muffle", S["at"], -3.0)
	if S["end"] == "" and t < float(S["act"]["lead"]):
		if not S.has("want") and t > FROM:
			var w := choose(g, S)
			if w != "":
				S["want"] = w
				if w == "boot":
					S["to"] = soft(g, S, g.inp["aim"])
				elif w == "heads":
					S["two"] = other(g, S)
		if S.has("want") and t >= SOON:
			_turn(g, S)
	if S["end"] == "":
		return
	var u: float = t - float(S["act"]["lead"])
	if S["end"] == "mule" and u > 0.1 and _once(S, "bray"):
		g._sfx("joke_bray", S["at"], -3.0)
	if S["end"] == "rug" and u > 0.12 and _once(S, "in"):
		g._sfx("joke_carpet_in", S["at"], -3.0)
	if S["end"] == "rug" and u > 0.46 and _once(S, "roll"):
		g._sfx("joke_carpet_roll", S["at"], -3.0)
	if S["end"] == "boot" and u > 0.78 and _once(S, "land"):
		if S["to"]["name"] == "fountain":
			g._sfx("splash", S["to"]["pos"], -3.0)
		else:
			g._sfx("joke_hay", S["to"]["pos"], -3.0)


static func _once(S: Dictionary, key: String) -> bool:
	if S["said"].has(key):
		return false
	S["said"][key] = true
	return true


static func _turn(g, S: Dictionary) -> void:
	S["end"] = S["want"]
	S["act"] = _join(S["joke"], END[S["end"]], S["t"])
	g.zoom_hit = float(END[S["end"]]["dur"])
	if S["end"] == "heads":
		var b = S["two"]
		if b == null or b.dead:
			S["end"] = "basin"
			S["act"] = _join(S["joke"], END["basin"], S["t"])
			return
		S["two_at"] = b.pos
		var n: int = g.props.size()
		g.stat["backstab"] += 1
		g._kill_enemy(b, true)
		while g.props.size() > n:
			S["late"].append(g.props.pop_back())
		b.job["draw"] = func(_g, _e): pass
	elif S["end"] == "mule":
		var side: float = S["side"]
		S["fly"] = S["at"]
		for far: float in [112.0, 84.0, 60.0]:
			if g.Hush._free(g, S["at"] - Vector2(side * far, 0)) and g.lvl.los(S["at"], S["at"] - Vector2(side * far, 0)):
				S["fly"] = S["at"] - Vector2(side * far, 0)
				break


# удар конца: звук и искры. Зовёт hush.gd из mind
static func strike(g, S: Dictionary) -> void:
	var at: Vector2 = S["at"]
	match S["end"]:
		"basin":
			g._sfx("joke_basin", at, -2.0)
			g._float("БОМ!", at + Vector2(-18, -118), Color("ffd070"))
			g._fx_burst(at + Vector2(0, -72), 9, Color("ffe08a"), 130.0, 0.3)
			g._impact(0.06)
		"rug":
			g._sfx("joke_carpet_out", at, -2.0)
		"heads":
			g._sfx("joke_heads", at, -2.0)
			g._float("ТУК!", at + Vector2(-16, -118), Color("ffd070"))
			g._fx_burst(at + Vector2(0, -62), 8, Color("fff2c8"), 120.0, 0.28)
			g._impact(0.05)
		"boot":
			g._sfx("joke_fly", at, -2.0)
			g._impact(0.04)
		"mule":
			g._sfx("joke_hoof", at, -2.0)
			g._fx_burst(at + Vector2(0, -40), 9, Color("fff2c8"), 140.0, 0.3)
			g._impact(0.07)


# ---------- конец сцены ----------

static func done(g, S: Dictionary, whole: bool) -> void:
	var e = S["e"]
	var side: float = S["side"]
	var at: Vector2 = S["at"]
	if S["end"] == "heads":
		var b = S["two"]
		b.job.erase("draw")
		b.dead_t = 9.0
		b.face = g.Hush._face(side)
		b.pos = at + Vector2(side * (13.0 + LIE), 8)
		e.pos = at + Vector2(-side * (13.0 + LIE), 8)
		e.face = g.Hush._face(-side)
		if not whole:
			b.pos = S["two_at"]
			e.pos = at
	if not whole:
		return
	match S["end"]:
		"basin":
			e.pos = at + Vector2(side * LIE, 0)
		"mule":
			e.pos = S["fly"]
			e.face = g.Hush._face(-side)
		"rug":
			e.pos = _rug_to(g, S)
			e.body_hidden = true
			var spot: Vector2 = e.pos
			e.job["draw"] = func(gm, _e): _rug(gm, spot, 0.0)
		"boot":
			e.pos = S["to"]["pos"] + Vector2(0, 4)
			e.body_hidden = true
			e.job["draw"] = func(_g, _e): pass
	if e.body_hidden:
		g._float("Тело спрятано", e.pos + Vector2(-60, -84), Color("cfe8ff"))
	var key: String = S["joke"] + "+" + S["end"]
	if not seen.has(key):
		seen[key] = true
		g.hero.coins += PAY
		g._float("Новая шутка %d из 20" % seen.size(), g.hero.pos + Vector2(-70, -136), Color("ffe08a"))


# ---------- рисунок ----------

static func _stars(g, at: Vector2, t: float) -> void:
	for k in 4:
		var a := t * 7.0 + k * TAU / 4.0
		var p := (at + Vector2(cos(a) * 20.0, sin(a) * 6.0)).round()
		g.world.draw_rect(Rect2(p - Vector2(3, 1.5), Vector2(6, 3)), Color("ffe27a"))
		g.world.draw_rect(Rect2(p - Vector2(1.5, 3), Vector2(3, 6)), Color("fff6c8"))


static func _rug_to(g, S: Dictionary) -> Vector2:
	for by: Vector2 in [Vector2(34, 46), Vector2(40, 26), Vector2(46, 0)]:
		var p: Vector2 = S["at"] + by * Vector2(S["side"], 1)
		if g.Hush._free(g, p):
			return p
	return S["at"]


# катится к нам: ковёр виден во всю длину, сапоги сбоку
static func _rug(g, at: Vector2, turned: float) -> void:
	g.Pix.shadow(g.world, at + Vector2(0, -2), 34.0, 0.4)
	if not Mob.draw(g.world, "rug", "lie" if turned == 0.0 else "roll", int(turned * 6.0), at + Vector2(0, 6), Vector2.DOWN):
		g.Pix.spr(g.world, "kovyor_roll", at + Vector2(0, 6))


static func _arc(a: Vector2, b: Vector2, k: float, high: float) -> Vector2:
	return a.lerp(b, k) - Vector2(0, 4.0 * k * (1.0 - k) * high)


# чем закрыта голова после начала: хвост к имени картинки (art/people/guard_sack)
static func tail(S: Dictionary) -> String:
	return {"cap": "_blind", "bag": "_sack"}.get(S.get("joke", ""), "") if S["t"] > 0.2 else ""


# с головой в мешке или под тазом сняты не все люди и не все движения
static func dressed(g, style: String, end: String, anim: String) -> String:
	var H = g.Pix.Hero3D
	var who := style + end
	return who if end != "" and H.on and H.Crowd.HAND.has(who) and H.Crowd.HAND[who].has(anim.trim_prefix("smooth_")) else style


static func _man(g, e, anim: String, f: int, at: Vector2, face: float, shade := true, end := "") -> void:
	var down := anim == "die"
	if shade and not down:
		g.Pix.shadow(g.world, at + Vector2(0, -3), 22.0, 0.5)
	g._spr_rig(dressed(g, g.Hush._style(e), end, anim), face, anim, f, at + Vector2(0, 8 if down else 0))


# жертва. true: нарисовано здесь
static func draw(g, S: Dictionary, e) -> bool:
	var t: float = S["t"]
	var side: float = S["side"]
	var at: Vector2 = S["at"]
	var face: float = g.Hush._face(side)
	var lead: float = S["act"]["lead"]
	if t < lead:
		_start(g, S, e, t, at, side, face)
		return true
	if S["end"] == "":
		return false
	var u := t - lead
	match S["end"]:
		"basin":
			if u < 0.34:
				_wait(g, S, e, t, at, face)
			elif u < 1.05:
				var way := Vector2(roundf(sin(u * 11.0) * 5.0), 0)
				_man(g, e, "teeter", int(u * 12.0), at + way, face, true, "_basin")
				_stars(g, at + way + HEAD + Vector2(0, -28), u)
			else:
				var n := 1 if u < 1.15 else 2
				_man(g, e, "die", n, at + Vector2(side * LIE * (0.5 if n == 1 else 1.0), 0), face)
				var k := (u - 1.05) / 0.3      # таз отлетает в сторону
				Mob.draw(g.world, "taz", "hold", int(k * 9.0), _arc(at + Vector2(0, -60), at + Vector2(-side * 34.0, 10), k, 14.0), Vector2(side, 0))
		"rug":
			if u < 0.3:
				_wait(g, S, e, t, at, face)
			else:
				var k := smoothstep(0.42, 1.0, u)
				_rug(g, at.lerp(_rug_to(g, S), k), k * 2.0)
		"heads":
			var b = S["two"]
			var k := smoothstep(0.0, 0.24, u)
			var gap := lerpf(34.0, 13.0, smoothstep(0.24, 0.36, u)) + 8.0 * sin(clampf((u - 0.36) / 0.3, 0.0, 1.0) * PI)
			var pa := at - Vector2(side * gap * k, 0)
			var pb: Vector2 = S["two_at"].lerp(at + Vector2(side * gap, 0), k)
			var fa: float = face
			var fb: float = g.Hush._face(-side)
			if u < 0.72:
				var q := "hush_held" if u < 0.36 else "teeter"
				_man(g, e, q, int(u * 14.0) % 7, pa, fa, true, tail(S))
				_man(g, b, q, int(u * 14.0 + 2.0) % 7, pb, fb)
				if u > 0.36:
					_stars(g, at + HEAD + Vector2(0, -26), u)
			else:
				var n := 1 if u < 0.84 else 2
				var s := LIE * (0.5 if n == 1 else 1.0)
				_man(g, e, "die", n, pa + Vector2(-side * s, 8), fb)
				_man(g, b, "die", n, pb + Vector2(side * s, 8), fa)
		"boot":
			if u < 0.2:
				_wait(g, S, e, t, at, face)
			elif u < 0.8:
				var k := (u - 0.2) / 0.6
				var to: Vector2 = S["to"]["pos"] + Vector2(0, -12)
				var p := _arc(at, to, k, 78.0)
				g.Pix.shadow(g.world, at.lerp(to, k), 18.0, 0.35)
				_man(g, e, "smooth_hush_limp" if k > 0.5 else "hurt", 12 if k > 0.5 else 0, p, g.Hush._face(signf(to.x - at.x)), false, tail(S))
		"mule":
			_donkey(g, S, u, at, side)
			if u < 0.62:
				_wait(g, S, e, t, at, face)
			elif u < 1.12:
				var k := (u - 0.62) / 0.5
				g.Pix.shadow(g.world, at.lerp(S["fly"], k), 18.0, 0.35)
				_man(g, e, "hurt" if k < 0.5 else "smooth_hush_limp", 1 if k < 0.5 else 14, _arc(at, S["fly"], k, 92.0), face, false, tail(S))
			else:
				_man(g, e, "die", 1 if u < 1.2 else 2, S["fly"], g.Hush._face(-side))
	return true


# стоит и ждёт конца шутки: у каждого начала по-своему
static func _wait(g, S: Dictionary, e, t: float, at: Vector2, face: float) -> void:
	var q: Array = {"cap": ["teeter", int(t * 12.0)], "bag": ["teeter", int(t * 12.0)], "tap": ["search", int(t * 5.0) % 2], "trip": ["smooth_hush_limp", 17]}[S["joke"]]
	_man(g, e, q[0], q[1], at, face, true, tail(S))


static func _start(g, S: Dictionary, e, t: float, at: Vector2, side: float, face: float) -> void:
	match S["joke"]:
		"cap":
			if t < 0.2:
				_man(g, e, "breathe", 0, at, face)
				return
			var p := at + Vector2(roundf(sin(t * 9.0) * 7.0), 0)
			_man(g, e, "teeter", int(t * 12.0), p, face, true, "_blind")
		"tap":
			if t < 0.3:
				_man(g, e, "breathe", 0, at, face)
			else:
				_man(g, e, "search", int(t * 5.0) % 2, at, PI / 2.0 if t < 0.5 or t > 0.78 else face)      # глядит куда угодно, кроме спины
		"bag":
			if t < 0.2:
				_man(g, e, "breathe", 0, at, face)
				return
			var k := clampf((t - 0.2) / 0.85, 0.0, 1.0)
			var a := k * TAU * 1.5
			var r := sin(k * PI)
			var p := at + Vector2(side * (14.0 + 12.0 * -cos(a)) * r, sin(a) * 11.0 * r)
			_man(g, e, "dash", int(t * 20.0), p, side_face(sin(a) >= 0.0, side), true, "_sack")
		"trip":
			if t < 0.18:
				_man(g, e, "breathe", 0, at, face)
			else:
				_man(g, e, "smooth_hush_limp", int(lerpf(6.0, 18.0, smoothstep(0.18, 0.36, t))) + int(sin(t * 14.0) * 1.5), at, face)


static func side_face(ahead: bool, side: float) -> float:
	return 0.7 if (side > 0.0) == ahead else PI - 0.7


static func _donkey(g, S: Dictionary, u: float, at: Vector2, side: float) -> void:
	var home := at + Vector2(side * 58.0, 6)
	var x := home + Vector2(side * 300.0 * (1.0 - smoothstep(0.0, 0.42, u)), 0) if u < 0.5 else home + Vector2(side * 340.0 * smoothstep(1.0, 1.7, u), 0)
	var away := Vector2(side, 0.25)
	g.Pix.shadow(g.world, x + Vector2(0, -2), 34.0, 0.45)
	if u < 0.36:
		Mob.draw(g.world, "donkey", "walk", int(u * 26.0), x, -away)
	elif u < 0.98:
		if not Mob.draw(g.world, "donkey", "kick", int((u - 0.44) / 0.06), x, away, Color.WHITE, false):
			Mob.draw(g.world, "donkey", "idle", 0, x, away)
	else:
		Mob.draw(g.world, "donkey", "walk", int(u * 26.0), x, away)


# таз в руках вора. true: своё нарисовано, обычное оружие не рисовать
static func over(g, S: Dictionary, style: String, q: Array, at: Vector2) -> bool:
	if S["t"] < float(S["act"]["lead"]):
		return true
	if S["end"] == "basin" and S["t"] - float(S["act"]["lead"]) < 0.34:
		var a: float = lerpf(-1.9, 0.2, smoothstep(0.2, 0.34, S["t"] - float(S["act"]["lead"])))
		Mob.draw(g.world, "taz", "hold", 1 if a < -0.6 else 2, g._hand(style, q[0], q[1], g.hero.face, at) + Vector2(cos(a) * S["side"] * 10.0, sin(a) * 6.0 + 12.0), Vector2(S["side"], 0))
	return S["end"] != ""
