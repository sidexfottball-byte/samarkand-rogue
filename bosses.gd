extends RefCounted
# Пять боссов города. У каждого свой зал, своя повадка и два пути: силой или хитростью.
#   Сила: каждый удар сперва виден на полу (красный круг, клин или полоса), потом бьёт. Устал или попался — стой и бей.
#   Хитрость: вещь со дна тайника (vaults.gd). В зале есть место, куда её положить.
# Зал — дом изнутри (houses.gd, kind "boss"). Бой идёт, пока F не пуст.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Art := preload("res://vault_art.gd")
const Vaults := preload("res://vaults.gd")
const Places := preload("res://places.gd")
const Strangers := preload("res://strangers.gd")
const Talk := preload("res://talk.gd")
const Arcs := preload("res://boss_arcs.gd")
const Looks := preload("res://boss_looks.gd")
const Captive := preload("res://captive.gd")
const Father := preload("res://father.gd")
const Unstick := preload("res://unstick.gd")
const W := 22
const H := 12
const LIST := {
	"bazaar": {"hall": "Дом менялы", "name": "Меняла Абдулла-бай", "style": "changer", "wid": "mace", "armed": false, "hp": 50, "at": Vector2(20.5, 11.3), "floor": "planks",
		"cry": "Моё серебро! Нукер, держи вора!", "use": "Раскрыть двойную книгу на столе"},
	"registan": {"hall": "Караульня", "name": "Начальник ночной стражи", "style": "captain", "wid": "sabre", "armed": true, "hp": 67, "at": Vector2(59.4, 18.3), "floor": "tile",
		"cry": "Рычит. На шее ключи и фонарь.", "beast": true, "use": "Показать приказ с печатью"},
	"slums": {"hall": "Берлога атамана", "name": "Атаман Кара-Буран", "style": "bandit", "wid": "sabre", "armed": true, "hp": 62, "at": Vector2(30.8, 18.3), "floor": "clay",
		"cry": "Один? Ко мне? Уважаю. Режь его!", "use": "Высыпать утаённую долю"},
	"observatory": {"hall": "Зал звездочёта", "name": "Звездочёт эмира", "style": "elder", "wid": "dagger", "armed": false, "hp": 49, "at": Vector2(40.0, 4.3), "floor": "marble",
		"cry": "Звёзды сказали: сегодня ты сгоришь.", "use": "Вставить кривую линзу"},
	"palace": {"hall": "Тронный зал", "name": "Зулмат-бек", "style": "emir", "wid": "sabre", "armed": true, "hp": 93, "at": Vector2(-1, -1), "floor": "marble",
		"cry": "Вор? В моём дворце? Живым не выйдешь!", "use": "Отпереть лебёдку крюком"},
}
const PAY := {"bazaar": [160, 220], "registan": [90, 60], "slums": [110, 140], "observatory": [90, 90], "palace": [0, 0]}      # силой, хитростью

const Glory := preload("res://glory.gd")
static var off := false            # в проверках Зулмат-бек в зал не зовёт
static var quiet := false          # вошёл тайком (tale.gd): хозяина нет дома, бой начнёт caught
static var woke := false           # во дворце у него сняли перстень или ударили со спины: сейчас начнётся бой
static var beaten := {}            # ключ -> "force" или "trick"
static var lost := {}              # сколько раз проиграл
static var F := {}                 # идёт бой


static func restore(d) -> void:
	beaten = {}
	lost = {}
	F = {}
	if d is Dictionary:
		for k: Variant in d.get("beaten", {}):
			if LIST.has(str(k)):
				beaten[str(k)] = "trick" if str(d["beaten"][k]) == "trick" else "force"
		for k: Variant in d.get("lost", {}):
			if LIST.has(str(k)):
				lost[str(k)] = int(d["lost"][k])


static func data() -> Dictionary:
	# победа без награды ещё не победа: вышел раньше, и бой ждёт заново
	var done := beaten.duplicate()
	if pending():
		done.erase(F["key"])
	return {"beaten": done, "lost": lost}


# босс уже упал, а награду или перстень вор ещё не взял
static func pending() -> bool:
	return not F.is_empty() and F["over"] != "" and F["win"] <= 0.0 and not F.get("far", false)


static func on(g) -> bool:
	return not F.is_empty() and g.houses.on


static func at(g, x: float, y: float) -> Vector2:
	return (Vector2(g.houses.plan.vault_at) + Vector2(x, y)) * TS


# ---------- вход ----------

static func fill(g, id: String) -> void:
	if not LIST.has(id) or LIST[id]["at"].x < 0.0 or beaten.has(id):
		return
	var b: Dictionary = LIST[id]
	var spot := _wall(g, b["at"])
	if spot.x < 0.0:
		return
	var p := Places._use(g, "boss_gate", spot.x, spot.y, [[Vector2(0, -8), 16.0]], "Войти: %s" % b["hall"], func(gm, q): _knock(gm, id, q["pos"] + Vector2(0, 30)))
	p["draw"] = func(c, q):
		var rug := -1.0      # берлога за ковром: 0 висит, 1 отодвинут
		if g.Tale.hidden(g, id):
			rug = g.Stage.on["v"].get("rug", 0.0) if not g.Stage.on.is_empty() else 0.0
		elif id == "slums" and g.Tale.seen(g, "water"):
			rug = 1.0
		q["kind"] = "deco" if rug >= 0.0 and rug < 1.0 else "use"      # пока висит ковёр, двери как бы нет
		if rug != 0.0:
			Pix.shadow(c, q["pos"] + Vector2(0, -2), 34.0, 0.4)
			Art.spr(c, "gate:" + id, q["pos"] + Vector2(0, 2))
		if rug >= 0.0:
			g.Stage.Water.rug(c, q["pos"] + Vector2(0, 2), rug)
	p["glow"] = func(): return [p["pos"] + Vector2(0, -40), 130.0, 0.0 if g.Tale.hidden(g, id) else 0.6 + 0.08 * sin(g.time * 4.0), Color(1.0, 0.6, 0.35)]


# дверь стоит в стене: над ней две плитки камня, перед ней свободно. Место подобрано руками, занято — ближайшее
static func _wall(g, near: Vector2) -> Vector2:
	var at0: Vector2 = (near + g.build_off) * TS
	for q in g.props:      # горшок у стены подвинется
		if q["name"] == "plant" and q["pos"].distance_to(at0) < 100.0:
			q["pos"] += Vector2(-98, 8)
	if _fits(g, near, 44.0):
		return near
	var best := Vector2(-1, -1)
	var far := 18.0
	for x in range(int(near.x) - 16, int(near.x) + 17):
		for y in range(int(near.y) - 14, int(near.y) + 15):
			var v := Vector2(x + 0.5, y + 0.3)
			if v.distance_to(near) < far and _fits(g, v, 74.0):
				far = v.distance_to(near)
				best = v
	return best


static func _fits(g, v: Vector2, room: float) -> bool:
	var p: Vector2 = (v + g.build_off) * TS
	var t: Vector2i = g.lvl.tile_of(p)
	for k in range(-1, 2):
		if g.lvl.is_floor(t.x + k, t.y - 1) or g.lvl.is_floor(t.x + k, t.y - 2) or not g.lvl.is_floor(t.x + k, t.y) or not g.lvl.is_floor(t.x + k, t.y + 1):
			return false
	if g.props.any(func(q): return not q.get("gone", false) and absf(q["pos"].x - p.x) < room and absf(q["pos"].y - p.y) < 84.0):
		return false
	return not g.enemies.any(func(e): return e.type == "merchant" and e.pos.distance_to(p) < 80.0) and not g.houses.doors.any(func(q): return q["at"].distance_to(p) < 110.0)


# первый раз дверь спрашивает: внутри бой
static func _knock(g, id: String, back: Vector2) -> void:
	if not beaten.has(id) and g.Tale.door(g, id):
		return
	if beaten.has(id):
		g._say("Дом пуст, хозяина больше нет.", 3.0)
		return
	var b: Dictionary = LIST[id]
	var opts := [{"t": "Войти", "act": func():
		go(g, id, back)
		return ""}, {"t": "Не сейчас", "act": func(): return ""}]
	var hint := "За дверью %s." % (b["name"] if id == "palace" else b["name"][0].to_lower() + b["name"].substr(1))
	if b.get("beast", false):
		hint += " Говорят, это не человек."
	if Vaults.got.has(id):
		hint += " %s при тебе: можно хитростью." % Vaults.SETS[id]["what"]
	elif lost.get(id, 0) > 0 or beaten.is_empty():
		hint += " Говорят, его слабость спрятана на дне старого лаза: %s." % Vaults.SETS[id]["name"]
	Talk.open(g, null, b["hall"], b["style"], hint, opts)


static func go(g, key: String, back: Vector2) -> void:
	g.houses.enter(g, {"id": "boss_" + key, "cell": key, "seed": 5, "kind": "boss", "trade": key, "at": back, "site": [], "painted": false, "base": back})


# Зулмат-бек заметил вора во дворце: дальше только тронный зал
static func watch(g) -> void:
	if off or g.town == null or g.houses.on or beaten.has("palace"):
		return
	if woke:
		woke = false
		go(g, "palace", g.hero.pos)
		return
	for e in g.enemies:
		if e.boss == "zulmat" and not e.dead and not e.gone and not e.robbed and e.state == "chase" and e.pos.distance_to(g.hero.pos) < 420.0:
			go(g, "palace", g.hero.pos)
			return


