extends RefCounted
# Сколько лежит еда. У каждой свой срок в днях; летом она портится почти вдвое быстрее, зимой вдвое медленнее.
# Готовая портится в сумке и в сундуках, урожай в запасах. Соль, сушка и орехи терпят месяцами, лепёшка дольше плова.
# Яхчал — ледник, как в старину: толстые глиняные стены и лёд. Еда в нём лежит втрое дольше, запасы с грядок тоже,
# пока есть лёд. Зимой лёд копится сам, летом тает; привезти с гор можно за монеты. Сушильня делает еду впрок.
const COOKED := {"shirguruch": 1.0, "lagman": 1.0, "shurpa": 2.0, "barak": 2.0, "plov": 2.0, "manty": 2.0, "samsa": 3.0, "qsamsa": 3.0, "baliq": 2.0, "shashlik": 3.0,
	"grapes": 3.0, "melon": 6.0, "non": 5.0, "kompot": 7.0, "quruq": 60.0, "yongoq": 60.0, "tuzbaliq": 30.0}
const RAW := {"sut": 2.0, "fish": 2.0, "tut": 2.0, "gilos": 3.0, "uzum": 3.0, "orik": 3.0, "shaftoli": 3.0, "tuxum": 5.0, "nok": 6.0, "sabzi": 6.0, "qovun": 6.0, "tarvuz": 6.0,
	"piyoz": 8.0, "turp": 8.0, "olma": 8.0, "anor": 10.0, "qovoq": 14.0, "jun": 9999.0, "qimiz": 4.0, "par": 9999.0, "pat": 9999.0}
const RATE := [1.0, 1.7, 1.0, 0.5]      # весна, лето, осень, зима
const ICED := 0.33
const FULL := 14.0           # на столько дней хватает полного ледника
const LOAD := 5.0            # привезли с гор
const FEE := 12
const DRY := {"olma": "quruq", "orik": "quruq", "uzum": "quruq", "shaftoli": "quruq", "gilos": "quruq", "tut": "quruq", "qovun": "quruq", "nok": "quruq", "fish": "tuzbaliq"}
const HANG := 6              # столько висит разом

static var ice := 0.0
static var upto := 0         # по какой день всё посчитано
static var hung: Array = []  # сушится: {id, day}
static var wait := 0.0


static func data() -> Dictionary:
	return {"ice": ice, "upto": upto, "hung": hung}


static func restore(g, d) -> void:
	ice = 0.0
	upto = g.day_n
	hung = []
	wait = 0.0
	if not d is Dictionary:
		return
	ice = clampf(float(d.get("ice", 0.0)), 0.0, FULL)
	upto = clampi(int(d.get("upto", g.day_n)), 0, g.day_n)
	if d.get("hung") is Array:
		for q in d["hung"].slice(0, HANG):
			if q is Dictionary and DRY.has(str(q.get("id", ""))):
				hung.append({"id": str(q["id"]), "day": int(q.get("day", g.day_n))})


static func U():
	return load("res://burrow.gd")


# стоит ли в логове ледник
static func built() -> bool:
	var b: Dictionary = U().lot["blocks"]
	return b.keys().any(func(k): return b[k][0] == "yaxchal" and int(b[k][1]) > 0)


static func rate(g, day: int, cold := false) -> float:
	return RATE[_season(g, day)] * (ICED if cold else 1.0)


static func _season(g, day: int) -> int:
	return g.Seasons.of_day(day) if g.season_force < 0 else g.season_force


static func span(id: String) -> float:
	return COOKED.get(id, RAW.get(id, 3.0))


# надбавки к запасам с грядок: дастархан, кошка от мышей, кладовая
static func bonus(g) -> float:
	return (2.0 if g._has_furn("dastarkhan") else 0.0) + (1.0 if g._pen_has("cat") else 0.0) + g.Yard.Burrow.Grow.plus("store")


# сколько вещь уже «прожила» к сегодняшнему дню
static func age(g, it: Dictionary) -> float:
	if it.has("age"):
		return float(it["age"])
	var out := 0.0
	for d in range(maxi(int(it.get("day", g.day_n)), g.day_n - 90), g.day_n):
		out += rate(g, d)
	return out


