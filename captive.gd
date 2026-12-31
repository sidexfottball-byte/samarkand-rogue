extends RefCounted
# Бой со зверем за железной дверью (в сюжете это заколдованный отец вора). Зовёт bosses.gd, картинки: tools/blender/captive.py.
#   лапы    серия из трёх, один взмах обманный: лапа повисает, красного нет, и бьёт позже
#   прыжок  круг на полу там, где стоял вор, потом туша сверху
#   цепь    по кругу вокруг себя, её можно перепрыгнуть; только пока цепь цела
#   рывок   после половины жизни, на четырёх; врезался в стену или столб — оглушён
#   отпор   пока он отдыхает, больше четырёх ударов подряд не терпит: вырастает и бьёт вокруг себя
# Прыжок и рывок снимают два сердца, целится он туда, куда вор бежит.
# На половине жизни рвёт цепь и становится быстрее. Дважды за бой замирает: в эти секунды его бить выгоднее всего.
const SAY := ["Нет…", "Не надо…", "Уходи…", "Я не хочу…"]      # слова «сын» здесь нет: вор узнаёт отца только после боя
const HP := 135
const STILL_AT := [0.76, 0.24]      # на какой доле жизни замирает
const STILL := 2.4
const PAW := 0.5              # замах лапой
const HANG := 0.55            # сколько висит обманная лапа, прежде чем станет видно, куда бьёт
const CROUCH := 0.5
const SHRUG := 0.42
const PATIENT := 4
const AIR := 0.6
const FALL_R := 124.0
const WIND := 0.65            # замах цепью
const CHAIN_R := 208.0
const AIM := 0.5
const RUN := 0.62
const TEAR := 1.7
const HARD := 2              # сердец за прыжок и рывок


static func think(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var fast: bool = F["phase"] > 1
	var was: Vector2 = F.get("saw", g.hero.pos)
	F["saw"] = g.hero.pos
	if was.distance_to(g.hero.pos) < 20.0:
		F["runs"] = (F.get("runs", Vector2.ZERO) as Vector2).lerp((g.hero.pos - was) / maxf(dt, 0.001), minf(1.0, dt * 8.0))
	if F["step"] != "rest":
		F["took"] = 0
	match F["step"]:
		"walk":
			var n: int = F.get("froze", 0)
			if n < STILL_AT.size() and float(e.hp) / F["full"] <= STILL_AT[n]:
				F["froze"] = n + 1
				B._to("still")
				hush(g, e)
				return
			B._go(g, e, g.hero.pos, 172.0 if fast else 126.0, dt)
			var far := to.length()
			var d := to.normalized()
			if far < 150.0 and F["st"] > (0.2 if fast else 0.4):
				F["n"] += 1
				if not fast and F["n"] % 2 == 0:
					F["again"] = false
					_sweep(B, g, e)
				elif fast and F["n"] % 3 == 0:
					_crouch(B, g, e, 2)
				elif fast and F["n"] % 3 == 2:
					_aim(B, g, e, d)
				else:
					F["left"] = 4 if fast else 3
					F["fake"] = 1 + randi() % (F["left"] - 1)      # обманный любой, кроме первого
					_paw(B, g, e, d)
			elif far > 190.0 and F["st"] > (0.4 if fast else 0.6):
				F["n"] += 1
				if fast and F["n"] % 2 == 0:
					_aim(B, g, e, d)
				else:
					_crouch(B, g, e, 2 if fast else 1)
		"paw":
			e.windup = maxf(0.0, _wind(F) - F["st"])
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > _wind(F) + 0.17:
				_more(B, g, e, to)
		"feint":
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] < HANG:
				F["dir"] = (F["dir"] as Vector2).slerp(to.normalized(), minf(1.0, dt * 6.0)).normalized()      # висящая лапа ведёт вора
			elif not F.get("shown", false):
				F["shown"] = true
				_claw(B, g, e, F["dir"], 0.36)
			elif F["st"] > HANG + 0.36 + 0.17:
				_more(B, g, e, to)
		"crouch":
			e.face = lerp_angle(e.face, (F["land"] - e.pos).angle(), minf(1.0, dt * 12.0))
			if F["st"] > CROUCH:
				F["from"] = e.pos
				g.fx.crouch(g, e.pos)
				g._sfx("leap", e.pos, 0.0, 0.05)
				B._to("leap")
		"leap":
			var u := clampf(F["st"] / AIR, 0.0, 1.0)
			e.pos = (F["from"] as Vector2).lerp(F["land"], u)
			if u >= 1.0:
				B._to("land")
		"land":
			if F["st"] > 0.5:
				F["left"] -= 1
				if F["left"] > 0:
					_crouch(B, g, e, F["left"])
				else:
					B._rest(1.35)
		"chain":
			if F["st"] > WIND + 0.5:
				if not F.get("again", false):      # и сразу второй раз
					F["again"] = true
					_sweep(B, g, e)
				else:
					B._rest(1.35)
		"shrug":
			if F["st"] > SHRUG + 0.35:
				B._to("walk")
		"aim":
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > AIM:
				F["hit"] = false
				B._to("dash")
				B.Arcs.rush(g, e, "palace", F["dir"], RUN)
		"dash":
			var wall: bool = B._dash(g, e, F["dir"], 740.0, dt) and F["st"] > 0.06
			if wall:      # в стене не вязнет
				g.fx.crash(g, e.pos, F["dir"])
			if wall or F["st"] > RUN:
				B._rest(0.9)
		"still":
			if F["st"] > STILL:
				g.fx.roar(g, e.pos)
				g._sfx("roar", e.pos, 0.0)
				B._rest(0.85)
		"tear":
			if F["st"] > TEAR * 0.57 and not F.get("torn", false):
				torn(B, g, e)
			if F["st"] > TEAR:
				B._to("walk")
		_:
			B._to("walk")


