extends RefCounted
# Проверка эффектов боя и прыжка дэва: --scn --only=fx_test
const City := preload("res://tools/city_test.gd")
const Foes := preload("res://deep_foes.gd")
const Fool := preload("res://fool.gd")
const TS := 48.0
static var g


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _tick(n: int) -> void:
	for i in n:
		g._process(1.0 / 60.0)


static func _hall() -> Vector2:
	g.deep.floor_n = 3
	g.deep._open(g)
	g.deep.rooms[-1]["step"] = "open"
	g.props = g.props.filter(func(p): return not p["name"] in ["pillar"])
	var b: Rect2i = g.deep.rooms[-1]["box"]
	g.god = false
	g.hero.hp = 5
	g.hero.inv_t = 0.0
	return (Vector2(b.position) + Vector2(b.size) * 0.5) * TS


# прыгает на вора; go — куда вор уходит, как только место падения застыло
static func _jump(kind: String, go: Vector2) -> Dictionary:
	var mid := _hall()
	g.hero.pos = mid + Vector2(-60, 40)
	var e = Foes.make(g, kind, mid + Vector2(200, 40), 1)
	Foes.hop(g, e)
	var out := {"steps": [], "high": 0.0, "safe": true}
	for i in 200:
		if e.job["step"] == "leap" or e.job["step"] == "crouch" and e.job["t"] >= Foes.AIM:
			g.hero.pos = g._slide(g.hero.pos, go * 215.0 / 60.0, 13.0)
		_tick(1)
		if out["steps"].is_empty() or out["steps"][-1] != e.job["step"]:
			out["steps"].append(e.job["step"])
		if e.job["step"] == "leap":
			out["high"] = maxf(out["high"], e.job["z"])
			var hp: int = e.hp
			g._hurt_enemy(e, 3, Vector2.RIGHT, 0.0)
			out["safe"] = out["safe"] and e.hp == hp
		if e.job["step"] == "walk":
			break
	out["hp"] = g.hero.hp
	return out


