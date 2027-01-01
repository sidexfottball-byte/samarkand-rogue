extends RefCounted
# Боевые приёмы (01.01): набрал нужные кнопки в драке со стражником, и вор играет приём целиком, вдвоём с ним.
# Приём приходит сам за каждый уровень (move_levels.gd), смотреть их в станции (station.gd). Кадры лежат в moves_art.gd.
const Art := preload("res://moves_art.gd")
const STYLES := ["guard", "watch", "shield", "captain", "bandit", "archer"]      # с этими приём играется целиком: для них сняты кадры
const DIRS := ["down", "se", "right", "ne", "up"]
# чьё оружие чьи приёмы берёт. У каждого вида свои, чужие не повторяются
const WEAPONS := {"sabre": ["kit_sabre", "sabre", "copper_sabre", "shamshir", "bulat", "blade_sabre"], "pchak": ["pchak", "my_pchak"], "mace": ["mace", "my_mace", "copper_mace"]}
const WINDOW := 1.1          # дольше этой паузы между кнопками набор начинается заново
const REACH := 125.0         # до стражника, когда нажата первая кнопка
const LAST := 165.0          # и не дальше этого в миг последней: пинок его отталкивает
const POWER := 3             # приём бьёт как три удара
const FELLED := 2.2          # выживший лежит столько секунд
const SKIN := Color("e6a16c")

static var known := {}       # изученные: id -> true
static var buf: Array = []   # набранные кнопки
static var at := -99.0
static var foe = null        # по кому набираем
static var S := {}           # идущий приём
static var lame := false     # набирают приём, которому нужно другое оружие: он не пойдёт, только подскажем
const NEED := {"sabre": "Нужна сабля в руке", "pchak": "Нужен пчак в руке", "mace": "Нужна булава в руке"}
const CATS := [["hit", "Атаки"], ["grab", "Захваты"], ["guard", "Защита"]]      # так они разложены на станции
const GRABS := ["z24", "z25", "z26", "z27", "z28", "z30", "z37", "z38", "z40", "z43"]
const GUARDS := ["z09", "z16", "z20"]
const FREE := GRABS + GUARDS      # идут с любым оружием и без него; атакам нужно своё
# по порядку, с уровня 2: сперва защита и захваты (клинок не нужен), потом атаки саблей, пчаком и булавой
const LEVELS := ["z09", "z24", "z16", "z28", "z20", "z43", "z04", "z08", "z36", "z03", "z17", "z01", "k1", "k4"]
# из захватов в этих по ходу отнимают клинок у стражника и бьют уже им
const TAKES := ["z25", "z27", "z30", "z37", "z43"]


static func data() -> Dictionary:
	return {"known": known.keys()}


static func restore(d) -> void:
	known = {}
	clear()
	S = {}
	if d is Dictionary and d.get("known") is Array:
		for id in d["known"]:
			known[str(id)] = true


static func clear() -> void:
	buf = []
	foe = null
	at = -99.0


static func on(g) -> bool:
	return not S.is_empty() and is_same(S["g"], g)


# ---------- что изучено и что можно ----------

static func klass(wid: String) -> String:
	for k in WEAPONS:
		if wid in WEAPONS[k]:
			return k
	return ""


# пойдёт ли приём с тем, что сейчас в руке
static func fits(id: String, weapon: String) -> bool:
	return id in FREE or Art.move(id).get("weapon", "") == weapon


static func cat(id: String) -> String:
	return "grab" if id in GRABS else ("guard" if id in GUARDS else "hit")


static func keys_of(m: Dictionary) -> Array:
	return m["keys"].map(func(k): return String(k[1]))


# приёмы вида оружия, по веткам первой кнопки, в одном и том же порядке
static func listed(weapon: String, first := "") -> Array:
	var all: Dictionary = Art.data()["moves"]
	var out := all.keys().filter(func(id): return all[id]["weapon"] == weapon and (first == "" or keys_of(all[id])[0] == first))
	out.sort_custom(func(a, b): return a.naturalnocasecmp_to(b) < 0)
	return out


# на каком уровне приём открывается; 0 — такого в списке нет
static func level_of(id: String) -> int:
	return LEVELS.find(id) + 2 if id in LEVELS else 0


