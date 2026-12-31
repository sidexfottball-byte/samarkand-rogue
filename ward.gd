extends RefCounted
# Блок: держишь ПКМ, и оружие встаёт поперёк. Держит удары и стрелы спереди, со стороны курсора.
# С бегом по стене (walls.gd) кнопка одна, а спорить им не о чем: курсор на враге — блок, врага там нет и вор бежит — стена.
# Поднял в самый миг удара — отбил: сил не стоит, враг открыт, следующий удар вора сильнее.
# Каждый удар в блок отнимает силы. Кончились — блок пробит. Клинки и древки держат крепко, лук, ружья и праща слабее, щит крепче всех.
const Pix := preload("res://pix.gd")
const Feats := preload("res://feats.gd")
const Combos := preload("res://combos.gd")
const SKIN := Color("e6a16c")
const WIDE := 1.15             # раствор блока в каждую сторону от взгляда
const SIGHT := 330.0           # дальше враг ещё не повод поднимать оружие
const JUST := 0.18             # столько после нажатия удар отбивается начисто
const AGAIN := 0.35            # частыми нажатиями чистый отбив не поймать
const BROKEN := 1.4
const REVENGE := 0.9
const COST := {"shield": 0.12, "staff": 0.2, "halberd": 0.2, "spear": 0.22, "my_spear": 0.22, "warhammer": 0.22, "bow": 0.45, "crossbow": 0.4, "matchlock": 0.4, "scatter": 0.4, "sling": 0.5, "whip": 0.45, "zulfikar": 0.14, "war_fan": 0.16, "chakra": 0.3, "throwing": 0.45, "fire_pot": 0.5, "blowpipe": 0.45, "orlat": 0.18, "gurz": 0.2, "akinak": 0.36, "fist": 0.5}
# как держит: [угол сбоку, угол лицом к нам и спиной, где ладонь на древке]. Меньше нуля — остриё вверх
const HOLD := {
	"spear": [-1.2, -0.42, 17.0], "my_spear": [-1.2, -0.42, 17.0], "staff": [-1.2, -0.36, 15.0], "halberd": [-1.15, -0.42, 12.0], "warhammer": [-1.15, -0.5, 8.0],
	"shield": [0.0, 0.0, -1.0], "bow": [0.0, -0.3, -1.0], "crossbow": [-1.0, -0.4, 8.0], "matchlock": [-1.05, -0.4, 9.0], "scatter": [-1.05, -0.4, 6.0],
}
const FAR := {"spear": 16.0, "my_spear": 16.0, "staff": 16.0, "halberd": 17.0, "warhammer": 13.0, "crossbow": 12.0, "matchlock": 15.0, "scatter": 12.0}      # вторая ладонь на древке
const SOFT := ["whip", "flail", "kisten", "sling"]      # натягивает между руками


static func weapon(g) -> String:
	return "fist" if g.Javelin.bare(g.hero) else Feats.id(g)


static func cost(g) -> float:
	return float(COST.get(weapon(g), 0.25)) * (1.0 - 0.2 * g._up("guard"))


# руки свободны и можно закрыться
static func can(g) -> bool:
	var h = g.hero
	return h.ward_lock <= 0.0 and h.roll_t <= 0.0 and h.atk_t <= 0.0 and h.kick_t <= 0.0 and h.td_t <= 0.0 and h.numb_t <= 0.0 and h.faint_t <= 0.0 and h.cover_t <= 0.0 and h.eat_t <= 0.0 \
		and h.chain_t <= 0.0 and h.charge <= 0.06 and h.dash.is_empty() and h.pounce.is_empty() and h.hurl.is_empty() and not h.throwing and h.steal == null and h.pick == null and h.trade == null \
		and h.hide == null and h.rope == null and h.ride == null and h.carry == null and g.hero_drag == null and not h.dead and not g.houses.bare()


# блок сейчас держит
static func up(g) -> bool:
	return g.hero.ward_on and can(g)


# видно ли блок: у друга по сети смотрим на присланное движение
static func shown(g) -> bool:
	var h = g.hero
	if g.net.swapped:
		return h.show.get("move", "") == "brace" and h.atk_t <= 0.0 and h.roll_t <= 0.0 and not h.dead
	return up(g)


# враг или стрела со стороны курсора
static func danger(g) -> bool:
	var h = g.hero
	var aim: float = (g.inp["aim"] - h.pos).angle()
	for e in g.enemies:
		if e.dead or e.stun > 0.6 or g._is_civ(e) or not (e.state == "chase" or e.windup > 0.0 or e.swing > 0.0 or e.job.has("brain") or e.job.has("bossy")):
			continue
		var to: Vector2 = e.pos - h.pos
		if to.length() < SIGHT and (to.length() < 30.0 or absf(angle_difference(aim, to.angle())) < WIDE):
			return true
	for p in g.projs:
		if not p["own"] in ["hero", "friend"] and p["life"] > 0.0:
			var to: Vector2 = p["pos"] - h.pos
			if to.length() < SIGHT and (p["vel"] as Vector2).dot(to) < 0.0 and absf(angle_difference(aim, to.angle())) < WIDE:
				return true
	return false


