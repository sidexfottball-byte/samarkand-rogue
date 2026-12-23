extends RefCounted
# Постановка эффектов для снимков: --district=city:oldgrave --demo=fx:СЦЕНА[:что] --film=N --shot=…
# leap — прыжок дэва, calf — прыжок телёнка, many — толпа для замера скорости.
const TS := 48.0
const Foes := preload("res://deep_foes.gd")
var scene := ""
var what := ""
var mid := Vector2.ZERO
var who: Array = []
var spent := 0.0
var worst := 0.0
var draws := 0.0
var most := 0
const ARMS := ["sabre", "knife", "spear", "my_axe", "warhammer", "sickle", "halberd", "shield", "sling", "matchlock", "scatter", "crossbow", "bow", "roll", "clash", "block", "throw", "hurt"]
const SPAN := 18                    # кадров на одно оружие


static func start(g, name: String, more: String) -> void:
	var d = new()
	d.scene = name
	d.what = more
	g.fx_demo = d
	g.hero.coins = 0
	g.god = true
	if name != "night":
		g.deep.enter(g)
		g.deep.floor_n = 3
		g.deep._open(g)
		g.deep.rooms[-1]["step"] = "open"
		var b: Rect2i = g.deep.rooms[-1]["box"]
		d.mid = (Vector2(b.position) + Vector2(b.size) * 0.5) * TS
	if name == "night":
		g.night.demo(g, 1)               # --district=city:bazaar --clock=900
		d.who = [g.night.dev]
		d.who[0].job["cool"] = 99.0
		g.hero.pos = g.night._free(g, d.who[0].pos + Vector2(-190, 40))
		g.cam_f = g.hero.pos - Vector2(580, 400)
		g.cam = g.cam_f.round()
		return
	g.title_t = 0.0
	g.hero.pos = d.mid + Vector2(-120, 70)
	g.hero.face = 0.0
	match name:
		"slam", "crash", "pit", "roar":
			var e = Foes.make(g, "dev", d.mid + Vector2(60, 20), 1)
			d.who = [e]
			g.hero.pos = d.mid + Vector2(-110, 80)
			if name == "crash":
				e.pos = d.mid + Vector2(-60, -100)
			elif name == "pit":
				e.pos = d.mid + Vector2(150, 28)
				g.hero.pos = d.mid + Vector2(200, 130)
			e.job["hop"] = 99.0
			e.job["brain"] = func(_g, _x, _dt): pass
		"many":
			g.fx.off = more == "off"
			g.hero.pos = d.mid + Vector2(0, 60)
			for q in [["dev", 250, 0], ["calf", -260, -40], ["calf", 60, -110], ["bones", -200, 90], ["bones", 200, 120], ["bones", -120, -90], ["bones", 120, 100], ["spark", -300, 60], ["spark", 300, 90]]:
				var e = Foes.make(g, q[0], d.mid + Vector2(q[1], q[2]), 3)
				e.hp = 9999
				e.job["hop"] = 0.5
		"hero":
			g.hero.pos = d.mid + Vector2(-90, 40)
			g.hero.face = 0.0
			d.who = [g._enemy("guard", (d.mid.x) / TS, (d.mid.y + 40) / TS, [])]
			d.who[0].armed = false
			g.kits_own = g.KIT_ORDER.duplicate()
		"guards":                        # стража, разбойники и кости бьют по очереди
			g.hero.pos = d.mid + Vector2(0, 230)
			var k := 0
			for q in [["guard", "spear"], ["watch", "sabre"], ["shield", "mace"], ["guard", "gang"], ["guard", "none"], ["bones", ""]]:
				var at: Vector2 = d.mid + Vector2(-400 + 330 * (k % 3), -40 + 180 * (k / 3))
				var e = Foes.make(g, "bones", at, 1) if q[0] == "bones" else g._enemy(q[0], at.x / TS, at.y / TS, [])
				k += 1
				if q[0] != "bones":
					e.gang = q[1] == "gang"
					e.armed = q[1] != "none"
				e.job["brain"] = func(_g, x, dt): x.job["t"] = float(x.job.get("t", 0.0)) + dt
				d.who.append(e)
		"foes":
			g.hero.pos = d.mid + Vector2(0, 150)
			for q in [["bones", -260, 30], ["bones", -130, -40], ["spark", 40, -20], ["marid", 230, 40]]:
				var e = Foes.make(g, q[0], d.mid + Vector2(q[1], q[2]), 1)
				d.who.append(e)
				e.job["brain"] = func(_g, x, dt): x.job["t"] += dt
				g.fx.arrive(g, q[0], e.pos)
		"fire":
			g.hero.pos = d.mid + Vector2(-190, 90)
			d.who = [Foes.make(g, "marid", d.mid + Vector2(150, 20), 1), Foes.make(g, "spark", d.mid + Vector2(-20, -90), 3)]
			for e in d.who:
				Foes._to(e, "wind")
		"leap", "calf":
			d.who = [Foes.make(g, "dev" if name == "leap" else "calf", d.mid + Vector2(190, -10), 1)]
			d.who[0].job["hop"] = 99.0
	g.cam_f = d.mid - Vector2(640, 380)
	g.cam = g.cam_f.round()