# чего не хватает; пусто не бывает: учить нечего, приём приходит сам с уровнем (move_levels.gd)
static func why(_g, id: String) -> String:
	return "Изучено" if known.has(id) else "Откроется на уровне %d" % level_of(id)


# ---------- набор кнопок ----------

static func _pressed(g) -> Array:
	var out := []
	if g.inp.get("left_click", false):
		out.append("ЛКМ")
	if g.inp.get("throw", false):
		out.append("ПКМ")
	if g.inp.get("kick", false):
		out.append("C")
	if g.inp.get("interact", false):
		out.append("E")
	return out


static func style_of(e) -> String:
	return e.style if e.style != "" else e.type


static func fit(g, e) -> bool:
	# щитоносец — элита: приёмы его не берут
	return not (e.dead or g._is_civ(e) or e.straw or e.type in ["hound", "shield"] or e.boss != "" or not style_of(e) in STYLES
		or e.job.has("bossy") or e.job.has("brain") or e.job.has("end") or e.job.has("draw") or e.job.has("rope") or e.job.has("bogged"))


static func _near(g, from: Vector2, far: float, but = null):
	var best = null
	for e in g.enemies:
		var d: float = e.pos.distance_to(from)
		if d < far and e.state == "chase" and not is_same(e, but) and fit(g, e) and g.lvl.los(from, e.pos):
			far = d
			best = e
	return best


# приёмы, которые начинаются с набранного; full — набраны целиком
static func _match(weapon: String, seq: Array) -> Dictionary:
	var out := {"some": false, "full": ""}
	for id in known:
		var m := Art.move(id)
		if m.is_empty() or (weapon != "*" and not fits(id, weapon)):
			continue
		var k := keys_of(m)
		if k.size() >= seq.size() and k.slice(0, seq.size()) == seq:
			out["some"] = true
			if k.size() == seq.size():
				out["full"] = id
	return out


# вор сейчас вообще может начать приём: не верхом, без ноши и не в мундире стражника (для него кадры не снимались)
static func _able(g) -> bool:
	var h = g.hero
	return not (h.dead or h.ride != null or h.rope != null or h.carry != null or g.hero_drag != null) and g._hero_style().begins_with("hero")


static func _fresh(g) -> bool:
	return g.time - at <= WINDOW and foe != null and not foe.dead and foe.pos.distance_to(g.hero.pos) <= LAST


# E сейчас уйдёт в приём: «Обезоружить» тогда не предлагаем
static func takes_e(g) -> bool:
	if known.is_empty() or on(g) or not g.Pix.Hero3D.on or g.foreign or g.net.swapped or not _able(g):
		return false
	var weapon := klass(g.Feats.id(g))
	var fresh := _fresh(g)
	if not fresh and _near(g, g.hero.pos, REACH) == null:
		return false
	var seq: Array = (buf.duplicate() if fresh else []) + ["E"]
	while not seq.is_empty():
		if _match(weapon, seq)["some"]:
			return true
		seq.remove_at(0)
	return false


# true — это нажатие забрал приём, обычному удару и кнопке E оно не достаётся
static func press(g, aim: Vector2) -> bool:
	var keys := _pressed(g)
	if keys.is_empty() or known.is_empty() or on(g) or not g.Pix.Hero3D.on or g.foreign or g.net.swapped:
		return false
	var h = g.hero
	if not _able(g):
		clear()
		return false
	var weapon := klass(g.Feats.id(g))
	if not _fresh(g):
		buf = []
		foe = _near(g, h.pos, REACH)
	if foe == null:
		clear()
		return false
	at = g.time
	buf.append(keys[0])
	while not buf.is_empty() and not _match("*", buf)["some"]:
		buf.remove_at(0)      # ошибся кнопкой: хвост всё ещё может быть началом другого приёма
	if buf.is_empty():
		return false
	# сперва то, что пойдёт с этим оружием; если такого нет, слушаем дальше, чтобы сказать, чего не хватает
	var seq := buf.duplicate()
	while not seq.is_empty() and not _match(weapon, seq)["some"]:
		seq.remove_at(0)
	lame = seq.is_empty()
	if not lame:
		buf = seq
	var id: String = _match("*" if lame else weapon, buf)["full"]
	var mine: bool = keys[0] == "E" and not lame      # E ушла в набор: обезоружить и красть она сейчас не должна
	if id == "":
		return mine
	var e = foe
	clear()
	if lame:
		g._float(NEED[Art.move(id)["weapon"]], h.pos + Vector2(-90, -118), Color("ffb070"))
		return false
	return go(g, id, e) or mine


