extends RefCounted
# Люди лавки: продавец (его правила в shop.gd), сторож и зазывала. Платишь каждый день из кассы, чем дороже человек, тем лучше работает.
# Продавец торгует без хозяина, сторож прогоняет ночных гостей, зазывала ведёт с улицы покупателей.
const TS := 48.0
const ROLES := {
	"man": {"name": "Продавец", "why": "Торгует, пока тебя нет. Дешёвый подворовывает и продаёт хуже."},
	"guard": {"name": "Сторож", "why": "Ночью гонит разбойников, прячет краденое от обыска и дерётся рядом с тобой.", "wage": [5, 10, 18],
		"men": [["Довуд", "citizen2"], ["Ильхом", "citizen"], ["Норбек", "smith"], ["Пахлавон Тохир", "smith"], ["Сирож", "citizen2"]]},
	"crier": {"name": "Зазывала", "why": "Стоит у ворот и зовёт людей: покупателей больше.", "wage": [4, 9, 16],
		"men": [["Кадыр", "citizen"], ["Шарофат", "trader_w"], ["Хамид", "citizen2"], ["Ойша", "citizen_w"], ["Болта", "elder"]]},
}
const RANK := ["новичок", "бывалый", "мастер"]
const EAGER := [0.85, 1.0, 1.2]      # как охотно у продавца покупают
const FLOW := [1.25, 1.5, 1.8]       # во сколько раз больше людей приводит зазывала
const HOLD := [0.4, 0.65, 0.9]       # как часто сторож не пускает ночных гостей
const BEAT := [3.6, 2.7, 1.9]        # раз во сколько секунд сторож бьёт, если дерутся во дворе
const CHASE := [110.0, 145.0, 185.0]  # как быстро сторож бежит за вором
const CALLS := ["Заходи, не скупись!", "Свежий товар!", "Даром отдаём!"]


# из сохранения или письма друга: битое отбрасываем
static func clean(d) -> Dictionary:
	var out := {}
	if not d is Dictionary:
		return out
	for role in ["guard", "crier"]:
		var m = d.get(role)
		if not m is Dictionary or not ROLES[role]["men"].any(func(q): return q[1] == str(m.get("style", ""))):
			continue
		var lv = m.get("lv", 0)
		var wage = m.get("wage", 0)
		if (lv is float or lv is int) and (wage is float or wage is int):
			out[role] = {"nm": str(m.get("nm", "")).left(20), "style": str(m["style"]), "lv": clampi(int(lv), 0, 2), "wage": clampi(int(wage), 1, 99)}
	return out


static func who(lot: Dictionary, role: String) -> Dictionary:
	return lot["shop"]["man"] if role == "man" else lot["shop"]["crew"].get(role, {})


static func lv(lot: Dictionary, role: String) -> int:
	var m := who(lot, role)
	return -1 if m.is_empty() else int(m.get("lv", 1))


static func eager(lot: Dictionary) -> float:
	var n := lv(lot, "man")
	return 1.0 if n < 0 else EAGER[n]


static func flow(lot: Dictionary) -> float:
	var n := lv(lot, "crier")
	return 1.0 if n < 0 else FLOW[n]


# кто сегодня ищет работу: трое, от дешёвого к дорогому
static func hands(g, lot: Dictionary, role: String) -> Array:
	if role == "man":
		return g.Shop.hands(g, lot)
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s %d %s" % [lot["id"], g.day_n, role])
	var men: Array = ROLES[role]["men"]
	var from := r.randi() % men.size()
	var out := []
	for k in 3:
		var q: Array = men[(from + k) % men.size()]
		out.append({"nm": q[0], "style": q[1], "lv": k, "wage": int(ROLES[role]["wage"][k])})
	return out


