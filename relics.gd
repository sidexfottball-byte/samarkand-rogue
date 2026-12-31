extends RefCounted
# Древнее оружие (31.12): пять вещей, каждая лежит в одном месте и находится один раз за игру.
# Найденное сразу своё (KITS, "relic"): висит на стойке логова, тупится и точится, как всё своё. Купить, сковать, продать и расплавить нельзя.
# Удары в combos.gd и feats.gd, цифры в WEAPONS (game.gd) и mettle.gd, здесь повадки, облик супера и сами находки.
# Рисунок: tools/blender/arms.py, движения вора: moves.py. Проверка: tools/relics_test.gd
const Pix := preload("res://pix.gd")
const LIST := {
	"akinak": {"where": "Сундук в ходах под Трущобами", "say": "Акинак, короткий степной меч. Колет быстро, третий укол проходит сквозь щит и доспех."},
	"orlat": {"where": "Утёс над Сиабом", "say": "Меч Орлата, в две руки. Держи кнопку, отпусти: выпад сквозь весь строй."},
	"mahayra": {"where": "Дно озера Сиаба", "say": "Махайра, кривой клинок. Рубит сверху и выбивает оружие из рук."},
	"gurz": {"where": "За победу над дэвом", "say": "Бычий гурз. Тяжёлый и медленный, третий удар поддевает рогами."},
	"baktra": {"where": "За победу над рыцарем", "say": "Топор Бактрии. Бьёт лезвием, потом обухом и срывает щит."},
}
const PRIZE := {"dev": "gurz", "knight": "baktra"}      # хозяин яруса -> что остаётся после первой победы
const CHEST := "slums"                                   # в большом сундуке этого лаза лежит акинак
const CLIFF := Vector2(48.0, 7.3)                        # меч торчит из расщелины: на утёс ведёт только крюк
const LAKE := Vector2(29.4, 50.6)                        # махайра на дне
const GLOW := Color("ffe0a0")
const TOSS := 0.62

static var found := {}
static var sent := []                 # гость нашёл, хозяин ещё не ответил
static var jabs := []                 # уколы вдогонку: [через сколько, враг, урон]


static func data() -> Array:
	return found.keys()


static func restore(d) -> void:
	found = {}
	sent = []
	jabs = []
	if d is Array:
		for id in d:
			if LIST.has(str(id)):
				found[str(id)] = true


# ---------- находки ----------

# в чужом городе смотрим на чужую стойку: своё сохранение гостя не меняется
static func got(g, id: String) -> bool:
	return id in g.kits_own if g.foreign else found.has(id)


static func waits(g, key: String) -> bool:
	return key == CHEST and not got(g, "akinak")


# вещь в руки. Второй раз не даётся никогда, даже если первую отобрали
static func take(g, id: String, before := "") -> bool:
	if got(g, id):
		return false
	_own(g, id)
	g.kit = id
	if g.foreign:
		sent.append(id)
		g.net.den._ask(g.net.den.Ask.RELIC, LIST.keys().find(id))
	g._sfx("good", null, 0.0)
	g._float(g.KITS[id]["name"] + "!", g.hero.pos + Vector2(-56, -124 if before == "" else -152), GLOW)
	g._say("%s Прежнее оружие ждёт на стойке в логове." % LIST[id]["say"] if before == "" else "%s Там же акинак: третий укол проходит сквозь щит." % before, 9.0)
	g.juice.star(g.hero.pos + Vector2(0, -56), 64.0, GLOW)
	g._save()
	return true


static func _own(g, id: String) -> void:
	if not g.foreign:
		found[id] = true
	if not id in g.kits_own:
		g.kits_own.append(id)
	g.Mettle.mend(g.KITS[id]["wid"])


# друг нашёл в твоём городе: вещь идёт в общее логово
static func brought(g, n: int) -> bool:
	if n >= LIST.size():
		return false
	var id: String = LIST.keys()[n]
	if not found.has(id):
		_own(g, id)
		g.net.den._news(g, "%s нашёл: %s. Теперь на стойке в логове." % [g.net.friend_name, low(g, id)])
	return true


# имя посреди строки: меч Орлата, а не меч орлата
static func low(g, id: String) -> String:
	var s: String = g.KITS[id]["name"]
	return s[0].to_lower() + s.substr(1)