static func enter(g) -> void:
	var key: String = g.houses.home["trade"]
	var b: Dictionary = LIST[key]
	F = {"key": key, "name": b["name"], "t": 0.0, "step": "talk", "st": 0.0, "phase": 1, "marks": [], "over": "", "n": 0, "props": {}, "rest": 0.0, "stun": 0.0, "dark": 0.0, "beam": -1.0,
		"men": [], "last": "", "hits": 0, "cd": {}, "win": 0.0}
	for x: float in [4.6, 17.4]:
		for y: float in [4.2, 9.0]:
			var u := _u(g, x, y)
			if key in ["slums", "bazaar"]:
				var p: Dictionary = g._prop("crate", u.x, u.y, [[Vector2(0, -8), 22.0]], true)
				p["draw"] = _pile.bind("crate" if key == "slums" else "sack")
			else:
				g._prop("pillar", u.x, u.y, [[Vector2(0, -6), 20.0]], true)
	for x: float in [2.0, 8.0, 14.0, 20.0]:
		var u := _u(g, x, 0.9)
		var p: Dictionary = g._prop("lampstand", u.x, u.y, [[Vector2(0, -4), 10.0]], true)
		g.lamps.append(Vector4(p["pos"].x, p["pos"].y - 60.0, 420.0, 1.0))
	var at0 := _u(g, 11.0, 3.6)
	var e = g._enemy("guard", at0.x, at0.y, [], PI / 2.0)
	e.gang = true
	e.robbed = true
	e.style = b["style"]
	e.nm = b["name"]
	e.wid = b["wid"]
	e.armed = b["armed"]
	e.hp = int(b["hp"])
	e.state = "patrol"
	e.job = {"brain": brain, "ward": ward, "end": end, "draw": draw_boss, "big": true, "bossy": true}
	F["e"] = e
	F["full"] = e.hp
	Looks.warm(key)
	match key:
		"bazaar": _set_bazaar(g)
		"registan": _set_registan(g)
		"observatory": _set_observatory(g)
		"palace": _set_palace(g)
	_trick_spot(g)
	_decor(g, key)
	g._bake_light()
	_exit(g, false)
	if key == "palace" and g.Tale.on(g):
		if g.story.get("beast", false):      # за железной дверью: чудище без слов
			F["beast"] = true
			F["name"] = "Зверь за дверью"
			F["out"] = true
			e.nm = F["name"]
			e.hp = Captive.HP
			F["full"] = Captive.HP
			Looks.Mob.warm("captive")
			g._say("Дверь захлопнулась. Из темноты поднялся зверь.", 4.0)
			g._sfx("roar", e.pos, 0.0)
		else:      # человек: чудища внутри него нет, оно за дверью
			F["man"] = true
			e.hp = 62
			F["full"] = 62
			if quiet:      # сперва разговор в покоях
				return
			g._say("%s: «%s»" % [b["name"], b["cry"]], 4.0)
	elif quiet:
		return
	else: g._say(b["name"] + (". " + b["cry"] if b.get("beast", false) else ": «" + b["cry"] + "»"), 4.0)
	if b.get("beast", false):
		g._sfx("roar", e.pos, 0.0)
	g._sfx("bars", null, 0.0)


# хозяин застал вора у ларца: он у двери, бой сразу
static func caught(g) -> void:
	if not on(g):
		return
	var e = F["e"]
	if F["key"] == "bazaar":
		e.pos = at(g, 12.4, 10.5)
	else:
		e.pos = at(g, 11.0, {"slums": 4.6, "observatory": 7.4, "palace": 5.0}.get(F["key"], 10.2))
	e.face = (g.hero.pos - e.pos).angle()
	e.state = "chase"
	_to("walk")
	g._say("%s: «%s»" % [F["name"], LIST[F["key"]]["cry"]], 4.0)
	g._sfx("bars", null, 0.0)


# красное на полу само светится: видно и в темноте
static func lights(g, out: Array) -> void:
	if not on(g):
		return
	for m in F["marks"].slice(0, 9):
		if m.get("spikes", false):
			continue
		var at0: Vector2 = m["at"]
		var r: float = m.get("r", 60.0) * 1.7
		if m["kind"] != "circle":
			at0 += m["dir"] * m["len"] * 0.5
			r = m["len"] * 0.75
		at0 -= g.cam_view
		out.append([Vector4(at0.x, at0.y, r, 0.7), Color(0.6, 0.8, 1.0, 0.0) if m.get("star", false) else Color(1.0, 0.5, 0.35, 0.0)])
	var e = F["e"]
	if F["dark"] > 0.0 and F["over"] == "":
		out.append([Vector4(e.pos.x - g.cam_view.x, e.pos.y - g.cam_view.y - 30.0 - Captive.lift(F) * 0.6, 270.0 if F.get("beast", false) else 170.0, 1.0 if F.get("beast", false) else 0.8), Color(1.0, 0.42, 0.34, 0.0) if F.get("beast", false) else Color(1.0, 0.7, 0.35, 0.0) if F["key"] == "registan" else Color(0.6, 0.4, 1.0, 0.0)])


# груда ящиков или мешков вместо колонны
static func _pile(c, q, what: String) -> void:
	var p: Vector2 = q["pos"]
	Pix.shadow(c, p + Vector2(0, -4), 40.0, 0.5)
	for v: Vector2 in ([Vector2(-19, -14), Vector2(19, -14), Vector2(-20, 4), Vector2(20, 4), Vector2(0, -38), Vector2(0, -62)] if what == "crate" else [Vector2(-22, -12), Vector2(0, -16), Vector2(22, -12), Vector2(-12, 4), Vector2(13, 4), Vector2(-10, -34), Vector2(12, -34), Vector2(0, -54)]):
		Pix.spr(c, what, p + v, 3)


# вещи вдоль стен: чем живёт хозяин
const DECOR := {
	"bazaar": [["cupboard", 3.6], ["shelf", 5.4], ["casket", 7.0], ["scrolls", 9.0], ["suzani", 13.0], ["shelf", 15.2], ["cupboard", 17.6], ["samovar", 19.0]],
	"registan": [["arms", 3.6], ["banner", 5.6], ["arms", 7.0], ["banner", 9.4], ["banner", 12.6], ["arms", 15.2], ["banner", 16.8], ["arms", 18.6]],
	"slums": [["barrel", 3.4], ["sack", 4.6], ["hearth", 6.4], ["barrel", 9.6], ["arms", 12.6], ["barrel", 15.4], ["sack", 16.4], ["sack", 18.2]],
	"observatory": [["shelf", 3.7], ["scrolls", 5.8], ["shelf", 7.0], ["map", 9.4], ["map", 12.6], ["shelf", 15.4], ["scrolls", 17.0], ["shelf", 18.6]],
	"palace": [["suzani", 4.0], ["banner", 6.0], ["suzani", 7.2], ["banner", 9.0], ["banner", 13.0], ["suzani", 15.0], ["banner", 16.4], ["suzani", 18.2]],
}

static func _decor(g, key: String) -> void:
	var n := 0
	for it in DECOR[key]:
		n += 1
		var hung: bool = it[0] in ["arms", "banner", "map", "suzani", "shelf"]
		var u := _u(g, it[1], 0.12 if hung else 0.8)
		if it[0] in ["arms", "banner", "map", "suzani"]:
			var p: Dictionary = g._prop("suzani", u.x, u.y, [], false, "deco")
			p["draw"] = _hung.bind(it[0], key, n)
		else:
			g.houses._own(g, it[0], u.x, u.y, [] if hung else [[Vector2(-10, -4), 14.0], [Vector2(10, -4), 14.0]], "deco", {"frame": n % 3 if it[0] == "shelf" else 0})
	for k in 6:      # мелочь по углам, где не дерутся
		var u := _u(g, [0.9, 21.1, 0.9, 21.1, 1.0, 21.0][k], [3.0, 3.0, 8.4, 8.4, 11.4, 11.4][k])
		g._prop({"bazaar": ["sack", "urn"], "registan": ["barrel", "crate"], "slums": ["barrel", "sack"], "observatory": ["urn", "plant"], "palace": ["plant", "urn"]}[key][k % 2], u.x, u.y, [[Vector2(0, -4), 14.0]])


static func _hung(c, q, what: String, key: String, n: int) -> void:
	var p: Vector2 = q["pos"] + Vector2(0, -26)
	match what:
		"suzani": Pix.spr(c, "suzani", p + Vector2(0, 8), 3)
		"arms":      # щит и две сабли крест-накрест
			Pix.weapon(c, "shamshir", p + Vector2(-26, 10), -0.7, 3)
			Pix.weapon(c, "shamshir", p + Vector2(26, 10), PI + 0.7, 3)
			Pix.spr(c, "shield", p + Vector2(0, 12), 3)
		"banner":
			var a := Color("8f2b30") if key == "palace" else Color("23507e")
			c.draw_rect(Rect2(p + Vector2(-20, -38), Vector2(40, 4)), Color("3a2414"))
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-16, -34), p + Vector2(16, -34), p + Vector2(16, 14), p + Vector2(0, 26), p + Vector2(-16, 14)]), a.darkened(0.25))
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -34), p + Vector2(13, -34), p + Vector2(13, 11), p + Vector2(0, 21), p + Vector2(-13, 11)]), a)
			c.draw_circle(p + Vector2(0, -8), 7.0, Color("e0b24a"))
			c.draw_circle(p + Vector2(3, -9), 5.5, a)
		"map":      # карта неба
			c.draw_rect(Rect2(p + Vector2(-34, -36), Vector2(68, 50)), Color("3a2a1c"))
			c.draw_rect(Rect2(p + Vector2(-31, -33), Vector2(62, 44)), Color("152a4c"))
			c.draw_arc(p + Vector2(0, -11), 17.0, 0, TAU, 24, Color("8fb8e0"), 1.5)
			var was := Vector2.ZERO
			for k in 7:
				var v := Vector2(posmod(hash(k * 7 + n), 52) - 26, posmod(hash(k * 13 + n * 5), 36) - 29)
				c.draw_rect(Rect2(p + v, Vector2(3, 3)), Color("ffe9a8"))
				if k > 0 and k < 5:
					c.draw_line(p + was + Vector2.ONE, p + v + Vector2.ONE, Color(1, 0.9, 0.6, 0.35), 1.0)
				was = v


# свет зала: дневной сюда не достаёт
static func sky() -> Color:
	return Color(0.17, 0.16, 0.27) if F["dark"] > 0.0 else {"bazaar": Color(0.94, 0.80, 0.64), "registan": Color(0.80, 0.82, 0.90), "slums": Color(0.86, 0.74, 0.64), "observatory": Color(0.62, 0.70, 0.94), "palace": Color(0.92, 0.74, 0.70)}[F["key"]]


static func _u(g, x: float, y: float) -> Vector2:
	return Vector2(g.houses.plan.vault_at) + Vector2(x, y)


static func _exit(g, open: bool) -> void:
	for p in g.props:
		if p["name"] == "sill":
			p["kind"] = "use" if open else "deco"


