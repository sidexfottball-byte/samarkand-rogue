extends RefCounted
# Постановка голема для снимков: --district=city:oldgrave --demo=golem:СЦЕНА[:ярус] --film=N --shot=…
# fight — проснулся, ударил, вор зашёл за спину и выдернул кирпич; quiet — вынул из спящей груды; look — все движения рядом;
# many — замер скорости; old — столько же дэвов для сравнения.
const TS := 48.0
const Golem := preload("res://golem.gd")
const Foes := preload("res://deep_foes.gd")
var scene := ""
var what := ""
var mid := Vector2.ZERO
var who = null
var spent := 0.0
var path: Array = []


static func start(g, name: String, floor_n: int) -> void:
	var d = new()
	d.scene = "many" if name == "old" else name      # «many» game.gd кадрами не сохраняет
	d.what = name
	g.fx_demo = d
	g.hero.coins = 0
	g.god = false
	g.deep.enter(g)
	g.deep.floor_n = floor_n
	g.deep._open(g)
	var r: Dictionary = g.deep.rooms[-1]
	r["step"] = "open"
	g.props = g.props.filter(func(p): return p["name"] in ["lampstand", "rope"])
	var b: Rect2i = r["box"]
	d.mid = (Vector2(b.position) + Vector2(b.size) * 0.5) * TS
	g.title_t = 0.0
	g.hero.pos = d.mid + Vector2(-230, 60)
	g.hero.face = 0.0
	match name:
		"fight", "quiet":
			d.who = Golem.lay(g, d.mid / TS, 1, b)
			if name == "quiet":
				g.hero.pos = d.mid + Vector2(-64, 34)
		"look":
			g.hero.pos = d.mid + Vector2(0, 130)
			for q in [["heap", -330, 100, 0.0, 1.57], ["rise", -190, 100, 0.75, 0.3], ["walk", -40, -40, 1.0, 0.0], ["wind", 130, 0, 0.9, 0.6], ["stuck", -270, -30, 0.1, 0.4], ["stuck", 290, 60, 0.1, 3.6], ["walk", 200, 160, 1.0, -1.57]]:
				var e = Golem.make(g, d.mid + Vector2(q[1], q[2]), 1)
				e.job["step"] = q[0]
				e.job["t"] = q[3]
				e.job["dir"] = Vector2.from_angle(q[4])
				e.job["spot"] = e.pos + Vector2.from_angle(q[4]) * Golem.AHEAD
				e.job["loose"] = q[0] == "stuck"
				e.face = q[4]
				e.moving = q[0] == "walk"
				e.job["brain"] = func(_g, _x, _dt): pass
		"many", "old":
			for k in 6:
				var at: Vector2 = d.mid + Vector2(-260 + 104 * k, -60 + 90 * (k % 2))
				var e = Golem.make(g, at, 3) if name == "many" else Foes.make(g, "dev", at, 3)
				e.hp = 9999
	g.cam_f = d.mid - Vector2(640, 380)
	g.cam = g.cam_f.round()


func film(g, n: int) -> void:
	var h = g.hero
	match scene:
		"many":
			h.hp = 5
			h.inv_t = 1.0
			spent += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			if n == g.film - 1:
				print("SHOT GOLEM_COST %s: кадр в среднем %.2f мс" % [what, spent / (n + 1)])
		"quiet":
			g.inp["sneak"] = true
			h.sneaking = true
			if n == 20:
				g._interact()
		"fight":
			# вор: подбежал, отскочил от удара, зашёл за спину, рубит, выдернул
			var j: Dictionary = who.job
			var want := h.pos as Vector2
			match j["step"]:
				"heap": want = mid + Vector2(-110, 50)
				"stir", "rise": want = mid + Vector2(-190, 60)
				"walk": want = who.pos + Vector2(-112, 26)
				"wind": want = (j["spot"] as Vector2) + Vector2(-20, 104) if j["t"] > 0.35 else h.pos
				"cut": want = who.pos + Vector2(20, 100)
				"stuck", "up", "jolt": want = who.pos - Vector2.from_angle(who.face) * 74.0 + Vector2(0, 8)
			if j["step"] == "heap":
				g._noise(h.pos, 3.4, true)
			var go: Vector2 = want - h.pos
			# шагает сама игра, как от клавиш: иначе вор едет с застывшими ногами
			g.demo_move = go.normalized() if go.length() > 6.0 and h.steal == null else Vector2.ZERO
			g.demo_aim = who.pos
			if g.demo_move != Vector2.ZERO:
				pass
			elif j["step"] == "stuck" and not who.dead:
				h.face = (who.pos - h.pos).angle()
				if j["loose"] and h.steal == null and j["t"] > 0.3:
					g._interact()
				elif not j["loose"] and n % 14 == 0:
					h.combo = n / 14
					h.atk_cd = 0.0
					g._start_attack(who.pos)
