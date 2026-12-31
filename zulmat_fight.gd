extends RefCounted
# Бой с Зулмат-беком, когда он просто человек (по сюжету): правитель-фехтовальщик с шамширом в своём тронном зале.
#   Связка: взмах, обратный взмах с шагом, выпад. Издали выпад или прыжок с ударом сверху: за ним по полу идёт волна.
#   «Шах и мат»: вскинул клинок, и пол встаёт шипами в шахматном порядке, сперва белые клетки, потом чёрные.
#   Стойка: ударишь в скрещенный клинок, ответит сразу.
#   Ниже половины гасит светильники и зовёт на поединок: три удара подряд, вокруг клинка сжимается кольцо. Нажал удар в миг,
#   когда оно сомкнулось, отбил. Отбил все три: он открылся. Нажал раньше времени: этот удар уже не отбить. Отбежал: догонит выпадом.
# Всё видно заранее. Вдвоём: шаг и время те же; поединок с одним вором, F["left"]: биты 0–2 отбитые удары, бит 3 — это гость.

const HP := 96
const WIND := {"em_cut": [0.54, 0.44], "em_back": [0.40, 0.34], "em_thrust": [0.56, 0.44], "em_leap": [0.76, 0.62]}
const AFTER := 0.18           # держит после удара
const COUNTER := 0.36         # ответ из стойки
const RUSH := 0.30            # сам выпад
const RUSH_SPEED := 900.0
const WAVE := [1.20, 0.98]    # через столько следующая шахматная волна
const WARN := [1.05, 0.85]    # столько клетки горят до шипов
const COLS := 6
const ROWS := 3
const STANCE := 1.0
const GAP := 122.0            # на поединке стоят друг против друга по горизонтали: оба клинка и отбив видны
const BEAT := 0.85            # один удар поединка
const HIT := 0.62             # в эту долю удара клинки встречаются
const EARLY := 0.17           # окно: чуть раньше
const LATE := 0.12            # и чуть позже
const REACH := 160.0
const BROKEN := 2.6
const DUEL_EVERY := 15.0


static func wind(F: Dictionary, step: String) -> float:
	return WIND[step][0 if F["phase"] == 1 else 1]


static func lift(F: Dictionary) -> float:
	if F["step"] != "em_leap":
		return 0.0
	var u := clampf(F["st"] / wind(F, "em_leap"), 0.0, 1.0)
	return sin(u * PI) * 110.0


# ---------- голова ----------

static func think(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var step: String = F["step"]
	match step:
		"walk": _walk(B, g, e, dt, to)
		"em_cut", "em_back": _cut(B, g, e, dt, to)
		"em_thrust":
			var w := wind(F, step)
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > w:
				var wall: bool = B._dash(g, e, F["dir"], RUSH_SPEED, dt)
				if F["st"] > w + RUSH or wall and F["st"] > w + 0.05:      # в стене не вязнет
					B._rest(1.1)
		"em_leap": _fly(B, g, e)
		"em_land":
			if F["st"] > 0.75:
				B._rest(0.9)
		"em_chess": _chess(B, g, e, dt)
		"guard":
			e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 8.0))
			if F.get("parry", false):
				F["parry"] = false
				F["chain"] = []
				F["quick"] = true
				_start(B, g, e, "em_cut", to, COUNTER)
			elif F["st"] > 1.3:
				B._rest(1.0)
		"em_stance":      # расходятся на свои места
			if not F.has("spot"):
				var p := _spot(B, g, e)
				F["spot"] = p[0]
				F["lr"] = p[1]
			var post: Vector2 = (F["spot"] as Vector2) + Vector2(float(F["lr"]) * GAP, 0)
			B._go(g, e, post, 620.0, dt)
			if F["st"] > 0.3:      # упёрся по дороге: дошагивает напрямик, чтобы не стоял поодаль и не прыгал рывком
				e.pos = e.pos.move_toward(post, 620.0 * dt)
			e.face = PI if float(F["lr"]) > 0.0 else 0.0
			if F["st"] > STANCE:
				e.pos = post
				B._to("em_duel")
		"em_duel": _duel(B, g, e, dt, to)
		"em_broken":
			if F["st"] > BROKEN:
				B._to("walk")
		_:
			B._to("walk")


