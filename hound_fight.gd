extends RefCounted
# Начальник ночной стражи: чёрный сторожевой зверь на цепи. Дерётся цепью и весом.
#   На цепи: лапа, лапа и пасть (иногда вскинется и укусит с задержкой). Прыжок по отметке. Пробег по дуге: цепь метёт пол, перекатись.
#   Встал за концом цепи: рванёт за тобой, цепь натянется и опрокинет его. Это главное окно, но только два раза за бой.
#   Ниже половины срывается с цепи, быстрее: лапы, два прыжка, разгон и хватка: бросок с раскрытой пастью, вора мотает в зубах.
#   Пока трясёт, вор бьёт его и вырывается (пять ударов, друг тоже помогает). Не вырвался: швыряет об пол.
#   Бьёшь без разбора: отряхивается и отбрасывает.
# Удары видны на полу теми же красными отметками. Вдвоём: у гостя всё рисуется по имени шага и его времени.

const Arcs := preload("res://boss_arcs.gd")
const Looks := preload("res://boss_looks.gd")

const RING := Vector2(11.0, 6.4)      # кольцо в полу (клетки зала)
const LEASH := 236.0                  # длина цепи
# замах: [на цепи, вырвался]; сколько держит позу после удара
const WIND := {"gd_p1": [0.50, 0.42], "gd_p2": [0.38, 0.32], "gd_bite": [0.44, 0.36], "gd_rear": [0.52, 0.42], "gd_bite2": [0.30, 0.26], "gd_shake": [0.40, 0.34]}
const AFTER := {"gd_p1": 0.10, "gd_p2": 0.16, "gd_bite": 0.30, "gd_rear": 0.0, "gd_bite2": 0.34, "gd_shake": 0.36}
const CROUCH := 0.55                  # прыжок: присел, потом в воздухе
const AIR := 0.45
const RUSH := 0.62                    # рывок за цепь: замах
const SWEEP_WIND := 0.66
const SWEEP := 0.85
const ARC := 2.7                      # какую дугу пробегает, рад
const YANK := 2.5
const YANK2 := 1.6                    # второй раз встаёт быстрее, а третьего не будет: учуял подвох
const SNARL := 0.64                   # хватка: припал и рычит, потом бросок
const LUNGE := 0.34
const HOLD := 3.0                     # сколько мотает
const GRIP := 5                       # столько ударов, и он разжимает зубы
const REEL := 1.6
const TOSS := 0.55
const TEAR := 1.5


# где пасть в каждом кадре тряски, от ног зверя (tools/blender/mouth.py)
const MOUTH := [
	[Vector2(2, -45), Vector2(41, -59), Vector2(62, -77), Vector2(66, -88), Vector2(58, -83), Vector2(35, -65), Vector2(-2, -45), Vector2(-38, -36), Vector2(-57, -37), Vector2(-62, -41), Vector2(-56, -42), Vector2(-35, -42)],      # down
	[Vector2(70, -54), Vector2(93, -75), Vector2(95, -97), Vector2(92, -107), Vector2(93, -101), Vector2(90, -80), Vector2(67, -53), Vector2(35, -35), Vector2(8, -31), Vector2(-2, -33), Vector2(8, -37), Vector2(37, -42)],      # se
	[Vector2(97, -74), Vector2(91, -97), Vector2(72, -117), Vector2(64, -126), Vector2(73, -121), Vector2(92, -102), Vector2(97, -73), Vector2(87, -50), Vector2(68, -40), Vector2(59, -40), Vector2(68, -46), Vector2(87, -57)],      # right
	[Vector2(67, -94), Vector2(35, -112), Vector2(7, -126), Vector2(-2, -134), Vector2(11, -132), Vector2(40, -118), Vector2(70, -94), Vector2(88, -71), Vector2(88, -59), Vector2(86, -58), Vector2(88, -65), Vector2(87, -78)],      # ne
	[Vector2(-2, -102), Vector2(-41, -112), Vector2(-62, -120), Vector2(-66, -125), Vector2(-58, -126), Vector2(-35, -118), Vector2(2, -102), Vector2(38, -87), Vector2(57, -77), Vector2(62, -76), Vector2(56, -82), Vector2(35, -93)],      # up
]


static func wind(F: Dictionary, step: String) -> float:
	return WIND[step][0 if F["phase"] == 1 else 1]