# убегает от врага вдоль самой стены: кнопка нужна ногам. Поднятый блок так не сбить, и в упор тоже
static func _escape(g) -> bool:
	var h = g.hero
	var mv: Vector2 = g.inp["move"]
	if h.ward_on or mv.length() < 0.1 or mv.normalized().dot(h.pos.direction_to(g.inp["aim"])) > -0.35:
		return false
	var w: Dictionary = g.Leaps.Walls.near(g, mv)
	return not w.is_empty() and w["t"] != Vector2.ZERO and not g.enemies.any(func(e): return not e.dead and e.windup > 0.0 and e.pos.distance_to(h.pos) < 150.0)


# каждый кадр, что бы вор ни делал: силы, отсчёты
static func cool(g, dt: float) -> void:
	var h = g.hero
	h.ward_lock = maxf(0.0, h.ward_lock - dt)
	h.ward_jolt = maxf(0.0, h.ward_jolt - dt)
	h.ward_rev = maxf(0.0, h.ward_rev - dt)
	h.ward_gap += dt
	h.ward_seen = maxf(0.0, h.ward_seen - dt)
	h.ward_t += dt
	if g.inp.get("throw", false):      # чистый отбив считаем от самого нажатия
		h.ward_t = 0.0 if h.ward_gap > AGAIN else 9.0
		h.ward_gap = 0.0
	if not up(g):
		h.ward = minf(1.0, h.ward + dt / 2.4)
	if not g.inp.get("wall", false):
		_lower(h)
		h.ward_seen = 0.0      # отпустил — про врага забыл: следующее нажатие решает заново
		h.ward_mute = false


static func _lower(h) -> void:
	h.ward_on = false


# до ударов и бега по стене: поднять, держать, опустить
static func tick(g, dt: float) -> void:
	var h = g.hero
	if not g.inp["attack"]:
		h.ward_mute = false
	if not g.inp.get("wall", false):
		return
	var foe := danger(g) and not _escape(g)
	if foe:
		h.ward_seen = 0.35
		h.grip = true          # рядом враг: кнопка про бой, даже если нажата ещё в перекате
	if not h.grip:
		return
	# ПКМ нажата позже ЛКМ: замах бросаем и закрываемся
	if g.inp["throw"] and foe and h.charge > 0.0 and h.atk_t <= 0.0:
		h.charge = 0.0
		h.primed = false
		h.ward_mute = true
	if h.ward_mute:
		g.inp["attack"] = false
		g.inp["left_click"] = false
	# удар уже прошёл: из остатка маха можно уйти в блок
	if g.inp["throw"] and foe and h.atk_t > 0.0 and h.atk_hit and h.feat == "" and h.atk_t < h.atk_dur * 0.4:
		h.atk_t = 0.0
	var want: bool = can(g) and (h.ward_seen > 0.0 or g.inp["move"].length() < 0.1)
	if not want:
		_lower(h)
		return
	if not h.ward_on:
		h.ward_on = true
		h.ward_up = 0.0
		g._sfx("sw_light", null, -12.0, 0.1)
	h.ward_up += dt
	h.face = (g.inp["aim"] - h.pos).angle()


static func drag(g) -> float:
	return 0.55 if up(g) else 1.0


static func covers(g, from: Vector2) -> bool:
	var h = g.hero
	return up(g) and (from.distance_to(h.pos) < 4.0 or absf(angle_difference(h.face, (from - h.pos).angle())) < WIDE + (0.25 if weapon(g) == "shield" else 0.0))


# удар пришёл. Возвращает, сколько прошло сквозь блок
static func meet(g, dmg: int, from: Vector2) -> int:
	if not covers(g, from):
		return dmg
	var h = g.hero
	var at: Vector2 = h.pos + Vector2.from_angle(h.face) * 26.0 + Vector2.UP * 40.0
	var foe = null
	for e in g.enemies:
		if not e.dead and e.pos.distance_to(from) < 6.0:
			foe = e
	var big: bool = foe != null and (foe.job.get("big", false) or foe.job.has("bossy"))
	h.inv_t = maxf(h.inv_t, 0.22)
	h.ward_jolt = 0.16
	if h.ward_t <= JUST + 0.05 * g._up("just"):
		h.ward_rev = REVENGE
		h.inv_t = maxf(h.inv_t, 0.3)
		h.ward = minf(1.0, h.ward + 0.2)
		g._clash(at, h.face)
		g._float("Отбил!", h.pos + Vector2(-26, -104), Color("ffe199"))
		if foe != null and not big and not g._is_civ(foe):
			foe.stun = maxf(foe.stun, 0.8)
			foe.windup = 0.0
			foe.swing = 0.0
			foe.kb = h.pos.direction_to(foe.pos) * 130.0
		return 0
	h.ward -= cost(g) * (1.0 if dmg < 2 else 2.2)
	h.kb = from.direction_to(h.pos) * (110.0 if dmg < 2 else 260.0)
	g._sfx("block", null)
	g.fx.block(at, h.face)
	g.juice.sparks(at, h.face, 8)
	g.shake = maxf(g.shake, 0.15 if dmg < 2 else 0.4)
	if h.ward <= 0.0:
		h.ward = 0.0
		h.ward_lock = BROKEN
		_lower(h)
		g._sfx("clash", null, 0.0)
		g.juice.star(at, 40.0, Color("ff9a80"))
		g._float("Блок пробит!", h.pos + Vector2(-54, -104), Color("ff9a80"))
	return maxi(0, dmg - 2)


