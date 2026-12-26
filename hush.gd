extends RefCounted
# Тихо убрать: ЛКМ у стражника за спиной. Вор и стражник играют сцену вдвоём, пока она идёт, вора видно.
# Как именно, решают оружие и место: зажать рот, придушить, по затылку, подсечь, утащить в бочку или под воду, спрыгнуть сверху.
# Держишь ЛКМ до конца: тело сразу на руках. Стража из бочки можно схватить, даже если он идёт лицом.
const REACH := 62.0
const LOW := ["mace", "axe", "warhammer", "chekan", "flail", "kisten", "shield", "halberd", "scatter", "matchlock"]
const ARMS := ["fist", "sling", "bow", "crossbow", "staff", "whip", "war_fan", "chakra", "fire_pot", "blowpipe"]
# у каждого вида: сколько длится, когда удар, шум, что делают вор и стражник: [с какой секунды, движение, кадр от, кадр до], и сколько между ними
const ACT := {
	"gag": {"dur": 1.2, "hit": 0.46, "noise": 0.4,
		"h": [[0.0, "smooth_hush_gag", 0, 9], [0.34, "smooth_hush_gag", 9, 18], [0.5, "smooth_hush_gag", 18, 24], [0.68, "smooth_hush_lay", 0, 24]],
		"v": [[0.0, "smooth_hush_held", 0, 12], [0.46, "smooth_hush_held", 16, 24], [0.62, "smooth_hush_limp", 0, 24], [1.02, "die", 1, 1], [1.12, "die", 2, 2]],
		"gap": [[0.0, 28.0], [0.12, 20.0], [0.7, 20.0], [1.2, 32.0]]},
	"choke": {"dur": 1.6, "hit": 1.05, "noise": 0.3,
		"h": [[0.0, "smooth_hush_lock", 0, 8], [0.25, "smooth_hush_lock", 8, 16], [0.65, "smooth_hush_lock", 16, 8], [0.95, "smooth_hush_lock", 8, 16], [1.1, "smooth_hush_lay", 0, 24]],
		"v": [[0.0, "smooth_hush_held", 0, 8], [0.25, "smooth_hush_held", 8, 0], [0.45, "smooth_hush_held", 0, 8], [0.65, "smooth_hush_held", 8, 0], [0.85, "smooth_hush_held", 8, 24], [1.05, "smooth_hush_limp", 0, 24], [1.42, "die", 1, 1], [1.52, "die", 2, 2]],
		"gap": [[0.0, 28.0], [0.12, 18.0], [1.05, 18.0], [1.6, 32.0]]},
	"clout": {"dur": 0.95, "hit": 0.4, "noise": 1.6,
		"h": [[0.0, "smooth_hush_clout", 0, 8], [0.3, "smooth_hush_clout", 8, 16], [0.42, "smooth_hush_clout", 16, 24]],
		"v": [[0.0, "breathe", 0, 0], [0.4, "smooth_hush_limp", 6, 24], [0.66, "die", 1, 1], [0.76, "die", 2, 2]],
		"gap": [[0.0, 34.0], [0.4, 28.0], [0.95, 32.0]]},
	"trip": {"dur": 1.15, "hit": 0.72, "noise": 0.6,
		"h": [[0.0, "smooth_kick", 0, 24], [0.34, "smooth_hush_gag", 0, 9], [0.62, "smooth_hush_gag", 9, 18], [0.78, "smooth_hush_lay", 4, 24]],
		"v": [[0.0, "breathe", 0, 0], [0.16, "smooth_hush_limp", 8, 20], [0.5, "smooth_hush_limp", 20, 24], [0.86, "die", 1, 1], [0.98, "die", 2, 2]],
		"gap": [[0.0, 32.0], [0.3, 26.0], [0.6, 18.0], [1.15, 30.0]]},
	"drop": {"dur": 0.95, "hit": 0.3, "noise": 1.0,
		"h": [[0.0, "smooth_hush_leap", 0, 24], [0.3, "smooth_hush_lay", 8, 16], [0.62, "smooth_hush_lay", 16, 24]],
		"v": [[0.0, "breathe", 0, 0], [0.3, "smooth_hush_limp", 12, 24], [0.42, "die", 1, 1], [0.52, "die", 2, 2]],
		"gap": [[0.0, 30.0], [0.3, 8.0], [0.95, 26.0]]},
	"pull": {"dur": 1.15, "hit": 0.75, "noise": 0.5},
}
const FAR := 0.62                      # издалека (копьё, кнут, напарник): оседает один стражник