# на нём сейчас набирают приём: лучник в это время не пятится, иначе уходит дальше, чем приём достаёт
static func aimed(g, e) -> bool:
	return not lame and not buf.is_empty() and is_same(e, foe) and g.time - at <= WINDOW


# пока приём набирается, обычные удары не добивают того, на ком он сработает
static func hold(g, e, dmg: int) -> int:
	if not lame and buf.size() >= 2 and is_same(e, foe) and g.time - at <= WINDOW:
		return clampi(dmg, 0, maxi(0, e.hp - 1))
	return dmg


# ---------- сам приём ----------

static func _room(g, m: Dictionary, anchor: Vector2, side: float) -> bool:
	var frames: Array = m["frames"]
	for f in range(0, frames.size(), 5):
		for a in frames[f][1]:
			var p := anchor + Vector2(float(a[4]) * side, 0)
			if g._blocked(p, 8.0) or g._prop_pen(p, 7.0) > 0.0:
				return false
	return true


static func go(g, id: String, e) -> bool:
	var h = g.hero
	var m := Art.move(id)
	if m.is_empty():
		return false
	var second = null
	if int(m["two"]) == 1:
		second = _near(g, e.pos, 240.0, e)
		if second == null:
			g._float("Нужен второй стражник", h.pos + Vector2(-90, -118), Color("cfd8e8"))
			return false
	var side := 1.0 if e.pos.x >= h.pos.x else -1.0
	var anchor := Vector2.INF
	for y: float in [(h.pos.y + e.pos.y) * 0.5, h.pos.y, e.pos.y]:
		for x: float in [0.0, -26.0, 26.0, -52.0, 52.0, -80.0]:
			var p := Vector2(h.pos.x + x * side, y)
			if anchor == Vector2.INF and _room(g, m, p, side):
				anchor = p
	if anchor == Vector2.INF:
		g._float("Тесно", h.pos + Vector2(-24, -118), Color("cfd8e8"))
		return false
	var foes := [null, e, second]
	var bare: bool = klass(g.Feats.id(g)) != m["weapon"]
	S = {"g": g, "id": id, "m": m, "t": 0.0, "f": -1, "age": 0.0, "side": side, "anchor": anchor, "from": h.pos, "foes": foes,
		"was": [h.pos, e.pos, second.pos if second != null else Vector2.ZERO], "bare": bare, "took": took(id, m)}
	h.steal = null
	h.pick = null
	h.trade = null
	h.crowd = false
	h.atk_t = 0.0
	h.kick_t = 0.0
	h.charge = 0.0
	h.combo = 0
	h.moving = false
	h.kb = Vector2.ZERO
	h.face = 0.0 if side > 0.0 else PI
	for q in [e, second]:
		if q == null:
			continue
		q.job.erase("felled")
		q.job["draw"] = func(_g, _e): pass      # рисует вор, вместе с собой (draw_hero)
		q.stun = 99.0
		q.windup = 0.0
		q.swing = 0.0
		q.kb = Vector2.ZERO
		q.moving = false
	g._float(m["name"] + "!", h.pos + Vector2(-60, -126), Color("ffe08a"))
	g._sfx("rustle", null, -6.0)
	mind(g, 0.0)
	return true


# с какого кадра отнятый клинок уже у вора: первый вооружённый после пустых рук
static func took(id: String, m: Dictionary) -> int:
	var empty := false
	if id in TAKES:
		var frames: Array = m["frames"]
		for f in frames.size():
			var armed: bool = int(frames[f][1][-1][9]) == 1      # вор в списке последний
			if armed and empty:
				return f
			empty = empty or not armed
	return 1 << 30


