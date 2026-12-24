extends RefCounted
# Серии обычных ударов: у каждого оружия два-три разных движения подряд, у каждого свой замах, шаг, путь клинка и дуга.
# Урон, радиус, темп и особые повадки живут в WEAPONS и feats.gd, отсюда на них ничего не влияет.
# Тело: tools/blender/moves.py (BLOWS). Где левая ладонь: art/hero/palms.gd. Удар приходится на половину движения.
const Pix := preload("res://pix.gd")
const Feats := preload("res://feats.gd")
const Hero3D := preload("res://hero3d.gd")
const SKIN := Color("e6a16c")
const WAIT := 0.75                     # столько серия помнит прошлый удар после того, как рука снова свободна

# Серия оружия. m — движение; how — какая дуга: chop сверху, rise снизу, wide вбок, low по ногам, stab прямо, round кругом, cross две навстречу, rip две наружу
const LIST := {
	"whip": [{"m": "toss", "how": "stab"}, {"m": "low", "how": "low"}, {"m": "twirl", "how": "lash", "pre": 58.0}],
	"flail": [{"m": "chop", "how": "chop"}, {"m": "rise", "how": "rise"}, {"m": "wheel", "how": "round"}],
	"twin": [{"m": "twin_r", "how": "wide"}, {"m": "twin_l", "how": "back"}, {"m": "twin_x", "how": "cross"}],
	"kard": [{"m": "stab", "how": "stab"}, {"m": "rise", "how": "rise"}, {"m": "chop", "how": "chop", "path": "ice"}],
	"kisten": [{"m": "slash", "how": "wide"}, {"m": "chop", "how": "chop"}, {"m": "twirl", "how": "wide", "pre": 62.0}],
	"staff": [{"m": "smash", "how": "chop"}, {"m": "butt", "how": "rise"}, {"m": "low", "how": "low"}],
	"chekan": [{"m": "chop", "how": "chop"}, {"m": "slash", "how": "wide"}, {"m": "tear", "how": "stab"}],
	"claws": [{"m": "rake", "how": "chop"}, {"m": "rake_up", "how": "rise"}, {"m": "rip", "how": "rip"}],
}
# Куда смотрит оружие: [время, вбок, вверх] в градусах. Вбок плюс — к правой руке, вверх больше 90 — за спину.
# slim — сбоку важнее, что рука идёт сверху или снизу, а не вбок.
# r правая рука, l левая. lead — какая рука бьёт. both — обе ладони на древке, угол берём по ним
const PATH := {
	"toss": {"r": [[.26, 12, 135], [.42, 6, 70], [.52, 0, 2], [.72, -8, -28]]},
	"slash": {"r": [[.20, -125, 24], [.36, -80, 14], [.50, 0, 2], [.62, 62, -6], [.78, 104, -14]], "fair": true},
	"return_cut": {"r": [[.20, 125, 10], [.36, 80, 8], [.50, 0, 2], [.62, -62, 4], [.78, -104, 12]], "fair": true},
	"stab": {"r": [[.26, 16, 4], [.42, 4, 0], [.70, 0, 0]], "out": 9.0},
	"chop": {"r": [[.27, 14, 122], [.40, 8, 86], [.50, 0, 6], [.60, -4, -34], [.72, -6, -44]]},
	"ice": {"r": [[.27, 4, 14], [.40, 2, -12], [.50, 0, -44], [.62, 0, -66], [.74, -4, -84]]},      # обратный хват: кулак сверху, клинок вниз
	"rise": {"r": [[.27, 12, -128], [.40, 6, -66], [.50, 0, 0], [.60, -4, 62], [.72, -8, 98]]},
	"twin_r": {"r": [[.22, 70, 62], [.38, 50, 30], [.50, 0, 0], [.62, -70, -18], [.74, -112, -26]], "l": [[.22, -18, 40], [.74, -34, 26]], "slim": true},
	"twin_l": {"l": [[.22, -72, -48], [.38, -46, -30], [.50, 0, 4], [.62, 58, 30], [.74, 96, 48]], "r": [[.22, 20, 30], [.74, 62, -24]], "lead": "l", "slim": true},
	"twin_x": {"r": [[.26, 104, 48], [.40, 60, 22], [.50, 4, 0], [.62, -66, -16], [.74, -104, -28]], "l": [[.26, -104, 48], [.40, -60, 22], [.50, -4, 0], [.62, 66, -16], [.74, 104, -28]], "slim": true},
	"rake": {"r": [[.24, 26, 112], [.38, 16, 72], [.50, 0, 0], [.62, -22, -50], [.72, -40, -78]], "l": [[.24, -20, 24], [.72, -40, 0]]},
	"rake_up": {"l": [[.24, -24, -118], [.38, -14, -64], [.50, 0, 2], [.62, 18, 56], [.72, 34, 92]], "r": [[.24, 14, 20], [.72, 50, -30]], "lead": "l"},
	"rip": {"r": [[.27, 6, 104], [.46, -16, -12], [.54, 18, -4], [.66, 86, 4], [.74, 108, 8]], "l": [[.27, -6, 104], [.46, 16, -12], [.54, -18, -4], [.66, -86, 4], [.74, -108, 8]]},
	"low": {"r": [[.27, 118, 2], [.40, 74, -10], [.50, 0, -14], [.62, -72, -12], [.76, -122, -4]]},
	"twirl": {"r": [[.05, 40, 30], [.12, 150, 14], [.40, 700, 12], [.51, 722, 2], [.62, 660, -8], [.76, 608, -16]], "even": true},
	"wheel": {"r": [[.12, -30, 6], [.24, 70, 4], [.35, 170, 2], [.44, 290, 0], [.50, 362, 0], [.60, 424, -4], [.76, 398, -20]], "even": true},
	"smash": {"r": [[.27, 6, 128], [.40, 4, 84], [.50, 0, 4], [.60, 0, -30], [.72, 0, -40]], "both": true},
	"butt": {"r": [[.25, 0, 30], [.50, 170, 40], [.70, 175, 28]], "both": true},
	"tear": {"r": [[.24, 18, 116], [.38, 8, 70], [.46, 0, -4], [.56, 4, -16], [.74, 26, 12]]},
	"poke": {"r": [[.26, 8, 4], [.44, 0, 0], [.70, 0, 0]], "both": true},
}
# кнут длинный: ремень метёт уже руки и дольше держит цель
const LASH := {"low": [[.27, 84, 0], [.40, 48, 0], [.52, 0, 0], [.68, -40, 0], [.82, -70, 0]], "twirl": [[.05, 40, 0], [.12, 150, 0], [.38, 640, 0], [.50, 718, 0], [.68, 712, 0], [.82, 680, 0]]}
const PAIR := ["twin", "claws"]