const LIE := 26.0                      # падает от вора, а не ему на ноги

const Prank := preload("res://prank.gd")      # шутки: начало и конец сцены вразнобой

static var S := {}                     # что идёт сейчас
static var kept := false               # ЛКМ ещё держат после убийства: не бить
static var turn := 0                   # по очереди: рот, подсечка


static func on(g) -> bool:
	return not S.is_empty() and is_same(S["g"], g)


# вор занят, но на виду
static func bare(h) -> bool:
	return h.ride != null and h.ride.get("how", "") == "hush"


# ---------- кого можно ----------

static func plain(g, e) -> bool:
	return not (e.dead or g._is_civ(e) or e.straw or e.type == "hound" or e.boss != "" or e.job.has("bossy") or e.job.has("brain") or e.job.has("end") or e.job.has("draw") or e.job.has("rope") or e.job.has("bogged"))


static func calm(g, e) -> bool:
	return plain(g, e) and e.state != "chase" and e.alert < 0.95 and not g.night.pact(g, e)


static func reach(g) -> float:
	var w: Dictionary = g._weapon_def()
	return clampf(float(w["range"]) + 14.0, REACH, 84.0) if w["kind"] == "melee" and not g.Feats.long_arm(g) else REACH


# кого уберёт нажатие прямо сейчас
static func prey(g):
	var h = g.hero
	if h.dead or on(g) or h.ride != null or h.rope != null:
		return null
	var best = null
	var near := 999.0
	if h.hide != null:
		if h.hide["phase"] != "inside" or not h.hide["kind"] in ["barrel", "fountain", "bale", "tree"]:
			return null
		var far: float = {"tree": 96.0, "fountain": 104.0}.get(h.hide["kind"], 84.0)
		for e in g.enemies:
			var d: float = e.pos.distance_to(h.hide["p"]["pos"])
			if d < far and d < near and calm(g, e):
				near = d
				best = e
		return best
	var most := reach(g)
	for e in g.enemies:
		var to: Vector2 = e.pos - h.pos
		var d := to.length()
		if d < most and d < near and calm(g, e) and g._angle_diff(e.face, to.angle()) < g._behind_angle() and (d < 30.0 or g.lvl.los(h.pos, e.pos) and not g._pillared(h.pos, e.pos)):
			near = d
			best = e
	return best


# с каната: стражник прямо под ногами
static func below(g):
	var h = g.hero
	var best = null
	var near := 62.0
	for e in g.enemies:
		if calm(g, e) and _free(g, e.pos) and absf(e.pos.y - h.pos.y) < 60.0 and absf(e.pos.x - h.pos.x) < near:
			near = absf(e.pos.x - h.pos.x)
			best = e
	return best


static func hint(g) -> String:
	if on(g):
		return Prank.hint(g)
	if g.hero.rope != null:
		return "ЛКМ  спрыгнуть на него" if g.hero.rope["phase"] == g.Ropes.Phase.WALK and below(g) != null else ""
	if prey(g) == null:
		return ""
	if g.hero.hide != null:
		return {"tree": "ЛКМ  спрыгнуть на него", "fountain": "ЛКМ  утянуть под воду"}.get(g.hero.hide["kind"], "ЛКМ  затащить к себе")
	return "ЛКМ  убрать тихо, держи: на руки"


# ---------- нажатие ----------