static func leave(g) -> void:
	if F.is_empty():
		return
	if F["over"] == "":
		lost[F["key"]] = int(lost.get(F["key"], 0)) + 1
	elif pending():
		beaten.erase(F["key"])
	else:
		# снаружи уже знают, кто победил: погоня встала, самого хозяина в городе нет
		var who: String = {"bazaar": "changer", "registan": "captain", "palace": "zulmat"}.get(F["key"], "")
		for e in g.houses.run.get("enemies", []):
			if e.state == "chase":
				e.state = "patrol"
				e.alert = 0.0
			if who != "" and e.boss == who:
				e.gone = true
		if F["key"] == "palace" and F.get("ring", false) and not g.foreign:
			g.homeward = true      # из тронного зала сразу домой: Зебо вывела через калитку
	F = {}


# место для вещи из тайника: дальний угол зала, туда ещё надо дойти под ударами
static func _trick_spot(g) -> void:
	var key: String = F["key"]
	if key == "palace":
		return                 # там лебёдка
	var u := _u(g, 11.0, 1.7)
	var have := Vaults.got.has(key)
	var p := Places._use(g, "boss_desk", u.x, u.y, [[Vector2(-16, -4), 16.0], [Vector2(16, -4), 16.0]], LIST[key]["use"], func(gm, _p): trick(gm))
	if not have:
		p["kind"] = "deco"
	p["draw"] = func(c, q):
		if key == "observatory":
			Pix.spr(c, "astrolabe", q["pos"], 3)
		else:
			Pix.spr(c, "table", q["pos"], 3)
		if F.get("over", "") == "trick":
			Art.spr(c, Vaults.SETS[key]["item"], q["pos"] + Vector2(0, -34))
	p["glow"] = func(): return [p["pos"], 150.0, 0.8, Color(1.0, 0.86, 0.5)] if p["kind"] == "use" else []


# ---------- удары, которые видно заранее ----------

# вид: circle {at, r}, cone {at, dir, len, half}, line {at, dir, len, wide}; max — через сколько бьёт
static func mark(g, kind: String, m: Dictionary) -> Dictionary:
	m["kind"] = kind
	m["t"] = 0.0
	if not m.has("id"):
		F["ids"] = (int(F.get("ids", 0)) + 1) % 250
		m["id"] = F["ids"]
	F["marks"].append(m)
	if m.get("cry", "") != "":
		g._sfx(m["cry"], m["at"], -4.0)
	return m


static func inside(m: Dictionary, p: Vector2) -> bool:
	var v: Vector2 = p - m["at"]
	match m["kind"]:
		"circle": return Vector2(v.x, v.y * 1.2).length() < m["r"] + 8.0
		"cone": return v.length() < m["len"] + 8.0 and absf(angle_difference((m["dir"] as Vector2).angle(), v.angle())) < m["half"]
	var along := v.dot(m["dir"])
	return along > -14.0 and along < m["len"] + 10.0 and absf(v.dot((m["dir"] as Vector2).orthogonal())) < m["wide"] * 0.5 + 8.0


static func _marks(g, dt: float) -> void:
	var keep := []
	for m in F["marks"]:
		var who = m.get("who")
		if who != null and (who.dead or who.gone):      # тень развеяли: её замах тоже
			continue
		m["t"] += dt
		if m["t"] < m["max"]:
			Arcs.fly(g, m)
			keep.append(m)
			continue
		if F["over"] != "":
			continue
		if m.has("done"):
			m["done"].call(m)
		var from: Vector2 = m["at"]
		if inside(m, g.hero.pos) and (not m.get("low", false) or g.Leaps.lift(g.hero) < 20.0) and not (m.get("shade", false) and not g._los(from, g.hero.pos)) and not (m["kind"] == "cone" and g._pillared(from, g.hero.pos)):
			if m.get("dmg", 1) > 0:
				g._hurt_hero(int(m.get("dmg", 1)), from if m["kind"] != "circle" else from + Vector2(0, 1))
				if F.is_empty():      # удар был последним: вора уже унесли из зала
					return
			if m.has("caught"):
				m["caught"].call()
	F["marks"] = keep


static func _star_down(m: Dictionary, g) -> void:
	Arcs.fall(g, m)
	g._sfx("blast", m["at"], -10.0, 0.1)
	g.fx.fire_hit(m["at"], true)
	g.shake = 0.15


static func _bag_down(m: Dictionary, g) -> void:
	Arcs.fall(g, m)
	g._sfx("coins", m["at"], -2.0)
	g.shake = 0.15
	g.juice.dust(m["at"], 8, Vector2.ZERO, 1.2)
	g._fx_coins(m["at"])


static func _blind(g) -> void:
	g.hero.numb_t = 1.3
	g.hero.hurt_t = 0.28
	g._float("Глаза!", g.hero.pos + Vector2(-26, -110), Color("fff2b0"))


static func _puff(g, e, n: int) -> void:
	g.fx.smoke(e.pos, n, Color(0.35, 0.32, 0.34, 0.85), 34.0 if n > 12 else 26.0, 50.0 if n > 12 else 40.0)


static func _to(step: String) -> void:
	F["step"] = step
	F["st"] = 0.0


static func _go(g, e, to: Vector2, speed: float, dt: float) -> bool:
	var v: Vector2 = to - e.pos
	if v.length() < 6.0:
		return true
	var was: Vector2 = e.pos
	e.pos = g._slide(e.pos, v.normalized() * minf(speed * dt, v.length()), 14.0)
	e.moving = true
	e.face = lerp_angle(e.face, v.angle(), minf(1.0, dt * 9.0))
	if (e.pos - was).dot(v.normalized()) < speed * dt * 0.4:      # упёрся: обходит, а если и там стена, то с другой стороны
		var side: float = e.job.get("side", 1.0)
		was = e.pos
		e.pos = g._slide(e.pos, v.normalized().orthogonal() * side * speed * dt, 14.0)
		if e.pos.distance_to(was) < speed * dt * 0.4:
			e.job["side"] = -side
	return false


# рывок по прямой: true — врезался
static func _dash(g, e, dir: Vector2, speed: float, dt: float) -> bool:
	var was: Vector2 = e.pos
	e.pos = g._slide(e.pos, dir * speed * dt, 14.0)
	e.moving = true
	e.face = dir.angle()
	if int(F["st"] * 20.0) % 2 == 0:
		g.juice.dust(e.pos, 1, -dir, 1.0)
	return (e.pos - was).dot(dir) < speed * dt * 0.6


static func _dizzy(g, e, long: float, word: String) -> void:
	F["rest"] = long
	_to("dizzy")
	g.shake = 0.35
	g._sfx("crash", e.pos, -2.0)
	g._float(word, e.pos + Vector2(-40, -120), Color("ffe08a"))
	g.juice.dust(e.pos, 10, Vector2.ZERO, 1.3)


# удар вблизи: дуга берёт радиус и раствор у красной отметки m, облик в boss_arcs.gd
static func _swing(g, e, dir: Vector2, m: Dictionary, key := "") -> void:
	e.swing = 0.3
	e.face = dir.angle()
	g._sfx("sw_heavy", e.pos, 0.0, 0.08)
	Arcs.swing(g, e, F["key"] if key == "" else key, m)


static func _call_men(g, n: int, style: String, wid: String) -> void:
	if F.get("far", false):      # людей пришлёт тот, кто ведёт бой (net_boss.gd)
		return
	for k in n:
		var u := _u(g, 2.4 if k % 2 == 0 else 19.6, 7.0 + k / 2)
		var m = Places.gang(g, u.x, u.y, [])
		if m == null:
			m = g.enemies[-1]
		m.style = style
		m.wid = wid
		m.hp = 3
		m.robbed = true
		m.state = "chase"
		m.alert = 1.0
		m.last_seen = g.hero.pos
		m.jump = 0.45
		F["men"].append(m)
		g.fx.smoke(m.pos, 6, Color(0.8, 0.7, 0.6, 0.6))


# ---------- голова босса ----------

static func brain(g, e, dt: float) -> void:
	if F.is_empty() or F["e"] != e:
		return
	F["st"] += dt
	e.swing = maxf(0.0, e.swing - dt)
	e.atk_dir = F.get("dir", Vector2.from_angle(e.face))
	if F["over"] != "":
		_after(g, e, dt)
		return
	if F.get("far", false):
		g.net.boss.follow(g, e, dt)
		return
	if F["step"] == "walk" and F["st"] <= dt * 1.5:      # вдвоём: каждый новый заход на другого
		F["prey"] = not F.get("prey", false) and g.net.boss.both(g)
	if g.net.boss.prey(g):
		g.net.as_ghost(g, _think.bind(g, e, dt))
	else:
		_think(g, e, dt)


static func _think(g, e, dt: float) -> void:
	var to: Vector2 = g.hero.pos - e.pos
	if F["step"] == "talk":
		e.face = to.angle()
		if F["st"] > 1.5:
			e.state = "chase"
			_to("walk")
		return
	if F["step"] == "slip":
		_slip(g, e, dt, to)
		return
	if F["step"] == "dizzy":
		if F["st"] > F["rest"]:
			_to("walk")
		return
	if F["step"] == "rest":
		if F.get("howls", false) and F.get("out", false) and F["st"] < 0.5 and to.length() < 170.0:      # отпрянул, чтобы было видно, как он лопается
			e.pos = g._slide(e.pos, -to.normalized() * 300.0 * dt, 14.0)
		e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 3.0))
		if F["st"] > F["rest"]:
			F["howls"] = false
			F["blow"] = ""
			_to("walk")
		return
	# половина жизни: вторая повадка
	var share: float = float(e.hp) / F["full"]
	if F["phase"] == 1 and share <= (0.66 if _three() else 0.5):
		F["phase"] = 2
		_turn(g, e)
		return
	if F["phase"] == 2 and _three() and share <= 0.33:
		F["phase"] = 3
		_turn(g, e)
		return
	match F["key"]:
		"bazaar": _changer(g, e, dt, to)
		"registan": _captain(g, e, dt, to)
		"slums": _ataman(g, e, dt, to)
		"observatory": _stargazer(g, e, dt, to)
		"palace":
			if F.get("beast", false): Captive.think(g.Bosses, g, e, dt, to)
			else: _emir(g, e, dt, to)


# три повадки только у прежнего Зулмат-бека с личиной; у человека и у зверя по две
static func _three() -> bool:
	return F["key"] == "palace" and not F.get("man", false) and not F.get("beast", false)


static func _rest(t: float) -> void:
	F["sniffs"] = false
	F["rest"] = t if F.get("howls", false) else maxf(t * (0.85 if F["phase"] == 1 else 0.7), minf(t, 0.85))      # отдыхает всё меньше, но ударить успеешь
	_to("rest")