# утро: сторож и зазывала получают своё. Не из чего — уходят
static func wages(g, lot: Dictionary) -> void:
	var s: Dictionary = lot["shop"]
	for role in s["crew"].keys():
		var m: Dictionary = s["crew"][role]
		if int(s["till"]) >= int(m["wage"]):
			s["till"] = int(s["till"]) - int(m["wage"])
		elif g.bank >= int(m["wage"]):
			g.bank -= int(m["wage"])
		else:
			g.Shop.note(g, lot, "%s ушёл: платить нечем" % m["nm"])
			s["crew"].erase(role)


# ночные гости у ворот: true — сторож никого не пустил
static func holds(g, lot: Dictionary, kind: String) -> bool:
	var n := lv(lot, "guard")
	if n < 0 or randf() >= HOLD[n]:
		return false
	g.Shop.note(g, lot, "сторож спрятал краденое: обыск ничего не нашёл" if kind == "guards" else "сторож прогнал гостей: %s" % g.Shop.CRIMES[kind])
	return true


# ---------- люди во дворе ----------

static func arrive(g, lot: Dictionary) -> void:
	if not who(lot, "guard").is_empty():
		_stand(g, lot, "guard")
	if not who(lot, "crier").is_empty() and g._is_day():
		_stand(g, lot, "crier")


static func body(g, role: String):
	for e in g.enemies:
		if e.job.get("crew", "") == role and not e.dead and not e.gone:
			return e
	return null


static func _stand(g, lot: Dictionary, role: String) -> void:
	var gate: Vector2 = g.Yard.foot(g, g.Yard.GATE)
	var at := gate + (Vector2(-34, -30) if role == "guard" else Vector2(82, -30))
	var m := who(lot, role)
	var e = g.Strangers._man(g, m["style"], at.x / TS, at.y / TS, _watch if role == "guard" else _call, {"crew": role, "post": at, "to": at, "t": 3.0})
	e.nm = m["nm"]
	point(g, e, "%s %s" % [ROLES[role]["name"], m["nm"]], func(gm): menu(gm, gm.Yard.here(gm), role))


# E рядом с человеком открывает разговор с ним
static func point(g, e, label: String, use: Callable) -> void:
	var p := {"name": "block", "id": "", "pos": e.pos, "cols": [], "los": false, "kind": "use", "taken": false, "t": 0.0, "label": label, "worker": e}
	p["draw"] = func(_c, q):
		q["pos"] = e.pos + Vector2(0, 2)
		if e.gone or e.dead:
			q["kind"] = "deco"
	p["use"] = func(gm, _q): use.call(gm)
	g.props.append(p)