# true: кадр занят
static func press(g, aim: Vector2) -> bool:
	if kept:
		if g.inp["attack"]:
			return true
		kept = false
	if not g.inp["attack"] or g.hero.atk_t > 0.0 or g.hero.kick_t > 0.0 or g.hero.carry != null:
		return false
	var e = prey(g)
	if e == null:
		return false
	var to: Vector2 = e.pos - g.hero.pos
	# бьёт не туда только тот, кто с кем-то дерётся: иначе подсказка бы врала
	if g.hero.hide == null and to.length() > 34.0 and absf(angle_difference(to.angle(), (aim - g.hero.pos).angle())) > 1.4 and absf(angle_difference(to.angle(), (aim - g.hero.pos + Vector2(0, 40)).angle())) > 1.4 and g.enemies.any(func(q): return not q.dead and q.state == "chase" and q.pos.distance_to(g.hero.pos) < 170.0):
		return false
	return go(g, e, pick(g), 0.0, Prank.next(g))


static func pick(g) -> String:
	if g.hero.hide != null:
		return "drop" if g.hero.hide["kind"] == "tree" else "pull"
	var spr: String = g._weapon_def()["spr"]
	if spr in LOW:
		return "clout"
	if spr in ARMS:
		return "choke"
	turn += 1
	return "gag" if turn % 3 != 0 else "trip"


static func _free(g, p: Vector2) -> bool:
	return not g._blocked(p, 11.0) and g._prop_pen(p, 9.0) <= 0.0


static func go(g, e, kind: String, up := 0.0, joke := "") -> bool:
	var h = g.hero
	var act: Dictionary = ACT[kind] if joke == "" else Prank.begin(joke, ACT[kind])
	var c: float = cos(e.face)
	var side: float = signf(c) if absf(c) > 0.25 else (1.0 if e.pos.x >= h.pos.x else -1.0)
	var hide = h.hide
	if kind != "pull":
		var ok := false
		for s: float in [side, -side]:
			if _free(g, e.pos - Vector2(s * 26.0, 0)):
				side = s
				ok = true
				break
		if not ok and not (kind == "drop" and _free(g, e.pos)):      # с каната — хоть прямо на него
			return false
	h.steal = null
	h.pick = null
	h.trade = null
	h.crowd = false
	h.charge = 0.0
	h.primed = false
	h.moving = false
	h.kb = Vector2.ZERO
	h.rope = null
	h.atk_cd = maxf(h.atk_cd, 0.25)
	var count: int = g.props.size()
	var at: Vector2 = e.pos
	g.stat["backstab"] += 1
	g._kill_enemy(e, true)
	var late := []
	while g.props.size() > count:       # выпавшее ложится, когда ляжет сам
		late.append(g.props.pop_back())
	S = {"g": g, "e": e, "kind": kind, "act": act, "t": 0.0, "side": side, "at": at, "from": h.pos, "up": up, "hit": false, "late": late, "hide": hide}
	if joke != "":
		S["joke"] = joke
		S["end"] = ""
		S["said"] = {}
		S["mates"] = Prank.mates(g, e)
		e.body_hidden = true      # пока шутка идёт, для других он ещё живой
	e.pos = at
	e.kb = Vector2.ZERO
	e.job["draw"] = func(gm, en): _draw_prey(gm, en)
	if kind == "pull":
		h.hide["left"] = maxf(float(h.hide["left"]), 3.0)
	else:
		h.hide = null
		h.ride = {"how": "hush", "t": 0.0}
		h.face = _face(side)
	h.td_t = 0.42
	g.zoom_hit = float(act["dur"])
	g._sfx("rustle", null, -6.0)
	return true


static func _face(side: float) -> float:
	return 0.7 if side > 0.0 else PI - 0.7


# ---------- по ходу ----------

static func _gap(rows: Array, t: float) -> float:
	for k in range(1, rows.size()):
		if t < rows[k][0]:
			return lerpf(rows[k - 1][1], rows[k][1], (t - rows[k - 1][0]) / (rows[k][0] - rows[k - 1][0]))
	return rows[-1][1]