# победа над хозяином яруса: оружие остаётся лежать у его клада, пока не возьмут
static func won(g, boss: String, c: Vector2) -> void:
	var id: String = PRIZE.get(boss, "")
	if id != "" and not got(g, id):
		lay(g, id, c + Vector2(3.0, -1.0))


# воткнуто в землю или в камень. u — клетка
static func lay(g, id: String, u: Vector2) -> Dictionary:
	var p: Dictionary = g.Places._use(g, "relic", u.x, u.y, [], "Взять: " + low(g, id), func(gm, q):
		q["kind"] = "deco"
		take(gm, id))
	p["draw"] = func(c, q):
		if not got(g, id):
			_stuck(g, c, id, q["pos"])
	p["glow"] = func(): return [p["pos"] + Vector2(0, -30), 170.0, 0.8, Color(1.0, 0.86, 0.55)] if not got(g, id) else []
	return p


static func _stuck(g, c: CanvasItem, id: String, at: Vector2) -> void:
	Pix.shadow(c, at + Vector2(0, -2), 17.0, 0.45)
	# тупое стоит на оголовке, острое воткнуто остриём
	var up: bool = id in ["gurz", "baktra"]
	Pix.piece(c, id, at + Vector2(0, -12 if up else -40), -PI / 2.0 + 0.2 if up else PI / 2.0 - 0.14)
	for q in [[-10, 0, 9], [8, 1, 8], [-1, 4, 10]]:
		c.draw_circle(at + Vector2(q[0], q[1] - 3), q[2] + 2.0, Color("2a2230"))
		c.draw_circle(at + Vector2(q[0], q[1] - 3), q[2], Color("6f665e"))
		c.draw_circle(at + Vector2(q[0] - 2, q[1] - 6), q[2] * 0.5, Color("938a7e"))
	glint(g, c, at + Vector2(6, -52))


static func glint(g, c: CanvasItem, at: Vector2) -> void:
	var k := pow(maxf(0.0, sin(g.time * 2.4)), 6.0)
	if k > 0.05:
		var r := 13.0 * k
		c.draw_line(at - Vector2(r, 0), at + Vector2(r, 0), Color(1, 0.97, 0.8, k), 3.0)
		c.draw_line(at - Vector2(0, r), at + Vector2(0, r), Color(1, 0.97, 0.8, k), 3.0)


# ---------- Сиаб ----------

static func siab_build(g) -> void:
	if not got(g, "orlat"):
		lay(g, "orlat", Vector2(g.houses.plan.vault_at) + CLIFF)


static func lake(g) -> Vector2:
	return (Vector2(g.houses.plan.vault_at) + LAKE) * 48.0


# плывёт над блеском: подсказка. Нырнул рядом: рука нашла рукоять
static func siab_update(g, under: float) -> void:
	if got(g, "mahayra"):
		return
	var d: float = g.hero.pos.distance_to(lake(g))
	if under > 0.15 and d < 46.0:
		g.Siab._up(g)
		take(g, "mahayra")
	elif under <= 0.0 and d < 80.0 and not g.Siab.S["told"].has("glint"):
		g.Siab.S["told"]["glint"] = true
		g._say("На дне что-то блестит. Пробел: нырнуть.", 5.0)


static func siab_draw(g, c: CanvasItem) -> void:
	if got(g, "mahayra"):
		return
	var at := lake(g)
	if not g._in_view(at, 80):
		return
	# сквозь воду: клинок колышется и темнее
	var sway := sin(g.time * 1.7) * 2.0
	c.draw_set_transform(at + Vector2(sway, 0), 0.0, Vector2(1.0, 0.6))
	c.draw_circle(Vector2.ZERO, 34.0, Color(0.05, 0.16, 0.24, 0.35))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var was: Color = c.self_modulate
	Pix.piece(c, "mahayra", at + Vector2(-16 + sway, 4), -0.35)
	c.self_modulate = was
	c.draw_set_transform(at + Vector2(sway, 0), -0.35, Vector2(1.0, 0.42))
	c.draw_circle(Vector2.ZERO, 40.0, Color(0.16, 0.42, 0.52, 0.42))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	glint(g, c, at + Vector2(10, -8))


# ---------- повадки ударов ----------

