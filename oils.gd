extends RefCounted
# Смазки (31.12): яд, горючее масло, смола и перец. Клавиша T: намазать то, что в руке; держать T: выбрать другую.
# Мажется любое оружие: купленное, краденое, древнее, своё нарисованное; у лука и пращи смазка уходит на стрелы и камни.
#   яд        ещё три удара после удара, замах слабее. Кости, кирпич, железо и дым не отравить
#   масло     враг в масле вспыхнет от любого огня. Намазанный клинок поджигают: T с факелом в руке или у огня, искра от щита тоже годится
#   смола     враг вязнет и ходит вдвое медленнее; горит дольше масла
#   перец     враг чихает и ничего не видит, пёс теряет след
# Вместе: смола держит яд дольше, с перцем яд бежит быстрее, смола с маслом горит дольше всего и кидается на соседей,
#         перец в огне даёт облако: чихают все рядом.
# Боссы: яд и огонь берут, смола и перец не держат и не слепят (иначе босс застрянет): перец только щиплет, раз в шесть секунд.
# Флакон намазывает на STROKES ударов. С собой не больше CAP каждого. Вид: oils_art.gd. Проверка: tools/oils_test.gd
const Art := preload("res://oils_art.gd")
const ORDER := ["yad", "moy", "smola", "qalampir"]
const LIST := {
	"yad": {"name": "Яд", "price": 60, "tip": "враг теряет здоровье и после удара"},
	"moy": {"name": "Горючее масло", "price": 30, "tip": "намажь и подожги от факела"},
	"smola": {"name": "Смола", "price": 35, "tip": "враг вязнет, горит долго"},
	"qalampir": {"name": "Перец", "price": 45, "tip": "враг чихает и не видит"},
}
const STROKES := 8
const CAP := 3
const SMEAR := 1.05               # столько мажет; смазка легла на RUB
const RUB := 0.72
const HOLD := 0.28
const LIT := {"moy": 14.0, "smola": 20.0}
const LAST := {"yad": 1.4, "moy": 9.0, "smola": 5.0, "qalampir": 4.0}      # сколько держится на враге; у яда промежуток между уколами
const STICK := 0.5
const SNEEZE := 1.7
const STING := 6.0
const NOPE := {"yad": ["bones", "golem", "knight", "jinn", "spark", "marid", "mimic"], "fire": ["golem", "jinn", "spark", "marid", "ajdaha"]}
const DRY := ["gun", "scatter", "pot", "fist"]       # порох и горшок с огнём не мажут
const BOWS := ["bow", "crossbow", "sling", "pipe", "blowpipe"]      # мажут стрелы, а не лук
const FLAMES := ["torch_low", "brazier", "lampstand", "campfire", "tandir", "forge", "horn", "furnace"]

static var own := {}              # флаконы: что -> сколько
static var coat := {}             # оружие -> [чем намазано, на сколько ударов]
static var pick := "yad"
static var lit := 0.0             # сколько ещё горит клинок в руке
static var lit_on := ""
static var rub_on := ""           # какое оружие мажет
static var busy := -1.0           # сколько уже мажет
static var held := 0.0
static var turn := 0.0
static var marks: Array = []      # что на врагах: {e, k, t, n, look}
static var drop_day := -1
static var last_spend := -9.0
static var mate := {}             # что у друга на клинке: {k, lit, till, busy}
static var sent := 0.0
static var told := false


# ---------- сохранение ----------

static func data() -> Dictionary:
	return {"own": own, "coat": coat, "pick": pick, "day": drop_day, "told": told}


static func restore(d) -> void:
	own = {}
	coat = {}
	pick = "yad"
	drop_day = -1
	told = false
	clear()
	if not d is Dictionary:
		return
	if d.get("own") is Dictionary:
		for k in ORDER:
			var n = d["own"].get(k, 0)
			if (n is int or n is float) and n > 0:
				own[k] = mini(CAP, int(n))
	if d.get("coat") is Dictionary:
		for w in d["coat"]:
			var q = d["coat"][w]
			if q is Array and q.size() == 2 and q[0] is String and LIST.has(q[0]) and (q[1] is int or q[1] is float) and q[1] >= 1:
				coat[str(w)] = [q[0], mini(STROKES, int(q[1]))]
	pick = str(d.get("pick", "yad")) if LIST.has(str(d.get("pick", ""))) else "yad"
	drop_day = int(d.get("day", -1)) if d.get("day", -1) is float or d.get("day", -1) is int else -1
	told = d.get("told") is bool and d["told"]