# ---------- уклон (27.12): босс не стоит под ударами, уходит вбок и сразу бьёт в ответ ----------
const SLIP := 0.26

# решает, уйдёт ли от этого удара. Оглушённого и занятого замахом бить можно
static func _slips(g, e) -> bool:
	if F.get("far", false) or F.get("beast", false) or not (F["step"] in ["walk", "rest"] or F["step"] == "throw" and F["key"] == "bazaar") or F.get("howls", false) or F["t"] < F.get("slip_at", 0.0):
		return false
	F["took"] = int(F.get("took", 0)) + 1
	if F["took"] <= (2 if F["step"] == "walk" else 4) - int(F["phase"] > 1):      # пару ударов пропустит, отдыхая больше
		return false
	var away: Vector2 = (e.pos - g.hero.pos).normalized()
	var best := Vector2.ZERO
	var far := 40.0
	for a: float in [1.25, -1.25, 0.6, -0.6, 0.0]:
		var d := away.rotated(a * (1.0 if int(F["t"] * 7.0) % 2 == 0 else -1.0))
		var way := 0.0
		while way < 150.0 and not g._blocked(e.pos + d * (way + 20.0), 14.0) and g._prop_pen(e.pos + d * (way + 20.0), 14.0) <= 0.0:
			way += 20.0
		if way > far:
			far = way
			best = d
	if best == Vector2.ZERO:      # прижат к стене: терпит
		return false
	F["took"] = 0
	F["slip_at"] = F["t"] + (5.0 if F["phase"] == 1 else 4.0)
	F["side"] = best
	g._sfx("sw_light", e.pos, 0.0, 0.1)
	g.juice.dust(e.pos, 8, -best, 1.2)
	g._float("Увернулся!", e.pos + Vector2(-50, -130), Color("cfe8ff"))
	_to("slip")
	return true


static func _slip(g, e, dt: float, to: Vector2) -> void:
	if F["st"] < SLIP:
		e.pos = g._slide(e.pos, (F["side"] as Vector2) * 560.0 * dt, 14.0)
		e.moving = true
		e.face = to.angle()
		return
	var d := to.normalized()
	F["dir"] = d
	match F["key"]:      # ответный удар, его тоже видно на полу
		"bazaar":
			for k in 3:
				mark(g, "circle", {"at": g.hero.pos + Vector2.from_angle(randf() * TAU) * 60.0 * k, "r": 60.0, "max": 0.75 + k * 0.2, "bag": e.pos, "cry": "sling" if k == 0 else "", "done": _bag_down.bind(g)})
			_to("throw")
		"slums":
			F["left"] = 1 if F["phase"] == 1 else 2
			_slash(g, e, to)
		"observatory":
			for k in 4:
				mark(g, "circle", {"at": g.hero.pos + Vector2.from_angle(randf() * TAU) * 55.0 * k, "r": 66.0, "max": 0.85 + k * 0.16, "star": true, "done": _star_down.bind(g)})
			_to("stars")
		_:
			F["left"] = 1
			mark(g, "cone", {"at": e.pos, "dir": d, "len": 140.0, "half": 0.8, "max": 0.55 if F["key"] == "registan" else 0.5, "done": func(m): _swing(g, e, d, m)})
			_to("cut")


# смена повадки: крик, на миг неуязвим
static func _turn(g, e) -> void:
	F["marks"] = []
	if F.get("beast", false):
		_to("tear")
		g._sfx("chain", e.pos, 0.0)
		g._say("Зверь рвёт цепь.", 3.0)
		return
	g.shake = 0.5
	g.fx.roar(g, e.pos)
	g._sfx("shout", e.pos, 2.0)
	var word := ""
	match F["key"]:
		"bazaar":
			word = "Нукеры! Все сюда!"
			_call_men(g, 2, "guard", "spear")
		"registan":
			word = "Воет, и светильники гаснут"
			F["howls"] = true
			_dark(g, true)
		"slums":
			word = "Братва, наружу!"
			if Looks.on("slums"):
				word = "Хватит. Надоела мне эта шкура."
				F["howls"] = true
				F["out"] = true
				g.fx.smoke(e.pos, 14, Color(0.62, 0.46, 0.30, 0.8), 40.0, 60.0)
			_call_men(g, 2, "bandit", "dagger")
		"observatory":
			word = "Небо, упади!"
			F["howls"] = true
		"palace":
			word = "Стража! Щиты!" if F["phase"] == 2 else "Хватит масок. Я Зулмат, тьма."
			if Looks.on("palace") and not F.get("man", false):
				F["howls"] = true
				F["out"] = true
			if F["phase"] == 2:
				_call_men(g, 2, "shield", "mace")
			else:
				_dark(g, true)
				_shades(g, e)
	g._float(word, e.pos + Vector2(-90, -130), Color("ff9a6a"))
	g._say("%s: «%s»" % [F["name"], word] if not LIST[F["key"]].get("beast", false) else "%s. %s." % [F["name"], word], 3.0)
	_rest(Looks.BORN if F.get("howls", false) and F["key"] in ["slums", "palace"] else 0.9)


static func _dark(g, yes: bool) -> void:
	F["dark"] = 1.0 if yes else 0.0
	for k in g.lamps.size():
		var l: Vector4 = g.lamps[k]
		l.z = 190.0 if yes else 420.0
		l.w = 0.5 if yes else 1.0
		g.lamps[k] = l
	g._bake_light()


# ---------- меняла: мешки, цепь от весов, жадность ----------

static func _set_bazaar(g) -> void:
	for k in 3:
		var u := _u(g, [3.0, 11.0, 19.0][k], [6.6, 9.8, 6.6][k])
		var p := Places._use(g, "boss_coffer", u.x, u.y, [[Vector2(0, -4), 18.0]], "Опрокинуть сундук с серебром", func(gm, q): _spill(gm, q))
		p["draw"] = func(c, q): Pix.spr(c, "chest" if q["kind"] == "use" else "coinpile", q["pos"], 3)
	_call_men(g, 1, "guard", "spear")


static func _spill(g, p: Dictionary) -> void:
	if F["over"] != "" or g.net.boss.asks(g, p):
		return
	p["kind"] = "deco"
	p["cols"] = []
	g._sfx("coins", null, 2.0)
	g._fx_coins(p["pos"])
	g._float("Моё серебро!", F["e"].pos + Vector2(-60, -120), Color("ffe08a"))
	F["greed"] = p["pos"] + Vector2(0, 30)
	F["marks"] = []
	_to("greed")


static func _changer(g, e, dt: float, to: Vector2) -> void:
	match F["step"]:
		"greed":
			if _go(g, e, F["greed"], 250.0, dt) or F["st"] > 2.0:
				_dizzy(g, e, 3.4, "Собирает монеты")
		"walk":
			var want: Vector2 = e.pos - to.normalized() * 120.0 if to.length() < 170.0 else (g.hero.pos if to.length() > 330.0 else e.pos + to.orthogonal().normalized() * 90.0)
			_go(g, e, want, 96.0, dt)
			e.face = to.angle()
			if to.length() < 120.0 and F["st"] > 0.5:
				mark(g, "circle", {"at": e.pos, "r": 128.0, "max": 0.75, "cry": "sw_heavy", "done": func(m):
					_swing(g, e, to.normalized(), m)
					g.shake = 0.25})
				_to("chain")
			elif F["st"] > 1.3:
				var n := 3 if F["phase"] == 1 else 5
				for k in n:
					var spread := Vector2.ZERO if k == 0 else Vector2.from_angle(randf() * TAU) * randf_range(50.0, 130.0)
					mark(g, "circle", {"at": g.hero.pos + spread, "r": 60.0, "max": 0.95 + k * 0.24, "bag": e.pos, "cry": "sling" if k == 0 else "", "done": _bag_down.bind(g)})
				_to("throw")
		"chain":
			if F["st"] > 0.75:
				_rest(1.1)
		"throw":
			e.swing = 0.15
			if F["st"] > 1.2 + 0.24 * (3 if F["phase"] == 1 else 5):
				_dizzy(g, e, 1.8, "Отдувается")


# ---------- начальник ночной стражи: сабля, фонарь в глаза, рывок ----------

static func _set_registan(g) -> void:
	F["snuffed"] = 0
	for k in 4:
		var u := _u(g, [2.0, 8.0, 14.0, 20.0][k], 1.7)
		if k in [0, 3]:
			var p := Places._use(g, "boss_wick", u.x, u.y, [], "Погасить светильник", func(gm, q): _snuff(gm, q, k))
			p["draw"] = func(_c, _q): pass


static func _snuff(g, p: Dictionary, k: int) -> void:
	if g.net.boss.asks(g, p):
		return
	p["kind"] = "deco"
	F["snuffed"] += 1
	F["lit"] = p
	g._sfx("quench", null, 0.0)
	var l: Vector4 = g.lamps[k]
	l.w = 0.05
	g.lamps[k] = l
	g.Relight.lamp(g, k)
	g._sfx("bark", F["e"].pos, 2.0)
	g._float("Почуял темноту!", F["e"].pos + Vector2(-60, -130), Color("ffe08a"))
	F["marks"] = []
	F["lamp"] = k
	_to("relight")