# ответный удар после чистого отбива
static func sharp(g, dmg: int) -> int:
	if g.hero.ward_rev <= 0.0:
		return dmg
	g.hero.ward_rev = 0.0
	return dmg + 1


# ---------- вид ----------

static func pose(h) -> Array:
	var f := lerpf(2.0, 8.0, smoothstep(0.0, 0.09, h.ward_up))
	return ["smooth_brace", roundi(f - 3.0 * h.ward_jolt / 0.16)]


static func draw(g) -> void:
	var h = g.hero
	var c: CanvasItem = g.world
	var w := weapon(g)
	var hand: Vector2 = g._hand(g.hero_look[0], g.hero_look[1], g.hero_look[2], g.hero_look[3], h.pos)
	if w == "fist":
		return
	var df: Array = Pix.Thief.facing(Vector2.from_angle(h.face))
	var aside: bool = df[0] == "right"
	var way := -1.0 if df[1] else 1.0
	var spr := String(g._weapon_def()["spr"])
	var q: Array = HOLD.get(w, [-1.15, -0.62, -1.0])
	var a: float = q[0] if aside else (lerpf(q[0], q[1], 0.6) if df[0] in ["se", "ne"] else q[1])
	a += 0.16 * h.ward_jolt / 0.16 * sin(h.ward_jolt * 90.0)
	a = a if way > 0.0 else PI - a
	hand += Vector2.from_angle(h.face) * (4.0 if aside else 1.0)
	if w in SOFT:
		var to: Vector2 = Feats.Art.other(g, hand)          # ремень и цепь натянуты до второй ладони
		match w:
			"sling": Feats.Art.rope(c, Feats.Art.curve(func(u: float) -> Vector2: return hand.lerp(to, u), 34.0), 3.0, 3.0, Feats.Art.LEATHER)
			"whip":
				Pix.held(c, w, hand, a)
				Feats.Art.rope(c, Feats.Art.curve(func(u: float) -> Vector2: return hand.lerp(to, u), 34.0), 4.5, 3.0, Feats.Art.LEATHER)
			_:
				Pix.held(c, w, hand, a)
				var end := hand + Vector2.from_angle(a) * (27.0 if w == "flail" else 13.0)
				if w == "flail":
					to = end + Vector2.from_angle(a) * 13.0
				Feats.Art.chain(c, end, to, 0.0)
				Feats.Art._head(c, w, to, a if w == "flail" else PI / 2.0)
		Pix.fist(c, hand, SKIN)
		if h.torch != 2 and w != "flail":
			Pix.fist(c, to, SKIN)
	elif w in Feats.Art.BOTH:
		# накрест
		if h.torch != 2:
			Pix.held(c, spr, hand + Vector2(way * (6.0 if aside else 15.0), 5.0), (-1.9 if way > 0.0 else PI + 1.9))
		Pix.held(c, spr, hand, a)
	else:
		if spr == "bow":
			a = h.face
			hand.y += 9.0 * absf(sin(h.face))      # лицо не закрывает
		Pix.held(c, spr, hand, a, SKIN, float(q[2]))
		if FAR.has(w) and h.torch != 2:
			Pix.fist(c, hand + Vector2.from_angle(a) * float(FAR[w]), SKIN)
	h.tip = Pix.tip


# силы блока у ног: видно, только когда их убыло
static func bar(g) -> void:
	var h = g.hero
	if g.net.swapped or h.dead or h.ward >= 1.0 or not (up(g) or h.ward_lock > 0.0 or h.ward < 0.75):
		return
	var at: Vector2 = h.pos + Vector2(-20, 11)
	g.world.draw_rect(Rect2(at, Vector2(40, 4)), Color("281d2a"))
	g.world.draw_rect(Rect2(at, Vector2(40.0 * h.ward, 4)), Color("e0584a") if h.ward_lock > 0.0 or h.ward < 0.3 else Color("a8d4f4"))