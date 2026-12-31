extends RefCounted
# Что делает друг, кроме ударов, прыжков и шага: движение, его кадр и вещь в руках. Едет в каждой позе (net.gd), 8 байт.
# Движение берётся там же, где его берёт рисование своего вора: game.gd _hero_pose. Снял новое движение, вписал его туда — друг его увидит.
# Новая вещь в руках: дать ей имя в things() и вернуть её из _held(). Подробно: docs/NET.md, «Движения и вещи друга».
const Grips := preload("res://art/hero/grips.gd")
const Meals := preload("res://meals.gd")
const LOCAL := ["idle", "breathe", "crouch", "stride", "prowl", "die", "port", "port_low", "whirl"]      # это друг рисует сам по битам позы
const LOAD := ["reload", "span", "prime"]
const FULL := 0.6                                                           # полный замах, как hero.charge
# что ещё видно со стороны
enum Flag {SMOOTH = 1, CARRY = 2, SEATED = 4, WATER = 8, SMELL = 16, STINK = 32, WET = 64, NUMB = 128, PARRY = 256, HOOK = 512}

var net
static var _moves: Array = []
static var _things: Array = []


func _init(n) -> void:
	net = n


# номер движения: место имени в таблице ладоней. Таблица у обоих одна: её отпечаток сверяется при входе (mark)
static func moves() -> Array:
	if _moves.is_empty():
		_moves = Grips.HAND.keys()
		_moves.sort()
		_moves.push_front("")
	return _moves


# номер вещи: еда и всё, что лежит на прилавках. Ноль — руки пусты
static func things(g) -> Array:
	if _things.is_empty():
		var all := {}
		for id in Meals.HOW.keys() + g.GOODS.keys():
			all[id] = true
		_things = all.keys()
		_things.sort()
		_things.push_front("")
	return _things


static func mark(g) -> int:
	return var_to_str([moves(), things(g)]).hash()


# ---------- письмо ----------

# [что, сколько съедено или сделано: 0..1, несёт ли на виду]
func _held(g) -> Array:
	var h = g.hero
	if Meals.on():
		return [Meals.now["id"], Meals.now["t"] / Meals.now["total"], false]
	if g.Bath.soak >= 0.0:
		return ["", clampf(g.Bath.soak / g.Bath.SOAK, 0.0, 1.0), false]
	if h.carry != null:
		return [String(h.carry["id"]), 0.0, true]
	return ["", 0.0, false]


func write(g, s: StreamPeerBuffer) -> void:
	var h = g.hero
	var act := ["", 0]
	if (h.atk_t <= 0.0 or h.kick_t > 0.0 or h.td_t > 0.0 or h.hurt_t > 0.0) and h.roll_t <= 0.0 and not h.dead:
		act = g._hero_pose(g._hero_style())
	var name := String(act[0]).trim_prefix("smooth_")
	var hand := _held(g)
	var bits := 0
	for q in [[String(act[0]).begins_with("smooth_"), Flag.SMOOTH], [hand[2], Flag.CARRY], [Meals.seated(), Flag.SEATED], [g.Bath.on and g.Bath.soak >= 0.0, Flag.WATER],
			[g.Wash.smell(g) == 1, Flag.SMELL], [g.Wash.smell(g) == 2, Flag.STINK], [h.wet_t > 0.0 or g.Chill.drip() > 0.2, Flag.WET], [h.numb_t > 0.0, Flag.NUMB], [h.parried, Flag.PARRY], [h.hooked_enemy != null, Flag.HOOK]]:
		if q[0]:
			bits |= int(q[1])
	s.put_u8(0 if name in LOCAL else maxi(0, moves().find(name)))
	s.put_u8(clampi(int(act[1]), 0, 255))
	s.put_u16(bits)
	s.put_u16(maxi(0, things(g).find(hand[0])))
	s.put_u8(clampi(roundi(float(hand[1]) * 255.0), 0, 255))
	s.put_u8(clampi(roundi(h.charge / FULL * 255.0), 0, 255))
	net.ropes.write(h, s)