static func _walk(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var two: bool = F["phase"] > 1
	B._go(g, e, g.hero.pos, 175.0 if two else 145.0, dt)
	e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 8.0))
	if F["st"] < (0.25 if two else 0.45):
		return
	var far := to.length()
	var t: float = F["t"]
	var hushed: bool = t < float(F.get("hush", 0.0))      # пока висит его приказ, новой надписи не будет
	if two and not hushed and t >= F.get("duel_at", 0.0) and far < 260.0:
		F["duel_at"] = t + DUEL_EVERY
		_challenge(B, g, e)
		return
	if far > 230.0:
		if F["st"] < 0.9:
			return
		F["far_n"] = int(F.get("far_n", 0)) + 1
		if F["far_n"] % 2 == 1:
			F["chain"] = []
			_start(B, g, e, "em_thrust", to)
		else:
			_leap(B, g, e)
		return
	if far > 140.0 and F["st"] < 1.4:
		return
	F["n"] += 1
	match int(F["n"]) % 5:
		1, 3:
			F["chain"] = ["em_back", "em_cut", "em_back", "em_thrust"] if two else ["em_back", "em_thrust"]
			_start(B, g, e, "em_cut", to)
		2:
			if hushed:
				F["chain"] = ["em_back", "em_thrust"]
				_start(B, g, e, "em_cut", to)
			else:
				_command(B, g, e)
		4: _leap(B, g, e)
		0:
			F["parry"] = false
			g._sfx("clash", e.pos, -6.0)
			B._to("guard")


static func _start(B, g, e, step: String, to: Vector2, quick := -1.0) -> void:
	var F: Dictionary = B.F
	var d := to.normalized() if to.length() > 1.0 else Vector2.DOWN
	F["dir"] = d
	e.face = d.angle()
	F["hit"] = false
	var w: float = quick if quick > 0.0 else wind(F, step)
	F["wind"] = w
	if step == "em_thrust":
		B.mark(g, "line", {"at": e.pos, "dir": d, "len": RUSH_SPEED * RUSH + 30.0, "wide": 56.0, "max": w, "dmg": 0, "cry": "bow_draw"})
	else:
		var key := "palace"
		B.mark(g, "cone", {"at": e.pos, "dir": d, "len": 168.0, "half": 1.15 if step == "em_cut" else 0.95, "max": w, "done": func(m): B._swing(g, e, d, m, key)})
	B._to(step)
	F["wind"] = w