# ---------- серия ----------

# новый удар: следующий в серии, если рука не остыла
static func next(g) -> void:
	var h = g.hero
	var w: String = Feats.id(g)
	if not LIST.has(w):
		stop(h)
		return
	var row: Array = LIST[w]
	h.move_i = (h.move_i + 1) % row.size() if h.move_w == w and h.move_t > 0.0 else 0
	h.move_w = w
	h.move = row[h.move_i]["m"]
	h.move_t = maxf(h.atk_dur, h.atk_cd) + WAIT
	h.reverse_cut = false
	h.spin = false
	var pre: float = row[h.move_i].get("pre", 0.0)
	if pre > 0.0:
		whirl(g, h, w, pre, h.atk_dur)


# супер, пинок и прочее рисуются по-своему; серия начнётся заново
static func stop(h) -> void:
	h.move = ""
	h.move_t = 0.0


static func tick(h, dt: float) -> void:
	h.move_t = maxf(0.0, h.move_t - dt)


# сейчас идёт удар из серии
static func on(g) -> bool:
	var h = g.hero
	return h.move != "" and h.atk_t > 0.0 and not h.throwing and not h.parried and Hero3D.on


# третий удар посоха подсекает ноги
static func last(h) -> bool:
	return LIST.has(h.move_w) and h.move_i == LIST[h.move_w].size() - 1


# по сети: номер удара плюс один, ноль — обычный мах
static func code(h) -> int:
	return h.move_i + 1 if h.move != "" else 0