static func _wind(F: Dictionary) -> float:
	return PAW if F["phase"] == 1 else 0.42


static func _sweep(B, g, e) -> void:
	B.mark(g, "circle", {"at": e.pos, "r": CHAIN_R, "max": WIND, "low": true, "cry": "chain", "done": func(m): _whip(B, g, e, m)})
	B._to("chain")


# удар по отдыхающему: терпит недолго
static func struck(B, g, e) -> void:
	var F: Dictionary = B.F
	if F["step"] != "rest" or F.get("far", false):
		return
	F["took"] = int(F.get("took", 0)) + 1
	if F["took"] <= PATIENT:
		return
	F["took"] = 0
	B.mark(g, "circle", {"at": e.pos, "r": 138.0, "max": SHRUG, "done": func(m): B._swing(g, e, Vector2.from_angle(e.face), m)})
	g._sfx("roar", e.pos, 0.0)
	B._to("shrug")


static func _paw(B, g, e, d: Vector2) -> void:
	B.F["dir"] = d
	if B.F["left"] == B.F["fake"]:
		B.F["shown"] = false
		B._to("feint")
		return
	_claw(B, g, e, d, _wind(B.F))
	B._to("paw")


static func _claw(B, g, e, d: Vector2, long: float) -> void:
	B.mark(g, "cone", {"at": e.pos, "dir": d, "len": 164.0, "half": 0.95, "max": long, "done": func(m): B._swing(g, e, d, m)})


# следующий взмах серии: вор отошёл — дотягивается шагом
static func _more(B, g, e, to: Vector2) -> void:
	B.F["left"] -= 1
	if B.F["left"] <= 0 or to.length() > 300.0:
		if B.F["phase"] > 1 and randi() % 2 == 0:      # без передышки прыгает следом
			_crouch(B, g, e, 1)
		else:
			B._rest(1.25)
		return
	e.pos = g._slide(e.pos, to.normalized() * clampf(to.length() - 90.0, 0.0, 46.0), 14.0)
	_paw(B, g, e, to.normalized())


static func _aim(B, g, e, d: Vector2) -> void:
	B.F["dir"] = d
	B.mark(g, "line", {"at": e.pos, "dir": d, "len": 440.0, "wide": 84.0, "max": AIM, "dmg": 0, "cry": "claws"})
	B._to("aim")