# сколько дней ещё протянет при сегодняшней погоде
static func left(g, it: Dictionary, id: String, cold := false, more := 0.0) -> int:
	return maxi(1, floori((span(id) + more - age(g, it)) / rate(g, g.day_n, cold)) + 1)


static func days(n: int) -> String:
	return "%d %s" % [n, "день" if n % 10 == 1 and n % 100 != 11 else ("дня" if n % 10 in [2, 3, 4] and not n % 100 in [12, 13, 14] else "дней")]


static func about(g, it: Dictionary, id: String, cold := false) -> String:
	if it.get("bad", false):
		return "испортилось"
	var n := left(g, it, id, cold)
	return "не портится" if n > 90 else ("съешь сегодня" if n <= 1 else "ещё " + days(n))


# ---------- каждое утро ----------

static func tick(g, dt: float) -> void:
	wait -= dt
	if wait > 0.0 or upto >= g.day_n:
		return
	wait = 1.0
	var s := sync(g)
	if s != "":
		if g.mode == "lair":
			g._lair_say(s)
		elif not g.wanted:
			g._say(s, 5.0)


# прожить все дни до сегодняшнего. Вернёт, что испортилось
static func sync(g) -> String:
	if g.foreign or g.lvl != null and g.lvl.key == "school":
		return ""
	if upto <= 0 or upto > g.day_n:
		upto = g.day_n
	var lost := {}
	while upto < g.day_n:
		var d := upto
		upto += 1
		var cold := built() and ice > 0.0
		_raw(g, d, cold, lost)
		var seen: Array = []
		for it in g.hero.inv + g.stock_inv:
			if it.get("k", "") == "food" and not seen.any(func(q): return is_same(q, it)):
				seen.append(it)
				_cooked(g, it, d, false, lost)
		for lot in [U().lot] + g.Yard.lots:
			if lot.get("own", "") != "":
				continue
			for k in lot.get("boxes", {}):
				var iced: bool = cold and lot["blocks"].get(k, [""])[0] == "yaxchal"
				_box(g, lot["boxes"][k], d, iced, lost)
		U().Gears.Depot.older(g, d, lost)      # и та, что едет по лентам
		if built():
			ice = clampf(ice + (3.0 if _season(g, d) == 3 else -RATE[_season(g, d)]), 0.0, FULL)
	if lost.is_empty():
		return ""
	return "Испортилось: " + ", ".join(lost.keys().map(func(id): return "%s %d" % [title(g, id), lost[id]])) + "."


static func title(g, id: String) -> String:
	if id == "fish":
		return "рыба"
	return String(g.CROPS[id]["name"] if g.CROPS.has(id) else g.GOODS[id]["name"]).to_lower()


static func _raw(g, d: int, cold: bool, lost: Dictionary) -> void:
	var keep := []
	var more := bonus(g)
	for it in g.pantry:
		if _older(g, it, d, cold) > span(it["id"]) + more:
			lost[it["id"]] = int(lost.get(it["id"], 0)) + 1
		else:
			keep.append(it)
	g.pantry = keep


static func _older(g, it: Dictionary, d: int, cold: bool) -> float:
	if not it.has("age"):
		var was := 0.0
		for q in range(maxi(int(it.get("day", d)), d - 90), d):
			was += rate(g, q)
		it["age"] = was
	if d >= int(it.get("day", d)):
		it["age"] = float(it["age"]) + rate(g, d, cold)
	return it["age"]


static func _cooked(g, it: Dictionary, d: int, cold: bool, lost: Dictionary) -> void:
	if it.get("bad", false):
		return
	it["age"] = float(it.get("age", 0.0)) + rate(g, d, cold)
	if it["age"] > span(it["id"]):
		it["bad"] = true
		lost[it["id"]] = int(lost.get(it["id"], 0)) + 1