static func decode(g, h, w: String, n: int) -> void:
	h.move = ""
	if n > 0 and LIST.has(w) and n <= LIST[w].size():
		h.move_i = n - 1
		h.move_w = w
		h.move = LIST[w][n - 1]["m"]


# ---------- путь ----------

static func row_of(h) -> Array:
	return Pix.Thief.facing(Vector2.from_angle(h.face))


static func path(h) -> Dictionary:
	return PATH[LIST[h.move_w][h.move_i].get("path", h.move)]


# в какую сторону на экране идёт «к правой руке»: лицом к нам поза зеркальная
static func side(h, move: String) -> float:
	var df := row_of(h)
	return (-1.0 if df[1] else 1.0) * (-1.0 if df[0] in ["down", "se"] and not PATH[move].get("fair", false) else 1.0)


static func at(keys: Array, t: float, even := false) -> Vector2:
	if t <= keys[0][0]:
		return Vector2(keys[0][1], keys[0][2])
	for i in range(1, keys.size()):
		var a: Array = keys[i - 1]
		var b: Array = keys[i]
		if t <= b[0]:
			var k: float = (t - a[0]) / (b[0] - a[0])
			if i == 1 and not even:
				k = k * k * (2.0 - k)          # разгоняется
			return Vector2(lerpf(a[1], b[1], k), lerpf(a[2], b[2], k))
	return Vector2(keys[-1][1], keys[-1][2])


# направление в мире → угол на экране. Когда вор смотрит на нас или от нас, «вверх» чуть отклонено наружу: иначе замаха не видно
static func angle(h, q: Vector2, s: float) -> float:
	var a: float = h.face + deg_to_rad(q.x) * s
	var up := deg_to_rad(q.y)
	var df := row_of(h)
	var lean := 0.42 * absf(sin(h.face)) * (-1.0 if df[1] else 1.0)
	var v := Vector2(cos(a), sin(a) * 0.9) * cos(up) + Vector2(lean, -0.95) * sin(up)
	return v.angle()


# угол оружия в этот миг: из покоя в замах, по пути удара и обратно
static func turn(g, hand: String, t: float, rest: float) -> float:
	var h = g.hero
	var q := path(h)
	var keys: Array = q.get(hand, q["r"])
	var to := at(keys, t, q.get("even", false))
	if q.get("slim", false) and row_of(h)[0] in ["right", "ne"]:
		to.x *= 0.3
	var a := angle(h, to, side(h, h.move))
	return lerp_angle(rest, a, smoothstep(0.0, minf(0.16, float(keys[0][0]) * 0.8), t) * (1.0 - smoothstep(0.80, 1.0, t)))


# левая ладонь на экране и что ближе к нам: [где, левая спереди, правая спереди]
static func left(g) -> Array:
	var h = g.hero
	var look: Array = g.hero_look
	var df := Pix.Thief.facing(Vector2.from_angle(look[3]))
	var q := Hero3D.palm(df[0], look[1], look[2])
	if q.is_empty():
		return []
	var off := (Vector2(q[0], q[1]) + Vector2(0.5, 0.5)) * 1.5 - Vector2(46.5, 90.0)
	if df[1]:
		off.x = -off.x
	return [h.pos + off, q[2] & 1 == 1, q[2] & 2 == 2]


# ---------- рисунок ----------