# где стоит на земле тот, кто идёт под номером who (0 вор, 1 и 2 стражники)
static func _ground(a: Array) -> Vector2:
	var p: Vector2 = S["anchor"] + Vector2(float(a[4]) * S["side"], 0)
	return (S["was"][int(a[0])] as Vector2).lerp(p, clampf(S["age"] / 0.14, 0.0, 1.0))


# каждый кадр игры, пока идёт приём
static func mind(g, dt: float) -> void:
	if not on(g):
		return
	var h = g.hero
	var m: Dictionary = S["m"]
	var frames: Array = m["frames"]
	if h.dead or [1, 2].any(func(k): return S["foes"][k] != null and (S["foes"][k].dead or not g.enemies.has(S["foes"][k]))):
		stop(g, false)
		return
	S["age"] += dt
	S["t"] += dt * 1000.0
	var f: int = maxi(0, S["f"])
	while f < frames.size() - 1 and S["t"] >= float(frames[f][0]):
		S["t"] -= float(frames[f][0])
		f += 1
	for k in range(int(S["f"]) + 1, f + 1):
		_beat(g, k)
	S["f"] = f
	h.inv_t = maxf(h.inv_t, 0.15)
	h.moving = false
	h.sneaking = false
	h.step_dir = Vector2.ZERO
	h.kb = Vector2.ZERO
	for a in frames[f][1]:
		var who := int(a[0])
		if who == 0:
			h.pos = _ground(a)
		else:
			var e = S["foes"][who]
			e.pos = _ground(a)
			e.stun = 99.0
			e.kb = Vector2.ZERO
	if f >= frames.size() - 1 and S["t"] >= float(frames[f][0]):
		stop(g, true)


static func _spot(x: float, y: float) -> Vector2:
	return S["anchor"] + Vector2(x * S["side"], y)


# искры и пыль того кадра, на который они пришлись
static func _beat(g, f: int) -> void:
	var m: Dictionary = S["m"]
	for s in m["sparks"]:
		if int(s[0]) != f:
			continue
		var p := _spot(s[1], s[2])
		var big := float(s[3])
		g.juice.sparks(p, 0.0 if S["side"] > 0.0 else PI, int(6 + 5 * big), Color("ffe08a"), 0.7 + 0.2 * big)
		g.juice.star(p, 16.0 + 11.0 * big)
		g._sfx("clash" if int(s[4]) == 1 else "hit", p, -2.0, 0.1)
		g.shake = maxf(g.shake, 0.08 * big)
	for d in m["dust"]:
		if int(d[0]) == f:
			g.juice.dust(_spot(d[1], -2.0), 6, Vector2.ZERO, 0.9)


# whole — доиграл до конца: тогда стражники получают своё
static func stop(g, whole: bool) -> void:
	if S.is_empty():
		return
	var was := S
	S = {}
	var h = g.hero
	var last: Array = was["m"]["frames"][-1][1]
	h.atk_cd = maxf(h.atk_cd, 0.3)
	h.inv_t = maxf(h.inv_t, 0.5)
	for a in last:
		var who := int(a[0])
		if who == 0:
			continue
		var e = was["foes"][who]
		e.job.erase("draw")
		e.stun = 0.0
		if e.dead or not g.enemies.has(e) or not whole:
			continue
		e.face = 0.0 if float(a[4]) * was["side"] < 0.0 else PI
		var w: Dictionary = g._weapon_def()
		# без своего клинка бросок бьёт не слабее сабли
		var dmg: int = (maxi(2 if was["bare"] else 0, int(w["dmg"])) + g.smithy.edge(g)) * POWER
		if int(a[9]) == 0 and e.hp > dmg:
			g.Feats._disarm(g, e, true)      # саблю в приёме выбили
		g._hurt_enemy(e, dmg, Vector2.ZERO, 0.0)
		if e.dead:
			e.dead_t = 9.0      # уже лежит: заново не падает
		else:
			e.stun = FELLED
			e.job["felled"] = FELLED
	g._noise(h.pos, 5.0, true)


# ---------- рисунок ----------