# true — урон посчитан здесь
static func touch(g, w: String, e, dmg: int, dir: Vector2) -> bool:
	var h = g.hero
	var n: int = h.move_i if h.move != "" and h.move_w == w else 0
	var shut: bool = g._shield_blocks(e, dir)
	var civ: bool = g._is_civ(e)
	match w:
		"akinak":
			if n != 2:
				return false
			# третий: всем телом, щит и доспех не держат
			g.Feats.land(g, e, dmg, dir, {"over": true, "push": 200.0})
			if shut or e.type in ["shield", "watch"]:
				g._float("Сквозь щит!" if shut else "Сквозь доспех!", e.pos + Vector2(-46, -106), GLOW)
			return true
		"mahayra":
			if n != 2 or shut or civ:
				return false
			g._hurt_enemy(e, dmg, dir, 0.0)
			if not e.dead:
				g.Feats._disarm(g, e)
			return true
		"gurz":
			if n != 2 or civ:
				return false
			e.brk_t = maxf(e.brk_t, 2.5) if e.type == "shield" else e.brk_t
			g._hurt_enemy(e, dmg, dir, 0.0)
			toss(g, e, dir, 0.7)
			return true
		"baktra":
			if n != 1 or civ:
				return false
			# обухом: щит отлетает, без щита звенит в голове
			if shut:
				_unshield(g, e, dir, 6.0)
			g._hurt_enemy(e, dmg, dir, 0.0)
			if not e.dead:
				g.Copper.fool(g, e, 0.9)
				e.kb = dir * 220.0
			return true
	return false


static func _unshield(g, e, dir: Vector2, sec: float) -> void:
	if e.type != "shield":
		return
	e.brk_t = maxf(e.brk_t, sec)
	g._clash(e.pos + Vector2(0, -40) - dir * 16.0, dir.angle())
	g._float("Щит сорван!", e.pos + Vector2(-44, -104), GLOW)


# рогами вверх: подлетел, упал на спину. Боссов и подземных зверей не берёт, второй раз подряд тоже
static func toss(g, e, dir: Vector2, down: float) -> bool:
	if e.dead or not g.Copper.fool(g, e, TOSS + down):
		return false
	fly(e, TOSS)
	e.job["felled"] = TOSS + down
	e.kb = dir * 200.0
	return true


static func fly(e, sec: float) -> void:
	e.job["toss"] = [0.0, sec]


# на какой высоте летит
static func lift(e) -> float:
	var q: Array = e.job.get("toss", [])
	if q.is_empty():
		return 0.0
	var u: float = q[0] / q[1]
	return 74.0 * 4.0 * u * (1.0 - u)


# после супера. e — кого достали
static func after(g, w: String, e, dir: Vector2) -> void:
	if not LIST.has(w) or e == null or e.dead:
		return
	match w:
		"akinak":
			for i in 2:
				jabs.append([0.13 + 0.13 * i, e, 1 + i, false])
		"mahayra":
			if not g._is_civ(e):
				g.Feats._disarm(g, e, true)
		"gurz":
			if not g._is_civ(e):
				toss(g, e, dir, 1.0)
		"baktra":
			if not g._is_civ(e):
				_unshield(g, e, dir, 9.0)
				g.Copper.fool(g, e, 0.8)


static func tick(g, dt: float) -> void:
	var h = g.hero
	for q in jabs:
		q[0] -= dt
		if q[0] <= 0.05 and not q[3]:      # рука отдёрнулась и снова идёт вперёд
			q[3] = true
			h.atk_t = h.atk_dur * 0.72
			h.atk_cd = maxf(h.atk_cd, h.atk_t + 0.1)
		if q[0] <= 0.0 and not q[1].dead and not h.dead and q[1].pos.distance_to(h.pos) < 130.0:
			var dir: Vector2 = h.pos.direction_to(q[1].pos)
			g.fx.by = "pierce"
			g._hurt_enemy(q[1], int(q[2]) + g.smithy.edge(g), Vector2.ZERO, 0.0)
			g.fx.by = ""
			g._impact(0.025)
			h.kb = dir * 120.0
	jabs = jabs.filter(func(q): return q[0] > 0.0)
	for e in g.enemies:
		soar(g, e, dt)