static func clear() -> void:
	lit = 0.0
	lit_on = ""
	busy = -1.0
	held = 0.0
	marks = []
	mate = {}
	last_spend = -9.0


static func have(k: String) -> int:
	return int(own.get(k, 0))


static func gain(k: String, n := 1) -> int:
	var was := have(k)
	own[k] = mini(CAP, was + n)
	if was == 0 and have(pick) == 0:
		pick = k
	return own[k] - was


# ---------- клавиша ----------

static func on() -> bool:
	return busy >= 0.0


static func pace() -> float:
	return 0.45 if on() else 1.0


static func _free(g) -> bool:
	var h = g.hero
	return not h.dead and h.faint_t <= 0.0 and h.hide == null and h.trade == null and h.steal == null and h.pick == null and h.eat_t <= 0.0 and h.ride == null and h.rope == null \
		and h.cover_t <= 0.0 and h.carry == null and g.hero_drag == null and h.roll_t <= 0.0 and h.atk_t <= 0.0 and h.kick_t <= 0.0 and h.hurt_t <= 0.0 and h.charge <= 0.0


static func keys(g, dt: float) -> void:
	if g.net.swapped:
		return
	var free := _free(g)
	if on():
		if not free or g.runes.held(g) != rub_on:
			busy = -1.0
			tell(g)
		else:
			var was := busy
			busy += dt
			if was < RUB and busy >= RUB:
				_laid(g)
			if busy >= SMEAR:
				busy = -1.0
				tell(g)
		return
	turn = maxf(0.0, turn - dt)
	if g.inp.get("coat", false) and free:
		held += dt
		if held >= HOLD and turn <= 0.0:
			turn = 0.42
			_next(g)
	elif held > 0.0:
		if free and held < HOLD:
			tap(g)
		held = 0.0
		turn = 0.0


static func _next(g) -> void:
	var have_ := ORDER.filter(func(k): return have(k) > 0)
	if have_.is_empty():
		return
	pick = have_[(have_.find(pick) + 1) % have_.size()]
	g._sfx("ui_move", null, -8.0)


static func bar(g) -> String:
	var w: String = g.runes.held(g)
	if w == "":
		return "В руке пусто, мазать нечего."
	var d: Dictionary = g._weapon_def()
	if String(d["kind"]) in DRY or String(d["spr"]) in DRY:
		return "Это оружие не мажут."
	return ""


static func tap(g) -> void:
	var why := bar(g)
	if why != "":
		g._say(why, 2.5)
		return
	var w: String = g.runes.held(g)
	var q: Array = coat.get(w, ["", 0])
	if LIT.has(q[0]) and lit <= 0.0 and (pick == q[0] or have(pick) <= 0) and flame(g):      # выбрал другую: мажет её, а не поджигает
		light(g)
		return
	if have(pick) <= 0:
		for k in ORDER:
			if have(k) > 0:
				pick = k
				break
	if have(pick) <= 0:
		g._say("Смазок нет. Их продаёт кузнец Равшан, а масло и смолу делают на верстаке." if q[0] == "" or not LIT.has(q[0]) else "Поджечь клинок: {факел} или встань у огня.", 3.5)
		return
	if q[0] == pick and int(q[1]) >= STROKES:
		g._say("Уже намазано. Поджечь: встань у огня или зажги факел и нажми ещё раз." if LIT.has(pick) else "Уже намазано.", 2.5)
		return
	busy = 0.0
	rub_on = w
	var way: Vector2 = g.inp["aim"] - g.hero.pos      # лицом к нам: видно, что делают руки
	g.hero.face = (0.7 if way.y > absf(way.x) * 0.4 else 0.12) if way.x >= 0.0 else (PI - 0.7 if way.y > absf(way.x) * 0.4 else PI - 0.12)
	g._sfx("rustle", null, -4.0)
	tell(g)


static func _laid(g) -> void:
	if have(pick) <= 0 or rub_on == "":
		return
	own[pick] = have(pick) - 1
	coat[rub_on] = [pick, STROKES]
	lit = 0.0
	g._sfx("drink", null, -8.0)
	g._float("%s: %d" % [LIST[pick]["name"], STROKES], g.hero.pos + Vector2(-44, -112), Art.HUE[pick].lightened(0.35))
	if not told:
		told = true
		g._say("Держи {смазка}, чтобы выбрать другую.", 4.0)
	if LIT.has(pick) and flame(g):
		g._float("Ещё раз: поджечь", g.hero.pos + Vector2(-64, -132), Color("ffc070"))


