extends RefCounted
# Огород под рукой: кетмень рыхлит, семена сыплются из горсти, кумган поит сразу весь ряд вокруг, урожай летит в корзину.
# С каждой собранной грядки остаётся горсть своих семян: посадить её снова можно даром. Рост и гниль живут в game.gd (_garden_sync).
const Pix := preload("res://pix.gd")
const F := preload("res://fine.gd")
const Tool := preload("res://orchard_art.gd")
const ORDER := ["sabzi", "piyoz", "turp", "qovun", "tarvuz", "qovoq"]
const MELONS := ["qovun", "tarvuz", "qovoq"]       # бахча: одна большая плеть на грядку
const HE := ["piyoz", "tarvuz"]                    # «созрел», а не «созрела»
const ACTS := {"посадить": "sow", "посеять": "sow", "полить": "water", "собрать": "reap", "сжать": "reap", "подоить": "milk", "остричь": "shear", "вычесать": "reap", "задать": "feed", "выкопать": "hoe"}
const TIME := {"sow": 0.95, "water": 1.0, "reap": 0.6, "milk": 1.2, "shear": 0.9, "feed": 0.55, "hoe": 0.46}
const HIT := 0.24
const GLAZE := Color("2f8f9a")

static var seed := {}               # свои семена: вид → горстей
static var wet: Array = []          # куда только что лили: [точка, когда]


static func data() -> Dictionary:
	return seed


static func restore(d) -> void:
	seed = {}
	wet = []
	if d is Dictionary:
		for id in ORDER:
			if (d.get(id) is float or d.get(id) is int) and int(d[id]) > 0:
				seed[id] = mini(99, int(d[id]))


# ---------- семена ----------

static func own(id: String) -> int:
	return int(seed.get(id, 0))


static func cost(g, id: String) -> int:
	return 0 if own(id) > 0 else int(g.CROPS[id]["seed"])


static func sown(id: String) -> void:
	if own(id) > 0:
		seed[id] = own(id) - 1


static func saved(g, id: String) -> void:
	if id in ORDER:
		g.seed_pick = id      # следующей рука сама берёт эту горсть
		seed[id] = mini(99, own(id) + 1)


static func next(id: String) -> String:
	return ORDER[(ORDER.find(id) + 1) % ORDER.size()]


static func info(g, id: String) -> String:
	var s := "созреет через %s · %s" % [g._days(int(g.CROPS[id]["days"])), String(g.Supply.WHY[id]).get_slice(".", 0).to_lower()]
	return s + (" · своих семян %d" % own(id) if own(id) > 0 else "")


# «meva» на кухне — любой фрукт из сада
static func same(g, have: String, need: String) -> bool:
	return have == need or need == "meva" and (have in g.Orchard.TREES or have == "uzum")


# ---------- дело ----------

static func act_of(o: Dictionary) -> String:
	return ACTS.get(String(o.get("verb", "")).get_slice(" ", 0).trim_suffix(":"), "") if o["kind"] in ["bed_plot", "field", "vine", "tree", "hole", "herd", "byre"] else ""


# что полетит в корзину
static func fruit(g, o: Dictionary) -> String:
	return {"vine": "uzum", "field": "bugdoy", "tree": "", "hole": ""}.get(o["kind"], o.get("crop", ""))


# полил одну, вода достаётся и соседним: всё, что растёт на шаг вокруг
static func around(g, lot: Dictionary, at: Vector2) -> int:
	var c: Vector2i = Vector2i((at / 48.0).floor()) - g.Yard.org(g)
	var n := 0
	wet = []
	for k in lot.get("beds", {}):
		var q := Vector2i(int(k.get_slice(",", 0)), int(k.get_slice(",", 1)))
		if maxi(absi(q.x - c.x), absi(q.y - c.y)) > 1:
			continue
		wet.append(g.Yard.foot(g, g.Yard.cell(k)) + Vector2(0, -20))
		var b: Dictionary = lot["beds"][k]
		if b["crop"] != "" and not b["rot"] and int(b["watered"]) < g.day_n and g._bed_state(b) == "grow":
			b["watered"] = g.day_n
			n += 1
	return n