static func soar(g, e, dt: float) -> void:
	if not e.job.has("toss"):
		return
	var q: Array = e.job["toss"]
	q[0] += dt
	if q[0] >= q[1] or e.dead:
		e.job.erase("toss")
		g.fx.ring_dust(e.pos, 8, 150.0, g.fx._dusty(g, e.pos))
		g._sfx("thud", e.pos, -2.0)


# ---------- облик супера ----------

# true — нарисовано здесь. Другу приходит то же самое (net_acts.gd, "one")
static func one_look(g, w: String, f: Dictionary, at: Vector2, e) -> bool:
	if not LIST.has(w):
		return false
	var h = g.hero
	var fx = g.fx
	var tint := Color(f["tint"])
	var dir := Vector2.from_angle(h.face)
	var a := dir.angle()
	var far := float(f["far"])
	var lean: float = g.Feats.Art.way(h)
	match w:
		"akinak":
			for i in 3:
				g.Feats.Art.later(0.13 * i, func():
					fx.smear.stab(g, h, w, far, a + (i - 1) * 0.10, 0.16, 28.0 + (i % 2) * 9.0)
					fx.lens(at + Vector2(0, -40) + dir * 14.0, a, 92.0 + 14.0 * i, 8.0 + i, tint, 0.15, 240.0)
					if i > 0:
						g._sfx("sw_light", null, 1.0, 0.12))
			g.juice.bump(dir, 5.0)
		"mahayra":
			fx.smear.chop(g, h, w, far, h.face, 2.0, 0.28)
			fx.lens(at + Vector2(0, -46), a + lean * 1.1, 128.0, 13.0, tint, 0.20, 80.0)
			g.juice.sparks(at + Vector2(0, -48), a, 12, Color("ffe6a8"), 1.3)
			g.shake = maxf(g.shake, 0.25)
		"gurz":
			fx.smear.rise(g, h, w, far, h.face, 2.0, 0.30, 24.0, -lean)
			fx.ring_dust(h.pos + dir * 46.0, 9, 150.0, fx._dusty(g, h.pos))
			for s in [-1, 1]:
				fx.lens(at + Vector2(s * 11, -52), -PI / 2.0 + s * 0.16, 112.0, 10.0, tint, 0.24, 160.0)
			g.juice.star(at + Vector2(0, -50), 52.0, tint)
			g.shake = maxf(g.shake, 0.4)
		"baktra":
			fx.smear.swing(g, h, w, far, h.face, 1.9, lean, 0.26, 30.0)
			fx.lens(at + Vector2(0, -42), a + PI, 118.0, 12.0, tint, 0.22, 260.0)
			g.juice.sparks(at + Vector2(0, -44), a + PI, 12, Color("ffe6a8"), 1.2)
			g.shake = maxf(g.shake, 0.3)
	# у друга враг тоже подлетает: ум у хозяина, а рисунок свой
	if w == "gurz" and e != null and g.net.swapped:
		for o in g.enemies:
			if not o.dead and o.pos.distance_to(at) < 40.0 and not g.Copper._big(o):
				fly(o, TOSS)
				break
	return true


# выпад с мечом Орлата: тело тянется за клинком, меч впереди в обеих руках. true — нарисовано
static func lunge(g, style: String, frame: int, mod: Color) -> bool:
	var h = g.hero
	if h.dodge != "rush" or g.Feats.id(g) != "orlat" or h.carry != null or g.houses.bare():
		return false
	var tail: Array = h.leap.get("tail", [])
	for k in [6, 4, 2]:
		if k < tail.size() and tail[k].distance_to(h.pos) > 10.0:
			g._spr_rig(style, h.face, "smooth_or_lunge", maxi(6, frame - k), tail[k], Color(0.55, 1.15, 1.2, 0.44 - 0.055 * k))
	var t: float = 1.0 - h.roll_t / h.dodge_duration
	var hand: Vector2 = g._hand(style, "smooth_or_lunge", frame, h.face, h.pos)
	var back: bool = String(Pix.Thief.facing(Vector2.from_angle(h.face))[0]) in ["up", "ne"]
	if back:
		g.Combos._lay(g, "orlat", "or_lunge", t, hand, 6.0 * sin(t * PI))
	g._spr_rig(style, h.face, "smooth_or_lunge", frame, h.pos, mod)
	if not back:
		g.Combos._lay(g, "orlat", "or_lunge", t, hand, 6.0 * sin(t * PI))
	return true