# огонь под рукой: факел, горящее масло, жаровня, светильник
static func flame(g) -> bool:
	var h = g.hero
	return h.torch == 2 or fire_near(g, h.pos, 92.0) or g.lvl.torches.any(func(t): return t.distance_to(h.pos) < 130.0)


static func fire_near(g, at: Vector2, r: float) -> bool:
	for q in g.torch.pools:
		if q["burn"] > 0.0 and at.distance_to(q["pos"]) < r + float(q["r"]) * 0.5:
			return true
	for f in g.deep.fires:
		if f["pos"].distance_to(at) < r:
			return true
	for p in g.props:
		if p["name"] in FLAMES and not p.get("gone", false) and not p.get("broken", false) and p["pos"].distance_to(at) < r:
			return true
	return false


static func light(g) -> void:
	var w: String = g.runes.held(g)
	var q: Array = coat.get(w, ["", 0])
	if not LIT.has(q[0]) or g.hero.wet_t > 0.0:
		return
	lit = LIT[q[0]]
	lit_on = w
	g._sfx("fire_hit", null, -2.0)
	g.fx.embers(g.hero.pos + Vector2(0, -44), 12, Color("ffc060"), 90.0, 0.6, 50.0)
	g._float("Клинок горит!" if g._weapon_def()["kind"] == "melee" else "Огонь на стрелах!", g.hero.pos + Vector2(-54, -112), Color("ffb050"))
	g._noise(g.hero.pos, 1.4, true)
	tell(g)


static func burning(g) -> bool:
	return lit > 0.0 and lit_on == g.runes.held(g)


# чем намазано то, что в руке: [что, горит ли] или пусто
static func now(g) -> Array:
	var fly = g.hero.runes.get("coat")      # снаряд несёт свою смазку (load_shot)
	if fly is Array:
		return fly
	var q: Array = coat.get(g.runes.held(g), ["", 0])
	return [q[0], burning(g)] if q[0] != "" else []


static func _spend(g, w: String) -> void:
	if not coat.has(w) or g.time - last_spend < 0.14 and g.time >= last_spend:      # один взмах задел троих: ушла одна доля
		return
	last_spend = g.time
	coat[w][1] = int(coat[w][1]) - 1
	if coat[w][1] <= 0:
		coat.erase(w)
		if lit_on == w:
			lit = 0.0
		g._float("Смазка кончилась", g.hero.pos + Vector2(-58, -112), Color("d8ccb4"))
		tell(g)


# выстрел: стрела, камень, болт, дротик, диск и брошенное копьё уносят смазку с собой
static func load_shot(g, runes: Dictionary) -> Dictionary:
	var w: String = g.runes.held(g)
	var q := now(g)
	if not q.is_empty() and w != "":
		runes["coat"] = q
		_spend(g, w)
	return runes


# ---------- удар ----------

static func big(e) -> bool:
	return e.boss != "" or e.job.has("bossy") or e.job.has("brain") and e.job.has("kind") and String(e.job["kind"]) in ["knight", "ajdaha", "demon", "marid", "dev", "golem"] or e.job.get("big", false) or e.job.get("boss", false)


static func kind(g, e) -> String:
	return g.Weak.kind(e) if not e.job.has("kind") else String(e.job["kind"])


static func hit(g, e) -> void:
	var q := now(g)
	if q.is_empty():
		return
	if not g.hero.runes.has("coat"):
		_spend(g, g.runes.held(g))
	if e.hp <= 0 or e.dead:
		return
	if q[1]:
		burn(g, e, 3 if q[0] == "moy" else 2)
	else:
		put(g, e, q[0])


static func mark(e, k: String):
	for q in marks:
		if is_same(q["e"], e) and q["k"] == k:
			return q
	return null


static func _wipe(e, k: String) -> void:
	for q in marks:
		if is_same(q["e"], e) and q["k"] == k:
			q["gone"] = true
	marks = marks.filter(func(q): return not q.has("gone"))