# взмахи связки: после каждого следующий, на обратном шаг вперёд
static func _cut(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var w: float = F.get("wind", wind(F, F["step"]))
	e.face = (F["dir"] as Vector2).angle()
	e.windup = maxf(0.0, w - F["st"])
	if F["st"] > w + AFTER:
		var chain: Array = F.get("chain", [])
		if chain.is_empty():
			B._rest(0.75)
			return
		var next: String = chain.pop_front()
		if to.length() > 110.0:      # шагает за вором между ударами
			e.pos = g._slide(e.pos, to.normalized() * minf(120.0, to.length() - 80.0), 14.0)
			e.moving = true
		_start(B, g, e, next, g.hero.pos - e.pos)


static func _leap(B, g, e) -> void:
	var F: Dictionary = B.F
	var at: Vector2 = g.hero.pos
	for k in 8:      # на занятое место не прыгает: берёт ближе к себе
		if not g._blocked(at, 16.0) and g._prop_pen(at, 16.0) <= 0.0:
			break
		at = at.lerp(e.pos, 0.2)
	at.y = maxf(at.y, B.top(g))
	F["from"] = e.pos
	F["land"] = at
	F["dir"] = (at - e.pos).normalized() if at.distance_to(e.pos) > 1.0 else Vector2.DOWN
	F["wave"] = false
	B.mark(g, "circle", {"at": at, "r": 100.0, "max": wind(F, "em_leap"), "heavy": true, "cry": "roar"})
	B._to("em_leap")
	g._sfx("leap", e.pos, 0.0, 0.05)
	g.juice.dust(e.pos, 10, Vector2.ZERO, 1.2)


static func _fly(B, g, e) -> void:
	var F: Dictionary = B.F
	var w := wind(F, "em_leap")
	e.face = (F["dir"] as Vector2).angle()
	var u := clampf(F["st"] / w, 0.0, 1.0)
	e.pos = (F["from"] as Vector2).lerp(F["land"], u)
	if u >= 1.0:
		g.shake = 0.45
		g._sfx("crash", e.pos, 0.0)
		g.juice.dust(e.pos, 22, Vector2.ZERO, 1.6)
		B.mark(g, "circle", {"at": e.pos, "r": 180.0, "max": 0.6})      # волна от удара
		B._to("em_land")


# «Шах и мат»: встал и командует полом
static func _command(B, g, e) -> void:
	var F: Dictionary = B.F
	F["waves"] = 3 if F["phase"] > 1 else 2
	F["wave_n"] = 0
	F["odd"] = randi() % 2
	g._sfx("shout", e.pos, -2.0)
	g._float("Шах!", e.pos + Vector2(-24, -130), Color("ffe08a"))
	B._to("em_chess")


static func _chess(B, g, e, dt: float) -> void:
	var F: Dictionary = B.F
	var two: int = 1 if F["phase"] > 1 else 0
	e.face = lerp_angle(e.face, (g.hero.pos - e.pos).angle(), minf(1.0, dt * 4.0))
	if int(F["wave_n"]) < int(F["waves"]) and F["st"] >= 0.3 + F["wave_n"] * WAVE[two]:
		var odd := (int(F["odd"]) + int(F["wave_n"])) % 2
		F["wave_n"] += 1
		var w := Vector2(19.8 / COLS, 7.8 / ROWS)
		for i in COLS:
			for j in ROWS:
				if (i + j) % 2 != odd:
					continue
				B.mark(g, "line", {"at": B.at(g, 1.1 + (i + 0.5) * w.x, 2.6 + j * w.y), "dir": Vector2.DOWN, "len": w.y * B.TS - 8.0,
					"wide": w.x * B.TS - 14.0, "max": WARN[two], "low": true, "spikes": true, "done": func(_m): g.shake = 0.25})
		g._sfx("scrape", null, -4.0)
		if F["wave_n"] == F["waves"]:
			g._float("Мат!", e.pos + Vector2(-24, -130), Color("ffb070"))
	if F["st"] > 0.3 + F["waves"] * WAVE[two] + 0.2:
		B._rest(1.0)


static func _challenge(B, g, e) -> void:
	var F: Dictionary = B.F
	F["left"] = 8 if g.net.swapped else 0      # на поединок зовёт того, за кем сейчас гонится
	F["marks"] = []
	g._sfx("clash", e.pos, -2.0)
	var post := _spot(B, g, e)
	F["spot"] = post[0]
	F["lr"] = post[1]
	g._float("Сразимся, вор!", e.pos + Vector2(-70, -130), Color("ffe08a"))
	if not g.net.swapped:
		g._say("Бей в миг, когда кольцо на клинке сомкнётся: отобьёшь.", 3.0)
	B._to("em_stance")


static func _free(g, p: Vector2) -> bool:
	return not g._blocked(p, 16.0) and g._prop_pen(p, 16.0) <= 0.0


static func _lane(g, a: Vector2, side: float) -> bool:      # между ними ни стены, ни колонны
	for k in range(1, 5):      # саму точку вора не проверяем: он там уже стоит, пусть и впритык к стене
		if not _free(g, a + Vector2(side * GAP * k / 4.0, 0)):
			return false
	return true


# где встать вору и с какой стороны от него бек: [место вора, +1 справа / -1 слева]. У стены и колонны отводит, где просторнее
static func _spot(B, g, e) -> Array:
	var h: Vector2 = g.hero.pos
	var first := 1.0 if e.pos.x >= h.x else -1.0
	for r: float in [0.0, 50.0, 100.0, 150.0, 200.0, 260.0]:
		for k in (1 if r == 0.0 else 12):
			var a := h + Vector2.from_angle(k * TAU / 12.0) * r
			if a.y < B.top(g) + 96.0 or r > 0.0 and not _free(g, a):      # выше висит люстра и закрывает бойцов
				continue
			for side: float in [first, -first]:
				if _lane(g, a, side):
					return [a, side]
	return [h, first]


static func _duel(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var side := float(F.get("lr", 1.0))
	if not _lane(g, g.hero.pos, side) and _lane(g, g.hero.pos, -side):
		side = -side
		F["lr"] = side
	if to.length() <= 260.0 and _lane(g, g.hero.pos, side):
		B._go(g, e, g.hero.pos + Vector2(side * GAP, 0), 260.0, dt)
	e.face = 0.0 if g.hero.pos.x > e.pos.x else PI
	if to.length() > 260.0 and F["st"] > 0.2:      # отбежал: догоняет выпадом
		F["chain"] = []
		_start(B, g, e, "em_thrust", to)
		return
	if F["st"] > BEAT * 3.0 + 0.3:      # запас на письмо от друга
		if int(F["left"]) & 7 == 7:
			B._to("em_broken")
			g.shake = 0.35
			g._sfx("good", null, -4.0)
			g._float("Не может быть!", e.pos + Vector2(-80, -165), Color("9fe8c8"))
		else:
			B._rest(0.8)


# ---------- то, что у каждого на своём экране ----------

static func mine(F: Dictionary) -> bool:      # поединок со мной?
	return (int(F.get("left", 0)) & 8 != 0) == bool(F.get("far", false))


# каждый кадр после шага вора (зовёт bosses.gd): нажатие в нужный миг отбивает, пропущенный удар режет
static func hold(B, g, e, dt: float) -> void:
	var F: Dictionary = B.F
	if F["step"] in ["em_stance", "em_duel"] and F["over"] == "" and mine(F) and not g.hero.dead and g.hero.roll_t <= 0.0:
		if F["step"] == "em_stance" and F["st"] > 0.45:      # бек занял место: вор встаёт напротив
			var post: Vector2 = e.pos + Vector2.from_angle(e.face) * GAP
			g.hero.pos = g._slide(g.hero.pos, (post - g.hero.pos).limit_length(520.0 * dt), g.HERO_R)
		g.hero.face = (e.pos - g.hero.pos).angle()
	var press: bool = g.inp.get("attack", false)
	var tapped: bool = press and not F.get("pressed", false)
	F["pressed"] = press
	if F["step"] != "em_duel" or F["over"] != "":
		F["judged"] = 0
		F["locked"] = 0
		F["struck"] = 0
		return
	var beat := int(F["st"] / BEAT)      # сам удар видно на обоих экранах
	if beat < 3 and F["st"] >= (beat + HIT) * BEAT - 0.05 and not int(F.get("struck", 0)) & (1 << beat):
		F["struck"] = int(F.get("struck", 0)) | (1 << beat)
		g._sfx("sw_heavy", e.pos, 0.0, 0.08)
		B.Arcs.swing(g, e, "palace", {"kind": "cone", "at": e.pos, "dir": Vector2.from_angle(e.face), "len": 86.0, "half": 0.8})      # дуга не закрывает вора
	if not mine(F):
		return
	var h = g.hero
	var st: float = F["st"]
	for k in 3:
		var at := (k + HIT) * BEAT
		var bit := 1 << k
		if tapped and not h.dead and st > k * BEAT and st <= at + LATE and not int(F.get("judged", 0)) & bit:
			if st < at - EARLY:
				F["locked"] = int(F.get("locked", 0)) | bit
				g._float("Рано!", h.pos + Vector2(-24, -110), Color("ff9a7a"))
			elif not int(F.get("locked", 0)) & bit and e.pos.distance_to(h.pos) <= REACH:
				F["judged"] = int(F.get("judged", 0)) | bit
				F["left"] = int(F["left"]) | bit
				var mid: Vector2 = e.pos.lerp(h.pos, 0.5) + Vector2.UP * 40.0
				g._clash(mid, (h.pos - e.pos).angle())
				g._sfx("block", e.pos, 2.0)
				g.shake = maxf(g.shake, 0.25)
				g.hit_pause = maxf(g.hit_pause, 0.07)
				g._float("Отбил!", h.pos + Vector2(-26, -110), Color("cfe8ff"))
				if F.get("far", false):
					g.net.boss.duel(g, k)
		if st > at + LATE and not int(F.get("judged", 0)) & bit:
			F["judged"] = int(F.get("judged", 0)) | bit
			if not h.dead and h.roll_t <= 0.0 and e.pos.distance_to(h.pos) <= REACH:      # кувырком тоже можно уйти, но окна не будет
				g._hurt_hero(1, e.pos)
				if B.F.is_empty():
					return


# выпад задевает того вора, что на этом экране
static func touch(B, g, e) -> void:
	var F: Dictionary = B.F
	if F["step"] == "em_thrust" and F["st"] > F.get("wind", wind(F, "em_thrust")) and not F.get("hit", false) and e.pos.distance_to(g.hero.pos) < 50.0:
		F["hit"] = true
		g._hurt_hero(1, e.pos)


# ---------- рисунок ----------

static func _frames(anim: String) -> int:
	var hands: Dictionary = preload("res://art/people/grips.gd").HAND.get("emir", {})
	return hands[anim].size() / 10 if hands.has(anim) else 0


static func _hand(g, e, anim: String, frame: int) -> Vector2:
	var hands: Dictionary = preload("res://art/people/grips.gd").HAND.get("emir", {})
	var side: Array = g.Pix.Thief.facing(Vector2.from_angle(e.face))
	if not hands.has(anim):
		return e.pos + Vector2(0, -44)
	var all: PackedByteArray = hands[anim]
	var n := all.size() / 10
	var row := maxi(0, ["down", "se", "right", "ne", "up"].find(side[0]))
	var i := row * n + posmod(frame, n)
	var v := Vector2(all[i * 2] - 31.0, all[i * 2 + 1] - 60.0)
	if side[1]:
		v.x = -v.x
	return e.pos + v * 1.5 * 1.3


# поза: [движение, доля от 0 до 1 (−1: по кругу), замах (сек до удара, для клинка), каким ударом]
static func _pose(F: Dictionary) -> Array:
	var step: String = F["step"]
	var st: float = F["st"]
	match step:
		"em_cut", "em_back", "em_thrust":
			var w: float = F.get("wind", wind(F, step))
			return [step, _part(st, w), w, step]
		"em_leap":
			var w := wind(F, "em_leap")
			return ["em_high", _part(st, w), w, "em_high"]
		"em_land":
			return ["em_high", 1.0, 0.0, "em_high"]
		"em_chess":
			return ["em_high", minf(st / 0.3, 1.0) * 0.38, 9.0, "em_high"] if st < 0.9 else ["em_guard", -1.0, 0.0, "em_guard"]
		"em_duel":
			var k := mini(int(st / BEAT), 2)
			var anim: String = ["em_cut", "em_back", "em_thrust"][k]
			return [anim, _part(st - k * BEAT, HIT * BEAT), HIT * BEAT, anim]
		"em_stance", "guard":
			return ["em_guard", -1.0, 0.0, "em_guard"]
		"em_broken":
			return ["em_broken", -1.0, 0.0, "em_broken"]
	return ["", 0.0, 0.0, ""]


# замах занимает первые .38 движения, сам удар быстрый
static func _part(st: float, w: float) -> float:
	if st < w:
		return 0.38 * smoothstep(0.0, 1.0, minf(1.0, st / (w * 0.75)))
	return minf(1.0, 0.38 + (st - w) / 0.16 * 0.62)


# угол клинка на экране
static func _blade(F: Dictionary, e, anim: String, t: float) -> float:
	var a: float = e.face
	var sx := 1.0 if cos(a) >= -0.01 else -1.0
	var st: float = F["st"]
	var pose := _pose(F)
	var part: float = pose[1]
	var wu := clampf(part / 0.38, 0.0, 1.0)
	var su := clampf((part - 0.38) / 0.3, 0.0, 1.0)
	var x := a + 0.75 * sx
	match pose[3]:
		"em_cut": x = a + lerpf(0.9, 2.4, wu) if su <= 0.0 else a + lerpf(2.4, -1.5, su)
		"em_back": x = a - lerpf(0.9, 2.3, wu) if su <= 0.0 else a - lerpf(2.3, -1.5, su)
		"em_thrust": x = a
		"em_high":      # над головой и вниз вперёд
			var up := Vector2.from_angle(a).lerp(Vector2(-0.3 * sx, -1.0), wu).angle()
			x = up if su <= 0.0 else lerp_angle(up, a + 0.35 * sx, su)
		"em_guard": x = a - (0.55 + 0.05 * sin(t * 5.0)) * sx
		"em_broken": x = a + (2.3 + 0.1 * sin(st * 20.0)) * sx
		_:
			x = (PI / 2.0 - 0.5 * sx)      # идёт: клинок опущен
	return Vector2(cos(x), sin(x) * 0.75).angle()


static func draw(B, g, e) -> void:
	var F: Dictionary = B.F
	var c: CanvasItem = g.world
	var pose := _pose(F)
	var anim: String = pose[0]
	var walking := anim == ""
	if walking:
		anim = "stride" if e.moving else ("dash" if F["step"] == "slip" else "breathe")
	var n := maxi(1, _frames(anim))
	var frame := 0
	if walking:
		frame = int(e.gait if e.moving else g.time * 6.0) % n
	elif pose[1] < 0.0:
		frame = int(F["st"] * 10.0) % n
	else:
		frame = clampi(int(pose[1] * (n - 1) + 0.5), 0, n - 1)
	var up := lift(F)
	var sway := Vector2(sin(F["st"] * 16.0) * 3.0, 0) if F["step"] == "em_broken" else Vector2.ZERO
	g.Pix.shadow(c, e.pos + Vector2(0, -3), 26.0 - up * 0.08, 0.5)
	var feet: Vector2 = e.pos
	e.pos = feet + Vector2(0, -up) + sway
	g.Pix.foot = e.pos
	var grip := _hand(g, e, anim, frame)
	var ang := _blade(F, e, anim, g.time)
	var behind: bool = sin(ang) < -0.35 and not F["step"] in ["em_leap", "em_chess"]
	var mod := Color(2.2, 2.0, 2.0) if e.flash > 0.0 else Color.WHITE
	var skin := Color("c8906a")
	if behind:
		_sabre(g, F, c, grip, ang, skin)
	g._spr_rig("emir", e.face, anim, frame, e.pos, mod)
	if not behind:
		_sabre(g, F, c, grip, ang, skin)
	e.pos = feet
	g.Pix.foot = feet
	if F["step"] == "em_duel" and F["over"] == "":
		_ring(g, c, F, e, feet + Vector2.from_angle(e.face) * GAP * 0.5 + Vector2(0, -44))      # где скрестятся клинки
	if F["step"] == "em_broken":
		for k in 3:
			var v := Vector2.from_angle(g.time * 5.0 + k * TAU / 3.0)
			c.draw_circle(e.pos + Vector2(v.x * 22.0, -112.0 + v.y * 7.0), 4.0, Color("ffe08a"))


static func _sabre(g, F: Dictionary, c: CanvasItem, grip: Vector2, ang: float, skin: Color) -> void:
	if F["phase"] > 1:      # во тьме клинок горит золотом: по нему видно замах
		var tip := grip + Vector2.from_angle(ang) * 52.0
		c.draw_line(grip, tip, Color(1.0, 0.75, 0.25, 0.28), 14.0)
		c.draw_line(grip, tip, Color(1.0, 0.86, 0.45, 0.45), 7.0)
	g.Pix.held(c, "shamshir", grip, ang, skin)


# кольцо сжимается к клинку: сомкнулось — жми
static func _ring(g, c: CanvasItem, F: Dictionary, e, at: Vector2) -> void:
	var st: float = F["st"]
	var k := int(st / BEAT)
	if k > 2:
		return
	var hit := (k + HIT) * BEAT
	var dots := Vector2(0, -124)
	for q in 3:      # какой по счёту удар и что уже отбито
		var p: Vector2 = e.pos + dots + Vector2(-18.0 + q * 18.0, 0)
		var done: bool = int(F.get("left", 0)) & (1 << q) != 0
		c.draw_circle(p, 6.0, Color(0.08, 0.06, 0.1, 0.85))
		c.draw_circle(p, 4.0, Color("9fe8c8") if done else (Color("ffd45a") if q == k else Color(0.55, 0.5, 0.45)))
	if st > hit + LATE or int(F.get("left", 0)) & (1 << k):
		return
	var u := clampf((st - k * BEAT) / (HIT * BEAT), 0.0, 1.0)
	var now := st >= hit - EARLY
	var mine_ := mine(F)
	var col := Color(1.0, 1.0, 1.0, 1.0) if now else Color(1.0, 0.82, 0.3, 0.9)
	if not mine_:
		col.a *= 0.45
	if int(F.get("locked", 0)) & (1 << k):
		col = Color(0.7, 0.3, 0.3, 0.7)
	c.draw_arc(at, 15.0, 0.0, TAU, 24, Color(0.08, 0.06, 0.1, 0.8), 7.0)
	c.draw_arc(at, 15.0, 0.0, TAU, 24, Color(col, 0.9), 3.0)
	var r := lerpf(58.0, 15.0, u)
	c.draw_arc(at, r, 0.0, TAU, 40, Color(0.08, 0.06, 0.1, col.a * 0.7), 8.0)
	c.draw_arc(at, r, 0.0, TAU, 40, col, 4.0 if not now else 6.0)