# прочесть и проверить; пусто — письмо испорчено
func read(g, l) -> Dictionary:
	var q := {"n": l.u8(), "frame": l.u8(), "bits": l.u16(), "thing": l.u16(), "part": l.u8() / 255.0, "charge": l.u8() / 255.0 * FULL, "rope": net.ropes.read(l)}
	return q if l.ok and q["n"] < moves().size() and q["thing"] < things(g).size() else {}


# разложить по другу: движение и вещь в h.show, остальному коду вора хватает прежних полей
func put(g, h, got: Dictionary) -> void:
	var frame: int = got["frame"]
	var bits: int = got["bits"]
	var move: String = moves()[got["n"]]
	var was: Dictionary = h.show
	var q := {"move": move, "smooth": bits & Flag.SMOOTH != 0, "sent": frame, "frame": float(frame), "rate": 0.0, "age": 0.0,
		"thing": things(g)[got["thing"]], "part": got["part"], "carry": bits & Flag.CARRY != 0, "seated": bits & Flag.SEATED != 0, "water": bits & Flag.WATER != 0,
		"smell": 2 if bits & Flag.STINK else (1 if bits & Flag.SMELL else 0)}
	if move != "" and was.get("move", "") == move:
		# между письмами кадр идёт сам, с той же скоростью, и назад не дёргается
		var step: int = frame - int(was["sent"])
		if step == 0:
			q["rate"] = was["rate"] if was["age"] < 0.12 else 0.0
			q["age"] = was["age"]
		elif step > 0 and step < 12 and was["age"] > 0.0:
			q["rate"] = minf(step / maxf(0.02, was["age"]), 100.0)
		if step >= 0 and was["frame"] > frame and was["frame"] < frame + 6.0:
			q["frame"] = was["frame"]
	if was.has("look"):
		q["look"] = was["look"]
	h.show = q
	net.ropes.put(h, got["rope"])
	h.kick_t = 0.1 if move == "kick" else 0.0
	h.td_t = 0.1 if move == "takedown" else 0.0
	h.charge = got["charge"]
	h.atk_cd = 1.0 if move in LOAD else 0.0
	h.parried = bits & Flag.PARRY != 0
	h.hooked_enemy = _hooked(g, h) if bits & Flag.HOOK else null
	h.wet_t = 1.0 if bits & Flag.WET else 0.0
	h.numb_t = 0.1 if bits & Flag.NUMB else 0.0
	h.carry = {"id": q["thing"], "m": null} if q["carry"] and g.GOODS.has(q["thing"]) else null


# кого друг тянет серпом: ближайший перед ним
func _hooked(g, h):
	var best = null
	for e in g.enemies:
		if not e.dead and e.pos.distance_to(h.pos) < 190.0 and absf(angle_difference(h.face, h.pos.angle_to_point(e.pos))) < 0.9 and (best == null or e.pos.distance_to(h.pos) < best.pos.distance_to(h.pos)):
			best = e
	return best


# ---------- друг ----------

func tick(h, dt: float) -> void:
	var q: Dictionary = h.show
	if q.is_empty():
		return
	q["age"] += dt
	q["frame"] = maxf(q["frame"], minf(q["frame"] + q["rate"] * dt, float(q["sent"]) + q["rate"] * 0.08))


# сейчас вместо своих правил показываем присланное
func rules(h) -> bool:
	return h.show.get("move", "") != "" and h.roll_t <= 0.0 and not h.dead and h.faint_t <= 0.0 and h.cover_t <= 0.0


func pose(h) -> Array:
	var f := int(h.show["frame"])
	return ["smooth_" + h.show["move"], mini(f, 24)] if h.show["smooth"] else [h.show["move"], f]


# доля перезарядки друга: она же кадр движения
func phase(h) -> float:
	return clampf(float(h.show.get("frame", 24.0)) / 24.0, 0.0, 1.0) if h.show.get("move", "") in LOAD else 1.0


# что вор ест: [еда, сколько съедено] или пусто. Годится и для своего, и для друга
func dish(g) -> Array:
	if not net.swapped:
		return [Meals.now["id"], Meals.now["t"] / Meals.now["total"]] if Meals.on() else []
	var q: Dictionary = g.hero.show
	return [q["thing"], q["part"]] if Meals.HOW.has(q.get("thing", "")) else []
