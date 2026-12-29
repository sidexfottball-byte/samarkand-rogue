extends RefCounted
# Бобо Собир на привале: старик читает по звёздам и меняет очки талантов на то, что останется с вором навсегда.
# Откуда очки: цели, хозяева города, каждый новый ярус (talents.gd), а внизу ещё первая победа над каждым видом чудищ
# и первый проклятый сундук. Купленное хранится в Talents.below и работает в каждом следующем спуске.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const Talk := preload("res://talk.gd")
const LIST := {
	"flask": {"name": "Фляга с отваром", "cost": [1, 2, 3], "more": ["спасёт на последнем сердце, +2", "два глотка до привала", "три глотка до привала"]},
	"start": {"name": "Память тела", "cost": [2, 3], "more": ["спуск начинаешь с Силой 1", "и ещё со Стойкостью 1"]},
	"purse": {"name": "Тайный пояс", "cost": [1, 2], "more": ["погибнешь, но треть монет цела", "погибнешь, но две трети целы"]},
	"choice": {"name": "Зоркий глаз", "cost": [2], "more": ["на привале не три свитка, а четыре"]},
	"fourth": {"name": "Светлая голова", "cost": [3], "more": ["носишь не три навыка, а четыре"]},
}
const CHIEF := ["dev", "marid", "ajdaha", "knight"]      # за хозяев логова два очка

static var sips := 0             # сколько глотков осталось


static func lv(g, id: String) -> int:
	return int(g.Talents.below.get(id, 0))


static func refill(g) -> void:
	sips = lv(g, "flask")


# первая победа над видом чудища
static func met(g, e) -> void:
	if g.lvl.key != "deep" or not e.job.has("kind"):
		return
	var kind: String = e.job["kind"]
	_gift(g, "k:" + kind, 2 if kind in CHIEF else 1, "первая победа")


static func _gift(g, key: String, n: int, why: String) -> void:
	var T = g.Talents
	var got: int = T._once(key, n)
	if got <= 0:
		return
	T.points += got
	g._sfx("good", null, -3.0)
	g._float("+%d %s: %s" % [got, T.word(got), why], g.hero.pos + Vector2(-90, -132), T.TINT)


static func cursed(g) -> void:
	_gift(g, "c:curse", 2, "снял проклятие")


# осталось одно сердце: рука сама тянется к фляге
static func sip(g) -> void:
	var h = g.hero
	if sips <= 0 or h.hp != 1 or h.dead or g.lvl.key != "deep" or g.net.swapped:
		return
	sips -= 1
	h.hp = mini(h.max_hp, h.hp + 2)
	g._sfx("drink", null, 0.0)
	g._fx_burst(h.pos + Vector2(0, -50), 18, Color("ffb070"), 150.0, 0.6)
	g._float("Глоток из фляги +2", h.pos + Vector2(-70, -116), Color("ffb070"))


# погиб: сколько найденных монет удержал пояс
static func kept(g, found: int) -> int:
	return maxi(0, found) * lv(g, "purse") / 3


static func sage(g, x: float, y: float) -> void:
	var p := Places._use(g, "sage", x, y, [[Vector2(0, -4), 12.0]], "Бобо Собир: очки талантов", _chat)
	p["glow"] = func(): return [p["pos"] + Vector2(0, -40), 130.0, 0.6, Color(0.62, 0.9, 1.0)]
	p["draw"] = func(c, q):
		var look: Vector2 = g.hero.pos - q["pos"]
		Pix.shadow(c, q["pos"] + Vector2(0, -3), 22.0, 0.45)
		g._spr_rig("elder", look.angle() if look.length() < 190.0 else PI / 2.0, "breathe", int(g.time * 5.0) % 16, q["pos"])
		# над ладонью кружат звёзды: их столько, сколько очков в запасе
		var n: int = clampi(g.Talents.points, 1, 7)
		for k in n:
			var a: float = g.time * 0.9 + k * TAU / n
			g.Talents.star(c, q["pos"] + Vector2(cos(a) * 34.0, -92.0 + sin(a) * 9.0), 4.0, g.Talents.TINT if g.Talents.points > 0 else Color("6c7484"))


static func _chat(g, p: Dictionary) -> void:
	var m := talk(g)
	Talk.open(g, null, "Бобо Собир", "elder", m["line"], m["opts"])
	g.hero.face = (p["pos"] - g.hero.pos).angle()


static func talk(g, line := "") -> Dictionary:
	var T = g.Talents
	var opts := []
	for id: String in LIST:
		var d: Dictionary = LIST[id]
		var n := lv(g, id)
		if n >= d["cost"].size():
			opts.append({"t": "%s: %s" % [d["name"], d["more"][-1]], "sub": "есть", "off": "Это уже твоё, и навсегда."})
			continue
		var price: int = d["cost"][n]
		var it := {"t": "%s: %s" % [d["name"], d["more"][n]], "sub": "%d %s" % [price, T.word(price)], "act": func(): return _buy(g, id)}
		if T.points < price:
			it["off"] = "Не хватает очков: есть %d из %d. Их дают новые ярусы, первая победа над каждым чудищем, цели и хозяева города." % [T.points, price]
		opts.append(it)
	opts.append({"t": "Уйти"})
	if line == "":
		line = "Под землёй звёзд не видно, но я помню их все. У тебя %d %s. Что взять, останется с тобой навсегда." % [T.points, T.word(T.points)]
	return {"line": line, "opts": opts}


static func _buy(g, id: String):
	var T = g.Talents
	var d: Dictionary = LIST[id]
	var n := lv(g, id)
	if n >= d["cost"].size() or not T.pay(d["cost"][n]):
		return talk(g)
	T.below[id] = n + 1
	if id == "flask":
		sips += 1
	g._sfx("rune", null, 0.0)
	g._save()
	return talk(g, "Запомнил: %s. Осталось %d %s." % [d["more"][n], T.points, T.word(T.points)])