static func chained(F: Dictionary) -> bool:
	if F["step"] == "gd_tear":      # кольцо ещё в полу, пока не вырвал
		return F["st"] < TEAR * 0.66
	return F["phase"] == 1


static func ring(B, g) -> Vector2:
	return B.at(g, RING.x, RING.y)


# в воздухе: на сколько поднят над своей тенью
static func lift(F: Dictionary) -> float:
	if F["step"] != "gd_pounce" or F["st"] < CROUCH or F["st"] > CROUCH + AIR:
		return 0.0
	return sin((F["st"] - CROUCH) / AIR * PI) * 74.0


# ---------- голова ----------

static func think(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var step: String = F["step"]
	match step:
		"walk": _walk(B, g, e, dt, to)
		"relight":      # идёт зажигать, спиной к вору
			if _move(B, g, e, F["lit"]["pos"] + Vector2(0, 34), 170.0, dt) or F["st"] > 3.4:
				var l: Vector4 = g.lamps[F["lamp"]]
				l.w = 0.5 if F["dark"] > 0.0 else 1.0
				g.lamps[F["lamp"]] = l
				g.Relight.lamp(g, F["lamp"])
				F["sniffs"] = true
				B._dizzy(g, e, 2.0, "Тычет фонарём в фитиль")
		"flash":
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > 0.9:
				B._to("walk")
		"aim":
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > 0.62:
				B._to("dash")
				F["hit"] = false
				Arcs.rush(g, e, "registan", F["dir"], 0.72)
		"dash":
			var wall: bool = B._dash(g, e, F["dir"], 660.0, dt)
			if F["st"] > 0.72 or wall and F["st"] > 0.08:      # в стене не вязнет
				_pause(B, 0.6)
		"gd_pounce": _pounce(B, g, e)
		"gd_leash": _leash(B, g, e, dt, to)
		"gd_sweep": _sweep(B, g, e)
		"gd_yank":
			if F["st"] > (YANK if int(F.get("yanks", 0)) < 2 else YANK2):
				_pause(B, 0.3)
		"gd_brake":
			if F["st"] > 0.6:
				_pause(B, 0.3)
		"gd_lunge": _lunge(B, g, e, dt)
		"gd_worry":
			e.moving = false
			if F.get("grip", 0) >= GRIP:
				B._to("gd_reel")
				g.shake = 0.4
				g._sfx("bark", e.pos, 4.0)
				if int(F.get("left", 0)) != 0:      # держал друга; свою свободу видно по «Вырвался!»
					g._float("Разжал!", e.pos + Vector2(-30, -140), Color("9fe8c8"))
			elif F["st"] > HOLD:
				B._to("gd_toss")
				g._sfx("sw_heavy", e.pos, 0.0, 0.1)
		"gd_reel":
			if F["st"] > REEL:
				_pause(B, 0.2)
		"gd_toss":
			if F["st"] > TOSS:
				_pause(B, 0.5)
		"gd_tear":
			e.face = lerp_angle(e.face, (ring(B, g) - e.pos).angle() + PI, minf(1.0, dt * 6.0))
			if F["st"] > TEAR * 0.66 and not F.get("torn", false):
				F["torn"] = true
				_torn(B, g, e)
			if F["st"] > TEAR:
				F["howls"] = true
				B._dark(g, true)
				B._rest(1.0)
		_:
			if WIND.has(step):
				_blow(B, g, e, dt, to)
			else:
				B._to("walk")


static func _pause(B, t: float) -> void:
	B.F["sniffs"] = false
	B.F["rest"] = t
	B._to("rest")


# точка, куда зверя пускает цепь
static func _held(B, g, p: Vector2) -> Vector2:
	if not chained(B.F):
		return p
	var c := ring(B, g)
	return c + (p - c).limit_length(LEASH)


static func _move(B, g, e, to: Vector2, speed: float, dt: float) -> bool:
	var done: bool = B._go(g, e, _held(B, g, to), speed, dt)
	e.pos = _held(B, g, e.pos)
	return done


static func _walk(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var far := to.length()
	var two: bool = F["phase"] > 1
	if far > 84.0:
		_move(B, g, e, g.hero.pos, 214.0 if two else 138.0, dt)
	else:
		e.moving = false
	e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 8.0))
	if F["st"] < (0.24 if two else 0.55):
		return
	var t: float = F["t"]
	if not two:
		var out: float = g.hero.pos.distance_to(ring(B, g)) - LEASH
		if out > 64.0 and out < 330.0 and t >= F.get("leash_at", 2.0):      # стоит за цепью и думает, что в безопасности
			F["leash_at"] = t + 7.0
			_to_hero(B, g, e, "gd_leash", to)
			F["hit"] = false
			B.mark(g, "line", {"at": e.pos, "dir": F["dir"], "len": e.pos.distance_to(_reach(B, g, e.pos, F["dir"])) + 30.0, "wide": 62.0, "max": RUSH, "dmg": 0, "cry": "roar"})
			return
	if two:
		_free(B, g, e, to, far, t)
		return
	if far < 132.0:
		F["n"] += 1
		if F["n"] % 3 == 0 and t >= F.get("sweep_at", 0.0):
			_start_sweep(B, g, e)
		else:
			_combo(B, g, e, to)
		return
	if far > 150.0 and far < 420.0 and t >= F.get("pounce_at", 3.0):
		F["pounce_at"] = t + 6.0
		F["jumps"] = 1
		_jump(B, g, e)
		return
	if F["st"] < 1.1:
		return
	F["n"] += 1
	if F["n"] % 2 == 0:      # бьёт светом фонаря
		_to_hero(B, g, e, "flash", to)
		B.mark(g, "cone", {"at": e.pos, "dir": F["dir"], "len": 430.0, "half": 0.42, "max": 0.85, "dmg": 0, "light": true, "shade": true, "cry": "sw_light", "caught": B._blind.bind(g)})
	elif far < LEASH + 60.0:
		_start_sweep(B, g, e)