static func _shot(rows: Array, t: float, dur: float) -> Array:
	var i := 0
	while i + 1 < rows.size() and t >= rows[i + 1][0]:
		i += 1
	var end: float = rows[i + 1][0] if i + 1 < rows.size() else dur
	return [rows[i][1], roundi(lerpf(rows[i][2], rows[i][3], clampf((t - rows[i][0]) / maxf(0.01, end - rows[i][0]), 0.0, 1.0)))]


# каждый кадр, что бы ни случилось с вором
static func mind(g, dt: float) -> void:
	if not on(g):
		return
	var h = g.hero
	var act: Dictionary = S["act"]
	var pull: bool = S["kind"] == "pull"
	if h.dead or h.hurt_t > 0.0 and S["t"] > 0.05 or (h.hide == null if pull else not bare(h)):
		finish(g)
		return
	S["t"] += dt
	if S.has("joke"):
		Prank.tick(g, S)
		act = S["act"]
	var t: float = S["t"]
	if not S["hit"] and t >= act["hit"]:
		S["hit"] = true
		var e = S["e"]
		g._noise(S["at"], float(act["noise"]), true)
		g.juice.dust(S["at"] + Vector2(0, -2), 5, Vector2.ZERO, 0.9)
		if S.get("end", "") != "":
			Prank.strike(g, S)
		match S["kind"] if S.get("end", "") == "" else "":
			"gag", "trip":
				g._sfx("hit_pierce", S["at"], -4.0)
				g._fx_burst(S["at"] + Vector2(S["side"] * -4.0, -34), 5, Color(0.6, 0.1, 0.1, 0.8), 60.0, 0.5)
			"clout", "drop":
				g._sfx("thud", S["at"], -2.0)
				g._fx_burst(S["at"] + Vector2(0, -66), 6, Color("fff2c8"), 110.0, 0.28)
				g._impact(0.05)
			"pull":
				g._sfx("splash" if S["hide"]["kind"] == "fountain" else "lid", S["at"], -4.0)
		if S.get("end", "") == "":
			g._float("Тихо!" if act["noise"] < 1.5 else "Со спины!", e.pos + Vector2(-24, -104), Color("7ee0ff"))
	if t >= act["dur"]:
		finish(g)


static func ride(g, _dt: float) -> void:
	var h = g.hero
	h.moving = false
	h.sneaking = false
	h.step_dir = Vector2.ZERO
	if not on(g):
		h.ride = null
		return
	var t: float = S["t"]
	var to: Vector2 = S["at"] - Vector2(S["side"] * _gap(S["act"]["gap"], t), 3.0)
	if not _free(g, to):
		to = S["at"] - Vector2(S["side"] * 26.0, 3.0)
		if not _free(g, to):
			to = S["at"]
	h.pos = S["from"].lerp(to, smoothstep(0.0, 0.3 if S["kind"] == "drop" else 0.13, t))
	h.face = _face(S["side"])


static func finish(g) -> void:
	var h = g.hero
	var e = S["e"]
	var late: Array = S["late"]
	var pull: bool = S["kind"] == "pull"
	var side: float = S["side"]
	var whole: bool = S["t"] >= S["act"]["dur"]
	var spot: Vector2 = S["at"]
	var was := S
	S = {}
	if was.has("joke"):
		e.body_hidden = false
	if bare(h):
		h.ride = null
	e.job.erase("draw")
	e.face = _face(side)
	e.dead_t = 9.0
	late.reverse()
	g.props.append_array(late)
	if was.get("end", "") != "":
		Prank.done(g, was, whole)
		if h.dead or not whole or e.body_hidden:
			kept = g.inp["attack"]
			return
	elif not pull:
		e.pos.x += side * LIE
	if h.dead or not whole:
		return
	if pull:
		e.body_hidden = true
		e.job["draw"] = func(_g, _e): pass      # остался внутри
		e.pos = h.hide["p"]["pos"] + Vector2(0, 4)
		g._float("Тело спрятано", spot + Vector2(-60, -110), Color("cfe8ff"))
		kept = g.inp["attack"]
		return
	kept = g.inp["attack"]
	if kept and g.hero_drag == null:
		g.hero_drag = e
		e.body_seen = false
		g._float("Тело на руках. F: бросить", h.pos + Vector2(-90, -112), Color("cfe8ff"))