# смазка попала на врага
static func put(g, e, k: String) -> void:
	var great := big(e)
	if k == "yad" and kind(g, e) in NOPE["yad"]:
		_word(g, e, "Яд не берёт", Color("c8d8b0"))
		return
	if k == "qalampir":
		if kind(g, e) in ["bones", "golem"]:
			_word(g, e, "Чихать нечем", Color("ffc8a0"))
			return
		_pepper(g, e, great or g.Copper._big(e))
		return
	var q = mark(e, k)
	var fresh: bool = q == null
	if fresh:
		q = {"e": e, "k": k, "t": LAST[k], "n": 0, "look": false, "born": g.time}
		marks.append(q)
	if k == "yad":
		q["n"] = (2 if great else 3) + (2 if mark(e, "smola") != null else 0)
	else:
		q["t"] = LAST[k]
	if fresh:
		_word(g, e, {"yad": "Отравлен", "moy": "Весь в масле", "smola": "Увяз!" if not great else "Весь в смоле"}[k], Art.HUE[k].lightened(0.35))
	g._sfx({"yad": "hit_smoke", "moy": "splash", "smola": "splash"}[k], e.pos, -8.0)
	Art.splash(g, e, k)
	_show(g, e, k)


static func _pepper(g, e, great: bool) -> void:
	Art.splash(g, e, "qalampir")
	if great:
		if float(e.job.get("stung", -99.0)) > g.time:
			return
		e.job["stung"] = g.time + STING
		_word(g, e, "Щиплет!", Color("ff9a6a"))
		_hurt(g, e)
		return
	_sneeze(g, e)


# чихает и слепнет; второй раз подряд не выйдет (copper.gd fool: COPED)
static func _sneeze(g, e) -> bool:
	if not g.Copper.fool(g, e, SNEEZE):
		return false
	if e.type == "hound":
		e.fed_t = maxf(e.fed_t, 3.0)
	if mark(e, "qalampir") == null:
		marks.append({"e": e, "k": "qalampir", "t": LAST["qalampir"], "n": 0, "look": false, "born": g.time})
	g._sfx("sneeze", e.pos, -6.0)
	_word(g, e, "Апчхи!", Color("ffb07a"))
	_show(g, e, "qalampir")
	return true


static func _word(g, e, s: String, col: Color) -> void:
	g._float(s, e.pos + Vector2(-32, -118), col)


# укол яда или огня: руны и щиты ни при чём
static func _hurt(g, e) -> void:
	var was: bool = g.runes.deep
	g.runes.deep = true
	g._hurt_enemy(e, 1, Vector2.ZERO, 0.0)
	g.runes.deep = was


# ---------- огонь ----------

static func burn(g, e, n: int, far := true) -> void:
	if e.dead or e.hp <= 0:
		return
	if kind(g, e) in NOPE["fire"]:
		_word(g, e, "Огонь не берёт", Color("ffcf9a"))
		return
	var oil: bool = mark(e, "moy") != null
	var tar: bool = mark(e, "smola") != null
	var hot: bool = mark(e, "qalampir") != null
	n += 2 * int(oil) + 2 * int(tar)
	for k in ["moy", "smola", "qalampir"]:
		_wipe(e, k)
	n = mini(n, 5 if not big(e) else 4)
	var f = null
	for q in g.runes.fires:
		if is_same(q["e"], e):
			f = q
	if f == null:
		g.runes.fires.append({"e": e, "n": n, "t": 0.8})
		g._sfx("fire_hit", e.pos, -4.0)
	else:
		f["n"] = maxi(int(f["n"]), n)
	g.fx.embers(e.pos + Vector2(0, -30), 6, Color("ffb050"), 70.0, 0.5, 40.0)
	_show(g, e, "fire")
	if not far:
		return
	if hot:
		_cloud(g, e)
	if oil or tar:
		for o in g.enemies:
			if o != e and not o.dead and not g._is_civ(o) and o.pos.distance_to(e.pos) < 96.0 and (oil and tar or mark(o, "moy") != null or mark(o, "smola") != null):
				burn(g, o, 1, false)


# перец в огне: облако, чихают все рядом
static func _cloud(g, e) -> void:
	Art.cloud(g, e.pos)
	g.net.acts.tell(g, "oil", "", e.pos, 6.0)
	for o in g.enemies:
		if o != e and not o.dead and not g._is_civ(o) and o.pos.distance_to(e.pos) < 118.0:
			_sneeze(g, o)


# удар по щиту: искра
static func clang(g, e) -> void:
	var q: Array = coat.get(g.runes.held(g), ["", 0])
	if g.net.swapped or g.runes.alien or g.runes.deep or g.hero.runes.has("coat") or not LIT.has(q[0]) or lit > 0.0 or g._weapon_def()["kind"] != "melee":
		return
	g.fx.embers(e.pos + Vector2.from_angle(e.face) * 22.0 + Vector2(0, -40), 14, Color("ffe08a"), 170.0, 0.4, 30.0)
	light(g)