static func _captain(g, e, dt: float, to: Vector2) -> void:
	match F["step"]:
		"relight":      # идёт зажигать, спиной к вору
			if _go(g, e, F["lit"]["pos"] + Vector2(0, 34), 170.0, dt) or F["st"] > 4.0:
				F["lit"]["kind"] = "use"
				var l: Vector4 = g.lamps[F["lamp"]]
				l.w = 0.5 if F["dark"] > 0.0 else 1.0
				g.lamps[F["lamp"]] = l
				g.Relight.lamp(g, F["lamp"])
				F["sniffs"] = true
				_dizzy(g, e, 2.0, "Тычет фонарём в фитиль")
		"walk":
			var far := to.length()
			if far > 92.0 or not Looks.on("registan"):      # зверь большой: вплотную не лезет, чтобы вора было видно
				_go(g, e, g.hero.pos, 128.0 if F["phase"] == 1 else 150.0, dt)
			else:
				e.moving = false
				e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 6.0))
			if far < 112.0 and F["st"] > 0.35:
				var d := to.normalized()
				F["dir"] = d
				mark(g, "cone", {"at": e.pos, "dir": d, "len": 128.0, "half": 0.95, "max": 0.55, "cry": "bark", "done": func(m): _swing(g, e, d, m)})
				_to("cut")
			elif far > 200.0 and F["st"] > 0.9:
				var d := to.normalized()
				F["dir"] = d
				F["n"] += 1
				if F["n"] % 2 == 1:
					mark(g, "cone", {"at": e.pos, "dir": d, "len": 430.0, "half": 0.42, "max": 0.85, "dmg": 0, "light": true, "shade": true, "cry": "sw_light", "caught": _blind.bind(g)})
					_to("flash")
				else:
					mark(g, "line", {"at": e.pos, "dir": d, "len": 430.0, "wide": 58.0, "max": 0.65, "dmg": 0, "cry": "roar"})
					_to("aim")
		"cut":
			e.windup = maxf(0.0, 0.55 - F["st"])
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > 0.62:
				if F["phase"] == 2 and not F.get("twice", false):
					F["twice"] = true
					var d := to.normalized()
					F["dir"] = d
					mark(g, "cone", {"at": e.pos, "dir": d, "len": 140.0, "half": 0.8, "max": 0.42, "jaws": true, "done": func(m): _swing(g, e, d, m)})
					_to("cut")
				else:
					F["twice"] = false
					_rest(0.85)
		"flash":
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > 0.9:
				_to("walk")
		"aim":
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > 0.65:
				_to("dash")
				F["hit"] = false
				Arcs.rush(g, e, "registan", F["dir"], 0.72)
		"dash":
			var wall := _dash(g, e, F["dir"], 640.0, dt)
			if wall and F["st"] > 0.08:
				F["sniffs"] = false
				_dizzy(g, e, 2.4, "Влетел в столб!")
			elif F["st"] > 0.72:
				_rest(0.7)


# ---------- атаман: три рывка, дым ----------

static func _ataman(g, e, dt: float, to: Vector2) -> void:
	match F["step"]:
		"walk":
			_go(g, e, g.hero.pos + to.orthogonal().normalized() * (104.0 if F.get("out", false) else 60.0), 150.0, dt)      # чудище большое: не лезет вплотную
			if F["st"] > (0.8 if F["phase"] == 1 else 0.5):
				F["n"] += 1
				if F["n"] % 3 == 0:
					_puff(g, e, 16)
					g._sfx("hit_smoke", e.pos, 0.0)
					_to("smoke")
				else:
					F["left"] = 3
					_slash(g, e, to)
		"slash":
			e.windup = maxf(0.0, 0.44 - F["st"])
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > 0.44:
				F["hit"] = false
				g._sfx("sw_blade", e.pos, 0.0, 0.1)
				_to("lunge")
				Arcs.rush(g, e, "slums", F["dir"], 0.36)
		"lunge":
			e.swing = 0.2
			var wall := _dash(g, e, F["dir"], 780.0, dt)
			if wall and F["st"] > 0.05:
				_dizzy(g, e, 2.4, "Когти застряли!" if F.get("out", false) else "Сабля застряла!")
			elif F["st"] > 0.34:
				F["left"] -= 1
				if F["left"] > 0:
					_slash(g, e, to)
				else:
					_rest(1.1)
		"smoke":      # исчез, потом встаёт за спиной
			if F["st"] > 0.75:
				var back: Vector2 = g.hero.pos - Vector2.from_angle(g.hero.face) * 62.0
				if g._blocked(back, 14.0) or g._prop_pen(back, 14.0) > 0.0:
					back = g.hero.pos + Vector2.from_angle(g.hero.face) * 62.0
				if g._blocked(back, 14.0):
					back = e.pos
				e.pos = back
				_puff(g, e, 10)
				mark(g, "circle", {"at": e.pos, "r": 96.0, "max": 0.6, "cry": "whistle", "done": func(m): _swing(g, e, (g.hero.pos - e.pos).normalized(), m)})
				_to("behind")
		"behind":
			e.face = to.angle()
			e.windup = maxf(0.0, 0.6 - F["st"])
			if F["st"] > 0.65:
				_rest(0.9)


static func _slash(g, e, to: Vector2) -> void:
	var d := to.normalized()
	F["dir"] = d
	mark(g, "line", {"at": e.pos, "dir": d, "len": 280.0, "wide": 54.0, "max": 0.44, "dmg": 0})
	_to("slash")


# ---------- звездочёт: луч по кругу, падающие звёзды, зеркала ----------

static func _set_observatory(g) -> void:
	for k in 2:
		var u := _u(g, [5.0, 17.0][k], 6.7)
		var p := Places._use(g, "boss_mirror", u.x, u.y, [[Vector2(0, 0), 14.0]], "Повернуть зеркало к лучу", func(gm, q):
			if gm.net.boss.asks(gm, q):
				return
			q["set"] = 7.0
			q["kind"] = "deco"
			gm._sfx("creak", null, 0.0))
		p["set"] = 0.0
		p["mirror"] = true
		p["draw"] = func(c, q):
			Pix.shadow(c, q["pos"] + Vector2(0, 6), 18.0, 0.4)
			Art.spr(c, "mirror:a" if q["set"] > 0.0 else "mirror:b", q["pos"] + Vector2(0, 16))
			if q["set"] > 0.0:
				c.draw_circle(q["pos"] + Vector2(0, -20), 22.0 + 3.0 * sin(q["set"] * 9.0), Color(1.0, 0.95, 0.6, 0.22))


static func _stargazer(g, e, dt: float, to: Vector2) -> void:
	for p in g.props:
		if p.get("mirror", false) and p["set"] > 0.0:
			p["set"] = maxf(0.0, p["set"] - dt)
			if p["set"] == 0.0:
				p["kind"] = "use"
	match F["step"]:
		"walk":
			if _go(g, e, at(g, 11.0, 5.6), 140.0, dt):
				e.moving = false
			e.face = to.angle()
			if F["st"] > 0.9:
				F["n"] += 1
				if F["n"] % 2 == 1:
					F["beam"] = to.angle() + 1.5
					F["turn"] = -1.0 if F["n"] % 4 == 1 else 1.0
					if F["turn"] > 0.0:
						F["beam"] = to.angle() - 1.5
					g._sfx("fire_hit", e.pos, -4.0)
					_to("warm")
				else:
					var n := 5 if F["phase"] == 1 else 9
					for k in n:
						var p: Vector2 = g.hero.pos if k % 3 == 0 else at(g, randf_range(1.0, 21.0), randf_range(2.4, 11.2))
						mark(g, "circle", {"at": p, "r": 66.0, "max": 1.0 + k * 0.2, "star": true, "done": _star_down.bind(g)})
					_to("stars")
		"warm":      # тонкий луч показывает, откуда пойдёт
			e.face = F["beam"]
			if F["st"] > 0.8:
				_to("beam")
		"beam":
			F["beam"] += dt * F["turn"] * (1.25 if F["phase"] == 1 else 1.7)
			e.face = F["beam"]
			for p in g.props:
				if p.get("mirror", false) and p["set"] > 0.0 and absf(angle_difference(F["beam"], (p["pos"] - e.pos).angle())) < 0.09:
					p["set"] = 0.0
					p["kind"] = "use"
					_burn(g, e, 8)
					return
			if F["st"] > (4.2 if F["phase"] == 1 else 3.4):
				F["beam"] = -1.0
				_rest(1.3)
		"stars":
			e.anim = "alert"
			if F["st"] > (2.2 if F["phase"] == 1 else 3.0):
				e.anim = ""
				_rest(1.2)


static func _burn(g, e, dmg: int) -> void:
	F["beam"] = -1.0
	g.fx.fire_hit(e.pos, false)
	g._float("Своим же лучом!", e.pos + Vector2(-70, -130), Color("ffe08a"))
	e.hp = maxi(1, e.hp - dmg)
	e.flash = 0.2
	_dizzy(g, e, 2.8, "Ослеп")


# ---------- Зулмат-бек: дуэль, шипы трона, тьма ----------

static func _set_palace(g) -> void:
	if g.Tale.on(g) and not g.story.get("beast", false):      # покои: постель под пологом, столик и ковёр
		for it in [["bed", 16.4, 2.5, [[Vector2(-32, -14), 22.0], [Vector2(0, -14), 22.0], [Vector2(32, -14), 22.0]]], ["tea", 6.2, 2.0, [[Vector2(-12, -8), 14.0], [Vector2(12, -8), 14.0]]]]:
			var at0 := _u(g, it[1], it[2])
			var b: Dictionary = g._prop("suzani", at0.x, at0.y, it[3], false, "deco")
			b["draw"] = (func(c, k): g.Stage.Art._canopy(c, k["pos"])) if it[0] == "bed" else (func(c, k): g.Stage.Art._lowtea(c, k["pos"]))
	var u := _u(g, 11.0, 1.8)
	g._prop("throne", u.x, u.y, [[Vector2(0, -14), 34.0]], true, "deco")
	F["lamp_at"] = at(g, 11.0, 6.6)
	F["lamp_up"] = 0.0       # 0 висит, 1 упала; потом поднимается
	F["lamp_s"] = 0.0
	u = _u(g, 16.2, 6.5)       # встал тут, и он идёт к тебе прямо под люстрой
	var p := Places._use(g, "boss_winch", u.x, u.y, [[Vector2(0, -4), 14.0]], "", func(gm, q): _winch(gm, q))
	p["label"] = LIST["palace"]["use"]
	if not Vaults.got.has("palace"):
		p["kind"] = "deco"
	p["draw"] = func(c, q): Art.spr(c, "lever:on" if F.get("open", false) else "lever:off", q["pos"] + Vector2(0, 10))
	p["glow"] = func(): return [p["pos"], 140.0, 0.8, Color(1.0, 0.86, 0.5)] if p["kind"] == "use" else []
	F["winch"] = p


static func _winch(g, p: Dictionary) -> void:
	if F["over"] != "" or F["lamp_s"] != 0.0 or g.net.boss.asks(g, p):
		return
	if not F.get("open", false):
		F["open"] = true
		p["label"] = "Уронить люстру"
		g._sfx("unlock", null, 0.0)
		g._say("Лебёдка отперта. Замани его под люстру и дёргай ещё раз.", 5.0)
		return
	F["lamp_s"] = 0.001
	p["kind"] = "deco"
	g._sfx("lever", null, 0.0)
	g._sfx("bars", null, 0.0)