# убит издали: просто оседает
static func sink(g, e) -> void:
	if not e.dead or not plain_dead(e):
		return
	e.job["draw"] = func(gm, en):
		if en.dead_t >= FAR:
			en.job.erase("draw")
		var q := _shot([[0.0, "smooth_hush_held", 0, 8], [0.12, "smooth_hush_limp", 0, 24], [0.42, "die", 1, 1]], en.dead_t, FAR)
		_man(gm, en, q, en.pos)


static func plain_dead(e) -> bool:
	return not (e.straw or e.type == "hound" or e.job.has("draw") or e.job.has("rope") or e.job.has("bogged"))


# ---------- рисунок ----------

static func _style(e) -> String:
	return e.style if e.style != "" else e.type


static func _man(g, e, q: Array, at: Vector2) -> void:
	var down: bool = q[0] == "die"
	if not down:
		g.Pix.shadow(g.world, at + Vector2(0, -3), 22.0, 0.5)
	g._spr_rig(Prank.dressed(g, _style(e), Prank.tail(S) if on(g) and is_same(S["e"], e) else "", q[0]), e.face if not on(g) or not is_same(S["e"], e) else _face(S["side"]), q[0], q[1], at + Vector2(0, 8 if down else 0))


static func _draw_prey(g, e) -> void:
	if not on(g) or not is_same(S["e"], e):
		e.job.erase("draw")
		return
	pass      # рисует вор: он за спиной, а руки поверх


static func _show_prey(g, e) -> void:
	if S.has("joke") and Prank.draw(g, S, e):
		return
	var act: Dictionary = S["act"]
	var q := _shot(act["v"], S["t"], act["dur"])
	var at: Vector2 = S["at"]
	if q[0] == "smooth_hush_held":      # бьётся в руках
		at.x += roundf(sin(S["t"] * 34.0) * 1.5)
	elif q[0] == "die":
		at.x += S["side"] * (LIE if q[1] == 2 else LIE * 0.5)
	_man(g, e, q, at)


static func draw_hero(g) -> bool:
	var h = g.hero
	if h.dead or not bare(h) or not on(g):
		return false
	var act: Dictionary = S["act"]
	var t: float = S["t"]
	var q := _shot(act["h"], t, act["dur"])
	var up := 0.0
	if S["kind"] == "drop":
		var k := clampf(t / float(act["hit"]), 0.0, 1.0)
		up = S["up"] * (1.0 - k * k) + sin(k * PI) * 10.0
	var style: String = g._hero_style()
	var at: Vector2 = h.pos + Vector2(0, -up)
	g.Pix.shadow(g.world, h.pos + Vector2(0, -3), 22.0 - up * 0.08, 0.45 - up * 0.002)
	g.hero_look = [style, q[0], q[1], h.face]
	var over: bool = S["kind"] == "drop" and t < float(act["hit"]) + 0.1
	if over:
		_show_prey(g, S["e"])
	g._spr_rig(style, h.face, q[0], q[1], at)
	if not over:
		_show_prey(g, S["e"])
		if String(q[0]).begins_with("smooth_hush"):
			g._spr_rig(style, h.face, "arms_" + q[0], q[1], at)
	if S.has("joke") and Prank.over(g, S, style, q, at):
		return true
	if S["kind"] == "clout":
		var spr: String = g._weapon_def()["spr"]
		var a := lerpf(-2.2, 0.7, smoothstep(0.3, 0.42, t - float(act.get("lead", 0.0))))
		g.Pix.held(g.world, spr, g._hand(style, q[0], q[1], h.face, at), a if S["side"] > 0.0 else PI - a)
	return true