# после удачного действия: вор это делает на глазах. На итог не влияет, шаг прерывает
static func show(g, lot: Dictionary, how: String, at: Vector2, crop: String) -> void:
	var h = g.hero
	if how == "" or h.ride != null or h.dead or g.mode == "lair":
		return
	if how == "water" and not lot.is_empty():
		var n := around(g, lot, at)
		if n > 0:
			g._float("и ещё %d рядом" % n, at + Vector2(-44, -92), Color("9fdcf0"))
			g._save()
	var side := -1.0 if h.pos.x <= at.x else 1.0
	var to := Vector2(at.x + side * 20.0, h.pos.y)      # чуть сбоку: грядка перед ним, а соседняя не ближе
	if absf(h.pos.x - at.x) < 20.0 and not g._blocked(to, 11.0):
		h.pos = to
	h.face = 0.0 if side < 0.0 else PI
	h.ride = {"how": "bed", "act": how, "t": 0.0, "at": at, "side": side, "crop": crop, "hit": false}
	if how == "reap" and crop != "":
		for i in 5:
			g.Orchard.fly.append({"id": crop, "from": at + Vector2(randf_range(-18, 18), randf_range(-22, -4)), "t": -0.18 - i * 0.07})
		g._sfx("rustle", null, 0.0)
	elif how == "shear" and crop == "jun":
		for i in 6:
			g.Orchard.fly.append({"id": "jun", "from": at + Vector2(randf_range(-20, 20), randf_range(-34, -14)), "t": -0.3 - i * 0.12})
	elif how == "water":
		g._sfx("splash", null, -8.0)


static func on(g) -> bool:
	return g.hero.ride != null and g.hero.ride.get("how", "") == "bed"