# зовут дважды: до тела и после. front — слой перед телом
static func draw(g, front: bool) -> void:
	var h = g.hero
	if not on(g) or h.kick_t > 0.0:
		return
	var c: CanvasItem = g.world
	var w: String = h.move_w
	var spr := String(g._weapon_def()["spr"])
	var t := clampf(1.0 - h.atk_t / h.atk_dur, 0.0, 1.0)
	var hand: Vector2 = g._hand(g.hero_look[0], g.hero_look[1], g.hero_look[2], g.hero_look[3], h.pos)
	var two := left(g)
	var rest: float = g._side_ang(h.face, Feats.Art.REST.get(w, 0.5)) if not w in PAIR else Feats.Art.pair(g, false)
	var way := path(h)
	var near: bool = two[2] if not two.is_empty() else true
	if w in PAIR and not two.is_empty() and h.torch != 2 and two[1] == front:
		Pix.held(c, spr, two[0], turn(g, "l", t, Feats.Art.pair(g, true)))
		if way.get("lead", "") == "l":
			Feats.Art.tip = Pix.tip
	if near != front:
		return
	var a := turn(g, "r", t, rest)
	if way.get("both", false) and not two.is_empty():
		# обе ладони на древке: угол древка тот, что между ними
		var gap: Vector2 = two[0] - hand
		var k := clampf(gap.length() / 9.0, 0.0, 1.0) * smoothstep(0.02, 0.2, t) * (1.0 - smoothstep(0.80, 1.0, t))
		k *= 0.25 + 0.75 * absf(cos(h.face))          # лицом и спиной древко уходит вглубь экрана: верим пути, а не ладоням
		a = lerp_angle(a, gap.angle(), k)
	match w:
		"whip": _whip(g, c, hand, t, a)
		"flail", "kisten": _chain(g, c, w, hand, t, a, rest)
		"staff":
			# древко скользит в ладонях: к удару бьющий конец выходит вперёд
			var far := smoothstep(0.30, 0.50, t) * (1.0 - smoothstep(0.70, 0.95, t))
			var hold := lerpf(13.0, 23.0 if h.move == "butt" else 5.0, far)
			Pix.held(c, "staff", hand, a, SKIN, hold)
			if way.get("both", false) and not two.is_empty() and absf(cos(h.face)) > 0.6:
				Pix.fist(c, two[0], SKIN)
			else:
				Pix.fist(c, hand + Vector2.from_angle(a) * (-11.0 if h.move == "butt" else 13.0), SKIN)
			if h.move == "butt":
				Pix.tip = hand - Vector2.from_angle(a) * 40.0
		_:
			var out := float(way.get("out", 0.0)) * sin(t * PI)
			Pix.held(c, spr, hand + Vector2.from_angle(h.face) * out, a, SKIN)
	if way.get("lead", "") != "l":
		Feats.Art.tip = Pix.tip


# цепь и груз: на замахе отстают от руки, на ударе вытягиваются, потом повисают
static func _chain(g, c: CanvasItem, w: String, hand: Vector2, t: float, a: float, rest: float) -> void:
	var h = g.hero
	Pix.held(c, w, hand, a)
	var long: float = Feats.Art.LONG[w]
	var end_ := hand + Vector2.from_angle(a) * (27.0 if w == "flail" else 13.0)
	var lag := 0.10 * (1.0 - smoothstep(0.42, 0.60, t))
	var b := turn(g, "r", maxf(0.0, t - lag), rest)
	var loose := 1.0 - smoothstep(0.04, 0.20, t) + smoothstep(0.74, 0.98, t)
	b = lerp_angle(b, PI / 2.0, clampf(loose, 0.0, 1.0))
	var pull := smoothstep(0.10, 0.48, t) - smoothstep(0.66, 0.98, t)
	var end := end_ + Vector2.from_angle(b) * long * lerpf(0.62 if w == "kisten" else 0.9, 1.25 if w == "kisten" else 1.1, pull)
	Feats.Art.chain(c, end_, end, 0.0)
	Feats.Art._head(c, w, end, b)
	Pix.tip = end