# сторож ходит вдоль ворот, а в драке встаёт рядом с гостем
static func _watch(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	j["t"] -= dt
	var raid: Dictionary = g.Shop.live_raid
	if not raid.is_empty():
		var foes: Array = raid["foes"].filter(func(q): return not q.dead and not q.gone)
		if foes.is_empty() or raid["kind"] == "guards":
			e.moving = false
			return
		foes.sort_custom(func(a, b): return a.pos.distance_to(e.pos) < b.pos.distance_to(e.pos))
		var foe = foes[0]
		if foe.pos.distance_to(e.pos) > 56.0:
			g._follow(e, foe.pos, 120.0, dt)
			return
		e.moving = false
		e.face = (foe.pos - e.pos).angle()
		if j["t"] <= 0.0:
			j["t"] = BEAT[maxi(0, lv(raid["lot"], "guard"))]
			g.runes.strange(func(): g._hurt_enemy(foe, 1, e.pos.direction_to(foe.pos), 0.5))
			g._sfx("hit_blunt", foe.pos, -2.0)
		return
	var rogue = g.Shop.Guests.runner(g)      # вор с товаром: сторож бежит наперерез
	if rogue != null:
		if rogue.pos.distance_to(e.pos) < 40.0:
			e.moving = false
			g._float("Стой!", e.pos + Vector2(-20, -110), Color("ffe08a"))
			g.Shop.Guests.caught(g, rogue)
		else:
			g._follow(e, rogue.pos, CHASE[maxi(0, lv(g.Yard.here(g), "guard"))], dt)
		return
	if j["t"] <= 0.0:
		j["t"] = randf_range(4.0, 8.0)
		j["to"] = j["post"] + Vector2(randf_range(-70.0, 30.0), randf_range(-26.0, 0.0))
	e.moving = false
	if e.pos.distance_to(j["to"]) > 12.0:
		var was: Vector2 = e.pos
		g._follow(e, j["to"], 46.0, dt)
		if e.pos.distance_to(was) < 0.1:
			j["to"] = e.pos      # упёрся в постройку: постоит тут


static func _call(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	j["t"] -= dt
	e.moving = false
	e.face = PI / 2.0 + sin(g.time * 0.8) * 0.9
	if not g._is_day():
		e.gone = true
	elif j["t"] <= 0.0 and g.Shop.live_raid.is_empty():
		j["t"] = randf_range(9.0, 14.0)
		g._float(CALLS[randi() % CALLS.size()], e.pos + Vector2(-50, -100), Color("ffe08a"))


# ---------- нанять и рассчитать ----------

static func menu(g, lot: Dictionary, role: String) -> void:
	var m := page(g, lot, role)
	var man := who(lot, role)
	g.Talk.open(g, body(g, role), ROLES[role]["name"] if man.is_empty() else String(man["nm"]), "merchant" if man.is_empty() else String(man["style"]), m["line"], m["opts"])


static func staff(g, lot: Dictionary) -> Dictionary:
	var opts := []
	for role in ROLES:
		var m := who(lot, role)
		opts.append({"t": "%s: %s" % [ROLES[role]["name"], "нанять" if m.is_empty() else "%s, %s" % [m["nm"], RANK[lv(lot, role)]]], "sub": "" if m.is_empty() else "%d в день" % int(m["wage"]), "act": func(): return page(g, lot, role)})
		if not m.is_empty():
			opts[-1]["face"] = [m["nm"], m["style"]]
	opts.append(g.Shop._back(g, lot))
	return {"line": "Платишь каждое утро из кассы. Чем дороже человек, тем лучше работает.", "opts": opts}


static func page(g, lot: Dictionary, role: String) -> Dictionary:
	if role == "man":
		return g.Shop._staff(g, lot)
	var m := who(lot, role)
	var opts := []
	if not m.is_empty():
		opts.append({"t": "Рассчитать", "act": func():
			fire(g, lot, role)
			return staff(g, lot)})
		opts.append({"t": "Назад", "act": func(): return staff(g, lot)})
		return {"line": "%s, %s, %d в день. %s" % [m["nm"], RANK[int(m["lv"])], int(m["wage"]), _worth(role, int(m["lv"]))], "opts": opts}
	for w in hands(g, lot, role):
		opts.append({"face": [w["nm"], w["style"]], "t": "%s, %s" % [w["nm"], RANK[w["lv"]]], "sub": "%d в день" % w["wage"], "act": func():
			hire(g, lot, role, w)
			return staff(g, lot)})
	opts.append({"t": "Назад", "act": func(): return staff(g, lot)})
	return {"line": ROLES[role]["why"], "opts": opts}


static func _worth(role: String, n: int) -> String:
	return "Не пускает ночных гостей %d раз из 10." % int(round(HOLD[n] * 10.0)) if role == "guard" else "Покупателей больше на %d%%." % int(round((FLOW[n] - 1.0) * 100.0))


static func hire(g, lot: Dictionary, role: String, w: Dictionary) -> void:
	lot["shop"]["crew"][role] = w
	g.Shop.note(g, lot, "нанят %s: %s" % [String(ROLES[role]["name"]).to_lower(), w["nm"]])
	if g.Yard.here(g) == lot and body(g, role) == null and (role == "guard" or g._is_day()):
		_stand(g, lot, role)
	g._sfx("ui_ok", null, -4.0)
	g._save()


static func fire(g, lot: Dictionary, role: String) -> void:
	lot["shop"]["crew"].erase(role)
	var e = body(g, role)
	if e != null:
		e.gone = true
	g._save()
