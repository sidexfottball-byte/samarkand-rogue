extends SceneTree
# Съёмка настоящей игры клавишами: сценарий нажимает кнопки, вора никто не двигает руками.
# xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 --path . -s res://tools/film_keys.gd -- \
#   --shot=папка/f.png --wait=99999 --district=city:bazaar --day --play="D .6; D+Shift .5; D+space .1; aim 200,-40; lmb .1; wait .3"
# Шаг: клавиши через «+», потом сколько секунд держать. hold X / free X — зажать и отпустить. aim x,y — прицел от вора.
# near вид [dx,dy] — встать у ближайшей такой вещи. at x,y — поставить вора (в плитках), call имя — вызвать подготовку из PREP. --every=N — каждый N-й кадр, --quiet — без снимков.
const KEYS := {"W": KEY_W, "A": KEY_A, "S": KEY_S, "D": KEY_D, "Shift": KEY_SHIFT, "space": KEY_SPACE, "E": KEY_E, "V": KEY_V, "C": KEY_C, "Q": KEY_Q, "F": KEY_F, "G": KEY_G, "T": KEY_T, "R": KEY_R, "X": KEY_X, "M": KEY_M, "J": KEY_J, "H": KEY_H, "B": KEY_B, "4": KEY_4, "5": KEY_5, "6": KEY_6, "7": KEY_7, "Z": KEY_Z, "Tab": KEY_TAB, "Enter": KEY_ENTER, "Down": KEY_DOWN, "1": KEY_1, "2": KEY_2, "3": KEY_3}
var g
var shot := ""
var every := 3
var n := 0
var kept := 0
var quiet := false
var aim := Vector2(200, 0)
var fixed := Vector2.INF
var log := []
var mid := Vector2.ZERO