# ---------- каждый кадр ----------

# множитель шага увязшего. Боссов смола не держит
static func drag(e) -> float:
	return 1.0 if marks.is_empty() or big(e) or mark(e, "smola") == null else STICK


static func tick(g, dt: float) -> void:
	Art.step(dt)
	if lit > 0.0:
		lit -= dt
		var w: String = g.runes.held(g)
		if g.hero.wet_t > 0.0 or lit <= 0.0 or w != lit_on:
			if w != lit_on or g.hero.wet_t > 0.0:
				g.fx.smoke(g.hero.pos + Vector2(0, -44), 4, Color(0.7, 0.7, 0.74, 0.5), 10.0, 40.0)
				g._sfx("hit_smoke", null, -8.0)
			else:
				g._float("Догорело", g.hero.pos + Vector2(-32, -112), Color("d8ccb4"))
			lit = 0.0
			coat.erase(lit_on)
			tell(g)
	sent -= dt
	if sent <= 0.0 and (not mate.is_empty() or g.net.there):
		sent = 1.5
		tell(g)
	if not mate.is_empty():
		mate["till"] -= dt
		mate["busy"] = float(mate["busy"]) + dt if float(mate["busy"]) >= 0.0 and float(mate["busy"]) < SMEAR else -1.0
		if mate["till"] <= 0.0:
			mate = {}
	for p in g.projs:      # огненная стрела поджигает лужу масла
		if p["own"] == "hero" and p.has("runes") and p["runes"].get("coat") is Array and p["runes"]["coat"][1]:
			g.torch._touch(p["pos"])
	if marks.is_empty():
		return
	var ready: Array = marks
	marks = marks.filter(func(q): return not q["e"].dead and q["e"] in g.enemies)
	for q in ready:
		var e = q["e"]
		if e.dead or q.has("gone"):
			continue
		if q["k"] in ["moy", "smola"] and not q["look"] and (g.runes.fires.any(func(f): return is_same(f["e"], e)) or _by_fire(g, e)):
			burn(g, e, 1)
			continue
		if q["k"] != "yad":
			q["t"] -= dt
			continue
		if q["look"]:
			q["t"] -= dt
			continue
		q["t"] -= dt * (2.0 if mark(e, "qalampir") != null else 1.0)
		if e.windup > 0.0 and not big(e):
			e.windup += dt * 0.3
		if q["t"] <= 0.0:
			q["n"] = int(q["n"]) - 1
			q["t"] = LAST["yad"]
			Art.pang(g, e)
			_bite(g, e)
	marks = marks.filter(func(q): return q["t"] > 0.0 and (q["k"] != "yad" or q["look"] or q["n"] > 0))


# огонь на полу под врагом: факел, горящая лужа
static func _by_fire(g, e) -> bool:
	for q in g.torch.pools:
		if q["burn"] > 0.0 and g.torch._inside(q, e.pos):
			return true
	for f in g.torch.fly:
		if g.torch._foot(f).distance_to(e.pos) < 40.0:
			return true
	return g.props.any(func(p): return p["name"] == "torch_low" and p["pos"].distance_to(e.pos) < 34.0)


# яд бьёт молча: ни шума, ни драки
static func _bite(g, e) -> void:
	if big(e) or e.job.has("ward") or e.job.has("brain"):
		_hurt(g, e)
		return
	e.flash = 0.12
	g._float("-10", e.pos + Vector2(8, -84), Color("a8e070"))
	e.hp -= 1
	if e.hp <= 0:
		g._kill_enemy(e, false)


# паук раз в день отдаёт каплю яда
static func slain(g, e) -> void:
	if String(e.job.get("kind", "")) == "spider" and drop_day != g.day_n and have("yad") < CAP and not g.net.swapped:
		drop_day = g.day_n
		gain("yad")
		g._float("Яд паука: +1", e.pos + Vector2(-44, -90), Art.HUE["yad"].lightened(0.35))


# ---------- лавка и верстак ----------

# у кузнеца (masters.gd): [что, цена, сколько уже есть]
static func shelf() -> Array:
	return ORDER.map(func(k): return [k, int(LIST[k]["price"]), have(k)])


static func buy(g, k: String) -> bool:
	if g.bank < int(LIST[k]["price"]) or have(k) >= CAP:
		return false
	g.bank -= int(LIST[k]["price"])
	gain(k)
	g._save()
	return true


# ---------- друг ----------