# сорвался с цепи: быстрее, хватает зубами, прыгает дважды, бодает с разгона
static func _free(B, g, e, to: Vector2, far: float, t: float) -> void:
	var F: Dictionary = B.F
	if far < 300.0 and t >= F.get("grab_at", 0.0):      # хватка: не чаще раза в несколько секунд
		F["grab_at"] = t + 9.0
		_grab_start(B, g, e, to)
		return
	if far < 132.0:
		F["n"] += 1
		_combo(B, g, e, to)
		return
	if t >= F.get("pounce_at", 0.0) and far < 460.0:
		F["pounce_at"] = t + 6.5
		F["jumps"] = 2
		_jump(B, g, e)
		return
	if F["st"] < 0.7:
		return
	_to_hero(B, g, e, "aim", to)
	B.mark(g, "line", {"at": e.pos, "dir": F["dir"], "len": 430.0, "wide": 58.0, "max": 0.62, "dmg": 0, "cry": "roar"})


static func _to_hero(B, g, e, step: String, to: Vector2) -> void:
	var d := to.normalized() if to.length() > 1.0 else Vector2.DOWN
	B.F["dir"] = d
	e.face = d.angle()
	B._to(step)


# лапа, лапа и пасть; пасть то сразу, то с задержкой
static func _combo(B, g, e, to: Vector2) -> void:
	var F: Dictionary = B.F
	var queue: Array = ["gd_p2"]
	if randf() < 0.45:
		queue.append_array(["gd_rear", "gd_bite2"])
	else:
		queue.append("gd_bite")
	F["queue"] = queue
	_start(B, g, e, "gd_p1", to)


static func _start(B, g, e, step: String, to: Vector2) -> void:
	var F: Dictionary = B.F
	_to_hero(B, g, e, step, to)
	var d: Vector2 = F["dir"]
	var w := wind(F, step)
	match step:
		"gd_p1", "gd_p2":
			var turn := 0.34 if step == "gd_p1" else -0.34
			B.mark(g, "cone", {"at": e.pos, "dir": d.rotated(turn), "len": 126.0, "half": 0.82, "max": w, "cry": "bark" if step == "gd_p1" else "", "done": func(m): B._swing(g, e, d.rotated(turn), m)})
		"gd_bite", "gd_bite2":
			B.mark(g, "cone", {"at": e.pos, "dir": d, "len": 154.0, "half": 0.55, "max": w, "jaws": true, "done": func(m): B._swing(g, e, d, m)})
		"gd_rear":
			g._sfx("chain", e.pos, -6.0)