static func draw_hero(g) -> bool:
	if not on(g) or g.hero.dead:
		return false
	var m: Dictionary = S["m"]
	var f: int = maxi(0, S["f"])
	var frame: Array = m["frames"][f]
	var side: float = S["side"]
	var c = g.world
	var ground: float = S["anchor"].y
	_arcs(g, m, f, false)
	var blade: String = String(g.WEAPONS.get(S["foes"][1].wid, {}).get("spr", "sword"))
	for q in frame[2]:
		g.Pix.held(c, blade, _spot(q[0], q[1]), q[2] if side > 0.0 else PI - float(q[2]))
	_fallen_shields(g, m, f)
	_trail(g, m, f)
	for a in frame[1]:
		_actor(g, a, side, ground)
	_arcs(g, m, f, true)
	_wind(g, m, f)
	return true


static func _actor(g, a: Array, side: float, ground: float) -> void:
	var who := int(a[0])
	var c = g.world
	var e = S["foes"][who] if who > 0 else null
	var style: String = g._hero_style().trim_suffix("_torch") if who == 0 else style_of(e)
	var anim: String = "mv_" + String(S["id"]) + ("f" if who == 2 else "")
	var feet := _ground(a)
	var lift := float(a[12])
	g.Pix.shadow(c, Vector2(feet.x, ground - 3), maxf(10.0, 22.0 - lift * 0.09), maxf(0.2, 0.5 - lift * 0.002))
	var pos := Vector2(feet.x, ground + float(a[5]))
	var flip := (int(a[3]) == 1) != (side < 0.0)
	var mod: Color = g._skin_light(pos)
	if int(a[11]) == 1:
		mod = Color(1.7, 1.7, 1.7)
	var hand: Vector2 = _spot(a[6], a[7]) + (feet - _spot(a[4], 0.0))
	var ang: float = a[8] if side > 0.0 else PI - float(a[8])
	var weapon := String(g._weapon_def()["spr"]) if who == 0 else String(g.WEAPONS.get(e.wid, {}).get("spr", "sword"))
	var skin: Color = SKIN if who == 0 else g.Rig.STYLES[g.Dress.plain(style)]["skin"]
	var armed: bool = int(a[9]) == 1 and (who == 0 or e.armed)
	if who == 0 and S["bare"]:      # своего клинка нет: в руке только отнятый
		armed = armed and int(S["f"]) >= int(S["took"])
		weapon = String(g.WEAPONS.get(S["foes"][1].wid, {}).get("spr", "sword"))
	var behind := int(a[10]) == 1
	var mat: String = g.Pix.mat
	if who > 0:
		g.Pix.mat = g.Tiers.mat_of(g, e)
	# щит кадрами приёма не снят, он рисуется поверх, как и в обычном бою
	var shield: bool = who > 0 and e.type == "shield" and int(S["f"]) < shield_off(S["m"], who)
	var face: float = [PI / 2.0, PI / 4.0, 0.0, -PI / 4.0, -PI / 2.0][int(a[2])]
	if flip:
		face = PI - face
	var away := sin(face) < -0.3       # стоит спиной: щит за телом
	var at := pos + Vector2(cos(face) * 20.0, -16.0 if away else -12.0)
	if shield and away:
		g.Pix.spr(c, "shield", at, 3, 0, false, mod)
	if armed and behind:
		g.Pix.held(c, weapon, hand, ang, skin)
	g.Pix.spr(c, "rig:%s:%s:%s" % [style, DIRS[int(a[2])], anim], pos, 3, int(a[1]), flip, mod)
	if armed and not behind:
		g.Pix.held(c, weapon, hand, ang, skin)
	if shield and not away:
		g.Pix.spr(c, "shield", at, 3, 0, false, mod)
	g.Pix.mat = mat


# с какого кадра щит выбит: первый удар приёма или стражника оторвали от земли
static func shield_off(m: Dictionary, who: int) -> int:
	var frames: Array = m["frames"]
	var hit: int = frames.size()
	for s in m["sparks"]:
		hit = mini(hit, int(s[0]))
	for f in hit:
		for a in frames[f][1]:
			if int(a[0]) == who and (float(a[12]) > 6.0 or float(a[5]) < -12.0):
				return f
	return hit