static func _crouch(B, g, e, times: int) -> void:
	var at: Vector2 = g.hero.pos + (B.F.get("runs", Vector2.ZERO) as Vector2).limit_length(240.0) * 0.45
	for k in 20:      # не в стену и не в столб
		if not g._blocked(at, 16.0) and g._prop_pen(at, 16.0) <= 0.0:
			break
		at = at.move_toward(g.hero.pos if k < 9 else e.pos, 16.0)
	B.F["land"] = at
	B.F["left"] = times
	B.mark(g, "circle", {"at": at, "r": FALL_R, "max": CROUCH + AIR, "dmg": HARD, "done": func(m): _thud(g, m)})
	B._to("crouch")


static func _thud(g, m: Dictionary) -> void:
	g.fx.land(g, m["at"], true)
	g._sfx("slam", m["at"], 2.0)


static func _whip(B, g, e, m: Dictionary) -> void:
	B._swing(g, e, Vector2.from_angle(e.face), m)
	g._sfx("whip", e.pos, 0.0)


# замер и держится за голову: чары на миг отпустили
static func hush(g, e) -> void:
	g._float(SAY[randi() % SAY.size()], e.pos + Vector2(-34, -190), Color("9fe8dc"))
	g._sfx("whine", e.pos, -4.0)


static func torn(B, g, e) -> void:
	B.F["torn"] = true
	B._dark(g, true)      # свет гаснет, видны трещины под его шкурой
	g._sfx("smash", e.pos, 0.0)
	g._sfx("roar", e.pos, 2.0)
	g.fx.roar(g, e.pos)
	g.fx.stones(e.pos + Vector2(0, -60), 16, Color("98a2b0"), 1.1)
	g.juice.sparks(e.pos + Vector2(0, -80), -PI / 2.0, 16, Color("ffd9a0"))
	g._float("Порвал цепь!", e.pos + Vector2(-60, -190), Color("ff9a6a"))


# эхо у второго игрока (net_boss.gd)
static func echo(B, g, e, step: String) -> void:
	match step:
		"still": hush(g, e)
		"dizzy": B._dizzy(g, e, B.F["rest"], "Врезался!")
		"dash": B.Arcs.rush(g, e, "palace", B.F["dir"], RUN)
		"leap": g._sfx("leap", e.pos, 0.0, 0.05)
		"land": g.fx.land(g, e.pos, true)
		"tear": g._sfx("chain", e.pos, 0.0)


# высота над полом
static func lift(F: Dictionary) -> float:
	return 190.0 * sin(PI * clampf(F["st"] / AIR, 0.0, 1.0)) if F["step"] == "leap" else 0.0


# движение и кадр: [имя, кадр, по кругу]
static func pose(F: Dictionary, e, st: float, t: float) -> Array:
	if F["over"] != "":
		return ["fallx", int(st * 8.0), false]
	var x := "x" if F["phase"] > 1 else ""
	var arm: String = ("pawl" if int(F.get("left", 0)) % 2 == 0 else "paw") + x      # правая, левая, правая
	match F["step"]:
		"paw": return [arm, mini(3, int(st / _wind(F) * 5.0)) if st < _wind(F) else 4 + int((st - _wind(F)) * 9.0), false]
		"feint":
			if st < HANG + 0.36:
				return [arm, mini(2, int(st * 9.0)) if st < 0.3 else 2 + int(t * 14.0) % 2, false]
			return [arm, 4 + int((st - HANG - 0.36) * 9.0), false]
		"crouch": return ["crouch" + x, mini(3, int(st * 9.0)) if st < 0.33 else 2 + int(t * 12.0) % 2, false]
		"leap": return ["leap" + x, mini(3, int(st / AIR * 4.0)), false]
		"land": return ["land" + x, int(st * 10.0), false]
		"chain": return ["chain", mini(3, int(st / WIND * 5.0)) if st < WIND else 4 + int((st - WIND) * 17.0), false] if x == "" else ["idlex", int(t * 6.0), true]
		"aim": return ["crouch" + x, 1 + int(st * 14.0) % 3, false]
		"dash": return ["runx", int(st * 18.0), true]
		"shrug": return ["roar" + x, mini(9, int(st / SHRUG * 5.0)), false]
		"still": return ["still" + x, int(st * 11.0), true]
		"dizzy": return ["dizzy" + x, int(st * 7.0), true]
		"tear": return ["tear", int(st / TEAR * 14.0), false]
	if e.moving:
		return ["walk" + x, int(t * (15.0 if x != "" else 11.0)), true]
	return ["idle" + x, int(t * 6.0), true]