static func _lamp(g, e, dt: float) -> void:
	if F["lamp_s"] == 0.0:
		return
	F["lamp_s"] += dt
	var s: float = F["lamp_s"]
	if s < 0.5:
		F["lamp_up"] = smoothstep(0.1, 0.5, s)
	elif F["lamp_up"] == 1.0 and s < 0.6 and not F.get("fell", false):
		pass
	if s >= 0.5 and not F.get("fell", false):
		F["fell"] = true
		F["lamp_up"] = 1.0
		g.shake = 0.8
		g._sfx("crash", null, 4.0)
		g.fx.stones(F["lamp_at"], 14, Color("e0b24a"), 1.0)
		g.fx.ring_dust(F["lamp_at"], 14, 200.0)
		if g.hero.pos.distance_to(F["lamp_at"]) < 90.0:
			g._hurt_hero(1, F["lamp_at"])
			if F.is_empty():
				return
		if e.pos.distance_to(F["lamp_at"]) < 150.0 and F["over"] == "":
			if not F.get("far", false):
				e.pos = F["lamp_at"] + Vector2(0, 8)
				trick(g)
	elif s > 2.4 and F["over"] == "":      # мимо: поднимается обратно
		F["lamp_up"] = maxf(0.0, F["lamp_up"] - dt / 4.0)
		if F["lamp_up"] == 0.0:
			F["lamp_s"] = 0.0
			F["fell"] = false
			F["winch"]["kind"] = "use"


static func _shades(g, e) -> void:
	if F.get("far", false):
		return
	for k: int in [-1, 1]:
		var p: Vector2 = e.pos + Vector2(k * 130, 30)
		if g._blocked(p, 14.0):
			p = e.pos
		F["men"].append(_shade(g, p))


# тень: такой же, но рассыпается от одного удара
static func _shade(g, p: Vector2):
	var s = g._enemy("guard", p.x / TS, p.y / TS, [])
	s.gang = true
	s.robbed = true
	s.style = "emir"
	s.wid = "sabre"
	s.hp = 1
	s.state = "chase"
	s.job = {"shade": true, "brain": _shade_brain, "draw": _draw_shade, "end": func(gm, q):
		q.dead = true
		q.gone = true
		gm.fx.smoke(q.pos, 14, Color(0.12, 0.08, 0.16, 0.9), 26.0, 60.0), "bossy": true, "t": randf(), "step": "walk"}
	g.fx.smoke(p, 10, Color(0.12, 0.08, 0.16, 0.9), 26.0, 40.0)
	return s


static func _shade_brain(g, s, dt: float) -> void:
	var j: Dictionary = s.job
	j["t"] += dt
	s.atk_dir = j.get("dir", Vector2.from_angle(s.face))
	if F.is_empty() or F["over"] != "":
		s.gone = true
		return
	var to: Vector2 = g.hero.pos - s.pos
	if j["step"] == "walk":
		_go(g, s, g.hero.pos, 120.0, dt)
		if to.length() < 80.0 and j["t"] > 1.0:
			j["step"] = "cut"
			j["t"] = 0.0
			var d := to.normalized()
			j["dir"] = d
			mark(g, "cone", {"at": s.pos, "dir": d, "len": 100.0, "half": 0.7, "max": 0.6, "who": s, "done": func(m):
				if not s.gone:
					_swing(g, s, d, m, "shade")})
	else:
		s.windup = maxf(0.0, 0.6 - j["t"])
		s.face = (j["dir"] as Vector2).angle()
		if j["t"] > 1.4:
			j["step"] = "walk"
			j["t"] = 0.0


static func _emir(g, e, dt: float, to: Vector2) -> void:
	if F["step"] == "walk" and F["st"] <= dt * 1.5:      # каким лицом пойдёт: золотым рубит, тёмным зовёт шипы, под конец только тёмное
		F["out"] = false if F.get("man", false) else F.get("beast", false) or F["phase"] == 3 or F["phase"] == 2 and F["n"] % 2 == 1
	match F["step"]:
		"walk":
			_go(g, e, g.hero.pos, [118.0, 132.0, 150.0][F["phase"] - 1], dt)
			var far := to.length()
			if far < 118.0 and F["st"] > 0.4:
				F["n"] += 1
				var d := to.normalized()
				F["dir"] = d
				if F["n"] % 3 == 0:
					F["parry"] = false
					g._sfx("clash", e.pos, -6.0)
					_to("guard")
				else:
					F["left"] = 1 if F["phase"] == 1 else 2
					mark(g, "cone", {"at": e.pos, "dir": d, "len": 132.0, "half": 0.9, "max": 0.5, "done": func(m): _swing(g, e, d, m)})
					_to("cut")
			elif far > 190.0 and F["st"] > 1.1:
				F["n"] += 1
				var d := to.normalized()
				F["dir"] = d
				if F["phase"] >= 2 and F["n"] % 2 == 0:
					# шипы трона: полосы по залу, одна свободна
					var free := randi_range(1, 5)
					for k in 7:
						if k != free and k != free + 1:
							mark(g, "line", {"at": at(g, 1.6 + k * 3.1, 2.4), "dir": Vector2.DOWN, "len": 9.4 * TS, "wide": 126.0, "max": 1.25, "low": true, "spikes": true, "done": func(_m): g.shake = 0.3})
					g._sfx("scrape", null, 0.0)
					_to("spikes")
				else:
					mark(g, "line", {"at": e.pos, "dir": d, "len": 330.0, "wide": 52.0, "max": 0.55, "dmg": 0, "cry": "bow_draw"})
					_to("aim")
		"cut":
			e.windup = maxf(0.0, 0.5 - F["st"])
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > 0.56:
				F["left"] -= 1
				if F["left"] > 0:
					var d := to.normalized()
					F["dir"] = d
					mark(g, "cone", {"at": e.pos, "dir": d, "len": 140.0, "half": 0.8, "max": 0.44, "done": func(m): _swing(g, e, d, m)})
					_to("cut")
				else:
					_rest(0.95)
		"guard":      # клинок поперёк: ударишь сейчас, ответит
			e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 8.0))
			if F["parry"]:
				F["parry"] = false
				var d := to.normalized()
				F["dir"] = d
				F["left"] = 1
				mark(g, "cone", {"at": e.pos, "dir": d, "len": 140.0, "half": 0.7, "max": 0.32, "done": func(m): _swing(g, e, d, m)})
				_to("cut")
			elif F["st"] > 1.3:
				_rest(1.0)        # никто не ударил: открылся
		"aim":
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > 0.55:
				F["hit"] = false
				_to("dash")
				Arcs.rush(g, e, "palace", F["dir"], 0.48)
		"dash":
			e.swing = 0.2
			var wall := _dash(g, e, F["dir"], 700.0, dt)
			if wall and F["st"] > 0.06:
				_dizzy(g, e, 2.0, "Клинок в камне!")
			elif F["st"] > 0.46:
				_rest(0.7)
		"spikes":
			if F["st"] > 1.6:
				_rest(1.2)


# ---------- удар по боссу ----------

# true — удар не прошёл
static func ward(g, e) -> bool:
	if F.is_empty():
		return false
	if F["over"] != "" or F["step"] in ["talk", "smoke", "slip", "tear", "leap"]:
		return true
	if F["step"] == "guard":
		F["parry"] = true
		g.net.boss.parry(g)
		g._clash(e.pos + Vector2.from_angle(e.face) * 24.0 + Vector2.UP * 40.0, e.face)
		g._sfx("block", e.pos, 0.0)
		g._float("Отбил!", e.pos + Vector2(-26, -120), Color("cfe8ff"))
		return true
	if _slips(g, e):
		return true
	if F.get("beast", false):
		Captive.struck(g.Bosses, g, e)
	if F["step"] == "dizzy":
		e.hp -= 1                  # пока открыт, бить выгоднее
	elif F["step"] == "still":
		e.hp -= 3                  # отец на миг пришёл в себя и не защищается
	F["hits"] += 1
	return false


static func end(g, e) -> void:
	if F.get("far", false):      # последний удар мой, но решает ведущий
		return
	e.hp = 1
	if F["over"] != "":          # уже сдался: второй раз не платит
		return
	var last := 3 if _three() else 2
	if F["phase"] < last:        # сильный удар не перескакивает через повадку: она ещё впереди
		e.hp = maxi(1, int(F["full"] * (0.5 if last == 2 else 0.66 if F["phase"] == 1 else 0.33)))
		return
	_win(g, "force")


# вещь из тайника легла на место
static func trick(g) -> void:
	if F.is_empty() or F["over"] != "" or not Vaults.got.has(F["key"]):
		return
	if not g.net.boss.tricks(g):
		_win(g, "trick")


static func _win(g, how: String) -> void:
	var key: String = F["key"]
	var e = F["e"]
	F["over"] = how
	F["win"] = 0.0
	F["marks"] = []
	F["beam"] = -1.0
	F["st"] = 0.0
	if not F.get("man", false):      # за Зулмат-беком ещё зверь: дворец не пройден
		beaten[key] = how
	e.state = "patrol"
	e.windup = 0.0
	e.swing = 0.0
	e.stun = 0.0
	e.kb = Vector2.ZERO
	g.zoom_hit = 0.55
	g.shake = 0.5
	if F["dark"] > 0.0:
		_dark(g, false)
	g._sfx("good" if how == "trick" else "hero_down", null, 0.0)
	var words: Array = {
		"bazaar": ["Забирай, только жизнь оставь…", "Нукеры читают книгу. Нукеры снимают шапки менялы и уходят."],
		"registan": ["Зверь лёг. Ключи звякнули о пол.", "Зверь обнюхал печать эмира, лёг и положил ключи к твоим ногам."],
		"slums": ["Хорош… Улица твоя.", "Братва молча считает монеты. Потом смотрит на атамана."],
		"observatory": ["Звёзды соврали…", "Луч дрогнул, согнулся и ударил в самого звездочёта."],
		"palace": ["Зверь падает.", "Люстра рухнула прямо на зверя."] if F.get("beast", false) else ["Зулмат-бек падает.", "Люстра рухнула на Зулмат-бека."] if F.get("man", false) else ["Личина треснула. Внутри кто-то есть.", "Люстра расколола личину. Внутри кто-то есть."]}[key]
	g._say(words[0 if how == "force" else 1], 6.0)
	# люди босса больше не враги: при хитрости уходят сами, при силе разбегаются
	for m in F["men"]:
		if not m.dead and not m.gone:
			m.state = "patrol"
			m.windup = 0.0
			m.job = {"brain": _walk_off, "bossy": true}