func film(g, n: int) -> void:
	g.hero.inv_t = 0.5 if scene != "hero" else g.hero.inv_t
	match scene:
		"many":
			g.hero.hp = 5
			spent += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			worst = maxf(worst, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			most = maxi(most, g.fx.low.size() + g.fx.high.size())
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			if n % 14 == 3 and g.enemies.size() > 0:
				g.fx.by = "cut"
				g._hurt_enemy(g.enemies[n % g.enemies.size()], 1, Vector2.RIGHT, 0.0)
				g.fx.by = ""
			if n % 45 == 20:
				g._begin_dodge(Vector2.from_angle(n), g.hero.pos + Vector2(50, 0))
				g.fx.roll(g)
			if n == g.film - 1:
				print("SHOT FX_COST ", "без эффектов" if g.fx.off else "с эффектами", ": расчёт кадра в среднем %.2f мс, худший %.1f, вызовов рисования %d, частиц до %d" % [spent / (n + 1), worst, draws / (n + 1), most])
		"slam", "crash", "pit", "roar":
			if n == 4:
				var e = who[0]
				e.job["brain"] = Foes.think
				e.job["dir"] = Vector2.RIGHT
				if scene == "roar":
					e.hp = 10
				e.job["slammed"] = scene == "slam"
				Foes._to(e, {"slam": "lift", "crash": "dash", "pit": "dash", "roar": "walk"}[scene])
		"leap", "calf", "night":
			if n == 0:
				Foes.hop(g, who[0])
			g.demo_move = Vector2(-9, 2).normalized() if n > 24 and n < 62 else Vector2.ZERO      # вор успел отбежать, своими ногами
			if n > 130:
				who[0].job["step"] = "rest"
				who[0].job["t"] = 0.0
		"guards":
			g.cam_f = mid - Vector2(700, 470)
			for k in who.size():
				var e = who[k]
				var at := (n + 40 - k * 3) % 40
				var a := 0.0 if n < 40 else 2.4
				e.face = a
				if e.job.get("kind", "") == "bones":
					e.job["dir"] = Vector2.from_angle(a)
					if at == 1: Foes._to(e, "wind")
					if at == 16:
						Foes._to(e, "cut")
						g.fx.smear.swing(g, e, "bones", 88.0, a, 1.9)
					if at == 21: Foes._to(e, "rest")
					continue
				e.stun = 0.0
				e.atk_dir = Vector2.from_angle(a)
				e.windup = 0.5 - (at - 1) / 30.0 if at > 0 and at < 16 else 0.0
				e.swing = maxf(0.0, 0.3 - (at - 16) / 30.0) if at >= 16 else 0.0
				if at == 16:
					g._enemy_strike(e)
		"foes":
			if n == 34:
				for k in 2:
					g._hurt_enemy(who[k], 9, Vector2(0.6, -0.2), 0.0)
				Foes._to(who[3], "jug")
				g.fx.jug_in(who[3].pos)
			if n == 58:
				g._hurt_enemy(who[2], 99, Vector2.RIGHT, 0.0)
			if n == 66:
				for k in 2:
					g.fx.bones_rise(who[k].pos)
					Foes._to(who[k], "rest")
					who[k].job["raised"] = true
			if n == 80:
				g.fx.jug_out(g, who[3].pos)
				Foes._to(who[3], "walk")
			if n == 100:
				who[3].hp = 1
				g._hurt_enemy(who[3], 9, Vector2.RIGHT, 0.0)
		"fire":
			if n == 34:
				g.deep.blasts.append({"pos": g.hero.pos + Vector2(70, 60), "t": 0.5})
				g.deep.blasts.append({"pos": g.hero.pos + Vector2(-90, -40), "t": 0.35})
		"hero":
			var k := n / SPAN
			var at := n % SPAN
			if k >= ARMS.size():
				return
			var id: String = ARMS[k]
			var h = g.hero
			var e = who[0]
			if at == 0:
				h.pos = mid + Vector2(-90, 40)
				h.atk_t = 0.0
				h.atk_cd = 0.0
				h.roll_t = 0.0
				h.kb = Vector2.ZERO
				h.weapon = {"id": id, "dur": 9} if id in ["spear", "shield", "bow"] else ({"id": "shield", "dur": 9} if id == "block" else null)
				if id in g.KITS:
					g.kit = id
				g.projs = []
				g.fx.low.clear()
				g.fx.high.clear()
				g.fx.marks.clear()
				g.juice.clear()
				e.pos = h.pos + Vector2(170 if id in ["sling", "matchlock", "scatter", "crossbow", "bow", "roll", "throw"] else (92 if id in ["spear", "sickle", "halberd"] else 62), 0)
				e.hp = 30 if id != "sabre" else 2
				e.dead = false
				h.combo = 2 if id == "sabre" else 0
				h.combo_t = 1.0
			e.stun = 1.0
			e.state = "chase"
			e.kb *= 0.6
			h.inv_t = 0.0
			if at < 3:
				h.face = 0.0
			if at == 2:
				var to: Vector2 = e.pos + Vector2(0, -34 if id in ["sling", "matchlock", "scatter", "crossbow", "bow"] else 0)
				match id:
					"roll":
						g._begin_dodge(Vector2(0.9, 0.3), e.pos)
						g.fx.roll(g)
					"block":
						g._hurt_hero(1, e.pos)
					"hurt":
						g.god = false
						g.hero.hp = 5
						g._hurt_hero(1, e.pos)
						g.god = true
					"throw":
						h.knives = 3
						g.aim_at = to + Vector2(0, -34)
						g.projs.append({"pos": h.pos + g._shot_dir() * 20.0, "vel": g._shot_dir() * 720.0, "dmg": 1, "own": "hero", "kind": "knife", "life": 1.2, "lift": g.SHOT_LIFT})
					"clash": g._clash(h.pos + Vector2(34, -40), 0.0)
					_:
						if id == "sling":
							h.charge = 0.6
						g._start_attack(to)
						if id == "sling":
							h.charge = 0.6