# махи: дуга ровно по мерке удара, у одного бойца они разные, листов не больше меры
static func _smears(mid: Vector2) -> void:
	var sm = g.fx.smear
	g.enemies.clear()
	g.hero.pos = mid
	g.cam_f = mid - Vector2(640, 380)
	g.cam = g.cam_f.round()
	for key: String in sm.CELL:
		var t: Texture2D = sm.sheet(key)
		_ok("smear_" + key, t != null and t.get_width() == int(sm.CELL[key][0]) * sm.FRAMES and t.get_height() == int(sm.CELL[key][1]) * 5)
	for id: String in g.WEAPONS:
		var w: Dictionary = g.WEAPONS[id]
		if w["kind"] != "melee":
			continue
		sm.clear()
		g.hero.face = 0.7
		sm.hero(g, w, false)
		var own: String = id if sm.LOOK.has(id) else g.Tiers.base(id)      # у медного свой взмах
		_ok("look_" + id, sm.LOOK.has(own) and sm.of(g, w) == own and sm.DUST.has(own))
		_ok("reach_" + id, sm.list.any(func(q): return is_equal_approx(q["reach"], w["range"]) and is_equal_approx(q["a"], 0.7) and (q["mode"] in [1, 2] or is_equal_approx(q["span"], w["arc"]))), sm.list)
		_ok("over_" + id, sm.list.all(func(q): return q["reach"] <= float(w["range"]) + 0.1))
	for q in [["guard", false], ["guard", true], ["watch", false], ["shield", false]]:
		var e = g._enemy(q[0], mid.x / TS + 2.0, mid.y / TS, [])
		e.gang = q[1]
		e.atk_dir = Vector2.LEFT
		var seen := {}
		for i in 6:
			sm.clear()
			seen[sm.form(e)] = true
			g._enemy_strike(e)
			_ok("foe_%s%s" % q, sm.list.any(func(x): return is_equal_approx(x["reach"], 116.0 if q[0] == "watch" else 130.0)), sm.list)
			_ok("same", sm.now(e) == sm.form({"cut": i, "type": e.type, "armed": true, "gang": e.gang, "wid": e.wid}))
			e.swing = 0.0
		_ok("many_%s%s" % q, seen.size() >= 2, seen.keys())
	for i in 60:
		sm.swing(g, g.hero, "sabre", 100.0, i, 2.0)
	_ok("pool", sm.list.size() <= sm.POOL, sm.list.size())
	g.enemies.clear()
	_tick(60)
	_ok("faded", sm.list.is_empty(), sm.list.size())
	# замах: поднял быстро, держит долго
	var held := 0
	for i in 75:
		held += 1 if sm.raise(i / 100.0, 0.75) == 3 else 0
	_ok("hold", held > 40 and sm.raise(0.0, 0.75) == 0 and sm.raise(0.74, 0.75) == 4, held)


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	var fx = g.fx
	for art in fx.CELL:
		var t: Texture2D = fx.sheet(art)
		_ok("art_" + art, t != null and t.get_width() % int(fx.CELL[art][0]) == 0 and t.get_height() % int(fx.CELL[art][1]) == 0)
	City._fresh("oldgrave")
	g.deep.enter(g)
	for kind in ["dev", "calf"]:
		var stay := _jump(kind, Vector2.ZERO)
		_ok(kind + "_steps", stay["steps"] == ["crouch", "leap", "land", "walk"], stay["steps"])
		_ok(kind + "_hits", stay["hp"] == (3 if kind == "dev" else 4), stay["hp"])      # хозяин логова сверху бьёт на два сердца
		_ok(kind + "_air", stay["high"] > 100.0 and stay["safe"], stay)
		_ok(kind + "_crater", fx.marks.any(func(m): return m["art"] == ("crater" if kind == "dev" else "crater_s")))
		for d: Vector2 in [Vector2.LEFT, Vector2.DOWN]:
			var gone := _jump(kind, d)
			_ok(kind + "_dodge", gone["hp"] == 5, gone["hp"])      # простым шагом от прыжка уйти можно
	# заманил к треснувшей плите — допрыгался
	var mid := _hall()
	var pit: Dictionary = g.props.filter(func(p): return p.has("trap"))[0]
	g.hero.pos = pit["pos"]
	var e = Foes.make(g, "dev", mid + Vector2(40, 30), 1)
	Foes.hop(g, e)
	_tick(100)
	_ok("pit", pit["open"] and e.job["step"] in ["fall", "pit"], e.job["step"])
	# сам выбирает прыжок, а разбег лбом в стену остаётся
	mid = _hall()
	g.hero.pos = mid + Vector2(-190, 40)
	e = Foes.make(g, "dev", mid + Vector2(200, 60), 1)
	var seen := {}
	for i in 1500:
		g.hero.inv_t = 9.0
		_tick(1)
		seen[e.job["step"]] = true
	_ok("mix", seen.has("leap") and seen.has("dash"), seen.keys())
	# пролом ложится только на пол
	fx.clear()
	var b: Rect2i = g.deep.rooms[-1]["box"]
	fx.mark(g, "crater", (Vector2(b.position) + Vector2(0.4, 0.4)) * TS)
	_ok("floor", fx.marks[0]["bits"].size() > 0 and fx.marks[0]["bits"].all(func(q): var t: Vector2i = g.lvl.tile_of(q[0].get_center()); return g.lvl.is_floor(t.x, t.y)))
	# частиц и следов не больше меры, со временем всё тает
	for i in 40:
		fx.land(g, mid, true)
		fx.perish(g, "marid", mid)
	_ok("cap", fx.low.size() <= fx.CAP and fx.high.size() <= fx.CAP and fx.marks.size() <= fx.MARKS, [fx.low.size(), fx.high.size(), fx.marks.size()])
	g.enemies.clear()
	_tick(700)
	_ok("melt", fx.low.is_empty() and fx.high.is_empty(), [fx.low.size(), fx.high.size()])
	# вору больно: красные края вспыхнули с нужной стороны и погасли, «Вспышки: нет» гасит совсем
	var Pain = g.Pain
	g.mode = "play"
	g.god = false
	g.hero.hp = 5
	g.hero.inv_t = 0.0
	g.hero.dead = false
	g._hurt_hero(1, g.hero.pos + Vector2(80, 0))
	var was: float = g.Opt.v["flash"]
	g.Opt.v["flash"] = 0.0
	Pain.screen(g)
	_ok("pain_off", not Pain.rect.visible)
	g.Opt.v["flash"] = 1.0
	Pain.t = Pain.LONG
	Pain.screen(g)
	_ok("pain", Pain.rect.visible and Pain.power() > 0.9 and Pain.side.x > 0.9 and g.hero.hp == 4, [Pain.power(), Pain.side])
	for i in 60:
		Pain.t = maxf(0.0, Pain.t - 1.0 / 60.0)
	Pain.screen(g)
	_ok("pain_gone", not Pain.rect.visible)
	g.Opt.v["flash"] = was
	# каждое оружие и каждая рана проходят без ошибок
	g.hero.pos = mid
	for w in ["cut", "pierce", "axe", "blunt", "shield", "hook", "stone", "ball", ""]:
		for kind in ["bones", "spark", "marid", "calf"]:
			e = Foes.make(g, kind, mid + Vector2(60, 0), 1)
			fx.by = w
			fx.fine = true
			fx.hit(g, e, 2, Vector2.RIGHT)
			fx.perish(g, kind, e.pos)
	fx.by = ""
	fx.fine = false
	_smears(mid)
	g._enter_lair()
	return "fx ok=%s bad=%s" % [City.bad.is_empty(), City.bad]