func _initialize() -> void:
	g = load("res://game.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	_go.call_deferred()


func _go() -> void:
	var play := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--play="): play = a.substr(7)
		if a.begins_with("--shot="): shot = a.substr(7)
		if a.begins_with("--every="): every = int(a.substr(8))
		if a == "--quiet": quiet = true
	for k in 30: await _tick(false)
	for step in play.split(";", false):
		await _step(step.strip_edges())
	print("FILM кадров ", kept, " ", log)
	quit()


func _step(line: String) -> void:
	var w := line.split(" ", false)
	if w.is_empty(): return
	match w[0]:
		"wait": await _run(float(w[1]))
		"aim":
			aim = _v(w[1])
			fixed = Vector2.INF
		"mouse": fixed = _v(w[1])       # мышь в точке экрана, а не от вора
		"text":       # text слова — набирает на клавиатуре
			for ch in line.substr(5):
				var e := InputEventKey.new()
				e.unicode = ch.unicode_at(0)
				e.pressed = true
				Input.parse_input_event(e)
				await _run(0.12)
		"px":         # px x,y сек — мышь едет к точке листа на холсте
			var D = g.pause.Bench.Own.Draw
			var to: Vector2 = D.sheet().position + (_v(w[1]) + Vector2(0.5, 0.5)) * D.zoom()
			await _step("glide %f,%f %s" % [to.x, to.y, w[2]])
		"glide":      # glide x,y сек — мышь едет в точку экрана
			var a := fixed if fixed != Vector2.INF else _v(w[1])
			var many := roundi(float(w[2]) * 60.0)
			for k in many:
				fixed = a.lerp(_v(w[1]), smoothstep(0.0, 1.0, float(k + 1) / many))
				await _tick(not quiet)
		"light": g.menu.Opt.put("quality", w[1]); g.menu.Opt.apply(g)      # light full|mid|light
		"plate": g.title_t = 0.0        # убрать вывеску места
		"at":
			g.hero.pos = _v(w[1]) * 48.0
			g.cam_f = g.hero.pos - Vector2(640, 380)
		"by":      # by dx,dy — сдвинуть вора от того места, где стоит
			g.hero.pos += _v(w[1])
			g.cam_f = g.hero.pos - Vector2(640, 380)
		"person":   # person имя — встать у жителя или гида
			for e in g.town.people_all:
				if String(e.job.get("dweller", "guide" if e.job.has("guide") else "")) == w[1] or e.nm.begins_with(w[1]):
					g.hero.pos = e.pos + Vector2(0, 52)
					g.cam_f = g.hero.pos - Vector2(640, 380)
		"near":    # near вид — встать у ближайшей вещи этого вида (или с таким именем)
			var best = null
			for p in (g.town.props_all if g.town != null else g.props):
				if (p["kind"] == w[1] or p["name"] == w[1]) and not p.get("gone", false) and not p["taken"] and (best == null or p["pos"].distance_to(g.hero.pos) < best["pos"].distance_to(g.hero.pos)):
					best = p
			if best != null:
				g.hero.pos = best["pos"] + (_v(w[2]) if w.size() > 2 else Vector2(0, 40))
				g.cam_f = g.hero.pos - Vector2(640, 380)
				log.append([w[1], best["pos"] / 48.0])
		"seen": g.places_seen.assign(Array(w[1].split(",")))       # где вор уже бывал
		"shelf":     # shelf сколько — открыть комнату трофеев, выставить столько редкостей и ещё две положить рядом
			g._plot(["trophy", "trophy", "trophy", "trophy"])
			for k in g.museum.ITEMS.size():
				if k < int(w[1]) + 2: g.museum.state[g.museum.ITEMS[k][0]] = g.museum.SHOWN if k < int(w[1]) else g.museum.WAITS
		"coins": g.hero.coins = int(w[1])
		"iron": g.smithy.iron = int(w[1])
		"inside": g.houses.demo(g, w[1])      # inside вид — зайти в ближайший дом этого вида
		"eat": g._eat(w[1], false)
		"kitchen":      # kitchen блюдо — кухня с казаном и продуктами в логове
			g._plot(["kazan", "tandir", "dastarkhan"])
			g.larder = {"gosht": 3, "piyoz": 4, "un": 2, "sabzi": 1}
			g.pantry = [{"id": "qovoq", "day": g.day_n}, {"id": "olma", "day": g.day_n}, {"id": "anor", "day": g.day_n}, {"id": "orik", "day": g.day_n}]
			g.pause.Bench.look["kazan"] = w[1]
			g.pause.Bench.look["tandir"] = "qsamsa"
		"seller":     # seller имя — встать у торговца
			for p in g.town.props_all:
				if p["kind"] == "trade" and w[1] in String(p.get("label", "")):
					g.hero.pos = p["pos"] + Vector2(-20, 52)
					g.cam_f = g.hero.pos - Vector2(640, 380)
		"byre":      # byre уровень вид,вид… — своя лавка с комнатой животных и зверями в ней
			var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
			g.hero.coins = 9000
			g.Yard._buy(g, d)
			var lot: Dictionary = g.Yard.lot_of(d["id"])
			var E = g.Yard.Estate
			for id in ["garden", "byre", "byre2", "byre3"].slice(0, 1 + int(w[1])):
				E._ground(lot, id)
				E.set_up(g, lot, id)
			for id in (w[2].split(",") if w.size() > 2 else PackedStringArray()): g.Herd.add(g, id)
			g.houses.enter(g, d)
			g.hero.pos = g.Yard.foot(g, g.Yard.cell(g.Herd.byre(g)[1])) + Vector2(20, 90)
			g.cam_f = g.hero.pos - Vector2(640, 380)
		"line":      # line — звери комнаты в ряд вокруг вора, головой к нему, стоят
			for i in g.Herd.live:
				var a: Dictionary = g.Herd.live[i]
				var q: Array = [[-250, -70], [5, -150], [170, -112], [-96, 34], [104, 40], [196, 34]][int(i) % 6]
				a.merge({"pos": g.hero.pos + Vector2(q[0], q[1]), "goal": g.hero.pos + Vector2(q[0], q[1]), "t": 99.0, "walk": false, "way": Vector2(-q[0], 0)}, true)
		"wreck":     # wreck вид,вид… — это в своём дворе сломали
			var lot: Dictionary = g.Yard.here(g)
			for k in lot["blocks"]:
				if lot["blocks"][k][0] in w[1].split(","): lot["blocks"][k][1] = 0
			g.Yard.rebuild(g)
		"led":       # led вид — вывел зверя и вышел с ним на улицу; led out — вышел один
			if w[1] != "out": g.Herd.Zoo.lead(g, g.Herd.own.filter(func(a): return a["kind"] == w[1])[0])
			g.houses.leave(g)
		"ready":     # ready — все звери отдарились
			for a in g.Herd.own: a["ready"] = a["kind"] != "donkey"
		"morrow":    # morrow — прошла ночь
			g.day_n += 1
			g._garden_sync()
		"mourn":     # mourn дни имя [seen] — столько дней спустя снова у лавки того, кого убили
			for p in g.town.props_all:
				if g.Mourn.st.is_empty() and p["kind"] == "trade" and w[2] in String(p.get("label", "")): g.Mourn._mark(g, p["label"], g.day_n)
			if w.size() > 3:
				for id in g.Mourn.st: g.Mourn.st[id]["seen"] = true
			g.day_n += int(w[1])
			g.dest = "bazaar"
			g._new_run()
			g.scene = null
			g.title_t = 0.0
			g.msgs = []
			for p in g.town.props_all:
				if p["name"] == "stall" and w[2] in String(p.get("def", {}).get("first", p.get("def", {}).get("name", ""))):
					g.hero.pos = p["pos"] + Vector2(-20, 52)
					g.cam_f = g.hero.pos - Vector2(640, 380)
		"dirty": g.Wash.last = g.day_n - int(w[1]); g.Wash.told = 2      # dirty N — столько дней не мылся
		"use":     # use имя — встать у предмета и взяться
			for p in g.props:
				if p["name"] == w[1] and p.has("use"): p["use"].call(g, p); break
		"table":     # встать у стола гостей чайханы
			for p in g.props:
				if p.get("guests", false): g.hero.pos = p["pos"] + Vector2(0, 40); break
		"away":      # ждать, пока гости отвернутся
			for turn in [false, true]:
				for k in 200:
					if g.Meals.away(g, g.houses.plan.seats[0][0] * 48.0) == turn: break
					await _run(0.05)
		"feast":     # feast id — вор ест это сейчас
			g._eat(w[1], false)
		"rope":      # rope место[,край] — встать у лестницы каната
			var q := w[1].split(",")
			for i in g.Ropes.by:
				if g.Ropes.where(i) == q[0]:
					g.hero.pos = g.Ropes.foot(g.Ropes.by[i], int(q[1]) if q.size() > 1 else 0) + Vector2(0, 4)
					g.cam_f = g.hero.pos - Vector2(640, 380)
		"perch":     # perch номер — встать у лестницы площадки над навесами
			g.hero.pos = g.Ropes.foot(g.Ropes.by[g.Ropes.LIST.size() + int(w[1])], 0) + Vector2(0, 4)
			g.cam_f = g.hero.pos - Vector2(640, 380)
		"worn":      # worn номер — этот по счёту от вора навес уже еле держит
			var near: Array = g.Tents.list.duplicate()
			near.sort_custom(func(x, y): return x["pos"].distance_to(g.hero.pos) < y["pos"].distance_to(g.hero.pos))
			near[int(w[1])]["n"] = g.Tents.MOST
		"tale":      # tale сцена [fence] — сцена истории в логове
			g._enter_lair()
			g.story["fence"] = w[2] if w.size() > 2 else ""
			g._story_play(w[1])
		"teach":     # teach [совет,совет] — новичок после уроков: советы включены, перечисленные он уже знает
			g.tutor.enabled = true
			g.tutor.done = true
			g.tutor.tips = load("res://tips.gd").new()
			g.tutor.tips.rest = 1.0
			g.wall_known = 1
			g.hunger = 90.0
			g.Needs.water = 90.0
			for id in (w[1].split(",") if w.size() > 1 else PackedStringArray()): g.tutor.tips.known[id] = true
		"stand": g.hero.face = deg_to_rad(float(w[1]))
		"thief": g.Bath.risk = w[1] == "1"      # thief 1 — к узелку вора подойдут
		"anger": g.Scandal.now["t"] = 99.0      # терпение у обиженного кончилось
		"pack": g.pause.store_food(g, w[1], false)      # pack id — еда в сумку
		"lair":       # lair [bank] — домой, в логово
			g._enter_lair()
			g.scene = null
			g.inspect = null
			if w.size() > 1: g.bank = int(w[1])
			if w.size() > 2:      # и пожитки: клинок, форма, чапан, оружие, пёс с котом
				g.kits_own = ["sling", "knife", "dagger"]
				g.clothes_own = ["chapan", "uniform"]
				g.blades_own = {"blade_sabre": {"read": true, "days": 0}}
				g.pen = [{"kind": "dog", "owner": "", "hid": -1, "own": true, "with": false, "lv": 1}, {"kind": "cat", "owner": "", "hid": -1, "own": true, "with": false, "lv": 1}]
				g.heat = 2
			if w.size() > 3: g._start_inspect()
		"anvil":      # anvil рецепт — у наковальни, рецепт разложен
			g.pause.Bench.open(g, "anvil", g.FirstArm.anvil(g))
			g.pause.Bench.lay(g, w[1])
		"smith":      # smith [мимо] — куёт клавишей E, пока вещь не готова; мимо — на сколько секунд опаздывает
			var late := float(w[1]) if w.size() > 1 else 0.0
			var down := false
			for k in 3000:
				var job: Dictionary = g.smithy.work
				if job.is_empty(): break
				var hit := false
				if job.has("hot"):
					var q: Dictionary = job["hot"]
					if q["path"].is_empty():
						match q["step"]:
							"pump": hit = q["heat"] < (0.76 if fmod(q["t"], 0.6) < 0.4 else 0.66)
							"beat": hit = not q["used"] and absf(q["beat"] - g.Kovka.BEAT * 0.78 - late) < 0.02
							"dip": hit = q["t"] > 0.5 and not down
				else:
					hit = absf(float(job["ring"]) - g.smithy.RING) < 2.5
				if hit != down:
					_press("E", hit)
					down = hit
				await _tick(not quiet)
			if down: _press("E", false)
		"first":      # first — новичок в логове: сейчас предложат первую саблю
			g._enter_lair()
			g.scene = null
			g.hero_name = "Тимур"
			g.story["seen"].append("prologue")
			g.story.erase("first_arm")
			g.kits_own = ["sling"]
			g.kit = "sling"
			g.blades_own = {}
			g.Bosses.beaten = {}
			g.hero.inv = []
			g.hero.weapon = null
		"arm":       # arm вид [сборка] — в руке своё оружие: arm copper_sabre 221218
			if w[1] == "-":
				g.hero.weapon = null
				return
			var top: int = g.FoeArms.dur(g, w[1])
			g.Bosses.beaten["bazaar"] = "force"      # сценка квартала не включится посреди съёмки
			g.hero.weapon = {"id": w[1], "dur": top, "max": top, "src": "craft:0" + ("~" + w[2] if w.size() > 2 else "")}
			if w.size() > 3:      # arm вид сборка файл — с рисунком из файла (card)
				var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(w[3]))
				g.hero.weapon["src"] += "~" + g.Svoe.Card.key_of(c)
				print("CARD ", g.Svoe.Card.add(c, g.Svoe.Card.key_of(c)))
		"card":      # card файл вид — рисунок и имя со страницы в файл
			FileAccess.open(w[1], FileAccess.WRITE).store_string(JSON.stringify(g.Svoe.Card.book[g.Mettle.Made.last[w[2]]]))
		"last":      # last файл вид сборка — рисунок и сборка, что выбирали в прошлый раз
			var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(w[1]))
			g.Svoe.Card.add(c, g.Svoe.Card.key_of(c))
			g.Mettle.Made.last[w[2]] = g.Svoe.Card.key_of(c)
			g.Mettle.Made.looks[w[2]] = w[3]
			g.hero.holster = false
		"mat":       # mat ore=12 wood=9 — материал дома
			for q in w.slice(1): g.Pouch._store(g, q.get_slice("=", 0), int(q.get_slice("=", 1)))
		"room": for id in w.slice(1): g.bank = 9000; g.Yard.Burrow.Rooms.open(g, id)      # открыть комнаты логова
		"lput":      # lput вид x y [dir=1 off=true] | … — поставить детали в логове
			for q in Array(line.substr(5).split("|")):
				var b: PackedStringArray = q.strip_edges().split(" ", false)
				var k := "%s,%s" % [b[1], b[2]]
				g.Yard.Burrow.lot["blocks"][k] = [b[0], int(g.Yard.B.LIST[b[0]]["hp"])]
				for o in b.slice(3): g.Yard.Burrow.Gears.of(k)[o.get_slice("=", 0)] = str_to_var(o.get_slice("=", 1))
			g.Yard.Burrow.rebuild()
		"lclear": for k in g.Yard.Burrow.lot["blocks"].keys(): if g.Yard.Burrow.Grow.rect(w[1]).has_point(g.Yard.Burrow.cell(k)): g.Yard.Burrow.lot["blocks"].erase(k)      # пустая комната
		"lrun":      # lrun секунд — механизмы поработали столько
			for k in int(float(w[1]) * 5.0):
				g.clock += 0.2
				g.Yard.Burrow.Gears.tick(g, 0.2)
		"lcell": g.den.pos = g.Yard.Burrow.foot(Vector2i(_v(w[1]))) + (_v(w[2]) if w.size() > 2 else Vector2.ZERO)      # встать на клетку логова
		"own": for q in w.slice(1): g.Yard.crates[q.get_slice("=", 0)] = int(q.get_slice("=", 1))      # own cart=1 — вещи логова в сумку
		"lbox":      # lbox x,y вещь=число … — материал в сундук логова
			var bx := {}
			for q in w.slice(2): bx[str(bx.size())] = {"k": "pouch", "id": "mat:" + q.get_slice("=", 0), "list": range(int(q.get_slice("=", 1))).map(func(_i): return {})}
			g.Yard.Burrow.lot["boxes"][w[1]] = bx
		"lcart": g.Yard.Burrow.Gears.Rails.carts.append(g.Yard.Burrow.Gears.Rails.make(w[1], 0).merged({"cargo": str_to_var(w[2]) if w.size() > 2 else []}, true))      # вагонетка на рельс, можно с грузом
		"lgo":       # lgo вид [dx,dy] — встать у такой детали логова
			for k in g.Yard.Burrow.lot["blocks"]:
				if g.Yard.Burrow.lot["blocks"][k][0] == w[1]:
					g.den.pos = g.Yard.Burrow.foot(g.Yard.Burrow.cell(k)) + (_v(w[2]) if w.size() > 2 else Vector2(0, 30))
					break
		"lay": log.append(g.pause.Bench.lay(g, w[1]))      # lay рецепт — разложить по клеткам, дальше щелчок мышью
		"pump":      # качать меха, как качает игрок, пока плавка не кончится
			for k in 900:
				var S = g.Yard.Smelt
				if not S.on(): break
				var b: Vector2 = S.band()
				var go: bool = S.job["pour"] < 0.0 and S.job["heat"] < (b.x + b.y) * 0.5 - 0.05 and k % 12 == 0
				if go: _press("E", true)
				await _tick(not quiet)
				await _tick(not quiet)
				if go: _press("E", false)
		"den": g.den.pos = _v(w[1])       # где вор стоит в логове
		"set":
			g.hero.set(w[1], str_to_var(w[2]))
		"put":     # put вид,dx,dy — враг рядом с вором
			var q := w[1].split(",")
			var at: Vector2 = (g.hero.pos + Vector2(float(q[1]), float(q[2]))) / 48.0 - g.build_off
			var e = g._enemy(q[0], at.x, at.y, [at], PI)
			if q.size() > 3: g._set_chase(e)
		"dummy":   # dummy вид,dx,dy[,hp] — стоит столбом и смотрит на вора: показать удар
			var q := w[1].split(",")
			var at: Vector2 = (g.hero.pos + Vector2(float(q[1]), float(q[2]))) / 48.0 - g.build_off
			var e = g._enemy(q[0], at.x, at.y, [at], (Vector2(-float(q[1]), -float(q[2]))).angle())
			e.state = "chase"
			e.over_t = 999.0
			e.hp = int(q[3]) if q.size() > 3 else 40
			if q.size() > 4: e.job["brain"] = func(_g, _e, _dt): pass      # и без конуса взгляда
		"stage":   # stage ярус — пустая комната подземелья при свете: сцена для ударов
			g.deep.enter(g)
			g.deep.floor_n = int(w[1])
			g.deep._open(g)
			g.deep.rooms[-1]["step"] = "open"
			var b: Rect2i = g.deep.rooms[-1]["box"]
			g.hero.pos = (Vector2(b.position) + Vector2(b.size) * 0.5) * 48.0 + Vector2(-110, 10)
			g.cam_f = g.hero.pos - Vector2(560, 380)
			g.title_t = 0.0
			g.god = true
			mid = g.hero.pos
		"home": g.hero.pos = mid
		"runes":        # runes оружие,ступень руна,руна… — закалённое оружие в руке, руны в слотах и по одной каждой в мешочке
			var q := w[1].split(",")
			if not q[0] in g.kits_own: g.kits_own.append(q[0])
			g.kit = q[0]
			g.hero.weapon = null
			g.smithy.temper[q[0]] = int(q[1])
			g.runes.arms = {}
			g.runes.body = []
			g.runes.bag = {}
			for id in g.runes.LIST: g.runes.bag[id] = 1
			for id in (w[2].split(",", false) if w.size() > 2 else PackedStringArray()):
				g.runes.bag[id] = int(g.runes.bag.get(id, 0)) + 1
				g.runes.insert(g, id)
			g.runes.sync(g, true)
		"noguards":     # стража ушла: дальше ставим свою командой put
			g.town.people_all = g.town.people_all.filter(func(e): return g._is_civ(e))
			g.enemies = g.enemies.filter(func(e): return g._is_civ(e))
		"noowner":      # хозяин халата ушёл
			for p in g.town.props_all:
				if p["kind"] == "robe" and p.has("owner"): p["owner"].pos += Vector2(2600, 0)
		"clean":   # пустая улица: ни стражи, ни прохожих рядом
			g.enemies.clear()
			g.projs.clear()
			g.hero.weapon = null
			g.hero.blade_on = ""
			g.hero.atk_cd = 0.0
			g.hero.streak = 0
			g.fx.clear()
			g.wanted = false
		"foe":     # foe кости|телёнок..,dx,dy — ночная тварь рядом (prowl.gd)
			var q := w[1].split(",")
			g.Prowl.spawn(g, q[0], g.hero.pos + Vector2(float(q[1]), float(q[2])))
		"pet":     # pet вид,ступень — зверь рядом с вором
			var q := w[1].split(",")
			g.hero.pets.append({"kind": q[0], "owner": "", "hid": -1, "lv": int(q[1]), "own": true, "mine": true, "with": true, "pos": g.hero.pos + Vector2(-50, 10)})
		"mate":
			g.Mate.have = true
			g.Mate.pos = g.hero.pos
		"knows": for k in g.Weak.LIST: g.Weak.known[k] = true
		"arm": g.hero.weapon = null if w[1] == "-" else {"id": w[1], "dur": 99, "max": 99, "src": "film"}
		"blade":
			g.blades_own[w[1]] = {"read": true, "days": -1}
			g.scripts = ["ar", "fa"]
			g.hero.blades = [w[1]]
			g.hero.blade_on = w[1]
		"boss3d":    # boss3d ярус — сразу в зал хозяина яруса, бой с дэвом в ущелье (3)
			g.deep.enter(g)
			g.deep.floor_n = int(w[1])
			g.deep._open(g)
			g.hero.pos = (Vector2(g.deep.rooms[-1]["box"].position) + Vector2(6, 7)) * 48.0
			g.hero.inv_t = 99.0
		"kit":     # kit вид[,вид…] — это на стойке, первое в руке
			g.kits_own = Array(w[1].split(","))
			g.kit = g.kits_own[0]
		"wear": g.worn = {"body": w[1] if w[1] != "-" else "", "head": w[2] if w.size() > 2 else ""}
		"dress": g.dress.on = w[1]
		"need":      # need сытость,вода[,до обморока] — голод и жажда (needs.gd), бурдюк на поясе
			var n := w[1].split(",")
			g.hunger = float(n[0])
			g.Needs.water = float(n[1])
			g.Needs.skin = true
			g.Needs.sips = 2
			if n.size() > 2: g.hero.faint_cd = float(n[2])
		"sky":       # sky rain|sand|heat|clear|auto [время суток] — погода сейчас (atmosphere.gd)
			g.air.forced = g.air.KEYS.find(w[1])
			if w.size() > 2: g.clock = float(w[2])
			g.air.cool = 0.0
		"nest":      # nest [босс,босс] — новая игра: пустое логово, эти боссы побиты
			g.Yard.Burrow.fresh()
			g.runs = 0
			g.Bosses.beaten = {}
			g.Yard.Burrow.furnish(g)
			for id in (w[1].split(",") if w.size() > 1 else []): g.Bosses.beaten[id] = "force"
			g._enter_lair()
		"grown":     # grown этап,этап — уже выросло
			for id in w[1].split(","): g.Yard.Burrow.Nest.open(g, id)
			g.lair_msg_t = 0.0
		"beat":      # beat босс — побит, вернулся домой
			g.Bosses.beaten[w[1]] = "force"
			g._enter_lair()
		"bolt": g.Skies.strike(g)       # молния (skies.gd)
		"burn": g.Skies.burn = float(w[1])      # burn 0..100 — как припекло
		"story":     # story сцена,сцена — что вор уже видел
			for id in w[1].split(","): g.story["seen"].append(id)
		"yard":      # yard место[,вид x y,..] — купить двор, дать материал, поставить детали и войти
			for d in g.houses.doors:
				if d["kind"] == "mine" and d["cell"] == w[1]:
					g.hero.pos = d["at"]
					if g.Yard.lot_of(d["id"]).is_empty():
						g.Yard.lots.append(g.Yard.make(d["id"], d["cell"]))
						if not "small" in w: g.Yard.lots[-1]["land"] = g.Yard.Land.OLD.duplicate()
					for r in g.Yard.res:
						g.Yard.res[r] = 300
					g.smithy.iron = 60
					g.hero.coins += 500
					g.houses.enter(g, d)
					for q in Array(line.split("|")).slice(1):
						var b: PackedStringArray = q.strip_edges().split(" ")
						g.Yard.put(g, g.Yard.here(g), Vector2i(int(b[1]), int(b[2])), b[0])
					break
		"sap": g.Orchard.add(w[1], "sap", int(w[2])); g.Orchard.choice = w[1]; g.Orchard.from = "sap"      # sap вид сколько — саженцы в сумке
		"grove":     # grove вид x y день|… — деревья на своём участке, где вор стоит сейчас
			var my: Dictionary = g.Yard.here(g)
			for q in Array(line.substr(6).split("|")):
				var b: PackedStringArray = q.strip_edges().split(" ")
				var k := "%s,%s" % [b[1], b[2]]
				my["blocks"][k] = ["orch" if b[0] != "uzum" else "vine", 2]
				my["beds"][k] = {"crop": b[0], "grow": int(b[3]), "dry": 0, "watered": g.day_n if b.size() < 5 else 0, "rot": false}
			g.Yard.rebuild(g)
		"sleep":     # sleep N — столько дней прошло, всё полито
			for k in int(w[1]):
				for lot in g.Yard.lots:
					for b in lot["beds"].values(): b["watered"] = g.day_n
				g.day_n += 1
				g._garden_sync()
			g.lair_msg_t = 0.0
		"cell":      # cell x,y — встать на клетку своего участка
			g.hero.pos = g.Yard.foot(g, Vector2i(_v(w[1]))) + Vector2(0, -20)
			g.cam_f = g.hero.pos - Vector2(640, 380)
		"estate":    # estate место [готово+готово|-] [строится [доля]] — купить участок с лавкой, часть построек стоит, одна строится
			for d in g.houses.doors:
				if d["kind"] == "mine" and d["cell"] == w[1]:
					g.hero.pos = d["at"]
					g.bank = 3000
					if g.Yard.lots.is_empty():
						g.Yard.lots.append(g.Yard.ready(g.Yard.make(d["id"], d["cell"], g.net.yard.me())))
					var lot: Dictionary = g.Yard.lots[0]
					for id in (w[2].split("+") if w.size() > 2 and w[2] != "-" else []):
						g.Yard.Estate.set_up(g, lot, id)
					g.houses.enter(g, d)
					if w.size() > 3:
						g.Yard.Estate.start(g, lot, w[3])
						if w.size() > 4:
							for r in g.Yard.res: g.Yard.res[r] += 30
							g.smithy.iron += 5
							g.Yard.Estate.hand_over(g, lot)
							lot["work"]["end"] = g.Shop.now(g) + g.Yard.Estate.seconds(g, lot) * (1.0 - float(w[4]))
					break
		"mats":      # mats дерево,глина,кирпич,камень — ноша на себе
			var q := w[1].split(",")
			g.Yard.bag = {"wood": int(q[0]), "clay": int(q[1]), "brick": int(q[2]), "stone": int(q[3])}
		"bench":     # bench anvil|horn|kazan|tandir [рецепт] — открыть сетку в логове, запасов вдоволь
			g.smithy.iron = 12
			for r in g.Yard.res: g.Yard.res[r] = 9
			for q in g.INGREDIENTS: g.larder[q] = 4
			var B = g.pause.Bench
			if w.size() > 2: B.look[w[1]] = w[2]
			B.open(g, w[1], g.den.pos + Vector2(48, 0))
		"pick": fixed = g.pause.Bench.stock_box(g.pause.Bench.stock(g).find(w[1])).get_center()      # pick что — мышь на запас
		"cell": fixed = g.pause.Bench.cell_box(int(w[1])).get_center()       # cell номер — мышь на клетку
		"master":    # master salim|domla [dx,dy] — встать у Салима на Базаре или у писца на Регистане
			var who: Dictionary = g.Masters.LIST[w[1]]
			g.hero.coins = maxi(g.hero.coins, 300)
			g.hero.pos = (g.town.cell_off(who["cell"]) + who["at"]) * 48.0 + (_v(w[2]) if w.size() > 2 else Vector2(0, 56))
			g.cam_f = g.hero.pos - Vector2(640, 380)
		"land":      # land garden+orchard | вид x y — открыть комнаты и поставить детали
			for q in w[1].split("+"):
				g.Yard.Estate.set_up(g, g.Yard.here(g), q)
			g.Yard.rebuild(g)
			for q in Array(line.split("|")).slice(1):
				var b: PackedStringArray = q.strip_edges().split(" ")
				g.Yard.put(g, g.Yard.here(g), Vector2i(int(b[1]), int(b[2])), b[0])
			for k in g.Yard.here(g)["blocks"]:
				var id: String = g.Yard.here(g)["blocks"][k][0]
				if id in ["arable", "vine"]:
					g.Yard.here(g)["beds"][k] = {"crop": "bugdoy" if id == "arable" else "uzum", "grow": 3, "dry": 0, "watered": g.day_n, "rot": false}
			g.Yard.Land.hand(g, g.Yard.here(g))
		"tile": g.hero.pos = g.Yard.foot(g, Vector2i(int(w[1]), int(w[2])))      # tile x y — клетка своего участка
		"crops":      # crops рост [сухо] — все шесть овощей на грядках своего участка
			var beds: Array = g.Yard.here(g)["blocks"].keys().filter(func(q): return g.Yard.here(g)["blocks"][q][0] == "bed")
			g.garden_day = g.day_n
			for i in beds.size():
				var id: String = g.Garden.ORDER[i % 6]
				g.Yard.here(g)["beds"][beds[i]] = {"crop": id, "grow": mini(int(w[1]), int(g.CROPS[id]["days"])), "dry": 0, "watered": g.day_n - (1 if w.size() > 2 else 0), "rot": false}
		"bench": g.pause.Bench.open(g, w[1], g.hero.pos)      # bench kazan|tandir — раскрыть сетку
		"basket":      # basket — корзины со своего огорода в запасы
			for id in g.Garden.ORDER + ["olma", "orik", "gilos"]:
				g.pantry.append({"id": id, "day": g.day_n})
		"herd":      # herd вид,вид,… [ready|hungry] — скотина в свой хлев
			g.Herd.own = []
			for id in w[1].split(","):
				g.Herd.own.append({"kind": id, "fed": g.day_n - (1 if w.size() > 2 and w[2] == "hungry" else 0), "n": 0, "ready": w.size() > 2 and w[2] == "ready"})
		"beast":      # beast номер dx,dy — встать у своей скотины
			var spot: Dictionary = g.Herd.live[int(w[1])]
			spot["walk"] = false
			spot["t"] = 4.0
			g.hero.pos = spot["pos"] + _v(w[2])
		"korvon":      # korvon секунд_от_рассвета dx,dy [front] — караван в пути, вор встал рядом с головой
			g.clock = g.DAWN_END + float(w[1])
			g.Korvon.tick(g, 0.016)
			g.hero.pos = g.Korvon.S["men"][0].pos + _v(w[2])
			g.cam_f = g.hero.pos - Vector2(640, 380)
		"guild":      # guild dx,dy — чужой вор из гильдии подходит к вору, начинает с этого места
			g.day_n = maxi(g.day_n, 6)
			for k in 40:
				if g.Guild.come(g) and (g.Guild.hunt["e"].pos - g.hero.pos).length() < 420.0:
					break
			if w.size() > 1: g.Guild.hunt["e"].pos = g.hero.pos + _v(w[1])
		"farm":      # farm — всходы, звери, трофеи и продукты на своём участке
			var lot: Dictionary = g.Yard.here(g)
			var i := 0
			for k in lot["blocks"]:
				if lot["blocks"][k][0] == "bed":
					lot["beds"][k] = {"crop": ["sabzi", "piyoz", "qovun"][i % 3], "grow": [2, 2, 4, 1, 1, 2][i % 6], "dry": 0, "watered": g.day_n - (1 if i == 4 else 0), "rot": false}
					i += 1
			for q in ["dog", "horse", "cat", "donkey"]:
				g.pen.append({"kind": q, "owner": "", "hid": -1, "lv": 2 if q == "dog" else 1, "own": true, "with": false})
			for q in ["star_vase", "star_ruby", "registan", "gur", "star_dagger"]:
				g.museum.state[q] = 2
			for q in g.INGREDIENTS:
				g.larder[q] = 4
		"node":      # node вид|site|ruin,место — встать у дерева, глины, печи, стройки
			var place: String = w[2] if w.size() > 2 else ""
			for p in g.town.props_all:
				if (p.get("node", "") == w[1] or p["name"] == w[1]) and (place == "" or g.town.cells[g.town.cell_at(p["pos"])]["id"] == place):
					g.hero.pos = p["pos"] + Vector2(-46, 26)
					break
			for d in g.houses.doors:
				if (d["kind"] == w[1] or w[1] == "ruin" and d["kind"] == "upper") and (place == "" or d["cell"] == place):
					if w[1] == "ruin": g.Works._ruin(g, d)
					g.hero.pos = d["at"] + Vector2(0, 80)
					break
			g.town.last_at = Vector2(-1e6, -1e6)
		"rob": g.Works.begin(g)
		"boss":      # boss место [вещь]: зал босса, со второй буквой item вещь из тайника уже есть
			if w.size() > 2:
				g.Vaults.got[w[1]] = true
			g.Bosses.go(g, w[1], g.hero.pos)
			g.god = true
		"bosshp": g.Bosses.F["e"].hp = int(w[1])
		"vault":     # vault место [комната]
			if not g.houses.on:
				g.Vaults.go(g, w[1], g.hero.pos)
			if w.size() > 2:
				g.hero.pos = g.Vaults.at(g, g.Vaults.starts(w[1])[int(w[2])] + 0.7, 4.6)
		"under":     # under куски [станция]: какие куски рельсов открыты; со станцией — сразу спуститься туда
			g.Under.open = {}
			for id in w[1].split(","):
				if g.Under.EDGES.has(id): g.Under.open[id] = true
			if w.size() > 2: g.Under.enter_at(g, g.Under.map_of(w[2]), w[2])
		"way":     # way ход комната [x,y]: встать в комнату хода под городом, клетка от её угла
			if not g.Vaults.on(g) or g.Vaults.run["key"] != w[1]:
				if g.houses.on: g.houses.leave(g, Vector2.INF, true)
				g.Under.enter_at(g, w[1], g.Under.first_of(w[1]))
			var where := _v(w[3]) if w.size() > 3 else Vector2(1.0, 4.6)
			g.hero.pos = g.Vaults.at(g, g.Vaults.starts(w[1])[g.Vaults.chain(w[1]).find(w[2])] + where.x, where.y)
			g.cam_f = g.hero.pos - Vector2(640, 380)
			g.god = true
		"hatch":   # hatch место: встать наверху у люка хода
			if g.houses.on: g.houses.leave(g, Vector2.INF, true)
			g.hero.pos = g.Under.hole(g, w[1]) + Vector2(60, 10)
			g.cam_f = g.hero.pos - Vector2(640, 380)
		"gifts":   # все большие сундуки открыты
			for id in g.Under.MAPS: g.Under.chest[id] = true
		"lair": g._enter_lair()      # домой, в логово
		"guild":     # guild come|call|duel|roofs — чужой вор, толпа, круг, побег
			var U = g.Guild
			if w[1] == "come": U.come(g)
			elif w[1] == "run": U._quarrel(g)
			elif w[1] == "call": U._call(g, U.hunt["e"])
			elif w[1] == "last":
				g.hero.inv_t = 0.0
				U.grab(g, 99)
			elif w[1] == "home":
				U.respect = 3
				g.hero.coins = 60
				g.houses.enter(g, U.home(g))
			elif w[1] == "win":
				U.show["me"] = 60.0
				U.show["t"] = 59.0
			elif w[1] == "duel":
				U.forced = true
				g.houses.enter(g, U.home(g))
				U.forced = false
				U.duel(g, true)
			elif w[1] == "roofs":
				U.strip(g)
				U.roofs(g)
		"goods":     # goods сколько — товар в лавку
			for k in int(w[1]):
				g.Yard.lots[0]["shop"]["goods"].append(g.Shop.ware(g, ["kumgan", "atlas", "lagan", "suzani", "farfor", "gilam"][k % 6], false))
		"spot": g.hero.pos = g.Yard.foot(g, Vector2i(_v(w[1]))) - Vector2(0, 20)
		"build": g.inp["build"] = true
		"clerk":
			g.Yard.lots[0]["shop"]["man"] = g.Shop.hands(g, g.Yard.lots[0])[int(w[1])]
			g.Shop._clerk(g, g.Yard.lots[0])
		"raid": g.Shop._storm(g, g.Yard.lots[0], w[1])
		"gifts": g.Guide.own.assign(g.Guide.GIFTS.keys())
		"hold": _press(w[1], true)
		"free": _press(w[1], false)
		"when":      # when skin|shelf|pole|swing|hop|reel|wall — ждать, пока вор там; when foot — пока не встанет на ноги
			for k in 400:
				var r = g.hero.ride
				var now: String = ("foot" if g.hero.roll_t <= 0.0 else ("wall" if g.Leaps.Walls.on(g.hero) else "")) if r == null else String(r.get("what", r["how"]))
				if now == w[1]: break
				await _tick(not quiet)
		"past":      # past x>5.5 (или x< y> y<) — ждать, пока вор не дойдёт сюда в клетках лаза
			for k in 400:
				var p: Vector2 = (g.hero.pos - g.Vaults.at(g, 0, 0)) / 48.0
				var v: float = p.x if w[1][0] == "x" else p.y
				if (v - float(w[1].substr(2))) * (1.0 if w[1][1] == ">" else -1.0) > 0.0: break
				await _tick(not quiet)
		"legs":      # на скате ждать балку, пока не пора поджимать ноги (reel.gd)
			for k in 400:
				if g.Acro.on(g.hero) and g.Acro.Reel.ahead(g.hero) < g.hero.ride["v"] * 0.27: break
				await _tick(not quiet)
		"ripe":      # ripe [сколько] [up|low|bar|pole|skin] — ждать, как ждёт игрок: пока круг на полу не станет золотым (acro.gd)
			for k in 600:
				var r = g.hero.ride
				if r != null and r.get("good", false) and r.has("mark") and r["mark"]["at"].distance_to(g.hero.pos) > (float(w[1]) if w.size() > 1 else 110.0) and (r["what"] != "swing" or r["w"] > 0.0) and (w.size() < 3 or r["mark"]["ok"] == w[2] or w[2] in ["up", "low"] and r["mark"]["at"].x > g.hero.pos.x and (r["mark"]["at"].y < g.hero.pos.y) == (w[2] == "up")): break
				await _tick(not quiet)
		"map": log.append([g.pause.open, g.pause.PLACES[g.pause.sel][0], g.pause._map_mouse])
		"say": log.append([w[1], g.hero.get(w[1])])
		_:
			var keys := w[0].split("+")
			for k in keys: _press(k, true)
			await _run(float(w[1]) if w.size() > 1 else 0.08)
			for k in keys: _press(k, false)


func _v(t: String) -> Vector2:
	return Vector2(float(t.get_slice(",", 0)), float(t.get_slice(",", 1)))


func _press(k: String, down: bool) -> void:
	if k in ["lmb", "rmb"]:
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT if k == "lmb" else MOUSE_BUTTON_RIGHT
		m.pressed = down
		m.position = _mouse()
		Input.parse_input_event(m)
		return
	var e := InputEventKey.new()
	e.keycode = KEYS[k]
	e.physical_keycode = KEYS[k]
	e.pressed = down
	Input.parse_input_event(e)


func _mouse() -> Vector2:
	return fixed if fixed != Vector2.INF else (g.hero.pos + aim - g.cam_view) * g.zoom


func _run(secs: float) -> void:
	for k in maxi(1, roundi(secs * 60.0)): await _tick(not quiet)


func _tick(keep: bool) -> void:
	root.warp_mouse(_mouse())
	await process_frame
	if not keep: return
	if n % every == 0:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shot.replace(".png", "_%04d.png" % kept))
		print("MOUSE %d %d %d %d" % [kept, roundi(_mouse().x), roundi(_mouse().y), int(g.pause.open != "")])      # стрелку мыши дорисуют при монтаже
		kept += 1
	n += 1