# выбитый щит лежит там, где стражник его выронил
static func _fallen_shields(g, m: Dictionary, f: int) -> void:
	for who in [1, 2]:
		var e = S["foes"][who]
		if e == null or e.type != "shield":
			continue
		var off := shield_off(m, who)
		if f < off:
			continue
		for a in m["frames"][mini(off, m["frames"].size() - 1)][1]:
			if int(a[0]) == who:
				var c = g.world
				c.draw_set_transform(_spot(float(a[4]) + 22.0, 6.0), 0.0, Vector2(1.0, 0.45))
				g.Pix.spr(c, "shield", Vector2.ZERO, 3, 0, false, Color(0.8, 0.8, 0.8))
				c.draw_set_transform(Vector2.ZERO)


# тонкий след клинка по последним кадрам замаха
static func _trail(g, m: Dictionary, f: int) -> void:
	if S["bare"] and f < int(S["took"]) or not m["swings"].any(func(s): return f >= int(s[0]) and f <= int(s[1])):
		return
	var pts := PackedVector2Array()
	var side: float = S["side"]
	for k in range(maxi(0, f - 5), f + 1):
		var a: Array = m["frames"][k][1][-1]      # вор в списке последний
		var ang := float(a[8])
		var p := _spot(float(a[6]) + cos(ang) * 33.0, float(a[7]) + sin(ang) * 33.0)
		pts.append(Vector2(p.x, minf(p.y, S["anchor"].y)))
	for k in range(1, pts.size()):
		var u := float(k) / (pts.size() - 1)
		g.world.draw_line(pts[k - 1], pts[k], Color(0.93, 0.97, 1.0, 0.85 * u), 1.0 + 3.0 * u)


# дуга по полу вокруг вора: дальняя половина за телами, ближняя перед ними
static func _arcs(g, m: Dictionary, f: int, front: bool) -> void:
	for q in m["ground"]:
		var s := int(q[0])
		var e := int(q[1]) - 4
		if f < s or f > int(q[1]):
			continue
		var head := minf(1.0, float(f - s) / maxf(1.0, e - s))
		var tail := maxf(0.0, head - 0.62) if f <= e else minf(head, 0.38 + (f - e) / 4.0 * 0.62)
		for k in 24:
			var p0 := lerpf(tail, head, k / 24.0)
			var p1 := lerpf(tail, head, (k + 1) / 24.0)
			var th0 := PI * (1.25 - 1.5 * p0)
			var th1 := PI * (1.25 - 1.5 * p1)
			if (sin((th0 + th1) * 0.5) >= 0.0) != front:
				continue
			var a := _spot(float(q[2]) + float(q[6]) * float(q[3]) * cos(th0), -float(q[5]) - 3.0 + float(q[4]) * sin(th0))
			var b := _spot(float(q[2]) + float(q[6]) * float(q[3]) * cos(th1), -float(q[5]) - 3.0 + float(q[4]) * sin(th1))
			g.world.draw_line(a, b, Color(1.0, 0.98, 0.87, 0.27 + 0.73 * (k + 1) / 24.0), 1.5 + 3.6 * (k + 1) / 24.0)


# ветер за рывком и росчерки у выпада
static func _wind(g, m: Dictionary, f: int) -> void:
	var hero: Array = m["frames"][f][1][-1]
	for q in m["lines"]:
		if f >= int(q[0]) and f <= int(q[1]):
			var way := float(q[2])
			for k in 3:
				var off: float = [21.0, 36.0, 51.0][k]
				var x := float(hero[4]) - (21.0 + k * 6.0 + (f * 3 % 9)) * way
				g.world.draw_line(_spot(x - 27.0 * way, -off), _spot(x, -off), Color("ece2d6"), 2.0)
	for q in m["thrust"]:
		if f >= int(q[0]) and f < int(q[0]) + 4:
			var tip := Vector2(float(hero[6]) + cos(float(hero[8])) * 33.0, float(hero[7]) + sin(float(hero[8])) * 33.0)
			for row in [[-6.0, 24.0], [6.0, 24.0], [0.0, 14.0]]:
				g.world.draw_line(_spot(tip.x - row[1] * float(q[1]), tip.y + row[0]), _spot(tip.x - 6.0 * float(q[1]), tip.y + row[0]), Color("fffae1"), 2.0)
