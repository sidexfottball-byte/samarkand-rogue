extends RefCounted
# Медь (31.12): оружие между каменным и железным, у каждого своя серия ударов (combos.gd) и свой супер, и медный инструмент.
# Достать медное можно только своими руками: руда из-под кладбища, горн, наковальня. Ни в лавках, ни у стражи его нет.
# Цифры в WEAPONS (game.gd) и LIST (feats.gd). Проверка: tools/copper_test.gd
const WEAPONS := ["copper_dagger", "copper_sabre", "copper_spear", "copper_mace", "copper_axe"]
const COPED := 6.0                # столько враг помнит уловку: второй раз подряд ни блик, ни гул, ни подсечка его не собьют
const GLOW := Color("ffcf8a")
# инструмент: сколько ударов служит, на сколько больше снимает с одного взмаха
const TOOLS := {
	"spade": {"name": "Медная лопата", "life": 60, "more": 1, "plan": [".c.", ".c.", ".w."], "tip": "Глину берёт с одного удара"},
	"pick": {"name": "Медная кирка", "life": 80, "more": 1, "plan": ["ccc", ".wc", ".w."], "tip": "Камень, руду и стены логова бьёт вдвое быстрее"},
	"axe": {"name": "Медный колун", "life": 70, "more": 1, "plan": ["cc.", "ccw", "..w"], "tip": "Деревья рубит вдвое быстрее. Для боя не годится"},
}

static var tools := {}            # что есть: вид -> сколько ударов осталось


# ---------- инструмент ----------

static func data() -> Dictionary:
	return tools


static func restore(d) -> void:
	tools = {}
	if d is Dictionary:
		for id in TOOLS:
			var n := int(d.get(id, 0)) if d.get(id, 0) is float or d.get(id, 0) is int else 0
			if n > 0:
				tools[id] = mini(n, int(TOOLS[id]["life"]))


static func has(id: String) -> bool:
	return int(tools.get(id, 0)) > 0


# взмах по дереву, глине, камню или стене. Сколько снять: простым инструментом один, медным два
static func bite(g, id: String) -> int:
	if g.net.swapped or not has(id):
		return 1
	tools[id] = int(tools[id]) - 1
	if tools[id] <= 0:
		tools.erase(id)
		g._sfx("scrape", null, 0.0)
		var word := "%s износилась. Дальше простой, медленнее." if String(TOOLS[id]["name"]).begins_with("Медная") else "%s износился. Дальше простым, медленнее."
		if g.mode == "lair":
			g._lair_say(word % TOOLS[id]["name"])
		else:
			g._say(word % TOOLS[id]["name"], 4.0)
	return 1 + int(TOOLS[id]["more"])


# чертежи для наковальни: пока инструмент цел, второй не нужен
static func todo() -> Array:
	var out := []
	for id: String in ["axe", "pick", "spade"]:
		var q: Dictionary = TOOLS[id]
		if has(id):
			continue
		var all := "".join(q["plan"])
		out.append({"id": "tool_" + id, "iron": 0, "copper": all.count("c"), "wood": all.count("w"), "stone": 0, "plan": q["plan"], "make": true, "name": q["name"], "tip": "%s. Служит %d ударов" % [q["tip"], q["life"]]})
	return out


static func made(id: String) -> String:
	id = id.substr(5)
	tools[id] = int(TOOLS[id]["life"])
	return "%s. %s" % [TOOLS[id]["name"], TOOLS[id]["tip"]]


# ---------- супер-удары ----------

static func _big(e) -> bool:
	return e.boss != "" or e.job.has("bossy") or e.job.has("brain") or e.job.get("big", false)


# сбить с толку: второй раз подряд не выходит, боссов не берёт вовсе
static func fool(g, e, sec: float) -> bool:
	if e.dead or _big(e) or g._is_civ(e) or float(e.job.get("coped", -99.0)) > g.time:
		return false
	e.job["coped"] = g.time + sec + COPED
	e.stun = maxf(e.stun, sec)
	e.windup = 0.0
	return true


# сколько врагов задето
static func strike(g, w: String, f: Dictionary, dmg: int) -> int:
	match f["how"]:
		"glare": return _glare(g, w, f, dmg)
		"trip": return _trip(g, w, f, dmg)
		_: return _gong(g, w, f, dmg)