static func _walk_off(g, m, dt: float) -> void:
	m.state = "patrol"
	if _go(g, m, g.houses.plan.exit_at * TS + Vector2(0, -14), 130.0, dt) or g.houses.in_t > 600.0:
		m.gone = true


# после победы: миг тишины, потом награда и дверь
static func _after(g, e, dt: float) -> void:
	e.moving = false
	if F.get("beast", false) or F.get("man", false):      # дальше сценка (tale.gd)
		if F["st"] > 1.9 and not g.hero.dead:
			g.Tale.next = "father" if F.get("beast", false) else "nigora"
		return
	if F["key"] == "palace":
		Father.scene_(g, F, dt)
		return
	if F["win"] > 0.0 and _bows_out() and not F.get("left_hall", false):      # перехитрили: уходит сам
		F["left_hall"] = _go(g, e, g.houses.plan.exit_at * TS + Vector2(0, -14), 120.0, dt) or F["st"] > 14.0
	if F["st"] < 1.6 or F["win"] > 0.0:
		return
	F["win"] = 1.0
	var key: String = F["key"]
	var how: String = F["over"]
	var pay: int = PAY[key][0 if how == "force" else 1]
	if pay > 0:
		g.hero.coins += pay
		g._fx_coins(g.hero.pos)
		g._float("+%d" % pay, g.hero.pos + Vector2(-20, -110), Color("f4d03f"))
	match key:
		"bazaar":
			g._to_bag("star_dagger" if how == "force" else "star_ruby")
			g._say("Серебро менялы твоё, а первый кусок скрижали уже у тебя. Осталось три." if g.Tale.seen(g, "shard") else "Серебро менялы твоё. Базар выдохнул.", 5.0)
		"registan":
			g.hero.keyring = true
			g.story["keys"] = true
			g.wanted = false
			g.heat = 0
			g._say(("Третий кусок скрижали твой! " if g.Tale.seen(g, "barrack") else "") + "Ключи стражи твои, розыск снят: замки открыты.", 5.0)
		"slums":
			g.Guild.respect += 2
			g._say("Второй кусок скрижали твой! Шайка разошлась и в твою лавку больше не ломится." if g.Tale.seen(g, "ataman") else "Шайка разошлась: разбойники больше не ломятся в твою лавку.", 6.0)
		"observatory":
			g._to_bag("star_pearl")
			g.Works.tip = true
			g._say(("Четвёртый кусок скрижали твой! " if g.Tale.seen(g, "moon") else "") + "Книга звёзд твоя. Завтра она укажет богатую дверь.", 5.0)
	_open_up(g)


# побит хитростью: этот не лежит, а уходит за своими людьми
static func _bows_out() -> bool:
	return F["over"] == "trick" and F["key"] in ["bazaar", "slums"]


# перстень поднят: история закончена, дверь открыта (зовёт father.gd)
static func ring(g) -> void:
	if F.get("ring", false):
		return
	F["ring"] = true
	F["win"] = 1.0
	if g.foreign:      # в чужом городе это чужая история
		g._say("Это был его отец. Уходи тихо.", 6.0)
	else:
		g._ring_taken()
	_open_up(g)


static func _open_up(g) -> void:
	_exit(g, true)
	g._sfx("bars", null, 0.0)
	g._save()


# тело в рывке и луч: ранят того вора, что на этом экране, кто бы ни вёл бой
static func _touch(g, e) -> void:
	var h = g.hero
	match F["key"] + " " + F["step"]:
		"registan dash", "slums lunge", "palace dash":
			if not F.get("hit", false) and e.pos.distance_to(h.pos) < (66.0 if F.get("beast", false) else 48.0):
				F["hit"] = true
				g._hurt_hero(Captive.HARD if F.get("beast", false) else 1, e.pos)
		"observatory beam":
			var d := Vector2.from_angle(F["beam"])
			if F["beam"] != -1.0 and inside({"kind": "line", "at": e.pos + d * 34.0, "dir": d, "len": 900.0, "wide": 26.0}, h.pos) and g._los(e.pos, h.pos) and g.Leaps.lift(h) < 24.0 and h.inv_t <= 0.0 and not g.Suits.fireproof(g):
				g._hurt_hero(1, e.pos)


# ---------- каждый кадр ----------

static func update(g, dt: float) -> void:
	if not on(g):
		return
	F["t"] += dt
	var e = F["e"]
	e.kb *= 0.6                    # великого человека не отбросить
	if e.stun > 0.0:
		e.stun = minf(e.stun, 0.12)
	e.robbed = true
	Unstick.boss(g, F, dt)
	_marks(g, dt)
	if F.is_empty():
		return
	if F["over"] == "":
		_touch(g, e)
		if F.is_empty():
			return
	if F["key"] == "palace":
		_lamp(g, e, dt)


# ---------- рисунок ----------

static func draw_low(g, c: CanvasItem) -> void:
	if not on(g):
		return
	if F["key"] in ["bazaar", "slums", "registan"]:
		_rug(c, Rect2(at(g, 6.4, 3.2), Vector2(9.2, 6.6) * TS), {"bazaar": Color("1f5a4c"), "slums": Color("9a6248"), "registan": Color("8a5a3a")}[F["key"]], F["key"] == "slums")
	if F["key"] == "palace":
		c.draw_rect(Rect2(at(g, 9.4, 2.2), Vector2(3.2, 9.8) * TS), Color("6e1f26"))
		c.draw_rect(Rect2(at(g, 9.55, 2.2), Vector2(2.9, 9.8) * TS), Color("8f2b30"))
		for k in 9:
			Art.flat(c, "sign:sun", at(g, 11.0, 2.9 + k * 1.04), Color(1, 0.9, 0.7, 0.32))
	elif F["key"] == "observatory":
		for r in [70.0, 150.0, 232.0]:
			c.draw_arc(at(g, 11.0, 5.6), r, 0.0, TAU, 48, Color(0.55, 0.75, 1.0, 0.3), 3.0)
		for k in 12:
			var v := Vector2.from_angle(k * TAU / 12.0)
			c.draw_line(at(g, 11.0, 5.6) + v * 70.0, at(g, 11.0, 5.6) + v * 232.0, Color(0.55, 0.75, 1.0, 0.16), 3.0)
	for m in F["marks"]:
		_draw_mark(g, c, m)


# большой ковёр посреди зала; у атамана старый, в дырах
static func _rug(c: CanvasItem, r: Rect2, dye: Color, worn: bool) -> void:
	c.draw_rect(Rect2(r.position + Vector2(3, 5), r.size), Color(0, 0, 0, 0.25))
	for k in int(r.size.y / 9.0):      # бахрома
		for x in [r.position.x - 7.0, r.end.x]:
			c.draw_rect(Rect2(x, r.position.y + 3 + k * 9.0, 7, 3), Color("d8c49a"))
	c.draw_rect(r, dye.darkened(0.45))
	c.draw_rect(r.grow(-5), Color("c9a04e").darkened(0.15 if not worn else 0.4))
	c.draw_rect(r.grow(-9), dye.darkened(0.25))
	c.draw_rect(r.grow(-30), Color("c9a04e").darkened(0.25 if not worn else 0.45))
	c.draw_rect(r.grow(-33), dye)
	var gold := Color("e2c27a") if not worn else Color("8a6a48")
	var step := 27.0
	for x in int((r.size.x - 18.0) / step):      # ромбы по кайме
		for y in [r.position.y + 19.5, r.end.y - 19.5]:
			_gem(c, Vector2(r.position.x + 22.0 + x * step, y), 7.0, gold)
	for y in range(1, int((r.size.y - 30.0) / step)):
		for x in [r.position.x + 19.5, r.end.x - 19.5]:
			_gem(c, Vector2(x, r.position.y + 22.0 + y * step), 7.0, gold)
	for k in 3:
		var m := r.get_center() + Vector2((k - 1) * r.size.x * 0.27, 0)
		_gem(c, m, 58.0, gold.darkened(0.2))
		_gem(c, m, 52.0, Color("7e2a2c") if not worn else dye.darkened(0.2))
		_gem(c, m, 30.0, gold.darkened(0.1))
		_gem(c, m, 25.0, dye.darkened(0.3))
		_gem(c, m, 10.0, gold)
	if worn:
		for v in [Vector2(0.16, 0.2), Vector2(0.7, 0.78), Vector2(0.9, 0.3), Vector2(0.36, 0.86)]:
			c.draw_circle(r.position + r.size * v, 17.0, Color("5a4632"))
			c.draw_circle(r.position + r.size * v + Vector2(11, 6), 11.0, Color("5a4632"))


static func _gem(c: CanvasItem, m: Vector2, s: float, dye: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([m + Vector2(-s, 0), m + Vector2(0, -s), m + Vector2(s, 0), m + Vector2(0, s)]), dye)


static func _draw_mark(g, c: CanvasItem, m: Dictionary) -> void:
	var u: float = clampf(m["t"] / m["max"], 0.0, 1.0)
	var hot := Color(1.0, 0.94, 0.6) if m.get("light", false) else (Color(0.6, 0.8, 1.0) if m.get("star", false) else Color(1.0, 0.28, 0.2))
	var base := Color(hot, 0.26 + 0.12 * u)
	var full := Color(hot, 0.46)
	var edge := Color(hot, 0.8 + 0.2 * u)
	match m["kind"]:
		"circle":
			c.draw_set_transform(m["at"], 0.0, Vector2(1.0, 0.83))
			c.draw_circle(Vector2.ZERO, m["r"], base)
			c.draw_circle(Vector2.ZERO, m["r"] * u, full)
			c.draw_arc(Vector2.ZERO, m["r"], 0.0, TAU, 36, edge, 3.0)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"cone":
			for k in 2:
				var pts := PackedVector2Array([m["at"]])
				var far: float = m["len"] * (1.0 if k == 0 else u)
				for s in 15:
					pts.append(m["at"] + (m["dir"] as Vector2).rotated(lerpf(-m["half"], m["half"], s / 14.0)) * maxf(4.0, far))
				c.draw_colored_polygon(pts, base if k == 0 else full)
				if k == 0:
					pts.append(m["at"])
					c.draw_polyline(pts, edge, 3.0)
		"line":
			var d: Vector2 = m["dir"]
			var n: Vector2 = d.orthogonal() * m["wide"] * 0.5
			var a: Vector2 = m["at"]
			var b: Vector2 = a + d * m["len"]
			c.draw_colored_polygon(PackedVector2Array([a + n, b + n, b - n, a - n]), base)
			var q: Vector2 = a.lerp(b, u) if not m.get("spikes", false) else b
			c.draw_colored_polygon(PackedVector2Array([a + n, q + n, q - n, a - n]), full if not m.get("spikes", false) else Color(hot, 0.05 + 0.2 * u))
			c.draw_polyline(PackedVector2Array([a + n, b + n, b - n, a - n, a + n]), edge, 3.0)
			if m.get("spikes", false):
				var st := 1 if u > 0.55 else 0
				if u > 0.93:
					st = 3
				for y in int(m["len"] / TS):
					for x in 2:
						var p := a + Vector2(-TS * 0.6 + x * TS * 1.2, 24.0 + y * TS)
						Art.flat(c, "holes", p)
						if st > 0:
							Art.flat(c, "spike:%d" % st, p + Vector2(0, -3))