# сундук: готовое тухнет стопками, поэтому испорченное съезжает в свою ячейку
static func _box(g, box: Dictionary, d: int, cold: bool, lost: Dictionary) -> void:
	for n in box.keys():
		var p: Dictionary = box[n]
		if p["k"] == "food":
			for it in p["list"]:
				_cooked(g, it, d, cold, lost)
			var bad: Array = p["list"].filter(func(it): return it.get("bad", false))
			if bad.is_empty() or bad.size() == p["list"].size():
				continue
			p["list"] = p["list"].filter(func(it): return not it.get("bad", false))
			for q in 48:
				if not box.has(str(q)) and q < 24:
					box[str(q)] = {"k": "food", "id": p["id"], "list": bad}
					bad = []
					break
			if not bad.is_empty():      # разложить негде: вся стопка пропахла
				for it in p["list"]:
					it["bad"] = true
				p["list"].append_array(bad)
		elif p["k"] == "pouch" and String(p["id"]).begins_with("herb:"):
			var id := String(p["id"]).get_slice(":", 1)
			var was: int = p["list"].size()
			p["list"] = p["list"].filter(func(it): return _older(g, it, d, cold) <= span(id))
			if was > p["list"].size():
				lost[id] = int(lost.get(id, 0)) + was - p["list"].size()
			if p["list"].is_empty():
				box.erase(n)


# ---------- яхчал ----------

static func note() -> String:
	return "льда на %s" % days(ceili(ice)) if ice > 0.0 else "лёд растаял"


static func icehouse(g, lot: Dictionary, k: String, at: Vector2) -> Dictionary:
	var winter: bool = g.season() == 3
	return {"kind": "yaxchal", "cell": k, "pos": at, "r": 72.0, "verb": "открыть яхчал", "info": note() + " · " + ("еда лежит втрое дольше" if ice > 0.0 else "без льда не холодит"),
		"alt": "" if ice > FULL - 1.0 else ("наколоть льда" if winter else "лёд с гор: %d монет" % FEE), "alt_act": func(): return fill(g),
		"act": func():
			g.pause.Coffer.open(g, lot, k)
			return true, "keep": true, "fail": ""}


static func fill(g) -> bool:
	if g.foreign:
		return false
	var free: bool = g.season() == 3
	if not free and g._means() < FEE:
		g._lair_say("Лёд с гор стоит %d монет." % FEE)
		return false
	if not free:
		g._spend(FEE)
	ice = minf(FULL, ice + LOAD)
	g._sfx("stick", null, -2.0)
	g._lair_say("%s: %s." % ["Наколол льда на замёрзшем арыке" if free else "Погонщик привёз лёд с гор", note()])
	g._save()
	return true


# ---------- сушильня ----------

static func rack(g, at: Vector2) -> Dictionary:
	var ready: Array = hung.filter(func(q): return int(q["day"]) < g.day_n)
	var raw: Array = g.pantry.filter(func(it): return DRY.has(it["id"]))
	var o := {"kind": "sushila", "pos": at, "r": 72.0, "keep": true, "fail": ""}
	if not ready.is_empty():
		return o.merged({"verb": "снять сушёное: %d" % ready.size(), "info": "лежит месяцами", "act": func(): return take(g)})
	if not hung.is_empty():
		return o.merged({"verb": "сушится до утра", "info": "висит %d из %d" % [hung.size(), HANG], "act": func(): return hang(g)})
	return o.merged({"verb": "повесить сушиться", "info": "готово для сушки: %d" % raw.size() if not raw.is_empty() else "нужны фрукты с сада или рыба", "act": func(): return hang(g)})


static func hang(g) -> bool:
	var n := 0
	for it in g.pantry.duplicate():
		if hung.size() >= HANG:
			break
		if DRY.has(it["id"]):
			g.pantry.erase(it)
			hung.append({"id": it["id"], "day": g.day_n})
			n += 1
	if n == 0:
		g._lair_say("Сушильня полна, жди утра." if hung.size() >= HANG else "Сушить нечего: принеси урюк, яблоки, виноград или рыбу.")
		return true
	g._sfx("rustle", null, 0.0)
	g._lair_say("Повесил: %d. К утру высохнет и будет лежать месяцами." % n)
	g._save()
	return true


static func take(g) -> bool:
	var n := 0
	for q in hung.duplicate():
		if int(q["day"]) < g.day_n and g.pause.store_food(g, DRY[q["id"]], false):
			hung.erase(q)
			n += 1
	g._sfx("rustle", null, 0.0)
	g._lair_say("Снял впрок: %d. Лежит в сумке и не портится." % n if n > 0 else "В сумке нет места.")
	g._save()
	return true