static func _blow(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var step: String = F["step"]
	var w := wind(F, step)
	var st: float = F["st"]
	var d: Vector2 = F["dir"]
	if st < w:
		e.windup = w - st
	if st >= w and st < w + 0.12 and step in ["gd_p1", "gd_p2", "gd_bite", "gd_bite2"] and to.length() > 60.0:      # шагает в удар
		e.pos = _held(B, g, g._slide(e.pos, d * 240.0 * dt, 14.0))
		e.moving = true
	if st < w + AFTER[step]:
		return
	e.windup = 0.0
	var queue: Array = F.get("queue", [])
	if queue.is_empty() or step == "gd_shake":
		F["queue"] = []
		_pause(B, 0.75 if F["phase"] == 1 else 0.35)
	else:
		_start(B, g, e, queue.pop_front(), to)


# ---------- прыжок ----------

static func _jump(B, g, e) -> void:
	var F: Dictionary = B.F
	var at: Vector2 = _held(B, g, g.hero.pos)
	at.y = maxf(at.y, B.top(g))
	F["from"] = e.pos
	F["to"] = at
	F["hit"] = false
	_to_hero(B, g, e, "gd_pounce", at - e.pos)
	B.mark(g, "circle", {"at": at, "r": 92.0, "max": CROUCH + AIR, "cry": "bark", "done": func(m):
		g.shake = 0.35
		g._sfx("crash", m["at"], -6.0)
		g.juice.dust(m["at"], 14, Vector2.ZERO, 1.4)
		B._swing(g, e, (F["dir"] as Vector2), m)})


static func _pounce(B, g, e) -> void:
	var F: Dictionary = B.F
	var st: float = F["st"]
	if st < CROUCH:
		return
	if st < CROUCH + AIR:
		var k: float = (st - CROUCH) / AIR
		e.pos = g._slide(e.pos, (F["from"] as Vector2).lerp(F["to"], k) - e.pos, 14.0)
		e.moving = true
		return
	e.moving = false
	if st < CROUCH + AIR + 0.34:
		return
	if F["phase"] > 1:
		F["jumps"] = int(F.get("jumps", 1)) - 1
		if F["jumps"] > 0:
			_jump(B, g, e)
			return
	_pause(B, 0.7)


# ---------- хватка: в зубы и мотать ----------

static func _grab_start(B, g, e, to: Vector2) -> void:
	var F: Dictionary = B.F
	_to_hero(B, g, e, "gd_lunge", to)
	F["queue"] = []
	F["grip"] = 0
	F["left"] = 0
	F["hit"] = false
	B.mark(g, "line", {"at": e.pos, "dir": F["dir"], "len": 290.0, "wide": 60.0, "max": SNARL, "dmg": 0, "cry": "roar"})
	g._float("Хватает!", e.pos + Vector2(-34, -130), Color("ff8a6a"))


static func _lunge(B, g, e, dt: float) -> void:
	var F: Dictionary = B.F
	if F["st"] < SNARL:
		e.face = (F["dir"] as Vector2).angle()
		return
	if F["st"] < SNARL + LUNGE:
		B._dash(g, e, F["dir"], 760.0, dt)
		return
	_pause(B, 0.9)      # мимо: проскочил и приходит в себя, тут его бить


# пасть сомкнулась на этом воре (who: 0 ведущий, 1 гость)
static func seize(B, g, e, who: int) -> void:
	var F: Dictionary = B.F
	if F["step"] != "gd_lunge" and not (F["step"] == "rest" and F["st"] < 0.3):
		return
	F["left"] = who
	F["grip"] = 0
	F["hp_last"] = -1
	F["marks"] = []
	if sin(e.face) < 0.0:      # за спиной зверя вора не видно: разворачивается боком
		e.face = 0.15 if cos(e.face) >= 0.0 else PI - 0.15
	B._to("gd_worry")
	g._sfx("body", e.pos, 4.0)
	g._sfx("bark", e.pos, 2.0)
	g.shake = 0.35


# держит ли сейчас кого-то, и вора ли на этом экране
static func biting(B) -> bool:
	var F: Dictionary = B.F
	return not F.is_empty() and F.get("key", "") == "registan" and F["step"] == "gd_worry" and F["over"] == ""


static func held(B) -> bool:
	return biting(B) and int(B.F.get("left", 0)) == (1 if B.F.get("far", false) else 0)


# где пасть прямо сейчас
static func mouth(e, st: float) -> Vector2:
	var side: Array = preload("res://pix.gd").Thief.facing(Vector2.from_angle(e.face))
	var row := ["down", "se", "right", "ne", "up"].find(side[0])
	var p: Vector2 = MOUTH[row][int(st * 16.0) % MOUTH[row].size()]
	return e.pos + Vector2(-p.x if side[1] else p.x, p.y)


# каждый кадр на каждом экране, после шага вора (зовёт bosses.gd): пока держат, он у пасти и может только бить
static func hold(B, g, e, dt: float) -> void:
	var F: Dictionary = B.F
	var h = g.hero
	if not biting(B):
		F["hp_last"] = -1
	elif int(F.get("hp_last", -1)) < 0:
		F["hp_last"] = e.hp
		F["grip"] = 0
	elif e.hp < F["hp_last"]:      # каждый удар, свой или друга, расшатывает хватку
		F["hp_last"] = e.hp
		F["grip"] = int(F.get("grip", 0)) + 1
		g.juice.sparks(mouth(e, F["st"]) + Vector2(0, -8), -PI * 0.5, 9, Color("fff0b0"))
		g.shake = maxf(g.shake, 0.22)
	if not held(B):
		if F.get("mine", false):      # отпустил или швырнул
			F["mine"] = false
			var away: Vector2 = Vector2.from_angle(e.face)
			h.roll_t = 0.0
			h.inv_t = 0.0
			if F["step"] == "gd_toss":
				away = away.rotated(1.2)
				g._hurt_hero(1, h.pos - away * 20.0, false)
				h.kb = away * 640.0
				g.shake = 0.5
				g.juice.dust(h.pos, 12, away, 1.3)
			else:
				h.kb = away * 420.0
				g._float("Вырвался!", h.pos + Vector2(-44, -110), Color("9fe8c8"))
			h.inv_t = maxf(h.inv_t, 1.2)
		return
	if h.dead:
		return
	if not F.get("mine", false):      # только что схватил
		F["mine"] = true
		g._leave_everything()
		h.inv_t = 0.0
		g._hurt_hero(1, e.pos, false)
		F["was"] = true      # клавиша, зажатая до захвата, за удар не считается
		F["hit_t"] = -1.0
		if h.dead:
			return
	var spot: Vector2 = e.pos + Vector2.from_angle(e.face) * 40.0
	if not g._blocked(spot, 10.0):
		h.pos = spot
	h.kb = Vector2.ZERO
	h.moving = false
	h.inv_t = maxf(h.inv_t, 0.2)
	h.roll_t = 0.0
	h.roll_cd = maxf(h.roll_cd, 0.2)
	h.atk_cd = maxf(h.atk_cd, 0.2)
	h.atk_t = 0.0
	var press: bool = g.inp["attack"]
	if press and not F.get("was", false) and F["t"] - float(F.get("hit_t", -1.0)) > 0.16:
		F["hit_t"] = F["t"]
		g._hurt_enemy(e, 1, Vector2.ZERO, 0.0)
		g._sfx("hit_smoke", e.pos, 0.0, 0.15)
	F["was"] = press


# вор в зубах (рисуется поверх зверя, зовёт boss_looks.gd): висит поперёк пасти и болтается вслед за головой
static func draw_held(B, g, e, look: Vector2, mod: Color) -> void:
	if not biting(B):
		return
	var F: Dictionary = B.F
	var mine := held(B)
	if mine:
		if not g.hero.dead:
			_dangle(B, g, e, F.get("hit_t", -1.0))
	else:
		g.net.as_ghost(g, func(): _dangle(B, g, e, -1.0))
	_jaws(g, e, F["st"], look, mod)
	# сколько осталось вырываться
	var low: bool = (e.pos.y - g.cam_view.y) * g.zoom > 470.0      # внизу экрана полоска босса
	var top: Vector2 = e.pos + Vector2(0, -214 if low else 52)      # иначе под зверем: сверху летят числа урона
	var text := "Бей! Вырывайся" if mine else "Бей зверя: спасай друга!"
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var beat := 1.0 + 0.5 * maxf(0.0, sin(F["st"] * 14.0))
	g._ink(g.world, font, top + Vector2(-w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color(1.0, 0.86 * beat, 0.45 * beat))
	for k in GRIP:
		var at := top + Vector2((k - (GRIP - 1) * 0.5) * 18.0, 14.0)
		g.world.draw_circle(at, 7.0, Color("15121a"))
		g.world.draw_circle(at, 5.0, Color("9fe8c8") if k < int(F.get("grip", 0)) else Color("4a3d38"))


static func _dangle(B, g, e, hit_t: float) -> void:
	var F: Dictionary = B.F
	var right := cos(e.face) >= 0.0
	var side := 1.0 if right else -1.0
	var cycle: float = (int(F["st"] * 16.0) % 12) / 12.0 * TAU
	var angle: float = side * (1.42 + 0.6 * sin(cycle - 0.9))      # тело отстаёт от головы
	var anim := "hurt"
	var frame := 0
	if hit_t >= 0.0 and F["t"] - hit_t < 0.2:      # в этот миг бьёт кинжалом
		anim = "smooth_" + g._atk_anim()
		frame = clampi(int((F["t"] - hit_t) / 0.2 * 24.0), 0, 24)
	var pix = preload("res://pix.gd")
	var df: Array = pix.Thief.facing(Vector2(side, 0))
	var t: Texture2D = pix.detailed("rig:%s:%s:%s" % [g._hero_style(), df[0], anim], frame)
	var sz := t.get_size() * 1.5
	var at: Vector2 = mouth(e, F["st"]) + Vector2(side * 4.0, 9.0)      # висит под верхней челюстью: морду видно
	var flip: bool = df[1]
	g.world.draw_set_transform(at, angle, Vector2.ONE)
	var r := Rect2(-sz.x * 0.5, -sz.y * 0.66, sz.x, sz.y)      # держит за пояс
	if flip:
		r.size.x = -r.size.x
	g.world.draw_texture_rect(t, r, false, g._skin_light(e.pos))
	g.world.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------- рывок за цепь ----------

# где цепь остановит зверя, если он рванёт из from в сторону d
static func _reach(B, g, from: Vector2, d: Vector2) -> Vector2:
	var c := ring(B, g)
	var v := from - c
	var b := v.dot(d)
	var disc := b * b - (v.length_squared() - LEASH * LEASH)
	return from + d * maxf(0.0, -b + sqrt(maxf(disc, 0.0)))


static func _leash(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	if F["st"] < RUSH:
		e.face = (F["dir"] as Vector2).angle()
		return
	var d: Vector2 = F["dir"]
	var c := ring(B, g)
	var was: Vector2 = e.pos
	var wall: bool = B._dash(g, e, d, 720.0, dt)
	var taut: bool = e.pos.distance_to(c) >= LEASH
	if taut or wall or F["st"] > RUSH + 0.8:
		e.pos = _held(B, g, e.pos if not wall else was)
		if taut and int(F.get("yanks", 0)) >= 2:      # наученный: встаёт на лапы у самого конца цепи
			B._to("gd_brake")
			g.shake = 0.25
			g._sfx("chain", e.pos, 2.0)
			g._float("Учуял подвох!", e.pos + Vector2(-60, -130), Color("ffd0a0"))
			g.juice.dust(e.pos, 8, d, 1.0)
		elif taut:
			F["yanks"] = int(F.get("yanks", 0)) + 1
			B._to("gd_yank")
			g.shake = 0.55
			g._sfx("chain", e.pos, 4.0)
			g._sfx("crash", e.pos, -2.0)
			g._float("Цепь натянулась!", e.pos + Vector2(-60, -130), Color("ffe08a"))
			g.juice.dust(e.pos, 16, d, 1.5)
		else:
			_pause(B, 0.6)


# ---------- цепь метёт пол ----------

static func _start_sweep(B, g, e) -> void:
	var F: Dictionary = B.F
	var c := ring(B, g)
	F["sweep_at"] = F["t"] + 7.0
	var v: Vector2 = e.pos - c
	if v.length() < 150.0:      # слишком близко к кольцу: отпрыгнул на длину цепи
		v = (v.normalized() if v.length() > 4.0 else Vector2.UP) * 170.0
	var a := v.angle()
	var me: float = (g.hero.pos - c).angle()
	F["left"] = 1 if angle_difference(a, me) >= 0.0 else 2      # бежит в сторону вора
	F["dir"] = Vector2.from_angle(a)
	F["from"] = e.pos
	F["to"] = c + v
	F["hit"] = false
	e.face = (g.hero.pos - e.pos).angle()
	B._to("gd_sweep")
	g._sfx("chain", e.pos, 2.0)
	g._float("Цепь!", e.pos + Vector2(-24, -130), Color("ffb080"))


static func _sweep(B, g, e) -> void:
	var F: Dictionary = B.F
	var c := ring(B, g)
	var st: float = F["st"]
	var side := 1.0 if int(F.get("left", 1)) == 1 else -1.0
	if st < SWEEP_WIND:      # встаёт на начало дуги
		e.pos = g._slide(e.pos, (F["from"] as Vector2).lerp(F["to"], clampf(st / (SWEEP_WIND * 0.7), 0.0, 1.0)) - e.pos, 14.0)
		return
	var u: float = clampf((st - SWEEP_WIND) / SWEEP, 0.0, 1.0)
	if u < 1.0:
		var r: float = (F["to"] as Vector2).distance_to(c)
		var a: float = (F["dir"] as Vector2).angle() + side * ARC * (u * u * (3.0 - 2.0 * u))
		var want := c + Vector2.from_angle(a) * r
		e.face = a + side * PI * 0.5
		e.moving = true
		e.pos = g._slide(e.pos, want - e.pos, 14.0)
		if int(st * 30.0) % 2 == 0:
			g.juice.dust(c.lerp(e.pos, randf_range(0.4, 1.0)), 1, Vector2.ZERO, 1.0)
	elif st > SWEEP_WIND + SWEEP + 0.25:
		_pause(B, 0.8)


# цепь задевает того вора, что на этом экране (зовёт bosses.gd)
static func touch(B, g, e) -> void:
	var F: Dictionary = B.F
	var h = g.hero
	if F["step"] == "gd_lunge" and F["st"] >= SNARL:      # пасть впереди: перекат проходит сквозь
		var bite: Vector2 = e.pos + (F["dir"] as Vector2) * 46.0
		if not F.get("hit", false) and h.roll_t <= 0.0 and h.inv_t <= 0.0 and not h.dead and (h.pos.distance_to(bite) < 40.0 or h.pos.distance_to(e.pos) < 46.0):
			F["hit"] = true
			if F.get("far", false):
				g.net.boss.grab(g)
			else:
				seize(B, g, e, 0)
	elif F["step"] == "gd_leash" and F["st"] >= RUSH:
		if not F.get("hit", false) and e.pos.distance_to(h.pos) < 46.0:
			F["hit"] = true
			g._hurt_hero(1, e.pos)
	elif F["step"] == "gd_sweep" and F["st"] > SWEEP_WIND + 0.05 and F["st"] < SWEEP_WIND + SWEEP and not F.get("hit", false):
		var near := Geometry2D.get_closest_point_to_segment(h.pos, ring(B, g), e.pos)
		if near.distance_to(h.pos) < 20.0 or e.pos.distance_to(h.pos) < 44.0:
			var was: int = h.hp
			g._hurt_hero(1, near)
			F["hit"] = h.hp < was      # в перекате проходит мимо


# ---------- кольцо вырвано ----------

static func _torn(B, g, e) -> void:
	g.shake = 0.6
	g._sfx("crash", ring(B, g), 2.0)
	g._sfx("chain", e.pos, 4.0)
	g.juice.dust(ring(B, g), 22, Vector2.ZERO, 1.6)
	g._float("Сорвался с цепи!", ring(B, g) + Vector2(-64, -40), Color("ff9a6a"))


# ---------- бездумные клики ----------
# три удара подряд, пока не бьёт сам (четыре, пока бьёт): отряхивается и отбрасывает
static func blocks(B, g, e) -> bool:
	var F: Dictionary = B.F
	if F.get("far", false) or not (F["step"] in ["walk", "rest", "gd_p1", "gd_p2", "gd_rear", "gd_bite", "gd_bite2"]) or F.get("howls", false):
		return false
	var taps: Array = F.get("taps", []).filter(func(x): return F["t"] - x < 2.0)
	taps.append(F["t"])
	F["taps"] = taps
	if taps.size() < (3 if F["step"] in ["walk", "rest"] else 4) or F["t"] < F.get("guard_at", 0.0):
		return false
	F["taps"] = []
	F["guard_at"] = F["t"] + (4.0 if F["phase"] == 1 else 3.0)
	F["marks"] = []
	F["queue"] = []
	B._to("gd_shake")
	var w := wind(F, "gd_shake")
	B.mark(g, "circle", {"at": e.pos, "r": 112.0, "max": w, "cry": "chain", "done": func(m):
		if preload("res://bosses.gd").inside(m, g.hero.pos):
			g.hero.kb = (g.hero.pos - e.pos).normalized() * 560.0
		B._swing(g, e, (g.hero.pos - e.pos).normalized(), m)})
	g._float("Отряхивается!", e.pos + Vector2(-50, -130), Color("ffd0a0"))
	return true


# ---------- рисунок на полу: кольцо и цепь ----------

static func draw_low(B, g, c: CanvasItem) -> void:
	var F: Dictionary = B.F
	var e = F["e"]
	var o := ring(B, g)
	var on := chained(F)
	if F["step"] == "gd_sweep" and F["st"] < SWEEP_WIND + SWEEP:      # где пройдёт цепь
		var side := 1.0 if int(F.get("left", 1)) == 1 else -1.0
		var a: float = (F["dir"] as Vector2).angle()
		var r: float = maxf(e.pos.distance_to(o), 150.0)
		var pts := PackedVector2Array([o])
		for k in 17:
			pts.append(o + Vector2.from_angle(a + side * ARC * k / 16.0) * r)
		var hot: float = clampf(F["st"] / SWEEP_WIND, 0.0, 1.0)
		c.draw_colored_polygon(pts, Color(1.0, 0.2, 0.1, 0.10 + 0.12 * hot))
		pts.append(o)
		c.draw_polyline(pts, Color(1.0, 0.25, 0.15, 0.35 + 0.35 * hot), 3.0)
	# плита с гнездом; после рывка из неё торчат обломки
	c.draw_set_transform(o, 0.0, Vector2(1.0, 0.62))
	c.draw_circle(Vector2.ZERO, 30.0, Color("241d1c"))
	c.draw_circle(Vector2.ZERO, 26.0, Color("6a5a50"))
	c.draw_circle(Vector2.ZERO, 17.0, Color("4a3d38"))
	c.draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 24, Color("15121a"), 8.0)
	c.draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 24, Color("9aa2ac"), 4.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not on:      # от цепи в полу осталось два звена
		_chain(c, o + Vector2(8, 0), o + Vector2(40, 12), 2.0, 34.0, false)
	var neck: Vector2 = e.pos + Vector2(0, -22.0 - lift(F)) + Vector2.from_angle(e.face) * 10.0
	if F["over"] != "":
		neck = e.pos + Vector2(0, -8)
	if on:
		var far: float = neck.distance_to(o)
		var sag: float = clampf((LEASH - e.pos.distance_to(o)) * 0.22, 0.0, 34.0)
		var hot: bool = F["step"] == "gd_sweep" and F["st"] < SWEEP_WIND + SWEEP
		_chain(c, o, neck, sag, far, hot)


static func _chain(c: CanvasItem, a: Vector2, b: Vector2, sag: float, far: float, hot: bool) -> void:
	var n := maxi(3, int(far / 9.0))
	var last := a
	for i in n:
		var u := float(i + 1) / n
		var p := a.lerp(b, u) + Vector2(0, sin(u * PI) * sag)
		var d := (p - last).normalized()
		var thin := i % 2 == 0
		c.draw_line(last - d * 2.0, p + d * 2.0, Color("15121a"), 9.0 if thin else 6.0)
		c.draw_line(last, p, Color("ffb46a") if hot else (Color("aab2bc") if thin else Color("6e747e")), 5.0 if thin else 2.5)
		last = p


# верхняя челюсть поверх вора: тот же кусок кадра зверя ещё раз, чтобы тело было зажато в пасти, а не лежало на голове
static func _jaws(g, e, st: float, look: Vector2, mod: Color) -> void:
	var Mob = preload("res://mob3d.gd")
	var t: Texture2D = Mob.strip("hound", "worry")
	if t == null:
		return
	var size: Array = Mob.SIZE["hound"]
	var w: int = size[0]
	var h: int = size[1]
	var face: Array = preload("res://pix.gd").Thief.facing(look)
	var flip: bool = face[1]
	var row: int = Mob.DIRS.find(face[0])
	var i := int(st * 16.0) % (t.get_width() / w)
	var full := Rect2(roundf(e.pos.x - w * 0.75), roundf(e.pos.y + 4.0 - (h - int(size[2]) + 4) * 1.5), w * 1.5, h * 1.5)
	var m := mouth(e, st)
	var back := -1.0 if cos(e.face) >= 0.0 else 1.0      # в какую сторону от пасти голова
	var x0 := minf(m.x + back * 30.0, m.x - back * 9.0)
	var part := Rect2(x0, m.y - 27.0, 39.0, 27.0)
	var sx := (full.end.x - part.end.x if flip else part.position.x - full.position.x) / 1.5
	var src := Rect2(i * w + sx, row * h + (part.position.y - full.position.y) / 1.5, part.size.x / 1.5, part.size.y / 1.5)
	if flip:
		part.size.x = -part.size.x
	g.world.draw_texture_rect_region(t, part, src, mod)