# сабля: начищенный клинок ловит солнце или огонь и бьёт зайчиком в глаза. В темноте ловить нечего
static func _glare(g, w: String, f: Dictionary, dmg: int) -> int:
	var h = g.hero
	var lit: float = clampf(g._light_at(h.pos), 0.0, 1.0)
	var n := 0
	for e in g.Feats._near(g, float(f["far"])):
		var to: Vector2 = e.pos - h.pos
		if absf(angle_difference(h.face, to.angle())) > float(f["arc"]) * 0.5:
			continue
		var sees: bool = absf(angle_difference(e.face, (-to).angle())) < 1.6
		if to.length() < float(g._weapon_def()["range"]) + 14.0:
			g.Feats.land(g, e, dmg, to.normalized(), {"over": false, "push": 200.0})
			n += 1
		if lit >= 0.32 and sees and not e.dead and e.type != "hound" and fool(g, e, float(f["stun"])):
			g._float("Ослеп!", e.pos + Vector2(-26, -112), GLOW)
			n += 1
	glare_look(g, w, f, lit)
	if lit < 0.32:
		g._float("Темно, блика нет", h.pos + Vector2(-70, -132), Color("b8c0d8"))
	return n


static func glare_look(g, w: String, f: Dictionary, lit: float) -> void:
	g.net.acts.tell(g, "glare", w, Vector2.ZERO, lit)
	var h = g.hero
	var fx = g.fx
	fx.smear.swing(g, h, w, float(g._weapon_def()["range"]), h.face, 2.6, g.Feats.Art.way(h), 0.26)
	if lit < 0.32:
		return
	var from: Vector2 = h.pos + Vector2(0, -44) + Vector2.from_angle(h.face) * 34.0
	g.juice.star(from, 58.0, Color("fff2c8"))
	g._sfx("bell", null, -14.0)
	for i in 5:
		var a: float = h.face + (i - 2) * float(f["arc"]) * 0.2
		fx.lens(from + Vector2.from_angle(a) * float(f["far"]) * 0.42, a, float(f["far"]) * 0.95, 16.0 if i == 2 else 9.0, Color("fff0c0"), 0.24, 120.0, 0.012 * absi(i - 2))
	g._flash(from + Vector2.from_angle(h.face) * 90.0, 320.0, 1.3, 0.22, Color(1.0, 0.9, 0.66))


# копьё: древком по ногам. Падают все, кто рядом впереди
static func _trip(g, w: String, f: Dictionary, dmg: int) -> int:
	var h = g.hero
	var n := 0
	for e in g.Feats._near(g, float(f["far"])):
		var to: Vector2 = e.pos - h.pos
		if absf(angle_difference(h.face, to.angle())) > float(f["arc"]) * 0.5:
			continue
		n += 1
		g.Feats.land(g, e, dmg, to.normalized(), {"over": true, "push": 150.0})
		if fool(g, e, float(f["stun"])):
			e.job["felled"] = float(f["stun"])
			g._float("Сбил с ног!", e.pos + Vector2(-44, -104), GLOW)
			fx_dust(g, e.pos)
	trip_look(g, w, f)
	return n


static func fx_dust(g, at: Vector2) -> void:
	g.fx.ring_dust(at, 7, 130.0, g.fx._dusty(g, at))


static func trip_look(g, w: String, f: Dictionary) -> void:
	g.net.acts.tell(g, "trip", w)
	var h = g.hero
	var fx = g.fx
	var s: float = g.Feats.Art.way(h)
	fx.smear.swing(g, h, w, float(f["far"]), h.face, float(f["arc"]), -s, 0.28, 8.0)
	fx.smear.swing(g, h, w, float(f["far"]) * 0.66, h.face, float(f["arc"]) * 0.9, -s, 0.22, 10.0, 0.03)
	for i in 7:
		var d := Vector2.from_angle(h.face + (i - 3) * float(f["arc"]) / 7.0)
		fx.puff(h.pos + d * float(f["far"]) * 0.84, d.orthogonal() * -s * 80.0 + Vector2(0, -12), 0.5, fx._dusty(g, h.pos), true)