# из бочки: руки хватают за ворот и тянут внутрь. Зовёт _draw_hide_hero
static func draw_pull(g, _p: Dictionary) -> bool:
	if not on(g) or S["kind"] != "pull":
		return false
	var hd: Dictionary = g.hero.hide
	var spot: Vector2 = hd["spot"]
	var t: float = S["t"]
	var wet: bool = hd["kind"] == "fountain"
	var rim: float = spot.y + (4.0 if wet else 0.0)
	var side := 1.0 if S["at"].x >= spot.x else -1.0
	var out := smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.62, 0.9, t))
	var style: String = g._hero_style()
	var face := 0.7 if side > 0.0 else PI - 0.7
	g._spr_rig_clip(style, face, "smooth_hush_lock", 14, spot + Vector2(-side * 4.0, 92.0 - 52.0 * out), rim)
	# стражник: рывок к краю, через край и вниз головой за борт
	var k := smoothstep(0.14, 0.5, t)
	var fall := smoothstep(0.5, 0.95, t)
	var at: Vector2 = S["at"].lerp(spot + Vector2(side * 12.0, 44.0), k)
	at.y -= sin(k * PI) * 16.0
	at.y += fall * 62.0
	if fall < 1.0:
		var e = S["e"]
		var q := ["smooth_hush_held", int(fmod(t * 40.0, 16.0))] if t < 0.6 else ["smooth_hush_limp", 10]
		if k < 0.75:
			g._spr_rig(_style(e), face, q[0], q[1], at)
		else:
			g._spr_rig_clip(_style(e), face, q[0], q[1], at, rim + (1.0 - smoothstep(0.75, 1.0, k)) * 50.0)
	return true


# ---------- тащить тело ----------

# тело едет за вором: лежит всегда боком к нам, головой к нему. Свернул — плавно разворачивается следом
static func haul(g, b) -> void:
	var h = g.hero
	var off: Vector2 = b.pos - h.pos
	var mv: Vector2 = h.step_dir if h.moving else Vector2.ZERO
	if not b.job.has("side"):
		b.job["side"] = 1.0 if off.x >= 0.0 else -1.0
	if absf(mv.x) > 0.6 and signf(mv.x) == b.job["side"] and absf(mv.x) >= absf(mv.y) * 0.7:
		b.job["side"] = -b.job["side"]
	var s: float = b.job["side"]
	var want := Vector2(s * 40.0, clampf(-mv.normalized().y * 18.0, -14.0, 18.0) if mv != Vector2.ZERO else clampf(off.y, -14.0, 18.0))
	if signf(off.x) != s and absf(off.x) > 4.0:      # обходит вора дугой, а не сквозь него
		want.y = 20.0
	off = off.lerp(want, 0.16)
	var to: Vector2 = h.pos + off
	if g._blocked(to, 8.0):
		to = h.pos + off * 0.45
	b.pos = to
	b.kb = Vector2.ZERO
	b.job["laid"] = tow(g)


# куда вор смотрит, пока тащит: на ношу
static func tow(g) -> float:
	var off: Vector2 = g.hero_drag.pos - g.hero.pos
	var a := clampf(atan2(off.y, absf(off.x)), -0.8, 0.8)
	return a if off.x >= 0.0 else PI - a


static func lying(g, e, style: String) -> Array:
	var H = g.Pix.Hero3D
	var who: String = g.Dress.plain(style)
	if not H.on or not H.Crowd.HAND.has(who) or not H.Crowd.HAND[who].has("hauled"):
		return ["die", 2, e.job["laid"]]
	var busy: bool = g.hero_drag != null and is_same(g.hero_drag, e) and g.hero.moving
	return ["hauled", int(g.hero.t * 6.0) % 4 if busy else 0, e.job["laid"]]
