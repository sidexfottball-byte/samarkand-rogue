extends RefCounted
# Дуги боссов: у каждого своё оружие и свой почерк, как у вора и стражи (smear.gd).
# Только облик: кого и когда ранит, решает bosses.gd, а дуга показывает ровно эту мерку.
#   swing  удар вблизи: радиус и раствор берутся у красной отметки на полу
#   rush   рывок: хвост клинка за спиной и росчерк вокруг
#   fly    мешок или звезда в полёте
#   glow   веер жара за лучом звездочёта
const OF := {"bazaar": "boss_purse", "registan": "boss_hound", "slums": "boss_ataman", "observatory": "boss_star", "palace": "boss_emir"}
const OUT := "boss_buran"           # атаман, когда из него вылезло чудище: три когтя вместо сабли
const TOUCH := 60.0                 # рывок задевает на 46–48 точек плюс сам вор


# удар по отметке m. Почерк: меняла крутит кошель на цепи, у сабель удары чередуются
static func swing(g, e, key: String, m: Dictionary) -> void:
	var sm = g.fx.smear
	var beast: bool = key == "palace" and g.Bosses.F.get("beast", false)
	var kind: String = OUT if beast or key == "slums" and g.Bosses.F.get("out", false) else OF.get(key, "boss_shade")
	if m["kind"] == "circle":
		var way := 1.0 if int(e.cut) % 2 == 0 else -1.0
		sm.swing(g, e, kind, m["r"], g.hero.pos.angle_to_point(e.pos), TAU, way, 0.30, 20.0)
		if key == "bazaar":
			sm.swing(g, e, kind, m["r"] * 0.62, g.hero.pos.angle_to_point(e.pos) + 2.0, 4.4, way, 0.24, 26.0, 0.05)
			g._fx_coins(e.pos + Vector2.from_angle(randf() * TAU) * 80.0)
		else:
			g.fx.puff(e.pos, Vector2(0, -10), 0.5, Color(0.4, 0.34, 0.36, 0.7), false)
		e.cut += 1
		return
	if m["kind"] == "line":      # тычок: прямой росчерк вдоль полосы
		sm.stab(g, e, kind, m["len"] * 0.8, (m["dir"] as Vector2).angle(), 0.22, 34.0)
		e.cut += 1
		return
	var dir: Vector2 = m["dir"]
	var a := dir.angle()
	var reach: float = m["len"]
	var span: float = m["half"] * 2.0
	var side := 1.0 if cos(a) >= -0.01 else -1.0
	if m.get("jaws", false):        # челюсти: сверху и снизу навстречу
		sm.chop(g, e, "boss_fang", reach, a, span, 0.24, 34.0)
		sm.rise(g, e, "boss_fang", reach, a, span, 0.24, 34.0)
		e.cut += 1
		return
	match sm.form(e):
		"back": sm.swing(g, e, kind, reach, a, span, -side, 0.24, 30.0)
		"chop": sm.chop(g, e, kind, reach, a, span, 0.27, 30.0)
		_: sm.swing(g, e, kind, reach, a, span, side, 0.24, 30.0)
	e.cut += 1
	match key:
		"registan": g.juice.sparks(e.pos + dir * reach * 0.7 + Vector2(0, -26), a + PI * 0.5 * side, 7, Color("ffc070"))
		"palace" when not beast: g.fx.embers(e.pos + dir * reach * 0.6 + Vector2(0, -30), 7, Color("ffc94a"), 40.0, 0.7, 16.0, dir * 60.0)
		"slums": g.juice.dust(e.pos + dir * reach * 0.6, 4, dir, 1.0)


static func rush(g, e, key: String, dir: Vector2, long: float) -> void:
	var sm = g.fx.smear
	var beast: bool = key == "palace" and g.Bosses.F.get("beast", false)
	var kind: String = OUT if beast or key == "slums" and g.Bosses.F.get("out", false) else OF[key]
	var a := dir.angle()
	var side := 1.0 if cos(a) >= -0.01 else -1.0
	sm.trail(g, e, kind.replace("boss_", "run_"), 170.0 if key == "slums" else 230.0, dir, long, 34.0)
	match key:
		"slums":        # три рывка, каждый режет в другую сторону
			sm.swing(g, e, kind, TOUCH, a, 3.0, side if int(e.cut) % 2 == 0 else -side, 0.26, 30.0)
			e.cut += 1
		"palace":       # крест-накрест
			sm.swing(g, e, kind, TOUCH, a, 2.4, side, 0.24, 34.0)
			sm.swing(g, e, kind, TOUCH, a, 2.4, -side, 0.26, 24.0, 0.07)
		_:              # выпад остриём
			sm.stab(g, e, kind, TOUCH + 6.0, a, 0.28)


# где сейчас мешок или звезда
static func at(m: Dictionary) -> Vector2:
	var u: float = clampf(m["t"] / m["max"], 0.0, 1.0)
	if m.has("bag"):
		return (m["bag"] as Vector2).lerp(m["at"], u) + Vector2(0, -170.0 * sin(PI * u) - 20.0 * (1.0 - u))
	return m["at"] + Vector2(120.0, -420.0) * (1.0 - (u - 0.5) * 2.0)


static func fly(g, m: Dictionary) -> void:
	var star: bool = m.get("star", false)
	if not star and not m.has("bag") or star and m["t"] < m["max"] * 0.5:
		return
	var p := at(m)
	if not m.has("body"):
		m["body"] = {"pos": p, "dir": Vector2(-120.0, 420.0).normalized() if star else Vector2.UP}
		g.fx.smear.trail(g, m["body"], "boss_star" if star else "boss_bag", 150.0 if star else 84.0, m["body"]["dir"], float(m["max"]) - float(m["t"]) + 0.08, 0.0)
		return
	var step: Vector2 = p - m["body"]["pos"]
	if step.length() > 0.5:
		m["body"]["dir"] = step.normalized()
	m["body"]["pos"] = p


# упало: волна ровно по кругу
static func fall(g, m: Dictionary) -> void:
	g.fx.smear.blast(g, m["at"], 12.0, m["r"], Color("8fa4ff" if m.get("star", false) else "ecb43a"), 0.24, 9.0, 0.0)


# луч идёт по кругу, за ним веером остаётся жар. past — где луч был только что: [откуда, куда]
static func glow(c: CanvasItem, past: Array) -> void:
	for k in range(past.size() - 1):
		var u := float(k + 1) / past.size()                 # старый край веера бледнее
		var a: Array = past[k]
		var b: Array = past[k + 1]
		var hot := Color("c83a1c").lerp(Color("ffc058"), u)
		hot.a = 0.62 * pow(u, 1.3)
		c.draw_primitive(PackedVector2Array([a[0], a[1], b[1], b[0]]), PackedColorArray([hot, hot, hot, hot]), PackedVector2Array())