# что на моём клинке: 1..4 смазка, +10 горит, +20 сейчас мажу
static func tell(g) -> void:
	if g.net.swapped or not g.net.there:
		return
	var q: Array = coat.get(g.runes.held(g), ["", 0])
	g.net.acts.tell(g, "coat", "", g.hero.pos, float(ORDER.find(pick if on() else q[0]) + 1 + (10 if burning(g) else 0) + (20 if on() else 0)))


static func mate_coat(k: float) -> void:
	var n := int(k)
	var i := n % 10
	if i < 1 or i > ORDER.size():
		mate = {}
		return
	var was: float = float(mate.get("busy", -1.0))
	mate = {"k": ORDER[i - 1], "lit": n % 20 >= 10, "till": 4.0, "busy": (was if was >= 0.0 else 0.0) if n >= 20 else -1.0}


static func _show(g, e, k: String) -> void:
	g.net.acts.tell(g, "oil", "", e.pos, float(ORDER.find(k) + 1 if k != "fire" else 5))


# друг чем-то намазал врага: у меня он вязнет, а от моего огня вспыхнет. Урон яда и огня считает компьютер друга
static func mate_hit(g, at: Vector2, k: float) -> void:
	var n := int(k)
	if n == 6:
		Art.cloud(g, at)
		return
	var best = null
	for e in g.enemies:
		if not e.dead and not g._is_civ(e) and e.pos.distance_to(at) < 90.0 and (best == null or e.pos.distance_to(at) < best.pos.distance_to(at)):
			best = e
	if best == null or n < 1 or n > 5:
		return
	if n == 5:
		for q in ["moy", "smola", "qalampir"]:
			_wipe(best, q)
		Art.flare(best)
		return
	var what: String = ORDER[n - 1]
	Art.splash(g, best, what)
	var q = mark(best, what)
	if q == null:
		q = {"e": best, "k": what, "t": 0.0, "n": 3, "look": what == "yad", "born": g.time}
		marks.append(q)
	q["t"] = maxf(float(q["t"]), LAST[what] * (3.0 if what == "yad" else 1.0))


# ---------- вид ----------

static func pose() -> Array:
	var u := clampf(busy / SMEAR, 0.0, 1.0)
	var f := lerpf(6.0, 13.0, u / 0.12)
	if u > 0.88:
		f = lerpf(18.0, 24.0, (u - 0.88) / 0.12)
	elif u > 0.12:
		f = 13.0 + 3.0 * absf(sin((u - 0.12) / 0.76 * PI * 3.0))      # три прохода ветошью
	return ["smooth_reload", clampi(roundi(f), 0, 24)]


# чем красить оружие, которое сейчас рисуют: своё или друга
static func look(g) -> Dictionary:
	if g.net.swapped:
		return {} if mate.is_empty() or float(mate["busy"]) >= 0.0 else {"k": mate["k"], "lit": mate["lit"]}
	var q: Array = coat.get(g.runes.held(g), ["", 0])
	return {} if q[0] == "" or String(g._weapon_def()["kind"]) in BOWS else {"k": q[0], "lit": burning(g)}


# свет горящего клинка
static func light_at(g, p: Vector2) -> float:
	return g.torch._pool(p, g.hero.pos, 250.0, 0.9) if burning(g) else 0.0


# цвет дуги взмаха
static func tone(g) -> Color:
	var q := look(g)
	return Color("ff8a2a") if q["lit"] else (Art.HUE[q["k"]] if q["k"] != "smola" else Color("6a4a50"))


static func rubbing(g) -> bool:
	return on() if not g.net.swapped else not mate.is_empty() and float(mate["busy"]) >= 0.0


static func rub(g, c: CanvasItem, hand: Vector2) -> void:
	if g.net.swapped:
		Art.rub(g, c, hand, mate["k"], clampf(float(mate["busy"]) / SMEAR, 0.0, 1.0))
	else:
		Art.rub(g, c, hand, pick, clampf(busy / SMEAR, 0.0, 1.0))


static func lights(g, list: Array) -> void:
	var cam: Vector2 = g.cam_view
	for q in [[g.hero, burning(g)], [g.net.ghost, mate.get("lit", false)]]:
		if q[1] and q[0] != null and q[0].torch != 2:
			list.append([Vector4(q[0].pos.x - cam.x, q[0].pos.y - cam.y - 34.0, 250.0, 0.7 + 0.05 * sin(g.time * 15.0)), Color(1.0, 0.56, 0.28, 0.5)])