# зовёт tricks.ride
static func work(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	r["t"] += dt
	h.moving = false
	h.charge = 0.0
	if not r["hit"] and r["t"] >= HIT:
		r["hit"] = true
		if r["act"] in ["sow", "hoe"]:
			g._sfx("step_dirt", null, 4.0)
			g.juice.chips(r["at"] + Vector2(0, -2), 6, [Color("6a4226"), Color("8a5a34"), Color("4a2c1a")], Vector2.ZERO, 0.6, 1.2)
	if r["t"] >= TIME[r["act"]] or r["t"] > 0.12 and (g.inp["move"].length() > 0.1 or g.inp["roll"] or g.inp.get("attack", false)):
		h.ride = null


# ---------- вид ----------

static func draw_hero(g) -> bool:
	var h = g.hero
	if h.dead or not on(g):
		return false
	var r: Dictionary = h.ride
	var t: float = r["t"]
	var how: String = r["act"]
	var style: String = g._hero_style()
	var side: float = -r["side"]
	var move := "chop"
	var frame := 0
	var ang := 0.0
	var hoe := how == "hoe" or how == "sow" and t < 0.46
	if hoe:
		var up := clampf(t / HIT, 0.0, 1.0)
		var down := clampf((t - HIT) / 0.22, 0.0, 1.0)
		frame = int(up * 4.99) if t < HIT * 0.86 else int(lerpf(7.0, 5.0, down))
		ang = lerpf(-0.6, -2.3, smoothstep(0.0, 0.7, up)) if t < HIT * 0.86 else lerpf(0.75, 0.2, down)
	elif how == "milk":
		move = "dig"
		frame = [1, 2, 1, 2][int(t * 7.0) % 4]
	elif how == "reap":
		move = "dig"
		frame = clampi(int(t / TIME[how] * 4.0), 0, 3)
	else:
		move = "steal"
		frame = clampi(int(t * 9.0), 0, 2) if how == "water" else [1, 2, 1, 2][int(maxf(0.0, t - (0.46 if how == "sow" else 0.0)) * 8.0) % 4]
	Pix.shadow(g.world, h.pos + Vector2(0, -3), 22.0, 0.45)
	g.hero_look = [style, move, frame, h.face]
	g._spr_rig(style, h.face, move, frame, h.pos)
	var hand: Vector2 = g._hand(style, move, frame, h.face, h.pos)
	if hoe:
		Tool.tool(g.world, "hoe", hand, ang, side)
	elif how == "milk":      # ведро под выменем, две белые струйки
		var o: Vector2 = h.pos + Vector2(side * 26.0, -2)
		g.world.draw_texture_rect(_t("pail", _pail), Rect2(o + Vector2(-14, -22), Vector2(28, 24)), false)
		for k in 2:
			if int(t * 7.0) % 2 == k:
				g.world.draw_line(o + Vector2(-4 + k * 8, -34), o + Vector2(-2 + k * 4, -19), Color("fffdf4"), 2.0)
	elif how == "shear":
		var open := 5.0 if int(t * 10.0) % 2 else 1.5
		for k in [-1.0, 1.0]:
			g.world.draw_line(hand, hand + Vector2(side * 17.0, k * open), Color("2a2430"), 5.0)
			g.world.draw_line(hand, hand + Vector2(side * 16.0, k * open), Color("c4ceda"), 2.5)
		Pix.fist(g.world, hand, Color("e6a16c"))
	elif how == "feed":
		for k in 4:
			g.world.draw_line(hand + Vector2(side * (k * 3.0 - 6.0), 3), hand + Vector2(side * (k * 5.0 - 4.0), -12 - k % 2 * 3), Color("e0bc54"), 2.0)
		Pix.fist(g.world, hand, Color("e6a16c"))
	elif how == "water":
		_jug(g.world, hand, side, smoothstep(0.15, 0.4, t) - smoothstep(0.85, 1.0, t))
	return true


# пока семена не легли, грядка ещё пустая
static func seen(g, at: Vector2, state: String) -> String:
	if on(g) and g.hero.ride["act"] == "sow" and g.hero.ride["t"] < 0.7 and state == "grow" and at.distance_to(g.hero.ride["at"]) < 20.0:
		return "empty"
	return state


# кумган: медный кувшин с носиком. tilt — насколько наклонён
static func _jug(c: CanvasItem, hand: Vector2, side: float, tilt: float) -> void:
	c.draw_set_transform(hand + Vector2(side * 3.0, 2), side * tilt * 0.75, Vector2(side, 1.0))
	c.draw_texture_rect(_t("jug", _jug_art), Rect2(-15, -4, 39, 33), false)
	c.draw_set_transform(Vector2.ZERO)
	Pix.fist(c, hand, Color("e6a16c"))


static func _jug_art() -> Image:
	var i := F.blank(26, 22)
	var cu := Color("b8743a")
	F.ell(i, 10, 13, 7.4, 6.6, F.tone(cu, -0.2))
	F.ell(i, 9.4, 12.2, 6.4, 5.6, cu)
	F.ell(i, 7.4, 10, 2.4, 2.4, Color("f0b878"))
	F.box(i, 7, 3, 6, 4, F.tone(cu, -0.06))
	F.box(i, 6, 2, 8, 2, F.tone(cu, 0.2))
	F.box(i, 5, 13, 10, 2, GLAZE)
	F.box(i, 7, 19, 7, 2, F.tone(cu, -0.36))
	F.line(i, Vector2(16, 13), Vector2(20, 7), 2, F.tone(cu, -0.08))
	F.line(i, Vector2(20, 7), Vector2(23, 6), 2, F.tone(cu, 0.16))
	return F.rim(i)


static func _pail() -> Image:
	var i := F.blank(20, 17)
	for y in range(4, 16):
		var w := 8.0 - (y - 4) * 0.22
		for x in range(roundi(9.5 - w), roundi(9.5 + w) + 1):
			F.px(i, x, y, F.tone(Color("a8743e"), 0.16 - absf(x - 7.0) * 0.045 - (0.14 if x % 4 == 0 else 0.0)))
	F.box(i, 2, 7, 15, 1, Color("5a5a68")); F.box(i, 3, 12, 13, 1, Color("5a5a68"))
	F.ell(i, 9.5, 4, 8.0, 2.6, Color("6a4424"))
	F.ell(i, 9.5, 4.3, 6.8, 1.9, Color("fffaf0"))
	return F.rim(i)


# над всем: струя, капли по соседним грядкам, горсть семян, мешочек над пустой грядкой
static func draw_over(g, c: CanvasItem) -> void:
	var near: Dictionary = g.Stead.near
	if near.get("kind", "") == "bed_plot" and near.get("state", "") == "empty" and not on(g):
		var p: Vector2 = near["pos"] + Vector2(0, -10 + sin(g.time * 3.0) * 2.0)
		Pix.spr_center(c, "s_" + g.seed_pick, p, 2)
	if not on(g):
		return
	var r: Dictionary = g.hero.ride
	var t: float = r["t"]
	var side: float = -r["side"]
	if r["act"] == "water" and t > 0.3 and t < 0.92:
		var from: Vector2 = g.hero.pos + Vector2(side * 40.0, -26)
		var spots: Array = wet if not wet.is_empty() else [r["at"]]
		for n in spots.size():
			var q: Vector2 = spots[n]
			for k in 5:
				var u := fposmod(t * 2.6 + k * 0.2 + n * 0.13, 1.0)
				var to := q + Vector2(F.h(k, n, 5) * 34.0 - 17.0, F.h(n, k, 9) * 26.0 - 13.0)
				var d := from.lerp(to, u) + Vector2(0, -sin(u * PI) * (14.0 + from.distance_to(to) * 0.22))
				c.draw_rect(Rect2(d.round(), Vector2(3, 5)), Color("7fd4f4", 0.9))
				c.draw_rect(Rect2(d.round(), Vector2(1, 2)), Color.WHITE)
				if u > 0.86:
					c.draw_arc(to, 5.0 * (u - 0.8) * 5.0, 0, TAU, 10, Color(0.7, 0.92, 1.0, 0.6), 1.5)
	elif r["act"] == "sow" and t > 0.5:
		for k in 9:
			var u := clampf((t - 0.5 - k * 0.02) * 3.4, 0.0, 1.0)
			if u > 0.0 and u < 1.0:
				var d: Vector2 = (g.hero.pos + Vector2(side * 22.0, -34)).lerp(r["at"] + Vector2(F.h(k, 2, 5) * 36.0 - 18.0, F.h(k, 4, 9) * 28.0 - 14.0), u) + Vector2(0, -sin(u * PI) * 12.0)
				c.draw_rect(Rect2(d.round() - Vector2(1, 1), Vector2(4, 4)), Color("3a2418"))
				c.draw_rect(Rect2(d.round(), Vector2(2, 2)), Color("f0d890"))


static var kept := {}


static func _t(key: String, make: Callable) -> Texture2D:
	if not kept.has(key):
		kept[key] = ImageTexture.create_from_image(make.call())
	return kept[key]


# бахча: плеть с листьями и крупными плодами во всю грядку. stage 0 … 3
static func patch(c: CanvasItem, crop: String, stage: int, at: Vector2, sway: float) -> void:
	c.draw_texture_rect(_t("p%s%d" % [crop, stage], func(): return F.rim(_patch(crop, stage))), Rect2(at + Vector2(-24 + sway, -51), Vector2(48, 51)), false)


static func _patch(crop: String, stage: int) -> Image:
	var i := F.blank(32, 34)
	var leaf := {"qovun": Color("6aa84a"), "tarvuz": Color("4f9458"), "qovoq": Color("5a9a3c")}[crop] as Color
	if stage == 0:
		for q: Vector2 in [Vector2(9, 14), Vector2(22, 13), Vector2(15, 25)]:
			F.line(i, q, q + Vector2(0, 4), 1, F.tone(leaf, -0.2))
			F.ell(i, q.x - 2, q.y, 2.2, 1.4, F.tone(leaf, 0.2))
			F.ell(i, q.x + 2.4, q.y - 0.6, 2.2, 1.4, leaf)
		return i
	var vine := F.tone(leaf, -0.3)
	F.line(i, Vector2(5, 27), Vector2(12, 18), 1, vine)
	F.line(i, Vector2(12, 18), Vector2(22, 20), 1, vine)
	F.line(i, Vector2(22, 20), Vector2(27, 10), 1, vine)
	F.line(i, Vector2(12, 18), Vector2(8, 9), 1, vine)
	var spots := [Vector2(7, 10), Vector2(25, 11), Vector2(15, 17), Vector2(6, 25), Vector2(25, 25), Vector2(16, 8), Vector2(15, 28), Vector2(27, 18), Vector2(4, 17)]
	for k in 3 + stage * 2:
		var q: Vector2 = spots[k]
		var big := 2.8 + stage * 0.45
		F.ell(i, q.x, q.y + 1.2, big, big * 0.72, F.tone(leaf, -0.28))
		F.ell(i, q.x, q.y, big, big * 0.72, F.tone(leaf, 0.12 - 0.12 * (k % 3)))
		F.line(i, q + Vector2(-big + 1, 0), q + Vector2(big - 1, 0), 1, F.tone(leaf, 0.32))
	if stage == 1:
		return i
	if stage == 2:      # цвет и завязь
		for q: Vector2 in [Vector2(11, 14), Vector2(21, 24), Vector2(22, 7)]:
			F.ell(i, q.x, q.y, 2.0, 1.7, Color("f4c83c"))
			F.px(i, int(q.x), int(q.y), Color("d87a1c"))
	var r := 2.4 if stage == 2 else 6.4
	for q: Vector2 in ([Vector2(17, 13), Vector2(9, 21)] if stage == 2 else [Vector2(21, 11), Vector2(10, 21.5)]):
		_melon(i, crop, q, r)
	return i


static func _melon(i: Image, crop: String, q: Vector2, r: float) -> void:
	var skin := {"qovun": Color("e8c440"), "tarvuz": Color("3f9048"), "qovoq": Color("e88a2a")}[crop] as Color
	var wide := {"qovun": 1.24, "tarvuz": 1.12, "qovoq": 1.2}[crop] as float
	var tall := {"qovun": 0.86, "tarvuz": 0.98, "qovoq": 0.84}[crop] as float
	F.ell(i, q.x, q.y + 1.4, r * wide, r * tall, F.tone(skin, -0.42))
	F.ell(i, q.x, q.y, r * wide, r * tall, skin)
	F.ell(i, q.x - r * 0.3, q.y - r * 0.3, r * wide * 0.56, r * tall * 0.5, F.tone(skin, 0.18))
	if r < 4.0:
		return
	var rib := {"qovun": Color("b88a24"), "tarvuz": Color("1d5530"), "qovoq": Color("b85e18")}[crop] as Color
	for k in 5:
		var u := (k - 2) / 2.4
		for y in range(-int(r * tall) + 1, int(r * tall)):
			var v := y / (r * tall)
			var x := q.x + u * r * wide * sqrt(maxf(0.0, 1.0 - v * v)) + ((y + k) % 3 - 1 if crop == "tarvuz" else 0)
			F.px(i, roundi(x), roundi(q.y + y), rib)
	F.px(i, int(q.x - r * 0.5), int(q.y - r * 0.5), Color("fff8e0"))
	F.px(i, int(q.x - r * 0.5) + 1, int(q.y - r * 0.5), Color("fff8e0"))
	F.line(i, q + Vector2(0, -r * tall), q + Vector2(2, -r * tall - 2), 1, Color("5a7a34"))