# булава: удар гудит как медный котёл. Щиты опускаются, рядом глохнут. Слышно на всю улицу
static func _gong(g, w: String, f: Dictionary, dmg: int) -> int:
	var h = g.hero
	var n := 0
	for e in g.Feats._near(g, float(f["r"])):
		var to: Vector2 = e.pos - h.pos
		if e.type == "shield":
			e.brk_t = maxf(e.brk_t, 4.0)
		if to.length() < float(f["r"]) * 0.62:
			g.Feats.land(g, e, dmg, to.normalized(), {"over": true, "push": 260.0})
		n += 1
		if fool(g, e, float(f["stun"])):
			g._float("Оглох!", e.pos + Vector2(-26, -108), GLOW)
	gong_look(g, w, f)
	g._noise(h.pos, 9.0, true)
	g._smash_around(float(f["r"]) * 0.6, 6.3)
	return n


static func gong_look(g, w: String, f: Dictionary) -> void:
	g.net.acts.tell(g, "gong", w)
	var h = g.hero
	var fx = g.fx
	var at: Vector2 = h.pos + Vector2.from_angle(h.face) * 44.0
	fx.smear.chop(g, h, w, float(g._weapon_def()["range"]), h.face, 2.2, 0.28)
	g._sfx("bell", at, -4.0)
	g._sfx("anvil", at, 2.0)
	for i in 4:      # волны гула одна за другой
		fx.ring(at + Vector2(0, -10), 14.0, float(f["r"]) * (0.55 + 0.17 * i), GLOW.lerp(Color("d06a2c"), i / 4.0), 0.34 + 0.05 * i, 7.0 - i, 0.07 * i)
	fx.ring_dust(at, 12, 190.0, fx._dusty(g, at))
	g.shake = maxf(g.shake, 0.35)


# нож и топор: удар как у всех, а потом своё. e — кого достали
static func after(g, w: String, e, dir: Vector2) -> void:
	var h = g.hero
	match w:
		"copper_dagger":      # уколол и отскочил
			h.kb = -dir * 640.0
			h.inv_t = maxf(h.inv_t, 0.22)
			g.juice.dust(h.pos, 4, dir, 0.9, g._dust_col(h.pos))
		"copper_axe":      # бородка топора цепляет и дёргает к себе, щит долой
			if e == null or e.dead or _big(e) or g._is_civ(e):
				return
			if e.type == "shield":
				e.brk_t = maxf(e.brk_t, 6.0)
				g._float("Щит сорван!", e.pos + Vector2(-44, -104), GLOW)
			e.kb = -dir * minf(520.0, maxf(0.0, e.pos.distance_to(h.pos) - 40.0) * 9.0)
			fool(g, e, 0.7)


# ---------- рисунок инструмента, лёжа: черенок слева ----------

static var _texs := {}


static func tex(id: String) -> ImageTexture:
	if not _texs.has(id):
		_texs[id] = ImageTexture.create_from_image(icon(id))
	return _texs[id]


static func icon(id: String) -> Image:
	var F := preload("res://fine.gd")
	var i := F.blank(40, 26)
	F.box(i, 1, 11, 32, 4, Color("2a1c1a"))
	F.box(i, 2, 12, 31, 2, Color("9a6238"))
	F.box(i, 2, 12, 31, 1, Color("c08a54"))
	var shape := []
	match id:
		"axe": shape = [Vector2(27, 8), Vector2(24, 24), Vector2(31, 25.5), Vector2(38, 24), Vector2(35, 8)]
		"spade": shape = [Vector2(26, 5), Vector2(33, 4.5), Vector2(39, 13), Vector2(33, 21.5), Vector2(26, 21)]
		_: shape = [Vector2(28, 10), Vector2(24, 1), Vector2(33, 7), Vector2(36, 13), Vector2(33, 19), Vector2(24, 25), Vector2(28, 16)]
	var poly := PackedVector2Array(shape)
	for y in 26:
		for x in 40:
			var p := Vector2(x + 0.5, y + 0.5)
			if Geometry2D.is_point_in_polygon(p, poly):
				var rim: bool = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)].any(func(d): return not Geometry2D.is_point_in_polygon(p + d, poly))
				i.set_pixel(x, y, Color("4a1810") if rim else Color("d8743a").lerp(Color("ffd9a8"), clampf((14.0 - absf(y - 10.0) * 1.6 - absf(x - 31.0)) / 14.0, 0.0, 0.8)))
	return i