static func draw_boss(g, e) -> void:
	Pix.big = 1.3
	Pix.foot = e.pos
	_boss_body(g, e)
	Pix.big = 1.0


static func _boss_body(g, e) -> void:
	var c: CanvasItem = g.world
	if F.is_empty():
		return
	if F["key"] == "palace" and F["over"] != "" and F.get("act", "crack") != "crack":
		Father.draw(g, F)
		return
	if F["step"] != "smoke" and Looks.draw(g, F, e):
		return
	if F["over"] != "" and F["st"] > 0.2:
		if F.get("left_hall", false):
			return
		Pix.shadow(c, e.pos + Vector2(0, -3), 26.0, 0.5)
		if _bows_out() and F["win"] > 0.0:
			g._spr_rig(e.style, e.face, "stride", int(g.time * 10.0), e.pos)
			return
		if (F["over"] == "force" or F.get("man", false)) and F["key"] != "registan":      # побит в бою: падает и лежит (27.12: раньше так и оставался стоять)
			g._spr_rig(e.style, 0.0, "die", clampi(int((F["st"] - (1.0 if F.get("out", false) else 0.2)) * 6.0), 0, 2), e.pos)
			return
		g._spr_rig(e.style, e.face, "hurt" if F["over"] == "force" or F["key"] != "registan" else "breathe", 1 if F["over"] == "force" or F["key"] != "registan" else int(g.time * 5.0) % 16, e.pos)
		return
	if F["step"] == "smoke":
		return
	if F["step"] == "guard":
		Pix.shadow(c, e.pos + Vector2(0, -3), 26.0, 0.5)
		g._spr_rig(e.style, e.face, "smooth_slash", 4, e.pos)
		var o: Vector2 = e.pos + Vector2(0, -44) + Vector2.from_angle(e.face) * 26.0
		c.draw_arc(o - Vector2.from_angle(e.face) * 26.0, 46.0, e.face - 0.8, e.face + 0.8, 16, Color(0.75, 0.92, 1.0, 0.6 + 0.3 * sin(g.time * 14.0)), 5.0)
		return
	if F["step"] in ["flash"] or F["key"] == "registan":
		var hand: Vector2 = e.pos + Vector2.from_angle(e.face) * 20.0 + Vector2(0, -36)
		c.draw_circle(hand, 26.0 if F["step"] != "flash" else 40.0, Color(1.0, 0.86, 0.5, 0.18))
	e.job.erase("draw")
	var was: float = e.stun
	if F["step"] == "dizzy":
		e.stun = 0.1
	g._draw_enemy(e)
	e.stun = was
	e.job["draw"] = draw_boss
	if F["key"] == "registan":
		Pix.spr(c, "lantern", e.pos + Vector2.from_angle(e.face + 0.9) * 22.0 + Vector2(0, -14), 3, 0)


static func _draw_shade(g, s) -> void:
	Pix.shadow(g.world, s.pos + Vector2(0, -3), 20.0, 0.3)
	if Looks.shade(g, s):
		return
	var anim := "smooth_slash" if s.windup > 0.0 or s.swing > 0.0 else ("stride" if s.moving else "breathe")
	g._spr_rig("emir", s.face, anim, 4 if s.windup > 0.0 else int(s.gait), s.pos, Color(0.32, 0.22, 0.46, 0.78))


static func draw_high(g, c: CanvasItem) -> void:
	if not on(g):
		return
	var e = F["e"]
	# мешки и звёзды летят к своим кругам
	for m in F["marks"]:
		var u: float = clampf(m["t"] / m["max"], 0.0, 1.0)
		if m.has("bag"):
			Pix.spr(c, "sack", Arcs.at(m), 3)
		elif m.get("star", false) and u > 0.5:
			var p := Arcs.at(m)
			c.draw_circle(p, 11.0, Color(0.85, 0.95, 1.0))
	if F["key"] == "observatory" and F["step"] in ["warm", "beam"] and F["beam"] != -1.0:
		var d := Vector2.from_angle(F["beam"])
		var from: Vector2 = e.pos + Vector2(0, -40) + d * 20.0
		var owl: bool = Looks.on("observatory")
		if owl:      # голова опущена к самому полу: луч идёт прямо из глаз
			from = Looks.eyes(e, F["beam"])
		var far := 900.0
		for k in range(2, 60):      # до стены или столба
			var p: Vector2 = e.pos + d * k * 16.0
			if g._blocked(p, 3.0) or not g._los(e.pos, p):
				far = k * 16.0
				break
		var b: Vector2 = from + d * far if not owl else e.pos + d * far + Vector2(0, -24)
		var past: Array = F.get_or_add("past", [])
		if F["step"] == "warm":
			past.clear()
		elif past.is_empty() or (past[-1][1] as Vector2).distance_to(b) > 1.0:
			past.append([from + d * 14.0 if not owl else from.lerp(b, 0.12), b])
			if past.size() > 26:
				past.pop_front()
		Arcs.glow(c, past)
		if F["step"] == "warm":
			c.draw_line(from, b, Color(1.0, 0.8, 0.4, 0.5), 3.0)
		else:
			c.draw_line(from, b, Color(1.0, 0.6, 0.2, 0.25), 30.0)
			c.draw_line(from, b, Color(1.0, 0.8, 0.4, 0.7), 14.0)
			c.draw_line(from, b, Color(1, 1, 0.9), 5.0)
			c.draw_circle(b, 16.0 + 4.0 * sin(g.time * 30.0), Color(1.0, 0.8, 0.4, 0.6))
			if owl:
				c.draw_circle(from, 17.0 + 2.0 * sin(g.time * 26.0), Color(1.0, 0.85, 0.45, 0.45))
				c.draw_circle(from, 8.0, Color(1, 1, 0.9, 0.9))
	if F["key"] == "palace":
		var a: Vector2 = F["lamp_at"]
		var up: float = lerpf(-250.0, 0.0, F["lamp_up"])
		if F["lamp_up"] < 1.0:
			c.draw_set_transform(a, 0.0, Vector2(1.0, 0.5))
			c.draw_circle(Vector2.ZERO, 78.0, Color(0, 0, 0, 0.18 + 0.2 * F["lamp_up"]))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var o := a + Vector2(0, up - 20.0)
		# верёвка: люстра, кольцо над троном, кольцо над лебёдкой, лебёдка
		var top := at(g, 11.0, -1.62)
		var turn := at(g, 15.2, -1.62)
		Art.rope(c, turn, top)
		Art.rope(c, F["winch"]["pos"] + Vector2(-2, -14), turn)
		Art.rope(c, top, o + Vector2(0, -72))
		Art.ring(c, top)
		Art.ring(c, turn)
		for v: Vector2 in [Vector2(-54, -26), Vector2(54, -26), Vector2(-20, -8), Vector2(20, -8)]:
			c.draw_line(o + Vector2(0, -72), o + v, Color("2a2018"), 3.0)
		var see := Color(1, 1, 1, 0.16) if F["over"] == "force" and F["st"] > 0.4 else Color(1, 1, 1, 0.55 if F["lamp_up"] < 0.2 and g.hero.pos.distance_to(o) < 130.0 else 1.0)
		for w in [[84.0, 0.0], [54.0, -26.0]]:
			c.draw_set_transform(o + Vector2(0, w[1]), 0.0, Vector2(1.0, 0.36))
			c.draw_arc(Vector2.ZERO, w[0], 0.0, TAU, 32, Color("5a3a14") * see, 16.0)
			c.draw_arc(Vector2.ZERO, w[0], 0.0, TAU, 32, Color("e0b24a") * see, 8.0)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for k in 8:
				var v := Vector2.from_angle(k * TAU / 8.0) * Vector2(w[0], w[0] * 0.36) + Vector2(0, w[1])
				c.draw_rect(Rect2(o + v + Vector2(-2, -13), Vector2(5, 13)), Color("f0e4c4") * see)
				c.draw_circle(o + v + Vector2(0, -17), 4.0 + sin(g.time * 11.0 + k), Color(1.0, 0.8, 0.35) * see)


static func draw_hud(g, c: CanvasItem, f: Font) -> void:
	if not on(g):
		return
	var e = F["e"]
	Glory.meet(g, e, String(F["name"]).to_upper())
	if F["key"] == "palace" and F.get("act", "") != "" or F["win"] > 0.0:      # побеждён: полоса жизни больше не нужна
		return
	var box := Rect2(390, 604, 500, 50)
	Talk.Frame.panel(c, box, 0.94)
	c.draw_string(f, box.position + Vector2(0, 21), F["name"], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 17, Color("ffe0b0"))
	var r := Rect2(box.position + Vector2(18, 29), Vector2(box.size.x - 36, 11))
	c.draw_rect(r, Color(0, 0, 0, 0.6))
	var k: float = 0.0 if F["over"] == "force" else clampf(float(e.hp) / F["full"], 0.0, 1.0)
	c.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2((r.size.x - 2) * k, r.size.y - 2)), Color("d8543c") if F["step"] != "dizzy" else Color("ffd76a"))
	for s in ([0.66, 0.33] if _three() else [0.5]):
		c.draw_rect(Rect2(r.position + Vector2(r.size.x * s - 1, 0), Vector2(2, r.size.y)), Color("1a1010"))