# кнут: рукоять ведёт, ремень бежит за ней волной
static func _whip(g, c: CanvasItem, hand: Vector2, t: float, a: float) -> void:
	var h = g.hero
	Pix.held(c, "whip", hand, a)
	if not Feats.Art.lash.is_empty():
		Feats.Art._lasso(c, h, hand)
		return
	var far := float(g._weapon_def()["range"])
	if h.move == "toss":
		var crack := smoothstep(0.24, 0.50, t) * (1.0 - smoothstep(0.60, 0.98, t))
		Feats.Art._whip(c, h, hand, h.pos + Vector2(0, -28) + Vector2.from_angle(h.face) * far, crack, t)
		return
	var keys: Array = LASH[h.move]
	var s := side(h, h.move)
	var low: bool = h.move == "low"
	# вытягивается к удару и стягивается обратно; над головой ходит кольцом вчетверо короче
	var out := smoothstep(0.30, 0.50, t) * (1.0 - smoothstep(0.66, 0.98, t))
	var reach := lerpf(58.0 if low else 66.0, far, out)
	var ground: Vector2 = h.pos + Vector2(0, -8 if low else -28)
	var pts: PackedVector2Array = Feats.Art.curve(func(u: float) -> Vector2:
		var q := at(keys, clampf(t + 0.05 - u * lerpf(0.20, 0.09, out), 0.0, 1.0), true)
		var yaw: float = h.face + deg_to_rad(q.x) * s
		var flat := Vector2(cos(yaw), sin(yaw) * lerpf(0.5, 1.0, out)) * reach * u
		var p := hand.lerp(ground, u * out) + flat
		if not low:
			p.y -= 26.0 * u * (1.0 - out)
		return p + Vector2(0, sin(u * 11.0 - t * 22.0) * 5.0 * u * (1.0 - out * 0.7)), maxf(90.0, reach))
	Feats.Art.rope(c, pts, 4.5, 1.5, Feats.Art.LEATHER)
	Pix.tip = pts[-1]


# ---------- дуги ----------

# оружие раскручивают над головой: два лёгких кольца до самого удара
static func whirl(g, h, w: String, r: float, dur: float) -> void:
	var s := side(h, "twirl")
	for i in 2:
		g.fx.smear.swing(g, h, w, r, h.face + i * PI, TAU * 0.8, s, dur * 0.34, 62.0, dur * (0.08 + 0.17 * i))


# дуга удара вора или друга. true — нарисовано здесь
static func smear(g, sm, id: String, reach: float, arc: float) -> bool:
	var h = g.hero
	if h.move == "" or not LIST.has(id) or h.move_w != id:
		return false
	var a: float = h.face
	var s := side(h, h.move)
	var q: Dictionary = LIST[id][h.move_i]
	var df := row_of(h)
	var lean := 1.0 if df[1] else -1.0
	# у кого раствор узкий, дугу вбок всё равно рисуем широкой: рука прошла весь путь
	var wide := maxf(arc, 1.9)
	var aside: bool = df[0] in ["right", "ne"]
	var way := -1.0 if df[1] else 1.0
	match q["how"]:
		"stab": sm.stab(g, h, id, reach, a, 0.20)
		"lash":
			sm.swing(g, h, id, reach, a, 1.7, -s, 0.20, 34.0)
			sm.swing(g, h, id, reach * 0.62, a, 1.3, -s, 0.16, 34.0, 0.02)
		"chop": sm.chop(g, h, id, reach, a, arc, 0.24, 28.0, lean)
		"rise": sm.rise(g, h, id, reach, a, arc, 0.24, 28.0, lean)
		"wide": sm.swing(g, h, id, reach, a, wide, s if h.move == "slash" else (way if aside and h.move == "twin_r" else -s), 0.20)
		"back": sm.swing(g, h, id, reach, a, wide, -way if aside else s, 0.20)
		"low": sm.swing(g, h, id, reach, a, maxf(arc, 2.2), -s, 0.22, 9.0)
		"round": sm.swing(g, h, id, reach, a, TAU * 0.92, s, 0.27, 24.0)
		"cross":
			sm.swing(g, h, id, reach, a, wide, 1.0, 0.20, 32.0)
			sm.swing(g, h, id, reach * 0.94, a, wide, -1.0, 0.20, 24.0, 0.03)
		"rip":
			for k in [-1.0, 1.0]:
				sm.swing(g, h, id, reach, a + 0.62 * k, 1.5, k, 0.20, 28.0)
	return true


# короткий шаг за ударом: ноги уже шагнули, тело доезжает
static func step(g) -> void:
	var h = g.hero
	if g.live and h.move != "" and h.kb.length() < 40.0 and h.ride == null:
		h.kb = Vector2.from_angle(h.face) * {"low": 60.0, "tear": -90.0, "wheel": 120.0, "twin_x": 170.0, "rip": 170.0}.get(h.move, 100.0)
